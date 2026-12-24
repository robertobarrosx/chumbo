// ignore_for_file: avoid_print
import 'dart:math';

import 'package:chumbo/game/rules.dart';

import 'arena.dart';
import 'bluff.dart';
import 'bots.dart';
import 'crew.dart';
import 'eval.dart';
import 'exact.dart';
import 'pace.dart';
import 'solver.dart';
import 'wager.dart';

const _usage = '''
dart tool/sim/sim.dart [relatório] [modo] [--n=] [--train=] [--depth=] [--round=]

  base      quem começa, duração, viradas e decisões, entre pessoas fortes e comuns
  bots      cada jeito de jogar contra o mais forte
  itens     quanto vale cada item no começo de um round
  abertura  quanto vale abrir o round, e o alicate da casa para quem perdeu
  corda     quanto pesa bater mais rápido que a outra pessoa

  --n       partidas (ou rounds) por medida
  --train   rounds de treino dos robôs
  --depth   cartuchos que a pessoa forte olha à frente: 1, ou 2, que demora
            minutos em classic e chaos. Em `bots`, põe também essa rival
  --round   só este round, a partir de 1

Use `dart` puro: `dart run` compila antes a biblioteca de áudio.
A primeira vez de cada modo treina os robôs; mudar uma regra treina de novo.
''';

const _guns = [GameMode.quick, GameMode.classic, GameMode.chaos];

Future<void> main(List<String> args) async {
  final words = [for (final a in args) if (!a.startsWith('--')) a];
  int option(String name, int or) {
    for (final a in args) {
      if (a.startsWith('--$name=')) return int.parse(a.substring(name.length + 3));
    }
    return or;
  }

  final report = words.isEmpty ? 'base' : words.first;
  final modes = words.length > 1
      ? [GameMode.values.byName(words[1])]
      : (report == 'base' ? GameMode.values : _guns);
  for (final mode in modes) {
    if (mode == GameMode.bluff) {
      bluff(option('n', 100000));
      continue;
    }
    if (mode == GameMode.wager) {
      wager(option('n', 100000));
      continue;
    }
    final job = Job(
      Table(mode),
      n: option('n', mode == GameMode.quick ? 8000 : 2000),
      train: option('train', mode == GameMode.quick ? 60000 : 12000),
      depth: option('depth', 1),
      round: option('round', 0),
    );
    switch (report) {
      case 'base':
        await base(job);
      case 'bots':
        await ladder(job);
      case 'itens':
        await itemValues(job);
      case 'abertura':
        await openings(job);
      case 'corda':
        await arms(job);
      default:
        print(_usage);
        return;
    }
  }
}

class Job {
  final Table table;

  /// Games to play, self-play rounds to learn from, shells to look ahead, and
  /// the only round to report, from 1 (0: all of them).
  final int n, train, depth, round;
  const Job(this.table, {required this.n, required this.train, required this.depth, this.round = 0});
  bool skips(int r) => round != 0 && round != r + 1;
  Future<List<double>> get weights => weightsFor(table, table.mode.name, rounds: train);
}

String pct(double x, [int digits = 1]) => '${(x * 100).toStringAsFixed(digits)}%';
String signed(double x) => '${x < 0 ? '' : '+'}${(x * 100).toStringAsFixed(1)}';

/// Half width of a 95% interval for a share measured [n] times.
String margin(num n) => '±${(98 / sqrt(n)).toStringAsFixed(1)}';

/// Equals against each other: who wins, how long it takes, how alive it is.
Future<void> base(Job job) async {
  final w = await job.weights, table = job.table, depth = job.depth, each = job.n ~/ lanes;
  for (final people in [false, true]) {
    final parts = await spread(lanes, (j) {
      final rng = Random(77 + j), s = Solver(Eval.of(w), depth, table.mode);
      final a = Arena(table, rng, judge: j == 0 && !people ? s : null);
      final bots = [for (var p = 0; p < 2; p++) people ? HumanBot(s, rng) : SearchBot(s)];
      for (var i = 0; i < each; i++) {
        a.match(bots);
      }
      return a.tally;
    });
    final t = Tally();
    parts.forEach(t.merge);
    show('${table.mode.name}, ${people ? 'gente comum' : 'gente forte'}', t);
  }
}

