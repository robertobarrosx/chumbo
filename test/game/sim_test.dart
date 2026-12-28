import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/leaves.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sim/arena.dart';
import '../../tool/sim/belief.dart';
import '../../tool/sim/bluff.dart';
import '../../tool/sim/bots.dart';
import '../../tool/sim/eval.dart';
import '../../tool/sim/exact.dart';
import '../../tool/sim/house.dart';
import '../../tool/sim/leaf.dart';
import '../../tool/sim/solver.dart';
import '../../tool/sim/wager.dart';

Shell inverted(Shell s) => s == Shell.live ? Shell.blank : Shell.live;

/// Trades places among the shells that [b] cannot tell apart; in the dark not
/// even how many are live.
void reshuffle(Match m, Belief b, Random rng) {
  final c = m.chamber;
  if (b.flipped) c[0] = inverted(c[0]);
  final hidden = [for (var i = 0; i < c.length; i++) if (b.mask >> i & 1 == 0) i];
  final shells = [for (final i in hidden) b.total > 0 && rng.nextBool() ? inverted(c[i]) : c[i]]..shuffle(rng);
  for (final (k, i) in hidden.indexed) {
    c[i] = shells[k];
  }
  if (b.flipped) c[0] = inverted(c[0]);
}

/// Asks [bot] again after every reshuffle and complains if it changes its mind.
class Watched extends Bot {
  final Bot bot;
  final Solver solver;
  final Random rng;
  final void Function() onQuestion;
  Watched(this.bot, this.solver, this.rng, this.onQuestion);

  @override
  Belief get belief => bot.belief;
  @override
  void onLoad(LoadInfo info) => bot.onLoad(info);
  @override
  void onShell(bool live) => bot.onShell(live);
  @override
  void onCoin() => bot.onCoin();
  @override
  void onPeek(int position, bool live) => bot.onPeek(position, live);

  @override
  int act(Match m) => _ask(m, bot.act);
  @override
  int spoils(Match m) => _ask(m, bot.spoils);
  @override
  bool accuses(Match m) => _ask(m, (m) => bot.accuses(m) ? 1 : 0) == 1;

  int _ask(Match m, int Function(Match m) question) {
    final real = [...m.chamber];
    solver.forget();
    final a = question(m);
    for (var i = 0; i < 3; i++) {
      reshuffle(m, belief, rng);
      solver.forget();
      if (question(m) != a) fail('${bot.runtimeType} saw through the gun: $real, ${m.chamber}, law ${m.law}');
    }
    m.chamber.setAll(0, real);
    onQuestion();
    return a;
  }
}

