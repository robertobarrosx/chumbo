import 'dart:math';
import 'dart:ui' show Offset;

enum SticksState { opening, waiting, knocking, counting, luck, done }

class _Finger {
  final int p;
  final Duration down;
  Offset at;
  Duration? up;
  _Finger(this.p, this.down, this.at);

  /// How much of [from]..[to] it spent on the glass.
  Duration within(Duration from, Duration to) {
    final a = down > from ? down : from, u = up ?? to, b = u < to ? u : to;
    return b > a ? b - a : Duration.zero;
  }
}

/// Odd or even: each person hides one or two fingers in their own field, and on
/// the third knock the phone counts. Nothing on the screen may tell one finger
/// from two before that.
///
/// Pure logic. Times are [Duration]s on the clock of the pointer events.
class SticksDuel {
  final Random rng;

  /// Nobody shows anything: the table draws the sticks.
  final bool byLuck;
  void Function(SticksState state)? onState;

  /// Each knock on the table, 1 to 3. The last one is the signal.
  void Function(int n)? onKnock;
  /// Seconds the table waits for people to come.
  final double waits;
  SticksDuel({required this.rng, this.byLuck = false, this.waits = patience});

  static const opening = .8, patience = 8.0, readyAfter = .3, bothReady = .4, beat = .6, luckSeconds = 1.1;

  /// What counts is what was held the longest in this much time before the
  /// signal, with a moment for events that arrive late.
  static const window = Duration(milliseconds: 120), settle = Duration(milliseconds: 40);

  SticksState state = SticksState.opening;

  /// Seconds in the current state.
  double t = 0;
  int knocks = 0, restarts = 0;
  final _down = <int, _Finger>{};
  final _gone = <_Finger>[];
  final _steady = [0.0, 0.0];
  double _both = 0;
  Duration? _signal;

  /// Fingers of each person: 1, 2, or 0 for whoever did not show. Final in
  /// [SticksState.done].
  final shown = [0, 0];

  /// Where each counted finger was.
  final tips = [<Offset>[], <Offset>[]];

  int _count(int p) => _down.values.where((f) => f.p == p).length;
  bool _shows(int p) => const {1, 2}.contains(_count(p));

  /// One or two fingers have been there for a while: the same sign for both.
  bool ready(int p) => _steady[p] >= readyAfter;
  bool tooMany(int p) => _count(p) > 2;

  void _go(SticksState s) {
    state = s;
    t = _both = 0;
    if (s == SticksState.knocking) {
      knocks = 0;
      cut = false;
    }
    if (s == SticksState.luck) {
      for (final p in [0, 1]) {
        shown[p] = 1 + rng.nextInt(2);
        tips[p].clear();
      }
    }
    onState?.call(s);
  }

  void down(int p, int id, Offset at, Duration when) => _down[id] = _Finger(p, when, at);
  void move(int id, Offset at) => _down[id]?.at = at;
  void up(int id, Duration when) {
    if (_down.remove(id) case final f?) _gone.add(f..up = when);
  }

  /// The system took fingers away since the last knock: some phones do it when
  /// three of them rest on the glass, and whoever loses them should know why.
  bool cut = false;

  /// The system took a finger away: nobody is punished, and it starts over.
  void cancel(int id) {
    if (_down.remove(id) == null) return;
    cut = true;
    _again();
  }

  /// The app went away in the middle of it.
  void interrupted() {
    _down.clear();
    _gone.clear();
    _again();
  }

  /// A stubborn screen must not hold the match, nor may whoever is losing
  /// cancel for ever: the second time, the table decides.
  void _again() {
    if (state != SticksState.knocking && state != SticksState.counting) return;
    _go(++restarts > 1 ? SticksState.luck : SticksState.waiting);
  }

  /// [now] is the time of the frame about to be shown.
  void tick(double dt, Duration now) {
    t += dt;
    for (final p in [0, 1]) {
      _steady[p] = _shows(p) ? _steady[p] + dt : 0;
    }
    switch (state) {
      case SticksState.opening:
        if (t >= opening) _go(byLuck ? SticksState.luck : SticksState.waiting);
      case SticksState.waiting:
        _both = ready(0) && ready(1) ? _both + dt : 0;
        if (_both >= bothReady) {
          _go(SticksState.knocking);
        } else if (t >= waits) {
          _go(_shows(0) || _shows(1) ? SticksState.knocking : SticksState.done);
        }
      case SticksState.knocking:
        if (t < knocks * beat) break;
        if (++knocks == 3) {
          _signal = now;
          _go(SticksState.counting);
        }
        onKnock?.call(knocks);
      case SticksState.counting:
        if (now - _signal! < settle) break;
        _judge(0);
        _judge(1);
        _go(SticksState.done);
      case SticksState.luck:
        if (t >= luckSeconds) _go(SticksState.done);
      case SticksState.done:
        break;
    }
    _gone.removeWhere((f) => now - f.up! > window * 3);
  }

  void _judge(int p) {
    final end = _signal!, from = end - window;
    final mine = [
      for (final f in [..._gone, ..._down.values])
        if (f.p == p && f.within(from, end) > Duration.zero) f,
    ];
    final cuts = <Duration>{
      from,
      end,
      for (final f in mine) ...[f.down, f.up ?? end],
    }.where((c) => c >= from && c <= end).toList()..sort();
    final held = <int, Duration>{};
    var best = 0;
    for (var i = 1; i < cuts.length; i++) {
      final a = cuts[i - 1], b = cuts[i];
      final n = mine.where((f) => f.within(a, b) > Duration.zero).length;
      held[n] = (held[n] ?? Duration.zero) + (b - a);
    }
    // In order of time, so a draw goes to the most recent.
    for (var i = 1; i < cuts.length; i++) {
      final a = cuts[i - 1], n = mine.where((f) => f.within(a, cuts[i]) > Duration.zero).length;
      if (held[n]! >= (held[best] ?? Duration.zero)) best = n;
    }
    shown[p] = best > 2 ? 0 : best;
    mine.sort((a, b) => b.within(from, end).compareTo(a.within(from, end)));
    tips[p]
      ..clear()
      ..addAll(mine.take(shown[p]).map((f) => f.at));
  }
}
