import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/prebake.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

const names = ['Brasa', 'Cinza'];
final tools = [
  for (final (glyph, label) in const [(Glyph.sound, Rotulo.efeitos), (Glyph.music, Rotulo.musica), (Glyph.vibration, Rotulo.vibracao)])
    PauseTool(on: glyph, off: glyph, label: label, active: true, onTap: () {}),
];

/// Words of the moment have to be written when they are said. All the rest is
/// painted behind the curtain.
bool said(Object key) => switch (key) {
  'caption-paper' || ('burnt', _, _) || ('mask', ('caption', _, _)) || ('rule-strip', _) || ('text', _, _) || ('text', _, _, _) => true,
  ('question', _, _) || ('slate', _, _, _, _) || ('law', _, _, _, _) => true,
  _ => '$key'.startsWith('(text,') || '$key'.startsWith('(glyph,'),
};

/// The word on the mark that a painting is for.
String? marked(Object key) => switch (key) {
  ('thumb', _, final String word) || ('mask', ('thumb-word', _, final String word)) => word,
  _ => null,
};

/// Pixels on the phone of a surface that these tests paint at a quarter.
int onPhone(int pixels) => (pixels / (coarse * coarse)).round();

Future<void> bake(WidgetTester tester, GameMode mode, {Cellar depth = Cellar.door, bool letters = false}) async {
  var done = false;
  await show(tester, Prebake(mode: mode, names: names, tools: tools, depth: depth, letters: letters, onDone: () => done = true));
  for (var i = 0; i < 100 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(done, isTrue);
}

void main() {
  tearDown(() {
    Bakery.onPaint = null;
    UiSounds.onCue = null;
    UiSounds.onSound = null;
    Bakery.clear();
  });

  testWidgets('the table is laid in silence, however long a phone takes over each piece', (tester) async {
    await prepare(tester, sharp: false);
    final heard = <Object>[];
    UiSounds.onCue = (cue, _) => heard.add(cue);
    UiSounds.onSound = (name, _) => heard.add(name);
    for (final (mode, depth, leaf) in [for (final m in GameMode.values) (m, Cellar.door, null), (GameMode.house, Cellar.bottom, const Day(2026, 12, 30))]) {
      Bakery.clear();
      var done = false;
      await show(tester, Prebake(key: ValueKey((mode, depth)), mode: mode, names: names, tools: tools, count: true, depth: depth, letters: true, leaf: leaf, treat: true, onDone: () => done = true));
      for (var i = 0; i < 100 && !done; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(done, isTrue);
      expect(heard, isEmpty, reason: '${mode.name}, ${depth.name}');
    }
  });

  for (final (mode, depth) in [for (final m in GameMode.values) (m, Cellar.door), (GameMode.house, Cellar.bottom)]) {
    testWidgets('${mode.name}, ${depth.name}: the first turn and the first pause find everything painted', (tester) async {
      await prepare(tester, sharp: false);
      Bakery.clear();
      await bake(tester, mode, depth: depth);
      final ready = onPhone(Bakery.bytes) / 1048576;

      final s = Sim(mode, 3, depth: depth), d = s.d, late = <String>{};
      var when = 'on the way';
      Bakery.onPaint = (key, pixels) {
        if (onPhone(pixels) > 20000 && !said(key)) late.add('$key $when at ${s.t.toStringAsFixed(1)}: ${onPhone(pixels) ~/ 1000}k');
      };
      await show(
        tester,
        FittedBox(
          child: SizedBox.fromSize(
            size: coreSize,
            child: CoreSpace(pixelRatio: tester.view.physicalSize.width / 1000, child: Hud(d, tools: tools)),
          ),
        ),
      );
      Future<void> run(double seconds) async {
        for (final end = s.t + seconds; s.t < end;) {
          for (var i = 0; i < 3; i++) {
            await s.step();
          }
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      d.play(first: null);
      while (!d.open && s.t < 90) {
        await run(.1);
      }
      expect(d.open, isTrue, reason: 'nobody was ever asked anything');
      s.hands = false;
      when = 'at the first turn';
      await run(.6);
      d.padDown(d.asked, 1);
      when = 'under the first finger';
      await run(.3);
      d.padUp(d.asked);
      await run(.3);
      // Where a fuse is burning, the pause waits for the end of the move.
      s.hands = true;
      when = 'on the way to the first pause';
      while (!d.paused && s.t < 200) {
        if (!d.pausePending) d.askPause();
        await run(.3);
      }
      expect(d.paused, isTrue, reason: 'the pause never came');
      when = 'in the first pause';
      await run(1.5);
      expect(late, isEmpty, reason: 'painted while people play:\n${late.join('\n')}');
      expect(ready, lessThan(Bakery.budget / 1048576), reason: 'too much to keep on a phone');

      Bakery.onPaint = null;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 9));
    });
  }

  testWidgets('a letter is painted while it is still sealed, on both sides, and nothing of it when it turns', (tester) async {
    await prepare(tester, sharp: false);
    for (final gift in const [Gift.vest, Gift.tab, Gift.laws, Gift.house]) {
      Bakery.clear();
      final mode = gift == Gift.house ? GameMode.house : GameMode.classic;
      await bake(tester, mode, letters: true);
      final s = Sim(mode, 3), d = s.d, late = <String>{};
      await show(
        tester,
        FittedBox(
          child: SizedBox.fromSize(
            size: coreSize,
            child: CoreSpace(pixelRatio: tester.view.physicalSize.width / 1000, child: Hud(d, tools: tools)),
          ),
        ),
      );
      var watching = false;
      // Of the marks that take turns under it, one a frame.
      final marks = <String>{}, all = <String>{}, address = <LetterStep?>[];
      Bakery.onPaint = (key, pixels) {
        if (key case ('address', _)) address.add(d.letter?.step);
        if (marked(key) case final word?) marks.add(word);
        if (watching && onPhone(pixels) > 20000 && !said(key)) late.add('$key in ${d.letter?.step}, turned ${d.letter?.turn.value.toStringAsFixed(2)}: ${onPhone(pixels) ~/ 1000}k');
      };
      d.play(sealed: gift, guise: GameMode.classic);
      while (d.letter?.step != LetterStep.leaving && s.t < 90) {
        watching = d.letter?.step == LetterStep.opening || d.letter?.step == LetterStep.reading && d.letter!.ink.value > .3 || d.letter?.step == LetterStep.gift;
        await s.step();
        marks.clear();
        await tester.pump(const Duration(milliseconds: 33));
        expect(marks.length, lessThan(2), reason: '${d.letter?.step}: $marks');
        all.addAll(marks);
      }
      // The first was painted behind the curtain.
      expect(all, {Rotulo.virem, Rotulo.guardem});
      expect(address, [LetterStep.coming], reason: 'the envelope has it on when it comes out of the drawer');
      expect(d.letter?.step, LetterStep.leaving);
      expect(late, isEmpty, reason: '${gift.name}:\n${late.join('\n')}');
      Bakery.onPaint = null;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 9));
    }
  });

  testWidgets('a piece that is a hair wider while it moves is still the same piece', (tester) async {
    await prepare(tester, sharp: false);
    Bakery.clear();
    var painted = 0;
    Bakery.onPaint = (_, _) => painted++;
    void ask(double width) => Bakery.get('plaque', Rect.fromLTWH(0, 0, width, 64), 1, (c) {});
    ask(620);
    // What is left between two edges after sums and halves.
    ask(620 + 1e-9);
    ask(620 - 1e-9);
    expect(painted, 1);
    ask(621);
    expect(painted, 2);
  });

  testWidgets('what was painted for a match stays, whatever comes and goes', (tester) async {
    await prepare(tester, sharp: false);
    final budget = Bakery.budget, room = Bakery.room;
    addTearDown(() {
      Bakery.budget = budget;
      Bakery.room = room;
    });
    Bakery.clear();
    final painted = <Object>[];
    Bakery.onPaint = (key, _) => painted.add(key);
    void ask(Object key) => Bakery.get(key, const Rect.fromLTWH(0, 0, 64, 64), 1, (c) {});
    const one = 64 * 64 * 4;
    Bakery.budget = 10 * one;
    Bakery.room = 4 * one;

    ask('menu');
    Bakery.keep();
    for (var i = 0; i < 8; i++) {
      ask(('kept', i));
    }
    Bakery.kept();
    expect(Bakery.bytes, 9 * one);
    for (var i = 0; i < 30; i++) {
      ask(('passing', i));
    }
    expect(Bakery.bytes, 12 * one, reason: 'what comes and goes has its own room');
    painted.clear();
    for (var i = 0; i < 8; i++) {
      ask(('kept', i));
    }
    ask(('passing', 29));
    expect(painted, isEmpty);
    ask('menu');
    expect(painted, ['menu'], reason: 'nobody needed it any more');

    // With the phone short of memory only the last one is left of the others.
    Bakery.spare();
    expect(Bakery.bytes, 9 * one);

    // Away from the table it is like all the rest.
    Bakery.release();
    for (var i = 30; i < 60; i++) {
      ask(('passing', i));
    }
    expect(Bakery.bytes, 10 * one);
    painted.clear();
    ask(('kept', 0));
    expect(painted, [('kept', 0)]);
  });
}
