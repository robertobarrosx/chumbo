import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../hold.dart' show paintSweep;
import '../worked.dart';
import 'moon_pads.dart' show paintRub;

/// Where a seat stands right now. Shown by lamp, polish and words together.
enum SeatMood { waiting, active, cuffed, out, winner }

/// The name plate in front of each person: 880 x 135. Polished brass with dark
/// letters while they have something to do; smoked bronze with pale ones, just
/// as easy to read, while they wait.
class SeatPlate extends StatelessWidget {
  static const size = Size(880, 135);

  final String name;
  final SeatMood mood;

  /// Turn state, two or three words: "Sua vez", "Vez de Cinza".
  final String state;

  /// Optional prompt, up to 40 characters: what this person can do now.
  final String? prompt;

  /// Takes the place of the lamp: the pencil, while names can still change.
  final Glyph? sign;

  /// Where the divider stands, and what is left for text between the air on
  /// its right and the screw.
  static const _divider = 430.0, _text = 452.0, _room = 374.0;
  const SeatPlate({super.key, required this.name, required this.mood, required this.state, this.prompt, this.sign});

  @override
  Widget build(BuildContext context) {
    final on = mood == SeatMood.active || mood == SeatMood.winner, p = prompt, order = Face.body(40, weight: 760, height: 1.1);
    // An order that fills two lines takes the whole room; a short one leaves
    // the state over it.
    final wide = p != null && Label(p, order, maxWidth: _room).scale < .97;
    return Semantics(
      container: true,
      label: '$name. $state. ${prompt ?? ''}',
      excludeSemantics: true,
      child: SizedBox.fromSize(
        size: size,
        child: RepaintBoundary(
          child: SweepClock(
            enabled: on,
            builder: (context, sweep) => TweenAnimationBuilder<double>(
              tween: Tween(end: on ? 1 : 0),
              duration: Pace.enter,
              curve: Pace.glide,
              builder: (context, t, child) => _Polish(
                t,
                child: CustomPaint(
                  painter: _PlatePainter(t, sweep, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
                  child: child,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 58,
                    top: 30,
                    width: 74,
                    height: 74,
                    child: sign == null ? _Lamp(mood) : _Inlay((color, craft) => GlyphIcon(sign!, size: 74, color: color, craft: craft)),
                  ),
                  Positioned(
                    left: 146,
                    top: 0,
                    bottom: 0,
                    width: 264,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Inlay((color, craft) => WorkedText(name, style: Face.title(66), maxWidth: 262, capBox: true, color: color, craft: craft)),
                    ),
                  ),
                  Positioned(
                    left: _text,
                    top: 14,
                    bottom: 14,
                    width: _room,
                    // Two phrases on top of each other are none.
                    child: Relay(
                      enter: const Duration(milliseconds: 120),
                      exit: const Duration(milliseconds: 90),
                      first: false,
                      builder: (context, shown, _, t) => FadeTransition(opacity: t, child: shown),
                      child: Column(
                        key: ValueKey((state, p)),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!wide) _Inlay((color, craft) => WorkedText(state, style: Face.title(p == null ? 58 : 46), maxWidth: _room - 8, capBox: true, color: color, craft: craft)),
                          if (p != null && !wide) const SizedBox(height: 12),
                          if (p != null) _Inlay((color, craft) => WorkedText(p, style: order, maxWidth: _room, maxHeight: 96, maxLines: wide ? 2 : 1, align: TextAlign.center, color: color, craft: craft)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of the plate is polished: 0 waiting, 1 their turn.
class _Polish extends InheritedWidget {
  final double t;
  const _Polish(this.t, {required super.child});

  @override
  bool updateShouldNotify(_Polish old) => old.t != t;
}

/// Something set into the plate: dark in the polished one, pale in the other,
/// and for a moment both, as one turns into the other.
class _Inlay extends StatelessWidget {
  final Widget Function(Color color, Craft craft) make;
  const _Inlay(this.make);

  static const dark = Color(0xFF241205), pale = Color(0xFFF7E3B4);

  @override
  Widget build(BuildContext context) {
    final t = context.dependOnInheritedWidgetOfExactType<_Polish>()!.t;
    if (t >= 1) return make(dark, Craft.engraved);
    if (t <= 0) return make(pale, Craft.night);
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 1 - t, child: make(pale, Craft.night)),
        Opacity(opacity: t, child: make(dark, Craft.engraved)),
      ],
    );
  }
}

class _PlatePainter extends CustomPainter {
  final double t, ratio;
  final ValueNotifier<double> sweep;
  final Color light;
  _PlatePainter(this.t, this.sweep, this.ratio, this.light) : super(repaint: sweep);

  @override
  void paint(Canvas canvas, Size size) {
    final box = const EdgeInsets.fromLTRB(26, 12, 26, 34).inflateRect(Offset.zero & size), shape = PlateShape(Offset.zero & size, corner: 26);
    ui.Image plate(Metal m, double shine) => Bakery.get(('seat', m), box, ratio, (c) {
      paintShadow(c, shape.at(), lift: 9);
      paintMetal(c, shape, metal: m, depth: 5, seed: 12, shine: shine);
      for (final (x, turn) in [(32.0, .7), (size.width - 32, 2.0)]) {
        paintScrew(c, Offset(x, size.height / 2), 12, turn: turn, metal: m);
      }
      // Divider: a spindle with a lozenge.
      const x = SeatPlate._divider;
      final shiny = m == Metal.brass;
      if (shiny) {
        // Under the name, and under what there is to do.
        paintRub(c, shape.at(12), Rect.fromCenter(center: Offset(x - 200, size.height / 2), width: 460, height: 170), m);
        paintRub(c, shape.at(12), Rect.fromCenter(center: Offset(x + 215, size.height / 2), width: 500, height: 170), m);
      }
      work(c, const Rect.fromLTWH(x - 8, 26, 16, 84), (c, p) {
        c.drawPath(
          Path()
            ..addPolygon(const [Offset(x, 24), Offset(x + 2.6, 58), Offset(x - 2.6, 58)], true)
            ..addPolygon(const [Offset(x, 111), Offset(x + 2.6, 77), Offset(x - 2.6, 77)], true)
            ..addPolygon(const [Offset(x, 57), Offset(x + 7, 67.5), Offset(x, 78), Offset(x - 7, 67.5)], true),
          p,
        );
      }, shiny ? Craft.engraved : Craft.night, color: shiny ? _Inlay.dark : _Inlay.pale, size: 30);
    });
    if (t < 1) Bakery.draw(canvas, plate(Metal.smoked, .6), box, light: light);
    if (t > 0) Bakery.draw(canvas, plate(Metal.brass, 1.15), box, light: light, opacity: t);
    if (sweep.value >= 0) paintSweep(canvas, shape.at(8), Offset.zero & size, sweep.value, light);
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.t != t || old.ratio != ratio || old.light != light;
}

/// Small sign at the left of the plate: a live flame on your turn, a cold wick
/// otherwise, chain or skull when that is the news.
class _Lamp extends StatelessWidget {
  final SeatMood mood;
  const _Lamp(this.mood);

  @override
  Widget build(BuildContext context) => switch (mood) {
    SeatMood.active || SeatMood.winner => Breath(
      period: const Duration(milliseconds: 1900),
      builder: (context, v, _) => CustomPaint(painter: FlamePainter(v), size: Size.infinite),
    ),
    SeatMood.waiting => _Inlay((color, craft) => GlyphIcon(Glyph.candleOut, size: 74, color: color, craft: craft)),
    SeatMood.cuffed => _Inlay((color, craft) => GlyphIcon(Glyph.chain, size: 74, color: color, craft: craft)),
    SeatMood.out => _Inlay((color, craft) => GlyphIcon(Glyph.skull, size: 74, color: color, craft: craft)),
  };
}

/// A candle stub with a live flame; [v] sways it.
class FlamePainter extends CustomPainter {
  final double v;
  FlamePainter(this.v);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, cx = w / 2, sway = math.sin(v * 7.3) * w * .02;
    canvas.drawCircle(
      Offset(cx, h * .42),
      w * .72,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(Offset(cx, h * .4), w * .72, [Tone.ember.withValues(alpha: .42 + .14 * v), Tone.ember.withValues(alpha: 0)]),
    );
    final stub = RRect.fromLTRBAndCorners(cx - w * .17, h * .66, cx + w * .17, h * 1.02, topLeft: const Radius.circular(5), topRight: const Radius.circular(5));
    canvas.drawRRect(
      stub,
      Paint()..shader = ui.Gradient.linear(Offset(0, h * .66), Offset(0, h), const [Color(0xFFFFE2A6), Color(0xFFB9743A)]),
    );
    canvas.drawLine(Offset(cx, h * .68), Offset(cx + sway * .4, h * .57), Paint()..strokeWidth = 3..color = const Color(0xFF241205));
    for (final (k, color) in [(1.0, Tone.ember), (.76, Tone.flame), (.46, const Color(0xFFFFF7DC))]) {
      final fh = h * (.6 + .05 * v) * k, fw = w * .2 * k, base = h * .63;
      canvas.drawPath(
        Path()
          ..moveTo(cx + sway * 1.6 * k, base - fh)
          ..cubicTo(cx + fw * .3, base - fh * .7, cx + fw * 1.2, base - fh * .45, cx + fw, base - fh * .2)
          ..cubicTo(cx + fw * .8, base + fh * .08, cx - fw * .8, base + fh * .08, cx - fw, base - fh * .2)
          ..cubicTo(cx - fw * 1.2, base - fh * .45, cx - fw * .3, base - fh * .62, cx + sway * 1.6 * k, base - fh)
          ..close(),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(FlamePainter old) => old.v != v;
}
