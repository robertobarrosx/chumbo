import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../icons.dart';
import '../lettering.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The question somebody has to read out loud before they answer: a card of the
/// house slipped over the second row of the tray, 900 x 176 with its top-left
/// corner at seat-local (50, 1752). It stays whole until the decision is made.
/// Put it in a `HudSlot`, which swings it up and drops it flat.
class QuestionCard extends StatelessWidget {
  static const size = Size(900, 176), origin = Offset(50, 1752);

  /// Width of the red end with the eye on it.
  static const _stub = 150.0;

  final String text;

  /// What to do with it, over the question.
  final String heading;
  const QuestionCard(this.text, {super.key, this.heading = 'LEIA EM VOZ ALTA'});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '$heading. $text',
    child: SizedBox.fromSize(
      size: size,
      child: RepaintBoundary(
        child: Baked(
          bakeKey: ('question', text, heading),
          bleed: const EdgeInsets.fromLTRB(40, 20, 40, 64),
          paint: (c, s) => _paint(c, Offset.zero & s),
        ),
      ),
    ),
  );

  void _paint(Canvas c, Rect r) {
    final shape = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(20)));
    paintShadow(c, shape, lift: 20);
    paintPaper(c, r, seed: 63, age: .6, thickness: 5, outline: shape, shadow: false);

    // The end you hold it by, printed solid, with the eye left in the paper.
    final stub = RRect.fromRectAndCorners(const Rect.fromLTWH(13, 13, _stub - 13, 150), topLeft: const Radius.circular(10), bottomLeft: const Radius.circular(10));
    work(c, stub.outerRect, (cv, p) => cv.drawRRect(stub, p), Craft.letterpress, color: Tone.redInk, size: 60);
    final mid = Offset(stub.outerRect.center.dx, r.center.dy);
    final rays = Path();
    for (final y in const [-1.0, 1.0]) {
      rays
        ..addPath(lozenge(mid + Offset(0, y * 54), 9, 17), Offset.zero)
        ..addPath(lozenge(mid + Offset(-28, y * 47), 6, 11), Offset.zero)
        ..addPath(lozenge(mid + Offset(28, y * 47), 6, 11), Offset.zero);
    }
    const cream = Color(0xFFF6E7C6);
    work(c, stub.outerRect, (cv, p) => cv.drawPath(rays, p), Craft.letterpress, color: cream, size: 30);
    paintGlyph(c, Glyph.eye, Rect.fromCenter(center: mid, width: 98, height: 98), Craft.letterpress, color: cream);

    const left = _stub + 26, right = 868.0, room = right - left;
    final head = Label(heading, Face.body(34, weight: 800, spacing: 3.4, height: 1), maxWidth: room - 60);
    // As big as it fits: one line when it is short, two even ones otherwise.
    final one = Label(text, Face.body(56, weight: 720, height: 1), maxWidth: room);
    final say = one.scale > .93 ? one : Label(text, Face.body(52, weight: 720, height: 1.04), maxWidth: room, maxHeight: 112, maxLines: 2);
    const top = 17.0, foot = 163.0;
    head.paint(c, const Offset(left, top), Craft.letterpress, color: Tone.redInk);
    // The rule runs on from the heading to the far edge.
    final y = top + head.height * .5, from = left + head.width + 18;
    if (right - from > 70) {
      final rule = rulePath(Offset((from + right) / 2, y), right - from, weight: 3.4);
      work(c, Rect.fromLTRB(from, y - 12, right, y + 12), (cv, p) => cv.drawPath(rule, p), Craft.letterpress, color: Tone.redInk, size: 30);
    }
    final under = top + head.height + 4;
    say.paint(c, Offset(left, under + (foot - under - say.height) / 2), Craft.letterpress);
  }
}
