import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../lettering.dart';
import '../motion.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';

enum ThumbState {
  /// Breathing: "put your thumb here".
  idle,

  /// A thumb is on it.
  held,

  /// Something is wrong: broken, beating ring.
  warning,

  /// Dark brass, nothing to do.
  off,
}

/// Fingerprint set in a brass collar; purely visual (you read the pointers).
/// The label runs along the collar, where a thumb does not hide it, and burns by
/// itself: this is the one thing to be read when the lamp is down.
class ThumbMark extends StatelessWidget {
  final double radius;
  final ThumbState state;

  /// Arc around the rim, 0..1.
  final double progress;
  final String? label;
  const ThumbMark({super.key, this.radius = 130, this.state = ThumbState.idle, this.progress = 0, this.label});

  /// Paints beforehand all of it that is painted only once, for a mark that will come
  /// up in the middle of something that moves.
  static void prepare(double ratio, {double radius = 130, String? label}) =>
      _MarkPainter(radius, ThumbState.idle, 0, label, 0, 0, ratio, const Color(0xFFFFFFFF)).prepare();

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SizedBox.square(
      dimension: radius * 2,
      child: RepaintBoundary(
        child: Springy(
          target: state == ThumbState.held ? 1 : 0,
          builder: (context, held, _) => Breath(
            enabled: state == ThumbState.idle || state == ThumbState.warning,
            period: Duration(milliseconds: state == ThumbState.warning ? 700 : 2400),
            builder: (context, v, _) => CustomPaint(painter: _MarkPainter(radius, state, progress, label, held, v, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
          ),
        ),
      ),
    ),
  );
}

/// Loops of a thumb print inside a circle of radius [r] at the origin.
Path fingerprint(double r, {int seed = 4}) {
  final rnd = math.Random(seed), out = Path(), step = r * .118;
  final oval = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: r * 1.62, height: r * 1.98));
  final c = Offset(r * .03, -r * .06);
  final lines = <Path>[];
  // The core: a hook and two closed loops.
  lines.add(Path()
    ..moveTo(c.dx - step * .5, c.dy + step * 2.2)
    ..quadraticBezierTo(c.dx - step * .62, c.dy, c.dx + step * .1, c.dy - step * .2)
    ..quadraticBezierTo(c.dx + step * .6, c.dy + step * .2, c.dx + step * .42, c.dy + step * 1.5));
  for (var i = 1; i < 9; i++) {
    final w = step * (i + .32), h = step * (i + .5), legs = r * 1.1, flare = 1 + .05 * i;
    lines.add(Path()
      ..moveTo(c.dx - w * flare, c.dy + legs)
      ..cubicTo(c.dx - w * 1.12, c.dy + h * .9, c.dx - w * 1.1, c.dy - h * .1, c.dx - w * .72, c.dy - h * .72)
      ..quadraticBezierTo(c.dx - w * .4, c.dy - h * 1.12, c.dx, c.dy - h * 1.12)
      ..quadraticBezierTo(c.dx + w * .4, c.dy - h * 1.12, c.dx + w * .72, c.dy - h * .72)
      ..cubicTo(c.dx + w * 1.1, c.dy - h * .1, c.dx + w * 1.12, c.dy + h * .9, c.dx + w * flare, c.dy + legs));
  }
  for (final l in lines) {
    for (final m in l.computeMetrics()) {
      for (var d = rnd.nextDouble() * r * .2; d < m.length;) {
        final run = r * (.35 + rnd.nextDouble() * 1.3);
        out.addPath(m.extractPath(d, math.min(m.length, d + run)), Offset.zero);
        d += run + r * (.055 + rnd.nextDouble() * .05);
      }
    }
  }
  // Keep only what falls on the pad of the thumb.
  final kept = Path();
  for (final m in out.computeMetrics()) {
    double? start;
    for (var d = 0.0; d <= m.length; d += 2) {
      final inside = oval.contains(m.getTangentForOffset(d)!.position);
      if (inside && start == null) start = d;
      if ((!inside || d + 2 > m.length) && start != null) {
        if (d - start > 5) kept.addPath(m.extractPath(start, d), Offset.zero);
        start = null;
      }
    }
  }
  return kept;
}

