import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/rules.dart';

/// Perfect play in one load of [GameMode.wager], by counterfactual regret.
///
/// Every load costs one candle, so how to play it never depends on the
/// candles: only on the [shells], on what was peeked and on the bids so far.
/// A person's knowledge is `spot * 2 + (live ? 1 : 0)`; the bids so far are a
/// set of bits, because they can only grow (bit 0: a bid of 1).
class WagerSolver {
  final int shells;
  final int _kinds, _top;

  /// Per count of triggers k, chance of each pair of knowledge (opener first)
  /// together with the first k shells being blank.
  late final List<Float64List> _safe;
  final List<_Node?> _nodes;

  /// Chance of the opener to win the load, and how much either side could
  /// still gain by knowing the other one's plan.
  late final double opener, slack;

  WagerSolver(this.shells, {int laps = 3000}) : _kinds = shells * 2, _top = shells - 1, _nodes = List.filled(1 << (shells - 1), null) {
    final w = 1 / (shells * shells * (shells - 1));
    _safe = [for (var k = 0; k <= _top; k++) Float64List(_kinds * _kinds)];
    for (var live = 0; live < shells; live++) {
      for (var a = 0; a < shells; a++) {
        for (var b = 0; b < shells; b++) {
          if (a == b) continue;
          final i = (a * 2 + (a == live ? 1 : 0)) * _kinds + b * 2 + (b == live ? 1 : 0);
          for (var k = 0; k <= min(live, _top); k++) {
            _safe[k][i] += w;
          }
        }
      }
    }
    for (var bids = 0; bids < _nodes.length; bids++) {
      _nodes[bids] = _Node(_kinds, _top + 1 - bids.bitLength);
    }
    final all = Float64List(_kinds)..fillRange(0, _kinds, 1);
    for (var lap = 1; lap <= laps; lap++) {
      for (var p = 0; p < 2; p++) {
        _walk(0, p, all, lap);
      }
    }
    final high = _sum(_best(0, 0, all)), low = 1 - _sum(_best(0, 1, all));
    opener = (high + low) / 2;
    slack = high - low;
  }

  static double _sum(Float64List v) => v.fold(0, (a, b) => a + b);

  /// Who decides after [bids]: 0 opens.
  static int _turn(int bids) {
    var n = 0;
    for (var b = bids; b != 0; b &= b - 1) {
      n++;
    }
    return n & 1;
  }

  /// Win chance of [p], per knowledge, when the last of [bids] is doubted and
  /// the other person got here with [reach].
  Float64List _doubted(int bids, int p, Float64List reach) {
    final out = Float64List(_kinds), k = bids.bitLength, mine = _turn(bids) != p;
    final safe = _safe[k], any = _safe[0];
    for (var i = 0; i < _kinds; i++) {
      var v = 0.0;
      for (var j = 0; j < _kinds; j++) {
        final at = p == 0 ? i * _kinds + j : j * _kinds + i;
        v += reach[j] * (mine ? safe[at] : any[at] - safe[at]);
      }
      out[i] = v;
    }
    return out;
  }

  /// Actions after [bids]: 0 doubts (never before a first bid), a > 0 raises
  /// by a. Returns the value of [p] per knowledge and learns their regrets.
  Float64List _walk(int bids, int p, Float64List reach, int lap) {
    final node = _nodes[bids]!, now = _turn(bids) == p, acts = node.acts;
    final out = Float64List(_kinds);
    final mix = node.mix();
    final values = <Float64List>[];
    for (var a = 0; a < acts; a++) {
      if (a == 0 && bids == 0) {
        values.add(out);
        continue;
      }
      var r = reach;
      if (!now) {
        r = Float64List(_kinds);
        for (var i = 0; i < _kinds; i++) {
          r[i] = reach[i] * mix[i * acts + a];
        }
      }
      final v = a == 0 ? _doubted(bids, p, r) : _walk(bids | 1 << (bids.bitLength + a - 1), p, r, lap);
      if (now) {
        values.add(v);
      } else {
        for (var i = 0; i < _kinds; i++) {
          out[i] += v[i];
        }
      }
    }
    if (!now) {
      node.remember(mix, reach, lap);
      return out;
    }
    final first = bids == 0 ? 1 : 0, total = Float64List(_kinds);
    for (var i = 0; i < _kinds; i++) {
      for (var a = first; a < acts; a++) {
        total[i] += mix[i * acts + a] * values[a][i];
      }
      for (var a = first; a < acts; a++) {
        node.regret[i * acts + a] = max(0, node.regret[i * acts + a] + values[a][i] - total[i]);
      }
    }
    return total;
  }

