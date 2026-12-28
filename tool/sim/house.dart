import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';

import 'exact.dart';
import 'pace.dart';

/// How a question may come out: person 0 alone in front, person 1 alone, or not
/// one person. The chance of each, for the shells (blank, blank), (blank, live),
/// (live, blank) and (live, live) in this order: twelve numbers.
typedef Steps = List<double>;

/// How many times more often two people misread each other because of a rule of
/// the cellar, [Cellar.mirror] only in the questions it turns round. These three
/// change nothing else, and nobody has been timed down there: it is a guess, and
/// the only one in this file.
const misread = {Cellar.blink: 1.05, Cellar.mirror: 1.2, Cellar.hurry: 1.15};

/// How often somebody who gets their shell right [r] of the time at the door of
/// the cellar still does at [depth]. A [toll] of 0 forgets [misread], 2 squares it.
double reading(double r, Cellar depth, {bool mirrored = false, double toll = 1}) {
  var wrong = 1 - r;
  misread.forEach((rule, times) {
    if (depth.under(rule) && (mirrored || rule != Cellar.mirror)) wrong *= pow(times, toll);
  });
  return max(1 - wrong, min(r, .5));
}

/// How two people answer the house. Nobody sees the shell meant for them: they
/// see the other one, and may read their own on the face of who is seeing it.
///
/// Where it is the other way round (`Match.mirrored`), whoever steps in for a
/// live shell on the other side does it for a blank on their own, and the odds
/// come out the same: only how well they read may change.
class Pair {
  final String name;

  /// Every way of answering these two may choose from, in a plain question and
  /// in a mirrored one, and which one they take with [lead] in front. Null when
  /// they pick, each time, whatever is best.
  final List<List<Steps>> ways;
  final int Function(int lead)? pick;

  /// Who comes first: whoever has more candles, counting a vest as one, and
  /// who has just played between equals. If not, always who has just played.
  final bool byCandles;

  /// Contests are left to luck, and the house itself says who steps in.
  final bool lucky;
  const Pair._(this.name, this.ways, this.pick, {this.byCandles = true, this.lucky = false});

  /// [first] and [second] give the chance that who comes first, and the other
  /// person, step in: from their own shell, unseen, and from the one they see.
  factory Pair(
    String name,
    double Function(bool own, bool seen) first,
    double Function(bool own, bool seen) second, {
    bool byCandles = true,
  }) => Pair._(name, List.filled(2, _led(first, second)), (lead) => lead, byCandles: byCandles);

  static List<Steps> _led(double Function(bool own, bool seen) first, double Function(bool own, bool seen) second) => [
    for (final lead in const [0, 1])
      _apart([
        for (final p in const [0, 1])
          [for (var x = 0; x < 4; x++) (p == lead ? first : second)(_live(x, p), _live(x, 1 - p))],
      ]),
  ];

  /// What `Match.houseDraws` does: always one person, most times the right one.
  factory Pair.lucky() => Pair._('disputas na sorte', List.filled(2, [
    for (final lead in const [0, 1])
      [
        for (var x = 0; x < 4; x++) ...[
          for (final p in const [0, 1])
            _live(x, 0) == _live(x, 1) ? (p == lead ? 1 : 0) : (_live(x, p) ? 1 - houseLuck : houseLuck),
          0,
        ],
      ],
  ]), (lead) => lead, lucky: true);

  /// They read their own shell on the other face, and get it right [r] of the
  /// time at the door: see [reading]. With two equal shells, who comes first takes it.
  factory Pair.attentive(double r, {Cellar depth = Cellar.door, double toll = 1, bool byCandles = true}) => Pair._('atento, lê ${(r * 100).round()}%', [
    for (final mirrored in const [false, true]) _read(reading(r, depth, mirrored: mirrored, toll: toll)),
  ], (lead) => lead, byCandles: byCandles);

  /// Always the same person, whatever is on the table.
  factory Pair.shield(int p) => Pair._('sempre a mesma pessoa', List.filled(2, _led((_, _) => 1, (_, _) => 0)), (_) => p);

