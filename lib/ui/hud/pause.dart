import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../grit.dart';
import '../hold.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'thumb_mark.dart';

/// Upholstery nail at the edge of the table: hold it to throw the cloth.
/// 92 x 92, top-left corner at seat-local (918, 1126); drawn with r 30.
class PauseNail extends StatelessWidget {
  static const size = Size(92, 92), origin = Offset(918, 1126);

  /// Fed by the owner of the clock, 0..1.
  final double progress;

  /// Asked for, but waiting for the fuse to end: it glows on its own.
  final bool pending;

  /// Somebody has just let go too soon: where the ring runs stays in sight.
  final bool short;
  final bool enabled;
  final VoidCallback onStart, onCancel;
  const PauseNail({super.key, this.progress = 0, this.pending = false, this.short = false, this.enabled = true, required this.onStart, required this.onCancel});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: Rotulo.pausa,
    child: SizedBox.fromSize(
      size: size,
      child: HoldArea(
        enabled: enabled,
        onStart: (_) => onStart(),
        onCancel: onCancel,
        builder: (context, held) => RepaintBoundary(
          child: Springy(
            target: held == null ? 0 : 1,
            builder: (context, sink, _) => Springy(
              target: short ? 1 : 0,
              builder: (context, track, _) => Breath(
                enabled: pending,
                period: const Duration(milliseconds: 900),
                builder: (context, v, _) => CustomPaint(
                  painter: _NailPainter(sink, pending ? 1 : progress, pending ? .35 + .65 * v : 1, track, enabled, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _NailPainter extends CustomPainter {
  final double sink, progress, glow, track, ratio;
  final bool enabled;
  final Color light;
  _NailPainter(this.sink, this.progress, this.glow, this.track, this.enabled, this.ratio, this.light);

  static const r = 30.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), box = (Offset.zero & size).inflate(12);
    final head = Bakery.get('nail', box, ratio, (cv) {
      final disc = Path()..addOval(Rect.fromCircle(center: c, radius: r));
      paintShadow(cv, disc, lift: 7);
      cv.drawPath(disc.shift(const Offset(0, 2.4)), Paint()..color = const Color(0xFF2A1604));
      cv.drawPath(
        disc,
        Paint()..shader = ui.Gradient.radial(c.translate(-3, -r * .42), r * 1.55, const [Color(0xFFFFF0BE), Color(0xFFE2AA4C), Color(0xFFA36A24), Color(0xFF4E2D0B)], const [0, .28, .62, 1]),
      );
      cv.save();
      cv.clipPath(disc);
      cv.drawCircle(c, r, grit(Grit.grain, BlendMode.overlay, .5, sx: .5));
      cv.drawCircle(c, r, grit(Grit.speck, BlendMode.multiply, .5, sx: .6, tint: const Color(0xFF2E1B08)));
      cv.drawCircle(c, r - 1.2, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..shader = ui.Gradient.linear(c.translate(0, -r), c.translate(0, r), const [Color(0xCCFFF6D8), Color(0x00FFF6D8), Color(0x99200F02)], const [0, .5, 1]));
      cv.restore();
      work(cv, Rect.fromCircle(center: c, radius: 14), (cn, p) {
        for (final x in const [-7.2, 7.2]) {
          cn.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(x, 0), width: 7.6, height: 25), const Radius.circular(2.4)), p);
        }
      }, Craft.engraved, size: 30);
    });
    canvas.save();
    final k = 1 - .09 * sink;
    canvas.translate(c.dx, c.dy + sink * 2);
    canvas.scale(k);
    canvas.translate(-c.dx, -c.dy);
    Bakery.draw(canvas, head, box, light: enabled ? light : lit(const Color(0xFF6A625C), light));
    canvas.restore();
    if (track > 0) {
      canvas.drawCircle(
        c,
        r + 9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..blendMode = BlendMode.plus
          ..color = const Color(0xFFFFC766).withValues(alpha: (.62 * track).clamp(0, 1)),
      );
    }
    if (progress <= 0) return;
    final hot = heatColor(progress);
    for (final (w, a) in const [(12.0, .28), (6.5, .7), (2.6, 1.0)]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r + 9),
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0, 1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w
          ..blendMode = BlendMode.plus
          ..color = (w < 3 ? const Color(0xFFFFF0C4) : hot).withValues(alpha: a * glow),
      );
    }
  }

  @override
  bool shouldRepaint(_NailPainter old) => old.sink != sink || old.progress != progress || old.glow != glow || old.track != track || old.enabled != enabled || old.light != light || old.ratio != ratio;
}

/// Small round switch on the cloth: sound, music, vibration, and the lamp.
class PauseTool {
  final Glyph on, off;
  final String label;
  final bool active;
  final VoidCallback onTap;

  /// How far the lamp is turned up, from 0 to 3. Null for what is only on or off.
  final int? light;
  const PauseTool({required this.on, required this.off, required this.label, required this.active, required this.onTap}) : light = null;
  const PauseTool.lamp({required int this.light, required this.label, required this.onTap}) : on = Glyph.candle, off = Glyph.candle, active = true;

  /// The flame grows, and that is a word for nobody who has not seen the others: under it
  /// are four holes, with as many beads of fire in them as it has been turned.
  static void _lamp(Canvas c, Rect r, int light) {
    final k = r.width / 64, foot = r.center.translate(0, 15 * k), h = (23 + 9.0 * light) * k;
    Paint fire(Offset at, double wide, List<Color> tones) => Paint()..shader = ui.Gradient.radial(at, wide, tones, const [0, .5, 1]);
    const glow = [Color(0xFFFFFDF0), Color(0xFFFFDC7C), Color(0xFFF08A24)];
    work(c, Rect.fromLTRB(foot.dx - h * .5, foot.dy - h * 1.2, foot.dx + h * .5, foot.dy + 5 * k), (c, p) => c.drawPath(firePath(h * 1.16, heart: false).shift(foot.translate(0, 3 * k)), p), Craft.engraved, size: 40);
    c.drawPath(firePath(h * .84, heart: false).shift(foot.translate(0, -.5 * k)), fire(foot.translate(0, -h * .24), h * .62, glow));
    for (var i = 0; i < 4; i++) {
      final at = r.center.translate((i - 1.5) * 16.4 * k, (i == 0 || i == 3 ? 24.5 : 29.5) * k), hole = Path()..addOval(Rect.fromCircle(center: at, radius: 6.6 * k));
      work(c, hole.getBounds(), (c, p) => c.drawPath(hole, p), Craft.engraved, size: 26);
      if (i <= light) c.drawCircle(at, 5 * k, fire(at.translate(-.8 * k, -1.2 * k), 5.4 * k, glow));
    }
  }
}

/// The velvet that hides the table while the game is stopped.
///
/// Lives in the 1000 x 2222 core and bleeds over the whole table art. Nothing
/// under it can be seen or touched. Both thumbs on the marks bring the game
/// back; you own that clock and read the pointers, as with every [ThumbMark].
class PauseCloth extends StatefulWidget {
  static const _bounds = Rect.fromLTWH(-200, -189, 1400, 2600);

  final bool shown;

  /// Seat that asked: the cloth is thrown from that side.
  final int from;

  /// Thumbs resting on each mark, and how far both have held together.
  final List<bool> held;
  final double progress;
  final String title, hint, markLabel;

  /// False when people sit side by side: nothing is turned upside down.
  final bool faceToFace;

  /// Hold pad to give up the match, one per seat. Null hides it.
  final String? leaveLabel;
  final List<double> leaveProgress;

  /// Whoever let go of it too soon reads this on it for a moment.
  final String? shortLabel;
  final List<bool> leaveShort;
  final void Function(int seat)? onLeaveStart, onLeaveCancel;
  final List<PauseTool> tools;

  /// How much of the day there is over the table, 0..1. The cloth lies in the same light
  /// as what is under it: whoever turns the lamp up sees at once what comes of it.
  final double day;

  const PauseCloth({
    super.key,
    required this.shown,
    this.from = 0,
    this.held = const [false, false],
    this.progress = 0,
    this.title = 'PAUSA',
    this.hint = Rotulo.retomar,
    this.markLabel = Rotulo.segure,
    this.faceToFace = true,
    this.leaveLabel,
    this.leaveProgress = const [0, 0],
    this.shortLabel,
    this.leaveShort = const [false, false],
    this.onLeaveStart,
    this.onLeaveCancel,
    this.tools = const [],
    this.day = 0,
  });

  /// Weaving it takes long: build one with [shown] on while something else is
  /// loading, and the first pause finds it ready. By far the largest picture of the
  /// game, and all soft: it can do with a little less than the full density.
  static ui.Image _weave(double ratio, String title, String hint, bool faceToFace) =>
      Bakery.get(('cloth', title, hint, faceToFace), _bounds, math.min(1.1, ratio * .9), (c) => _paintCloth(c, title, hint, faceToFace));

  @override
  State<PauseCloth> createState() => _PauseClothState();
}

class _PauseClothState extends State<PauseCloth> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 760), reverseDuration: const Duration(milliseconds: 420), value: widget.shown ? 1 : 0);
  late int _from = widget.from;

  @override
  void didUpdateWidget(PauseCloth old) {
    super.didUpdateWidget(old);
    if (old.shown == widget.shown) return;
    if (widget.shown) _from = widget.from;
    widget.shown ? _c.forward() : _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      if (_c.value == 0) return const SizedBox.shrink();
      final w = widget, settled = _c.value > .8 && w.shown;
      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Swallows every touch meant for the table.
          Listener(
            behavior: HitTestBehavior.opaque,
            child: TweenAnimationBuilder(
              tween: Tween(end: w.day),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOut,
              builder: (context, day, _) => CustomPaint(
                painter: _ClothPainter(_c, PauseCloth._weave(CoreSpace.ratioOf(context), w.title, w.hint, w.faceToFace), _from, CoreSpace.lightOf(context), day),
                size: Size.infinite,
              ),
            ),
          ),
          if (settled)
            for (final seat in const [1, 0])
              Positioned.fill(
                child: Transform.rotate(
                  angle: seat == 1 && w.faceToFace ? math.pi : 0,
                  child: Transform.translate(offset: Offset(0, seat == 1 && !w.faceToFace ? -1111 : 0), child: _side(seat)),
                ),
              ),
        ],
      );
    },
  );

  Widget _side(int seat) {
    final w = widget, leave = w.leaveLabel;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 370,
          top: 1615,
          child: Entrance(
            arrival: Arrival.drop,
            child: ThumbMark(label: w.markLabel, state: w.held[seat] ? ThumbState.held : ThumbState.idle, progress: w.progress),
          ),
        ),
        if (w.tools.isNotEmpty)
          Positioned(
            left: 84,
            top: 1933,
            // Pushed in from the edge, both of them: falling, one would cover the other.
            child: Entrance(
              order: 2,
              child: Row(
                spacing: 12,
                children: [
                  for (final t in w.tools)
                    StudButton(
                      glyph: t.light == null ? (t.active ? t.on : t.off) : null,
                      art: switch (t.light) {
                        final n? => (('lamp', n), (c, r) => PauseTool._lamp(c, r, n)),
                        null => null,
                      },
                      label: t.label,
                      onTap: t.onTap,
                      tone: t.active ? PadTone.brass : PadTone.old,
                      diameter: 112,
                    ),
                ],
              ),
            ),
          ),
        if (leave != null)
          Positioned(
            right: 84,
            top: 1930,
            width: 324,
            height: 118,
            child: Entrance(
              order: 3,
              child: HoldPad(
                label: w.leaveShort[seat] ? w.shortLabel ?? leave : leave,
                tone: PadTone.wax,
                progress: w.leaveProgress[seat],
                onStart: () => w.onLeaveStart?.call(seat),
                onCancel: () => w.onLeaveCancel?.call(seat),
              ),
            ),
          ),
      ],
    );
  }
}

