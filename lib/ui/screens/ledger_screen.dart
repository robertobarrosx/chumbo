import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/modos.dart';
import '../../content/rotulos.dart';
import '../../game/ledger.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../deck.dart';
import '../grit.dart';
import '../hold.dart';
import '../hud/thumb_mark.dart';
import '../lettering.dart';
import '../mode_emblems.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../shells.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'mode_screen.dart' show modeOrder;
import 'shared.dart';

/// The ledger of the house, on a waiter's pad: one sheet for every pair, newest
/// first, scored like a card game on a paper bag. Holding a thumb on a sheet
/// tears it out; that is the only thing this screen ever writes.
class LedgerScreen extends StatefulWidget {
  final Ledger ledger;
  final VoidCallback onBack, onChanged;

  /// Somebody claims the rematch of a page. Without it there is no button.
  final void Function(String a, String b)? onRematch;

  /// Sprite of the spent shell on the table (lying, brass to the left, 9:4), so
  /// the trophy is the same thing here and there. Painted when null.
  final ui.Image? capsule;
  const LedgerScreen({super.key, required this.ledger, required this.onBack, required this.onChanged, this.onRematch, this.capsule});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  int _at = 0;

  /// The page in the middle; tearing out the last one steps back.
  int get _here => math.max(0, math.min(_at, widget.ledger.recent.length - 1));

  void _go(int i) => setState(() => _at = i);

