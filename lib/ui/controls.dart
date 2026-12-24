import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'core_space.dart';
import 'grit.dart';
import 'icons.dart';
import 'lettering.dart';
import 'motion.dart';
import 'sounds.dart';
import 'surfaces.dart';
import 'theme.dart';

/// On/off as a door bolt sliding in its keeper: 216 x 104. The words are cut in
/// the plate under the bolt, so the state is read, not guessed from a colour.
class BoltSwitch extends StatelessWidget {
  static const size = Size(216, 104);
  final bool value;
  final String label, on, off;
  final ValueChanged<bool> onChanged;
  const BoltSwitch({super.key, required this.value, required this.label, required this.onChanged, this.on = 'SIM', this.off = 'NÃO'});

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => UiSounds.play(UiCue.press, .6),
      onTap: () {
        UiSounds.play(value ? UiCue.boltOff : UiCue.boltOn);
        onChanged(!value);
      },
      child: SizedBox.fromSize(
        size: size,
        child: RepaintBoundary(
          child: Springy(
            target: value ? 1 : 0,
            builder: (context, t, _) => CustomPaint(painter: _BoltPainter(t, on, off, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
          ),
        ),
      ),
    ),
  );
}

class _BoltPainter extends CustomPainter {
  final double t, ratio;
  final String on, off;
  final Color light;
  _BoltPainter(this.t, this.on, this.off, this.ratio, this.light);

  static const _slot = Rect.fromLTWH(16, 18, 184, 64), _knobW = 88.0;

  @override
  void paint(Canvas canvas, Size size) {
    final r = const Rect.fromLTWH(0, 0, 216, 100), box = const EdgeInsets.fromLTRB(20, 10, 20, 30).inflateRect(r);
    final body = Bakery.get(('bolt', on, off), box, ratio, (c) {
      final shape = PlateShape(r, corner: 20, cut: Cut.chamfer);
      paintShadow(c, shape.at(), lift: 9);
      paintMetal(c, shape, metal: Metal.iron, seed: 8, depth: 5, bevel: 4, groove: false);
      final slot = RRect.fromRectAndRadius(_slot, const Radius.circular(10));
      c.drawRRect(slot.shift(const Offset(0, 2)), Paint()..color = const Color(0x99D7DCDD));
      c.save();
      c.clipRRect(slot);
      // The lit half is warm: you see it when the bolt has slid away.
      c.drawRect(Rect.fromLTRB(_slot.left, _slot.top, _slot.center.dx, _slot.bottom), Paint()..color = const Color(0xFF9A3412));
      c.drawRect(Rect.fromLTRB(_slot.left, _slot.top, _slot.center.dx, _slot.bottom), Paint()..shader = ui.Gradient.radial(Offset(_slot.left + 46, _slot.center.dy), 60, const [Color(0xFFE87722), Color(0x00E87722)]));
      c.drawRect(Rect.fromLTRB(_slot.center.dx, _slot.top, _slot.right, _slot.bottom), Paint()..color = const Color(0xFF14110F));
      c.drawRect(_slot, grit(Grit.grain, BlendMode.overlay, .6, sx: .6));
      c.drawRRect(slot.shift(const Offset(0, -4)), Paint()..style = PaintingStyle.stroke..strokeWidth = 16..color = const Color(0xD9040202)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.restore();
      final yes = Label(on, Face.title(42), maxWidth: 74), no = Label(off, Face.title(42), maxWidth: 74);
      yes.paint(c, yes.centredOn(Offset(_slot.left + 46, _slot.center.dy)), Craft.engraved, color: const Color(0xFFFFF0C8));
      no.paint(c, no.centredOn(Offset(_slot.right - 46, _slot.center.dy)), Craft.engraved, color: const Color(0xFFC9BDA6));
    });
    Bakery.draw(canvas, body, box, light: light);

    final x = ui.lerpDouble(_slot.left + 1, _slot.right - _knobW - 1, t)!;
    const k = Rect.fromLTWH(0, 0, _knobW, 76), kBox = Rect.fromLTRB(-14, -10, _knobW + 14, 76 + 28);
    final knob = Bakery.get('bolt-knob', kBox, ratio, (c) {
      final shape = PlateShape(k, corner: 13);
      paintShadow(c, shape.at(), lift: 8);
      paintMetal(c, shape, seed: 15, depth: 6, bevel: 5, groove: false, tarnish: .5);
      for (final dx in const [-15.0, 0.0, 15.0]) {
        final g = Rect.fromCenter(center: k.center.translate(dx, 0), width: 5, height: 42);
        c.drawRRect(RRect.fromRectAndRadius(g.shift(const Offset(0, 1.6)), const Radius.circular(2)), Paint()..color = const Color(0xCCFFF2CC));
        c.drawRRect(RRect.fromRectAndRadius(g, const Radius.circular(2)), Paint()..color = const Color(0xE63A2008));
      }
    });
    Bakery.draw(canvas, knob, kBox.shift(Offset(x, _slot.top - 7)), light: light);
  }

  @override
  bool shouldRepaint(_BoltPainter old) => old.t != t || old.on != on || old.off != off || old.light != light || old.ratio != ratio;
}

/// One option of a [SortPicker].
class Sort<T> {
  final T value;
  final String label;
  final Glyph? glyph;
  const Sort(this.value, this.label, {this.glyph});
}

/// Two or three pieces of lead type in a tray; the chosen one turns to brass,
/// glows and is pushed down, the others stand proud.
class SortPicker<T> extends StatelessWidget {
  final List<Sort<T>> sorts;
  final T value;
  final String label;
  final ValueChanged<T> onChanged;
  final double height;
  const SortPicker({super.key, required this.sorts, required this.value, required this.label, required this.onChanged, this.height = 150});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: SizedBox(
      height: height,
      child: Baked(
        bakeKey: ('sort-tray', sorts.length),
        bleed: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        paint: (c, s) {
          final r = Offset.zero & s, tray = RRect.fromRectAndRadius(r, const Radius.circular(14));
          c.drawRRect(tray.shift(const Offset(0, 2.5)), Paint()..color = const Color(0x66FFD9A0));
          c.drawRRect(tray, Paint()..color = const Color(0xFF140B06));
          c.save();
          c.clipRRect(tray);
          c.drawRect(r, grit(Grit.figure, BlendMode.overlay, .5, sx: 2, sy: .5));
          c.drawRRect(tray.shift(const Offset(0, -5)), Paint()..style = PaintingStyle.stroke..strokeWidth = 22..color = const Color(0xE6000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
          c.restore();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 14),
          child: Row(
            spacing: 6,
            children: [for (final (i, s) in sorts.indexed) Expanded(child: _Piece(sort: s, chosen: s.value == value, seed: i, onTap: () => onChanged(s.value)))],
          ),
        ),
      ),
    ),
  );
}

class _Piece extends StatelessWidget {
  final Sort<dynamic> sort;
  final bool chosen;
  final int seed;
  final VoidCallback onTap;
  const _Piece({required this.sort, required this.chosen, required this.seed, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    label: sort.label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => UiSounds.play(UiCue.press, .6),
      onTap: () {
        if (chosen) return;
        UiSounds.play(UiCue.sort);
        onTap();
      },
      child: Springy(
        target: chosen ? 1 : 0,
        builder: (context, t, _) => CustomPaint(painter: _PiecePainter(sort.label, sort.glyph, seed, t, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)), size: Size.infinite),
      ),
    ),
  );
}

