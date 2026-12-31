import 'dart:math';
import 'dart:ui' show Offset;

import '../game/rules.dart';
import 'clock_duel.dart';
import 'director.dart';
import 'layout.dart';
import 'rope_tug.dart';
import 'step_in.dart';
import 'sticks_duel.dart';
import 'sun_cord.dart';

/// Plays both seats through the same entry points as real fingers. Used by the
/// soak tests and by the demo build, never in a real match.
class Bot {
  final Director d;
  final Random rng;

  /// Lower is faster.
  final double pace;

  /// Chance of letting a fuse run out, or of a feint.
  final double folly;

  /// Chance that one of them misreads the other when the house asks.
  final double blur;
  Bot(this.d, {Random? rng, this.pace = 1, this.folly = .06, this.blur = .08}) : rng = rng ?? Random();

  double _wait = 1;
  bool _chance(double p) => rng.nextDouble() < p;

  void tick(double dt) {
    _wait -= dt;
    if (d.contest) return _duo(dt);
    _lift(0);
    _lift(1);
    if (d.staking case final v?) return _stake(v);
    if (_marks()) return;
    if (_wait > 0 || !d.open) return;
    _wait = (.35 + rng.nextDouble() * .7) * pace;
    if (_chance(folly * .3)) _wait += 12;
    final m = d.match, me = d.asked;
    if (d.holds[me] case final h?) {
      if (h.t > .3 && _chance(folly)) d.padUp(me);
      return;
    }
    // The waiting side presses for a move whenever it may.
    if (d.canClaim) return d.padDown(1 - me, 0);
    // Not everybody can keep quiet, and some of them say so.
    if (d.canTell && d.holds[1 - me] == null && _chance(folly)) d.padDown(1 - me, 0);
    switch (d.phase) {
      case Phase.turn:
        if (d.hasEye(me) && !d.seats[me].looked && !d.seats[me].eyeHeld) return d.eyeDown(me);
        if (d.seats[me].eyeHeld) return d.eyeUp(me);
        final together = m.mode == GameMode.house;
        final usable = [
          for (final owner in together ? const [0, 1] : [d.trayOwner])
            for (var i = 0; i < Match.slots; i++)
              if (m.items[owner][i] case final it? when m.blocked(it, stolen: owner != me) == null) (owner, i),
        ];
        final reads = together && d.seats[me].card == null ? 1 - me : me;
        if (d.seats[reads].card case final card?) return d.whyNot(me, card) == null ? d.useCard() : d.closeCard(reads);
        if (_chance(.12)) return _idle(1 - me);
        if (usable.isNotEmpty && _chance(.5)) {
          final (owner, slot) = usable[rng.nextInt(usable.length)];
          return d.tapItem(d.sideOf(owner), slot);
        }
        if (together) {
          // The two of them put together what each one knows, and nobody takes
          // a chance with their own candles.
          final next = [...d.knownBy(0), ...d.knownBy(1)].where((k) => k.$1 == 1).firstOrNull?.$2;
          return d.padDown(me, next == Shell.blank || next == null && !m.untold && m.odds == 0 ? 1 : 0);
        }
        d.padDown(me, m.odds < .42 && _chance(.8) ? 1 : 0);
      case Phase.take:
        if (d.seats[me].card != null) return d.useCard();
        final his = [for (final (i, it) in m.items[1 - me].indexed) if (it != null) i];
        d.tapItem(d.sideOf(1 - me), his[rng.nextInt(his.length)]);
      case Phase.word || Phase.answer:
        if (d.seats[me].eyeHeld) return d.eyeUp(me);
        if (d.seats[me].card case final card?) return d.whyNot(me, card) == null ? d.useCard() : d.closeCard(me);
        if (d.phase == Phase.word && _chance(.5)) return d.eyeDown(me);
        if (m.items[me][0] != null && !m.doubled && _chance(.12)) return d.tapItem(d.sideOf(me), 0);
        d.padDown(me, rng.nextInt(2));
      case Phase.eyes:
        for (final p in [0, 1]) {
          if (d.lookingAlone == null || d.lookingAlone == p) d.seats[p].eyeHeld ? d.eyeUp(p) : d.eyeDown(p);
        }
        _wait = .8;
      case Phase.bid:
        if (d.seats[me].eyeHeld) return d.eyeUp(me);
        final room = m.maxBid - m.bid;
        if (room > 0 && _chance(.4)) d.choose(me, m.bid + rng.nextInt(min(2, room)));
        d.padDown(me, m.bid > 0 && (room == 0 || _chance(.45)) ? 0 : 1);
      case Phase.pull:
        d.padDown(me, 1);
      case Phase.busy || Phase.contest || Phase.thumbs || Phase.over:
        break;
    }
  }

  /// Seconds until each side does something in a contest, and what they hold.
  final _due = [.5, .7];
  final _down = [<int>[], <int>[]];
  int _finger = 1000;
  bool _counting = false;
  Object? _at;

  /// Whether each of them means to step in, and when they let go if not.
  final _in = [false, false], _goes = [0.0, 0.0];