  static List<Steps> _read(double r) {
    double blank(bool own) => own ? 1 - r : r;
    return _led((own, seen) => seen ? 1 : blank(own), (own, seen) => seen ? blank(own) : 0);
  }

  static final fixed = [
    Pair('sempre os dois', (_, _) => 1, (_, _) => 1),
    Pair('nunca ninguém', (_, _) => 0, (_, _) => 0),
    Pair('na moeda', (_, _) => .5, (_, _) => .5),
    Pair('alternam', (_, _) => 1, (_, _) => 0, byCandles: false),
    Pair('quem tem mais velas', (_, _) => 1, (_, _) => 0),
    Pair('entro se o seu é cheio', (_, seen) => seen ? 1 : 0, (_, seen) => seen ? 1 : 0),
  ];

  /// The best there is for who gets their own shell right [r] of the time,
  /// everything agreed beforehand. At .5 it is the best without looking up: what they
  /// read is a coin, and nobody gains by tossing it instead of making up their mind.
  factory Pair.best(double r) {
    // What a person does by what they see and what they read: four bits.
    List<double> person(int p, int does) => [
      for (var x = 0; x < 4; x++)
        [
          for (final says in const [0, 1])
            (does >> ((_live(x, 1 - p) ? 2 : 0) + says) & 1) * (says == (_live(x, p) ? 1 : 0) ? r : 1 - r),
        ].reduce((a, b) => a + b),
    ];
    final does = r == .5 ? const [0, 3, 12, 15] : [for (var i = 0; i < 16; i++) i];
    return Pair._(r == .5 ? 'o melhor combinado' : 'o melhor possível, lendo ${(r * 100).round()}%', List.filled(2, [
      for (final a in does)
        for (final b in does) _apart([person(0, a), person(1, b)]),
    ]), null);
  }

  /// Both decide without knowing what the other one does: from the chance that
  /// each steps in, by pair of shells.
  static Steps _apart(List<List<double>> each) => [
    for (var x = 0; x < 4; x++)
      ...() {
        final a = each[0][x], b = each[1][x];
        return [a * (1 - b), b * (1 - a), a * b + (1 - a) * (1 - b)];
      }(),
  ];

  /// Whether the shell for [p] is live in the pair of shells [x].
  static bool _live(int x, int p) => x >> (1 - p) & 1 == 1;
}

/// What two people know of the gun, in numbered states: 0 is the empty one.
///
/// Whoever was told the count knows how many live shells are left. From
/// [Cellar.mute] on they only know how many shells there were and what came out
/// since, and a state is how likely each number of live ones is.
class Count {
  final bool told;

  /// Chance that the current shell is live, by state, and the state once it came
  /// out live or blank.
  final live = <double>[0];
  final ifLive = <int>[0], ifBlank = <int>[0];

  /// Chance of each state after the first load of a match, and after any other.
  late final Map<int, double> opening, later;
  final _index = <String, int>{};
  static final _loads = [for (final load in const [1, 2]) loadsOf(GameMode.house, load)], _both = <bool, Count>{};

  factory Count({required bool told}) => _both[told] ??= Count._(told);
  Count._(this.told) {
    Map<int, double> starts(Map<(int, int), double> loads) {
      final out = <int, double>{};
      loads.forEach((mix, p) => out.update(loaded(mix.$1, mix.$2), (x) => x + p, ifAbsent: () => p));
      return out;
    }

    opening = starts(_loads[0]);
    later = starts(_loads[1]);
  }

  /// The state right after a load of so many [live] and [blank] shells.
  int loaded(int live, int blank) {
    final n = live + blank;
    if (told) return _state([for (var k = 0; k <= n; k++) k == live ? 1 : 0]);
    final seen = [
      for (var k = 0; k <= n; k++) _loads.fold(0.0, (sum, loads) => sum + (loads[(k, n - k)] ?? 0)),
    ];
    final all = seen.reduce((a, b) => a + b);
    return _state([for (final p in seen) p / all]);
  }

