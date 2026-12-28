import 'dart:math';
import 'dart:ui' show Offset;

enum RopeState { tying, grip, pull, luck, done }

/// Tug of war by tapping, with the gun tied in the middle. [x] is where it
/// points: 1 at the rival of [user], -1 at [user].
///
/// It points where the knot lets it rest, plus what the two hands have pulled.
/// Each strand that gives way makes the knot jump to another spot of the stock,
/// and the gun lurches after it. That is all the chance there is, and everybody
/// sees it; where the knot lands has nothing to do with who was ahead, so there
/// is nothing to win by lagging behind on purpose. The numbers hold each other:
/// see docs/ITENS_DUO.md, section 3, before touching one.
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

  /// Strand [n] of three gave way and the knot jumped. The gun goes [by] after
  /// it, towards the rival of [user], or towards them when negative.
  void Function(int n, double by)? onSlip;

  /// The gun swept past the middle.
  void Function()? onCross;

  /// Seconds the table waits for people to come.
  final double waits;
  RopeTug({required this.user, required Random rng, this.byLuck = false, this.tapHolds = false, this.waits = patience}) : _rng = Random(rng.nextInt(1 << 31));

  static const tying = .85, patience = 8.0, hold = .4;
  static const step = 1 / 60;

  /// The hands: taps a second that count and how many can be saved up, the speed
  /// a tap gives, and how that speed and the lead it builds die away.
  static const rate = 6.5, reserve = 2.0, kick = 2.0, drag = 7.0, spring = 6.5;

  /// The knot: it starts a little nearer to the rival, the edge of whoever
  /// brought the rope. It lands up to [reach] from there and at least [least]
  /// from where it was, and [keep] of the lead survives the jump.
  static const edge = .03, reach = .52, least = .2, keep = .75;

  /// The gun goes after the knot like a weight on a spring, and swings back once.
  static const stiff = 200.0, damp = 12.7;

  /// When the strands give way, more or less [stray]. After the third there is
  /// always time to answer, and never much.
  static const strandsAt = [1.2, 2.0, 2.7], stray = .12, lastMin = .3, lastMore = .6;

  /// This close to level nobody has it, and the rope tears.
  static const level = .018;

  /// How often the bottle ends on the rival, when nobody pulls.
  static const luckEdge = .55;

  RopeState state = RopeState.tying;

  /// Seconds in the current state.
  double t = 0;

  /// Where the knot sits: the gun balances there while both pull the same.
  double place = edge;
  double _sit = edge, _sitV = 0, _lead = 1 - edge, _leadV = 0;
  double get x => _sit + _lead;
  double get v => _sitV + _leadV;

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
  double _both = 0, _left = 0;
  int _steps = 0;
  final _snaps = [for (final _ in strandsAt) 0.0];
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
        place = _sit = edge;
        _lead = 1 - edge;
        _sitV = _leadV = 0;
        strands = 0;
      case RopeState.pull:
        for (final (i, at) in strandsAt.indexed) {
          _snaps[i] = at + stray * (_rng.nextDouble() * 2 - 1);
        }
        end = _snaps.last + lastMin + lastMore * _rng.nextDouble();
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
        } else if (t >= waits && _both == 0) {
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
        _leadV += p == user ? kick : -kick;
      }
      onTug?.call(p, strong, spot);
    }
    if (strands < _snaps.length && now >= _snaps[strands]) _slip();
    _sitV += (stiff * (place - _sit) - damp * _sitV) * step;
    _sit += _sitV * step;
    _leadV += (-spring * _lead - drag * _leadV) * step;
    _lead += _leadV * step;
    if (x.abs() > 1) {
      _lead = x.sign - _sit;
      _leadV *= -.25;
    }
    if (before.sign != x.sign) onCross?.call();
    if (now < end) return;
    broke = x.abs() <= level;
    winner = broke ? null : (x > 0 ? user : 1 - user);
    _go(RopeState.done);
  }

  void _slip() {
    final from = x, was = place;
    strands++;
    do {
      place = edge + reach * (_rng.nextDouble() * 2 - 1);
    } while ((place - was).abs() < least);
    // What is lost leaves with the swing of the knot, not in one frame.
    _sit += _lead * (1 - keep);
    _lead *= keep;
    onSlip?.call(strands, place + _lead - from);
  }
}
