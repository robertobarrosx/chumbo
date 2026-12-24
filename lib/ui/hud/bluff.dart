import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../shells.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// Enamel chips off at the edges and lets the iron show through.
void _chips(Canvas c, PlateShape shape, int seed) {
  final rnd = math.Random(seed), r = shape.rect;
  c.save();
  c.clipPath(shape.at());
  for (var i = 0; i < 26; i++) {
    final along = rnd.nextInt(4), t = rnd.nextDouble();
    final at = switch (along) {
      0 => Offset(r.left + r.width * t, r.top),
      1 => Offset(r.right, r.top + r.height * t),
      2 => Offset(r.left + r.width * t, r.bottom),
      _ => Offset(r.left, r.top + r.height * t),
    };
    final size = 4 + math.pow(rnd.nextDouble(), 3).toDouble() * 26, n = 7 + rnd.nextInt(4), turn = rnd.nextDouble() * 6;
    final chip = Path()
      ..addPolygon([
        for (var k = 0; k < n; k++)
          at + Offset(math.cos(turn + k * math.pi * 2 / n), math.sin(turn + k * math.pi * 2 / n)) * (size * (.55 + rnd.nextDouble() * .6)),
      ], true);
    c.drawPath(chip.shift(const Offset(0, 1.8)), Paint()..color = const Color(0x99FFF6E0));
    c.drawPath(chip, Paint()..color = const Color(0xFF2A2523));
    c.drawPath(chip, grit(Grit.grain, BlendMode.overlay, .8, sx: .5));
    c.drawPath(chip.shift(const Offset(0, -1)), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = const Color(0x8C6A3216));
  }
  c.restore();
}

/// Somebody's word, slammed on the table in front of the person who has to
/// believe it or not: 800 x 270, turned to the receiver by you.
///
/// Red enamel for CHEIO, cream for VAZIO, black iron when there was no word.
class WordPlaque extends StatelessWidget {
  static const size = Size(800, 270);

  /// true = CHEIO, false = VAZIO, null = no word at all.
  final bool? word;

  /// Small line over it: "Palavra de Brasa".
  final String? by;
  final String full, empty, mute;
  const WordPlaque({super.key, required this.word, this.by, this.full = 'É CHEIO', this.empty = 'É VAZIO', this.mute = 'SEM PALAVRA'});

  @override
  Widget build(BuildContext context) {
    final text = switch (word) { true => full, false => empty, null => mute };
    return Semantics(
      liveRegion: true,
      label: [?by, text].join('. '),
      child: SizedBox.fromSize(
        size: size,
        child: Entrance(
          key: ValueKey(word),
          arrival: Arrival.drop,
          lean: .12,
          onLand: () => UiSounds.play(UiCue.cardLand),
          child: RepaintBoundary(
            child: Baked(
              bakeKey: ('word', word, text, by),
              bleed: const EdgeInsets.fromLTRB(52, 24, 52, 90),
              paint: (c, s) => _paint(c, s, text),
            ),
          ),
        ),
      ),
    );
  }

  void _paint(Canvas c, Size s, String text) {
    final metal = switch (word) { true => Metal.enamel, false => Metal.bone, null => Metal.iron };
    final ink = switch (word) { true => const Color(0xFFFDF0D2), false => const Color(0xFF1B2B38), null => const Color(0xFFE8E2D4) };
    final shape = PlateShape(Offset.zero & s, corner: 34);
    paintShadow(c, shape.at(), lift: 26);
    paintMetal(c, shape, metal: metal, seed: word == null ? 91 : (word! ? 92 : 93), depth: 13, bevel: 9, tarnish: .8, shine: 1.3);
    _chips(c, shape, word == true ? 6 : 14);
    for (final x in [40.0, s.width - 40]) {
      paintScrew(c, Offset(x, s.height / 2), 14, turn: x * .7);
    }
    final hasShell = word != null, left = hasShell ? 214.0 : 74.0, wide = s.width - left - 74, who = by;
    if (hasShell) paintShell(c, Rect.fromCenter(center: Offset(142, s.height / 2), width: 84, height: 200), live: word);
    final big = Label(text, Face.title(hasShell ? 158 : 128, spacing: 2), maxWidth: wide), mid = left + wide / 2;
    final y = who == null ? s.height / 2 : 169.0;
    big.paint(c, big.centredOn(Offset(mid, y)), Craft.engraved, color: ink);
    if (who != null) {
      // Still read once the plaque has stepped aside, at three quarters.
      final small = Label(who, Face.body(46, weight: 720), maxWidth: wide + 24);
      small.paint(c, Offset(mid - small.width / 2, 28), Craft.engraved, color: ink);
    }
  }
}

/// Lie or truth, stamped twice so nobody has to turn their head: 720 x 340.
class TruthStamp extends StatefulWidget {
  static const size = Size(720, 340);
  final bool lied;
  final String lie, truth;

  /// False when people sit side by side.
  final bool twoWays;
  const TruthStamp({super.key, required this.lied, this.lie = 'MENTIU', this.truth = 'FALOU A VERDADE', this.twoWays = true});

