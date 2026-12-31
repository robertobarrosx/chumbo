import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../hud/front_panel.dart' show ColdFire;
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// What only stands on the table of people who have won at the bottom of the cellar: a
/// stub of a candle of the house, that never burns down. Touched, it flares, and a slip
/// of paper says who left it there.
class ColdStub extends StatefulWidget {
  /// Its box, and how far down in it the wax meets the table.
  static const size = Size(156, 260), foot = 245.0;

  /// The candle as the table lights it, with its fire at `flare` from 0 to 1. Without
  /// it there is only the light.
  final Widget Function(double flare)? candle;

  /// What a finger on its box means the page with, not the candle: on a low screen the flame
  /// stands before the foot of the page, right where the corner is that turns it back.
  final Rect page;
  const ColdStub({super.key, this.candle, this.page = Rect.zero});

  @override
  State<ColdStub> createState() => _ColdStubState();
}

class _ColdStubState extends State<ColdStub> with SingleTickerProviderStateMixin {
  late final _flare = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600), value: 1);
  Timer? _reading;
  bool _says = false;

  void _touch() {
    UiSounds.sound('blue_lit', or: UiCue.press, strength: .8);
    _flare.forward(from: 0);
    _reading?.cancel();
    _reading = Timer(const Duration(milliseconds: 3400), () => setState(() => _says = false));
    setState(() => _says = true);
  }

  @override
  void dispose() {
    _reading?.cancel();
    _flare.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: ColdStub.size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: Rotulo.chamaDoFundo,
            child: GestureDetector(
              onTap: _touch,
              child: CustomPaint(
                painter: _Reach(widget.page),
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _flare,
                    builder: (context, _) {
                      // Up in a breath, and slowly back.
                      final up = math.sin(math.pi * math.pow(_flare.value, .4));
                      return widget.candle?.call(up) ?? CustomPaint(painter: _LightPainter(up, CoreSpace.ratioOf(context)));
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 122,
          top: -46,
          child: IgnorePointer(child: ExcludeSemantics(child: HudSlot(child: _says ? const _Slip() : null))),
        ),
      ],
    ),
  );
}

/// Paints nothing: it is where a touch is for the candle.
class _Reach extends CustomPainter {
  final Rect page;
  const _Reach(this.page);

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool hitTest(Offset position) => !page.contains(position);

  @override
  bool shouldRepaint(_Reach old) => false;
}

class _LightPainter extends CustomPainter {
  final double flare, ratio;
  _LightPainter(this.flare, this.ratio);

  @override
  void paint(Canvas canvas, Size size) => ColdFire.burn(canvas, Offset(size.width * .56, size.height * .5), 22, ratio, flare: flare);

  @override
  bool shouldRepaint(_LightPainter old) => old.flare != flare || old.ratio != ratio;
}

/// The note of the house, torn off the edge of something.
class _Slip extends StatelessWidget {
  const _Slip();

  @override
  Widget build(BuildContext context) {
    final say = Label(Rotulo.chamaDoFundo, Face.hand(46), maxWidth: 640);
    return Baked(
      bakeKey: 'slip of the house',
      bleed: const EdgeInsets.fromLTRB(40, 24, 40, 60),
      paint: (c, s) {
        c.translate(s.width / 2, s.height / 2);
        c.rotate(-.022);
        paintPaper(c, Rect.fromCenter(center: Offset.zero, width: s.width, height: s.height), seed: 63, age: .5, thickness: 2, torn: const {AxisDirection.left, AxisDirection.down});
        say.paint(c, say.centredOn(const Offset(0, 2)), Craft.pencil, color: const Color(0xFF14316B));
      },
      child: SizedBox(width: say.width + 96, height: 122),
    );
  }
}
