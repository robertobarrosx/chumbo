import 'package:flutter/widgets.dart';

import '../buttons.dart';
import '../icons.dart';
import '../lettering.dart';
import '../theme.dart';
import '../worked.dart';

/// The note that comes up when an item is lifted: 920 x 305.
class ItemCard extends StatelessWidget {
  static const size = Size(920, 305);

  final String name, effect, flavour;
  final String useLabel;

  /// Set when the item cannot be used now: replaces the button.
  final String? blockedReason;
  final VoidCallback? onUse;
  const ItemCard({super.key, required this.name, required this.effect, required this.flavour, this.useLabel = 'USAR', this.blockedReason, this.onUse});

  @override
  Widget build(BuildContext context) {
    final why = blockedReason, seed = name.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xfff);
    return SizedBox.fromSize(
      size: size,
      child: RepaintBoundary(
        child: PaperSheet(
          seed: seed,
          torn: const {AxisDirection.up, AxisDirection.right},
          foldsX: const [.505],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(44, 20, 34, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 110,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: const Alignment(-1, -.12),
                          child: WorkedText(name, style: Face.title(94), craft: Craft.letterpress, maxWidth: why == null ? 540 : 360, capBox: true),
                        ),
                      ),
                      const SizedBox(width: 18),
                      if (why == null)
                        SizedBox(width: 280, child: PlateButton(label: useLabel, onTap: onUse, height: 108, letter: 64))
                      else
                        _Blocked(why),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Align(
                    // One line of effect does not hang from the top edge.
                    alignment: const Alignment(-1, -.4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        WorkedText(effect, style: Face.body(42, weight: 680, height: 1.12), craft: Craft.letterpress, maxWidth: 842, maxHeight: 96, maxLines: 2),
                        if (flavour.isNotEmpty) WorkedText(flavour, style: Face.body(34.5, weight: 580, italic: true, height: 1.15), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: 858),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Red pencil box around a padlock and the reason, where the button would be.
class _Blocked extends StatelessWidget {
  final String why;
  const _Blocked(this.why);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 110,
    child: CustomPaint(
      painter: _PencilBox(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 24, 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            const GlyphIcon(Glyph.lock, size: 58, color: Tone.redInk, craft: Craft.letterpress),
            WorkedText(why, style: Face.body(38, weight: 760, height: 1.06), craft: Craft.letterpress, color: Tone.redInk, maxWidth: 350, maxHeight: 84, maxLines: 2),
          ],
        ),
      ),
    ),
  );
}

class _PencilBox extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.6
      ..color = Tone.redInk.withValues(alpha: .85);
    // Drawn by hand: sides overshoot and bow.
    canvas.drawPath(
      Path()
        ..moveTo(-6, 5)
        ..quadraticBezierTo(s.width * .5, -3, s.width + 5, 4)
        ..moveTo(s.width - 2, -5)
        ..quadraticBezierTo(s.width + 3, s.height * .5, s.width - 3, s.height + 6)
        ..moveTo(s.width + 6, s.height - 3)
        ..quadraticBezierTo(s.width * .5, s.height + 4, -4, s.height - 2)
        ..moveTo(3, s.height + 6)
        ..quadraticBezierTo(-3, s.height * .5, 2, -6),
      p,
    );
  }

  @override
  bool shouldRepaint(_PencilBox old) => false;
}
