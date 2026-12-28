import 'dart:math';

import 'package:flutter/widgets.dart';

import '../content/rotulos.dart';
import '../game/cellar.dart';
import '../ui/core_space.dart';
import 'assets.dart';
import 'mood.dart';
import 'stage.dart';
import 'stage_painter.dart';

/// The stairs to the cellar of the house, seen from above: the ring of the table
/// with a round well in it, and eight steps that go down round it, one for each
/// [Cellar]. Those that are open have a blue flame on them, and the strongest burns
/// where these two will sit.
///
/// Fills a square. The first step begins at twelve o'clock, and they go down
/// clockwise, an eighth of a turn each. The pictures are large: they are in memory
/// for as long as one of these is on the screen.
class WellView extends StatefulWidget {
  final GameAssets assets;

  /// The deepest step that is open, and the one these two will sit at.
  final Cellar open, chosen;

  /// A step was touched, open or not. Null: it is only a picture.
  final ValueChanged<Cellar>? onChoose;
  final double daylight;
  const WellView({super.key, required this.assets, required this.open, required this.chosen, this.onChoose, this.daylight = 0});

  /// The step at [at] of a view of this [size], or null on the brass and in the
  /// middle, where there is nothing to stand on.
  static Cellar? stepAt(Offset at, Size size) {
    final o = at - size.center(Offset.zero), r = o.distance / WellPainter.radius(size);
    if (r > 1 || r < .16) return null;
    return Cellar.values[((atan2(o.dy, o.dx) + pi / 2) % (2 * pi) / (pi / 4)).floor() % 8];
  }

  @override
  State<WellView> createState() => _WellViewState();
}

class _WellViewState extends State<WellView> with SingleTickerProviderStateMixin {
  late final _s = Stage(widget.assets, rng: Random(8))
    ..mood = Mood.house
    ..lamp = .3
    ..plate = Rotulo.osDoisOuNinguem
    ..wellAt = widget.chosen.index.toDouble()
    ..wellFire = 1.4;
  final _touched = List.filled(8, 0.0);
  late final _clock = createTicker(_tick);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.assets.bare) return;
    _clock.start();
    widget.assets.holdWell(_s).then((_) {
      if (mounted) _s.run(widget.onChoose == null ? .3 : 1.2, (v) => _s.well = v, curve: Curves.easeInOutSine);
    });
  }

  void _tick(Duration t) {
    final dt = min((t - _last).inMicroseconds / 1e6, .05);
    _last = t;
    for (var i = 0; i < 8; i++) {
      _touched[i] = max(0, _touched[i] - dt * 1.6);
      _s.wellFlames[i] = i > widget.open.index ? 0 : .62 + .5 * _touched[i];
    }
    _s
      ..daylight = widget.daylight
      ..tick(dt);
  }

  /// The flame takes the stairs, however far it is sent.
  @override
  void didUpdateWidget(WellView old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    final from = _s.wellAt, way = widget.chosen.index - from;
    _s
      ..stop('walk')
      ..run(.24 + .12 * way.abs(), (v) => _s.wellAt = from + way * v, curve: Curves.easeInOutCubic, tag: 'walk');
  }

  @override
  void dispose() {
    _clock.dispose();
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final choose = widget.onChoose;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        void on(Offset at, void Function(Cellar step) then) {
          if (WellView.stepAt(at, size) case final step?) then(step);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: choose == null ? null : (d) => on(d.localPosition, (step) => _touched[step.index] = 1),
          onTapUp: choose == null ? null : (d) => on(d.localPosition, choose),
          child: RepaintBoundary(
            child: CustomPaint(size: size, painter: widget.assets.bare ? null : WellPainter(_s, _touched, pixels: CoreSpace.ratioOf(context))),
          ),
        );
      },
    );
  }
}
