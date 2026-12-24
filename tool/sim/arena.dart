import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';

import 'bots.dart';
import 'eval.dart';
import 'pace.dart';
import 'solver.dart';

/// Chance that each person lets go of the mark at a shot (`firme`).
const flinchChance = .12;

/// A table to measure: a mode, the letters already open and whether the switch
/// of the laws is on.
class Table {
  final GameMode mode;
  final Set<Gift> gifts;
  final bool lawful;
  const Table(this.mode, {this.gifts = const {}, this.lawful = false});

  Match build(Random r) => Match(mode, rng: r, record: false, gifts: gifts, lawful: lawful);

  /// Items that may be dealt here.
  List<Item> get pool => [
    for (final it in Item.values)
      if ((it != Item.saint || gifts.contains(Gift.saint)) && (it != Item.watch || gifts.contains(Gift.watch))) it,
  ];

  /// Tells apart tables whose bots must learn different things.
  String get name => [mode.name, for (final g in gifts) g.name, if (lawful) 'leis'].join('-');
}

enum Sum {
  matches,
  matchFirst,
  matchSeconds,
  rounds,
  roundFirst,
  roundLoads,
  roundActions,
  roundShots,
  roundTurns,
  roundSeconds,
  secondNeverActed,
  wonFrom1,
  wonFrom2,
  leadChanges,
  decisions,
  forced,
  obvious,
  tense,
  selfShots,
  rivalShots,
  rivalHits,
  selfDeaths,
  timeouts,
  lateRounds,
  tugs,

  /// Rounds that a tug ended.
  tugDeaths,

  /// `troco`: shells given back, and `silencio`: people told on.
  backs,
  told,
}

/// Totals of many games. Everything is a sum, so tallies add up.
class Tally {
  final v = Float64List(Sum.values.length);

  /// Matches by length, in quarters of a minute.
  final minutes = Float64List(400);

  /// Rounds by number of loads.
  final loads = Float64List(64);

  /// Per round number: rounds played and rounds won by who opened.
  final byRound = Float64List(2 * 9);

  /// Per size of a load: how many, and how many times who was on the move when
  /// it came won the round.
  final bySize = Float64List(2 * 9);

  /// Per law: loads under it, candles lost under it, rounds that ended there,
  /// and times that who was on the move when it came won the round.
  final byLaw = Float64List(4 * Law.values.length);

  /// Per item: shells decided with it at hand, those where it was used, and
  /// times used in all. An item always used is no decision, and one never used
  /// is dead weight.
  final byItem = Float64List(3 * 16);

  double operator [](Sum s) => v[s.index];
  void add(Sum s, [num x = 1]) => v[s.index] += x;
  double rate(Sum a, Sum b) => this[a] / this[b];

  void merge(Tally o) {
    void sum(Float64List a, Float64List b) {
      for (var i = 0; i < a.length; i++) {
        a[i] += b[i];
      }
    }

    sum(v, o.v);
    sum(minutes, o.minutes);
    sum(loads, o.loads);
    sum(byRound, o.byRound);
    sum(bySize, o.bySize);
    sum(byLaw, o.byLaw);
    sum(byItem, o.byItem);
  }

  /// Length in minutes below which a share [q] of the matches ends.
  double quantile(double q) {
    var left = q * this[Sum.matches];
    for (var i = 0; i < minutes.length; i++) {
      left -= minutes[i];
      if (left <= 0) return (i + 1) / 4;
    }
    return minutes.length / 4;
  }
}

/// A decision counts as tense when the runner-up is this close to the best.
const _close = .06, _wide = .15;

class Arena {
  final Table table;
  final Random rng;
  final Tally tally = Tally();

  /// Judges how hard each decision was. Slow, so optional.
  final Solver? judge;

  /// How a tug ends, by person who used the rope.
  final List<Tug> tugs;

  /// Chance of winning a watch, by person who used it.
  final List<double> watches;
  Match m;

  /// Called after every load, before anyone acts.
  void Function(Match m, LoadInfo info)? onLoad;

  /// Called whenever a shell left the chamber and the round goes on.
  void Function(Match m)? onShell;

  Arena(this.table, this.rng, {this.judge, this.tugs = evenArms, this.watches = evenClocks})
    : m = table.build(rng);

  /// Plays a whole match; [bots] by seat. Returns the winner's seat.
  int match(List<Bot> bots, {int? first}) {
    // A new match owes nothing to who lost the last one.
    m = table.build(rng);
    final opener = first ?? rng.nextInt(2);
    var f = opener, secs = Pace.match;
    while (!m.matchOver) {
      final before = tally[Sum.roundSeconds];
      final r = min(m.round, 8);
      final w = round(bots, f);
      tally.byRound[r * 2]++;
      if (w == f) tally.byRound[r * 2 + 1]++;
      secs += tally[Sum.roundSeconds] - before + Pace.round;
      m.finishRound();
      f = m.nextStarter!;
    }
    tally
      ..add(Sum.matches)
      ..add(Sum.matchSeconds, secs);
    tally.minutes[min(secs ~/ 15, tally.minutes.length - 1)]++;
    if (m.matchWinner == opener) tally.add(Sum.matchFirst);
    return m.matchWinner;
  }

