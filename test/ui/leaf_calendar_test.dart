import 'dart:io';
import 'dart:ui' as ui;

import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/leaf.dart';
import 'package:chumbo/ui/screens/leaf_calendar.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// Monday, a little before the end of the year.
const today = Day(2026, 12, 28);

/// A pair that only ever tore leaves, so many days ago, and the step they got to each time:
/// 9 is the sun.
Map<String, Object?> only(Map<int, int> leaves, {List<String> names = const ['Ana', 'Beto'], Day now = today}) => {
  'people': [for (final n in names) {'name': n, 'wins': <String, int>{}, 'best': 0}],
  'days': [for (final MapEntry(key: ago, value: step) in leaves.entries) DayMark(now + -ago, steps: step - 1, flames: step * 3, asked: step * 3, inTune: step * 2).toJson()],
};
Page pair(Map<int, int> leaves, {Day now = today}) => Ledger.fromJson({'pages': [only(leaves, now: now)]}).recent.single;

LeafArt? leafArt;
Future<void> loadLeaf(WidgetTester tester) => tester.runAsync(() async {
  Future<ui.Image?> read(String name) async {
    final f = File('assets/img/$name.webp');
    return f.existsSync() ? (await (await ui.instantiateImageCodec(await f.readAsBytes())).getNextFrame()).image : null;
  }

  leafArt ??= (pad: await read('leaf_pad'), page: await read('leaf_page'));
});

class _Page extends CustomPainter {
  final void Function(Canvas c, Size s) art;
  _Page(this.art);

  @override
  void paint(Canvas canvas, Size size) {
    paintPaper(canvas, Offset.zero & size, seed: 520, age: .7, thickness: 3, shadow: false);
    art(canvas, size);
  }

  @override
  bool shouldRepaint(_Page old) => false;
}

