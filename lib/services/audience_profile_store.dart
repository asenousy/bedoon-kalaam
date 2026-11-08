import 'package:shared_preferences/shared_preferences.dart';

/// The day of birth is unknown, so the eighteenth birthday month stays in
/// the protected audience until the following month.
class AudienceClassification {
  AudienceClassification._();

  static bool? isMinorForBirthMonth({
    required int? year,
    required int? month,
    required DateTime today,
  }) {
    if (year == null || month == null || month < 1 || month > 12) return null;
    if (year < 1900 || year > today.year) return null;
    if (year == today.year && month > today.month) return null;

    final adultBirthYear = today.year - 18;
    if (year > adultBirthYear) return true;
    if (year < adultBirthYear) return false;
    return month >= today.month;
  }
}

/// Stores only the result of the neutral age screen, never a birth date.
class AudienceProfileStore {
  const AudienceProfileStore();

  static const profileKey = 'audience_under_18';

  Future<bool?> readIsMinor() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(profileKey);
  }

  Future<void> saveIsMinor(bool isMinor) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(profileKey, isMinor);
    if (!saved) throw StateError('Unable to save audience classification');
  }
}
