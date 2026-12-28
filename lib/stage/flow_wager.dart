part of 'director.dart';

/// `wager`: how many triggers in a row would you take?
mixin Wager on Bluff {
  Future<void> wagerRound() async {
    while (!match.roundOver) {
      await _auction();
    }
  }

  Future<void> _auction() async {
    final info = match.load(), n = info.shown.length;
    set(() {
      bidPlaque = pullsLeft = null;
      pick = 1;
    });
    await mindFinale();
    stage.lampBase = lampRest;
    audio.tension(match.finale ? 1 : (match.lives.contains(1) ? .7 : .25));
    show.shade(sideOf(match.turn), depth: .15);
    await show.showShells(info.shown);
    set(() => count = (live: info.live, total: n));
    await stage.wait(1.3);
    set(() => count = null);
    await show.loadInTheDark(sideOf(match.turn));
    await show.laySlips(n);

    await _bothLook();
    match.wagerOpen();
    show.shade(sideOf(match.turn));

    // Bids.
    while (match.phase == MatchPhase.bid) {
      final who = match.turn;
      show.shade(sideOf(who));
      set(() => pick = min(match.minBid, match.maxBid));
      final m = await ask(Phase.bid, who, fuse: match.fuseSeconds.toDouble());
      final n = switch (m) {
        Raise(:final n) => n,
        Doubt() => 0,
        _ => match.bid == 0 ? 1 : 0,
      };
      if (n > 0) {
        await _raise(who, n, late: m is TimeUp);
      } else {
        await _doubt(who, late: m is TimeUp);
      }
    }

    // Triggers.
    final brave = match.turn, side = sideOf(brave), promised = match.bid;
    set(() => pullsLeft = match.pullsLeft);
    await show.pointAt(side);
    ShotResult? r;
    var at = 0;
    while (match.phase == MatchPhase.pull) {
      final m = await ask(Phase.pull, brave, fuse: match.fuseSeconds.toDouble());
      final fate = decides(brave);
      if (m is TimeUp) {
        _hush();
        await show.whip(side, fate: fate);
      }
      r = match.pull();
      show.rest = aimAngle(side);
      if (r.shell == Shell.live) {
        await show.fireLive(side, heavy: false, damage: r.damage, killed: r.killed, fate: fate, last: _ends(r));
        show.turnSlip(at, Shell.live);
        break;
      }
      show.tighten(at + 1, promised, rest: lampRest);
      await show.fireBlank(side, snap: true, pitch: 1 + at * .07, fate: fate);
      show.turnSlip(at++, Shell.blank);
      set(() => pullsLeft = match.pullsLeft);
      speak(voice.gatilho(match, r), hold: 1.2);
      await show.cycleAimed(Shell.blank);
    }

    // The bidder made it: the live shell goes to who doubted.
    if (match.phase == MatchPhase.payback) {
      say(Fala.aguentou, by: brave, hold: 2);
      await stage.wait(.5);
      final p = match.payback();
      await show.turnOn(sideOf(p.target));
      await show.spit(p.skipped, (i) => show.turnSlip(at + i, Shell.blank));
      // Nobody aims this one, so there is no breath to hold before it.
      audio.brace();
      await stage.wait(.35);
      await show.fireLive(sideOf(p.target), heavy: false, damage: p.damage, killed: p.killed, breath: false, last: _ends(p));
      show.turnSlip(at + p.skipped, Shell.live);
      r = p;
    }
    if (match.roundOver) return;
    speak(voice.gatilho(match, r!), hold: 2);
    await stage.wait(.7);
    show.rest = restAngle(sideOf(match.turn));
    show.eject(Shell.live);
    await show.clearSlips();
    set(() => bidPlaque = pullsLeft = null);
  }

  /// Each person learns one position, both at the same time, or one after the
  /// other when they sit side by side.
  Future<void> _bothLook() async {
    if (_auctions++ == 0 || rng.nextBool()) say(Fala.espiaDupla, hold: 2.4);
    for (final s in seats) {
      s.looked = false;
      _seen[seats.indexOf(s)] = 0;
    }
    final turns = setup.sideBySide ? [match.turn, 1 - match.turn] : [match.turn];
    for (final who in turns) {
      lookingAlone = setup.sideBySide ? who : null;
      await ask(Phase.eyes, who, fuse: MatchPhase.peek.fuse.toDouble());
    }
    lookingAlone = null;
  }

  /// How many times both have looked at the slips of this match.
  int _auctions = 0;

  /// Side by side, only this person may look now.
  int? lookingAlone;
  final _seen = [0.0, 0.0];

  /// [p] has had a proper look at their position.
  bool hasSeen(int p) => _seen[p] >= .4 && !seats[p].eyeHeld;

  Future<void> _raise(int who, int n, {bool late = false}) async {
    // Not every bid is worth a word, but the ones that are get read: there is
    // no room for the paper once the other person has something to decide.
    final worth = late || n == match.maxBid || rng.nextDouble() < (match.bid == 0 ? .6 : .4);
    match.raise(n);
    set(() => bidPlaque = (n: n, by: who));
    audio.play('chips', vol: .7 + n * .05, rate: 1 + n * .02);
    hap.heartbeat(n / 7);
    stage.trauma = .12 + n * .035;
    if (worth) cutIn(voice.lance(match, n, estourou: late), hold: 1.8);
    await stage.wait(reading(.75, 2.3));
  }

  Future<void> _doubt(int who, {bool late = false}) async {
    match.doubt();
    cutIn(voice.duvido(match, estourou: late), hold: 1.8);
    audio.play('word_slam', jitter: 0);
    show.knock(.25, .4);
    await stage.wait(reading(.8, 2.6));
  }

  /// A tap on slip [i] of the tray.
  void choose(int p, int i) {
    if (phase != Phase.bid || p != asked || !open || holds[p] != null) return;
    final n = i + 1;
    if (n < match.minBid || n > match.maxBid) {
      audio.play('ui_blocked', vol: .6);
      return;
    }
    _disarm();
    audio.play('counter', rate: 1 + n * .04);
    hap.tick();
    set(() => pick = n);
  }

  // ------------------------------------------------------------- hooks

  @override
  bool hasEye(int p) => match.mode == GameMode.wager
      ? (phase == Phase.eyes ? (lookingAlone == null || lookingAlone == p) : phase == Phase.bid && !setup.sideBySide)
      : super.hasEye(p);

  @override
  List<(int, Shell)> knownBy(int p) => match.mode == GameMode.wager ? (hasEye(p) ? [match.spotFor(p)] : const []) : super.knownBy(p);

  @override
  (Move, int?)? moveOf(int pad) => switch (phase) {
    Phase.bid when pad == 0 => match.bid > 0 ? (const Doubt(), null) : null,
    Phase.bid => pick >= match.minBid && pick <= match.maxBid ? (Raise(pick), null) : null,
    Phase.pull => (const Pull(), asked),
    _ => super.moveOf(pad),
  };

  @override
  void waited(double dt) {
    super.waited(dt);
    if (phase != Phase.eyes) return;
    // Looked for 400 ms and let go: that is enough for each.
    for (final p in [0, 1]) {
      if (seats[p].eyeOpen) _seen[p] += dt;
    }
    final needed = lookingAlone == null ? const [0, 1] : [lookingAlone!];
    if (needed.every(hasSeen)) _finish(const Seen());
  }
}
