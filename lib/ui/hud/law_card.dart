import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../grit.dart';
import '../law_emblems.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// Card stock with the round corners and the double frame of the house deck.
void paintCardFace(Canvas c, Rect r, {double corner = 34, int seed = 5, double lift = 26, double frame = 22}) {
  final shape = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(corner)));
  paintShadow(c, shape, lift: lift);
  paintPaper(c, r, seed: seed, age: .62, thickness: 5, outline: shape, shadow: false);
  work(c, r, (cv, p) {
    for (final (inset, w) in [(frame, 6.0), (frame + 12, 1.8)]) {
      cv.drawRRect(
        RRect.fromRectAndRadius(r.deflate(inset), Radius.circular(math.max(4, corner - inset * .55))),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = p.color
          ..maskFilter = p.maskFilter
          ..blendMode = p.blendMode,
      );
    }
  }, Craft.letterpress, size: 40);
}

/// Wine lattice with the compass: the back of every card of the house.
void paintCardBack(Canvas c, Rect r, {double corner = 34, double lift = 26}) {
  final shape = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(corner)));
  paintShadow(c, shape, lift: lift);
  paintPaper(c, r, seed: 9, age: .7, thickness: 5, outline: shape, shadow: false);
  final field = RRect.fromRectAndRadius(r.deflate(20), Radius.circular(corner * .5));
  c.save();
  c.clipRRect(field);
  c.drawRRect(field, Paint()..color = const Color(0xFF6E1717));
  c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 1.6, tint: const Color(0xFF4A0C0E)));
  final thread = Paint()..strokeWidth = 1.6..color = const Color(0x80E0B978);
  for (var x = r.left - r.height; x < r.right + r.height; x += 34) {
    c.drawLine(Offset(x, r.top), Offset(x + r.height * .62, r.bottom), thread);
    c.drawLine(Offset(x, r.top), Offset(x - r.height * .62, r.bottom), thread);
  }
  final k = math.min(r.width, r.height) * .42;
  c.drawCircle(r.center, k * .72, Paint()..color = const Color(0xFF6E1717));
  c.drawPath(compassPath(r.center, k), Paint()..color = const Color(0xFFE6BE7C));
  c.drawPath(sunPathOnBack(r.center, k * .3), Paint()..color = const Color(0xFFE6BE7C));
  c.drawRect(r, grit(Grit.wear, BlendMode.overlay, .5, sx: .9));
  c.restore();
  c.drawRRect(field, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF3A0A0C));
}

/// Small rayed eye in the middle of the back.
Path sunPathOnBack(Offset at, double r) => Path()
  ..fillType = PathFillType.evenOdd
  ..addOval(Rect.fromCircle(center: at, radius: r))
  ..addOval(Rect.fromCenter(center: at, width: r * 1.5, height: r * .9))
  ..addOval(Rect.fromCircle(center: at, radius: r * .3));

/// The house turns a card and the rules change. Written twice, once for each
/// end of the table, around an emblem that reads both ways: 800 x 760, which
/// just fits between the two trays.
///
/// It arrives face down, turns in the air and lands on its own.
class LawCard extends StatefulWidget {
  static const size = Size(800, 760);

  final String nome, frase;

  /// Index of the law, in the order of the rules.
  final int emblem;

  /// False when people sit side by side: one big text for both.
  final bool twoWays;

  /// Skips the turn in the air.
  final bool instant;
  const LawCard({super.key, required this.nome, required this.frase, required this.emblem, this.twoWays = true, this.instant = false});

  /// All that they share: the back, and the card before anything is printed on it.
  static void prepare(double ratio) {
    _CardPainter._back(size, ratio);
    _CardPainter._stock(size, ratio, true);
  }

  @override
  State<LawCard> createState() => _LawCardState();
}

