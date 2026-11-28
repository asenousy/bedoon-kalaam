import 'package:shared_preferences/shared_preferences.dart';

/// Removes the age classification stored by versions with a startup age screen.
class LegacyAgeFlag {
  LegacyAgeFlag._();

  static const profileKey = 'audience_under_18';

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(profileKey);
  }
}
