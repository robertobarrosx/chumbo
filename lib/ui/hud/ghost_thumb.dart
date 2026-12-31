import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../letters/pen.dart';
import '../theme.dart';

/// A hand the way an engraver would cut it, in bone on black: it comes from the
/// edge of its person, presses the mark with the thumb, waits for the ring to
/// start filling, and lets go. One on each side, by the same clock: whoever has
/// never played sees that it takes two, at once, without reading a word.
///
/// The box is the one of the mark it presses.
class GhostThumb extends StatelessWidget {
  /// One round of it, when it touches, and when it lets go, in seconds.
  static const round = 3.6, lands = .92, lifts = 2.2;

  /// Seconds since the first round began. Nothing is there before that.
  final ValueListenable<double> clock;
  final double radius;
  final bool leftHanded;

  /// From the middle of the mark to the plate with the name, which the wrist goes
  /// under: nothing is drawn over a word that is there to be read.
  final double reach;

  /// How far it takes along what it has landed on, down to its person, before it lets go.
  final double pull;
  const GhostThumb({super.key, required this.clock, this.radius = 130, this.leftHanded = false, this.reach = double.infinity, this.pull = 0});

  /// How much of the ring it fills, 0..1, [t] seconds after it first came.
  static double fill(double t) {
    if (t < 0) return 0;
    final k = t % round;
    return k < lands ? 0 : (k < lifts ? .42 * Curves.easeOut.transform((k - lands) / (lifts - lands)) : .42 * math.max(0, 1 - (k - lifts) / .35));
  }

  /// Whether the thumb is on the mark.
  static bool presses(double t) => t >= 0 && t % round >= lands && t % round < lifts;

  /// Cuts the hand before it is wanted.
  static ui.Image prepare(double ratio) => Bakery.get('ghost-hand', _Engraving.box, ratio, _Engraving.paint);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: SizedBox.square(
        dimension: radius * 2,
        child: RepaintBoundary(child: CustomPaint(painter: _GhostPainter(clock, radius / 130, leftHanded, reach, pull, CoreSpace.ratioOf(context)))),
      ),
    ),
  );
}

/// One finger, from its tip to where it is lost in the hand: the middle of it
/// and half its width, every so often.
class _Finger {
  final List<(double x, double y, double r)> along;
  const _Finger(this.along);

  /// Rings round it, [pitch] apart, from the very tip: the middle of each, the
  /// way it runs, half its width, and how far it has turned over the tip, 0..1.
  List<({Offset at, Offset way, double r, double tip})> rings(double pitch) {
    final fine = <(Offset, double)>[];
    (double, double, double) p(int i) => along[i.clamp(0, along.length - 1)];
    double curve(double a, double b, double c, double d, double t) => .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
    for (var i = 0; i < along.length - 1; i++) {
      final (a, b, c, d) = (p(i - 1), p(i), p(i + 1), p(i + 2));
      for (var k = 0; k < 24; k++) {
        final t = k / 24;
        fine.add((Offset(curve(a.$1, b.$1, c.$1, d.$1, t), curve(a.$2, b.$2, c.$2, d.$2, t)), curve(a.$3, b.$3, c.$3, d.$3, t)));
      }
    }
    final out = <({Offset at, Offset way, double r, double tip})>[], head = fine[1].$1 - fine[0].$1, way = head / head.distance, r0 = fine[0].$2;
    // Round the tip, as over a dome.
    final steps = (r0 * 1.5 / pitch).round();
    for (var i = 0; i < steps; i++) {
      final a = math.pi / 2 * (1 - (i + .5) / steps);
      out.add((at: fine[0].$1 - way * r0 * 1.08 * math.sin(a), way: way, r: r0 * math.cos(a), tip: math.sin(a)));
    }
    var gone = 0.0;
    for (var i = 1; i < fine.length; i++) {
      final step = fine[i].$1 - fine[i - 1].$1;
      gone += step.distance;
      if (gone < pitch) continue;
      gone = 0;
      out.add((at: fine[i].$1, way: step / step.distance, r: fine[i].$2, tip: 0));
    }
    return out;
  }
}

