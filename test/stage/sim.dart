import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/bot.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/layout.dart';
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

  /// The bot plays both seats. Without it nobody touches the table.
  bool hands = true;
  Sim(GameMode mode, int seed, {TableSetup setup = const TableSetup(), bool lesson = false, double folly = .06, Set<Gift> gifts = const {}, bool lawful = false, GameAssets? assets})
    : stage = Stage(assets ?? GameAssets(), rng: Random(seed)),
      m = Match(mode, rng: Random(seed), lesson: lesson, gifts: gifts, lawful: lawful) {
    final audio = GameAudio(), hap = Haptics();
    d = Director(stage: stage, show: Choreography(stage, audio, hap), audio: audio, hap: hap, match: m, names: const ['Brasa', 'Cinza'], rng: Random(seed), setup: setup)..now = () => now;
    bot = Bot(d, rng: Random(seed), folly: folly);
  }

  Future<void> step() async {
    now += const Duration(microseconds: 33333);
    stage.tick(dt);
    d.tick(dt);
    if (hands && !d.paused) bot.tick(dt);
    for (var i = 0; i < 4; i++) {
      await Future<void>.value();
    }
    t += dt;
  }

  Future<void> run(double seconds) async {
    for (final end = t + seconds; t < end;) {
      await step();
    }
  }

  Future<void> until(bool Function() there, {double within = 60}) async {
    for (final end = t + within; !there();) {
      if (t > end) fail('waited $within s in ${d.phase}, asking ${d.asked}, marks ${d.marks?.label}');
      await step();
    }
  }

  void check(String where) {
    if (!d.open || m.roundOver || d.phase == Phase.busy || d.phase == Phase.take) return;
    checks++;
    for (var s = 0; s < 2; s++) {
      final p = d.personAt(s);
      expect(stage.litCount(s), m.lives[p], reason: 'candles of person $p on side $s, ${d.phase}, $where');
      // Half shut, they wait for the end of a turn that is still theirs.
      expect(stage.cuffs[s] >= .5, m.cuffed[p], reason: 'cuffs of $p, $where');
      expect(stage.saints[s] != null, m.saints[p], reason: 'saint of $p, $where');
      for (var i = 0; i < Match.slots; i++) {
        expect(stage.items[s][i]?.item, m.items[p][i], reason: 'slot $s/$i of person $p, $where');
      }
    }
    expect(stage.cups.where((c) => c.lit).length, m.flames, reason: 'flames of the house, $where');
    expect(stage.gun.sawed, m.doubled, reason: 'barrel, ${d.phase}, law ${m.law}, $where');
    expect(stage.held, null, reason: 'an item was left in the air, $where');
    expect(stage.timeScale, closeTo(1, .9), reason: where);
  }

  /// Sits down for the round that decides, with so many candles left each.
  Future<void> brink(int a, int b) async {
    final last = m.mode.winsNeeded - 1;
    m
      ..round = last * 2
      ..wins.fillRange(0, 2, last);
    d.play(first: 0);
    await until(() => m.maxLives > 0 && stage.litCount(0) == m.maxLives && stage.litCount(1) == m.maxLives);
    // The last of them is still flaring up.
    await run(.7);
    for (final (p, n) in [a, b].indexed) {
      m.lives[p] = n;
      stage.candles[d.sideOf(p)].where((c) => c.index >= n).forEach(stage.snuff);
    }
  }

  /// Puts [it] in front of [p].
  void deal(int p, int slot, Item it) {
    final side = d.sideOf(p);
    m.items[p][slot] = it;
    stage.items[side][slot] = ItemActor(it, slotPos(side, slot), angle: seatAngle(side));
  }

  Future<double> play({bool ritual = true, int seed = 0, Gift? sealed, GameMode? guise}) async {
    d.play(first: ritual ? null : seed % 2, sealed: sealed, guise: guise);
    while (d.ending == null) {
      await step();
      check('seed $seed at ${t.toStringAsFixed(1)}s');
      if (t > 3600) fail('stuck in ${d.phase} asking ${d.asked}, marks ${d.marks?.label}, law ${m.law}, seed $seed');
    }
    expect(d.ending!.winner, m.matchWinner);
    return t;
  }
}
