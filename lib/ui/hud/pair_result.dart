import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../../game/cellar.dart';
import '../../game/results.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../icons.dart';
import '../letters/pen.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../theme.dart';
import '../worked.dart';
import 'end_bill.dart';
import 'leaf_tag.dart';
import 'step_card.dart';

/// The bill of A Casa Joga. Both people read the same one, each on their side:
/// they won together or lost together, and what counts is how well they read
/// each other. Same place, size, mark, buttons and timing as `SeatResult`.
///
/// Every label is in here already: it takes the figures of [bill] and the three
/// sentences that `fim.dart` finds for them.
class PairResult extends EndBill {
  static const size = EndBill.size, origin = EndBill.origin;

  /// The figures: `MatchSummary.house`.
  final HouseBill bill;

  /// Who reads this side, 0 or 1: their figures come first. Each person's stand under
  /// their name of [names].
  final int seat;
  final List<String> names;

  /// `golpeFinal`, up to 60 characters.
  final String blow;

  /// `apelidoDaDupla`: the name they earned together, and why. With the picture of
  /// a tack when it is a new one: see [Nickname].
  final String title, reason;
  final ui.Image? tack;

  /// Matches this pair has won from the house and lost to it, this one included.
  final int won, lost;

  /// The step of the cellar that this win has just opened, if any: the mark takes them
  /// down there, so its label has to say so.
  final Cellar? opened;

  const PairResult({
    super.key,
    required this.bill,
    required this.seat,
    required this.names,
    required this.blow,
    required this.title,
    required this.reason,
    this.tack,
    required this.won,
    required this.lost,
    this.opened,
    super.mark,
    super.markProgress,
    super.markLabel,
    required super.onChangeMode,
    super.changeLabel,
    super.leaveLabel,
    super.leaveProgress,
    required super.onLeaveStart,
    required super.onLeaveCancel,
    super.arrived,
    super.arrivedHint,
    super.seal,
    super.hanging,
    super.onLeaf,
  });

  /// "A DUPLA VENCEU": who, and what they did.
  static (String, String) _split(String verdict) {
    final at = verdict.lastIndexOf(' ');
    return (verdict.substring(0, math.max(0, at)), verdict.substring(at + 1));
  }

  /// The column of figures, and what is left of the width for the story.
  static const _wide = 820.0, _right = 404.0, _gap = 16.0, _left = _wide - _right - _gap;

  static final _plain = Face.body(36, weight: 700, height: 1.09);

  /// Over the figures the red is a darker one: the sheet has gone brown towards the edge.
  static final _head = Color.lerp(Tone.redInk, Tone.ink, .4)!;

  /// The blow in up to three lines at full size, parted where it takes a breath
  /// and in as few as will do.
  String get _parted {
    (String, double)? best;
    for (final (text, lines, bad) in Label.ways(blow, _plain)) {
      final most = lines.reduce(math.max), cost = bad + .14 * lines.length + .3 * (1 - lines.reduce(math.min) / most);
      if (most <= _left && cost < (best?.$2 ?? double.infinity)) best = (text, cost);
    }
    return best?.$1 ?? blow;
  }

  /// The reason stays on one line. Where it is too long for that, it loses its
  /// first sentence, a figure that is printed just above it: words go before
  /// letters shrink.
  String get _why {
    final at = reason.indexOf('. ');
    return at < 0 || Label(reason, Nickname.small, maxWidth: _wide).cap >= 34 ? reason : reason.substring(at + 2);
  }

  /// Down the cellar, the stamp says how far.
  String? get _where => bill.depth == Cellar.door ? null : Rotulo.degrau(bill.depth).toUpperCase();

