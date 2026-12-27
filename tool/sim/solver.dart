import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/rules.dart';

import 'belief.dart';
import 'eval.dart';
import 'scratch.dart';

/// Moves as plain numbers, so the search never allocates.
abstract final class Act {
  static const self = 0, rival = 1;

  /// `garrafa`: let the gun choose.
  static const spin = 2;

  /// The fuse ran out. Never legal by choice.
  static const timeout = 3;
  static const _own = 4, _reach = 32;

  /// Use an own item, or one straight from the rival's tray (`trocada`).
  static int use(Item i) => _own + i.index;
  static int reach(Item i) => _reach + i.index;

  static bool isShot(int a) => a < _own;
  static Item item(int a) => Item.values[a >= _reach ? a - _reach : a - _own];

  /// Every legal move of the person on move, written to [out]. Copies of an
  /// item are one move.
  static int legal(Match m, List<int> out) {
    final me = m.turn, o = 1 - me, reaching = m.law == Law.trocada;
    var k = 0, seen = 0;
    if (m.law == Law.garrafa) {
      out[k++] = spin;
    } else {
      out[k++] = rival;
      out[k++] = self;
    }
    for (final it in m.items[reaching ? o : me]) {
      if (it == null || seen >> it.index & 1 == 1) continue;
      seen |= 1 << it.index;
      if (m.blocked(it, stolen: reaching) == null) out[k++] = reaching ? reach(it) : use(it);
    }
    return k;
  }

  /// Applies an item move to [m]. A duel still has to be settled.
  static ItemResult apply(Match m, int a) {
    final owner = a < _reach ? m.turn : 1 - m.turn;
    return m.use(owner, m.items[owner].indexOf(item(a)));
  }
}

/// How a tug ends for who used the rope: the chance that they win it, sending
/// the shell to the rival, and that they lose it. What is left is a broken rope.
typedef Tug = ({double won, double lost});

/// By person who uses the rope, from 10,000 contests of the real one: see section
/// 3 of `docs/ITENS_DUO.md`. The knot starts a little nearer to the rival, so
/// equals are not at 50%.
const evenArms = [(won: .52, lost: .45), (won: .52, lost: .45)];

/// Person 0 taps 5.5 times a second against 4.5, 6.5 against 4.5, and 6 against 3.
const quickArm = [(won: .69, lost: .27), (won: .35, lost: .62)];
const quickerArm = [(won: .87, lost: .10), (won: .16, lost: .80)];
const doubleArm = [(won: .985, lost: .008), (won: .02, lost: .97)];

/// Chance that who uses the watch counts better, by person: equals, and somebody
/// with a clock in their head.
const evenClocks = [.5, .5], steadyClock = [.65, .35];

/// Expectimax over beliefs: every sequence of items in the turn, every
/// outcome of the hidden shell, [depth] shells ahead, then [Eval].
///
/// Both sides are assumed to play the shared information. A peek is used in
/// full by its owner and dropped from the look-ahead once the turn passes.
final class Solver {
  final Eval eval;
  final int depth;

  /// How a tug ends, by person who used the rope.
  final List<Tug> tugs;

  /// Chance of winning a watch, by person who used it.
  final List<double> watches;
  static const _slots = 1 << 18;
  final _keys = Int64List(_slots);
  final _vals = Float64List(_slots);
  final _pool = <Scratch>[], _beliefs = <Belief>[], _moves = <List<int>>[];
  final _dice = ScriptedRandom();
  var nodes = 0;

  Solver(this.eval, this.depth, GameMode mode, {this.tugs = evenArms, this.watches = evenClocks}) {
    for (var i = 0; i < 64; i++) {
      _pool.add(Scratch(mode, _dice));
      _beliefs.add(Belief());
      _moves.add(List.filled(32, 0));
    }
    // `indenizacao` hands out random items; the search pictures a middling one.
    _dice.number = 5;
  }

  /// Must be called whenever the weights change.
  void forget() => _keys.fillRange(0, _slots, 0);

