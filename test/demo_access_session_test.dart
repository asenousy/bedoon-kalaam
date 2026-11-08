import 'package:bedoon_kalaam/services/demo_access_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the code enables a reusable session-only preview', () async {
    SharedPreferences.setMockInitialValues({'owns_remove_ads': false});
    final session = DemoAccessSession(reviewCode: 'ABC234DEF567GHI890JK');
    var notifications = 0;
    session.addListener(() => notifications++);

    expect(session.isActive, isFalse);
    expect(session.activate('wrong-code'), isFalse);
    expect(session.isActive, isFalse);
    expect(notifications, 0);

    expect(session.activate(' abc234def567ghi890jk '), isTrue);
    expect(session.isActive, isTrue);
    expect(notifications, 1);
    expect(
      (await SharedPreferences.getInstance()).getBool('owns_remove_ads'),
      isFalse,
    );

    session.deactivate();
    expect(session.isActive, isFalse);
    expect(notifications, 2);
    expect(session.activate('ABC234DEF567GHI890JK'), isTrue);
    expect(session.isActive, isTrue);
    session.dispose();

    final nextSession = DemoAccessSession(reviewCode: 'ABC234DEF567GHI890JK');
    expect(nextSession.isActive, isFalse);
    nextSession.dispose();
  });

  test('an unconfigured build cannot enable preview', () {
    final session = DemoAccessSession(reviewCode: '');

    expect(session.isConfigured, isFalse);
    expect(session.activate('ANYCODE123456789012'), isFalse);
    expect(session.isActive, isFalse);
    session.dispose();
  });
}
