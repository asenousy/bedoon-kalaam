import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';

/// An anchored adaptive banner ad that sizes itself to the available width.
///
/// Renders nothing while the ad is loading or if it fails to load, so it
/// never leaves a visible gap or placeholder box in the layout.
class AdaptiveBannerAd extends StatefulWidget {
  const AdaptiveBannerAd({super.key});

  @override
  State<AdaptiveBannerAd> createState() => _AdaptiveBannerAdState();
}

class _AdaptiveBannerAdState extends State<AdaptiveBannerAd> {
  static const int _maxRetryStep = 3;

  BannerAd? _bannerAd;
  BannerAd? _loadingAd;
  Timer? _retryTimer;
  bool _isLoading = false;
  int _retryStep = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_loadAd());
  }

  Future<void> _loadAd() async {
    if (!mounted ||
        !AdService.canRequestAds ||
        _isLoading ||
        _bannerAd != null ||
        _retryTimer != null) {
      return;
    }
    _isLoading = true;

    try {
      final width = MediaQuery.sizeOf(context).width.truncate();
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);

      if (!mounted) return;
      if (size == null) {
        _scheduleRetry();
        return;
      }

      final bannerAd = BannerAd(
        adUnitId: AdService.bannerAdUnitId,
        request: AdService.adRequest,
        size: size,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!identical(_loadingAd, ad)) return;
            _loadingAd = null;
            _isLoading = false;
            if (!mounted || !AdService.canRequestAds) {
              ad.dispose();
              return;
            }
            _retryStep = 0;
            setState(() => _bannerAd = ad as BannerAd);
          },
          onAdFailedToLoad: (ad, error) {
            if (!identical(_loadingAd, ad)) return;
            _loadingAd = null;
            _isLoading = false;
            ad.dispose();
            debugPrint('Banner ad failed to load: $error');
            _scheduleRetry();
          },
        ),
      );

      _loadingAd = bannerAd;
      await bannerAd.load();
    } catch (error) {
      final loadingAd = _loadingAd;
      _loadingAd = null;
      _isLoading = false;
      loadingAd?.dispose();
      debugPrint('Unable to load banner ad: $error');
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    _isLoading = false;
    if (!mounted ||
        !AdService.canRequestAds ||
        _bannerAd != null ||
        _retryTimer != null) {
      return;
    }

    // Retry after 30, 60, 120, then at most 240 seconds between requests.
    final delay = Duration(seconds: 30 * (1 << _retryStep));
    if (_retryStep < _maxRetryStep) _retryStep++;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (mounted) unawaited(_loadAd());
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _loadingAd?.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bannerAd = _bannerAd;
    if (bannerAd == null) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'إعلان',
          style: TextStyle(fontSize: 11, color: Color(0xFF666666)),
        ),
        SizedBox(
          width: bannerAd.size.width.toDouble(),
          height: bannerAd.size.height.toDouble(),
          child: AdWidget(ad: bannerAd),
        ),
      ],
    );
  }
}
