import 'package:flutter/widgets.dart';

import '../icons.dart';
import '../ornaments.dart';

/// The key of the sixth letter: its bow around the origin, 56 up and to each
/// side, and its bit pointing down, 139 below.
Path keyPath() => _key ??= () {
  Path box(double l, double t, double r, double b, [double round = 0]) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(round)));
  Path disc(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  Path add(Path a, Path b) => pathOp(PathOperation.union, a, b);
  Path cut(Path a, Path b) => pathOp(PathOperation.difference, a, b);

  // The bow: a ring with a bead on each side, and the seal of a law inside.
  var p = disc(0, 0, 42);
  for (final (x, y) in const [(0.0, -45.0), (-45.0, 0.0), (45.0, 0.0)]) {
    p = add(p, disc(x, y, 11));
  }
  p = cut(p, disc(0, 0, 29));
  p = add(p, lozenge(Offset.zero, 30, 62));
  p = cut(p, disc(0, 0, 6.5));
  // Neck, collars and shank.
  p = add(p, box(-14, 39, 14, 48, 3));
  p = add(p, box(-9, 46, 9, 56));
  p = add(p, box(-13, 54, 13, 61, 3));
  p = add(p, box(-6.5, 58, 6.5, 139, 3));
  // The bit, with its wards.
  p = add(p, box(4, 92, 40, 131, 2));
  p = cut(p, box(17, 98, 22, 113));
  p = cut(p, box(27, 110, 32, 132));
  p = cut(p, box(30, 90, 41, 98));
  return p;
}();

Path? _key;
