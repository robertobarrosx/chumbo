import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'thumb_mark.dart';

/// The black cloth over the half of whoever has to close their eyes: 1000 x
/// 1111 from the middle of the table, top-left corner at seat-local (0, 1111),
/// and [bleed] more to the sides and the bottom for other shapes of screen.
///
/// It unrolls: you drive [fall] frame by frame and it only moves pictures that
/// are already painted. Call [prepare] once before, or the first frame of each
/// order pays for its letters.
class BlindCloth extends StatelessWidget {
  static const origin = Offset(0, 1111), size = Size(1000, 1111), bleed = 220.0;

  /// The one from the workshop, any size, hem at the bottom of the picture. It
  /// is laid turned over: the ragged hem crosses the middle of the table, where
  /// both people see it. Without it a plain matte one is painted here.
  final ui.Image? cloth;

  /// 0 rolled up in the middle of the table, 1 all over the half.
  final double fall;

  /// Two enormous lines: ('FECHE', 'OS OLHOS').
  final (String, String) words;

  /// Eyes are shut: everything nearly goes out, so that it does not shine on a
  /// face. A mark in [ThumbState.warning] still can be found.
  final bool dim;

  /// Under the mark.
  final String? note;

  /// The big mark at seat-local (500, 1745), or none.
  final ThumbState? mark;
  final double progress;
  const BlindCloth({super.key, this.cloth, required this.fall, required this.words, this.dim = false, this.note, this.mark, this.progress = 0});

  /// Paints ahead of time all that a scene will show. [ratio] is the pixel ratio
  /// of the core, and [painted] says that there will be no [cloth].
  static void prepare(double ratio, {required List<(String, String)> words, String? note, bool painted = false}) {
    if (painted) {
      _cloth(ratio);
      _trim(ratio);
      _eye(ratio);
    }
    _roll(ratio);
    for (final w in words) {
      _letters(ratio, w);
    }
    if (note != null) _small(ratio, note);
  }

  static const _all = Rect.fromLTWH(-bleed, 0, 1000 + bleed * 2, 1111 + bleed);
  static const _rollBox = Rect.fromLTWH(-bleed, -80, 1000 + bleed * 2, 220), _thick = 46.0;
  static const _wordBox = Rect.fromLTWH(0, 50, 1000, 460), _noteBox = Rect.fromLTWH(0, 764, 1000, 76), _trimBox = Rect.fromLTWH(-bleed, 0, 1000 + bleed * 2, 40), _eyeBox = Rect.fromLTWH(300, 868, 400, 210);

  static ui.Image _cloth(double ratio) => Bakery.get('blind-cloth', _all, ratio * .6, _weave);
  static ui.Image _roll(double ratio) => Bakery.get('blind-roll', _rollBox, ratio * .75, _rolled);
  static ui.Image _trim(double ratio) => Bakery.get('blind-trim', _trimBox, ratio, _cord);
  static ui.Image _eye(double ratio) => Bakery.get('blind-eye', _eyeBox, ratio, _closed);
  static ui.Image _letters(double ratio, (String, String) words) => Bakery.get(('blind-words', words), _wordBox, ratio, (c) => _order(c, words));
  static ui.Image _small(double ratio, String note) => Bakery.get(('blind-note', note), _noteBox, ratio, (c) {
    final l = Label(note, Face.body(52, weight: 740), maxWidth: 860);
    l.paint(c, Offset(500 - l.width / 2, 801 - l.height / 2), Craft.stitched, color: _thread);
  });

  static const _thread = Color(0xFFF0C878);

  /// How far the hem of the workshop's cloth goes past the middle: all that is
  /// ragged lies on the other side, and on this one nothing shows through.
  static const _hem = -54.0;