  /// Plays the current round of [m]. Returns the winner's seat.
  int round(List<Bot> bots, int first) {
    m.startRound(first: first);
    var loads = 0, actions = 0, acted = false, turns = 1, draws = 0, secs = 0.0;
    var lead = 0, candles = 0;
    Law? law;
    final movers = <(int size, int mover, Law? law)>[];
    final worst = [0, 0], think = Pace.think(table.mode);
    // Items the mover could use on the current shell, and those they did.
    var hand = -1, spent = 0;
    void settleLaw() {
      if (law case final l?) tally.byLaw[l.index * 4 + 1] += candles - m.lives[0] - m.lives[1];
    }

    while (!m.roundOver) {
      if (m.chamber.isEmpty) {
        settleLaw();
        final info = m.load();
        loads++;
        secs += Pace.load;
        law = info.law;
        candles = m.lives[0] + m.lives[1];
        if (law != null) {
          secs += Pace.law;
          tally.byLaw[law.index * 4]++;
        }
        for (final b in bots) {
          b.onLoad(info);
        }
        if (info.draw) {
          draws++;
          m.takeTurn(rng.nextInt(2));
        }
        movers.add((info.shown.length, m.turn, law));
        onLoad?.call(m, info);
      }
      if (m.canAccuse(1 - m.turn) && bots[1 - m.turn].accuses(m)) {
        m.accuse(1 - m.turn);
        tally.add(Sum.told);
        secs += Pace.word;
      }
      final me = m.turn;
      if (me != first) acted = true;
      final judge = this.judge, left = m.chamber.length;
      // With the order in sight the search reads both trays to the end: asking
      // about every move of a full one takes hours, and nothing there is a guess.
      if (judge != null && !bots[me].belief.common) _judge(judge, bots[me]);
      if (hand < 0) hand = _atHand();
      final a = bots[me].act(m);
      actions++;
      if (!Act.isShot(a)) {
        final i = Act.item(a).index;
        spent |= 1 << i;
        tally.byItem[i * 3 + 2]++;
      }
      if (Act.isShot(a)) {
        final ShotResult r;
        if (a == Act.timeout) {
          tally.add(Sum.timeouts);
          r = m.timeout();
        } else {
          r = m.shoot(a == Act.spin ? m.spin() : (a == Act.self ? me : 1 - me));
          if (m.law == Law.firme) {
            for (var p = 0; p < 2; p++) {
              if (rng.nextDouble() < flinchChance) m.flinch(p);
            }
          }
        }
        final target = r.target;
        secs += r.shell == Shell.live ? Pace.live : Pace.blank;
        for (final b in bots) {
          b.onShell(r.shell == Shell.live);
        }
        if (r.back case final back?) {
          tally.add(Sum.backs);
          secs += back.shell == Shell.live ? Pace.live : Pace.blank;
          for (final b in bots) {
            b.onShell(back.shell == Shell.live);
          }
        }
        tally.add(Sum.roundShots);
        if (target == me) {
          tally.add(Sum.selfShots);
          if (r.killed) tally.add(Sum.selfDeaths);
        } else {
          tally.add(Sum.rivalShots);
          if (r.shell == Shell.live) tally.add(Sum.rivalHits);
        }
        if (r.turnPassed) turns++;
        if (r.draw) {
          draws++;
          m.takeTurn(rng.nextInt(2));
        }
        if (!m.roundOver) onShell?.call(m);
      } else {
        final r = Act.apply(m, a);
        secs += Pace.use(r.item);
        switch (r.item) {
          case Item.magnifier || Item.blindfold:
            for (final (at, shell) in r.seen) {
              bots[me].onPeek(at - 1, shell == Shell.live);
            }
          case Item.pliers:
            for (final b in bots) {
              b.onShell(r.shell == Shell.live);
            }
            onShell?.call(m);
          case Item.coin:
            for (final b in bots) {
              b.onCoin();
            }
          case Item.sticks:
            // Nobody outguesses an equal: the sum is even half of the time.
            m.settleSticks(1, 1 + rng.nextInt(2));
            if (m.phase == MatchPhase.take) {
              if (m.items[1 - me].nonNulls.length > 1) secs += Pace.spoils;
              m.take(bots[me].spoils(m));
            }
          case Item.rope:
            tally.add(Sum.tugs);
            final tug = tugs[me], x = rng.nextDouble();
            final fired = m.settleRope(x < tug.won ? me : (x < tug.won + tug.lost ? 1 - me : null));
            if (fired == null) break;
            final live = fired.shell == Shell.live;
            secs += live ? Pace.live : Pace.blank;
            for (final b in bots) {
              b.onShell(live);
            }
            if (m.roundOver) {
              tally.add(Sum.tugDeaths);
            } else {
              onShell?.call(m);
            }
          case Item.watch:
            final won = rng.nextDouble() < watches[me];
            m.settleWatch(won == (me == 0) ? watchGoal : 0, won == (me == 0) ? 0 : watchGoal);
          case Item.drink || Item.saw || Item.cuffs || Item.saint:
        }
      }
      if (m.chamber.length < left) {
        for (var t = hand; t != 0; t &= t - 1) {
          final i = (t & -t).bitLength - 1;
          tally.byItem[i * 3]++;
          if (spent >> i & 1 == 1) tally.byItem[i * 3 + 1]++;
        }
        hand = -1;
        spent = 0;
      }
      final gap = m.lives[0] - m.lives[1];
      worst[0] = max(worst[0], -gap);
      worst[1] = max(worst[1], gap);
      if (gap.sign != 0 && gap.sign != lead) {
        if (lead != 0) tally.add(Sum.leadChanges);
        lead = gap.sign;
      }
      if (actions > 2000) throw StateError('A round never ended: $loads loads');
    }
    final w = m.roundWinner;
    settleLaw();
    if (law case final l?) tally.byLaw[l.index * 4 + 2]++;
    secs += actions * think + draws * Pace.draw;
    if (m.late) tally.add(Sum.lateRounds);
    tally
      ..add(Sum.rounds)
      ..add(Sum.roundSeconds, secs)
      ..add(Sum.roundLoads, loads)
      ..add(Sum.roundActions, actions)
      ..add(Sum.roundTurns, turns);
    tally.loads[min(loads, 63)]++;
    for (final (size, mover, law) in movers) {
      tally.bySize[size * 2]++;
      if (mover != w) continue;
      tally.bySize[size * 2 + 1]++;
      if (law != null) tally.byLaw[law.index * 4 + 3]++;
    }
    if (w == first) tally.add(Sum.roundFirst);
    if (!acted) tally.add(Sum.secondNeverActed);
    // A final blow always leaves a gap, so only what the winner overcame counts.
    if (worst[w] >= 1) tally.add(Sum.wonFrom1);
    if (worst[w] >= 2) tally.add(Sum.wonFrom2);
    return w;
  }

