// Basic smoke test for the Bedoon Kalaam app.

import 'package:flutter_test/flutter_test.dart';

import 'package:bedoon_kalaam/main.dart';

void main() {
  testWidgets('Home screen shows placeholder and suggestion button', (tester) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    expect(find.text('اضغط على الزر للحصول على اقتراح'), findsOneWidget);
    expect(find.text('اقتراح آخر'), findsOneWidget);
  });
}
