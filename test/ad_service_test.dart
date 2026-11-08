import 'package:bedoon_kalaam/services/ad_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  const expectedUnits = {
    TargetPlatform.android: (
      testBanner: 'ca-app-pub-3940256099942544/9214589741',
      testInterstitial: 'ca-app-pub-3940256099942544/1033173712',
      productionBanner: 'ca-app-pub-2772217612632726/5964392631',
      productionInterstitial: 'ca-app-pub-2772217612632726/4160356374',
    ),
    TargetPlatform.iOS: (
      testBanner: 'ca-app-pub-3940256099942544/2934735716',
      testInterstitial: 'ca-app-pub-3940256099942544/4411468910',
      productionBanner: 'ca-app-pub-2772217612632726/7283389333',
      productionInterstitial: 'ca-app-pub-2772217612632726/4433864718',
    ),
  };

  for (final entry in expectedUnits.entries) {
    group(entry.key.name, () {
      test('debug and profile builds always use test ads', () {
        // Neither debug nor profile is a release build. Even an explicit false
        // override must never enable production ads in those build modes.
        for (final forceTestAds in [false, true]) {
          final config = AdUnitConfiguration(
            platform: entry.key,
            isReleaseMode: false,
            forceTestAds: forceTestAds,
          );

          expect(config.usesTestAdUnits, isTrue);
          expect(config.bannerAdUnitId, entry.value.testBanner);
          expect(config.interstitialAdUnitId, entry.value.testInterstitial);
        }
      });

      test('release builds use production ads without the QA override', () {
        final config = AdUnitConfiguration(
          platform: entry.key,
          isReleaseMode: true,
          forceTestAds: false,
        );

        expect(config.usesTestAdUnits, isFalse);
        expect(config.bannerAdUnitId, entry.value.productionBanner);
        expect(config.interstitialAdUnitId, entry.value.productionInterstitial);
      });

      test('release QA override uses test ads for every placement', () {
        final config = AdUnitConfiguration(
          platform: entry.key,
          isReleaseMode: true,
          forceTestAds: true,
        );

        expect(config.usesTestAdUnits, isTrue);
        expect(config.bannerAdUnitId, entry.value.testBanner);
        expect(config.interstitialAdUnitId, entry.value.testInterstitial);
      });

      test(
        'service selects the current platform without SDK initialization',
        () {
          debugDefaultTargetPlatformOverride = entry.key;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);

          expect(AdService.bannerAdUnitId, entry.value.testBanner);
          expect(AdService.interstitialAdUnitId, entry.value.testInterstitial);
        },
      );
    });
  }

  test('configuration reads the build-time QA override', () {
    const config = AdUnitConfiguration(
      platform: TargetPlatform.android,
      isReleaseMode: true,
    );

    expect(config.forceTestAds, const bool.fromEnvironment('USE_TEST_ADS'));
    expect(config.usesTestAdUnits, const bool.fromEnvironment('USE_TEST_ADS'));
  });

  test('every ad placement uses child-safe, non-personalized targeting', () {
    final config = AdService.familyRequestConfiguration;
    expect(
      config.tagForChildDirectedTreatment,
      TagForChildDirectedTreatment.yes,
    );
    expect(config.maxAdContentRating, MaxAdContentRating.g);
    expect(config.tagForUnderAgeOfConsent, isNull);
    expect(
      AdService.consentParametersFor(isMinor: true).tagForUnderAgeOfConsent,
      isTrue,
    );
    expect(
      AdService.consentParametersFor(isMinor: false).tagForUnderAgeOfConsent,
      isFalse,
    );
    expect(AdService.adRequest.nonPersonalizedAds, isTrue);
  });
}
