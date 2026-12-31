import 'dart:math';
import 'dart:ui';

import '../game/rules.dart';

/// Table coordinates: the playable core is 1000 x 2222 logical px, 100 px per
/// modelled unit. Player 0 sits at the bottom, player 1 at the top.
const coreSize = Size(1000, 2222);
const tableCenter = Offset(500, 1111);
const ringRadius = 418.0;

/// Table art covers more than the core, for other aspect ratios and shake.
const tableRect = Rect.fromLTWH(-200, -189, 1400, 2600);

/// Maps a point from player 0's point of view to the view of [p].
Offset seat(int p, Offset o) => p == 0 ? o : Offset(1000 - o.dx, 2222 - o.dy);
double seatAngle(int p) => p == 0 ? 0 : pi;

Offset slotPos(int p, int slot) =>
    seat(p, Offset(500 + (slot % 4 - 1.5) * 234, 1745 + (slot ~/ 4 - .5) * 180));

/// Cups sit at fixed places in the brass rail: fill them from the middle.
Offset candlePos(int p, int i, int count) {
  final first = (6 - count) ~/ 2;
  return seat(p, Offset(500 + (first + i - 2.5) * 122, 2011));
}

/// Where the gun lies, for the player in turn: muzzle to their right.
double restAngle(int turn) => turn == 0 ? 0 : pi;

/// Direction of the muzzle when aiming at [target].
double aimAngle(int target) => target == 0 ? pi / 2 : -pi / 2;

/// Fired hulls pile up in the two corners each person has at their left,
/// between the ring, the tray and the edge of the table.
Offset hullRest(int n, Random r) {
  const pile = [Offset(104, 1488), Offset(88, 1424), Offset(170, 1512), Offset(98, 1372), Offset(132, 1452)];
  final s = seat(n % 2, pile[n ~/ 2 % pile.length]);
  return s + Offset(r.nextDouble() * 18 - 9, r.nextDouble() * 14 - 7);
}

/// Of the whole picture of a candle.
const candleSize = Size(96, 160);

/// The capsule stands at the end of the candle rail of whoever holds it, and a
/// vest at the other end, beside the candles it minds.
Offset capsulePos(int side) => seat(side, const Offset(930, 2000));
Offset vestPos(int side) => seat(side, const Offset(82, 1972));

/// Where it stands while the barrel looks at who wears it: before the candles,
/// in the way of the shell.
Offset vestGuard(int side) => seat(side, const Offset(500, 1896));
const vestGuardScale = 1.36;

const vestSize = Size(150, 190);

/// The stove lid on its chest: where, from the middle of the picture, and how
/// big when it comes off. And what jumps out of a bottle.
const vestLid = Offset(-1, -2), lidSize = Size(80, 80), pillSize = Size(64, 64);

/// The mouth of the bottle, from the middle of the item.
const bottleMouth = Offset(34, 4);

// Interface geometry, seat-local.
const bigMark = Offset(500, 1745), midMark = Offset(500, 1345), handMark = Offset(92, 1466);
const bigMarkRadius = 130.0, midMarkRadius = 118.0, handMarkRadius = 84.0;
const eyeDisc = Offset(908, 1466), nailSpot = Offset(964, 1172);

/// Where fingers count in a contest: over the whole tray, frame excluded. The
/// two fields are 6 cm apart, so no finger is ever in doubt.
const contestField = Rect.fromLTRB(60, 1560, 940, 1960);

/// The knot of the rope on the stock, from the middle of the gun.
const ropeKnot = Offset(-306, 6);

/// Where the cord of the blind ends before anybody has pulled it: the wood that hangs from
/// it lies under a thumb that is on [bigMark].
const cordEnd = Offset(500, 1622);

/// Where its two halves meet: on the tube of the gun at rest, clear of the name of it.
const cordRing = Offset(572, 1111);

/// From there it goes up to the window, which is this way, and into the eyes of whoever looks:
/// the frame of that part, held at the ring.
const windowWay = Offset(-.57358, -.81915), riseSize = Size(620, 860), riseFoot = Offset(.95, .96);

/// That piece of wood, held at the top.
const pullSize = Size(120, 200), pullTop = Offset(.5, .1);

/// Shells lined up on the leather for both players to count.
Offset shownShellPos(int i, int n) {
  final gap = min(92.0, 640 / n);
  return tableCenter + Offset((i - (n - 1) / 2) * gap, 0);
}

String itemSprite(Item i) => 'item_${i.name}';
String shellSprite(Shell s, {bool spent = false}) =>
    'shell_${s == Shell.live ? 'live' : 'blank'}${spent ? '_spent' : ''}';

/// Where the saw goes through the barrel, from the middle of the resting gun.
const sawCut = Offset(295, -37);
