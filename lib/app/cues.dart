import '../audio/audio.dart';
import '../audio/haptics.dart';
import '../ui/sounds.dart';

/// Gives a sound and a touch to everything the interface does.
void wireCues(GameAudio audio, Haptics hap) {
  UiSounds.onCue = (cue, k) {
    switch (cue) {
      case UiCue.press:
        audio.play('ui_press', vol: k);
        hap.tick();
      case UiCue.release:
        audio.play('ui_tap', vol: k);
        hap.tap();
      case UiCue.tick:
        audio.play('ui_tick', vol: k);
        hap.tick();
      case UiCue.boltOn:
        audio.play('ui_bolt', vol: k);
        hap.clunk();
      case UiCue.boltOff:
        audio.play('ui_bolt', vol: k, rate: .86);
        hap.tap();
      case UiCue.sort:
        audio.play('ui_tick', vol: k, rate: .8);
        hap.tick();
      case UiCue.cardSlide:
        audio.play('ui_card', vol: .85 * k);
      case UiCue.cardLand:
        // Without the slide that comes before the slap.
        audio.play('ui_card', vol: .8 * k, rate: .72, skip: .095);
        hap.tap();
      case UiCue.stamp:
        audio.play('stamp', vol: k);
        hap.clunk();
      case UiCue.burn:
        audio.play('ui_burn', vol: k, jitter: .25);
      case UiCue.shutterOpen:
        audio.play('ui_shutter', vol: k);
      case UiCue.shutterClose:
        audio.play('ui_shutter', vol: .85 * k, rate: .9);
      case UiCue.chain:
        audio.play('ui_chain', vol: .8 * k);
        hap.clunk();
      case UiCue.blocked:
        audio.play('ui_blocked', vol: k);
        hap.tick();
    }
  };
  UiSounds.onSound = (name, k) {
    // The pencil is heard over strokes that are drawn one by one.
    name == 'pencil_ten' ? audio.play(name, vol: k, jitter: 0) : audio.play(name, vol: k);
    // A pencil is not to be felt, and the keys that move it have a tick of their own.
    if (name != 'pencil') name.startsWith('drawer') || name == 'stamp_house' ? hap.clunk() : hap.tick();
  };
}
