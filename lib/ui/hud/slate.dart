import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The slate of the bar, pushed over the tray for the games two people play at
/// once: 920 x 440, top-left corner at seat-local (40, 1540), turned by you.
/// Everything inside its frame is [field], where the fingers count. The wood
/// goes past the box: a little all around, and 70 at the bottom, where the
/// ledge for the chalk hides the candles that would look cut in half.
///
/// It knows nothing about fingers on purpose: whatever it shows, both people may
/// see. Put it in a `HudSlot(edge: SlateBoard.travel)` and it comes in over the
/// edge of the phone and goes back the same way.
class SlateBoard extends StatefulWidget {
  static const origin = Offset(40, 1540), size = Size(920, 440), travel = 780.0, redChalk = Color(0xFFFFA08A);

  /// In the slate's own pixels: where to touch, and where your big mark goes.
  static const field = Rect.fromLTWH(20, 20, 880, 400), mark = Offset(460, 205);

  /// Enormous, either side of the mark: 'SEGURE' and 'A CORDA'. An article goes
  /// over its word as a small one, so that the word itself can fill its side.
  final String left, right;

  /// Chalked at the top when there are no big words (a hand hides the rest),
  /// under the mark when there are. Words without a line are a verdict: there
  /// is no mark either, and they take the whole slate, one over the other.
  final String line;

  /// [line] in red, underlined: something is being done wrong.
  final bool warning;

  /// Two fingertips in chalk, the second one dashed: one, or two.
  final bool fingers;

  /// The whole field lights up: hit it anywhere.
  final bool lit;

  /// A result as big as the slate allows, '6,41', with [line] under it, when
  /// there is nothing left to touch. With a [warning] it is the worse one.
  final String number;
  const SlateBoard({super.key, this.left = '', this.right = '', required this.line, this.warning = false, this.fingers = false, this.lit = false, this.number = ''});

  /// Chalks up ahead of time what will have to be there on the very frame of a
  /// signal. [ratio] is the pixel ratio of the core.
  static void prepare(double ratio, {String left = '', String right = '', bool lit = false}) {
    _slate(ratio);
    if (lit) _glow(ratio);
    if ('$left$right'.isNotEmpty) _big(ratio, left, right, lit);
  }

  static final _box = const EdgeInsets.fromLTRB(66, 40, 66, 116).inflateRect(Offset.zero & size), _inside = field.inflate(20);
  static ui.Image _slate(double ratio) => Bakery.get('slate-board', _box, ratio, _board);

  /// Nothing but light: half the density is plenty.
  static ui.Image _glow(double ratio) => Bakery.get('slate-glow', _inside, ratio * .5, _ember);

  // What is chalked on it is kept without the bare stone around: every one of these
  // stays on the shelf for the whole match.

  /// Both words with what stands over them and, when [lit], the bursts in the corners.
  static Rect _band(bool lit) => Rect.fromLTRB(_inside.left, lit ? 24 : 88, _inside.right, lit ? 358 : 308);
  static ui.Image _big(double ratio, String left, String right, bool lit) =>
      Bakery.get(('slate-words', left, right, lit), _band(lit), ratio, (c) => _words(c, left, right, lit: lit));

  static const _tips = Rect.fromLTRB(304, 176, 616, 420);

  @override
  State<SlateBoard> createState() => _SlateBoardState();

  // ---- wood and stone ----

