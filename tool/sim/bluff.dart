import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/rules.dart';

/// Perfect play in [GameMode.bluff].
///
/// Loading and answering is one guess against another, so every state of the
/// table is a small matrix game whose cells are the states it leads to. The
/// word is left out: at equilibrium it carries no information.
class BluffSolver {
  /// Candles each person starts with.
  final int lives;
  late final List<BluffPlan?> _plans = List.filled((lives + 1) * (lives + 1) * 16, null);

  BluffSolver({this.lives = 4}) {
    for (var sum = 2; sum <= lives * 2; sum++) {
      for (var a = max(1, sum - lives); a <= min(lives, sum - 1); a++) {
        if (a <= sum - a) _solveLives(a, sum - a);
      }
    }
  }

  int _at(int a, int b, int saws, int calm) => ((a * (lives + 1) + b) * 4 + saws) * 4 + min(calm, 3);

  /// Seen by the loader, with [a] candles against [b]. In [saws], bit 0 is the
  /// saw of the loader and bit 1 the one of the receiver.
  BluffPlan plan(int a, int b, int saws, int calm) => _plans[_at(a, b, saws, calm)]!;

  /// Same candles, either person loading: longer calms first, because facing a
  /// blank only makes the calm longer.
  void _solveLives(int a, int b) {
    final both = a == b ? [(a, b)] : [(a, b), (b, a)];
    for (var saws = 0; saws < 4; saws++) {
      // The house has cut the barrel: a faced blank leads back here with roles
      // swapped, so the pair of states is iterated until it settles.
      for (final (x, y) in both) {
        _plans[_at(x, y, saws, 3)] = _plans[_at(x, y, _swap(saws), 3)] = BluffPlan.even;
      }
    }
    for (var lap = 0; lap < 80; lap++) {
      for (var saws = 0; saws < 4; saws++) {
        for (final (x, y) in both) {
          _plans[_at(x, y, saws, 3)] = _solve(x, y, saws, 3, 400);
        }
      }
    }
    for (var calm = 2; calm >= 0; calm--) {
      for (var saws = 0; saws < 4; saws++) {
        for (final (x, y) in both) {
          _plans[_at(x, y, saws, calm)] = _solve(x, y, saws, calm, 20000);
        }
      }
    }
  }

  static int _swap(int saws) => saws >> 1 | (saws & 1) << 1;

  /// Chance of the loader if they load [live] ([cut]: using their saw) and the
  /// other person answers with [face] ([cut2]: using theirs).
  double _cell(int a, int b, int saws, int calm, {required bool cut, required bool live, required bool cut2, required bool face}) {
    final damage = calm >= 3 || cut || cut2 ? 2 : 1;
    final left = saws & ~(cut ? 1 : 0) & ~(cut2 ? 2 : 0);
    var mine = a, theirs = b, next = 0;
    if (live && !face) {
      mine -= damage;
    } else if (live || !face) {
      theirs -= damage;
    } else {
      next = calm + 1;
    }
    if (theirs <= 0) return 1;
    if (mine <= 0) return 0;
    return 1 - plan(theirs, mine, _swap(left), next).value;
  }

  BluffPlan _solve(int a, int b, int saws, int calm, int steps) {
    final free = calm < 3;
    final cuts = [false, if (free && saws & 1 != 0) true];
    final rows = [for (final cut in cuts) for (final live in [true, false]) (cut, live)];
    // Answers when the loader did not cut the barrel, then when they did.
    final plain = [(false, true), (false, false), if (free && saws & 2 != 0) ...[(true, true), (true, false)]];
    final strong = cuts.length == 2 ? const [(false, true), (false, false)] : const [(false, true)];
    final pay = [
      for (final (cut, live) in rows)
        [
          for (final p in plain)
            for (final s in strong)
              _cell(a, b, saws, calm, cut: cut, live: live, cut2: cut ? s.$1 : p.$1, face: cut ? s.$2 : p.$2),
        ],
    ];
    final (value, row, col) = solveMatrix(pay, steps);
    final load = List.filled(4, 0.0), answer = List.filled(4, 0.0), strongAnswer = List.filled(2, 0.0);
    for (final (i, (cut, live)) in rows.indexed) {
      load[(cut ? 2 : 0) + (live ? 0 : 1)] = row[i];
    }
    for (var i = 0; i < col.length; i++) {
      final p = plain[i ~/ strong.length], s = strong[i % strong.length];
      answer[(p.$1 ? 2 : 0) + (p.$2 ? 0 : 1)] += col[i];
      strongAnswer[s.$2 ? 0 : 1] += col[i];
    }
    return BluffPlan(value, load, answer, strongAnswer);
  }
}

