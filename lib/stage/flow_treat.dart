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

  /// What that table teaches is taught here every time: whoever put the phone away in the
  /// middle of it has half a lesson. And it is all forgotten once it is over: whoever opens
  /// the letter one day learns it again, at a table of their own.
  void _unlearn() => hints.removeAll([for (final d in const [Dica.casa, Dica.casaLeva, Dica.casaOlho, Dica.casaSilencio]) d.name]);

  /// Of what whoever lost is [owing] to the other person, the house does not pay a crumb.
  Future<void> _treat({String? owing}) async {
    final played = match, spoke = voice, glass = stage.decals.where(LetterScenes.broken).toList();
    _unlearn();
    // Somebody may have asked for a pause during the last shot, and here there is no turn to
    // wait for.
    if (_pauseWanted) _applyPause();
    // What the table has just said of the match is heard out first. Behind it in the queue the
    // offer would be gone with all the rest as soon as the table turns.
    await stage.wait(reading(0, 3.6));
    // It is an offer, and not small talk: a table that was told to keep quiet makes it too,
    // also with a finger still on the trigger.
    final offer = voice.dizer(Fala.cortesia);
    _put(offer.texto, offer.para, weight: Core._heard, needs: offer.tempo, hold: offer.tempo + Core.linger);
    await stage.wait(offer.tempo);
    // It is another table for as long as it lasts, with its own candles and its own words.
    match = Match(GameMode.house, rng: rng, record: false, treat: true)..startRound(first: rng.nextInt(2));
    voice = VozDaMesa(names, casa: true);
    _hush();
    set(() {
      treating = true;
      roundWinner = null;
    });
    stage.lampBase = 1;
    show.rest = restAngle(sideOf(match.turn));
    await _tableOf(match.mode, whole: true);
    await show.lightCandles(match.maxLives, seconds: .7);
    await show.houseSits(match.flames);
    while (!match.roundOver) {
      await _question();
    }
    if (_pauseWanted) _applyPause();
    final right = match.flames <= 0;
    treated = right;
    _unlearn();
    onHint?.call();
    onTreat?.call(right);
    final over = show.treatOver(right);
    speak(voice.dizer(right ? Fala.cortesiaPaga : Fala.cortesiaCobra, vars: {if (owing != null) ...{'caso': 'fiado', 'aposta': owing, 'perdedor': names[1 - played.matchWinner]}}), hold: 2.6);
    await over;
    match = played;
    voice = spoke;
    set(() {
      treating = false;
      roundWinner = played.matchWinner;
    });
    // The night goes on where it was, over whatever is still being said.
    audio.tableMusic(played.mode.name);
    ringSays(played.mode);
    // Whoever goes back into the dark finds it as it was, glass and all. What the house has
    // broken stays at its own table.
    if (!right) {
      stage.wait(.24).then((_) => stage.decals
        ..removeWhere(LetterScenes.broken)
        ..addAll(glass));
    }
    await show.treatLeaves(Mood.of(played.mode), played.maxLives, dark: right ? null : sideOf(1 - played.matchWinner));
  }

  /// The light goes, and comes back over the table of [mode], brass and all. With [whole],
  /// as if nobody had been left in the dark before.
  Future<void> _tableOf(GameMode mode, {bool whole = false}) async {
    audio.tableMusic(mode.name);
    final mood = Mood.of(mode), turns = show.tableTurns(mood, whole: whole);
    // The words on the brass change in the dark, along with the table.
    while (stage.mood != mood) {
      await stage.wait(.02);
    }
    ringSays(mode);
    await turns;
  }

  /// What the ring of [mode] has to say while no bar has its owners: where both win or
  /// nobody does, it cannot be that only one of them gets up.
  void ringSays(GameMode mode) {
    if (mode == GameMode.house) {
      stage.plate ??= Rotulo.osDoisOuNinguem;
    } else if (stage.plate == Rotulo.osDoisOuNinguem) {
      stage.plate = null;
    }
  }
}
