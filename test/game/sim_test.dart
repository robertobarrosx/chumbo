import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sim/arena.dart';
import '../../tool/sim/belief.dart';
import '../../tool/sim/bluff.dart';
import '../../tool/sim/bots.dart';
import '../../tool/sim/eval.dart';
import '../../tool/sim/exact.dart';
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
  for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
    test('os robôs de ${mode.name} decidem só com o que a pessoa saberia', () {
      final rng = Random(11), weights = Float64List(Eval.size);
      for (var i = 0; i < weights.length; i++) {
        weights[i] = rng.nextDouble() - .5;
      }
      final solver = Solver(Eval(weights), 2, mode), arena = Arena(Table(mode), rng);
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
}
