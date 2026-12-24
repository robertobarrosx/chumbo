import 'dart:ui';

import '../game/rules.dart';
import 'layout.dart';

/// Anything that lies on or hovers above the table.
class Actor {
  Offset pos;
  double angle, scale, alpha;

  /// Height above the table: moves the shadow away and softens it.
  double lift;
  Actor(this.pos, {this.angle = 0, this.scale = 1, this.alpha = 1, this.lift = 0});
}

class GunActor extends Actor {
  GunActor(super.pos);

  /// 0 flat on its side, 1 upright with the muzzle raised at the target.
  double aim = 0;

  /// 1 = fore-end pulled all the way back.
  double pump = 0;
  double recoil = 0;
  bool sawed = false;

  /// Red-hot sawn edge.
  double heat = 0;
  double glow = 0;

  /// Muzzle flash light on the raised gun.
  double flash = 0;
}

class ItemActor extends Actor {
  final Item item;
  double glow = 0;

  /// Half turns of the coin around the vertical axis.
  double flip = 0;
  ItemActor(this.item, super.pos, {super.angle, super.scale, super.alpha, super.lift});
}

/// `wager`: a card with a shell on its other side.
class SlipActor extends Actor {
  Shell face;

  /// 0 face down, 1 face up.
  double flip = 0;
  SlipActor(this.face, super.pos, {super.angle, super.scale, super.alpha, super.lift});
}

/// A match drawn from under somebody's finger, to be counted.
class StickActor extends Actor {
  /// Side of the table it came from.
  final int side;

  /// Flame on its head, and how much of it is charcoal by now.
  double flame = 0, burnt = 0;
  StickActor(this.side, super.pos, {super.angle, super.scale, super.alpha, super.lift});
}

/// The rope of a tug: tied to the stock of the gun, one half for each side.
class RopeActor {
  /// Where each half ends, by side of the table.
  final ends = [seat(0, bigMark), seat(1, bigMark)];

  /// How far each half has come out of the knot.
  double out = 0;

  /// Jerk of the last pull of each side, 1 fading to 0, and how loose it lies.
  final jerk = [0.0, 0.0], slack = [1.0, 1.0];

  /// How far each half has flown off since it came loose, 0 while tied.
  final loose = [0.0, 0.0];

  /// Strands that gave way, 0..3.
  int frayed = 0;
  double knot = 0, alpha = 1;

  /// Where fingers have just pulled, newest last.
  final marks = <PullMark>[];
}

class PullMark {
  final Offset pos;

  /// It moved the gun: past the rhythm a hand can keep, it does not.
  final bool strong;
  double age = 0;
  PullMark(this.pos, {required this.strong});
}

class ShellActor extends Actor {
  Shell kind;
  bool spent;

  /// Tumble phase in turns; null draws the flat sprite.
  double? tumble;
  ShellActor(this.kind, super.pos, {super.angle, super.scale, super.alpha, super.lift, this.spent = false, this.tumble});
}

class CandleActor {
  final int player, index, variant;
  final Offset base;

  /// 0 out, 1 burning, above 1 flaring.
  double power = 0;
  double wind = 0;

  /// Cowering after a knock on the table, 1 fading to 0.
  double flinch = 0;

  /// Smoke rising from a wick that just went out, 1 to 0.
  double smoke = 0;
  double alpha = 1;
  CandleActor(this.player, this.index, this.variant, this.base);
}

class Decal {
  final String sprite;
  final Offset pos;
  final double angle, size;
  double alpha;
  Decal(this.sprite, this.pos, this.angle, this.size, {this.alpha = 1});
}

class Puff {
  final Offset pos, drift, velocity;
  final double size, life, seed, density;
  double age = 0;
  Puff(this.pos, this.size, this.life, this.seed, {this.drift = Offset.zero, this.velocity = Offset.zero, this.density = 1});
}

class Blast {
  final Offset pos;
  final double angle, size, life, seed;
  double age = 0;
  Blast(this.pos, this.angle, this.size, this.life, this.seed);
}

enum Speck { spark, splinter, mote, ember, wax }

class Particle {
  final Speck kind;
  Offset pos, vel;
  double z, vz, life, size, spin, angle;
  final double maxLife;
  Particle(this.kind, this.pos, this.vel, this.life, this.size, {this.z = 0, this.vz = 0, this.spin = 0, this.angle = 0})
    : maxLife = life;
}
