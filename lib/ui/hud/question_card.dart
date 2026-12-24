import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../lettering.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The question somebody has to read out loud before they answer: a card of the
/// house slipped over the second row of the tray, 900 x 132 with its top-left
/// corner at seat-local (50, 1738). It ends where the flames of the candles
/// begin, and stays whole until the decision is made. Put it in a `HudSlot`,
/// which swings it up and drops it flat.
class QuestionCard extends StatelessWidget {
  static const size = Size(900, 132), origin = Offset(50, 1738);

  /// Width of the red end you hold it by.
  static const _stub = 196.0;

  final String text;

  /// What to do with it, on the red end: one word to a line, or up to seven
  /// letters.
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

    // The end you hold it by, printed solid, with the order left in the paper.
    const cream = Color(0xFFF6E7C6);
    final stub = RRect.fromRectAndCorners(Rect.fromLTWH(11, 11, _stub - 11, r.height - 22), topLeft: const Radius.circular(11), bottomLeft: const Radius.circular(11)), box = stub.outerRect;
    work(c, box, (cv, p) => cv.drawRRect(stub, p), Craft.letterpress, color: Tone.redInk, size: 60);
    final words = _lines(heading), pitch = words.length > 2 ? 33.0 : 40.0, letter = words.length > 2 ? 34.0 : 44.0;
    for (final (i, w) in words.indexed) {
      final l = Label(w, Face.body(letter, weight: 840, spacing: 1.6, height: 1), maxWidth: box.width - 20);
      l.paint(c, l.centredOn(Offset(box.center.dx, r.center.dy + (i - (words.length - 1) / 2) * pitch)), Craft.letterpress, color: cream);
    }
    // Teeth where it would tear off.
    final teeth = Path();
    for (var y = 22.0; y < r.height - 14; y += 14.6) {
      teeth.addPath(lozenge(Offset(_stub + 8, y), 5, 9), Offset.zero);
    }
    work(c, Rect.fromLTWH(_stub, 0, 16, r.height), (cv, p) => cv.drawPath(teeth, p), Craft.letterpress, color: Tone.redInk, size: 30);

    // As big as it fits: one line when it is short, two even ones otherwise.
    const left = _stub + 30, room = 872.0 - left;
    final one = Label(text, Face.body(56, weight: 720, height: 1), maxWidth: room);
    final say = one.scale > .93 ? one : Label(text, Face.body(52, weight: 720, height: 1.02), maxWidth: room, maxHeight: r.height - 22, maxLines: 2);
    say.paint(c, Offset(left, (r.height - say.height) / 2 - 1), Craft.letterpress);
  }

  /// [heading] in up to three lines: small words go with the one after them.
  static List<String> _lines(String heading) {
    final out = <String>[];
    for (final w in heading.split(' ')) {
      out.isNotEmpty && out.last.length < 3 ? out.last = '${out.last} $w' : out.add(w);
    }
    return out;
  }
}
