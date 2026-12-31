import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Runs [value] after [target] on a spring: the base of every press and tilt.
class Springy extends StatefulWidget {
  final double target;
  final SpringDescription? spring;
  final Widget Function(BuildContext context, double value, Widget? child) builder;
  final Widget? child;
  const Springy({super.key, required this.target, this.spring, required this.builder, this.child});

  @override
  State<Springy> createState() => _SpringyState();
}

class _SpringyState extends State<Springy> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this, value: widget.target);

  @override
  void didUpdateWidget(Springy old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      _c.animateWith(SpringSimulation(widget.spring ?? Pace.key, _c.value, widget.target, _c.velocity, snapToEnd: true, tolerance: const Tolerance(distance: .002, velocity: .01)));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _c, child: widget.child, builder: (context, child) => widget.builder(context, _c.value, child));
}

/// An [Opacity] that never quite reaches zero. A surface is baked the first time
/// it is painted, and at zero nothing is: a piece that fades in would stop to
/// bake when it is already on its way. Like this it is ready before it sets off.
class Faint extends StatelessWidget {
  final double opacity;
  final Widget child;
  const Faint({super.key, required this.opacity, required this.child});

  @override
  Widget build(BuildContext context) => Opacity(opacity: math.max(opacity, 1 / 255), child: child);
}

/// For an [AnimatedSwitcher]: one thing over another. Its own fade is known by the key of what
/// it shows, and whatever comes back before it has gone would be there twice.
Widget fades(Widget child, Animation<double> there) => FadeTransition(opacity: there, child: child);

/// How a piece arrives. None of them needs a fade layer over a big area.
enum Arrival {
  /// Slides in from below with a little lean, like a card pushed over wood.
  slide,

  /// Falls towards the table and lands (small pieces only: it fades).
  drop,

  /// Comes from the left / right edge of the screen.
  fromLeft,
  fromRight,

  /// Swings up around its bottom edge, like a sign being raised.
  hinge,
}

/// Plays one arrival, [order] steps after the screen appears.
class Entrance extends StatefulWidget {
  final int order;
  final Arrival arrival;
  final double distance;
  final double lean;

  /// Called once, on the frame where the piece touches its place: a drop meets
  /// the table there and only squashes afterwards; the others arrive there for
  /// the first time and only settle afterwards.
  final VoidCallback? onLand;

  /// Opaque from the first frame, to be read (or to cover something) at once.
  final bool solid;
  final Widget child;
  const Entrance({super.key, this.order = 0, this.arrival = Arrival.slide, this.distance = 90, this.lean = 0, this.onLand, this.solid = false, required this.child});

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  /// A falling piece meets the table after 1/1.9 of the way.
  static const _fall = 1.9;
  late final AnimationController _c;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final wait = Pace.stagger * widget.order, all = wait + Pace.enter;
    _c = AnimationController(vsync: this, duration: all);
    _t = CurvedAnimation(parent: _c, curve: Interval(wait.inMicroseconds / all.inMicroseconds, 1));
    _c
      ..addListener(_touch)
      ..forward();
  }

  void _touch() {
    final t = _t.value;
    if (widget.arrival == Arrival.drop ? t * _fall < 1 : Pace.settle.transform(t) < 1) return;
    _c.removeListener(_touch);
    widget.onLand?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) {
      // The same widgets from the first frame to the last: a tree that changed
      // shape on arrival would start whatever is inside all over again.
      final t = _t.value, k = 1 - Pace.settle.transform(t), m = Matrix4.identity();
      switch (widget.arrival) {
        case Arrival.slide:
          m
            ..translateByDouble(0, widget.distance * k, 0, 1)
            ..rotateZ(widget.lean * k);
        case Arrival.drop:
          final s = 1 + .34 * (1 - Curves.easeInCubic.transform(math.min(1, t * _fall))) - .03 * math.sin(math.pi * ((t - .52) / .48).clamp(0, 1));
          m
            ..rotateZ(widget.lean * k)
            ..scaleByDouble(s, s, 1, 1);
        case Arrival.fromLeft || Arrival.fromRight:
          m
            ..translateByDouble((widget.arrival == Arrival.fromLeft ? -1 : 1) * 1050 * k, 0, 0, 1)
            ..rotateZ(widget.lean * k);
        case Arrival.hinge:
          return Hinge(open: 1 - k, child: child!);
      }
      final moved = Transform(transform: m, alignment: Alignment.center, child: child);
      return !widget.solid && (widget.arrival == Arrival.drop || widget.arrival == Arrival.slide) ? Faint(opacity: math.min(1, t * 5), child: moved) : moved;
    },
  );
}

/// Tilts [child] up from lying on the table (0) to facing the owner (1).
class Hinge extends StatelessWidget {
  final double open;
  final Alignment pivot;
  final Widget child;
  const Hinge({super.key, required this.open, this.pivot = Alignment.bottomCenter, required this.child});

  @override
  Widget build(BuildContext context) {
    // Upright it is the identity, which paints for free. The widgets stay the
    // same, so that nothing inside starts all over again.
    final m = Matrix4.identity();
    if ((open - 1).abs() >= .001) {
      m
        ..setEntry(3, 2, .0009)
        ..rotateX(-(1 - open) * 1.45);
    }
    return Transform(transform: m, alignment: pivot, child: child);
  }
}

/// Shows one thing at a time. When [child] becomes another one (by type and
/// key) or null, the old one leaves first and only then the new one comes in;
/// if yet another arrives meanwhile, it takes the turn of the one that waits.
class Relay extends StatefulWidget {
  final Widget? child;
  final Duration enter, exit;

