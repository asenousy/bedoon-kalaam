import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdRemovalService extends ChangeNotifier {
  AdRemovalService({InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  static const productId = 'remove_ads';
  static const _entitlementKey = 'owns_remove_ads';

  final InAppPurchase _store;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  ProductDetails? _product;
  bool _isAdFree = false;
  bool _isStoreAvailable = false;
  bool _isPending = false;
  bool _isInitialized = false;
  String? _message;

  ProductDetails? get product => _product;
  bool get isAdFree => _isAdFree;
  bool get isStoreAvailable => _isStoreAvailable;
  bool get isPending => _isPending;
  bool get isInitialized => _isInitialized;
  String? get message => _message;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final preferences = await SharedPreferences.getInstance();
      _isAdFree = preferences.getBool(_entitlementKey) ?? false;
    } catch (_) {
      // Store ownership can still be restored if local preferences fail.
    }

    _purchaseSubscription = _store.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (_) {
        _isPending = false;
        _message = 'تعذر الاتصال بالمتجر.';
        notifyListeners();
      },
    );

    try {
      _isStoreAvailable = await _store.isAvailable();
      if (_isStoreAvailable) {
        final response = await _store.queryProductDetails({productId});
        if (response.productDetails.isNotEmpty) {
          _product = response.productDetails.first;
        }
      }
    } catch (_) {
      _isStoreAvailable = false;
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> purchase() async {
    final product = _product;
    if (product == null || _isPending || _isAdFree) return;

    _isPending = true;
    _message = null;
    notifyListeners();

    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _isPending = false;
        _message = 'لم يبدأ الشراء. حاول مرة أخرى.';
        notifyListeners();
      }
    } catch (_) {
      _isPending = false;
      _message = 'تعذر بدء عملية الشراء.';
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (!_isStoreAvailable || _isPending) return;

    _isPending = true;
    _message = 'جارٍ استعادة المشتريات…';
    notifyListeners();

    try {
      await _store.restorePurchases();
      if (!_isAdFree) {
        _message = 'تم التحقق من المشتريات.';
      }
    } catch (_) {
      _message = 'تعذرت استعادة المشتريات.';
    } finally {
      _isPending = false;
      notifyListeners();
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != productId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isPending = true;
          _message = 'جارٍ معالجة عملية الشراء…';
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _grantEntitlement();
          _isPending = false;
          _message = 'تمت إزالة الإعلانات.';
        case PurchaseStatus.error:
          _isPending = false;
          _message = 'لم تكتمل عملية الشراء.';
        case PurchaseStatus.canceled:
          _isPending = false;
          _message = null;
      }

      if (purchase.pendingCompletePurchase) {
        await _store.completePurchase(purchase);
      }
    }

    notifyListeners();
  }

  Future<void> _grantEntitlement() async {
    _isAdFree = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_entitlementKey, true);
    } catch (_) {
      // Keep the entitlement active for the current session.
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
