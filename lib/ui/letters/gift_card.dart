import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/cartas.dart';
import '../../game/letters.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'figures.dart';
import 'hush_sign.dart';
import 'letter_sheet.dart';

/// The ink of each gift.
Color giftColor(Gift g) => switch (g) {
  Gift.vest => const Color(0xFF1C3F5C),
  Gift.tab => const Color(0xFF6B1A17),
  Gift.watch => const Color(0xFF1D4A3C),
  Gift.laws => const Color(0xFF4A2747),
  Gift.house => const Color(0xFF12161F),
  Gift.lawful => const Color(0xFF55340F),
  Gift.owners => const Color(0xFF3D1012),
};

/// What came with a letter, on the other side of it: the thing itself on gold
/// rays, its name in gold, the whole rule and, last and smallest, the joke. Goes
/// in the `back` of a [LetterSheet] and waits for its side to come up before it
/// shows off; anywhere else it does it at once.
///
/// [picture] is the sprite of the thing, square; without one it is painted here.
/// [note] is a line about right now: "Já está nas bandejas".
class GiftCard extends StatefulWidget {
  static const size = LetterSheet.size;
  final Gift gift;
  final ui.Image? picture;
  final String? note;
  const GiftCard({super.key, required this.gift, this.picture, this.note});

  @override
  State<GiftCard> createState() => _GiftCardState();
}

class _GiftCardState extends State<GiftCard> with SingleTickerProviderStateMixin {
  /// The thing drops, the gold flashes from where it fell.
  late final _show = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  /// Nothing of that, and all of it at once: `BackSide.soon`.
  static const _none = AlwaysStoppedAnimation(0.0), _all = AlwaysStoppedAnimation(.3);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final side = BackSide.of(context);
    if (side?.old ?? false) {
      _show.value = 1;
    } else if ((side?.up ?? true) && _show.status == AnimationStatus.dismissed) {
      _show.forward();
    }
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.gift.carta, note = widget.note, side = BackSide.of(context), up = side?.up ?? true, plan = _Face(widget.gift, note);
    return Semantics(
      // Until its side comes up nobody sees it, and nobody is told what it is.
      label: up ? '${c.presente}. ${c.regra} ${note ?? ''}'.trim() : null,
      child: SizedBox.fromSize(
        size: GiftCard.size,
        child: SweepClock(
          enabled: up,
          every: const Duration(milliseconds: 4800),
          phase: .1,
          builder: (context, sweep) => CustomPaint(
            painter: _GiftPainter(plan, widget.picture, up ? _show : (side!.soon ? _all : _none), sweep, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
          ),
        ),
      ),
    );
  }
}

/// Everything on the card that never moves, and where it goes.
class _Face {
  // The thing stays off the rule: it may climb over the frame, never fall on words.
  static const field = Rect.fromLTRB(27, 25, 873, 261), figure = Offset(190, 138), reach = 129.0, left = 356.0, right = 848.0;
  static const _all = Rect.fromLTWH(0, 0, 900, 500);
  final Gift gift;
  final String? note;
  const _Face(this.gift, this.note);

  Object get key => ('gift', gift, note);
  static final frame = RRect.fromRectAndRadius(_all.deflate(18), const Radius.circular(9));

  Label get _name => Label(gift.carta.presente, Face.title(118), maxWidth: right - left - 6, maxHeight: note == null ? 206 : 150, maxLines: 2, align: TextAlign.center);

  Offset _nameAt(Label l) {
    final middle = note == null ? field.center.dy : 25 + 172 / 2 + 6, tall = l.text.contains('\n');
    return Offset((left + right - l.width) / 2, tall ? middle - l.height / 2 - l.cap * .05 : middle - l.capMiddle);
  }

