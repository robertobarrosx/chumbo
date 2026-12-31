import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/letters/house_poster.dart';
import 'package:chumbo/ui/letters/stake_sheet.dart';
import 'package:chumbo/ui/letters/waiting_letter.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void nop() {}

/// What fingers do to the pieces that come with the letters.
void main() {
  group('what whoever loses will owe', () {
    final options = [...apostas.take(3), Rotulo.fiadoNada];

    /// One core unit is one test pixel. Both leaves, each in front of its person.
    Future<List<(int, int)>> table(WidgetTester tester, {double agreed = 0}) async {
      final log = <(int, int)>[], picks = <int?>[null, null];
      await prepare(tester, physical: const Size(1000, 2222), dpr: 1);
      await tester.pumpWidget(
        host(
          CoreSpace(
            pixelRatio: coarse,
            child: StatefulBuilder(
              builder: (context, set) {
                Widget leaf(int seat) => Positioned(
                  left: StakeSheet.origin.dx,
                  top: StakeSheet.origin.dy,
                  child: StakeSheet(
                    heading: Rotulo.quemPerderDeve,
                    options: options,
                    mine: picks[seat],
                    theirs: picks[1 - seat],
                    agreed: agreed,
                    onPick: (line) {
                      log.add((seat, line));
                      set(() => picks[seat] = line);
                    },
                  ),
                );
                return Stack(
                  children: [
                    Positioned.fill(child: RotatedBox(quarterTurns: 2, child: Stack(children: [leaf(1)]))),
                    Positioned.fill(child: Stack(children: [leaf(0)])),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await settle(tester, 300);
      return log;
    }

    Offset at(int seat, int line, [double x = .5]) {
      final r = StakeSheet.line(line, options.length).shift(StakeSheet.origin), p = Offset(r.left + r.width * x, r.center.dy);
      return seat == 0 ? p : Offset(1000 - p.dx, 2222 - p.dy);
    }

    testWidgets('a line is taken as soon as it is touched, anywhere along it', (tester) async {
      final log = await table(tester);
      for (var i = 0; i < options.length; i++) {
        expect(StakeSheet.line(i, options.length).height, greaterThanOrEqualTo(88));
        for (final x in const [.02, .5, .98]) {
          final g = await tester.startGesture(at(0, i, x));
          await tester.pump(const Duration(milliseconds: 20));
          expect(log.lastOrNull, (0, i), reason: 'the finger is still down');
          await g.up();
          await tester.pump(const Duration(milliseconds: 80));
        }
      }
      expect(log.length, options.length * 3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('both at once, and each may think again', (tester) async {
      final log = await table(tester);
      final a = await tester.startGesture(at(0, 1), pointer: 7), b = await tester.startGesture(at(1, 2), pointer: 8);
      await tester.pump(const Duration(milliseconds: 60));
      expect(log, [(0, 1), (1, 2)]);
      await a.up();
      await b.up();
      await settle(tester, 300);
      // One line chosen on each leaf, and it can be heard.
      List<String> chosen() => [
        for (final n in find.semantics.byPredicate((n) => n.flagsCollection.isSelected.toBoolOrNull() ?? false).evaluate()) n.label.replaceFirst('${Rotulo.quemPerderDeve} ', ''),
      ];
      expect(chosen(), unorderedEquals([options[1], options[2]]));
      await tester.tapAt(at(0, 3));
      await settle(tester, 300);
      expect(log.last, (0, 3));
      expect(chosen(), unorderedEquals([Rotulo.fiadoNada, options[2]]));
    });

    testWidgets('once it is stamped nobody changes it', (tester) async {
      final log = await table(tester, agreed: 1);
      for (var i = 0; i < options.length; i++) {
        await tester.tapAt(at(0, i));
        await tester.tapAt(at(1, i));
      }
      expect(log, isEmpty);
    });
  });

  testWidgets('a poster that is shut is looked at, never chosen, and has a name for whoever knows it', (tester) async {
    await prepare(tester, sharp: false);
    for (final (wait, says) in [(null, Rotulo.cartazVirado), (2, 'A Casa Joga. Faltam 2 partidas.'), (1, 'A Casa Joga. Falta 1 partida.'), (0, 'A Casa Joga. Abre na próxima partida.')]) {
      final chosen = <GameMode>[], confirmed = <GameMode>[];
      var mode = GameMode.wager;
      await show(
        tester,
        StatefulBuilder(key: UniqueKey(), builder: (context, set) => ModeScreen(selected: mode, onSelect: (m) => set(() => chosen.add(mode = m)), onConfirm: confirmed.add, onBack: nop, houseIn: wait)),
      );
      await settle(tester, 1500);
      final middle = tester.getCenter(find.byType(Deck));
      await tester.dragFrom(middle, const Offset(-240, 0));
      await settle(tester, 1200);
      expect(chosen, isEmpty);
      expect(find.bySemanticsLabel(says), findsOneWidget);
      // It only swings on its nail, and the plate below has nothing to confirm.
      await tester.tapAt(middle);
      await settle(tester, 300);
      await tester.tap(find.byType(PlateButton).last, warnIfMissed: false);
      await settle(tester, 600);
      expect([...chosen, ...confirmed], isEmpty);
      expect(tester.getCenter(find.byType(ShutPoster).last).dx, closeTo(middle.dx, 4));
      // And back to the one before.
      await tester.dragFrom(middle, const Offset(240, 0));
      await settle(tester, 1200);
      expect(chosen, [GameMode.wager]);
      await tester.tap(find.byType(PlateButton).last);
      await settle(tester, 600);
      expect(confirmed, [GameMode.wager]);
    }
  });

  testWidgets('the letter on the cover leads to the table, like the plate that holds it', (tester) async {
    for (final size in const [phone, short]) {
      await prepare(tester, physical: size, sharp: false);
      var played = 0;
      await show(tester, TitleScreen(key: UniqueKey(), letter: true, pending: Rotulo.cartaNaMesa, onPlay: () => played++, onHowTo: nop, onOptions: nop, onLedger: nop));
      await settle(tester, 2600);
      final paper = tester.getRect(find.byType(WaitingLetter)), k = size.width / 3 / 1000;
      // What shows of it is enough for a thumb...
      await tester.tapAt(paper.topCenter + Offset(0, 100 * k));
      await settle(tester, 500);
      expect(played, 1);
      await tester.tapAt(Offset(paper.left + 98 * k, paper.top + 60 * k));
      await settle(tester, 500);
      expect(played, 2, reason: 'the seal is what draws the finger');
      // ...and it does not lie over the plate.
      await tester.tap(find.bySemanticsLabel(Rotulo.jogar.toUpperCase()));
      await settle(tester, 500);
      expect(played, 3);
    }
  });
}
