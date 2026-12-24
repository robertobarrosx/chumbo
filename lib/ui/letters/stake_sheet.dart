import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'figures.dart';
import 'letter_sheet.dart';
import 'pen.dart';

/// What whoever loses will owe: a leaf out of the book of debts, the same one in
/// front of each person, where the letter lies, 900 x 500 at (50, 1130).
///
/// A tap on a line puts my cross in its box ([mine]). The other person's wish
/// comes through on my leaf like carbon copy, as a thumb on the ring at the end
/// of the line ([theirs]). Once both want the same line a pen goes around it as
/// [agreed] runs from 0 to 1, and there the stamp falls; nothing is stamped when
/// the last of the [options], "nothing", is what they agree on. Until then
/// anyone may tap another line. It makes no sound: the table knows when.
///
/// [badge] marks the first line: that one is already owed.
class StakeSheet extends StatefulWidget {
  static const size = LetterSheet.size, origin = LetterSheet.origin;

  /// Where the line [i] of [n] can be touched.
  static Rect line(int i, [int n = 4]) => Rect.fromLTWH(16, 113 + i * 370 / n, 868, 370 / n);

  final String heading;
  final List<String> options;
  final int? mine, theirs;
  final double agreed;
  final String? badge;
  final String stamp;
  final ValueChanged<int> onPick;
  const StakeSheet({
    super.key,
    required this.heading,
    required this.options,
    this.mine,
    this.theirs,
    this.agreed = 0,
    this.badge,
    this.stamp = Rotulo.combinado,
    required this.onPick,
  });

  @override
  State<StakeSheet> createState() => _StakeSheetState();
}

