import 'dart:math';

import 'package:chumbo/game/rules.dart';

import 'belief.dart';
import 'solver.dart';

/// A seat at the simulated table. It only learns what a person in that seat
/// would see; [act] receives the match but must never read the chamber order.
abstract class Bot {
  final belief = Belief();

  /// The table loaded the gun. Sees what the law lets everybody see.
  void onLoad(LoadInfo info) {
    if (info.hidden) {
      belief.loadedDark(info.shown.length);
    } else if (info.ordered) {
      belief.loadedInOrder([for (final s in info.shown) s == Shell.live]);
    } else {
      belief.loaded(info.live, info.shown.length);
    }
  }

  /// A shell left the chamber in plain sight, fired or ejected.
  void onShell(bool live) => belief.remove(live);

  void onCoin() => belief.flipped = !belief.flipped;

  /// A private peek, [position] counted from 0.
  void onPeek(int position, bool live) => belief.see(position, live);

  int act(Match m);

  /// Slot of the rival's item to take after winning the sticks.
  int spoils(Match m);

  /// `silencio`: whether to tell on the other person now, while waiting. Nobody
  /// checks it, so whoever plays to win tells when the turn is worth it.
  bool accuses(Match m);
}

/// Any legal move. The floor every other policy must beat.
class RandomBot extends Bot {
  final Random rng;
  final _moves = List.filled(32, 0);
  RandomBot(this.rng);

  @override
  int act(Match m) => _moves[rng.nextInt(Act.legal(m, _moves))];

  @override
  int spoils(Match m) {
    final his = m.items[1 - m.turn];
    var at = rng.nextInt(Match.slots);
    while (his[at] == null) {
      at = (at + 1) % Match.slots;
    }
    return at;
  }

  @override
  bool accuses(Match m) => rng.nextInt(6) == 0;
}

/// Counts shells and follows fixed rules of thumb, without looking ahead.
class GreedyBot extends Bot {
  final _moves = List.filled(32, 0);

  @override
  int act(Match m) {
    final k = Act.legal(m, _moves), me = m.turn, p = belief.pLive;
    int? find(Item it) {
      for (var i = 0; i < k; i++) {
        if (!Act.isShot(_moves[i]) && Act.item(_moves[i]) == it) return _moves[i];
      }
      return null;
    }

    final free = find(Item.aspirin) ?? find(Item.vest) ?? find(Item.sticks) ?? find(Item.watch);
    if (free != null) return free;
    if (m.law == Law.garrafa) return Act.spin;
    if (p > 0 && p < 1 && !belief.flipped) {
      final peek = find(Item.magnifier) ?? find(Item.blindfold);
      if (peek != null) return peek;
    }
    if (p < .5) return (p < .35 ? find(Item.coin) : null) ?? Act.self;
    if (p > .5) {
      final cuffs = m.chamber.length > 1 ? find(Item.cuffs) : null;
      if (cuffs != null) return cuffs;
      return (m.lives[1 - me] > 1 ? find(Item.saw) : null) ?? Act.rival;
    }
    return find(Item.pliers) ?? find(Item.rope) ?? Act.rival;
  }

  @override
  bool accuses(Match m) => belief.pLive >= .5;

  /// What everybody wants, best first.
  static const _wanted = [Item.aspirin, Item.vest, Item.cuffs, Item.saw, Item.magnifier, Item.blindfold];

  @override
  int spoils(Match m) {
    final his = m.items[1 - m.turn];
    for (final it in _wanted) {
      if (his.contains(it)) return his.indexOf(it);
    }
    return his.indexWhere((e) => e != null);
  }
}

/// Best line found by the [Solver] for what the seat knows.
class SearchBot extends Bot {
  final Solver solver;
  SearchBot(this.solver);

  @override
  int act(Match m) => solver.best(m, belief);

  @override
  int spoils(Match m) => solver.spoils(m, belief);

  @override
  bool accuses(Match m) => solver.accuses(m, belief);
}

/// Plays like a careful person: the same instincts as [SearchBot], but loses
/// count now and then, dislikes pointing the gun at itself, often settles for
/// a move that merely feels right and, with a clock, sometimes freezes.
class HumanBot extends Bot {
  final Solver solver;
  final Random rng;

  /// Chance of misremembering one shell after each shot.
  final double slip;

  /// How far below the best a move may be and still tempt, in win chance.
  final double haste;

  /// Extra win chance needed before shooting oneself.
  final double fear;
  HumanBot(this.solver, this.rng, {this.slip = .1, this.haste = .05, this.fear = .04});

  final _memory = Belief();

  /// Chance of freezing until the fuse ends, by its length in seconds.
  static double freeze(int seconds) => switch (seconds) {
    0 => 0,
    <= 4 => .08,
    5 => .05,
    6 => .035,
    _ => .02,
  };

  @override
  void onLoad(LoadInfo info) {
    super.onLoad(info);
    _memory.copyFrom(belief);
    if (!info.ordered) return;
    // Nobody keeps eight shells in their head for long.
    for (var i = 0; i < info.shown.length; i++) {
      if (rng.nextDouble() < .06 * i) _memory.mask &= ~(1 << i);
    }
    _memory
      ..bits &= _memory.mask
      ..common = false;
  }

  @override
  void onShell(bool live) {
    super.onShell(live);
    _memory.remove(live);
    if (_memory.total == 0 && rng.nextDouble() < slip) _memory.live += rng.nextBool() ? 1 : -1;
    _sane();
  }

  @override
  void onCoin() {
    super.onCoin();
    _memory.flipped = !_memory.flipped;
  }

  @override
  void onPeek(int position, bool live) {
    super.onPeek(position, live);
    _memory.see(position, live);
    _sane();
  }

  /// A wrong count never contradicts what was seen, nor the shells left.
  void _sane() {
    var known = 0, seen = 0;
    for (var i = 0; i < _memory.n; i++) {
      if (_memory.mask >> i & 1 == 0) continue;
      seen++;
      known += _memory.bits >> i & 1;
    }
    _memory.live = _memory.live.clamp(known, known + _memory.n - seen);
  }

  @override
  int act(Match m) {
    if (rng.nextDouble() < freeze(m.fuseSeconds)) return Act.timeout;
    final all = solver.options(m, _memory);
    var total = 0.0;
    final weights = [
      for (final (a, v) in all) exp((v - (a == Act.self ? fear : 0) - all.first.$2) / haste),
    ];
    for (final w in weights) {
      total += w;
    }
    var r = rng.nextDouble() * total;
    for (var i = 0; i < all.length; i++) {
      r -= weights[i];
      if (r <= 0) return all[i].$1;
    }
    return all.first.$1;
  }

  @override
  int spoils(Match m) => solver.spoils(m, _memory);

  /// Most people only tell when the other did talk: once in a while.
  @override
  bool accuses(Match m) => rng.nextInt(8) == 0;
}
