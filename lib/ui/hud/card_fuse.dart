import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// What a [CardFuse] shows at one instant: the cord [left] to burn, 1 to 0, how
/// much of it is in sight, and how close the end is.
typedef FuseSight = ({double left, double on, double alarm, double time});

/// The fuse of the ring, sewn round something that lies over it: two sparks
/// leave the middle of the top edge and meet at the middle of the bottom one,
/// in step with those of the ring, which end in that same place. Whoever reads
/// never loses sight of the time they have left.
///
/// It lies on the edge of its box and reaches [reach] beyond it. It ignores
/// touches.
class CardFuse extends StatelessWidget {
  static const reach = 58.0;
  final Listenable clock;
  final FuseSight Function() sight;
  const CardFuse({super.key, required this.clock, required this.sight});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(child: CustomPaint(painter: _CordPainter(clock, sight), size: Size.infinite)),
  );
}

class _CordPainter extends CustomPainter {
  final FuseSight Function() sight;
  _CordPainter(Listenable clock, this.sight) : super(repaint: clock);

  /// How far outside the box the cord runs, how thick it is, and the length of
  /// one turn of its braid.
  static const _out = 5.0, _thick = 13.0, _turn = 8.0, _corner = 26.0;

  Size? _for;

  /// Places along the right half, from the bottom to the top, and the way the
  /// cord goes there. The left half is its mirror image.
  late List<(Offset, Offset)> _knots;

  /// Two strokes of braid for every knot, both halves together.
  late Float32List _braid, _ash;

  void _lay(Size size) {
    if (_for == size) return;
    _for = size;
    final r = (Offset.zero & size).inflate(_out), mid = size.width / 2;
    final half = Path()
      ..moveTo(mid, r.bottom)
      ..lineTo(r.right - _corner, r.bottom)
      ..arcToPoint(Offset(r.right, r.bottom - _corner), radius: const Radius.circular(_corner), clockwise: false)
      ..lineTo(r.right, r.top + _corner)
      ..arcToPoint(Offset(r.right - _corner, r.top), radius: const Radius.circular(_corner), clockwise: false)
      ..lineTo(mid, r.top);
    final m = half.computeMetrics().single, n = (m.length / _turn).floor();
    _knots = [
      for (var i = 0; i <= n; i++)
        if (m.getTangentForOffset(m.length * i / n) case final t?) (t.position, t.vector),
    ];
    _braid = Float32List(_knots.length * 8);
    _ash = Float32List(_knots.length * 4);
    for (final (i, (at, way)) in _knots.indexed) {
      final side = Offset(-way.dy, way.dx), a = at + side * (_thick * .40) - way * 3.4, b = at - side * (_thick * .40) + way * 3.4;
      _braid.setAll(i * 8, [a.dx, a.dy, b.dx, b.dy, size.width - a.dx, a.dy, size.width - b.dx, b.dy]);
      final off = at + side * (math.sin(i * 2.4) * 2.6);
      _ash.setAll(i * 4, [off.dx, off.dy, size.width - off.dx, off.dy]);
    }
  }

  Offset _at(double t) {
    final x = t.clamp(0.0, 1.0) * (_knots.length - 1), i = math.min(x.floor(), _knots.length - 2);
    return Offset.lerp(_knots[i].$1, _knots[i + 1].$1, x - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (:left, :on, :alarm, :time) = sight();
    if (on < .01 || size.isEmpty) return;
    _lay(size);
    final mirror = size.width, live = (left * (_knots.length - 1)).clamp(0.0, _knots.length - 1.0), whole = live.ceil();
    final red = alarm * (.6 + .4 * math.sin(time * 11));

    // What has burnt: a thread of ash that is still warm behind the spark.
    if (whole < _knots.length - 1) {
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(_ash, whole * 4),
        Paint()
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(38, 32, 28, .62 * on),
      );
      final warm = math.min(9, _knots.length - 1 - whole);
      for (var i = 0; i < warm; i++) {
        final p = _ash.sublist((whole + i) * 4, (whole + i + 1) * 4), heat = math.pow(1 - i / 9, 1.6) * on;
        canvas.drawRawPoints(
          ui.PointMode.points,
          p,
          Paint()
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round
            ..blendMode = BlendMode.plus
            ..color = Color.fromRGBO(255, 84, 18, .85 * heat),
        );
      }
    }

    // What is left: one path for both halves, through the bottom.
    if (left > .002) {
      final tip = _at(left), cord = Path()..moveTo(mirror - tip.dx, tip.dy);
      for (var i = math.min(whole - 1, _knots.length - 1); i >= 0; i--) {
        cord.lineTo(mirror - _knots[i].$1.dx, _knots[i].$1.dy);
      }
      for (var i = 1; i < whole; i++) {
        cord.lineTo(_knots[i].$1.dx, _knots[i].$1.dy);
      }
      cord.lineTo(tip.dx, tip.dy);
      Paint line(double width, Color color) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = color;
      canvas
        ..save()
        ..translate(0, 5)
        ..drawPath(cord, line(_thick + 5, Color.fromRGBO(0, 0, 0, .34 * on)))
        ..restore();
      Color mix(Color a, Color b) => Color.lerp(a, b, red)!.withValues(alpha: on);
      canvas
        ..drawPath(cord, line(_thick, mix(const Color(0xFF3B2412), const Color(0xFF5A0F08))))
        ..drawPath(cord, line(_thick - 4, mix(const Color(0xFF9A6A38), const Color(0xFFD23416))))
        ..drawRawPoints(
          ui.PointMode.lines,
          Float32List.sublistView(_braid, 0, math.min(whole, _knots.length) * 8),
          line(2.6, mix(const Color(0xFF4A2D16), const Color(0xFF6E1408)))..strokeCap = StrokeCap.round,
        );
      for (final at in [tip, Offset(mirror - tip.dx, tip.dy)]) {
        _spark(canvas, at, on, alarm, time);
      }
    }
  }

  /// The spark that eats the cord: a white heart, its glow on the paper, and
  /// what it spits.
  void _spark(Canvas canvas, Offset at, double on, double alarm, double time) {
    final beat = (time * 24).floor(), r = math.Random(beat * 31 + at.dx.round() ~/ 600), spit = .8 + r.nextDouble() * .4;
    final hot = Color.lerp(const Color(0xFFFFC26A), const Color(0xFFFF7A3A), alarm)!;
    void glow(double radius, double heart, Color color) => canvas.drawCircle(
      at,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(at, radius, [color.withValues(alpha: heart * on), color.withValues(alpha: heart * on * .22), color.withValues(alpha: 0)], const [0, .38, 1]),
    );
    glow(CardFuse.reach * spit, .62, hot);
    glow(17 * spit, 1, const Color(0xFFFFF0CC));
    final streak = Paint()
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus;
    for (var i = 0; i < 7; i++) {
      final a = r.nextDouble() * 2 * math.pi, from = 6 + r.nextDouble() * 14, long = 6 + r.nextDouble() * 20, way = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(at + way * from, at + way * (from + long), streak..color = hot.withValues(alpha: (.5 + r.nextDouble() * .5) * on));
    }
  }

  @override
  bool shouldRepaint(_CordPainter old) => false;
}
