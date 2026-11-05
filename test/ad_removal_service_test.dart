import 'dart:async';

import 'package:bedoon_kalaam/services/ad_removal_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _entitlementKey = 'owns_remove_ads';

PurchaseDetails _purchase({
  String transactionId = 'transaction-1',
  String productId = AdRemovalService.productId,
  String source = 'google_play',
  PurchaseStatus status = PurchaseStatus.purchased,
  bool needsCompletion = true,
}) => PurchaseDetails(
  purchaseID: transactionId,
  productID: productId,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: 'token-$transactionId',
    source: source,
  ),
  transactionDate: '1700000000000',
  status: status,
)..pendingCompletePurchase = needsCompletion;

class _FakeStore implements PurchaseStore {
  final updates = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  final completed = <PurchaseDetails>[];
  final completionAttempts = <PurchaseDetails>[];
  final purchases = <PurchaseParam>[];
  bool available = true;
  int restoreCalls = 0;
  int ownershipQueries = 0;
  int completionFailures = 0;
  StoreOwnershipSnapshot snapshot = const StoreOwnershipSnapshot(
    ownsProduct: false,
  );
  Future<StoreOwnershipSnapshot> Function()? onQueryOwnership;
  Future<void> Function()? onRestore;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async => ProductDetailsResponse(
    productDetails: [
      ProductDetails(
        id: AdRemovalService.productId,
        title: 'Remove ads',
        description: 'Permanent ad removal',
        price: r'$1.99',
        rawPrice: 1.99,
        currencyCode: 'USD',
      ),
    ],
    notFoundIDs: [],
  );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    purchases.add(purchaseParam);
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completionAttempts.add(purchase);
    if (completionFailures > 0) {
      completionFailures -= 1;
      throw StateError('Temporary store completion failure');
    }
    completed.add(purchase);
  }

  @override
  Future<void> restorePurchases() async {
    restoreCalls += 1;
    await onRestore?.call();
  }

  @override
  Future<StoreOwnershipSnapshot> queryOwnership() async {
    ownershipQueries += 1;
    return onQueryOwnership == null ? snapshot : await onQueryOwnership!();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeStore store;
  late AdRemovalService service;
  late bool disposed;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _FakeStore();
    service = AdRemovalService(store: store);
    disposed = false;
  });

  tearDown(() async {
    await service.settled;
    if (!disposed) service.dispose();
    await store.updates.close();
  });

  Future<void> emit(PurchaseDetails purchase) async {
    store.updates.add([purchase]);
    await service.settled;
  }

  test('checkout is available through the mobile store', () async {
    expect(service.isAdDecisionReady, isFalse);
    await service.initialize();

    expect(service.isInitialized, isTrue);
    expect(service.isAdDecisionReady, isTrue);
    expect(service.isStoreAvailable, isTrue);
    expect(service.canPurchase, isTrue);
    expect(service.isAdFree, isFalse);
    expect(store.ownershipQueries, 1);
    expect(store.restoreCalls, 0);

    await service.purchase();
    await service.purchase();

    expect(store.purchases, hasLength(1));
    expect(
      store.purchases.single.productDetails.id,
      AdRemovalService.productId,
    );
    expect(service.isPending, isTrue);
    expect(service.canPurchase, isFalse);
  });

  test('unavailable store preserves existing offline ownership', () async {
    SharedPreferences.setMockInitialValues({_entitlementKey: true});
    store.available = false;

    await service.initialize();
    await service.purchase();

    expect(service.isAdFree, isTrue);
    expect(service.isAdDecisionReady, isTrue);
    expect(service.canPurchase, isFalse);
    expect(store.ownershipQueries, 0);
    expect(store.purchases, isEmpty);
  });

  test('ownership query error preserves the offline cache', () async {
    SharedPreferences.setMockInitialValues({_entitlementKey: true});
    store.onQueryOwnership = () => throw StateError('Store unavailable');

    await service.initialize();

    expect(service.isAdFree, isTrue);
    expect(service.isAdDecisionReady, isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(_entitlementKey), isTrue);
  });

  test('successful empty snapshot revokes cached ownership', () async {
    SharedPreferences.setMockInitialValues({_entitlementKey: true});

    await service.initialize();

    expect(service.isAdFree, isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(_entitlementKey), isFalse);
  });

  test(
    'launch discovers ownership without an event or restore prompt',
    () async {
      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);

      await service.initialize();

      expect(service.isAdFree, isTrue);
      expect(store.restoreCalls, 0);
      expect(store.completed, isEmpty);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(_entitlementKey), isTrue);
    },
  );

  test('ads wait for the first ownership check on a new device', () async {
    final queryStarted = Completer<void>();
    final ownership = Completer<StoreOwnershipSnapshot>();
    store.onQueryOwnership = () {
      queryStarted.complete();
      return ownership.future;
    };

    final initialization = service.initialize();
    await queryStarted.future;
    try {
      expect(service.isInitialized, isTrue);
      expect(service.isAdFree, isFalse);
      expect(service.isAdDecisionReady, isFalse);
      expect(service.canPurchase, isFalse);
    } finally {
      ownership.complete(const StoreOwnershipSnapshot(ownsProduct: true));
    }
    await initialization;

    expect(service.isAdFree, isTrue);
    expect(service.isAdDecisionReady, isTrue);
    expect(service.canPurchase, isFalse);
    expect(store.restoreCalls, 0);
  });

  test('cached ownership remains available while the store checks', () async {
    SharedPreferences.setMockInitialValues({_entitlementKey: true});
    final queryStarted = Completer<void>();
    final ownership = Completer<StoreOwnershipSnapshot>();
    store.onQueryOwnership = () {
      queryStarted.complete();
      return ownership.future;
    };

    final initialization = service.initialize();
    await queryStarted.future;
    try {
      expect(service.isAdFree, isTrue);
      expect(service.isAdDecisionReady, isFalse);
    } finally {
      ownership.complete(const StoreOwnershipSnapshot(ownsProduct: true));
    }
    await initialization;

    expect(service.isAdFree, isTrue);
    expect(service.isAdDecisionReady, isTrue);
  });

  for (final status in [PurchaseStatus.purchased, PurchaseStatus.restored]) {
    test(
      '$status waits for ownership before delivery and completion',
      () async {
        await service.initialize();
        final ownership = Completer<StoreOwnershipSnapshot>();
        store.onQueryOwnership = () => ownership.future;

        store.updates.add([_purchase(status: status)]);
        await Future<void>.delayed(Duration.zero);
        expect(service.isAdFree, isFalse);
        expect(store.completed, isEmpty);

        ownership.complete(const StoreOwnershipSnapshot(ownsProduct: true));
        await service.settled;

        expect(service.isAdFree, isTrue);
        expect(service.isPending, isFalse);
        expect(store.completed, hasLength(1));
      },
    );
  }

  test(
    'raw purchase event cannot grant ownership absent from the store',
    () async {
      await service.initialize();

      await emit(_purchase());

      expect(service.isAdFree, isFalse);
      expect(service.canPurchase, isFalse);
      expect(store.completed, isEmpty);

      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);
      await service.refreshEntitlement();

      expect(service.isAdFree, isTrue);
      expect(store.completed, hasLength(1));
      expect(store.purchases, isEmpty);
    },
  );

  test('failed ownership check retries without another checkout', () async {
    await service.initialize();
    store.onQueryOwnership = () => throw StateError('Store unavailable');

    await emit(_purchase());
    expect(service.isAdFree, isFalse);
    expect(store.completed, isEmpty);

    store.onQueryOwnership = null;
    store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);
    await service.refreshEntitlement();

    expect(service.isAdFree, isTrue);
    expect(store.completed, hasLength(1));
    expect(store.purchases, isEmpty);
  });

  test(
    'pending purchase does not trigger delivery or acknowledgement',
    () async {
      await service.initialize();
      final previousQueries = store.ownershipQueries;

      await emit(_purchase(status: PurchaseStatus.pending));

      expect(service.isPending, isTrue);
      expect(service.isAdFree, isFalse);
      expect(store.ownershipQueries, previousQueries);
      expect(store.completed, isEmpty);
    },
  );

  test('launch recovers an owned purchase awaiting acknowledgement', () async {
    store.snapshot = StoreOwnershipSnapshot(
      ownsProduct: true,
      purchases: [_purchase()],
    );

    await service.initialize();

    expect(service.isAdFree, isTrue);
    expect(store.completed, hasLength(1));
    expect(store.restoreCalls, 0);
  });

  test('pending purchase in a snapshot is not acknowledged', () async {
    store.snapshot = StoreOwnershipSnapshot(
      ownsProduct: false,
      purchases: [_purchase(status: PurchaseStatus.pending)],
    );

    await service.initialize();

    expect(service.isAdFree, isFalse);
    expect(store.completed, isEmpty);
  });

  test(
    'completion failure preserves ownership and retries on refresh',
    () async {
      await service.initialize();
      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);
      store.completionFailures = 1;

      await emit(_purchase());

      expect(service.isAdFree, isTrue);
      expect(store.completionAttempts, hasLength(1));
      expect(store.completed, isEmpty);

      await service.refreshEntitlement();

      expect(service.isAdFree, isTrue);
      expect(store.completionAttempts, hasLength(2));
      expect(store.completed, hasLength(1));
    },
  );

  test(
    'Apple refund clears access and finishes its revoked transaction',
    () async {
      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);
      await service.initialize();
      store.snapshot = const StoreOwnershipSnapshot(
        ownsProduct: false,
        revokedTransactionIds: {'transaction-1'},
      );

      await emit(_purchase(source: 'app_store'));

      expect(service.isAdFree, isFalse);
      expect(store.completed, hasLength(1));
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(_entitlementKey), isFalse);
    },
  );

  test(
    'complete Android snapshot drops a refunded failed acknowledgement',
    () async {
      await service.initialize();
      store.snapshot = StoreOwnershipSnapshot(
        ownsProduct: true,
        purchases: [_purchase()],
        hasCompletePurchaseList: true,
      );
      store.completionFailures = 1;
      await emit(_purchase());
      expect(service.isAdFree, isTrue);
      expect(store.completionAttempts, hasLength(1));

      store.snapshot = const StoreOwnershipSnapshot(
        ownsProduct: false,
        hasCompletePurchaseList: true,
      );
      await service.refreshEntitlement();

      expect(service.isAdFree, isFalse);
      expect(service.canPurchase, isTrue);
      expect(store.completionAttempts, hasLength(1));
    },
  );

  for (final status in [PurchaseStatus.error, PurchaseStatus.canceled]) {
    test(
      '$status finishes a terminal transaction without granting access',
      () async {
        await service.initialize();
        final previousQueries = store.ownershipQueries;

        await emit(_purchase(status: status, source: 'app_store'));

        expect(service.isAdFree, isFalse);
        expect(service.isPending, isFalse);
        expect(store.ownershipQueries, previousQueries);
        expect(store.completed, hasLength(1));
      },
    );
  }

  test(
    'transaction without pending completion does not call completion',
    () async {
      await service.initialize();
      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);

      await emit(_purchase(needsCompletion: false));

      expect(service.isAdFree, isTrue);
      expect(store.completionAttempts, isEmpty);
    },
  );

  test('failed terminal completion retries without granting access', () async {
    await service.initialize();
    store.completionFailures = 1;

    await emit(_purchase(status: PurchaseStatus.error, source: 'app_store'));
    expect(store.completed, isEmpty);

    await service.refreshEntitlement();

    expect(store.completionAttempts, hasLength(2));
    expect(store.completed, hasLength(1));
    expect(service.isAdFree, isFalse);
  });

  test(
    'other products do not grant ad removal or trigger ownership checks',
    () async {
      await service.initialize();
      final previousQueries = store.ownershipQueries;

      await emit(_purchase(productId: 'unrelated_product'));

      expect(service.isAdFree, isFalse);
      expect(store.ownershipQueries, previousQueries);
      expect(store.completed, isEmpty);
    },
  );

  test('explicit restore syncs the store then refreshes ownership', () async {
    await service.initialize();
    store.onRestore = () async {
      store.snapshot = const StoreOwnershipSnapshot(ownsProduct: true);
    };

    await service.restore();

    expect(store.restoreCalls, 1);
    expect(service.isAdFree, isTrue);
    expect(service.isPending, isFalse);
  });

  test('foreground refresh never performs an interactive restore', () async {
    await service.initialize();

    await service.refreshEntitlement();

    expect(store.ownershipQueries, 2);
    expect(store.restoreCalls, 0);
  });

  test('purchase updates check store ownership sequentially', () async {
    await service.initialize();
    final ownership = Completer<StoreOwnershipSnapshot>();
    var eventQueries = 0;
    store.onQueryOwnership = () async {
      eventQueries += 1;
      return eventQueries == 1
          ? ownership.future
          : const StoreOwnershipSnapshot(ownsProduct: true);
    };

    store.updates.add([_purchase()]);
    store.updates.add([_purchase(transactionId: 'transaction-2')]);
    await Future<void>.delayed(Duration.zero);
    expect(eventQueries, 1);

    ownership.complete(const StoreOwnershipSnapshot(ownsProduct: true));
    await service.settled;

    expect(eventQueries, 2);
    expect(service.isAdFree, isTrue);
    expect(store.completed, hasLength(2));
  });

  test(
    'ownership response after disposal does not deliver or notify',
    () async {
      await service.initialize();
      final ownership = Completer<StoreOwnershipSnapshot>();
      store.onQueryOwnership = () => ownership.future;
      var notifications = 0;
      service.addListener(() => notifications += 1);
      store.updates.add([_purchase()]);
      await Future<void>.delayed(Duration.zero);
      service.dispose();
      disposed = true;
      final countAtDisposal = notifications;

      ownership.complete(const StoreOwnershipSnapshot(ownsProduct: true));
      await service.settled;

      expect(notifications, countAtDisposal);
      expect(store.completed, isEmpty);
      expect(service.isAdFree, isFalse);
    },
  );
}
