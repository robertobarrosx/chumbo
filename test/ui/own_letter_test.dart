import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/pencil.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'own_things_test.dart' show loadOwn;
import 'type_kit.dart' show longA, longB, onTable;

/// What two people write to each other, on the paper of the letters.
final night = DateTime(2026, 12, 24, 23);

LetterText own(String line, {String de = 'Ana', String para = 'Beto'}) => LetterText.own(line, de: de, para: para, noite: night);

const lines = [
  'Volta logo.',
  'Obrigada por ficar.',
  'Você riu primeiro. Eu vi.',
  'Sinto sua falta até quando você está aqui.',
  'Da próxima vez quem lava a louça é você, e eu escolho a música.',
  'Quando a gente voltar aqui, lembra que eu esperei você acordar para contar.',
  'Eu ia escrever uma coisa bonita, mas você está de olho fechado e rindo. Já é bonito assim.',
  'Te amo. ❤ Traz pão 🍞',
];

/// As far as the paper goes, capitals and tails.
const odd = [
  'EU TE AMO MAIS DO QUE CHOCOLATE, E OLHA QUE EU AMO CHOCOLATE DEMAIS, VOCÊ SABE BEM. VOLTA?',
  'ou',
  'Não sei escrever carta, então vai assim mesmo: fica comigo até a próxima, e a outra também',
  'gjpqyfz gjpqyfz ÁÊÍÕÇ gjpqyfz ÁÊÍÕÇ',
];

/// Where a word is, with a little of the paper around it.
Rect box(PencilWord w) => Rect.fromLTRB(w.foot.dx, w.foot.dy - w.size * .72, w.foot.dx + w.width, w.foot.dy + w.size * .16);

