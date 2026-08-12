import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Central place for AdMob ad unit IDs and SDK initialization.
///
/// The IDs below are Google's official sample test ad units. They always
/// serve test creatives and are safe to ship during development. Replace
/// them with your own ad unit IDs (created in the AdMob UI) before release.
/// See: https://developers.google.com/admob/flutter/test-ads
class AdService {
  AdService._();

  static bool _initialized = false;

  /// Requests App Tracking Transparency authorization (iOS 14+ only) and
  /// then initializes the Google Mobile Ads SDK. Safe to call multiple times.
  ///
  /// ATT must be requested before the first ad request so the Mobile Ads SDK
  /// can access the IDFA and serve personalized ads, which typically pay
  /// more than non-personalized ads. On Android, or if the user declines,
  /// ads still load fine as non-personalized.
  static Future<void> initialize() async {
    if (_initialized) return;

    await _requestTrackingAuthorizationIfNeeded();
    await MobileAds.instance.initialize();

    _initialized = true;
  }

  static Future<void> _requestTrackingAuthorizationIfNeeded() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;

    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status == TrackingStatus.notDetermined) {
      // A brief delay lets the app's UI settle before the system dialog
      // appears, which Apple recommends for a smoother first impression.
      await Future.delayed(const Duration(milliseconds: 200));
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  /// Adaptive banner ad unit ID for the current platform.
  static String get bannerAdUnitId {
    if (kDebugMode) {
      // Google's sample test banner unit IDs.
      return defaultTargetPlatform == TargetPlatform.iOS
          ? 'ca-app-pub-3940256099942544/2934735716'
          : 'ca-app-pub-3940256099942544/9214589741';
    }

    // TODO: Replace with your own production banner ad unit IDs.
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-3940256099942544/2934735716'
        : 'ca-app-pub-3940256099942544/9214589741';
  }

  /// Interstitial ad unit ID for the current platform.
  static String get interstitialAdUnitId {
    if (kDebugMode) {
      // Google's sample test interstitial unit IDs.
      return defaultTargetPlatform == TargetPlatform.iOS
          ? 'ca-app-pub-3940256099942544/4411468910'
          : 'ca-app-pub-3940256099942544/1033173712';
    }

    // TODO: Replace with your own production interstitial ad unit IDs.
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-3940256099942544/4411468910'
        : 'ca-app-pub-3940256099942544/1033173712';
  }
}
