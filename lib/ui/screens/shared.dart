import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../theme.dart';
import '../worked.dart';

/// A soft pool of darkness (or of light) that fades out towards the edges of
/// its box. Baked tiny and stretched: one quad per frame, no gradient shader.
class Pool extends StatelessWidget {
  final Color color;

  /// Part of the radius that keeps the full colour.
  final double core;
  final Widget? child;
  const Pool({super.key, this.color = const Color(0xCC060301), this.core = .25, this.child});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Positioned.fill(
        child: CoreSpace(
          pixelRatio: .12,
          light: CoreSpace.lightOf(context),
          child: Baked(
            bakeKey: ('pool', color, core),
            paint: (c, s) {
              final m = Matrix4.translationValues(s.width / 2, s.height / 2, 0)..scaleByDouble(1, s.height / s.width, 1, 1);
              c.drawRect(
                Offset.zero & s,
                Paint()..shader = ui.Gradient.radial(Offset.zero, s.width / 2, [color, color.withValues(alpha: color.a * .55), color.withValues(alpha: 0)], [core, core + (1 - core) * .42, 1], TileMode.clamp, m.storage),
              );
            },
          ),
        ),
      ),
      ?child,
    ],
  );
}

/// Straight fade between nothing and the dark, for the ends of a list.
class Dusk extends StatelessWidget {
  final bool up;
  final Color color;
  const Dusk({super.key, this.up = false, this.color = const Color(0xF2070302)});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CoreSpace(
      pixelRatio: .12,
      child: Baked(
        bakeKey: ('dusk', up, color),
        paint: (c, s) => c.drawRect(
          Offset.zero & s,
          Paint()..shader = ui.Gradient.linear(Offset(0, up ? s.height : 0), Offset(0, up ? 0 : s.height), [color, color.withValues(alpha: color.a * .7), color.withValues(alpha: 0)], const [0, .45, 1]),
        ),
      ),
    ),
  );
}

/// Back stud and title at the top of every inner screen. The words are painted
/// over the room, between two spindles.
class ScreenHead extends StatelessWidget {
  static const height = 148.0;
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;
  const ScreenHead({super.key, required this.title, required this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      children: [
        Positioned(
          left: 180,
          right: 180,
          top: 0,
          bottom: 0,
          child: Center(
            // Only the ledger changes its title, when the drawer comes out.
            child: AnimatedSwitcher(duration: Pace.exit * 1.5, transitionBuilder: fades, child: NightTitle(title, key: ValueKey(title))),
          ),
        ),
        Positioned(
          left: 44,
          top: 10,
          child: Entrance(
            arrival: Arrival.drop,
            child: StudButton(glyph: Glyph.back, label: Rotulo.voltar, onTap: onBack),
          ),
        ),
        if (trailing != null) Positioned(right: 44, top: 10, child: trailing!),
      ],
    ),
  );
}

/// A title painted over the dark room, with a spindle under it.
class NightTitle extends StatelessWidget {
  final String text;
  final double size, maxWidth;
  const NightTitle(this.text, {super.key, this.size = 82, this.maxWidth = 640});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: text,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WorkedText(text, style: Face.title(size), craft: Craft.night, maxWidth: maxWidth, capBox: true),
        SizedBox(height: size * .36),
        Rule(width: math.min(maxWidth, 330), craft: Craft.night, color: Tone.brassLight, weight: 5),
      ],
    ),
  );
}
