import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vibration/vibration.dart';

import '../data/item_repository.dart';
import '../models/category_settings.dart';
import '../models/item.dart';
import '../services/ad_removal_service.dart';
import '../services/ad_service.dart';
import '../services/demo_access_session.dart';
import '../widgets/adaptive_banner_ad.dart';
import '../widgets/birth_month_year_form.dart';
import '../widgets/category_icon.dart';
import 'privacy_policy_screen.dart';

/// google_mobile_ads only supports Android and iOS.
bool get _adPlatformSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

bool get _adsSupported =>
    !_screenshotMode && _adPlatformSupported && AdService.canRequestAds;

const _timerMinMinutes = 1;
const _timerStepMinutes = 1;
const _completedRoundsPerInterstitial = 3;
const _bugReportEmail = 'hanounasoft+bedoon-kalaam@hotmail.com';
const _timerSoundCreditUrl =
    'https://www.freesoundslibrary.com/mlg-air-horn-sound-effect/';
const _screenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

class HomeScreen extends StatefulWidget {
  final bool isMinor;
  final List<Item>? initialItems;
  final DemoAccessSession? demoAccessSession;

  const HomeScreen({
    super.key,
    required this.isMinor,
    this.initialItems,
    this.demoAccessSession,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  List<Item> _allItems = [];
  List<Item> _familyItems = [];
  Item? _item;
  int _timeLeft = 0;
  int _timerMinutes = 2;
  bool _showSettings = _screenshotMode;
  bool _showTimeUp = false;
  bool _isWaitingToStart = false;
  bool _isInterstitialLoading = false;
  bool _isShowingInterstitial = false;
  bool _adInitializationStarted = false;
  bool _adultOnlyCatalog = false;
  bool _resumeCountdownOnForeground = false;
  int _completedRoundsSinceInterstitial = 0;
  CategorySettings _categorySettings = const CategorySettings();
  InterstitialAd? _interstitialAd;

  Timer? _countdownTimer;
  late final AnimationController _flashController;
  late final AdRemovalService _adRemovalService;
  late final DemoAccessSession _demoAccessSession;
  late final bool _ownsDemoAccessSession;
  final AudioPlayer _countdownBeepPlayer = AudioPlayer();
  final AudioPlayer _timeUpPlayer = AudioPlayer();

  bool get _shouldUseAds =>
      _adRemovalService.isAdDecisionReady &&
      !_adRemovalService.isAdFree &&
      !_demoAccessSession.isActive;

  List<Item> get _availableItems =>
      widget.isMinor || !_adultOnlyCatalog ? _familyItems : _allItems;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialItems != null) {
      _allItems = ItemRepository.forAudience(
        widget.initialItems!,
        isMinor: widget.isMinor,
      );
      _familyItems = ItemRepository.forAudience(_allItems, isMinor: true);
    }
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _adRemovalService = AdRemovalService()..addListener(_handleAdRemovalChange);
    _ownsDemoAccessSession = widget.demoAccessSession == null;
    _demoAccessSession = widget.demoAccessSession ?? DemoAccessSession();
    _demoAccessSession.addListener(_handleAdRemovalChange);
    if (widget.initialItems == null) _loadItems();
    _adRemovalService.initialize();
  }

  Future<void> _initializeAds() async {
    if (_adInitializationStarted ||
        _screenshotMode ||
        !_adPlatformSupported ||
        !_shouldUseAds) {
      return;
    }
    _adInitializationStarted = true;

    try {
      await AdService.initialize(isMinor: widget.isMinor);
    } catch (error, stackTrace) {
      _adInitializationStarted = false;
      debugPrint('Unable to initialize ads: $error\n$stackTrace');
      return;
    }
    if (!mounted || !_shouldUseAds) {
      _adInitializationStarted = false;
      return;
    }

    setState(() {});
    _loadInterstitialAd();
  }