class _LawCardState extends State<LawCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 720), value: widget.instant ? 1 : 0);
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_landed && _c.value > .74) {
        _landed = true;
        UiSounds.play(UiCue.cardLand);
      }
    });
    if (!widget.instant) {
      UiSounds.play(UiCue.cardSlide);
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '${widget.nome}. ${widget.frase}',
    child: SizedBox.fromSize(
      size: LawCard.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value, fall = Curves.easeInCubic.transform((t / .74).clamp(0, 1)), after = ((t - .74) / .26).clamp(0.0, 1.0);
            final spin = Curves.easeInOutCubic.transform((t / .68).clamp(0, 1)), face = spin >= .5;
            final scale = 1 + .5 * (1 - fall) - .022 * math.sin(after * math.pi), angle = math.pi * (1 - spin);
            final m = Matrix4.identity()
              ..setEntry(3, 2, .0007)
              ..scaleByDouble(scale, scale, 1, 1)
              ..rotateZ(.22 * (1 - fall))
              ..rotateX(face ? angle : angle + math.pi);
            return Faint(
              opacity: (t * 9).clamp(0, 1),
              child: Transform(
                alignment: Alignment.center,
                transform: m,
                child: CustomPaint(
                  painter: _CardPainter(widget.nome, widget.frase, widget.emblem, widget.twoWays, face, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
                  size: LawCard.size,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _CardPainter extends CustomPainter {
  final String nome, frase;
  final int emblem;
  final bool twoWays, face;
  final double ratio;
  final Color light;
  _CardPainter(this.nome, this.frase, this.emblem, this.twoWays, this.face, this.ratio, this.light);

  @override
  void paint(Canvas canvas, Size size) {
    // Both sides are ready before it flies: it turns over in the air.
    final r = Offset.zero & size, box = _bleed.inflateRect(r), printed = Rect.fromCenter(center: r.center, width: 690, height: 700);
    final words = Bakery.get(('law', nome, frase, emblem, twoWays), printed, ratio, (c) => _print(c, r));
    if (!face) return Bakery.draw(canvas, _back(size, ratio), box, light: light);
    Bakery.draw(canvas, _stock(size, ratio, twoWays), box, light: light);
    Bakery.draw(canvas, words, printed, light: light);
  }

  static const _bleed = EdgeInsets.fromLTRB(52, 26, 52, 86);
  static ui.Image _back(Size size, double ratio) => Bakery.get(('law-back', size), _bleed.inflateRect(Offset.zero & size), ratio * .7, (c) => paintCardBack(c, Offset.zero & size));
  static ui.Image _stock(Size size, double ratio, bool twoWays) =>
      Bakery.get(('law-stock', size, twoWays), _bleed.inflateRect(Offset.zero & size), ratio, (c) => _blank(c, Offset.zero & size, twoWays));

  /// Where the emblem goes, and how big it is.
  static (Offset, double) _middle(Rect r, bool twoWays) => (twoWays ? r.center : Offset(r.center.dx, 252), twoWays ? 92.0 : 128.0);

  static void _blank(Canvas c, Rect r, bool twoWays) {
    paintCardFace(c, r);
    // What is printed small is worked where it is: a layer over the whole card
    // is the longest part of painting one.
    for (final fan in eachFan(r.deflate(44), 78)) {
      work(c, fan.getBounds(), (cv, p) => cv.drawPath(fan, p), Craft.letterpress, color: Tone.redInk, size: 34);
    }
    final (mid, big) = _middle(r, twoWays);
    // Rays behind the emblem, cut by a clean ring.
    final rays = Path();
    const n = 44;
    for (var i = 0; i < n; i++) {
      final a = i * math.pi * 2 / n, long = i.isEven, d = Offset(math.cos(a), math.sin(a)), e = Offset(-d.dy, d.dx);
      rays.addPolygon([mid + d * (big * 1.2) + e * 3.4, mid + d * (big * (long ? 1.62 : 1.42)), mid + d * (big * 1.2) - e * 3.4], true);
    }
    work(c, Rect.fromCircle(center: mid, radius: big * 1.7), (cv, p) => cv.drawPath(rays, p), Craft.letterpress, color: Tone.redInk, size: 34);
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: mid, radius: big * 1.19))
      ..addOval(Rect.fromCircle(center: mid, radius: big * 1.13));
    work(c, ring.getBounds(), (cv, p) => cv.drawPath(ring, p), Craft.letterpress, size: 34);
    if (!twoWays) return;
    // Lozenge rules run from the frame to the rays on both sides.
    final rules = Path()
      ..addPath(rulePath(Offset(r.left + 138, mid.dy), 158, weight: 4.4), Offset.zero)
      ..addPath(rulePath(Offset(r.right - 138, mid.dy), 158, weight: 4.4), Offset.zero);
    work(c, rules.getBounds(), (cv, p) => cv.drawPath(rules, p), Craft.letterpress, size: 30);
  }

  /// What is this law's alone.
  void _print(Canvas c, Rect r) {
    final (mid, big) = _middle(r, twoWays);
    final art = lawArt(emblem), k = big / 100, place = (Matrix4.translationValues(mid.dx, mid.dy, 0)..scaleByDouble(k, k, 1, 1)).storage;
    final ink = art.ink.transform(place), accent = art.accent.transform(place), area = Rect.fromCircle(center: mid, radius: big * 1.05);
    work(c, area, (cv, p) => cv.drawPath(accent, p), Craft.letterpress, color: Tone.redInk, size: 46);
    work(c, area, (cv, p) => cv.drawPath(ink, p), Craft.letterpress, size: 46);

    if (!twoWays) {
      final title = Label(nome, Face.title(112), maxWidth: 640), say = Label(frase, Face.body(46, weight: 700, height: 1.16), maxWidth: 630, maxHeight: 112, maxLines: 2, align: TextAlign.center);
      title.paint(c, title.centredOn(Offset(r.center.dx, 520)), Craft.letterpress);
      say.paint(c, Offset(r.center.dx - say.width / 2, 646 - say.height / 2), Craft.letterpress);
      return;
    }

    final title = Label(nome, Face.title(90), maxWidth: 600), say = Label(frase, Face.body(39, weight: 720, height: 1.12), maxWidth: 560, maxHeight: 90, maxLines: 2, align: TextAlign.center);
    void half() {
      title.paint(c, title.centredOn(Offset(r.center.dx, 559)), Craft.letterpress);
      say.paint(c, Offset(r.center.dx - say.width / 2, 664 - say.height / 2), Craft.letterpress);
    }

    half();
    c.save();
    c.translate(r.right, r.bottom);
    c.rotate(math.pi);
    half();
    c.restore();
  }

  @override
  bool shouldRepaint(_CardPainter old) => old.face != face || old.nome != nome || old.frase != frase || old.emblem != emblem || old.twoWays != twoWays || old.light != light || old.ratio != ratio;
}

/// Wax seal of the law in force, 116 x 116. A tap opens the small print again.
/// It is stamped in when it appears.
class LawSeal extends StatefulWidget {
  static const size = Size(116, 116);
  final int emblem;
  final String nome;
  final VoidCallback? onTap;
  const LawSeal({super.key, required this.emblem, required this.nome, this.onTap});

  @override
  State<LawSeal> createState() => _LawSealState();
}

class _LawSealState extends State<LawSeal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))..forward();

  @override
  void didUpdateWidget(LawSeal old) {
    super.didUpdateWidget(old);
    if (old.emblem != widget.emblem) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: LawSeal.size,
    child: Pressable(
      onTap: widget.onTap,
      label: widget.nome,
      builder: (context, sink) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value, hit = Curves.easeInCubic.transform((t / .5).clamp(0, 1)), after = ((t - .5) / .5).clamp(0.0, 1.0);
          return Faint(
            opacity: (t * 5).clamp(0, 1),
            child: Transform.scale(scale: 1 + .9 * (1 - hit) + .07 * math.sin(after * math.pi) * (1 - after) - .05 * sink, child: child),
          );
        },
        child: Baked(
          bakeKey: ('law-seal', widget.emblem),
          bleed: const EdgeInsets.fromLTRB(14, 10, 14, 22),
          paint: (c, s) => paintLawSeal(c, s.center(Offset.zero), 52, widget.emblem),
        ),
      ),
    ),
  );
}