void main() {
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null);

  testWidgets('all of it is on the paper, and large enough', (tester) async {
    await prepare(tester, sharp: false);
    for (final (de, para) in const [('Ana', 'Beto'), ('Beto', 'Ana'), (longA, longB), (longB, longA), ('Jú', longB)]) {
      for (final said in [...lines, ...odd]) {
        // No month has a longer name.
        final plan = OwnPlan.of(LetterText.own(said, de: de, para: para, noite: DateTime(2026, 2, 28))), line = plan.line, why = '$de: $said';
        expect(line.whole, isTrue, reason: why);
        expect(line.size, greaterThanOrEqualTo(44), reason: why);
        expect(line.rows.length, lessThanOrEqualTo(4), reason: why);
        expect(line.words.map((w) => w.text).join(), said.replaceAll(' ', ''), reason: why);
        for (final w in line.words) {
          expect(w.foot.dx, greaterThanOrEqualTo(LetterPlan.side), reason: why);
          expect(w.foot.dx + w.width, lessThanOrEqualTo(LetterSheet.size.width - LetterPlan.side + 1), reason: why);
        }
        for (final w in [plan.to, plan.date, plan.name]) {
          expect(w.size, greaterThanOrEqualTo(onTable), reason: '$why, ${w.text}');
        }
        // The head, the line and the name keep out of each other's way.
        expect(plan.to.foot.dx + plan.to.width, lessThan(plan.date.foot.dx - 20), reason: why);
        expect(line.rows.first.$1.dy - line.size * .62, greaterThan(plan.to.foot.dy), reason: why);
        expect(line.rows.last.$1.dy, lessThan(plan.name.foot.dy - plan.name.size * .5), reason: why);
        // And every bit of it is written at some point.
        expect(plan.strokes.every((s) => s.$3 > 0 && plan.page.expandToInclude(s.$1) == plan.page), isTrue, reason: why);
      }
    }
  });

  testWidgets('one can read it with the lamp down', (tester) async {
    await prepare(tester, physical: LetterSheet.size, dpr: 1);
    await loadOwn(tester);
    var worst = 99.0, at = '';
    for (final said in [lines[0], lines[4], lines[6], odd[0], odd[2]]) {
      for (final (de, para) in const [('Ana', 'Beto'), ('Beto', 'Ana')]) {
        final it = own(said, de: de, para: para), plan = OwnPlan.of(it);
        await show(tester, LetterSheet(letter: it));
        final shot = await pixels(tester);
        for (final w in [...plan.line.words, plan.to, plan.date, plan.name]) {
          final c = shot.contrast(box(w));
          if (c < worst) (worst, at) = (c, '${w.text} (${w.size.round()})');
        }
      }
    }
    debugPrint('pencil: ${worst.toStringAsFixed(1)} at $at');
    expect(worst, greaterThanOrEqualTo(4.5), reason: at);
  });

  testWidgets('the pencil leaves nothing where it has not been, and it is told until it is folded', (tester) async {
    await prepare(tester, physical: LetterSheet.size, dpr: 1);
    await loadOwn(tester);
    final it = own(lines[4]), plan = OwnPlan.of(it), all = [plan.to, plan.date, ...plan.line.words, plan.name];
    var before = 0;
    for (final ink in const [0.0, .12, .4, .7, .9, 1.0]) {
      await show(tester, LetterSheet(letter: it, ink: ink));
      final shot = await pixels(tester);
      // Of each no more than its small letters: over them hang the tails of the row before.
      final there = [for (final w in all) shot.contrast(Rect.fromLTRB(w.foot.dx, w.foot.dy - w.size * .5, w.foot.dx + w.width, w.foot.dy)) > 3];
      // In the order in which somebody writes: whatever is there, all before it is there too.
      expect(there.lastIndexOf(true), there.takeWhile((t) => t).length - 1, reason: '$ink: $there');
      expect(there.where((t) => t).length, ink == 0 ? 0 : (ink == 1 ? all.length : greaterThanOrEqualTo(before)), reason: '$ink');
      before = there.where((t) => t).length;
    }
    for (final (open, told) in const [(1.0, true), (.6, true), (.2, true), (0.0, false)]) {
      await show(tester, LetterSheet(letter: it, open: open));
      expect(find.bySemanticsLabel('24 de dezembro Para Beto, ${lines[4]} Ana'), told ? findsOneWidget : findsNothing, reason: '$open');
      expect(tester.takeException(), isNull);
    }
    // All that is left of it is in the envelope.
    final gone = await pixels(tester);
    expect(gone.brightest(Offset.zero & LetterSheet.size), 0);
  });

  testWidgets('each of two people has a hand of their own, wherever they sit', (tester) async {
    await prepare(tester, sharp: false);
    expect(Hand.of('Ana', 'Beto'), isNot(Hand.of('Beto', 'Ana')));
    expect(OwnPlan.of(own('Oi.')).line.hand, Hand.of('Ana', 'Beto'));
    expect(OwnPlan.of(own('Oi.', de: 'Beto', para: 'Ana')).line.hand, Hand.of('beto', 'ANA'));
  });

  testWidgets('a line from each to the other', (tester) async {
    await prepare(tester, physical: const Size(1960, 2240), dpr: 1);
    await show(
      tester,
      Room(
        child: Stack(
          children: [
            for (final (i, l) in lines.indexed)
              Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: LetterSheet(letter: i.isEven ? own(l) : own(l, de: 'Beto', para: 'Ana'))),
          ],
        ),
      ),
    );
    await snap(tester, 'v10_own');
  });

  testWidgets('the pencil writes it, and it folds back', (tester) async {
    await prepare(tester, physical: const Size(1960, 2780), dpr: 1);
    await show(
      tester,
      Room(
        child: Stack(
          children: [
            for (final (i, k) in const [.06, .2, .42, .6, .86, .97].indexed)
              Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: LetterSheet(letter: own(lines[i.isEven ? 4 : 6]), ink: k)),
            for (final (i, o) in const [.9, .7, .5, .3].indexed)
              Positioned(left: 50 + i % 2 * 960, top: 1890 + i ~/ 2 * 440, child: LetterSheet(letter: own(lines[5]), open: o)),
          ],
        ),
      ),
    );
    await snap(tester, 'v10_own_ink');
  });

  testWidgets('the longest there is', (tester) async {
    await prepare(tester, physical: const Size(1960, 1690), dpr: 1);
    await show(
      tester,
      Room(
        child: Stack(
          children: [
            for (final (i, l) in [
              'A' * 90,
              'MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM MMMMMMMM',
              ...odd,
            ].indexed)
              Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: LetterSheet(letter: i.isEven ? own(l, de: 'Wanderleia', para: 'Maximilian') : own(l, de: 'Maximilian', para: 'Wanderleia'))),
          ],
        ),
      ),
    );
    await snap(tester, 'v10_own_long');
  });
}
