import 'dart:math';
import 'dart:ui' show Offset;

/// The cord of the blind, on the morning after (`docs/FOLHINHA.md`, section 2). The sun does
/// not come in by itself: each of them has an end of it, and the slats turn as far as
/// whoever has pulled less. What was pulled stays pulled. After a while it goes without
/// them: nobody is kept from the sun for not knowing what to do.
///
/// Pure logic. It knows nothing of lights and sounds.
class SunCord {
  /// "Tap instead of hold": one touch is all of it.
  final bool tapHolds;

  /// It may still have so many seconds to fall. A hand can catch it in the air, and all that
  /// it does counts from when the cord lies there.
  SunCord({this.tapHolds = false, double falling = 0}) : t = -falling;

  /// Seconds the ends take to come down; how long it waits for the first hand, and how long
  /// for whoever is missing after that.
  static const falls = .55, alone = 4.0, late = 5.0;

  /// How far a thumb takes it, on the table, and how many times in a second the slats could
  /// turn all the way: a jerk opens it as fast as a blind goes, and no faster.
  static const travel = 300.0, fastest = 1.2;

  /// Nearly all of it is all of it.
  static const enough = .93;

  /// How many slats there are to be heard.
  static const slats = 13;

  /// Slat [n] of them has gone over, counted from 1.
  void Function(int n)? onSlat;

  /// Somebody has it in their hand now, or has let go of it.
  void Function(int p, bool on)? onTaut;

  /// It is open.
  void Function()? onOpen;

  /// How far each of them has pulled, 0..1, and how far it has opened.
  final pulled = [0.0, 0.0];
  double open = 0;

  /// Seconds since it lies before them, and since anybody pulled; and how much of it runs
  /// through in a second right now, both ends together.
  double t, still = 0, speed = 0;
  bool get lies => t >= 0;
  double _was = 0;

  /// It goes by itself: they were not there, or one of them was not.
  bool byItself = false;
  bool get done => open >= 1;

  final _hands = <int, ({int p, double from, double had})>{};
  bool held(int p) => _hands.values.any((h) => h.p == p);
  bool all(int p) => pulled[p] >= 1;

  /// Who the light is waiting for: they have pulled less, and the other one has nothing left to do.
  int? get missing => byItself || all(0) == all(1) ? null : (all(0) ? 1 : 0);

  void down(int p, int id, Offset at) {
    if (done) return;
    final had = held(p);
    _hands[id] = (p: p, from: at.dy, had: pulled[p]);
    if (!had && lies) onTaut?.call(p, true);
    if (tapHolds || id < 0) _pull(p, 1);
  }

  void move(int id, Offset at) {
    if (_hands[id] case final h?) _pull(h.p, h.had + (at.dy - h.from) / travel);
  }

  void up(int id) {
    final h = _hands.remove(id);
    if (h != null && lies && !held(h.p)) onTaut?.call(h.p, false);
  }

  void _pull(int p, double to) {
    final now = to >= enough ? 1.0 : to;
    if (now <= pulled[p]) return;
    pulled[p] = now;
    still = 0;
  }

  /// The system took the fingers away, or the cloth came down over all of it. What they did is
  /// done, and whoever comes back is waited for as long as at first.
  void interrupted() {
    _hands.keys.toList().forEach(up);
    still = 0;
  }

  void tick(double dt) {
    if (done) return;
    final fell = !lies;
    t += dt;
    if (fell) {
      _was = pulled[0] + pulled[1];
      if (!lies) return;
      still = 0;
      for (final p in const [0, 1]) {
        if (held(p)) onTaut?.call(p, true);
      }
    }
    still += dt;
    if (still >= (pulled[0] + pulled[1] > 0 ? late : alone)) byItself = true;
    if (byItself) {
      for (final p in const [0, 1]) {
        pulled[p] = min(1, pulled[p] + dt * fastest);
      }
    }
    final all = pulled[0] + pulled[1], was = open;
    speed = (all - _was) / dt;
    _was = all;
    open = min(min(pulled[0], pulled[1]), open + dt * fastest);
    for (var n = (was * slats).floor() + 1; n <= (open * slats + 1e-9).floor(); n++) {
      onSlat?.call(n);
    }
    if (done) {
      interrupted();
      onOpen?.call();
    }
  }
}