  /// The state where [chance] tells how likely it is that so many are live.
  int _state(List<double> chance) {
    final n = chance.length - 1;
    if (n == 0) return 0;
    final key = chance.map((p) => p.toStringAsFixed(9)).join(' ');
    if (_index[key] case final known?) return known;
    final at = _index[key] = live.length;
    var p = 0.0;
    for (var k = 1; k <= n; k++) {
      p += chance[k] * k / n;
    }
    if (p < 1e-9) p = 0;
    if (p > 1 - 1e-9) p = 1;
    live.add(p);
    ifLive.add(0);
    ifBlank.add(0);
    if (p > 0) ifLive[at] = _state([for (var k = 0; k < n; k++) chance[k + 1] * (k + 1) / n / p]);
    if (p < 1) ifBlank[at] = _state([for (var k = 0; k < n; k++) chance[k] * (n - k) / n / (1 - p)]);
    return at;
  }
}

/// When two people tell each other what they see, and own up to it (`Match.houseHears`).
enum Talk { never, always, whenItPays }

/// What the rules say of a row of flames, the one [m] is at, and who is there.
class HouseRow {
  final Cellar depth;
  final int flames, candles, stake;
  final double live;
  final bool mirrors;
  final Count count;
  final Pair pair;

  /// How likely each way out of a question is, by mirror and way of answering, and by
  /// who leads for who has talked.
  late final odds = [
    for (final ways in pair.ways) [for (final way in ways) _oddsOf(way, live)],
  ];
  late final clear = [for (final way in Pair._read(1)) _oddsOf(way, live)];
  HouseRow(Match m, Pair Function(Cellar depth) who)
    : depth = m.depth,
      flames = m.rowFlames,
      candles = m.config.lives,
      stake = m.under(Cellar.greed) ? 2 : 1,
      live = m.drawer,
      mirrors = m.under(Cellar.mirror),
      count = Count(told: !m.untold),
      pair = who(m.depth);

  static Float64List _oddsOf(Steps way, double live) => Float64List.fromList([
    for (var i = 0; i < 12; i++) way[i] * [for (final p in const [0, 1]) Pair._live(i ~/ 3, p) ? live : 1 - live].reduce((a, b) => a * b),
  ]);
}

/// `house` without items, worked out in full for a [Pair] that shoots as well as
/// can be. A vest is part of the table, because the next shot takes it down.
class HouseSolver {
  final Talk talk;

  /// The rows of a match, first to last: two of them, or a step each down a leaf.
  final List<HouseRow> rows;
  final bool leaf;

  /// Chance of winning for each table, with every state of the gun. The place of
  /// the empty gun holds the average over the loads that may come.
  late final _value = Float64List(rows.length * _boards * _states);

  /// Way of answering, by table and state of the gun.
  late final _pick = Uint8List(rows.length * _boards * _states);

  /// Where the question leads from each table: for each pair of shells, person 0
  /// alone in front, person 1 alone, or not one person. Then the same for who
  /// has talked.
  late final _leads = Int32List(rows.length * _boards * 24);
  late final int _states = [for (final r in rows) r.count.live.length].reduce(max);

  // Flames that are owed count as flames of a row that has more than it should:
  // they are lit as soon as there is room.
  static const _most = 13, _boards = 2 * _most * 4 * 4 * 4 * 2, _lost = -1, _won = -2, _fresh = 1 << 16;

  HouseSolver(Pair pair, {Cellar depth = Cellar.door, Talk talk = Talk.never}) : this._(Match(GameMode.house, depth: depth), (_) => pair, talk);

  /// All the way down a leaf of the calendar: the same two people at each step, as they
  /// are there.
  HouseSolver.leaf(Pair Function(Cellar depth) pair, {Talk talk = Talk.never}) : this._(Match(GameMode.house, day: const Day(2026, 1, 1)), pair, talk);

