// ignore_for_file: avoid_print
import 'dart:math';

import 'package:chumbo/content/apelidos.dart';
import 'package:chumbo/content/fim.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';

/// How fast the stock of the gun fills up with tacks (`docs/TACHAS.md`):
///
///     dart run tool/sim/nicknames.dart [pairs] [matches]
///
/// Two people who shoot by the odds, more or less, and use what they have
/// without much thought, over many nights at every table.
void main(List<String> args) {
  final pairs = args.isEmpty ? 60 : int.parse(args[0]), matches = args.length < 2 ? 300 : int.parse(args[1]);
  final marks = [1, 3, 5, 10, 16, 22, 30, 50, 75, 100, 150, 200, 300, 500, 1000].where((n) => n <= matches).toList();
  final held = {for (final n in marks) n: <int>[]}, first = <String, List<int>>{}, gaps = <int>[];
  for (var k = 0; k < pairs; k++) {
    final rng = Random(k), have = <String>{};
    var last = 0;
    for (var n = 1; n <= matches; n++) {
      final before = have.length;
      for (final t in _night(rng, n, have)) {
        if (have.add(t)) (first[t] ??= []).add(n);
      }
      if (have.length > before) {
        if (n > 22 && n <= 100) gaps.add(n - last);
        last = n;
      }
      held[n]?.add(have.length);
    }
  }
  int at(List<int> l, double q) => (l..sort())[((l.length - 1) * q).round()];
  print('tachas de $totalDeApelidos, em $pairs duplas');
  for (final MapEntry(:key, :value) in held.entries) {
    print('${'$key'.padLeft(5)} partidas: ${at(value, .1)} a ${at(value, .9)}, no meio ${at(value, .5)}');
  }
  if (gaps.isNotEmpty) print('da 23 à 100, uma tacha nova a cada ${(gaps.reduce((a, b) => a + b) / gaps.length).toStringAsFixed(1)} partidas; a espera mais longa em 9 de 10 é ${at(gaps, .9)}');
  final all = [for (final l in apelidos.values) ...l]..sort((a, b) => (first[b]?.length ?? 0).compareTo(first[a]?.length ?? 0));
  for (final name in all) {
    final l = first[name] ?? [];
    print('${name.padRight(24)} ${raridadeDe(name)!.name.padRight(6)} ${(100 * l.length / pairs).toStringAsFixed(0).padLeft(3)}% das duplas${l.isEmpty ? '' : ', na partida ${at(l, .5)}'}');
  }
}

/// One match, and the nicknames people leave with.
List<String> _night(Random rng, int n, Set<String> have) {
  final gifts = {for (final g in Gift.values) if (g.after < n) g}, u = rng.nextDouble();
  final mode = gifts.contains(Gift.house) && u < .10
      ? GameMode.house
      : const [GameMode.classic, GameMode.classic, GameMode.classic, GameMode.quick, GameMode.quick, GameMode.quick, GameMode.chaos, GameMode.chaos, GameMode.bluff, GameMode.wager][rng.nextInt(10)];
  final m = Match(mode, rng: rng, gifts: gifts, lawful: gifts.contains(Gift.lawful) && rng.nextInt(4) == 0);
  _play(m, rng, [for (var p = 0; p < 2; p++) _Habit(rng)]);
  if (mode == GameMode.house) return [escolheApelido(titulosPara(0, m), have.contains).nome];
  final w = m.matchWinner, best = escolheApelido(titulosPara(w, m), have.contains);
  final other = escolheApelido([for (final t in titulosPara(1 - w, m)) if (t.nome != best.nome) t], have.contains);
  return [best.nome, other.nome];
}

class _Habit {
  final double spend, nerve, lie, trust, slow;
  _Habit(Random r) : spend = .3 + r.nextDouble() * .5, nerve = r.nextDouble() * .16, lie = .2 + r.nextDouble() * .5, trust = .35 + r.nextDouble() * .4, slow = 2.5 + r.nextDouble() * 5;
}

