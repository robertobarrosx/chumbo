import 'dart:math';

import '../game/rules.dart' show watchLimit;

enum ClockState { coming, grip, steady, counting, luck, done }

/// The watch: both people hold a thumb on their mark and, from the signal on,
/// count seven seconds in their heads and let go.
///
/// Whoever lets go second would only have to wait a little longer than the
/// other one, so a thumb that leaves must change nothing at all: not a light,
/// not a sound, until [ClockState.done].
///
/// Pure logic. Times are [Duration]s on the clock of the pointer events.
class ClockDuel {
  /// Nobody counts: the table draws who loses.
  final bool byLuck;

  /// "Tap instead of hold": one tap takes the mark, the next one lets go.
  final bool tapHolds;
  final Random _rng;
  void Function(ClockState state)? onState;

  /// A tick, so loud from 0 to 1. The watch runs away or drags, more and more.
  void Function(double vol)? onTick;

  /// The table counts out loud, all wrong.
  void Function()? onCount;
  /// Seconds the table waits for people to come.
  final double waits;
  ClockDuel({required Random rng, this.byLuck = false, this.tapHolds = false, this.waits = patience}) : _rng = Random(rng.nextInt(1 << 31));

  static const coming = .85, patience = 8.0, hold = .5, luckSeconds = 2.0;

  /// Letting go this soon after the signal is an accident, the first time.
  static const slip = Duration(milliseconds: 1500), settle = Duration(milliseconds: 40);

  /// When the last tick may come, and the voice of the table, in seconds from
  /// the signal. Both ranges are this wide so that nobody can learn to count
  /// from them, and nothing disturbs the end: words stay on the glass for two
  /// seconds more.
  static const quiet = (2.4, 6.0), voice = (.7, 3.9);

  ClockState state = ClockState.coming;

  /// Seconds in the current state.
  double t = 0;

  /// Seconds waiting for both thumbs, false starts included.
  double waited = 0;

  /// When each person let go, in milliseconds from the signal, or null for who
  /// never did: what `Match.settleWatch` asks for. Final in [ClockState.done].
  /// When nobody had to count, whoever does not lose has 0.
  final let = <int?>[null, null];

  /// Both people counted, instead of one of them never showing up, or luck.
  bool contested = false;

  /// Who loses, when the table draws it. Known as [ClockState.luck] begins, so
  /// the gun can slow down on the right person.
  int? drawn;

  /// It started over: somebody's thumb slipped, or the system took a finger
  /// away. See `SticksDuel.cut`.
  bool slipped = false, cut = false;
  int restarts = 0;

  /// Fingers on the glass, by pointer, and the one of each person that counts.
  final _fingers = <int, int>{};
  final _thumb = <int?>[null, null];
  final _taken = [false, false];
  double _both = 0, _pause = 0;
  Duration _signal = Duration.zero;

  // What the watch does to the people around it.
  double _pace = 1, _drift = 1, _tickAt = 0, _quietAt = 0;
  final _counts = <double>[];

  int _count(int p) => _fingers.values.where((q) => q == p).length;
  bool _on(int p) => tapHolds ? _taken[p] : _count(p) == 1;

  /// The thumb of [p] is on the mark, as far as the table may know: from the
  /// signal on it says yes for both.
  bool held(int p) => state == ClockState.counting || _on(p);

  /// With two fingers down nobody could tell which one lets go.
  bool crowded(int p) => !tapHolds && state != ClockState.counting && _count(p) > 1;

  /// How far both thumbs are from being believed, 0..1.
  double get grip => state == ClockState.grip ? (_both / hold).clamp(0, 1) : 1;

  double _between(double a, double b) => a + (b - a) * _rng.nextDouble();

