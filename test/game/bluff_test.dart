import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

Match face([int seed = 1]) => Match(GameMode.bluff, rng: Random(seed))..startRound(first: 0);

/// Plays one exchange with [secret] in the gun.
BluffResult exchange(Match m, Shell secret, Shell word, {required bool face, bool forced = false}) {
  m.bluffBegin();
  if (m.secretFor(m.loader) != secret) m.bluffToggle();
  m.bluffSay(word);
  return m.bluffAnswer(face: face, forced: forced);
}

void main() {
  test('cada pessoa começa com 4 velas e uma serra', () {
    final m = face();
    expect([m.lives, m.items[0].nonNulls, m.items[1].nonNulls], [[4, 4], [Item.saw], [Item.saw]]);
  });

  test('a tabela: quem perde vela em cada casa', () {
    for (final (secret, faced, loser, fear) in [
      (C, true, 1, false),
      (C, false, 0, false),
      (V, true, null, false),
      (V, false, 1, true),
    ]) {
      final m = face();
      final r = exchange(m, secret, C, face: faced);
      expect((r.loser, r.byFear, r.damage), (loser, fear, loser == null ? 0 : 1), reason: '$secret $faced');
      expect((r.shot!.shell, r.shot!.shooter, r.shot!.target), (secret, 1, faced ? 1 : 0));
      expect(r.shot!.damage, secret == C ? 1 : 0, reason: 'medo não é tiro');
      expect((r.lied, r.stuck), (secret == V, secret == V && !faced));
    }
  });

  test('os papéis sempre se invertem, e só quem carrega vê o segredo', () {
    final m = face();
    for (var i = 0; i < 5; i++) {
      final b = m.bluffBegin();
      expect((b.loader, m.turn, m.fuseSeconds), (i % 2, i % 2, 20));
      expect((m.secretFor(i % 2) != null, m.secretFor(1 - i % 2)), (true, null));
      m.bluffSay(V);
      expect((m.turn, m.fuseSeconds, m.said), (1 - i % 2, 25, V));
      expect((m.secretFor(i % 2) != null, m.secretFor(1 - i % 2)), (true, null));
      m.bluffAnswer(face: true);
      expect((m.secretFor(0), m.secretFor(1)), (null, null));
    }
    expect(m.bluffLog.map((r) => r.loader), [0, 1, 0, 1, 0]);
  });

  test('trocar inverte, e o ponto de partida é aleatório', () {
    final starts = <Shell>{};
    for (var s = 0; s < 20; s++) {
      final m = face(s)..bluffBegin();
      final a = m.secretFor(0)!;
      starts.add(a);
      m.bluffToggle();
      expect(m.secretFor(0), a == C ? V : C);
    }
    expect(starts, {C, V});
  });

  test('silêncio custa uma vela a quem carrega, sem mostrar o cartucho', () {
    final m = face()..bluffBegin();
    final r = m.bluffMute();
    expect((r.bySilence, r.loser, r.damage, m.lives[0], m.loader), (true, 0, 1, 3, 1));
    expect((r.shot, r.said, r.lied, r.faced), (null, null, null, null));
  });

  test('serra: quem carrega antes da palavra, quem recebe antes de decidir', () {
    final m = face()
      ..bluffBegin()
      ..use(0, 0);
    expect(m.blocked(Item.saw), 'O cano já está serrado');
    if (m.secretFor(0) == C) m.bluffToggle();
    m.bluffSay(C);
    expect(m.blocked(Item.saw), 'O cano já está serrado', reason: 'uma serra por troca');
    final fear = m.bluffAnswer(face: false);
    expect([fear.byFear, fear.damage, m.lives, m.sawed], [true, 2, [4, 2], false]);

    m.bluffBegin();
    if (m.secretFor(1) == V) m.bluffToggle();
    m.bluffSay(V);
    expect(held(m, m.turn), 0, reason: 'a serra de quem recebe agora já foi');
    final hit = m.bluffAnswer(face: true);
    expect((hit.damage, hit.stuck), (1, true));

    m.bluffBegin();
    if (m.secretFor(0) == V) m.bluffToggle();
    m.bluffSay(C);
    m.use(1, 0);
    final back = m.bluffAnswer(face: false);
    expect([back.shot!.wasSawed, back.loser, back.damage, m.lives], [true, 0, 2, [1, 2]]);
  });

  test('silêncio com o cano serrado custa duas', () {
    final m = face()
      ..bluffBegin()
      ..use(0, 0);
    expect(m.bluffMute().damage, 2);
  });

  test('calmaria: depois de 3 vazios encarados valem 2 até alguém perder vela', () {
    final m = face();
    for (var i = 0; i < 3; i++) {
      expect(exchange(m, V, V, face: true).loser, isNull);
    }
    expect(m.calm, 3);
    expect(m.bluffBegin().sawedByHouse, true);
    expect(m.blocked(Item.saw), isNotNull);
    if (m.secretFor(m.loader) == C) m.bluffToggle();
    m.bluffSay(V);
    m.bluffAnswer(face: true);
    expect((m.calm, m.sawed), (4, false));
    final r = exchange(m, C, C, face: true);
    expect((r.damage, r.shot!.wasSawed, m.calm), (2, true, 0));
    expect(m.bluffBegin().sawedByHouse, false);
  });

  test('dano 2 em quem tem 1 vela apaga 1 e acaba', () {
    final m = face()..lives[1] = 1;
    m
      ..bluffBegin()
      ..use(0, 0);
    if (m.secretFor(0) == V) m.bluffToggle();
    m.bluffSay(C);
    final r = m.bluffAnswer(face: true);
    expect([r.damage, r.killed, m.roundOver, m.lives], [1, true, true, [4, 0]]);
  });

  test('golpe final: medo, silêncio, tiro em si, tiro devolvido, estouro', () {
    FinalBlow end(void Function(Match m) last) {
      final m = face()..lives.setAll(0, [1, 1]);
      last(m);
      m.finishRound();
      return m.summary().blow;
    }

    expect(end((m) => exchange(m, V, C, face: false)), FinalBlow.fear);
    expect(end((m) => exchange(m, C, C, face: true)), FinalBlow.self);
    expect(end((m) => exchange(m, C, C, face: false)), FinalBlow.rival);
    expect(end((m) => exchange(m, C, C, face: true, forced: true)), FinalBlow.timeout);
    expect(
      end((m) => m
        ..bluffBegin()
        ..bluffMute()),
      FinalBlow.silence,
    );
  });

  test('mentiras contadas e mentiras que colaram, por pessoa', () {
    final m = face();
    exchange(m, V, C, face: false); // 0 mentiu e colou
    exchange(m, V, C, face: true); // 1 mentiu à toa
    exchange(m, C, V, face: false); // 0 mentiu e pagou
    exchange(m, C, C, face: true); // 1 falou a verdade
    exchange(m, C, V, face: true); // 0 mentiu e colou
    m.finishRound();
    final s = m.summary();
    expect([s.lies, s.stuckLies], [[3, 1], [2, 0]]);
  });
}
