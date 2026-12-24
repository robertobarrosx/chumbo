import 'dart:math' as math;

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The count that stays in sight, in the corner beside the ring.
void main() {
  const margin = 40.0;

  /// The tag alone, over nothing, [margin] away from the edges.
  Future<void> put(WidgetTester tester, CountTag tag) => show(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(margin),
        child: SizedBox.fromSize(size: CountTag.size, child: CoreSpace(pixelRatio: 1, child: tag)),
      ),
    ),
  );

  Future<void> start(WidgetTester tester) => prepare(tester, physical: Size(CountTag.size.width + margin * 2, CountTag.size.height + margin * 2), dpr: 1);

  Future<Shot> look(WidgetTester tester, CountTag tag) async {
    await tester.pumpWidget(const SizedBox());
    await put(tester, tag);
    await tester.pump();
    return pixels(tester);
  }

  /// Everything that is not the same in [a] and [b], in the units of the tag.
  Rect? change(Shot a, Shot b, {int least = 30}) {
    Rect? all;
    for (var i = 0; i < a.rgba.length; i += 4) {
      if ([0, 1, 2].every((k) => (a.rgba[i + k] - b.rgba[i + k]).abs() < least)) continue;
      final r = Rect.fromLTWH(i ~/ 4 % a.width - margin, i ~/ 4 ~/ a.width - margin, 1, 1);
      all = all?.expandToInclude(r) ?? r;
    }
    return all;
  }

  testWidgets('fills its corner, clear of the ring and of the tray, and hides what is under it', (tester) async {
    await start(tester);
    for (final (tag, at, corner) in const [
      (CountTag(live: 3, total: 5, coin: true), CountTag.origin, Rect.fromLTRB(4, 1386, 186, 1548)),
      (CountTag(live: null, total: 5, leftHanded: true), CountTag.originLeftHanded, Rect.fromLTRB(814, 1386, 996, 1548)),
    ]) {
      final shot = await look(tester, tag);
      for (var y = 0; y < shot.height; y++) {
        final solid = [for (var x = 0; x < shot.width; x++) if (shot.rgba[(y * shot.width + x) * 4 + 3] > 250) x];
        if (solid.isEmpty) continue;
        expect(solid.last - solid.first + 1, solid.length, reason: 'a hole in row $y');
        for (final x in [solid.first, solid.last]) {
          final p = at + Offset(x + .5 - margin, y + .5 - margin);
          expect(corner.contains(p), isTrue, reason: '$p');
          expect((p - const Offset(500, 1111)).distance, greaterThan(441 + 4), reason: '$p');
        }
      }
      // And it is no smaller than it says.
      expect(shot.rgba[((margin + 76).round() * shot.width + margin.round() + 1) * 4 + 3], 255);
    }
  });

  testWidgets('the figures are big enough for the other side of an arm', (tester) async {
    await start(tester);
    final three = await look(tester, const CountTag(live: 3, total: 6)), eight = await look(tester, const CountTag(live: 8, total: 11)), more = await look(tester, const CountTag(live: 3, total: 11));
    expect(change(three, eight)!.height, greaterThan(60));
    expect(change(three, more)!.height, greaterThan(60));
    expect(change(await look(tester, const CountTag(live: null, total: 3)), await look(tester, const CountTag(live: null, total: 8)))!.height, greaterThan(72));
  });

  testWidgets('told apart without colour', (tester) async {
    await start(tester);
    final one = await look(tester, const CountTag(live: 1, total: 2)), eight = await look(tester, const CountTag(live: 8, total: 16));
    // Where only the 8 has ink, the 1 shows what is behind it.
    ({double figure, double hull, double contrast}) at(double left) {
      final ink = <double>[], bare = <double>[], ratio = <double>[];
      for (var y = margin.round() + 34; y < margin + 98; y++) {
        for (var x = (margin + left).round(); x < margin + left + 54; x++) {
          final a = one.light(x, y), b = eight.light(x, y), c = (math.max(a, b) + .05) / (math.min(a, b) + .05);
          if (c < 1.6 || (a > b) != (left > 80)) continue;
          ink.add(b);
          bare.add(a);
          ratio.add(c);
        }
      }
      double middle(List<double> l, [double at = .5]) => (l..sort())[(l.length * at).floor()];
      return (figure: middle(ink), hull: middle(bare), contrast: middle(ratio, .2));
    }

    final live = at(19), blank = at(91);
    // Four fifths of every stroke stand out from the very hull behind them.
    expect(live.contrast, greaterThan(4.5));
    expect(blank.contrast, greaterThan(4.5));
    // Pale on dark against dark on pale, whatever their hue.
    expect(live.figure, greaterThan(live.hull));
    expect(blank.figure, lessThan(blank.hull));
    expect(blank.hull, greaterThan(live.hull * 5));
  });

  testWidgets('a new figure turns in and stops, the other stays put', (tester) async {
    await start(tester);
    const before = CountTag(live: 3, total: 5), after = CountTag(live: 2, total: 4);
    final still = await look(tester, before), done = await look(tester, after);
    await tester.pumpWidget(const SizedBox());
    await put(tester, before);
    await tester.pump();
    await put(tester, after);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final midway = await pixels(tester);
    for (final end in [still, done]) {
      final r = change(end, midway)!;
      expect(r.width, greaterThan(30));
      expect(r.right, lessThan(80), reason: 'only the live one moves');
    }
    await tester.pump(const Duration(milliseconds: 155));
    expect(change(done, await pixels(tester)), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(CountTag.turn, lessThan(const Duration(milliseconds: 250)));
  });

  testWidgets('the coin says that something turned, never what', (tester) async {
    await start(tester);
    Rect? coin;
    for (final (live, total) in const [(3, 5), (1, 8), (0, 1), (null, 4)]) {
      final r = change(await look(tester, CountTag(live: live, total: total)), await look(tester, CountTag(live: live, total: total, coin: true)))!;
      expect(r.top, greaterThan(98), reason: 'below the figures');
      expect(r.center.dx, closeTo(82, 2), reason: 'half way between the two');
      if (live != null) expect(r, coin ??= r);
    }
    // It jumps in and is there for good.
    await look(tester, const CountTag(live: 3, total: 5));
    await put(tester, const CountTag(live: 3, total: 5, coin: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 245));
    expect(change(await pixels(tester), await look(tester, const CountTag(live: 3, total: 5, coin: true))), isNull);
  });

  testWidgets('says out loud what it shows, and lets fingers through', (tester) async {
    await start(tester);
    var under = 0;
    Future<void> over(CountTag tag) => show(
      tester,
      Stack(
        children: [
          Positioned.fill(child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: (_) => under++)),
          Positioned(left: margin, top: margin, child: CoreSpace(pixelRatio: 1, child: tag)),
        ],
      ),
    );
    await over(const CountTag(live: 3, total: 5));
    expect(find.bySemanticsLabel(Rotulo.carga(3, 2)), findsOne);
    await tester.tapAt(Offset(margin, margin) + CountTag.size.center(Offset.zero));
    expect(under, 1);
    await over(const CountTag(live: 3, total: 5, coin: true));
    expect(find.bySemanticsLabel(RegExp('${RegExp.escape(Rotulo.carga(3, 2))}.*${RegExp.escape(Dica.moeda.texto)}')), findsOne);
    await over(const CountTag(live: null, total: 5));
    expect(find.bySemanticsLabel(Rotulo.cartuchos(5)), findsOne);
    await tester.pump(CountTag.turn * 1.5);
  });

  testWidgets('once prepared, nothing is left to bake in a match', (tester) async {
    await start(tester);
    Bakery.clear();
    for (final left in [false, true]) {
      CountTag.prepare(1, leftHanded: left);
    }
    final ready = Bakery.bytes;
    for (final left in [false, true]) {
      for (var n = 0; n <= 8; n++) {
        await put(tester, CountTag(live: n, total: 8, coin: n.isOdd, leftHanded: left));
        await tester.pump(const Duration(milliseconds: 60));
        await put(tester, CountTag(live: null, total: n, leftHanded: left));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }
    expect(Bakery.bytes, ready);
  });
}
