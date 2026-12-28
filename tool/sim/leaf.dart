import 'dart:math';

import 'package:chumbo/game/rules.dart';

import 'house.dart';

/// A leaf that is not on the wall, or not yet: whatever the day, its luck starts at [leaf].
class Proof extends Day {
  @override
  final int leaf;
  const Proof(this.leaf) : super(2000, 1, 1);
}

/// Two people who go down a leaf: how they answer the house, and whether they think before
/// they spend an item.
typedef Couple = ({String name, Pair Function(Cellar depth) pair, bool careful});

/// They read each other, some better than others, and differ in what they do about it: how
/// many times in a hundred it may dawn for each of them. The first ones are the ones the
/// goals of the leaf are about.
final readers = <(Couple, {num least, num most})>[
  ((name: 'lê 85%', pair: (d) => Pair.attentive(.85, depth: d), careful: true), least: 5, most: 16),
  ((name: 'lê 85%, itens ao acaso', pair: (d) => Pair.attentive(.85, depth: d), careful: false), least: 2, most: 18),
  ((name: 'lê 85%, cada vez uma', pair: (d) => Pair.attentive(.85, depth: d, byCandles: false), careful: true), least: 2, most: 18),
  ((name: 'lê 90%', pair: (d) => Pair.attentive(.9, depth: d), careful: true), least: 14, most: 36),
  ((name: 'lê 95%', pair: (d) => Pair.attentive(.95, depth: d), careful: true), least: 33, most: 75),
];

/// They never misread each other, with either way of saying who comes first.
final sure = <Couple>[
  (name: 'lê 100%', pair: (d) => Pair.attentive(1, depth: d), careful: true),
  (name: 'lê 100%, cada vez uma', pair: (d) => Pair.attentive(1, depth: d, byCandles: false), careful: true),
];

/// They agreed on something at the door and never look up again: what people come up with,
/// and the best there is. On the same leaf they get to the same step every time.
final blind = <Couple>[
  for (final pair in [
    Pair.shield(0),
    Pair.fixed[3],
    Pair('entra quem vai atirar', (_, _) => 0, (_, _) => 1, byCandles: false),
    Pair.fixed[4],
    Pair('quem tem menos velas', (_, _) => 0, (_, _) => 1),
    Pair.fixed[5],
    Pair.best(.5),
  ])
    (name: pair.name, pair: (_) => pair, careful: true),
];

/// They leave it to the gun, which has made up its mind for the day: the same step, too.
final Couple lucky = (name: 'disputas na sorte', pair: (_) => Pair.lucky(), careful: true);

HousePlayers seat(Couple who, Random rng) => HousePlayers(HouseSolver.leaf(who.pair), rng, careful: who.careful);

/// Who plays a leaf before it is hung on the wall, and has the last word.
class Press {
  final Random rng;
  late final _readers = [for (final (who, least: _, most: _) in readers) seat(who, rng)];
  late final _sure = [for (final who in sure) seat(who, rng)], _blind = [for (final who in blind) seat(who, rng)];
  late final _lucky = seat(lucky, rng);
  Press(int seed) : rng = Random(seed);

  /// Nobody finds [leaf] impossible, and nobody gets it for free: whoever never misreads
  /// sees the sun, whoever never looks up does not go past the fourth step, and whoever
  /// leaves it to the gun gets to the third. It comes out the same every time.
  bool stands(int leaf) {
    final day = Proof(leaf);
    int steps(HousePlayers they, [int? first]) => they.play(day: day, first: first).mark!.steps;
    return _sure.every((they) => steps(they) == Cellar.values.length) && _blind.every((they) => max(steps(they, 0), steps(they, 1)) < 4) && steps(_lucky) > 1;
  }

  /// It [stands], and is as hard as a leaf has to be: half of the times, a pair who reads
  /// 85% ends at the fourth or at the fifth step, and it dawns for each of the [readers] as
  /// often as it says there.
  bool proves(int leaf) {
    if (!stands(leaf)) return false;
    final day = Proof(leaf);
    // A short trial, with some slack, spares the long one most of the times.
    for (final (games, slack) in const [(100, 4), (900, 0)]) {
      for (final (i, they) in _readers.indexed) {
        final (_, :least, :most) = readers[i];
        final t = HouseTally();
        for (var g = 0; g < games; g++) {
          they.play(day: day, tally: t);
        }
        final sun = 100 * t.won / games;
        if (sun < least - slack || sun > most + slack) return false;
        if (i == 0 && (100 * t.past(3) < 50 - slack || 100 * t.past(5) > 50 + slack)) return false;
      }
    }
    return true;
  }
}