  void _erase(Page page) {
    widget.ledger.erase(page);
    setState(() => _at = _here);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final pages = widget.ledger.recent, i = _here;
      final top = core.safe.top + 30, under = top + ScreenHead.height + 34, belt = core.height - core.safe.bottom - 40 - 50 * core.tall - Belt.height;
      final h = math.min(_Plan.tallest, belt - 40 - under), at = under + (belt - 40 - under - h) * .5;
      return Stack(
        children: [
          Positioned(left: core.left, width: 1000, top: top, child: ScreenHead(title: Rotulo.caderneta, onBack: widget.onBack)),
          // Under the deck: a torn sheet falls in front of it.
          if (pages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              top: belt,
              child: Entrance(order: 3, child: Center(child: Belt(count: pages.length, index: i, onIndex: _go, step: 88))),
            ),
          Positioned(
            // Stays the same deck when the belt goes away.
            key: const ValueKey('deck'),
            left: 0,
            right: 0,
            top: at,
            height: h,
            child: Entrance(
              distance: 260,
              child: Deck(
                count: math.max(1, pages.length),
                index: i,
                card: Size(_Plan.width, h),
                pitch: 850,
                onIndex: _go,
                builder: (context, k) => pages.isEmpty
                    ? const _Blank()
                    : _Sheet(key: ObjectKey(pages[k]), page: pages[k], capsule: widget.capsule, current: k == i, onRematch: widget.onRematch, onErase: () => _erase(pages[k])),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Where things go on a sheet, from top to bottom. What a tall phone has to
/// spare goes mostly to the score.
class _Plan {
  static const width = 800.0, tallest = 1540.0, strip = 74.0, columns = [215.0, 585.0], column = 334.0;
  final double height;
  final bool claim, extra;
  late final double names, bar, trophy, trophyEnd, modes, rows, button, foot;

  /// [claim] keeps room for the rematch; [lines] are the rows of the small
  /// table (the second one only when there is room for it).
  _Plan(this.height, {required this.claim}) : extra = height >= 1290 {
    final spare = math.max(0.0, height - (extra ? 1186 : 1124) + (claim ? 0 : 156));
    names = strip + 70 + spare * .03;
    bar = names + 62 + spare * .03;
    trophy = bar + 262 + spare * .5;
    trophyEnd = trophy + 172 + spare * .1;
    modes = trophyEnd + 74 + spare * .06;
    rows = modes + 100 + spare * .07;
    foot = height - 78 - spare * .02;
    button = foot - 146 - spare * .06;
  }

  Rect score(int side) => Rect.fromCenter(center: Offset(columns[side], (bar + trophy) / 2 + 6), width: column, height: trophy - bar - 56);
}

class _Sheet extends StatefulWidget {
  static const hold = Duration(milliseconds: 900);
  final Page page;
  final ui.Image? capsule;
  final bool current;
  final void Function(String a, String b)? onRematch;
  final VoidCallback onErase;
  const _Sheet({super.key, required this.page, required this.capsule, required this.current, required this.onRematch, required this.onErase});

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with TickerProviderStateMixin {
  late final _rip = AnimationController(vsync: this, duration: _Sheet.hold, reverseDuration: Pace.exit)..addListener(_sound);
  late final _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 430));
  int _heard = 0;

  /// The paper gives way in three goes.
  void _sound() {
    final n = (_rip.value * 4).floor();
    if (n > _heard && _rip.status == AnimationStatus.forward) UiSounds.play(UiCue.cardSlide, .3 + .15 * n);
    _heard = n;
  }

  bool get _gone => _fall.value > 0 || _rip.isCompleted;

  void _start() {
    if (_gone) return;
    // The whole time every time, even when the paper was still springing back.
    _rip.animateTo(1, duration: _Sheet.hold).then((_) => _tear());
  }

  void _tear() {
    if (!mounted || _fall.isAnimating) return;
    UiSounds.play(UiCue.cardLand);
    _fall.forward().then((_) => widget.onErase());
  }

  void _stop() {
    if (mounted && !_gone) _rip.reverse();
  }

  @override
  void dispose() {
    _rip.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page, owed = page.pending != null && widget.onRematch != null;
    final [a, b] = page.people;
    return LayoutBuilder(
      builder: (context, box) {
        final plan = _Plan(box.maxHeight, claim: owed);
        final paper = Semantics(
          container: true,
          explicitChildNodes: true,
          label: _spoken(page),
          child: Baked(
            // Everything on the page is in its own save, so that is its name.
            bakeKey: ('ledger', jsonEncode(page.toJson()), owed, widget.capsule != null),
            bleed: const EdgeInsets.fromLTRB(56, 0, 56, 84),
            paint: (c, s) => _paint(c, s, plan, page, widget.capsule),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (owed)
                  Positioned(
                    left: 150,
                    width: 500,
                    top: plan.button - 71,
                    child: PlateButton(label: Rotulo.revanche, onTap: () => widget.onRematch!(a.name, b.name), sweep: widget.current),
                  ),
                Positioned(
                  right: 44,
                  width: 440,
                  top: plan.foot - 58,
                  height: 116,
                  child: Semantics(
                    button: true,
                    label: Rotulo.apagarPagina,
                    onLongPress: _start,
                    child: HoldArea(
                      slip: 44,
                      onStart: (_) => _start(),
                      onCancel: _stop,
                      builder: (_, _) => Align(
                        alignment: Alignment.centerRight,
                        child: AnimatedBuilder(
                          animation: _rip,
                          builder: (context, _) => ThumbMark(radius: 48, state: _rip.value > 0 ? ThumbState.held : ThumbState.off, progress: _rip.value),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return AnimatedBuilder(
          animation: Listenable.merge([_rip, _fall]),
          child: paper,
          builder: (context, child) {
            final t = _rip.value, f = Curves.easeIn.transform(_fall.value);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Transform(
                    // Hangs from the last stitch on the left as it gives way.
                    alignment: const Alignment(-.94, -.94),
                    transform: Matrix4.identity()
                      ..translateByDouble(60 * f, 2600 * f, 0, 1)
                      ..rotateZ(t * t * .052 + math.sin(t * 70) * .0016 * t * (1 - t) + .36 * f),
                    child: child,
                  ),
                ),
                Positioned(
                  left: -14,
                  right: -14,
                  top: -_Strip.over - 130 * f,
                  height: _Plan.strip + _Strip.over,
                  child: IgnorePointer(child: Opacity(opacity: 1 - f, child: const _Strip())),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// What is left of a pad with every sheet torn out, or not started yet.
class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${Rotulo.cadernetaVazia} ${Rotulo.visitaDetalhe}.',
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Baked(
            bakeKey: 'ledger blank',
            bleed: const EdgeInsets.fromLTRB(56, 0, 56, 84),
            paint: (c, s) {
              _paper(c, s, 5, ring: Offset(196, s.height - 230));
              final plan = _Plan(s.height, claim: true), mid = plan.trophy - 40;
              _rules(c, s, plan, mid - 210);
              // Two lines waiting for two names.
              for (final x in _Plan.columns) {
                final l = Rect.fromCenter(center: Offset(x, plan.names + 26), width: 280, height: 4);
                work(c, l, (cv, p) => cv.drawRect(l, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
              }
              final say = Label(Rotulo.cadernetaVazia, Face.title(84), maxWidth: 620, maxLines: 3, align: TextAlign.center);
              say.paint(c, Offset(400 - say.width / 2, mid - say.height * .42), Craft.pencil);
              final y = mid + say.height * .58 + 44, rule = rulePath(Offset(400, y), 420);
              work(c, Rect.fromLTWH(180, y - 12, 440, 24), (cv, p) => cv.drawPath(rule, p), Craft.letterpress, color: Tone.redInk, size: 30);
              final how = Label(Rotulo.visitaDetalhe, Face.body(39, weight: 640, italic: true), maxWidth: 560, maxLines: 2, align: TextAlign.center);
              how.paint(c, Offset(400 - how.width / 2, y + 42), Craft.letterpress);
              _pencil(c, Offset(292, s.height - 128), -.34, 470);
            },
          ),
        ),
        const Positioned(left: -14, right: -14, top: -_Strip.over, height: _Plan.strip + _Strip.over, child: _Strip()),
      ],
    ),
  );
}

/// Book cloth sewn over the top of the pad, with a tack at each end and the
/// one sign no bar in Brazil goes without.
class _Strip extends StatelessWidget {
  static const over = 20.0, motto = 'Fiado só amanhã';
  const _Strip();

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: 'ledger strip',
    bleed: const EdgeInsets.fromLTRB(26, 14, 26, 40),
    paint: (c, s) {
      final r = Offset.zero & s, shape = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(9)));
      paintShadow(c, shape, lift: 12);
      c.drawPath(shape.shift(const Offset(0, 4)), Paint()..color = const Color(0xFF17060A));
      c.save();
      c.clipPath(shape);
      c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF7C2420), Color(0xFF551413), Color(0xFF330A0C)], const [0, .5, 1]));
      c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .8, sx: 1.1));
      c.drawRect(r, grit(Grit.brushed, BlendMode.softLight, .4, sx: 1.2, sy: 1.2, turn: 1.57));
      c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 2.4, sy: 1.2, tint: const Color(0xFF1C0506)));
      c.drawRect(Rect.fromLTWH(0, 0, s.width, 2.5), Paint()..color = const Color(0x59FFC9A8));
      c.restore();
      final seam = Path();
      for (var x = 66.0; x < s.width - 78; x += 25) {
        seam.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, s.height - 21, 16, 5), const Radius.circular(2.5)));
      }
      work(c, Rect.fromLTWH(50, s.height - 27, s.width - 100, 18), (cv, p) => cv.drawPath(seam, p), Craft.stitched, size: 30);
      final say = Label(motto, Face.title(50, spacing: 3));
      say.paint(c, say.centredOn(Offset(s.width / 2, s.height / 2 - 8)), Craft.stitched);
      for (final x in [34.0, s.width - 34]) {
        paintScrew(c, Offset(x, s.height / 2 + 1), 13, turn: x);
      }
    },
  );
}

void _paper(Canvas c, Size s, int seed, {Offset? ring}) {
  const up = {AxisDirection.up};
  final r = Rect.fromLTRB(0, 34, s.width, s.height), under = sheetPath(r.translate(5, 5), 700 + seed, wear: 1.8, torn: up);
  // The next sheet of the pad shows at the edges.
  paintShadow(c, under, lift: 22);
  c.drawPath(under, Paint()..color = const Color(0xFFA98A57));
  paintPaper(c, r, seed: 520 + seed, torn: up, age: .7, thickness: 3, shadow: false, ring: ring);
}

/// Pale printed lines, and the red T where the score goes. [end] is the foot of
/// the T.
void _rules(Canvas c, Size s, _Plan plan, double end) {
  final blue = Path(), red = Path(), page = Offset.zero & s;
  for (var y = plan.bar + 58; y < s.height - 30; y += 58) {
    blue.addRect(Rect.fromLTRB(26, y, s.width - 26, y + 1.8));
  }
  work(c, page, (cv, p) => cv.drawPath(blue, p), Craft.letterpress, color: const Color(0x6B5C7C8C), size: 30);
  for (final (o, w) in const [(-4.5, 4.0), (3.0, 1.8)]) {
    red
      ..addRect(Rect.fromLTRB(40, plan.bar + o, s.width - 40, plan.bar + o + w))
      ..addRect(Rect.fromLTRB(s.width / 2 + o, plan.bar, s.width / 2 + o + w, end));
  }
  work(c, page, (cv, p) => cv.drawPath(red, p), Craft.letterpress, color: Tone.redInk, size: 40);
}

void _paint(Canvas c, Size s, _Plan plan, Page page, ui.Image? capsule) {
  final seed = page.people.fold(7, (a, p) => p.name.codeUnits.fold(a, (a, b) => (a * 31 + b) & 0xffff));
  _paper(c, s, seed % 97, ring: seed % 3 == 0 ? Offset(170 + seed % 5 * 110, s.height - 220) : null);
  _rules(c, s, plan, plan.trophyEnd - 26);
  final holder = page[page.holder];
  for (final (i, who) in page.people.indexed) {
    final x = _Plan.columns[i], name = Label(who.name, Face.title(98), maxWidth: _Plan.column - 6);
    name.paint(c, name.centredOn(Offset(x, plan.names)), Craft.letterpress);
    _score(c, plan.score(i), who.wins, seed + i * 13);

    final at = Offset(x, (plan.trophy + plan.trophyEnd) / 2 - 14);
    if (identical(who, holder)) {
      _capsule(c, at.translate(0, -26), 272, page.streak - 1, capsule, i == 0 ? -.07 : .06);
      final run = Label(Rotulo.seguidas(page.streak), Face.body(36, weight: 760), maxWidth: _Plan.column);
      run.paint(c, Offset(x - run.width / 2, at.dy + 40), Craft.letterpress);
    } else if (page.pending != null) {
      _claim(c, at.translate(0, 4), Rotulo.revanchePendente(who.name), i == 0 ? -.035 : .03, seed);
    }
  }
  _modes(c, plan, page);
  _table(c, plan, page);

  // When it was last settled, with the date stamp of the house.
  if (page.last case final l?) {
    const months = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];
    final day = Label('${l.at.day.toString().padLeft(2, '0')} ${months[l.at.month - 1]} ${(l.at.year % 100).toString().padLeft(2, '0')}', Face.body(36, weight: 820, spacing: 2)), box = Rect.fromCenter(center: Offset.zero, width: day.width + 40, height: 58);
    c.save();
    c.translate(48 + box.width / 2, plan.foot);
    c.rotate(-.04);
    work(c, box, (cv, p) {
      day.stampAt(Offset(-day.width / 2, -day.height / 2))(cv, p);
      cv.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(7)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..color = p.color
          ..maskFilter = p.maskFilter
          ..blendMode = p.blendMode,
      );
    }, Craft.rubber, color: const Color(0xFF27406B), size: 34);
    c.restore();
  }
  final tear = Label(Rotulo.apagarPagina, Face.body(34.5, weight: 660, italic: true), maxWidth: 344);
  tear.paint(c, Offset(s.width - 44 - 96 - 18 - tear.width, plan.foot - tear.height / 2), Craft.letterpress, color: Tone.inkSoft);
}