  @override
  State<TruthStamp> createState() => _TruthStampState();
}

class _TruthStampState extends State<TruthStamp> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  bool _hit = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (_hit || _c.value < .55) return;
      _hit = true;
      UiSounds.play(UiCue.stamp);
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget, text = w.lied ? w.lie : w.truth;
    return Semantics(
      liveRegion: true,
      label: text,
      child: SizedBox.fromSize(
        size: TruthStamp.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            child: Baked(
              bakeKey: ('truth-ink', text, w.lied, w.twoWays),
              bleed: const EdgeInsets.all(30),
              paint: (c, s) => _ink(c, s, text),
            ),
            builder: (context, ink) {
              final t = _c.value, paper = Pace.settle.transform((t / .4).clamp(0, 1)), hit = ((t - .4) / .15).clamp(0.0, 1.0), after = ((t - .55) / .45).clamp(0.0, 1.0);
              return Transform.rotate(
                angle: (w.lied ? -.035 : .025) + .1 * (1 - paper),
                child: Transform.scale(
                  scale: (.8 + .2 * paper) * (1 - .03 * math.sin(after * math.pi) * (1 - after)),
                  child: Opacity(
                    opacity: (t * 10).clamp(0, 1),
                    child: Baked(
                      bakeKey: const ('truth-paper',),
                      bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
                      paint: (c, s) => paintPaper(c, Offset.zero & s, seed: 63, torn: const {AxisDirection.left, AxisDirection.right}, foldsY: const [.5]),
                      child: hit <= 0 ? null : Opacity(opacity: hit, child: Transform.scale(scale: 1.8 - .8 * Curves.easeInCubic.transform(hit), child: ink)),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _ink(Canvas c, Size s, String text) {
    final w = widget, color = w.lied ? const Color(0xFF9A1512) : const Color(0xFF17414A);
    final frame = Rect.fromLTRB(38, 30, s.width - 38, s.height - 30);
    work(c, frame, (cv, p) {
      for (final (inset, width, corner) in const [(0.0, 8.0, 18.0), (13.0, 2.6, 9.0)]) {
        cv.drawRRect(
          RRect.fromRectAndRadius(frame.deflate(inset), Radius.circular(corner)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = p.color
            ..maskFilter = p.maskFilter,
        );
      }
    }, Craft.rubber, color: color, size: 60);
    final half = w.twoWays, label = Label(text, Face.title(half ? 124 : 170, spacing: 2), maxWidth: frame.width - (half ? 170 : 90), maxLines: half ? 1 : 2, align: TextAlign.center);
    void side() {
      final mid = half ? s.height * .705 : s.height / 2;
      if (label.wrap.isInfinite) {
        label.paint(c, label.centredOn(Offset(s.width / 2, mid)), Craft.rubber, color: color);
      } else {
        label.paint(c, Offset((s.width - label.width) / 2, mid - label.height / 2 - 8), Craft.rubber, color: color);
      }
      if (!half) return;
      for (final x in [94.0, s.width - 94]) {
        final r = Rect.fromCenter(center: Offset(x, mid), width: 58, height: 58);
        work(c, r, glyphStamp(w.lied ? Glyph.close : Glyph.check, r), Craft.rubber, color: color, size: 50);
      }
    }

    side();
    if (!half) return;
    c.save();
    c.translate(s.width, s.height);
    c.rotate(math.pi);
    side();
    c.restore();
  }
}

/// Small tag under a past shell: 220 x 56. The mark tells it apart at a glance.
class VerdictTag extends StatelessWidget {
  static const size = Size(220, 56);
  final bool lied;
  final String lie, truth;
  const VerdictTag({super.key, required this.lied, this.lie = 'MENTIU', this.truth = 'VERDADE'});

  @override
  Widget build(BuildContext context) => Semantics(
    label: lied ? lie : truth,
    child: SizedBox.fromSize(
      size: size,
      child: Baked(
        bakeKey: ('verdict', lied, lied ? lie : truth),
        bleed: const EdgeInsets.fromLTRB(12, 6, 12, 20),
        paint: (c, s) {
          final shape = PlateShape(Offset.zero & s, corner: 12, cut: Cut.chamfer), ink = lied ? const Color(0xFFFDF0D2) : const Color(0xFF173A42);
          paintShadow(c, shape.at(), lift: 5);
          paintMetal(c, shape, metal: lied ? Metal.enamel : Metal.bone, seed: lied ? 3 : 4, depth: 3, bevel: 3, groove: false, tarnish: .5);
          final r = Rect.fromCenter(center: Offset(26, s.height / 2), width: 26, height: 26);
          paintGlyph(c, lied ? Glyph.close : Glyph.check, r, Craft.engraved, color: ink);
          final l = Label(lied ? lie : truth, Face.title(37), maxWidth: s.width - 53);
          l.paint(c, l.centredOn(Offset(43 + (s.width - 53) / 2, s.height / 2)), Craft.engraved, color: ink);
        },
      ),
    ),
  );
}