  /// Win chance of every legal move, best first.
  List<(int, double)> options(Match m, Belief b) {
    final root = _pool[0]..copyFrom(m);
    final moves = _moves[0];
    final k = Act.legal(root, moves);
    return [
      for (var i = 0; i < k; i++) (moves[i], _q(root, b, moves[i], depth, 1, _open)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
  }

  int best(Match m, Belief b) {
    final root = _pool[0]..copyFrom(m);
    return _best(root, b, depth, 1, _open).$1;
  }

  double valueOf(Match m, Belief b) => _best(_pool[0]..copyFrom(m), b, depth, 1, _open).$2;

  /// Slot of the item worth taking after the sticks were won.
  int spoils(Match m, Belief b) {
    final root = _pool[0]..copyFrom(m), his = root.items[1 - m.turn];
    var at = -1, v = -1.0;
    for (var i = 0; i < Match.slots; i++) {
      if (his[i] == null || his.indexOf(his[i]) < i) continue;
      final (c, cb) = _branch(root, b, 1);
      c.take(i);
      final q = _value(c, cb, depth, 2, _open);
      if (q > v) {
        v = q;
        at = i;
      }
    }
    return at;
  }

  /// `silencio`: whether who waits does better with the gun in their hands now.
  bool accuses(Match m, Belief b) {
    final me = 1 - m.turn;
    double worth(Match c, Belief cb) {
      final v = _best(c, cb, depth, 2, _open).$2;
      return c.turn == me ? v : 1 - v;
    }

    final (wait, theirs) = _branch(_pool[0]..copyFrom(m), b, 1);
    theirs.forgetPeeks();
    final waiting = worth(wait, theirs);
    final (tell, mine) = _branch(_pool[0]..copyFrom(m), b, 1);
    tell.accuse(me);
    if (tell.turn != me) mine.forgetPeeks();
    return worth(tell, mine) > waiting;
  }

  /// How far a turn has got. Each step only allows the next ones, which drops
  /// orderings that can never beat another and leaves every useful plan:
  /// spoils first, then reading and changing the chamber, cuffs, saw, shot.
  static const _open = 0, _reading = 1, _cuffed = 2, _sawed = 3;

  static bool _worth(Item it, Belief b, int phase) => switch (it) {
    Item.sticks => phase == _open,
    Item.saw => phase < _sawed && b.pLive > 0,
    Item.cuffs => phase < _cuffed,
    // Looking before flipping beats flipping before looking, and a flipped
    // shell is only worth firing.
    Item.magnifier => phase < _cuffed && !b.flipped && b.pLive > 0 && b.pLive < 1,
    Item.blindfold => phase < _cuffed && !b.flipped && b.hidden(_sight(b)),
    Item.coin || Item.pliers => phase < _cuffed && !b.flipped,
    // One more way to fire: it may follow anything.
    Item.rope => true,
    // Best before a plan is made: it says who plays next.
    Item.watch => phase < _cuffed,
    _ => phase < _cuffed,
  };

  /// Shells a blindfold would show now.
  static int _sight(Belief b) => min(blindfoldShells, b.n);

  (int, double) _best(Match m, Belief b, int d, int lvl, int phase) {
    final moves = _moves[lvl];
    final k = Act.legal(m, moves);
    // Healing at once is never worse than healing later: the rival may steal it.
    for (var i = 1; i < k; i++) {
      if (moves[i] == Act.use(Item.aspirin)) return (moves[i], _q(m, b, moves[i], d, lvl, phase));
    }
    var act = moves[0], v = -1.0;
    for (var i = 0; i < k; i++) {
      final a = moves[i];
      if (!Act.isShot(a) && !_worth(Act.item(a), b, phase)) continue;
      final q = _q(m, b, a, d, lvl, phase);
      if (q > v) {
        v = q;
        act = a;
      }
    }
    return (act, v);
  }

  double _value(Match m, Belief b, int d, int lvl, int phase) {
    final key = _key(m, b, d, phase), at = (key ^ key >>> 21 ^ key >>> 43) & (_slots - 1);
    if (_keys[at] == key) return _vals[at];
    nodes++;
    final v = _best(m, b, d, lvl, phase).$2;
    _keys[at] = key;
    _vals[at] = v;
    return v;
  }

  double _q(Match m, Belief b, int a, int d, int lvl, int phase) {
    final me = m.turn, read = max(phase, _reading);
    if (a == Act.spin) {
      return (_q(m, b, Act.self, d, lvl, phase) + _q(m, b, Act.rival, d, lvl, phase)) / 2;
    }
    if (Act.isShot(a)) {
      final target = a == Act.rival ? 1 - me : me, p = b.pLive;
      var v = 0.0;
      if (p > 0) v += p * _shot(m, b, target, true, d, lvl);
      if (p < 1) v += (1 - p) * _shot(m, b, target, false, d, lvl);
      return v;
    }
    final it = Act.item(a);
    switch (it) {
      case Item.magnifier || Item.blindfold:
        final n = it == Item.magnifier ? 1 : _sight(b);
        var v = 0.0;
        for (var order = 0; order < 1 << n; order++) {
          final (c, cb) = _branch(m, b, lvl);
          var w = 1.0;
          for (var i = 0; i < n && w > 0; i++) {
            final live = order >> i & 1 == 1, p = cb.liveAt(i);
            w *= live ? p : 1 - p;
            cb.see(i, live);
          }
          if (w == 0) continue;
          Act.apply(c, a);
          v += w * _value(c, cb, d, lvl + 1, read);
        }
        return v;
      case Item.pliers:
        final p = b.pLive;
        var v = 0.0;
        for (final live in const [true, false]) {
          final w = live ? p : 1 - p;
          if (w == 0) continue;
          final (c, cb) = _branch(m, b, lvl);
          c.chamber[0] = live ? Shell.live : Shell.blank;
          Act.apply(c, a);
          cb.remove(live);
          v += w * _after(c, cb, me, d, lvl);
        }
        return v;
      case Item.rope:
        final p = b.pLive, tug = tugs[me], fired = tug.won + tug.lost;
        var v = 0.0;
        // Who gets a blank makes no difference.
        if (p < 1) v += (1 - p) * fired * _tug(m, b, a, me, false, d, lvl);
        if (p > 0) {
          v += p * tug.won * _tug(m, b, a, me, true, d, lvl);
          v += p * tug.lost * _tug(m, b, a, 1 - me, true, d, lvl);
        }
        final (c, cb) = _branch(m, b, lvl);
        Act.apply(c, a);
        c.settleRope(null);
        return v + (1 - fired) * _value(c, cb, d, lvl + 1, phase);
      case Item.sticks:
        // Between equals the sum is even half of the time.
        final (c, cb) = _branch(m, b, lvl);
        Act.apply(c, a);
        c.settleSticks(1, 2);
        final lost = _value(c, cb, d, lvl + 1, phase), his = m.items[1 - me];
        var won = 0.0;
        for (var i = 0; i < Match.slots; i++) {
          if (his[i] == null || his.indexOf(his[i]) < i) continue;
          final (c, cb) = _branch(m, b, lvl);
          Act.apply(c, a);
          if (c.items[1 - me][i] == null) continue;
          c
            ..settleSticks(1, 1)
            ..take(i);
          won = max(won, _value(c, cb, d, lvl + 1, phase));
        }
        return (won + lost) / 2;
      case Item.watch:
        final won = watches[me];
        var v = 0.0;
        for (final (ms, p) in [(watchGoal, won), (0, 1 - won)]) {
          final (c, cb) = _branch(m, b, lvl);
          Act.apply(c, a);
          // Whoever counts seven seconds wins against a second and a bit.
          c.settleWatch(me == 0 ? ms : 1200, me == 0 ? 1200 : ms);
          v += p * _value(c, cb, d, lvl + 1, phase);
        }
        return v;
      case Item.coin:
        final (c, cb) = _branch(m, b, lvl);
        Act.apply(c, a);
        cb.flipped = !cb.flipped;
        return _value(c, cb, d, lvl + 1, read);
      case Item.saw || Item.cuffs:
        final (c, cb) = _branch(m, b, lvl);
        Act.apply(c, a);
        return _value(c, cb, d, lvl + 1, it == Item.saw ? _sawed : _cuffed);
      case Item.aspirin || Item.vest:
        final (c, cb) = _branch(m, b, lvl);
        Act.apply(c, a);
        return _value(c, cb, d, lvl + 1, phase);
    }
  }

  (Scratch, Belief) _branch(Match m, Belief b, int lvl) =>
      (_pool[lvl]..copyFrom(m), _beliefs[lvl]..copyFrom(b));

  double _shot(Match m, Belief b, int target, bool live, int d, int lvl) {
    final me = m.turn;
    if (live && target != me && m.law == Law.troco && b.n > 1) return _answered(m, b, d, lvl);
    final (c, cb) = _branch(m, b, lvl);
    c.chamber[0] = live ? Shell.live : Shell.blank;
    c.shoot(target);
    cb.remove(live);
    return _after(c, cb, me, d, lvl);
  }

  /// `troco`: a live shell at the rival, and the next one, whatever it is, back.
  double _answered(Match m, Belief b, int d, int lvl) {
    final me = m.turn;
    var v = 0.0;
    for (final live in const [true, false]) {
      final (c, cb) = _branch(m, b, lvl);
      cb.remove(true);
      final p = live ? cb.pLive : 1 - cb.pLive;
      if (p == 0) continue;
      c
        ..chamber[0] = Shell.live
        ..chamber[1] = live ? Shell.live : Shell.blank;
      if (c.shoot(1 - me).back != null) cb.remove(live);
      v += p * _after(c, cb, me, d, lvl);
    }
    return v;
  }

  /// Value for [me] of a tug that [winner] wins.
  double _tug(Match m, Belief b, int a, int winner, bool live, int d, int lvl) {
    final me = m.turn;
    final (c, cb) = _branch(m, b, lvl);
    c.chamber[0] = live ? Shell.live : Shell.blank;
    Act.apply(c, a);
    c.settleRope(winner);
    cb.remove(live);
    return _after(c, cb, me, d, lvl);
  }

  /// Value for [me] once a shell has left the chamber.
  double _after(Match c, Belief cb, int me, int d, int lvl) {
    if (c.roundOver) return c.roundWinner == me ? 1 : 0;
    if (!c.drawPending) return _next(c, cb, me, d, lvl);
    // `saque`: both are equally quick.
    c.drawPending = false;
    cb.forgetPeeks();
    c.turn = me;
    final mine = _next(c, cb, me, d, lvl);
    c.turn = 1 - me;
    return (mine + _next(c, cb, me, d, lvl)) / 2;
  }

  double _next(Match c, Belief cb, int me, int d, int lvl) {
    final mine = c.turn == me;
    if (!mine) cb.forgetPeeks();
    final double v;
    if (c.chamber.isNotEmpty && cb.knowsCurrent && mine) {
      v = _value(c, cb, d, lvl + 1, _open);
    } else if (c.chamber.isNotEmpty && cb.common && d > 0) {
      // `decor`: no surprises, so the rival's answer is worth reading too.
      v = _value(c, cb, d - 1, lvl + 1, _open);
    } else if (c.chamber.isNotEmpty && d > 1) {
      v = _value(c, cb, d - 1, lvl + 1, _open);
    } else {
      v = eval.value(c, cb);
    }
    return mine ? v : 1 - v;
  }

  static int _key(Match m, Belief b, int d, int phase) {
    var a = m.turn | m.lives[0] << 1 | m.lives[1] << 4 | m.maxLives << 7;
    if (m.cuffed[0]) a |= 1 << 10;
    if (m.cuffed[1]) a |= 1 << 11;
    if (m.immune[0]) a |= 1 << 12;
    if (m.immune[1]) a |= 1 << 13;
    if (m.sawed) a |= 1 << 14;
    a |= phase << 15 | (m.law == null ? 0 : 1 + m.law!.index) << 17 | min(m.loads, 15) << 21 | d << 25;
    if (m.vests[0]) a |= 1 << 28;
    if (m.vests[1]) a |= 1 << 29;
    if (m.accused[0]) a |= 1 << 30;
    if (m.accused[1]) a |= 1 << 31;
    final c =
        b.n |
        b.live << 4 |
        b.mask << 8 |
        b.bits << 16 |
        (b.flipped ? 1 << 24 : 0) |
        b.total << 25 |
        b.gone << 29 |
        (b.common ? 1 << 33 : 0);
    var k = a * 0x9E3779B97F4A7C15 ^ (c + 1) * 0x2545F4914F6CDD1D;
    k ^= k >>> 32;
    k += _hand(m.items[0]) * 0xD6E8FEB86659FD93 ^ (_hand(m.items[1]) + 1) * 0xA0761D6478BD642F;
    k ^= k >>> 31;
    k *= 0x6C8E9CF570932BD5;
    return (k ^ k >>> 29) | 1;
  }

  /// Copies of each item in three bits each: 33 in all.
  static int _hand(List<Item?> tray) {
    var h = 0;
    for (final it in tray) {
      if (it != null) h += 1 << 3 * it.index;
    }
    return h;
  }
}
