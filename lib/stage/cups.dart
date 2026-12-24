import 'dart:math';
import 'dart:ui';

import 'actors.dart';
import 'layout.dart';

/// A cup of the house on the ring and the blue fire in it: one for each flame of
/// the row that burns.
class CupActor extends Actor {
  static const size = Size(140, 140), rest = .85;

  /// As in a candle: 0 out, 1 burning, above 1 flaring, and smoke once it is out.
  double power = 0, wind = 0, smoke = 0;

  /// It counts as one of the flames of the house, whatever its fire is doing.
  bool lit = false;

  /// Buckshot has gone through it.
  bool torn = false;

  /// Nothing but the fire: on its way along the ring, or on somebody's candle.
  final bool bare;
  final double seed;
  CupActor(super.pos, this.seed, {super.angle, super.scale = rest, super.alpha, super.lift, this.bare = false});

  /// The way out from the middle of the table.
  double get way => (pos - tableCenter).direction;

  /// Seen from over the middle, whatever stands up leans outwards. Those of the
  /// candles are drawn as people see them from their side.
  double get lean => bare ? angle : way + pi / 2;
}

/// Four at each end of the resting gun, clear of the pads and of everything that
/// can be touched. Two in a row are at opposite ends, so that both go down
/// evenly and look the same from the two sides.
Offset cupPos(int i) {
  const turns = [17.5, -17.5, 33.0, -33.0];
  final a = turns[i ~/ 2 % 4] * pi / 180 + (i.isOdd ? pi : 0);
  return tableCenter + Offset(cos(a), sin(a)) * 430;
}

/// A shell on its end: from above nobody can tell which one it is.
class StandingShell extends ShellActor {
  bool up = true;
  StandingShell(super.kind, super.pos, {super.angle, super.scale, super.alpha, super.lift});

  /// In front of whoever it is meant for.
  static Offset place(int side) => seat(side, const Offset(500, 1217));
  static const size = 1.4;
}

/// A spark of the cold fire.
class ColdSpark extends Particle {
  ColdSpark(Offset pos, Offset vel, double life, double size, {super.z, super.vz}) : super(Speck.spark, pos, vel, life, size);
}