  HouseSolver._(Match m, Pair Function(Cellar depth) pair, this.talk)
    : leaf = m.day != null,
      rows = [for (var r = 0; r < m.rows; r++) HouseRow(m..row = r, pair)] {
    // What comes after a row is worked out before it.
    for (final (row, it) in rows.indexed.toList().reversed) {
      final boards = [
        for (var odd = 0; odd < (it.mirrors ? 2 : 1); odd++)
          for (var f = 1; f < (talk == Talk.never ? it.flames + 1 : _most); f++)
            for (var a = 1; a <= it.candles; a++)
              for (var b = 1; b <= it.candles; b++)
                for (var s = 0; s < 4; s++)
                  for (final t in const [0, 1]) board(odd, row, f, a, b, s, t),
      ];
      for (final b in boards) {
        _lead(b);
      }
      final free = it.pair.pick == null;
      for (var lap = 0; lap < (free ? 12 : 1); lap++) {
        if (free && lap > 0) boards.forEach(_choose);
        for (var sweep = 0; sweep < 4000; sweep++) {
          var moved = 0.0;
          for (final b in boards) {
            moved = max(moved, _settle(b));
          }
          if (moved < 1e-9) break;
        }
      }
    }
  }

  static int board(int odd, int row, int f, int a, int b, int vests, int turn) =>
      (((((row * 2 + odd) * _most + f) * 4 + a) * 4 + b) * 4 + vests) * 2 + turn;

  static int of(Match m) => board(
    m.mirrored ? 1 : 0,
    m.row,
    min(_most - 1, m.flames + m.owedFlames),
    m.lives[0],
    m.lives[1],
    (m.vests[0] ? 1 : 0) | (m.vests[1] ? 2 : 0),
    m.turn,
  );

  /// Chance of winning a match, before the first load.
  double get opener => _mean(rows.first.count.opening, board(0, 0, rows.first.flames, rows.first.candles, rows.first.candles, 0, 0));

  double _mean(Map<int, double> loads, int b) {
    var sum = 0.0;
    loads.forEach((gun, p) => sum += p * _value[b * _states + gun]);
    return sum;
  }

  /// Chance of winning for who is on the move, with the gun at [gun].
  double turn(int b, int gun) => _value[b * _states + gun];

  /// The same, when the house is about to ask.
  double asked(int b, int gun) => switch (talk) {
    Talk.never => _ask(b, gun, _pick[b * _states + gun]),
    Talk.always => _told(b, gun),
    Talk.whenItPays => max(_ask(b, gun, _pick[b * _states + gun]), _told(b, gun)),
  };

  /// Whether they talk before they answer the house in [m].
  bool talks(Match m, int gun) {
    final b = of(m);
    return switch (talk) {
      Talk.never => false,
      Talk.always => true,
      Talk.whenItPays => _told(b, gun) > _ask(b, gun, _pick[b * _states + gun]),
    };
  }

  /// How the question may come out, now that the house asked in [m].
  Steps steps(Match m, int gun) {
    final b = of(m);
    return talks(m, gun) ? Pair._read(1)[_first(b)] : rows[m.row].pair.ways[m.mirrored ? 1 : 0][_pick[b * _states + gun]];
  }

  double _ask(int b, int gun, int way) {
    final (odd, row, _, _, _, _, _) = _read(b);
    return _sum(b * 24, gun, rows[row].odds[odd][way]);
  }

  double _told(int b, int gun) => _sum(b * 24 + 12, gun, rows[_read(b).$2].clear[_first(b)]);

  double _sum(int from, int gun, Float64List odds) {
    var sum = 0.0;
    for (var i = 0; i < 12; i++) {
      if (odds[i] == 0) continue;
      sum += odds[i] * switch (_leads[from + i]) {
        _lost => 0,
        _won => 1,
        final to => to & _fresh == 0 ? _value[to * _states + gun] : _value[(to ^ _fresh) * _states],
      };
    }
    return sum;
  }

