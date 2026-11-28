import 'package:bedoon_kalaam/services/legacy_age_flag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy age flag is removed without touching purchase state', () async {
    SharedPreferences.setMockInitialValues({
      LegacyAgeFlag.profileKey: true,
      'owns_remove_ads': true,
    });

    await LegacyAgeFlag.clear();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey(LegacyAgeFlag.profileKey), isFalse);
    expect(preferences.getBool('owns_remove_ads'), isTrue);
  });
}
