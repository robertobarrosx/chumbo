import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

Paint _pen(double w, Color color, [double blur = 0]) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w
    ..color = color;
  if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  return p;
}

/// What each person bets on in odd or even: the front of a book of matches with
/// three left in it, 760 x 250, top-left corner at seat-local (120, 1246).
///
/// The matches catch fire one by one with the knocks on the table; the tax seal
/// lights up like a lantern when this person's fingers are in place. It is not
/// told how many: nothing here may give that away.
///
/// Like the other two pieces in this file it arrives by itself: put it in a
/// `HudSlot(instant: true)`, which takes care of the way out.
class BetPlaque extends StatefulWidget {
  static const origin = Offset(120, 1246), size = Size(760, 250);

  /// 'PAR É SEU' or 'ÍMPAR É SEU'.
  final String text;

  /// What the seal says: 'PRONTO'.
  final String seal;
  final bool ready;

  /// Knocks so far, 0 to 3.
  final int beat;
  const BetPlaque({super.key, required this.text, this.seal = 'PRONTO', this.ready = false, this.beat = 0});

  @override
  State<BetPlaque> createState() => _BetPlaqueState();

  static const _matches = [80.0, 200.0, 320.0], _tip = 23.0, _top = 72.0;
  static const _stamp = Rect.fromLTWH(424, 4, 320, 96);
  static const _fireBox = Rect.fromLTRB(-116, -156, 116, 96), _headBox = Rect.fromLTRB(-28, -32, 28, 36);

  // ---- cardboard ----

  static void _book(Canvas c, Size s, String text) {
    final odd = !text.startsWith('P'), ink = odd ? const Color(0xFF103C47) : const Color(0xFF8C1A15), rnd = math.Random(odd ? 23 : 11);
    final flap = Rect.fromLTRB(0, _top, s.width, s.height), card = PlateShape(flap, corner: 7, cut: Cut.round), edge = card.at();

    // Behind the flap: the stubs of the ones already used, and the last three.
    paintShadow(c, Path()..addRect(Rect.fromLTRB(20, 48, s.width - 20, s.height)), lift: 16);
    for (var x = 20.0; x < s.width - 38; x += 20) {
      final y = 51 + rnd.nextDouble() * 14, stub = Path()..moveTo(x + 1, 96);
      stub.lineTo(x + 1, y + rnd.nextDouble() * 7);
      for (var i = 1; i < 5; i++) {
        stub.lineTo(x + 1 + 18 * i / 5, y + (rnd.nextDouble() - .5) * 8);
      }
      stub
        ..lineTo(x + 19, y + rnd.nextDouble() * 7)
        ..lineTo(x + 19, 96)
        ..close();
      c.drawPath(stub, Paint()..color = Color.lerp(const Color(0xFFC9AE7C), const Color(0xFFA88A58), rnd.nextDouble())!);
      c.save();
      c.clipPath(stub);
      c.drawPath(stub, _pen(5, const Color(0xFFF7ECD0), 1.2));
      c.drawRect(Rect.fromLTRB(x, 60, x + 20, 96), Paint()..shader = ui.Gradient.linear(Offset(x, 60), Offset(x, 80), const [Color(0x00000000), Color(0xB3140A04)]));
      c.restore();
    }
    for (final x in _matches) {
      final r = Rect.fromLTRB(x - 11, _tip, x + 11, 96);
      c.drawRect(r.shift(const Offset(5, 5)), Paint()..color = const Color(0x99140A04)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, const [Color(0xFFF4E3B8), Color(0xFFDDC08A), Color(0xFF9B7A48)], const [0, .55, 1]));
      c.drawRect(r, grit(Grit.brushed, BlendMode.multiply, .4, sx: .6, sy: .6, at: Offset(x * 3, 0), turn: math.pi / 2));
      c.drawRect(Rect.fromLTRB(x - 11, 58, x + 11, 96), Paint()..shader = ui.Gradient.linear(const Offset(0, 56), const Offset(0, 80), const [Color(0x00000000), Color(0xA6140A04)]));
      _head(c, Offset(x, _tip), burnt: false);
    }

