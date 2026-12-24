import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'pen.dart';

/// A yellow slip out of the book of debts, pinned across the bill: what whoever
/// lost now owes. "Deve: lavar a louça" in front of them, "Brasa deve: lavar a
/// louça" in front of the person they owe it to. Whatever comes before the colon
/// is set in red. With [gone] a red pencil strikes it out a moment later: they
/// played double or nothing, and it was nothing.
///
/// `SeatResult(owed: ..., owedGone: ...)` places it, just above the score; it is
/// 932 x 84.
class OwedStrip extends StatelessWidget {
  static const size = Size(932, 84);
  final String text;
  final bool gone;
  const OwedStrip({super.key, required this.text, this.gone = false});

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: Baked(
      bakeKey: ('owed', text),
      bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
      paint: (c, s) => _paint(c, Offset.zero & s),
      child: SizedBox.fromSize(
        size: size,
        child: !gone
            ? null
            : TweenAnimationBuilder(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 2100),
                curve: const Interval(.78, 1, curve: Curves.easeInOut),
                builder: (context, t, _) => CustomPaint(painter: _Strike(t, _scale < _least ? 17 : 8, lit(Tone.redInk, CoreSpace.lightOf(context)))),
              ),
      ),
    ),
  );

  static const _lead = 60.0, _body = 46.0, _gap = 20.0, _least = .8, _room = 804.0;
  (String, String) get _parts {
    final at = text.indexOf(':');
    return (at < 0 ? '' : text.substring(0, at + 1), text.substring(at + 1).trim());
  }

  /// How much the sentence has to shrink to stay on one line.
  double get _scale {
    final (lead, what) = _parts;
    return math.min(1, _room / (Label(lead, Face.title(_lead)).width + (lead.isEmpty ? 0 : _gap) + Label(what, Face.body(_body, weight: 720)).width));
  }

  void _paint(Canvas c, Rect r) {
    paintSlip(c, r);
    final (lead, what) = _parts;
    final k = _scale, gap = lead.isEmpty ? 0.0 : _gap;
    if (k >= _least) {
      // One sentence on one line, the verb in red.
      final red = Label(lead, Face.title(_lead * k)), ink = Label(what, Face.body(_body * k, weight: 720)), x = r.center.dx - (red.width + gap + ink.width) / 2;
      if (lead.isNotEmpty) red.paint(c, Offset(x, r.center.dy - red.capMiddle), Craft.letterpress, color: Tone.redInk);
      ink.paint(c, Offset(x + red.width + gap, r.center.dy - ink.capMiddle), Craft.letterpress);
    } else {
      final red = Label(lead, Face.title(42), maxWidth: _room), ink = Label(what, Face.body(37, weight: 720), maxWidth: _room);
      red.paint(c, Offset(r.center.dx - red.width / 2, r.top + 24 - red.capMiddle), Craft.letterpress, color: Tone.redInk);
      ink.paint(c, Offset(r.center.dx - ink.width / 2, r.top + 58 - ink.capMiddle), Craft.letterpress);
    }
    for (final (x, seed) in [(r.left + 30, 3), (r.right - 30, 4)]) {
      paintTack(c, Offset(x, r.center.dy - 2), 11, seed: seed);
    }
  }
}

/// A slip of the yellow paper that debts are written on, torn at both ends, with
/// a red line at the head and at the foot. Bake-time only.
void paintSlip(Canvas c, Rect r, {int seed = 83}) {
  const torn = {AxisDirection.left, AxisDirection.right};
  final sheet = sheetPath(r, seed, torn: torn, tear: 4.5);
  paintShadow(c, sheet, lift: 11);
  c.saveLayer(r.inflate(6), Paint());
  paintPaper(c, r, seed: seed, age: .35, thickness: 2.4, torn: torn, outline: sheet, shadow: false);
  c.save();
  c.clipPath(sheet);
  c.drawRect(r.inflate(6), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFFFFE48E));
  final lines = Path()
    ..addRect(Rect.fromLTWH(r.left, r.top + 7, r.width, 1.6))
    ..addRect(Rect.fromLTWH(r.left, r.bottom - 8.6, r.width, 1.6));
  c.drawPath(lines, Paint()..color = const Color(0x8CA0402E));
  c.restore();
  c.restore();
}

/// Twice across with a red pencil, [off] above and below the middle.
class _Strike extends CustomPainter {
  final double t, off;
  final Color color;
  _Strike(this.t, this.off, this.color);

  @override
  void paint(Canvas c, Size s) {
    final m = s.height / 2, l = 70.0, r = s.width - 70, red = Paint()..color = color.withValues(alpha: .86);
    void line(double x0, double y0, double x1, double y1, double t) {
      if (t > 0) c.drawPath(penLine([for (var i = 0; i <= 40; i++) Offset(x0 + (x1 - x0) * i / 40, y0 + (y1 - y0) * i / 40 + 1.8 * math.sin(i * .32 + x0))], 7, t), red);
    }

    line(l, m - off + 4, r, m - off - 3, t / .48);
    line(l + 26, m + off + 3, r - 12, m + off - 3, (t - .52) / .48);
  }

  @override
  bool shouldRepaint(_Strike old) => old.t != t || old.off != off || old.color != color;
}

/// The round head of a brass tack.
void paintTack(Canvas c, Offset at, double r, {int seed = 3}) {
  paintCast(c, Path()..addOval(Rect.fromCircle(center: at, radius: r)), depth: r * .34, bevel: r * .3, lift: r * .55, seed: seed);
  c.drawOval(
    Rect.fromCenter(center: at.translate(-r * .22, -r * .34), width: r * .7, height: r * .4),
    Paint()
      ..color = const Color(0xCCFFF8E0)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .12),
  );
}