/// How both people should play one state.
class BluffPlan {
  /// Chance of the loader to win the match.
  final double value;

  /// Loader: live, blank, live with the saw, blank with the saw.
  final List<double> load;

  /// Receiver: face, return, face with the saw, return with the saw.
  final List<double> answer;

  /// Receiver after the loader's saw: face, return.
  final List<double> strongAnswer;
  const BluffPlan(this.value, this.load, this.answer, this.strongAnswer);
  static const even = BluffPlan(.5, [.5, .5, 0, 0], [.5, .5, 0, 0], [.5, .5]);

  double get live => load[0] + load[2];
  double get saw => load[2] + load[3];
  double get face => (1 - saw) * (answer[0] + answer[2]) + saw * strongAnswer[0];
}

/// Value and strategies of a zero-sum game where the row player earns [pay],
/// by regret matching with linear averages.
(double, Float64List, Float64List) solveMatrix(List<List<double>> pay, int steps) {
  final n = pay.length, m = pay.first.length;
  final rx = Float64List(n), ry = Float64List(m), sx = Float64List(n), sy = Float64List(m);
  final x = Float64List(n), y = Float64List(m), gx = Float64List(n), gy = Float64List(m);
  void match(Float64List r, Float64List out) {
    var sum = 0.0;
    for (final v in r) {
      sum += v;
    }
    for (var i = 0; i < r.length; i++) {
      out[i] = sum > 0 ? r[i] / sum : 1 / r.length;
    }
  }

  void learn(Float64List r, Float64List gain, Float64List mix, double sign) {
    var mean = 0.0;
    for (var i = 0; i < r.length; i++) {
      mean += gain[i] * mix[i];
    }
    for (var i = 0; i < r.length; i++) {
      r[i] = max(0, r[i] + sign * (gain[i] - mean));
    }
  }

  for (var t = 1; t <= steps; t++) {
    match(ry, y);
    match(rx, x);
    for (var i = 0; i < n; i++) {
      gx[i] = 0;
      for (var j = 0; j < m; j++) {
        gx[i] += pay[i][j] * y[j];
      }
    }
    learn(rx, gx, x, 1);
    match(rx, x);
    for (var j = 0; j < m; j++) {
      gy[j] = 0;
      for (var i = 0; i < n; i++) {
        gy[j] += pay[i][j] * x[i];
      }
    }
    learn(ry, gy, y, -1);
    for (var i = 0; i < n; i++) {
      sx[i] += t * x[i];
    }
    for (var j = 0; j < m; j++) {
      sy[j] += t * y[j];
    }
  }
  match(sx, x);
  match(sy, y);
  // The value lies between what each side guarantees; halve what is left.
  var low = 1.0, high = 0.0;
  for (var j = 0; j < m; j++) {
    var v = 0.0;
    for (var i = 0; i < n; i++) {
      v += pay[i][j] * x[i];
    }
    low = min(low, v);
  }
  for (var i = 0; i < n; i++) {
    var v = 0.0;
    for (var j = 0; j < m; j++) {
      v += pay[i][j] * y[j];
    }
    high = max(high, v);
  }
  return ((low + high) / 2, x, y);
}

/// What a person does in each half of an exchange. [state] is the plan of a
/// perfect player; habits may ignore it.
abstract class BluffHabit {
  /// Load a live shell, cut the barrel first, and the word given.
  (bool live, bool cut, Shell word) load(BluffPlan state, Match m, Random rng);

  /// Face it, cut the barrel first.
  (bool face, bool cut) answer(BluffPlan state, Match m, Random rng);
}

