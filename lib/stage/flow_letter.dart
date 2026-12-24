part of 'director.dart';

/// Where a letter is, between the drawer and the two people.
enum LetterStep { coming, sealed, opening, reading, gift, leaving }

/// A letter of the house being opened: `docs/CARTAS.md`, section 2.
class LetterView {
  final Gift gift;
  LetterStep step = LetterStep.coming;

  /// How far both sheets have unfolded, how much of the ink is on them, and how
  /// far they have turned over to show what came along.
  final open = ValueNotifier(0.0), ink = ValueNotifier(0.0), turn = ValueNotifier(0.0);
  late final pages = Listenable.merge([open, ink, turn]);

  /// The one written tonight has no other date.
  final night = DateTime.now();

  /// What came along is already on this table.
  bool here = false;
  LetterView(this.gift);

  bool get written => ink.value >= 1;
}

/// The seven letters: only both thumbs together open one.
mixin Letters on Core {
  LetterView? letter;

  /// Both have read it: it will not come sealed again.
  void Function(Gift gift)? onLetter;

  static const _writing = 'letter ink', _letterSeconds = .026;

  Future<void> openLetter(Gift gift) async {
    final v = LetterView(gift), last = gift == Gift.owners;
    void step(LetterStep s) => set(() => v.step = s);
    set(() => letter = v);
    stage.wait(1.1).then((_) => cutIn(voice.dizer(Fala.cartaChega, vars: {'carta': '${gift.index + 1}'}), hold: 2.4));
    await show.letterComes();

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
    v.here = match.receive(gift);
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
    audio.still(false);
    cutIn(Dito(Fala.cartaChega, gift.carta.linhaDaMesa, null), hold: 2.4);
  }

  SoundHandle? _pen;

  void _finishInk() {
    stage.stop(_writing);
    audio.stop(_pen);
    letter?.ink.value = 1;
  }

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
