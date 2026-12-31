part of 'director.dart';

/// Where a letter is, between the drawer and the two people.
enum LetterStep { coming, sealed, opening, reading, gift, leaving }

/// A letter being opened: one of the seven of the house (`docs/CARTAS.md`, section 2), or the
/// one that these two sealed for each other on some other night.
class LetterView {
  /// What it brings, or null: theirs only says what it says.
  final Gift? gift;

  /// Whom it is for.
  final Address address;

  /// By person, what the other one wrote to them, and when.
  final List<String>? lines;
  final DateTime? wrote;
  LetterStep step = LetterStep.coming;

  /// How far both sheets have unfolded, how much of the ink is on them, and how
  /// far they have turned over to show what came along.
  final open = ValueNotifier(0.0), ink = ValueNotifier(0.0), turn = ValueNotifier(0.0);
  late final pages = Listenable.merge([open, ink, turn]);

  /// The one written tonight has no other date.
  final night = DateTime.now();

  /// What came along is already on this table. The other side of the sheet says so, and
  /// is painted long before anybody turns it.
  final bool here;
  LetterView(Gift this.gift, {required this.here}) : address = Address.of(gift), lines = null, wrote = null;

  LetterView.own(List<String> this.lines, DateTime this.wrote, this.address) : gift = null, here = false;

  bool get written => ink.value >= 1;

  /// How much there is to write on the fuller of the two sheets, in letters: the line, and
  /// about as many again as whom it is for, the date and the name. Both hands put the pencil
  /// down at the same time. A family is one drawing, however many are in it.
  int get letters => max(lines![0].characters.length, lines![1].characters.length) + 34;
}

