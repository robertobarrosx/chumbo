import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../../game/rules.dart' show Shell;
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../hold.dart';
import '../icons.dart';
import '../letters/cast.dart';
import '../letters/pen.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';

/// The only private thing on the table. 1000 x 330, top-left corner at
/// seat-local (0, 1224): the disc lands on (908, 1466), in the corner between
/// ring, tray and table edge; the box on (500, 1340), over the leather. Only
/// the disc takes touches.
class PeekPad extends StatelessWidget {
  static const size = Size(1000, 330), origin = Offset(0, 1224);
  static const disc = Offset(908, 242), discRadius = 84.0, box = Rect.fromLTWH(350, 56, 300, 120);

  /// Everything this seat knows: 1-based position and current kind.
  final List<(int, Shell)> known;

  /// True while the secret may be seen; you own the 250 ms delay. The box
  /// comes up with its shutter closed as soon as the finger lands.
  final bool open;
  final bool leftHanded;

  /// Dark and dead, for instance while a target is being held.
  final bool enabled;

  /// `bluff`: shows that a short tap swaps the shell.
  final bool canSwap;

  /// Finger down / up on the disc.
  final ValueChanged<bool> onHold;

  /// On the shutter. A single word is an order, and takes all of it.
  final String hint;

  /// The box is there before any finger lands: what is on its shutter is a
  /// question.
  final bool boxed;

  /// Whose shell it is, over the word, where it is not your own business.
  final String? whose;

  /// The window is a looking glass: what stands behind it is your own.
  final bool mirror;

  /// One tap holds the disc and the next one lets go of it.
  final bool taps;

  /// How much of the day there is over the table, 0..1: see [PeepBox.glow].
  final double day;
  const PeekPad({
    super.key,
    required this.known,
    required this.open,
    this.leftHanded = false,
    this.enabled = true,
    this.canSwap = false,
    required this.onHold,
    this.hint = Rotulo.espiarCobrir,
    this.boxed = false,
    this.whose,
    this.mirror = false,
    this.taps = false,
    this.day = 0,
  });

  @override
  Widget build(BuildContext context) {
    final at = Rect.fromCircle(center: Offset(leftHanded ? size.width - disc.dx : disc.dx, disc.dy), radius: discRadius);
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: at,
            child: HoldArea(
              enabled: enabled,
              onStart: (_) => onHold(true),
              onCancel: () => onHold(false),
              builder: (context, held) {
                final up = boxed || held != null || open;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Hangs out of the disc: seen over the leather, never hit.
                    Positioned.fromRect(
                      rect: box.shift(-at.topLeft),
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: up ? 1 : 0),
                          duration: up ? const Duration(milliseconds: 120) : const Duration(milliseconds: 80),
                          builder: (context, v, child) => v <= 0 && !up
                              ? const SizedBox.shrink()
                              : Faint(
                                  opacity: v,
                                  child: Transform.scale(scale: .9 + .1 * v, child: child),
                                ),
                          child: PeepBox(open: open, known: known, hint: hint, whose: whose, mirror: mirror, day: day),
                        ),
                      ),
                    ),
                    Positioned.fill(child: PeepDisc(lit: known.isNotEmpty, held: held != null, enabled: enabled, canSwap: canSwap, label: taps ? Rotulo.espiarToque : Rotulo.espiar)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// "1º VAZIO", "4º CHEIO"; just the word when the position is 0.
List<String> peekLines(List<(int, Shell)> known) => [for (final (n, s) in known) '${n > 0 ? '$nº ' : ''}${s == Shell.live ? 'CHEIO' : 'VAZIO'}'];

/// The brass eye. Glows when there is something behind it to be seen.
class PeepDisc extends StatelessWidget {
  final bool lit, held, enabled, canSwap;
  final String label;
  const PeepDisc({super.key, required this.lit, this.held = false, this.enabled = true, this.canSwap = false, this.label = Rotulo.espiar});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Springy(
      target: held ? 1 : 0,
      builder: (context, sink, _) => Breath(
        enabled: lit && enabled,
        builder: (context, v, _) => CustomPaint(painter: _DiscPainter(lit && enabled, canSwap, sink, v, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)), size: Size.infinite),
      ),
    ),
  );
}

