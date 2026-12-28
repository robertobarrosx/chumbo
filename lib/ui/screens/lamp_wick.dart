import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';

/// The burner of an old lamp, laid along a board: a brass rail with four notches, and
/// over each of them, cut in the metal, how high the flame stands there. The wheel of
/// the wick runs from one to the next with the flame on top of it, after a finger that
/// taps or drags. 832 x 132.
class LampWick extends StatefulWidget {
  static const size = Size(832, 132), notches = 4;

  /// The notch it is at, from 0, what it is for, and what each one means.
  final int value;
  final String label;
  final String Function(int notch) means;
  final ValueChanged<int> onChanged;
  const LampWick({super.key, required this.value, required this.label, required this.means, required this.onChanged});

  static const _first = 118.0, _step = (832 - 2 * _first) / (notches - 1);
  static double _x(double notch) => _first + _step * notch;

  @override
  State<LampWick> createState() => _LampWickState();
}

class _LampWickState extends State<LampWick> {
  /// Where a finger holds it, between two notches or not.
  double? _held;

  void _set(int to) {
    if (to == widget.value || to < 0 || to >= LampWick.notches) return;
    UiSounds.play(UiCue.tick);
    widget.onChanged(to);
  }

  void _drag(double x) {
    final at = ((x - LampWick._first) / LampWick._step).clamp(0.0, LampWick.notches - 1.0);
    setState(() => _held = at);
    _set(at.round());
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value, last = v == LampWick.notches - 1;
    return Semantics(
      container: true,
      slider: true,
      label: widget.label,
      value: widget.means(v),
      increasedValue: last ? null : widget.means(v + 1),
      decreasedValue: v == 0 ? null : widget.means(v - 1),
      onIncrease: last ? null : () => _set(v + 1),
      onDecrease: v == 0 ? null : () => _set(v - 1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (_) => UiSounds.play(UiCue.press, .6),
        onTapUp: (d) => _set((d.localPosition.dx / LampWick.size.width * LampWick.notches).floor().clamp(0, LampWick.notches - 1)),
        onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx),
        onHorizontalDragEnd: (_) => setState(() => _held = null),
        onHorizontalDragCancel: () => setState(() => _held = null),
        child: Breath(
          period: const Duration(milliseconds: 1900),
          builder: (context, breath, _) => Springy(
            target: _held ?? v.toDouble(),
            builder: (context, at, _) => CustomPaint(size: LampWick.size, painter: _WickPainter(at, breath, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
          ),
        ),
      ),
    );
  }
}

class _WickPainter extends CustomPainter {
  final double at, breath, ratio;
  final Color light;
  _WickPainter(this.at, this.breath, this.ratio, this.light) : super(repaint: Grit.epoch);

  static final _box = const EdgeInsets.fromLTRB(24, 10, 24, 34).inflateRect(Offset.zero & LampWick.size), _wheel = Rect.fromCenter(center: Offset.zero, width: 88, height: 46);

  /// Where the flames stand, and the groove that the wheel runs in.
  static const _foot = 80.0, _groove = 104.0;

  /// How high the flame is at [notch].
  static double _high(double notch) => 31 + 13.0 * notch;

  /// A still flame of [h], from its foot.
  static Path _flame(double h, [double lean = 0]) => Path()
    ..moveTo(0, 0)
    ..cubicTo(-h * .34, -h * .06, -h * .32, -h * .44, lean * h * .5 - h * .05, -h * .7)
    ..cubicTo(lean * h - h * .02, -h * .82, lean * h, -h * .92, lean * h, -h)
    ..cubicTo(lean * h + h * .08, -h * .8, h * .36, -h * .52, h * .3, -h * .24)
    ..cubicTo(h * .27, -h * .08, h * .12, 0, 0, 0)
    ..close();

  static void _rail(Canvas c) {
    final r = Offset.zero & LampWick.size, shape = PlateShape(r, corner: 20);
    paintShadow(c, shape.at(), lift: 9);
    paintMetal(c, shape, metal: Metal.oldBrass, seed: 81, depth: 6, bevel: 5, groove: false, tarnish: .8);
    final a = Offset(LampWick._x(0) - 40, _groove), b = Offset(LampWick._x(LampWick.notches - 1) + 40, _groove);
    Paint pen(double w, Color color) => Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = color;
    c.drawLine(a.translate(0, 1.8), b.translate(0, 1.8), pen(15, const Color(0xCCFFE9B8)));
    c.drawLine(a, b, pen(15, const Color(0xFF1A0D04)));
    for (var i = 0; i < LampWick.notches; i++) {
      final x = LampWick._x(i + 0.0), h = _high(i + 0.0), area = Rect.fromLTRB(x - h * .4, _foot - h, x + h * .4, _foot);
      work(c, area, (c, p) => c.drawPath(firePath(h * 1.06).shift(Offset(x, _foot)), p), Craft.engraved, color: const Color(0xFF38200A), size: 34);
    }
    for (final x in [38.0, LampWick.size.width - 38]) {
      paintScrew(c, Offset(x, 66), 13, turn: x, metal: Metal.oldBrass);
    }
  }