  static (int odd, int row, int f, int a, int b, int vests, int turn) _read(int b) =>
      (b ~/ (128 * _most) & 1, b ~/ _boards, b ~/ 128 % _most, b ~/ 32 % 4, b ~/ 8 % 4, b ~/ 2 % 4, b & 1);

  /// Who comes first at [b]: see [Pair.byCandles].
  int _first(int b, {bool byCandles = true}) {
    final (_, _, _, c0, c1, up, t) = _read(b);
    final x = c0 + (up & 1), y = c1 + (up >> 1);
    return !byCandles || x == y ? 1 - t : (x > y ? 0 : 1);
  }

  void _lead(int b) {
    final (odd, row, f, c0, c1, up, t) = _read(b);
    final HouseRow(:mirrors, flames: full, :stake, :pair) = rows[row];
    final then = mirrors ? 1 - odd : 0;
    for (final talked in const [0, 1]) {
      for (var x = 0; x < 4; x++) {
        for (var how = 0; how < 3; how++) {
          final lives = [c0, c1];
          var vests = up, flames = f;
          for (final p in how == 2 ? const [0, 1] : [how]) {
            if (Pair._live(x, p) && vests >> p & 1 == 0) lives[p]--;
            vests &= ~(1 << p);
          }
          final int to;
          if (lives[0] == 0 || lives[1] == 0) {
            to = _lost;
          } else {
            how == 2 ? flames = max(f, min(full, f + stake)) : flames -= Pair._live(x, 1 - how) ? 1 : 0;
            to = after(then, row, flames, lives[0], lives[1], vests, t, owed: talked);
          }
          _leads[b * 24 + talked * 12 + x * 3 + how] = to;
        }
      }
    }
    if (pair.pick case final pick?) _pick.fillRange(b * _states, (b + 1) * _states, pick(_first(b, byCandles: pair.byCandles)));
  }

  /// The table after the flames went down to [f], and up again by what is [owed]:
  /// a row that ends clears the gun. Down a leaf, the next step starts the questions over,
  /// and the last one says how many candles there are.
  int after(int odd, int row, int f, int a, int b, int vests, int turn, {int owed = 0}) {
    if (f > 0) return board(odd, row, min(_most - 1, f + owed), a, b, vests, turn);
    if (row + 1 == rows.length) return _won;
    final HouseRow(:candles, :flames) = rows[row + 1];
    final same = candles == rows[row].candles;
    return board(leaf ? 0 : odd, row + 1, flames + owed, same ? a : candles, same ? b : candles, vests, turn) | _fresh;
  }

  /// Takes the best way of answering at [b], with every state of the gun.
  void _choose(int b) {
    final ways = rows[_read(b).$2].pair.ways.first.length;
    for (var gun = 0; gun < _states; gun++) {
      var top = -1.0;
      for (var way = 0; way < ways; way++) {
        final v = _ask(b, gun, way);
        if (v > top + 1e-12) {
          top = v;
          _pick[b * _states + gun] = way;
        }
      }
    }
  }

  /// One step towards the right values of [b]. Returns the widest change.
  double _settle(int b) {
    final (odd, row, f, c0, c1, up, t) = _read(b);
    final count = rows[row].count, won = after(odd, row, f - 1, c0, c1, up, 1 - t);
    final vest = up >> t & 1 == 1, mine = t == 0 ? c0 : c1;
    final hurt = vest
        ? board(odd, row, f, c0, c1, up & ~(1 << t), 1 - t)
        : (mine == 1 ? _lost : board(odd, row, f, t == 0 ? c0 - 1 : c0, t == 1 ? c1 - 1 : c1, up, 1 - t));
    var moved = 0.0;
    void put(int gun, double v) {
      moved = max(moved, (v - _value[b * _states + gun]).abs());
      _value[b * _states + gun] = v;
    }

    // The other person plays next, or the same one without the vest, which even
    // a blank knocks down.
    final next = b ^ 1, still = vest ? board(odd, row, f, c0, c1, up & ~(1 << t), t) : b;
    for (var gun = count.live.length - 1; gun > 0; gun--) {
      final p = count.live[gun], live = count.ifLive[gun], blank = count.ifBlank[gun];
      final hit = p == 0
          ? 0.0
          : switch (won) {
              _won => 1.0,
              final to when to & _fresh != 0 => _value[(to ^ _fresh) * _states],
              final to => asked(to, live),
            };
      final there = p * hit + (p == 1 ? 0 : (1 - p) * asked(next, blank));
      final here = (p == 0 || hurt == _lost ? 0 : p * asked(hurt, live)) + (p == 1 ? 0 : (1 - p) * _value[still * _states + blank]);
      put(gun, max(there, here).toDouble());
    }
    put(0, _mean(count.later, b));
    return moved;
  }
}

