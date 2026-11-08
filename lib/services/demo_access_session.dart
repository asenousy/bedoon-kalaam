import 'package:flutter/foundation.dart';

/// A temporary, clearly labeled preview of the ad-free experience.
///
/// This state belongs only to the current app session. It never writes to
/// purchase storage or changes the store-verified remove_ads entitlement.
class DemoAccessSession extends ChangeNotifier {
  DemoAccessSession({String? reviewCode})
    : _reviewCode =
          (reviewCode ?? const String.fromEnvironment('REVIEW_ACCESS_CODE'))
              .trim()
              .toUpperCase();

  final String _reviewCode;
  bool _isActive = false;

  bool get isConfigured => _reviewCode.isNotEmpty;
  bool get isActive => _isActive;

  bool activate(String enteredCode) {
    if (_isActive) return true;
    if (!isConfigured || enteredCode.trim().toUpperCase() != _reviewCode) {
      return false;
    }
    _isActive = true;
    notifyListeners();
    return true;
  }

  void deactivate() {
    if (!_isActive) return;
    _isActive = false;
    notifyListeners();
  }
}
