import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Tells the widgets below how many physical pixels a core pixel covers (so
/// surfaces are baked sharp, never oversampled) and which light falls on them.
///
/// Screens build their own through [CoreFit]. For the HUD, wrap your 1000-wide
/// stage once: `CoreSpace(pixelRatio: physicalWidth / 1000, child: ...)`.
/// Without it the ratio is guessed from the view, which is right for any
/// portrait phone.
class CoreSpace extends InheritedWidget {
  final double pixelRatio;

  /// Multiplied onto every surface and label: white = full light. Lower it as
  /// the candles go out so the brass darkens with the table.
  final Color light;

  const CoreSpace({super.key, required this.pixelRatio, this.light = const Color(0xFFFFFFFF), required super.child});

  static double ratioOf(BuildContext context) {
    final it = context.dependOnInheritedWidgetOfExactType<CoreSpace>();
    if (it != null) return it.pixelRatio;
    final size = View.of(context).physicalSize;
    if (size.isEmpty) return 1;
    return math.min(size.width / 1000, size.height / 1700);
  }

  static Color lightOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CoreSpace>()?.light ?? const Color(0xFFFFFFFF);

  @override
  bool updateShouldNotify(CoreSpace old) => old.pixelRatio != pixelRatio || old.light != light;
}

/// [color] as seen under [light].
Color lit(Color color, Color light) => light == const Color(0xFFFFFFFF)
    ? color
    : Color.from(alpha: color.a, red: color.r * light.r, green: color.g * light.g, blue: color.b * light.b);

/// Lays a screen out in the 1000-wide core space and scales it to the device.
/// Wider-than-phone windows get a centred column instead of giant controls.
class CoreFit extends StatelessWidget {
  final Widget Function(BuildContext context, CoreMetrics core) builder;
  const CoreFit({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Keyboards may shrink the box; scale only ever follows the full view.
        final full = Size(box.maxWidth, math.max(box.maxHeight, mq.size.height));
        final k = math.min(full.width / 1000, full.height / 1700);
        final size = Size(box.maxWidth / k, box.maxHeight / k);
        final core = CoreMetrics(size, mq.padding / k, mq.viewInsets / k);
        return CoreSpace(
          pixelRatio: mq.devicePixelRatio * k,
          light: CoreSpace.lightOf(context),
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox.fromSize(
              size: size,
              child: MediaQuery(
                data: mq.copyWith(
                  size: size,
                  padding: core.safe,
                  viewPadding: mq.viewPadding / k,
                  viewInsets: core.keyboard,
                  devicePixelRatio: mq.devicePixelRatio * k,
                  textScaler: _Clamped(mq.textScaler),
                ),
                child: Builder(builder: (context) => builder(context, core)),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A whole screen turned to the person on the other side of the phone.
class Flipped extends StatelessWidget {
  final bool on;
  final Widget child;
  const Flipped({super.key, this.on = true, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    EdgeInsets turn(EdgeInsets e) => on ? EdgeInsets.fromLTRB(e.right, e.bottom, e.left, e.top) : e;
    return MediaQuery(
      data: mq.copyWith(padding: turn(mq.padding), viewPadding: turn(mq.viewPadding)),
      child: RotatedBox(quarterTurns: on ? 2 : 0, child: child),
    );
  }
}

class CoreMetrics {
  final Size size;
  final EdgeInsets safe, keyboard;
  const CoreMetrics(this.size, this.safe, this.keyboard);

  double get width => size.width;
  double get height => size.height;

  /// Left edge of the centred 1000-wide column.
  double get left => (size.width - 1000) / 2;

  /// 0 on a 16:9 phone, 1 on a 20:9 one.
  double get tall => ((size.height - 1778) / (2222 - 1778)).clamp(0.0, 1.0);
}

/// Core text is already large: honour the system scale only up to 1.3.
class _Clamped extends TextScaler {
  final TextScaler inner;
  const _Clamped(this.inner);

  @override
  double scale(double fontSize) => fontSize * (inner.scale(16) / 16).clamp(.9, 1.3);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => scale(1);

  @override
  bool operator ==(Object other) => other is _Clamped && other.inner == inner;

  @override
  int get hashCode => inner.hashCode;
}
