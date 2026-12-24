import 'package:flutter/widgets.dart';

import '../lettering.dart';
import '../shells.dart';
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
      WorkedText(word, style: Face.title(hidden ? 60 : 44), craft: Craft.letterpress, color: ink, maxWidth: hidden ? 340 : 142, capBox: true),
    ],
  );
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