  Future<void> _loadItems() async {
    final items = await ItemRepository.loadForAudience(isMinor: widget.isMinor);
    if (!mounted) return;
    setState(() {
      _allItems = items;
      _familyItems = ItemRepository.forAudience(items, isMinor: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_resumeCountdownOnForeground) {
        _resumeCountdownOnForeground = false;
        if (_timeLeft > 0 && !_isWaitingToStart && !_showTimeUp) {
          _startCountdown();
        }
      }
      unawaited(_adRemovalService.refreshEntitlement());
      if (_shouldUseAds) unawaited(_initializeAds());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_countdownTimer?.isActive ?? false) {
        _resumeCountdownOnForeground = true;
        _countdownTimer?.cancel();
        _countdownTimer = null;
      }
      if ((state == AppLifecycleState.hidden ||
              state == AppLifecycleState.paused) &&
          _adultOnlyCatalog) {
        _setAdultOnlyCatalog(false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _flashController.dispose();
    _countdownBeepPlayer.dispose();
    _timeUpPlayer.dispose();
    _interstitialAd?.dispose();
    _demoAccessSession.removeListener(_handleAdRemovalChange);
    if (_ownsDemoAccessSession) _demoAccessSession.dispose();
    _adRemovalService
      ..removeListener(_handleAdRemovalChange)
      ..dispose();
    super.dispose();
  }

  void _handleAdRemovalChange() {
    if (!mounted) return;

    if (_adRemovalService.isAdFree || _demoAccessSession.isActive) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
    }

    setState(() {});

    if (_shouldUseAds) {
      unawaited(_initializeAds());
      _loadInterstitialAd();
    }
  }

  void _loadInterstitialAd() {
    if (widget.isMinor ||
        !_adsSupported ||
        !_shouldUseAds ||
        _isInterstitialLoading ||
        _interstitialAd != null) {
      return;
    }

    _isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: AdService.interstitialAdUnitId,
      request: AdService.adRequest,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isInterstitialLoading = false;
          if (!mounted || !_shouldUseAds) {
            ad.dispose();
            return;
          }
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          _isInterstitialLoading = false;
        },
      ),
    );
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _resumeCountdownOnForeground = false;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _timeLeft--);
      if (_timeLeft == 0) {
        timer.cancel();
        _countdownTimer = null;
        _onTimeUp();
      } else if (_timeLeft <= 5) {
        unawaited(_playCountdownBeep());
      }
    });
  }

  void _beginRound() {
    if (_item == null || !_isWaitingToStart) return;

    setState(() => _isWaitingToStart = false);
    _startCountdown();
  }

  Future<void> _playCountdownBeep() async {
    try {
      await _countdownBeepPlayer.stop();
      await _countdownBeepPlayer.play(AssetSource('sounds/countdown-beep.mp3'));
    } catch (_) {
      // Ignore playback failures (e.g. unsupported platform/simulator audio).
    }
  }

  Future<void> _onTimeUp() async {
    _completedRoundsSinceInterstitial++;
    setState(() => _showTimeUp = true);
    _flashController.repeat(reverse: true);

    try {
      await _countdownBeepPlayer.stop();
      await _timeUpPlayer.stop();
      await _timeUpPlayer.play(AssetSource('sounds/time-up.mp3'));
    } catch (_) {
      // Ignore playback failures (e.g. unsupported platform/simulator audio).
    }

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        Vibration.vibrate(pattern: [0, 500, 250, 500, 250, 500]);
      }
    } catch (_) {
      // Ignore vibration failures.
    }
  }

  void _stopTimeUpFeedback() {
    _flashController.stop();
    _flashController.value = 0;
    unawaited(_countdownBeepPlayer.stop());
    unawaited(_timeUpPlayer.stop());
    Vibration.cancel();
  }

  void _getRandomItem() {
    _stopTimeUpFeedback();
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _resumeCountdownOnForeground = false;
    setState(() => _showTimeUp = false);

    final enabledItems = _availableItems
        .where((item) => _categorySettings.isEnabled(item.category))
        .toList();

    if (enabledItems.isEmpty) return;

    var candidateItems = enabledItems;
    final currentItem = _item;
    if (currentItem != null) {
      final alternatives = enabledItems
          .where(
            (item) =>
                item.title != currentItem.title ||
                item.category != currentItem.category,
          )
          .toList();
      if (alternatives.isNotEmpty) candidateItems = alternatives;
    }

    final randomItem = candidateItems[Random().nextInt(candidateItems.length)];

    setState(() {
      _item = randomItem;
      _timeLeft = _timerMinutes * 60;
      _isWaitingToStart = true;
    });
  }

  void _handleSuggestionRequest() {
    if (_isShowingInterstitial) return;

    if (widget.isMinor) {
      _getRandomItem();
      return;
    }

    // A Skip during an active round must never interrupt play with an ad.
    // Time-up is the natural break before the next round starts.
    if (!_shouldUseAds || !_showTimeUp) {
      _getRandomItem();
      _loadInterstitialAd();
      return;
    }

    final interstitialAd = _interstitialAd;
    final shouldShowInterstitial =
        _completedRoundsSinceInterstitial >= _completedRoundsPerInterstitial &&
        interstitialAd != null;

    if (!shouldShowInterstitial) {
      _getRandomItem();
      _loadInterstitialAd();
      return;
    }

    _completedRoundsSinceInterstitial = 0;
    _interstitialAd = null;
    _stopTimeUpFeedback();
    setState(() => _isShowingInterstitial = true);

    var hasFinished = false;
    void finish(InterstitialAd ad) {
      if (hasFinished) return;
      hasFinished = true;
      ad.dispose();
      if (!mounted) return;

      setState(() => _isShowingInterstitial = false);
      _getRandomItem();
      _loadInterstitialAd();
    }

    interstitialAd.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (ad, error) => finish(ad),
    );

    interstitialAd.show().onError((error, stackTrace) {
      finish(interstitialAd);
    });
  }

  void _toggleCategory(ItemCategory category) {
    setState(() {
      _categorySettings = _categorySettings.toggled(category);
    });
  }

  void _setAdultOnlyCatalog(bool enabled) {
    if (widget.isMinor || _adultOnlyCatalog == enabled) return;
    _stopTimeUpFeedback();
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _resumeCountdownOnForeground = false;
    setState(() {
      _adultOnlyCatalog = enabled;
      _item = null;
      _timeLeft = 0;
      _showTimeUp = false;
      _isWaitingToStart = false;
    });
  }

  Future<void> _handleAdultOnlyCatalogChange(bool enabled) async {
    if (widget.isMinor) return;
    if (!enabled) {
      _setAdultOnlyCatalog(false);
      return;
    }

    final youngestIsMinor = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: BirthMonthYearForm(
            keyPrefix: 'session-',
            title: 'تأكيد المشاركين',
            description:
                'أدخل شهر وسنة ميلاد أصغر شخص سيشارك أو يشاهد الشاشة. لن نحفظ تاريخ الميلاد.',
            onClassified: (isMinor) async {
              Navigator.of(dialogContext).pop(isMinor);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (youngestIsMinor == false) {
      _setAdultOnlyCatalog(true);
    } else if (youngestIsMinor == true) {
      _showAlert(
        'العناوين المناسبة للعائلة',
        'سيستمر عرض العناوين المناسبة للعائلة لهذه الجلسة.',
      );
    }
  }

  void _adjustTimer(int deltaMinutes) {
    setState(() {
      final next = max(_timerMinMinutes, _timerMinutes + deltaMinutes);
      _timerMinutes = next;
      if (_timeLeft > 0) {
        _timeLeft = min(_timeLeft, next * 60);
      }
    });
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _handleContactUsPress() async {
    final subject = Uri.encodeComponent('Bedoon Kalaam bug report');
    final uri = Uri.parse('mailto:$_bugReportEmail?subject=$subject');

    try {
      final launched = await launchUrl(uri);
      if (launched && mounted) {
        setState(() => _showSettings = false);
      } else if (mounted) {
        _showAlert(
          'تعذر فتح البريد الإلكتروني',
          'تأكد من وجود تطبيق بريد إلكتروني على الجهاز.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showAlert(
          'تعذر فتح البريد الإلكتروني',
          'تأكد من وجود تطبيق بريد إلكتروني على الجهاز.',
        );
      }
    }
  }

  void _handleAboutPress() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حول التطبيق', textAlign: TextAlign.right),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'لعبة جماعية لتخمين عناوين الأفلام والمسلسلات.',
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 10),
              if (widget.isMinor)
                const Text(
                  'مؤثر انتهاء الوقت: MLG Air Horn — CC BY 4.0',
                  textAlign: TextAlign.center,
                )
              else
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(_timerSoundCreditUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text(
                    'مؤثر انتهاء الوقت: MLG Air Horn — CC BY 4.0',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePrivacyOptionsPress() async {
    final opened = await AdService.showPrivacyOptions();
    if (!mounted) return;

    if (!_adsSupported) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _isInterstitialLoading = false;
    }

    setState(() {});
    if (_adsSupported) _loadInterstitialAd();

    if (!opened) {
      _showAlert(
        'تعذر فتح خيارات الخصوصية',
        'تحقق من اتصالك بالإنترنت وحاول مرة أخرى.',
      );
    }
  }

  void _handlePrivacyPolicyPress() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const PrivacyPolicyScreen(),
      ),
    );
  }

  void _showAlert(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canRequestSuggestion =
        !_isShowingInterstitial &&
        _availableItems.any(
          (item) => _categorySettings.isEnabled(item.category),
        );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            if (_adsSupported && _shouldUseAds)
              const Center(heightFactor: 1, child: AdaptiveBannerAd()),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        _SettingsIconButton(
                          onPressed: () =>
                              setState(() => _showSettings = !_showSettings),
                        ),
                        const Spacer(),
                        if (_item != null)
                          _SkipButton(
                            onPressed: canRequestSuggestion
                                ? _handleSuggestionRequest
                                : null,
                          ),
                      ],
                    ),
                    if (_demoAccessSession.isActive &&
                        !_adRemovalService.isAdFree) ...[
                      const SizedBox(height: 8),
                      const _DemoModeBanner(),
                    ],
                    const SizedBox(height: 12),
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_timeLeft > 0) ...[
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _formatTime(_timeLeft),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 96,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF777777),
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (_showTimeUp) ...[
                              _TimeUpBanner(controller: _flashController),
                              const SizedBox(height: 24),
                            ],
                            if (_item != null)
                              _ItemCard(item: _item!)
                            else
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 30,
                                ),
                                child: SizedBox(
                                  width: 240,
                                  child: _PrimaryButton(
                                    key: const ValueKey('ready-button'),
                                    label: 'جاهز',
                                    icon: Icons.play_arrow_rounded,
                                    backgroundColor: const Color(0xFF2E7D32),
                                    onPressed: canRequestSuggestion
                                        ? _handleSuggestionRequest
                                        : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_isWaitingToStart)
                      _PrimaryButton(
                        key: const ValueKey('ready-button'),
                        label: 'جاهز',
                        icon: Icons.play_arrow_rounded,
                        backgroundColor: const Color(0xFF2E7D32),
                        onPressed: _isShowingInterstitial ? null : _beginRound,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _showSettings
          ? _SettingsSheet(
              isMinor: widget.isMinor,
              adultOnlyCatalog: _adultOnlyCatalog,
              onAdultOnlyCatalogChanged: _handleAdultOnlyCatalogChange,
              categorySettings: _categorySettings,
              onToggleCategory: _toggleCategory,
              timerMinutes: _timerMinutes,
              onAdjustTimer: _adjustTimer,
              adRemovalService: _adRemovalService,
              demoAccessSession: _demoAccessSession,
              onPrivacyOptions:
                  !widget.isMinor && AdService.privacyOptionsRequired
                  ? _handlePrivacyOptionsPress
                  : null,
              onPrivacyPolicy: _handlePrivacyPolicyPress,
              onAbout: _handleAboutPress,
              onContactUs: widget.isMinor ? null : _handleContactUsPress,
              onClose: () => setState(() => _showSettings = false),
            )
          : null,
    );
  }
}

