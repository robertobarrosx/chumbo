part of 'director.dart';

/// `classic`, `quick` and `chaos`: loads, items, one shot, next person.
mixin Turns on Core, Duo {
  int _loadsShown = 0;
  double _waited = 0;
  bool _spoken = false;

  /// `silencio`: seconds of quiet before the table asks something again. It does
  /// what it can to make somebody answer.
  double _bait = 0;
  static const _baitSeconds = 4.5;

  /// `firme`: when each thumb left the mark, on the stage clock.
  List<double?>? _letGo;

  /// "The count always in sight": what anybody who kept count knows by now,
  /// never ahead of what the table has shown. [live] is null when nobody was told;
  /// [coin] says that a coin turned the shell in the barrel.
  ({int? live, int total, bool coin})? counted;

  void _recount() {
    final n = match.chamber.length;
    counted = !setup.alwaysCount || n == 0 ? null : (live: match.untold ? null : match.liveLeft, total: n, coin: match.flipped);
  }

  Future<void> turnsRound() async {
    lawSeal = null;
    if (match.mode.fuse.isNotEmpty && !hints.contains(Dica.pavio.name)) await _showFuse();
    while (!match.roundOver) {
      if (match.chamber.isEmpty) await _load();
      if (!match.roundOver) await _takeTurn();
    }
  }

  /// What kills at this table is time. The first time ever, before anything is
  /// loaded, the cord burns to its end and the empty gun does what it always
  /// does then.
  Future<void> _showFuse() async {
    final side = sideOf(_me);
    hint(Dica.pavio);
    await burnForShow(max(2.6, reading(0, 4.5) - .5), _me);
    await show.whip(side);
    await show.fireBlank(side);
    await show.releaseAim();
    await stage.wait(.2);
  }

  // ------------------------------------------------------------- loading

  Future<void> _load() async {
    set(() {
      phase = Phase.busy;
      lawSeal = counted = null;
    });
    stage.dark[0] = stage.dark[1] = 0;
    final info = match.load(), n = info.shown.length;
    _loadsShown++;
    // Whatever the last law did to the lamp ends with it.
    if (stage.lampBase != lampRest) {
      stage.lampBase = lampRest;
      stage.fill = 1;
      show.lampOn(t: .5);
    }
    if (info.law case final law?) await _announce(law, info);
    if (info.lateStarted) {
      say(Fala.madrugada, hold: 2.4);
      await show.smallHours();
    }
    if (match.doubled) {
      await show.houseCut();
    } else if (stage.gun.sawed) {
      show.mend();
    }
    final side = sideOf(_me);
    if (info.hidden) {
      set(() => count = (live: null, total: n));
      await show.loadBlind(side, n);
    } else if (info.ordered) {
      // Nobody learns anything by heart with words on top of it.
      await stage.wait(reading(0, 2.6));
      _hush();
      await show.parade(info.shown, side, (i) => set(() => paradeAt = i + 1));
      set(() => paradeAt = null);
    } else {
      // The count has the table to itself. What was being learnt is read first, and
      // what did not get its turn comes back another time.
      if (caption?.rule == true) await stage.wait(reading(0, 2.6));
      _dropRules(Dica.values);
      final born = stage.time;
      await show.showShells(info.shown);
      set(() => count = (live: info.live, total: n));
      speak(voice.carga(info), hold: 2.2);
      hint(Dica.carga);
      // The count stays up long enough to be read, longer for the first one.
      final stay = _loadsShown == 1 ? 3.2 : 1.7 + n * .1;
      await stage.wait(max(.4, stay - (stage.time - born)));
      // The order to count leaves with what there was to count.
      set(() => count = null);
      _dropRules();
      await show.loadInTheDark(side);
    }
    set(() {
      count = null;
      _recount();
    });
    if (info.dealt.any((d) => d.isNotEmpty)) {
      await show.dealItems([info.dealt[personAt(0)], info.dealt[personAt(1)]]);
      final alone = info.tasted, lesson = alone != null && !hints.contains(Dica.provinha.name);
      if (lesson) {
        hint(Dica.provinha);
        stage.fresh = stage.items[sideOf(alone)][info.dealt[alone].last.$1];
      }
      if (hints.contains(Dica.tocarItem.name)) {
        if (!lesson) speak(voice.itens(info), hold: 1.6);
      } else {
        hint(Dica.tocarItem, alone);
      }
    }
    for (final p in [0, 1]) {
      if (info.relit[p] > 0) await show.gainCandles(sideOf(p), info.relit[p]);
      if (info.freed.contains(p)) await show.breakCuffs(sideOf(p));
    }
    if (info.draw) await _shortDraw();
  }

  Future<void> _announce(Law law, LoadInfo info) async {
    set(() => lawCard = law);
    audio.play('law_card', jitter: 0);
    show.knock(.53, .25);
    // The words burn beside the card, and are over before the law begins. What
    // the table was still saying is heard out: there is a card to read meanwhile.
    final lands = reading(.35, caption?.rule ?? false ? 3.4 : 1.2);
    final line = voice.lei(law), words = setup.voiceOn && !_vigil ? max(1.6, line.tempo + Core.linger) : 0.0;
    await stage.wait(lands);
    cutIn(line, hold: words);
    if (law == Law.vira && !setup.sideBySide) {
      await stage.wait(max(1.6 - lands, words + .1));
      audio.play('table_creak');
      await thumbs(Rotulo.girem);
      set(() => flipped = !flipped);
      hap.alarm();
    } else {
      await stage.wait(max((law == Law.apagao ? 1.9 : 2.6) - lands, words + .1));
      if (law == Law.vira) await show.slideTables();
    }
    if (law == Law.apagao) await show.blackout();
    audio.play('wax_seal');
    set(() {
      lawCard = null;
      lawSeal = law;
    });
    await stage.wait(.5);
  }

  Future<void> _shortDraw() async {
    final w = await drawLots(short: true);
    if (w == null) return;
    match.takeTurn(w);
    await stage.wait(.35);
    set(() => reactions = drawWinner = null);
  }

  // ------------------------------------------------------------- a turn

  void _mood() {
    final low = min(match.lives[0], match.lives[1]);
    final both = match.lives[0] == 1 && match.lives[1] == 1;
    // The round that decides never quite calms down.
    final least = match.deciding && match.mode.winsNeeded > 1 ? .4 : .2;
    audio.tension(both ? 1 : (low == 1 ? .75 : (match.late ? .6 : max(least, match.chamber.length <= 2 ? .45 : .2))));
  }

  Future<void> _takeTurn() async {
    await mindFinale();
    final me = _me, side = sideOf(me);
    show.shade(side);
    _mood();
    // What the watch has left open: that turn is over now, and the next is lost.
    if (match.cuffed[_rival]) show.irons(sideOf(_rival));
    if ((turnDelta(stage.gun.angle, restAngle(side))).abs() > .05) {
      audio.play('turn_change', vol: .8);
      hap.tap();
      show.spinTo(side);
      await stage.wait(.15);
    }
    _waited = 0;
    _spoken = false;
    _bait = _baitSeconds * (.3 + rng.nextDouble() * .5);
    _recount();
    switch (await ask(Phase.turn, me, fuse: match.fuseSeconds.toDouble())) {
      case Fire(:final target):
        await _fire(target);
      case Spin():
        _hush();
        late final int t;
        set(() => t = match.spin());
        await show.bottle(sideOf(t), 1.2 + rng.nextDouble() * .8);
        await stage.wait(.25);
        await _fire(t);
      case UseItem(:final owner, :final slot):
        await _useItem(owner, slot);
      case Accuse():
        await _toldOn();
      case _:
        await _burst();
    }
  }

  /// `silencio`: nobody checks. Whoever complains is talking.
  Future<void> _toldOn() async {
    final by = _rival;
    if (stage.gun.aim > 0) show.releaseAim();
    final r = match.accuse(by);
    audio.play('stamp');
    hap.alarm();
    stage.trauma = max(stage.trauma, .4);
    cutIn(voice.acusou(r), hold: 1.7);
    if (r.cuffsBroke) await show.breakCuffs(sideOf(by));
    await stage.wait(1.2);
  }

  /// The fuse ran out: the gun turns by itself.
  Future<void> _burst() async {
    _hush();
    set(() => claiming = false);
    await show.whip(sideOf(_me), fate: decides(_me));
    await _fire(_me, forced: true);
  }

  Future<void> _fire(int target, {bool forced = false}) async {
    final shooter = _me, last = match.chamber.length == 1;
    if (match.law == Law.firme && !forced) await _steadyHands();
    final fate = decides(target), r = forced ? match.timeout() : match.shoot(target), back = r.back;
    // With a shell to return, the round goes on for one more shot at least.
    final killed = r.killed && back == null;
    await _bang(r, killed: killed, fate: fate);
    if (_letGo != null) await _judgeHands(killed);
    final line = voice.tiro(match, r);
    if (killed) return;
    // One shell left is worth more than a word about the one that is gone. Down to
    // one candle each, the table keeps what it has to say for the dark.
    final alone = !last && match.chamber.length == 1 && !match.untold && (line?.fala.peso ?? 0) < 3;
    if (back == null && (!match.finale || _vigil)) speak(alone ? voice.dizer(Fala.ultimoCartucho) : line, hold: 1.9);
    if (r.shell == Shell.live) {
      if (r.damage > 0) hint(Dica.cheio);
    } else if (!forced) {
      target == shooter ? hint(Dica.vazioEmSi) : hint(Dica.vazioNoRival, null, target);
    }
    await show.eject(r.shell);
    if (back != null && await _returned(back, line)) return;
    set(_recount);
    if (r.dealt.isNotEmpty) await show.dealItems([for (final s in [0, 1]) personAt(s) == target ? r.dealt : const []]);
    if (r.cuffsBroke) {
      await show.breakCuffs(sideOf(1 - shooter));
      say(Fala.algemaQuebrada, by: 1 - shooter, hold: 1.5);
    }
    if (r.draw) await _shortDraw();
  }

  /// `troco`: the gun turns by itself and hands the next shell back, and only
  /// then the table says its [line]. Returns whether that ended the round.
  Future<bool> _returned(ShotResult back, Dito? line) async {
    _hush();
    await show.whip(sideOf(back.target), fate: decides(back.target));
    await _bang(back);
    if (back.killed) return true;
    speak(line, hold: 1.9);
    await show.eject(back.shell);
    return false;
  }

  // ------------------------------------------------------------- steady hands

  /// Both thumbs down before the trigger answers. Whoever is not there in five
  /// seconds has already let go.
  Future<void> _steadyHands() async {
    final m = Marks(midMark, midMarkRadius, Rotulo.maoNaMarca, need: .5, patience: 5);
    set(() {
      phase = Phase.thumbs;
      marks = m;
    });
    await m.done.future;
    _letGo = [m.held(0) ? null : -1, m.held(1) ? null : -1];
    _hands = m;
    await stage.wait(.3 + rng.nextDouble() * .7);
    for (final p in [0, 1]) {
      // Letting go before the bang is as good as letting go at it.
      if (!m.held(p)) _letGo![p] ??= stage.time;
    }
    set(() => phase = Phase.busy);
  }

  Marks? _hands;

  Future<void> _judgeHands(bool over) async {
    final gone = _letGo!, m = _hands!;
    // The blank is quieter: give the shock its full 700 ms either way.
    await stage.wait(.2);
    final shook = [for (final p in [0, 1]) gone[p] != null || !m.held(p)];
    _letGo = _hands = null;
    set(() => marks = null);
    if (over) return;
    for (final p in [0, 1]) {
      if (!shook[p]) continue;
      final n = match.flinch(p);
      if (n == 0) continue;
      say(Fala.tremeu, by: p, hold: 1.6);
      await show.loseCandles(sideOf(p), n, byBreath: true);
    }
  }

  // ------------------------------------------------------------- items

  Future<void> _useItem(int owner, int slot) async {
    final me = _me, side = sideOf(me), what = match.items[owner][slot]!;
    final it = await show.pick(sideOf(owner), slot, side);
    final r = match.use(owner, slot), line = voice.item(match, r, sorte: setup.byLuck);
    // The words of the ones for two come while they are being set up.
    if (what.duo) speak(line, hold: 1.4);
    switch (what) {
      case Item.magnifier:
        await show.useMagnifier(it, side);
        hint(setup.tapToArm ? Dica.espiadaToque : Dica.espiada, me);
      case Item.aspirin:
        await show.useAspirin(it, side);
      case Item.pliers:
        await show.usePliers(it, r.shell!);
      case Item.saw:
        await show.useSaw(it);
        hint(Dica.serra, me);
      case Item.cuffs:
        await show.useCuffs(it, sideOf(_rival));
        hint(Dica.algemas, _rival);
      case Item.coin:
        await show.useCoin(it, side);
        hint(Dica.moeda);
      case Item.sticks:
        await _playSticks(it);
      case Item.rope:
        await _playRope(it);
      case Item.blindfold:
        await _playBlind(it, r);
      case Item.vest:
        await show.useVest(it, side);
        hint(Dica.colete);
      case Item.watch:
        await _playWatch(it);
    }
    if (!what.duo) speak(line, hold: 1.6);
  }

  /// Whose tray the person on turn may reach into.
  int get trayOwner => match.law == Law.trocada ? _rival : _me;

  // ------------------------------------------------------------- hooks

  @override
  List<(int, Shell)> knownBy(int p) => match.mode == GameMode.bluff ? super.knownBy(p) : match.knownBy(p);

  @override
  (Move, int?)? moveOf(int pad) {
    if (phase != Phase.turn || seats[asked].card != null) return super.moveOf(pad);
    if (match.law == Law.garrafa) return (const Spin(), null);
    final t = pad == 0 ? 1 - asked : asked;
    return (Fire(t), t);
  }

  @override
  bool get canAccuse => phase == Phase.turn && open && match.canAccuse(1 - asked);

  @override
  bool get canClaim => phase == Phase.turn && open && match.mode.fuse.isEmpty && !match.lesson && !claiming && _waited > claimAfterSeconds;

  @override
  void waited(double dt) {
    super.waited(dt);
    if (phase != Phase.turn) return;
    final could = canClaim;
    _waited += dt;
    if (canClaim != could) notifyListeners();
    // Two people know by now how it is played: there is more to do than wait.
    if (_waited > 4 && match.loads > 1 && seats[1 - asked].card == null) hint(Dica.batida, 1 - asked);
    if (match.law == Law.silencio && caption == null && (_bait -= dt) <= 0) {
      _bait = _baitSeconds * (1 + rng.nextDouble());
      speak(voice.conversa(), hold: 2.4);
    }
    if (!_spoken && _waited > 14 && match.law != Law.silencio) {
      _spoken = true;
      say(Fala.hesitacao, by: asked, hold: 2.2);
    }
  }

  @override
  void padUp(int p) {
    final h = holds[p];
    if (h != null && h.aimAt != null && h.t >= Core.touch && h.t < h.seconds) hint(Dica.soltou, p);
    super.padUp(p);
  }

  @override
  void tapItem(int side, int slot) {
    if (!open || paused || !const {Phase.turn, Phase.take, Phase.word, Phase.answer}.contains(phase)) return;
    final owner = personAt(side), me = asked;
    if (holds[me] != null) return;
    if (phase == Phase.take) {
      // Anybody may point at it, but only who won can say yes.
      final card = (owner, slot);
      if (owner != me && match.items[owner][slot] != null && seats[me].card != card) _read(me, slot, owner: owner);
      return;
    }
    // Waiting is a good time to read what one has.
    if (owner != me && owner != trayOwner) return _read(owner, slot);
    if (match.items[owner][slot] == null) return closeCard(me);
    if (owner == trayOwner) _read(me, slot, owner: owner);
  }

  /// Opens the card of an item in front of [p], or folds it.
  void _read(int p, int slot, {int? owner}) {
    final seat = seats[p], card = (owner ?? p, slot), same = seat.card == card;
    if (match.items[card.$1][slot] == null) return closeCard(p);
    if (p == asked) _disarm();
    if (stage.fresh != null) stage.fresh = null;
    _glowCard(seat.card, 0);
    audio.play(same ? 'ui_back' : 'item_pick', vol: .6);
    hap.tick();
    set(() => _hold(p, same ? null : card));
    if (!same) _glowCard(card, .55);
  }

  /// Why [p] cannot use the open card, or null when they can.
  String? whyNot(int p, (int, int) card) {
    if (p != asked) return Rotulo.naoEhSuaVez;
    if (phase == Phase.take) return null;
    final it = match.items[card.$1][card.$2];
    return it == null ? '' : impedimento(match, it, roubado: card.$1 != asked);
  }

  /// What the button of the open card does. When it takes an item, not before
  /// its name could be read: the other side may have just swapped the card.
  void useCard() {
    final seat = seats[asked], c = seat.card;
    if (!open || c == null || whyNot(asked, c) != null) return;
    if (phase != Phase.take) return _finish(UseItem(c.$1, c.$2));
    if (stage.time - seat.cardSince > .3) _finish(Take(c.$2));
  }
}
