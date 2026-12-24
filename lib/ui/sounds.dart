/// What the hand just did. The interface never plays anything by itself:
/// plug [UiSounds.onCue] once and every widget reports here.
enum UiCue {
  /// Finger lands on brass or lead.
  press,

  /// A button fires.
  release,

  /// Quiet click: slider notch, page mark.
  tick,

  /// Bolt slides shut / open.
  boltOn,
  boltOff,

  /// A type sort is set (segmented choice).
  sort,

  /// A card starts to slide, and lands.
  cardSlide,
  cardLand,

  /// Rubber stamp or wax seal hits the paper.
  stamp,

  /// One letter burnt into the strip.
  burn,

  /// The peephole shutter.
  shutterOpen,
  shutterClose,

  /// The pause sign drops on its chains.
  chain,

  /// Something that cannot be used.
  blocked,
}

/// Global hook for sound and haptics. [strength] goes from 0 to 1.
abstract final class UiSounds {
  static void Function(UiCue cue, double strength)? onCue;

  static void play(UiCue cue, [double strength = 1]) => onCue?.call(cue, strength);

  /// For the few things with a recording of their own, by the name of its file:
  /// 'drawer_open'. Until this is plugged, the nearest cue stands in.
  static void Function(String name, double strength)? onSound;

  static void sound(String name, {required UiCue or, double strength = 1}) {
    final play = onSound;
    play == null ? onCue?.call(or, strength) : play(name, strength);
  }
}
