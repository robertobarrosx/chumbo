import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'grit.dart';
import 'lettering.dart';
import 'surfaces.dart';
import 'theme.dart';

/// A standing cartridge, drawn after the ones on the table. Told apart without
/// colour: CHEIO has a tall brass and a sun on the hull; VAZIO a short brass,
/// two bands and a rolled lip. Null is one nobody has seen: wrapped in paper.
class ShellPicture extends StatelessWidget {
  final bool? live;
  final double height;
  const ShellPicture({super.key, required this.live, this.height = 90});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: height * .42,
    height: height,
    child: Baked(bakeKey: ('shell', live), bleed: EdgeInsets.all(height * .14), paint: (c, s) => paintShell(c, Offset.zero & s, live: live)),
  );
}

/// The sun printed on every live hull, and used as its sign on paper.
Path sunPath(Offset at, double r, {int rays = 12}) {
  final p = Path()..fillType = PathFillType.evenOdd;
  final star = Path();
  for (var i = 0; i < rays * 2; i++) {
    final a = math.pi * i / rays - math.pi / 2, d = i.isEven ? r : r * .56;
    final q = at + Offset(math.cos(a), math.sin(a)) * d;
    i == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
  }
  p.addPath(star..close(), Offset.zero);
  for (final k in [.47, .33, .17]) {
    p.addOval(Rect.fromCircle(center: at, radius: r * k));
  }
  return p;
}

