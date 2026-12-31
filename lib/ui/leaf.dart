import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../content/rotulos.dart';
import '../game/day.dart';
import 'bakery.dart';
import 'buttons.dart';
import 'core_space.dart';
import 'grit.dart';
import 'hud/front_panel.dart' show ColdFire;
import 'icons.dart' show pathOp;
import 'lettering.dart';
import 'letters/cast.dart';
import 'letters/envelope.dart' show LetterArt, drawLetterSeal, paintTwine;
import 'motion.dart';
import 'ornaments.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'worked.dart' show maskOf;

/// The calendar on the wall of the bar, the kind that any grocer gives away at the end
/// of the year: a tin head, a block of leaves, and one of them to tear off a day.

/// Pictures of the real thing, for whoever has them: the block with its top leaf in blank,
/// laid out as [LeafPad] is, and what comes off it when it is torn, from .28 to 1.2 widths
/// under the top of the leaf. Whatever is missing gets painted here instead.
typedef LeafArt = ({ui.Image? pad, ui.Image? page});

/// Puts the part of [art] that is [from], in widths of the whole of it, on [to].
void _print(Canvas c, ui.Image art, Rect from, Rect to) =>
    c.drawImageRect(art, Rect.fromLTWH(from.left * art.width, from.top * art.width, from.width * art.width, from.height * art.width), to, Paint()..filterQuality = FilterQuality.medium);

/// The red of the calendar.
const leafRed = _red;
const _red = Color(0xFF961410), _black = Color(0xFF1D110B), _bare = Color(0xFFFBF0D5);

/// The moon of a leaf, as it stands at nine in the evening in Brasília: how far it has
/// gone round since it was new, in degrees. Good to half a degree, which is an hour.
class Moon {
  final double round;
  const Moon(this.round);

  /// The largest terms of Meeus, "Astronomical Algorithms", chapter 48.
  factory Moon.on(Day day) {
    final t = (day.number + .5) / 36525;
    double arc(double from, double pace) => (from + pace * t) * math.pi / 180;
    final far = arc(297.8501921, 445267.1114034), sun = arc(357.5291092, 35999.0502909), moon = arc(134.9633964, 477198.8675055);
    return Moon((far * 180 / math.pi +
            6.289 * math.sin(moon) -
            2.1 * math.sin(sun) +
            1.274 * math.sin(2 * far - moon) +
            .658 * math.sin(2 * far) +
            .214 * math.sin(2 * moon) +
            .11 * math.sin(far)) %
        360);
  }

  /// Which one of the four it looks like, as in [Rotulo.luas].
  int get phase => (round / 90).round() % 4;

  /// How much of its face is lit, 0 to 1.
  double get lit => (1 - math.cos(round * math.pi / 180)) / 2;

  /// The lit part of a moon of radius [r]. Seen from south of the line it fills from the
  /// left, a C while it grows.
  Path face(Offset at, double r) {
    final side = round < 180 ? -1.0 : 1.0, edge = math.cos(round * math.pi / 180);
    return Path()..addPolygon([
      for (var i = 0; i <= 24; i++) at + Offset(side * math.cos((i / 24 - .5) * math.pi), math.sin((i / 24 - .5) * math.pi)) * r,
      for (var i = 24; i >= 0; i--) at + Offset(side * edge * math.cos((i / 24 - .5) * math.pi), math.sin((i / 24 - .5) * math.pi)) * r,
    ], true);
  }
}

/// [moon] as a calendar prints it: its dark side in [ink], and the seas on what is lit, or
/// a full one would be a letter O. Bake-time only.
void paintMoon(Canvas c, Offset at, double r, Moon moon, {Color ink = _black}) {
  final all = Path()..addOval(Rect.fromCircle(center: at, radius: r)), face = moon.face(at, r * .88);
  c
    ..drawPath(face, Paint()..color = const Color(0xFFFFF8E2))
    ..save()
    ..clipPath(face);
  for (final (x, y, size) in const [(-.3, -.3, .27), (.26, -.12, .19), (-.08, .36, .22), (.44, .34, .11)]) {
    c.drawCircle(at + Offset(x, y) * r, size * r, Paint()..color = const Color(0xFFD5B989));
  }
  c.restore();
  work(c, all.getBounds(), (c, p) => c.drawPath(pathOp(PathOperation.difference, all, face), p), Craft.letterpress, color: ink, size: r * 1.4);
}