  /// Value of the best answer of [p] to the average plan of the other person.
  Float64List _best(int bids, int p, Float64List reach) {
    final node = _nodes[bids]!, now = _turn(bids) == p, acts = node.acts;
    final out = Float64List(_kinds)..fillRange(0, _kinds, now ? -1 : 0);
    for (var a = bids == 0 ? 1 : 0; a < acts; a++) {
      var r = reach;
      if (!now) {
        r = Float64List(_kinds);
        for (var i = 0; i < _kinds; i++) {
          r[i] = reach[i] * node.plan(i, a, bids == 0);
        }
      }
      final v = a == 0 ? _doubted(bids, p, r) : _best(bids | 1 << (bids.bitLength + a - 1), p, r);
      for (var i = 0; i < _kinds; i++) {
        out[i] = now ? max(out[i], v[i]) : out[i] + v[i];
      }
    }
    return out;
  }

  /// A move for who peeked at [spot] (from 0): 0 doubts, otherwise the bid.
  int act(int bids, int spot, bool live, Random rng) {
    final node = _nodes[bids]!, i = spot * 2 + (live ? 1 : 0);
    var r = rng.nextDouble();
    for (var a = bids == 0 ? 1 : 0; a < node.acts; a++) {
      r -= node.plan(i, a, bids == 0);
      if (r < 0) return a == 0 ? 0 : bids.bitLength + a;
    }
    return bids == 0 ? 1 : 0;
  }

  /// Chance of opening with each bid, from 1.
  List<double> get openings {
    final node = _nodes[0]!, any = _safe[0];
    return [
      for (var a = 1; a < node.acts; a++)
        [
          for (var i = 0; i < _kinds; i++)
            node.plan(i, a, true) * _sum(Float64List.sublistView(any, i * _kinds, (i + 1) * _kinds)),
        ].fold(0, (x, y) => x + y),
    ];
  }
}

class _Node {
  final int acts;
  final Float64List regret, _average, _mix;
  _Node(int kinds, this.acts)
    : regret = Float64List(kinds * acts),
      _average = Float64List(kinds * acts),
      _mix = Float64List(kinds * acts);

  Float64List mix() {
    for (var at = 0; at < regret.length; at += acts) {
      var sum = 0.0;
      for (var a = 0; a < acts; a++) {
        sum += regret[at + a];
      }
      for (var a = 0; a < acts; a++) {
        _mix[at + a] = sum > 0 ? regret[at + a] / sum : 1 / acts;
      }
    }
    return _mix;
  }

  /// Later laps weigh more: they play better.
  void remember(Float64List mix, Float64List reach, int lap) {
    for (var i = 0, at = 0; at < mix.length; i++, at += acts) {
      final w = lap * reach[i];
      for (var a = 0; a < acts; a++) {
        _average[at + a] += w * mix[at + a];
      }
    }
  }

  double plan(int kind, int a, bool opening) {
    var sum = 0.0;
    for (var i = opening ? 1 : 0; i < acts; i++) {
      sum += _average[kind * acts + i];
    }
    return sum > 0 ? _average[kind * acts + a] / sum : 1 / (acts - (opening ? 1 : 0));
  }
}