  /// Where the cloth already lies flat. Beyond it, the roll.
  static double _edge(double fall) => _hem + (_all.height - _hem + _thick * 2) * fall.clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final ratio = CoreSpace.ratioOf(context), light = CoreSpace.lightOf(context), at = mark, small = note;
    if (fall <= 0) return const SizedBox.expand();
    return IgnorePointer(
      child: Semantics(
        container: true,
        liveRegion: true,
        excludeSemantics: true,
        label: ['${words.$1} ${words.$2}', ?note].join('. '),
        child: SizedBox.fromSize(
          size: size,
          child: CustomPaint(
            painter: _ClothPainter(cloth, fall, ratio, light),
            foregroundPainter: _RollPainter(fall, ratio, light),
            child: ClipRect(
              clipper: _Flat(_edge(fall)),
              child: RepaintBoundary(
                child: TweenAnimationBuilder(
                  tween: Tween(end: !dim ? 0.0 : (at == ThumbState.warning ? .4 : 1.0)),
                  duration: const Duration(milliseconds: 280),
                  builder: (context, dark, child) => CustomPaint(foregroundPainter: _Veil(dark), child: child),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Relay(
                          enter: const Duration(milliseconds: 130),
                          exit: const Duration(milliseconds: 90),
                          first: false,
                          builder: (context, shown, _, t) => FadeTransition(opacity: t, child: shown),
                          child: CustomPaint(key: ValueKey(words), size: size, painter: _Sewn((r) => _letters(r, words), _wordBox, words, ratio, light)),
                        ),
                      ),
                      if (at != null) Positioned(left: 370, top: 504, child: ThumbMark(state: at, progress: progress)),
                      if (small != null) Positioned.fill(child: CustomPaint(painter: _Sewn((r) => _small(r, small), _noteBox, small, ratio, light))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---- needlework ----

  static void _order(Canvas c, (String, String) words) {
    final rows = [words.$1, words.$2];
    var big = 178.0;
    for (final w in rows) {
      big = math.min(big, Label(w, Face.title(178, spacing: 2), maxWidth: 904).cap);
    }
    for (final (i, w) in rows.indexed) {
      final l = Label(w, Face.title(big, spacing: 2));
      l.paint(c, l.centredOn(Offset(500, 276 + (i - .5) * (big * .74 + 64))), Craft.stitched, color: _thread);
    }
  }

  /// Gold cord along the edge that lies in the middle of the table.
  static void _cord(Canvas c) {
    final r = Rect.fromLTWH(-bleed, 6, _all.width, 8);
    work(c, r, (cv, p) => cv.drawRect(r, p), Craft.stitched, size: 40);
    for (var x = r.left; x < r.right; x += 30) {
      final s = Rect.fromLTWH(x, 26, 17, 3.4);
      work(c, s, (cv, p) => cv.drawRect(s, p), Craft.stitched, size: 26, color: const Color(0xFF9C7430));
    }
  }

  /// The closed eye that is sewn on the blindfold itself.
  static void _closed(Canvas c) {
    const at = Offset(500, 930), w = 270.0;
    Path arc(double half, double up, double sag) => Path()
      ..moveTo(at.dx - half, at.dy - up)
      ..quadraticBezierTo(at.dx, at.dy - up + sag * 2, at.dx + half, at.dy - up);
    void sew(Path path, double width) => work(c, path.getBounds().inflate(8), (cv, p) => cv.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = p.color
        ..maskFilter = p.maskFilter
        ..blendMode = p.blendMode,
    ), Craft.stitched, size: 34, color: const Color(0xFFA67C34));
    final lid = arc(w / 2, 0, 62), lashes = Path();
    for (final m in lid.computeMetrics()) {
      for (var i = 0; i < 7; i++) {
        final t = m.getTangentForOffset(m.length * (.06 + .88 * i / 6))!, out = Offset(-t.vector.dy, t.vector.dx), long = 30 + 10 * math.sin(math.pi * i / 6);
        lashes
          ..moveTo(t.position.dx + out.dx * 9, t.position.dy + out.dy * 9)
          ..lineTo(t.position.dx + out.dx * long, t.position.dy + out.dy * long);
      }
    }
    sew(lid, 9);
    sew(lashes, 7);
    sew(arc(w * .4, 26, 44), 4.5);
    sew(arc(w * .29, 46, 27), 4);
  }

  // ---- cloth ----

  static Paint _soft(double w, Color color, double blur) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w
    ..color = color
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

  /// Matte: it swallows the light of the room.
  static void _weave(Canvas c) {
    const r = _all;
    final rnd = math.Random(41);
    c.drawRect(r, Paint()..color = const Color(0xFF141112));
    c.drawRect(r, grit(Grit.cloud, BlendMode.overlay, .6, sx: 5, sy: 4));
    // It has been rolled up for years: a soft wave across for every turn.
    for (var y = r.top + 60; y < r.bottom; y += 74 + rnd.nextDouble() * 46) {
      double wave() => (rnd.nextDouble() - .5) * 46;
      final fold = Path()
        ..moveTo(r.left - 40, y + wave())
        ..cubicTo(140, y + wave(), 330, y + wave(), 520, y + wave())
        ..cubicTo(720, y + wave(), 960, y + wave(), r.right + 40, y + wave());
      final deep = .5 + rnd.nextDouble() * .5;
      c.drawPath(fold.shift(const Offset(0, 16)), _soft(34, Color.fromRGBO(0, 0, 0, .62 * deep), 14));
      c.drawPath(fold.shift(const Offset(0, -8)), _soft(20, Color.fromRGBO(96, 86, 84, .3 * deep), 11));
    }
    for (var i = 0; i < 6; i++) {
      final x = r.left + r.width * (i + rnd.nextDouble()) / 6, lean = (rnd.nextDouble() - .5) * 420;
      final fold = Path()
        ..moveTo(x, r.top)
        ..quadraticBezierTo(x + lean * .2, r.center.dy, x + lean, r.bottom);
      c.drawPath(fold.shift(const Offset(12, 0)), _soft(60, const Color(0x66000000), 26));
      c.drawPath(fold, _soft(26, const Color(0x1F8C7E7A), 16));
    }
    c.drawRect(r, grit(Grit.brushed, BlendMode.overlay, .5, sx: .7, sy: .7));
    c.drawRect(r, grit(Grit.brushed, BlendMode.overlay, .5, sx: .7, sy: .7, turn: math.pi / 2, at: const Offset(120, 40)));
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .6, sx: 1.1));
    c.drawRect(r, Paint()
      ..blendMode = BlendMode.multiply
      ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFFFFFFF), Color(0xFFD0C8C8), Color(0xFF8A8284)], const [0, .5, 1]));
  }

  /// What has not come down yet, with its red lining out, and its shadow.
  static void _rolled(Canvas c) {
    final r = Rect.fromLTRB(_all.left, -_thick, _all.right, _thick), rnd = math.Random(6);
    c.drawRect(Rect.fromLTRB(r.left, -78, r.right, 0), Paint()..shader = ui.Gradient.linear(const Offset(0, -78), const Offset(0, -30), const [Color(0x00000000), Color(0xB3000000)]));
    c.drawRect(Rect.fromLTRB(r.left, 0, r.right, 138), Paint()..shader = ui.Gradient.linear(const Offset(0, 30), const Offset(0, 138), const [Color(0xD9000000), Color(0x00000000)]));
    c.drawRect(r, Paint()
      ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF0E0202), Color(0xFF4A0E0C), Color(0xFFC4453A), Color(0xFF9A2A23), Color(0xFF541210), Color(0xFF200505), Color(0xFF080101)], const [0, .12, .29, .4, .62, .86, 1]));
    c.save();
    c.clipRect(r);
    // Turns of cloth that never lie quite even.
    for (var i = 0; i < 16; i++) {
      final y = -_thick + _thick * 2 * rnd.nextDouble(), x = r.left + r.width * rnd.nextDouble(), w = 160 + rnd.nextDouble() * 520;
      final p = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + w / 2, y + (rnd.nextDouble() - .5) * 16, x + w, y + (rnd.nextDouble() - .5) * 10);
      c.drawPath(p.shift(const Offset(0, 3)), _soft(6, const Color(0x73100202), 3));
      c.drawPath(p, _soft(2.4, const Color(0x40FFB8A0), 1.4));
    }
    c.drawRect(r, grit(Grit.brushed, BlendMode.overlay, .34, sx: .7, sy: .7, turn: math.pi / 2));
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .4, sx: .9));
    c.restore();
    final cord = Rect.fromLTRB(r.left, 14, r.right, 21);
    work(c, cord, (cv, p) => cv.drawRect(cord, p), Craft.stitched, size: 34);
  }
}