/// Two people of a [Pair] at the real table, items included.
///
/// They count out loud and share both trays, as the rules let them, and use an
/// item when it raises their chance: every way of spending what is there is
/// tried, and what comes after the turn is worth what [HouseSolver] says, plus
/// [worth] for each item kept.
class HousePlayers {
  final HouseSolver solver;
  final Random rng;

  /// What each of [kinds] adds while at hand, in log odds: `itens house` says.
  final List<double> worth;

  /// Without it, they spend items at random and never shoot themselves.
  final bool careful;
  final _known = <int, double>{};
  HousePlayers(this.solver, this.rng, {this.worth = const [.1, .63, .05, .22, .12, .28], this.careful = true});

  /// What the drawer of that table has.
  static const kinds = [Item.magnifier, Item.aspirin, Item.pliers, Item.saw, Item.coin, Item.vest];

  double _kept(double v, int items) {
    if (v <= 0 || v >= 1 || items == 0) return v;
    var odds = log(v / (1 - v));
    for (var i = 0; i < kinds.length; i++) {
      odds += worth[i] * (items >> i * 3 & 7);
    }
    return 1 / (1 + exp(-odds));
  }

  /// Chance of winning for who is on the move at [b] with the gun at [gun], a
  /// state of [Count]. The current shell is [seen] as it was loaded (null: nobody
  /// knows) and was turned over by coins if [turned]; [cut] is the barrel, [items]
  /// what both trays hold.
  double _turn(int b, int gun, bool? seen, bool turned, bool cut, int items) {
    if (gun == 0) return _kept(solver.turn(b, 0), items);
    final key = ((((b * 256 + gun) * 3 + (seen == null ? 0 : (seen ? 1 : 2))) * 2 + (turned ? 1 : 0)) * 2 + (cut ? 1 : 0) << 18) + items;
    return _known[key] ??= _options(b, gun, seen, turned, cut, items).fold(0.0, (top, o) => max(top, o.$2));
  }

