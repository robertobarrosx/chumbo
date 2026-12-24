import 'dart:math' as math;

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart' show GameMode;
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/round_banner.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:chumbo/ui/motion.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The thud goes with the touch the eye sees: once, on that very frame.
void main() {
  void nop() {}
  const step = Duration(milliseconds: 4), hair = 1e-6;

  /// How much bigger than life a piece is right now, whatever its angle.
  double zoom(WidgetTester tester, Finder f) {
    final m = tester.renderObject<RenderBox>(f).getTransformTo(null).storage;
    return math.sqrt(m[0] * m[0] + m[1] * m[1]);
  }

  List<(UiCue, int)> listen() {
    final heard = <(UiCue, int)>[];
    UiSounds.onCue = (c, _) => heard.add((c, 0));
    addTearDown(() => UiSounds.onCue = null);
    return heard;
  }

  /// Runs [ms] in short frames; [away] is how far the piece still is from its
  /// place (none left: it touches). Returns when [landed] went up.
  Future<int?> watch(WidgetTester tester, int Function() landed, double Function() away, {int ms = 2400}) async {
    int? at;
    var before = away(), count = landed();
    for (var t = step.inMilliseconds; t <= ms; t += step.inMilliseconds) {
      await tester.pump(step);
      final now = away();
      if (landed() > count) {
        expect(at, isNull, reason: 'landed twice');
        expect(now, lessThanOrEqualTo(hair), reason: 'the sound came $now early');
        expect(before, greaterThan(hair), reason: 'the piece was already there a frame ago');
        (at, count) = (t, landed());
      }
      before = now;
    }
    return at;
  }

  for (final arrival in Arrival.values) {
    testWidgets('${arrival.name} is heard when it touches', (tester) async {
      const piece = SizedBox.square(key: ValueKey('piece'), dimension: 100);
      final it = find.byKey(const ValueKey('piece'));
      await tester.pumpWidget(host(const Center(child: piece)));
      final home = tester.getCenter(it);
      for (final (order, due) in [(0, arrival == Arrival.drop ? 242 : 253), (6, arrival == Arrival.drop ? 614 : 625)]) {
        var landed = 0;
        await tester.pumpWidget(host(Center(child: Entrance(key: ValueKey(order), order: order, arrival: arrival, lean: .2, onLand: () => landed++, child: piece))));
        final at = await watch(tester, () => landed, () => switch (arrival) {
          Arrival.drop => zoom(tester, it) - 1,
          Arrival.slide => tester.getCenter(it).dy - home.dy,
          Arrival.fromLeft => home.dx - tester.getCenter(it).dx,
          Arrival.fromRight => tester.getCenter(it).dx - home.dx,
          Arrival.hinge => find.byType(Hinge).evaluate().isEmpty ? 0 : 1 - tester.widget<Hinge>(find.byType(Hinge)).open,
        });
        expect(landed, 1);
        expect(at, closeTo(due, 5));
      }
    });
  }

  testWidgets('a piece taken away in the air is never heard', (tester) async {
    var landed = 0;
    Widget drop(int k) => host(Center(child: Entrance(key: ValueKey(k), arrival: Arrival.drop, onLand: () => landed++, child: const SizedBox.square(dimension: 9))));
    await tester.pumpWidget(drop(1));
    await tester.pump(const Duration(milliseconds: 230));
    await tester.pumpWidget(host(const SizedBox()));
    await settle(tester);
    expect(landed, 0);
    // Taken away right after the touch, while it still settles.
    await tester.pumpWidget(drop(2));
    await tester.pump(const Duration(milliseconds: 250));
    expect(landed, 1);
    await tester.pumpWidget(host(const SizedBox()));
    await settle(tester);
    expect(landed, 1);
  });

  testWidgets('nothing starts over when it settles', (tester) async {
    for (final MapEntry(key: name, value: wrap) in <String, Widget Function(Widget)>{
      for (final a in Arrival.values) a.name: (w) => Entrance(arrival: a, child: w),
      'slot': (w) => HudSlot(child: w),
      'spot': (w) => LawSpot(card: w),
    }.entries) {
      _Counted.births = 0;
      await tester.pumpWidget(host(Center(child: KeyedSubtree(key: ValueKey(name), child: wrap(const _Counted())))));
      await settle(tester, 1200);
      expect(_Counted.births, 1, reason: name);
    }
    // On its way out too.
    await tester.pumpWidget(host(const Center(child: KeyedSubtree(key: ValueKey('spot'), child: LawSpot()))));
    await settle(tester, 1200);
    expect(_Counted.births, 1);
  });

  testWidgets('a finger that comes down on a key still arriving counts', (tester) async {
    await prepare(tester);
    var fired = 0;
    await tester.pumpWidget(host(Center(child: Entrance(child: SizedBox(width: 400, child: PlateButton(label: 'JOGAR', onTap: () => fired++))))));
    await tester.pump(const Duration(milliseconds: 420));
    final finger = await tester.startGesture(tester.getCenter(find.byType(PlateButton)));
    await tester.pump(const Duration(milliseconds: 90));
    await finger.up();
    await settle(tester, 300);
    expect(fired, 1);
  });

  testWidgets('plaques, slate, law and stamps', (tester) async {
    await prepare(tester, physical: const Size(1000, 2222), dpr: 1);
    final heard = listen(), baked = find.byType(Baked);
    for (final (name, piece, part, cue, due) in <(String, Widget, Finder, UiCue, int)>[
      ('word', const WordPlaque(word: true), baked, UiCue.cardLand, 242),
      ('bid', const BidPlaque(n: 3), baked, UiCue.cardLand, 242),
      ('round', const RoundBanner(round: 2, myWins: 1, rivalWins: 0), baked, UiCue.cardLand, 242),
      ('law', const LawCard(nome: 'Saque', frase: 'A vez é de quem soltar primeiro.', emblem: 7), find.byWidgetPredicate((w) => w is CustomPaint && w.size == LawCard.size), UiCue.cardLand, 533),
      ('lie', const TruthStamp(lied: true), baked.last, UiCue.stamp, 341),
      (
        'verdict',
        SeatResult(won: true, verdict: Rotulo.venceu, blow: 'Você duvidou na hora certa.', me: 'Brasa', rival: 'Cinza', myScore: 1, rivalScore: 0, onLeaveStart: nop, onLeaveCancel: nop),
        find.byWidgetPredicate((w) => w is WorkedText && w.text == Rotulo.venceu),
        UiCue.stamp,
        654,
      ),
    ]) {
      heard.clear();
      await tester.pumpWidget(host(Center(child: KeyedSubtree(key: ValueKey(name), child: piece))));
      // Nothing drawn yet counts as still in the air.
      final at = await watch(tester, () => heard.where((h) => h.$1 == cue).length, () => part.evaluate().isEmpty ? 1 : zoom(tester, part) - 1);
      expect(at, closeTo(due, 6), reason: name);
    }
  });

  testWidgets('the cover: first the sign, then the plate', (tester) async {
    await prepare(tester);
    final heard = listen(), times = <(UiCue, int)>[];
    await show(tester, TitleScreen(onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop));
    for (var t = 4; t <= 2000; t += 4) {
      await tester.pump(step);
      for (; times.length < heard.length;) {
        times.add((heard[times.length].$1, t));
      }
    }
    expect([for (final (c, _) in times) c], [UiCue.cardLand, UiCue.stamp]);
    expect(times[0].$2, closeTo(304, 5));
    expect(times[1].$2, closeTo(738, 5));
  });

  testWidgets('a name plate is put back with a knock', (tester) async {
    await prepare(tester);
    final heard = listen();
    await show(tester, SeatsScreen(names: const ['Brasa', 'Cinza'], mode: GameMode.classic, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop));
    await settle(tester, 1500);
    final plate = find.byType(SeatPlate).last, home = tester.getTopLeft(plate).dy, unit = phone.width / 3 / 1000;
    await tester.tapAt(tester.getCenter(plate));
    await settle(tester, 700);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    heard.clear();
    await tester.pump();
    double? y() => find.byType(EditableText).evaluate().isEmpty ? null : tester.getTopLeft(find.byType(MetalPlate).last).dy;
    double? last;
    for (var t = 0; t < 600 && heard.isEmpty; t += 16) {
      last = y();
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(heard.single.$1, UiCue.cardLand);
    expect(y(), isNull, reason: 'back on the table on the same frame');
    expect((last! - home).abs(), greaterThan(12 * unit), reason: 'still moving the frame before');
  });
}

/// Counts how many times its state is made.
class _Counted extends StatefulWidget {
  static int births = 0;
  const _Counted();

  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    _Counted.births++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 60);
}
