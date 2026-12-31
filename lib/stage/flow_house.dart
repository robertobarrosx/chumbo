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

  // ------------------------------------------------------------- owning up

  /// Left to luck there is nothing to be seen, and nothing to be told.
  bool get _mayTell => _ours && !setup.byLuck && match.canTell;

  @override
  bool get canTell => _mayTell && phase == Phase.turn && open;

  /// What the plates say for a moment, once somebody has owned up: there was no room
  /// for one more flame and the house wrote it down, or it lit one while the table
  /// could not say a word, with a gun looking for somebody.
  String? heard;

  /// Questions in a row that went right with nobody owning up to a word, and how
  /// many times the table has wondered about it.
  int _right = 0, _wondered = 0;

  @override
  void tell() {
    if (!canTell) return;
    final lit = match.houseHears();
    _right = 0;
    _dropRule(Dica.casaFalamos);
    final mute = aimedAt != null || !setup.voiceOn;
    say(Fala.casaFalou, vars: {'caso': lit > 0 ? 'acende' : 'anota'});
    show.houseHears(lit).ignore();
    set(() => heard = lit == 0 ? Rotulo.casaAnotou : (mute ? Rotulo.casaAcendeu : null));
    if (heard != null) stage.wait(2).then((_) => set(() => heard = null));
  }

  /// Whoever was already owning up when the other one made up their mind has done
  /// it: the right to it goes with the turn, and nobody loses it by half a second.
  @override
  void _finish(Move m) {
    final p = _rival, h = _ask?.isCompleted == false && canTell ? holds[p] : null;
    super._finish(m);
    if (h == null || !h.sure && h.t < Core.touch) return;
    holds[p] = null;
    progress[p].value = 0;
    tell();
  }

  /// The third one that goes right in a row makes the table wonder out loud, if
  /// all it had to say about it was small talk: twice in a match, and no more.
  Dito? _wonders(HouseResult r, Dito? line) {
    if (setup.byLuck) return null;
    _right = r.inTune ? _right + 1 : 0;
    if (_right < 3 || _wondered == 2 || line?.fala != Fala.casaPagou && line?.fala != Fala.casaDevolvido) return null;
    _right = 0;
    _wondered++;
    return voice.dizer(Fala.casaDesconfia);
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
    _welcomes();
    // Whoever asked for the rematch is still holding the mark.
    for (final p in resting?.call(marks!) ?? const <int>[]) {
      thumbDown(p, now());
    }
    await there;
    show.lightCandles(match.config.lives, seconds: 1);
    await stage.wait(.8);
    await show.houseSits(match.rowFlames);
    final w = rng.nextInt(2);
    await show.bottle(sideOf(w), 1.6);
    await stage.wait(.25);
    await show.bottleDone(sideOf(w));
    return w;
  }

  /// Beyond the flames of the last step there is a morning. It is big, and comes into the
  /// room behind their backs: nobody waits for it once it is won.
  void _dawnNears() {
    if (match.under(Cellar.bottom)) stage.assets.holdDay(stage).ignore();
  }

  Future<void> houseRound() async {
    lawSeal = null;
    _dawnNears();
    if (stage.cups.isEmpty) await show.houseSits(match.flames);
    while (!match.roundOver) {
      if (match.houseTurn) {
        await _question();
      } else if (match.chamber.isEmpty) {
        await _load();
      } else {
        if (match.items[_rival].any((it) => it != null)) hint(Dica.casaItens);
        if (match.log.any(_given)) hint(Dica.casaVela);
        if (_mayTell) hint(Dica.casaFalamos, _rival);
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
    final torn = _lastRow, r = match.shoot(target), line = voice.tiro(match, r), owed = match.houseCollects();
    // Nobody is taught anything over the last flame. What was waiting for its turn on
    // paper comes back another night.
    if (r.killed) _dropRules(Dica.values);
    await show.fireHouse(live: r.shell == Shell.live, out: r.damage, heavy: r.wasSawed, torn: torn, over: r.killed);
    if (r.killed) return;
    // A flame that comes back by itself has to be explained first.
    speak(owed > 0 ? voice.dizer(Fala.casaCobra) : line, hold: 1.9);
    await show.eject(r.shell);
    set(_recount);
    if (match.relit) await _nextRow();
    if (owed > 0) await show.houseHears(owed);
  }

  /// Nothing comes after these flames, and their cups go with them.
  bool get _lastRow => match.row > 0 && match.row == match.rows - 1;

  /// The first row is gone. It gets dark, and the house lights the second. Down a leaf of
  /// the calendar, it lights it one step below.
  Future<void> _nextRow() async {
    stage.lampBase = lampRest;
    if (match.day != null) await _nextStep();
    // A longer row than the last one needs its cups first.
    await (match.flames > stage.cups.length ? show.houseSits(match.flames) : show.houseRow(match.flames));
    _mood();
  }

  /// They have beaten a step of the day, and the leather opens over the next one. At the
  /// bottom both have two candles, whatever they had left.
  Future<void> _nextStep() async {
    final to = match.depth;
    onStep?.call();
    // Whoever was reading the rules folds them: there are others down there.
    set(() {
      for (final it in seats) {
        it.note = false;
      }
    });
    await stage.wait(reading(0, 1.6));
    _hush();
    // Seven of these in a night: the first of them had all the time in the world.
    await show.descends(Cellar.values[to.index - 1], to, brisk: to.index > 1, card: (on) => set(() {
      landing = to;
      stepCard = on ? to : null;
    }));
    if (stage.candles.any((row) => row.length != match.maxLives)) await show.lightCandles(match.maxLives, seconds: .8);
    _dawnNears();
    speak(voice.degrau(match), hold: 2.4);
  }

  /// They are one step further down their leaf, or about to begin it.
  VoidCallback? onStep;

  // ------------------------------------------------------------- the question

  List<T> _bySide<T>(List<T> byPerson) => [for (final s in const [0, 1]) byPerson[personAt(s)]];

  Future<void> _question() async {
    // The rules of a turn leave with it.
    _dropRules(const [Dica.casaItens, Dica.casaVela, Dica.casaFalamos]);
    // The very first one there is on this phone goes slowly, and shows it all.
    final lesson = !hints.contains(Dica.casa.name), torn = _lastRow;
    set(() {
      phase = Phase.busy;
      counted = null;
      // Whoever was reading the rules folds them: they do not come back by themselves.
      for (final it in seats) {
        it.note = false;
      }
    });
    _mood();
    await show.houseWakes();
    if (!setup.byLuck && !hints.contains(Dica.casaSilencio.name)) await _silence();
    final steps = setup.byLuck ? await _byLuck() : await _whoSteps(lesson);
    final r = match.houseFront(steps[0], steps[1]), line = voice.casa(match, r), wonders = _wonders(r, line), owed = match.houseCollects();
    set(() => stepped = steps);
    await stage.wait(.6);
    if (lesson) await show.houseShows(_bySide(r.shells));
    await _settle(r, torn);
    set(() {
      stepped = null;
      goingBack = false;
    });
    if (r.killed) return;
    owed > 0 ? speak(voice.dizer(Fala.casaCobra), hold: 1.9) : (wonders != null ? cutIn(wonders, hold: 2.2) : speak(line, hold: 1.9));
    show
      ..houseRests()
      ..rest = restAngle(sideOf(match.turn));
    await show.eject(_last!);
    if (r.lit > 0) await show.houseLights(r.lit);
    if (r.relit) await _nextRow();
    if (owed > 0) await show.houseHears(owed);
    await _handsOff();
  }

  /// The rule this table is made of, alone on it. The music itself obeys, and
  /// nobody is told to do anything until there was time to read it.
  Future<void> _silence() async {
    _hush();
    _dropRules();
    audio
      ..hush(true)
      ..play('shh', jitter: 0);
    await stage.wait(.6);
    hint(Dica.casaSilencio);
    await stage.wait(reading(1, 5) + .5);
    _dropRules();
    audio.hush(false);
  }

  /// Asks until there is an answer: who steps in, by person.
  Future<List<bool>> _whoSteps(bool lesson) async {
    while (true) {
      final shells = match.houseAsks(), over = Completer<void>();
      await show.houseDeals(_bySide(shells));
      // What the window shows, and what a thumb means. There is a bar for each,
      // and none of it before the window is open: until then the plates ask both
      // of them to hold, and that is all anybody has to know.
      final news = [
        if (lesson) ...[Dica.casaOlho, Dica.casa, Dica.casaLeva] else if (match.mirrored && !hints.contains(Dica.casaEspelho.name)) Dica.casaEspelho,
      ];
      final f = StepIn(tapHolds: setup.tapToArm, bars: 1 + news.length, blink: match.under(Cellar.blink), hurry: match.under(Cellar.hurry));
      f
        ..lead = (() => audio.beatIn(StepIn.beat))
        ..onBreath = show.houseBreathes
        ..onBeat = show.houseBeat
        ..onState = (s) {
          switch (s) {
            case StepState.invite:
              // Somebody left, or the app did: from the start, in the same light.
              _dropRules(news);
              whispers = null;
              murmuring = false;
              show.houseWaits();
            case StepState.ready:
              break;
            case StepState.asking:
              for (final it in seats) {
                it.eyeTime = Core.eyeSeconds;
              }
              // Down there the beats come up along with the window, over the words of
              // whatever happened before.
              if (match.under(Cellar.hurry)) _hush();
              // Told again from the first word if it has to start over.
              hints.removeAll([for (final d in news) d.name]);
              news.forEach(hint);
              if (news.isEmpty) _murmur(f).ignore();
            case StepState.shut:
              over.complete();
          }
          set(() {});
        };
      _meant = shells;
      _open(() => front = f);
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
    // In a hurry there is no breath to draw.
    if (!setup.voiceOn || f.hurry) return;
    final words = voice.cochichos(espelho: match.mirrored);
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

  // ------------------------------------------------------------- the morning

  /// The cord of the blind, from when it begins to fall until the sun is in.
  SunCord? cord;

  /// Fingers that are on the table before that, by whose they are and where: it falls into
  /// their hands. In the dark there is nothing else to touch.
  final _early = <int, (int, Offset)>{};

  /// The night ends (`docs/FOLHINHA.md`, section 2), and it is these two who let the day in.
  Future<void> daybreak() async {
    final open = Completer<void>(), c = SunCord(tapHolds: setup.tapToArm, falling: SunCord.falls);
    c
      ..onSlat = show.slatTurns
      ..onTaut = ((p, on) => show.cordTaken(sideOf(p), on))
      ..onOpen = open.complete;
    await show.dawnBreaks(() {
      set(() => cord = c);
      _early.forEach((id, it) => c.down(it.$1, id, it.$2));
      _early.clear();
    });
    await open.future;
    set(() => cord = null);
    // A hand that was still on its way to the cord is on the table by then.
    stage.wait(.35).then((_) => look());
    await show.dayComes();
  }

  // ------------------------------------------------------------- hands and eyes

  @override
  bool get contest => super.contest || front != null || cord != null;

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
    if (cord case final c? when !paused) return c.down(p, id, at);
    if (dawning && !paused) _early[id] = (p, at);
    if (front == null) return super.fieldDown(p, id, at, when);
    if (id < 0) eyeDown(_keys[id] = p);
  }

  @override
  void fieldMove(int id, Offset at) {
    if (_early[id] case (final p, _)) _early[id] = (p, at);
    cord == null ? super.fieldMove(id, at) : cord!.move(id, at);
  }

  @override
  void fieldUp(int id, Duration when, {bool cancelled = false}) {
    cord?.up(id);
    _early.remove(id);
    final p = _keys.remove(id);
    if (front == null || p == null) return super.fieldUp(id, when, cancelled: cancelled);
    eyeUp(p);
  }

  @override
  void contesting(double dt) {
    super.contesting(dt);
    if (cord case final c?) {
      c.tick(dt);
      return show.cordPulled(c, [for (final s in const [0, 1]) c.pulled[personAt(s)]], dt);
    }
    final f = front;
    if (f == null) return;
    f.tick(dt, now());
    // Whoever it goes to first changes from one question to the next.
    if (f.state == StepState.asking) show.houseSways(f.elapsed - f.first, match.asked.isEven ? 1 : -1);
  }

  @override
  void interrupted() {
    front?.interrupted();
    cord?.interrupted();
    _early.clear();
    super.interrupted();
  }

  /// Before both hold, nothing has begun that a pause could spoil. And there is nothing to be
  /// won with the cord: whoever has to leave it does not wait for the sun.
  @override
  void askPause() {
    if (cord == null && front?.state != StepState.invite || paused || phase == Phase.over) return super.askPause();
    front?.interrupted();
    cord?.interrupted();
    _applyPause();
  }

  /// Nothing moves under the cloth, and nothing creaks. Whoever pulls again is heard again.
  @override
  void _applyPause() {
    if (cord != null) audio.bed('cord_creak', 0, t: .05);
    super._applyPause();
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