class _MarkPainter extends CustomPainter {
  final double radius, progress, held, breath, ratio;
  final ThumbState state;
  final String? label;
  final Color light;
  _MarkPainter(this.radius, this.state, this.progress, this.label, this.held, this.breath, this.ratio, this.light);

  /// Wide enough for the word on it, however small the mark.
  double get band => label == null ? radius * .34 : math.max(radius * .37, 40.5);

  /// The lane let into the collar for the word: its middle, and its letter.
  double get _lane => radius - band * .5 - 1.2;
  double get _letter => math.max(band * .8, 34.8);

  void _print(Canvas c, Paint p) {
    c.save();
    c.translate(radius, radius);
    c.drawPath(
      fingerprint((radius - band) * .86),
      p
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * .036,
    );
    c.restore();
  }

  /// The foot of an L runs under the letter after it. On the ring that is off the enamel,
  /// and what stays on it reads as an I: here it stands on the line like all the others,
  /// and takes this much more room, in heights of a letter.
  static const _foot = .16;

  /// The letters of [text] along the lane, each with its turn from the top of the
  /// collar.
  List<(Label, double)> _set(String text) {
    final whole = Label(text, Face.title(_letter, spacing: 1)), k = math.min(1.0, _lane * 4.7 / whole.width);
    var x = -(whole.width + _letter * _foot * 'L'.allMatches(text).length) * k / 2;
    return [
      for (final g in text.characters)
        () {
          final l = Label(g, Face.title(_letter * k)), wide = l.width + 1.2 + (g == 'L' ? l.cap * _foot : 0);
          x += wide;
          return (l, (x - wide / 2) / _lane);
        }(),
    ];
  }

  void _word(Canvas c, String text, Paint p) {
    for (final (l, turn) in _set(text)) {
      if (l.text == ' ') continue;
      c
        ..save()
        ..translate(radius + math.sin(turn) * _lane, radius - math.cos(turn) * _lane)
        ..rotate(turn);
      if (l.text == 'L') c..translate(l.cap * -.12, l.cap * -.387)..scale(.86, .8)..translate(0, l.cap * .387);
      l.stampAt(l.centredOn(Offset.zero))(c, p);
      c.restore();
    }
  }

  /// Black enamel let into the brass, with the word in it: with the lamp down,
  /// dark letters cut into brass are only more dark brass.
  void _enamel(Canvas c, String text) {
    final all = _set(text), wide = band * .86, far = all.last.$2 + (all.last.$1.width / 2 + 11) / _lane, box = Rect.fromCircle(center: Offset(radius, radius), radius: _lane);
    void lane(double dy, double w, Color color, [double blur = 0]) => c.drawArc(
      box.translate(0, dy),
      -math.pi / 2 - far,
      far * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w
        ..color = color
        ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
    );
    lane(1.7, wide + 1.5, const Color(0xD9FFEDC0));
    lane(0, wide, const Color(0xFF120704));
    lane(1.5, wide * .5, const Color(0xFF241009), 5);
    _word(c, text, Paint()..color = const Color(0xFFE6CB95));
  }

  Rect get _box => const EdgeInsets.fromLTRB(28, 18, 28, 42).inflateRect(Offset.zero & Size.square(radius * 2));

  void prepare() {
    _base();
    _glowing();
    if (label case final t?) _burning(t);
  }