/// How high a leaf is, for each unit of its width.
const leafTall = 1.2;

/// What the press puts on a leaf: its weekday out of a red bar, the day as large as it
/// goes, and the month with its moon. Red all over on Sundays and holidays. [foot] takes
/// the place of the month, if only to leave it bare. [r] is the whole of the paper, [leafTall] times as high as it is
/// wide; nothing on it is under 34 units from 193 wide on. Bake-time only.
void printLeaf(Canvas c, Rect r, Day day, {String? foot}) {
  final w = r.width, ink = day.weekday == 7 || day.feriado != null ? _red : _black;
  void press(Rect area, Stamp stamp, Color ink) => work(c, area, stamp, Craft.letterpress, color: ink, size: .22 * w);

  /// One line in the fat type of the grocer, with the middle of its capitals on [y].
  (Label, Offset) line(String text, double size, double y, double wide) {
    final l = Label(text, Face.body(size * w, weight: 900, height: 1), maxWidth: wide * w);
    return (l, Offset(r.center.dx - l.width / 2, r.top + y * w - .43 * l.cap));
  }

  final bar = _bar(r);
  press(bar, (c, p) => c.drawRRect(RRect.fromRectAndRadius(bar, Radius.circular(.022 * w)), p), _red);
  final (name, nameAt) = line(day.semana.split('-').first.toUpperCase(), .186, .1675, .85);
  name.stampAt(nameAt)(c, Paint()..color = _bare);

  final (n, at) = line('${day.day}', .79, .605, .92);
  press(at & n.size, n.stampAt(at), ink);

  if (foot == '') return;
  if (foot != null) {
    final (l, at) = line(foot, .2, 1.035, .86);
    return press(at & l.size, l.stampAt(at), _black);
  }
  final month = Label(day.mesCurto.toUpperCase(), Face.body(.215 * w, weight: 900, height: 1)), round = .094 * w;
  final under = Offset(r.center.dx - (month.width + 2 * round + .07 * w) / 2, r.top + 1.035 * w - .43 * month.cap);
  press(under & month.size, month.stampAt(under), ink);
  paintMoon(c, Offset(under.dx + month.width + .07 * w + round, r.top + 1.035 * w), round, Moon.on(day), ink: ink);
}

/// A leaf the size of a stamp on [r]: its red bar, and as much of the day as can be read.
/// Bake-time only.
void printStampLeaf(Canvas c, Rect r, Day day) {
  final sheet = sheetPath(r, day.number % 90, wear: .7), bar = Rect.fromLTRB(r.left + 5, r.top + 5, r.right - 5, r.top + .24 * r.height), ink = day.weekday == 7 || day.feriado != null ? _red : _black;
  paintShadow(c, sheet, lift: 7);
  paintPaper(c, r, seed: day.number % 90, age: 0, thickness: 1.6, shadow: false, outline: sheet);
  c.drawRect(bar, Paint()..color = _red);
  final n = Label('${day.day}', Face.body(.72 * r.height, weight: 900, height: 1), maxWidth: r.width - 8), y = (bar.bottom + r.bottom - 3) / 2;
  n.paint(c, Offset(r.center.dx - n.width / 2, y - n.height / 2 + .03 * n.cap), Craft.letterpress, color: ink);
}

/// The red bar of a leaf.
Rect _bar(Rect r) => Rect.fromLTWH(r.left + .045 * r.width, r.top + .05 * r.width, .91 * r.width, .235 * r.width);