/// The cloth in flight is a mesh: it slides in from one end with a wave running
/// through it, and is a single quad once it lies still.
class _ClothPainter extends CustomPainter {
  final AnimationController clock;
  final ui.Image cloth;
  final int from;
  final Color light;
  final double day;
  _ClothPainter(this.clock, this.cloth, this.from, this.light, this.day) : super(repaint: clock);

  static const _cols = 20, _rows = 36;
  static final _index = Uint16List.fromList([
    for (var y = 0; y < _rows; y++)
      for (var x = 0; x < _cols; x++) ...[
        y * (_cols + 1) + x,
        y * (_cols + 1) + x + 1,
        (y + 1) * (_cols + 1) + x,
        y * (_cols + 1) + x + 1,
        (y + 1) * (_cols + 1) + x + 1,
        (y + 1) * (_cols + 1) + x,
      ],
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    const b = PauseCloth._bounds;
    final t = clock.value;
    if (t >= 1) {
      Bakery.draw(canvas, cloth, b, light: light);
      // What the day adds is the same cloth once more, as nothing but light.
      if (day > 0) {
        canvas.drawImageRect(cloth, Offset.zero & Size(cloth.width.toDouble(), cloth.height.toDouble()), b, Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.plus
          ..colorFilter = ColorFilter.mode(Color.lerp(const Color(0xFF000000), _dawn, day)!, BlendMode.modulate));
      }
      return;
    }
    final going = clock.status == AnimationStatus.reverse, p = going ? 1 - Curves.easeInCubic.transform(1 - t) : const Cubic(.16, .84, .3, 1).transform(t), loose = 1 - p;
    final up = from == 0, n = (_cols + 1) * (_rows + 1);
    final at = Float32List(n * 2), tex = Float32List(n * 2), color = Int32List(n);
    for (var y = 0, i = 0; y <= _rows; y++) {
      // 0 at the edge that flies in front.
      final v = y / _rows, lead = up ? v : 1 - v;
      for (var x = 0; x <= _cols; x++, i++) {
        final u = x / _cols, sag = math.sin(u * math.pi);
        final phase = lead * 9 - t * 11 + u * 1.7, wave = math.sin(phase) * loose;
        final slide = b.height * 1.04 * loose * (1 + .16 * lead * (1 - sag * .8));
        at[i * 2] = b.left + b.width * (.5 + (u - .5) * (1 + .05 * wave)) + wave * 34;
        // The free edge flaps on its own before it lies down.
        final flap = math.sin(u * 8.5 + t * 13) * 46 * (1 - lead * 3).clamp(0, 1) * math.min(1, loose * 5);
        at[i * 2 + 1] = b.top + b.height * v + (up ? slide : -slide) + math.sin(phase + 1) * loose * 42 + flap;
        tex[i * 2] = u * cloth.width;
        tex[i * 2 + 1] = v * cloth.height;
        final shade = (1 + math.cos(phase) * .55 * loose).clamp(0, 1.6) / 1.6 + (1 - 1 / 1.6) * p;
        int ch(double l) => (255 * (shade.clamp(0, 1)) * l).round();
        color[i] = 0xFF000000 | ch(light.r) << 16 | ch(light.g) << 8 | ch(light.b);
      }
    }
    // Shadow running ahead of the front edge, as a soft ribbon.
    final row = up ? 0 : _rows, reach = up ? -150.0 : 150.0;
    const steps = [0.0, .3, 1.0], dark = [0xB8, 0x52, 0];
    final ribbon = Float32List((_cols + 1) * steps.length * 2), shade = Int32List((_cols + 1) * steps.length), order = <int>[];
    for (var s = 0; s < steps.length; s++) {
      for (var x = 0; x <= _cols; x++) {
        final i = (row * (_cols + 1) + x) * 2, j = s * (_cols + 1) + x;
        ribbon[j * 2] = at[i];
        ribbon[j * 2 + 1] = at[i + 1] + reach * steps[s];
        shade[j] = dark[s] << 24 | 0x040001;
        if (s > 0 && x > 0) order.addAll([j, j - 1, j - _cols - 1, j - 1, j - _cols - 2, j - _cols - 1]);
      }
    }
    final cast = ui.Vertices.raw(ui.VertexMode.triangles, ribbon, colors: shade, indices: Uint16List.fromList(order));
    canvas.drawVertices(cast, BlendMode.dst, Paint());
    cast.dispose();
    final mesh = ui.Vertices.raw(ui.VertexMode.triangles, at, textureCoordinates: tex, colors: color, indices: _index);
    final velvet = Paint()..shader = ui.ImageShader(cloth, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage, filterQuality: FilterQuality.medium);
    canvas.drawVertices(mesh, BlendMode.modulate, velvet);
    mesh.dispose();
    if (day <= 0) return;
    for (var i = 0; i < n; i++) {
      int ch(int shift, double l) => ((color[i] >> shift & 0xFF) * l * day).round() << shift;
      color[i] = 0xFF000000 | ch(16, _dawn.r) | ch(8, _dawn.g) | ch(0, _dawn.b);
    }
    final lit = ui.Vertices.raw(ui.VertexMode.triangles, at, textureCoordinates: tex, colors: color, indices: _index);
    canvas.drawVertices(lit, BlendMode.modulate, velvet..blendMode = BlendMode.plus);
    lit.dispose();
  }

  /// All that a whole day adds. Less green than red: with as much of both the gold thread
  /// turns to lemon.
  static const _dawn = Color(0xFFC4859E);

  @override
  bool shouldRepaint(_ClothPainter old) => old.cloth != cloth || old.light != light || old.from != from || old.day != day;
}

/// The cloth as it falls, with nothing on it yet.
void _paintFolds(Canvas c) {
  const r = PauseCloth._bounds, mid = Offset(500, 1111);
  final rnd = math.Random(19);
  c.drawRect(r, Paint()..color = const Color(0xFF3A0A12));
  c.drawRect(r, grit(Grit.cloud, BlendMode.overlay, .5, sx: 5, sy: 7, at: const Offset(70, 30)));

  Paint soft(double w, Color color, double blur, [BlendMode mode = BlendMode.srcOver]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w
    ..color = color
    ..blendMode = mode
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

  // Folds run out from the bulge, wandering, wider as they go.
  for (var i = 0; i < 19; i++) {
    final a = (i / 19 + (rnd.nextDouble() - .5) * .05) * math.pi * 2, out = Offset(math.cos(a) * .62, math.sin(a));
    final start = mid + Offset(math.cos(a) * (330 + rnd.nextDouble() * 260), math.sin(a) * (90 + rnd.nextDouble() * 420)), end = mid + out * 1560;
    final side = Offset(-out.dy, out.dx), bend = (rnd.nextDouble() - .5) * 620;
    final fold = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(start.dx + out.dx * 330 + side.dx * bend, start.dy + out.dy * 330 + side.dy * bend, end.dx - out.dx * 520 - side.dx * bend * .7, end.dy - out.dy * 520 - side.dy * bend * .7, end.dx, end.dy);
    final wide = 46 + math.pow(rnd.nextDouble(), 1.6).toDouble() * 110, deep = .3 + rnd.nextDouble() * .26;
    // The lamp hangs over the middle: each fold is lit on its upper flank.
    final drop = Offset(side.dx.sign * 6, 20 + wide * .28);
    c.drawPath(fold.shift(drop), soft(wide, Color.fromRGBO(8, 0, 2, deep), wide * .36));
    c.drawPath(fold.shift(-drop * .35), soft(wide * .56, Color.fromRGBO(186, 44, 56, deep * .6), wide * .24, BlendMode.screen));
    c.drawPath(fold.shift(-drop * .5), soft(wide * .1, Color.fromRGBO(250, 140, 130, deep * .3), 6 + wide * .05, BlendMode.screen));
  }

  // The gun is under there.
  final bulge = Path()
    ..moveTo(110, 1150)
    ..cubicTo(220, 1040, 360, 1062, 470, 1060)
    ..cubicTo(640, 1056, 800, 1066, 905, 1086)
    ..cubicTo(930, 1120, 900, 1146, 820, 1150)
    ..cubicTo(640, 1156, 480, 1180, 380, 1172)
    ..cubicTo(280, 1190, 160, 1226, 110, 1150)
    ..close();
  c.drawPath(bulge.shift(const Offset(0, 40)), Paint()..color = const Color(0xB3060002)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34));
  c.drawPath(bulge, Paint()..color = const Color(0xFF4A0F18)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24));
  c.drawPath(bulge.shift(const Offset(0, -16)), soft(26, const Color(0x8CC94650), 18, BlendMode.screen));
}