/// Chance of the opener to win the match with [a] candles against [b], given
/// how often the opener wins each load. The last of [openers] repeats.
double wagerMatch(List<double> openers, int a, int b, [int load = 0]) {
  final p = openers[min(load, openers.length - 1)];
  final won = b == 1 ? 1.0 : 1 - wagerMatch(openers, b - 1, a, load + 1);
  final lost = a == 1 ? 0.0 : wagerMatch(openers, a - 1, b, load + 1);
  return p * won + (1 - p) * lost;
}

/// How a person bids: 0 doubts. [bids] are the bids so far, as in [WagerSolver].
abstract class WagerHabit {
  int act(WagerSolver s, int bids, int spot, bool live, Random rng);
}

class PerfectWager implements WagerHabit {
  const PerfectWager();
  @override
  int act(WagerSolver s, int bids, int spot, bool live, Random rng) => s.act(bids, spot, live, rng);
}

/// Never bluffs: only bids what will more likely than not work out.
class HonestWager implements WagerHabit {
  const HonestWager();
  @override
  int act(WagerSolver s, int bids, int spot, bool live, Random rng) {
    double chance(int k) =>
        live ? (spot >= k ? 1 : 0) : (s.shells - k - (spot >= k ? 1 : 0)) / (s.shells - 1);
    if (bids != 0) {
      final next = bids.bitLength + 1;
      return next < s.shells && chance(next) >= .5 ? next : 0;
    }
    var k = 1;
    while (k + 1 < s.shells && chance(k + 1) >= .5) {
      k++;
    }
    return k;
  }
}

/// Totals of many matches of [GameMode.wager].
class WagerTally {
  int matches = 0, first = 0, loads = 0, opened = 0, bids = 0, last = 0, pulls = 0, made = 0, behind = 0;
  final lengths = List.filled(8, 0);

  void merge(WagerTally o) {
    matches += o.matches;
    first += o.first;
    loads += o.loads;
    opened += o.opened;
    bids += o.bids;
    last += o.last;
    pulls += o.pulls;
    made += o.made;
    behind += o.behind;
    for (var i = 0; i < lengths.length; i++) {
      lengths[i] += o.lengths[i];
    }
  }
}

/// Plays [n] matches on the real engine. [habits] go by person; person 0 opens
/// every other match. [solvers] go by number of shells.
WagerTally playWager(Map<int, WagerSolver> solvers, List<WagerHabit> habits, int n, int seed) {
  final rng = Random(seed), t = WagerTally(), m = Match(GameMode.wager, rng: rng, record: false);
  for (var g = 0; g < n; g++) {
    m
      ..round = 0
      ..startRound(first: g & 1);
    final worst = [0, 0];
    while (!m.roundOver) {
      final shells = m.load().shown.length, opener = m.turn, solver = solvers[shells]!;
      m.wagerOpen();
      var bids = 0;
      while (m.phase == MatchPhase.bid) {
        final (at, shell) = m.spotFor(m.turn);
        final bid = habits[m.turn].act(solver, bids, at - 1, shell == Shell.live, rng);
        if (bid == 0) {
          m.doubt();
        } else {
          m.raise(bid);
          bids |= 1 << (bid - 1);
          t.bids++;
        }
      }
      t.last += m.bid;
      while (m.phase == MatchPhase.pull) {
        m.pull();
        t.pulls++;
      }
      if (m.phase == MatchPhase.payback) {
        m.payback();
        t.made++;
      }
      t.loads++;
      // Who lost the candle opens the next load.
      if (m.turn != opener) t.opened++;
      final gap = m.lives[0] - m.lives[1];
      worst[0] = max(worst[0], -gap);
      worst[1] = max(worst[1], gap);
    }
    final w = m.roundWinner;
    t.matches++;
    t.lengths[m.loads]++;
    if (w == g & 1) t.first++;
    if (worst[w] > 0) t.behind++;
  }
  return t;
}