  void paint(Canvas c) {
    final color = giftColor(gift), text = gift.carta;
    paintLetterPaper(c, _all, reverse: true);

    // The picture is printed in one flat ink, with the light where the thing is.
    c.save();
    c.clipRect(field);
    work(c, field, (cv, p) => cv.drawRect(field, p), Craft.letterpress, color: color, size: 96);
    final rays = Path();
    const n = 26;
    for (var i = 0; i < n; i++) {
      final a = (i + .2) * 2 * math.pi / n, b = (i + .72) * 2 * math.pi / n;
      rays.addPolygon([figure, figure + Offset(math.cos(a), math.sin(a)) * 900, figure + Offset(math.cos(b), math.sin(b)) * 900], true);
    }
    c.drawPath(rays, Paint()..color = Color.lerp(color, const Color(0xFFFFD896), .5)!.withValues(alpha: .27));
    c.drawRect(field, Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(figure, 330, [Color.lerp(color, const Color(0xFFFFC66E), .55)!.withValues(alpha: .62), const Color(0x00000000)]));
    c.drawRect(field, Paint()
      ..blendMode = BlendMode.multiply
      ..shader = ui.Gradient.radial(figure, 760, const [Color(0x00000000), Color(0x00000000), Color(0xB3100602)], const [0, .42, 1]));
    c.drawRect(field, grit(Grit.grain, BlendMode.overlay, .35, sx: .9));
    c.restore();
    // Under the band the paper falls into its shadow.
    c.drawRect(Rect.fromLTRB(field.left, field.bottom, field.right, field.bottom + 12), Paint()..shader = ui.Gradient.linear(Offset(0, field.bottom), Offset(0, field.bottom + 12), const [Color(0x66200E02), Color(0x00200E02)]));

    gild(c, _all, (cv, p) => cv.drawPath(_leaf, p), size: 30, across: true);
    final name = _name, at = _nameAt(name);
    gild(c, at & name.size, name.stampAt(at), size: name.cap);

    if (note case final n?) {
      final l = Label(n, Face.body(35, weight: 760), maxWidth: 464), tag = PlateShape(Rect.fromCenter(center: Offset((left + right) / 2, 221), width: l.width + 50, height: 54), corner: 9, cut: Cut.chamfer);
      paintShadow(c, tag.at(), lift: 6, strength: .8);
      paintMetal(c, tag, metal: Metal.brass, depth: 3.5, bevel: 3.5, groove: false, seed: 9, shine: 1.35, tarnish: .5);
      l.paint(c, l.centredOn(tag.rect.center), Craft.engraved, color: const Color(0xFF150900));
    }

    // The rule first and larger; the joke after it. What the house says before
    // anything else has a sign of its own.
    final hush = text.regra.contains(HushSign.text), top = hush ? 336.0 : field.bottom;
    if (hush) HushSign.paint(c, const Rect.fromLTWH(170, 268, 560, 64), lift: 8);
    final joke = Label(text.sabor, Face.body(34, weight: 560, italic: true, color: Tone.inkSoft), maxWidth: 780);
    final rule = Label(text.regra.replaceFirst(HushSign.text, '').trim(), Face.body(41, weight: 640, height: 1.19), maxWidth: 806, maxHeight: hush ? 98 : 148, maxLines: 3, align: TextAlign.center);
    final foot = _all.bottom - (hush ? 29 : 36) - joke.height, room = foot - top - 10;
    rule.paint(c, Offset((900 - rule.width) / 2, top + 8 + (room - rule.height) * .55), Craft.letterpress);
    joke.paint(c, Offset((900 - joke.width) / 2, foot), Craft.letterpress, color: Tone.inkSoft);
  }

  /// All the gold but the name: frame, band, halo, corners. The brass tag takes
  /// the place of the last of them.
  Path get _leaf => note == null ? _four : _three;
  static final _four = _gold(true), _three = _gold(false);
  static Path _gold(bool all) {
    final p = Path()..fillType = PathFillType.evenOdd;
    void line(RRect r, double w) => p
      ..addRRect(r)
      ..addRRect(r.deflate(w));
    line(frame, 4.6);
    p.addRect(Rect.fromLTRB(field.left, field.bottom - 2.4, field.right, field.bottom + 2.4));
    final halo = Path()..addOval(Rect.fromCircle(center: figure, radius: 113));
    p
      ..addPath(beadsAlong(halo, gap: 29.6, size: 15), Offset.zero)
      ..addOval(Rect.fromCircle(center: figure, radius: 102))
      ..addOval(Rect.fromCircle(center: figure, radius: 99.4));
    return p..addPath(cornerFans(field.deflate(9), 31, last: all), Offset.zero);
  }

  /// The same gold, white hot, for the light that runs over it.
  void glint(Canvas c) {
    final hot = Paint()..color = const Color(0xFFFFFBEA), name = _name;
    c.drawPath(_leaf, hot);
    name.stampAt(_nameAt(name))(c, hot);
  }

  static const thing = Rect.fromLTRB(-reach, -reach, reach, reach);