/// Wine velvet lying over something long and heavy, hemmed and embroidered.
void _paintCloth(Canvas c, String title, String hint, bool faceToFace) {
  const r = PauseCloth._bounds, mid = Offset(500, 1111);
  // There is nothing sharp in the folds, and sixty wide blurs. Painted small and
  // stretched they look the same, in a tenth of the time.
  const small = .36;
  final recorder = ui.PictureRecorder();
  _paintFolds(Canvas(recorder)
    ..scale(small)
    ..translate(-r.left, -r.top));
  final picture = recorder.endRecording(), folds = picture.toImageSync((r.width * small).round(), (r.height * small).round());
  picture.dispose();
  c.drawImageRect(folds, Offset.zero & Size(folds.width.toDouble(), folds.height.toDouble()), r, Paint()..filterQuality = FilterQuality.medium);
  folds.dispose();

  // Nap: velvet scatters light along the pile.
  c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .62, sx: .95));
  c.drawRect(r, grit(Grit.brushed, BlendMode.softLight, .3, sx: 1.4, sy: 1.4, turn: 1.2));
  c.drawRect(r, Paint()
    ..blendMode = BlendMode.multiply
    ..shader = ui.Gradient.radial(mid, 1500, const [Color(0xFFFFFFFF), Color(0xFFD9BFC0), Color(0xFF5A3A3E)], const [0, .5, 1]));

  // Hem: one heavy cord, one fine line, a row of dashes between them, and fans
  // in the corners, like the brass on the table. All that goes round the page is
  // one path, sewn in one go: each pass takes in the whole of it.
  const page = Rect.fromLTWH(0, 0, 1000, 2222);
  final hem = cornerFans(page.deflate(64), 116)..addPath(beadsAlong(Path()..addRRect(RRect.fromRectAndRadius(page.deflate(42), const Radius.circular(34)))), Offset.zero);
  for (final (inset, w) in const [(26.0, 9.0), (58.0, 3.4)]) {
    for (final edge in [inset - w / 2, inset + w / 2]) {
      hem.addRRect(RRect.fromRectAndRadius(page.deflate(edge), Radius.circular(46 - inset * .3 + inset - edge)));
    }
  }
  work(c, page, (cv, p) => cv.drawPath(hem, p), Craft.stitched, size: 32);

  // The compass with an open eye from the back of the cards.
  final star = compassPath(mid, 178);
  work(c, star.getBounds(), (cv, p) => cv.drawPath(star, p), Craft.stitched, size: 40);
  paintGlyph(c, Glyph.eye, Rect.fromCenter(center: mid, width: 104, height: 104), Craft.stitched);

  void side() {
    final big = Label(title, Face.title(196, spacing: 10), maxWidth: 820);
    big.paint(c, big.centredOn(const Offset(505, 1398)), Craft.stitched);
    final small = Label(hint, Face.title(54, spacing: 1), maxWidth: 780);
    small.paint(c, small.centredOn(const Offset(500, 1530)), Craft.stitched, color: const Color(0xFFE9BF6E));
  }

  side();
  c.save();
  if (faceToFace) {
    c.translate(1000, 2222);
    c.rotate(math.pi);
    side();
  }
  c.restore();
}