/// The letters of the drawer: only both thumbs together open one.
mixin Letters on Core {
  LetterView? letter;

  /// Where the one these two sealed for each other comes from, and goes back to.
  Ledger? get ledger;

  /// Both have read it: it will not come sealed again.
  void Function(Gift gift)? onLetter;

  /// What the plate on the ring has to say, once this bar has owners.
  String? Function()? plate;

  /// The same, while it is on its way there.
  String? plating;

  /// It falls into place in front of everybody, the only time it ever does,
  /// after so many seconds of an empty table. Whether it did.
  Future<bool> plateComes({double after = .35}) async {
    final text = plate?.call();
    if (text == null || text == stage.plate) return false;
    await stage.wait(after);
    set(() => plating = text);
    // It falls by a clock of its own. This one is never ahead of it.
    await stage.wait(OwnersArrival.length.inMilliseconds / 1000 + .06);
    stage.plate = text;
    set(() => plating = null);
    return true;
  }

  static const _writing = 'letter ink', _letterSeconds = .026;

  Future<void> openLetter(Gift gift) async {
    final v = LetterView(gift, here: match.reaches(gift)), last = gift == Gift.owners;
    void step(LetterStep s) => set(() => v.step = s);
    set(() => letter = v);
    stage.wait(1.1).then((_) => cutIn(voice.dizer(Fala.cartaChega, vars: {'carta': '${gift.index + 1}'}), hold: 2.4));
    await show.letterComes(v.address);

    step(LetterStep.sealed);
    await thumbs(Rotulo.quebrem, seconds: .9);
    _hush();
    step(LetterStep.opening);
    await show.sealBreaks();
    show.lampTo(t: 1);
    if (last) audio.still(true);
    audio.play('paper_unfold');
    await stage.run(.7, (x) => v.open.value = x, curve: Curves.easeInOutCubic);

    // Whoever has read it, or does not want to, turns the page.
    step(LetterStep.reading);
    _pen = audio.play('pen_write', vol: .5);
    final written = stage.run(gift.carta.corpo.length * _letterSeconds * (last ? 1.5 : 1), (x) => v.ink.value = x, tag: _writing).then((_) => audio.stop(_pen));
    // Its last words ask them to look up. Nothing on the table calls them back.
    if (last) {
      await written;
      await stage.wait(3.4);
    }
    await thumbs(Rotulo.virem, seconds: .6);
    _finishInk();
    match.receive(gift);
    audio.play('paper_turn');
    await stage.run(.5, (x) => v.turn.value = x, curve: Curves.easeInOutCubic);

    step(LetterStep.gift);
    audio.play('gift');
    hap.bell();
    onLetter?.call(gift);
    await thumbs(last ? Rotulo.assinem : Rotulo.guardem, seconds: last ? 1.2 : .6);
    if (last) {
      audio.play('pen_sign');
      hap.lock();
      await stage.wait(.5);
    }

    step(LetterStep.leaving);
    audio.play('paper_unfold', rate: 1.2, vol: .7);
    await stage.run(.32, (x) => v.open.value = 1 - x, curve: Curves.easeInCubic);
    await show.letterLeaves();
    set(() => letter = null);
    if (last) await plateComes();
    audio.still(false);
    cutIn(Dito(Fala.cartaChega, gift.carta.linhaDaMesa, null), hold: 2.4);
  }

  /// The one that these two wrote. Nobody knows it is theirs until it lies there with their names
  /// on it, and the table says so too; and there is nothing to be turned over: what it brings is
  /// who sits there. Only to those who have read the last of its own does the table say that this
  /// one is not.
  Future<void> openOwn(Own own) async {
    final page = ledger!.page(names[0], names[1])!;
    final v = LetterView.own([for (final p in const [1, 0]) page.wrote(own, names[p])], own.at, Address.ours(page.people[0].name, page.people[1].name));
    void step(LetterStep s) => set(() => v.step = s);
    set(() => letter = v);
    stage.wait(1.1).then((_) => cutIn(voice.cartaDeVoces(confissao: ledger!.night, anterior: page.kept.firstOrNull?.read), hold: 2.8));
    await show.letterComes(v.address);

    step(LetterStep.sealed);
    await thumbs(Rotulo.quebrem, seconds: .9);
    _hush();
    step(LetterStep.opening);
    await show.sealBreaks();
    show.lampTo(t: 1);
    audio
      ..still(true)
      ..play('paper_unfold');
    await stage.run(.7, (x) => v.open.value = x, curve: Curves.easeInOutCubic);

    // Slower than the table writes: it was written by somebody who stopped to think.
    step(LetterStep.reading);
    var strokes = 0;
    await stage.run(v.letters * _pencilSeconds, (x) {
      v.ink.value = x;
      // Two hands at once, one on each side. Now and then one of them lifts off the paper.
      if (x * v.letters / 2 < strokes + 1) return;
      strokes++;
      if (rng.nextInt(6) > 0) audio.play('pencil', vol: .5 + .2 * rng.nextDouble(), pan: strokes.isEven ? .22 : -.22, jitter: .05);
    }, tag: _writing);
    // They look up from it before anything asks for their thumbs.
    await stage.wait(1.8);
    await thumbs(Rotulo.guardem, seconds: .9);
    _finishInk();
    ledger!.ownRead(names);
    step(LetterStep.leaving);
    audio.play('letter_fold');
    await stage.run(.4, (x) => v.open.value = 1 - x, curve: Curves.easeInCubic);
    await show.letterLeaves();
    set(() => letter = null);
    audio.still(false);
    cutIn(voice.dizer(Fala.cartaDeVocesLida), hold: 2.8);
  }

  static const _pencilSeconds = .05;

  SoundHandle? _pen;

  void _finishInk() {
    stage.stop(_writing);
    audio.stop(_pen);
    letter?.ink.value = 1;
  }

  /// The hand that writes stops with the table, and goes on from there.
  @override
  void _applyPause() {
    audio.stop(_pen);
    super._applyPause();
  }

  @override
  void resume() {
    super.resume();
    if (letter case final v? when v.step == LetterStep.reading && !v.written) {
      if (v.gift case final gift?) _pen = audio.play('pen_write', vol: .5, skip: gift.carta.corpo.length * _letterSeconds * v.ink.value);
    }
  }

  /// Nobody is lost with a letter in front of them: they are reading it.
  @override
  double get _shy => switch (letter?.step) {
    LetterStep.reading => 30,
    LetterStep.gift => 15,
    _ => super._shy,
  };

  /// A thumb that comes down while the pen still runs wants to see it all.
  @override
  void thumbDown(int p, Duration at) {
    super.thumbDown(p, at);
    if (letter case final v? when v.step == LetterStep.reading && !v.written) _finishInk();
  }

  @override
  void contesting(double dt) {
    super.contesting(dt);
    final wax = stage.seal, m = marks;
    if (wax == null || m == null) return;
    for (final side in const [0, 1]) {
      wax.warm[side] += ((m.held(personAt(side)) ? 1 : 0) - wax.warm[side]) * min(1, dt * 5);
    }
    final was = (wax.crack * 6).floor();
    wax.crack = m.progress;
    if ((wax.crack * 6).floor() > was) show.waxGives(wax.crack);
  }
}
