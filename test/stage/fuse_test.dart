import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/ui/hud/card_fuse.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// What burns, and what people see of it: the fuse is what kills in `quick`, and
/// nobody should learn that by dying of it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Sim sit(GameMode mode, {Set<String>? known}) => Sim(mode, 3)
    ..hands = false
    ..d.hints.addAll(known ?? {for (final h in Dica.values) h.name});

  test('the first time ever, the cord burns to its end before anything is loaded', () async {
    final s = sit(GameMode.quick, known: {}), d = s.d..play(first: 0);
    await s.until(() => s.stage.cordOn == 1);
    expect(s.m.loads, 0);
    expect(d.open, isFalse, reason: 'it is a show, nobody is asked anything');
    await s.until(() => s.stage.gun.aim > .9, within: 8);
    expect(s.stage.cord, 0);
    expect(s.m.loads, 0);
    await s.until(() => d.open && d.phase == Phase.turn);
    expect(s.m.lives, [s.m.maxLives, s.m.maxLives]);
    expect(d.hints, contains(Dica.pavio.name));
  });

  test('after that it is never shown for nothing again', () async {
    final s = sit(GameMode.quick), d = s.d..play(first: 0);
    while (!(d.open && d.phase == Phase.turn)) {
      await s.step();
      expect(s.stage.gun.aim, 0);
      if (s.m.loads == 0) expect(s.stage.cordOn, 0);
    }
  });

  for (final slow in [false, true]) {
    test('it waits for whoever opens a card for the first time, ${slow ? 'but not for ever' : 'while they read'}, and only once', () async {
      final s = sit(GameMode.quick, known: {for (final h in Dica.values) if (h != Dica.pavioEspera) h.name}), d = s.d..play(first: 0);
      await s.until(() => d.open && d.phase == Phase.turn);
      s.deal(0, 0, Item.magnifier);
      await s.run(1);
      d.tapItem(0, 0);
      final left = d.fuseLeft;
      await s.run(.5);
      expect((d.caption!.text, d.caption!.to, d.caption!.rule), (Dica.pavioEspera.texto, 0, true));
      await s.run(slow ? 11 : 4.5);
      expect(d.fuseLeft, left);
      if (!slow) d.closeCard(0);
      await s.run(1.5);
      expect(d.fuseLeft, inExclusiveRange(left - 1.7, left - .8));

      // The second card gets no favours.
      if (slow) d.closeCard(0);
      d.tapItem(0, 0);
      final now = d.fuseLeft;
      await s.run(1);
      expect(d.fuseLeft, closeTo(now - 1, .1));
      await s.until(() => s.stage.gun.aim > .9, within: 12);
      expect(d.seats[0].card, isNull, reason: 'time was up with the card open');
    });
  }

  test('home and back while it waits for whoever reads, and it goes on waiting without a hiss', () async {
    final s = sit(GameMode.quick, known: {for (final h in Dica.values) if (h != Dica.pavioEspera) h.name}), d = s.d..play(first: 0);
    await s.until(() => d.open && d.phase == Phase.turn);
    s.deal(0, 0, Item.magnifier);
    d.tapItem(0, 0);
    await s.run(1);
    final left = d.fuseLeft;
    expect(s.ears.beds, isNot(contains('fuse_loop')));
    d.interrupted();
    await s.run(1);
    d.resume();
    await s.run(1);
    expect((d.seats[0].card, d.fuseLeft), ((0, 0), left), reason: 'the card is still open');
    expect(s.ears.beds, isNot(contains('fuse_loop')));
    d.closeCard(0);
    await s.run(.5);
    expect(s.ears.beds, contains('fuse_loop'));
    expect(d.fuseLeft, lessThan(left));
  });

  test('the paper that says so leaves with the card, closed or used', () async {
    for (final used in const [false, true]) {
      final s = sit(GameMode.quick, known: {for (final h in Dica.values) if (h != Dica.pavioEspera) h.name}), d = s.d..play(first: 0);
      await s.until(() => d.open && d.phase == Phase.turn);
      s.deal(0, 0, Item.magnifier);
      d.tapItem(0, 0);
      await s.run(.6);
      expect(d.caption?.text, Dica.pavioEspera.texto);
      used ? d.useCard() : d.closeCard(0);
      await s.run(.1);
      expect(d.caption?.text, isNot(Dica.pavioEspera.texto));
      expect(d.hints, contains(Dica.pavioEspera.name));
      if (!used) expect(s.ears.beds, {'fuse_loop'}, reason: 'it hisses again');
    }
  });

  Future<Sim> table(WidgetTester tester, GameMode mode) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final s = sit(mode);
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(s.d)));
    s.d.play(first: 0);
    await s.until(() => s.d.open && s.d.phase == Phase.turn);
    await tester.pump();
    return s;
  }

  testWidgets('whoever reads a card on their turn has the fuse round it', (tester) async {
    final s = await table(tester, GameMode.quick), d = s.d;
    s.deal(0, 0, Item.magnifier);
    expect(find.byType(CardFuse), findsNothing);
    d.tapItem(0, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ItemCard), findsOneWidget);
    final sight = tester.widget<CardFuse>(find.byType(CardFuse)).sight;
    expect((sight().left, sight().on), (s.stage.cord, 1));
    await s.run(1);
    expect(sight().left, s.stage.cord);
    d.closeCard(0);
    await tester.pump(const Duration(seconds: 1));

    // Whoever waits reads with no hurry.
    s.deal(1, 0, Item.saw);
    d.tapItem(1, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ItemCard), findsOneWidget);
    expect(find.byType(CardFuse), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('orders about the other person call them by their name', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d;
    s.deal(0, 0, Item.blindfold);
    d
      ..tapItem(0, 0)
      ..useCard();
    await s.until(() => d.blind != null);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widgetList<QuestionCard>(find.byType(QuestionCard)).map((w) => w.text), contains(Rotulo.espereFechar('Cinza')));
    expect(tester.widgetList<SeatPlate>(find.byType(SeatPlate)).map((w) => w.name), ['Cinza', 'Brasa']);
    d.end(After.leave);
    await s.run(3);
    await tester.pump(const Duration(seconds: 1));
  });
}