/// The part of the cloth that is down already.
class _Flat extends CustomClipper<Rect> {
  final double edge;
  _Flat(this.edge);

  @override
  Rect getClip(Size size) => Rect.fromLTRB(BlindCloth._all.left, 0, BlindCloth._all.right, edge);

  @override
  bool shouldReclip(_Flat old) => old.edge != edge;
}

class _ClothPainter extends CustomPainter {
  final ui.Image? cloth;
  final double fall, ratio;
  final Color light;
  _ClothPainter(this.cloth, this.fall, this.ratio, this.light) : super(repaint: Grit.epoch);

  static (ui.Image, ui.ImageShader)? _made;

  /// The cloth from the workshop, from its hem to the edge of the table, and
  /// mirrored past the other three sides.
  static ui.ImageShader _shader(ui.Image cloth) {
    if (_made case (final known, final shader) when identical(known, cloth)) return shader;
    final m = Matrix4.translationValues(0, BlindCloth.size.height, 0)
      ..scaleByDouble(BlindCloth.size.width / cloth.width, (BlindCloth._hem - BlindCloth.size.height) / cloth.height, 1, 1);
    final shader = ui.ImageShader(cloth, TileMode.mirror, TileMode.mirror, m.storage, filterQuality: FilterQuality.medium);
    _made = (cloth, shader);
    return shader;
  }