/// Eight flames in a row that fills [r], one for each step of the stairs: the cold fire of
/// the house on the ones these two put behind them, a draught on the one where they
/// stopped, and gold on all of them when they saw the sun. Those that never burnt are in
/// the colour of [out]. Bake-time only.
void paintFlames(Canvas c, Rect r, DayMark mark, {Color out = const Color(0xFF570B09)}) {
  final h = math.min(r.height, r.width / 8 * 1.2);
  for (var i = 0; i < 8; i++) {
    final last = !mark.dawn && i == mark.at.index, lean = last ? .28 : 0.0, foot = Offset(r.left + (i + .5) * r.width / 8 - .32 * h * lean, r.center.dy + h / 2);
    final flame = firePath(last ? h * .9 : h, heart: false).transform((Matrix4.translationValues(foot.dx, foot.dy, 0)..rotateZ(lean)).storage), box = flame.getBounds();
    final fire = mark.dawn
        ? const [Color(0xFFFFF6CF), Color(0xFFFFCB4A), Color(0xFFF59A25)]
        : last
        ? const [Color(0xFFDDE8FF), Color(0xFF9FBEFF), Color(0xFF6C98F8)]
        : const [Color(0xFFFFFFFF), Color(0xFFE4EDFF), Color(0xFFB4CDFF)];
    if (i <= mark.at.index) {
      c.drawPath(flame.shift(Offset(0, h * .06)), Paint()..color = const Color(0xB3200302));
      c.drawPath(flame, Paint()..shader = ui.Gradient.linear(box.bottomCenter, box.topCenter, fire, const [.1, .5, 1]));
    } else {
      c.drawPath(flame.shift(Offset(0, h * .05)), Paint()..color = const Color(0x4DFFC9A8));
      c.drawPath(flame, Paint()..color = out);
    }
  }
}

/// A leaf that has been torn off, as it lies in somebody's hand: [r] is the paper it had
/// before, with its red bar, that stayed on the block. Bake-time only.
void paintTornLeaf(Canvas c, Rect r, Day day, {LeafArt? art, double lift = 10}) {
  final rest = pathOp(PathOperation.intersect, _edge(r, day, art), _rip(r, above: false));
  if (lift > 0) paintShadow(c, rest, lift: lift);
  if (art?.page case final page?) {
    // It has an edge of its own, and the press leaves nothing where there is no paper.
    c.saveLayer(r.inflate(4), Paint());
    _print(c, page, const Rect.fromLTWH(0, 0, 1, .92), Rect.fromLTWH(r.left, r.top + .28 * r.width, r.width, .92 * r.width));
    c.saveLayer(r.inflate(4), Paint()..blendMode = BlendMode.srcATop);
    printLeaf(c, r, day);
    c
      ..restore()
      ..restore();
    return;
  }
  c
    ..drawPath(rest.shift(const Offset(0, 1.6)), Paint()..color = const Color(0xFF7E5F36))
    ..drawPath(rest, Paint()..color = _core)
    ..save()
    ..clipPath(rest)
    ..clipPath(_rip(r.translate(0, .022 * r.width), above: false, seed: 5));
  _paper(c, r, day, art);
  printLeaf(c, r, day);
  c.restore();
}

/// The heart of the paper, that only shows where it was torn.
const _core = Color(0xFFFFF7E2);

/// The blank paper of a leaf on [r], and its outline: no two of them were cut the same,
/// but for the ones in a picture.
void _paper(Canvas c, Rect r, Day day, LeafArt? art) => switch (art?.pad) {
  final pad? => _print(c, pad, _leaf, r),
  null => paintPaper(c, r, seed: day.number % 90, age: 0, thickness: 1.4, shadow: false, outline: _edge(r, day, art)),
};
Path _edge(Rect r, Day day, LeafArt? art) => art?.pad == null ? sheetPath(r, day.number % 90, wear: .007 * r.width) : (Path()..addRect(r));

