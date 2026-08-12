import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vibration/vibration.dart';

import '../data/item_repository.dart';
import '../models/category_settings.dart';
import '../models/item.dart';
import '../services/ad_removal_service.dart';
import '../services/ad_service.dart';
import '../widgets/adaptive_banner_ad.dart';
import '../widgets/category_icon.dart';

/// google_mobile_ads only supports Android and iOS.
bool get _adsSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

const _timerMinMinutes = 1;
const _timerStepMinutes = 1;
const _suggestionsPerInterstitial = 3;
const _bugReportEmail = 'hanounasoft+bedoon-kalaam@hotmail.com';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  List<Item> _allItems = [];
  Item? _item;
  int _timeLeft = 0;
  int _timerMinutes = 2;
  bool _showSettings = false;
  bool _showTimeUp = false;
  bool _isInterstitialLoading = false;
  bool _isShowingInterstitial = false;
  int _suggestionsSinceInterstitial = 0;
  CategorySettings _categorySettings = const CategorySettings();
  InterstitialAd? _interstitialAd;

  Timer? _countdownTimer;
  late final AnimationController _flashController;
  late final AdRemovalService _adRemovalService;
  final AudioPlayer _timeUpPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _adRemovalService = AdRemovalService()
      ..addListener(_handleAdRemovalChange);
    _loadItems();
    _adRemovalService.initialize();
  }

  Future<void> _loadItems() async {
    final items = await ItemRepository.loadAll();
    if (!mounted) return;
    setState(() => _allItems = items);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _flashController.dispose();
    _timeUpPlayer.dispose();
    _interstitialAd?.dispose();
    _adRemovalService
      ..removeListener(_handleAdRemovalChange)
      ..dispose();
    super.dispose();
  }

  void _handleAdRemovalChange() {
    if (!mounted) return;

    if (_adRemovalService.isAdFree) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _isInterstitialLoading = false;
    }

    setState(() {});

    if (_adRemovalService.isInitialized &&
        !_adRemovalService.isAdFree) {
      _loadInterstitialAd();
    }
  }

  void _loadInterstitialAd() {
    if (!_adsSupported ||
        !_adRemovalService.isInitialized ||
        _adRemovalService.isAdFree ||
        _isInterstitialLoading ||
        _interstitialAd != null) {
      return;
    }

    _isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: AdService.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isInterstitialLoading = false;
          if (!mounted) {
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
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft <= 0) return;
      setState(() => _timeLeft--);
      if (_timeLeft == 0) {
        _onTimeUp();
      }
    });
  }

  Future<void> _onTimeUp() async {
    setState(() => _showTimeUp = true);
    _flashController.repeat(reverse: true);

    try {
      await _timeUpPlayer.stop();
      await _timeUpPlayer.play(AssetSource('sounds/time-up.mp3'));
    } catch (_) {
      // Ignore playback failures (e.g. unsupported platform/simulator audio).
    }

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        Vibration.vibrate(
          pattern: [0, 500, 250, 500, 250, 500],
        );
      }
    } catch (_) {
      // Ignore vibration failures.
    }
  }

  void _stopTimeUpFeedback() {
    _flashController.stop();
    _flashController.value = 0;
    Vibration.cancel();
  }

  void _getRandomItem() {
    _stopTimeUpFeedback();
    _countdownTimer?.cancel();
    setState(() => _showTimeUp = false);

    final enabledItems = _allItems
        .where((item) => _categorySettings.isEnabled(item.category))
        .toList();

    if (enabledItems.isEmpty) return;

    final randomItem = enabledItems[Random().nextInt(enabledItems.length)];

    setState(() {
      _item = randomItem;
      _timeLeft = _timerMinutes * 60;
    });

    _startCountdown();
  }

  void _handleSuggestionRequest() {
    if (_isShowingInterstitial) return;

    if (_adRemovalService.isAdFree) {
      _getRandomItem();
      return;
    }

    _suggestionsSinceInterstitial++;
    final interstitialAd = _interstitialAd;
    final shouldShowInterstitial =
        _suggestionsSinceInterstitial >= _suggestionsPerInterstitial &&
        interstitialAd != null;

    if (!shouldShowInterstitial) {
      _getRandomItem();
      _loadInterstitialAd();
      return;
    }

    _suggestionsSinceInterstitial = 0;
    _interstitialAd = null;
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
        _showAlert('تعذر فتح البريد الإلكتروني', 'تأكد من وجود تطبيق بريد إلكتروني على الجهاز.');
      }
    } catch (_) {
      if (mounted) {
        _showAlert('تعذر فتح البريد الإلكتروني', 'تأكد من وجود تطبيق بريد إلكتروني على الجهاز.');
      }
    }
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            if (_adsSupported &&
                _adRemovalService.isInitialized &&
                !_adRemovalService.isAdFree)
              const Center(
                heightFactor: 1,
                child: AdaptiveBannerAd(),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _SettingsIconButton(
                        onPressed: () => setState(
                          () => _showSettings = !_showSettings,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_timeLeft > 0) ...[
                              Text(
                                _formatTime(_timeLeft),
                                style: const TextStyle(
                                  fontSize: 96,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF777777),
                                  letterSpacing: 3,
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            if (_showTimeUp) ...[
                              _TimeUpBanner(controller: _flashController),
                              const SizedBox(height: 24),
                            ],
                            if (_item != null)
                              _ItemCard(item: _item!)
                            else
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 30),
                                child: Text(
                                  'اضغط على الزر للحصول على اقتراح',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 25, color: Color(0xFF4A90E2)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    _PrimaryButton(
                      label: 'اقتراح آخر',
                      onPressed: _allItems.isEmpty || _isShowingInterstitial
                          ? null
                          : _handleSuggestionRequest,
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
              categorySettings: _categorySettings,
              onToggleCategory: _toggleCategory,
              timerMinutes: _timerMinutes,
              onAdjustTimer: _adjustTimer,
              adRemovalService: _adRemovalService,
              onContactUs: _handleContactUsPress,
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
        icon: const Icon(Icons.settings_outlined, color: Color(0xFF4A90E2), size: 32),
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

  const _PrimaryButton({required this.label, required this.onPressed});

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
          backgroundColor: const Color(0xFFFF6B6B),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 32),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  final CategorySettings categorySettings;
  final ValueChanged<ItemCategory> onToggleCategory;
  final int timerMinutes;
  final ValueChanged<int> onAdjustTimer;
  final AdRemovalService adRemovalService;
  final VoidCallback onContactUs;
  final VoidCallback onClose;

  const _SettingsSheet({
    required this.categorySettings,
    required this.onToggleCategory,
    required this.timerMinutes,
    required this.onAdjustTimer,
    required this.adRemovalService,
    required this.onContactUs,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 20),
              _TimerSection(
                timerMinutes: timerMinutes,
                onAdjustTimer: onAdjustTimer,
              ),
              const SizedBox(height: 12),
              _AdRemovalSection(service: adRemovalService),
              const SizedBox(height: 12),
              _ContactButton(onPressed: onContactUs),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onClose,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A90E2),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إغلاق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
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
              color: enabled ? const Color(0xFFFF6B6B) : const Color(0xFF888888),
            ),
            Row(
              children: [
                Text(
                  category.toggleLabel,
                  style: TextStyle(
                    fontSize: 18,
                    color: enabled ? const Color(0xFFFF6B6B) : const Color(0xFF666666),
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

  const _TimerSection({required this.timerMinutes, required this.onAdjustTimer});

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
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF4A90E2)),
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
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF4A90E2)),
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
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7A99), height: 1.3),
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
      color: onPressed == null ? const Color(0xFFA9B8D9) : const Color(0xFF4A90E2),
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

  const _AdRemovalSection({required this.service});

  @override
  Widget build(BuildContext context) {
    final product = service.product;
    final isReady = service.isInitialized && product != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: service.isAdFree
            ? const Color(0xFFF1FBF5)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: service.isAdFree
              ? const Color(0xFF8BD6A9)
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
                      : const Color(0xFFFFEBEB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  service.isAdFree
                      ? Icons.verified_outlined
                      : Icons.block_outlined,
                  size: 22,
                  color: service.isAdFree
                      ? const Color(0xFF278C50)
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
                          : 'تطبيق بدون إعلانات',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: service.isAdFree
                            ? const Color(0xFF278C50)
                            : const Color(0xFF352A2A),
                      ),
                    ),
                    if (!service.isAdFree)
                      const Text(
                        'دفعة واحدة',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8B7777),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (!service.isAdFree) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: isReady && !service.isPending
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
                            ? 'سيتوفر قريباً'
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
              Icon(Icons.bug_report_outlined, size: 18, color: Color(0xFF4A90E2)),
              SizedBox(width: 8),
              Text(
                'الإبلاغ عن مشكلة',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF4A90E2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
