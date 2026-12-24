import 'dart:math';

enum DrawState { waiting, lighting, steady, signal, falseStart, tie, luck, done }

/// Who starts: both hold a thumb on their mark, and the first to let go after
/// the flash wins. Letting go cannot be cheated by a resting finger, and both
/// sides are timed by the same kind of event. The flash holds good until
/// somebody lets go, however long it takes: slow is not the same as early.
///
/// Pure logic. Times are [Duration]s on the clock of the pointer events.
class QuickDraw {
  final Random rng;

  /// Decide by chance once both are ready.
  final bool byLuck;

  /// The mid-round version: small marks, no candles, no lure.
  final bool short;
  final bool allowLure;
  final double lightSeconds;
  void Function(DrawState state)? onState;
  void Function()? onLure;

  /// Nobody has let go yet, and it is time to flash again.
  void Function()? onRemind;

  QuickDraw({required this.rng, this.byLuck = false, this.short = false, this.allowLure = false, this.lightSeconds = 1.2});

  static const grace = .5, tooFast = Duration(milliseconds: 100), settle = Duration(milliseconds: 40);
  static const tieWindow = Duration(milliseconds: 10);
  static const luckSeconds = 2.4, remindSeconds = 2.2;

  DrawState state = DrawState.waiting;
  final held = [false, false];

  /// Seconds in the current state.
  double t = 0;
  double _delay = 0, _remindAt = 0;
  double? _lureAt;
  Duration? _signalAt;
  final _up = <Duration?>[null, null];
  int ties = 0;

  /// Final only in [DrawState.falseStart] and [DrawState.done].
  int? winner;

  /// Reaction in ms, null for whoever did not let go.
  final reaction = <int?>[null, null];

  /// Who jumped the gun.
  int? burnt;
  double _bothBack = 0;

  void _go(DrawState s) {
    state = s;
    t = 0;
    // Drawn on entering, so the spinning gun can slow down on the right person.
    if (s == DrawState.luck) winner = rng.nextInt(2);
    if (s == DrawState.signal) _remindAt = remindSeconds;
    if (s == DrawState.steady) {
      _up[0] = _up[1] = null;
      _signalAt = null;
      _delay = short ? .8 + rng.nextDouble() * 1.7 : 1.5 + rng.nextDouble() * 2.7;
      _lureAt = allowLure && !short && _delay > 1.8 && rng.nextDouble() < .35 ? .6 + rng.nextDouble() * (_delay - 1.1) : null;
    }
    onState?.call(s);
  }

  void down(int p) => held[p] = true;

  void up(int p, Duration at) {
    if (!held[p]) return;
    held[p] = false;
    switch (state) {
      case DrawState.steady when t < grace:
        _go(DrawState.waiting);
      case DrawState.steady || DrawState.signal:
        _up[p] ??= at;
      default:
        break;
    }
  }

  /// The system took the finger away: never a punishment.
  void cancel(int p) {
    if (!held[p]) return;
    held[p] = false;
    if (state == DrawState.steady || state == DrawState.signal) _go(DrawState.waiting);
  }

  /// [now] is the time of the frame about to be shown.
  void tick(double dt, Duration now) {
    t += dt;
    switch (state) {
      case DrawState.waiting:
        if (held[0] && held[1]) _go(short ? DrawState.steady : DrawState.lighting);
      case DrawState.lighting:
        if (!held[0] || !held[1]) {
          _go(DrawState.waiting);
        } else if (t >= lightSeconds) {
          _go(byLuck ? DrawState.luck : DrawState.steady);
        }
      case DrawState.steady:
        if (_judge(now)) return;
        if (_lureAt case final l? when t >= l) {
          _lureAt = null;
          onLure?.call();
        }
        if (t >= _delay && _up[0] == null && _up[1] == null) {
          _signalAt = now;
          _go(DrawState.signal);
        }
      case DrawState.signal:
        if (_judge(now)) return;
        if (t < _remindAt) return;
        _remindAt += remindSeconds;
        onRemind?.call();
      case DrawState.falseStart:
        if (t > 1.1) _go(DrawState.done);
      case DrawState.tie:
        _bothBack = held[0] && held[1] ? _bothBack + dt : 0;
        if (_bothBack > .4) _go(DrawState.steady);
      case DrawState.luck:
        if (t > luckSeconds) _go(DrawState.done);
      case DrawState.done:
        break;
    }
  }

  /// Events may arrive in batches, so the first release waits a moment for the other.
  bool _judge(Duration now) {
    final a = _up[0], b = _up[1];
    if (a == null && b == null) return false;
    final first = a == null ? b! : (b == null || a <= b ? a : b);
    if ((a == null || b == null) && now - first < settle) return false;
    final p = first == a ? 0 : 1;
    final s = _signalAt;
    if (s == null || first - s < tooFast) {
      burnt = p;
      winner = 1 - p;
      _go(DrawState.falseStart);
      return true;
    }
    for (final i in [0, 1]) {
      if (_up[i] case final u?) reaction[i] = (u - s).inMilliseconds;
    }
    if (a != null && b != null && (a - b).abs() <= tieWindow) {
      _bothBack = 0;
      if (++ties >= 3 || short) {
        _go(DrawState.luck);
      } else {
        _go(DrawState.tie);
      }
      return true;
    }
    winner = p;
    _go(DrawState.done);
    return true;
  }
}