int _draw(List<double> mix, Random rng) {
  var r = rng.nextDouble();
  for (var i = 0; i < mix.length; i++) {
    r -= mix[i];
    if (r < 0) return i;
  }
  return mix.indexWhere((p) => p > 0);
}

/// Follows the equilibrium; the word is a coin toss.
class PerfectBluff implements BluffHabit {
  const PerfectBluff();
  @override
  (bool, bool, Shell) load(BluffPlan state, Match m, Random rng) {
    final i = _draw(state.load, rng);
    return (i.isEven, i > 1, Shell.values[rng.nextInt(2)]);
  }

  @override
  (bool, bool) answer(BluffPlan state, Match m, Random rng) {
    final i = _draw(m.sawed && m.calm < 3 ? state.strongAnswer : state.answer, rng);
    return (i.isEven, i > 1);
  }
}

/// Plays by feeling: loads live a bit too often, lies half of the time and
/// trusts the word a little more than chance would.
class PlainBluff implements BluffHabit {
  const PlainBluff();
  @override
  (bool, bool, Shell) load(BluffPlan state, Match m, Random rng) {
    final live = rng.nextDouble() < .45, truth = rng.nextBool();
    return (live, _saw(m, rng), live == truth ? Shell.live : Shell.blank);
  }

  @override
  (bool, bool) answer(BluffPlan state, Match m, Random rng) =>
      (rng.nextDouble() < (m.said == Shell.blank ? .7 : .45), _saw(m, rng));

  bool _saw(Match m, Random rng) => m.items[m.turn][0] != null && !m.doubled && rng.nextDouble() < .2;
}

/// Totals of many matches of [GameMode.bluff].
class BluffTally {
  int matches = 0, first = 0, exchanges = 0, live = 0, faced = 0, fear = 0, house = 0, behind = 0, cuts = 0;
  final lengths = List.filled(200, 0);

  void merge(BluffTally o) {
    matches += o.matches;
    first += o.first;
    exchanges += o.exchanges;
    live += o.live;
    faced += o.faced;
    fear += o.fear;
    house += o.house;
    behind += o.behind;
    cuts += o.cuts;
    for (var i = 0; i < lengths.length; i++) {
      lengths[i] += o.lengths[i];
    }
  }

  /// Exchanges below which a share [q] of the matches ends.
  int quantile(double q) {
    var left = q * matches;
    for (var i = 0; i < lengths.length; i++) {
      left -= lengths[i];
      if (left <= 0) return i;
    }
    return lengths.length;
  }
}

/// Plays [n] matches on the real engine. [habits] go by person; person 0 loads
/// first in every other match.
BluffTally playBluff(BluffSolver solver, List<BluffHabit> habits, int n, int seed) {
  final rng = Random(seed), t = BluffTally(), m = Match(GameMode.bluff, rng: rng, record: false);
  for (var g = 0; g < n; g++) {
    m
      ..round = 0
      ..startRound(first: g & 1);
    final worst = [0, 0];
    var count = 0;
    while (!m.roundOver) {
      final start = m.bluffBegin(), a = start.loader, b = 1 - a;
      int saws() => (m.items[a][0] == null ? 0 : 1) | (m.items[b][0] == null ? 0 : 2);
      final state = solver.plan(m.lives[a], m.lives[b], saws(), m.calm);
      final (live, cut, word) = habits[a].load(state, m, rng);
      if ((m.secretFor(a) == Shell.live) != live) m.bluffToggle();
      if (cut) m.use(a, 0);
      m.bluffSay(word);
      final (face, cut2) = habits[b].answer(state, m, rng);
      if (cut2) m.use(b, 0);
      m.bluffAnswer(face: face);
      count++;
      if (start.sawedByHouse) t.house++;
      if (live) t.live++;
      if (face) t.faced++;
      if (cut || cut2) t.cuts++;
      if (!live && !face) t.fear++;
      final gap = m.lives[0] - m.lives[1];
      worst[0] = max(worst[0], -gap);
      worst[1] = max(worst[1], gap);
    }
    final w = m.roundWinner;
    t
      ..matches += 1
      ..exchanges += count;
    t.lengths[min(count, t.lengths.length - 1)]++;
    if (w == g & 1) t.first++;
    if (worst[w] > 0) t.behind++;
  }
  return t;
}
