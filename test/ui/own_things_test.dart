import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/own_things.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

Future<void> loadOwn(WidgetTester tester) async {
  LetterArt.seal = await picture(tester, 'seal');
  LetterArt.envelope = await picture(tester, 'env');
  LetterArt.paper = await picture(tester, 'letter_paper');
  LetterArt.pencil = await picture(tester, 'pencil_stub');
  LetterArt.inside = await picture(tester, 'env_inside');
}

void main() {
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null);

  testWidgets('things of two people', (tester) async {
    Widget it(double x, double y, String key, void Function(Canvas c) paint, [double k = 1]) => Positioned(
      left: x,
      top: y,
      child: Transform.scale(
        scale: k,
        alignment: Alignment.topLeft,
        child: Baked(bakeKey: key, bleed: const EdgeInsets.all(90), paint: (c, s) => paint(c), child: const SizedBox(width: 780, height: 510)),
      ),
    );
    for (final real in [true, false]) {
      await prepare(tester, physical: const Size(1800, 1900), dpr: 1);
      if (real) await loadOwn(tester);
      if (!real) LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null;
      await show(
        tester,
        Room(
          child: Stack(
            children: [
              it(60, 40, 'a $real', (c) => paintParcel(c, const ['Ana', 'Beto'], 76)),
              it(920, 40, 'b $real', (c) => paintParcel(c, const ['Wanderleia', 'Maximilian'], 76)),
              it(60, 640, 'c $real', (c) => paintBundle(c, const ['Ana', 'Beto'], 3, 76)),
              it(920, 640, 'd $real', (c) => paintBundle(c, const ['Wanderleia', 'Maximilian'], 1, 76)),
              it(60, 1300, 'e $real', (c) {
                paintBlank(c);
                c
                  ..translate(300, 200)
                  ..rotate(.2);
                paintPencil(c);
              }),
              it(1000, 1300, 'f $real', (c) => paintParcel(c, const ['Ana', 'Beto'], 76), .477),
              it(1400, 1300, 'g $real', (c) => paintBundle(c, const ['Ana', 'Beto'], 5, 80), .42),
              it(1000, 1600, 'h $real', (c) => paintParcel(c, const ['Wanderleia', 'Maximilian'], 94), .385),
              it(1400, 1600, 'i $real', (c) => paintBundle(c, const ['Wanderleia', 'Maximilian'], 2, 88), .42),
            ],
          ),
        ),
      );
      await snap(tester, 'v10_things${real ? '' : '_drawn'}');
    }
  });
}
