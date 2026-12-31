import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/own_envelope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'own_things_test.dart' show loadOwn;

void main() {
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null);

  testWidgets('the envelope of two people closes: previews', (tester) async {
    const names = ['Ana', 'Beto'], white = Color(0xFFFFFFFF);
    final packet = LetterText.own('Volta logo.', de: 'Ana', para: 'Beto', noite: DateTime(2026, 12, 24));
    Widget at(int i, {double lower = 1, double upper = 1, double written = 0, double wax = 0, bool sealed = false, double heat = 0, double near = 0, double stamp = 0, double sheets = 0, List<String> of = names}) => Positioned(
      left: 60 + (i % 4) * 860,
      top: 300 + (i ~/ 4) * 1060,
      width: 780,
      height: 510,
      child: Builder(
        builder: (context) {
          final ratio = CoreSpace.ratioOf(context);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: EnvelopePainter(front: false, lower: lower, upper: upper, ratio: ratio, light: white))),
              if (lower < 1 || upper < 1)
                for (final (dy, turn) in const [(-34.0, -.012), (-12.0, .008)])
                  Positioned(
                    left: -60,
                    top: 5 + dy - 420 * sheets,
                    child: Transform.rotate(angle: turn, child: Transform.scale(scale: .78, child: LetterSheet(letter: packet, open: 0, still: true))),
                  ),
              Positioned.fill(child: CustomPaint(painter: EnvelopePainter(front: true, lower: lower, upper: upper, ratio: ratio, light: white))),
              Positioned.fill(child: CustomPaint(painter: SealingPainter(names: of, size: 88, written: written, wax: wax, sealed: sealed, heat: heat, ratio: ratio, light: white))),
              Positioned.fill(child: CustomPaint(painter: SealStampPainter(near: near, opacity: stamp, ratio: ratio, light: white))),
            ],
          );
        },
      ),
    );
    for (final real in [true, false]) {
      await prepare(tester, physical: const Size(3500, 3300), dpr: 1);
      real ? await loadOwn(tester) : LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null;
      await show(
        tester,
        CoreSpace(
          pixelRatio: 1,
          child: ColoredBox(
            color: const Color(0xFF2A1A10),
            child: Stack(
              children: [
                at(0, lower: 0, upper: 0, sheets: 1),
                at(1, lower: 0, upper: 0),
                at(2, lower: .32, upper: 0),
                at(3, lower: .7, upper: .3),
                at(4, upper: .55),
                at(5, upper: .8),
                at(6, written: .6),
                at(7, written: 1, wax: .3, heat: .3),
                at(8, written: 1, wax: 1, heat: .4),
                at(9, written: 1, wax: 1, near: .4, stamp: 1),
                at(10, written: 1, wax: 1, near: 1, stamp: 1),
                at(11, written: 1, sealed: true, heat: .8, of: const ['Wanderleia', 'Maximilian']),
              ],
            ),
          ),
        ),
      );
      await snap(tester, 'v10_closing${real ? '' : '_drawn'}');
      expect(tester.takeException(), isNull);
    }
  });
}
