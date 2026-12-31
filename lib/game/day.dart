/// The descent of the day (`docs/FOLHINHA.md`): one leaf of the calendar, and the same
/// luck for everybody who tears it.
library;

import 'dart:math' show Random;

import 'cellar.dart';
import 'leaves.dart';

/// What of a day is drawn on its own. The third question of a step is the same for every
/// pair, however many loads each of them needed to get there, and however many times
/// somebody let go too soon: what the house asks [again] has a luck of its own.
enum DayLuck { load, items, question, again }

/// A day of the calendar, as it is where the phone is.
class Day implements Comparable<Day> {
  final int year, month, day;
  const Day(this.year, this.month, this.day);
  factory Day.of(DateTime t) => Day(t.year, t.month, t.day);
  factory Day.today() => Day.of(DateTime.now());

  /// The day that [toString] wrote, and nothing else: there is no 31st of February.
  static Day? read(Object? s) {
    final t = s is String ? DateTime.tryParse('${s}T12:00:00Z') : null;
    if (t == null || t.year < 2000 || t.year > 2200) return null;
    final day = Day.of(t);
    return '$day' == s ? day : null;
  }

  /// Days since the first of 2000, which was a Saturday.
  int get number => DateTime.utc(year, month, day).difference(DateTime.utc(2000)).inDays;

  /// 1 is Monday, as in [DateTime].
  int get weekday => DateTime.utc(year, month, day).weekday;

  Day operator +(int days) => Day.of(DateTime.utc(year, month, day + days));

  /// Which of [dayLeaves] hangs on the wall that day. After the last one, the first again.
  int get leaf => dayLeaves[number % dayLeaves.length];

  /// The luck of the [n]th [what] at [step], from 0. Up to a thousand of each, no two of a
  /// day begin at the same place.
  Dice dice(DayLuck what, Cellar step, int n) => Dice(leaf * 100003 + step.index * 4099 + what.index * 1021 + n);

  @override
  int compareTo(Day other) => number - other.number;
  @override
  bool operator ==(Object other) => other is Day && other.number == number;
  @override
  int get hashCode => number;
  @override
  String toString() => '$year-${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}';
}

/// Luck that is the same on every phone, in every version of the language and in a
/// browser, which `Random(seed)` does not promise. Every product stays under 2^53.
class Dice implements Random {
  int _state;
  Dice(int seed) : _state = seed & 0xFFFFFFFF {
    // Two seeds next to each other have nothing in common after this.
    _next();
    _next();
  }

  static int _times(int a, int b) => ((((a >>> 16) * b) & 0xFFFF) * 0x10000 + (a & 0xFFFF) * b) & 0xFFFFFFFF;

  int _next() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _times(t ^ (t >>> 15), t | 1);
    t = (t ^ (t + _times(t ^ (t >>> 7), t | 61))) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  @override
  int nextInt(int max) => (nextDouble() * max).floor();
  @override
  double nextDouble() => _next() / 4294967296;
  @override
  bool nextBool() => _next() < 0x80000000;

  /// What `shuffle` does, which does not promise to do it the same way forever.
  void mix<T>(List<T> cards) {
    for (var i = cards.length - 1; i > 0; i--) {
      final j = nextInt(i + 1), card = cards[i];
      cards[i] = cards[j];
      cards[j] = card;
    }
  }
}

/// The calendar on the wall for two people: the leaf of [day], still on it. With so many matches
/// to [wait], there is a seal on it, until the letter that brings it.
typedef Hanging = ({Day day, int? wait});

/// How far a pair got on the leaf of [day]. Written down from the first step on, so
/// that leaving in the middle does not give the day back.
class DayMark {
  final Day day;

  /// Steps they beat, 0 to 8, and the blue flames they put out on the way.
  final int steps, flames;

  /// Questions of the house, and times the right person stepped in front.
  final int asked, inTune;
  const DayMark(this.day, {this.steps = 0, this.flames = 0, this.asked = 0, this.inTune = 0});

  /// They beat the last one, and saw the sun.
  bool get dawn => steps >= Cellar.values.length;

  /// The step they were at when it ended.
  Cellar get at => Cellar.values[dawn ? Cellar.values.length - 1 : steps];

  /// What [toJson] wrote, as far as it can be read. A leaf that was torn stays torn, and
  /// more than there can be of anything is junk, and not the most there can be.
  static DayMark? read(Object? j) {
    if (j is! List || j.isEmpty) return null;
    int n(int i, int most) => switch (j.elementAtOrNull(i)) {
      final num x when x > 0 && x <= most => x.toInt(),
      _ => 0,
    };
    final day = Day.read(j[0]), asked = n(3, 999);
    return day == null ? null : DayMark(day, steps: n(1, Cellar.values.length), flames: n(2, 999), asked: asked, inTune: n(4, asked));
  }

  List<Object> toJson() => ['$day', steps, flames, asked, inTune];
}