  /// Each of them sees one shell, their own in the mirror, and reads the other in a
  /// face, sometimes wrong. Whoever has the blank steps in, and between two alike
  /// the one who has more candles, or who plays next. Now and then a thumb leaves
  /// too soon.
  void _step(StepIn f, double dt) {
    for (final p in const [0, 1]) {
      if (f.state == StepState.invite) {
        if (f.held(p) || (_due[p] -= dt) > 0) continue;
        d.eyeDown(p);
        _due[p] = .6 + rng.nextDouble() * 1.2 * pace;
        final m = d.match, seen = d.knownBy(p).single.$2 == Shell.blank, read = (d.knownBy(1 - p).single.$2 == Shell.blank) != _chance(blur);
        final ahead = m.lives[p] == m.lives[1 - p] ? p == m.turn : m.lives[p] > m.lives[1 - p];
        _in[p] = seen == read ? ahead : (m.mirrored ? seen : read);
        _goes[p] = f.call + (_chance(folly) ? -1.2 : rng.nextDouble() * .4 - .15);
      } else if (f.state == StepState.asking && !_in[p] && f.held(p) && f.elapsed >= _goes[p]) {
        d.setup.tapToArm ? d.eyeDown(p) : d.eyeUp(p);
      }
    }
  }

  /// Each of them finds the cord when they find it, and pulls it down as somebody would who
  /// wants to see.
  void _pull(SunCord c, double dt) {
    if (!identical(_at, c)) {
      _at = c;
      for (final p in const [0, 1]) {
        _due[p] = SunCord.falls + .7 + rng.nextDouble() * 1.1 * pace;
        _down[p].clear();
      }
    }
    for (final p in const [0, 1]) {
      if ((_due[p] -= dt) > 0 || c.all(p)) continue;
      if (_down[p].isEmpty) _put(p, 1);
      d.fieldMove(_down[p].single, bigMark + Offset(rng.nextDouble() * 8, -_due[p] / .9 * SunCord.travel));
      if (c.all(p)) _lift(p);
    }
  }

  void _duo(double dt) {
    if (d.cord case final c?) return _pull(c, dt);
    if (d.front case final f?) return _step(f, dt);
    final Object at = (d.sticks ?? d.tug ?? d.blind ?? d.clock)!, stage = (d.sticks?.state, d.tug?.state, d.blind?.state);
    final counting = d.clock?.state == ClockState.counting;
    if (counting != _counting) {
      _counting = counting;
      // Seven, more or less. Some fall asleep over it, and some thumbs slip.
      for (final p in const [0, 1]) {
        _due[p] = !counting ? .4 + rng.nextDouble() : _chance(folly) ? (_chance(.5) ? 20 : .6) : 5.4 + rng.nextDouble() * 3.2;
      }
    }
    if (_at != at) {
      _at = at;
      _down[0].clear();
      _down[1].clear();
      for (final p in const [0, 1]) {
        // Now and then somebody does not play along.
        _due[p] = _chance(folly) ? 99 : .9 + rng.nextDouble() * 1.4 * pace;
      }
    }
    for (final p in const [0, 1]) {
      if ((_due[p] -= dt) > 0) continue;
      if (d.clock case final c?) {
        if (counting || c.state == ClockState.done) {
          _lift(p);
        } else if (_down[p].isEmpty) {
          _put(p, 1);
        }
      } else if (d.tug case final r? when r.state == RopeState.pull) {
        _lift(p);
        _put(p, 1);
        _due[p] = (.75 + rng.nextDouble() * .5) / 5.2;
      } else if (d.blind case final b?) {
        _due[p] = .1;
        final eye = d.seats[p];
        if (p != d.asked) {
          if (_down[p].isEmpty) _put(p, 1);
        } else if (b.dark && !eye.eyeHeld && b.seen == 0) {
          d.eyeDown(p);
        } else if (b.seen > 1.8) {
          d.eyeUp(p);
        }
      } else if (_down[p].isEmpty && stage != (SticksState.counting, null, null)) {
        _put(p, d.sticks == null ? 1 : 1 + rng.nextInt(2));
      }
    }
  }

  void _put(int p, int n) {
    for (var i = 0; i < n; i++) {
      final id = ++_finger;
      _down[p].add(id);
      d.fieldDown(p, id, bigMark + Offset((i * 2 - n + 1) * 75 + rng.nextDouble() * 30, rng.nextDouble() * 40), d.now());
    }
  }

  void _lift(int p) {
    for (final id in _down[p]) {
      d.fieldUp(id, d.now());
    }
    _down[p].clear();
  }

  /// What people do while they wait: read what they have, or rap on the table.
  void _idle(int p) {
    if (d.seats[p].card != null) return d.closeCard(p);
    final mine = [for (var i = 0; i < Match.slots; i++) if (d.match.items[p][i] != null) i];
    if (mine.isNotEmpty && _chance(.6)) return d.tapItem(d.sideOf(p), mine[rng.nextInt(mine.length)]);
    d.knock(p, seat(d.sideOf(p), Offset(360 + rng.nextDouble() * 280, 1330)));
  }

  /// Each one has a favourite, until somebody gives in. They always play for
  /// something: the last line is nothing at all.
  void _stake(StakeView v) {
    if (_wait > 0 || v.common != null) return;
    _wait = (.4 + rng.nextDouble() * .6) * pace;
    final p = rng.nextInt(2), theirs = v.picks[1 - p];
    d.pickStake(p, theirs != null && _chance(.5) ? theirs : rng.nextInt(v.options.length - 1));
  }

  /// Rests both thumbs on whatever marks are out; at a flash, lets go.
  bool _marks() {
    final marks = d.marks;
    if (marks == null) return false;
    final at = d.now(), q = d.draw;
    if (q != null && q.state.name == 'signal') {
      if (q.t < .16) return true;
      for (final p in [0, 1]) {
        if (marks.held(p) && (q.t > .3 || _chance(.2))) d.thumbUp(p, at);
      }
      return true;
    }
    if (_wait > 0 || q != null && q.state.name == 'falseStart') return true;
    for (final p in [0, 1]) {
      if (!marks.held(p) && marks == d.marks) d.thumbDown(p, at);
    }
    return true;
  }
}
