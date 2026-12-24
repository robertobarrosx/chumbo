import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The fire of the house, from the edge of a flame to its heart.
abstract final class ColdFire {
  static const edge = Color(0xFF1E4BD6), body = Color(0xFF4F8DFF), heart = Color(0xFFDCEBFF);
}

/// Three lamps under the window, for the question of the house: one catches cold
/// fire at each beat, and the last is when to choose. 330 x 86, top-left corner
/// at seat-local (335, 1424).
///
/// Whoever cannot hear the music in a loud room counts here. It is the same for
/// both people and says nothing of what anybody does.
class BeatMarks extends StatefulWidget {
  static const origin = Offset(335, 1424), size = Size(330, 86);

  /// Beats so far, 0 to 3.
  final int beat;
  const BeatMarks({super.key, required this.beat});

  @override
  State<BeatMarks> createState() => _BeatMarksState();

  static const _at = [Offset(62, 43), Offset(156, 43), Offset(263, 43)], _r = [22.0, 22.0, 31.0];
  static final _box = const EdgeInsets.fromLTRB(20, 14, 20, 34).inflateRect(Offset.zero & size), _glow = Rect.fromCircle(center: Offset.zero, radius: 86);

  static void _bar(Canvas c) {
    final shape = PlateShape(Offset.zero & size, corner: 18, cut: Cut.chamfer);
    paintShadow(c, shape.at(), lift: 9);
    paintMetal(c, shape, metal: Metal.oldBrass, depth: 5, seed: 58, groove: false);
    for (final (i, at) in _at.indexed) {
      final r = _r[i];
      // A collar let into the bar, and dark glass at the bottom of it.
      c.drawCircle(at.translate(0, 1.6), r + 5, Paint()..color = const Color(0xCCFFE9B8));
      c.drawCircle(at, r + 5, Paint()..color = const Color(0xFF241204));
      c.drawCircle(at, r, Paint()..shader = ui.Gradient.radial(at.translate(-r * .3, -r * .4), r * 1.5, const [Color(0xFF26324E), Color(0xFF0A0F1C), Color(0xFF04060B)], const [0, .55, 1]));
      c.drawArc(Rect.fromCircle(center: at, radius: r * .74), math.pi * 1.08, math.pi * .42, false, _pen(3, const Color(0x66C9DCFF), 1.2));
    }
  }

  static void _lit(Canvas c) {
    for (final (r, tones) in const [
      (86.0, [Color(0x8C3E78FF), Color(0x331E4BD6), Color(0x001E4BD6)]),
      (30.0, [Color(0xFFFFFFFF), Color(0xE07FB0FF), Color(0x002B62F0)]),
    ]) {
      c.drawCircle(Offset.zero, r, Paint()..shader = ui.Gradient.radial(Offset.zero, r, tones, const [0, .5, 1]));
    }
  }

  static Paint _pen(double w, Color color, [double blur = 0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w
    ..color = color
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
}

class _BeatMarksState extends State<BeatMarks> with SingleTickerProviderStateMixin {
  /// The flash of the last lamp that caught.
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  @override
  void didUpdateWidget(BeatMarks old) {
    super.didUpdateWidget(old);
    if (widget.beat > old.beat) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: BeatMarks.size,
    child: Entrance(
      arrival: Arrival.drop,
      child: RepaintBoundary(child: CustomPaint(painter: _MarksPainter(_c, widget.beat, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)))),
    ),
  );
}

class _MarksPainter extends CustomPainter {
  final Animation<double> flash;
  final int beat;
  final double ratio;
  final Color light;
  _MarksPainter(this.flash, this.beat, this.ratio, this.light) : super(repaint: Listenable.merge([flash, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final bar = Bakery.get('beat-bar', BeatMarks._box, ratio, BeatMarks._bar), fire = Bakery.get('beat-fire', BeatMarks._glow, ratio, BeatMarks._lit);
    Bakery.draw(canvas, bar, BeatMarks._box, light: light);
    final src = Offset.zero & Size(fire.width.toDouble(), fire.height.toDouble());
    for (var i = 0; i < math.min(3, beat); i++) {
      final flare = i == beat - 1 ? math.pow(1 - flash.value, 2).toDouble() : 0.0, k = BeatMarks._r[i] / 22 * (1 + .7 * flare);
      final p = Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus;
      canvas.save();
      canvas.translate(BeatMarks._at[i].dx, BeatMarks._at[i].dy);
      canvas.scale(k);
      canvas.drawImageRect(fire, src, BeatMarks._glow, p);
      if (flare > 0) canvas.drawImageRect(fire, src, BeatMarks._glow, p..color = Color.fromRGBO(0, 0, 0, flare));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) => old.beat != beat || old.ratio != ratio || old.light != light;
}

/// What became of the choice, slammed where the window was: 580 x 128, top-left
/// corner at seat-local (210, 1287). Brass in cold fire for who stepped in, dead
/// iron for who stayed out: the other person reads it upside down, and by its
/// colour. [inFront] null: somebody let go before it was time.
class FrontPlate extends StatelessWidget {
  static const origin = Offset(210, 1287), size = Size(580, 128);
  final bool? inFront;
  final String text;
  const FrontPlate({super.key, required this.inFront, required this.text});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: text,
    child: SizedBox.fromSize(
      size: size,
      child: Entrance(
        arrival: Arrival.drop,
        lean: .05,
        solid: true,
        onLand: () => UiSounds.play(inFront == null ? UiCue.stamp : UiCue.cardLand),
        child: RepaintBoundary(
          child: Baked(bakeKey: ('front', inFront, text), bleed: const EdgeInsets.fromLTRB(60, 50, 60, 80), paint: _paint),
        ),
      ),
    ),
  );

  void _paint(Canvas c, Size s) {
    final shape = PlateShape(Offset.zero & s, corner: 26), on = inFront ?? false;
    final ink = switch (inFront) { true => const Color(0xFF10235C), false => const Color(0xFFD9DCE0), null => const Color(0xFFFDF0D2) };
    paintShadow(c, shape.at(), lift: 20);
    if (on) {
      for (final (blur, a) in const [(30.0, .75), (10.0, .8)]) {
        c.drawPath(shape.at(), Paint()..color = ColdFire.body.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
    }
    final metal = switch (inFront) { true => Metal.brass, false => Metal.iron, null => Metal.enamel };
    paintMetal(c, shape, metal: metal, seed: on ? 61 : 94, depth: 10, bevel: 8, tarnish: on ? .4 : .8, shine: on ? 1.5 : 1.1);
    if (on) c.drawPath(shape.at(3), BeatMarks._pen(4, ColdFire.heart.withValues(alpha: .8)));
    for (final x in [34.0, s.width - 34]) {
      paintScrew(c, Offset(x, s.height / 2), 11, turn: x * .7);
    }
    final l = Label(text, Face.title(112, spacing: 3), maxWidth: s.width - 128);
    l.paint(c, l.centredOn(Offset(s.width / 2, s.height / 2 + 1)), Craft.engraved, color: ink);
  }
}
