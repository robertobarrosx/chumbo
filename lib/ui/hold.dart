import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'core_space.dart';
import 'icons.dart';
import 'lettering.dart';
import 'motion.dart';
import 'sounds.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'worked.dart';

/// One finger owns a hold; the rest are ignored until it leaves. A slip of more
/// than [slip] core pixels counts as letting go. Works on raw pointers so it
/// never competes in a gesture arena.
///
/// This is the only memory of the touch. Whatever looks pressed reads it from
/// [builder]: a copy kept elsewhere can outlive the finger.
class HoldArea extends StatefulWidget {
  static const slipLimit = 140.0;

  /// Switched off under a finger, nothing is held any more; back on, it takes a
  /// new finger even if the old one still rests there.
  final bool enabled;
  final double slip;
  final void Function(Offset at) onStart;

  /// The finger is gone: lifted, slipped away or taken by the system. Follows
  /// every [onStart] exactly once, also when the area was switched off or taken
  /// away in the meantime.
  final VoidCallback onCancel;

  /// Whether a touch at this point counts (null = the whole box).
  final bool Function(Offset at)? accepts;

  /// [held] is where the finger landed, null while nothing is held.
  final Widget Function(BuildContext context, Offset? held) builder;
  const HoldArea({super.key, this.enabled = true, this.slip = slipLimit, required this.onStart, required this.onCancel, this.accepts, required this.builder});

  @override
  State<HoldArea> createState() => _HoldAreaState();
}

class _HoldAreaState extends State<HoldArea> {
  int? _finger;
  Offset _from = Offset.zero;

  /// The area was switched off under this finger: it only has to be seen off.
  bool _spent = false;

  @override
  void didUpdateWidget(HoldArea old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) _spent = true;
  }

  void _down(PointerDownEvent e) {
    if (!widget.enabled || (_finger != null && !_spent) || !(widget.accepts?.call(e.localPosition) ?? true)) return;
    _end();
    setState(() {
      _finger = e.pointer;
      _from = e.localPosition;
      _spent = false;
    });
    UiSounds.play(UiCue.press);
    widget.onStart(e.localPosition);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer == _finger && (e.localPosition - _from).distance > widget.slip) _end();
  }

  void _up(PointerEvent e) {
    if (e.pointer == _finger) _end();
  }

  /// A finger that is already down keeps reporting here even after the area has
  /// left the screen, so its owner always hears of it.
  void _end() {
    if (_finger == null) return;
    _finger = null;
    if (mounted) setState(() {});
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.builder(context, _finger == null || _spent ? null : _from),
  );
}

/// What a pad is made of.
enum PadTone {
  brass,
  lead,

  /// Blood-red enamel: harm, no way back.
  wax,

  /// Tarnished brass: quiet, secondary.
  old;

  Metal get metal => switch (this) {
    brass => Metal.brass,
    lead => Metal.lead,
    wax => Metal.enamel,
    old => Metal.oldBrass,
  };

  Craft get craft => this == lead ? Craft.stamped : Craft.engraved;

  /// Letter colour; null lets the craft choose its own dark enamel.
  Color? get letter => this == wax ? const Color(0xFFFBEBCB) : null;
}

/// A slab of worked metal that sinks, heats up and glints. Everything static is
/// baked: per frame it costs two or three textured quads and a few strokes.
class PadFace extends StatelessWidget {
  /// Names shape and marks for the bake cache.
  final Object id;
  final Outline Function(Size size) shape;
  final Metal metal;
  final int seed;
  final double depth;
  final bool groove;

  /// Carves labels and ornaments (bake-time), and the same marks as a flat
  /// stamp so they can glow.
  final void Function(Canvas c, Size s)? marks;
  final void Function(Canvas c, Size s, Paint p)? glow;

  /// 0 = raised, 1 = fully pressed; may overshoot a little.
  final double sink;

  /// Hold progress, 0..1. The heat runs along the rim towards [toward].
  final double heat;
  final AxisDirection toward;

  /// Out of use; [aside] only steps back while its neighbour is being held.
  final bool dim, aside;
  final ValueListenable<double>? sweep;

  /// Applied to each quad, so fading a pad never needs a layer.
  final double opacity;
  final double lift;

  const PadFace({
    super.key,
    required this.id,
    required this.shape,
    this.metal = Metal.brass,
    this.seed = 1,
    this.depth = 10,
    this.groove = true,
    this.marks,
    this.glow,
    this.sink = 0,
    this.heat = 0,
    this.toward = AxisDirection.up,
    this.dim = false,
    this.aside = false,
    this.sweep,
    this.opacity = 1,
    this.lift = 16,
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: dim ? 1 : aside ? .4 : 0),
    duration: Pace.quick,
    builder: (context, d, _) => CustomPaint(
      painter: _PadPainter(this, CoreSpace.ratioOf(context), Color.lerp(CoreSpace.lightOf(context), lit(const Color(0xFF6A625C), CoreSpace.lightOf(context)), d)!),
      size: Size.infinite,
    ),
  );
}