    paintShadow(c, edge, lift: 9, strength: .8);
    for (var i = 8.0; i > 0; i--) {
      c.drawPath(edge.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFFB59A68), const Color(0xFF4A351C), i / 8)!);
    }
    c.save();
    c.clipPath(edge);
    c.drawRect(flap, Paint()..shader = ui.Gradient.linear(flap.topLeft, flap.bottomRight, const [Color(0xFFF7EACB), Color(0xFFE9D5A6), Color(0xFFD2B67E)], const [0, .55, 1]));

    // A sun rising behind the bet, as on the box the matches came in.
    final sun = Offset(s.width / 2, s.height + 60), rays = Path();
    for (var i = 0; i < 40; i++) {
      final a = math.pi + i * math.pi / 40, b = a + math.pi / 80;
      rays.addPolygon([sun, sun + Offset(math.cos(a), math.sin(a)) * 900, sun + Offset(math.cos(b), math.sin(b)) * 900], true);
    }
    c.saveLayer(flap, Paint());
    c.drawPath(rays, Paint()..color = const Color(0xFFD8922A));
    c.drawRect(flap, grit(Grit.wear, BlendMode.dstOut, .5, sx: .8));
    c.restore();

    // The band is ink all over but for the letters: those are bare cardboard.
    final band = Rect.fromLTRB(12, 103, s.width - 12, 231), type = Label(text, Face.title(116, spacing: 1), jitter: .3, seed: 4);
    final room = band.width - 48, narrow = math.min(1.0, room / type.width);
    c.drawRect(band, Paint()..color = const Color(0xFFF8EBCB));
    c.saveLayer(band.inflate(6), Paint());
    c.drawRect(band, Paint()..color = ink);
    c.save();
    c.translate(band.center.dx, band.center.dy + 11);
    c.scale(narrow, 1);
    type.stampAt(type.centredOn(Offset.zero))(c, Paint()..blendMode = BlendMode.dstOut);
    c.restore();
    c.drawRect(band, grit(Grit.wear, BlendMode.dstOut, .3, sx: .9, at: const Offset(70, 20)));
    c.drawRect(band, grit(Grit.cloud, BlendMode.dstOut, .1, sx: .8));
    c.restore();
    c.drawPath(card.at(6), _pen(3, ink.withValues(alpha: .85)));

    // What matches are struck on, and the two staples that hold it all.
    final strip = Rect.fromLTRB(0, 234, s.width, s.height);
    c.drawRect(strip, Paint()..color = const Color(0xFF33170F));
    c.drawRect(strip, grit(Grit.grain, BlendMode.overlay, .9, sx: .5));
    c.drawRect(strip, grit(Grit.speck, BlendMode.plus, .5, sx: .5, tint: const Color(0xFF9C5A3C)));
    for (var i = 0; i < 16; i++) {
      final x = rnd.nextDouble() * s.width, w = 30 + rnd.nextDouble() * 90;
      c.drawLine(Offset(x, 237 + rnd.nextDouble() * 11), Offset(x + w, 237 + rnd.nextDouble() * 11), _pen(.8 + rnd.nextDouble() * 1.6, Color.fromRGBO(214, 176, 132, .12 + rnd.nextDouble() * .3)));
    }
    for (final x in const [118.0, 600.0]) {
      final a = Offset(x, 242), b = Offset(x + 48, 241);
      c.drawLine(a.translate(0, 3), b.translate(0, 3), _pen(6, const Color(0xB3000000), 1.6));
      c.drawLine(a, b, _pen(5.4, const Color(0xFF7F8584)));
      c.drawLine(a.translate(1, -1.2), b.translate(-1, -1.2), _pen(1.8, const Color(0xFFE9EEEC)));
    }

    // Years in a pocket.
    c.drawRect(flap, grit(Grit.cloud, BlendMode.multiply, .28, sx: 1.7, at: const Offset(80, 140), tint: const Color(0xFF5A3B1C)));
    c.drawRect(flap, grit(Grit.grain, BlendMode.softLight, .5, sx: .8));
    c.drawPath(edge, _pen(20, const Color(0x59402008), 10));
    paintWear(c, edge, const Color(0xFFFFF6E0), .95, const Offset(90, 60));
    c.restore();
  }

  static void _head(Canvas c, Offset at, {required bool burnt}) {
    final egg = Path()
      ..moveTo(at.dx, at.dy - 22)
      ..cubicTo(at.dx + 15, at.dy - 22, at.dx + 18, at.dy - 4, at.dx + 17, at.dy + 6)
      ..cubicTo(at.dx + 16, at.dy + 18, at.dx + 9, at.dy + 24, at.dx, at.dy + 24)
      ..cubicTo(at.dx - 9, at.dy + 24, at.dx - 16, at.dy + 18, at.dx - 17, at.dy + 6)
      ..cubicTo(at.dx - 18, at.dy - 4, at.dx - 15, at.dy - 22, at.dx, at.dy - 22)
      ..close();
    final r = egg.getBounds(), tones = burnt ? const [Color(0xFF6B5A50), Color(0xFF241A16), Color(0xFF080504)] : const [Color(0xFFF2705A), Color(0xFFB8241B), Color(0xFF5C0D0A)];
    if (!burnt) c.drawPath(egg.shift(const Offset(5, 6)), Paint()..color = const Color(0x8C140A04)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    c.drawPath(egg, Paint()..shader = ui.Gradient.radial(at.translate(-6, -10), 36, tones, const [0, .42, 1]));
    c.save();
    c.clipPath(egg);
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, burnt ? 1 : .8, sx: burnt ? .32 : .4, at: at));
    c.restore();
  }

  // ---- fire ----

  /// Around the head of a match, which is at (0, 0).
  static void _fire(Canvas c) {
    c.drawCircle(const Offset(0, -24), 112, Paint()..shader = ui.Gradient.radial(const Offset(0, -24), 112, [Tone.ember.withValues(alpha: .5), Tone.ember.withValues(alpha: .17), Tone.ember.withValues(alpha: 0)], const [0, .42, 1]));
    Path tongue(double w, double h, double lean) => Path()
      ..moveTo(0, 25)
      ..cubicTo(-w * .95, 22, -w * 1.12, -h * .22, -w * .46 + lean * .3, -h * .55)
      ..cubicTo(-w * .2 + lean * .7, -h * .74, lean * .7, -h * .86, lean, -h)
      ..cubicTo(w * .12 + lean, -h * .8, w * .62 + lean * .4, -h * .6, w * .8, -h * .32)
      ..cubicTo(w * 1.16, h * .02, w * .8, 23, 0, 25)
      ..close();
    for (final (w, h, lean, blur, tones) in const [
      (31.0, 128.0, 10.0, 6.0, [Color(0x33FF6A12), Color(0xE6FF6C14), Color(0xE6FF7A1C)]),
      (22.0, 98.0, 7.0, 4.5, [Color(0x40FF9A2A), Color(0xB3FFA02E), Color(0x99FF8A20)]),
      (12.0, 60.0, 4.0, 3.5, [Color(0x80FFE9A8), Color(0xD9FFE9A8), Color(0x66FFC46A)]),
    ]) {
      c.drawPath(tongue(w, h, lean), Paint()
        ..blendMode = BlendMode.plus
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
        ..shader = ui.Gradient.linear(Offset(lean, -h), const Offset(0, 24), tones, const [0, .5, 1]));
    }
    c.drawOval(const Rect.fromLTWH(-17, 8, 34, 20), Paint()..color = const Color(0x803F6BFF)..blendMode = BlendMode.plus..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
  }

  // ---- seal ----

  static void _seal(Canvas c, String seal, bool lit) {
    const r = _stamp;
    // Perforated all around, like every stamp.
    final holes = Path(), nx = (r.width / 16).round(), ny = (r.height / 16).round();
    for (var i = 0; i <= nx; i++) {
      for (final y in [r.top, r.bottom]) {
        holes.addOval(Rect.fromCircle(center: Offset(r.left + r.width * i / nx, y), radius: 4.6));
      }
    }
    for (var i = 1; i < ny; i++) {
      for (final x in [r.left, r.right]) {
        holes.addOval(Rect.fromCircle(center: Offset(x, r.top + r.height * i / ny), radius: 4.6));
      }
    }
    final paper = pathOp(PathOperation.difference, Path()..addRect(r), holes);
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.rotate(.018);
    c.translate(-r.center.dx, -r.center.dy);
    if (lit) {
      for (final (blur, a) in const [(26.0, .85), (9.0, .9)]) {
        c.drawPath(paper, Paint()..color = Tone.ember.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
    } else {
      paintShadow(c, paper, lift: 7);
    }
    c.drawPath(paper, Paint()
      ..shader = lit
          ? ui.Gradient.radial(r.center, r.width * .56, const [Color(0xFFFFF6CF), Color(0xFFFFDB7E), Color(0xFFFFA63C)], const [0, .5, 1])
          : ui.Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFFA5936F), Color(0xFF8C7A58), Color(0xFF6F5F42)], const [0, .5, 1]));
    c.save();
    c.clipPath(paper);
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, lit ? .22 : .4, sx: .9, tint: const Color(0xFF7A4A18)));
    c.drawRect(r, grit(Grit.grain, BlendMode.softLight, .6, sx: .6));
    c.restore();
    final ink = lit ? const Color(0xFF2B0E03) : const Color(0xFF3B2B19);
    final box = Rect.fromLTWH(r.left + 26, r.center.dy - 23, 46, 46);
    work(c, r, (cv, p) {
      cv.drawRRect(RRect.fromRectAndRadius(r.deflate(12), const Radius.circular(3)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = p.color
        ..maskFilter = p.maskFilter);
      cv.drawRect(box, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = p.color
        ..maskFilter = p.maskFilter);
    }, Craft.rubber, color: ink, size: 40);
    // Ticked by hand: the light is not the only thing that tells.
    if (lit) {
      final tick = Path()
        ..moveTo(box.left + 8, box.top + 20)
        ..lineTo(box.left + 21, box.bottom - 9)
        ..lineTo(box.right + 10, box.top - 9);
      c.drawPath(tick, _pen(10, const Color(0xFF8E1410)));
    }
    final type = Label(seal, Face.title(58, spacing: 1), maxWidth: r.width - 112);
    type.paint(c, type.centredOn(Offset((box.right + 14 + r.right - 22) / 2, r.center.dy + 1)), Craft.rubber, color: ink);
    c.restore();
  }
}

