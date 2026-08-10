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

  /// Initializes the Google Mobile Ads SDK. Safe to call multiple times.
  static Future<void> initialize() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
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
}