  /// What it takes from the leather along the edge in the middle.
  static ui.Gradient _under(double top) =>
      ui.Gradient.linear(Offset(0, top - 26), Offset(0, top + 26), const [Color(0x00000000), Color(0x3D000000), Color(0xA6000000)], const [0, .5, 1]);

  @override
  void paint(Canvas canvas, Size size) {
    const all = BlindCloth._all;
    final own = cloth, top = own == null ? all.top : BlindCloth._hem, down = math.min(all.bottom, BlindCloth._edge(fall));
    if (down <= top) return;
    canvas.drawRect(Rect.fromLTRB(all.left, top - 26, all.right, math.min(down, top + 58)), Paint()..shader = _under(top));
    final flat = Rect.fromLTRB(all.left, top, all.right, down);
    if (own != null) {
      canvas.drawRect(flat, Paint()
        ..shader = _shader(own)
        ..colorFilter = light == const Color(0xFFFFFFFF) ? null : ColorFilter.mode(light, BlendMode.modulate));
      return;
    }
    final image = BlindCloth._cloth(ratio);
    canvas.drawImageRect(image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height * down / all.height), flat, Paint()..filterQuality = FilterQuality.medium);
    canvas.save();
    canvas.clipRect(flat);
    Bakery.draw(canvas, BlindCloth._trim(ratio), BlindCloth._trimBox, light: light);
    if (down > BlindCloth._eyeBox.top) Bakery.draw(canvas, BlindCloth._eye(ratio), BlindCloth._eyeBox, light: light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClothPainter old) => old.fall != fall || old.cloth != cloth || old.ratio != ratio || old.light != light;
}

class _RollPainter extends CustomPainter {
  final double fall, ratio;
  final Color light;
  _RollPainter(this.fall, this.ratio, this.light) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) {
    if (fall >= 1) return;
    // Thinner with every turn it gives; and it does not pop out of nowhere.
    final k = math.sqrt(1 - .82 * fall) * math.min(1, fall / .05), y = BlindCloth._edge(fall);
    const box = BlindCloth._rollBox;
    Bakery.draw(canvas, BlindCloth._roll(ratio), Rect.fromLTRB(box.left, y + box.top * k, box.right, y + box.bottom * k), light: light);
  }

  @override
  bool shouldRepaint(_RollPainter old) => old.fall != fall || old.ratio != ratio || old.light != light;
}

/// One piece of needlework, in its place.
class _Sewn extends CustomPainter {
  final ui.Image Function(double ratio) image;
  final Rect box;
  final Object what;
  final double ratio;
  final Color light;
  _Sewn(this.image, this.box, this.what, this.ratio, this.light) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) => Bakery.draw(canvas, image(ratio), box, light: light);

  @override
  bool shouldRepaint(_Sewn old) => old.what != what || old.ratio != ratio || old.light != light;
}

/// The dark behind closed eyes.
class _Veil extends CustomPainter {
  final double dark;
  _Veil(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    if (dark > 0) canvas.drawRect(BlindCloth._all, Paint()..color = Color.fromRGBO(4, 3, 4, .8 * dark));
  }

  @override
  bool shouldRepaint(_Veil old) => old.dark != dark;
}
