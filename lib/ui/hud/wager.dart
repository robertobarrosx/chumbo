import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// What the tray says during the auction, over your own drawing of the shells:
/// 936 x 372, top-left corner at seat-local (32, 1559), cells of 234 x 180.
///
/// Every cell up to [chosen] lights up, one after the other. Cells up to
/// [committed] belong to the bid on the table and can no longer be picked.
class BidGrid extends StatelessWidget {
  static const size = Size(936, 372), origin = Offset(32, 1559), cell = Size(234, 180);

  /// Shells of the load, in reading order.
  final int count;
  final int chosen, committed;

  /// Position (from 1) this seat has looked at. Public: only that it looked.
  final int? peeked;

  /// Null when you read the touches yourself, or when it is not their turn.
  final void Function(int n)? onPick;
  const BidGrid({super.key, required this.count, this.chosen = 0, this.committed = 0, this.peeked, this.onPick});

  static Offset center(int i) => Offset(117 + 234.0 * (i % 4), 96 + 180.0 * (i ~/ 4));

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: chosen.toDouble()),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                builder: (context, lit, _) => TweenAnimationBuilder<double>(
                  tween: Tween(end: committed.toDouble()),
                  duration: const Duration(milliseconds: 260),
                  builder: (context, held, _) => CustomPaint(painter: _GridPainter(count, lit, held, chosen, peeked, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
                ),
              ),
            ),
          ),
        ),
        if (onPick != null)
          for (var i = 0; i < count; i++)
            Positioned.fromRect(
              rect: Rect.fromCenter(center: center(i), width: 234, height: 180),
              child: Semantics(
                button: true,
                selected: i + 1 == chosen,
                label: '${i + 1}',
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) {
                    final free = i + 1 > committed;
                    UiSounds.play(free ? UiCue.tick : UiCue.blocked);
                    if (free) onPick!(i + 1);
                  },
                ),
              ),
            ),
      ],
    ),
  );
}

class _GridPainter extends CustomPainter {
  final int count, chosen;
  final double lit, held, ratio;
  final int? peeked;
  final Color light;
  _GridPainter(this.count, this.lit, this.held, this.chosen, this.peeked, this.ratio, this.light);

  static const _box = Rect.fromLTWH(-117, -90, 234, 180), _frame = Rect.fromLTRB(-104, -77, 104, 77);

  @override
  void paint(Canvas canvas, Size size) {
    ui.Image piece(Object key, Rect r, Painting art) => Bakery.get(key, r, ratio, art);
    final glow = piece('bid-glow', _box.inflate(10), (c) {
      final r = RRect.fromRectAndRadius(_frame, const Radius.circular(16));
      c.drawRRect(r, Paint()..shader = ui.Gradient.radial(Offset.zero, 130, [Tone.ember.withValues(alpha: .34), Tone.ember.withValues(alpha: .1)]));
      for (final (w, a, blur) in const [(22.0, .5, 9.0), (9.0, .8, 3.0)]) {
        c.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = w..color = Tone.ember.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
      c.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 4.5..color = const Color(0xFFFFDF9A));
    });
    final brass = piece('bid-frame', _box, (c) {
      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(RRect.fromRectAndRadius(_frame.inflate(4), const Radius.circular(18)))
        ..addRRect(RRect.fromRectAndRadius(_frame.deflate(4), const Radius.circular(12)));
      paintShadow(c, ring, lift: 4);
      c.drawPath(ring, Paint()..shader = ui.Gradient.linear(_frame.topCenter, _frame.bottomCenter, const [Color(0xFFFFE6A8), Color(0xFFCB9038), Color(0xFF7C4E18)], const [0, .5, 1]));
      c.drawRRect(RRect.fromRectAndRadius(_frame, const Radius.circular(15)), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = const Color(0x99301A06));
    });

    for (var i = 0; i < count; i++) {
      final at = BidGrid.center(i), on = (lit - i).clamp(0.0, 1.0), past = (held - i).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      if (past > 0) Bakery.draw(canvas, brass, _box, opacity: past, light: light);
      if (on > 0) Bakery.draw(canvas, glow, _box.inflate(10), opacity: on * (i + 1 == chosen ? 1 : .62));

      const tag = Rect.fromLTWH(-116, -92, 74, 74);
      final picked = i + 1 == chosen, taken = i + 1 <= held.round();
      Bakery.draw(canvas, piece(('bid-tag', i, picked, taken), tag, (c) => _tag(c, tag.center, '${i + 1}', picked ? Metal.brass : (taken ? Metal.iron : Metal.oldBrass), taken && !picked)), tag, light: light);
      if (peeked == i + 1) {
        const eye = Rect.fromLTWH(38, 14, 74, 74);
        Bakery.draw(
          canvas,
          piece('bid-eye', eye, (c) {
            _disc(c, eye.center, 29, Metal.lead);
            paintGlyph(c, Glyph.eye, Rect.fromCenter(center: eye.center, width: 40, height: 40), Craft.stamped);
          }),
          eye,
          light: light,
        );
      }
      canvas.restore();
    }
  }