  static void _board(Canvas c) {
    final outer = (Offset.zero & size).inflate(16), shape = PlateShape(outer, corner: 9, cut: Cut.round), edge = shape.at(), rnd = math.Random(31);
    paintShadow(c, edge, lift: 20);
    for (var i = 9.0; i > 0; i--) {
      c.drawPath(edge.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFF3A2212), const Color(0xFF120905), i / 9)!);
    }

    // Four boards mitred at the corners, each with the grain along its length.
    final o = [outer.topLeft, outer.topRight, outer.bottomRight, outer.bottomLeft], n = [field.topLeft, field.topRight, field.bottomRight, field.bottomLeft];
    c.save();
    c.clipPath(edge);
    for (var i = 0; i < 4; i++) {
      final next = (i + 1) % 4, upright = i.isOdd, side = Path()..addPolygon([o[i], o[next], n[next], n[i]], true), b = side.getBounds();
      final tones = switch (i) {
        0 => const [Color(0xFFC08B55), Color(0xFF9A6A3E), Color(0xFF5C3A20)],
        2 => const [Color(0xFFAE7B49), Color(0xFF7F5532), Color(0xFF452A15)],
        _ => const [Color(0xFF7E5533), Color(0xFF9C6B40), Color(0xFF6A4527)],
      };
      final off = Offset(rnd.nextDouble() * 900, rnd.nextDouble() * 900), turn = upright ? math.pi / 2 : 0.0;
      c.save();
      c.clipPath(side);
      c.drawRect(b, Paint()..shader = ui.Gradient.linear(upright ? b.centerLeft : b.topCenter, upright ? b.centerRight : b.bottomCenter, tones, const [0, .45, 1]));
      c.drawRect(b, grit(Grit.figure, BlendMode.overlay, .9, sx: 2.6, sy: .34, at: off, turn: turn));
      c.drawRect(b, grit(Grit.brushed, BlendMode.multiply, .34, sx: 1.6, sy: .7, at: off, turn: turn));
      c.drawRect(b, grit(Grit.cloud, BlendMode.multiply, .42, sx: 1.6, at: off, tint: const Color(0xFF2B170B)));
      c.restore();
    }
    for (var i = 0; i < 4; i++) {
      // The joint has opened with the years.
      c.drawLine(o[i], n[i], _pen(2.4, const Color(0xD9090402)));
      c.drawLine(o[i].translate(i == 1 || i == 2 ? -2 : 2, .6), n[i].translate(i == 1 || i == 2 ? -2 : 2, .6), _pen(1, const Color(0x4DFFDDAA)));
    }
    paintWear(c, edge, const Color(0xFFFFE2B4), .8);
    paintWear(c, Path()..addRect(field.inflate(3)), const Color(0xFFFFDDA8), .7, const Offset(210, 40));
    c.drawPath(edge, _pen(5, const Color(0x8C140803), 2.4));
    for (final (i, at) in o.indexed) {
      for (final t in const [.34, .7]) {
        final p = Offset.lerp(at, n[i], t)! + (t < .5 ? const Offset(7, -3) : const Offset(-6, 4)) * (i.isEven ? 1 : -1);
        c.drawCircle(p.translate(0, 1.2), 4.4, Paint()..color = const Color(0x66FFE4B8));
        c.drawCircle(p, 4.2, Paint()..shader = ui.Gradient.radial(p.translate(-1, -1.4), 5, const [Color(0xFF8D877E), Color(0xFF2B2622), Color(0xFF0E0B09)], const [0, .55, 1]));
      }
    }
    c.restore();
    _stone(c);
    _ledge(c, rnd);
  }

  /// Nailed under the frame, with a groove full of dust, two bits of white
  /// chalk, one of red and the rag that wipes it all.
  static void _ledge(Canvas c, math.Random rnd) {
    final r = Rect.fromLTRB(-28, 450, size.width + 28, 502), plank = PlateShape(r, corner: 8, cut: Cut.round).at();
    paintShadow(c, plank, lift: 17);
    for (var i = 9.0; i > 0; i--) {
      c.drawPath(plank.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFF4A2C17), const Color(0xFF150A05), i / 9)!);
    }
    c.save();
    c.clipPath(plank);
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFCB985F), Color(0xFFA67445), Color(0xFF7C5230)], const [0, .5, 1]));
    c.drawRect(r, grit(Grit.figure, BlendMode.overlay, .9, sx: 3.2, sy: .3, at: const Offset(310, 90)));
    c.drawRect(r, grit(Grit.brushed, BlendMode.multiply, .3, sx: 1.8, sy: .7));
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .4, sx: 2, tint: const Color(0xFF2B170B)));
    final groove = RRect.fromRectAndRadius(Rect.fromLTRB(16, 461, size.width - 16, 491), const Radius.circular(15));
    c.drawRRect(groove.shift(const Offset(0, 1.6)), Paint()..color = const Color(0x8CFFDFAE));
    c.drawRRect(groove, Paint()..shader = ui.Gradient.linear(groove.outerRect.topCenter, groove.outerRect.bottomCenter, const [Color(0xFF190D06), Color(0xFF3C2414), Color(0xFF6B452A)], const [0, .5, 1]));
    c.save();
    c.clipRRect(groove);
    c.drawRect(r, grit(Grit.figure, BlendMode.overlay, .5, sx: 3.2, sy: .3));
    for (var i = 0; i < 46; i++) {
      final x = 30 + rnd.nextDouble() * (size.width - 60), w = 12 + rnd.nextDouble() * 60;
      c.drawOval(Rect.fromCenter(center: Offset(x, 482 + rnd.nextDouble() * 7), width: w, height: 3 + rnd.nextDouble() * 6), Paint()
        ..color = Color.fromRGBO(226, 222, 208, .05 + rnd.nextDouble() * .16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2));
    }
    c.restore();
    c.restore();
    paintWear(c, plank, const Color(0xFFFFE6BC), .85, const Offset(40, 330));
    for (final (x, y, len, turn, red) in const [(676.0, 475.0, 62.0, .03, false), (764.0, 477.0, 84.0, -.02, false), (846.0, 476.0, 46.0, .06, true)]) {
      _stick(c, Offset(x, y), len, turn, red, rnd);
    }
    _rag(c);
  }

  static void _stick(Canvas c, Offset at, double len, double turn, bool red, math.Random rnd) {
    final lit = red ? const Color(0xFFE88A72) : const Color(0xFFFFFBEE), mid = red ? const Color(0xFFB64B3A) : const Color(0xFFD9D3C2), dark = red ? const Color(0xFF5E1D16) : const Color(0xFF7E7766);
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    final r = Rect.fromCenter(center: Offset.zero, width: len, height: 18);
    // One end worn down by writing.
    final body = Path()
      ..moveTo(r.left + 3, r.top)
      ..lineTo(r.right - 13, r.top + .4)
      ..quadraticBezierTo(r.right - 1, r.top + 3, r.right, r.center.dy + 1)
      ..quadraticBezierTo(r.right - 3, r.bottom - 2, r.right - 16, r.bottom)
      ..lineTo(r.left + 3, r.bottom)
      ..quadraticBezierTo(r.left - 2, r.center.dy, r.left + 3, r.top);
    c.drawPath(body.shift(const Offset(1, 5)), Paint()..color = const Color(0xB3080301)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    c.drawPath(body, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [mid, lit, mid, dark], const [0, .3, .62, 1]));
    c.save();
    c.clipPath(body);
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .5, at: at));
    c.drawOval(Rect.fromCenter(center: Offset(r.left + 2, 0), width: 7, height: 17), Paint()..color = Color.lerp(mid, lit, .4)!);
    c.restore();
    c.restore();
  }

  /// A dishcloth folded in two, grey with chalk, a corner of it over the lip.
  static void _rag(Canvas c) {
    void layer(Path cloth, List<Color> tones, double lift) {
      final r = cloth.getBounds();
      paintShadow(c, cloth, lift: lift);
      c.drawPath(cloth, Paint()..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, tones, const [0, .55, 1]));
      c.save();
      c.clipPath(cloth);
      c.drawRect(r, grit(Grit.brushed, BlendMode.multiply, .34, sx: .42, sy: .42));
      c.drawRect(r, grit(Grit.brushed, BlendMode.multiply, .3, sx: .42, sy: .42, turn: math.pi / 2));
      c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: .9, tint: const Color(0xFF4A3A2A)));
      // Red stripes near the hem, as they all have.
      for (final (x, w) in const [(22.0, 7.0), (34.0, 2.6)]) {
        c.drawPath(Path()
          ..moveTo(r.right - x, r.top)
          ..quadraticBezierTo(r.right - x + 5, r.center.dy, r.right - x - 3, r.bottom), _pen(w, const Color(0xBF9C2A1E)));
      }
      for (final (x1, y1, x2, y2, x3, y3, w) in [
        (r.left - 6, r.top + r.height * .36, r.left + 70, r.top + r.height * .2, r.right + 6, r.top + r.height * .42, 7.0),
        (r.left + 24, r.bottom + 4, r.left + 60, r.top + r.height * .55, r.left + 128, r.top + r.height * .62, 9.0),
      ]) {
        final fold = Path()
          ..moveTo(x1, y1)
          ..quadraticBezierTo(x2, y2, x3, y3);
        c.drawPath(fold.shift(const Offset(0, 4)), _pen(w, const Color(0x73291B10), 3.4));
        c.drawPath(fold, _pen(w * .5, const Color(0x73FFF9EA), 1.8));
      }
      c.drawPath(cloth, _pen(3, const Color(0x8C1C1109), 1.8));
      c.restore();
    }

    layer(
      Path()
        ..moveTo(70, 459)
        ..cubicTo(120, 450, 186, 456, 224, 453)
        ..cubicTo(233, 470, 226, 492, 232, 516)
        ..cubicTo(204, 522, 184, 513, 158, 517)
        ..cubicTo(126, 520, 96, 510, 64, 512)
        ..cubicTo(60, 494, 68, 476, 70, 459)
        ..close(),
      const [Color(0xFFA3967F), Color(0xFF85775F), Color(0xFF5A4C3A)],
      9,
    );
    layer(
      Path()
        ..moveTo(62, 452)
        ..cubicTo(104, 441, 160, 449, 214, 443)
        ..cubicTo(222, 458, 212, 480, 219, 499)
        ..cubicTo(178, 508, 120, 496, 58, 503)
        ..cubicTo(52, 486, 64, 470, 62, 452)
        ..close(),
      const [Color(0xFFEFE6D2), Color(0xFFCFC2A8), Color(0xFF948468)],
      7,
    );
    // Where it wiped.
    c.drawOval(const Rect.fromLTWH(84, 454, 84, 26), Paint()..color = const Color(0x80F6F4EC)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
  }

  static Paint _pen(double w, Color color, [double blur = 0]) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = color;
    if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    return p;
  }

  static void _stone(Canvas c) {
    const r = field;
    final rnd = math.Random(7), stone = RRect.fromRectAndRadius(r, const Radius.circular(5));
    c.drawRRect(stone.shift(const Offset(0, 2.4)), Paint()..color = const Color(0x73FFDFB0));
    c.drawRRect(stone, Paint()..color = const Color(0xFF20282A));
    c.save();
    c.clipRRect(stone);
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .5, sx: 1.1));
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 2.6, tint: const Color(0xFF0E1213)));
    c.drawRect(r, grit(Grit.cloud, BlendMode.plus, .1, sx: 4.2, sy: 1.4, turn: -.25, tint: const Color(0xFFB9C2BE)));

    // Wiped by the same arm, night after night.
    for (var i = 0; i < 15; i++) {
      final at = Offset(r.left + rnd.nextDouble() * r.width, r.top + r.height * (.75 + rnd.nextDouble() * 1.1)), rad = 190 + rnd.nextDouble() * 330;
      c.drawArc(Rect.fromCircle(center: at, radius: rad), -math.pi * (.82 - rnd.nextDouble() * .3), .5 + rnd.nextDouble() * .7, false, _pen(26 + rnd.nextDouble() * 70, Color.fromRGBO(196, 206, 200, .022 + rnd.nextDouble() * .04), 12)..blendMode = BlendMode.plus);
    }

    // Old scores nobody managed to rub out.
    c.saveLayer(r, Paint()..color = const Color.fromRGBO(0, 0, 0, .085));
    for (final (x, y, n, s) in const [(92.0, 82.0, 5, .9), (190.0, 74.0, 3, .8), (800.0, 90.0, 5, .85), (98.0, 352.0, 4, .8), (786.0, 356.0, 5, .9), (872.0, 348.0, 2, .8)]) {
      _tally(c, Offset(x, y), n, s, rnd);
    }
    c.restore();

    // Scratches: most of them hairs, a few that somebody meant.
    for (var i = 0; i < 74; i++) {
      final a = Offset(r.left + rnd.nextDouble() * r.width, r.top + rnd.nextDouble() * r.height), deep = i % 12 == 0;
      final ang = rnd.nextDouble() * math.pi, len = deep ? 60 + rnd.nextDouble() * 170 : 8 + math.pow(rnd.nextDouble(), 2) * 90;
      final d = Offset(math.cos(ang), math.sin(ang)) * len.toDouble(), bend = Offset(-d.dy, d.dx) * ((rnd.nextDouble() - .5) * .16);
      final p = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(a.dx + d.dx / 2 + bend.dx, a.dy + d.dy / 2 + bend.dy, a.dx + d.dx, a.dy + d.dy);
      if (deep) c.drawPath(p.shift(const Offset(0, -1.2)), _pen(1.5, const Color(0x99060809)));
      c.drawPath(p, _pen(deep ? 1.5 : .9, Color.fromRGBO(202, 212, 208, deep ? .26 : .06 + rnd.nextDouble() * .13)));
    }
    c.drawRect(r, Paint()
      ..blendMode = BlendMode.softLight
      ..shader = ui.Gradient.radial(Offset(r.center.dx - 120, r.top - 40), 620, const [Color(0x80FFE3B4), Color(0x00FFE3B4)]));

    // The frame stands proud of the stone and throws its shadow on it.
    c.drawRRect(stone.shift(const Offset(0, -5)), _pen(24, const Color(0xD9000000), 9));
    c.drawRRect(stone, _pen(7, const Color(0xB3000000), 2.6));
    c.restore();
  }

  static void _tally(Canvas c, Offset at, int n, double k, math.Random rnd) => _chalk(c, Rect.fromCenter(center: at, width: 130, height: 90), (cv, p) {
    for (var i = 0; i < math.min(4, n); i++) {
      final x = at.dx + (i - 1.5) * 19 * k, lean = (rnd.nextDouble() - .4) * 7;
      cv.drawLine(Offset(x + lean, at.dy - 27 * k), Offset(x - lean, at.dy + 27 * k), p);
    }
    if (n == 5) cv.drawLine(at.translate(-42 * k, 16 * k), at.translate(42 * k, -17 * k), p);
  }, 6);

  // ---- light ----

  /// The glow that means "here" everywhere on this table, all along the frame;
  /// the middle stays calm for what is drawn over it.
  static void _ember(Canvas c) {
    final r = RRect.fromRectAndRadius(field, const Radius.circular(5));
    c.drawRRect(r, Paint()..shader = ui.Gradient.radial(mark, 540, [Tone.ember.withValues(alpha: .06), Tone.ember.withValues(alpha: .1), Tone.ember.withValues(alpha: .36)], const [0, .5, 1]));
    c.save();
    c.clipRect(field.inflate(30));
    for (final (w, a, blur) in const [(64.0, .32, 22.0), (26.0, .5, 9.0), (10.0, .85, 3.0)]) {
      c.drawRRect(r, _pen(w, Tone.ember.withValues(alpha: a), blur));
    }
    c.restore();
    c.drawRRect(r, _pen(4, const Color(0xFFFFDF9A)));
  }

  // ---- chalk ----

  static void _chalk(Canvas c, Rect area, void Function(Canvas c, Paint p) draw, double w, {Color? color}) => work(
    c,
    area,
    (cv, p) => draw(
      cv,
      p
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w,
    ),
    Craft.chalk,
    size: 40,
    color: color,
  );

  /// Room for a word between the frame and the mark, and its middle.
  static const _room = 278.0, _far = 287.0;

  /// The article, if any, and the word that matters.
  static (String?, String) _split(String s) {
    final at = s.indexOf(' ');
    return at > 0 && at <= 2 ? (s.substring(0, at), s.substring(at + 1)) : (null, s);
  }

  /// The size both words share, and how much they are narrowed: height carries
  /// across a table better than width.
  static (double, double) setting(String left, String right) {
    var em = .1;
    for (final s in [left, right]) {
      if (s.isNotEmpty) em = math.max(em, Label(_split(s).$2, Face.title(100)).width / 100);
    }
    final narrow = (_room / (em * 98)).clamp(.72, .9);
    return (math.min(124, _room / (em * narrow)), narrow);
  }

  static void _verdict(Canvas c, String first, String second, Color? color) {
    final rows = [for (final s in [first, second]) if (s.isNotEmpty) s];
    var size = 156.0;
    for (final s in rows) {
      size = math.min(size, Label(s, Face.title(156), maxWidth: 800).cap);
    }
    for (final (i, s) in rows.indexed) {
      final l = Label(s, Face.title(size), jitter: .55, seed: 3 + i);
      l.paint(c, l.centredOn(Offset(field.center.dx, field.center.dy + 6 + (i - (rows.length - 1) / 2) * (size * .74 + 58))), Craft.chalk, color: color);
    }
  }

  static void _result(Canvas c, String number, String line, {required bool pays}) {
    final n = Label(number, Face.title(262), maxWidth: 800, jitter: .4, seed: 3), l = Label(line, Face.body(70, weight: 780), maxWidth: 800, jitter: .35);
    final color = pays ? redChalk : null, at = Offset(field.center.dx - l.width / 2, field.bottom - 80 - l.height / 2);
    // The tail of the comma hangs far below the figures: the line keeps clear of it.
    n.paint(c, n.centredOn(Offset(field.center.dx, field.top + 131)), Craft.chalk, color: color);
    l.paint(c, at, Craft.chalk, color: color);
    if (pays) _underline(c, at.dx + 6, at.dx + l.width - 6, at.dy + l.height + 7, color);
  }

  /// Twice, by a hand that means it.
  static void _underline(Canvas c, double a, double b, double y, Color? color) {
    final p = Path()
      ..moveTo(a, y)
      ..quadraticBezierTo((a + b) / 2, y - 7, b, y - 1)
      ..moveTo(b - 24, y + 11)
      ..quadraticBezierTo((a + b) / 2, y + 5, a + 46, y + 13);
    _chalk(c, Rect.fromLTRB(a, y - 12, b, y + 20), (cv, paint) => cv.drawPath(p, paint), 6, color: color);
  }

  static void _words(Canvas c, String left, String right, {required bool lit}) {
    final (size, narrow) = setting(left, right);
    final pair = [(left, mark.dx - _far), (right, mark.dx + _far)];
    final small = pair.any((s) => _split(s.$1).$1 != null);
    for (final (i, (text, x)) in pair.indexed) {
      if (text.isEmpty) continue;
      final (article, word) = _split(text);
      final l = Label(word, Face.title(size), jitter: .55, seed: 3 + i), at = l.centredOn(Offset.zero);
      c.save();
      c.translate(x, mark.dy + (small ? 14 : 0));
      c.save();
      c.scale(narrow, 1);
      if (lit) {
        for (final (blur, a) in const [(16.0, .22), (5.0, .4)]) {
          l.stampAt(at)(c, Paint()..color = Tone.ember.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
        }
      }
      l.paint(c, at, Craft.chalk, color: lit ? const Color(0xFFFFF6E2) : null);
      c.restore();
      if (small) {
        // Over the word: the article between two rules, or a lozenge.
        final y = -size * .37 - 44;
        if (article == null) {
          final rule = rulePath(Offset(0, y), 210, weight: 5);
          work(c, rule.getBounds(), (cv, p) => cv.drawPath(rule, p), Craft.chalk, size: 40);
        } else {
          final a = Label(article, Face.title(66), seed: 5);
          a.paint(c, a.centredOn(Offset(0, y)), Craft.chalk);
          _chalk(c, Rect.fromCenter(center: Offset(0, y), width: 230, height: 20), (cv, p) {
            for (final s in const [-1.0, 1.0]) {
              cv.drawLine(Offset(s * (a.width / 2 + 18), y), Offset(s * 105, y + s), p);
            }
          }, 4.4);
        }
      }
      c.restore();
    }
    if (lit) {
      // Little bursts in the corners: any place will do.
      for (final (x, y, turn) in const [(68.0, 72.0, .2), (852.0, 72.0, .5), (68.0, 310.0, .9), (852.0, 310.0, .1)]) {
        _chalk(c, Rect.fromCircle(center: Offset(x, y), radius: 42), (cv, p) {
          for (var i = 0; i < 8; i++) {
            final a = turn + i * math.pi / 4, d = Offset(math.cos(a), math.sin(a));
            cv.drawLine(Offset(x, y) + d * 15, Offset(x, y) + d * (i.isEven ? 35 : 27), p);
          }
        }, 5.5);
      }
    }
  }

  static void _hand(Canvas c) {
    const h = 54.0, foot = 432.0;
    c.save();
    c.clipRect(field.deflate(3));
    for (final (i, (x, y)) in [(mark.dx - 72, 238.0), (mark.dx + 72, 216.0)].indexed) {
      final skin = Path()
        ..moveTo(x - h * 1.05, foot)
        ..cubicTo(x - h * 1.02, foot - 50, x - h * 1.13, y + h * 2.9, x - h, y + h * 2.1)
        ..cubicTo(x - h * .92, y + h * 1.5, x - h * 1.03, y + h, x - h * .93, y + h * .74)
        ..cubicTo(x - h * .8, y + h * .2, x - h * .44, y, x, y)
        ..cubicTo(x + h * .44, y, x + h * .8, y + h * .2, x + h * .93, y + h * .74)
        ..cubicTo(x + h * 1.03, y + h, x + h * .92, y + h * 1.5, x + h, y + h * 2.1)
        ..cubicTo(x + h * 1.13, y + h * 2.9, x + h * 1.02, foot - 50, x + h * 1.05, foot);
      final inside = Path()
        ..moveTo(x - h * .55, y + h * 1.14)
        ..cubicTo(x - h * .62, y + h * .52, x - h * .42, y + h * .22, x, y + h * .22)
        ..cubicTo(x + h * .42, y + h * .22, x + h * .62, y + h * .52, x + h * .55, y + h * 1.14)
        ..quadraticBezierTo(x, y + h * 1.52, x - h * .55, y + h * 1.14)
        ..moveTo(x - h * .5, y + h * 2.32)
        ..quadraticBezierTo(x, y + h * 2.5, x + h * .46, y + h * 2.3)
        ..moveTo(x - h * .34, y + h * 2.6)
        ..quadraticBezierTo(x, y + h * 2.72, x + h * .3, y + h * 2.58);
      var line = skin;
      if (i == 1) {
        line = Path();
        for (final m in skin.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 45) {
            line.addPath(m.extractPath(d, math.min(m.length, d + 27)), Offset.zero);
          }
        }
      }
      final area = Rect.fromLTRB(x - h * 1.6, y - 60, x + h * 1.6, foot);
      _chalk(c, area, (cv, p) => cv.drawPath(line, p), 8.5);
      _chalk(c, area, (cv, p) => cv.drawPath(inside, p), 4.6);
      // It touches the glass here.
      _chalk(c, area, (cv, p) => cv.drawArc(Rect.fromCircle(center: Offset(x, y + h), radius: h + 19), -math.pi / 2 - .5, 1, false, p), 5);
    }
    c.restore();
  }
}

