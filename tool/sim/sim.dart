// ignore_for_file: avoid_print
import 'dart:math';

import 'package:chumbo/game/leaves.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';

import 'arena.dart';
import 'bluff.dart';
import 'bots.dart';
import 'crew.dart';
import 'eval.dart';
import 'exact.dart';
import 'house.dart';
import 'leaf.dart';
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
  relogio   quanto pesa contar o tempo melhor que a outra pessoa
  presente  quem recebe Colete, ou Relógio, contra quem nunca recebe
  porao     os degraus da Casa, todos ou só os que se escrevem depois: quanto
            cada dupla vence, quanto dura, e quanto custa falar e dizer FALAMOS
  folha     a descida do dia, em todas as folhas da parede: até onde cada dupla
            vai, quanto dura, e quanto um dia é mais difícil que o outro
  imprime   folhas novas para `lib/game/leaves.dart`: as que passam na prova,
            de `--de` até `--ate`. Lê umas 450 por segundo, e passam 3 em mil

Na mesa `house` são duas pessoas contra a Casa: `base` compara jeitos de
responder a ela, e `itens` diz quanto vale cada item para um par atento.

  --cartas  presentes já abertos, como vest,watch,laws; ou `todas`
  --leis    com a chave das leis ligada, em quick e classic
  --n       partidas (ou rounds) por medida; em `folha`, por folha
  --soltas  em `folha`, folhas que ninguém provou
  --train   rounds de treino dos robôs
  --depth   cartuchos que a pessoa forte olha à frente: 1, ou 2, que demora
            minutos em classic e chaos. Em `bots`, põe também essa rival
  --round   só este round, a partir de 1
  --degrau  na mesa `house`, em `base` e `itens`: door, blink, lean, mirror,
            mute, hurry, greed ou bottom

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

  final gifts = <Gift>{
    for (final a in args)
      if (a == '--cartas=todas')
        ...const [Gift.vest, Gift.watch, Gift.laws]
      else if (a.startsWith('--cartas='))
        for (final name in a.substring(9).split(',')) Gift.values.byName(name),
  };
  final report = words.isEmpty ? 'base' : words.first;
  if (report == 'porao') {
    final steps = [for (final w in words.skip(1)) Cellar.values.byName(w)];
    return cellar(steps.isEmpty ? Cellar.values : steps, option('n', 2000));
  }
  if (report == 'folha') return leaves(option('n', 40), loose: args.contains('--soltas'));
  if (report == 'imprime') return press(option('de', 0), option('ate', 12000));
  final modes = words.length > 1
      ? [GameMode.values.byName(words[1])]
      : (report == 'base' && gifts.isEmpty ? GameMode.values : _guns);
  for (final mode in modes) {
    if (mode == GameMode.bluff) {
      bluff(option('n', 100000));
      continue;
    }
    if (mode == GameMode.wager) {
      wager(option('n', 100000));
      continue;
    }
    if (mode == GameMode.house) {
      final n = option('n', 2000);
      final depth = Cellar.values.byName(args.firstWhere((a) => a.startsWith('--degrau='), orElse: () => '--degrau=door').substring(9));
      report == 'itens' ? await houseItems(n, depth) : await house(n, depth);
      continue;
    }
    final job = Job(
      Table(mode, gifts: report == 'presente' ? {Gift.vest, Gift.watch, ...gifts} : gifts, lawful: args.contains('--leis')),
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
      case 'relogio':
        await clocks(job);
      case 'presente':
        await giftWorth(job);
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
  Future<List<double>> get weights => weightsFor(table, rounds: train);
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
    show('${table.name}, ${people ? 'gente comum' : 'gente forte'}', t);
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
      'por uma corda ${share(Sum.tugDeaths)}'
      '${t[Sum.backs] + t[Sum.told] == 0 ? '' : '; trocos ${per(t[Sum.backs], 2)} e acusações ${per(t[Sum.told], 2)} por round'}');
  print('  usos por partida: '
      '${[for (final it in Item.values) '${it.name} ${(t.byItem[it.index * 3 + 2] / n).toStringAsFixed(1)}'].join(', ')}');
  print('  com o item à mão, foi usado naquele cartucho: '
      '${list([for (final it in Item.values) (it.name, t.byItem[it.index * 3 + 1], t.byItem[it.index * 3])])}');
  if (t.byLaw.every((x) => x == 0)) return;
  for (final l in Law.values) {
    final [seen, lost, over, held] = t.byLaw.sublist(l.index * 4, l.index * 4 + 4);
    if (seen == 0) continue;
    print('    ${l.name.padRight(12)} em ${pct(seen / r, 0).padLeft(4)} dos rounds, ${(lost / seen).toStringAsFixed(1)} velas, '
        'acaba ali ${pct(over / seen, 0)}, quem está na vez quando ela chega vence ${pct(held / seen)}');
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
    for (final it in job.table.pool) {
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
        for (final it in job.table.pool)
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
    ('com 5,5 toques por segundo contra 4,5', quickArm),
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

/// What counting time better is worth: a watch won 65% of the time, which is a
/// person off by .6 s against one off by 1 s.
Future<void> clocks(Job job) async {
  final w = await job.weights, table = job.table, each = job.n ~/ lanes, n = each * lanes;
  for (final (name, watches) in const [('contando igual', evenClocks), ('contando melhor', steadyClock)]) {
    final wins = await spread(lanes, (j) {
      final rng = Random(300 + j), s = Solver(Eval.of(w), job.depth, table.mode, watches: watches);
      final a = Arena(table, rng, watches: watches), bots = [SearchBot(s), SearchBot(s)];
      return [for (var i = 0; i < each; i++) a.match(bots, first: i & 1)].where((x) => x == 0).length;
    });
    print('${table.name}: $name, vence ${pct(wins.reduce((a, b) => a + b) / n)} ${margin(n)} das partidas');
  }
}

/// Whole matches between somebody who may be dealt an item of the letters and
/// somebody who gets any other instead. Both know how to use everything.
Future<void> giftWorth(Job job) async {
  final w = await job.weights, table = job.table, each = job.n ~/ lanes, n = each * lanes;
  for (final gift in const [Item.vest, Item.watch]) {
    final parts = await spread(lanes, (j) {
      final rng = Random(700 + j), other = Random(800 + j);
      final s = Solver(Eval.of(w), job.depth, table.mode), a = Arena(table, rng), bots = [SearchBot(s), SearchBot(s)];
      a.onLoad = (m, info) {
        for (final (slot, item) in info.dealt[1]) {
          if (item == gift) m.items[1][slot] = instead(m, 1, gift, other);
        }
      };
      final wins = [for (var i = 0; i < each; i++) a.match(bots, first: i & 1)].where((x) => x == 0).length;
      return (wins, a.tally.byItem[gift.index * 3 + 2]);
    });
    var wins = 0, used = 0.0;
    for (final (won, times) in parts) {
      wins += won;
      used += times;
    }
    print('${table.name}: quem recebe ${gift.name} vence ${pct(wins / n)} ${margin(n)} de quem nunca recebe, '
        'com ${(used / n).toStringAsFixed(1)} usos por partida');
  }
}

/// Any item [p] could have been dealt in the place of [gift].
Item instead(Match m, int p, Item gift, Random rng) {
  final mine = m.items[p], duos = mine.nonNulls.where((e) => e.duo && e != gift).length;
  final room = [
    for (final it in Item.values)
      if (it != Item.vest && it != Item.watch &&
          (it.duo
              ? duos < m.mode.duos && !mine.contains(it)
              : mine.where((e) => e == it).length < 2 && !(m.late && it == Item.saw)))
        it,
  ];
  return room[rng.nextInt(room.length)];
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

/// Kinds of pair against the house. The first column is worked out in full, for
/// a table without items; the second plays that same table with the real rules.
Future<void> house(int n, Cellar depth) async {
  final pairs = [
    ...Pair.fixed,
    Pair.best(.5),
    for (final r in const [.6, .7, .8, .85, .9, .95, 1.0]) Pair.attentive(r, depth: depth),
    Pair.best(.85),
    Pair.lucky(),
  ];
  print('== house, ${depth.name}: $n partidas de cada par ${margin(n)}, com itens bem usados e com itens gastos ao acaso');
  print('  ${''.padRight(32)} sem itens: conta, mesa |  com itens  acertos  perguntas  itens  min (p5 a p95)  2ª fileira | ao acaso');
  final rows = await spread(pairs.length, (i) {
    final s = HouseSolver(pairs[i], depth: depth), rng = Random(40 + i);
    final well = HousePlayers(s, rng), badly = HousePlayers(s, rng, careful: false);
    final bare = HouseTally(), full = HouseTally(), dull = HouseTally();
    for (var g = 0; g < n; g++) {
      well
        ..play(items: false, tally: bare)
        ..play(tally: full);
      badly.play(tally: dull);
    }
    String each(num x, int width) => (x / n).toStringAsFixed(1).padLeft(width);
    String minutes(double q) => full.quantile(q).toStringAsFixed(1);
    return '  ${pairs[i].name.padRight(32)}           ${pct(s.opener).padLeft(6)} ${pct(bare.won / n).padLeft(6)} |     ${pct(full.won / n).padLeft(6)}   '
        '${pct(full.inTune / full.asked).padLeft(6)} ${each(full.asked, 10)} ${each(full.used, 6)}  ${minutes(.5)} (${minutes(.05)} a ${minutes(.95)}) '
        '${pct(full.second / n).padLeft(11)} |   ${pct(dull.won / n).padLeft(6)}';
  });
  rows.forEach(print);
}

/// What one more item in the first load is worth to an attentive pair, in points
/// and in the log odds that [HousePlayers.worth] wants.
Future<void> houseItems(int n, Cellar depth) async {
  final kinds = [null, ...HousePlayers.kinds];
  final won = await spread(kinds.length, (i) {
    final players = HousePlayers(HouseSolver(Pair.attentive(.85, depth: depth), depth: depth), Random(60)), tally = HouseTally();
    for (var g = 0; g < n; g++) {
      players.play(
        tally: tally,
        onStart: (m) {
          if (kinds[i] case final it?) m.items[g & 1][m.items[g & 1].indexOf(null)] = it;
        },
      );
    }
    return tally.won / n;
  });
  double odds(double p) => log(p / (1 - p));
  print('house, ${depth.name}: par atento que lê 85%, ${pct(won[0])} ${margin(n)}; com um item a mais:');
  print('  ${[for (var i = 1; i < kinds.length; i++) '${kinds[i]!.name} ${signed(won[i] - won[0])} (${(odds(won[i]) - odds(won[0])).toStringAsFixed(2)})'].join(', ')}');
}

/// The descent of the day, on every leaf that hangs on the wall, or on as many [loose]
/// ones: how far each kind of pair gets, how long it takes, and how much a day weighs.
Future<void> leaves(int n, {bool loose = false}) async {
  final days = [for (final (i, leaf) in dayLeaves.indexed) Proof(loose ? 1000003 + i : leaf)];
  final couples = <Couple>[
    ...blind,
    (name: 'na moeda', pair: (_) => Pair.fixed[2], careful: true),
    lucky,
    (name: 'lê 80%', pair: (d) => Pair.attentive(.8, depth: d), careful: true),
    for (final (who, least: _, most: _) in readers) who,
    ...sure,
  ];
  final all = await spread(couples.length, (i) {
    final they = seat(couples[i], Random(70 + i));
    return [
      for (final day in days)
        () {
          final t = HouseTally();
          for (var g = 0; g < n; g++) {
            they.play(day: day, tally: t);
          }
          return t;
        }(),
    ];
  });
  print('== folha: $n partidas de cada par em cada uma de ${days.length} folhas${loose ? ' sem prova' : ''} ${margin(n * days.length)}');
  print('  ${''.padRight(30)}metade acaba   vencem o degrau 1 a 8                                   amanhece  min (p99)   sem pensar  itens  perguntas');
  final whole = [for (final each in all) HouseTally()..mergeAll(each)];
  String f(num x, [int width = 5]) => x.toStringAsFixed(1).padLeft(width);
  for (final (i, t) in whole.indexed) {
    final stop = [for (var k = 1; k < 8; k++) k].firstWhere((k) => t.past(k) < .5, orElse: () => 8);
    print('  ${couples[i].name.padRight(30)}no $stopº degrau  ${[for (var k = 1; k <= 8; k++) f(100 * t.past(k))].join(' ')}   ${f(100 * t.won / t.games)}%  '
        '${f(t.quantile(.5), 4)} (${f(t.quantile(.99), 4)})  ${f(t.quantile(.5, brisk: true), 4)} (${f(t.quantile(.99, brisk: true), 4)}) ${f(t.used / t.games)} ${f(t.asked / t.games)}');
  }
  print('  de uma folha para outra: menor, 10%, metade, 90% e maior');
  for (final (i, each) in all.indexed) {
    if (i < blind.length) continue;
    String over(double Function(HouseTally t) of) {
      final x = [for (final t in each) of(t)]..sort();
      return [for (final q in const [0, .1, .5, .9, 1]) f(x[min(x.length - 1, (x.length * q).floor())])].join(' ');
    }

    print('  ${couples[i].name.padRight(30)}amanhece ${over((t) => 100 * t.won / t.games)}   degraus ${over((t) => [for (var k = 1; k <= 8; k++) t.past(k)].reduce((a, b) => a + b))}');
  }
}

/// Which leaves [from]..[to] are neither impossible nor free, as `dayLeaves` wants them.
Future<void> press(int from, int to) async {
  const batch = 2500;
  final good = await spread(((to - from) / batch).ceil(), (i) {
    final first = from + i * batch, at = Press(first);
    return [for (var leaf = first; leaf < min(to, first + batch); leaf++) if (at.proves(leaf)) leaf];
  });
  final out = [for (final some in good) ...some];
  print('$from a $to: ${out.length} folhas, ${pct(out.length / (to - from), 2)}');
  for (var i = 0; i < out.length; i += 20) {
    print('  ${out.skip(i).take(20).join(', ')},');
  }
}

/// The way down: how often each kind of pair wins at each of [steps], how long
/// one that reads each other well takes, and what talking costs who owns up.
Future<void> cellar(List<Cellar> steps, int n) async {
  const quiet = Talk.never, spends = 8;
  final pairs = <(String, Pair Function(Cellar d), Talk)>[
    for (final p in [Pair.fixed[2], Pair.fixed[3], Pair.fixed[4], Pair.lucky()]) (p.name, (_) => p, quiet),
    for (final r in const [.8, .85, .9, 1.0]) ('lê ${pct(r, 0)}', (d) => Pair.attentive(r, depth: d), quiet),
    ('lê 85%, itens ao acaso', (d) => Pair.attentive(.85, depth: d), quiet),
    for (final toll in const [0.0, 2.0]) ('lê 85%, ${toll == 0 ? 'sem perda' : 'perda dobrada'}', (d) => Pair.attentive(.85, depth: d, toll: toll), quiet),
    ('lê 85%, sempre fala', (d) => Pair.attentive(.85, depth: d), Talk.always),
    ('lê 85%, fala se compensa', (d) => Pair.attentive(.85, depth: d), Talk.whenItPays),
  ];
  final all = await spread(pairs.length * steps.length, (i) {
    final (_, make, talk) = pairs[i ~/ steps.length];
    final depth = steps[i % steps.length];
    final solver = HouseSolver(make(depth), depth: depth, talk: talk), tally = HouseTally();
    final players = HousePlayers(solver, Random(90), careful: i ~/ steps.length != spends);
    for (var g = 0; g < n; g++) {
      players.play(tally: tally);
    }
    return tally;
  });
  String line(String name, String Function(HouseTally t) cell, int pair) =>
      '  ${name.padRight(30)}${[for (var s = 0; s < steps.length; s++) cell(all[pair * steps.length + s]).padLeft(9)].join()}';
  String each(num x, int games) => (x / games).toStringAsFixed(1);

  print('== porão: $n partidas de cada par em cada degrau ${margin(n)}, com itens bem usados');
  print('  ${''.padRight(30)}${[for (final s in steps) s.name.padLeft(9)].join()}');
  for (final (i, (name, _, _)) in pairs.indexed) {
    print(line(name, (t) => pct(t.won / n), i));
  }
  const own = 5;
  print('  a dupla que lê 85%:');
  print(line('minutos, mediana', (t) => t.quantile(.5).toStringAsFixed(1), own));
  print(line('minutos, p95', (t) => t.quantile(.95).toStringAsFixed(1), own));
  print(line('mais de 10 minutos', (t) => pct(t.minutes.where((x) => x > 10).length / n, 2), own));
  print(line('minutos de uma vitória', (t) => t.quantile(.5, won: true).toStringAsFixed(1), own));
  print(line('perguntas', (t) => each(t.asked, n), own));
  print(line('a pessoa certa', (t) => pct(t.inTune / t.asked, 0), own));
  print(line('itens usados', (t) => each(t.used, n), own));
  for (final (k, name) in const ['velas em tiro em si', 'velas em pergunta errada', 'velas em pergunta certa'].indexed) {
    print(line(name, (t) => each(t.lost[k], n), own));
  }
  print(line('FALAMOS, sempre', (t) => each(t.talked, n), pairs.length - 2));
  print(line('FALAMOS, se compensa', (t) => each(t.talked, n), pairs.length - 1));
  final rng = Random(5);
  for (final pair in const [4, 5, 6, spends]) {
    final odds = [for (var s = 0; s < steps.length; s++) all[pair * steps.length + s].won / n];
    final runs = [
      for (var i = 0; i < 20000; i++)
        odds.fold(0, (sum, p) {
          do {
            sum++;
          } while (rng.nextDouble() >= p);
          return sum;
        }),
    ]..sort();
    print('  ${pairs[pair].$1}: vence uma vez em cada um destes degraus em ${(runs.reduce((a, b) => a + b) / runs.length).toStringAsFixed(1)} partidas, '
        'em média; metade das duplas em até ${runs[10000]}, nove em dez em até ${runs[18000]}');
  }
}