class _BetPlaqueState extends State<BetPlaque> with TickerProviderStateMixin {
  /// Seconds of fire, and when each match caught it.
  final _time = ValueNotifier(0.0), _since = [0.0, 0.0, 0.0];
  late final Ticker _clock = createTicker((d) => _time.value = d.inMicroseconds / 1e6);

  /// Light of the seal: on at once, off in a breath.
  late final _lamp = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), reverseDuration: Pace.quick, value: widget.ready ? 1 : 0);

  @override
  void initState() {
    super.initState();
    if (widget.beat > 0) _clock.start();
  }

  @override
  void didUpdateWidget(BetPlaque old) {
    super.didUpdateWidget(old);
    if (old.ready != widget.ready) widget.ready ? _lamp.forward(from: 0) : _lamp.reverse(from: 1);
    if (widget.beat <= 0) {
      if (_clock.isActive) _clock.stop();
      _time.value = 0;
      return;
    }
    if (!_clock.isActive) _clock.start();
    for (var i = math.max(0, old.beat); i < math.min(3, widget.beat); i++) {
      _since[i] = old.beat <= 0 ? 0 : _time.value;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _lamp.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: [w.text, if (w.ready) w.seal].join('. '),
      child: SizedBox.fromSize(
        size: BetPlaque.size,
        child: Entrance(
          arrival: Arrival.slide,
          onLand: () => UiSounds.play(UiCue.cardLand),
          child: RepaintBoundary(
            child: Baked(
              bakeKey: ('bet', w.text),
              bleed: const EdgeInsets.fromLTRB(40, 10, 40, 60),
              paint: (c, s) => BetPlaque._book(c, s, w.text),
              child: CustomPaint(painter: _BetPainter(_time, _lamp, _since, w.beat, w.ready, w.seal, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
            ),
          ),
        ),
      ),
    );
  }
}

class _BetPainter extends CustomPainter {
  final ValueNotifier<double> time;
  final Animation<double> lamp;
  final List<double> since;
  final int beat;
  final bool ready;
  final String seal;
  final double ratio;
  final Color light;
  _BetPainter(this.time, this.lamp, this.since, this.beat, this.ready, this.seal, this.ratio, this.light) : super(repaint: Listenable.merge([time, lamp, Grit.epoch]));

  static final _sealBox = BetPlaque._stamp.inflate(64);

  @override
  void paint(Canvas canvas, Size size) {
    // All of it is painted when the plaque comes in, so that nothing is left for
    // the frame of a knock.
    final off = Bakery.get(('bet-seal', seal, false), _sealBox, ratio, (c) => BetPlaque._seal(c, seal, false));
    final on = Bakery.get(('bet-seal', seal, true), _sealBox, ratio, (c) => BetPlaque._seal(c, seal, true));
    final fire = Bakery.get('bet-fire', BetPlaque._fireBox, ratio, BetPlaque._fire);
    final coal = Bakery.get('bet-coal', BetPlaque._headBox, ratio, (c) => BetPlaque._head(c, Offset.zero, burnt: true));

    final glow = ready ? 1.0 : lamp.value;
    if (glow < 1) Bakery.draw(canvas, off, _sealBox, light: light);
    if (glow > 0) {
      final pop = ready ? 1 + .1 * (1 - Curves.easeOutCubic.transform(lamp.value)) : 1.0;
      Bakery.draw(canvas, on, Rect.fromCenter(center: _sealBox.center, width: _sealBox.width * pop, height: _sealBox.height * pop), opacity: glow);
    }

    final src = Offset.zero & Size(fire.width.toDouble(), fire.height.toDouble());
    for (var i = 0; i < math.min(3, beat); i++) {
      final t = time.value, age = math.max(0.0, t - since[i]), flare = math.max(0.0, 1 - age / .26);
      canvas.save();
      canvas.translate(BetPlaque._matches[i], BetPlaque._tip);
      Bakery.draw(canvas, coal, BetPlaque._headBox, opacity: math.min(1, age / .4));
      // Its foot stays on the match; the rest wavers.
      final sway = .07 * math.sin(t * 7.1 + i * 2.1) + .05 * math.sin(t * 12.7 + i * 4.4), tall = 1 + .06 * math.sin(t * 9.3 + i * 1.7) + .55 * flare * flare;
      canvas.transform((Matrix4.identity()
            ..setEntry(0, 1, -sway)
            ..scaleByDouble(1 + .5 * flare * flare, tall, 1, 1))
          .storage);
      final p = Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus;
      canvas.drawImageRect(fire, src, BetPlaque._fireBox, p);
      if (flare > 0) canvas.drawImageRect(fire, src, BetPlaque._fireBox, p..color = Color.fromRGBO(0, 0, 0, flare));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BetPainter old) => old.beat != beat || old.ready != ready || old.seal != seal || old.ratio != ratio || old.light != light;
}

/// What the fingers added up to: a giant number and whose it is, 760 x 250 in
/// the place of [BetPlaque]. Hot brass for the winner, cold iron for the other.
class SumPlaque extends StatelessWidget {
  static const origin = BetPlaque.origin, size = BetPlaque.size;

  /// Null when there is nothing to add, because nobody showed a finger.
  final int? sum;

  /// 'PAR' or 'ÍMPAR'; without a [sum], a word that stands on its own: 'NINGUÉM'.
  final String parity;

  /// What comes of it: 'Você leva um item'.
  final String detail;
  final bool mine;
  const SumPlaque({super.key, required this.sum, required this.parity, required this.detail, required this.mine});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    excludeSemantics: true,
    label: '${sum == null ? '' : '$sum, '}$parity. $detail',
    child: SizedBox.fromSize(
      size: size,
      child: Entrance(
        arrival: Arrival.drop,
        lean: .05,
        solid: true,
        onLand: () => UiSounds.play(UiCue.cardLand),
        child: RepaintBoundary(
          child: Baked(bakeKey: ('sum', sum, parity, detail, mine), bleed: const EdgeInsets.fromLTRB(70, 60, 70, 90), paint: _paint),
        ),
      ),
    ),
  );

  void _paint(Canvas c, Size s) {
    final shape = PlateShape(Offset.zero & s, corner: 32), ink = mine ? null : const Color(0xFFE8E2D4);
    paintShadow(c, shape.at(), lift: 24);
    if (mine) {
      for (final (blur, a) in const [(30.0, .7), (10.0, .75)]) {
        c.drawPath(shape.at(), Paint()..color = Tone.ember.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
    }
    paintMetal(c, shape, metal: mine ? Metal.brass : Metal.iron, seed: mine ? 57 : 91, depth: 12, bevel: 9, tarnish: mine ? .45 : .8, shine: mine ? 1.5 : 1.1);
    if (mine) c.drawPath(shape.at(3), _pen(4, const Color(0xCCFFE7A6)));
    const split = 210.0;
    if (sum != null) {
      final number = Label('$sum', Face.title(246));
      number.paint(c, number.centredOn(Offset(split / 2 + 8, s.height / 2)), Craft.engraved, color: ink);
      c.save();
      c.translate(split, s.height / 2);
      c.rotate(math.pi / 2);
      final rule = rulePath(Offset.zero, 168, weight: 5);
      work(c, rule.getBounds(), (cv, p) => cv.drawPath(rule, p), Craft.engraved, color: ink, size: 40);
      c.restore();
    }
    final left = sum == null ? 40.0 : split + 14, wide = s.width - left - 40, mid = left + wide / 2;
    // A word on its own may have tails: it leaves them room above the detail.
    final what = Label(parity, Face.title(sum == null ? 126 : 142, spacing: 2), maxWidth: wide), note = Label(detail, Face.body(47, weight: 740), maxWidth: wide);
    what.paint(c, what.centredOn(Offset(mid, sum == null ? 90 : 99)), Craft.engraved, color: ink);
    note.paint(c, Offset(mid - note.width / 2, (sum == null ? 203 : 200) - note.height / 2), Craft.engraved, color: ink);
  }
}

/// Go! A price star out of the window of the bar, slammed on the table: 500 x
/// 250, top-left corner at seat-local (250, 1246). Readable from the first
/// frame, in place after 90 ms.
///
/// It makes no sound of its own: the signal belongs to the game.
class GoStamp extends StatefulWidget {
  static const origin = Offset(250, 1246), size = Size(500, 250);
  final String text;
  const GoStamp({super.key, this.text = 'JÁ!'});

  /// Paints it ahead of time. [ratio] is the pixel ratio of the core.
  static void prepare(double ratio, [String text = 'JÁ!']) => _star(ratio, text);

  static final _box = const EdgeInsets.fromLTRB(40, 26, 40, 76).inflateRect(Offset.zero & size);
  static ui.Image _star(double ratio, String text) => Bakery.get(('go', text), _box, ratio, (c) => _paint(c, text));

  @override
  State<GoStamp> createState() => _GoStampState();

  static void _paint(Canvas c, String text) {
    Path star(double k) {
      final rnd = math.Random(5), mid = size.center(Offset.zero);
      return Path()
        ..addPolygon([
          for (var i = 0; i < 44; i++)
            () {
              final a = -math.pi / 2 + (i + (rnd.nextDouble() - .5) * .35) * math.pi / 22, r = i.isEven ? 1 - rnd.nextDouble() * .07 : .8 + rnd.nextDouble() * .03;
              return mid + Offset(math.cos(a) * (size.width / 2 * r - k), math.sin(a) * (size.height / 2 * r - k * .8));
            }(),
        ], true);
    }

    final edge = star(0), r = edge.getBounds();
    paintShadow(c, edge, lift: 24);
    for (var i = 6.0; i > 0; i--) {
      c.drawPath(edge.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFFB98A2E), const Color(0xFF4F330C), i / 6)!);
    }
    c.drawPath(edge, Paint()..shader = ui.Gradient.radial(r.center.translate(-60, -50), 300, const [Color(0xFFFFE37A), Color(0xFFFFC52E), Color(0xFFE8961A)], const [0, .5, 1]));
    c.save();
    c.clipPath(edge);
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .3, sx: 1.2, tint: const Color(0xFF9A5A10)));
    c.drawRect(r, grit(Grit.grain, BlendMode.softLight, .6, sx: .7));
    c.saveLayer(r, Paint());
    c.drawPath(star(17), _pen(9, const Color(0xFFB01A12)));
    c.drawRect(r, grit(Grit.wear, BlendMode.dstOut, .35, sx: .8));
    c.restore();
    paintWear(c, edge, const Color(0xFFFFF8DC), .8);
    c.restore();

    // Painted with a brush, red under black, a little out of register.
    final type = Label(text, Face.title(168), maxWidth: 320, jitter: .5, seed: 8), at = type.centredOn(size.center(const Offset(9, 3)));
    c.saveLayer(r, Paint());
    type.stampAt(at.translate(6, 6))(c, Paint()..color = const Color(0xFFB01A12));
    type.stampAt(at)(c, Paint()..color = const Color(0xFF190803));
    c.drawRect(r, grit(Grit.wear, BlendMode.dstOut, .22, sx: .9, at: const Offset(30, 80)));
    c.restore();
  }
}