class _PadPainter extends CustomPainter {
  final PadFace w;
  final double ratio;
  final Color light;
  _PadPainter(this.w, this.ratio, this.light) : super(repaint: w.sweep);

  /// Rim halves from the far side to the point the heat runs to.
  static final _rims = <Object, (Path, List<Path Function(double)>)>{};

  (Path, List<Path Function(double)>) _rim(Size size) => _rims[(w.id, size, w.toward)] ??= () {
    final shape = w.shape(size), path = shape.at(5), metric = path.computeMetrics().first, r = shape.rect;
    final goal = switch (w.toward) {
      AxisDirection.up => Offset(r.center.dx, r.top),
      AxisDirection.down => Offset(r.center.dx, r.bottom),
      AxisDirection.left => Offset(r.left, r.center.dy),
      AxisDirection.right => Offset(r.right, r.center.dy),
    };
    final start = r.center * 2 - goal, len = metric.length;
    double nearest(Offset o) {
      var best = 0.0, bestD = double.infinity;
      for (var i = 0; i < 400; i++) {
        final at = len * i / 400, d = (metric.getTangentForOffset(at)!.position - o).distanceSquared;
        if (d < bestD) (best, bestD) = (at, d);
      }
      return best;
    }

    final a = nearest(start), b = nearest(goal), fwd = (b - a) % len, back = len - fwd;
    Path piece(double from, double run) {
      // Runs may cross the seam of the contour.
      final f = from % len, p = Path()..addPath(metric.extractPath(f, math.min(len, f + run)), Offset.zero);
      if (f + run > len) p.addPath(metric.extractPath(0, f + run - len), Offset.zero);
      return p;
    }

    return (path, [(t) => piece(a, fwd * t), (t) => piece(a - back * t, back * t)]);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Everything it may ever show is baked the first time, seen or not: a pad
    // waits for its turn faded out, and must not stall when it comes in, nor
    // under the finger that heats it up.
    final sink = w.sink.clamp(-.4, 1.3), depth = w.depth, dy = sink * depth * .78, whole = w.shape(size).rect, glow = w.glow;
    final shadowBox = const EdgeInsets.fromLTRB(34, 10, 34, 54).inflateRect(whole), box = EdgeInsets.fromLTRB(4, 4, 4, depth + 4).inflateRect(whole);
    final shadow = Bakery.get(('pad-shadow', w.id), shadowBox, ratio * .5, (c) => paintShadow(c, w.shape(size).at(), lift: w.lift));
    final face = Bakery.get(('pad', w.id, w.metal, w.seed, depth), box, ratio, (c) {
      paintMetal(c, w.shape(size), metal: w.metal, seed: w.seed, depth: depth, groove: w.groove);
      w.marks?.call(c, size);
    });
    final mask = glow == null ? null : maskOf(('pad', w.id), box, ratio, (c, p) => glow(c, size, p));
    if (w.opacity <= .01) return;
    Bakery.draw(canvas, shadow, shadowBox, opacity: (1 - .5 * sink).clamp(.3, 1) * w.opacity);

    canvas.save();
    // The top sinks; the foot of the plate stays where it was screwed.
    canvas.clipRect(Rect.fromLTRB(box.left - 20, box.top - 20, box.right + 20, box.bottom));
    final shiver = w.heat > .45 ? math.sin(w.heat * 170) * 2.2 * (w.heat - .45) : 0.0;
    canvas.translate(shiver, dy);
    final heat = w.heat.clamp(0.0, 1.0);
    // Dark letters on bright metal catch fire at once and the slab steps back
    // into the shade; halfway between the two nobody could read them. Enamel
    // has pale letters already: they only need the red to stay down.
    final pale = w.metal == Metal.enamel, caught = Curves.easeOut.transform(math.min(1, heat / .16));
    Bakery.draw(canvas, face, box, light: heat > 0 ? Color.lerp(light, lit(pale ? const Color(0xFFC9BDB4) : const Color(0xFF6F5F56), light), caught)! : light, opacity: w.opacity);

    if (heat > 0) {
      final (path, halves) = _rim(size);
      final hot = heatColor(heat);
      canvas.drawPath(path, Paint()..color = Tone.ember.withValues(alpha: .2 * heat)..blendMode = BlendMode.plus);
      if (mask != null) {
        final ember = pale ? const Color(0xFFFFC98C) : const Color(0xFFFF9A4D);
        Bakery.draw(canvas, mask, box, opacity: (pale ? Curves.easeIn.transform(heat) : caught) * w.opacity, light: Color.lerp(ember, const Color(0xFFFFF2C8), heat)!);
      }
      for (final half in halves) {
        final p = half(heat);
        for (final (width, alpha, color) in [(20.0, .22, Tone.ember), (10.0, .55, hot), (4.0, 1.0, Color.lerp(hot, const Color(0xFFFFF6D8), .6)!)]) {
          canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = width
              ..color = color.withValues(alpha: alpha * w.opacity)
              ..blendMode = BlendMode.plus,
          );
        }
      }
    }

