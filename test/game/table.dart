import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';

const C = Shell.live, V = Shell.blank;

/// Every letter open.
final all = {...Gift.values};

/// A round about to be played, with [shells] in the gun in this order.
Match table(
  GameMode mode,
  List<Shell> shells, {
  Law? law,
  List<Item> mine = const [],
  List<Item> his = const [],
  int seed = 1,
  Set<Gift> gifts = const {},
  Cellar depth = Cellar.door,
}) {
  final m = Match(mode, rng: Random(seed), gifts: gifts, depth: depth)..startRound(first: 0);
  m
    ..loads = 1
    ..law = law
    ..chamber.addAll(shells);
  m.items[0].setAll(0, mine);
  m.items[1].setAll(0, his);
  return m;
}

int held(Match m, int p) => m.items[p].nonNulls.length;

/// Ends the duel at hand, if there is one, in any way it may end. Returns the
/// items the house paid for it.
int settle(Match m, Random rng) {
  if (m.phase == MatchPhase.sticks) m.settleSticks(rng.nextInt(3), rng.nextInt(3));
  if (m.phase == MatchPhase.rope) return m.settleRope([0, 1, null][rng.nextInt(3)])?.dealt.length ?? 0;
  if (m.phase == MatchPhase.watch) m.settleWatch(_count(rng), _count(rng));
  if (m.phase != MatchPhase.take) return 0;
  final his = m.items[Match.other(m.turn)];
  final full = [
    for (var i = 0; i < Match.slots; i++)
      if (his[i] != null) i,
  ];
  m.take(rng.nextBool() ? null : full[rng.nextInt(full.length)]);
  return 0;
}

/// When somebody lets go of the watch, or null if they never do.
int? _count(Random rng) => rng.nextInt(8) == 0 ? null : rng.nextInt(watchLimit);

/// Plays one random but legal move, laws included.
void randomMove(Match m, Random rng) {
  final me = m.turn, o = Match.other(me), reach = m.law == Law.trocada;
  if (m.canAccuse(o) && rng.nextInt(6) == 0) {
    m.accuse(o);
    return;
  }
  final from = reach ? o : me;
  final usable = [
    for (var i = 0; i < Match.slots; i++)
      if (m.items[from][i] case final it? when m.blocked(it, stolen: reach) == null) i,
  ];
  if (usable.isNotEmpty && rng.nextBool()) {
    final before = held(m, 0) + held(m, 1), cuffs = [...m.cuffed];
    final item = m.use(from, usable[rng.nextInt(usable.length)]).item;
    final paid = settle(m, rng);
    if (held(m, 0) + held(m, 1) != before - 1 + paid) throw StateError('${item.name} cost more than itself');
    if (item.duo && item != Item.watch && '${m.cuffed}' != '$cuffs') throw StateError('${item.name} touched the cuffs');
    if (m.turn != me) throw StateError('${item.name} moved the turn');
    return;
  }
  final ShotResult r;
  if (rng.nextInt(20) == 0) {
    r = m.timeout();
  } else {
    final rival = m.mode == GameMode.house ? Match.house : o;
    r = m.shoot(m.law == Law.garrafa ? m.spin() : (rng.nextBool() ? me : rival));
    if (m.law == Law.firme) {
      for (var p = 0; p < 2; p++) {
        if (rng.nextInt(6) == 0) m.flinch(p);
      }
    }
  }
  if (r.draw && rng.nextInt(10) > 0) m.takeTurn(rng.nextInt(2));
}

/// Plays a whole match at random and hands every state to [check].
void randomMatch(Match m, Random rng, void Function(Match m) check) {
  var steps = 0;
  void step() {
    if (++steps > 5000) throw StateError('stuck in ${m.mode}');
    check(m);
  }

  while (!m.matchOver) {
    m.startRound(first: m.nextStarter ?? rng.nextInt(2));
    while (!m.roundOver) {
      switch (m.mode) {
        case GameMode.bluff:
          m.bluffBegin();
          if (rng.nextBool()) m.bluffToggle();
          if (rng.nextInt(8) == 0 && m.items[m.turn][0] != null && m.blocked(Item.saw) == null) m.use(m.turn, 0);
          if (rng.nextInt(15) == 0) {
            m.bluffMute();
          } else {
            m.bluffSay(rng.nextBool() ? C : V);
            if (rng.nextInt(8) == 0 && m.items[m.turn][0] != null && m.blocked(Item.saw) == null) m.use(m.turn, 0);
            m.bluffAnswer(face: rng.nextInt(3) > 0);
          }
        case GameMode.wager:
          m
            ..load()
            ..wagerOpen()
            ..raise(1 + rng.nextInt(m.maxBid));
          while (m.phase == MatchPhase.bid) {
            m.minBid > m.maxBid || rng.nextBool() ? m.doubt() : m.raise(m.minBid + rng.nextInt(m.maxBid - m.bid));
          }
          while (m.phase == MatchPhase.pull) {
            m.pull();
            step();
          }
          if (m.phase == MatchPhase.payback) m.payback();
        case GameMode.house when m.houseTurn:
          m
            ..houseAsks()
            ..houseFront(rng.nextBool(), rng.nextBool());
        case GameMode.quick || GameMode.classic || GameMode.chaos || GameMode.house:
          if (m.chamber.isEmpty) {
            final l = m.load();
            if (l.draw) m.takeTurn(rng.nextInt(2));
          }
          if (!m.houseTurn) randomMove(m, rng);
      }
      step();
    }
    m.finishRound();
  }
}
