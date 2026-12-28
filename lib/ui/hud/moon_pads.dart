import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../hold.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../surfaces.dart';
import '../theme.dart';

enum MoonArrow { up, down, spin, none }

/// One side of a decision.
class Choice {
  final String label;
  final String? detail;
  final PadTone tone;
  final MoonArrow arrow;

  /// The largest letter for [label] on a half, where a short word would shout
  /// louder than the longer one it is weighed against.
  final double? letter;
  const Choice(this.label, this.detail, this.tone, {this.arrow = MoonArrow.none, this.letter});

  @override
  bool operator ==(Object other) => other is Choice && other.label == label && other.detail == detail && other.tone == tone && other.arrow == arrow && other.letter == letter;
  @override
  int get hashCode => Object.hash(label, detail, tone, arrow, letter);
}

/// Dark letters are read by the metal around them, and there the thumbs of all these
/// years have rubbed it bright: with one candle left it is what the words live on.
/// Goes on the bare metal, before the letters, and fades out towards the edge of [where].
void paintRub(Canvas c, Path face, Rect where, Metal metal) {
  final color = Color.lerp(metal.light, metal.spec, .5)!;
  c.save();
  c.clipPath(face);
  c.translate(where.center.dx, where.center.dy);
  c.scale(where.width / 2, where.height / 2);
  // Any brighter, and the same words could not be read once they glow under a finger.
  for (final (mode, k) in const [(BlendMode.overlay, .4), (BlendMode.screen, .17)]) {
    c.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..blendMode = mode
        ..shader = ui.Gradient.radial(Offset.zero, 1, [color.withValues(alpha: k), color.withValues(alpha: k * .84), color.withValues(alpha: 0)], const [0, .6, 1]),
    );
  }
  c.restore();
}

/// The lower segment of the leather disc, whole or as one of its halves.
class MoonShape extends Outline {
  static const center = Offset(380, -113), radius = 384.0, gap = 16.0;

  /// 0 left, 1 right, null whole.
  final int? side;
  const MoonShape(this.side);

  @override
  Rect get rect {
    final half = math.sqrt(radius * radius - center.dy * center.dy);
    return Rect.fromLTRB(side == 1 ? center.dx + gap / 2 : center.dx - half, 0, side == 0 ? center.dx - gap / 2 : center.dx + half, center.dy + radius);
  }

  @override
  Path at([double inset = 0]) {
    final r = radius - inset, oval = Rect.fromCircle(center: center, radius: r), top = inset, cut = gap / 2 + inset, soft = math.max(2.0, 15 - inset * .5);
    double angle(Offset p) => math.atan2(p.dy - center.dy, p.dx - center.dx);
    final half = math.sqrt(r * r - math.pow(top - center.dy, 2)), low = center.dy + math.sqrt(r * r - cut * cut);
    // Corners in clockwise order, then the arc back along the ring.
    final a = Offset(side == 1 ? center.dx + cut : center.dx - half, top), b = Offset(side == 0 ? center.dx - cut : center.dx + half, top);
    final p = Path();
    switch (side) {
      case 0:
        final c = Offset(b.dx, low), from = angle(c) + soft / r, to = angle(a) - soft / r;
        p
          ..moveTo(a.dx + soft, top)
          ..lineTo(b.dx - soft, top)
          ..quadraticBezierTo(b.dx, top, b.dx, top + soft)
          ..lineTo(c.dx, c.dy - soft)
          ..quadraticBezierTo(c.dx, c.dy, center.dx + r * math.cos(from), center.dy + r * math.sin(from))
          ..arcTo(oval, from, to - from, false)
          ..quadraticBezierTo(a.dx, a.dy, a.dx + soft, top);
      case 1:
        final d = Offset(a.dx, low), from = angle(b) + soft / r, to = angle(d) - soft / r;
        p
          ..moveTo(a.dx + soft, top)
          ..lineTo(b.dx - soft, top)
          ..quadraticBezierTo(b.dx, b.dy, center.dx + r * math.cos(from), center.dy + r * math.sin(from))
          ..arcTo(oval, from, to - from, false)
          ..quadraticBezierTo(d.dx, d.dy, d.dx, d.dy - soft)
          ..lineTo(d.dx, top + soft)
          ..quadraticBezierTo(d.dx, top, d.dx + soft, top);
      default:
        final from = angle(b) + soft / r, to = angle(a) - soft / r;
        p
          ..moveTo(a.dx + soft, top)
          ..lineTo(b.dx - soft, top)
          ..quadraticBezierTo(b.dx, b.dy, center.dx + r * math.cos(from), center.dy + r * math.sin(from))
          ..arcTo(oval, from, to - from, false)
          ..quadraticBezierTo(a.dx, a.dy, a.dx + soft, top);
    }
    return p..close();
  }