/// Bake-time: sealing wax with a law pressed into it.
void paintLawSeal(Canvas c, Offset at, double r, int emblem, {Color wax = Tone.wax}) {
  paintWax(c, at, r, seed: 20 + emblem, wax: wax);
  final k = r * .6 / 100, art = lawArt(emblem).whole.transform((Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(k, k, 1, 1)).storage);
  work(c, Rect.fromCircle(center: at, radius: r * .7), (cv, p) => cv.drawPath(art, p), Craft.embossed, color: Color.lerp(wax, const Color(0xFFFF8E78), .1), size: r * .5);
}

/// The small print of the law in force, for whoever touched the seal: goes in
/// the action zone like an item card, 920 x 305 at seat-local (40, 1240).
class LawNote extends StatelessWidget {
  static const size = Size(920, 305), origin = Offset(40, 1240);
  final int emblem;
  final String nome, frase, regra;
  const LawNote({super.key, required this.emblem, required this.nome, required this.frase, required this.regra});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$nome. $frase $regra',
    child: SizedBox.fromSize(
      size: size,
      child: RepaintBoundary(
        child: Baked(
          bakeKey: ('law-note', emblem, nome, frase, regra),
          bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
          paint: (c, s) {
            final r = Offset.zero & s;
            paintPaper(c, r, seed: 44, torn: const {AxisDirection.up}, foldsX: const [.235]);
            paintLawSeal(c, const Offset(118, 158), 84, emblem);
            const left = 230.0, wide = 658.0;
            final title = Label(nome, Face.title(70), maxWidth: wide);
            final say = Label(frase, Face.body(37, weight: 740, height: 1.12), maxWidth: wide, maxHeight: 84, maxLines: 2);
            final rule = Label(regra, Face.body(34.5, weight: 580, height: 1.16), maxWidth: wide, maxHeight: 122, maxLines: 3);
            // A cedilla hangs below the title: it gets its own air.
            final gap = nome.contains('Ç') ? 26 : 18;
            final all = title.cap * .74 + gap + say.height + 9 + rule.height;
            var y = (s.height - all) / 2 + 5;
            title.paint(c, Offset(left, y + title.cap * .37 - title.capMiddle), Craft.letterpress, color: Tone.redInk);
            y += title.cap * .74 + gap;
            say.paint(c, Offset(left, y), Craft.letterpress);
            y += say.height + 9;
            rule.paint(c, Offset(left, y), Craft.letterpress, color: Tone.inkSoft);
          },
        ),
      ),
    ),
  );
}

/// The card in the middle of the table and, once read, the seal that is left of
/// it. Give it both and it plays the change: the card shrinks into the seal.
class LawSpot extends StatelessWidget {
  final Widget? card;
  const LawSpot({super.key, this.card});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Pace.quick,
    reverseDuration: const Duration(milliseconds: 260),
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, a) => AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, child) {
        // The card makes its own entrance; only the way out is played here.
        final v = a.status == AnimationStatus.reverse || a.status == AnimationStatus.dismissed ? a.value : 1.0;
        return Transform.scale(scale: .16 + .84 * v, child: Opacity(opacity: math.min(1, v / .4), child: child));
      },
    ),
    child: card ?? const SizedBox.shrink(),
  );
}
