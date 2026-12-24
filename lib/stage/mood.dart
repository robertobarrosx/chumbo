import 'dart:ui' show Color;

import '../game/rules.dart';

/// Linear light colour.
typedef Rgb = (double, double, double);

/// The light of a mode: the same table on another night.
enum Mood {
  /// Amber bulb, teal night.
  classic((1.0, .76, .50), (.20, .46, .60), Color(0xFFFFFFFF)),

  /// Everything about to catch fire.
  quick((1.08, .68, .36), (.62, .26, .30), Color(0xFFFFF0DE)),

  /// Interrogation: a cold bulb and nowhere to hide.
  bluff((.86, .92, .92), (.10, .38, .84), Color(0xFFEDF6FF)),

  /// The light of a place that failed inspection.
  chaos((.94, .92, .42), (.12, .54, .26), Color(0xFFFAFFE2)),

  /// Gold on violet, like a stage.
  wager((1.04, .76, .42), (.50, .24, .84), Color(0xFFFFF6F0));

  const Mood(this.lamp, this.fill, this.hud);
  final Rgb lamp, fill;

  /// What that does to the brass and the paper of the interface.
  final Color hud;

  static Mood of(GameMode mode) => values.byName(mode.name);
}