  static void _disc(Canvas c, Offset at, double r, Metal metal) {
    final shape = PlateShape(Rect.fromCircle(center: at, radius: r), corner: r, cut: Cut.round);
    paintShadow(c, shape.at(), lift: 4);
    paintMetal(c, shape, metal: metal, seed: at.dx.round() + 200, depth: 3, bevel: 3.5, groove: false, tarnish: .5);
  }

  static void _tag(Canvas c, Offset at, String n, Metal metal, bool pale) {
    _disc(c, at, 29, metal);
    final l = Label(n, Face.title(46));
    l.paint(c, l.centredOn(at), Craft.engraved, color: pale ? const Color(0xFFD9CDB4) : null);
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.lit != lit || old.held != held || old.count != count || old.chosen != chosen || old.peeked != peeked || old.light != light || old.ratio != ratio;
}

/// The bid on the table, enormous, turned to the rival by you: 620 x 360. The
/// words are big enough to be read once it has stepped aside, at two thirds.
class BidPlaque extends StatelessWidget {
  static const size = Size(620, 360);
  final int n;

  /// Line over the number: "Brasa aguenta".
  final String? by;

  /// Under it: "cliques".
  final String unit;
  const BidPlaque({super.key, required this.n, this.by, this.unit = 'cliques'});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: [?by, '$n', unit].join(' '),
    child: SizedBox.fromSize(
      size: size,
      child: Entrance(
        key: ValueKey((n, by)),
        arrival: Arrival.drop,
        lean: -.1,
        onLand: () => UiSounds.play(UiCue.cardLand),
        child: RepaintBoundary(
          child: Baked(
            bakeKey: ('bid', n, by, unit),
            bleed: const EdgeInsets.fromLTRB(46, 22, 46, 80),
            paint: (c, s) {
              final shape = PlateShape(Offset.zero & s, corner: 40), who = by;
              paintShadow(c, shape.at(), lift: 22);
              paintMetal(c, shape, seed: 30 + n, depth: 13, bevel: 9);
              final mid = s.width / 2;
              if (who != null) {
                final l = Label(who, Face.body(53, weight: 760), maxWidth: s.width - 84);
                l.paint(c, Offset(mid - l.width / 2, 28), Craft.engraved);
              }
              final big = Label('$n', Face.title(who == null ? 216 : 194));
              big.paint(c, big.centredOn(Offset(mid, who == null ? 146 : 180)), Craft.engraved);
              final u = Label(unit, Face.body(53, weight: 760), maxWidth: 230);
              u.paint(c, Offset(mid - u.width / 2, 260), Craft.engraved);
              // One lozenge per trigger, four on each side of the word.
              final pips = Path();
              for (var i = 0; i < n; i++) {
                final left = i < (n + 1) ~/ 2, k = left ? i : i - (n + 1) ~/ 2;
                pips.addPath(lozenge(Offset(mid + (left ? -1 : 1) * (u.width / 2 + 34 + k * 27), 295), 19, 29), Offset.zero);
              }
              work(c, Offset.zero & s, (cv, p) => cv.drawPath(pips, p), Craft.engraved, color: const Color(0xFF8A1512), size: 30);
            },
          ),
        ),
      ),
    ),
  );
}

