import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/blind_cloth.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The cloth over the eyes of one person: it hides everything on that side on
/// any screen, costs nothing while it falls, and goes dark when eyes are shut.
void main() {
  const orders = [Rotulo.fecheOsOlhos, Rotulo.olhosFechados, Rotulo.podeOlhar, Rotulo.olheParaOLado], note = Rotulo.dedoAteOSino;
  const ground = Color(0xFF2E7D32), side = BlindCloth.bleed;
  final type = TypeAudit()..listen();

  /// The half of the table and all of the bleed, on a green that no part of the
  /// cloth has.
  Future<void> half(WidgetTester tester, Widget cloth) async {
    tester.view.physicalSize = const Size(1000 + side * 2, 1111 + side);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      ColoredBox(
        color: ground,
        child: Stack(children: [Positioned(left: side, top: 0, width: BlindCloth.size.width, height: BlindCloth.size.height, child: CoreSpace(pixelRatio: 1, child: cloth))]),
      ),
    );
  }

  /// Rows that still show the table somewhere, even in the shadow of the cloth,
  /// and the brightest thing on view.
  (Set<int>, int) read(Shot s, [Rect? where]) {
    final bare = <int>{}, r = where ?? Rect.fromLTWH(0, 0, s.width.toDouble(), s.height.toDouble());
    var top = 0;
    for (var y = r.top.round(); y < r.bottom; y++) {
      for (var x = r.left.round(); x < r.right; x++) {
        final o = (y * s.width + x) * 4;
        if (s.rgba[o + 1] > s.rgba[o] + 14) bare.add(y);
        top = math.max(top, s.rgba[o]);
      }
    }
    return (bare, top);
  }

  testWidgets('unrolls from the middle to past every edge, and never bakes on the way', (tester) async {
    await prepare(tester);
    BlindCloth.prepare(1, words: orders, note: note, painted: true);
    final ready = Bakery.bytes;
    Widget at(double fall, {ThumbState? mark = ThumbState.idle}) => BlindCloth(fall: fall, words: orders.first, note: note, mark: mark);
    await half(tester, at(.001, mark: null));
    expect(Bakery.bytes, ready, reason: 'not everything was prepared');
    // The mark comes with the table: it has been in use since the draw.
    await half(tester, at(.001));
    final bytes = Bakery.bytes;
    await half(tester, at(0));
    expect(read(await pixels(tester)).$1, hasLength(1111 + side.round()), reason: 'something lies there before it falls');
    var bare = 1111 + side.round() + 1;
    for (var i = 1; i <= 20; i++) {
      await half(tester, at(i / 20));
      final rows = read(await pixels(tester)).$1;
      expect(rows.length, lessThanOrEqualTo(bare), reason: 'goes back at $i');
      bare = rows.length;
    }
    expect(bare, 0, reason: 'the table shows');
    expect(Bakery.bytes, bytes, reason: 'painted while falling');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('orders are enormous, in their place, and one at a time', (tester) async {
    await prepare(tester);
    for (final w in orders) {
      type.under(0);
      await half(tester, BlindCloth(key: ValueKey(w), fall: 1, words: w, note: note));
      await settle(tester, 400);
      expect(type.under(toAct), isEmpty, reason: '$w');
      final shot = await pixels(tester);
      expect(shot.contrast(const Rect.fromLTWH(side + 60, 100, 880, 350), pale: true), greaterThan(4.5), reason: '$w');
      // Between y 1180 and 1590 of the seat, and inside the screen.
      for (final r in const [Rect.fromLTWH(side, 40, 1000, 30), Rect.fromLTWH(side, 482, 1000, 60), Rect.fromLTWH(side, 70, 26, 410), Rect.fromLTWH(side + 974, 70, 26, 410)]) {
        expect(read(shot, r).$2, lessThan(120), reason: '$w spills into $r');
      }
    }
    // While one order takes the place of another, only one is there.
    await half(tester, BlindCloth(fall: 1, words: orders[0]));
    await settle(tester, 300);
    await half(tester, BlindCloth(fall: 1, words: orders[1], dim: true));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(orders.where((w) => find.byKey(ValueKey(w)).evaluate().isNotEmpty), hasLength(1));
    }
    expect(find.byKey(ValueKey(orders[1])), findsOneWidget);
  });

  testWidgets('does not shine on a face, but a lost finger finds the mark', (tester) async {
    await prepare(tester);
    Future<int> brightest(BlindCloth c, [Rect? where]) async {
      await half(tester, c);
      await settle(tester, 700);
      return read(await pixels(tester), where).$2;
    }

    const mark = Rect.fromLTWH(side + 370, 504, 260, 260);
    final open = await brightest(BlindCloth(fall: 1, words: orders[1], note: note, mark: ThumbState.held));
    final dark = await brightest(BlindCloth(fall: 1, words: orders[1], note: note, mark: ThumbState.held, dim: true));
    expect(open, greaterThan(200));
    expect(dark, inInclusiveRange(30, 72));
    final lost = await brightest(BlindCloth(fall: 1, words: orders[1], note: note, mark: ThumbState.warning, dim: true), mark);
    expect(lost, greaterThan(120));
  });

  testWidgets('takes the cloth from the workshop, whatever its size', (tester) async {
    await prepare(tester);
    final cloth = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder(), c = Canvas(recorder);
      c.drawRect(const Rect.fromLTWH(0, 0, 500, 560), Paint()..color = const Color(0xFF201C24));
      // Its hem, and a mark near the left edge to see it mirrored.
      c.drawRect(const Rect.fromLTWH(0, 500, 500, 60), Paint()..color = const Color(0xFFE0E0FF));
      c.drawRect(const Rect.fromLTWH(20, 100, 10, 10), Paint()..color = const Color(0xFFFF00FF));
      return recorder.endRecording().toImage(500, 560);
    }))!;
    addTearDown(cloth.dispose);
    await half(tester, BlindCloth(cloth: cloth, fall: 1, words: orders.first));
    await settle(tester, 300);
    final shot = await pixels(tester);
    (int, int, int) at(int x, int y) {
      final o = (y * shot.width + x) * 4;
      return (shot.rgba[o], shot.rgba[o + 1], shot.rgba[o + 2]);
    }

    // The hem goes to the middle, and the rest off the other three sides.
    expect(at(20, 0), (224, 224, 255), reason: 'the hem is not in the middle');
    expect(at(20, 90), (32, 28, 36), reason: 'it was not turned over');
    final y = (1111 - 105 * (1111 + 54) / 560).round(), past = 1111 * 2 - y;
    expect(at(side.round() + 50, y), (255, 0, 255));
    expect(at(side.round() - 50, y), (255, 0, 255), reason: 'not mirrored past the side');
    expect(at(side.round() + 50, past), (255, 0, 255), reason: 'not mirrored past the edge of the table');
    expect(read(shot).$1, isEmpty);
  });

  testWidgets('the real cloth hides, reads and goes dark as well', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    final cloth = clothSprite;
    if (cloth == null) return markTestSkipped('no assets/img/blind_cloth.webp');
    Future<Shot> look(BlindCloth c) async {
      await half(tester, c);
      await settle(tester, 700);
      return pixels(tester);
    }

    // Its ragged hem lies past the middle: from there on nothing shows through.
    const seen = Rect.fromLTWH(0, 0, 1000 + side * 2, 1111 + side);
    for (final w in orders) {
      final shot = await look(BlindCloth(key: ValueKey(w), cloth: cloth, fall: 1, words: w, note: note, mark: ThumbState.held));
      expect(read(shot, seen).$1, isEmpty, reason: 'the table shows');
      expect(shot.contrast(const Rect.fromLTWH(side + 60, 100, 880, 350), pale: true), greaterThan(4.5), reason: '$w');
      expect(shot.contrast(const Rect.fromLTWH(side + 200, 770, 600, 64), pale: true), greaterThan(4.5), reason: note);
    }
    final dark = await look(BlindCloth(cloth: cloth, fall: 1, words: orders[1], note: note, mark: ThumbState.held, dim: true));
    expect(read(dark, seen).$2, inInclusiveRange(20, 72));
    final lost = await look(BlindCloth(cloth: cloth, fall: 1, words: orders[1], note: note, mark: ThumbState.warning, dim: true));
    expect(read(lost, const Rect.fromLTWH(side + 370, 504, 260, 260)).$2, greaterThan(120));
  });

  testWidgets('is said out loud and lets fingers through', (tester) async {
    final spoken = tester.ensureSemantics();
    await prepare(tester, sharp: false);
    var down = 0;
    await tester.pumpWidget(
      host(
        Stack(
          children: [
            Positioned.fill(child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: (_) => down++)),
            Positioned(left: 0, top: 0, width: 1000, height: 1111, child: BlindCloth(fall: 1, words: orders.first, note: note, mark: ThumbState.idle)),
          ],
        ),
      ),
    );
    await tester.tapAt(const Offset(200, 200));
    expect(down, 1);
    expect(find.bySemanticsLabel('FECHE OS OLHOS. $note'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    spoken.dispose();
  });
}
