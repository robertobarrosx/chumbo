part of 'director.dart';

/// `bluff`: one shell at a time, loaded in secret, and somebody's word on it.
mixin Bluff on Turns {
  /// How much the loader's hand is shaking, 0..1, as read by the screen.
  double tremor = 0;
  static const _least = .2;

  /// The loader gave their word without ever looking.
  bool blindWord = false;

  /// The loader's thumb is on the small mark.
  bool handOn = false;

  /// Seconds the receiver has been thinking, the loader has been loading, and
  /// since the loader first saw the shell.
  double _pondering = 0, _loading = 0, _known = 0;

  /// For the ear of whoever waits, once the loader is busy.
  Dito? _whisper;

  /// What the loader has not tried yet: 0 to look, 1 to swap, 2 to give their
  /// word.
  int get loaderStep => !seats[asked].looked ? 0 : (swaps == 0 && _known < 3.5 ? 1 : 2);

  /// Cells of a tray where past shells lie; the first one belongs to the saw.
  /// The shell in the upper half of the cell and what it was worth in the lower
  /// one: words on paper have the other row to themselves.
  static const cells = [1, 2, 3], filed = Offset(0, -36), tagged = Offset(0, 33);
  List<Offset> _cells(int side) => [for (final i in cells) seat(side, slotPos(0, i) + filed)];

  Future<void> bluffRound() async {
    await show.dealItems([[(0, Item.saw)], [(0, Item.saw)]]);
    verdicts[0].clear();
    verdicts[1].clear();
    while (!match.roundOver) {
      await _exchange();
    }
  }

  Future<void> _exchange() async {
    final start = match.bluffBegin(), loader = start.loader, receiver = 1 - loader;
    seats[loader].looked = false;
    blindWord = false;
    _loading = _known = 0;
    swaps = 0;
    _mood2();
    await mindFinale();
    if (start.sawedByHouse) {
      say(Fala.calmaria, hold: 1.8);
      await show.houseCut();
    }
    show.shade(sideOf(loader));
    await show.spinTo(sideOf(loader));
    final line = voice.carregar(match);
    line.fala.peso > 2 ? speak(line, hold: 1.8) : _whisper = line;

    // The loader: shell, saw, word.
    final word = await _decideWithSaw(Phase.word, loader, match.fuseSeconds.toDouble());
    if (word is! Say) {
      final r = match.bluffMute();
      speak(voice.troca(match, r) ?? voice.dizer(Fala.silencio, vez: loader), hold: 2.2);
      r.killed && _hangs(loader) ? await show.lastBreath(sideOf(loader)) : await show.silence(sideOf(loader), r.damage);
      if (stage.gun.sawed) show.mend();
      return;
    }
    blindWord = !seats[loader].looked;
    match.bluffSay(word.word);
    set(() => this.word = (shell: word.word, by: loader));
    audio.play('word_slam', jitter: 0);
    show.knock(.25, .3);
    show.pointAt(sideOf(receiver));
    show.shade(sideOf(receiver));
    await stage.wait(1.1);
    // The question is read out loud before anything can be pressed, and stays
    // in front of whoever answers.
    set(() {
      wordAside = true;
      question = blindWord ? null : (text: voice.dizer(Fala.pergunta, vez: loader).texto, to: receiver);
    });
    if (blindWord) say(Fala.carregouSemOlhar, by: loader);
    audio.hush(true);
    await stage.wait(1.9);

    // The receiver: saw, then face it or return it.
    _pondering = 0;
    final m = await _decideWithSaw(Phase.answer, receiver, match.fuseSeconds.toDouble());
    stage.shiver[0] = stage.shiver[1] = 0;
    set(() => caption = question = null);
    final forced = m is! Answer, face = forced || m.face, fate = decides(face ? receiver : loader);
    if (forced) await show.whip(sideOf(receiver), fate: fate);
    set(() => this.word = null);
    final r = match.bluffAnswer(face: face, forced: forced), shot = r.shot!;
    final target = sideOf(shot.target);
    if (shot.shell == Shell.live) {
      await show.fireLive(target, heavy: shot.wasSawed, damage: r.damage, killed: r.killed, fate: fate, last: _ends(shot));
    } else {
      await show.fireBlank(target, fate: fate);
      if (r.byFear) r.killed && _hangs(receiver) ? await show.lastBreath(sideOf(receiver)) : await show.fear(sideOf(receiver), r.damage);
    }
    // The shell comes out face up, whoever is left to read it.
    if (r.killed) {
      stage.fill = _vigil ? .6 : 1;
      show.lampTo(t: .5, k: .8);
    }
    await show.present(r.secret);
    // The rubber hits the paper a third of a second after the slip lands.
    stage.wait(.34).then((_) {
      hap.clunk();
      stage.trauma = .35;
    });
    set(() {
      verdict = !r.lied!;
      wordAside = false;
    });
    speak(voice.troca(match, r), hold: 2.2);
    await stage.wait(r.killed ? 1.5 : 1.25);
    set(() {
      verdict = null;
      final v = verdicts[loader]..insert(0, !r.lied!);
      if (v.length > cells.length) v.removeLast();
    });
    show.fileShell(sideOf(loader), _cells(sideOf(loader)));
    await stage.wait(.3);
  }

  /// A decision that may be preceded by the saw, on what is left of one fuse.
  Future<Move> _decideWithSaw(Phase p, int who, double fuse) async {
    var left = fuse;
    while (true) {
      final m = await ask(p, who, fuse: left);
      if (m is! UseItem) return m;
      left = max(3, fuseLeft);
      final it = await show.pick(sideOf(who), m.slot, sideOf(who));
      final r = match.use(who, m.slot);
      await show.useSaw(it);
      speak(voice.item(match, r), hold: 1.5);
      if (p == Phase.answer) await show.pointAt(sideOf(who), t: .3);
    }
  }

  void _mood2() {
    final low = min(match.lives[0], match.lives[1]);
    audio.tension(match.lives[0] == 1 && match.lives[1] == 1 ? 1 : (low == 1 ? .75 : (match.calm > 1 ? .5 : .25)));
  }

  // ------------------------------------------------------------- hooks

  @override
  List<(int, Shell)> knownBy(int p) {
    if (match.mode != GameMode.bluff) return super.knownBy(p);
    final s = phase == Phase.word ? match.secretFor(p) : null;
    return [if (s != null) (0, s)];
  }

  /// The same sound and touch whatever the shell is.
  @override
  void eyeTap(int p) {
    if (phase != Phase.word || p != asked || !open) return super.eyeTap(p);
    match.bluffToggle();
    audio.play('shell_swap', jitter: 0);
    hap.tick();
    set(() => swaps++);
  }

  /// Swaps of this exchange.
  int swaps = 0;

  @override
  (Move, int?)? moveOf(int pad) {
    if (seats[asked].card != null) return null;
    return switch (phase) {
      Phase.word => (Say(pad == 0 ? Shell.live : Shell.blank), null),
      Phase.answer => (Answer(face: pad == 1), pad == 0 ? 1 - asked : asked),
      _ => super.moveOf(pad),
    };
  }

  @override
  void waited(double dt) {
    super.waited(dt);
    if (phase == Phase.word) {
      final step = loaderStep;
      _loading += dt;
      if (seats[asked].looked) _known += dt;
      if (loaderStep != step) notifyListeners();
      if (_loading < 2.2 || _whisper == null || caption != null || stage.time - _spoke < _breath) return;
      speak(_whisper, hold: 1.8);
      _whisper = null;
    }
    if (phase != Phase.answer) return;
    // The question is long gone: the table works on the nerves of the loader.
    if (_pondering < 8 && _pondering + dt >= 8) speak(voice.palavra(match), hold: 2.2);
    _pondering += dt;
    // The flames read the hand, never the shell, and are never quite still.
    final s = sideOf(1 - asked);
    stage.shiver[s] += (_least + (1 - _least) * tremor - stage.shiver[s]) * min(1, dt * 6);
  }

  void handDown() {
    audio.play('ritual_hold', vol: .45, rate: 1.4);
    set(() => handOn = true);
  }

  /// The loader's thumb left the mark: the flames jump, nothing else.
  void handLeft() {
    set(() => handOn = false);
    if (phase != Phase.answer) return;
    tremor = 0;
    for (final c in stage.candles[sideOf(1 - asked)].where((c) => c.power > .5)) {
      c.wind += (rng.nextDouble() - .5) * 2.4;
      stage.run(.35, (v) => c.power = 1 + sin(v * pi) * .5);
    }
  }
}