    final s = w.sweep?.value ?? -1;
    if (s >= 0) paintSweep(canvas, w.shape(size).at(7), Offset.zero & size, s, light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PadPainter old) => old.w.id != w.id || old.w.sink != w.sink || old.w.heat != w.heat || old.w.opacity != w.opacity || old.light != light || old.ratio != ratio || old.w.metal != w.metal;
}

/// A band of lamplight crossing a polished face; [t] runs 0..1.
void paintSweep(Canvas canvas, Path face, Rect r, double t, [Color light = const Color(0xFFFFFFFF)]) {
  final band = math.max(90.0, r.height * .9), x = r.left - band * 1.5 + (r.width + band * 3) * Curves.easeInOut.transform(t);
  Color c(double a) => lit(Tone.brassSpec, light).withValues(alpha: a);
  canvas.drawPath(
    face,
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.linear(Offset(x - band, r.top), Offset(x + band * .6, r.top + band * .8), [c(0), c(.1), c(.42), c(.12), c(0)], const [0, .35, .5, .62, 1]),
  );
}

/// The generic heavy pad: hold it until the rim has gone all the way round.
/// Sizes itself to the box it is given.
class HoldPad extends StatelessWidget {
  final String label;
  final String? detail;
  final Glyph? glyph;
  final PadTone tone;

  /// Fed by the owner of the clock, 0..1.
  final double progress;
  final bool enabled;
  final VoidCallback onStart, onCancel;
  const HoldPad({super.key, required this.label, this.detail, this.glyph, this.tone = PadTone.brass, this.progress = 0, this.enabled = true, required this.onStart, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final w = this;
    void layout(Canvas c, Size s, void Function(Label l, Offset at, bool small) text, void Function(Glyph g, Rect r) icon) {
      final has = w.detail != null, pad = s.height * .2 + 18, gw = w.glyph == null ? 0.0 : s.height * .56;
      final room = s.width - pad * 2 - (gw > 0 ? gw + 18 : 0), size = math.min(s.height * (has ? .46 : .54), 92.0);
      var title = Label(w.label, Face.title(size), maxWidth: room), drop = title.capMiddle;
      if (!has && title.scale < .8 && w.label.contains(' ')) {
        final two = Label(w.label, Face.title(size), maxWidth: room + 20, maxHeight: s.height * .84, maxLines: 2, align: TextAlign.center);
        if (two.scale > title.scale * 1.15) (title, drop) = (two, two.capMiddle + two.cap / 2);
      }
      final x0 = (s.width - title.width - (gw > 0 ? gw + 18 : 0)) / 2, mid = s.height * (has ? .37 : .5);
      if (gw > 0) icon(w.glyph!, Rect.fromLTWH(x0, s.height * .5 - gw / 2, gw, gw));
      text(title, Offset(x0 + (gw > 0 ? gw + 18 : 0), mid - drop), false);
      if (has) {
        final d = Label(w.detail!, Face.body(34.5, weight: 680), maxWidth: s.width - pad * 2);
        text(d, Offset((s.width - d.width) / 2, s.height * .73 - d.height / 2), true);
      }
    }

    return Semantics(
      button: true,
      enabled: w.enabled,
      label: w.label,
      child: HoldArea(
        enabled: w.enabled,
        onStart: (_) => w.onStart(),
        onCancel: w.onCancel,
        builder: (context, held) => Springy(
          target: held == null ? 0 : 1,
          builder: (context, sink, _) => PadFace(
            id: ('hold', w.label, w.detail, w.glyph, w.tone),
            shape: (s) => PlateShape(Offset.zero & s, corner: math.min(26, s.height * .17), cut: w.tone == PadTone.lead ? Cut.chamfer : Cut.scoop),
            metal: w.tone.metal,
            seed: w.label.length * 7 + w.tone.index,
            sink: sink,
            heat: w.progress,
            dim: !w.enabled,
            marks: (c, s) => layout(c, s, (l, at, small) => l.paint(c, at, w.tone.craft, color: w.tone.letter), (g, r) => paintGlyph(c, g, r, w.tone.craft, color: w.tone.letter)),
            glow: (c, s, p) => layout(c, s, (l, at, small) => l.stampAt(at)(c, p), (g, r) => glyphStamp(g, r)(c, p)),
          ),
        ),
      ),
    );
  }
}
