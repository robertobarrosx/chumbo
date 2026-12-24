import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../../game/rules.dart' show Shell;
import '../bakery.dart';
import '../core_space.dart';
import '../hold.dart';
import '../icons.dart';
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
                          child: PeepBox(open: open, known: known, hint: hint, whose: whose),
                        ),
                      ),
                    ),
                    Positioned.fill(child: PeepDisc(lit: known.isNotEmpty, held: held != null, enabled: enabled, canSwap: canSwap)),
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
  const PeepDisc({super.key, required this.lit, this.held = false, this.enabled = true, this.canSwap = false});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: Rotulo.espiar,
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

/// Dark window with a sliding lead shutter. Opens in 120 ms, shuts in 80 ms.
/// What is behind it is built only while it is open, in one dim colour, so the
/// two answers look alike from the other side of the table.
class PeepBox extends StatefulWidget {
  final bool open;
  final List<(int, Shell)> known;
  final String hint;
  final String? whose;
  const PeepBox({super.key, required this.open, required this.known, required this.hint, this.whose});

  /// About 40% brightness: enough under a hand, not across a table.
  static const glow = Color(0xFF6B583B);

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

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Baked(
          bakeKey: 'peep-frame',
          bleed: const EdgeInsets.fromLTRB(40, 30, 40, 50),
          paint: (c, s) {
            final outer = PlateShape((Offset.zero & s).inflate(15), corner: 20, cut: Cut.chamfer);
            paintShadow(c, outer.at(), lift: 9);
            paintMetal(c, outer, metal: Metal.oldBrass, depth: 5, seed: 51, groove: false);
            for (final (x, y, t) in [(-3.0, -3.0, .4), (s.width + 3, -3.0, 1.9), (-3.0, s.height + 3, 2.6), (s.width + 3, s.height + 3, 1.1)]) {
              paintScrew(c, Offset(x, y), 6.5, turn: t, metal: Metal.oldBrass);
            }
            final hole = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(7));
            c.drawRRect(hole.shift(const Offset(0, 1.6)), Paint()..color = const Color(0xCCFFE9B8));
            c.drawRRect(hole, Paint()..color = const Color(0xFF070403));
          },
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeOut.transform(_c.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (t > 0) _Secret(widget.known, widget.whose),
                  if (t < 1)
                    Transform.translate(
                      offset: Offset(-306 * t, 0),
                      child: Baked(
                        bakeKey: ('peep-shutter', widget.hint),
                        bleed: const EdgeInsets.all(4),
                        paint: (c, s) {
                          paintMetal(c, PlateShape(Offset.zero & s, corner: 7, cut: Cut.round), metal: Metal.lead, depth: 0, bevel: 4, seed: 52, groove: false);
                          final order = !widget.hint.contains(' ');
                          final l = Label(widget.hint, order ? Face.title(84, spacing: 2) : Face.body(41, weight: 780, height: 1.08), maxWidth: s.width - 36, maxHeight: s.height - 20, maxLines: order ? 1 : 2, align: TextAlign.center);
                          l.paint(c, Offset((s.width - l.width) / 2, (s.height - l.height) / 2 - 1), Craft.stamped);
                        },
                      ),
                    ),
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
  const _Secret(this.known, this.whose);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF070403),
    child: known.length > 2
        ? CustomPaint(painter: _Signs(known), size: Size.infinite)
        : Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (whose case final name?) Text(name, maxLines: 1, style: Face.body(36, weight: 760, height: 1.1, color: PeepBox.glow)),
                for (final s in peekLines(known)) Text(s, maxLines: 1, style: Face.title(known.length == 1 ? 60 : 52, color: PeepBox.glow)),
              ],
            ),
          ),
  );
}

class _Signs extends CustomPainter {
  final List<(int, Shell)> known;
  _Signs(this.known);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = PeepBox.glow, n = known.length, rows = n > 3 ? 2 : 1, columns = (n / rows).ceil();
    final cell = Size((s.width - 12) / columns, (s.height - 8) / rows), high = rows == 1 ? 70.0 : 46.0;
    // A hairline between columns: each number belongs to the shell on its right.
    for (var i = 1; i < columns; i++) {
      canvas.drawRect(Rect.fromCenter(center: Offset(6 + cell.width * i, s.height / 2), width: 2, height: s.height - 30), Paint()..color = PeepBox.glow.withValues(alpha: .5));
    }
    for (final (i, (at, shell)) in known.indexed) {
      final mid = Offset(6 + cell.width * (i % columns + .5), 4 + cell.height * (i ~/ columns + .5));
      final l = Label('$at', Face.title(rows == 1 ? 52 : 42)), wide = l.width + 4 + high * .54;
      l.stampAt(l.centredOn(Offset(mid.dx - wide / 2 + l.width / 2, mid.dy)))(canvas, p);
      glyphStamp(shell == Shell.live ? Glyph.shellLive : Glyph.shellBlank, Rect.fromCenter(center: Offset(mid.dx + wide / 2 - high * .27, mid.dy), width: high, height: high))(canvas, p);
    }
  }

  @override
  bool shouldRepaint(_Signs old) => old.known != known;
}
