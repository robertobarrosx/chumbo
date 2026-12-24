import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../lettering.dart';
import '../theme.dart';
import 'envelope.dart';

/// "Chegou carta": the letter that is waiting, tucked under the foot of the bill
/// and the mark for a rematch, which is what opens it. [title] is the line of
/// that letter (`carta.chegou`, up to twenty letters), [hint] what to do about
/// it ("Abre na próxima partida"). [seal] is the picture of the wax, 800 x 800.
///
/// `SeatResult(arrived: ..., arrivedHint: ...)` places it; by itself it is 880 x
/// 168 and wants to lie at seat-local (60, 1596), under everything else. Only its
/// first 120 are meant to be seen and the middle belongs to the mark.
class ArrivedTag extends StatelessWidget {
  static const size = Size(880, 168);

  /// Where the words go, on either side of the mark.
  static const _band = 75.0, _left = Rect.fromLTRB(107, 34, 310, 116), _right = Rect.fromLTRB(570, 34, 860, 116);
  final String title, hint;
  final ui.Image? seal;
  const ArrivedTag({super.key, required this.title, required this.hint, this.seal});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$title. $hint',
    child: Baked(
      bakeKey: ('arrived', title, hint, seal ?? LetterArt.seal),
      bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
      paint: (c, s) {
        paintEnvelope(c, Offset.zero & s, seed: 17, flaps: false);
        drawLetterSeal(c, const Offset(45, _band), 40, seal ?? LetterArt.seal);
        final name = Label(title, Face.title(45), maxWidth: _left.width, maxHeight: _left.height, maxLines: 2);
        final line = Label(hint, Face.body(37, weight: 740, height: 1.05), maxWidth: _right.width, maxHeight: _right.height, maxLines: 2, align: TextAlign.center);
        // Kraft drinks the ink: it takes a second hand.
        for (var i = 0; i < 2; i++) {
          name.paint(c, Offset(_left.left, _band - name.height / 2 + name.cap * .04), Craft.letterpress);
          line.paint(c, Offset(_right.center.dx - line.width / 2, _band - line.height / 2), Craft.letterpress);
        }
      },
      child: SizedBox.fromSize(size: size),
    ),
  );
}
