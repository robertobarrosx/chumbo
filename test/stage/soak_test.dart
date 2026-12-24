import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/bot.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:flutter_test/flutter_test.dart';

const dt = 1 / 30;

/// Plays whole matches through the real director and choreography, on a fast
/// clock, and checks that the table always agrees with the rules.
class Sim {
  final Stage stage;
  late final Director d;
  late final Bot bot;
  final Match m;
  Duration now = const Duration(seconds: 50);
  double t = 0;
  int checks = 0;
  Sim(GameMode mode, int seed, {TableSetup setup = const TableSetup(), bool lesson = false, double folly = .06})
    : stage = Stage(GameAssets(), rng: Random(seed)),
      m = Match(mode, rng: Random(seed), lesson: lesson) {
    final audio = GameAudio(), hap = Haptics();
    d = Director(stage: stage, show: Choreography(stage, audio, hap), audio: audio, hap: hap, match: m, names: const ['Brasa', 'Cinza'], rng: Random(seed), setup: setup)..now = () => now;
    bot = Bot(d, rng: Random(seed), folly: folly);
  }

  Future<void> step() async {
    now += const Duration(microseconds: 33333);
    stage.tick(dt);
    d.tick(dt);
    if (!d.paused) bot.tick(dt);
    for (var i = 0; i < 4; i++) {
      await Future<void>.value();
    }
    t += dt;
  }

  void check(String where) {
    if (!d.open || m.roundOver || d.phase == Phase.busy || d.phase == Phase.take) return;
    checks++;
    for (var s = 0; s < 2; s++) {
      final p = d.personAt(s);
      expect(stage.litCount(s), m.lives[p], reason: 'candles of person $p on side $s, ${d.phase}, $where');
      expect(stage.cuffs[s] > .5, m.cuffed[p], reason: 'cuffs of $p, $where');
      for (var i = 0; i < Match.slots; i++) {
        expect(stage.items[s][i]?.item, m.items[p][i], reason: 'slot $s/$i of person $p, $where');
      }
    }
    expect(stage.gun.sawed, m.doubled, reason: 'barrel, ${d.phase}, law ${m.law}, $where');
    expect(stage.held, null, reason: 'an item was left in the air, $where');
    expect(stage.timeScale, closeTo(1, .9), reason: where);
  }

  Future<double> play({bool ritual = true, int seed = 0}) async {
    d.play(first: ritual ? null : seed % 2);
    while (d.ending == null) {
      await step();
      check('seed $seed at ${t.toStringAsFixed(1)}s');
      if (t > 3600) fail('stuck in ${d.phase} asking ${d.asked}, marks ${d.marks?.label}, law ${m.law}, seed $seed');
    }
    expect(d.ending!.winner, m.matchWinner);
    return t;
  }
}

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