class _DiscPainter extends CustomPainter {
  final bool lit, swap;
  final double sink, breath, ratio;
  final Color light;
  _DiscPainter(this.lit, this.swap, this.sink, this.breath, this.ratio, this.light);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, box = const EdgeInsets.fromLTRB(24, 14, 24, 36).inflateRect(Offset.zero & size), eye = Rect.fromCircle(center: Offset(r, r), radius: r * .6);
    final image = Bakery.get(('peep-disc', swap), box, ratio, (c) {
      // A collar on the wood, then the domed stud.
      final collar = PlateShape(Offset.zero & size, corner: r, cut: Cut.round);
      paintShadow(c, collar.at(), lift: 9);
      paintMetal(c, collar, metal: Metal.oldBrass, depth: 5, seed: 31, groove: false);
      final dome = PlateShape(Rect.fromCircle(center: Offset(r, r), radius: r * .8), corner: r * .8, cut: Cut.round);
      c.drawCircle(Offset(r, r + 2), r * .85, Paint()..color = const Color(0xE6140A03)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      paintMetal(c, dome, metal: Metal.brass, depth: 0, seed: 32, groove: false, shine: 1.3);
      paintGlyph(c, Glyph.eye, eye, Craft.engraved);
      if (swap) {
        // A small lead rivet on the collar: tap to swap.
        final at = Offset(r * .36, r * 1.66), stud = PlateShape(Rect.fromCircle(center: at, radius: r * .34), corner: r * .34, cut: Cut.round);
        paintShadow(c, stud.at(), lift: 5);
        paintMetal(c, stud, metal: Metal.lead, depth: 3, bevel: 3.5, seed: 33, groove: false);
        paintGlyph(c, Glyph.swapSeats, Rect.fromCircle(center: at, radius: r * .23), Craft.stamped);
      }
    });
    if (lit) {
      canvas.drawCircle(
        Offset(r, r),
        r * 1.42,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(Offset(r, r), r * 1.42, [Tone.ember.withValues(alpha: .2 + .16 * breath), Tone.ember.withValues(alpha: 0)], const [.35, 1]),
      );
    }
    final squeeze = 1 - .045 * sink;
    canvas.save();
    canvas.translate(r, r);
    canvas.scale(squeeze);
    canvas.translate(-r, -r);
    Bakery.draw(canvas, image, box, light: Color.lerp(light, lit ? const Color(0xFFB9A890) : const Color(0xFF8D857C), lit ? sink.clamp(0, 1) * .5 : .8)!);
    if (lit) {
      final mask = maskOf('peep-eye', box, ratio, (c, p) {
        glyphStamp(Glyph.eye, eye)(c, p);
        glyphStamp(Glyph.eye, eye)(c, Paint()..color = p.color.withValues(alpha: .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      });
      Bakery.draw(canvas, mask, box, opacity: (.55 + .35 * breath + .2 * sink).clamp(0, 1), light: Tone.flame);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.lit != lit || old.swap != swap || old.sink != sink || old.breath != breath || old.light != light || old.ratio != ratio;
}

/// Dark window with a sliding iron shutter. Opens in 120 ms, shuts in 80 ms.
/// What is behind it is built only while it is open, in one dim colour, so the
/// two answers look alike from the other side of the table.
///
/// As a [mirror] it is another thing altogether, for a glance to tell them apart: an
/// oval looking glass with silver wings, in a light of its own.
class PeepBox extends StatefulWidget {
  final bool open;
  final List<(int, Shell)> known;
  final String hint;
  final String? whose;
  final bool mirror;
  final double day;
  const PeepBox({super.key, required this.open, required this.known, required this.hint, this.whose, this.mirror = false, this.day = 0});

  /// What burns behind the shutter. It is read in a second, under a hand that keeps it
  /// from the other side of the table: at night it glows, and it grows with the [day],
  /// which lies on the glass as well.
  static Color glow(double day, {bool mirror = false}) => mirror
      ? Color.lerp(const Color(0xFF6E7D8C), const Color(0xFFC4D3E1), day)!
      : Color.lerp(const Color(0xFF8E774F), const Color(0xFFE3C48C), day)!;

  @override
  State<PeepBox> createState() => _PeepBoxState();
}

class _PeepBoxState extends State<PeepBox> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 120), reverseDuration: const Duration(milliseconds: 80), value: widget.open ? 1 : 0);

  @override
  void didUpdateWidget(PeepBox old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    UiSounds.play(widget.open ? UiCue.shutterOpen : UiCue.shutterClose);
    widget.open ? _c.forward() : _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// It slides out of the way, whatever it is made of. A name gets a line to itself:
  /// it is all there is to be read there.
  Widget _lid(double t) {
    final who = widget.whose, hint = who != null && widget.hint.endsWith(' $who') ? '${widget.hint.substring(0, widget.hint.length - who.length - 1)}\n$who' : widget.hint;
    return Transform.translate(
      offset: Offset(-306 * t, 0),
      child: widget.mirror ? _Glass(hint, still: widget.open) : CustomPaint(painter: _ShutterPainter(hint, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
    );
  }

  @override
  Widget build(BuildContext context) => widget.mirror
      ? CoreSpace(
          pixelRatio: CoreSpace.ratioOf(context),
          light: Color.lerp(CoreSpace.lightOf(context), const Color(0xFFF2F7FF), .72)!,
          child: _box(const _Silver(), 60),
        )
      : _box(const Baked(bakeKey: 'peep-frame', bleed: EdgeInsets.fromLTRB(40, 30, 40, 50), paint: _brass), 7);

  static void _brass(Canvas c, Size s) {
    final outer = PlateShape((Offset.zero & s).inflate(15), corner: 20, cut: Cut.chamfer);
    paintShadow(c, outer.at(), lift: 9);
    paintMetal(c, outer, metal: Metal.oldBrass, depth: 5, seed: 51, groove: false);
    for (final (x, y, t) in [(-3.0, -3.0, .4), (s.width + 3, -3.0, 1.9), (-3.0, s.height + 3, 2.6), (s.width + 3, s.height + 3, 1.1)]) {
      paintScrew(c, Offset(x, y), 6.5, turn: t, metal: Metal.oldBrass);
    }
    final hole = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(7));
    c.drawRRect(hole.shift(const Offset(0, 1.6)), Paint()..color = const Color(0xCCFFE9B8));
    c.drawRRect(hole, Paint()..color = const Color(0xFF070403));
  }

  Widget _box(Widget frame, double corner) => RepaintBoundary(
    child: Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        frame,
        ClipRRect(
          borderRadius: BorderRadius.circular(corner),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeOut.transform(_c.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (t > 0) _Secret(widget.known, widget.whose, PeepBox.glow(widget.day, mirror: widget.mirror)),
                  if (t < 1) _lid(t),
                  // The frame throws a shadow into the window.
                  IgnorePointer(child: CustomPaint(painter: _Reveal())),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// What is on the lid, and where: a sentence in up to two lines, or an order of one
/// word over all of it.
(Label, Offset) _said(String hint, Size s) {
  final order = !hint.contains(' ');
  final l = Label(hint, order ? Face.title(84, spacing: 2) : Face.body(41, weight: 780, height: 1.08), maxWidth: s.width - 36, maxHeight: s.height - 20, maxLines: order ? 1 : 2, align: TextAlign.center);
  return (l, Offset((s.width - l.width) / 2, (s.height - l.height) / 2 - 1));
}

/// The shutter is iron, with the words cut through it and the lamp of the window behind
/// them: with the candles down, letters stamped on lead are only more lead.
class _ShutterPainter extends CustomPainter {
  final String hint;
  final double ratio;
  final Color light;
  _ShutterPainter(this.hint, this.ratio, this.light) : super(repaint: Grit.epoch);

  static void _iron(Canvas c, Size s, String hint) {
    paintMetal(c, PlateShape(Offset.zero & s, corner: 7, cut: Cut.round), metal: Metal.iron, depth: 0, bevel: 4, seed: 52, groove: false);
    final (l, at) = _said(hint, s);
    // The near lip of every cut catches the lamp over the table.
    l.stampAt(at.translate(0, 1.8))(c, Paint()..color = const Color(0x80FFF3E0));
    l.stampAt(at)(c, Paint()..color = const Color(0xFF1B0C03));
  }

  static void _lamp(Canvas c, Size s, String hint) {
    final (l, at) = _said(hint, s);
    final word = l.stampAt(at), area = Offset.zero & s;
    for (final (blur, color) in const [(13.0, Color(0x59FF8A2A)), (3.5, Color(0x99FFA64A))]) {
      word(c, Paint()..color = color..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
    }
    c.saveLayer(area, Paint());
    word(c, Paint()..shader = ui.Gradient.radial(area.center, s.width * .5, const [Color(0xFFFFF7E0), Color(0xFFFFE0A6), Color(0xFFFFBE6A)], const [0, .5, 1]));
    // The thickness of the iron, over every stroke.
    c.saveLayer(area, Paint()..blendMode = BlendMode.srcATop);
    c.drawRect(area, Paint()..color = const Color(0xB38A3F0C));
    c.saveLayer(area, Paint()..blendMode = BlendMode.dstOut);
    c.translate(0, 2);
    word(c, Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, .6));
    c.restore();
    c.restore();
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(4);
    Bakery.draw(canvas, Bakery.get(('peep-shutter', hint), box, ratio, (c) => _iron(c, size, hint)), box, light: light);
    Bakery.draw(canvas, Bakery.get(('peep-lamp', hint), box, ratio, (c) => _lamp(c, size, hint)), box);
  }

  @override
  bool shouldRepaint(_ShutterPainter old) => old.hint != hint || old.ratio != ratio || old.light != light;
}

/// The looking glass: old silver, foxed along the edge, with a light that runs over it
/// now and then.
class _Glass extends StatelessWidget {
  final String hint;

  /// Out of the way, or on its way out.
  final bool still;
  const _Glass(this.hint, {required this.still});

  @override
  Widget build(BuildContext context) => SweepClock(
    enabled: !still,
    every: const Duration(milliseconds: 2400),
    builder: (context, sweep) => CustomPaint(foregroundPainter: _Glint(sweep), child: Baked(bakeKey: ('peep-glass', hint), bleed: const EdgeInsets.all(4), paint: _paint)),
  );

  void _paint(Canvas c, Size s) {
    final r = Offset.zero & s, glass = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(60)));
    c.save();
    c.clipPath(glass);
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(const Offset(40, -30), const Offset(250, 150), const [Color(0xFFDCE7F1), Color(0xFFFFFFFF), Color(0xFFC6D5E3), Color(0xFFE9F2FA), Color(0xFFFFFFFF), Color(0xFFBCCCDC)], const [0, .22, .27, .6, .74, .8]));
    c.drawPath(glass, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = const Color(0x99394B60)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    c.saveLayer(r, Paint()..blendMode = BlendMode.multiply);
    c.drawPath(glass, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 46
      ..color = const Color(0xFF6E6350)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    c.drawRect(r, grit(Grit.wear, BlendMode.dstIn, 1, sx: .5, at: const Offset(20, 9)));
    c.restore();
    c.restore();
    final (l, at) = _said(hint, s);
    l.stampAt(at.translate(0, 1.6))(c, Paint()..color = const Color(0xD9FFFFFF));
    l.stampAt(at)(c, Paint()..color = const Color(0xFF071225));
  }
}

class _Glint extends CustomPainter {
  final ValueNotifier<double> sweep;
  _Glint(this.sweep) : super(repaint: sweep);

  @override
  void paint(Canvas canvas, Size s) {
    if (sweep.value < 0) return;
    paintSweep(canvas, Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(60))), Offset.zero & s, sweep.value, const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_Glint old) => old.sweep != sweep;
}

/// Silver round the looking glass, with a scroll and a fan on either side, and a cold
/// shine that comes and goes.
class _Silver extends StatelessWidget {
  const _Silver();

  static const _metal = Metal(Color(0xFFFFFFFF), Color(0xFFE6EEF6), Color(0xFFAFBFCE), Color(0xFF62748A), Color(0xFF202C3B), Color(0xFF17202C), rolled: false);
  static const _bleed = EdgeInsets.fromLTRB(200, 100, 200, 110);

  @override
  Widget build(BuildContext context) => Breath(
    period: const Duration(milliseconds: 2400),
    builder: (context, v, frame) => CustomPaint(painter: _Moon(v, CoreSpace.ratioOf(context)), child: frame),
    child: Baked(bakeKey: 'peep-mirror', bleed: _bleed, paint: _paint),
  );

  /// The outline of what is silver, round a glass of 300 x 120.
  static Path _wings() {
    final all = Path();
    void add(Path p) {
      for (final m in [Matrix4.identity(), Matrix4.diagonal3Values(-1, 1, 1)..setTranslationRaw(300, 0, 0)]) {
        all.addPath(p.transform(m.storage), Offset.zero);
      }
    }

    // A fan of five leaves between two scrolls.
    for (final (turn, long) in const [(-.86, 58.0), (.86, 58.0), (-.44, 74.0), (.44, 74.0), (0.0, 86.0)]) {
      add(
        (Path()
              ..moveTo(0, -9)
              ..cubicTo(long * .4, -17, long * .86, -17, long, 0)
              ..cubicTo(long * .86, 17, long * .4, 17, 0, 9)
              ..close())
            .transform((Matrix4.translationValues(312, 60, 0)..rotateZ(turn)).storage),
      );
    }
    for (final up in const [true, false]) {
      final way = <Offset>[
        for (var i = 0; i <= 14; i++) _bend(const Offset(296, 2), const Offset(324, -30), const Offset(386, -34), const Offset(398, -2), i / 14),
        for (var i = 1; i <= 26; i++)
          () {
            final a = i / 26 * 2.6 * math.pi, r = 21 - 15.5 * i / 26;
            return Offset(377 + math.cos(a) * r, -2 + math.sin(a) * r);
          }(),
      ];
      add(penLine([for (final p in way) up ? p : Offset(p.dx, 120 - p.dy)], 19));
    }
    return all;
  }

  static Offset _bend(Offset a, Offset b, Offset c, Offset d, double t) {
    final u = 1 - t;
    return a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t);
  }

  static void _paint(Canvas c, Size s) {
    final r = Offset.zero & s, rim = PlateShape(const EdgeInsets.symmetric(horizontal: 25, vertical: 17).inflateRect(r), corner: 77, cut: Cut.round);
    paintCast(c, _wings(), metal: _metal, depth: 5, bevel: 3.4, lift: 9, shine: 1.2, tarnish: .7, seed: 7);
    paintShadow(c, rim.at(), lift: 9);
    paintMetal(c, rim, metal: _metal, depth: 5, bevel: 5, seed: 57, groove: false, tarnish: .55, shine: 1.4);
    // A string of pearls all the way round.
    for (final m in rim.at(9).computeMetrics()) {
      final n = (m.length / 13.4).round();
      for (var i = 0; i < n; i++) {
        final at = m.getTangentForOffset(m.length * i / n)!.position;
        c.drawCircle(at.translate(0, 1.6), 5.6, Paint()..color = const Color(0xB3101824));
        c.drawCircle(at, 4.8, Paint()..shader = ui.Gradient.radial(at.translate(-1.4, -1.9), 6.4, const [Color(0xFFFFFFFF), Color(0xFFC3D0DD), Color(0xFF5E7084)], const [0, .45, 1]));
      }
    }
    final hole = RRect.fromRectAndRadius(r, const Radius.circular(60));
    c.drawRRect(hole.shift(const Offset(0, 1.6)), Paint()..color = const Color(0xE6FFFFFF));
    c.drawRRect(hole, Paint()..color = const Color(0xFF04060A));
  }
}

/// The shine round the silver.
class _Moon extends CustomPainter {
  final double v, ratio;
  _Moon(this.v, this.ratio);

  @override
  void paint(Canvas canvas, Size size) {
    final box = _Silver._bleed.inflateRect(Offset.zero & size);
    final halo = maskOf('peep-moon', box, ratio * .4, (c, p) {
      final all = _Silver._wings()..addRRect(RRect.fromRectAndRadius(const EdgeInsets.symmetric(horizontal: 25, vertical: 17).inflateRect(Offset.zero & size), const Radius.circular(77)));
      for (final (blur, a) in const [(26.0, .7), (9.0, .8)]) {
        c.drawPath(all, Paint()..color = p.color.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
    });
    Bakery.draw(canvas, halo, box, opacity: .5 + .38 * v, light: const Color(0xFF9CC4FF));
  }

  @override
  bool shouldRepaint(_Moon old) => old.v != v || old.ratio != ratio;
}

class _Reveal extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) => canvas.drawRect(
    Rect.fromLTWH(0, 0, s.width, 16),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 16), const [Color(0xB3000000), Color(0x00000000)]),
  );
  @override
  bool shouldRepaint(_Reveal old) => false;
}

/// One or two shells in words; more of them as numbered signs, big enough for a
/// glance under the hand. All in the same dull glow: a colour would tell the
/// whole table.
class _Secret extends StatelessWidget {
  final List<(int, Shell)> known;
  final String? whose;
  final Color glow;
  const _Secret(this.known, this.whose, this.glow);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF070403),
    child: known.length > 2
        ? CustomPaint(painter: _Signs(known, glow), size: Size.infinite)
        : Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (whose case final name?) Text(name, maxLines: 1, style: Face.body(36, weight: 760, height: 1.1, color: glow)),
                for (final s in peekLines(known)) Text(s, maxLines: 1, style: Face.title(known.length == 1 ? 60 : 52, color: glow)),
              ],
            ),
          ),
  );
}

