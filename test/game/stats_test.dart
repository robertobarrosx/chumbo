import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

void main() {
  test('tiros, acertos, vazios em si, dano e itens', () {
    final m = table(GameMode.classic, [V, C, C, V], mine: [Item.saw, Item.saw])
      ..lives.setAll(0, [4, 4])
      ..maxLives = 4;
    m
      ..shoot(0)
      ..use(0, 0)
      ..shoot(1)
      ..shoot(1)
      ..shoot(1);
    final s = MatchStats.of(m.log);
    expect((s[0].shots, s[0].hits, s[0].selfBlanks, s[0].damage), (3, 1, 1, 2));
    expect((s[1].shots, s[1].selfHits, s[1].hits, s[1].damage), (1, 1, 0, 0));
    expect([s[0].items, s[0].itemsUsed], [{Item.saw: 1}, 1]);
  });

  test('melhor sequência: cheio em rival e vazio em si contam, o resto zera', () {
    final m = table(GameMode.chaos, [V, V, C, V, V, V])
      ..shoot(0)
      ..shoot(0)
      ..shoot(1)
      ..turn = 0
      ..shoot(0)
      ..shoot(1)
      ..turn = 0
      ..shoot(0);
    expect(MatchStats.of(m.log)[0].bestStreak, 4);
  });

  test('por um fio: o maior risco de perder o round que saiu vazio', () {
    final m = table(GameMode.classic, [V, C, C, C])..lives[0] = 1;
    m.shoot(0);
    expect(MatchStats.of(m.log)[0].closestCall, .75);
  });

  test('quem já sabia não escapou por pouco; duas velas sem serra também não', () {
    final knew = table(GameMode.classic, [V, C], mine: [Item.magnifier])
      ..lives[0] = 1
      ..use(0, 0)
      ..shoot(0);
    expect(MatchStats.of(knew.log)[0].closestCall, 0);
    final safe = table(GameMode.classic, [V, C])..shoot(0);
    expect(MatchStats.of(safe.log)[0].closestCall, 0);
    final sawed = table(GameMode.classic, [V, C], mine: [Item.saw])
      ..use(0, 0)
      ..shoot(1);
    expect(MatchStats.of(sawed.log)[1].closestCall, .5);
  });

  test('disputas: conta quem ganhou; o disparo da corda dá dano, mas não é tiro', () {
    final m = table(GameMode.classic, [C, V, C], mine: [Item.rope, Item.rope, Item.sticks, Item.rope], his: [Item.saw])
      ..maxLives = 4
      ..lives.setAll(0, [4, 1])
      ..use(0, 0)
      ..settleRope(1)
      ..use(0, 1)
      ..settleRope(0)
      ..use(0, 2)
      ..settleSticks(1, 2)
      ..use(0, 3)
      ..settleRope(null);
    final s = MatchStats.of(m.log);
    expect((s[0].duelsWon, s[1].duelsWon), (1, 2));
    expect((s[0].damage, s[1].damage, s[0].shots, s[0].selfHits, s[1].hits), (0, 1, 0, 0, 0));
    expect((s[0].closestCall, s[1].closestCall), (0, .5), reason: 'um cheio e um vazio, na última vela');
    expect(s[0].items, {Item.rope: 3, Item.sticks: 1});
  });

  test('virada: vencer o round depois de estar 2 velas atrás', () {
    final m = table(GameMode.classic, [C, C, C, C, C])
      ..maxLives = 4
      ..lives.setAll(0, [3, 4]);
    m
      ..shoot(0) // 2 a 4
      ..shoot(1) // 2 a 3
      ..lives.setAll(0, [2, 1])
      ..shoot(1);
    m.finishRound();
    final s = MatchStats.of(m.log);
    expect((s[0].comebacks, s[0].widestComeback, s[1].comebacks), (1, 2, 0));
  });

  test('maior hesitação vem do palco; estouros contam', () {
    final m = table(GameMode.quick, [V, V, V])
      ..thought(const Duration(seconds: 3))
      ..shoot(1)
      ..thought(const Duration(seconds: 9))
      ..timeout()
      ..thought(const Duration(seconds: 1))
      ..shoot(0);
    final s = MatchStats.of(m.log);
    expect((s[0].longestThought, s[1].longestThought), (const Duration(seconds: 3), const Duration(seconds: 9)));
    expect((s[0].timeouts, s[1].timeouts), (0, 1));
  });

  test('sem registro nada é guardado', () {
    final m = Match(GameMode.classic, record: false)
      ..startRound(first: 0)
      ..load()
      ..thought(const Duration(seconds: 1))
      ..shoot(1);
    expect(m.log, isEmpty);
  });
}
