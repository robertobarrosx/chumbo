part of 'choreography.dart';

/// The one question on the house, once it has been answered, and the table it came
/// between: `flow_treat.dart`.
extension TreatScenes on Choreography {
  /// Right, and the house pays: every candle of the table is lit. Wrong, and it takes the
  /// two that were left.
  Future<void> treatOver(bool right) => houseOver(right);

  /// The light comes back over the table where these two had been fighting, with [candles]
  /// for each. Nobody is left in the dark this time, unless [dark] says which side is.
  Future<void> treatLeaves(Mood mood, int candles, {int? dark}) async {
    s
      ..cups.clear()
      ..mood = mood
      ..setCandles(candles);
    for (final (side, row) in s.candles.indexed) {
      for (final c in row) {
        side == dark ? s.snuff(c) : s.light(c);
      }
    }
    await s.wait(.4);
  }
}