class _SettingsIconButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SettingsIconButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(
        onPressed: onPressed,
        icon: const Icon(
          Icons.settings_outlined,
          color: Color(0xFF4A90E2),
          size: 32,
        ),
      ),
    );
  }
}

class _DemoModeBanner extends StatelessWidget {
  const _DemoModeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('demo-mode-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF8AB9EA)),
      ),
      child: const Text(
        'وضع العرض التوضيحي: بدون إعلانات لهذه الجلسة',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF245B93),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TimeUpBanner extends StatelessWidget {
  final AnimationController controller;

  const _TimeUpBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = controller.value;
        final opacity = 0.6 + (0.4 * t);
        final scale = 0.95 + (0.1 * t);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE53935), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.alarm, size: 32, color: Color(0xFFE53935)),
                  const SizedBox(width: 12),
                  const Text(
                    'انتهى الوقت!',
                    style: TextStyle(
                      color: Color(0xFFE53935),
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  final Item item;

  const _ItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text(
                  item.category.title,
                  style: const TextStyle(
                    fontSize: 20,
                    color: Color(0xFF4A90E2),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          CategoryIcon(category: item.category, size: 56),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final IconData? icon;

  const _PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor = const Color(0xFFFF6B6B),
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          elevation: 0,
        ),
        child: icon == null
            ? Text(
                label,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _SkipButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: OutlinedButton.icon(
        key: const ValueKey('skip-button'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFD94F4F),
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          side: const BorderSide(color: Color(0xFFFF6B6B), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.skip_next_rounded, size: 24),
        label: const Text(
          'تخطي',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  final bool isMinor;
  final bool adultOnlyCatalog;
  final ValueChanged<bool> onAdultOnlyCatalogChanged;
  final CategorySettings categorySettings;
  final ValueChanged<ItemCategory> onToggleCategory;
  final int timerMinutes;
  final ValueChanged<int> onAdjustTimer;
  final AdRemovalService adRemovalService;
  final DemoAccessSession demoAccessSession;
  final VoidCallback? onPrivacyOptions;
  final VoidCallback onPrivacyPolicy;
  final VoidCallback onAbout;
  final VoidCallback? onContactUs;
  final VoidCallback onClose;

  const _SettingsSheet({
    required this.isMinor,
    required this.adultOnlyCatalog,
    required this.onAdultOnlyCatalogChanged,
    required this.categorySettings,
    required this.onToggleCategory,
    required this.timerMinutes,
    required this.onAdjustTimer,
    required this.adRemovalService,
    required this.demoAccessSession,
    required this.onPrivacyOptions,
    required this.onPrivacyPolicy,
    required this.onAbout,
    required this.onContactUs,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('settings-scroll-view'),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              children: [
                const Text(
                  'اختر الفئات',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF6B6B),
                  ),
                ),
                const SizedBox(height: 20),
                _CategoryToggle(
                  category: ItemCategory.movies,
                  enabled: categorySettings.movies,
                  onTap: () => onToggleCategory(ItemCategory.movies),
                ),
                const SizedBox(height: 10),
                _CategoryToggle(
                  category: ItemCategory.series,
                  enabled: categorySettings.series,
                  onTap: () => onToggleCategory(ItemCategory.series),
                ),
                if (!isMinor) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile.adaptive(
                      key: const ValueKey('adult-only-catalog-switch'),
                      value: adultOnlyCatalog,
                      onChanged: onAdultOnlyCatalogChanged,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      title: const Text(
                        'الكتالوج الكامل (للبالغين فقط)',
                        textAlign: TextAlign.right,
                      ),
                      subtitle: const Text(
                        'استخدمه فقط إذا لم يكن أطفال يشاركون أو يشاهدون الشاشة.',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _TimerSection(
                  timerMinutes: timerMinutes,
                  onAdjustTimer: onAdjustTimer,
                ),
                const SizedBox(height: 12),
                if (!isMinor)
                  _AdRemovalSection(
                    service: adRemovalService,
                    demoActive: demoAccessSession.isActive,
                  ),
                if (!isMinor && demoAccessSession.isConfigured) ...[
                  const SizedBox(height: 12),
                  _DemoAccessSection(session: demoAccessSession),
                ],
                if (onPrivacyOptions != null) ...[
                  const SizedBox(height: 12),
                  _PrivacyOptionsButton(onPressed: onPrivacyOptions!),
                ],
                const SizedBox(height: 12),
                _PrivacyPolicyButton(onPressed: onPrivacyPolicy),
                const SizedBox(height: 12),
                _AboutButton(onPressed: onAbout),
                if (onContactUs != null) ...[
                  const SizedBox(height: 8),
                  _ContactButton(onPressed: onContactUs!),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4A90E2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'إغلاق',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryToggle extends StatelessWidget {
  final ItemCategory category;
  final bool enabled;
  final VoidCallback onTap;

  const _CategoryToggle({
    required this.category,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled ? const Color(0xFFFF6B6B) : const Color(0xFFEEEEEE),
            width: 2,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              enabled ? Icons.check_circle : Icons.circle_outlined,
              size: 24,
              color: enabled
                  ? const Color(0xFFFF6B6B)
                  : const Color(0xFF888888),
            ),
            Row(
              children: [
                Text(
                  category.toggleLabel,
                  style: TextStyle(
                    fontSize: 18,
                    color: enabled
                        ? const Color(0xFFFF6B6B)
                        : const Color(0xFF666666),
                  ),
                ),
                const SizedBox(width: 8),
                CategoryIcon(
                  category: category,
                  size: 32,
                  color: enabled
                      ? const Color(0xFFFF6B6B)
                      : const Color(0xFF888888),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerSection extends StatelessWidget {
  final int timerMinutes;
  final ValueChanged<int> onAdjustTimer;

  const _TimerSection({
    required this.timerMinutes,
    required this.onAdjustTimer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E7FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'مدة المؤقت (بالدقائق)',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4A90E2),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE0E7FF)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StepperButton(
                  icon: Icons.add,
                  onPressed: () => onAdjustTimer(_timerStepMinutes),
                ),
                Text(
                  '$timerMinutes',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A90E2),
                  ),
                ),
                _StepperButton(
                  icon: Icons.remove,
                  onPressed: timerMinutes == _timerMinMinutes
                      ? null
                      : () => onAdjustTimer(-_timerStepMinutes),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'سيبدأ العد التنازلي من القيمة المحددة عند اختيار عنصر جديد.',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7A99),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onPressed == null
          ? const Color(0xFFA9B8D9)
          : const Color(0xFF4A90E2),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _AdRemovalSection extends StatelessWidget {
  final AdRemovalService service;
  final bool demoActive;

  const _AdRemovalSection({required this.service, required this.demoActive});

  @override
  Widget build(BuildContext context) {
    final product = service.product;
    final previewing = demoActive && !service.isAdFree;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: service.isAdFree
            ? const Color(0xFFF1FBF5)
            : previewing
            ? const Color(0xFFF5F9FF)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: service.isAdFree
              ? const Color(0xFF8BD6A9)
              : previewing
              ? const Color(0xFFB9D8F5)
              : const Color(0xFFFFD6D6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: TextDirection.rtl,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: service.isAdFree
                      ? const Color(0xFFDDF5E7)
                      : previewing
                      ? const Color(0xFFEAF4FF)
                      : const Color(0xFFFFEBEB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  service.isAdFree
                      ? Icons.verified_outlined
                      : previewing
                      ? Icons.visibility_outlined
                      : Icons.block_outlined,
                  size: 22,
                  color: service.isAdFree
                      ? const Color(0xFF278C50)
                      : previewing
                      ? const Color(0xFF245B93)
                      : const Color(0xFFFF6B6B),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.isAdFree
                          ? 'تمت إزالة الإعلانات'
                          : previewing
                          ? 'عرض توضيحي: بدون إعلانات'
                          : 'تطبيق بدون إعلانات',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: service.isAdFree
                            ? const Color(0xFF278C50)
                            : previewing
                            ? const Color(0xFF245B93)
                            : const Color(0xFF352A2A),
                      ),
                    ),
                    if (!service.isAdFree)
                      Text(
                        previewing
                            ? 'مؤقت لهذه الجلسة، وليس شراءً'
                            : 'دفعة واحدة',
                        style: TextStyle(
                          fontSize: 12,
                          color: previewing
                              ? const Color(0xFF526477)
                              : const Color(0xFF8B7777),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (!service.isAdFree && !previewing) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: _screenshotMode
                    ? () {}
                    : service.canPurchase
                    ? service.purchase
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B6B),
                  disabledBackgroundColor: const Color(0xFFFFE5E5),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xFFB76B6B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: service.isPending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        product == null
                            ? 'إزالة الإعلانات'
                            : 'إزالة الإعلانات — ${product.price}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            TextButton(
              onPressed: service.isStoreAvailable && !service.isPending
                  ? service.restore
                  : null,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF4A90E2),
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: const Text(
                'استعادة شراء سابق',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
          if (service.message != null)
            Text(
              service.message!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
            ),
        ],
      ),
    );
  }
}

class _DemoAccessSection extends StatefulWidget {
  const _DemoAccessSection({required this.session});

  final DemoAccessSession session;

  @override
  State<_DemoAccessSection> createState() => _DemoAccessSectionState();
}

class _DemoAccessSectionState extends State<_DemoAccessSection> {
  final TextEditingController _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _activate() {
    final accepted = widget.session.activate(_codeController.text);
    if (!mounted) return;
    setState(() {
      _error = accepted ? null : 'الرمز غير صحيح. تحقق منه وحاول مرة أخرى.';
      if (accepted) _codeController.clear();
    });
    if (accepted) FocusScope.of(context).unfocus();
  }

  void _deactivate() {
    widget.session.deactivate();
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.session.isActive;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB9D8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'رمز العرض التوضيحي',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF245B93),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            active
                ? 'وضع العرض بدون إعلانات مفعّل لهذه الجلسة فقط. لا يُسجّل عملية شراء ولا يغيّر ملكية إزالة الإعلانات.'
                : 'أدخل رمز العرض لمراجعة تجربة اللعب بدون إعلانات خلال هذه الجلسة فقط. لا يتم تنفيذ عملية شراء.',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF526477),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (active)
            OutlinedButton(
              key: const ValueKey('demo-code-deactivate'),
              onPressed: _deactivate,
              child: const Text('إنهاء وضع العرض'),
            )
          else ...[
            TextField(
              key: const ValueKey('demo-code-input'),
              controller: _codeController,
              textDirection: TextDirection.ltr,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                LengthLimitingTextInputFormatter(32),
              ],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _activate(),
              decoration: InputDecoration(
                labelText: 'رمز العرض',
                errorText: _error,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('demo-code-activate'),
              onPressed: _activate,
              child: const Text('تفعيل وضع العرض'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrivacyOptionsButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _PrivacyOptionsButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.privacy_tip_outlined, size: 18),
      label: const Text(
        'خيارات الخصوصية',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF4A90E2),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _PrivacyPolicyButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _PrivacyPolicyButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.policy_outlined, size: 18),
      label: const Text(
        'سياسة الخصوصية',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF4A90E2),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _AboutButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AboutButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.info_outline, size: 18),
      label: const Text(
        'حول التطبيق',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF4A90E2),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _ContactButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7FAFF),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFD7E4FF)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bug_report_outlined,
                size: 18,
                color: Color(0xFF4A90E2),
              ),
              SizedBox(width: 8),
              Text(
                'الإبلاغ عن مشكلة',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4A90E2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
