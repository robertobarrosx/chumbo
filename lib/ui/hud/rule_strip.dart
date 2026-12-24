import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../icons.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// What has to be learnt, once, on the paper the Table speaks with: not burnt
/// letter by letter but printed, all there from the first frame, behind a red
/// end with the pointing hand of old notices. It weighs more than any line and
/// takes the same room.
class RuleStrip extends StatefulWidget {
  static const maxText = 486.0;

  /// Width of the red end.
  static const _stub = 96.0;
  final String text;

  /// Lands without a sound: it was here before, or there are two of them.
  final bool quiet;
  final VoidCallback? onBegin;
  const RuleStrip(this.text, {super.key, this.quiet = false, this.onBegin});

  static Label _set(String text) => Label(text, Face.body(48, weight: 800, height: 1.08), maxWidth: maxText, maxLines: 2);
  static Size sizeFor(String text) => switch (_set(text)) { final l => Size(_stub + l.width + 56, l.height + 40) };

  @override
  State<RuleStrip> createState() => _RuleStripState();
}

class _RuleStripState extends State<RuleStrip> {
  @override
  void initState() {
    super.initState();
    if (!widget.quiet) UiSounds.play(UiCue.cardLand);
    widget.onBegin?.call();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: widget.text,
    child: SizedBox.fromSize(
      size: RuleStrip.sizeFor(widget.text),
      child: RepaintBoundary(
        child: Baked(
          bakeKey: ('rule-strip', widget.text),
          bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
          paint: (c, s) => _paint(c, Offset.zero & s, RuleStrip._set(widget.text)),
        ),
      ),
    ),
  );

  static void _paint(Canvas c, Rect r, Label text) {
    final shape = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)));
    paintShadow(c, shape, lift: 17);
    paintPaper(c, r, seed: 58, age: .5, thickness: 4, outline: shape, shadow: false);
    void print(Rect area, Stamp stamp, Color color, double size) => work(c, area, stamp, Craft.letterpress, color: color, size: size);

    final stub = RRect.fromRectAndCorners(Rect.fromLTWH(10, 10, RuleStrip._stub - 10, r.height - 20), topLeft: const Radius.circular(5), bottomLeft: const Radius.circular(5));
    print(stub.outerRect, (cv, p) => cv.drawRRect(stub, p), Tone.redInk, 60);
    paintGlyph(c, Glyph.point, Rect.fromCenter(center: stub.center, width: 72, height: 72), Craft.letterpress, color: const Color(0xFFF6E7C6));
    // The frame of a notice, open where the red end begins.
    final left = RuleStrip._stub + 6, right = r.right - 10;
    print(r, (cv, p) {
      for (final (y, w) in [(10.0, 4.0), (17.0, 1.6), (r.height - 14, 4.0), (r.height - 18.6, 1.6)]) {
        cv.drawRect(Rect.fromLTRB(left, y, right, y + w), p);
      }
      cv.drawRect(Rect.fromLTRB(right - 4, 10, right, r.height - 10), p);
    }, Tone.redInk, 34);
    text.paint(c, Offset(RuleStrip._stub + 22, (r.height - text.height) / 2 - 1), Craft.letterpress);
  }
}