void show(String name, Tally t) {
  final n = t[Sum.matches], r = t[Sum.rounds], items = t[Sum.roundActions] - t[Sum.roundShots];
  String per(double x, [int digits = 1]) => (x / r).toStringAsFixed(digits);
  String share(Sum a, [Sum b = Sum.rounds, int digits = 1]) => pct(t[a] / t[b], digits);
  String list(Iterable<(String, double, double)> all) => [
    for (final (label, won, of) in all)
      if (of > 0) '$label ${pct(won / of)}',
  ].join(', ');

  print('== $name: ${n.toInt()} partidas, ${r.toInt()} rounds');
  print('  quem começa vence a partida ${share(Sum.matchFirst, Sum.matches)} ${margin(n)}, '
      'o round ${share(Sum.roundFirst)} ${margin(r)} '
      '(${list([for (var i = 0; i < 3; i++) ('${i + 1}º', t.byRound[i * 2 + 1], t.byRound[i * 2])])})');
  print('  quem está na vez vence o round, por tamanho da carga que chega: '
      '${list([for (var i = 2; i < 9; i++) ('$i:', t.bySize[i * 2 + 1], t.bySize[i * 2])])}');
  print('  duração ${(t[Sum.matchSeconds] / n / 60).toStringAsFixed(1)} min '
      '(p5 ${t.quantile(.05)}, mediana ${t.quantile(.5)}, p95 ${t.quantile(.95)}, a mais longa ${t.quantile(1)}); '
      'por round ${per(t[Sum.roundShots])} tiros, ${per(items)} itens, ${per(t[Sum.roundLoads])} cargas, '
      '${per(t[Sum.roundTurns])} vezes, ${per(t[Sum.timeouts], 2)} estouros');
  print('  madrugada em ${share(Sum.lateRounds)} dos rounds, 9 cargas ou mais em '
      '${pct(t.loads.skip(9).fold(0.0, (a, b) => a + b) / r, 2)}; '
      '2ª pessoa age em ${pct(1 - t[Sum.secondNeverActed] / r, 2)}');
  print('  venceu depois de estar atrás ${share(Sum.wonFrom1)}, 2 velas ou mais ${share(Sum.wonFrom2)}; '
      'trocas de liderança ${per(t[Sum.leadChanges], 2)}');
  if (t[Sum.decisions] > 0) {
    print('  decisões forçadas ${share(Sum.forced, Sum.decisions)}, óbvias ${share(Sum.obvious, Sum.decisions)}, '
        'apertadas ${share(Sum.tense, Sum.decisions)}');
  }
  print('  tiros em si ${share(Sum.selfShots, Sum.roundShots)}, acerto no outro lado ${share(Sum.rivalHits, Sum.rivalShots)}, '
      'rounds perdidos por tiro em si ${share(Sum.selfDeaths)}; '
      'por uma corda ${share(Sum.tugDeaths)}');
  print('  usos por partida: '
      '${[for (final it in Item.values) '${it.name} ${(t.byItem[it.index * 3 + 2] / n).toStringAsFixed(1)}'].join(', ')}');
  print('  com o item à mão, foi usado naquele cartucho: '
      '${list([for (final it in Item.values) (it.name, t.byItem[it.index * 3 + 1], t.byItem[it.index * 3])])}');
  if (t.byLaw.every((x) => x == 0)) return;
  for (final l in Law.values) {
    final seen = max(1.0, t.byLaw[l.index * 3]);
    print('    ${l.name.padRight(12)} em ${pct(t.byLaw[l.index * 3] / r, 0).padLeft(4)} das partidas, '
        '${(t.byLaw[l.index * 3 + 1] / seen).toStringAsFixed(1)} velas, acaba ali ${pct(t.byLaw[l.index * 3 + 2] / seen, 0)}');
  }
}