  /// Where their candles went, as on a scoreboard: the figures of each person at their
  /// end of the line, under their name. A few lines further down the pair has figures
  /// against the house. What took nobody's candle is not there.
  Widget _gone() {
    final mine = bill.lost[seat], theirs = bill.lost[1 - seat];
    final lines = [
      for (final l in [
        (Rotulo.perdidaEmSi, mine.self, theirs.self),
        (Rotulo.perdidaNoErro, mine.wrong, theirs.wrong),
        (Rotulo.perdidaNoAcerto, mine.fated, theirs.fated),
      ])
        if (l.$2 + l.$3 > 0) l,
    ];
    Widget press(String text, [int weight = 680, double? most]) => WorkedText(text, style: Face.body(35, weight: weight), craft: Craft.letterpress, maxWidth: most ?? double.infinity, capBox: true);
    Widget row(Widget a, Widget b, [Widget? between]) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [a, ?between, b]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // All three leave the red pencil above them just enough.
      spacing: lines.length > 2 ? 9 : 12,
      children: [
        Align(alignment: Alignment.centerLeft, heightFactor: 1, child: WorkedText(Rotulo.velasPerdidas, style: Face.title(46), craft: Craft.letterpress, color: _head, capBox: true)),
        if (lines.isEmpty)
          press(Rotulo.nenhumaVela)
        else ...[
          row(press(names[seat], 820, _right / 2 - 10), press(names[1 - seat], 820, _right / 2 - 10)),
          for (final (what, a, b) in lines) row(press('$a', 780), press('$b', 780), press(what)),
        ],
      ],
    );
  }

  /// Won where there is nowhere left to go down to.
  bool get _deepest => bill.won && bill.depth == Cellar.bottom;

  /// There is room for two, and a step that has just opened goes before the leaf, that will be
  /// there after the next match too.
  @override
  Widget? get tag {
    if (opened == null && !_deepest) return super.tag;
    final under = letter ?? (hanging == null ? null : LeafTag(day: hanging!.day, covered: true, onTap: onLeaf));
    return under == null ? StepTag(opened: opened) : Stack(children: [under, IgnorePointer(child: StepTag(opened: opened, beside: true))]);
  }

  @override
  double get lean => bill.won ? .03 : -.04;

  /// The bill with nothing written on it, [EndBill.sheet] in size.
  static PaperSheet blank(bool won, [Widget? child]) =>
      PaperSheet(seed: won ? 73 : 74, torn: const {AxisDirection.down}, ring: won ? null : const Alignment(1, .34), foldsY: const [.5], full: EndBill.sheet, child: child);

  @override
  Widget paper(double foot) {
    final (who, what) = _split(bill.won ? Rotulo.aDuplaVenceu : Rotulo.aCasaVenceu);
    final short = EndBill.length - foot;
    return blank(
      bill.won,
      Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 40,
            right: 40,
            top: 13,
            bottom: 118 - short,
            // Two columns down to the same line: how it ended, and the figures.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 11,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: _gap,
                    children: [
                      SizedBox(
                        width: _left,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BillStamp(what, over: who, under: _where, color: BillStamp.ink(bill.won), angle: bill.won ? -.045 : .05, maxWidth: _left),
                            WorkedText(_parted, style: _plain, craft: Craft.letterpress, color: Tone.ink, maxWidth: _left, maxHeight: 119, maxLines: 3),
                            // Clear of the figures next to it.
                            Nickname(title, null, maxWidth: _left - 18, tack: tack),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: _right,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [RepaintBoundary(child: _InTune(bill)), _gone()],
                        ),
                      ),
                    ],
                  ),
                ),
                WorkedText(_why, style: Nickname.small, craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: _wide),
              ],
            ),
          ),
          Positioned(
            left: 36,
            right: 36,
            bottom: 22 - short,
            height: 84,
            child: BillScore(
              me: _split(Rotulo.aDuplaVenceu).$1,
              rival: _split(Rotulo.aCasaVenceu).$1,
              mine: won,
              theirs: lost,
              myMark: _Fire(lit: bill.won),
              rivalMark: _Fire(lit: !bill.won, cold: true),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Sintonia, 7 de 9": counted out one by one once the stamp has hit. Then the
/// house underlines the better figure in red pencil, theirs or that of the coin. How
/// often they talked goes next to it: that is what it cost.
class _InTune extends StatefulWidget {
  final HouseBill bill;
  const _InTune(this.bill);

  @override
  State<_InTune> createState() => _InTuneState();
}

class _InTuneState extends State<_InTune> with SingleTickerProviderStateMixin {
  static const _wait = 1060, _each = 115, _rest = 180, _stroke = 420;

  /// The figure itself, what it is out of, and the width kept for the coins.
  static const _big = 100.0, _small = 54.0, _note = 170.0;
  late final _c = AnimationController(vsync: this);
  int _count = 0;
  bool _drawn = false;

  int get _most => widget.bill.inTune;
  int get _all => _wait + _each * _most + _rest + _stroke;

  @override
  void initState() {
    super.initState();
    _c
      ..duration = Duration(milliseconds: _all)
      ..addListener(_tick)
      ..forward();
  }

  @override
  void didUpdateWidget(_InTune old) {
    super.didUpdateWidget(old);
    if (old.bill.inTune == _most) return;
    _count = 0;
    _drawn = false;
    _c
      ..duration = Duration(milliseconds: _all)
      ..forward(from: 0);
  }

  void _tick() {
    final at = _c.value * _all, n = ((at - _wait) / _each).ceil().clamp(0, _most);
    if (!_drawn && at > _all - _stroke && widget.bill.inTune != widget.bill.strangers) {
      _drawn = true;
      UiSounds.play(UiCue.cardSlide, .35);
    }
    if (n == _count) return;
    setState(() => _count = n);
    UiSounds.play(n == _most ? UiCue.stamp : UiCue.tick, n == _most ? .5 : .4 + .5 * n / _most);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bill, said = Rotulo.deTantas(b.inTune, b.asked), rest = said.substring(said.indexOf(' ') + 1), red = lit(Tone.redInk, CoreSpace.lightOf(context));
    final talk = b.talked == 0 ? null : '${Rotulo.estatFalaram} ${b.talked}';
    // Two figures on both sides are set a little smaller, all of it alike.
    final wide = Label('$_most', Face.title(_big)).width + Label(rest, Face.title(_small)).width, k = math.min(1.0, (PairResult._right - _note - 24) / wide);
    Widget press(String text, TextStyle style, [Color? color]) => WorkedText(text, style: style, craft: Craft.letterpress, color: color, capBox: true);
    Widget under(bool best, int lines, Widget child) => !best
        ? child
        : AnimatedBuilder(
            animation: _c,
            builder: (context, child) => CustomPaint(foregroundPainter: PencilLines(((_c.value * _all - _all + _stroke) / _stroke).clamp(0, 1), lines, red), child: child),
            child: child,
          );
    return Semantics(
      container: true,
      label: ['${Rotulo.sintonia}: $said', Rotulo.naMoeda(b.strangers), ?talk].join('. '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [press(Rotulo.sintonia, Face.title(46), PairResult._head), if (talk != null) press(talk, Face.body(36, weight: 780))],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                under(
                  b.inTune > b.strangers,
                  2,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 10,
                    children: [
                      // As wide as it will end, so that nothing moves while it counts.
                      SizedBox(
                        width: Label('$_most', Face.title(_big * k)).width,
                        height: _big * .74,
                        child: Align(alignment: Alignment.bottomRight, child: press('$_count', Face.title(_big * k))),
                      ),
                      press(rest, Face.title(_small * k)),
                    ],
                  ),
                ),
                const Spacer(),
                under(
                  b.inTune < b.strangers,
                  1,
                  WorkedText(Rotulo.naMoeda(b.strangers), style: Face.body(34, weight: 620, italic: true, height: 1.04), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: _note, maxHeight: 76, maxLines: 2),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One or two strokes of a red pencil below something, one after the other.
class PencilLines extends CustomPainter {
  final double t;
  final int lines;
  final Color color;
  const PencilLines(this.t, this.lines, this.color);

  @override
  void paint(Canvas c, Size s) {
    final red = Paint()..color = color.withValues(alpha: .86);
    for (var i = 0; i < lines; i++) {
      final k = t * lines - i, y = s.height + 7 + i * 6, x0 = -5.0 + i * 7, x1 = s.width + 8 - i * 12;
      if (k <= 0) continue;
      c.drawPath(penLine([for (var j = 0; j <= 24; j++) Offset(x0 + (x1 - x0) * j / 24, y - 3.0 * j / 24 + 1.1 * math.sin(j * .5 + i * 2))], 4.6, k), red);
    }
  }

  @override
  bool shouldRepaint(PencilLines old) => old.t != t || old.color != color;
}

/// Who is still burning at the end, next to each name: the candle of the pair
/// and the blue flame of the house. One of them is out.
class _Fire extends StatelessWidget {
  final bool lit, cold;
  const _Fire({required this.lit, this.cold = false});

  static const _size = Size(46, 60);

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: ('fire', lit, cold),
    bleed: const EdgeInsets.all(14),
    paint: (c, s) {
      if (cold) {
        final cup = Path()
          ..moveTo(7, 41)
          ..lineTo(39, 41)
          ..cubicTo(39, 53, 33, 58, 23, 58)
          ..cubicTo(13, 58, 7, 53, 7, 41)
          ..close();
        work(c, Offset.zero & s, (c, p) => c.drawPath(cup, p), Craft.letterpress, size: 40);
        final fire = Path()..fillType = PathFillType.evenOdd;
        if (lit) {
          fire
            ..moveTo(24, 0)
            ..cubicTo(27, 10, 37, 15, 36, 26)
            ..cubicTo(35.5, 33, 30, 37, 23, 37)
            ..cubicTo(16, 37, 10.5, 33, 10, 26)
            ..cubicTo(9.6, 20, 13, 17, 15, 12)
            ..cubicTo(17, 16, 19, 17, 20.5, 16)
            ..cubicTo(23, 13, 22, 6, 24, 0)
            ..close()
            ..moveTo(23.5, 20)
            ..cubicTo(25, 25, 29, 26, 28.6, 30)
            ..cubicTo(28.2, 33, 26, 34, 23, 34)
            ..cubicTo(20, 34, 17.8, 33, 17.4, 30)
            ..cubicTo(17, 26, 22, 25, 23.5, 20)
            ..close();
        } else {
          fire
            ..moveTo(22, 35)
            ..cubicTo(8, 26, 34, 20, 20, 2)
            ..cubicTo(42, 18, 20, 26, 26, 35)
            ..close();
        }
        work(c, Offset.zero & s, (c, p) => c.drawPath(fire, p), Craft.letterpress, color: lit ? const Color(0xFF173FB0) : Tone.inkSoft, size: 40);
      } else {
        paintGlyph(c, lit ? Glyph.candle : Glyph.candleOut, Rect.fromLTWH(-7, 0, 60, 60), Craft.letterpress);
      }
    },
    child: SizedBox.fromSize(size: _size),
  );
}