/// Wins as pencil strokes tied five by five; past twenty-five, a number.
void _score(Canvas c, Rect z, int n, int seed) {
  if (n > 25) {
    final l = Label('$n', Face.title(math.min(z.height * .8, 260)), maxWidth: z.width * .86);
    return l.paint(c, l.centredOn(z.center), Craft.pencil);
  }
  final rnd = math.Random(seed), groups = (n + 4) ~/ 5;
  // Nothing yet: one flat stroke.
  if (n == 0) return work(c, z, (cv, p) => cv.drawPath(_stroke(z.center + const Offset(-58, 5), z.center + const Offset(58, -5), 15, math.Random(seed)), p), Craft.pencil, size: 58);
  // A group is 1.2 times as wide as tall: find the biggest that fits.
  const wide = 1.2, gap = .26;
  var cols = 1, size = 0.0;
  for (var k = 1; k <= math.min(2, groups); k++) {
    final lines = (groups / k).ceil(), fit = math.min(z.width / (k * wide + (k - 1) * gap), z.height / (lines + (lines - 1) * gap));
    if (fit > size) (cols, size) = (k, fit);
  }
  size = math.min(size, 200);
  final lines = (groups / cols).ceil(), high = size * (lines + (lines - 1) * gap), marks = Path(), ties = Path();
  for (var g = 0; g < groups; g++) {
    final here = math.min(5, n - g * 5), alone = groups == 1 ? math.min(here, 4) : 4, inLine = g ~/ cols == lines - 1 && groups % cols != 0 && cols == 2 ? cols : math.min(cols, groups);
    final row = size * (inLine * wide + (inLine - 1) * gap);
    final x = z.center.dx - row / 2 + (g % cols) * size * (wide + gap) + size * (wide - .28 * (alone - 1)) / 2, y = z.center.dy - high / 2 + (g ~/ cols) * size * (1 + gap);
    double w(double k) => (rnd.nextDouble() - .5) * size * k;
    for (var i = 0; i < math.min(here, 4); i++) {
      final at = x + i * size * .28, lean = w(.09);
      marks.addPath(_stroke(Offset(at + lean, y + w(.08)), Offset(at - lean, y + size + w(.08)), size * .078, rnd), Offset.zero);
    }
    if (here == 5) ties.addPath(_stroke(Offset(x - size * .16, y + size * .8 + w(.06)), Offset(x + size * 1.0, y + size * .2 + w(.06)), size * .084, rnd), Offset.zero);
  }
  work(c, z, (cv, p) => cv.drawPath(marks, p), Craft.pencil, size: 58);
  work(c, z, (cv, p) => cv.drawPath(ties, p), Craft.pencil, color: const Color(0xFF8E1713), size: 58);
}