  final _moves = List.filled(32, 0);
  int _atHand() {
    var bits = 0;
    for (final a in _moves.take(Act.legal(m, _moves))) {
      if (!Act.isShot(a)) bits |= 1 << Act.item(a).index;
    }
    return bits;
  }

  void _judge(Solver s, Bot b) {
    tally.add(Sum.decisions);
    final all = s.options(m, b.belief);
    final gap = all.length < 2 ? 1.0 : all[0].$2 - all[1].$2;
    final p = b.belief.pLive;
    if ((p == 0 || p == 1) && all.length == 2) {
      tally.add(Sum.forced);
    } else if (gap >= _wide) {
      tally.add(Sum.obvious);
    } else if (gap < _close) {
      tally.add(Sum.tense);
    }
  }
}

/// Learns an [Eval] for [table] by self-play, starting from [weights].
///
/// Plays with a little noise so the bots also learn positions that good play
/// avoids, and moves each prediction towards who really won.
Float64List train(
  Table table,
  int rounds,
  int seed, {
  Float64List? weights,
  double rate = .02,
  double floor = .002,
  double noise = .05,
}) {
  final rng = Random(seed), eval = Eval(weights == null ? null : Float64List.fromList(weights));
  final solver = Solver(eval, 1, table.mode);
  final arena = Arena(table, rng);
  final bots = [_Learner(solver, rng, noise), _Learner(solver, rng, noise)];
  final seen = <(Int32List, int)>[];
  void note(Match m) => seen.add((eval.sample(m, bots[0].belief), m.turn));
  arena.onShell = note;
  final kinds = table.mode.rounds.length;
  for (var g = 0; g < rounds; g++) {
    seen.clear();
    arena.m.round = g % kinds;
    final first = rng.nextInt(2);
    final w = arena.round(bots, first);
    final r = rate + (floor - rate) * g / rounds;
    for (final (s, mover) in seen) {
      eval.learn(s, mover == w ? 1 : 0, r);
    }
    if (g % 8 == 7) solver.forget();
  }
  return eval.w;
}

/// [SearchBot] that sometimes picks a move at random.
class _Learner extends SearchBot {
  final Random rng;
  final double noise;
  final _moves = List.filled(32, 0);
  _Learner(super.solver, this.rng, this.noise);

  @override
  int act(Match m) => rng.nextDouble() < noise ? _moves[rng.nextInt(Act.legal(m, _moves))] : super.act(m);
}