/// Where the leaf is on its block, and how much of that is tin, in widths of the block.
const _leaf = Rect.fromLTWH(.035, .16, .93, .93 * leafTall), _tin = Rect.fromLTWH(0, 0, 1, .17);

/// What there is of a leaf on [r] above the line where it gives way, or under it: the
/// paper parts just below the red bar.
Path _rip(Rect r, {required bool above, int seed = 4}) {
  final rnd = math.Random(seed), w = r.width, line = <Offset>[];
  var slow = 0.0;
  for (var i = 0; i <= 46; i++) {
    slow = slow * .8 + (rnd.nextDouble() - .5) * .014;
    line.add(Offset(r.left - 3 + (w + 6) * i / 46, r.top + (.3 + slow + (rnd.nextDouble() - .5) * .011 + (above ? .016 : 0)) * w));
  }
  final y = above ? r.top - 4 : r.bottom + 4;
  return Path()..addPolygon([...line, Offset(r.right + 3, y), Offset(r.left - 3, y)], true);
}

/// The block as it hangs on a wall: today's leaf on top, with a corner that will not lie
/// flat, and tomorrow's under it. A draft lifts the corner now and then, a finger lifts it
/// more, and once [chosen] it stays up, in the light of the house. Torn, there is only the
/// stub of today, with a flame for each step these two got to. With so many matches to [wait]
/// for it there is a string round all of it, and the wax of the letters where it is tied: no
/// draft gets under that.
///
/// [tall] times as high as it is wide, and at least 208 wide for its small print to be read.
class LeafPad extends StatelessWidget {
  final Day day;
  final DayMark? torn;
  final bool chosen;
  final int? wait;

  /// How far today's leaf has come off, for every block there is of it: 0 on its place, 1
  /// about to give way, and 2 out of sight.
  final Animation<double> off;
  final LeafArt? art;
  final VoidCallback? onTap;

  /// It is pulled down by so much more, in parts of its own width, or let go: null.
  final ValueChanged<double?>? onPull;
  const LeafPad({super.key, required this.day, this.torn, this.chosen = false, this.wait, this.off = kAlwaysDismissedAnimation, this.art, required this.onTap, this.onPull});

  static const tall = 1.32;