/// One stroke of a soft pencil: starts heavy, wavers, lifts at the end.
Path _stroke(Offset a, Offset b, double w, math.Random rnd) {
  final d = (b - a) / (b - a).distance, e = Offset(-d.dy, d.dx), bow = (rnd.nextDouble() - .5) * w * 1.3, left = <Offset>[], right = <Offset>[];
  const n = 14;
  for (var i = 0; i <= n; i++) {
    final t = i / n, at = Offset.lerp(a, b, t)! + e * (bow * math.sin(math.pi * t) + (rnd.nextDouble() - .5) * w * .1);
    final half = w / 2 * (.62 + .5 * math.sin(math.pi * math.min(1, t * 1.25 + .12)) - .22 * t);
    left.add(at + e * half);
    right.add(at - e * half);
  }
  return Path()..addPolygon([...left, ...right.reversed], true);
}

/// The trophy lying on the page, with a cut for every other win in a row, made
/// where the table makes them.
void _capsule(Canvas c, Offset at, double w, int notches, ui.Image? sprite, double turn) {
  final k = w / 180;
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  c.scale(k);
  paintShadow(c, Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-78, -24, 74, 25), const Radius.circular(8))), lift: 8);
  if (sprite != null) {
    c.drawImageRect(sprite, Offset.zero & Size(sprite.width.toDouble(), sprite.height.toDouble()), const Rect.fromLTWH(-90, -40, 180, 80), Paint()..filterQuality = FilterQuality.medium);
  } else {
    c.save();
    c.rotate(math.pi / 2);
    paintShell(c, const Rect.fromLTRB(-30, -70, 30, 82), live: true, shadow: false);
    c.restore();
    // Burnt petals where it opened.
    final mouth = Path();
    for (final (y, dy) in const [(-24.0, -4.0), (-9.0, 1.0), (7.0, 0.0), (18.0, 5.0)]) {
      mouth.addPolygon([Offset(58, y - 4), Offset(80, y + dy + 2), Offset(82, y + dy + 5), Offset(58, y + 11)], true);
    }
    c.drawPath(mouth, Paint()..color = const Color(0xFF140A09));
  }
  final n = math.min(notches, 9);
  for (var i = 0; i < n; i++) {
    final x = 34 - i * 11.0;
    for (final (dx, width, color) in const [(0.0, 3.8, Color(0xF00C0503)), (2.7, 1.3, Color(0xCCFFD6A0))]) {
      c.drawLine(
        Offset(x - 2 + dx, -24),
        Offset(x + 3 + dx, -2),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
    }
  }
  c.restore();
}

