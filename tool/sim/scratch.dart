import 'dart:math';

import 'package:chumbo/game/rules.dart';

/// Random source whose next answers are chosen by the search, so chance nodes
/// run through the real rules instead of a copy of them.
final class ScriptedRandom implements Random {
  int number = 0;
  @override
  bool nextBool() => false;
  @override
  int nextInt(int max) => number % max;
  @override
  double nextDouble() => .5;
}

/// A table the search overwrites by the million. Copies what matters until the
/// chamber empties; it is never asked to load.
final class Scratch extends Match {
  final ScriptedRandom dice;
  Scratch(super.mode, this.dice) : super(rng: dice, record: false);

  void copyFrom(Match o) {
    round = o.round;
    turn = o.turn;
    maxLives = o.maxLives;
    sawed = o.sawed;
    flipped = o.flipped;
    loads = o.loads;
    law = o.law;
    spun = o.spun;
    phase = o.phase;
    drawPending = o.drawPending;
    for (var p = 0; p < 2; p++) {
      lives[p] = o.lives[p];
      cuffed[p] = o.cuffed[p];
      immune[p] = o.immune[p];
      saints[p] = o.saints[p];
      accused[p] = o.accused[p];
      final to = items[p], from = o.items[p];
      for (var i = 0; i < Match.slots; i++) {
        to[i] = from[i];
      }
    }
    chamber.length = 0;
    for (var i = 0; i < o.chamber.length; i++) {
      chamber.add(o.chamber[i]);
    }
  }
}
