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

/// Removes the age classification stored by versions with a startup age screen.
class LegacyAudienceProfile {
  LegacyAudienceProfile._();

  static const profileKey = 'audience_under_18';

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(profileKey);
  }
}