void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  /// Three weeks without missing a day but for two, and the sun twice.
  final busy = {for (var i = 0; i < 26; i++) if (i != 12 && i != 19) i: const [5, 3, 9, 4, 6, 2, 1, 7, 5, 8, 9, 3, 1, 2, 4, 6][i % 16]};

  testWidgets('the calendar of a pair: how it looks', (tester) async {
    await prepare(tester, physical: const Size(1640, 1500) * 1.22, dpr: 1.22);
    await loadLeaf(tester);
    final all = LeafCalendar.of(pair(busy), today)!, begun = LeafCalendar.of(pair({0: 4}), today)!, gone = LeafCalendar.of(pair({for (var i = 40; i < 60; i += 2) i: i % 9 + 1}), today)!;
    await show(
      tester,
      CustomPaint(
        size: const Size(1640, 1500),
        painter: _Page((c, s) {
          all.paint(c, Rect.fromLTWH(34, 30, 732, LeafCalendar.heightOf(3)), 3);
          all.paint(c, Rect.fromLTWH(34, 400, 732, LeafCalendar.heightOf(6, 84)), 6);
          begun.paint(c, Rect.fromLTWH(860, 30, 732, LeafCalendar.heightOf(3, 76)), 3);
          gone.paint(c, Rect.fromLTWH(860, 420, 732, LeafCalendar.heightOf(5, 76)), 5);
        }),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await snap(tester, 'v9_calendar');
  });

  testWidgets('a page with nothing but leaves: how it looks', (tester) async {
    await prepare(tester, physical: const Size(1640, 1260) * 1.22, dpr: 1.22);
    await loadLeaf(tester);
    final all = LeafCalendar.of(pair(busy), today)!, begun = LeafCalendar.of(pair({0: 9}), today)!;
    await show(
      tester,
      CustomPaint(
        size: const Size(1640, 1260),
        painter: _Page((c, s) {
          all.paintAlone(c, const Rect.fromLTWH(60, 30, 680, 1200), leafArt);
          begun.paintAlone(c, const Rect.fromLTWH(890, 30, 680, 760), leafArt);
        }),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await snap(tester, 'v9_calendar_alone');
  });

  testWidgets('whole pages with a calendar on them: how they look', (tester) async {
    final samples = samplePages(Cellar.mirror, today);
    for (final (name, page) in [
      ('all', samples[0]),
      ('house', samples[1]),
      ('only', only(busy, names: const [longA, longB])),
      ('begun', only(const {0: 4})),
    ]) {
      for (final (size, where) in const [(phone, ''), (short, '_short')]) {
        await prepare(tester, physical: size, dpr: size.width / 407);
        await loadHero(tester);
        await loadLeaf(tester);
        await show(
          tester,
          Hero3(reading: true, child: LedgerScreen(key: UniqueKey(), ledger: Ledger.fromJson({'pages': [page], 'cellar': 'greed'}), today: today, leafArt: leafArt, onBack: nop, onChanged: nop, onRematch: (_, _) {})),
        );
        await settle(tester, 1800);
        await snap(tester, 'v9_ledger_$name$where');
        expect(tester.takeException(), isNull, reason: '$name$where');
        expect(type.under(onTable), everyElement(endsWith(Rotulo.jogo)), reason: '$name$where');
      }
    }
  });

  test('it ends with this week, unless they have been away for longer than that', () {
    LeafCalendar of(Map<int, int> leaves, {Day now = today}) => LeafCalendar.of(pair(leaves, now: now), now)!;
    const sunday = Day(2026, 12, 27);
    expect(LeafCalendar.of(pair(const {0: 1}), today)?.since, 1);
    expect([of(const {1: 1}).since, of(const {2: 1}).since, of(const {8: 1}).since, of(const {9: 1}).since], [1, 2, 2, 3], reason: 'weeks, from Sunday on, with the one that runs');
    expect(of({for (var i = 0; i < 90; i++) i: 3}).from(3), sunday + -14);
    expect(of(const {0: 1}).from(3), sunday, reason: 'who has just begun sees the weeks to come');
    expect(of(const {9: 1}).from(3), sunday + -14);
    expect(of({for (var i = 40; i < 90; i++) i: 3}).from(3), sunday + -56, reason: 'their last three weeks: the newest leaf is of the 18th of November');
    // Somebody set the clock back: the leaves are from tomorrow on.
    final back = LeafCalendar.of(pair(const {0: 4, 1: 2}), today + -30)!;
    expect([for (var n = 2; n < 10; n++) back.from(n).number <= (today + -30).number], everyElement(true));
    expect(LeafCalendar.of(Ledger.fromJson({'pages': [samplePages(Cellar.mirror, today)[2]]}).recent.single, today), isNull);
  });

  test('it says all that is in sight', () {
    final c = LeafCalendar.of(pair(const {0: 5, 1: 9, 40: 2}), today)!;
    expect(c.spoken(3), 'A folhinha: 3 folhas. 2 dias seguidos. Viram o sol uma vez. Hoje, 28 de dezembro, degrau 5. 27 de dezembro, amanheceu.');
    expect(c.spoken(0), 'A folhinha: 3 folhas. 2 dias seguidos. Viram o sol uma vez.');
  });

  testWidgets('all of it can be read', (tester) async {
    const weeks = 3, r = Rect.fromLTWH(34, 40, 732, 316);
    expect(r.height, LeafCalendar.heightOf(weeks));
    await prepare(tester, physical: const Size(800, 520) * 1.22, dpr: 1.22);
    final c = LeafCalendar.of(pair(busy), today)!;
    await show(tester, CustomPaint(size: const Size(800, 520), painter: _Page((canvas, s) {
      c.paint(canvas, r, weeks);
      c.paintLine(canvas, 420);
    })));
    await tester.pump();
    final shot = await pixels(tester), low = <String, double>{};
    const wide = (732 - 36) / 7, top = 40 + 112.0;
    for (var n = 0; n < 7 * weeks; n++) {
      final day = c.from(weeks) + n, k = shot.contrast(Rect.fromLTWH(34 + 18 + (n % 7) * wide + 9, top + n ~/ 7 * 64 + 12, 42, 30)), kind = day.compareTo(today) > 0 ? 'to come' : (n % 7 == 0 || day.feriado != null ? 'red' : 'black');
      low[kind] = k < (low[kind] ?? 99) ? k : low[kind]!;
    }
    for (var i = 0; i < 7; i++) {
      final k = shot.contrast(Rect.fromLTWH(34 + 18 + (i + .5) * wide - 18, top - 42, 36, 34));
      low['week'] = k < (low['week'] ?? 99) ? k : low['week']!;
    }
    low['bar'] = shot.contrast(const Rect.fromLTWH(72, 60, 190, 38), pale: true);
    low['run'] = shot.contrast(const Rect.fromLTWH(480, 60, 230, 38), pale: true);
    low['line'] = shot.contrast(const Rect.fromLTWH(176, 422, 170, 38));
    low['news'] = shot.contrast(const Rect.fromLTWH(500, 422, 244, 38));
    // ignore: avoid_print
    print('CALENDAR ${low.map((k, v) => MapEntry(k, v.toStringAsFixed(1)))}');
    expect(low.values, everyElement(greaterThan(4.5)));
  });

  testWidgets('whoever only listens hears it on any page, however short', (tester) async {
    final semantics = tester.ensureSemantics(), samples = samplePages(Cellar.mirror, today);
    for (final size in const [phone, short]) {
      for (final (page, want) in [(samples[0], '11 dias seguidos'), (samples[1], '2 dias seguidos'), (only(busy), '24 folhas')]) {
        await prepare(tester, physical: size, dpr: size.width / 407, sharp: false);
        await show(tester, LedgerScreen(key: UniqueKey(), ledger: Ledger.fromJson({'pages': [page], 'cellar': 'greed'}), today: today, onBack: nop, onChanged: nop, onRematch: (_, _) {}));
        await settle(tester, 1200);
        expect(find.bySemanticsLabel(RegExp('^A folhinha: .*$want')), findsOneWidget, reason: '$want, $size');
      }
    }
    semantics.dispose();
  });
}
