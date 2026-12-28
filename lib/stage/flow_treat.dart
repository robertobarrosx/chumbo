part of 'director.dart';

/// One question on the house (`docs/FOLHINHA.md`, section 1).
///
/// Two people have just fought to the last candle, and before the bill comes the table
/// asks them, for once, to be on the same side: a candle each, one blue flame, two shells.
/// If the right person steps in, whoever lost does not pay. Nothing is written in the
/// score of anybody. It happens once in the life of a phone, on its first night, long
/// before the letter that brings that table for good.
mixin Treat on Core, Duo, Turns, House {
  /// Whether the match that has just ended is one to be followed by it.
  bool Function()? treats;

  /// It has been answered, right or wrong.
  void Function(bool right)? onTreat;

  /// How it was answered, for the bill to say. Null when nobody was asked.
  bool? treated;

  /// The pair, while they are at it, sits at another table.
  bool treating = false;

  Future<void> _treat() async {
    final played = match, spoke = voice, first = !hints.contains(Dica.casa.name);
    speak(voice.dizer(Fala.cortesia), hold: 2.6);
    await stage.wait(reading(1.4, 3.6));
    // It is another table for as long as it lasts, with its own candles and its own words.
    match = Match(GameMode.house, rng: rng, record: false, treat: true)..startRound(first: rng.nextInt(2));
    voice = VozDaMesa(names, casa: true);
    _hush();
    set(() {
      treating = true;
      roundWinner = null;
    });
    audio.tableMusic(match.mode.name);
    await show.tableTurns(Mood.of(match.mode));
    await show.lightCandles(match.maxLives, seconds: .7);
    await show.houseSits(match.flames);
    while (!match.roundOver) {
      await _question();
    }
    final right = match.flames <= 0;
    treated = right;
    onTreat?.call(right);
    // Whoever opens the letter one day learns it all again, at a table of their own.
    if (first) hints.removeAll([for (final d in const [Dica.casa, Dica.casaOlho, Dica.casaSilencio]) d.name]);
    final over = show.treatOver(right);
    speak(voice.dizer(right ? Fala.cortesiaPaga : Fala.cortesiaCobra), hold: 2.6);
    await over;
    match = played;
    voice = spoke;
    set(() {
      treating = false;
      roundWinner = played.matchWinner;
    });
    // The night goes on where it was, over whatever is still being said.
    audio.tableMusic(played.mode.name);
    await show.treatLeaves(Mood.of(played.mode), played.maxLives, dark: right ? null : sideOf(1 - played.matchWinner));
  }
}
