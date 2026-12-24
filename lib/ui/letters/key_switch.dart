import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../controls.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'key.dart';

/// A brass bar with a lock at its end and the key left in it: what a letter
/// brought, turned on and off. The whole bar is the switch.
///
/// 780 x 124. Under a poster it clamps the foot of the paper; on the table it is
/// screwed down like the name plates.
class KeySwitch extends StatelessWidget {
  static const width = 780.0, height = 124.0;

  final bool value;

  /// Two words, and one line under them: "Com leis", "Cada carga traz uma lei".
  final String label, detail;
  final ValueChanged<bool> onChanged;
  const KeySwitch({super.key, required this.value, required this.label, required this.detail, required this.onChanged});

  static const _ink = Color(0xFF1C0D03), _left = 40.0, _room = 374.0;

  /// The lock, the bed cut for the key and the middle of its bow.
  static const _lock = Offset(547, 10), _bed = Rect.fromLTRB(425, 20, 551, 102), _bow = Offset(468, 61);

  void _flip() {
    UiSounds.play(value ? UiCue.boltOff : UiCue.boltOn);
    onChanged(!value);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: '$label. $detail',
    onTap: _flip,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => UiSounds.play(UiCue.press, .6),
      onTap: _flip,
      child: SizedBox(
        width: width,
        height: height,
        child: RepaintBoundary(
          child: Baked(
            bakeKey: ('key-switch', label, detail),
            bleed: const EdgeInsets.fromLTRB(26, 12, 26, 40),
            paint: _plate,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Springy(
                    target: value ? 1 : 0,
                    builder: (context, t, _) => CustomPaint(painter: _KeyPainter(t, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
                  ),
                ),
                Positioned(
                  left: _lock.dx,
                  top: _lock.dy,
                  child: BoltSwitch(value: value, label: label, onChanged: onChanged),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _plate(Canvas c, Size s) {
    final r = Offset.zero & s, shape = PlateShape(r, corner: 12, cut: Cut.chamfer);
    paintShadow(c, shape.at(), lift: 11);
    paintMetal(c, shape, seed: 12, depth: 6, bevel: 6, shine: 1.35, tarnish: .55);
    // The other end is held by the lock itself.
    for (final y in [20.0, s.height - 20]) {
      paintScrew(c, Offset(20, y), 7, turn: y * .07);
    }
    final bed = RRect.fromRectAndRadius(_bed, const Radius.circular(12));
    c.drawRRect(bed.shift(const Offset(0, 2.4)), Paint()..color = const Color(0xCCFFEFC0));
    c.drawRRect(bed, Paint()..color = const Color(0xFF1B0F07));
    c.save();
    c.clipRRect(bed);
    c.drawRect(_bed, grit(Grit.grain, BlendMode.overlay, .5, sx: .6));
    c.drawRRect(bed.shift(const Offset(0, -5)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = const Color(0xE6050200)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.restore();
    final name = Label(label, Face.title(60), maxWidth: _room), line = Label(detail, Face.body(34.5, weight: 740, height: 1), maxWidth: _room);
    // The capitals of the name and the line under it, as one block.
    const gap = 13.0;
    final cap = name.cap * .8, x = line.style.fontSize! * line.scale, top = (s.height - cap - gap - x * .74) / 2 - 3;
    name.paint(c, Offset(_left, top + cap / 2 - name.capMiddle), Craft.engraved, color: _ink);
    line.paint(c, Offset(_left, top + cap + gap + x * .37 - line.capMiddle), Craft.engraved, color: _ink);
  }
}

/// The key turns around its own length while the bolt slides.
class _KeyPainter extends CustomPainter {
  final double t, ratio;
  final Color light;
  const _KeyPainter(this.t, this.ratio, this.light);

  static const _k = .6;

  @override
  void paint(Canvas canvas, Size size) {
    const box = Rect.fromLTRB(-46, -46, 112, 62);
    final flat = Bakery.get('switch-key', box, ratio, (c) {
      final lying = keyPath().transform((Matrix4.identity()..rotateZ(-math.pi / 2)..scaleByDouble(_k, _k, 1, 1)).storage);
      paintCast(c, lying, depth: 5, bevel: 2.6, lift: 7, seed: 4, shine: 1.3);
    });
    final collar = Bakery.get('switch-collar', const Rect.fromLTRB(-14, -40, 30, 46), ratio, (c) {
      const shape = PlateShape(Rect.fromLTRB(0, -27, 20, 27), corner: 5, cut: Cut.round);
      paintShadow(c, shape.at(), lift: 5);
      paintMetal(c, shape, seed: 9, depth: 4, bevel: 4, groove: false);
    });
    final turn = math.cos(math.pi * t), k = math.max(turn.abs(), .17), at = KeySwitch._bow;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(1, k);
    Bakery.draw(canvas, flat, box, light: Color.lerp(const Color(0xFF8A7868), light, .35 + .65 * k)!);
    canvas.restore();
    Bakery.draw(canvas, collar, const Rect.fromLTRB(-14, -40, 30, 46).shift(Offset(KeySwitch._lock.dx - 12, at.dy)), light: light);
  }

  @override
  bool shouldRepaint(_KeyPainter old) => old.t != t || old.ratio != ratio || old.light != light;
}
