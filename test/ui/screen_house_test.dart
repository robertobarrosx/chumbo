import 'dart:math';

import 'package:chumbo/content/cartas.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/well_view.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/gift_card.dart';
import 'package:chumbo/ui/letters/hush_sign.dart';
import 'package:chumbo/ui/screens/cellar_mouth.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/theme.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The table of the house: its first rule, wherever it has to be read, and the
/// stairs to the cellar where people sit.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  /// Pieces at their own size on dark wood, one image pixel per unit.
  Future<void> board(WidgetTester tester, String name, Size size, List<Widget> children, [int ms = 0]) async {
    await prepare(tester, physical: size, dpr: 1);
    await show(tester, Room(child: Stack(clipBehavior: Clip.none, children: children)));
    if (ms > 0) await settle(tester, ms);
    await snap(tester, name);
    expect(tester.takeException(), isNull);
  }

  testWidgets('the rule of the house: on the bill, at any height', (tester) async {
    LetterArt.seal = await picture(tester, 'seal');
    addTearDown(() => LetterArt.seal = null);
    await board(tester, 'v8_poster', const Size(2560, 1440), [
      for (final (i, h) in const [1330.0, 1060.0, 960.0].indexed) Positioned(left: 60 + i * 840, top: 50, width: 760, height: h, child: ModePoster(GameMode.house, foot: h < 1000 ? 24 : 0)),
    ]);
    expect(type.under(onTable), isEmpty);
    expect(find.semantics.byLabel(RegExp(RegExp.escape(HushSign.text))), findsNWidgets(3));
  });

  testWidgets('the rule of the house: on the card of its letter', (tester) async {
    await board(tester, 'v8_gift', const Size(1960, 1100), [
      Positioned(left: 50, top: 40, child: GiftCard(gift: Gift.house, note: Gift.house.carta.agora)),
      const Positioned(left: 1010, top: 40, child: GiftCard(gift: Gift.house)),
      const Positioned(left: 50, top: 570, child: GiftCard(gift: Gift.laws)),
      const Positioned(left: 1010, top: 570, width: 700, height: 80, child: HushSign()),
    ], 2000);
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the rule of the house: in how to play', (tester) async {
    for (final (name, size) in const [('v8_howto', phone), ('v8_howto_short', short)]) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      await show(tester, Hero3(reading: true, child: HowToScreen(key: UniqueKey(), onBack: nop, gifts: Gift.values.toSet())));
      await settle(tester, 1500);
      await tester.tap(find.bySemanticsLabel('7'));
      await settle(tester, 1500);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }
    expect(type.under(onTable), isEmpty);
  });

  /// The seats of the house, with the stairs down to [cellar] and these two at [depth].
  Widget seats(Cellar cellar, Cellar depth, {ValueChanged<Cellar>? onDepth, VoidCallback? onStart}) => SeatsScreen(
    names: const ['Brasa', 'Cinza'],
    mode: GameMode.house,
    onName: (_, _) {},
    onShuffle: nop,
    onStart: onStart ?? nop,
    onBack: nop,
    cellar: cellar,
    depth: depth,
    onDepth: onDepth ?? (_) {},
    well: (chosen, onTouch) => WellView(assets: GameAssets(), open: cellar, chosen: chosen, onChoose: onTouch),
  );

  testWidgets('the seats of the house: a mat, then the stairs', (tester) async {
    for (final (name, size) in const [('v8_seats', phone), ('v8_seats_short', short)]) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      for (final (i, (cellar, depth, scale)) in const [(Cellar.door, Cellar.door, 1.0), (Cellar.mirror, Cellar.lean, 1.0), (Cellar.bottom, Cellar.hurry, 1.0), (Cellar.bottom, Cellar.mute, 1.5)].indexed) {
        await show(tester, Hero3(key: ValueKey((name, i)), reading: true, child: seats(cellar, depth)), textScale: scale);
        await settle(tester, 3200);
        await snap(tester, '${name}_$i');
        expect(tester.takeException(), isNull);
      }
    }
    expect(type.under(onTable), isEmpty);
  });

  /// The middle of a step, on the screen.
  Offset step(WidgetTester tester, Cellar c) {
    final r = tester.getRect(find.byType(WellView)), way = Offset.fromDirection((c.index + .5) * pi / 4 - pi / 2);
    return r.center + way * r.width / 2 * .62 * 394 / 456;
  }

  testWidgets('the stairs: any open step can be picked, and a shut one only answers', (tester) async {
    final picked = <Cellar>[], cues = <UiCue>[], sounds = <String>[];
    UiSounds.onCue = (c, _) => cues.add(c);
    UiSounds.onSound = (s, _) => sounds.add(s);
    addTearDown(() {
      UiSounds.onCue = null;
      UiSounds.onSound = null;
    });
    await prepare(tester, sharp: false);
    var at = Cellar.mirror;
    await show(tester, StatefulBuilder(builder: (context, set) => seats(Cellar.mirror, at, onDepth: (c) {
      picked.add(c);
      set(() => at = c);
    })));
    await settle(tester, 1500);
    expect(find.bySemanticsLabel(Rotulo.descer), findsOneWidget);

    await tester.tapAt(step(tester, Cellar.blink));
    await settle(tester, 1200);
    expect(picked, [Cellar.blink]);
    expect(sounds, contains('well_step'));
    expect(tester.widget<StepPlate>(find.byType(StepPlate).last).step, Cellar.blink);

    // Shut: it shakes, says what opens it, and nothing has changed.
    cues.clear();
    await tester.tapAt(step(tester, Cellar.greed));
    await settle(tester, 1000);
    expect(picked, [Cellar.blink]);
    expect(cues, contains(UiCue.blocked));
    for (final plate in tester.widgetList<StepPlate>(find.byType(StepPlate))) {
      expect(plate.step, Cellar.greed, reason: 'both people are told');
      expect(StepPlate.spoken(plate.step, plate.open), contains(Rotulo.degrauFechado(Cellar.mirror)));
    }
    await settle(tester, 3400);
    expect(tester.widget<StepPlate>(find.byType(StepPlate).last).step, Cellar.blink, reason: 'and then where they were');

    // The first one is a table like any other.
    await tester.tapAt(step(tester, Cellar.door));
    await settle(tester, 1200);
    expect(find.bySemanticsLabel(Rotulo.descer), findsNothing);
    expect(find.bySemanticsLabel('SENTAR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the stairs: every step is large enough for a finger, and speaks', (tester) async {
    final hearing = tester.ensureSemantics(), picked = <Cellar>[];
    for (final (size, scale) in const [(phone, 1.0), (short, 1.0), (short, 1.5)]) {
      await prepare(tester, physical: size, sharp: false);
      await show(tester, KeyedSubtree(key: UniqueKey(), child: seats(Cellar.lean, Cellar.door, onDepth: picked.add)), textScale: scale);
      await settle(tester, 1500);
      final unit = size.width * coarse / tester.view.devicePixelRatio / 1000, well = tester.getRect(find.byType(WellView));
      for (final c in Cellar.values) {
        final said = StepPlate.spoken(c, Cellar.lean), node = tester.getSemantics(find.bySemanticsLabel(said).first), box = tester.getRect(find.bySemanticsLabel(said).first);
        expect(box.shortestSide / unit, greaterThanOrEqualTo(Gap.touch), reason: '$c, $size');
        expect(WellView.stepAt(box.center - well.topLeft, well.size), c, reason: 'what is read is what is touched');
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(said.contains(Rotulo.degrauFechado(Cellar.lean)), c.index > Cellar.lean.index);
      }
    }
    final node = tester.getSemantics(find.bySemanticsLabel(StepPlate.spoken(Cellar.blink, Cellar.lean)).first);
    tester.binding.performSemanticsAction(SemanticsActionEvent(type: SemanticsAction.tap, viewId: tester.view.viewId, nodeId: node.id));
    await settle(tester, 300);
    expect(picked, [Cellar.blink]);
    hearing.dispose();
  });

  testWidgets('one step open: nothing to choose, and what there is to win', (tester) async {
    await prepare(tester, sharp: false);
    await show(tester, seats(Cellar.door, Cellar.door));
    await settle(tester, 1500);
    expect(find.byType(WellView), findsNothing);
    expect(find.byType(RulesMat), findsOneWidget);
    expect(find.byType(HushSign), findsNWidgets(2), reason: 'once for each person');
    expect(tester.widget<RulesMat>(find.byType(RulesMat)).rules, isNot(contains(HushSign.text)), reason: 'and not a third time');
    expect(find.bySemanticsLabel(Rotulo.vencerAbrePorao), findsOneWidget);
    expect(find.bySemanticsLabel('SENTAR'), findsOneWidget);
  });
}