  /// Horizontal room at height [y], [margin] away from the edges.
  (double, double) span(double y, double margin) {
    final half = math.sqrt(math.max(0, radius * radius - math.pow(y - center.dy, 2))) - margin;
    return (side == 1 ? center.dx + gap / 2 + margin : center.dx - half, side == 0 ? center.dx - gap / 2 - margin : center.dx + half);
  }
}

/// Every two-way decision of the game, inlaid in the leather under the gun.
///
/// 760 x 285, top-left corner at seat-local (120, 1224). Left always goes
/// against the rival, right always comes to you. With a single choice the pad
/// is the whole segment.
class MoonPads extends StatefulWidget {
  static const size = Size(760, 285), origin = Offset(120, 1224);

  final Choice? left, right;

  /// Hold progress, 0..1, for the side in [holding].
  final double progress;
  final int? holding;
  final bool enabled;

  /// False sinks the pads flat into the leather and lets touches through.
  final bool shown;

  /// The barrel is coming down over them: they fade to nothing, so that whoever
  /// holds one looks into the muzzle and not at a button. Touches go on
  /// counting.
  final bool bare;

  /// The side in [holding] had its first tap and waits for the second: it glows,
  /// and stays in sight whatever else happens. When [bare] it makes way for the
  /// barrel, smaller and off to its own side.
  final bool armed;

  /// 0 = left, 1 = right.
  final void Function(int side) onStart;
  final VoidCallback onCancel;
  const MoonPads({
    super.key,
    this.left,
    this.right,
    this.progress = 0,
    this.holding,
    this.enabled = true,
    this.shown = true,
    this.bare = false,
    this.armed = false,
    required this.onStart,
    required this.onCancel,
  });

  @override
  State<MoonPads> createState() => _MoonPadsState();
}

class _MoonPadsState extends State<MoonPads> {
  /// What was last on show, and in which state. The pads leave looking like
  /// this, whatever their owner has moved on to; the next pair starts afresh.
  ({Choice? left, Choice? right, int? held, double heat, bool enabled, bool bare, bool armed}) _look = (
    left: null,
    right: null,
    held: null,
    heat: 0,
    enabled: true,
    bare: false,
    armed: false,
  );

