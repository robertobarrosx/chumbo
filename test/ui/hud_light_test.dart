import 'dart:math' as math;

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/hud.dart' show Choices, Hud;
import 'package:chumbo/stage/mood.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/pair_result.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/lettering.dart' show Craft;
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// What has to be read on the table while the candles go out, each piece by the least
/// light it is ever left with there: `hud_test` sees to it that none of them gets less.
void main() {
  Color dim(double k, Color tint) => Color.from(alpha: 1, red: k * tint.r, green: k * (1 - (1 - k) * .16) * tint.g, blue: k * (1 - (1 - k) * .34) * tint.b);

  /// Everything of [pieces] at once, on [ground], at the density of a phone.
  Future<Shot> lay(WidgetTester tester, Size size, Color ground, List<(Offset, Size, double, Widget)> pieces, {int ms = 1400, Mood mood = Mood.classic, bool sunny = false}) async {
    await prepare(tester, physical: size * 1.22, dpr: 1.22);
    final table = ColoredBox(
      color: ground,
      child: Stack(
        children: [
          for (final (i, (at, box, light, w)) in pieces.indexed)
            Positioned(left: at.dx, top: at.dy, width: box.width, height: box.height, child: KeyedSubtree(key: ValueKey(i), child: CoreSpace(pixelRatio: 1.22, light: dim(light, mood.hud), child: w))),
        ],
      ),
    );
    // What a stripe of the sun gives to all that lies in it: `in_the_sun.dart`.
    await show(tester, sunny ? ColorFiltered(colorFilter: const ColorFilter.matrix([1.08, 0, 0, 0, 0, 0, 1.15, 0, 0, 0, 0, 0, 1.22, 0, 0, 0, 0, 0, 1, 0]), child: table) : table);
    await settle(tester, ms);
    expect(tester.takeException(), isNull);
    return pixels(tester);
  }

  testWidgets('the word round a mark burns by itself, with candles or without', (tester) async {
    const lights = [.16, .4, 1.0];
    const marks = [
      (Rotulo.segure, ThumbState.idle, 130.0),
      (Rotulo.segure, ThumbState.held, 130.0),
      (Rotulo.solte, ThumbState.held, 118.0),
      (Rotulo.revanche, ThumbState.idle, 130.0),
      (Rotulo.descer, ThumbState.held, 130.0),
      (Rotulo.quebrem, ThumbState.warning, 130.0),
    ];
    final shot = await lay(tester, const Size(1800, 900), const Color(0xFF0D1512), [
      for (final (i, k) in lights.indexed)
        for (final (j, (word, state, r)) in marks.indexed) (Offset(150 + j * 300 - r, 150 + i * 300 - r), Size.square(r * 2), k, ThumbMark(radius: r, label: word, state: state, progress: state == ThumbState.held ? .5 : 0)),
    ]);

    /// The letters against the lane they burn in, taken along the lane.
    double along(Offset c, double r) {
      final band = math.max(r * .37, 40.5), l = <double>[];
      for (var a = -.42; a <= .42; a += .004) {
        for (var d = r - band + 5; d <= r - 7; d += .8) {
          l.add(shot.light(((c.dx + math.sin(a) * d) * shot.ratio).round(), ((c.dy - math.cos(a) * d) * shot.ratio).round()));
        }
      }
      l.sort();
      double mean(double a, double b) {
        final part = l.sublist((l.length * a).floor(), (l.length * b).ceil());
        return part.reduce((a, b) => a + b) / part.length;
      }

      return (mean(.82, .97) + .05) / (mean(.1, .4) + .05);
    }

    for (final (i, k) in lights.indexed) {
      for (final (j, (word, state, r)) in marks.indexed) {
        expect(along(Offset(150 + j * 300, 150 + i * 300), r), greaterThan(4.5), reason: '$word, ${state.name}, at a light of $k');
      }
    }
  });

  testWidgets('both lids of the window, and the pads, with one candle left', (tester) async {
    void none([Object? _]) {}
    PeekPad lid(bool mirror, String hint) => PeekPad(known: const [], open: false, boxed: true, mirror: mirror, whose: hint, hint: hint, onHold: none);
    final pairs = [(Choices.rival, Choices.self), (Choices.house, Choices.vested(Choices.self)), (Choices.full, Choices.empty), (Choices.giveBack, Choices.face), (Choices.tell, null), (Choices.spin, null)];
    final shot = await lay(tester, const Size(1860, 1500), const Color(0xFF3A0E0C), [
      for (final (i, (mirror, hint)) in [(false, Rotulo.esteEhDe('Cinza')), (false, Rotulo.volte), (true, Rotulo.esteEhSeu), (true, Rotulo.volte)].indexed) (Offset(10 + i * 395, 40), PeekPad.size, .4, lid(mirror, hint)),
      for (final (i, (left, right)) in pairs.indexed) (Offset(20 + (i % 2) * 790, 480 + (i ~/ 2) * 330), MoonPads.size, Hud.leastLight, MoonPads(left: left, right: right, onStart: none, onCancel: none)),
    ]);
    await snap(tester, 'v8_one_candle');
    for (var i = 0; i < 4; i++) {
      final r = onScreen(tester.renderObject<RenderBox>(find.descendant(of: find.byKey(ValueKey(i)), matching: find.byType(PeepBox))), const Rect.fromLTWH(20, 12, 260, 96));
      expect(shot.contrast(r, pale: i < 2), greaterThan(4.5), reason: 'lid $i');
    }
    for (final (i, (left, right)) in pairs.indexed) {
      final box = tester.renderObject<RenderBox>(find.byKey(ValueKey(4 + i)));
      for (final (what, r, choice) in [
        if (right != null) ...[
          ('name', const Rect.fromLTWH(100, 24, 230, 54), left),
          ('detail', const Rect.fromLTWH(150, 92, 180, 44), left),
          ('name', const Rect.fromLTWH(430, 24, 230, 54), right),
          ('detail', const Rect.fromLTWH(430, 92, 180, 44), right),
        ] else ...[
          ('name', const Rect.fromLTWH(180, 40, 400, 80), left),
          ('detail', const Rect.fromLTWH(200, 130, 360, 40), left),
        ],
      ]) {
        expect(shot.contrast(onScreen(box, r), pale: choice.tone.letter != null), greaterThan(4.5), reason: '$what of ${choice.label}');
      }
    }
  });

  testWidgets('the secret behind both lids, at night and with the light of the room on the glass', (tester) async {
    void none([Object? _]) {}
    PeekPad open(bool mirror, List<(int, Shell)> known, double day) => PeekPad(known: known, open: true, boxed: true, mirror: mirror, whose: known.length > 1 ? null : 'Cinza', day: day, onHold: none);
    const days = [0.0, 1 / 3, 2 / 3, 1.0], some = [(0, Shell.live)], more = [(1, Shell.blank), (3, Shell.live), (4, Shell.blank)];
    final shot = await lay(tester, const Size(1860, 1500), const Color(0xFF3A0E0C), [
      for (final (i, day) in days.indexed)
        for (final (j, (mirror, known)) in const [(false, some), (true, some), (false, more)].indexed) (Offset(10 + i * 395, 40 + j * 480), PeekPad.size, .4, open(mirror, known, day)),
    ]);
    await snap(tester, 'v8_secret');
    for (final (i, day) in days.indexed) {
      for (var j = 0; j < 3; j++) {
        final r = onScreen(tester.renderObject<RenderBox>(find.descendant(of: find.byKey(ValueKey(i * 3 + j)), matching: find.byType(PeepBox))), const Rect.fromLTWH(30, 40, 240, 72));
        expect(shot.contrast(r, pale: true), greaterThan(4.5), reason: 'window $j, day $day');
        // A white wall in the glass gives back 4% of what falls on it.
        if (day > .5) expect(shot.contrast(r, pale: true, glare: .04), greaterThan(4.5), reason: 'window $j, day $day, with the room in the glass');
      }
    }
  });

  testWidgets('the cards, the plates, the counts and the papers of the cellar, with one candle left', (tester) async {
    void nop() {}
    final it = Item.vest.texto, law = Law.indenizacao.texto;
    final shot = await lay(tester, const Size(1920, 1560), const Color(0xFF241310), [
      for (final (at, box, w) in <(Offset, Size, Widget)>[
        (const Offset(10, 60), StepNote.sizeOf(Cellar.bottom), const StepNote(depth: Cellar.bottom)),
        (const Offset(10, 740), StepCard.size, const StepCard(step: Cellar.mirror)),
        (const Offset(970, 20), ItemCard.size, ItemCard(name: it.nome, effect: it.efeito, flavour: it.sabor, onUse: nop, onClose: nop)),
        (const Offset(970, 360), ItemCard.size, ItemCard(name: it.nome, effect: it.efeito, flavour: it.sabor, blockedReason: vozDoMotivo.values.first, onClose: nop)),
        (const Offset(970, 700), SeatPlate.size, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: Rotulo.suaVez, prompt: Rotulo.fazMarca)),
        (const Offset(970, 860), SeatPlate.size, SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: Rotulo.vezDe('Brasa'))),
        (const Offset(970, 1020), ShellCount.size, const ShellCount(live: 2, blank: 3)),
        (const Offset(970, 1220), LawNote.size, LawNote(emblem: 5, nome: law.nome, frase: law.frase, regra: law.detalhe)),
      ]) (at, box, Hud.leastLight, w),
    ], ms: 2200);
    await snap(tester, 'v8_one_candle_papers');
    final said = find.byType(WorkedText).evaluate();
    expect(said, hasLength(greaterThan(12)));
    for (final e in said) {
      final r = onScreen(e.renderObject! as RenderBox);
      expect(math.max(shot.contrast(r), shot.contrast(r, pale: true)), greaterThan(4.5), reason: (e.widget as WorkedText).text);
    }
    // What is written on these is one picture with the paper or the enamel.
    void on(Type piece, Rect r, String what, {bool pale = false}) => expect(shot.contrast(onScreen(tester.renderObject<RenderBox>(find.byType(piece)), r), pale: pale), greaterThan(4.5), reason: what);
    on(StepCard, const Rect.fromLTWH(308, 42, 150, 34), 'which step it is', pale: true);
    on(StepCard, const Rect.fromLTWH(308, 90, 330, 64), 'the name of the step', pale: true);
    on(StepCard, const Rect.fromLTWH(308, 168, 420, 92), 'what the step asks for', pale: true);
    final line = (StepNote.sizeOf(Cellar.bottom).height - 122 - 26) / 8;
    for (final step in Cellar.values) {
      on(StepNote, Rect.fromLTWH(108, 122 + line * step.index + line / 2 - 19, 300, 38), 'the rule of ${step.name} on the list');
    }
    on(LawNote, const Rect.fromLTWH(260, 100, 420, 90), 'what the law says');
  });

  testWidgets('the bill of whoever lost, and the one that two people share, at night and in the morning', (tester) async {
    void nop() {}
    const letter = 'Chegou carta', opens = Rotulo.abreNaProxima;
    const pair = (won: false, row: 0, flames: 2, asked: 13, inTune: 11, strangers: 5, stepped: [4, 5], crashes: 1, blanks: 1, tune: Tune.tuned, missed: null, depth: Cellar.mirror, talked: 3, lost: [(self: 0, wrong: 2, fated: 1), (self: 0, wrong: 1, fated: 4)]);
    const bottom = (won: true, row: 1, flames: 0, asked: 24, inTune: 20, strangers: 9, stepped: [11, 10], crashes: 2, blanks: 1, tune: Tune.tuned, missed: null, depth: Cellar.bottom, talked: 0, lost: [(self: 0, wrong: 1, fated: 1), (self: 1, wrong: 0, fated: 2)]);
    PairResult morning() => PairResult(bill: bottom, seat: 0, names: const ['Brasa', 'Cinza'], blow: 'Desceram até sair do outro lado. Era dia.', title: 'Fundo do Poço', reason: 'Venceram no último degrau. Dali só se sobe.', won: 1, lost: 4, onChangeMode: nop, onLeaveStart: nop, onLeaveCancel: nop, arrived: letter, arrivedHint: opens);
    for (final (mood, sunny, bill) in [
      // By day the light is white, as it is in this mode.
      (Mood.classic, false, morning()),
      (Mood.classic, true, morning()),
      (
        Mood.house,
        false,
        PairResult(bill: pair, seat: 0, names: const ['Brasa', 'Cinza'], blow: 'Faltavam duas chamas. Com dois cheios, alguém sempre paga.', title: 'Mão na Consciência', reason: 'Falaram 3 vezes e contaram. Que gente honesta.', won: 0, lost: 1, onChangeMode: nop, onLeaveStart: nop, onLeaveCancel: nop, arrived: letter, arrivedHint: opens),
      ),
      (
        Mood.quick,
        false,
        SeatResult(won: false, verdict: Rotulo.perdeu, blow: 'Cinza atirou primeiro. Você não viu de onde veio.', title: 'Meia Palavra Basta', reason: 'Tudo no olho.', me: 'Brasa', rival: 'Cinza', myScore: 3, rivalScore: 4, stats: const [StatLine('Tiros no rival', 3, 5), StatLine('Itens usados', 7, 4)], onChangeMode: nop, onLeaveStart: nop, onLeaveCancel: nop, arrived: letter, arrivedHint: opens),
      ),
    ]) {
      final shot = await lay(tester, const Size(1000, 960), const Color(0xFF05060C), [(const Offset(0, 10), EndBill.size, 1, KeyedSubtree(key: UniqueKey(), child: bill))], ms: 5600, mood: mood, sunny: sunny), said = find.byType(WorkedText).evaluate();
      final where = sunny ? 'in the sun' : mood.name;
      expect(said, hasLength(greaterThan(8)));
      for (final e in said) {
        final w = e.widget as WorkedText;
        // A rubber stamp is patchy, and as large as it is because of that.
        expect(shot.contrast(onScreen(e.renderObject! as RenderBox).inflate(5)), greaterThan(w.craft == Craft.rubber ? 2.7 : 4.5), reason: '${w.text}, $where');
      }
      for (final (what, r) in const [('that it has to be held', Rect.fromLTRB(750, 691, 865, 723)), ('that a letter came', Rect.fromLTRB(163, 508, 340, 594))]) {
        expect(shot.contrast(r), greaterThan(4.5), reason: '$what, $where');
      }
      // From the bottom it is a sign in enamel that sticks out on the right.
      final deep = mood == Mood.classic;
      expect(shot.contrast(deep ? const Rect.fromLTRB(650, 528, 800, 574) : const Rect.fromLTRB(630, 508, 922, 594), pale: deep), greaterThan(4.5), reason: '${deep ? 'which step it was' : 'when it opens'}, $where');
      for (final plate in const [HoldPad, PlateButton]) {
        expect(shot.contrast(tester.getRect(find.byType(plate)).deflate(16)), greaterThan(4.5), reason: '$plate, $where');
      }
    }
  });

  testWidgets('the plate of whoever saw the sun come up, behind the slats and between them', (tester) async {
    for (final sunny in const [false, true]) {
      final shot = await lay(tester, const Size(900, 160), const Color(0xFF1D5A50), [
        (const Offset(10, 20), SeatPlate.size, 1, const SeatPlate(name: 'Wanderleia', mood: SeatMood.winner, state: 'Amanheceu')),
      ], sunny: sunny);
      final said = find.byType(WorkedText).evaluate();
      expect([for (final e in said) (e.widget as WorkedText).text], containsAll(['Wanderleia', 'Amanheceu']));
      for (final e in said) {
        expect(shot.contrast(onScreen(e.renderObject! as RenderBox)), greaterThan(4.5), reason: '${(e.widget as WorkedText).text}, ${sunny ? 'in the sun' : 'behind a slat'}');
      }
    }
  });
}