class _StakeSheetState extends State<StakeSheet> with TickerProviderStateMixin {
  late final _cross = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), value: widget.mine == null ? 0 : 1);
  late final _thumb = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: widget.theirs == null ? 0 : 1);
  late final _done = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: widget.agreed >= 1 ? 1 : 0);

  @override
  void didUpdateWidget(StakeSheet old) {
    super.didUpdateWidget(old);
    if (widget.mine != old.mine) widget.mine == null ? _cross.value = 0 : _cross.forward(from: 0);
    if (widget.theirs != old.theirs) widget.theirs == null ? _thumb.value = 0 : _thumb.forward(from: 0);
    if (widget.agreed >= 1 && old.agreed < 1) _done.forward(from: 0);
    if (widget.agreed < 1) _done.value = 0;
  }

  @override
  void dispose() {
    _cross.dispose();
    _thumb.dispose();
    _done.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget, page = _Page(w.heading, w.options, w.badge, w.stamp);
    return SizedBox.fromSize(
      size: StakeSheet.size,
      child: CustomPaint(
        painter: _StakePainter(page, w.mine, w.theirs, w.agreed.clamp(0, 1), _cross, _thumb, _done, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
        child: Stack(
          children: [
            for (final (i, o) in w.options.indexed)
              Positioned.fromRect(
                rect: StakeSheet.line(i, w.options.length),
                child: Semantics(
                  button: true,
                  selected: w.mine == i,
                  label: '${w.heading} $o',
                  child: GestureDetector(
                    key: ValueKey(('stake', i)),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: w.agreed >= 1 ? null : (_) => w.onPick(i),
                    onTap: () {},
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The printed leaf.
class _Page {
  static const _all = Rect.fromLTWH(0, 0, 900, 500), text = 134.0, box = 66.0, ring = 826.0;
  final String heading, stamp;
  final List<String> options;
  final String? badge;
  const _Page(this.heading, this.options, this.badge, this.stamp);

  Object get key => ('stake', heading, options.join('|'), badge);
  Rect line(int i) => StakeSheet.line(i, options.length);
  Offset boxAt(int i) => Offset(box, line(i).center.dy);
  Offset ringAt(int i) => Offset(ring, line(i).center.dy);

  Label? get _badge => badge == null ? null : Label(badge!.toUpperCase(), Face.body(34.5, weight: 800, height: 1), maxWidth: 160, maxHeight: 73, maxLines: 2, align: TextAlign.center);
  Rect get _badgeBox => Rect.fromLTWH(780 - _badge!.width, line(0).center.dy - 41, _badge!.width, 82);

  /// Where the words of a line have to end: the pen still has to go around them.
  double _end(int i) => i == 0 && badge != null ? _badgeBox.left - 28 : 778;

  Label words(int i) {
    final last = i == options.length - 1;
    return Label(options[i], Face.body(44, weight: last ? 560 : 680, italic: last, height: 1.02), maxWidth: _end(i) - text);
  }

  /// What the pen goes around: the box and the words, not the ring.
  Rect around(int i) {
    final r = line(i);
    return Rect.fromLTRB(24, r.top + 6, math.min(_end(i) + 10, text + words(i).width + 40), r.bottom - 6);
  }

  /// The leaf before anything is written on its lines, for the words to fade into.
  void bare(Canvas c) {
    paintPaper(c, _all, seed: 31, age: .85, thickness: 2.4, torn: const {AxisDirection.up}, foldsX: const [.5], shadow: false);
    Path bar(double l, double t, double r, double b) => Path()..addRect(Rect.fromLTRB(l, t, r, b));

    // Ruled like a book of accounts: a red margin, a pale blue line per entry.
    final ruled = Path();
    for (var i = 1; i < options.length; i++) {
      ruled.addPath(bar(30, line(i).top - 1.2, 870, line(i).top + 1.2), Offset.zero);
    }
    work(c, _all, (cv, p) => cv.drawPath(ruled, p), Craft.letterpress, color: const Color(0xFF6F8F98), size: 30);
    final red = bar(112, line(0).top, 114.6, _all.bottom - 16)
      ..addPath(bar(118, line(0).top, 119.4, _all.bottom - 16), Offset.zero)
      ..addPath(bar(30, line(0).top - 7, 870, line(0).top - 2.4), Offset.zero)
      ..addPath(bar(30, line(0).top - 11.4, 870, line(0).top - 10), Offset.zero);
    work(c, _all, (cv, p) => cv.drawPath(red, p), Craft.letterpress, color: Tone.redInk, size: 34);

    final title = Label(heading, Face.title(74), maxWidth: 560, maxHeight: 92);
    title.paint(c, Offset(text - 4, 60 - title.capMiddle), Craft.letterpress);
    // The line runs on to the edge, for the entries to finish the sentence.
    final from = text + title.width + 26, mid = (from + 862) / 2;
    if (862 - from > 90) work(c, _all, (cv, p) => cv.drawPath(rulePath(Offset(mid, 63), 862 - from), p), Craft.letterpress, color: Tone.redInk, size: 34);
  }

  void paint(Canvas c) {
    bare(c);
    for (var i = 0; i < options.length; i++) {
      final l = words(i), last = i == options.length - 1;
      l.paint(c, Offset(text, line(i).center.dy - l.capMiddle), Craft.letterpress, color: last ? Tone.inkSoft : Tone.ink);
      final b = Rect.fromCenter(center: boxAt(i), width: 50, height: 50);
      final frame = Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(RRect.fromRectAndRadius(b, const Radius.circular(3)))
        ..addRRect(RRect.fromRectAndRadius(b.deflate(3.4), const Radius.circular(1.5)));
      work(c, _all, (cv, p) => cv.drawPath(frame, p), Craft.letterpress, size: 40);
      final dots = Path();
      for (var k = 0; k < 20; k++) {
        final a = k * math.pi / 10;
        dots.addOval(Rect.fromCircle(center: ringAt(i) + Offset(math.cos(a), math.sin(a)) * 37, radius: 2.1));
      }
      work(c, _all, (cv, p) => cv.drawPath(dots, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
    }

    if (_badge case final l?) {
      final r = _badgeBox, at = r.center;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(-.04);
      c.translate(-at.dx, -at.dy);
      // Between two bars, open at the sides: a frame would not leave the pen
      // room to pass.
      work(c, r, (cv, p) {
        cv.drawPath(
          Path()
            ..addRect(Rect.fromLTWH(r.left, r.top, r.width, 3.2))
            ..addRect(Rect.fromLTWH(r.left, r.bottom - 3.2, r.width, 3.2)),
          p,
        );
        l.stampAt(Offset(at.dx - l.width / 2, at.dy - l.height / 2))(cv, p);
      }, Craft.rubber, size: 34);
      c.restore();
    }
  }

  // ------------------------------------------------------------- the stamp

  Label get _seal => Label(stamp.toUpperCase(), Face.title(104, spacing: 3), maxWidth: 520);
  Rect get sealBox => Rect.fromCenter(center: Offset.zero, width: _seal.width + 68, height: 136);

  void paintSeal(Canvas c) {
    final l = _seal, r = sealBox;
    work(c, r, (cv, p) {
      cv.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)))
          ..addRRect(RRect.fromRectAndRadius(r.deflate(6), const Radius.circular(9)))
          ..addRRect(RRect.fromRectAndRadius(r.deflate(11), const Radius.circular(6)))
          ..addRRect(RRect.fromRectAndRadius(r.deflate(13), const Radius.circular(5))),
        p,
      );
      l.stampAt(Offset(-l.width / 2, -l.capMiddle))(cv, p);
    }, Craft.rubber, size: 60);
  }
}

class _StakePainter extends CustomPainter {
  final _Page page;
  final int? mine, theirs;
  final double agreed;
  final Animation<double> cross, thumb, done;
  final double ratio;
  final Color light;
  _StakePainter(this.page, this.mine, this.theirs, this.agreed, this.cross, this.thumb, this.done, this.ratio, this.light)
    : super(repaint: Listenable.merge([cross, thumb, done, Grit.epoch]));

  static const _dark = EdgeInsets.fromLTRB(34, 20, 34, 52);

  @override
  bool? hitTest(Offset position) => false;

  @override
  void paint(Canvas c, Size size) {
    final box = Offset.zero & size, out = box.inflate(8), dark = _dark.inflateRect(box);
    Bakery.draw(c, Bakery.get('letter shadow', dark, ratio / 2, (c) => paintShadow(c, Path()..addRect(box.deflate(2)), lift: 15)), dark);
    final bare = Bakery.get(('stake leaf', page.heading, page.options.length), out, ratio, page.bare);
    Bakery.draw(c, Bakery.get(page.key, out, ratio, page.paint), out, light: light);

    // The other person's thumb comes through from the leaf over there.
    const print = Rect.fromLTRB(-40, -50, 40, 50);
    if (theirs case final i? when i < page.options.length) {
      final t = Curves.easeOut.transform(thumb.value), at = page.ringAt(i);
      final image = Bakery.get('stake thumb', print, ratio, (c) {
        c.scale(.96);
        work(c, print, (cv, p) => cv.drawPath(thumbPrint(), p), Craft.rubber, color: const Color(0xFF2E3C86), size: 30);
      });
      c
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(.22 - .1 * (i % 3))
        ..scale(1.3 - .3 * t);
      Bakery.draw(c, image, print, opacity: t, light: light);
      c.restore();
    }

    final ink = Paint()..color = Color.from(alpha: .94, red: penInk.r * light.r, green: penInk.g * light.g, blue: penInk.b * light.b);
    if (mine case final i? when i < page.options.length) {
      c.drawPath(penCross(Rect.fromCenter(center: page.boxAt(i), width: 50, height: 50), cross.value), ink);
    }

    final common = mine == theirs ? mine : null;
    if (common == null || agreed <= 0) return;
    // What nobody wants fades back into the paper, the line they share is
    // circled...
    final t = done.value;
    if (t > 0) {
      for (var i = 0; i < page.options.length; i++) {
        if (i == common) continue;
        c
          ..save()
          ..clipRect(Rect.fromLTRB(0, page.line(i).top + 2, 900, page.line(i).bottom - 2), doAntiAlias: false);
        Bakery.draw(c, bare, out, opacity: .7 * math.min(1, t * 3), light: light);
        c.restore();
      }
    }
    c.drawPath(penLoop(page.around(common), agreed, common + 3), ink);
    // ...and stamped, on the lines that are left over.
    if (t <= 0 || common == page.options.length - 1) return;
    final fall = Curves.easeIn.transform(math.min(1, t / .22)), after = ((t - .22) / .5).clamp(0.0, 1.0), n = page.options.length;
    final far = common < n / 2 ? page.line(n - 2).bottom : page.line(1).top, seal = page.sealBox.inflate(16);
    final image = Bakery.get(('stake seal', page.stamp), seal, ratio, page.paintSeal);
    c
      ..save()
      ..translate(520, far)
      ..rotate(-.085)
      ..scale(1 + .75 * (1 - fall) - .03 * math.sin(after * math.pi));
    Bakery.draw(c, image, seal, opacity: fall, light: light);
    c.restore();
  }

  @override
  bool shouldRepaint(_StakePainter old) =>
      old.page.key != page.key || old.page.stamp != page.stamp || old.mine != mine || old.theirs != theirs || old.agreed != agreed || old.ratio != ratio || old.light != light;
}