void _play(Match m, Random rng, List<_Habit> who) {
  int count() => rng.nextInt(12) == 0 ? 14000 : (7000 + (rng.nextDouble() + rng.nextDouble() + rng.nextDouble() - 1.5) * 1900).round();
  void think() => m.thought(Duration(milliseconds: (who[m.turn].slow * 1000 * exp((rng.nextDouble() + rng.nextDouble() - 1) * 1.7)).round()));
  while (!m.matchOver) {
    m.startRound(first: m.nextStarter ?? rng.nextInt(2));
    while (!m.roundOver) {
      switch (m.mode) {
        case GameMode.bluff:
          m.bluffBegin();
          if (rng.nextBool()) m.bluffToggle();
          if (rng.nextInt(60) == 0) {
            m.bluffMute();
            continue;
          }
          final truth = m.secretFor(m.turn)!, lies = rng.nextDouble() < who[m.turn].lie;
          m.bluffSay(lies ? (truth == Shell.live ? Shell.blank : Shell.live) : truth);
          m.bluffAnswer(face: rng.nextDouble() < who[m.turn].trust);
        case GameMode.wager:
          m
            ..load()
            ..wagerOpen()
            ..raise(1 + rng.nextInt(2));
          while (m.phase == MatchPhase.bid) {
            m.minBid > m.maxBid || rng.nextDouble() < .12 + .2 * m.bid ? m.doubt() : m.raise(m.minBid);
          }
          while (m.phase == MatchPhase.pull) {
            m.pull();
          }
          if (m.phase == MatchPhase.payback) m.payback();
        case GameMode.house when m.houseTurn:
          final shells = m.houseAsks(), right = shells.indexOf(Shell.blank), step = [rng.nextInt(9) == 0, rng.nextInt(9) == 0];
          if (right >= 0) step[right] = rng.nextInt(5) > 0;
          m.houseFront(step[0], step[1]);
        case GameMode.quick || GameMode.classic || GameMode.chaos || GameMode.house:
          if (m.chamber.isEmpty) {
            final l = m.load();
            if (l.draw) m.takeTurn(rng.nextInt(2));
          }
          if (!m.houseTurn) _move(m, rng, who[m.turn], think, count);
      }
    }
    m.finishRound();
  }
}

void _move(Match m, Random rng, _Habit h, void Function() think, int Function() count) {
  final me = m.turn, o = Match.other(me), reach = m.law == Law.trocada, from = reach ? o : me;
  if (m.canAccuse(o) && rng.nextInt(14) == 0) {
    m.accuse(o);
    return;
  }
  think();
  final usable = [
    for (var i = 0; i < Match.slots; i++)
      if (m.items[from][i] case final it? when m.blocked(it, stolen: reach) == null) i,
  ];
  if (usable.isNotEmpty && rng.nextDouble() < h.spend) {
    m.use(from, usable[rng.nextInt(usable.length)]);
    if (m.phase == MatchPhase.sticks) m.settleSticks(1 + rng.nextInt(2), 1 + rng.nextInt(2));
    if (m.phase == MatchPhase.rope) m.settleRope(rng.nextInt(33) == 0 ? null : rng.nextInt(2));
    if (m.phase == MatchPhase.watch) m.settleWatch(count(), count());
    if (m.phase == MatchPhase.take) {
      final his = [for (var i = 0; i < Match.slots; i++) if (m.items[Match.other(m.turn)][i] != null) i];
      m.take(his[rng.nextInt(his.length)]);
    }
    return;
  }
  final rival = m.mode == GameMode.house ? Match.house : o, live = m.odds;
  final ShotResult r;
  if (m.mode == GameMode.quick && rng.nextInt(16) == 0) {
    r = m.timeout();
  } else {
    final self = (live < .5) != (rng.nextDouble() < h.nerve + (live == .5 ? .5 : 0));
    r = m.shoot(m.law == Law.garrafa ? m.spin() : (self ? me : rival));
    if (m.law == Law.firme) {
      for (var p = 0; p < 2; p++) {
        if (rng.nextInt(8) == 0) m.flinch(p);
      }
    }
  }
  if (r.draw && rng.nextInt(10) > 0) m.takeTurn(rng.nextInt(2));
}
