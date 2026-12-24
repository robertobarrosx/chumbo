import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/rules.dart';

import 'belief.dart';

/// Learnt value of a table between two shots: the chance that the player on
/// move wins the round.
///
/// Every feature is an on/off switch, so the value is a plain sum of weights
/// (a logit). The weights come from self-play, fitted to who won in the end;
/// a rule change only needs a few seconds of retraining before bots that
/// understand the new rule can judge it.
final class Eval {
  static const _types = 16, _lv = 8;
  static const _chamber = 0;
  static const _lives = _chamber + 10 * 10 * 2;
  static const _own = _lives + _lv * _lv * _lv;
  static const _opp = _own + _types * 4;
  static const _ownOdds = _opp + _types * 4;
  static const _oppOdds = _ownOdds + _types * 8;
  static const _ownMe = _oppOdds + _types * 8;
  static const _ownRival = _ownMe + _types * 4;
  static const _oppMe = _ownRival + _types * 4;
  static const _oppRival = _oppMe + _types * 4;
  static const _gapOwn = _oppRival + _types * 4;
  static const _gapOpp = _gapOwn + _types * 4;
  static const _ownPair = _gapOpp + _types * 4;
  static const _oppPair = _ownPair + _types * _types;
  static const _duel = _oppPair + _types * _types;
  static const _pace = _duel + _moods * 5 * 5 * 10 * 10 * 2;
  static const _ownMood = _pace + 8 * 5 * 5;
  static const _oppMood = _ownMood + _types * _moods;
  static const _flags = _oppMood + _types * _moods;

  /// Who has a saint up, by kind of chamber and by candles.
  static const _saints = _flags + 4;

  /// Who wears cuffs on their own turn, and `silencio`: who may still tell.
  static const _held = _saints + 4 * 8 * 5 * 5, _words = _held + 8;
  static const size = _words + 4 * 8;

  /// No law, each of the twelve laws, and the small hours.
  static const _moods = 14, _small = _moods - 1;

  final Float64List w;
  final idx = Int32List(256);
  int len = 0;

  Eval([Float64List? w]) : w = w ?? Float64List(size);
  Eval.of(List<double> w) : w = Float64List.fromList(w);

  final _mine = Int32List(_types), _his = Int32List(_types);

  /// Fills [idx] with the switches that are on for the player on move.
  void features(Match m, Belief b) {
    final me = m.turn, o = 1 - me;
    final my = min(m.lives[me], 7), his = min(m.lives[o], 7);
    var k = 0;
    final live = b.liveGuess, blank = b.n - live;
    final chamber = (live * 10 + blank) * 2 + (m.cuffed[o] ? 1 : 0);
    idx[k++] = _chamber + chamber;
    final int my4 = min(my, 4), his4 = min(his, 4);
    // Once the chamber is empty its law is gone; only the hour still counts.
    final mood = m.late
        ? _small
        : (m.law == null || b.n == 0 ? 0 : 1 + m.law!.index);
    final pair = my4 * 5 + his4;
    idx[k++] = _duel + (mood * 25 + pair) * 200 + chamber;
    if (mood != 0) idx[k++] = _duel + pair * 200 + chamber;
    idx[k++] = _pace + min(m.loads, 7) * 25 + pair;
    idx[k++] = _lives + (min(m.maxLives, 7) * _lv + my) * _lv + his;
    final odds = _odds(live, blank);
    final myB = my4 - 1, hisB = his4 - 1;
    final myGap = min(m.maxLives - m.lives[me], 3), hisGap = min(m.maxLives - m.lives[o], 3);
    final a = _count(m.items[me], _mine), c = _count(m.items[o], _his);
    for (var t = a; t != 0; t &= t - 1) {
      final i = _bit(t), i4 = i * 4;
      idx[k++] = _own + i4 + min(_mine[i], 3);
      idx[k++] = _ownOdds + i * 8 + odds;
      idx[k++] = _ownMe + i4 + myB;
      idx[k++] = _ownRival + i4 + hisB;
      idx[k++] = _gapOwn + i4 + myGap;
      if (mood != 0) idx[k++] = _ownMood + i * _moods + mood;
      for (var u = t & (t - 1); u != 0; u &= u - 1) {
        idx[k++] = _ownPair + i * _types + _bit(u);
      }
    }
    for (var t = c; t != 0; t &= t - 1) {
      final i = _bit(t), i4 = i * 4;
      idx[k++] = _opp + i4 + min(_his[i], 3);
      idx[k++] = _oppOdds + i * 8 + odds;
      idx[k++] = _oppMe + i4 + myB;
      idx[k++] = _oppRival + i4 + hisB;
      idx[k++] = _gapOpp + i4 + hisGap;
      if (mood != 0) idx[k++] = _oppMood + i * _moods + mood;
      for (var u = t & (t - 1); u != 0; u &= u - 1) {
        idx[k++] = _oppPair + i * _types + _bit(u);
      }
    }
    if (m.immune[me]) idx[k++] = _flags;
    if (m.immune[o]) idx[k++] = _flags + 1;
    if (m.sawed) idx[k++] = _flags + 2;
    final up = (m.saints[me] ? 1 : 0) + (m.saints[o] ? 2 : 0);
    if (up != 0) idx[k++] = _saints + (up * 8 + odds) * 25 + pair;
    if (m.cuffed[me]) idx[k++] = _held + odds;
    if (m.law == Law.silencio && b.n > 0) {
      idx[k++] = _words + ((m.accused[me] ? 1 : 0) + (m.accused[o] ? 2 : 0)) * 8 + odds;
    }
    len = k;
  }

  /// Eight kinds of chamber, from empty to certainly live.
  static int _odds(int live, int blank) {
    if (live + blank == 0) return 0;
    if (live == 0) return 1;
    if (blank == 0) return live == 1 ? 2 : 3;
    final d = live - blank;
    return d < 0
        ? 4
        : d == 0
        ? (live == 1 ? 5 : 6)
        : 7;
  }

  static int _count(List<Item?> hand, Int32List into) {
    var bits = 0;
    into.fillRange(0, _types, 0);
    for (final it in hand) {
      if (it == null) continue;
      into[it.index]++;
      bits |= 1 << it.index;
    }
    return bits;
  }

  static int _bit(int v) => (v & -v).bitLength - 1;

  double _logit() {
    var s = 0.0;
    for (var i = 0; i < len; i++) {
      s += w[idx[i]];
    }
    return s;
  }

  static double sigmoid(double x) => 1 / (1 + exp(-x));

  double value(Match m, Belief b) {
    features(m, b);
    return sigmoid(_logit());
  }

  /// One gradient step towards [target] for a stored set of switches.
  double learn(Int32List sample, double target, double rate) {
    var s = 0.0;
    for (final i in sample) {
      s += w[i];
    }
    final p = sigmoid(s), step = rate * (target - p);
    for (final i in sample) {
      w[i] += step;
    }
    return p;
  }

  Int32List sample(Match m, Belief b) {
    features(m, b);
    return Int32List.fromList(Int32List.sublistView(idx, 0, len));
  }
}
