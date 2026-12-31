import 'package:chumbo/app/curtain.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/game_screen.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/glass.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// Fingers on the glass, through the screen that receives them all.
void main() {
  testWidgets('o polegar que chega antes da luz vale quando ela sobe, e deixa de valer quando sai', (tester) async {
    await prepare(tester, sharp: false);
    final view = tester.view.physicalSize / tester.view.devicePixelRatio, k = view.width / 1000;
    Offset on(int side, Offset o) => view.center(Offset.zero) + (seat(side, o) - tableCenter) * k;
    Future<void> run(double seconds) async {
      for (var t = 0.0; t < seconds; t += .05) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    for (final mode in const [GameMode.classic, GameMode.house]) {
      final glass = Glass(), curtain = GlobalKey<CurtainState>(), table = GlobalKey<GameScreenState>();
      Future<void> place(Widget child) => show(tester, Curtain(key: curtain, progress: null, child: Opacity(opacity: 0, child: child)));
      await place(const SizedBox.expand());
      // One of them knows where the mark will be, and does not wait for the table either.
      final near = await tester.startGesture(on(0, bigMark));
      await place(
        GameScreen(key: table, glass: glass, assets: GameAssets(), audio: Ears(), haptics: Haptics(), mode: mode, names: const ['Brasa', 'Cinza'], hints: {for (final d in Dica.values) d.name}, seed: 3),
      );
      await run(.5);
      final d = table.currentState!.director, m = d.marks!, me = d.personAt(0), other = d.personAt(1);
      final far = await tester.startGesture(on(1, bigMark));
      await run(.3);
      expect(m.fingers, [0, 0], reason: 'nothing begins in the dark');

      curtain.currentState!.open(slow: true, touch: true);
      table.currentState!.seen();
      expect((m.held(me), m.held(other)), (true, true), reason: '$mode');
      await far.up();
      expect((m.held(me), m.held(other)), (true, false));
      // While the light comes up they land on the table itself.
      await run(.1);
      final again = await tester.startGesture(on(1, bigMark));
      expect((m.held(me), m.held(other)), (true, true));
      await near.up();
      expect((m.held(me), m.held(other)), (false, true));
      await again.up();
      expect(m.fingers, [0, 0]);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 20));
      glass.dispose();
    }
  });

  testWidgets('o polegar que pousa no escuro já está na corda quando ela cai', (tester) async {
    await prepare(tester, sharp: false);
    final view = tester.view.physicalSize / tester.view.devicePixelRatio, k = view.width / 1000;
    Offset on(int side, Offset o) => view.center(Offset.zero) + (seat(side, o) - tableCenter) * k;
    Future<void> run(double seconds) async {
      for (var t = 0.0; t < seconds; t += .05) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await show(
      tester,
      Opacity(
        opacity: 0,
        child: GameScreen(assets: GameAssets(), audio: Ears(), haptics: Haptics(), mode: GameMode.house, depth: Cellar.bottom, dawn: true, names: const ['Brasa', 'Cinza'], hints: {for (final d in Dica.values) d.name}, seed: 3),
      ),
    );
    final d = tester.state<GameScreenState>(find.byType(GameScreen)).director;
    // The last flame of the last step goes out.
    for (var i = 0; !d.dawning; i++) {
      if (i > 1200) fail('nunca amanheceu: ${d.phase}');
      await tester.pump(const Duration(milliseconds: 50));
    }
    // One of them has been waiting for it. The other one reaches for it as it falls.
    await run(DawnScenes.falls - 1);
    final near = await tester.startGesture(on(0, bigMark));
    await run(1.1);
    expect((d.cord?.lies, d.cord?.held(d.personAt(0))), (false, true));
    final far = await tester.startGesture(on(1, bigMark));
    for (var i = 0; i < 16; i++) {
      await near.moveBy(Offset(0, 20 * k));
      await far.moveBy(Offset(0, -20 * k));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(d.cord!.pulled, [1, 1]);
    await near.up();
    await far.up();
    await run(1.2);
    expect((d.cord, d.stage.slats), (null, 1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('o jogo sai da tela no meio de um clarão, e o pano da pausa se vê', (tester) async {
    await prepare(tester, sharp: false);
    await show(
      tester,
      // The pictures of the table are not here.
      Opacity(
        opacity: 0,
        child: GameScreen(assets: GameAssets(), audio: Ears(), haptics: Haptics(), mode: GameMode.classic, names: const ['Brasa', 'Cinza'], hints: {for (final d in Dica.values) d.name}, seed: 3),
      ),
    );
    final d = tester.state<GameScreenState>(find.byType(GameScreen)).director, s = d.stage;
    double seen() => tester.widget<Opacity>(find.ancestor(of: find.byType(Hud), matching: find.byType(Opacity)).first).opacity;
    for (final flash in [() => s.gun.flash = 1, () => s
      ..white = 2
      ..heart = 1]) {
      expect(seen(), 1);
      flash();
      await tester.pump(const Duration(milliseconds: 16));
      expect(seen(), lessThan(.05), reason: 'só há luz');
      d.interrupted();
      await tester.pump(const Duration(milliseconds: 16));
      expect((d.paused, seen()), (true, 1));
      d.resume();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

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

  testWidgets('a revanche de uma folha pela metade mostra o degrau da dupla, e a do mesmo degrau não', (tester) async {
    await prepare(tester, sharp: false);
    for (final (leaf, stairs) in const [(Day(2026, 12, 30), Cellar.mirror), (null, null)]) {
      await show(
        tester,
        Opacity(
          opacity: 0,
          child: GameScreen(
            key: ValueKey(leaf),
            assets: GameAssets(),
            audio: Ears(),
            haptics: Haptics(),
            mode: GameMode.house,
            names: const ['Brasa', 'Cinza'],
            depth: Cellar.mirror,
            leaf: leaf,
            hints: {for (final d in Dica.values) d.name},
            tray: const [Item.saw],
            seed: 3,
          ),
        ),
      );
      final table = tester.state<GameScreenState>(find.byType(GameScreen)), first = table.director;
      Future<void> until(bool Function() there, double within) async {
        for (var t = 0.0; !there(); t += .05) {
          if (t > within) fail('$leaf: esperou $within s em ${table.director.phase}');
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await until(() => first.phase == Phase.turn && first.open, 40);
      // The last candle of each, and a live one in the barrel.
      first.match
        ..lives.fillRange(0, 2, 1)
        ..chamber[0] = Shell.live;
      final p = first.asked;
      first.padDown(p, 1);
      await until(() => first.phase != Phase.turn, 4);
      first.padUp(p);
      await until(() => first.ending != null, 40);
      expect(first.ending!.leaf?.dawn, leaf == null ? null : false);
      first.end(After.rematch);
      await until(() => table.director != first, 10);
      final again = table.director;
      expect((again.match.day, again.match.depth), (null, Cellar.mirror), reason: 'uma partida comum, no degrau da dupla');
      Cellar? card;
      var black = 1.0;
      await until(() {
        card ??= again.stepCard;
        expect(table.stage.black, lessThanOrEqualTo(black), reason: 'a mesa sai do escuro uma vez só');
        black = table.stage.black;
        return again.phase == Phase.turn && again.open || again.marks != null;
      }, 60);
      expect(card, stairs, reason: '$leaf');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 20));
    }
  });
}