class _GoStampState extends State<GoStamp> with SingleTickerProviderStateMixin {
  static const _fall = 90, _all = 380;
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: _all))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    excludeSemantics: true,
    label: widget.text,
    child: SizedBox.fromSize(
      size: GoStamp.size,
      child: RepaintBoundary(child: CustomPaint(painter: _GoPainter(_c, widget.text, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)))),
    ),
  );
}

class _GoPainter extends CustomPainter {
  final Animation<double> t;
  final String text;
  final double ratio;
  final Color light;
  _GoPainter(this.t, this.text, this.ratio, this.light) : super(repaint: Listenable.merge([t, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final ms = t.value * _GoStampState._all, down = math.min(1.0, ms / _GoStampState._fall), after = ((ms - _GoStampState._fall) / (_GoStampState._all - _GoStampState._fall)).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    if (down >= 1 && after < 1) {
      // The dust it throws up.
      final dust = _pen(7 * (1 - after), Color.fromRGBO(255, 232, 184, .8 * (1 - after)));
      for (var i = 0; i < 18; i++) {
        final a = (i + .5) * math.pi / 9, d = Offset(math.cos(a) * 1.75, math.sin(a)), far = 118 + 46 * Curves.easeOutCubic.transform(after);
        canvas.drawLine(d * far, d * (far + 22 * (1 - after)), dust);
      }
    }
    final s = 1 + .36 * (1 - Curves.easeInQuad.transform(down)) - .05 * math.sin(math.pi * after) * (1 - after);
    canvas.rotate(-.05 - .06 * (1 - down));
    canvas.scale(s);
    canvas.translate(-size.width / 2, -size.height / 2);
    Bakery.draw(canvas, GoStamp._star(ratio, text), GoStamp._box, light: light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GoPainter old) => old.text != text || old.ratio != ratio || old.light != light;
}
