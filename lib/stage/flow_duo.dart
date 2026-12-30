part of 'director.dart';

/// What the watch has to show once nobody counts any more.
class WatchView {
  final WatchResult result;

  /// The hand of each person has stopped: their time can be read.
  final told = [false, false];

  /// Everybody has seen who was closer.
  bool judged = false;
  WatchView(this.result);
}

/// The items for two people: the phone measures, the rules make something of
/// it. `docs/ITENS_DUO.md` has the last word on all four.
mixin Duo on Core {
  /// The contest going on, if any.
  SticksDuel? sticks;
  RopeTug? tug;
  EyesShut? blind;
  ClockDuel? clock;

  /// What the sticks added up to, and what the watch tells, while they can be
  /// read. [adding] is the same sum while it is still being counted on the table.
  SticksResult? sum, adding;
  WatchView? times;

  /// The order to pull, or to count, has just been given.
  bool shout = false;

  /// Two people have their hands on the table: nothing else answers.
  @override
  bool get contest => sticks != null || tug != null || blind != null || clock != null;

  int get _me => match.turn;
  int get _rival => 1 - match.turn;

  /// The house cut the barrel, and it stays that way after a shot.
  bool get _staysCut => match.late || match.law == Law.dobro;

  /// What everybody sees of a shot: fire and what it takes, or a click.
  /// [fate]: a live one would have ended the match, and people knew.
  Future<void> _bang(ShotResult r, {bool? killed, bool fate = false}) {
    final side = sideOf(r.target), vest = r.vest != null, over = killed ?? r.killed;
    if (fate) _dropRules(Dica.values);
    return r.shell == Shell.live
        ? show.fireLive(side, heavy: r.wasSawed, damage: r.damage, killed: over, keepCut: _staysCut, vest: vest, fate: fate, last: over && _ends(r))
        : show.fireBlank(side, keepCut: _staysCut, vest: vest, fate: fate);
  }

  /// Seconds a contest waits for two thumbs. The first time, [d] is still to be read,
  /// and people have to tell each other what it is.
  double _waits(Dica d) => hints.contains(d.name) ? RopeTug.patience : 20;

  /// What nobody came for goes back to the tray, but once for each kind: a table left
  /// alone twice is not a table where people did not understand.
  final _sentBack = <Item>{};
  Future<void> _takesBack() async {
    final (owner, dealt) = match.takeBack();
    await show.dealItems([for (final s in const [0, 1]) s == sideOf(owner) ? [dealt] : const []]);
    hint(Dica.ninguemVeio);
  }

  void _open(VoidCallback f, [Dica? d]) {
    set(() {
      phase = Phase.contest;
      f();
    });
    if (d != null) hint(d);
  }

  /// Whoever is still tapping when it is over must not open a card by accident.
  Future<void> _handsOff() async {
    await stage.wait(.6 - Core.deafSeconds);
    for (var i = 0; i < 40 && _fingers.isNotEmpty; i++) {
      await stage.wait(.05);
    }
  }

  // ------------------------------------------------------------- sticks

  Future<void> _playSticks(ItemActor box) async {
    final me = _me, over = Completer<void>();
    final d = SticksDuel(rng: rng, byLuck: setup.byLuck, waits: _waits(Dica.palitinho));
    SoundHandle? drum;
    d
      ..onKnock = (n) {
        // One recording holds the three, so they cannot drift apart.
        if (n == 1) drum = audio.play('sticks_show', vol: 1.2, jitter: 0);
        show.knocked();
        set(() {});
      }
      ..onState = (s) {
        audio.bed('sticks_wait', s == SticksState.waiting ? .6 : 0);
        if (s == SticksState.waiting) audio.stop(drum);
        if (s == SticksState.done) over.complete();
        set(() {});
      };
    _open(() => sticks = d, Dica.palitinho);
    show.openBox(box);
    await over.future;
    final r = match.settleSticks(d.shown[0], d.shown[1]), won = r.winner == me;
    final line = voice.palitinho(match, r);
    if (r.fingers[0] + r.fingers[1] == 0 && _sentBack.add(Item.sticks)) {
      set(() {
        sticks = null;
        phase = Phase.busy;
      });
      speak(line, hold: 1.6);
      await show.shutSticks();
      await _takesBack();
      return _handsOff();
    }
    set(() => adding = r);
    await show.countSticks([
      for (final s in const [0, 1])
        for (final p in [personAt(s)])
          d.tips[p].isEmpty ? List.filled(d.shown[p], null) : [for (final at in d.tips[p]) seat(s, at)],
    ]);
    set(() {
      adding = null;
      sum = r;
    });
    await (won ? show.winSticks(sideOf(me)) : show.burnSticks());
    await stage.wait(.7);
    // Until something is taken it is still on.
    set(() {
      sticks = null;
      sum = null;
      if (!won) phase = Phase.busy;
    });
    // The sum has the place where the words go: they wait for it to leave.
    speak(line, hold: 1.6);
    await show.gunHome();
    if (won) await _spoils();
    await _handsOff();
  }

  /// Who won chooses among what the other side has. A single item comes by
  /// itself, and so does any of them when the time runs out.
  Future<void> _spoils() async {
    final me = _me, his = [for (final (i, it) in match.items[_rival].indexed) if (it != null) i];
    int? slot;
    if (his.length == 1) {
      slot = his.single;
    } else {
      show.offer(sideOf(_rival));
      _dropRules();
      final m = await ask(Phase.take, me, fuse: match.fuseSeconds.toDouble());
      show.withdraw(sideOf(me));
      if (m is Take) slot = m.slot;
    }
    set(() => phase = Phase.busy);
    final t = match.take(slot);
    speak(voice.levou(match, t), hold: 1.6);
    await show.changeTrays(sideOf(1 - me), t.from, sideOf(me), t.to);
  }

  // ------------------------------------------------------------- rope

  Future<void> _playRope(ItemActor it) async {
    final me = _me, side = sideOf(me), over = Completer<void>();
    final r = RopeTug(user: me, rng: rng, byLuck: setup.byLuck, tapHolds: setup.tapToArm, waits: _waits(Dica.corda));
    var lucky = false;
    r
      ..onState = (s) {
        switch (s) {
          case RopeState.grip:
            // Whoever left in the middle of the pull may not come back to it.
            audio
              ..hush(false)
              ..bed('rope_creak', .45);
            for (final p in const [0, 1]) {
              show.taut(sideOf(p), r.held(p));
            }
          case RopeState.pull:
            shout = true;
            show.tugGo();
            stage.wait(.7).then((_) => set(() => shout = false));
          case RopeState.luck:
            lucky = true;
            show.ropeOff();
            show.bottle(sideOf(1 - r.winner!), r.luckSeconds - .26);
          case RopeState.done:
            over.complete();
          case RopeState.tying:
            break;
        }
        set(() {});
      }
      ..onTug = ((p, strong, at) => show.tugged(sideOf(p), strong, seat(sideOf(p), at)))
      ..onSlip = ((n, by) => show.slip(n, sideOf(by > 0 ? 1 - me : me), by.abs(), r.place))
      ..onCross = hap.tick;
    _open(() => tug = r, Dica.corda);
    r.byLuck ? show.spend(it) : show.tieRope(it, side);
    await over.future;
    final fate = r.winner != null && decides(1 - r.winner!), shot = match.settleRope(r.winner);
    final line = voice.corda(match, shot, arrebentou: r.broke, sozinho: shot != null && !r.contested && !lucky, sorte: lucky);
    if (shot == null) {
      await (r.broke ? show.ropeBreaks() : show.ropeFalls());
      set(() {
        tug = null;
        phase = Phase.busy;
      });
      speak(line, hold: 1.8);
      if (!r.broke && _sentBack.add(Item.rope)) await _takesBack();
      return _handsOff();
    }
    final target = sideOf(shot.target);
    if (!lucky) await show.ropeSnaps(target);
    set(() {
      tug = null;
      phase = Phase.busy;
    });
    // Both look at who it points to.
    await stage.wait(.3);
    await _bang(shot, fate: fate);
    if (shot.killed) return;
    speak(line, hold: 1.9);
    await show.eject(shot.shell);
    if (shot.dealt.isNotEmpty) await show.dealItems([for (final s in const [0, 1]) s == target ? shot.dealt : const []]);
    await _handsOff();
  }

  // ------------------------------------------------------------- blindfold

  Future<void> _playBlind(ItemActor it, ItemResult seen) async {
    final side = sideOf(_rival), over = Completer<void>();
    final b = EyesShut(byLuck: setup.byLuck, tapHolds: setup.tapToArm, waits: _waits(Dica.venda));
    b.onState = (s) {
      if (s == BlindState.waiting) audio.bed('blind_hush', .7);
      if (s == BlindState.shut) {
        audio.bed('blind_hush', .7);
        hap.tick();
      }
      if (s == BlindState.over) over.complete();
      set(() {});
    };
    _open(() => blind = b);
    show.dropCloth(it, side);
    await over.future;
    _shutEyes();
    await show.liftCloth(side);
    set(() {
      blind = null;
      phase = Phase.busy;
    });
    speak(voice.venda(match, seen), hold: 1.6);
    // Under the cloth nobody could read it.
    hint(Dica.venda, _rival, _me);
    await _handsOff();
  }

  @override
  bool get _mayLook => blind?.dark ?? true;

  // ------------------------------------------------------------- watch

  Future<void> _playWatch(ItemActor it) async {
    final me = _me, over = Completer<void>();
    final c = ClockDuel(rng: rng, byLuck: setup.byLuck, tapHolds: setup.tapToArm, waits: _waits(Dica.relogio));
    var lucky = false;
    c
      ..onState = (s) {
        switch (s) {
          case ClockState.grip:
            show.watchLit(.5);
          case ClockState.steady:
            show.lampTo(t: .5, k: .2);
          case ClockState.counting:
            // From here on there is only one voice, and it is no help.
            _hush();
            _dropRules();
            shout = true;
            show.watchGo();
            stage.wait(.7).then((_) => set(() => shout = false));
          case ClockState.luck:
            lucky = true;
            show
              ..watchLit(.8)
              ..watchDraws(sideOf(c.drawn!), ClockDuel.luckSeconds - .2);
          case ClockState.done:
            over.complete();
          case ClockState.coming:
            break;
        }
        set(() {});
      }
      ..onTick = show.watchTick
      ..onCount = () => cutIn(voice.conta(), hold: 1.4);
    _open(() => clock = c, Dica.relogio);
    show.openWatch(it);
    await over.future;
    final r = match.settleWatch(c.let[0], c.let[1]), loser = r.loser, line = voice.relogio(match, r, sorte: lucky, sozinho: !c.contested);
    if (!lucky) {
      final v = WatchView(r)..judged = !c.contested;
      set(() => times = v);
      show.watchLit(1);
      if (c.contested) {
        await show.watchTells([for (final s in const [0, 1]) (r.times[personAt(s)] ?? watchLimit) / 1000], (s) => set(() => v.told[personAt(s)] = true));
        await show.watchJudges(loser == null ? null : sideOf(loser));
        set(() => v.judged = true);
      }
    }
    await stage.wait(lucky ? .4 : 1.3);
    set(() {
      clock = null;
      times = null;
      phase = Phase.busy;
    });
    audio.still(false);
    speak(line, hold: 1.8);
    if (loser == null) {
      await show.shutWatch();
      if (!lucky && !c.contested && _sentBack.add(Item.watch)) await _takesBack();
    } else {
      // Whoever has the turn still plays it: it is the next one they lose.
      await show.watchPays(sideOf(loser), later: loser == me);
      if (loser != me) hint(Dica.algemas, loser);
    }
    await show.gunHome();
    await _handsOff();
  }

  // ------------------------------------------------------------- clock

  @override
  void contesting(double dt) {
    if (!contest) return;
    final at = now();
    sticks?.tick(dt, at);
    if (tug case final r?) {
      r.tick(dt, at);
      if (r.state == RopeState.pull) {
        stage.gun.angle = restAngle(sideOf(r.user)) - r.swing * pi / 2;
        show.strain(r.v.abs() / 2);
      }
    }
    if (blind case final b?) {
      final s = seats[_me];
      b.tick(dt, holding: s.eyeHeld, open: s.eyeOpen);
    }
    clock?.tick(dt, at);
    _patience(dt);
    notifyListeners();
  }

  bool _keptWaiting = false;

  /// When somebody keeps the table waiting, after a moment the cord round the
  /// wheel says that it will not wait for ever. It burns towards them.
  void _patience(double dt) {
    final (double t, double limit, int late) = switch ((sticks, tug, blind, clock)) {
      (final s?, _, _, _) when s.state == SticksState.waiting => (s.t, s.waits, s.ready(_rival) ? _me : _rival),
      (_, final r?, _, _) when r.state == RopeState.grip => (r.t, r.waits, r.held(_rival) ? _me : _rival),
      (_, _, final b?, _) when b.state == BlindState.waiting => (b.t, b.waits, _rival),
      (_, _, _, final c?) when c.state == ClockState.grip => (c.waited, c.waits, c.held(_rival) ? _me : _rival),
      _ => (0, 1, _rival),
    };
    // Nobody is hurried through what they are reading for the first time.
    final quiet = limit > RopeTug.patience ? 8.0 : 2.0;
    if (t <= quiet) {
      if (_keptWaiting) _quench();
      _keptWaiting = false;
      return;
    }
    if (!_keptWaiting) {
      _keptWaiting = true;
      _lay(limit - quiet, late);
      audio.fuse(true);
    }
    stage
      ..cordAngle = aimAngle(sideOf(late))
      ..cord = max(0, 1 - (t - quiet) / (limit - quiet));
    _fizz(dt);
  }

  @override
  void interrupted() {
    if (_fingers.isNotEmpty) _fingers.clear();
    sticks?.interrupted();
    tug?.interrupted();
    blind?.interrupted();
    clock?.interrupted();
    super.interrupted();
  }

  // ------------------------------------------------------------- fingers

  /// Fingers inside the two fields, by pointer: whose, wherever they slip to.
  final _fingers = <int, int>{};

  /// A finger lands at [at], as [p] sees it, inside their own field.
  void fieldDown(int p, int id, Offset at, Duration when) {
    if (!contest || paused) return;
    if (blind case final b?) {
      if (p != _rival || (at - bigMark).distance > bigMarkRadius + 40 || _fingers.isNotEmpty) return;
      _fingers[id] = p;
      b.down();
      hap.tap();
      return;
    }
    _fingers[id] = p;
    sticks?.down(p, id, at, when);
    if (clock case final c?) {
      final had = c.held(p);
      c.down(p, id, when);
      if (!had && c.held(p)) hap.tap();
    }
    if (tug case final r?) {
      final had = r.held(p);
      r.down(p, id, at, when);
      if (!had && r.state == RopeState.grip) show.taut(sideOf(p), true);
    }
  }

  void fieldMove(int id, Offset at) => sticks?.move(id, at);

  void fieldUp(int id, Duration when, {bool cancelled = false}) {
    final p = _fingers.remove(id);
    if (p == null) return;
    blind?.up();
    if (sticks case final d?) cancelled ? d.cancel(id) : d.up(id, when);
    if (clock case final c?) cancelled ? c.cancel(id) : c.up(id, when);
    if (tug case final r?) {
      cancelled ? r.cancel(id) : r.up(id);
      if (r.state == RopeState.grip && !r.held(p)) show.taut(sideOf(p), false);
    }
  }
}