  void _go(ClockState s) {
    state = s;
    t = _both = 0;
    switch (s) {
      case ClockState.grip:
        _taken.fillRange(0, 2, false);
        let.fillRange(0, 2, null);
      case ClockState.steady:
        _pause = _between(.5, 1.1);
      case ClockState.counting:
        slipped = false;
        final fast = _rng.nextBool();
        _pace = fast ? _between(.5, .88) : _between(1.14, 1.9);
        _drift = fast ? _between(.75, 1.05) : _between(.95, 1.3);
        _tickAt = _between(.4, 1.2);
        _quietAt = _between(quiet.$1, quiet.$2);
        // Two at different moments, or one when they would come together.
        final a = _between(voice.$1, voice.$2), b = _between(voice.$1, voice.$2);
        _counts
          ..clear()
          ..addAll((a - b).abs() < 1.4 ? [a] : [min(a, b), max(a, b)]);
      case ClockState.luck:
        final loser = drawn = _rng.nextInt(2);
        let
          ..[loser] = null
          ..[1 - loser] = 0;
      case ClockState.coming || ClockState.done:
        break;
    }
    onState?.call(s);
  }

  void down(int p, int id, Duration when) {
    _fingers[id] = p;
    if (!tapHolds) return;
    state == ClockState.counting ? _letGo(p, when) : _taken[p] = true;
  }

  void up(int id, Duration when) {
    final p = _fingers.remove(id);
    if (p == null || tapHolds || id != _thumb[p]) return;
    _thumb[p] = null;
    _letGo(p, when);
  }

  void _letGo(int p, Duration when) {
    if (state != ClockState.counting || let[p] != null) return;
    final at = when - _signal;
    // It left before the signal, and the news came after it.
    if (at.isNegative) return _go(ClockState.grip);
    if (at < slip && !_forgiven) {
      _forgiven = slipped = true;
      return _again();
    }
    let[p] = at.inMilliseconds;
  }

  /// The one accident there is for both people together.
  bool _forgiven = false;

  /// From the beginning, with all the patience there was.
  void _again() {
    waited = 0;
    _go(ClockState.grip);
  }

  /// The system took a finger away: nobody is punished, and it starts over. The
  /// second time, the table decides.
  void cancel(int id) {
    final p = _fingers.remove(id);
    if (p == null || tapHolds) return;
    cut = true;
    if (id == _thumb[p]) _broken();
  }

  /// The app went away in the middle of it.
  void interrupted() {
    _fingers.clear();
    _taken.fillRange(0, 2, false);
    _broken();
  }

  void _broken() {
    if (state != ClockState.counting) return;
    ++restarts > 1 ? _go(ClockState.luck) : _again();
  }

  /// [now] is the time of the frame about to be shown.
  void tick(double dt, Duration now) {
    t += dt;
    switch (state) {
      case ClockState.coming:
        if (t >= coming) _go(byLuck ? ClockState.luck : ClockState.grip);
      case ClockState.grip:
        waited += dt;
        _both = _on(0) && _on(1) ? _both + dt : 0;
        if (_both >= hold) {
          _go(ClockState.steady);
        } else if (waited >= waits && _both == 0) {
          // Whoever did not come loses. If nobody came, nobody does.
          for (final p in const [0, 1]) {
            let[p] = _on(p) ? 0 : null;
          }
          _go(ClockState.done);
        }
      case ClockState.steady:
        if (!_on(0) || !_on(1)) {
          _go(ClockState.grip);
        } else if (t >= _pause) {
          cut = false;
          _signal = now;
          for (final e in _fingers.entries) {
            _thumb[e.value] = e.key;
          }
          _go(ClockState.counting);
        }
      case ClockState.counting:
        final at = (now - _signal).inMicroseconds / 1e6;
        if (at >= _tickAt && _tickAt < _quietAt) {
          _tickAt = at + _pace * pow(_drift, at / 6) * _between(.88, 1.12);
          onTick?.call(_between(.5, 1));
        }
        if (_counts.isNotEmpty && at >= _counts.first) {
          _counts.removeAt(0);
          onCount?.call();
        }
        if (let.contains(null) && now - _signal < const Duration(milliseconds: watchLimit) + settle) return;
        contested = true;
        _go(ClockState.done);
      case ClockState.luck:
        if (t >= luckSeconds) _go(ClockState.done);
      case ClockState.done:
        break;
    }
  }
}
