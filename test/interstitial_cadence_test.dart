import 'package:bedoon_kalaam/services/interstitial_cadence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('four completed rounds make an interstitial due', () {
    final cadence = InterstitialCadence();

    for (var round = 0; round < 3; round++) {
      cadence.recordCompletedRound();
      expect(cadence.isDue, isFalse);
    }

    cadence.recordCompletedRound();
    expect(cadence.isDue, isTrue);
  });

  test('sixteen skips have the same weight as four completed rounds', () {
    final cadence = InterstitialCadence();

    for (var skip = 0; skip < 15; skip++) {
      cadence.recordSkip();
      expect(cadence.isDue, isFalse);
    }

    cadence.recordSkip();
    expect(cadence.isDue, isTrue);
  });

  test('rounds and skips combine, then restart after an ad', () {
    final cadence = InterstitialCadence();

    cadence.recordCompletedRound();
    cadence.recordCompletedRound();
    for (var skip = 0; skip < 7; skip++) {
      cadence.recordSkip();
    }
    expect(cadence.isDue, isFalse);

    cadence.recordSkip();
    expect(cadence.isDue, isTrue);

    cadence.reset();
    expect(cadence.isDue, isFalse);
    cadence.recordCompletedRound();
    expect(cadence.isDue, isFalse);
  });
}
