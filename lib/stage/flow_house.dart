part of 'director.dart';

/// Somebody let go before it was time to choose. The house takes both shells back
/// and gives them two others, or, when it already has, plays on as if nobody had
/// stepped in.
enum Slip { again, counts }

/// `house`: both people against the house. They play in turn, with whatever lies
/// on either tray, and after each of them the house asks who steps in front.
/// `StepIn` is the question, and `docs/CARTAS.md` says why it is asked that way.
mixin House on Core, Duo, Turns {
  /// "Who steps in front?", from when both shells stand on the table until the
  /// third beat is over.
  StepIn? front;

  /// Who stepped in, by person: from then on, until the smoke is gone.
  List<bool>? stepped;
  Slip? slip;

  /// The shell of who stayed out is on its way to the flames.
  bool goingBack = false;

  /// Contests are left to luck: the gun turns round and will say who steps in.
  bool choosing = false;

  /// What the house whispers to each person, by person.
  List<Dito>? whispers;

  /// It is about to whisper, or still does. That takes the place of whatever
  /// else has something to say there.
  bool murmuring = false;

  /// The shells that stand there, by who they are meant for, while the windows
  /// may show them.
  List<Shell>? _meant;

  bool get _ours => match.mode == GameMode.house;

  @override
  bool get canTell => _ours && phase == Phase.turn && open && match.canTell;

  @override
  void tell() {
    final lit = match.houseHears();
    say(Fala.casaFalou, vars: {'caso': lit > 0 ? 'acende' : 'anota'});
    if (lit > 0) show.houseLights(lit).ignore();
    notifyListeners();
  }

  /// The flames are nobody's side.
  @override
  int sideOf(int p) => p == Match.house ? p : super.sideOf(p);

  @override
  bool get houses => front != null || choosing || stepped != null || slip != null || super.houses;

  @override
  double get lampRest => _ours && match.row > 0 ? min(super.lampRest, .62) : super.lampRest;

  // ------------------------------------------------------------- the match

  /// There is no rival to draw against. Both rest a thumb, and up come the
  /// candles, the flames and the gun, which says who plays first.
  Future<int> houseRitual() async {
    final there = thumbs(Rotulo.segure);
    // Whoever asked for the rematch is still holding the mark.
    for (final p in resting?.call(marks!) ?? const <int>[]) {
      thumbDown(p, now());
    }
    await there;
    show.lightCandles(match.config.lives, seconds: 1);
    await stage.wait(.8);
    await show.houseSits(match.mode.flames);
    final w = rng.nextInt(2);
    await show.bottle(sideOf(w), 1.6);
    await stage.wait(.25);
    await show.bottleDone(sideOf(w));
    return w;
  }

  Future<void> houseRound() async {
    lawSeal = null;
    if (stage.cups.isEmpty) await show.houseSits(match.flames);
    while (!match.roundOver) {
      if (match.houseTurn) {
        await _question();
      } else if (match.chamber.isEmpty) {
        await _load();
      } else {
        if (match.items[_rival].any((it) => it != null)) hint(Dica.casaItens);
        if (match.log.any(_given)) hint(Dica.casaVela);
        await _takeTurn();
      }
    }
  }

  /// A candle put out by its own person, as one risks in a duel.
  static bool _given(GameEvent e) => e.deed == Deed.shot && e.target == e.who && e.shell == Shell.live;

  @override
  void _mood() {
    if (!_ours) return super._mood();
    final low = min(match.lives[0], match.lives[1]), left = match.flamesLeft;
    audio.tension(low == 1 && left < 4 ? 1 : (low == 1 || left < 4 ? .75 : (match.row > 0 ? .5 : .2)));
  }

  @override
  Future<void> _fire(int target, {bool forced = false}) async {
    if (target != Match.house) return super._fire(target, forced: forced);
    final torn = match.row > 0, r = match.shoot(target);
    await show.fireHouse(live: r.shell == Shell.live, out: r.damage, heavy: r.wasSawed, torn: torn, over: r.killed);
    final line = voice.tiro(match, r);
    if (r.killed) return;
    speak(line, hold: 1.9);
    await show.eject(r.shell);
    set(_recount);
    if (match.relit) await _nextRow();
  }

  /// The first row is gone. It gets dark, and the house lights the second.
  Future<void> _nextRow() async {
    stage.lampBase = lampRest;
    await show.houseRow(match.flames);
    _mood();
  }

  // ------------------------------------------------------------- the question

  List<T> _bySide<T>(List<T> byPerson) => [for (final s in const [0, 1]) byPerson[personAt(s)]];

  Future<void> _question() async {
    // The rules of a turn leave with it.
    _dropRules(const [Dica.casaItens, Dica.casaVela]);
    // The very first one there is on this phone goes slowly, and shows it all.
    final lesson = !hints.contains(Dica.casa.name), torn = match.row > 0;
    set(() {
      phase = Phase.busy;
      counted = null;
    });
    _mood();
    await show.houseWakes();
    final steps = setup.byLuck ? await _byLuck() : await _whoSteps(lesson);
    final r = match.houseFront(steps[0], steps[1]), line = voice.casa(match, r);
    set(() => stepped = steps);
    await stage.wait(.6);
    if (lesson) await show.houseShows(_bySide(r.shells));
    await _settle(r, torn);
    set(() {
      stepped = null;
      goingBack = false;
    });
    if (r.killed) return;
    speak(line, hold: 1.9);
    show
      ..houseRests()
      ..rest = restAngle(sideOf(match.turn));
    await show.eject(_last!);
    if (r.lit > 0) await show.houseLights(r.lit);
    if (r.relit) await _nextRow();
    await _handsOff();
  }

  /// Asks until there is an answer: who steps in, by person.
  Future<List<bool>> _whoSteps(bool lesson) async {
    while (true) {
      final shells = match.houseAsks(), over = Completer<void>();
      await show.houseDeals(_bySide(shells));
      final f = StepIn(tapHolds: setup.tapToArm, slow: lesson, blink: match.under(Cellar.blink), hurry: match.under(Cellar.hurry));
      f
        ..lead = (() => audio.beatIn(StepIn.beat))
        ..onBreath = show.houseBreathes
        ..onBeat = show.houseBeat
        ..onState = (s) {
          switch (s) {
            case StepState.invite:
              // Somebody left, or the app did: from the start, in the same light.
              _dropRules(const [Dica.casa]);
              whispers = null;
              murmuring = false;
              show.houseWaits();
            case StepState.ready:
              break;
            case StepState.asking:
              for (final it in seats) {
                it.eyeTime = Core.eyeSeconds;
              }
              // What a thumb means is told when there is something to choose, and
              // again if the lesson has to start over.
              if (lesson) hints.remove(Dica.casa.name);
              hint(Dica.casa);
              if (!lesson) _murmur(f).ignore();
            case StepState.shut:
              over.complete();
          }
          set(() {});
        };
      _meant = shells;
      _open(() => front = f, lesson ? Dica.casaOlho : null);
      await over.future;
      _shutEyes();
      _dropRules();
      set(() {
        phase = Phase.busy;
        front = _meant = whispers = null;
        murmuring = false;
      });
      show.houseShuts();
      if (f.valid) return List.of(f.steps);
      final again = match.houseTakesBack(lesson: lesson);
      set(() => slip = again ? Slip.again : Slip.counts);
      show.houseSlips(again: again);
      await stage.wait(again ? 1.7 : 1.1);
      set(() => slip = null);
      if (!again) return [false, false];
    }
  }

  /// Something for each of them to think about while the house draws breath.
  Future<void> _murmur(StepIn f) async {
    if (!setup.voiceOn) return;
    final words = voice.cochichos();
    murmuring = true;
    await stage.wait(.3);
    if (front != f || f.state != StepState.asking || f.beats > 0) return;
    set(() => whispers = words);
    await stage.wait(2.2);
    if (whispers != words) return;
    set(() {
      whispers = null;
      murmuring = false;
    });
  }

  /// Nobody holds anything: the gun goes round and stops on who steps in.
  Future<List<bool>> _byLuck() async {
    await show.houseDeals(_bySide(match.houseAsks()));
    final steps = match.houseDraws();
    set(() => choosing = true);
    await show.bottle(sideOf(steps[0] ? 0 : 1), 1.8);
    set(() => choosing = false);
    return steps;
  }

  /// The shell the gun has just fired.
  Shell? _last;

  /// The gun tells what the shells were, one at a time: whoever stands in front
  /// is the only one who does not know. A shot that ends the match comes last.
  Future<void> _settle(HouseResult r, bool torn) async {
    _last = null;
    if (r.alone case final me?) {
      await _takes(me, r, over: r.killed && r.back == null);
      if (r.back case final back?) {
        set(() => goingBack = true);
        await show.houseLoads(sideOf(Match.other(me)), spent: _last);
        _last = back;
        await show.fireHouse(live: back == Shell.live, out: r.flames, heavy: false, torn: torn, over: r.killed, seek: true);
      } else {
        await show.houseShows(_bySide(r.shells));
      }
      return;
    }
    var first = rng.nextInt(2);
    if (match.lives[first] <= 0) first = Match.other(first);
    await _takes(first, r);
    await _takes(Match.other(first), r, over: r.killed);
  }

  /// [p] takes the shell that was meant for them.
  Future<void> _takes(int p, HouseResult r, {bool over = false}) async {
    final side = sideOf(p), vest = r.vests[p] != null;
    await show.houseLoads(side, spent: _last);
    await show.houseSeeks(side);
    _last = r.shells[p];
    await (_last == Shell.live
        ? show.fireLive(side, heavy: false, damage: r.damage[p], killed: over, vest: vest)
        : show.fireBlank(side, vest: vest));
  }

  // ------------------------------------------------------------- hands and eyes

  @override
  bool get contest => super.contest || front != null;

  @override
  bool get _mayLook => front?.showing ?? super._mayLook;

  /// Each person may see the shell of the other one, and never their own.
  @override
  List<(int, Shell)> knownBy(int p) => switch (_meant) {
    final it? => [(0, it[match.mirrored ? p : Match.other(p)])],
    _ => super.knownBy(p),
  };

  @override
  void eyeDown(int p) {
    final f = front;
    if (f == null) return super.eyeDown(p);
    if (paused) return;
    f.down(p, now());
    if (f.state == StepState.invite) hap.tap();
    _follow(p, f);
  }

  @override
  void eyeUp(int p) {
    final f = front;
    if (f == null) return super.eyeUp(p);
    f.up(p, now());
    _follow(p, f);
  }

  /// The window goes with the thumb, and once it is asked it opens at once.
  void _follow(int p, StepIn f) => set(() {
    final it = seats[p], on = f.held(p);
    it
      ..eyeHeld = on
      ..eyeOpen = on && it.eyeOpen
      ..eyeTime = f.showing ? Core.eyeSeconds : 0;
  });

  /// The two keys of a desk stand for the two thumbs.
  final _keys = <int, int>{};

  @override
  void fieldDown(int p, int id, Offset at, Duration when) {
    if (front == null) return super.fieldDown(p, id, at, when);
    if (id < 0) eyeDown(_keys[id] = p);
  }

  @override
  void fieldUp(int id, Duration when, {bool cancelled = false}) {
    final p = _keys.remove(id);
    if (front == null || p == null) return super.fieldUp(id, when, cancelled: cancelled);
    eyeUp(p);
  }

  @override
  void contesting(double dt) {
    super.contesting(dt);
    final f = front;
    if (f == null) return;
    f.tick(dt, now());
    // Whoever it goes to first changes from one question to the next.
    if (f.state == StepState.asking) show.houseSways(f.elapsed - f.first, match.asked.isEven ? 1 : -1);
  }

  @override
  void interrupted() {
    front?.interrupted();
    super.interrupted();
  }

  /// Before both hold, nothing has begun that a pause could spoil.
  @override
  void askPause() {
    if (front?.state != StepState.invite || paused || phase == Phase.over) return super.askPause();
    front!.interrupted();
    _applyPause();
  }

  // ------------------------------------------------------------- a turn

  @override
  (Move, int?)? moveOf(int pad) {
    if (!_ours || phase != Phase.turn || seats[asked].card != null) return super.moveOf(pad);
    final t = pad == 0 ? Match.house : asked;
    return (Fire(t), t);
  }

  /// Nobody presses somebody on their own side, nor raps to get on their nerves.
  @override
  bool get canClaim => !_ours && super.canClaim;

  @override
  void waited(double dt) {
    if (!_ours) super.waited(dt);
  }

  /// A card opens on the side of the tray it lies on, whoever touched it: there
  /// is one gun, and one thing to be decided about.
  @override
  void tapItem(int side, int slot) {
    if (!_ours) return super.tapItem(side, slot);
    if (!open || paused || phase != Phase.turn || holds[asked] != null) return;
    final owner = personAt(side);
    _disarm();
    if (match.items[owner][slot] != null) closeCard(Match.other(owner), quiet: true);
    _read(owner, slot);
  }

  /// Both trays are of whoever has the turn.
  @override
  String? whyNot(int p, (int, int) card) {
    if (!_ours) return super.whyNot(p, card);
    final it = match.items[card.$1][card.$2];
    return it == null ? '' : impedimento(match, it, nome: p == asked ? null : names[asked]);
  }

  @override
  void useCard() {
    if (!_ours) return super.useCard();
    final c = seats[0].card ?? seats[1].card;
    if (open && c != null && whyNot(asked, c) == null) _finish(UseItem(c.$1, c.$2));
  }
}