  /// Every move, items by index in [kinds], and what it is worth.
  static const shootHouse = -1, shootSelf = -2;
  List<(int, double)> _options(int b, int gun, bool? seen, bool turned, bool cut, int items) {
    final (odd, row, f, c0, c1, up, t) = HouseSolver._read(b);
    final HouseRow(:count, :candles) = solver.rows[row];
    final p = seen == null ? count.live[gun] : (seen ? 1.0 : 0.0);

    /// Averages over what the current shell was loaded as, given what is then in
    /// the gun.
    double each(double Function(bool was, int left) then) =>
        (p == 0 ? 0 : p * then(true, count.ifLive[gun])) + (p == 1 ? 0 : (1 - p) * then(false, count.ifBlank[gun]));
    int table({int? flames, int? mine, int? vests, int? turn}) => solver.after(
      odd,
      row,
      flames ?? f,
      t == 0 ? mine ?? c0 : c0,
      t == 1 ? mine ?? c1 : c1,
      vests ?? up,
      turn ?? t,
    );
    final mine = t == 0 ? c0 : c1, vest = up >> t & 1 == 1, bare = up & ~(1 << t), hit = cut ? 2 : 1;
    final out = <(int, double)>[
      (
        shootHouse,
        each((was, left) {
          if (was == turned) return _kept(solver.asked(table(turn: 1 - t), left), items);
          return switch (table(flames: max(0, f - hit), turn: 1 - t)) {
            HouseSolver._won => 1,
            final to when to & HouseSolver._fresh != 0 => _kept(solver.turn(to ^ HouseSolver._fresh, 0), items),
            final to => _kept(solver.asked(to, left), items),
          };
        }),
      ),
      (
        shootSelf,
        each((was, left) {
          if (was == turned) return _turn(table(vests: bare), left, null, false, false, items);
          if (!vest && mine <= hit) return 0;
          return _kept(solver.asked(table(mine: vest ? mine : mine - hit, vests: bare, turn: 1 - t), left), items);
        }),
      ),
    ];
    for (final (i, it) in kinds.indexed) {
      if (items >> i * 3 & 7 == 0) continue;
      final left = items - (1 << i * 3);
      final double? v = switch (it) {
        Item.magnifier when seen == null && p > 0 && p < 1 =>
          p * _turn(b, gun, true, turned, cut, left) + (1 - p) * _turn(b, gun, false, turned, cut, left),
        Item.pliers => each((_, then) => _turn(b, then, null, false, cut, left)),
        Item.coin => _turn(b, gun, seen, !turned, cut, left),
        Item.saw when !cut => _turn(b, gun, seen, turned, true, left),
        Item.aspirin when mine < candles => _turn(table(mine: mine + 1), gun, seen, turned, cut, left),
        Item.vest when !vest => _turn(table(vests: up | 1 << t), gun, seen, turned, cut, left),
        _ => null,
      };
      if (v != null) out.add((i, v));
    }
    return out;
  }

  /// Plays a match against the real rules, or goes down the leaf of a [day], any day when
  /// it does not say which. [items]: false takes them all away. [first] begins, or either
  /// person. [onAnswer] is called once each question is settled, with what they know of the
  /// gun: they may still own up to having talked.
  Match play({bool items = true, Day? day, int? first, void Function(Match m)? onStart, void Function(Match m, int gun)? onAnswer, HouseTally? tally}) {
    if (solver.leaf) day ??= const Day(2026, 1, 1) + rng.nextInt(1 << 16);
    final m = Match(GameMode.house, rng: rng, record: false, gifts: const {Gift.vest}, depth: solver.rows.first.depth, day: day)..startRound(first: first ?? rng.nextInt(2));
    var gun = 0, secs = solver.leaf ? Pace.leaf : Pace.match, used = 0, moves = 0;
    bool? seen;
    var turned = false;
    while (!m.roundOver) {
      if (m.houseTurn) {
        final how = solver.steps(m, gun), told = solver.talks(m, gun), shells = m.houseAsks();
        final at = (shells[0] == Shell.live ? 6 : 0) + (shells[1] == Shell.live ? 3 : 0), luck = rng.nextDouble();
        final first = luck < how[at], second = !first && luck < how[at] + how[at + 1];
        final [a, b] = solver.rows[m.row].pair.lucky ? m.houseDraws() : [first || !second, second || !first];
        secs += Pace.front - (m.under(Cellar.hurry) ? Pace.hurried : 0);
        final r = m.houseFront(a, b);
        if (r.relit) gun = 0;
        if (r.relit && solver.leaf) secs += Pace.step;
        m.houseCollects();
        if (told && m.canTell) m.houseHears();
        if (!m.roundOver) onAnswer?.call(m, gun);
        continue;
      }
      if (m.chamber.isEmpty) {
        final info = m.load();
        (gun, seen, turned) = (solver.rows[m.row].count.loaded(info.live, info.blank), null, false);
        secs += Pace.load;
        if (!items) {
          for (final tray in m.items) {
            tray.fillRange(0, Match.slots, null);
          }
        }
        if (m.loads == 1) onStart?.call(m);
      }
      var hand = 0;
      for (final it in m.items.expand((tray) => tray).nonNulls) {
        hand += 1 << kinds.indexOf(it) * 3;
      }
      final options = _options(HouseSolver.of(m), gun, seen, turned, m.sawed, hand);
      var move = shootHouse;
      if (careful) {
        move = options.reduce((a, b) => b.$2 > a.$2 + 1e-9 ? b : a).$1;
      } else if (rng.nextDouble() < .4) {
        final spend = [for (final (i, _) in options) if (i >= 0) i];
        if (spend.isNotEmpty) move = spend[rng.nextInt(spend.length)];
      }
      secs += Pace.think(GameMode.house);
      moves++;
      // As it was loaded, whatever the coins did.
      final count = solver.rows[m.row].count, was = (m.chamber.first == Shell.live) != turned, left = was ? count.ifLive[gun] : count.ifBlank[gun];
      if (move >= 0) {
        final kind = kinds[move], from = m.items[m.turn].contains(kind) ? m.turn : 1 - m.turn;
        m.use(from, m.items[from].indexOf(kind));
        used++;
        secs += Pace.item;
        switch (kind) {
          case Item.magnifier:
            seen = was;
          case Item.pliers:
            (gun, seen, turned) = (left, null, false);
          case Item.coin:
            turned = !turned;
          case _:
        }
      } else {
        final r = m.shoot(move == shootSelf ? m.turn : Match.house);
        (gun, seen, turned) = (m.relit ? 0 : left, null, false);
        m.houseCollects();
        secs += (r.shell == Shell.live ? Pace.live : Pace.blank) + (m.relit && solver.leaf ? Pace.step : 0);
      }
    }
    m.finishRound();
    if (solver.leaf && m.roundWinner == 0) secs += Pace.dawn;
    tally?.add(m, secs, used, moves);
    if (_known.length > 2000000) _known.clear();
    return m;
  }
}

