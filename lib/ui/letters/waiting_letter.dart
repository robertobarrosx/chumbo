import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../buttons.dart';
import '../lettering.dart';
import '../theme.dart';
import 'envelope.dart';

/// The letter that waits on the cover, held down by the plate on top of it, with
/// its seal in sight and a slow light in the wax. [text] is what the table has to
/// say about it. It opens with the next match, so it leads where the plate leads.
///
/// `TitleScreen(letter: true, pending: text)` places it; 800 x 250, of which the
/// first 128 are meant to be seen.
class WaitingLetter extends StatelessWidget {
  static const size = Size(800, 250);
  static const _seal = Offset(98, 60), _radius = 66.0, _words = Rect.fromLTRB(204, 16, 772, 116);
  final String text;
  final VoidCallback onTap;
  const WaitingLetter({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: text,
    builder: (context, sink) => Transform.translate(
      offset: Offset(0, 5 * sink),
      child: Transform.rotate(
        angle: -.022,
        child: SizedBox.fromSize(
          size: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: Baked(bakeKey: ('waiting letter', text, LetterArt.envelope, LetterArt.seal), bleed: const EdgeInsets.fromLTRB(40, 60, 40, 60), paint: _paint)),
              Positioned.fromRect(
                rect: Rect.fromCircle(center: _seal, radius: 190),
                child: const SealGlow(),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void _paint(Canvas c, Size s) {
    // As much of it as is not under the plate.
    c.save();
    c.clipRect(Rect.fromLTRB(-40, -60, s.width + 40, s.height));
    drawEnvelope(c, Rect.fromLTWH(0, 0, s.width, s.width * 510 / 780), flaps: false);
    c.restore();
    drawLetterSeal(c, _seal, _radius, LetterArt.seal);
    final l = Label(text, Face.body(42, weight: 760, height: 1.1), maxWidth: _words.width, maxHeight: _words.height, maxLines: 2);
    // Kraft drinks the ink: it takes a second hand.
    for (var i = 0; i < 2; i++) {
      l.paint(c, Offset(_words.left, _words.center.dy - l.height / 2), Craft.letterpress);
    }
  }
}
