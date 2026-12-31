import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/controls.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:chumbo/ui/shells.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// What a finger does to every piece. One core pixel is one test pixel here, so
/// positions read like the layout; textures are left out, they do not matter.
void main() {
  Future<void> bench(WidgetTester tester, Size size, Widget child) async {
    tester.view.physicalSize = const Size(1000, 2222);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(CoreSpace(pixelRatio: .25, child: Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: size, child: child)))));
    await tester.pump();
  }

  /// Something to be pumped for a while without waiting for idle loops.
  Future<void> run(WidgetTester tester, [int ms = 900]) => settle(tester, ms);

  group('one tap', () {
    testWidgets('a plate fires once, on release, and tells the sound hook', (tester) async {
      var n = 0;
      final cues = <UiCue>[];
      UiSounds.onCue = (c, _) => cues.add(c);
      addTearDown(() => UiSounds.onCue = null);
      await bench(tester, const Size(400, 142), PlateButton(label: 'JOGAR', onTap: () => n++));
      final g = await tester.startGesture(const Offset(200, 70));
      await tester.pump(const Duration(milliseconds: 60));
      expect(n, 0);
      await g.up();
      await run(tester);
      expect(n, 1);
      expect(cues, [UiCue.press, UiCue.release]);
    });

    testWidgets('a disabled plate only says no', (tester) async {
      final cues = <UiCue>[];
      UiSounds.onCue = (c, _) => cues.add(c);
      addTearDown(() => UiSounds.onCue = null);
      await bench(tester, const Size(400, 142), const PlateButton(label: 'JOGAR', onTap: null));
      await tester.tapAt(const Offset(200, 70));
      await run(tester);
      expect(cues, [UiCue.blocked]);
    });

    testWidgets('dragging off a plate forgives', (tester) async {
      var n = 0;
      await bench(tester, const Size(400, 142), PlateButton(label: 'SAIR', onTap: () => n++));
      final g = await tester.startGesture(const Offset(200, 70));
      await g.moveBy(const Offset(0, 300));
      await g.up();
      await run(tester);
      expect(n, 0);
    });

    testWidgets('bolt and sorts report the new value', (tester) async {
      final got = <Object>[];
      await bench(
        tester,
        const Size(700, 300),
        Column(
          children: [
            BoltSwitch(value: false, label: 'Música', onChanged: got.add),
            SortPicker<int>(sorts: const [Sort(1, 'Um'), Sort(2, 'Dois')], value: 1, label: 'Quantos', onChanged: got.add),
          ],
        ),
      );
      await tester.tap(find.byType(BoltSwitch));
      await tester.tapAt(const Offset(520, 180));
      await tester.tapAt(const Offset(180, 180)); // the one already set
      await run(tester);
      expect(got, [true, 2]);
    });
  });

  group('holds', () {
    late List<String> log;
    setUp(() => log = []);
    Future<void> pads(WidgetTester tester, {Choice? right = const Choice('EM VOCÊ', 'Vazio: jogue de novo', PadTone.lead), bool enabled = true, bool shown = true}) => bench(
      tester,
      MoonPads.size,
      MoonPads(
        left: const Choice('NO RIVAL', 'A vez passa', PadTone.wax),
        right: right,
        enabled: enabled,
        shown: shown,
        onStart: (i) => log.add('start $i'),
        onCancel: () => log.add('cancel'),
      ),
    );

    testWidgets('each half reports its side, and lifting cancels', (tester) async {
      await pads(tester);
      for (final x in [200.0, 560.0]) {
        final g = await tester.startGesture(Offset(x, 90));
        await tester.pump(const Duration(milliseconds: 100));
        await g.up();
        await run(tester, 300);
      }
      expect(log, ['start 0', 'cancel', 'start 1', 'cancel']);
    });

    testWidgets('outside the ring nothing happens', (tester) async {
      await pads(tester);
      await tester.tapAt(const Offset(40, 270));
      await tester.tapAt(const Offset(740, 270));
      expect(log, isEmpty);
    });

    testWidgets('the first finger wins', (tester) async {
      await pads(tester);
      final a = await tester.startGesture(const Offset(200, 90), pointer: 1), b = await tester.startGesture(const Offset(560, 90), pointer: 2);
      await b.up();
      expect(log, ['start 0']);
      await a.up();
      expect(log, ['start 0', 'cancel']);
    });

    testWidgets('a slip of 140 px lets go, once', (tester) async {
      await pads(tester);
      final g = await tester.startGesture(const Offset(200, 90));
      await g.moveBy(const Offset(100, 0));
      expect(log, ['start 0']);
      await g.moveBy(const Offset(45, 0));
      await g.moveBy(const Offset(45, 0));
      await g.up();
      expect(log, ['start 0', 'cancel']);
    });

    testWidgets('a pointer cancelled by the system lets go', (tester) async {
      await pads(tester);
      final g = await tester.startGesture(const Offset(200, 90));
      await g.cancel();
      expect(log, ['start 0', 'cancel']);
    });

    testWidgets('dead when disabled or away', (tester) async {
      await pads(tester, enabled: false);
      await tester.tapAt(const Offset(200, 90));
      await pads(tester, shown: false);
      await run(tester, 400);
      await tester.tapAt(const Offset(200, 90));
      expect(log, isEmpty);
    });

    testWidgets('a single choice takes the whole segment', (tester) async {
      await pads(tester, right: null);
      await tester.tapAt(const Offset(560, 90));
      expect(log, ['start 0', 'cancel']);
    });

    testWidgets('peephole and nail follow the finger', (tester) async {
      await bench(
        tester,
        PeekPad.size,
        PeekPad(known: const [(1, Shell.live)], open: false, onHold: (on) => log.add('eye $on')),
      );
      final g = await tester.startGesture(PeekPad.disc);
      await run(tester, 200);
      await g.up();
      await tester.tapAt(const Offset(500, 100)); // the box is not a button
      expect(log, ['eye true', 'eye false']);
      log.clear();
      await bench(tester, PauseNail.size, PauseNail(progress: 0, onStart: () => log.add('nail'), onCancel: () => log.add('off')));
      await tester.tapAt(const Offset(46, 46));
      expect(log, ['nail', 'off']);
    });
  });

  group('the table', () {
    testWidgets('a bid is as long as the cell touched, never past the load', (tester) async {
      final bids = <int>[];
      await bench(tester, BidGrid.size, BidGrid(count: 6, onPick: bids.add));
      for (final i in [0, 4, 5, 6, 7]) {
        await tester.tapAt(BidGrid.center(i));
      }
      expect(bids, [1, 5, 6]);
    });

    testWidgets('an item is used, or says why not', (tester) async {
      var n = 0;
      Widget card(String? why) => ItemCard(name: 'Aspirine', effect: 'Reacende uma das suas velas.', flavour: 'Para dor de cabeça, de cotovelo e de chumbo.', blockedReason: why, onUse: () => n++);
      await bench(tester, ItemCard.size, card(null));
      await tester.tap(find.bySemanticsLabel(Rotulo.usar));
      await run(tester, 400);
      expect(n, 1);
      await bench(tester, ItemCard.size, card('Suas velas já estão todas acesas'));
      await tester.tapAt(const Offset(780, 150));
      await run(tester, 400);
      expect(n, 1);
    });

    testWidgets('a card is put away by its plate, used or not', (tester) async {
      final log = <String>[];
      Widget card(String? why, {bool plate = true}) => ItemCard(
        name: 'Palitinho',
        effect: 'Par ou ímpar. Deu par, leve um item do outro lado.',
        flavour: 'Na caixa diz quarenta. Até a caixa mente.',
        blockedReason: why,
        onUse: () => log.add('use'),
        onClose: plate ? () => log.add('close') : null,
      );
      for (final why in [null, 'Nada para ganhar do outro lado']) {
        await bench(tester, ItemCard.size, card(why));
        await tester.tap(find.bySemanticsLabel(Rotulo.guardar));
        // 120 units each way, out to the corner of the paper.
        for (final at in const [Offset(794, 6), Offset(914, 6), Offset(914, 126), Offset(794, 126)]) {
          await tester.tapAt(at);
        }
        await run(tester, 400);
        expect(log, List.filled(5, 'close'), reason: '$why');
        log.clear();
      }
      // The button next to it keeps its own ground, and nobody owns the gap.
      await bench(tester, ItemCard.size, card(null));
      await tester.tapAt(const Offset(774, 70));
      await tester.tapAt(const Offset(784, 70));
      await run(tester, 400);
      expect(log, ['use']);
      await bench(tester, ItemCard.size, card(null, plate: false));
      expect(find.bySemanticsLabel(Rotulo.guardar), findsNothing);
    });

    testWidgets('only the losing side changes the mode; leaving is a hold', (tester) async {
      final log = <String>[];
      Widget result(bool won) => SeatResult(
        won: won,
        verdict: won ? Rotulo.venceu : Rotulo.perdeu,
        blow: 'Você apagou a última.',
        title: 'Corpo Fechado',
        reason: 'Terminou com todas as velas acesas.',
        me: 'Brasa',
        rival: 'Cinza',
        myScore: 7,
        rivalScore: 5,
        mark: ThumbState.idle,
        markProgress: 0,
        onChangeMode: won ? null : () => log.add('mode'),
        leaveProgress: 0,
        onLeaveStart: () => log.add('leave'),
        onLeaveCancel: () => log.add('stay'),
      );
      await bench(tester, SeatResult.size, result(true));
      expect(find.bySemanticsLabel(Rotulo.trocarModo), findsNothing);
      await bench(tester, SeatResult.size, result(false));
      await run(tester, 1600);
      await tester.tap(find.bySemanticsLabel(Rotulo.trocarModo));
      await tester.tap(find.bySemanticsLabel(Rotulo.sair));
      await run(tester, 400);
      expect(log, ['mode', 'leave', 'stay']);
    });

    testWidgets('the seal opens the small print', (tester) async {
      var n = 0;
      await bench(tester, LawSeal.size, LawSeal(emblem: 3, nome: 'Apagão', onTap: () => n++));
      await run(tester, 500);
      await tester.tapAt(const Offset(58, 58));
      expect(n, 1);
    });
  });

  group('the deck', () {
    late List<int> went;
    setUp(() => went = []);
    // Its owner does what an owner does: it remembers the choice.
    var at = 0;
    Future<void> deck(WidgetTester tester, int index, {int count = 5}) {
      at = index;
      return bench(
        tester,
        const Size(1000, 1200),
        StatefulBuilder(
          builder: (context, turn) => Deck(
            count: count,
            index: at,
            card: const Size(760, 1100),
            onIndex: (i) => turn(() => went.add(at = i)),
            builder: (_, i) => ColoredBox(key: ValueKey('card $i'), color: const Color(0xFF445566)),
          ),
        ),
      );
    }
    double x(WidgetTester tester, int i) => tester.getCenter(find.byKey(ValueKey('card $i'))).dx;

    testWidgets('a drag past the middle turns one card, never two', (tester) async {
      await deck(tester, 1);
      await tester.flingFrom(const Offset(700, 500), const Offset(-650, 0), 9000);
      await run(tester);
      expect(went, [2]);
      expect(x(tester, 2), closeTo(500, 2));
    });

    testWidgets('a short drag falls back, the first card has no left', (tester) async {
      await deck(tester, 0);
      await tester.dragFrom(const Offset(500, 500), const Offset(-120, 0));
      await run(tester);
      await tester.dragFrom(const Offset(200, 500), const Offset(600, 0));
      await run(tester);
      expect(went, isEmpty);
      expect(x(tester, 0), closeTo(500, 2));
    });

    testWidgets('touching the edge of a neighbour brings it', (tester) async {
      await deck(tester, 2);
      await tester.tapAt(const Offset(970, 500));
      await run(tester);
      await tester.tapAt(const Offset(500, 500));
      await run(tester);
      expect(went, [3]);
    });

    testWidgets('its owner can move it', (tester) async {
      await deck(tester, 0);
      await deck(tester, 3);
      await run(tester, 1500);
      expect(x(tester, 3), closeTo(500, 2));
      expect(went, isEmpty);
    });

    testWidgets('a card taken out lets the next one close in', (tester) async {
      await deck(tester, 1);
      await deck(tester, 1, count: 4);
      // The one that was waiting on the right is now card 1, still on its way.
      expect(x(tester, 1), greaterThan(1100));
      expect(x(tester, 0), lessThan(0));
      await run(tester, 1500);
      expect(x(tester, 1), closeTo(500, 2));
      expect(x(tester, 0), lessThan(0));
    });

    testWidgets('taking out the last one brings the previous back', (tester) async {
      await deck(tester, 4);
      await deck(tester, 3, count: 4);
      expect(x(tester, 3), lessThan(0));
      await run(tester, 1500);
      expect(x(tester, 3), closeTo(500, 2));
    });

    testWidgets('a long belt shows nine and feeds them through', (tester) async {
      await bench(tester, const Size(1000, 200), Align(child: Belt(count: 40, index: 20, onIndex: went.add)));
      expect(find.byType(ShellPicture), findsNWidgets(9));
      final live = find.byWidgetPredicate((w) => w is ShellPicture && w.live == true);
      expect(tester.getCenter(live).dx, closeTo(500, 1));
      await tester.tapAt(const Offset(500 + 92 * 3, 100));
      expect(went, [23]);
    });
  });
}
