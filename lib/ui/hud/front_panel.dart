import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../icons.dart' show pathOp;
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The fire of the house, from the edge of a flame to its heart.
abstract final class ColdFire {
  static const edge = Color(0xFF1E4BD6), body = Color(0xFF4F8DFF), heart = Color(0xFFDCEBFF);

  static final _box = Rect.fromCircle(center: Offset.zero, radius: 86);
  static ui.Image _light(double ratio) => Bakery.get('cold-fire', _box, ratio, (c) {
    for (final (r, tones) in const [
      (86.0, [Color(0x8C3E78FF), Color(0x331E4BD6), Color(0x001E4BD6)]),
      (30.0, [Color(0xFFFFFFFF), Color(0xE07FB0FF), Color(0x002B62F0)]),
    ]) {
      c.drawCircle(Offset.zero, r, Paint()..shader = ui.Gradient.radial(Offset.zero, r, tones, const [0, .5, 1]));
    }
  });

  /// A lamp of [r] units burning at [at]: its light adds to what is there.
  static void burn(Canvas c, Offset at, double r, double ratio, {double flare = 0, double power = 1}) {
    if (power <= 0) return;
    final fire = _light(ratio), src = Offset.zero & Size(fire.width.toDouble(), fire.height.toDouble()), k = r / 22 * (1 + .7 * flare);
    final to = Rect.fromCircle(center: at, radius: 86 * k), p = Paint()
      ..filterQuality = FilterQuality.medium
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(0, 0, 0, math.min(1, power));
    c.drawImageRect(fire, src, to, p);
    if (flare > 0) c.drawImageRect(fire, src, to, p..color = Color.fromRGBO(0, 0, 0, math.min(1, flare)));
  }

  /// A lamp that is out: a collar let into the metal, and dark glass at the
  /// bottom of it.
  static void socket(Canvas c, Offset at, double r) {
    c.drawCircle(at.translate(0, 1.6), r + 5, Paint()..color = const Color(0xCCFFE9B8));
    c.drawCircle(at, r + 5, Paint()..color = const Color(0xFF241204));
    c.drawCircle(at, r, Paint()..shader = ui.Gradient.radial(at.translate(-r * .3, -r * .4), r * 1.5, const [Color(0xFF26324E), Color(0xFF0A0F1C), Color(0xFF04060B)], const [0, .55, 1]));
    c.drawArc(Rect.fromCircle(center: at, radius: r * .74), math.pi * 1.08, math.pi * .42, false, _pen(3, const Color(0x66C9DCFF), 1.2));
  }

