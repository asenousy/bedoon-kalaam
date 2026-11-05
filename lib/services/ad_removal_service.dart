import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'purchase_store.dart';
export 'purchase_store.dart' show PurchaseStore, StoreOwnershipSnapshot;

/// Manages the one-time upgrade through the platform stores.
/// Cached ownership preserves offline access; successful store snapshots refresh it.
class AdRemovalService extends ChangeNotifier {
  AdRemovalService({PurchaseStore? store})
    : _store = store ?? PlatformPurchaseStore();

  static const productId = removeAdsProductId;
  static const _entitlementKey = 'owns_remove_ads';

  final PurchaseStore _store;
  final _startup = Completer<void>();
  final Map<String, PurchaseDetails> _unfinishedPurchases = {};
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  Future<void>? _initialization;
  Future<void> _operations = Future<void>.value();
  SharedPreferences? _preferences;
  ProductDetails? _product;
  bool _isAdFree = false;
  bool _isStoreAvailable = false;
  bool _isPending = false;
  bool _isRestoring = false;
  bool _isInitialized = false;
  bool _isAdDecisionReady = false;
  bool _disposed = false;
  String? _message;

  ProductDetails? get product => _product;
  bool get isAdFree => _isAdFree;
  bool get isStoreAvailable => _isStoreAvailable;
  bool get isPending => _isPending || _isRestoring;
  bool get isInitialized => _isInitialized;

  /// Ads may be considered only after the initial store ownership check has
  /// settled. Until then, an existing buyer on a new device is still unknown.
  /// Store errors and offline launches settle using the local ownership cache.
  bool get isAdDecisionReady => _isAdDecisionReady;
  String? get message => _message;
  bool get canPurchase =>
      !_disposed &&
      _isInitialized &&
      _isAdDecisionReady &&
      _isStoreAvailable &&
      _product != null &&
      _unfinishedPurchases.isEmpty &&
      !isPending &&
      !isAdFree;