  /// Knurled brass, with the collar of the wick over it.
  static void _knob(Canvas c) {
    final collar = PlateShape(const Rect.fromLTRB(-15, -31, 15, -16), corner: 5, cut: Cut.chamfer), shape = PlateShape(_wheel, corner: 16, cut: Cut.round);
    paintShadow(c, collar.at(), lift: 5);
    paintMetal(c, collar, seed: 83, depth: 3, bevel: 2.4, groove: false, tarnish: .6);
    paintShadow(c, shape.at(), lift: 9);
    paintMetal(c, shape, seed: 82, depth: 6, bevel: 5, groove: false, tarnish: .4, shine: 1.2);
    for (var x = -30.0; x <= 30; x += 10) {
      final cut = Rect.fromCenter(center: Offset(x, 0), width: 4, height: 29);
      c.drawRRect(RRect.fromRectAndRadius(cut.shift(const Offset(1.6, 0)), const Radius.circular(2)), Paint()..color = const Color(0xB3FFF2CC));
      c.drawRRect(RRect.fromRectAndRadius(cut, const Radius.circular(2)), Paint()..color = const Color(0xE63A2008));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    Bakery.draw(canvas, Bakery.get('lamp rail', _box, ratio, _rail), _box, light: light);
    final x = LampWick._x(at), up = (at / (LampWick.notches - 1)).clamp(0.0, 1.0), h = _high(at) * (1.04 + .05 * breath), foot = Offset(x, _foot - 4), mid = foot.translate(0, -h * .45), wide = 70 + 150 * up;
    // Its light on the metal around it.
    canvas.drawCircle(mid, wide, Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(mid, wide, [Color.fromRGBO(255, 150, 50, .5 + .1 * breath), const Color(0x2EFF8A28), const Color(0x00FF8A28)], const [0, .45, 1]));
    canvas
      ..save()
      ..translate(foot.dx, foot.dy);
    for (final (k, tones) in const [
      (1.0, [Color(0xFFFFE08A), Color(0xFFFF9A2E), Color(0xE6E2551A)]),
      (.62, [Color(0xFFFFFDF0), Color(0xFFFFF0B8), Color(0xFFFFC65A)]),
    ]) {
      final body = h * k;
      canvas.drawPath(_flame(body, (breath - .5) * .05), Paint()..shader = ui.Gradient.radial(Offset(0, -body * .28), body * .8, tones, const [0, .5, 1]));
    }
    // The blue at the root of it, where there is most air.
    canvas.drawCircle(Offset.zero, h * .2, Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(Offset.zero, h * .2, const [Color(0x8C3E78FF), Color(0x003E78FF)]));
    canvas.restore();
    final box = const Rect.fromLTRB(-66, -56, 66, 62), knob = Bakery.get('lamp wheel', box, ratio, _knob);
    Bakery.draw(canvas, knob, box.shift(Offset(x, _groove)), light: light);
  }

  @override
  bool shouldRepaint(_WickPainter old) => old.at != at || old.breath != breath || old.ratio != ratio || old.light != light;
}

/// A window let into a board, in a brass frame under old glass: 832 wide.
class BoardWindow extends StatelessWidget {
  final Widget child;
  const BoardWindow({super.key, required this.child});

  static const _rim = 13.0;

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: 'board window',
    bleed: const EdgeInsets.fromLTRB(22, 10, 22, 30),
    paint: (c, s) {
      final shape = PlateShape(Offset.zero & s, corner: 18, cut: Cut.round);
      paintShadow(c, shape.at(), lift: 8);
      paintMetal(c, shape, metal: Metal.oldBrass, seed: 84, depth: 5, bevel: 5, groove: false, tarnish: .7);
    },
    child: Padding(
      padding: const EdgeInsets.all(_rim),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF060302)),
            child,
            // The depth of the frame over it, and the bar in the glass.
            IgnorePointer(
              child: Baked(
                bakeKey: 'board glass',
                paint: (c, s) {
                  final r = Offset.zero & s;
                  c.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(11)), Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 16
                    ..color = const Color(0xF2050201)
                    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
                  c.drawPath(
                    Path()..addPolygon([Offset(s.width * .62, 0), Offset(s.width * .78, 0), Offset(s.width * .66, s.height), Offset(s.width * .5, s.height)], true),
                    Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), const [Color(0x17FFFFFF), Color(0x05FFFFFF)]),
                  );
                  c.drawRect(r, grit(Grit.speck, BlendMode.screen, .05, sx: 1.2));
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