  /// Where a picture goes, whole and undistorted.
  static Rect whole(ui.Image p) {
    final k = math.min(thing.width / p.width, thing.height / p.height);
    return Rect.fromCenter(center: Offset.zero, width: p.width * k, height: p.height * k);
  }
}

class _GiftPainter extends CustomPainter {
  final _Face face;
  final ui.Image? picture;
  final Animation<double> show;
  final ValueNotifier<double> sweep;
  final double ratio;
  final Color light;
  _GiftPainter(this.face, this.picture, this.show, this.sweep, this.ratio, this.light) : super(repaint: Listenable.merge([show, sweep, Grit.epoch]));

  static const _dark = EdgeInsets.fromLTRB(34, 20, 34, 52);

  @override
  void paint(Canvas c, Size size) {
    final box = Offset.zero & size, out = box.inflate(8), dark = _dark.inflateRect(box);
    Bakery.draw(c, Bakery.get('letter shadow', dark, ratio / 2, (c) => paintShadow(c, Path()..addRect(box.deflate(2)), lift: 15)), dark);
    Bakery.draw(c, Bakery.get(face.key, out, ratio, face.paint), out, light: light);
    final glint = Bakery.get((face.key, 'glint'), box, ratio * .75, face.glint);
    final thing = _Face.thing.inflate(30);
    final object = Bakery.get(('gift thing', face.gift, picture), thing, ratio, (c) {
      final p = picture;
      if (p == null) return paintGift(c, _Face.thing, face.gift);
      c.drawImageRect(p, Offset.zero & Size(p.width.toDouble(), p.height.toDouble()), _Face.whole(p), Paint()..filterQuality = FilterQuality.medium);
    });

    // The thing falls on the card...
    final t = show.value, fall = Curves.easeInCubic.transform((t / .26).clamp(0, 1)), after = ((t - .26) / .2).clamp(0.0, 1.0);
    final k = 1 + .55 * (1 - fall) - .035 * math.sin(math.pi * after), at = _Face.figure;
    if (t > 0) {
      final shade = Bakery.get(('gift shade', face.gift, picture), thing, ratio / 3, (c) {
        c.saveLayer(thing, Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7)
          ..colorFilter = const ColorFilter.mode(Color(0xFF0A0300), BlendMode.srcIn));
        final p = picture;
        p == null ? paintGift(c, _Face.thing, face.gift) : c.drawImageRect(p, Offset.zero & Size(p.width.toDouble(), p.height.toDouble()), _Face.whole(p), Paint());
        c.restore();
      });
      final far = 11 + 70 * (1 - fall);
      Bakery.draw(c, shade, Rect.fromCenter(center: at.translate(far * .2, far), width: thing.width * (1 + .25 * (1 - fall)), height: thing.height * (1 + .25 * (1 - fall))), opacity: (.62 * fall).clamp(0, 1));
      Bakery.draw(c, object, Rect.fromCenter(center: at, width: thing.width * k, height: thing.height * k), opacity: math.min(1, t / .1), light: light);
    }

    // ...and the gold answers: a ring of light from there, then now and again
    // the lamp runs over it.
    final ring = ((t - .24) / .5).clamp(0.0, 1.0);
    void over(double x, double wide, double most) {
      const n = 11;
      final px = glint.width / size.width;
      for (var i = 0; i < n; i++) {
        final l = x + wide * (i / n - .5), r = l + wide / n, a = math.sin((i + .5) / n * math.pi);
        if (r <= 0 || l >= size.width) continue;
        final cut = Rect.fromLTRB(math.max(0, l), 0, math.min(size.width, r), size.height);
        c.drawImageRect(
          glint,
          Rect.fromLTRB(cut.left * px, 0, cut.right * px, glint.height.toDouble()),
          cut,
          Paint()
            ..isAntiAlias = false
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(0, 0, 0, a * most)
            ..colorFilter = ColorFilter.mode(light, BlendMode.modulate),
        );
      }
    }

    if (ring > 0 && ring < 1) over(at.dx + (size.width + 160 - at.dx) * Curves.easeOut.transform(ring), 300, .95 * (1 - ring * .5));
    if (sweep.value >= 0) over(-140 + (size.width + 280) * Curves.easeInOut.transform(sweep.value), 230, .6);
  }

  @override
  bool shouldRepaint(_GiftPainter old) => old.face.key != face.key || old.picture != picture || old.show != show || old.ratio != ratio || old.light != light;
}
