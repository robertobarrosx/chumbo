import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../shells.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';

/// Ticket with what went into the gun, 660 x 150. One per seat.
class ShellCount extends StatelessWidget {
  static const size = Size(660, 150);
  final int live, blank;

  /// Law "Apagão": only the total is public.
  final bool hidden;
  const ShellCount({super.key, required this.live, required this.blank, this.hidden = false});

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: RepaintBoundary(
      child: PaperSheet(
        seed: 23,
        torn: const {AxisDirection.left, AxisDirection.right},
        child: Padding(
          padding: const EdgeInsets.fromLTRB(34, 12, 34, 14),
          child: hidden
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const ShellPicture(live: null, height: 112),
                    const SizedBox(width: 24),
                    _tally(live + blank, live + blank == 1 ? 'CARTUCHO' : 'CARTUCHOS', Tone.ink),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: _side(true, live)),
                    const _Rule(),
                    Expanded(child: _side(false, blank)),
                  ],
                ),
        ),
      ),
    ),
  );

  Widget _side(bool full, int n) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      ShellPicture(live: full, height: 112),
      const SizedBox(width: 16),
      _tally(n, full ? (n == 1 ? 'CHEIO' : 'CHEIOS') : (n == 1 ? 'VAZIO' : 'VAZIOS'), shellInk(full)),
    ],
  );

  Widget _tally(int n, String word, Color ink) => Row(
    children: [
      WorkedText('$n', style: Face.title(112), craft: Craft.letterpress, color: ink, capBox: true),
      const SizedBox(width: 12),
      // The figure has the colour; next to it the word only needs to be read.
      WorkedText(word, style: Face.title(hidden ? 60 : 44), craft: Craft.letterpress, color: Tone.ink, maxWidth: hidden ? 340 : 142, capBox: true),
    ],
  );
}

/// The same count in short, for a table that keeps it in sight: two cartridges
/// stood in a brass block, each with how many are left written on its hull.
///
/// 172 x 158, in the corner between ring, tray and table edge that the
/// peephole leaves free; the block is cut where the ring passes, and nothing
/// shows through it. Told apart without colour: a pale figure on a dark hull
/// over a tall brass, a dark figure on a pale hull over two bands.
class CountTag extends StatefulWidget {
  static const size = Size(172, 158), origin = Offset(6, 1388);

  /// Where it goes when the peephole takes that corner.
  static const originLeftHanded = Offset(822, 1388);

  /// How long a cartridge takes to turn to its next figure.
  static const turn = Duration(milliseconds: 220);

  /// Null when a law hides the kinds: then only [total] is told.
  final int? live;
  final int total;

  /// A coin turned the next shell, and the count does not know which way.
  final bool coin;

  /// The one for [originLeftHanded], cut on its other corner.
  final bool leftHanded;
  const CountTag({super.key, required this.live, required this.total, this.coin = false, this.leftHanded = false});

  /// Bakes ahead everything a load of up to [most] can ask for.
  static void prepare(double ratio, {int most = 8, bool leftHanded = false}) {
    for (final hidden in [false, true]) {
      _TagPainter.block(ratio, hidden, leftHanded);
    }
    for (var n = 0; n <= most; n++) {
      for (final f in _Figure.values) {
        _TagPainter.figure(ratio, f, n);
      }
    }
    _TagPainter.coin(ratio);
  }

  @override
  State<CountTag> createState() => _CountTagState();
}

