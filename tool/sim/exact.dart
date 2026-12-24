import 'dart:math';

import 'package:chumbo/game/rules.dart';

/// Chance of each (live, blank) at the [load]-th load of a match, from 1: asks
/// the real rules how the gun is loaded, instead of repeating them.
Map<(int, int), double> loadsOf(GameMode mode, int load) {
  const n = 200000;
  final m = Match(mode, rng: Random(load), record: false), out = <(int, int), double>{};
  for (var i = 0; i < n; i++) {
    m.startRound(first: 0);
    var info = m.load();
    if (load > 1) info = m.load();
    out.update((info.live, info.blank), (x) => x + 1 / n, ifAbsent: () => 1 / n);
  }
  return out;
}

/// Perfect play of a round without items, worked out in full: the yardstick
/// for the learnt bots, which must come close to it.
class ExactRound {
  /// Chance of each (live, blank) in the first load of a match and in others.
  final Map<(int, int), double> _first, _next;
  final _known = <(int, int, int, int), double>{};

  ExactRound(GameMode mode) : _first = loadsOf(mode, 1), _next = loadsOf(mode, 2);

  /// Win chance of who opens the match, with [candles] on each side.
  double opener(int candles) => _mean(_first, candles, candles);

  /// Win chance of who is on the move when a load of [size] shells comes.
  double withLoad(int size, int candles) => _mean({
    for (final MapEntry(key: mix, :value) in _next.entries)
      if (mix.$1 + mix.$2 == size) mix: value,
  }, candles, candles);

  double _mean(Map<(int, int), double> mixes, int mine, int his) {
    var sum = 0.0, all = 0.0;
    for (final MapEntry(key: (live, blank), value: p) in mixes.entries) {
      all += p;
      sum += p * _value(live, blank, mine, his);
    }
    return sum / all;
  }

  double _value(int live, int blank, int mine, int his) {
    if (mine == 0) return 0;
    if (his == 0) return 1;
    if (live + blank == 0) return _mean(_next, mine, his);
    return _known[(live, blank, mine, his)] ??= () {
      final p = live / (live + blank);
      final rival =
          (live == 0 ? 0 : p * (1 - _value(live - 1, blank, his - 1, mine))) +
          (blank == 0 ? 0 : (1 - p) * (1 - _value(live, blank - 1, his, mine)));
      final self =
          (live == 0 ? 0 : p * (1 - _value(live - 1, blank, his, mine - 1))) +
          (blank == 0 ? 0 : (1 - p) * _value(live, blank - 1, mine, his));
      return max(rival, self).toDouble();
    }();
  }
}
