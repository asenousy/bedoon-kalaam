import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart'
    show InAppPurchasePlatform;

const removeAdsProductId = 'remove_ads';

class StoreOwnershipSnapshot {
  const StoreOwnershipSnapshot({
    required this.ownsProduct,
    this.purchases = const [],
    this.hasCompletePurchaseList = false,
    this.revokedTransactionIds = const {},
  });

  final bool ownsProduct;

  /// Owned transactions that may still need acknowledgement on Android.
  final List<PurchaseDetails> purchases;

  /// A successful Play query lists every currently purchased transaction.
  /// Missing transactions can be dropped from acknowledgement retries.
  final bool hasCompletePurchaseList;

  /// StoreKit-verified refunds that can safely be finished without delivery.
  final Set<String> revokedTransactionIds;
}

abstract class PurchaseStore {
  Stream<List<PurchaseDetails>> get purchaseStream;
  Future<bool> isAvailable();
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam});
  Future<void> completePurchase(PurchaseDetails purchase);
  Future<void> restorePurchases();
  Future<StoreOwnershipSnapshot> queryOwnership();
}

/// Uses each platform's current owned purchases. Store errors are distinct from
/// a successful response saying the product is no longer owned.
class PlatformPurchaseStore implements PurchaseStore {
  PlatformPurchaseStore({
    TargetPlatform? platform,
    this._channel = const MethodChannel('com.asenousy.bedoonkalaam/purchases'),
    this._queryAndroidPurchases,
    this._completeAndroidPurchase,
  }) : _platform = platform ?? defaultTargetPlatform;

  final TargetPlatform _platform;
  final MethodChannel _channel;
  final Future<QueryPurchaseDetailsResponse> Function()? _queryAndroidPurchases;
  final Future<BillingResultWrapper> Function(PurchaseDetails)?
  _completeAndroidPurchase;

  // Keep the billing plugin lazy so desktop/widget-test hosts can load the game.
  InAppPurchase get _store => InAppPurchase.instance;
  bool get _supported =>
      !kIsWeb &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  void _requireSupported() {
    if (!_supported) throw UnsupportedError('Purchases require Android or iOS');
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream =>
      _supported ? _store.purchaseStream : const Stream.empty();

  @override
  Future<bool> isAvailable() async => _supported && await _store.isAvailable();

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) {
    _requireSupported();
    return _store.queryProductDetails(identifiers);
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) {
    _requireSupported();
    return _store.buyNonConsumable(purchaseParam: purchaseParam);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    _requireSupported();
    if (_platform == TargetPlatform.android) {
      // A canceled, failed or pending purchase must never be acknowledged.
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        return;
      }
      final complete = _completeAndroidPurchase;
      final BillingResultWrapper response;
      if (complete != null) {
        response = await complete(purchase);
      } else {
        // Ensure registration before accessing the platform implementation.
        final _ = _store;
        response =
            await (InAppPurchasePlatform.instance
                    as InAppPurchaseAndroidPlatform)
                .completePurchase(purchase);
      }
      if (response.responseCode != BillingResponse.ok) {
        throw PlatformException(
          code: 'acknowledgement_failed',
          message: 'Google Play could not finish the purchase.',
        );
      }
      return;
    }
    await _store.completePurchase(purchase);
  }

  /// Called by the user's restore action. Apple may ask the user to sign in.
  @override
  Future<void> restorePurchases() async {
    _requireSupported();
    if (_platform == TargetPlatform.iOS) {
      await _channel.invokeMethod<void>('syncPurchases');
    }
    await _store.restorePurchases();
  }

  @override
  Future<StoreOwnershipSnapshot> queryOwnership() async {
    _requireSupported();
    if (_platform == TargetPlatform.iOS) {
      final response = await _channel.invokeMapMethod<String, dynamic>(
        'currentEntitlement',
      );
      final owned = response?['owned'];
      final revoked = response?['revokedTransactionIds'];
      if (owned is! bool ||
          revoked is! List ||
          revoked.any((value) => value is! String || value.isEmpty)) {
        throw PlatformException(
          code: 'ownership_unavailable',
          message: 'The App Store did not return an ownership result.',
        );
      }
      return StoreOwnershipSnapshot(
        ownsProduct: owned,
        revokedTransactionIds: revoked.cast<String>().toSet(),
      );
    }

    final response =
        await (_queryAndroidPurchases?.call() ??
            _store
                .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
                .queryPastPurchases());
    if (response.error != null) throw response.error!;
    final purchases = response.pastPurchases
        .where(
          (purchase) =>
              purchase.productID == removeAdsProductId &&
              (purchase.status == PurchaseStatus.purchased ||
                  purchase.status == PurchaseStatus.restored),
        )
        .toList(growable: false);
    return StoreOwnershipSnapshot(
      ownsProduct: purchases.isNotEmpty,
      purchases: purchases,
      hasCompletePurchaseList: true,
    );
  }
}
