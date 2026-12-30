import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The slate where the house chalks up the rounds: 640 x 170, one per seat at
/// seat-local (500, 1325). Swings up by itself; wrap it in a [HudSlot] (or just
/// remove it) to take it away. [myWins] are the strokes on the left.
class RoundBanner extends StatefulWidget {
  static const size = Size(640, 170), origin = Offset(180, 1240);
  final int round, myWins, rivalWins;

  /// The round that settles the match.
  final bool last;
  const RoundBanner({super.key, required this.round, required this.myWins, required this.rivalWins, this.last = false});

  /// The slate by itself, that makes no noise and does not swing.
  Widget get board => Baked(
    bakeKey: ('slate', round, myWins, rivalWins, last),
    bleed: const EdgeInsets.fromLTRB(34, 18, 34, 50),
    paint: (c, s) => _RoundBannerState._paint(c, s, this),
  );

  @override
  State<RoundBanner> createState() => _RoundBannerState();
}

class _RoundBannerState extends State<RoundBanner> {
  @override
  void initState() {
    super.initState();
    UiSounds.play(UiCue.cardSlide);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Semantics(
      liveRegion: true,
      label: '${Rotulo.rodada(w.round)}. ${w.myWins} a ${w.rivalWins}.${w.last ? ' ${Rotulo.decisiva}.' : ''}',
      child: SizedBox.fromSize(
        size: RoundBanner.size,
        child: RepaintBoundary(
          child: Entrance(
            arrival: Arrival.drop,
            lean: -.05,
            onLand: () => UiSounds.play(UiCue.cardLand),
            child: w.board,
          ),
        ),
      ),
    );
  }

  static void _paint(Canvas c, Size s, RoundBanner w) {
    final r = Offset.zero & s;
    final frame = PlateShape(r, corner: 12, cut: Cut.round);
    paintShadow(c, frame.at(), lift: 15);
    paintWood(c, frame, seed: 88, planks: 1, depth: 7, pale: .22);
    // Slate let into the frame, clouded by years of wiping.
    final slate = RRect.fromRectAndRadius(r.deflate(17), const Radius.circular(5));
    c.drawRRect(slate.shift(const Offset(0, 2)), Paint()..color = const Color(0x66FFDFB0));
    c.drawRRect(slate, Paint()..color = const Color(0xFF22292A));
    c.save();
    c.clipRRect(slate);
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .5, sx: 1.1));
    c.drawRect(r, grit(Grit.cloud, BlendMode.plus, .13, sx: 3.4, sy: 1.3, turn: -.3, tint: const Color(0xFFB9C2BE)));
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 2.2, tint: const Color(0xFF0E1213)));
    c.drawRRect(
      slate.shift(const Offset(0, -4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = const Color(0xCC000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.restore();

    final title = Label(Rotulo.rodada(w.round).toUpperCase(), Face.title(w.last ? 74 : 88, spacing: 2), maxWidth: 380, jitter: .7, seed: 5);
    title.paint(c, title.centredOn(Offset(s.width / 2, w.last ? 67 : 87)), Craft.chalk);
    if (w.last) {
      final l = Label(Rotulo.decisiva, Face.body(35, weight: 760), maxWidth: 380);
      l.paint(c, Offset((s.width - l.width) / 2, 126 - l.height / 2), Craft.chalk, color: const Color(0xFFFFB59E));
    }
    _strokes(c, Offset(84, s.height / 2), w.myWins, 3);
    _strokes(c, Offset(s.width - 84, s.height / 2), w.rivalWins, 8);
  }

  /// Rounds won so far as chalk strokes; a dash when there are none.
  static void _strokes(Canvas c, Offset at, int n, int seed) {
    final rnd = math.Random(seed), p = Path();
    void line(Offset a, Offset b, double w) {
      final d = (b - a) / (b - a).distance, e = Offset(-d.dy, d.dx) * w / 2;
      p.addPolygon([a + e * .7, Offset.lerp(a, b, .5)! + e * 1.15, b + e * .8, b - e * .7, Offset.lerp(a, b, .5)! - e, a - e * .8], true);
    }

    if (n == 0) {
      line(at + const Offset(-19, 1), at + const Offset(19, -1), 7.5);
    } else {
      for (var i = 0; i < n; i++) {
        final x = at.dx + (i - (n - 1) / 2) * 25, lean = (rnd.nextDouble() - .3) * 9;
        line(Offset(x + lean, at.dy - 38 + rnd.nextDouble() * 6), Offset(x - lean, at.dy + 38 - rnd.nextDouble() * 6), 10);
      }
    }
    work(c, Rect.fromCenter(center: at, width: 110, height: 90), (cv, paint) => cv.drawPath(p, paint), Craft.chalk, size: 44);
  }
}
