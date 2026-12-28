import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/game_screen.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// The lamp among the switches of the pause: whoever finds the table too dark finds it
/// out in the middle of a match, and must not have to leave it.
void main() {
  testWidgets('each touch turns it up by one, the cloth and the table follow at once, and nobody leaves the pause', (tester) async {
    await prepare(tester, sharp: false);
    var light = 0;
    await show(
      tester,
      Opacity(
        opacity: 0,
        child: StatefulBuilder(
          builder: (context, setState) => GameScreen(
            assets: GameAssets(),
            audio: Ears(),
            haptics: Haptics(),
            mode: GameMode.classic,
            names: const ['Brasa', 'Cinza'],
            hints: {for (final d in Dica.values) d.name},
            seed: 3,
            daylight: light / 3,
            tools: [PauseTool.lamp(light: light, label: Rotulo.luzDaMesaDetalhe(light), onTap: () => setState(() => light = (light + 1) % 4))],
          ),
        ),
      ),
    );
    final screen = tester.state<GameScreenState>(find.byType(GameScreen)), d = screen.director, stage = screen.stage;
    Future<void> run(double seconds) async {
      for (var t = 0.0; t < seconds; t += .05) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    for (var i = 0; i < 40 && !(d.phase == Phase.turn && d.open); i++) {
      await run(.5);
    }
    d.askPause();
    await run(1.5);
    expect(d.paused, true);
    final night = [stage.edgeLight(0), stage.edgeLight(1)];
    for (final (i, want) in const [1, 2, 3, 0, 1, 2, 3].indexed) {
      // Either side has the same lamp.
      await tester.tap(find.byType(StudButton).at(i % 2));
      await tester.pump();
      expect(light, want);
      expect(stage.daylight, closeTo(want / 3, 1e-9));
      expect(tester.widget<PauseCloth>(find.byType(PauseCloth)).day, stage.daylight);
      expect(d.paused, true);
      await run(.4);
    }
    // Back at the table, it is light already.
    d
      ..pauseThumb(0, true)
      ..pauseThumb(1, true);
    await run(3);
    expect(d.paused, false);
    for (final side in const [0, 1]) {
      expect(stage.edgeLight(side), greaterThan(night[side]));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