class _Signs extends CustomPainter {
  final List<(int, Shell)> known;
  final Color glow;
  _Signs(this.known, this.glow);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = glow, n = known.length, rows = n > 3 ? 2 : 1, columns = (n / rows).ceil();
    final cell = Size((s.width - 12) / columns, (s.height - 8) / rows), high = rows == 1 ? 70.0 : 46.0;
    // A hairline between columns: each number belongs to the shell on its right.
    for (var i = 1; i < columns; i++) {
      canvas.drawRect(Rect.fromCenter(center: Offset(6 + cell.width * i, s.height / 2), width: 2, height: s.height - 30), Paint()..color = glow.withValues(alpha: .5));
    }
    for (final (i, (at, shell)) in known.indexed) {
      final mid = Offset(6 + cell.width * (i % columns + .5), 4 + cell.height * (i ~/ columns + .5));
      final l = Label('$at', Face.title(rows == 1 ? 52 : 42)), wide = l.width + 4 + high * .54;
      l.stampAt(l.centredOn(Offset(mid.dx - wide / 2 + l.width / 2, mid.dy)))(canvas, p);
      glyphStamp(shell == Shell.live ? Glyph.shellLive : Glyph.shellBlank, Rect.fromCenter(center: Offset(mid.dx + wide / 2 - high * .27, mid.dy), width: high, height: high))(canvas, p);
    }
  }

  @override
  bool shouldRepaint(_Signs old) => old.known != known || old.glow != glow;
}