/// Bake-time. [r] should be about 0.42 : 1. With [plain] the hull is left free
/// for a figure: no sun, the bands down at the brass, a red dark enough to read
/// pale letters on.
void paintShell(Canvas c, Rect r, {required bool? live, bool shadow = true, bool plain = false}) {
  final w = r.width, h = r.height, k = h / 100, cx = r.center.dx, cut = live == true ? (plain ? .68 : .625) : .79;
  Rect part(double half, double y0, double y1) => Rect.fromLTRB(cx - w * half, r.top + h * y0, cx + w * half, r.top + h * y1);
  final hull = part(.44, live == false ? .03 : 0, cut + .02), base = part(.465, cut, .95), rim = part(.5, .945, 1);
  final outline = Path()
    ..addRRect(RRect.fromRectAndCorners(hull, topLeft: Radius.circular((live == false ? 1.5 : 5) * k), topRight: Radius.circular((live == false ? 1.5 : 5) * k)));

  Paint tube(Rect q, List<Color> colors) => Paint()..shader = ui.Gradient.linear(q.centerLeft, q.centerRight, colors, const [0, .17, .36, .64, 1]);
  if (shadow) {
    paintShadow(c, Path()..addPath(outline, Offset.zero)..addRect(base)..addRect(rim), lift: 5 * k);
  }
  c.drawPath(outline, tube(hull, switch (live) {
    true when plain => const [Color(0xFF3A0607), Color(0xFF84150F), Color(0xFF9E2119), Color(0xFF76120E), Color(0xFF2E0405)],
    true => const [Color(0xFF52090A), Color(0xFFA9211C), Color(0xFFDE5444), Color(0xFF9A1A16), Color(0xFF3A0506)],
    false => const [Color(0xFF6C6A60), Color(0xFFD2CEBF), Color(0xFFFFFDF2), Color(0xFFCBC6B4), Color(0xFF5C594D)],
    null => const [Color(0xFF3E2A16), Color(0xFF9C7A4C), Color(0xFFC9A877), Color(0xFF8C6A3E), Color(0xFF332110)],
  }));
  c.save();
  c.clipPath(outline);
  if (live == true) {
    // Corrugated plastic, then the printed sun, worn by handling.
    for (var i = 1; i < 11; i++) {
      final x = cx - math.cos(math.pi * i / 11) * hull.width / 2;
      c.drawLine(Offset(x, hull.top + 3 * k), Offset(x, hull.bottom), Paint()..strokeWidth = .7 * k..color = const Color(0x52200000));
      c.drawLine(Offset(x + .8 * k, hull.top + 3 * k), Offset(x + .8 * k, hull.bottom), Paint()..strokeWidth = .35 * k..color = const Color(0x3DFFB4A0));
    }
    if (!plain) {
      c.saveLayer(hull, Paint());
      c.drawPath(sunPath(Offset(cx, r.top + h * .35), w * .36), Paint()..color = const Color(0xFFF2D9A6));
      c.drawRect(hull, grit(Grit.wear, BlendMode.dstOut, .5, sx: .3));
      c.restore();
    }
  } else if (live == false) {
    for (final y in plain ? const [.655, .727] : const [.235, .425]) {
      final b = part(.44, y, y + (plain ? .045 : .1));
      c.drawRect(b, tube(b, const [Color(0xFF0B1015), Color(0xFF232F3C), Color(0xFF4F6072), Color(0xFF1F2A36), Color(0xFF080C10)]));
      c.drawRect(b, grit(Grit.wear, BlendMode.plus, .3, sx: .3, tint: const Color(0xFF6C6A60)));
    }
  } else {
    for (var i = 0; i < 5; i++) {
      final y = hull.top + hull.height * (.12 + .19 * i);
      c.drawLine(Offset(hull.left, y), Offset(hull.right, y + 5 * k), Paint()..strokeWidth = .6 * k..color = const Color(0x4D2A1608));
    }
    final l = Label('?', Face.title(w * .82));
    l.paint(c, l.centredOn(Offset(cx, r.top + h * .41)), Craft.letterpress);
  }
  c.drawRect(hull, grit(Grit.grain, BlendMode.overlay, .35, sx: .6));
  c.drawRect(
    Rect.fromLTRB(hull.left, base.top - 4 * k, hull.right, base.top),
    Paint()..shader = ui.Gradient.linear(Offset(0, base.top - 4 * k), Offset(0, base.top), const [Color(0x00000000), Color(0x73000000)]),
  );
  c.restore();
  if (live == false) {
    final lip = part(.46, 0, .055);
    c.drawRRect(RRect.fromRectAndRadius(lip, Radius.circular(2.4 * k)), tube(lip, const [Color(0xFF6C6A60), Color(0xFFE3DFD0), Color(0xFFFFFFFA), Color(0xFFD2CEBF), Color(0xFF5C594D)]));
    c.drawRect(Rect.fromLTRB(lip.left, lip.bottom, lip.right, lip.bottom + 1.2 * k), Paint()..color = const Color(0x4D1A140A));
  }

  const brass = [Color(0xFF3F260A), Color(0xFFB9812F), Color(0xFFFFE3A0), Color(0xFFA56E27), Color(0xFF2F1B07)];
  c.drawRect(base, tube(base, brass));
  void ring(double y, double t) {
    final b = part(.475, y, y + t);
    c.drawRect(b, tube(b, const [Color(0xFF4E300E), Color(0xFFD59B43), Color(0xFFFFF0C0), Color(0xFFB9803A), Color(0xFF3A2209)]));
    c.drawRect(Rect.fromLTRB(b.left, b.bottom, b.right, b.bottom + 1.1 * k), Paint()..color = const Color(0x85200F02));
  }

  ring(cut, .025);
  if (live == true) ring(.79, .05);
  ring(.915, .02);
  c.drawRect(base, grit(Grit.brushed, BlendMode.overlay, .4, sx: .5, sy: .4, turn: math.pi / 2));
  c.drawRRect(RRect.fromRectAndRadius(rim, Radius.circular(1.6 * k)), tube(rim, brass));
  c.drawRect(Rect.fromLTRB(rim.left + 1 * k, rim.top, rim.right - 1 * k, rim.top + .9 * k), Paint()..color = const Color(0xA6FFF3CC));
}

/// Rust-red and slate, for texts that name the two kinds.
Color shellInk(bool live) => live ? Tone.redInk : const Color(0xFF22303B);
