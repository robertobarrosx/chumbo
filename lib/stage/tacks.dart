/// The brass tacks on the stock of the gun, as on the rifles of the Old West: one for
/// every nickname won at this table. Printed by `tool/blender/tacks.py`.
library;

import 'package:flutter/widgets.dart';

/// Where each of them goes, in the order in which they fill the stock and in pixels
/// of `gun.webp`. There is one for every nickname in `lib/content/apelidos.dart`.
const tackPlaces = <Offset>[
  // the sun round the medallion
  Offset(212, 212), Offset(229.2, 215.4), Offset(243.8, 225.2), Offset(253.6, 239.8), Offset(257, 257), Offset(253.6, 274.2), Offset(243.8, 288.8),
  Offset(229.2, 298.6), Offset(212, 302), Offset(194.8, 298.6), Offset(180.2, 288.8), Offset(170.4, 274.2), Offset(167, 257), Offset(170.4, 239.8),
  Offset(180.2, 225.2), Offset(194.8, 215.4),
  // a star
  Offset(126, 245), Offset(126, 216.5), Offset(134.5, 233.4), Offset(153.1, 236.2), Offset(139.7, 249.4), Offset(142.8, 268.1), Offset(126, 259.4),
  Offset(109.2, 268.1), Offset(112.3, 249.4), Offset(98.9, 236.2), Offset(117.5, 233.4),
  // a diamond
  Offset(290, 238), Offset(290, 217.5), Offset(300.2, 227.8), Offset(310.5, 238), Offset(300.2, 248.2), Offset(290, 258.5), Offset(279.8, 248.2),
  Offset(269.5, 238), Offset(279.8, 227.8),
  // the comb
  Offset(86, 197), Offset(100.9, 196.5), Offset(115.9, 196.1), Offset(130.8, 195.7), Offset(145.8, 195.3), Offset(160.7, 195), Offset(175.6, 194.8),
  Offset(190.6, 194.6), Offset(205.5, 194.6), Offset(220.4, 194.6), Offset(235.4, 194.8), Offset(250.3, 195), Offset(265.2, 195.3),
  Offset(280.2, 195.7), Offset(295.1, 196.1), Offset(310.1, 196.5), Offset(325, 197),
  // the butt
  Offset(86, 213.1), Offset(86, 229.2), Offset(86, 245.3), Offset(86, 261.4), Offset(86, 277.5), Offset(86, 293.6), Offset(86, 309.7),
  Offset(86, 325.8), Offset(86, 341.9),
  // the toe
  Offset(86, 358), Offset(101.9, 353.3), Offset(117.9, 348.5), Offset(133.8, 343.8), Offset(149.7, 339), Offset(165.7, 334.1), Offset(181.6, 329.1),
  Offset(197.5, 324.1), Offset(213.5, 318.9), Offset(229.4, 313.7), Offset(245.3, 308.4), Offset(261.3, 303), Offset(277.2, 297.6),
  Offset(293.1, 292.1), Offset(309.1, 286.5), Offset(325, 281),
  // and up to the checkering
  Offset(325, 213.8), Offset(325, 230.6), Offset(325, 247.4), Offset(325, 264.2),
  // four steps down to the cellar
  Offset(309, 269.5), Offset(293.3, 275), Offset(277.6, 280.5), Offset(261.9, 286),
  // and the last of all in the middle of the sun
  Offset(212, 257),
];

/// Width of the picture of one tack there. Its head takes [tackHead] of it.
const tackSize = 13 / tackHead, tackHead = .78;

/// The part of `gun.webp` that has them.
const stockPart = Rect.fromLTRB(70, 180, 340, 375);

/// A place in `gun.webp` as table pixels from the pivot of the gun.
Offset onGun(Offset px) => px / 1.8 - const Offset(420, 100);

/// How the side of the stock turns away as the gun goes up, around its pivot and frame
/// by frame of its sequence. Past the last one it is out of sight.
final stockRoll = [
  Matrix4.identity(),
  Matrix4(1.0001, -.0003, 0, 0, .0001, .9996, 0, 0, 0, 0, 1, 0, 0, .9, 0, 1), //
  Matrix4(1.0001, -.0011, 0, 0, .0003, .9881, 0, 0, 0, 0, 1, 0, 0, 3.3, 0, 1), //
  Matrix4(1.0009, -.0021, 0, 0, .0051, .9445, 0, 0, 0, 0, 1, 0, -.2, 6.8, 0, 1), //
  Matrix4(1.0019, -.0032, 0, 0, .0293, .8501, 0, 0, 0, 0, 1, 0, -1.2, 10.9, 0, 1), //
  Matrix4(.9989, -.0038, 0, 0, .0942, .7002, 0, 0, 0, 0, 1, 0, -4.3, 14.9, 0, 1), //
  Matrix4(.9860, -.0036, 0, 0, .2063, .5112, 0, 0, 0, 0, 1, 0, -10.1, 18.2, 0, 1), //
  Matrix4(.9569, -.0027, 0, 0, .3540, .3146, 0, 0, 0, 0, 1, 0, -19.4, 20.4, 0, 1), //
  Matrix4(.9081, -.0015, 0, 0, .5145, .1453, 0, 0, 0, 0, 1, 0, -30, 21.5, 0, 1), //
];
