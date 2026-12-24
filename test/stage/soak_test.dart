import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final mode in GameMode.values) {
    test('bots finish matches in ${mode.name}', () async {
      final times = <double>[];
      var checks = 0;
      for (var seed = 0; seed < 16; seed++) {
        final s = Sim(mode, seed);
        times.add(await s.play(ritual: seed.isEven, seed: seed));
        checks += s.checks;
      }
      times.sort();
      expect(checks, greaterThan(100));
      // ignore: avoid_print
      print('${mode.name}: median ${(times[8] / 60).toStringAsFixed(1)} min, longest ${(times.last / 60).toStringAsFixed(1)} min, $checks checks');
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  for (final mode in const [GameMode.classic, GameMode.quick, GameMode.chaos]) {
    test('with every letter open, and a law in every load, ${mode.name} still agrees with the rules', () async {
      final seen = <Law>{}, used = <Item>{};
      for (var seed = 0; seed < 14; seed++) {
        final s = Sim(mode, seed, gifts: {...Gift.values}, lawful: true);
        s.d.play(first: seed % 2);
        while (s.d.ending == null) {
          final before = s.stage.held?.item;
          await s.step();
          if (s.stage.held?.item case final it? when it != before) used.add(it);
          if (s.m.law case final law?) seen.add(law);
          s.check('all gifts, $mode, seed $seed at ${s.t.toStringAsFixed(1)}s');
          if (s.t > 3600) fail('stuck in ${s.d.phase}, law ${s.m.law}, seed $seed');
        }
      }
      expect(seen, containsAll([Law.troco, Law.silencio]));
      expect(used, containsAll([Item.saint, Item.watch]));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('the first match of a device teaches itself and ends', () async {
    final s = Sim(GameMode.classic, 5, lesson: true);
    await s.play(seed: 5);
    expect(s.d.hints, isNotEmpty);
  });

  test('side by side, tap to arm and luck work in every mode', () async {
    for (final mode in GameMode.values) {
      final s = Sim(mode, 3, setup: const TableSetup(sideBySide: true, byLuck: true, tapToArm: true));
      await s.play(seed: 3);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('pausing at any moment never loses the match', () async {
    final rng = Random(9);
    for (final mode in GameMode.values) {
      final s = Sim(mode, 21);
      s.d.play();
      var held = 0.0;
      while (s.d.ending == null && s.t < 3600) {
        if (!s.d.paused && rng.nextDouble() < .004) rng.nextBool() ? s.d.askPause() : s.d.interrupted();
        if (s.d.paused) {
          held += dt;
          if (held > .5) {
            s.d.pauseThumb(0, true);
            s.d.pauseThumb(1, true);
          }
        } else {
          held = 0;
        }
        await s.step();
        s.check('paused run, $mode, ${s.t}');
      }
      expect(s.d.ending, isNotNull, reason: '$mode stuck in ${s.d.phase}, marks ${s.d.marks?.label}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