/// A slip torn off another bill and tacked over the loser's column.
void _claim(Canvas c, Offset at, String text, double turn, int seed) {
  final say = Label(text, Face.body(36, weight: 700, height: 1.14, italic: true), maxWidth: 304, maxHeight: 126, maxLines: 3, align: TextAlign.center);
  final slip = Rect.fromCenter(center: Offset.zero, width: 340, height: math.max(118, say.height + 44));
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  paintPaper(c, slip, seed: seed % 50 + 20, age: .35, thickness: 2, torn: const {AxisDirection.left, AxisDirection.right});
  say.paint(c, Offset(-say.width / 2, 6 - say.height / 2), Craft.letterpress, color: Tone.redInk);
  final tack = Offset(0, slip.top + 9);
  c.drawCircle(tack.translate(0, 5), 11, Paint()..color = const Color(0x99140702)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
  c.drawCircle(tack, 11, Paint()..shader = ui.Gradient.radial(tack.translate(-2, -5), 17, const [Color(0xFFFFF3C8), Color(0xFFDDA446), Color(0xFF6A3F12)], const [0, .4, 1]));
  c.restore();
}

/// Five small emblems with the score of each mode; the ones this pair has not
/// played yet are barely inked.
void _modes(Canvas c, _Plan plan, Page page) {
  const r = 46.0, step = 144.0;
  for (final (i, m) in modeOrder.indexed) {
    final [a, b] = [for (final p in page.people) page.wins(p.name, m)];
    final played = a + b > 0, at = Offset(400 + (i - 2) * step, plan.modes - 22);
    final art = modeArt(m), k = (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(r / 100, r / 100, 1, 1)).storage, area = Rect.fromCircle(center: at, radius: r * 1.2);
    Color ink(Color color) => played ? color : Color.lerp(color, Tone.paper, .66)!;
    work(c, area, (cv, p) => cv.drawPath(art.accent.transform(k), p), Craft.letterpress, color: ink(modeColor(m)), size: 32);
    work(c, area, (cv, p) => cv.drawPath(art.ink.transform(k), p), Craft.letterpress, color: ink(Tone.ink), size: 32);
    final l = Label(played ? '$a × $b' : '–', Face.body(37, weight: 780), maxWidth: step - 10);
    l.paint(c, Offset(at.dx - l.width / 2, at.dy + r + 12), Craft.letterpress, color: ink(Tone.ink));
  }
}

/// Small table with dotted leaders: the quickest draw, then the longest run.
void _table(Canvas c, _Plan plan, Page page) {
  final [a, b] = page.people;
  final drawn = a.fastestDraw != null || b.fastestDraw != null;
  String time(int? ms) => ms == null ? '–' : '${(ms / 1000).toStringAsFixed(3).replaceAll('.', ',')} s';
  String run(int n) => n == 0 ? '–' : '$n';
  final rows = [
    if (drawn) (Rotulo.saqueMaisRapido, time(a.fastestDraw), time(b.fastestDraw)),
    if (plan.extra || !drawn) (Rotulo.melhorSequencia, run(a.bestStreak), run(b.bestStreak)),
  ];
  final dots = Path();
  for (final (i, (label, mine, theirs)) in rows.indexed) {
    final y = plan.rows + i * 62, l = Label(label, Face.body(35, weight: 640), maxWidth: 336);
    l.paint(c, Offset(400 - l.width / 2, y - l.height / 2), Craft.letterpress, color: Tone.inkSoft);
    for (final (side, value) in [(-1, mine), (1, theirs)]) {
      final v = Label(value, Face.body(39, weight: 780), maxWidth: 170), x = side < 0 ? 56.0 : 744 - v.width;
      v.paint(c, Offset(x, y - v.height / 2), Craft.letterpress);
      final from = side < 0 ? x + v.width + 14 : 400 + l.width / 2 + 14, to = side < 0 ? 400 - l.width / 2 - 14 : x - 14;
      for (var d = from + ((to - from) % 13) / 2; d <= to; d += 13) {
        dots.addOval(Rect.fromCircle(center: Offset(d, y + 9), radius: 1.9));
      }
    }
  }
  work(c, Rect.fromLTRB(40, plan.rows - 30, 760, plan.rows + 100), (cv, p) => cv.drawPath(dots, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
}

/// The pencil on a string that every bar has, minus the string. [at] is the
/// point; it runs away at [turn].
void _pencil(Canvas c, Offset at, double turn, double long) {
  const half = 17.0, cone = 62.0;
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  final body = Rect.fromLTRB(cone, -half, long, half);
  paintShadow(c, Path()..addPolygon([Offset.zero, const Offset(cone, -half), Offset(long, -half), Offset(long, half), const Offset(cone, half)], true), lift: 11);
  c.drawPath(
    Path()..addPolygon(const [Offset.zero, Offset(cone + 9, -half), Offset(cone + 9, half)], true),
    Paint()..shader = ui.Gradient.linear(const Offset(0, -half), const Offset(0, half), const [Color(0xFFF0CD98), Color(0xFFD9A868), Color(0xFF93652F)], const [0, .45, 1]),
  );
  c.drawPath(Path()..addPolygon(const [Offset(-1, 0), Offset(20, -5.6), Offset(22, 0), Offset(20, 5.6)], true), Paint()..color = const Color(0xFF1C1716));
  // Three faces of the hexagon, each biting into the wood its own way.
  for (final (y0, y1, color) in const [(-half, -6.5, Color(0xFFC23A2C)), (-6.5, 7.0, Color(0xFF9C2119)), (7.0, half, Color(0xFF5B0F0E))]) {
    final mid = (y0 + y1) / 2;
    c.drawPath(
      Path()
        ..moveTo(long, y0)
        ..lineTo(cone + 2, y0)
        ..quadraticBezierTo(cone + 16, mid, cone + 2, y1)
        ..lineTo(long, y1)
        ..close(),
      Paint()..color = color,
    );
  }
  c.drawRect(Rect.fromLTRB(cone + 14, -half + 2, long, -half + 4.5), Paint()..color = const Color(0x66FFD9C4));
  c.drawRect(body, grit(Grit.wear, BlendMode.multiply, .3, sx: 1.2, sy: .3, tint: const Color(0xFF2A0705)));
  final mark = Label(Rotulo.jogo, Face.title(15, spacing: 3));
  mark.stampAt(Offset(long - 210, .2 - mark.capMiddle))(c, Paint()..color = const Color(0xFFE9BF6E));
  // Ferrule and what is left of the rubber.
  final ring = Rect.fromLTRB(long - 58, -half - 1.5, long - 18, half + 1.5);
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(long - 20, -half + .5, long + 13, half - .5), const Radius.circular(9)),
    Paint()..shader = ui.Gradient.linear(const Offset(0, -half), const Offset(0, half), const [Color(0xFFE7A08E), Color(0xFFB9604F), Color(0xFF6B2C25)], const [0, .5, 1]),
  );
  c.drawRect(ring, Paint()..shader = ui.Gradient.linear(ring.topCenter, ring.bottomCenter, const [Color(0xFF8F5F26), Color(0xFFFFE9AE), Color(0xFFB9812F), Color(0xFF3F260A)], const [0, .25, .6, 1]));
  for (final x in const [50.0, 42.0, 28.0]) {
    c.drawRect(Rect.fromLTRB(long - x, ring.top, long - x + 2.4, ring.bottom), Paint()..color = const Color(0x80301B06));
  }
  c.restore();
}

String _spoken(Page page) {
  final [a, b] = page.people;
  String time(Account p) => p.fastestDraw == null ? '' : ' ${Rotulo.saqueMaisRapido}, ${p.name}: ${p.fastestDraw} ms.';
  return '${a.name} ${a.wins}, ${b.name} ${b.wins}. ${page.holder}: ${Rotulo.seguidas(page.streak)}.'
      '${page.pending == null ? '' : ' ${Rotulo.revanchePendente(page.pending!)}.'}'
      '${[for (final m in modeOrder) if (page.wins(a.name, m) + page.wins(b.name, m) > 0) ' ${m.texto.nome}: ${page.wins(a.name, m)} a ${page.wins(b.name, m)}.'].join()}'
      '${time(a)}${time(b)}';
}