  ui.Image _base() {
    final c = Offset(radius, radius), inner = radius - band;
    return Bakery.get(('thumb', radius, label), _box, ratio, (cv) {
      final ring = PlateShape(Offset.zero & Size.square(radius * 2), corner: radius, cut: Cut.round);
      paintShadow(cv, ring.at(), lift: 11);
      paintMetal(cv, ring, metal: Metal.brass, depth: 6, seed: 61, groove: false);
      // Leather well.
      cv.drawCircle(c.translate(0, 1.8), inner + 1, Paint()..color = const Color(0xE6FFE9B8));
      cv.drawCircle(c, inner, Paint()..shader = ui.Gradient.radial(c.translate(0, inner * .3), inner * 1.2, const [Color(0xFF3A1814), Color(0xFF170806)]));
      cv.save();
      cv.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: inner)));
      cv.drawCircle(c.translate(0, -3), inner + 5, Paint()..style = PaintingStyle.stroke..strokeWidth = 15..color = const Color(0xE6050101)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      cv.restore();
      _print(cv, Paint()..color = const Color(0xFF9C7136));
      if (label case final t?) _enamel(cv, t);
    });
  }

  ui.Image _glowing() => maskOf(('thumb', radius), _box, ratio, (cv, p) {
    _print(cv, Paint()..color = p.color.withValues(alpha: .6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    _print(cv, Paint()..color = p.color);
  });

  ui.Image _burning(String word) => maskOf(('thumb-word', radius, word), _box, ratio, (cv, p) {
    _word(cv, word, Paint()..color = p.color.withValues(alpha: .55)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    _word(cv, word, p);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(radius, radius), box = _box, base = _base();
    final live = state != ThumbState.off, warn = state == ThumbState.warning;
    if (live) {
      final a = warn ? .3 + .4 * breath : (.16 + .2 * breath) * (1 - held) + .5 * held;
      final glow = warn ? const Color(0xFFFF3A1E) : Tone.ember;
      canvas.drawCircle(
        c,
        radius * 1.32,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(c, radius * 1.32, [glow.withValues(alpha: a), glow.withValues(alpha: a * .8), glow.withValues(alpha: 0)], const [0, .62, 1]),
      );
    }
    final k = 1 - .03 * held + (state == ThumbState.idle ? .012 * breath : 0);
    canvas.save();
    canvas.translate(c.dx + (warn ? math.sin(breath * 14) * 3 : 0), c.dy);
    canvas.scale(k);
    canvas.translate(-c.dx, -c.dy);
    Bakery.draw(canvas, base, box, light: live ? light : Color.lerp(light, const Color(0xFF57504A), .8)!);
    if (live) {
      Bakery.draw(canvas, _glowing(), box, opacity: (warn ? .5 + .5 * breath : .18 + .42 * breath * (1 - held) + .8 * held).clamp(0, 1), light: warn ? const Color(0xFFFF6A4A) : heatColor(.55 + .4 * held));
      if (label case final t?) {
        // It never dims as far as the print does: it is there to be read.
        Bakery.draw(canvas, _burning(t), box, opacity: (.88 + .12 * (breath + held)).clamp(0, 1), light: warn ? const Color(0xFFFF9A7C) : heatColor(.86 + .1 * held));
      }
    }
    final rim = Rect.fromCircle(center: c, radius: radius - 4);
    void arc(double from, double sweep, Color color) {
      for (final (w, a) in [(15.0, .25), (8.0, .6), (3.2, 1.0)]) {
        canvas.drawArc(
          rim,
          from,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w
            ..color = (w < 4 ? Color.lerp(color, const Color(0xFFFFF6D8), .6)! : color).withValues(alpha: a)
            ..blendMode = BlendMode.plus,
        );
      }
    }

    if (warn) {
      for (var i = 0; i < 6; i++) {
        arc(i * math.pi / 3 - math.pi / 2 + .16, math.pi / 3 - .32, const Color(0xFFFF4A2A));
      }
    } else if (live && progress > 0) {
      arc(-math.pi / 2, math.pi * 2 * progress.clamp(0, 1), heatColor(progress.clamp(0, 1)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.state != state || old.progress != progress || old.label != label || old.held != held || old.breath != breath || old.light != light || old.radius != radius || old.ratio != ratio;
}