/// Every policy against the strong one, seats and openings balanced.
Future<void> ladder(Job job) async {
  final w = await job.weights, table = job.table, each = job.n ~/ lanes;
  final rivals = <String, Bot Function(Solver, Random)>{
    'sorte': (_, r) => RandomBot(r),
    'contador': (_, _) => GreedyBot(),
    'gente comum': HumanBot.new,
    if (job.depth > 1)
      'forte, olhando ${job.depth} cartuchos': (_, _) => SearchBot(Solver(Eval.of(w), job.depth, table.mode)),
  };
  for (final MapEntry(key: name, value: make) in rivals.entries) {
    final parts = await spread(lanes, (j) {
      final rng = Random(500 + j), s = Solver(Eval.of(w), 1, table.mode), a = Arena(table, rng);
      final strong = SearchBot(s), other = make(s, rng);
      var wins = 0;
      for (var i = 0; i < each; i++) {
        final seat = i & 1;
        final x = a.match(seat == 0 ? [strong, other] : [other, strong], first: i >> 1 & 1);
        if (x == seat) wins++;
      }
      return wins;
    });
    final n = each * lanes;
    print('${table.mode.name}: forte vence "$name" em ${pct(parts.reduce((a, b) => a + b) / n)} ${margin(n)} das partidas');
  }
}

/// Win rate of person 0 in single rounds of number [round], after [gift]
/// changes the first deal. Openings alternate unless [opener] is given; the
/// same seeds serve every gift, so differences are cleaner than each rate.
Future<double> trial(Job job, List<double> w, int round, void Function(Match m, LoadInfo info, Random rng) gift, {int? opener}) async {
  final parts = await spread(lanes, (j) {
    final table = job.table, rng = Random(4000 + j), extra = Random(9000 + j);
    final s = Solver(Eval.of(w), job.depth, table.mode), a = Arena(table, rng), bots = [SearchBot(s), SearchBot(s)];
    a.onLoad = (m, info) {
      if (m.loads == 1) gift(m, info, extra);
    };
    var wins = 0;
    final each = job.n ~/ lanes;
    for (var i = 0; i < each; i++) {
      a.m.round = round;
      if (a.round(bots, opener ?? (i & 1)) == 0) wins++;
    }
    return wins / each;
  });
  return parts.reduce((a, b) => a + b) / parts.length;
}

/// What one item is worth at the start of a round: person 0 trades one dealt
/// item for a given one, against an empty slot in the same place.
Future<void> itemValues(Job job) async {
  final w = await job.weights, mode = job.table.mode;
  for (final (r, config) in mode.rounds.indexed) {
    if (job.skips(r) || config.itemsPerLoad == 0) continue;
    void swap(Match m, LoadInfo info, Item? to) => m.items[0][info.dealt[0].first.$1] = to;
    final none = await trial(job, w, r, (m, info, _) => swap(m, info, null));
    final any = await trial(job, w, r, (_, _, _) {});
    final all = <(Item, double)>[];
    for (final it in Item.values) {
      all.add((it, await trial(job, w, r, (m, info, _) => swap(m, info, it)) - none));
    }
    all.sort((a, b) => b.$2.compareTo(a.$2));
    print('${mode.name}, round ${r + 1}: sem o item ${pct(none)}; item sorteado ${signed(any - none)} (${margin(job.n * .5)})');
    print('  ${[for (final (it, v) in all) '${it.name} ${signed(v)}'].join(', ')}');
  }
}

/// How much opening is worth, and an item on top of it for who lost.
Future<void> openings(Job job) async {
  final w = await job.weights, mode = job.table.mode;
  for (final (r, config) in mode.rounds.indexed) {
    if (job.skips(r)) continue;
    final open = await trial(job, w, r, (_, _, _) {}, opener: 0);
    print('${mode.name}, round ${r + 1}: abrir vence ${pct(open)} ${margin(job.n)}');
    if (config.itemsPerLoad == 0) {
      final exact = ExactRound(mode);
      print('  na conta exata ${pct(exact.opener(config.lives))}; numa carga qualquer, a vez vale '
          '${[for (var size = mode.shells.$1; size <= mode.shells.$2; size++) '$size: ${pct(exact.withLoad(size, config.lives))}'].join(', ')}');
      continue;
    }
    void give(Match m, Item Function(List<Item> room) pick) {
      final mine = m.items[0], duos = mine.nonNulls.where((e) => e.duo).length;
      final room = [
        for (final it in Item.values)
          if (it.duo ? duos < mode.duos && !mine.contains(it) : mine.where((e) => e == it).length < 2) it,
      ];
      mine[mine.indexOf(null)] = pick(room);
    }

    final pliers = await trial(job, w, r, (m, _, _) => give(m, (_) => Item.pliers), opener: 0);
    final any = await trial(job, w, r, (m, _, rng) => give(m, (room) => room[rng.nextInt(room.length)]), opener: 0);
    print('  abrir com o alicate da casa ${pct(pliers)}; se fosse um item sorteado ${pct(any)}');
  }
}

