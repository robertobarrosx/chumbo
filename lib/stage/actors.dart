import 'dart:math' show pi, pow;
import 'dart:ui';

import '../game/rules.dart';
import '../ui/letters/address.dart';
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

/// Anything else that lies on the table for a while: a letter, a vest by the
/// candles, a cup of the house.
class PropActor extends Actor {
  String sprite;

  /// Of the whole picture, in table px.
  final Size size;
  double glow = 0;

  /// How hot what burns in it still is: its `_glow`, laid over the picture.
  double embers = 0;

  /// How wide it looks along its own x: a disc that leans is seen flatter.
  double squash = 1;

  /// When the picture is a sheet of [cols] by [rows]: which one, from 0.
  final int cols, rows;
  int frame = 0;

  /// Over the gun and whatever is in the air.
  bool above;

  /// It is an envelope, and this stands on both of its flaps: it goes with them as it opens.
  final Address? address;
  PropActor(this.sprite, this.size, super.pos, {super.angle, super.scale, super.alpha, super.lift, this.cols = 1, this.rows = 1, this.above = false, this.address});
}

/// The wax on a letter: each thumb warms its side, and both together crack it.
class SealActor extends Actor {
  static const frame = Size(200, 200);
  final warm = [0.0, 0.0];
  double crack = 0;
  SealActor(super.pos, {super.angle, super.scale, super.alpha, super.lift});
}

/// The open watch of a contest for two: its dial, and a hand for each side that
/// only shows up when nobody counts any more.
class WatchActor extends Actor {
  static const size = Size(640, 640), hand = Size(320, 52), hub = Offset(.225, .5);

  /// Seconds each hand has run, by side of the table. It leaves from the rival
  /// and gets to its owner at seven sharp: once round is the [watchLimit].
  final run = [0.0, 0.0];

  /// How much there is of each hand, and of what it is off by on the rim.
  final shown = [0.0, 0.0], miss = [0.0, 0.0];

  /// Whose hands it will close on, once that is known.
  int? loser;

  /// The only light there is while people count, and where on the brass it falls:
  /// every tick makes it jump.
  double light = 0, shine = 0, glow = 0;
  WatchActor(super.pos, {super.scale, super.alpha, super.lift});

  double angleOf(int side) => aimAngle(1 - side) + run[side] * _turn;

  /// Seven seconds, for the hand of [side].
  double goalOf(int side) => aimAngle(side);
  double missOf(int side) => (run[side] - watchGoal / 1000) * _turn;
  static const _turn = 2 * pi * 1000 / watchLimit;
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
  /// It is the [cord] of the blind instead: thinner, joined over the middle of the table,
  /// and with a piece of turned wood at each end to hold it by.
  final bool cord;
  RopeActor({this.cord = false});

  /// Where each half ends, by side of the table.
  final ends = [seat(0, bigMark), seat(1, bigMark)];

  /// How far what hangs from each end is turned, for having just fallen or been let go.
  final swing = [0.0, 0.0];

  /// How far each half has come out of the knot.
  double out = 0;

  /// Jerk of the last pull of each side, 1 fading to 0, and how loose it lies.
  final jerk = [0.0, 0.0], slack = [1.0, 1.0];

  /// How far each half has flown off since it came loose, 0 while tied.
  final loose = [0.0, 0.0];

  /// Strands that gave way, 0..3, and how far they let the knot slide along the
  /// stock, in pixels of the gun.
  int frayed = 0;
  double slide = 0;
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

/// The glass of the phone, where a shot came through.
class Crack extends Decal {
  double age = 0;
  Crack(super.sprite, super.pos, super.angle, super.size);

  /// How far the fractures have run from the hole, 0 to 1.
  double get grown => 1 - pow(1 - (age / .16).clamp(0, 1), 2.4).toDouble();

  /// Just broken, it lies above everything there is to read: 1 to 0.
  double get fresh => 1 - ((age - .55) / .9).clamp(0, 1).toDouble();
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

enum Speck { spark, splinter, mote, ember, wax, fibre }

class Particle {
  final Speck kind;
  Offset pos, vel;
  double z, vz, life, size, spin, angle;
  final double maxLife;
  Particle(this.kind, this.pos, this.vel, this.life, this.size, {this.z = 0, this.vz = 0, this.spin = 0, this.angle = 0})
    : maxLife = life;
}