  static Paint _pen(double w, Color color, [double blur = 0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w
    ..color = color
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
}

/// Three lamps under the window, for the question of the house: one catches cold
/// fire at each beat, and the last is when to choose. Between two beats the fire
/// runs along a groove towards the next lamp, and gets there with the beat.
/// 330 x 86, top-left corner at seat-local (335, 1424).
///
/// Whoever cannot hear the music in a loud room counts here. It is the same for
/// both people and says nothing of what anybody does.
class BeatMarks extends StatefulWidget {
  static const origin = Offset(335, 1424), size = Size(330, 86);

  /// Beats so far, 0 to 3.
  final int beat;

  /// From one beat to the next.
  final Duration pace;
  const BeatMarks({super.key, required this.beat, this.pace = const Duration(seconds: 1)});

  @override
  State<BeatMarks> createState() => _BeatMarksState();

  static const _at = [Offset(62, 43), Offset(156, 43), Offset(263, 43)], _r = [22.0, 22.0, 31.0];
  static final _box = const EdgeInsets.fromLTRB(20, 14, 20, 34).inflateRect(Offset.zero & size);

  /// The groove from lamp [i] to the one after it.
  static (Offset, Offset) _groove(int i) => (_at[i].translate(_r[i] + 7, 0), _at[i + 1].translate(-_r[i + 1] - 7, 0));

  /// The bar at rest, with [beat] lamps lit when it is for a page.
  static void paint(Canvas c, {int beat = 0, double ratio = 1}) {
    final shape = PlateShape(Offset.zero & size, corner: 18, cut: Cut.chamfer);
    paintShadow(c, shape.at(), lift: 9);
    paintMetal(c, shape, metal: Metal.oldBrass, depth: 5, seed: 58, groove: false);
    for (var i = 0; i < 2; i++) {
      final (a, b) = _groove(i);
      c.drawLine(a.translate(0, 1.4), b.translate(0, 1.4), ColdFire._pen(8, const Color(0xCCFFE9B8)));
      c.drawLine(a, b, ColdFire._pen(8, const Color(0xFF1A0D04)));
    }
    for (final (i, at) in _at.indexed) {
      ColdFire.socket(c, at, _r[i]);
    }
    if (beat == 0) return;
    c.save();
    c.clipPath(shape.at());
    _light(c, beat, 0, 0, ratio);
    c.restore();
  }

  /// The fire in the first [beat] lamps, and on its way to the next for [run] of 1.
  static void _light(Canvas c, int beat, double run, double flare, double ratio) {
    final plus = Paint()
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus;
    void trail(Offset a, Offset b) {
      c.drawLine(a, b, plus..strokeWidth = 11..color = const Color(0x4D3E78FF));
      c.drawLine(a, b, plus..strokeWidth = 4..color = const Color(0xE69CC2FF));
    }

    for (var i = 0; i < 2 && i < beat; i++) {
      if (i == beat - 1 && run <= 0) break;
      final (a, b) = _groove(i);
      final head = i < beat - 1 ? b : Offset.lerp(a, b, run)!;
      trail(a, head);
      if (head != b) ColdFire.burn(c, head, 8, ratio);
    }
    for (var i = 0; i < math.min(3, beat); i++) {
      ColdFire.burn(c, _at[i], _r[i], ratio, flare: i == beat - 1 ? flare : 0);
    }
    // The last one rings out: now.
    if (beat < 3 || flare <= 0) return;
    c.drawCircle(_at[2], 34 + 58 * (1 - flare), Paint()
      ..style = PaintingStyle.stroke
      ..blendMode = BlendMode.plus
      ..strokeWidth = 2 + 8 * flare
      ..color = ColdFire.body.withValues(alpha: .8 * flare));
  }
}

class _BeatMarksState extends State<BeatMarks> with SingleTickerProviderStateMixin {
  /// Time since the last lamp caught, until the next one should.
  late final _c = AnimationController(vsync: this, duration: widget.pace);

  @override
  void initState() {
    super.initState();
    if (widget.beat > 0) _c.forward();
  }

  @override
  void didUpdateWidget(BeatMarks old) {
    super.didUpdateWidget(old);
    _c.duration = widget.pace;
    if (widget.beat > old.beat) _c.forward(from: 0);
    if (widget.beat == 0) _c.value = 0;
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
  final AnimationController way;
  final int beat;
  final double ratio;
  final Color light;
  _MarksPainter(this.way, this.beat, this.ratio, this.light) : super(repaint: Listenable.merge([way, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    Bakery.draw(canvas, Bakery.get('beat-bar', BeatMarks._box, ratio, BeatMarks.paint), BeatMarks._box, light: light);
    final ms = way.value * way.duration!.inMilliseconds;
    BeatMarks._light(canvas, beat, way.value, math.pow(1 - math.min(1, ms / 420), 2).toDouble(), ratio);
  }

  @override
  bool shouldRepaint(_MarksPainter old) => old.beat != beat || old.ratio != ratio || old.light != light;
}

/// What became of the choice, slammed where the window was: 580 x 128, top-left
/// corner at seat-local (210, 1287). A word in cold fire between two burning
/// lamps for who stepped in; ashes between two dead ones for who stayed out. The
/// other person reads it upside down, and by its light. [inFront] null: somebody
/// let go before it was time.
class FrontPlate extends StatefulWidget {
  static const origin = Offset(210, 1287), size = Size(580, 128);
  final bool? inFront;
  final String text;
  const FrontPlate({super.key, required this.inFront, required this.text});

  @override
  State<FrontPlate> createState() => _FrontPlateState();

  static final _box = const EdgeInsets.fromLTRB(60, 50, 60, 80).inflateRect(Offset.zero & size);
  static const _lamps = [Offset(50, 64), Offset(530, 64)], _r = 19.0;

  static (Label, Offset) _word(bool? inFront, String text) {
    final caps = text.toUpperCase(), l = Label(caps, Face.title(90, spacing: inFront == null ? 1.6 : 4), maxWidth: inFront == null ? 506 : 404);
    // A tail under the line pulls the whole word up a little.
    final up = (reach(caps).down - .1) * .65 * l.cap;
    return (l, Offset((size.width - l.width) / 2, size.height / 2 - l.capMiddle - up));
  }

  /// The plate with nothing burning on it: the word of who stepped in is missing.
  static void _plate(Canvas c, bool? inFront, String text) {
    final r = Offset.zero & size, shape = PlateShape(r, corner: 26), whole = shape.at(), on = inFront ?? false;
    paintShadow(c, whole, lift: 20);
    paintMetal(c, shape, metal: switch (inFront) { true => Metal.brass, false => Metal.iron, null => Metal.enamel }, seed: on ? 61 : 94, depth: 10, bevel: 6, groove: false, tarnish: on ? .4 : .8, shine: on ? 1.5 : 1.1);

    // Let into it, a field for the word.
    final field = PlateShape(r.deflate(13), corner: 19).at();
    c.drawPath(field.shift(const Offset(0, 1.6)), ColdFire._pen(2.6, on ? const Color(0xD9FFF2C9) : const Color(0x73FFF6E8)));
    c.drawPath(field, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, switch (inFront) {
      true => const [Color(0xFF040817), Color(0xFF071030), Color(0xFF10235C)],
      false => const [Color(0xFF07080A), Color(0xFF0E1012), Color(0xFF1C1F22)],
      null => const [Color(0xFF240305), Color(0xFF360508), Color(0xFF4E0A0C)],
    }, const [0, .55, 1]));
    c.save();
    c.clipPath(field);
    c.drawRect(r, grit(Grit.cloud, BlendMode.screen, .1, sx: 1.2, at: const Offset(30, 70), tint: on ? const Color(0xFF5A7BC0) : const Color(0xFF8A7A6C)));
    c.drawPath(field, ColdFire._pen(12, const Color(0xF2000000), 5));
    c.restore();

    if (inFront != null) {
      for (final at in _lamps) {
        ColdFire.socket(c, at, _r);
      }
    }
    final (l, at) = _word(inFront, text);
    if (on) return l.stampAt(at)(c, Paint()..color = const Color(0xFF31477F));
    _raise(c, l, at, inFront == null ? const [Color(0xFFFFF9EC), Color(0xFFF6E2BC), Color(0xFFD8B98A)] : const [Color(0xFFF1EEE8), Color(0xFFCFCDC8), Color(0xFF96999B)]);
  }

  static void _raise(Canvas c, Label l, Offset at, List<Color> tones) {
    final word = l.stampAt(at), k = l.cap / 90;
    void moved(double dy, Paint p) {
      c.save();
      c.translate(0, dy);
      word(c, p);
      c.restore();
    }

    moved(6 * k, Paint()..color = const Color(0xE6000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k));
    for (var i = 4.0; i > 0; i -= .8) {
      moved(i * k, Paint()..color = Color.lerp(tones.last, const Color(0xFF000000), .5 + .1 * i)!);
    }
    word(c, Paint()..shader = ui.Gradient.linear(Offset(0, at.dy), Offset(0, at.dy + l.cap), tones, const [.15, .5, .9]));
  }

  /// The letters are cut through the plate and the fire is behind them: the same
  /// light for whoever sits in the dark.
  static void _blaze(Canvas c, String text) {
    final shape = PlateShape(Offset.zero & size, corner: 26), whole = shape.at();
    c.save();
    for (final side in [whole, whole.shift(const Offset(0, 10))]) {
      c.clipPath(pathOp(PathOperation.difference, Path()..addRect(_box), side));
    }
    for (final (blur, a) in const [(26.0, .6), (9.0, .7)]) {
      c.drawPath(whole, Paint()..color = ColdFire.body.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
    }
    c.restore();
    c.drawPath(shape.at(1.5), ColdFire._pen(3, ColdFire.heart.withValues(alpha: .7)));

    final (l, at) = _word(true, text);
    final word = l.stampAt(at);
    for (final (blur, color) in const [(15.0, Color(0x801E4BD6)), (4.0, Color(0xD94F8DFF))]) {
      word(c, Paint()..color = color..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
    }
    final area = (at & Size(l.width, l.height)).inflate(24);
    c.saveLayer(area, Paint());
    word(c, Paint()..shader = ui.Gradient.linear(Offset(0, at.dy), Offset(0, at.dy + l.cap), const [Color(0xFFC4DAFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFC9DEFF)], const [.1, .4, .62, .95]));
    c.drawRect(area, grit(Grit.cloud, BlendMode.srcATop, .3, sx: .7, sy: 1.3, at: const Offset(90, 20), tint: const Color(0xFF6FA2FF)));
    // The edge of the brass above every stroke.
    c.saveLayer(area, Paint()..blendMode = BlendMode.srcATop);
    c.drawRect(area, Paint()..color = const Color(0xCC16337A));
    c.saveLayer(area, Paint()..blendMode = BlendMode.dstOut);
    c.translate(0, 3);
    word(c, Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, .8));
    c.restore();
    c.restore();
    c.restore();
  }

  /// The whole of it at rest, for a page.
  static void paint(Canvas c, {required bool? inFront, required String text, double ratio = 1}) {
    _plate(c, inFront, text);
    if (inFront != true) return;
    _blaze(c, text);
    c.save();
    c.clipPath(PlateShape(Offset.zero & size, corner: 26).at());
    for (final at in _lamps) {
      ColdFire.burn(c, at, _r, ratio);
    }
    c.restore();
  }
}

class _FrontPlateState extends State<FrontPlate> with SingleTickerProviderStateMixin {
  /// It catches fire when it lands.
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _land() {
    UiSounds.play(widget.inFront == null ? UiCue.stamp : UiCue.cardLand);
    if (widget.inFront == true) _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: widget.text,
    child: SizedBox.fromSize(
      size: FrontPlate.size,
      child: Entrance(
        arrival: Arrival.drop,
        lean: .05,
        solid: true,
        onLand: _land,
        child: RepaintBoundary(child: CustomPaint(painter: _FrontPainter(_c, widget.inFront, widget.text, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)))),
      ),
    ),
  );
}

class _FrontPainter extends CustomPainter {
  final Animation<double> fire;
  final bool? inFront;
  final String text;
  final double ratio;
  final Color light;
  _FrontPainter(this.fire, this.inFront, this.text, this.ratio, this.light) : super(repaint: Listenable.merge([fire, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final box = FrontPlate._box;
    Bakery.draw(canvas, Bakery.get(('front', inFront, text), box, ratio, (c) => FrontPlate._plate(c, inFront, text)), box, light: light);
    if (inFront != true) return;
    final word = Bakery.get(('front-word', text), box, ratio, (c) => FrontPlate._blaze(c, text)), t = fire.value, lit = math.min(1.0, t * 5);
    if (lit <= 0) return;
    final flare = math.pow(1 - t, 3).toDouble();
    Bakery.draw(canvas, word, box, opacity: lit);
    if (flare > 0) {
      canvas.drawImageRect(word, Offset.zero & Size(word.width.toDouble(), word.height.toDouble()), box, Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, .8 * flare * lit));
    }
    for (final at in FrontPlate._lamps) {
      ColdFire.burn(canvas, at, FrontPlate._r, ratio, flare: flare, power: lit);
    }
  }

  @override
  bool shouldRepaint(_FrontPainter old) => old.inFront != inFront || old.text != text || old.ratio != ratio || old.light != light;
}
