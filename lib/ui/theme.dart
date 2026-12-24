import 'package:flutter/widgets.dart';

/// Colour tokens. Every surface in the game is brass, lead, paper, wax or wood
/// seen by candlelight; there is no "app grey" and no pure white.
abstract final class Tone {
  // Night, from the darkest corner of the room to the lit wood.
  static const pitch = Color(0xFF0A0604);
  static const soot = Color(0xFF17100B);
  static const char = Color(0xFF241711);
  static const walnut = Color(0xFF4A2F1E);
  static const oak = Color(0xFF7A5233);

  // Brass.
  static const brassSpec = Color(0xFFFFF2C9);
  static const brassLight = Color(0xFFF0CF86);
  static const brass = Color(0xFFCD9A48);
  static const brassDeep = Color(0xFF8F5F26);
  static const brassDark = Color(0xFF4B2C0E);
  static const verdigris = Color(0xFF5C8272);

  // Lead.
  static const leadSpec = Color(0xFFE3E6E3);
  static const leadLight = Color(0xFFBCC3C1);
  static const lead = Color(0xFF8D9594);
  static const leadDeep = Color(0xFF565E61);
  static const leadDark = Color(0xFF1E2224);

  // Paper and inks.
  static const paperLight = Color(0xFFF1E3C0);
  static const paper = Color(0xFFDFC899);
  static const paperEdge = Color(0xFFB08D58);
  static const ink = Color(0xFF241209);
  static const inkSoft = Color(0xFF4A2D18);
  static const redInk = Color(0xFF8A1512);

  // Blood, wax, fire.
  static const wax = Color(0xFF9A1C19);
  static const waxDeep = Color(0xFF4F0B0C);
  static const ember = Color(0xFFFF7A26);
  static const flame = Color(0xFFFFC873);

  // Text straight over the dark room.
  static const ivory = Color(0xFFF3E6C9);
  static const ivorySoft = Color(0xFFD3BE94);
  static const alarm = Color(0xFFFF8A6B);
}

/// Type tokens, in core pixels (the 1000-wide space). Nothing under 30.
abstract final class Face {
  static const display = 'NewRocker';
  static const text = 'Bitter';
  static const pen = 'HomemadeApple';

  static TextStyle title(double size, {Color color = Tone.ink, double spacing = 0}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    height: 1,
    letterSpacing: spacing,
    color: color,
    decoration: TextDecoration.none,
  );

  /// Bitter ships as a variable font whose default is hairline, so the weight
  /// axis is always set by hand.
  static TextStyle body(double size, {int weight = 560, Color color = Tone.ink, double height = 1.24, bool italic = false, double spacing = 0}) => TextStyle(
    fontFamily: text,
    fontSize: size,
    height: height,
    letterSpacing: spacing,
    color: color,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation('wght', weight.toDouble())],
    decoration: TextDecoration.none,
  );

  /// Written with a pen. Its letters are small for their size and hang low.
  static TextStyle hand(double size, {Color color = const Color(0xFF1E1A2B)}) => TextStyle(
    fontFamily: pen,
    fontSize: size,
    height: 1.6,
    color: color,
    decoration: TextDecoration.none,
  );

  static TextStyle small({Color color = Tone.inkSoft, bool italic = false}) => body(31, weight: 600, color: color, italic: italic);
  static TextStyle copy({Color color = Tone.ink}) => body(35, color: color);
  static TextStyle lead({Color color = Tone.ink}) => body(41, weight: 620, color: color);

  /// A crisp lit lower lip: ink pressed into paper, for live (unbaked) text.
  static const pressed = [Shadow(color: Color(0x80FFF6DC), offset: Offset(0, 1.4))];

  /// Legibility halo for text straight over the table.
  static const night = [
    Shadow(color: Color(0xE6000000), offset: Offset(0, 2), blurRadius: 3),
    Shadow(color: Color(0xB3000000), blurRadius: 14),
  ];
}

/// Spacing tokens, in core pixels.
abstract final class Gap {
  static const xs = 8.0, s = 16.0, m = 26.0, l = 42.0, xl = 66.0;

  /// Page margin and the smallest thing a thumb may be asked to hit.
  static const page = 56.0, touch = 116.0;
}

/// Motion tokens. Things land with weight and leave quickly.
abstract final class Pace {
  static const press = Duration(milliseconds: 70);
  static const quick = Duration(milliseconds: 140);
  static const exit = Duration(milliseconds: 170);
  static const enter = Duration(milliseconds: 460);
  static const stagger = Duration(milliseconds: 62);
  static const sweep = Duration(milliseconds: 1100);
  static const burnLetter = Duration(milliseconds: 34);

  static const Curve settle = Cubic(.16, 1.12, .3, 1);
  static const Curve slam = Cubic(.55, 0, .9, .35);
  static const Curve leave = Cubic(.5, 0, .9, .6);
  static const Curve glide = Cubic(.2, .7, .15, 1);

  /// A heavy key returning: one small overshoot.
  static final key = SpringDescription(mass: 1, stiffness: 620, damping: 25);

  /// Card stock thrown on a table.
  static final card = SpringDescription(mass: 1, stiffness: 210, damping: 21);

  /// Something hanging from a chain.
  static final swing = SpringDescription(mass: 1, stiffness: 52, damping: 4.6);
}
