import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../sounds.dart';

/// What lies in the middle of the table and is read from both ends of it. Once the
/// person in front has had the time to read, it goes round to the other one, and
/// back; and a finger turns it whenever anybody wants. Nobody has to ask for it, and
/// whoever has turned it by hand is not contradicted.
class TurningMat extends StatefulWidget {
  final Widget child;
  const TurningMat({super.key, required this.child});

  /// To land and be read, at each end.
  static const reading = Duration(seconds: 9);

  @override
  State<TurningMat> createState() => _TurningMatState();
}

class _TurningMatState extends State<TurningMat> with SingleTickerProviderStateMixin {
  /// Thick card on wood: it takes a second, and hardly swings.
  static final _heavy = SpringDescription.withDampingRatio(mass: 1, stiffness: 40, ratio: .84);

  late final _angle = AnimationController.unbounded(vsync: this, value: 0);
  Timer? _alone;

  /// Half turns so far; an odd one faces the far end.
  int _half = 0;

  /// Where the finger was, seen from the middle.
  double _at = 0;

  @override
  void initState() {
    super.initState();
    _alone = Timer(TurningMat.reading, () {
      _turn(1, .3);
      _alone = Timer(TurningMat.reading, () => _turn(-1, .3));
    });
  }

  @override
  void dispose() {
    _alone?.cancel();
    _angle.dispose();
    super.dispose();
  }

  void _turn(int halves, double heard, [double speed = 0]) {
    _half += halves;
    if (heard > 0) UiSounds.play(UiCue.cardSlide, heard);
    _angle.animateWith(SpringSimulation(_heavy, _angle.value, _half * math.pi, speed, snapToEnd: true, tolerance: const Tolerance(distance: .001, velocity: .01)));
  }

  double _seen(Offset p) => (p - context.size!.center(Offset.zero)).direction;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapUp: (_) {
      _alone?.cancel();
      _turn(1, .5);
    },
    onPanStart: (d) {
      _alone?.cancel();
      _angle.stop();
      _at = _seen(d.localPosition);
      UiSounds.play(UiCue.cardSlide, .35);
    },
    onPanUpdate: (d) {
      final now = _seen(d.localPosition), step = now - _at;
      _angle.value += step - (step / (2 * math.pi)).round() * 2 * math.pi;
      _at = now;
    },
    onPanEnd: (d) {
      // How fast the hand was going round, whatever it did towards the middle.
      final arm = d.localPosition - context.size!.center(Offset.zero), v = d.velocity.pixelsPerSecond;
      final speed = ((arm.dx * v.dy - arm.dy * v.dx) / math.max(arm.distanceSquared, 1)).clamp(-14.0, 14.0);
      _turn(((_angle.value + speed * .3) / math.pi).round() - _half, 0, speed);
    },
    child: AnimatedBuilder(
      animation: _angle,
      child: RepaintBoundary(child: widget.child),
      builder: (context, child) => Transform.rotate(angle: _angle.value, child: child),
    ),
  );
}