  int _sideAt(Offset at) => widget.left == null ? 1 : (widget.right == null || at.dx < MoonShape.center.dx ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return IgnorePointer(
      ignoring: !w.shown,
      child: SizedBox.fromSize(
        size: MoonPads.size,
        child: HoldArea(
          enabled: w.enabled && w.shown,
          accepts: (at) => (at - MoonShape.center).distance <= MoonShape.radius + 8 && at.dy >= -8,
          onStart: (at) => w.onStart(_sideAt(at)),
          onCancel: w.onCancel,
          builder: (context, at) {
            if (w.shown) {
              _look = (
                left: w.left,
                right: w.right,
                held: w.holding ?? (at == null ? null : _sideAt(at)),
                heat: w.armed ? .5 : w.progress,
                enabled: w.enabled,
                bare: w.bare,
                armed: w.armed,
              );
            }
            final left = _look.left, right = _look.right, held = _look.held, one = left ?? right;
            return TweenAnimationBuilder<double>(
              tween: Tween(end: _look.bare ? 1 : 0),
              duration: _look.bare ? const Duration(milliseconds: 240) : const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              builder: (context, bare, _) => TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: w.shown ? 1 : 0),
                duration: w.shown ? const Duration(milliseconds: 260) : const Duration(milliseconds: 130),
                curve: w.shown ? Pace.settle : Pace.leave,
                builder: (context, v, _) {
                  double seen(bool here) => v * (here && _look.armed ? 1 : 1 - bare);
                  Widget away(int side, Widget pad) => Transform.scale(
                    scale: _look.armed && (held == side || one != null && (left == null || right == null)) ? 1 - .3 * bare : 1,
                    alignment: side == 0 ? const Alignment(-.86, -1) : const Alignment(.86, -1),
                    child: pad,
                  );
                  return Transform.scale(
                    scale: .93 + .07 * v,
                    alignment: Alignment.topCenter,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Sunk for good, they are gone, and with them all they knew.
                        if (w.shown || v > 0)
                          if (left != null && right != null) ...[
                            away(0, _pad(0, left, held == 0, held == 1, seen(held == 0))),
                            away(1, _pad(1, right, held == 1, held == 0, seen(held == 1))),
                          ] else if (one != null) ...[
                            _pad(null, one, held != null, false, v * (1 - bare)),
                            if (_look.armed && bare > 0) away(1, _pad(1, one, true, false, v * bare)),
                          ],
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _pad(int? side, Choice it, bool held, bool aside, double opacity) {
    final craft = it.tone.craft, letter = it.tone.letter;
    void layout(void Function(Label l, Offset at) text, void Function(Glyph g, Rect r) icon) => _compose(side, it, text, icon);
    return Semantics(
      button: true,
      label: [it.label, ?it.detail].join('. '),
      child: Springy(
        target: held ? 1 : 0,
        builder: (context, sink, _) => PadFace(
          id: ('moon', side, it),
          shape: (_) => MoonShape(side),
          metal: it.tone.metal,
          // Same metal on both sides must not look like the same casting.
          seed: 5 + it.tone.index * 4 + (side ?? 2),
          depth: 9,
          lift: 11,
          sink: sink,
          heat: held ? _look.heat : 0,
          dim: !_look.enabled,
          aside: aside,
          opacity: opacity.clamp(0, 1),
          toward: it.arrow == MoonArrow.down ? AxisDirection.down : AxisDirection.up,
          marks: (c, s) {
            if (letter == null) _rub(c, side, it.tone.metal);
            layout((l, at) => l.paint(c, at, craft, color: letter), (g, r) => paintGlyph(c, g, r, craft, color: letter));
          },
          glow: (c, s, p) => layout((l, at) => l.stampAt(at)(c, p), (g, r) => glyphStamp(g, r)(c, p)),
        ),
      ),
    );
  }

  static void _rub(Canvas c, int? side, Metal metal) {
    final shape = MoonShape(side);
    final (a, b) = shape.span(96, 0);
    // Lead is pale as it is: only the name needs it.
    final (middle, high) = side == null ? (98.0, 236.0) : (metal == Metal.lead ? (50.0, 116.0) : (80.0, 200.0));
    paintRub(c, shape.at(13), Rect.fromCenter(center: Offset((a + b) / 2, middle), width: (b - a) * (side == null ? 1 : 1.4), height: high), metal);
  }

  /// Halves hang their text from the central cut; a whole segment centres it.
  static void _compose(int? side, Choice it, void Function(Label l, Offset at) text, void Function(Glyph g, Rect r) icon) {
    final shape = MoonShape(side), detail = it.detail;
    final glyph = switch (it.arrow) { MoonArrow.up => Glyph.up, MoonArrow.down => Glyph.down, MoonArrow.spin => Glyph.spin, MoonArrow.none => null };
    if (side == null) {
      const x = 380.0;
      final y = glyph == null && detail == null ? 112.0 : 66.0;
      final title = Label(it.label, Face.title(104, spacing: 2), maxWidth: 560);
      text(title, title.centredOn(Offset(x, y)));
      if (detail != null) {
        final l = Label(detail, Face.body(40, weight: 720, height: 1.1), maxWidth: 520, maxHeight: 90, maxLines: 2, align: TextAlign.center);
        text(l, Offset(x - l.width / 2, glyph == null ? 126 : 118));
      }
      if (glyph != null) icon(glyph, Rect.fromCenter(center: Offset(x, detail == null ? 172 : 209), width: 90, height: 90));
      return;
    }
    final left = side == 0, lone = glyph == null;
    final titleY = lone ? (detail == null ? 104.0 : 72.0) : 49.0;
    final (a, b) = shape.span(titleY + 30, 30);
    final title = Label(it.label, Face.title(math.min(it.letter ?? 76, lone ? 76 : 70)), maxWidth: b - a);
    // Short words sit in the middle of the room; long ones reach the cut.
    text(title, title.centredOn(Offset(left ? b - math.max(title.width, (b - a) * .86) / 2 : a + math.max(title.width, (b - a) * .86) / 2, titleY)));
    final axis = left ? b - (b - a) * .43 : a + (b - a) * .43;
    if (detail != null) {
      // The first line has more of the half-moon to itself than the last one.
      final y = titleY + 39;
      final (p1, q1) = shape.span(y + 33, 22);
      final (p2, q2) = shape.span(y + 74, 26);
      final l = Label(detail, Face.body(38, weight: 720, height: 1.08), maxWidth: q1 - p1, lastWidth: q2 - p2, maxHeight: 86, maxLines: 2, align: TextAlign.center);
      // Both hang from one axis, as near to the one of the title as they fit.
      final w = [for (final v in l.lines) v / 2], two = w.length > 1;
      final from = math.max(p1 + w.first, two ? p2 + w.last : 0.0), to = math.min(q1 - w.first, two ? q2 - w.last : double.infinity);
      text(l, Offset((left ? math.max(from, math.min(axis, to)) : math.min(to, math.max(axis, from))) - l.width / 2, y));
    }
    if (glyph != null) {
      final (p, q) = shape.span(232, 24);
      final mid = left ? math.max(q - 46, (p + q) / 2) : math.min(p + 46, (p + q) / 2);
      icon(glyph, Rect.fromCenter(center: Offset(mid, 209), width: 76, height: 76));
    }
  }
}