class _CountTagState extends State<CountTag> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: CountTag.turn, value: 1);
  late CountTag _from = widget;

  @override
  void didUpdateWidget(CountTag old) {
    super.didUpdateWidget(old);
    if (old.live == widget.live && old.total == widget.total && old.coin == widget.coin) return;
    _from = old;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.live, said = live == null ? Rotulo.cartuchos(widget.total) : Rotulo.carga(live, widget.total - live);
    return Semantics(
      label: widget.coin ? '$said. ${Dica.moeda.texto}' : said,
      child: RepaintBoundary(
        child: CustomPaint(size: CountTag.size, painter: _TagPainter(_c, _from, widget, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
      ),
    );
  }
}

/// What a figure is written on: hull, letter and the middle of it all.
enum _Figure {
  live(Rect.fromLTRB(19, 27, 73, 102), 84, Color(0xFFFCEFCD)),
  blank(Rect.fromLTRB(91, 33, 145, 100), 84, Color(0xFF17212B)),

  /// The total, painted in the well itself.
  sum(Rect.fromLTRB(84, 22, 156, 140), 104, Color(0xFFF8E9C2));

  const _Figure(this.room, this.letter, this.ink);
  final Rect room;
  final double letter;
  final Color ink;

  Offset get middle => Offset(room.center.dx, this == sum ? 84 : 66.5);
}

class _TagPainter extends CustomPainter {
  /// Both cartridges, on the block that is cut on the right.
  static const _shells = [Rect.fromLTWH(15, 26, 62, 114), Rect.fromLTWH(87, 26, 62, 114)], _coinAt = Offset(82, 121);
  static const _coinRadius = 23.0, _shift = 8.0;
  static final _box = const EdgeInsets.fromLTRB(24, 14, 24, 36).inflateRect(Offset.zero & CountTag.size);

  /// Comes round, goes a hair too far and falls back into its notch.
  static const _notch = Cubic(.32, 0, .3, 1.16);

  final Animation<double> turn;
  final CountTag from, to;
  final double ratio;
  final Color light;
  _TagPainter(this.turn, this.from, this.to, this.ratio, this.light) : super(repaint: Listenable.merge([turn, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final live = to.live, was = from.live, t = turn.value;
    Bakery.draw(canvas, block(ratio, live == null, to.leftHanded), _box, light: light);
    canvas.save();
    if (to.leftHanded) canvas.translate(_shift, 0);
    if (live == null) {
      _write(canvas, _Figure.sum, was == null ? from.total : to.total, to.total, t);
    } else {
      _write(canvas, _Figure.live, was ?? live, live, t);
      _write(canvas, _Figure.blank, was == null ? to.total - live : from.total - was, to.total - live, t);
    }
    _flip(canvas, (from.coin ? 1 - t : 0) + (to.coin ? t : 0));
    canvas.restore();
  }

  /// The cartridge turns on its foot: the old figure leaves round one side
  /// while the new one comes from the other.
  void _write(Canvas c, _Figure f, int old, int now, double t) {
    c.save();
    c.clipRect(f.room);
    void side(int n, double angle) {
      final wide = math.cos(angle);
      if (wide < .05) return;
      c.save();
      c.translate(f.middle.dx + math.sin(angle) * f.room.width / 2, f.middle.dy);
      c.scale(wide, 1);
      Bakery.draw(c, figure(ratio, f, n), _around(f), opacity: math.min(1, wide * 1.5), light: light);
      c.restore();
    }

    if (old == now || t >= 1) {
      side(now, 0);
    } else {
      final a = _notch.transform(t) * math.pi / 2;
      side(old, -a);
      side(now, math.pi / 2 - a);
    }
    c.restore();
  }

  /// The coin jumps in between the two, turning over on the way.
  void _flip(Canvas c, double v) {
    if (v <= 0) return;
    c.save();
    c.translate(_coinAt.dx, _coinAt.dy - 40 * v * (1 - v));
    c.scale(math.cos((1 - v) * math.pi * 1.5), 1);
    Bakery.draw(c, coin(ratio), _coinBox, light: light);
    c.restore();
  }

  // ---- bake-time ----

  static Rect _around(_Figure f) => Rect.fromCenter(center: Offset.zero, width: f.room.width + 8, height: f.letter + 6);

  static ui.Image figure(double ratio, _Figure f, int n) => Bakery.get(('count-figure', f, n), _around(f), ratio, (c) {
    final l = Label('$n', Face.title(f.letter), maxWidth: f.room.width - 4), at = Offset(-l.width / 2, -l.capMiddle);
    if (f != _Figure.blank) l.stampAt(at.translate(0, 2))(c, Paint()..color = const Color(0xB3120203)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2));
    // Two coats: read at a glance, it cannot be as worn as the rest. The second
    // one also evens out the shade a pale letter would keep inside.
    l.paint(c, at, Craft.letterpress, color: f.ink);
    l.stampAt(at)(c, Paint()..color = f.ink.withValues(alpha: .82));
  });

  static final _coinBox = Rect.fromCircle(center: Offset.zero, radius: _coinRadius + 11);

  static ui.Image coin(double ratio) => Bakery.get('count-coin', _coinBox, ratio, (c) {
    // The one from the tray, skull up, leaning on both cartridges.
    const silver = Metal(Color(0xFFFFFFFF), Color(0xFFF0EEE6), Color(0xFFC9C7BE), Color(0xFF7E7C75), Color(0xFF2C2A27), Color(0xFF1C1A17), rolled: false);
    final rim = PlateShape(Rect.fromCircle(center: Offset.zero, radius: _coinRadius), corner: _coinRadius, cut: Cut.round);
    c.rotate(-.24);
    c.scale(1, .9);
    paintShadow(c, rim.at(), lift: 6);
    paintMetal(c, rim, metal: silver, depth: 5, bevel: 2.4, seed: 71, groove: false, tarnish: .4);
    c.drawCircle(Offset.zero, _coinRadius - 4.6, Paint()..style = PaintingStyle.stroke..strokeWidth = 3.2..color = const Color(0xD92C2A27));
    for (var i = 0; i < 24; i++) {
      c.drawCircle(Offset.fromDirection(math.pi * 2 * i / 24, _coinRadius - 4.6), 1.1, Paint()..color = silver.light);
    }
    paintGlyph(c, Glyph.skull, Rect.fromCircle(center: const Offset(0, .5), radius: _coinRadius * .6), Craft.stamped);
  });

  static PolyShape _plate(bool mirror) {
    const w = 172.0, h = 153.0, cut = 32.0, chip = 13.0;
    const right = [Offset(chip, 0), Offset(w - cut, 0), Offset(w, cut), Offset(w, h - chip), Offset(w - chip, h), Offset(chip, h), Offset(0, h - chip), Offset(0, chip)];
    return PolyShape(mirror ? [for (final p in right.reversed) Offset(w - p.dx, p.dy)] : right);
  }

  static ui.Image block(double ratio, bool hidden, bool mirror) => Bakery.get(('count-block', hidden, mirror), _box, ratio, (c) {
    final plate = _plate(mirror), well = plate.at(10);
    paintShadow(c, plate.at(), lift: 9);
    paintMetal(c, plate, metal: Metal.oldBrass, depth: 5, bevel: 5, seed: 47, groove: false);
    c.drawPath(well.shift(const Offset(0, 1.6)), Paint()..color = const Color(0xCCFFE9B8));
    c.drawPath(well, Paint()..shader = ui.Gradient.linear(const Offset(0, 10), const Offset(0, 143), const [Color(0xFF060302), Color(0xFF1C120C)]));
    c.save();
    c.clipPath(well);
    c.translate(mirror ? _shift : 0, 0);
    paintShell(c, _shells[0], live: hidden ? null : true, plain: true);
    if (!hidden) paintShell(c, _shells[1], live: false, plain: true);
    c.restore();
  });

  /// Only to be looked at: a finger goes through to the table.
  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_TagPainter old) => old.from != from || old.to != to || old.ratio != ratio || old.light != light;
}

/// A column of little punch marks between the two halves.
class _Rule extends StatelessWidget {
  const _Rule();
  @override
  Widget build(BuildContext context) => SizedBox(width: 18, height: 104, child: CustomPaint(painter: _RulePainter()));
}

class _RulePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final x = s.width / 2, p = Paint()..color = Tone.inkSoft.withValues(alpha: .75);
    for (var y = 0.0; y < s.height; y += 13) {
      canvas.drawPath(Path()..addPolygon([Offset(x, y), Offset(x + 2.4, y + 4), Offset(x, y + 8), Offset(x - 2.4, y + 4)], true), p);
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => false;
}
