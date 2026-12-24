part of 'rules.dart';

/// `bluff`: one person loads a single shell in secret and gives their word;
/// the other faces it or returns it.
mixin _Bluff on _Board {
  /// Blanks faced in a row before the house cuts the barrel.
  static const calmLimit = 3;

  /// Who loads in this exchange. Roles swap after every one.
  int loader = 0;
  int get receiver => 1 - loader;

  /// Blanks faced in a row since someone last lost a candle.
  int calm = 0;

  /// The word given in this exchange.
  Shell? said;

  /// Every exchange of the round, oldest first.
  final List<BluffResult> bluffLog = [];

  Shell _secret = Shell.blank;

  void _startBluff(int first) {
    loader = first;
    calm = 0;
    said = null;
    bluffLog.clear();
    items[0][0] = items[1][0] = Item.saw;
  }

  /// Opens an exchange with a shell drawn at random, which hides how many
  /// times the loader then swaps it.
  BluffStart bluffBegin() {
    assert(phase == MatchPhase.idle && !roundOver);
    _secret = rng.nextBool() ? Shell.live : Shell.blank;
    said = null;
    sawed = calm >= calmLimit;
    phase = MatchPhase.load;
    turn = loader;
    return BluffStart(loader, sawedByHouse: sawed);
  }

  void bluffToggle() {
    assert(phase == MatchPhase.load);
    _secret = _secret == Shell.live ? Shell.blank : Shell.live;
  }

  /// The shell of this exchange, if [p] may see it: only the loader ever may.
  Shell? secretFor(int p) =>
      p == loader && (phase == MatchPhase.load || phase == MatchPhase.answer) ? _secret : null;

  /// The loader gives their [word], which locks the shell.
  void bluffSay(Shell word) {
    assert(phase == MatchPhase.load);
    said = word;
    phase = MatchPhase.answer;
    turn = receiver;
  }

  /// The loader ran out of time without a word, and pays for it.
  BluffResult bluffMute() {
    assert(phase == MatchPhase.load);
    final who = loader, damage = _hurt(who, doubled ? 2 : 1, FinalBlow.silence);
    _note(Deed.silence, who, amount: damage, forced: true);
    return _endExchange(
      BluffResult(loader: who, secret: _secret, loser: who, damage: damage, bySilence: true, killed: roundOver),
    );
  }

  /// The receiver answers: [face] aims at themselves, otherwise at the loader.
  /// Returning a blank costs the receiver, not the loader.
  BluffResult bluffAnswer({required bool face, bool forced = false}) {
    assert(phase == MatchPhase.answer);
    final me = receiver, live = _secret == Shell.live, strong = doubled;
    final target = face ? me : loader;
    final loser = live ? target : (face ? null : me);
    final how = !live
        ? FinalBlow.fear
        : forced
        ? FinalBlow.timeout
        : (face ? FinalBlow.self : FinalBlow.rival);
    final damage = loser == null ? 0 : _hurt(loser, strong ? 2 : 1, how);
    shotsFired[me]++;
    if (face && !live) selfBlanks[me]++;
    if (loser != null) damageDealt[1 - loser] += damage;
    final result = BluffResult(
      loader: loader,
      shot: ShotResult(
        shell: _secret,
        shooter: me,
        target: target,
        damage: live ? damage : 0,
        wasSawed: strong,
        killed: live && roundOver,
        turnPassed: false,
        cuffsBroke: false,
        forced: forced,
      ),
      secret: _secret,
      said: said,
      faced: face,
      loser: loser,
      damage: damage,
      byFear: !live && !face,
      killed: roundOver,
    );
    _note(Deed.word, loader, shell: said, lied: result.lied!, stuck: result.stuck);
    _note(
      Deed.shot,
      me,
      target: target,
      shell: _secret,
      amount: live ? damage : 0,
      credit: live ? 1 - target : null,
      forced: forced,
    );
    if (result.byFear) _note(Deed.fear, me, amount: damage, credit: loader);
    return _endExchange(result);
  }

  BluffResult _endExchange(BluffResult r) {
    calm = r.loser == null ? calm + 1 : 0;
    sawed = false;
    said = null;
    phase = MatchPhase.idle;
    turn = loader = receiver;
    bluffLog.add(r);
    return r;
  }
}
