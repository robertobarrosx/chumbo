import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/hud/bet.dart';
import 'package:chumbo/ui/motion.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// Odd or even: the bet, the knocks, the sum. And the signal of the rope.
void main() {
  const even = 'PAR É SEU', odd = 'ÍMPAR É SEU';
  final type = TypeAudit()..listen();

  /// One unit of the table per logical pixel, everything in its place.
  Future<void> table(WidgetTester tester, Offset at, Size size, Widget? piece) async {
    tester.view.physicalSize = const Size(1000, 2222);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF3A0E0A),
        child: Stack(children: [Positioned(left: at.dx, top: at.dy, width: size.width, height: size.height, child: HudSlot(instant: true, child: piece))]),
      ),
    );
  }

  Future<void> bet(WidgetTester tester, {String text = even, bool ready = false, int beat = 0}) => table(tester, BetPlaque.origin, BetPlaque.size, BetPlaque(text: text, ready: ready, beat: beat));

  double bright(Shot s, Rect r) {
    var sum = 0, n = 0;
    for (var y = r.top.round(); y < r.bottom; y++) {
      for (var x = r.left.round(); x < r.right; x++) {
        final o = (y * s.width + x) * 4;
        sum += s.rgba[o] + s.rgba[o + 1] + s.rgba[o + 2];
        n += 3;
      }
    }
    return sum / n;
  }

  /// Where the flame of each match goes, over its head, and the seal.
  final flames = [for (final x in const [80.0, 200.0, 320.0]) Rect.fromCenter(center: BetPlaque.origin + Offset(x + 3, -20), width: 14, height: 30)];
  final seal = const Rect.fromLTWH(444, 20, 280, 64).shift(BetPlaque.origin);

  testWidgets('each knock lights its match, on the frame it is told', (tester) async {
    await prepare(tester);
    await bet(tester, ready: true);
    await settle(tester, 700);
    final dark = await pixels(tester), bytes = Bakery.bytes;
    for (var n = 1; n <= 3; n++) {
      await bet(tester, ready: true, beat: n);
      final now = await pixels(tester);
      for (var i = 0; i < 3; i++) {
        final more = bright(now, flames[i]) - bright(dark, flames[i]);
        i < n ? expect(more, greaterThan(100), reason: 'match $i is out at knock $n') : expect(more.abs(), lessThan(25), reason: 'match $i burns at knock $n');
      }
      expect(Bakery.bytes, bytes, reason: 'something was painted on the frame of knock $n');
      await settle(tester, 600);
    }
    // Back to waiting: a finger was taken away by the system.
    await bet(tester, ready: true);
    await tester.pump();
    final again = await pixels(tester);
    for (final f in flames) {
      expect((bright(again, f) - bright(dark, f)).abs(), lessThan(4));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'something still runs with no fire');
  });

  testWidgets('the seal lights at once, dims in a breath, and looks the same for everybody', (tester) async {
    await prepare(tester);
    await bet(tester);
    await settle(tester, 700);
    final off = await pixels(tester), bytes = Bakery.bytes;
    await bet(tester, ready: true);
    final on = await pixels(tester);
    expect(bright(on, seal) - bright(off, seal), greaterThan(50));
    expect(Bakery.bytes, bytes);
    await settle(tester, 400);
    expect((await pixels(tester)).contrast(seal), greaterThan(4.5));
    await bet(tester);
    await settle(tester, 250);
    expect((await pixels(tester)).rgba, off.rgba);
    expect(off.contrast(seal), greaterThan(2.6), reason: 'nobody can tell what is missing');

    List<int> cut(Shot s) => [
      for (var y = seal.top.round(); y < seal.bottom; y++) ...s.rgba.sublist((y * s.width + seal.left.round()) * 4, (y * s.width + seal.right.round()) * 4),
    ];
    final both = <List<int>>[];
    for (final text in [even, odd]) {
      await table(tester, BetPlaque.origin, BetPlaque.size, BetPlaque(key: ValueKey(text), text: text, ready: true));
      await settle(tester, 700);
      both.add(cut(await pixels(tester)));
    }
    expect(both.first, both.last);
  });

  testWidgets('sizes and contrast', (tester) async {
    await prepare(tester);
    final word = const Rect.fromLTWH(60, 118, 640, 104).shift(BetPlaque.origin);
    for (final text in [even, odd]) {
      await table(tester, BetPlaque.origin, BetPlaque.size, BetPlaque(key: ValueKey(text), text: text));
      await settle(tester, 700);
      expect((await pixels(tester)).contrast(word, pale: true), greaterThan(4.5), reason: text);
    }
    for (final (sum, parity, detail, mine) in [(4, 'PAR', 'Você leva um item', true), (3, 'ÍMPAR', 'Ninguém leva nada', false), (1, 'ÍMPAR', 'Você não mostrou os dedos', false), (0, 'PAR', 'Ninguém mostrou', false)]) {
      type.under(0);
      await table(tester, SumPlaque.origin, SumPlaque.size, SumPlaque(key: ValueKey(detail), sum: sum, parity: parity, detail: detail, mine: mine));
      await settle(tester, 700);
      expect(type.under(toAct), isEmpty, reason: detail);
      final shot = await pixels(tester);
      for (final r in const [Rect.fromLTWH(40, 30, 160, 190), Rect.fromLTWH(270, 34, 430, 130), Rect.fromLTWH(240, 176, 480, 44)]) {
        expect(shot.contrast(r.shift(SumPlaque.origin), pale: !mine), greaterThan(4.5), reason: '$detail $r');
      }
    }
    // Nobody showed a finger: no number, and the words take its place.
    final spoken = tester.ensureSemantics();
    type.under(0);
    await table(tester, SumPlaque.origin, SumPlaque.size, const SumPlaque(key: ValueKey('nobody'), sum: null, parity: 'NINGUÉM', detail: 'Ninguém leva nada', mine: false));
    await settle(tester, 700);
    expect(type.under(toAct), isEmpty);
    final shot = await pixels(tester);
    for (final r in const [Rect.fromLTWH(60, 34, 640, 130), Rect.fromLTWH(160, 176, 440, 44)]) {
      expect(shot.contrast(r.shift(SumPlaque.origin), pale: true), greaterThan(4.5), reason: '$r');
    }
    expect(find.bySemanticsLabel('NINGUÉM. Ninguém leva nada'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    spoken.dispose();
  });

  testWidgets('the sum covers the bet from its first frame and lands once', (tester) async {
    await prepare(tester);
    final heard = <UiCue>[];
    UiSounds.onCue = (cue, _) => heard.add(cue);
    addTearDown(() => UiSounds.onCue = null);
    await bet(tester, ready: true, beat: 3);
    await settle(tester, 700);
    heard.clear();
    await table(tester, SumPlaque.origin, SumPlaque.size, const SumPlaque(sum: 2, parity: 'PAR', detail: 'Rival leva um item', mine: false));
    expect(find.byType(BetPlaque), findsNothing);
    expect(tester.widgetList<Opacity>(find.byType(Opacity)).where((o) => o.opacity < 1), isEmpty, reason: 'the table shows through');
    await settle(tester, 700);
    expect(heard, [UiCue.cardLand]);
  });

  testWidgets('the signal is there on the first frame, in place after 90 ms, and leaves', (tester) async {
    await prepare(tester);
    GoStamp.prepare(1);
    final bytes = Bakery.bytes, heard = <UiCue>[];
    UiSounds.onCue = (cue, _) => heard.add(cue);
    addTearDown(() => UiSounds.onCue = null);
    await table(tester, GoStamp.origin, GoStamp.size, const GoStamp());
    // The star hides the leather already, all over its box.
    final core = Rect.fromCenter(center: GoStamp.origin + const Offset(250, 125), width: 260, height: 120);
    final first = await pixels(tester);
    expect(bright(first, core), greaterThan(70));
    expect(Bakery.bytes, bytes, reason: 'painted on the frame of the signal');
    await tester.pump(const Duration(milliseconds: 90));
    final landed = await pixels(tester);
    await settle(tester, 600);
    final still = await pixels(tester);
    expect((bright(landed, core) - bright(still, core)).abs(), lessThan(6));
    expect(still.contrast(core), greaterThan(4.5));
    expect(type.under(96), isEmpty);
    expect(heard, isEmpty, reason: 'the signal belongs to the game');
    expect(tester.binding.hasScheduledFrame, isFalse);
    await table(tester, GoStamp.origin, GoStamp.size, null);
    await settle(tester, 300);
    expect(find.byType(GoStamp), findsNothing);
  });

  testWidgets('is said out loud', (tester) async {
    final spoken = tester.ensureSemantics();
    await prepare(tester, sharp: false);
    await bet(tester);
    expect(find.bySemanticsLabel(even), findsOneWidget);
    await bet(tester, ready: true);
    expect(find.bySemanticsLabel('$even. PRONTO'), findsOneWidget);
    await table(tester, SumPlaque.origin, SumPlaque.size, const SumPlaque(sum: 3, parity: 'ÍMPAR', detail: 'Você não leva nada', mine: false));
    expect(find.bySemanticsLabel('3, ÍMPAR. Você não leva nada'), findsOneWidget);
    await settle(tester, 700);
    spoken.dispose();
  });
}