/// Brass counter with an ivory drum that rolls back at every trigger:
/// 470 x 150. "FALTAM 3".
class PullCounter extends StatelessWidget {
  static const size = Size(470, 150);
  final int left;
  final String many, one;
  const PullCounter({super.key, required this.left, this.many = 'FALTAM', this.one = 'FALTA'});

  @override
  Widget build(BuildContext context) {
    final word = left == 1 ? one : many;
    return Semantics(
      liveRegion: true,
      label: '$word $left',
      child: SizedBox.fromSize(
        size: size,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: left.toDouble()),
            duration: const Duration(milliseconds: 420),
            curve: const Cubic(.3, 1.35, .5, 1),
            builder: (context, v, _) => CustomPaint(painter: _DrumPainter(v, word, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
          ),
        ),
      ),
    );
  }
}

class _DrumPainter extends CustomPainter {
  final double value, ratio;
  final String word;
  final Color light;
  _DrumPainter(this.value, this.word, this.ratio, this.light);

  static const _hole = Rect.fromLTWH(330, 18, 104, 114);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size, box = const EdgeInsets.fromLTRB(26, 12, 26, 40).inflateRect(r);
    final body = Bakery.get(('drum', word), box, ratio, (c) {
      final shape = PlateShape(r, corner: 26);
      paintShadow(c, shape.at(), lift: 13);
      paintMetal(c, shape, seed: 18, depth: 8);
      final l = Label(word, Face.title(74, spacing: 1), maxWidth: 260);
      l.paint(c, l.centredOn(const Offset(178, 76)), Craft.engraved);
      final hole = RRect.fromRectAndRadius(_hole, const Radius.circular(12));
      c.drawRRect(hole.shift(const Offset(0, 2.4)), Paint()..color = const Color(0xCCFFF0C4));
      c.drawRRect(hole, Paint()..color = const Color(0xFF0B0604));
    });
    Bakery.draw(canvas, body, box, light: light);

    // The drum: digits on a cylinder, squeezed as they turn away.
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(_hole.deflate(4), const Radius.circular(9)));
    canvas.drawRect(_hole, Paint()..shader = ui.Gradient.linear(_hole.topCenter, _hole.bottomCenter, [for (final c in const [Color(0xFF3B3022), Color(0xFFD9C8A2), Color(0xFFF8EED2), Color(0xFFCDBB93), Color(0xFF33291C)]) lit(c, light)], const [0, .24, .5, .78, 1]));
    for (final n in {value.floor(), value.ceil()}) {
      if (n < 0) continue;
      final a = (n - value) * 1.15, y = _hole.center.dy + math.sin(a) * 78, k = math.cos(a).clamp(.05, 1.0);
      const digit = Rect.fromLTWH(-50, -56, 100, 112);
      final face = Bakery.get(('digit', n), digit, ratio, (c) {
        final l = Label('$n', Face.title(124), maxWidth: 88);
        l.paint(c, l.centredOn(Offset.zero), Craft.letterpress, color: n <= 1 ? Tone.redInk : Tone.ink);
      });
      canvas.save();
      canvas.translate(_hole.center.dx, y);
      canvas.scale(1, k);
      Bakery.draw(canvas, face, digit, light: light, opacity: k);
      canvas.restore();
    }
    canvas.drawRect(_hole, Paint()..shader = ui.Gradient.linear(_hole.topCenter, _hole.bottomCenter, const [Color(0xE60A0402), Color(0x00000000), Color(0x00000000), Color(0xB30A0402)], const [0, .26, .78, 1]));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DrumPainter old) => old.value != value || old.word != word || old.light != light || old.ratio != ratio;
}
