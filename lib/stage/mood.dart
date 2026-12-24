import 'dart:ui' show Color;

import '../game/rules.dart';

/// Linear light colour.
typedef Rgb = (double, double, double);

/// The night of a mode: its light, and the leather and the cloth the table was
/// covered with. The leather goes with the poster people chose it from.
enum Mood {
  /// Amber bulb, teal night: red leather on green cloth.
  classic((1.0, .76, .50), (.20, .46, .60), Color(0xFFFFFFFF), hide: Color(0xFF511917), felt: Color(0xFF1A322E)),

  /// Everything about to catch fire: soot and rust.
  quick((1.10, .66, .34), (.62, .26, .24), Color(0xFFFFF0DE), hide: Color(0xFF1D1817), felt: Color(0xFF3B170B)),

  /// Interrogation: a cold bulb, blue leather and nowhere to hide.
  bluff((.84, .92, .96), (.10, .36, .80), Color(0xFFEDF6FF), hide: Color(0xFF122836), felt: Color(0xFF1C1F24)),

  /// The light of a place that failed inspection, over purple and moss.
  chaos((.94, .92, .46), (.12, .50, .26), Color(0xFFFAFFE2), hide: Color(0xFF381A35), felt: Color(0xFF282A11)),

  /// Gold on green and wine: people put money on this one.
  wager((1.04, .80, .48), (.46, .22, .66), Color(0xFFFFF6F0), hide: Color(0xFF15301D), felt: Color(0xFF300F18)),

  /// Closing time, and the house sits down to play: black leather, slate cloth
  /// and a lamp as cold as its flames.
  house((.80, .92, 1.12), (.16, .36, .96), Color(0xFFE9F1FF), hide: Color(0xFF19171D), felt: Color(0xFF1E2635));

  const Mood(this.lamp, this.fill, this.hud, {required this.hide, required this.felt});
  final Rgb lamp, fill;

  /// What that does to the brass and the paper of the interface.
  final Color hud;

  /// Unlit colours of the wheel and of the trays.
  final Color hide, felt;

  static Mood of(GameMode mode) => values.byName(mode.name);
}

/// [c] as light adds up, by the curve the shaders use.
Rgb linear(Color c) {
  double f(double v) => v * (v * (v * .305306 + .682171) + .012523);
  return (f(c.r), f(c.g), f(c.b));
}
