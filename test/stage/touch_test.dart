import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/game_screen.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// Fingers on the glass, through the screen that receives them all.
void main() {
  testWidgets('um toque na lista dos degraus só a dobra, e o item de baixo fica como estava', (tester) async {
    await prepare(tester, sharp: false);
    // It takes touches without being painted: the pictures of the table are not here.
    await show(
      tester,
      Opacity(
        opacity: 0,
        child: GameScreen(
          assets: GameAssets(),
          audio: Ears(),
          haptics: Haptics(),
          mode: GameMode.house,
          names: const ['Brasa', 'Cinza'],
          depth: Cellar.mirror,
          hints: {for (final d in Dica.values) d.name},
          tray: const [Item.saw, Item.saw, Item.saw, Item.saw],
          seed: 3,
        ),
      ),
    );
    final d = tester.state<GameScreenState>(find.byType(GameScreen)).director;
    Future<void> run(double seconds) async {
      for (var t = 0.0; t < seconds; t += .05) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    // The table is 1000 wide, and as wide as the screen.
    final view = tester.view.physicalSize / tester.view.devicePixelRatio, k = view.width / 1000;
    Offset on(int side, Offset o) => view.center(Offset.zero) + (seat(side, o) - tableCenter) * k;

    for (var i = 0; i < 40 && !(d.phase == Phase.turn && d.open); i++) {
      await run(.5);
    }
    expect(d.phase, Phase.turn);
    // The list of the fourth step covers the upper half of the item.
    for (final side in const [0, 1]) {
      final p = d.personAt(side), covered = slotPos(0, 1) - const Offset(0, 50), clear = slotPos(0, 1) + const Offset(0, 50);
      Future<(bool, (int, int)?)> tap(Offset at) async {
        await tester.tapAt(on(side, at));
        await run(.4);
        return (d.seats[p].note, d.seats[p].card);
      }

      const coin = Offset(58, 1180);
      expect(await tap(coin), (true, null), reason: 'a moeda abre a lista');
      expect(await tap(covered), (false, null));
      expect(await tap(covered), (false, (p, 1)), reason: 'dobrada, o item volta a responder');
      expect(await tap(coin), (true, null), reason: 'a lista toma o lugar do cartão');
      expect(await tap(clear), (false, (p, 1)), reason: 'e o cartão, o da lista');
      d.closeCard(p);
      await run(.4);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