/// Bake-time: the hand, with the pad of the thumb at the origin and the arm
/// towards the bottom.
abstract final class _Engraving {
  static const box = Rect.fromLTRB(-150, -120, 330, 430);
  static const bone = Color(0xFFF2E2BC), night = Color(0xFF140906);

  static const _thumb = _Finger([(-1, -12, 46), (0, 26, 56), (2, 70, 54), (5, 104, 50), (11, 148, 54), (24, 202, 63), (48, 266, 78), (84, 360, 96)]);

  /// The others are folded under: what shows of each goes as far as its knuckle.
  static const _fingers = [
    _Finger([(272, 198, 32), (281, 246, 38), (284, 304, 43), (274, 400, 52)]),
    _Finger([(212, 150, 38), (222, 202, 44), (226, 272, 49), (214, 400, 60)]),
    _Finger([(132, 128, 41), (146, 182, 47), (156, 248, 53), (160, 400, 68)]),
  ];

  /// Where the light of the engraving comes from: over the left shoulder.
  static const _light = (-.52, -.40, .755);

  static void paint(Canvas c) {
    final rnd = math.Random(8);
    c.saveLayer(box, Paint());
    for (final f in _fingers) {
      _cut(c, f, rnd);
      final (x, y, r) = f.along.first;
      _wrinkles(c, Offset(x + 1, y + 2), r * .6, 3, -.12);
    }
    _cut(c, _thumb, rnd);
    _wrinkles(c, const Offset(3, 104), 32, 5, 0);
    _nail(c);
    // It comes out of the dark, and is lost in it again.
    c.drawRect(box, Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = ui.Gradient.radial(const Offset(30, 40), 330, const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)], const [0, .46, 1]));
    c.restore();
  }

  static void _cut(Canvas c, _Finger f, math.Random rnd) {
    const pitch = 7.4;
    final rings = f.rings(pitch), edge = f.rings(3);
    // The right of whoever it belongs to is the side of the shade.
    Offset side(({Offset at, Offset way, double r, double tip}) s, double u) => s.at + Offset(s.way.dy, -s.way.dx) * s.r * u;
    final left = [for (final s in edge) side(s, -1)], right = [for (final s in edge) side(s, 1)];
    // Its own dark first: what is behind it does not show.
    c.drawPath(Path()..addPolygon([...left.reversed, ...right], true), Paint()..color = night);
    for (final s in rings) {
      final up = <Offset>[], down = <Offset>[], cut = Path();
      final from = -.985 + rnd.nextDouble() * .03, to = .985 - rnd.nextDouble() * .05, n = math.max(6, (s.r / 3).round()), flat = math.sqrt(1 - s.tip * s.tip);
      void close() {
        if (up.length > 1) cut.addPolygon([...up, ...down.reversed], true);
        up.clear();
        down.clear();
      }

      for (var i = 0; i <= n; i++) {
        final u = from + (to - from) * i / n, z = math.sqrt(1 - u * u) * flat;
        final nx = s.way.dy * u * flat - s.way.dx * s.tip, ny = -s.way.dx * u * flat - s.way.dy * s.tip;
        final lit = math.max(0.0, nx * _light.$1 + ny * _light.$2 + z * _light.$3), w = pitch * (.86 * math.pow(lit, 1.5) - .04);
        if (w < .9) {
          close();
          continue;
        }
        // Each cut bows towards the tip: that is what makes it round.
        final at = side(s, u) - s.way * (s.r * .34 * z);
        up.add(at - s.way * (w / 2));
        down.add(at + s.way * (w / 2));
      }
      close();
      c.drawPath(cut, Paint()..color = bone);
    }
    c.drawPath(penLine(left, 4.6), Paint()..color = bone);
    c.drawPath(penLine(right, 3), Paint()..color = bone.withValues(alpha: .8));
  }

  static void _nail(Canvas c) {
    final plate = Path()
      ..moveTo(-34, -28)
      ..cubicTo(-31, -56, 29, -57, 33, -29)
      ..cubicTo(37, -7, 36, 11, 32, 20)
      ..cubicTo(23, 35, -25, 35, -33, 20)
      ..cubicTo(-37, 11, -37, -7, -34, -28)
      ..close();
    c.drawPath(plate, Paint()..style = PaintingStyle.stroke..strokeWidth = 9..color = night);
    c.drawPath(plate, Paint()..color = bone);
    c.save();
    c.clipPath(plate);
    // The shade of a hard thing: fine lines along it, closer and closer.
    for (var i = 0; i < 12; i++) {
      final x = -4.0 + i * 3.5, w = .5 + i * .27;
      c.drawPath(penLine([for (var k = 0; k <= 12; k++) Offset(x + math.sin(k * .26) * (1.5 + i * .2), -50 + k * 7.2)], w * 1.5), Paint()..color = night);
    }
    c.restore();
    c.drawPath(penLine([for (var k = 0; k <= 16; k++) Offset(-38 + 76 * k / 16, 22 + 18 * math.sin(math.pi * k / 16))], 3.4), Paint()..color = bone);
  }

  /// The loose skin over a joint: [n] short folds, one under the other, in a dark
  /// of their own.
  static void _wrinkles(Canvas c, Offset at, double half, int n, double turn) {
    const gap = 6.2;
    List<Offset> fold(double y, double half, double bow) => [for (var k = 0; k <= 16; k++) Offset(-half + 2 * half * k / 16, y + bow * math.sin(math.pi * k / 16) + .9 * math.sin(k * .9 + y))];
    final high = gap * n / 2 + 1;
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn)
      ..drawPath(Path()..addPolygon([...fold(-high * .5, half * 1.12, -high * .8), ...fold(high * .5, half * 1.12, high * .8).reversed], true), Paint()..color = night);
    for (var i = 0; i < n; i++) {
      final k = i - (n - 1) / 2;
      c.drawPath(penLine(fold(k * gap * .8, half * (1 - .13 * k.abs()) - (i.isOdd ? 3 : 0), k * gap * .34 - 1.4), 3.5 - .4 * k.abs()), Paint()..color = bone);
    }
    c.restore();
  }
}

