/// Tracks play between interstitial ads in quarter-round units.
///
/// A completed timed round adds four units and a skipped title adds one.
class InterstitialCadence {
  static const _unitsPerCompletedRound = 4;
  static const _unitsPerInterstitial = 4 * _unitsPerCompletedRound;

  int _units = 0;

  bool get isDue => _units >= _unitsPerInterstitial;

  void recordCompletedRound() => _units += _unitsPerCompletedRound;

  void recordSkip() => _units++;

  void reset() => _units = 0;
}