  @override
  Widget build(BuildContext context) {
    final ratio = CoreSpace.ratioOf(context), light = CoreSpace.lightOf(context), pull = onPull, shut = wait != null;
    return GestureDetector(
      onVerticalDragUpdate: pull == null ? null : (d) => pull(d.primaryDelta! / context.size!.width),
      onVerticalDragEnd: pull == null ? null : (_) => pull(null),
      onVerticalDragCancel: pull == null ? null : () => pull(null),
      child: Pressable(
        onTap: onTap,
        label: switch (wait) {
          null => '${Rotulo.folhaFalada(day, torn)} ${Rotulo.luas[Moon.on(day).phase]}.',
          final n => Rotulo.folhinhaLacrada(n),
        },
        builder: (context, sink) => SweepClock(
          enabled: torn == null && !shut,
          every: const Duration(milliseconds: 4300),
          phase: .6,
          builder: (context, draft) => Springy(
            target: chosen && torn == null ? 1 : 0,
            spring: Pace.card,
            builder: (context, up, _) => CustomPaint(painter: _PadPainter(day, torn, art, off, draft, sink, up, ratio, light, loose: pull != null, shut: shut), size: Size.infinite),
          ),
        ),
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  final Day day;
  final DayMark? torn;
  final LeafArt? art;
  final Animation<double> off;
  final ValueNotifier<double> draft;
  final double sink, up, ratio;
  final Color light;

  /// It may be torn here, or not even opened.
  final bool loose, shut;
  _PadPainter(this.day, this.torn, this.art, this.off, this.draft, this.sink, this.up, this.ratio, this.light, {required this.loose, required this.shut}) : super(repaint: Listenable.merge([off, draft, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    // A spring never comes to rest on nothing, and a leaf that is not torn has no tear.
    final w = size.width, r = _on(_leaf, w), all = Offset.zero & size, gone = off.value < .01 ? 0.0 : off.value;
    final block = EdgeInsets.fromLTRB(.16 * w, .06 * w, .16 * w, .26 * w).inflateRect(all), leaf = r.inflate(4), rest = r.inflate(.12 * w), glow = all.inflate(.42 * w);
    ui.Image bake(Object name, Rect box, void Function(Canvas c) paint) => Bakery.get(('leaf', name, day, art), box, ratio, paint);
    ui.Image halo() => maskOf('leaf glow', glow, ratio * .25, (c, p) {
      for (final (grow, blur, a) in [(.1, .15, .8), (.02, .05, .9)]) {
        c.drawRRect(RRect.fromRectAndRadius(all.inflate(grow * w), Radius.circular(.08 * w)), Paint()..color = p.color.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * w));
      }
    });
    ui.Image front() => bake(shut ? 'shut leaf' : 'leaf', leaf, (c) {
      _paper(c, r, day, art);
      printLeaf(c, r, day, foot: shut ? '' : null);
    });
    ui.Image stub() => bake(('stub', torn?.at, torn?.dawn), leaf, (c) => _stub(c, r));
    ui.Image fallen() => bake('rest', rest, (c) => paintTornLeaf(c, r, day, art: art, lift: .05 * w));
    // The first frames of a place are painted in the dark. Under a finger it would be too
    // late: the paper would stop for a moment just as it gives way.
    if (loose && torn == null) {
      halo();
      stub();
      fallen();
    }

    // The house has its eye on it.
    if (up > 0) Bakery.draw(canvas, halo(), glow, opacity: (.72 * up).clamp(0, 1), light: ColdFire.body);
    Bakery.draw(canvas, bake('block', block, (c) => _block(c, size, r)), block, light: light);
    if (torn != null || gone > 0) Bakery.draw(canvas, stub(), leaf, light: light);
    void head() => Bakery.draw(canvas, bake('head', block, (c) => _head(c, w)), block, light: light);
    if (shut) {
      Bakery.draw(canvas, front(), leaf, light: light);
      head();
      // All that gives under a finger is the knot.
      return Bakery.draw(canvas, bake(('shut', LetterArt.seal), block, (c) => _tie(c, r)), block.translate(0, .018 * w * sink), light: light);
    }
    // What falls does so in front of the tin; what hangs comes out from under it.
    if (gone > 1) head();
    if (torn == null && gone < 2) {
      final wind = draft.value < 0 ? 0.0 : math.sin(draft.value * math.pi) * (.75 + .25 * math.sin(draft.value * math.pi * 5));
      final lift = .15 + .17 * wind + .2 * sink + .25 * up, tip = Offset(-.62 * w * lift, -.56 * w * lift);
      ui.Image back() => bake('back', leaf, (c) {
        _paper(c, r, day + 40, art);
        // The ink of the other side, through the paper.
        c.saveLayer(leaf, Paint()..color = const Color(0x1F000000));
        printLeaf(c, r, day);
        c.restore();
      });
      if (gone == 0) {
        _fold(canvas, r, front(), leaf, back(), tip);
      } else {
        // It parts from the right, holding on to its last corner, and then it falls to
        // whoever it is that tears it.
        final t = math.max(0.0, gone - 1), open = .13 * math.pow(math.min(1, gone), 1.4) + .5 * t, hold = Offset(r.left, r.top + .3 * r.width);
        canvas
          ..save()
          ..translate(hold.dx + .1 * w * t, hold.dy + .03 * w * math.min(1, gone) + size.height * (.2 * t + 3.4 * t * t))
          ..rotate(open)
          ..scale(1 + .3 * t)
          ..translate(-hold.dx, -hold.dy);
        _fold(canvas, r, fallen(), rest, back(), tip * (1 - .4 * math.min(1, t)), backBounds: leaf);
        canvas.restore();
      }
    }
    if (gone <= 1) head();
  }

  static Rect _on(Rect part, double w) => Rect.fromLTWH(part.left * w, part.top * w, part.width * w, part.height * w);

  /// The block without today's leaf: tomorrow's, and all the ones after it.
  void _block(Canvas c, Size s, Rect r) {
    final w = s.width, rnd = math.Random(6), thick = .034 * w;
    paintShadow(c, Path()..addRect(Rect.fromLTRB(r.left, .04 * w, r.right, r.bottom + thick)), lift: .075 * w);
    if (art?.pad case final pad?) {
      _print(c, pad, const Rect.fromLTWH(0, 0, 1, LeafPad.tall), Offset.zero & s);
    } else {
      // All the leaves of the year that are left, none of them quite over the next.
      for (var i = 8; i > 0; i--) {
        final edge = sheetPath(r.shift(Offset((rnd.nextDouble() - .5) * .016 * w, thick * i / 8)), 30 + i, wear: 1.2);
        c
          ..drawPath(edge, Paint()..color = Color.lerp(const Color(0xFFE3CB9B), const Color(0xFF8F6C3C), i / 8 * .8)!)
          ..drawPath(edge, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.1..color = const Color(0x734A2D12));
      }
      _paper(c, r, day + 1, art);
    }
    printLeaf(c, r, day + 1, foot: Rotulo.amanha.toUpperCase());
    // It is not its turn yet.
    c.drawPath(_edge(r, day + 1, art), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFFDDC9A6));
  }

  /// The string that holds the block shut, where the month would be, and the wax on it: away
  /// from the middle, for the plate of the bar covers that.
  void _tie(Canvas c, Rect r) {
    final w = r.width, y = r.top + 1.02 * w, at = Offset(r.left + .3 * w, y);
    paintTwine(c, Offset(r.left - .01 * w, y + .012 * w), Offset(r.right + .01 * w, y - .012 * w), k: w / 270);
    drawLetterSeal(c, at, .2 * w, LetterArt.seal);
  }

  /// A strip of tin folded over the block, and the rivet it hangs from.
  void _head(Canvas c, double w) {
    if (art?.pad case final pad?) return _print(c, pad, _tin, _on(_tin, w));
    final tin = PlateShape(Rect.fromLTWH(0, 0, w, .168 * w), corner: .03 * w, cut: Cut.round);
    paintShadow(c, tin.at(), lift: .03 * w);
    paintMetal(c, tin, metal: Metal.lead, seed: 15, depth: .018 * w, bevel: .016 * w, groove: false, tarnish: .8, shine: 1.1);
    final rivet = Offset(w / 2, .083 * w);
    paintCast(c, Path()..addOval(Rect.fromCircle(center: rivet, radius: .044 * w)), depth: .014 * w, bevel: .016 * w, lift: .02 * w, shine: 1.4, tarnish: .4, seed: 3);
  }

  /// What the tin keeps of today's leaf: the red bar, and the edge that did not come off.
  void _stub(Canvas c, Rect r) {
    final w = r.width, left = pathOp(PathOperation.intersect, _edge(r, day, art), _rip(r, above: true));
    paintShadow(c, left, lift: .022 * w);
    c
      ..drawPath(left, Paint()..color = _core)
      ..save()
      ..clipPath(left)
      ..clipPath(_rip(r.translate(0, -.02 * w), above: true, seed: 5));
    _paper(c, r, day, art);
    if (torn case final mark?) {
      final bar = _bar(r);
      work(c, bar, (c, p) => c.drawRRect(RRect.fromRectAndRadius(bar, Radius.circular(.022 * w)), p), Craft.letterpress, color: _red, size: .22 * w);
      paintFlames(c, Rect.fromCenter(center: bar.center, width: bar.width * .95, height: bar.height * .74), mark);
    } else {
      printLeaf(c, r, day);
    }
    c.restore();
  }

  /// The leaf on [r] with its last corner taken [by] so much: what lies flat, what is bent
  /// over on top of it, with its back to us, and the shade under the bend.
  void _fold(Canvas c, Rect r, ui.Image front, Rect bounds, ui.Image back, Offset by, {Rect? backBounds}) {
    final far = by.distance;
    if (far < 1) return Bakery.draw(c, front, bounds, light: light);
    final n = by / far, mid = r.bottomRight + by / 2;
    double side(Offset p) => (p.dx - mid.dx) * n.dx + (p.dy - mid.dy) * n.dy;

    /// The part of a sheet on one side of the bend: 1 is the one that lies flat.
    List<Offset> part(Rect sheet, double which, {bool over = false}) {
      final from = [sheet.topLeft, sheet.topRight, sheet.bottomRight, sheet.bottomLeft], out = <Offset>[];
      for (var i = 0; i < 4; i++) {
        final a = from[(i + 3) % 4], b = from[i], x = side(a) * which, y = side(b) * which;
        if (x * y < 0) out.add(Offset.lerp(a, b, x / (x - y))!);
        if (y >= 0) out.add(b);
      }
      return [for (final p in out) over ? p - n * (2 * side(p)) : p];
    }

    // Under the bend, where no light gets.
    final bent = part(r, -1, over: true), flap = Path()..addPolygon(bent, true), cut = Path();
    c.drawPath(Path()..addPolygon(part(r, -1), true), Paint()..shader = ui.Gradient.linear(mid, mid - by * .5, const [Color(0xB3160A03), Color(0x4D160A03), Color(0x00160A03)], const [0, .45, 1]));
    c
      ..save()
      ..clipPath(Path()..addPolygon(part(bounds, 1), true));
    Bakery.draw(c, front, bounds, light: light);
    c.restore();
    for (var i = 14; i > 0; i--) {
      c.drawPath(flap.shift(Offset(0, i * .0023 * r.width)), Paint()..style = PaintingStyle.stroke..strokeJoin = StrokeJoin.round..strokeWidth = i * .0062 * r.width..color = const Color(0x07120701));
    }
    // The light catches it where it was cut, and not where it turns.
    for (final (i, to) in bent.indexed) {
      final from = bent[(i + bent.length - 1) % bent.length];
      if (side(from).abs() + side(to).abs() > 1) {
        cut
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy);
      }
    }
    c
      ..save()
      ..clipPath(flap)
      ..save()
      ..transform((Matrix4.identity()
            ..setEntry(0, 0, 1 - 2 * n.dx * n.dx)
            ..setEntry(0, 1, -2 * n.dx * n.dy)
            ..setEntry(1, 0, -2 * n.dx * n.dy)
            ..setEntry(1, 1, 1 - 2 * n.dy * n.dy)
            ..setEntry(0, 3, 2 * (mid.dx * n.dx + mid.dy * n.dy) * n.dx)
            ..setEntry(1, 3, 2 * (mid.dx * n.dx + mid.dy * n.dy) * n.dy))
          .storage);
    Bakery.draw(c, back, backBounds ?? bounds, light: light);
    c
      ..restore()
      // The paper is round where it turns: dark at the bend, then the lamp runs along it.
      ..drawPath(flap, Paint()..shader = ui.Gradient.linear(mid, mid + by / 2, const [Color(0x8C3A2008), Color(0x1A3A2008), Color(0x8CFFFBEA), Color(0x26FFFBEA), Color(0x333A2008)], const [0, .16, .4, .7, 1]))
      ..drawPath(cut, Paint()..style = PaintingStyle.stroke..strokeWidth = .012 * r.width..color = const Color(0x99FFF9E6))
      ..restore();
  }

  @override
  bool shouldRepaint(_PadPainter old) =>
      old.day != day || old.torn != torn || old.art != art || old.off != off || old.draft != draft || old.sink != sink || old.up != up || old.ratio != ratio || old.light != light || old.shut != shut;
}
