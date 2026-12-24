import 'dart:math';

import 'modes.dart';

/// What a [GameEvent] records.
enum Deed {
  /// A round began; `who` opens it.
  round,

  /// The gun was loaded, laws included.
  load,
  shot,

  /// `who` used an item. For sticks and rope, the outcome comes next.
  item,

  /// `who` used the sticks or the rope; `credit` won, nobody if the rope broke.
  /// The tug shot at `target`.
  sticks,
  rope,

  /// `who` won the sticks and took `item`.
  take,

  /// `bluff`: `who` paid for returning a blank, or for giving no word.
  fear,
  silence,

  /// `bluff`: `who` gave their word.
  word,

  /// `firme`: `who` let go of the mark.
  flinch,

  /// `who` took `amount` milliseconds to decide.
  thought,

  /// The round ended; `who` won it.
  end,
}

/// One line of the record of a match. Lines are only ever added.
final class GameEvent {
  final Deed deed;
  final int round, who;

  /// Candles of each person right after it.
  final int lives0, lives1;

  /// Person shot at.
  final int? target;
  final Shell? shell;
  final Item? item;

  /// Candles lost or won, or milliseconds.
  final int amount;

  /// Who made the other person lose those candles.
  final int? credit;

  /// Chance that this shot would end the round, as far as [target] knew.
  final double risk;

  /// The fuse ran out.
  final bool forced;

  /// `bluff`: the word was a lie, and the rival paid for it.
  final bool lied, stuck;

  /// Shown by each person in the `sticks`.
  final List<int>? fingers;

  const GameEvent(
    this.deed,
    this.who, {
    required this.round,
    required this.lives0,
    required this.lives1,
    this.target,
    this.shell,
    this.item,
    this.amount = 0,
    this.credit,
    this.risk = 0,
    this.forced = false,
    this.lied = false,
    this.stuck = false,
    this.fingers,
  });

  Map<String, Object> toJson() => {
    'd': deed.name,
    'r': round,
    'w': who,
    'l': [lives0, lives1],
    't': ?target,
    's': ?shell?.name,
    'i': ?item?.name,
    if (amount != 0) 'n': amount,
    'c': ?credit,
    if (risk != 0) 'p': risk,
    if (forced) 'f': 1,
    if (lied) 'x': stuck ? 2 : 1,
    'h': ?fingers,
  };

  factory GameEvent.fromJson(Map<String, dynamic> j) => GameEvent(
    Deed.values.byName(j['d'] as String),
    j['w'] as int,
    round: j['r'] as int,
    lives0: (j['l'] as List)[0] as int,
    lives1: (j['l'] as List)[1] as int,
    target: j['t'] as int?,
    shell: j['s'] == null ? null : Shell.values.byName(j['s'] as String),
    item: j['i'] == null ? null : Item.values.byName(j['i'] as String),
    amount: j['n'] as int? ?? 0,
    credit: j['c'] as int?,
    risk: (j['p'] as num? ?? 0).toDouble(),
    forced: j['f'] != null,
    lied: j['x'] != null,
    stuck: j['x'] == 2,
    fingers: (j['h'] as List?)?.cast<int>(),
  );
}

/// What one person did in a match.
class PersonStats {
  int shots = 0;

  /// Live shells fired at the rival, and at themselves.
  int hits = 0, selfHits = 0;

  /// Blanks fired at themselves by choice.
  int selfBlanks = 0;

  /// Candles the rival lost because of them: shots, tugs, fear, bids they
  /// doubted.
  int damage = 0;

  /// Sticks and tugs won, whoever started them.
  int duelsWon = 0;
  final items = <Item, int>{};

  /// Longest run of shots that went their way: live at the rival, blank at self.
  int bestStreak = 0;

  /// Rounds won after trailing by two candles or more, and the widest gap.
  int comebacks = 0, widestComeback = 0;

  /// Worst odds of losing the round to a shot that turned out blank, 0 to 1.
  double closestCall = 0;

  /// As told by the stage through `Match.thought`.
  Duration longestThought = Duration.zero;

  /// Times the fuse ran out on them.
  int timeouts = 0;

  /// `bluff`: lies told, and lies the rival paid for.
  int lies = 0, stuckLies = 0;

  int get itemsUsed => items.values.fold(0, (a, b) => a + b);

  /// A blank came out when a live shell would have ended the round.
  void spared(double risk) => closestCall = max(closestCall, risk);

  Map<String, Object> toJson() => {
    'shots': shots,
    'hits': hits,
    'selfHits': selfHits,
    'selfBlanks': selfBlanks,
    'damage': damage,
    'duelsWon': duelsWon,
    'items': {for (final MapEntry(:key, :value) in items.entries) key.name: value},
    'bestStreak': bestStreak,
    'comebacks': comebacks,
    'widestComeback': widestComeback,
    'closestCall': closestCall,
    'longestThought': longestThought.inMilliseconds,
    'timeouts': timeouts,
    'lies': lies,
    'stuckLies': stuckLies,
  };
}

/// The numbers of a match, worked out from its record.
class MatchStats {
  /// By person, 0 and 1.
  final List<PersonStats> people;
  const MatchStats._(this.people);

  PersonStats operator [](int person) => people[person];

  factory MatchStats.of(Iterable<GameEvent> log) {
    final people = [PersonStats(), PersonStats()];
    final streak = [0, 0], gap = [0, 0];
    for (final e in log) {
      final me = people[e.who];
      if (e.deed == Deed.round) gap.fillRange(0, 2, 0);
      gap[0] = max(gap[0], e.lives1 - e.lives0);
      gap[1] = max(gap[1], e.lives0 - e.lives1);
      if (e.credit case final c?) people[c].damage += e.amount;
      switch (e.deed) {
        case Deed.shot:
          final self = e.target == e.who, live = e.shell == Shell.live;
          me.shots++;
          if (live) {
            self ? me.selfHits++ : me.hits++;
          } else {
            if (self && !e.forced) me.selfBlanks++;
            people[e.target!].spared(e.risk);
          }
          if (e.forced) me.timeouts++;
          streak[e.who] = live != self && !e.forced ? streak[e.who] + 1 : 0;
          me.bestStreak = max(me.bestStreak, streak[e.who]);
        case Deed.item:
          me.items.update(e.item!, (n) => n + 1, ifAbsent: () => 1);
        case Deed.sticks || Deed.rope:
          if (e.credit case final c?) people[c].duelsWon++;
          if (e.shell == Shell.blank) people[e.target!].spared(e.risk);
        case Deed.silence:
          me.timeouts++;
        case Deed.word:
          if (e.lied) me.lies++;
          if (e.stuck) me.stuckLies++;
        case Deed.thought:
          final t = Duration(milliseconds: e.amount);
          if (t > me.longestThought) me.longestThought = t;
        case Deed.end:
          me.widestComeback = max(me.widestComeback, gap[e.who]);
          if (gap[e.who] >= 2) me.comebacks++;
        case Deed.round || Deed.load || Deed.take || Deed.fear || Deed.flinch:
          break;
      }
    }
    return MatchStats._(people);
  }

  List<Object> toJson() => [for (final p in people) p.toJson()];
}
