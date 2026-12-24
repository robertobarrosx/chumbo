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

/// How two people answer the house. Nobody sees the shell meant for them: they
/// see the other one, and may read their own on the face of who is seeing it.
class Pair {
  final String name;

  /// Every way of answering these two may choose from, and which one they take
  /// with [lead] in front. Null when they pick, each time, whatever is best.
  final List<Steps> ways;
  final int Function(int lead)? pick;

  /// Who comes first: whoever has more candles, counting a saint as one, and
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
  }) => Pair._(name, [
    for (final lead in const [0, 1])
      _apart([
        for (final p in const [0, 1])
          [for (var x = 0; x < 4; x++) (p == lead ? first : second)(_live(x, p), _live(x, 1 - p))],
      ]),
  ], (lead) => lead, byCandles: byCandles);

  /// What `Match.houseDraws` does: always one person, most times the right one.
  factory Pair.lucky() => Pair._('disputas na sorte', [
    for (final lead in const [0, 1])
      [
        for (var x = 0; x < 4; x++) ...[
          for (final p in const [0, 1])
            _live(x, 0) == _live(x, 1) ? (p == lead ? 1 : 0) : (_live(x, p) ? 1 - houseLuck : houseLuck),
          0,
        ],
      ],
  ], (lead) => lead, lucky: true);

  /// They read their own shell on the other face, and get it right [r] of the
  /// time. With two equal shells, who has more candles takes it.
  factory Pair.attentive(double r) {
    double blank(bool own) => own ? 1 - r : r;
    return Pair(
      'atento, lê ${(r * 100).round()}%',
      (own, seen) => seen ? 1 : blank(own),
      (own, seen) => seen ? blank(own) : 0,
    );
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
  /// everything agreed beforehand. At .5 it is the best without looking up.
  factory Pair.best(double r) {
    // What a person does by what they see and what they read: four bits.
    List<double> person(int p, int does) => [
      for (var x = 0; x < 4; x++)
        [
          for (final says in const [0, 1])
            (does >> ((_live(x, 1 - p) ? 2 : 0) + says) & 1) * (says == (_live(x, p) ? 1 : 0) ? r : 1 - r),
        ].reduce((a, b) => a + b),
    ];
    return Pair._('o melhor possível, lendo ${(r * 100).round()}%', [
      for (var a = 0; a < 16; a++)
        for (var b = 0; b < 16; b++) _apart([person(0, a), person(1, b)]),
    ], null);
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

/// `house` without items, worked out in full for a [Pair] that shoots as well as
/// can be. A saint is part of the table, because the next shot takes it down.
class HouseSolver {
  final Pair pair;

  /// Chance of winning for each table, with every load the gun may have. The
  /// place of the empty gun holds the average over the loads that may come.
  final _value = Float64List(_boards * 64);

  /// Way of answering, by table and load.
  final _pick = Uint8List(_boards * 64);

  /// Where the question leads from each table: for each pair of shells, person 0
  /// alone in front, person 1 alone, or not one person.
  final _leads = Int32List(_boards * 12);

  /// How likely each of those is, by row of flames and way of answering.
  late final List<List<Float64List>> _odds = [
    for (final live in houseDrawer) [for (final way in pair.ways) _oddsOf(way, live)],
  ];
  final Map<(int, int), double> _opening = loadsOf(GameMode.house, 1), _loads = loadsOf(GameMode.house, 2);

  static final _flames = GameMode.house.flames, _candles = GameMode.house.rounds.first.lives;
  static const _boards = 2 * 9 * 4 * 4 * 4 * 2, _lost = -1, _won = -2, _fresh = 1 << 16;

  HouseSolver(this.pair) {
    assert(_flames < 9 && _candles < 4);
    final boards = [
      for (var row = 0; row < houseRows; row++)
        for (var f = 1; f <= _flames; f++)
          for (var a = 1; a <= _candles; a++)
            for (var b = 1; b <= _candles; b++)
              for (var s = 0; s < 4; s++)
                for (final t in const [0, 1]) board(row, f, a, b, s, t),
    ];
    for (final b in boards) {
      _lead(b);
    }
    final free = pair.pick == null;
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

  static int board(int row, int f, int a, int b, int saints, int turn) =>
      ((((row * 9 + f) * 4 + a) * 4 + b) * 4 + saints) * 2 + turn;

  static int of(Match m) =>
      board(m.row, m.flames, m.lives[0], m.lives[1], (m.saints[0] ? 1 : 0) | (m.saints[1] ? 2 : 0), m.turn);

  /// Chance of winning a match, before the first load.
  double get opener => _mean(_opening, board(0, _flames, _candles, _candles, 0, 0));

  double _mean(Map<(int, int), double> loads, int b) {
    var sum = 0.0;
    loads.forEach((load, p) => sum += p * _value[b * 64 + load.$1 * 8 + load.$2]);
    return sum;
  }

  /// Chance of winning with [live] and [blank] shells in the gun, nobody knowing
  /// the first one.
  double turn(int b, int live, int blank) => _value[b * 64 + live * 8 + blank];

  /// The same, when the house is about to ask.
  double asked(int b, int live, int blank) => _ask(b, live * 8 + blank, _pick[b * 64 + live * 8 + blank]);

  /// How the question may come out, now that the house asked in [m].
  Steps steps(Match m, int live, int blank) => pair.ways[_pick[of(m) * 64 + live * 8 + blank]];

  double _ask(int b, int load, int way) {
    final odds = _odds[b ~/ 1152][way];
    var sum = 0.0;
    for (var i = 0; i < 12; i++) {
      if (odds[i] == 0) continue;
      sum += odds[i] * switch (_leads[b * 12 + i]) {
        _lost => 0,
        _won => 1,
        final to => to & _fresh == 0 ? _value[to * 64 + load] : _value[(to ^ _fresh) * 64],
      };
    }
    return sum;
  }

  static Float64List _oddsOf(Steps way, double live) => Float64List.fromList([
    for (var i = 0; i < 12; i++) way[i] * [for (final p in const [0, 1]) Pair._live(i ~/ 3, p) ? live : 1 - live].reduce((a, b) => a * b),
  ]);

  static (int row, int f, int a, int b, int saints, int turn) _read(int b) =>
      (b ~/ 1152, b ~/ 128 % 9, b ~/ 32 % 4, b ~/ 8 % 4, b ~/ 2 % 4, b & 1);

  void _lead(int b) {
    final (row, f, c0, c1, up, t) = _read(b);
    for (var x = 0; x < 4; x++) {
      for (var how = 0; how < 3; how++) {
        final lives = [c0, c1];
        var saints = up, flames = f;
        for (final p in how == 2 ? const [0, 1] : [how]) {
          if (Pair._live(x, p) && saints >> p & 1 == 0) lives[p]--;
          saints &= ~(1 << p);
        }
        final int to;
        if (lives[0] == 0 || lives[1] == 0) {
          to = _lost;
        } else {
          how == 2 ? flames = min(_flames, f + 1) : flames -= Pair._live(x, 1 - how) ? 1 : 0;
          to = after(row, flames, lives[0], lives[1], saints, t);
        }
        _leads[b * 12 + x * 3 + how] = to;
      }
    }
    if (pair.pick case final pick?) {
      final a = c0 + (up & 1), b2 = c1 + (up >> 1);
      final lead = !pair.byCandles || a == b2 ? 1 - t : (a > b2 ? 0 : 1);
      _pick.fillRange(b * 64, b * 64 + 64, pick(lead));
    }
  }

  /// The table after the flames went down to [f]: a row that ends clears the gun.
  static int after(int row, int f, int a, int b, int saints, int turn) => f > 0
      ? board(row, f, a, b, saints, turn)
      : (row + 1 < houseRows ? board(row + 1, _flames, a, b, saints, turn) | _fresh : _won);

  /// Takes the best way of answering at [b], with every load.
  void _choose(int b) {
    for (var load = 0; load < 64; load++) {
      if ((load >> 3) + (load & 7) > 7) continue;
      var top = -1.0;
      for (var way = 0; way < pair.ways.length; way++) {
        final v = _ask(b, load, way);
        if (v > top + 1e-12) {
          top = v;
          _pick[b * 64 + load] = way;
        }
      }
    }
  }

  /// One step towards the right values of [b]. Returns the widest change.
  double _settle(int b) {
    final (row, f, c0, c1, up, t) = _read(b);
    final won = after(row, f - 1, c0, c1, up, 1 - t);
    final saint = up >> t & 1 == 1, mine = t == 0 ? c0 : c1;
    final hurt = saint
        ? board(row, f, c0, c1, up & ~(1 << t), 1 - t)
        : (mine == 1 ? _lost : board(row, f, t == 0 ? c0 - 1 : c0, t == 1 ? c1 - 1 : c1, up, 1 - t));
    var moved = 0.0;
    void put(int load, double v) {
      moved = max(moved, (v - _value[b * 64 + load]).abs());
      _value[b * 64 + load] = v;
    }

    // The other person plays next, or the same one without the saint, which even
    // a blank knocks down.
    final next = b ^ 1, still = saint ? board(row, f, c0, c1, up & ~(1 << t), t) : b;
    for (var n = 1; n <= 7; n++) {
      for (var live = 0; live <= n; live++) {
        final blank = n - live, load = live * 8 + blank, p = live / n;
        final hit = live == 0
            ? 0.0
            : switch (won) {
                _won => 1.0,
                final to when to & _fresh != 0 => _value[(to ^ _fresh) * 64],
                final to => asked(to, live - 1, blank),
              };
        final there = p * hit + (blank == 0 ? 0 : (1 - p) * asked(next, live, blank - 1));
        final here = (live == 0 || hurt == _lost ? 0 : p * asked(hurt, live - 1, blank)) +
            (blank == 0 ? 0 : (1 - p) * _value[still * 64 + live * 8 + blank - 1]);
        put(load, max(there, here).toDouble());
      }
    }
    put(0, _mean(_loads, b));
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
  static const kinds = [Item.magnifier, Item.drink, Item.pliers, Item.saw, Item.coin, Item.saint];

  double _kept(double v, int items) {
    if (v <= 0 || v >= 1 || items == 0) return v;
    var odds = log(v / (1 - v));
    for (var i = 0; i < kinds.length; i++) {
      odds += worth[i] * (items >> i * 3 & 7);
    }
    return 1 / (1 + exp(-odds));
  }

  /// Chance of winning for who is on the move at [b]. The current shell is
  /// [seen] as it was loaded (null: nobody knows) and was turned over by coins
  /// if [turned]; [cut] is the barrel, [items] what both trays hold.
  double _turn(int b, int live, int blank, bool? seen, bool turned, bool cut, int items) {
    if (live + blank == 0) return _kept(solver.turn(b, 0, 0), items);
    final key = ((((((b * 8 + live) * 8 + blank) * 3 + (seen == null ? 0 : (seen ? 1 : 2))) * 2 + (turned ? 1 : 0)) * 2 + (cut ? 1 : 0)) << 18) + items;
    return _known[key] ??= _options(b, live, blank, seen, turned, cut, items).fold(0.0, (top, o) => max(top, o.$2));
  }

  /// Every move, items by index in [kinds], and what it is worth.
  static const shootHouse = -1, shootSelf = -2;
  List<(int, double)> _options(int b, int live, int blank, bool? seen, bool turned, bool cut, int items) {
    final (row, f, c0, c1, up, t) = HouseSolver._read(b);
    final p = seen == null ? live / (live + blank) : (seen ? 1.0 : 0.0);

    /// Averages over what the current shell was loaded as.
    double each(double Function(bool was, int live, int blank) then) =>
        (p == 0 ? 0 : p * then(true, live - 1, blank)) + (p == 1 ? 0 : (1 - p) * then(false, live, blank - 1));
    int table({int? flames, int? mine, int? saints, int? turn}) => HouseSolver.after(
      row,
      flames ?? f,
      t == 0 ? mine ?? c0 : c0,
      t == 1 ? mine ?? c1 : c1,
      saints ?? up,
      turn ?? t,
    );
    final mine = t == 0 ? c0 : c1, saint = up >> t & 1 == 1, bare = up & ~(1 << t), hit = cut ? 2 : 1;
    final out = <(int, double)>[
      (
        shootHouse,
        each((was, l, k) {
          if (was == turned) return _kept(solver.asked(table(turn: 1 - t), l, k), items);
          return switch (table(flames: max(0, f - hit), turn: 1 - t)) {
            HouseSolver._won => 1,
            final to when to & HouseSolver._fresh != 0 => _kept(solver.turn(to ^ HouseSolver._fresh, 0, 0), items),
            final to => _kept(solver.asked(to, l, k), items),
          };
        }),
      ),
      (
        shootSelf,
        each((was, l, k) {
          if (was == turned) return _turn(table(saints: bare), l, k, null, false, false, items);
          if (!saint && mine <= hit) return 0;
          return _kept(solver.asked(table(mine: saint ? mine : mine - hit, saints: bare, turn: 1 - t), l, k), items);
        }),
      ),
    ];
    for (final (i, it) in kinds.indexed) {
      if (items >> i * 3 & 7 == 0) continue;
      final left = items - (1 << i * 3);
      final double? v = switch (it) {
        Item.magnifier when seen == null && live > 0 && blank > 0 =>
          p * _turn(b, live, blank, true, turned, cut, left) + (1 - p) * _turn(b, live, blank, false, turned, cut, left),
        Item.pliers => each((_, l, k) => _turn(b, l, k, null, false, cut, left)),
        Item.coin => _turn(b, live, blank, seen, !turned, cut, left),
        Item.saw when !cut => _turn(b, live, blank, seen, turned, true, left),
        Item.drink when mine < HouseSolver._candles => _turn(table(mine: mine + 1), live, blank, seen, turned, cut, left),
        Item.saint when !saint => _turn(table(saints: up | 1 << t), live, blank, seen, turned, cut, left),
        _ => null,
      };
      if (v != null) out.add((i, v));
    }
    return out;
  }

  /// Plays a match against the real rules. [items]: false takes them all away.
  Match play({bool items = true, void Function(Match m)? onStart, HouseTally? tally}) {
    final m = Match(GameMode.house, rng: rng, record: false, gifts: const {Gift.saint})..startRound(first: rng.nextInt(2));
    var live = 0, blank = 0, secs = Pace.match, used = 0;
    bool? seen;
    var turned = false;
    while (!m.roundOver) {
      if (m.houseTurn) {
        final how = solver.steps(m, live, blank), shells = m.houseAsks();
        final at = (shells[0] == Shell.live ? 6 : 0) + (shells[1] == Shell.live ? 3 : 0), luck = rng.nextDouble();
        final first = luck < how[at], second = !first && luck < how[at] + how[at + 1];
        final [a, b] = solver.pair.lucky ? m.houseDraws() : [first || !second, second || !first];
        final r = m.houseFront(a, b);
        secs += Pace.front;
        if (r.relit) live = blank = 0;
        continue;
      }
      if (m.chamber.isEmpty) {
        final info = m.load();
        (live, blank, seen, turned) = (info.live, info.blank, null, false);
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
      final options = _options(HouseSolver.of(m), live, blank, seen, turned, m.sawed, hand);
      var move = shootHouse;
      if (careful) {
        move = options.reduce((a, b) => b.$2 > a.$2 + 1e-9 ? b : a).$1;
      } else if (rng.nextDouble() < .4) {
        final spend = [for (final (i, _) in options) if (i >= 0) i];
        if (spend.isNotEmpty) move = spend[rng.nextInt(spend.length)];
      }
      secs += Pace.think(GameMode.house);
      if (move >= 0) {
        final kind = kinds[move], from = m.items[m.turn].contains(kind) ? m.turn : 1 - m.turn;
        final was = (m.chamber.first == Shell.live) != turned;
        final r = m.use(from, m.items[from].indexOf(kind));
        used++;
        secs += Pace.item;
        switch (kind) {
          case Item.magnifier:
            seen = (r.seen.single.$2 == Shell.live) != turned;
          case Item.pliers:
            was ? live-- : blank--;
            (seen, turned) = (null, false);
          case Item.coin:
            turned = !turned;
          case _:
        }
      } else {
        final was = (m.chamber.first == Shell.live) != turned;
        final r = m.shoot(move == shootSelf ? m.turn : Match.house);
        was ? live-- : blank--;
        (seen, turned) = (null, false);
        if (m.relit) live = blank = 0;
        secs += r.shell == Shell.live ? Pace.live : Pace.blank;
      }
    }
    m.finishRound();
    tally?.add(m, secs, used);
    if (_known.length > 2000000) _known.clear();
    return m;
  }
}

class HouseTally {
  int games = 0, won = 0, asked = 0, inTune = 0, second = 0, used = 0;
  double seconds = 0;
  final minutes = <double>[];
  void add(Match m, double secs, int items) {
    final b = m.houseBill;
    games++;
    if (b.won) won++;
    if (b.row > 0) second++;
    asked += b.asked;
    inTune += b.inTune;
    used += items;
    seconds += secs;
    minutes.add(secs / 60);
  }

  void merge(HouseTally o) {
    games += o.games;
    won += o.won;
    asked += o.asked;
    inTune += o.inTune;
    second += o.second;
    used += o.used;
    seconds += o.seconds;
    minutes.addAll(o.minutes);
  }

  double quantile(double q) => (minutes..sort())[min(minutes.length - 1, (minutes.length * q).floor())];
}
