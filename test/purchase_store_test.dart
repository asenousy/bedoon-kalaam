import 'package:bedoon_kalaam/services/purchase_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

GooglePlayPurchaseDetails _purchase({
  String productId = removeAdsProductId,
  PurchaseStatus status = PurchaseStatus.purchased,
  bool acknowledged = false,
}) => GooglePlayPurchaseDetails(
  purchaseID: 'order-1',
  productID: productId,
  verificationData: PurchaseVerificationData(
    localVerificationData: '{}',
    serverVerificationData: 'store-token',
    source: 'google_play',
  ),
  transactionDate: '1700000000000',
  status: status,
  billingClientPurchase: PurchaseWrapper(
    orderId: 'order-1',
    packageName: 'com.asenousy.bedoonkalaam',
    purchaseTime: 1700000000000,
    purchaseToken: 'store-token',
    signature: 'signature',
    products: [productId],
    isAutoRenewing: false,
    originalJson: '{}',
    isAcknowledged: acknowledged,
    purchaseState: status == PurchaseStatus.pending
        ? PurchaseStateWrapper.pending
        : PurchaseStateWrapper.purchased,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.asenousy.bedoonkalaam/purchases');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'unsupported hosts remain lazy and cannot report owned purchases',
    () async {
      final store = PlatformPurchaseStore(platform: TargetPlatform.linux);
      expect(await store.isAvailable(), isFalse);
      expect(await store.purchaseStream.toList(), isEmpty);
      expect(store.queryOwnership(), throwsUnsupportedError);
    },
  );

  test(
    'Android returns only owned remove_ads and recovers unacknowledged purchases',
    () async {
      final owned = _purchase();
      final restored = _purchase(
        status: PurchaseStatus.restored,
        acknowledged: true,
      );
      final store = PlatformPurchaseStore(
        platform: TargetPlatform.android,
        queryAndroidPurchases: () async => QueryPurchaseDetailsResponse(
          pastPurchases: [
            owned,
            restored,
            _purchase(productId: 'other_product'),
            _purchase(status: PurchaseStatus.pending),
            _purchase(status: PurchaseStatus.error),
            _purchase(status: PurchaseStatus.canceled),
          ],
        ),
      );

      final snapshot = await store.queryOwnership();
      expect(snapshot.ownsProduct, isTrue);
      expect(snapshot.purchases, [owned, restored]);
      expect(snapshot.purchases.first.pendingCompletePurchase, isTrue);
      expect(snapshot.revokedTransactionIds, isEmpty);
    },
  );

  test('successful empty Android snapshot reports no ownership', () async {
    final store = PlatformPurchaseStore(
      platform: TargetPlatform.android,
      queryAndroidPurchases: () async =>
          QueryPurchaseDetailsResponse(pastPurchases: []),
    );
    expect((await store.queryOwnership()).ownsProduct, isFalse);
  });

  test(
    'Android acknowledgement failure throws so the service can retry',
    () async {
      final store = PlatformPurchaseStore(
        platform: TargetPlatform.android,
        completeAndroidPurchase: (_) async => const BillingResultWrapper(
          responseCode: BillingResponse.serviceUnavailable,
        ),
      );
      await expectLater(
        store.completePurchase(_purchase()),
        throwsA(isA<PlatformException>()),
      );
    },
  );

  test(
    'Android only acknowledges purchased or restored transactions',
    () async {
      final completed = <PurchaseDetails>[];
      final store = PlatformPurchaseStore(
        platform: TargetPlatform.android,
        completeAndroidPurchase: (purchase) async {
          completed.add(purchase);
          return const BillingResultWrapper(responseCode: BillingResponse.ok);
        },
      );
      for (final status in PurchaseStatus.values) {
        await store.completePurchase(_purchase(status: status));
      }
      expect(completed.map((purchase) => purchase.status), [
        PurchaseStatus.purchased,
        PurchaseStatus.restored,
      ]);
    },
  );

  test(
    'Android errors remain errors even if some purchases were returned',
    () async {
      final error = IAPError(
        source: 'google_play',
        code: 'offline',
        message: 'Offline',
      );
      final store = PlatformPurchaseStore(
        platform: TargetPlatform.android,
        queryAndroidPurchases: () async => QueryPurchaseDetailsResponse(
          pastPurchases: [_purchase()],
          error: error,
        ),
      );
      expect(store.queryOwnership(), throwsA(same(error)));
    },
  );

  for (final owned in [false, true]) {
    test(
      'iOS reads a verified $owned snapshot without synchronizing',
      () async {
        final methods = <String>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          methods.add(call.method);
          return {
            'owned': owned,
            'revokedTransactionIds': ['revoked-123'],
          };
        });
        final store = PlatformPurchaseStore(platform: TargetPlatform.iOS);

        final snapshot = await store.queryOwnership();
        expect(snapshot.ownsProduct, owned);
        expect(snapshot.revokedTransactionIds, {'revoked-123'});
        expect(snapshot.purchases, isEmpty);
        expect(methods, ['currentEntitlement']);
      },
    );
  }

  test('iOS rejects missing or malformed ownership snapshots', () async {
    for (final response in [
      null,
      <String, dynamic>{},
      {'owned': 'true', 'revokedTransactionIds': <String>[]},
      {
        'owned': true,
        'revokedTransactionIds': [123],
      },
      {
        'owned': true,
        'revokedTransactionIds': [''],
      },
      {'owned': true},
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => response);
      final store = PlatformPurchaseStore(platform: TargetPlatform.iOS);
      await expectLater(
        store.queryOwnership(),
        throwsA(isA<PlatformException>()),
      );
    }
  });

  test(
    'iOS verification failure cannot become a successful empty snapshot',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'ownership_unverified'),
      );
      final store = PlatformPurchaseStore(platform: TargetPlatform.iOS);
      await expectLater(
        store.queryOwnership(),
        throwsA(isA<PlatformException>()),
      );
    },
  );
}