class HouseTally {
  int games = 0, won = 0, asked = 0, inTune = 0, second = 0, used = 0, talked = 0;

  /// Matches by rows beaten: down a leaf, by step.
  final beaten = List.filled(Cellar.values.length + 1, 0);

  /// Candles lost by either person, as in `HouseBill.lost`: to themselves, to a
  /// question that went wrong, and to one that went right.
  final lost = [0, 0, 0];
  double seconds = 0;
  final minutes = <double>[], victories = <double>[];

  /// The same, for two people who never stop to think.
  final brisk = <double>[];
  void add(Match m, double secs, int items, int moves) {
    final b = m.houseBill;
    games++;
    if (b.won) won++;
    if (b.row > 0) second++;
    beaten[b.row + (b.won ? 1 : 0)]++;
    asked += b.asked;
    inTune += b.inTune;
    talked += b.talked;
    for (final (:self, :wrong, :fated) in b.lost) {
      lost[0] += self;
      lost[1] += wrong;
      lost[2] += fated;
    }
    used += items;
    seconds += secs;
    minutes.add(secs / 60);
    brisk.add((secs - moves * Pace.pause) / 60);
    if (b.won) victories.add(secs / 60);
  }

  void mergeAll(Iterable<HouseTally> all) => all.forEach(merge);
  void merge(HouseTally o) {
    games += o.games;
    won += o.won;
    asked += o.asked;
    inTune += o.inTune;
    second += o.second;
    talked += o.talked;
    for (var i = 0; i < beaten.length; i++) {
      beaten[i] += o.beaten[i];
    }
    for (var i = 0; i < 3; i++) {
      lost[i] += o.lost[i];
    }
    used += o.used;
    seconds += o.seconds;
    minutes.addAll(o.minutes);
    brisk.addAll(o.brisk);
    victories.addAll(o.victories);
  }

  /// How often they got past the [k]th row, or step.
  double past(int k) => beaten.skip(k).reduce((a, b) => a + b) / games;

  /// Minutes, of every match, only of the ones they won, or with [brisk] people.
  double quantile(double q, {bool won = false, bool brisk = false}) {
    final all = (won ? victories : (brisk ? this.brisk : minutes))..sort();
    return all.isEmpty ? 0 : all[min(all.length - 1, (all.length * q).floor())];
  }
}
