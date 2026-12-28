import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/cellar.dart';
import 'assets.dart';

/// The stairs to the cellar of the house, seen from above: a round well in the
/// middle of the table, with eight steps that go down round it, one for each
/// [Cellar]. The ones that are open have a blue flame on them.
///
/// Fills a square. The first step begins at twelve o'clock, and they go down
/// clockwise, an eighth of a turn each.
class WellView extends StatelessWidget {
  final GameAssets assets;

  /// The deepest step that is open, and the one these two will sit at.
  final Cellar open, chosen;

  /// A step was touched, open or not. Null: it is only a picture.
  final ValueChanged<Cellar>? onChoose;
  final double daylight;
  const WellView({super.key, required this.assets, required this.open, required this.chosen, this.onChoose, this.daylight = 0});

  /// The step at [at] of a well of this [size], or null outside of it.
  static Cellar? stepAt(Offset at, Size size) {
    final o = at - size.center(Offset.zero), r = o.distance / size.shortestSide * 2;
    if (r > 1 || r < .16) return null;
    return Cellar.values[((atan2(o.dy, o.dx) + pi / 2) % (2 * pi) / (pi / 4)).floor() % 8];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: onChoose == null
            ? null
            : (d) {
                final c = stepAt(d.localPosition, size);
                if (c != null) onChoose!(c);
              },
        child: CustomPaint(size: size, painter: _Draft(open, chosen)),
      );
    },
  );
}

/// Stands in for the picture until it comes.
class _Draft extends CustomPainter {
  final Cellar open, chosen;
  const _Draft(this.open, this.chosen);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0B0908));
    for (final s in Cellar.values) {
      final lit = s.index <= open.index, deep = 1 - s.index / 9;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * .96),
        -pi / 2 + s.index * pi / 4 + .02,
        pi / 4 - .04,
        true,
        Paint()..color = Color.lerp(const Color(0xFF120E0C), s == chosen ? const Color(0xFF5E86C8) : const Color(0xFF3A3230), lit ? deep : .12)!,
      );
    }
    canvas.drawCircle(c, r * .16, Paint()..color = const Color(0xFF050404));
  }

  @override
  bool shouldRepaint(_Draft old) => old.open != open || old.chosen != chosen;
}
