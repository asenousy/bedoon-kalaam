// Basic smoke test for the Bedoon Kalaam app.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:bedoon_kalaam/main.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/screens/home_screen.dart';

void main() {
  testWidgets('Home screen starts with Ready and hides Skip', (tester) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    expect(find.text('هل أنت جاهز؟'), findsNothing);
    expect(find.byKey(const ValueKey('ready-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('skip-button')), findsNothing);
    expect(find.text('اقتراح آخر'), findsNothing);
  });

  testWidgets('A new title waits for the player before starting the timer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialItems: [
            Item('أ', ItemCategory.movies),
            Item('ب', ItemCategory.movies),
          ],
        ),
      ),
    );
    await tester.pump();

    final readyButton = find.byKey(const ValueKey('ready-button'));
    final skipButton = find.byKey(const ValueKey('skip-button'));
    final settingsIcon = find.byIcon(Icons.settings_outlined);

    expect(skipButton, findsNothing);

    await tester.tap(readyButton);
    await tester.pump();
    expect(tester.takeException(), isNull);

    expect(skipButton, findsOneWidget);
    expect(
      tester.getCenter(skipButton).dx,
      greaterThan(tester.getCenter(settingsIcon).dx),
    );

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    final firstTitle = find.text('أ').evaluate().isNotEmpty ? 'أ' : 'ب';

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('2:00'), findsOneWidget);

    await tester.tap(skipButton);
    await tester.pump();
    expect(tester.takeException(), isNull);

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    expect(find.text(firstTitle), findsNothing);

    await tester.tap(find.text('جاهز'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    expect(find.text('1:59'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('جاهز'), findsNothing);
    expect(find.text('اقتراح آخر'), findsNothing);

    await tester.tap(skipButton);
    await tester.pump();

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
  });

  testWidgets('An active round pauses in the background and resumes', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialItems: [Item('فيلم تجريبي', ItemCategory.movies)],
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:59'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('1:59'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:58'), findsOneWidget);
  });

  testWidgets('Settings offers ad removal and purchase restoration', (
    tester,
  ) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);
    expect(find.text('استعادة شراء سابق'), findsOneWidget);
  });

  testWidgets('Privacy policy is always accessible from settings', (
    tester,
  ) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    final policyButton = find.text('سياسة الخصوصية');
    await tester.ensureVisible(policyButton);
    await tester.tap(policyButton);
    await tester.pumpAndSettle();

    expect(find.text('سياسة الخصوصية لتطبيق «بدون كلام»'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy Policy for Bedoon Kalaam'), findsOneWidget);
  });

  testWidgets('Settings scrolls on a short screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    final settingsScrollView = find.byKey(
      const ValueKey('settings-scroll-view'),
    );
    final scrollable = find.descendant(
      of: settingsScrollView,
      matching: find.byType(Scrollable),
    );

    expect(scrollable, findsOneWidget);
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);

    await tester.drag(settingsScrollView, const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
  });
}