class _SlateBoardState extends State<SlateBoard> with SingleTickerProviderStateMixin {
  /// Two slates come up at the same time; one of them is enough to be heard.
  static Duration? _heard;

  /// Since [SlateBoard.lit] changed.
  late final _since = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);

  @override
  void initState() {
    super.initState();
    // Where time stands still it is only being painted, before the match.
    if (!TickerMode.getValuesNotifier(context).value.enabled) return;
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    if (_heard != now) UiSounds.play(UiCue.cardSlide);
    _heard = now;
  }

  @override
  void didUpdateWidget(SlateBoard old) {
    super.didUpdateWidget(old);
    if (old.lit != widget.lit) _since.forward(from: 0);
  }

  @override
  void dispose() {
    _since.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget, big = '${w.left}${w.right}'.isNotEmpty, result = w.number.isNotEmpty;
    return IgnorePointer(
      child: Semantics(
        container: true,
        liveRegion: true,
        excludeSemantics: true,
        label: [if (big) '${w.left} ${w.right}'.trim(), if (result) w.number, if (w.line.isNotEmpty) w.line].join('. '),
        child: SizedBox.fromSize(
          size: SlateBoard.size,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SlatePainter(_since, w.lit, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
              child: Stack(
                children: [
                  if (w.fingers)
                    Positioned.fromRect(
                      rect: SlateBoard._tips,
                      child: Baked(
                        bakeKey: 'slate-hand',
                        paint: (c, _) {
                          c.translate(-SlateBoard._tips.left, -SlateBoard._tips.top);
                          SlateBoard._hand(c);
                        },
                      ),
                    ),
                  if (result)
                    Positioned.fill(
                      child: Entrance(
                        arrival: Arrival.drop,
                        child: Baked(
                          bakeKey: ('slate-result', w.number, w.line, w.warning),
                          paint: (c, _) => SlateBoard._result(c, w.number, w.line, pays: w.warning),
                        ),
                      ),
                    ),
                  if (big && w.line.isNotEmpty) Positioned.fill(child: _Chalked(w.left, w.right, w.lit)),
                  if (big && w.line.isEmpty) Positioned.fill(child: Baked(bakeKey: ('slate-verdict', w.left, w.right, w.warning), paint: (c, _) => SlateBoard._verdict(c, w.left, w.right, w.warning ? SlateBoard.redChalk : null))),
                  Positioned.fill(
                    child: Relay(
                      enter: const Duration(milliseconds: 120),
                      exit: const Duration(milliseconds: 90),
                      first: false,
                      builder: (context, shown, _, t) => FadeTransition(opacity: t, child: shown),
                      child: _Line(result ? '' : w.line, key: ValueKey((w.line, w.warning, big, result)), red: w.warning, low: big),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The board itself and the light on it. Lighting up takes no time at all, and
/// flares; going out fades.
class _SlatePainter extends CustomPainter {
  final Animation<double> since;
  final bool lit;
  final double ratio;
  final Color light;
  _SlatePainter(this.since, this.lit, this.ratio, this.light) : super(repaint: Listenable.merge([since, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final t = since.value;
    Bakery.draw(canvas, SlateBoard._slate(ratio), SlateBoard._box, light: light);
    final glow = lit ? 1 + 1.1 * (1 - Curves.easeOut.transform(t)) : 1 - t;
    if (glow <= 0) return;
    final image = SlateBoard._glow(ratio), from = Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    for (var k = glow; k > 0; k -= 1) {
      canvas.drawImageRect(image, from, SlateBoard._inside, Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(0, 0, 0, math.min(1, k)));
    }
  }

  @override
  bool shouldRepaint(_SlatePainter old) => old.lit != lit || old.ratio != ratio || old.light != light;
}

class _Chalked extends StatelessWidget {
  final String left, right;
  final bool lit;
  const _Chalked(this.left, this.right, this.lit);

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _WordsPainter(left, right, lit, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)));
}

class _WordsPainter extends CustomPainter {
  final String left, right;
  final bool lit;
  final double ratio;
  final Color light;
  _WordsPainter(this.left, this.right, this.lit, this.ratio, this.light) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) {
    Bakery.draw(canvas, SlateBoard._big(ratio, left, right, lit), SlateBoard._band(lit), light: lit ? const Color(0xFFFFFFFF) : light);
  }

  @override
  bool shouldRepaint(_WordsPainter old) => old.left != left || old.right != right || old.lit != lit || old.ratio != ratio || old.light != light;
}

class _Line extends StatelessWidget {
  final String text;
  final bool red, low;
  const _Line(this.text, {super.key, required this.red, required this.low});

  /// As big as the place allows: alone at the top, or under the mark.
  static Label set(String text, bool low) {
    if (low) return Label(text, Face.body(47, weight: 720), maxWidth: 780, jitter: .35);
    final one = Label(text, Face.body(82, weight: 740, height: 1.1), maxWidth: 800, jitter: .35);
    return one.cap >= 64 ? one : Label(text, Face.body(62, weight: 720, height: 1.1), maxWidth: 800, maxHeight: 150, maxLines: 2, align: TextAlign.center, jitter: .35);
  }

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.expand();
    // The strip it is written on, one line high or two.
    final strip = low ? const Rect.fromLTRB(36, 332, 884, 432) : const Rect.fromLTRB(36, 16, 884, 210);
    return Stack(
      children: [
        Positioned.fromRect(
          rect: strip,
          child: Baked(
            bakeKey: ('slate-line', text, red, low),
            paint: (c, s) {
              final l = set(text, low), mid = Offset(s.width / 2, (low ? 378 : 104) - strip.top), at = mid - Offset(l.width / 2, l.height / 2), color = red ? SlateBoard.redChalk : null;
              l.paint(c, at, Craft.chalk, color: color);
              if (red) SlateBoard._underline(c, at.dx + 6, at.dx + l.width - 6, at.dy + l.height + (low ? 0 : 2), color);
            },
          ),
        ),
      ],
    );
  }
}