void main() {
  for (final table in [
    for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) ...[
      Table(mode),
      Table(mode, gifts: const {Gift.vest, Gift.watch, Gift.laws}, lawful: mode.plain),
    ],
  ]) {
    test('os robôs de ${table.name} decidem só com o que a pessoa saberia', () {
      final rng = Random(11), weights = Float64List(Eval.size);
      for (var i = 0; i < weights.length; i++) {
        weights[i] = rng.nextDouble() - .5;
      }
      // With the letters open a second shell ahead costs minutes, and asks nothing new.
      final solver = Solver(Eval(weights), table.gifts.isEmpty ? 2 : 1, table.mode), arena = Arena(table, rng);
      var asked = 0;
      final bots = [
        for (final b in [SearchBot(solver), GreedyBot()]) Watched(b, solver, Random(12), () => asked++),
      ];
      for (var i = 0; i < 12; i++) {
        arena.match(bots);
      }
      expect(asked, greaterThan(150));
    });
  }

  test('duelo sem itens: abrir vale pouco, e carga ímpar vale mais que par', () {
    final exact = ExactRound(GameMode.classic);
    expect(exact.opener(2), closeTo(.545, .006));
    for (final odd in [3, 5, 7]) {
      expect(exact.withLoad(odd, 2), greaterThan(exact.withLoad(odd + 1, 2) + .02));
    }
  });

  test('olho no olho: quem carrega primeiro vence perto de 52%, na conta e na mesa', () {
    final s = BluffSolver(), value = s.plan(4, 4, 3, 0).value;
    expect(value, closeTo(.524, .004));
    // Without saws and with no calm building up, the numbers of MODOS.md.
    for (var a = 1; a <= 4; a++) {
      for (var b = 1; b <= 4; b++) {
        final p = s.plan(a, b, 0, 0);
        expect(p.live, inInclusiveRange(.27, .39), reason: '$a x $b');
        expect(p.face, inInclusiveRange(.61, .73), reason: '$a x $b');
      }
    }
    final t = playBluff(s, const [PerfectBluff(), PerfectBluff()], 40000, 1);
    expect(t.first / t.matches, closeTo(value, .01));
  });

  test('duvido: abrir vale 54, 53 e 53% da carga, na conta e na mesa', () {
    final all = {for (final n in [6, 7, 8]) n: WagerSolver(n, laps: 600)};
    final openers = [for (final s in all.values) s.opener];
    for (final (i, want) in [.541, .531, .526].indexed) {
      expect(openers[i], closeTo(want, .003));
    }
    for (final s in all.values) {
      expect(s.slack, lessThan(.002));
    }
    final t = playWager(all, const [PerfectWager(), PerfectWager()], 40000, 1);
    expect(t.first / t.matches, closeTo(wagerMatch(openers, 3, 3), .01));
  });

  /// What [pair] wins without items: worked out, and checked against the real rules.
  double house(Pair pair, {Cellar depth = Cellar.door, Talk talk = Talk.never}) {
    final players = HousePlayers(HouseSolver(pair, depth: depth, talk: talk), Random(3)), t = HouseTally();
    for (var i = 0; i < 8000; i++) {
      players.play(items: false, tally: t);
    }
    expect(t.won / t.games, closeTo(players.solver.opener, .015), reason: '${pair.name}, ${depth.name}, ${talk.name}');
    return players.solver.opener;
  }

  test('a casa joga: sem itens, a conta exata é a da mesa, e só vence quem se lê', () {
    final alternate = Pair.fixed.singleWhere((p) => p.name == 'alternam');
    expect(house(alternate), lessThan(house(Pair.attentive(.85)) - .15));
  });

  test('o porão: nenhum degrau é mais fácil que o de cima, na conta e na mesa', () {
    var above = 1.0;
    for (final depth in Cellar.values) {
      final won = house(Pair.attentive(.85, depth: depth), depth: depth);
      expect(won, lessThan(above + 1e-9), reason: depth.name);
      above = won;
    }
  });

  test('quem conversa e diz que conversou perde mais do que ganhou com a conversa', () {
    for (final depth in const [Cellar.door, Cellar.greed]) {
      final pair = Pair.attentive(.85, depth: depth), quiet = house(pair, depth: depth);
      expect(house(pair, depth: depth, talk: Talk.always), lessThan(quiet / 10), reason: depth.name);
      expect(house(pair, depth: depth, talk: Talk.whenItPays) - quiet, inInclusiveRange(0, .03), reason: depth.name);
    }
  });

  test('a folha: sem itens, a conta exata é a da mesa, nas folhas que ninguém escolheu', () {
    for (final r in const [.85, .95]) {
      final players = HousePlayers(HouseSolver.leaf((depth) => Pair.attentive(r, depth: depth)), Random(3)), t = HouseTally();
      for (var i = 0; i < 8000; i++) {
        players.play(items: false, day: Proof(1000000 + i), tally: t);
      }
      expect(t.past(8), closeTo(players.solver.opener, .012), reason: '$r');
    }
  });

  // The rules of the house or its luck have changed, and these leaves were not proved with
  // the new ones: `docs/BALANCO.md` says how to print others.
  test('a parede: nenhum dia impossível, nenhum de graça', () {
    final press = Press(5);
    expect(dayLeaves.where((leaf) => !press.stands(leaf)), isEmpty);
  });

  test('a parede: quem acerta 85% vê o sol em um dia de cada dez, em menos de dez minutos', () {
    final they = seat(readers.first.$1, Random(5)), t = HouseTally();
    for (final leaf in dayLeaves) {
      for (var i = 0; i < 25; i++) {
        they.play(day: Proof(leaf), tally: t);
      }
    }
    expect(t.past(8), inInclusiveRange(.08, .12));
    expect([t.past(3), t.past(5)], [greaterThan(.5), lessThan(.5)], reason: 'metade acaba no quarto ou no quinto degrau');
    expect([t.quantile(.5, brisk: true), t.quantile(.99, brisk: true)], [lessThan(6), lessThan(10)]);
  });
}
