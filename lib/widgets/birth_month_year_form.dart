import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/audience_profile_store.dart';

/// Neutral month/year entry shared by first launch and adult-only sessions.
/// The values live only in widget state and are never passed to storage.
class BirthMonthYearForm extends StatefulWidget {
  const BirthMonthYearForm({
    super.key,
    required this.title,
    required this.description,
    required this.onClassified,
    this.keyPrefix = '',
  });

  final String title;
  final String description;
  final Future<void> Function(bool isMinor) onClassified;
  final String keyPrefix;

  @override
  State<BirthMonthYearForm> createState() => _BirthMonthYearFormState();
}

class _BirthMonthYearFormState extends State<BirthMonthYearForm> {
  int? _birthMonth;
  final TextEditingController _yearController = TextEditingController();
  bool _submitting = false;
  String? _error;

  static const _months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  int? _enteredYear() {
    final digits = StringBuffer();
    for (final codePoint in _yearController.text.trim().runes) {
      if (codePoint >= 0x30 && codePoint <= 0x39) {
        digits.writeCharCode(codePoint);
      } else if (codePoint >= 0x660 && codePoint <= 0x669) {
        digits.writeCharCode(codePoint - 0x660 + 0x30);
      } else if (codePoint >= 0x6F0 && codePoint <= 0x6F9) {
        digits.writeCharCode(codePoint - 0x6F0 + 0x30);
      } else {
        return null;
      }
    }
    return int.tryParse(digits.toString());
  }

  Future<void> _submit() async {
    final isMinor = AudienceClassification.isMinorForBirthMonth(
      year: _enteredYear(),
      month: _birthMonth,
      today: DateTime.now(),
    );
    if (isMinor == null) {
      setState(() => _error = 'اختر شهر وسنة ميلاد صحيحين.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onClassified(isMinor);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر المتابعة. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Text(
          widget.description,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 28),
        DropdownButtonFormField<int>(
          key: ValueKey('${widget.keyPrefix}birth-month'),
          initialValue: _birthMonth,
          decoration: const InputDecoration(
            labelText: 'شهر الميلاد',
            border: OutlineInputBorder(),
          ),
          items: [
            for (var index = 0; index < _months.length; index++)
              DropdownMenuItem(value: index + 1, child: Text(_months[index])),
          ],
          onChanged: _submitting
              ? null
              : (month) => setState(() {
                  _birthMonth = month;
                  _error = null;
                }),
        ),
        const SizedBox(height: 16),
        TextField(
          key: ValueKey('${widget.keyPrefix}birth-year'),
          controller: _yearController,
          enabled: !_submitting,
          keyboardType: TextInputType.number,
          maxLength: 4,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
          ],
          decoration: const InputDecoration(
            labelText: 'سنة الميلاد',
            border: OutlineInputBorder(),
            counterText: '',
          ),
          onChanged: (_) => setState(() => _error = null),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          key: ValueKey('${widget.keyPrefix}age-continue'),
          onPressed: _submitting ? null : _submit,
          child: const Text('متابعة'),
        ),
      ],
    );
  }
}
