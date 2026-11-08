import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import '../screens/privacy_policy_screen.dart';
import '../services/audience_profile_store.dart';
import 'birth_month_year_form.dart';

/// Classifies the player before the game or any ad service can start.
class AudienceGate extends StatefulWidget {
  const AudienceGate({
    super.key,
    this.profileStore = const AudienceProfileStore(),
  });

  final AudienceProfileStore profileStore;

  @override
  State<AudienceGate> createState() => _AudienceGateState();
}

class _AudienceGateState extends State<AudienceGate> {
  bool _loading = true;
  bool? _isMinor;

  @override
  void initState() {
    super.initState();
    _loadClassification();
  }

  Future<void> _loadClassification() async {
    try {
      final isMinor = await widget.profileStore.readIsMinor();
      if (!mounted) return;
      setState(() {
        _isMinor = isMinor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _saveIsMinor(bool isMinor) async {
    await widget.profileStore.saveIsMinor(isMinor);
    if (!mounted) return;
    setState(() => _isMinor = isMinor);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_isMinor case final isMinor?) {
      return HomeScreen(isMinor: isMinor);
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BirthMonthYearForm(
                    title: 'قبل أن نبدأ',
                    description:
                        'أدخل شهر وسنة ميلادك لتقديم محتوى مناسب لعمرك. لن نحفظ تاريخ ميلادك.',
                    onClassified: _saveIsMinor,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const PrivacyPolicyScreen(),
                      ),
                    ),
                    child: const Text('سياسة الخصوصية'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
