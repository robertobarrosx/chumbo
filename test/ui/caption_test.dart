import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The Table says each thing once, and takes its words with it.
void main() {
  const say = 'Tenho quatro pernas e nenhuma treme. E vocês?', other = 'Podem perder.';
  final letters = say.replaceAll(' ', '').length;
  final strip = find.byType(CaptionStrip);

  /// Ink and paper in sight, over a green nobody else uses: how much of the
  /// slip can be read, whatever its angle.
  Future<({int paper, int ink})> look(WidgetTester tester) async {
    final shot = await pixels(tester);
    var paper = 0, ink = 0;
    for (var i = 0; i < shot.rgba.length; i += 4) {
      final r = shot.rgba[i], g = shot.rgba[i + 1], b = shot.rgba[i + 2];
      if (r < g * .9) continue;
      paper++;
      if (r + g + b < 170) ink++;
    }
    return (paper: paper, ink: ink);
  }

  Future<List<UiCue>> begin(WidgetTester tester, {double dpr = .5}) async {
    await prepare(tester, physical: const Size(1000, 2222) * dpr, dpr: dpr);
    final heard = <UiCue>[];
    UiSounds.onCue = (c, _) => heard.add(c);
    addTearDown(() => UiSounds.onCue = null);
    return heard;
  }

  Future<void> put(WidgetTester tester, String? text, {double distance = 214, Object? line, Color light = const Color(0xFFFFFFFF)}) => show(
    tester,
    ColoredBox(
      color: const Color(0xFF00FF00),
      child: CoreSpace(pixelRatio: tester.view.devicePixelRatio, light: light, child: NarratorCaption(text: text, seat: 0, distance: distance, line: line)),
    ),
  );
  double away(WidgetTester tester) => tester.getCenter(strip).dy - 1111;

  testWidgets('a line is burnt once, from the first letter to the last', (tester) async {
    // At full density: thin strokes that move come and go in a coarser shot.
    final heard = await begin(tester, dpr: 1);
    await put(tester, say);
    final state = tester.state(strip);
    var before = 0.0;
    for (var t = 0; t < 2400; t += 60) {
      await tester.pump(const Duration(milliseconds: 60));
      // The world goes on around it: the light breathes, other pieces push it.
      if (t == 420) await put(tester, say, light: const Color(0xFFFFF0E0));
      if (t == 660) await put(tester, say, distance: 730);
      if (t == 900) await put(tester, say, distance: 366);
      expect(tester.state(strip), same(state), reason: 'at $t ms');
      final (:paper, :ink) = await look(tester);
      // The outline of the paper as it comes up counts for a hair; a line
      // begun again would lose all it had.
      expect(ink / paper, greaterThanOrEqualTo(before * .98 - .0005), reason: 'words went missing at $t ms');
      before = ink / paper;
    }
    expect(heard.where((c) => c == UiCue.burn).length, letters);
    expect(before, greaterThan(.05));
  });

  testWidgets('the paper never leaves without its words', (tester) async {
    final heard = await begin(tester);
    await put(tester, say);
    await settle(tester, 2600);
    final whole = await look(tester), full = whole.ink / whole.paper;
    for (final cut in [90, 200, 420, 900, 2600]) {
      await put(tester, null);
      await settle(tester, 600);
      expect(strip, findsNothing);
      await put(tester, say);
      for (var t = 0; t < cut; t += 10) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      heard.clear();
      await put(tester, null);
      var frames = 0;
      for (var t = 0; t < 400; t += 16) {
        final (:paper, :ink) = await look(tester);
        if (paper > whole.paper * .12) {
          // Thin strokes fade a little on paper seen edge-on.
          expect(ink / paper, greaterThan(full * .55), reason: 'blank paper folding, cut at $cut ms, $t ms later');
          frames++;
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(frames, greaterThan(0), reason: 'nothing was seen leaving, cut at $cut ms');
      expect(strip, findsNothing);
      expect(heard, isEmpty, reason: 'what was cut is written in silence');
    }
  });

  testWidgets('pushed aside it slides, burning on', (tester) async {
    await begin(tester);
    await put(tester, say);
    await settle(tester, 700);
    expect(away(tester), closeTo(214, .5));
    await put(tester, say, distance: 730);
    var before = away(tester);
    expect(before, closeTo(214, .5));
    for (var t = 0; t < 220; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
      final now = away(tester);
      expect(now, greaterThan(before));
      expect(now - before, lessThan(200), reason: 'a jump');
      before = now;
    }
    expect(before, closeTo(730, .5));
    // Called back half way there.
    await put(tester, say);
    await tester.pump(const Duration(milliseconds: 60));
    final half = away(tester);
    expect(half, inExclusiveRange(214, 730));
    await put(tester, say, distance: 730);
    await tester.pump();
    expect(away(tester), closeTo(half, 1));
    await settle(tester, 300);
    expect(away(tester), closeTo(730, .5));
  });

  testWidgets('one on its way out stays put, the next comes up in its own place', (tester) async {
    await begin(tester);
    await put(tester, say, line: 1);
    await settle(tester, 1000);
    await put(tester, other, line: 2, distance: 730);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.widget<CaptionStrip>(strip).text, say);
    expect(tester.getBottomLeft(strip).dy - 1111, lessThan(330), reason: 'the old one did not travel');
    await tester.pump(const Duration(milliseconds: 90));
    await tester.pump(const Duration(milliseconds: 10));
    expect(tester.widget<CaptionStrip>(strip).text, other);
    await settle(tester, 500);
    expect(away(tester), closeTo(730, .5));
    // Dismissed and moved in the same breath: it folds where it was.
    await put(tester, null, distance: 214);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getBottomLeft(strip).dy - 1111, greaterThan(700));
    await settle(tester, 300);
    expect(strip, findsNothing);
  });

  testWidgets('the same utterance is not written again, a new one is', (tester) async {
    final heard = await begin(tester);
    int burnt() => heard.where((c) => c == UiCue.burn).length;
    await put(tester, say, line: 7);
    await settle(tester, 500);
    expect(burnt(), inExclusiveRange(5, letters));
    await put(tester, null);
    await settle(tester, 500);
    heard.clear();
    await put(tester, say, line: 7);
    await settle(tester, 600);
    final back = await look(tester);
    await settle(tester, 2000);
    final (:paper, :ink) = await look(tester);
    expect(burnt(), 0);
    expect(back.ink / back.paper, closeTo(ink / paper, .004), reason: 'complete as soon as it is back');
    await put(tester, null);
    await settle(tester, 500);
    await put(tester, say, line: 8);
    await settle(tester, 2600);
    expect(burnt(), letters);
  });

  testWidgets('both ends hear the same, one of them crackles', (tester) async {
    final heard = await begin(tester);
    await show(tester, const ColoredBox(color: Color(0xFF00FF00), child: CoreSpace(pixelRatio: .5, child: NarratorCaption(text: say, distance: 300))));
    await settle(tester, 2600);
    expect([for (final e in strip.evaluate()) (e.renderObject! as RenderBox).localToGlobal((e.renderObject! as RenderBox).size.center(Offset.zero)).dy - 1111], unorderedEquals([closeTo(300, .5), closeTo(-300, .5)]));
    expect(heard.where((c) => c == UiCue.burn).length, letters);
  });
}
