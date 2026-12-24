import 'dart:math';
import 'dart:ui' show Offset;

enum RopeState { tying, grip, pull, luck, done }

/// Tug of war by tapping, with the gun tied in the middle. [x] is where it
/// points: 1 at the rival of [user], -1 at [user].
///
/// Pure logic, in fixed steps, so a phone at 120 Hz plays the same game as one
/// at 60. Times of touches are [Duration]s on the clock of the pointer events.
class RopeTug {
  final int user;

  /// Nobody pulls: the gun spins like a bottle.
  final bool byLuck;

  /// "Tap instead of hold": one touch is enough to take the rope.
  final bool tapHolds;
  final Random _rng;
  void Function(RopeState state)? onState;

  /// Somebody pulled: person, whether it moved anything, and where they touched.
  void Function(int p, bool strong, Offset at)? onTug;

  /// The rope slipped by itself, towards 1 or -1.
  void Function(int way)? onSlip;

  /// One of the three strands gave way, in everybody's sight.
  void Function(int n)? onStrand;

  /// The gun swept past the middle.
  void Function()? onCross;

  RopeTug({required this.user, required Random rng, this.byLuck = false, this.tapHolds = false}) : _rng = Random(rng.nextInt(1 << 31));

  static const tying = .85, patience = 8.0, hold = .4;
  static const step = 1 / 60, rate = 6.5, reserve = 2.0, kick = .55, despair = 1.6;
  static const rest = .35, spring = 1.2, drag = 2.2, slip = 2.4, level = .025;
  static const strandsAt = [1.3, 2.0, 2.6];

  /// How often the bottle ends on the rival, when nobody pulls.
  static const luckEdge = .55;

  RopeState state = RopeState.tying;

  /// Seconds in the current state.
  double t = 0;
  double x = 1, v = 0;

  /// When it lets go. Nobody is told.
  double end = 0;

  /// How long the bottle spins.
  double luckSeconds = 2;
  int strands = 0, restarts = 0;

  /// Who does not take the shot. Null at the end: it broke, or nobody came.
  int? winner;

  /// It ended with the gun level: the rope broke.
  bool broke = false;

  /// Both people pulled, instead of one of them never showing up.
  bool contested = false;

  final _hands = <int, int>{};
  final _took = [false, false];
  double _both = 0, _left = 0, _slipAt = 0;
  int _steps = 0;
  final _tokens = [reserve, reserve];
  Duration _start = Duration.zero;
  final _pulls = <({double at, int p, Offset spot})>[];

  bool held(int p) => _hands.containsValue(p) || tapHolds && _took[p];

  /// Both hands on the rope, 0..1.
  double get grip => (_both / hold).clamp(0, 1);

  /// [x] between two steps, for screens faster than them.
  double get swing => (x + v * _left).clamp(-1, 1);

  void _go(RopeState s) {
    state = s;
    t = _both = 0;
    switch (s) {
      case RopeState.grip:
        _took.fillRange(0, 2, false);
        x = 1;
        v = 0;
        strands = 0;
      case RopeState.pull:
        end = 2.6 + _rng.nextDouble() * 1.2;
        _slipAt = .35 + _rng.nextDouble() * .3;
        _steps = 0;
        _left = 0;
        _pulls.clear();
        _tokens.fillRange(0, 2, reserve);
        contested = true;
        cut = false;
      case RopeState.luck:
        // Drawn on entering, so the gun can slow down on the right person.
        winner = _rng.nextDouble() < luckEdge ? user : 1 - user;
        luckSeconds = 1.6 + _rng.nextDouble() * .8;
      case _:
        break;
    }
    onState?.call(s);
  }

  void down(int p, int id, Offset at, Duration when) {
    _hands[id] = p;
    _took[p] = true;
    if (state != RopeState.pull || when < _start) return;
    _pulls.add((at: (when - _start).inMicroseconds / 1e6, p: p, spot: at));
  }

  void up(int id) => _hands.remove(id);

  /// The system took fingers away since the last pull: see `SticksDuel.cut`.
  bool cut = false;

  /// The system took a finger away: nobody is punished, and it starts over. The
  /// second time, the table decides.
  void cancel(int id) {
    if (_hands.remove(id) == null) return;
    cut = true;
    _again();
  }

  void interrupted() {
    _hands.clear();
    _took.fillRange(0, 2, false);
    _again();
  }

  void _again() {
    if (state != RopeState.pull) return;
    _go(++restarts > 1 ? RopeState.luck : RopeState.grip);
  }

  /// [now] is the time of the frame about to be shown.
  void tick(double dt, Duration now) {
    t += dt;
    switch (state) {
      case RopeState.tying:
        if (t >= tying) _go(byLuck ? RopeState.luck : RopeState.grip);
      case RopeState.grip:
        _both = held(0) && held(1) ? _both + dt : 0;
        if (_both >= hold) {
          _start = now;
          _go(RopeState.pull);
        } else if (t >= patience && _both == 0) {
          // Alone at the rope: it goes without a fight.
          winner = held(0) == held(1) ? null : (held(0) ? 0 : 1);
          _go(RopeState.done);
        }
      case RopeState.pull:
        _left += dt;
        while (_left >= step && state == RopeState.pull) {
          _left -= step;
          _advance();
        }
      case RopeState.luck:
        if (t >= luckSeconds) _go(RopeState.done);
      case RopeState.done:
        break;
    }
  }

  void _advance() {
    final now = ++_steps * step, before = x;
    for (final p in [0, 1]) {
      _tokens[p] = min(reserve, _tokens[p] + rate * step);
    }
    _pulls.sort((a, b) => a.at.compareTo(b.at));
    while (_pulls.isNotEmpty && _pulls.first.at <= now) {
      final (at: _, :p, :spot) = _pulls.removeAt(0);
      final strong = _tokens[p] >= 1;
      if (strong) {
        _tokens[p]--;
        // Whoever has the barrel in the face pulls harder.
        final way = p == user ? 1 : -1;
        v += way * kick * (1 + despair * max(0, -x * way));
      }
      onTug?.call(p, strong, spot);
    }
    if (now >= _slipAt) {
      _slipAt = now + .35 + _rng.nextDouble() * .3;
      final way = _rng.nextBool() ? 1 : -1;
      v += way * slip * (.5 + _rng.nextDouble() * .5);
      onSlip?.call(way);
    }
    // At rest the knot lies a little nearer to the rival: the edge of whoever
    // brought the rope.
    v += (-spring * (x - rest) - drag * v) * step;
    x += v * step;
    if (x.abs() > 1) {
      x = x.sign;
      v *= -.25;
    }
    if (before.sign != x.sign) onCross?.call();
    while (strands < strandsAt.length && now >= strandsAt[strands]) {
      strands++;
      onStrand?.call(strands);
    }
    if (now < end) return;
    broke = x.abs() <= level;
    winner = broke ? null : (x > 0 ? user : 1 - user);
    _go(RopeState.done);
  }
}
