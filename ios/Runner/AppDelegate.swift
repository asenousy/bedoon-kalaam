import Flutter
import GoogleMobileAds
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Keep the ads SDK from creating its publisher first-party identifier.
    MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let purchases = FlutterMethodChannel(
      name: "com.asenousy.bedoonkalaam/purchases",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    purchases.setMethodCallHandler { call, result in
      switch call.method {
      case "currentEntitlement":
        Task { @MainActor in
          var ownsProduct = false
          for await verification in StoreKit.Transaction.currentEntitlements {
            switch verification {
            case .verified(let transaction):
              if transaction.productID == "remove_ads",
                 transaction.productType == .nonConsumable,
                 transaction.revocationDate == nil {
                ownsProduct = true
              }
            case .unverified(let transaction, _):
              if transaction.productID == "remove_ads" {
                result(FlutterError(
                  code: "ownership_unverified",
                  message: "The App Store could not verify this purchase.",
                  details: nil
                ))
                return
              }
            }
          }
          var revokedTransactionIds: [String] = []
          if let latest = await StoreKit.Transaction.latest(for: "remove_ads") {
            switch latest {
            case .verified(let transaction):
              if transaction.productID == "remove_ads",
                 transaction.productType == .nonConsumable,
                 transaction.revocationDate != nil {
                revokedTransactionIds.append(String(transaction.id))
              }
            case .unverified(let transaction, _):
              if transaction.productID == "remove_ads" {
                result(FlutterError(
                  code: "ownership_unverified",
                  message: "The App Store could not verify this purchase.",
                  details: nil
                ))
                return
              }
            }
          }
          result([
            "owned": ownsProduct,
            "revokedTransactionIds": revokedTransactionIds,
          ])
        }
      case "syncPurchases":
        // Only the explicit Restore action calls this; launch/resume reads the
        // current entitlements without triggering a StoreKit sign-in prompt.
        Task { @MainActor in
          do {
            try await AppStore.sync()
            result(nil)
          } catch {
            result(FlutterError(
              code: "restore_failed",
              message: "The App Store could not restore purchases.",
              details: nil
            ))
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