class _PiecePainter extends CustomPainter {
  final String label;
  final Glyph? glyph;
  final int seed;
  final double t, ratio;
  final Color light;
  _PiecePainter(this.label, this.glyph, this.seed, this.t, this.ratio, this.light);

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(5), on = t.clamp(0.0, 1.0);
    ui.Image face(bool lit) => Bakery.get(('sort', label, glyph, seed, lit), box, ratio, (c) {
      final shape = PlateShape(Offset.zero & size, corner: 10, cut: Cut.chamfer);
      paintMetal(c, shape, metal: lit ? Metal.brass : Metal.lead, seed: 50 + seed, depth: lit ? 1 : 7, bevel: 5, groove: false, tarnish: lit ? .5 : .3);
      final g = glyph, gs = g == null ? 0.0 : math.min(size.height * .56, 70.0), gap = g == null ? 0.0 : 16.0;
      final l = Label(label, Face.body(37, weight: 760, height: 1.05), maxWidth: size.width - 36 - gs - gap, maxHeight: size.height - 18, maxLines: 2, align: TextAlign.center);
      final x = (size.width - l.width - gs - gap) / 2, y = size.height / 2, craft = lit ? Craft.engraved : Craft.stamped;
      if (g != null) paintGlyph(c, g, Rect.fromLTWH(x, y - gs / 2, gs, gs), craft);
      l.paint(c, Offset(x + gs + gap, y - l.height / 2), craft);
    });
    canvas.save();
    canvas.translate(0, 6 * t);
    if (on < 1) Bakery.draw(canvas, face(false), box, light: light);
    if (on > 0) {
      Bakery.draw(canvas, face(true), box, light: light, opacity: on);
      canvas.drawRRect(
        RRect.fromRectAndRadius((Offset.zero & size).deflate(3), const Radius.circular(9)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..blendMode = BlendMode.plus
          ..color = Tone.ember.withValues(alpha: .5 * on),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PiecePainter old) => old.t != t || old.label != label || old.light != light || old.ratio != ratio || old.glyph != glyph;
}
