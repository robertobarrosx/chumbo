import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/game_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// One letter takes the two people from the table they chose to that of the house. It comes
/// once in the life of a phone, and no rehearsal goes through it: they all sit down there.
void main() {
  testWidgets('a carta da Casa leva a outra mesa: o placar é o de lá, e ninguém é chamado a apostar', (tester) async {
    await prepare(tester, sharp: false);
    for (final waiting in const [true, false]) {
      Gift? due = waiting ? Gift.house : null;
      final asked = <bool>[], read = <Gift>[];
      await show(
        tester,
        // The pictures of the table are not here.
        Opacity(
          opacity: 0,
          child: GameScreen(
            key: ValueKey(waiting),
            assets: GameAssets(),
            audio: Ears(),
            haptics: Haptics(),
            mode: GameMode.classic,
            names: const ['Brasa', 'Cinza'],
            hints: {for (final d in Dica.values) d.name},
            seed: 3,
            demo: true,
            tally: (mode) => mode == GameMode.house ? [0, 0] : [3, 1],
            letter: () => due,
            onLetter: (gift) {
              read.add(gift);
              due = null;
            },
            stakes: ({letter = false}) {
              asked.add(letter);
              return StakeView(const ['lavar a louça', 'nada']);
            },
          ),
        ),
      );
      final table = tester.state<GameScreenState>(find.byType(GameScreen)), first = table.director;
      Future<void> until(bool Function() there, double within) async {
        for (var t = 0.0; !there(); t += .05) {
          if (t > within) fail('esperou $within s em ${table.director.phase}');
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      if (!waiting) {
        expect(first.tally, [3, 1]);
        await until(() => first.phase == Phase.turn && first.open, 60);
        expect(asked, [false], reason: 'na mesa escolhida, quem senta pode apostar');
        // The last candle of each, in the round that decides.
        first.match
          ..round = (first.match.mode.winsNeeded - 1) * 2
          ..wins.fillRange(0, 2, first.match.mode.winsNeeded - 1)
          ..lives.fillRange(0, 2, 1);
        due = Gift.house;
        await until(() => first.ending != null, 300);
        expect(first.tally.fold(0, (a, b) => a + b), 5);
        first.end(After.rematch);
        await until(() => table.director != first, 10);
      }
      final house = table.director;
      expect(house.match.mode, GameMode.house);
      expect(house.tally, [0, 0], reason: 'o que ganharam um do outro não é placar contra a Casa');
      await until(() {
        expect(house.staking, null, reason: 'ali ninguém perde para ninguém');
        return house.phase == Phase.turn && house.open;
      }, 120);
      expect(read, [Gift.house]);
      expect(asked, waiting ? isEmpty : [false]);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 20));
    }
  });
}