/// What a faster finger is worth when both people know who has it.
Future<void> arms(Job job) async {
  final w = await job.weights, table = job.table, each = job.n ~/ lanes, n = each * lanes;
  for (final (name, tugs) in const [
    ('no mesmo ritmo', evenArms),
    ('com 6,5 toques por segundo contra 4,5', quickerArm),
    ('com o dobro do ritmo', doubleArm),
  ]) {
    final parts = await spread(lanes, (j) {
      final rng = Random(300 + j), s = Solver(Eval.of(w), job.depth, table.mode, tugs: tugs);
      final a = Arena(table, rng, tugs: tugs), bots = [SearchBot(s), SearchBot(s)];
      var wins = 0;
      for (var i = 0; i < each; i++) {
        if (a.match(bots, first: i & 1) == 0) wins++;
      }
      return (wins, a.tally[Sum.tugs]);
    });
    var wins = 0, pulled = 0.0;
    for (final (won, tugs) in parts) {
      wins += won;
      pulled += tugs;
    }
    print('${table.mode.name}: $name, vence ${pct(wins / n)} ${margin(n)} das partidas, '
        'com ${(pulled / n).toStringAsFixed(1)} cordas em cada');
  }
}

void bluff(int n) {
  final s = BluffSolver();
  print('== bluff: no equilíbrio, quem carrega primeiro vence ${pct(s.plan(4, 4, 3, 0).value)}');
  for (final (name, habit) in const [('no equilíbrio', PerfectBluff()), ('gente comum', PlainBluff())]) {
    final t = playBluff(s, [habit, habit], n, 5), x = t.exchanges;
    String minutes(num exchanges) => ((Pace.match + exchanges * Pace.exchange) / 60).toStringAsFixed(1);
    print('  $name: primeiro ${pct(t.first / n)} ${margin(n)}; ${(x / n).toStringAsFixed(1)} trocas, ${minutes(x / n)} min '
        '(p5 ${minutes(t.quantile(.05))}, mediana ${minutes(t.quantile(.5))}, p95 ${minutes(t.quantile(.95))}, a mais longa ${minutes(t.quantile(1))})');
    print('    CHEIO ${pct(t.live / x)}, encara ${pct(t.faced / x)}, medo ${pct(t.fear / x)}; '
        'a casa serra em ${pct(t.house / x)} das trocas; venceu depois de estar atrás ${pct(t.behind / n)}');
  }
}

void wager(int n) {
  final (lo, hi) = GameMode.wager.shells;
  final all = {for (var i = lo; i <= hi; i++) i: WagerSolver(i)};
  final openers = [for (final s in all.values) s.opener];
  print('== wager: no equilíbrio, abrir vence a carga em '
      '${[for (final s in all.values) '${pct(s.opener)} com ${s.shells}'].join(', ')}; a partida em ${pct(wagerMatch(openers, 3, 3))}');
  for (final (name, habit) in const [('no equilíbrio', PerfectWager()), ('gente honesta', HonestWager())]) {
    final t = playWager(all, [habit, habit], n, 3), x = t.loads;
    final minutes = (Pace.match * n + x * Pace.auction + (t.bids + x) * Pace.bid + t.pulls * Pace.pull) / n / 60;
    print('  $name: primeiro ${pct(t.first / n)} ${margin(n)}; ${(x / n).toStringAsFixed(1)} cargas '
        '(3 a 5), ${minutes.toStringAsFixed(1)} min');
    print('    por carga ${(t.bids / x).toStringAsFixed(1)} lances, o último de ${(t.last / x).toStringAsFixed(1)}, '
        '${(t.pulls / x).toStringAsFixed(1)} gatilhos, cumpriu ${pct(t.made / x)}; venceu depois de estar atrás ${pct(t.behind / n)}');
  }
}