class _GhostPainter extends CustomPainter {
  final ValueListenable<double> clock;
  final double scale, reach, pull, ratio;
  final bool lefty;
  _GhostPainter(this.clock, this.scale, this.lefty, this.reach, this.pull, this.ratio) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    if (t < 0) return;
    final k = t % GhostThumb.round;
    // Comes in, falls, stays, and goes the way it came.
    final seen = (k / .45).clamp(0.0, 1.0) * (1 - ((k - GhostThumb.lifts - .1) / .5).clamp(0.0, 1.0));
    if (seen <= 0) return;
    final high = k < GhostThumb.lands ? 1 - Curves.easeInOutCubic.transform((k / GhostThumb.lands).clamp(0, 1)) : Curves.easeOut.transform(((k - GhostThumb.lifts) / .7).clamp(0, 1));
    // The moment it touches, for whoever is looking elsewhere.
    final rings = (k - GhostThumb.lands) / .55;
    if (rings > 0 && rings < 1) {
      canvas.drawCircle(size.center(Offset.zero), size.width / 2 * (1 + .36 * Curves.easeOut.transform(rings)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * (1 - rings) + 1
        ..blendMode = BlendMode.plus
        ..color = Tone.flame.withValues(alpha: .6 * (1 - rings)));
    }
    final hand = GhostThumb.prepare(ratio), taken = pull * Curves.easeInOutCubic.transform(((k - GhostThumb.lands - .15) / (GhostThumb.lifts - GhostThumb.lands - .2)).clamp(0, 1));
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..clipRect(Rect.fromLTRB(-1000, -1000, 1000, math.min(reach, 1000)))
      ..translate(0, taken)
      ..scale(lefty ? -scale : scale, scale)
      ..rotate(-.42)
      ..translate(26 * high, 118 * high)
      ..scale(1 + .1 * high);
    Bakery.draw(canvas, hand, _Engraving.box, opacity: seen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GhostPainter old) => old.scale != scale || old.lefty != lefty || old.reach != reach || old.pull != pull || old.ratio != ratio;
}
