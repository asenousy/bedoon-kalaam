import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Selects AdMob ad units without initializing the ads SDK.
///
/// Debug and profile builds always use Google's official sample ad units.
/// Release builds use production units unless built with
/// `--dart-define=USE_TEST_ADS=true` for release-mode QA.
/// See: https://developers.google.com/admob/flutter/test-ads
@immutable
class AdUnitConfiguration {
  const AdUnitConfiguration({
    required this.platform,
    this.isReleaseMode = kReleaseMode,
    this.forceTestAds = const bool.fromEnvironment('USE_TEST_ADS'),
  });

  final TargetPlatform platform;
  final bool isReleaseMode;
  final bool forceTestAds;

  bool get usesTestAdUnits => !isReleaseMode || forceTestAds;

  static const String _androidTestBannerId =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _iosTestBannerId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _androidTestInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _iosTestInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';

  static const String _androidProductionBannerId =
      'ca-app-pub-2772217612632726/5964392631';
  static const String _iosProductionBannerId =
      'ca-app-pub-2772217612632726/7283389333';
  static const String _androidProductionInterstitialId =
      'ca-app-pub-2772217612632726/4160356374';
  static const String _iosProductionInterstitialId =
      'ca-app-pub-2772217612632726/4433864718';

  String get bannerAdUnitId {
    if (usesTestAdUnits) {
      return platform == TargetPlatform.iOS
          ? _iosTestBannerId
          : _androidTestBannerId;
    }

    return platform == TargetPlatform.iOS
        ? _iosProductionBannerId
        : _androidProductionBannerId;
  }

  String get interstitialAdUnitId {
    if (usesTestAdUnits) {
      return platform == TargetPlatform.iOS
          ? _iosTestInterstitialId
          : _androidTestInterstitialId;
    }

    return platform == TargetPlatform.iOS
        ? _iosProductionInterstitialId
        : _androidProductionInterstitialId;
  }
}

/// Central place for AdMob ad unit IDs and SDK initialization.
class AdService {
  AdService._();

  static AdUnitConfiguration get _adUnits =>
      AdUnitConfiguration(platform: defaultTargetPlatform);

  static bool _initialized = false;
  static bool _mobileAdsInitialized = false;
  static bool _canRequestAds = false;
  static bool _privacyOptionsRequired = false;

  static bool get canRequestAds => _canRequestAds;
  static bool get privacyOptionsRequired => _privacyOptionsRequired;

  /// Updates Google's consent information, displays a consent form when
  /// required, requests App Tracking Transparency authorization on iOS, and
  /// initializes the Mobile Ads SDK only when ads may be requested.
  ///
  /// ATT must be requested before the first ad request so the Mobile Ads SDK
  /// can access the IDFA and serve personalized ads, which typically pay
  /// more than non-personalized ads. On Android, or if the user declines,
  /// ads still load fine as non-personalized.
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _gatherConsent();
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
      await _initializeMobileAdsIfAllowed();
    } catch (_) {
      // A temporary consent or SDK failure can be retried on foreground.
      _initialized = false;
      _canRequestAds = false;
      rethrow;
    }
  }

  static Future<void> _gatherConsent() async {
    final completer = Completer<void>();

    void complete() {
      if (!completer.isCompleted) completer.complete();
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((_) => complete());
      },
      (_) => complete(),
    );

    await completer.future;

    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    _privacyOptionsRequired =
        status == PrivacyOptionsRequirementStatus.required;
  }

  /// Reopens Google's privacy choices form when a permanent entry point is
  /// required by the user's region. Returns false if the form cannot open.
  static Future<bool> showPrivacyOptions() async {
    FormError? formError;
    await ConsentForm.showPrivacyOptionsForm((error) => formError = error);
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    _privacyOptionsRequired =
        status == PrivacyOptionsRequirementStatus.required;
    await _initializeMobileAdsIfAllowed();
    return formError == null;
  }

  static Future<void> _initializeMobileAdsIfAllowed() async {
    if (!_canRequestAds || _mobileAdsInitialized) return;

    await _requestTrackingAuthorizationIfNeeded();
    await MobileAds.instance.initialize();
    _mobileAdsInitialized = true;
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
  static String get bannerAdUnitId => _adUnits.bannerAdUnitId;

  /// Interstitial ad unit ID for the current platform.
  static String get interstitialAdUnitId => _adUnits.interstitialAdUnitId;
}
