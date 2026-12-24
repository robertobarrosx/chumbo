import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'core_space.dart';
import 'motion.dart';
import 'shells.dart';
import 'sounds.dart';
import 'surfaces.dart';
import 'theme.dart';

/// Big cards in a row: drag them sideways, they have weight and snap. The ones
/// at the sides lean away and stand in the shade; a tap brings them in. When
/// one is taken out ([count] drops by one) the rest close the gap.
class Deck extends StatefulWidget {
  final int count, index;
  final Size card;
  final ValueChanged<int> onIndex;
  final Widget Function(BuildContext context, int i) builder;

  /// Distance between the middles of two neighbours.
  final double pitch;
  const Deck({super.key, required this.count, required this.index, required this.card, required this.onIndex, required this.builder, this.pitch = 800});

  @override
  State<Deck> createState() => _DeckState();
}

class _DeckState extends State<Deck> with TickerProviderStateMixin {
  late final AnimationController _page;

  /// The card nearest to the middle, and the one a drag started from.
  late int _near, _from;

  /// Steps that the cards from [_gapAt] on still have to walk to close a gap.
  late final _gap = AnimationController.unbounded(vsync: this, value: 0);
  int _gapAt = 0;

  @override
  void initState() {
    super.initState();
    // Not lazily: the first read may come after the owner has moved on.
    _near = _from = widget.index;
    _page = AnimationController.unbounded(vsync: this, value: widget.index.toDouble())..addListener(_click);
  }

  /// One dry tick for every card that crosses the middle.
  void _click() {
    final n = _page.value.round().clamp(0, widget.count - 1);
    if (n == _near) return;
    _near = n;
    UiSounds.play(UiCue.cardSlide, .7);
  }

  void _go(int i, [double velocity = 0]) {
    _page.animateWith(SpringSimulation(Pace.card, _page.value, i.toDouble(), velocity, snapToEnd: true, tolerance: const Tolerance(distance: .0006, velocity: .01)));
    if (i != widget.index) widget.onIndex(i);
  }

  @override
  void didUpdateWidget(Deck old) {
    super.didUpdateWidget(old);
    // Chosen from outside: by the belt, or by whoever owns the choice.
    if (old.index != widget.index && _near != widget.index) _go(widget.index);
    if (widget.count == old.count - 1 && widget.index == old.index) {
      _gapAt = widget.index;
      _gap
        ..value = 1
        ..animateWith(SpringSimulation(Pace.card, 1, 0, 0, snapToEnd: true, tolerance: const Tolerance(distance: .0006, velocity: .01)));
    }
  }

  @override
  void dispose() {
    _page.dispose();
    _gap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final mid = box.maxWidth / 2, h = widget.card.height;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          _page.stop();
          _from = _near;
        },
        onHorizontalDragUpdate: (d) {
          final v = _page.value, past = v < 0 && d.delta.dx > 0 || v > widget.count - 1 && d.delta.dx < 0;
          _page.value = v - d.delta.dx / widget.pitch * (past ? .32 : 1);
        },
        onHorizontalDragEnd: (d) {
          final v = -d.velocity.pixelsPerSecond.dx / widget.pitch, aim = (_page.value + v * .16).round();
          _go(aim.clamp(math.max(0, _from - 1), math.min(widget.count - 1, _from + 1)), v.clamp(-6, 6));
        },
        onHorizontalDragCancel: () => _go(_near),
        onTapUp: (d) {
          final side = d.localPosition.dx - mid;
          if (side.abs() < widget.card.width / 2) return;
          final to = _near + (side > 0 ? 1 : -1);
          if (to >= 0 && to < widget.count) _go(to);
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([_page, _gap]),
          builder: (context, _) {
            final light = CoreSpace.lightOf(context);
            double from(int i) => i - _page.value + (i >= _gapAt ? _gap.value : 0);
            // Two to each side: the next one is baked while nothing moves.
            final shown = [
              for (var i = 0; i < widget.count; i++)
                if (from(i).abs() < 2.02) i,
            ]..sort((a, b) => from(b).abs().compareTo(from(a).abs()));
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final i in shown)
                  () {
                    final d = from(i), away = d.abs().clamp(0.0, 1.0);
                    return Positioned(
                      key: ValueKey(i),
                      left: mid - widget.card.width / 2 + d * widget.pitch,
                      top: 30 * d * d,
                      width: widget.card.width,
                      height: h,
                      child: Transform.rotate(
                        angle: d * .062,
                        alignment: const Alignment(0, 1.6),
                        child: CoreSpace(
                          pixelRatio: CoreSpace.ratioOf(context),
                          light: Color.lerp(light, lit(const Color(0xFF6E5A4C), light), away)!,
                          child: RepaintBoundary(
                            // Only the one in the middle is read aloud.
                            child: ExcludeSemantics(excluding: away > .5, child: widget.builder(context, i)),
                          ),
                        ),
                      ),
                    );
                  }(),
              ],
            );
          },
        ),
      );
    },
  );
}

/// Where you are in a [Deck]: cartridges in a brass rail, the current one pulled
/// up and live. Tapping one goes there. A long deck feeds through the rail, nine
/// at a time.
class Belt extends StatelessWidget {
  static const height = 122.0, most = 9;
  final int count, index;
  final ValueChanged<int> onIndex;
  final double step;
  const Belt({super.key, required this.count, required this.index, required this.onIndex, this.step = 92});

  @override
  Widget build(BuildContext context) {
    final n = math.min(count, most), first = (index - most ~/ 2).clamp(0, count - n);
    return SizedBox(
      width: n * step + 60,
      height: height,
      child: RepaintBoundary(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = first; i < first + n; i++)
              Positioned(
                left: 30 + (i - first) * step,
                width: step,
                top: 0,
                height: height,
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: '${i + 1}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (i == index) return;
                      UiSounds.play(UiCue.tick);
                      onIndex(i);
                    },
                    child: Springy(
                      target: i == index ? 1 : 0,
                      builder: (context, t, _) => Align(
                        alignment: Alignment.topCenter,
                        child: Transform.translate(
                          offset: Offset(0, 30 - 28 * t),
                          child: CoreSpace(
                            pixelRatio: CoreSpace.ratioOf(context),
                            light: Color.lerp(const Color(0xFF8C7A6C), const Color(0xFFFFFFFF), t.clamp(0, 1))!,
                            child: ShellPicture(live: i == index, height: 92),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 74,
              height: 40,
              child: IgnorePointer(
                child: Baked(
                  bakeKey: ('belt', n),
                  bleed: const EdgeInsets.fromLTRB(22, 8, 22, 34),
                  paint: (c, s) {
                    final shape = PlateShape(Offset.zero & s, corner: 14);
                    paintShadow(c, shape.at(), lift: 9);
                    paintMetal(c, shape, seed: 61, depth: 6, bevel: 4, groove: false);
                    for (var i = 0; i <= n; i++) {
                      paintScrew(c, Offset(30 + i * (s.width - 60) / n, s.height / 2), 6.5, turn: i * 1.7);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