  /// Whether the very first one makes an entrance too.
  final bool first;

  /// A new one takes the place of the old one on the spot.
  final bool cut;

  /// Dresses what is on show, which on its way out is still the old child
  /// exactly as it last was. [t] runs 0..1 on the way in, 1..0 on the way out.
  final Widget Function(BuildContext context, Widget shown, bool leaving, Animation<double> t) builder;
  const Relay({super.key, required this.child, required this.enter, required this.exit, this.first = true, this.cut = false, required this.builder});

  @override
  State<Relay> createState() => _RelayState();
}

class _RelayState extends State<Relay> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.enter, reverseDuration: widget.exit);
  Widget? _shown;

  bool _same(Widget? a, Widget? b) => a != null && b != null && Widget.canUpdate(a, b);

  @override
  void initState() {
    super.initState();
    _shown = widget.child;
    if (_shown == null) return;
    widget.first && !widget.cut ? _c.forward() : _c.value = 1;
  }

  @override
  void didUpdateWidget(Relay old) {
    super.didUpdateWidget(old);
    if (_same(_shown, widget.child)) {
      _shown = widget.child;
      if (_c.status == AnimationStatus.reverse) _c.forward();
    } else if (_shown == null || widget.cut && widget.child != null) {
      _swap();
    } else if (_c.status != AnimationStatus.reverse) {
      _c.reverse().whenComplete(() {
        if (mounted && !_same(_shown, widget.child)) setState(_swap);
      });
    }
  }

  void _swap() {
    _shown = widget.child;
    if (_shown != null) widget.cut ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (_shown) {
    null => const SizedBox.shrink(),
    final shown => widget.builder(context, shown, !_same(shown, widget.child), _c),
  };
}

/// Holds one HUD piece at a time in the action zone. Give the child a key: when
/// the key changes (or the child becomes null) the old piece drops flat and
/// the new one swings up. The integrator only swaps children.
class HudSlot extends StatelessWidget {
  final Widget? child;

  /// Moves the piece about, outside of its swing. It gets the child on show,
  /// which on the way out is still the old one, exactly as it last was.
  final Widget Function(Widget shown, Widget swinging)? place;

  /// For a piece that is pushed in over the edge of the phone and pulled back,
  /// instead of swinging up: how far below its place it starts.
  final double? edge;

  /// For pieces that arrive by themselves, or that cannot wait: they are there
  /// from the first frame, in place of whatever was, and only leave like others.
  final bool instant;
  const HudSlot({super.key, this.child, this.place, this.edge, this.instant = false});

  /// Whether the piece around [context] has been dismissed and is dropping.
  static bool leaving(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Leaving>()?.yes ?? false;

  @override
  Widget build(BuildContext context) => Relay(
    enter: Pace.enter,
    exit: edge == null ? Pace.quick : Pace.quick * 1.7,
    cut: instant,
    child: child,
    builder: (context, shown, going, t) {
      final swinging = AnimatedBuilder(
        animation: t,
        child: _Leaving(going, child: IgnorePointer(ignoring: going, child: shown)),
        builder: (context, child) {
          final k = t.status == AnimationStatus.reverse ? Pace.leave.flipped.transform(t.value) : Pace.settle.transform(t.value);
          return edge == null ? Hinge(open: k, child: child!) : Transform.translate(offset: Offset(0, edge! * (1 - k)), child: child);
        },
      );
      return place?.call(shown, swinging) ?? swinging;
    },
  );
}

class _Leaving extends InheritedWidget {
  final bool yes;
  const _Leaving(this.yes, {required super.child});

  @override
  bool updateShouldNotify(_Leaving old) => old.yes != yes;
}

/// A clock that only wakes its listeners while a light sweep is crossing, so
/// idle plates cost nothing. The value runs 0..1 during the sweep, -1 otherwise.
class SweepClock extends StatefulWidget {
  final bool enabled;
  final Duration every;
  final double phase;
  final Widget Function(BuildContext context, ValueNotifier<double> sweep) builder;
  const SweepClock({super.key, this.enabled = true, this.every = const Duration(milliseconds: 5200), this.phase = .35, required this.builder});

  @override
  State<SweepClock> createState() => _SweepClockState();
}

class _SweepClockState extends State<SweepClock> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.every, value: widget.phase);
  final _v = ValueNotifier<double>(-1);

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      final run = Pace.sweep.inMicroseconds / widget.every.inMicroseconds, t = (_c.value - (1 - run)) / run;
      _v.value = t <= 0 ? -1 : t;
    });
    if (widget.enabled) _c.repeat();
  }

  @override
  void didUpdateWidget(SweepClock old) {
    super.didUpdateWidget(old);
    if (widget.enabled == old.enabled) return;
    if (widget.enabled) {
      _c.repeat();
    } else {
      _c.stop();
      _v.value = -1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _v);
}

/// Slow breathing 0..1..0 for idle marks and lamps.
class Breath extends StatefulWidget {
  final bool enabled;
  final Duration period;
  final Widget Function(BuildContext context, double value, Widget? child) builder;
  final Widget? child;
  const Breath({super.key, this.enabled = true, this.period = const Duration(milliseconds: 2600), required this.builder, this.child});

  @override
  State<Breath> createState() => _BreathState();
}

class _BreathState extends State<Breath> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _c.repeat();
  }

  @override
  void didUpdateWidget(Breath old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !_c.isAnimating) _c.repeat();
    if (!widget.enabled && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _c, child: widget.child, builder: (context, child) => widget.builder(context, .5 - .5 * math.cos(_c.value * 2 * math.pi), child));
}