  @visibleForTesting
  Future<void> get settled => _operations;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    // Subscribe before loading preferences/products to catch unfinished purchases.
    try {
      _purchaseSubscription = _store.purchaseStream.listen(
        (purchases) =>
            unawaited(_enqueue(() => _handlePurchaseUpdates(purchases))),
        onError: (Object error) {
          _isPending = false;
          _message = 'تعذر الاتصال بالمتجر.';
          _notify();
        },
      );
    } catch (_) {
      // Unsupported platforms can still run the game.
    }
    try {
      _preferences = await SharedPreferences.getInstance();
      _isAdFree = _preferences!.getBool(_entitlementKey) ?? false;
    } catch (_) {
      // Store ownership can still be restored if local storage fails.
    }
    try {
      _isStoreAvailable = await _store.isAvailable();
      if (_isStoreAvailable) await _loadProduct();
    } catch (_) {
      _isStoreAvailable = false;
    } finally {
      _isInitialized = true;
      _startup.complete();
    }
    if (_disposed) return;
    _notify();
    try {
      await refreshEntitlement();
    } finally {
      if (!_disposed) {
        _isAdDecisionReady = true;
        _notify();
      }
    }
  }

  Future<void> _loadProduct() async {
    final response = await _store.queryProductDetails({productId});
    for (final product in response.productDetails) {
      if (product.id == productId) _product = product;
    }
  }

  Future<void> purchase() async {
    if (!canPurchase) return;
    _isPending = true;
    _message = null;
    _notify();
    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: _product!),
      );
      if (!started) {
        _isPending = false;
        _message = 'لم يبدأ الشراء. حاول مرة أخرى.';
        _notify();
      }
    } catch (_) {
      _isPending = false;
      _message = 'تعذر بدء عملية الشراء.';
      _notify();
    }
  }

  Future<void> restore() async {
    if (_disposed || !_isInitialized || isPending) return;
    _isRestoring = true;
    _message = 'جارٍ استعادة المشتريات…';
    _notify();
    try {
      // The Apple adapter explicitly syncs here. Launch/resume never prompts.
      await _store.restorePurchases();
      await refreshEntitlement();
      if (_message == 'جارٍ استعادة المشتريات…') {
        _message = isAdFree
            ? 'تمت استعادة شراء إزالة الإعلانات.'
            : 'لم يتم العثور على شراء سابق.';
      }
    } catch (_) {
      _message = 'تعذرت استعادة المشتريات.';
    } finally {
      _isRestoring = false;
      _notify();
    }
  }

  /// Refreshes the platform store's current ownership on launch and resume.
  /// Errors preserve the offline cache; only a successful snapshot can revoke it.
  Future<void> refreshEntitlement() => _enqueue(_refreshOwnership);

  Future<void> _refreshOwnership() async {
    _isStoreAvailable = await _store.isAvailable();
    if (!_isStoreAvailable) {
      if (_isRestoring) _message = 'تعذر الاتصال بالمتجر.';
      _notify();
      return;
    }
    if (_product == null) {
      try {
        await _loadProduct();
      } catch (_) {
        // Product pricing must not prevent recovery of an existing purchase.
      }
    }
    final snapshot = await _store.queryOwnership();
    if (_disposed) return;
    final previouslyAdFree = _isAdFree;
    await _setEntitlement(snapshot.ownsProduct);
    if (_disposed) return;
    if (snapshot.ownsProduct) _isPending = false;
    if (previouslyAdFree && !snapshot.ownsProduct) {
      _message = 'لم يعد شراء إزالة الإعلانات فعالاً في حساب المتجر الحالي.';
    }

    // Android ownership queries also recover purchases whose acknowledgement
    // was interrupted, even if no purchase-stream event arrives on this launch.
    if (snapshot.hasCompletePurchaseList) {
      final ownedKeys = snapshot.purchases.map(_key).toSet();
      _unfinishedPurchases.removeWhere(
        (key, purchase) => _isSuccessful(purchase) && !ownedKeys.contains(key),
      );
    }
    for (final purchase in snapshot.purchases) {
      if (purchase.productID == productId && _isSuccessful(purchase)) {
        _unfinishedPurchases[_key(purchase)] = purchase;
      }
    }
    for (final purchase in _unfinishedPurchases.values.toList()) {
      if (_disposed) return;
      final terminal =
          purchase.status == PurchaseStatus.error ||
          purchase.status == PurchaseStatus.canceled;
      final revoked = snapshot.revokedTransactionIds.contains(
        purchase.purchaseID,
      );
      if (terminal ||
          revoked ||
          (snapshot.ownsProduct && _isSuccessful(purchase))) {
        await _finishPurchase(purchase);
      }
    }
    _notify();
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (_disposed) return;
      if (purchase.productID != productId) continue;
      try {
        switch (purchase.status) {
          case PurchaseStatus.pending:
            _isPending = true;
            _message = 'جارٍ معالجة عملية الشراء…';
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _isPending = true;
            _message = 'جارٍ التحقق من الشراء…';
            _unfinishedPurchases[_key(purchase)] = purchase;
            _notify();
            // A purchase event alone is not enough: ask the store for ownership.
            await _refreshOwnership();
            _isPending = false;
            if (isAdFree) {
              _message = _unfinishedPurchases.containsKey(_key(purchase))
                  ? 'تمت إزالة الإعلانات. جارٍ إتمام الشراء مع المتجر.'
                  : 'تمت إزالة الإعلانات.';
            } else {
              _message = 'تعذر تأكيد الشراء. حاول استعادة المشتريات لاحقاً.';
            }
          case PurchaseStatus.error:
            _isPending = false;
            _message = 'لم تكتمل عملية الشراء.';
            await _finishPurchase(purchase);
          case PurchaseStatus.canceled:
            _isPending = false;
            _message = null;
            await _finishPurchase(purchase);
        }
      } catch (_) {
        _isPending = false;
        _message = 'تعذر الاتصال بالمتجر. حاول استعادة المشتريات لاحقاً.';
      }
      _notify();
    }
  }

  bool _isSuccessful(PurchaseDetails purchase) =>
      purchase.status == PurchaseStatus.purchased ||
      purchase.status == PurchaseStatus.restored;

  String _key(PurchaseDetails purchase) =>
      '${purchase.productID}:${purchase.purchaseID ?? purchase.verificationData.serverVerificationData}';

  Future<void> _finishPurchase(PurchaseDetails purchase) async {
    final key = _key(purchase);
    _unfinishedPurchases[key] = purchase;
    try {
      if (purchase.pendingCompletePurchase) {
        await _store.completePurchase(purchase);
      }
      _unfinishedPurchases.remove(key);
    } catch (_) {
      // Retain access and retry completion on foreground/restore/redelivery.
    }
  }

  Future<void> _setEntitlement(bool ownsProduct) async {
    _isAdFree = ownsProduct;
    try {
      _preferences ??= await SharedPreferences.getInstance();
      await _preferences!.setBool(_entitlementKey, ownsProduct);
    } catch (_) {
      // The store remains the source of truth when persistence is unavailable.
    }
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    _operations = _operations
        .then((_) async {
          await _startup.future;
          if (!_disposed) await operation();
        })
        .catchError((Object error, StackTrace stackTrace) {
          _isPending = false;
          _message = 'تعذر الاتصال بالمتجر. حاول استعادة المشتريات لاحقاً.';
          _notify();
        });
    return _operations;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
