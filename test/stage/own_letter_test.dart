import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/ui/letters/address.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The letter that a pair once sealed for itself, on the table (`docs/CARTAS.md`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const hers = 'Se você está lendo isto, ainda me deve um café.', his = 'Eu deixei você ganhar uma vez. Uma só.';

  /// The notebook of [Sim]'s pair, whose letter is [wait] matches away.
  Ledger book({int wait = 0, int opened = 7}) => Ledger.fromJson({
    'matches': 40,
    'opened': opened,
    'openedAt': 1,
    'pages': [
      {
        'people': [
          {'name': 'Cinza', 'wins': {'classic': 9}},
          {'name': 'Brasa', 'wins': {'classic': 8}},
        ],
        'own': {'lines': [his, hers], 'at': '2026-10-02T22:10:00', 'wait': wait},
      },
    ],
  });

  Sim sit(Ledger l, {bool hands = false}) {
    final s = Sim(GameMode.classic, 4, gifts: l.gifts)..hands = hands;
    s.d
      ..ledger = l
      ..ours = (() => l.ownDue(s.d.names))
      ..next = (() => l.due)
      ..onOver = (() => l.record(s.m, s.d.names));
    return s;
  }

  test('cada pessoa lê o que a outra escreveu, e a carta volta para a gaveta', () async {
    final l = book(), s = sit(l), d = s.d, page = l.page('Brasa', 'Cinza')!;
    d.play(own: l.ownDue(d.names), guise: GameMode.classic);
    await s.until(() => d.letter != null);
    expect(d.letter!.lines, [his, hers], reason: 'Brasa está no assento 0 e lê o que Cinza escreveu');
    expect((d.letter!.gift, d.letter!.wrote), (null, DateTime(2026, 10, 2, 22, 10)));
    await s.until(() => d.caption != null, within: 3);
    expect(falas[Fala.cartaDeVoces], contains(d.caption!.text));

    // Um polegar só esquenta a cera.
    await s.until(() => d.letter!.step == LetterStep.sealed);
    d.thumbDown(0, s.now);
    await s.run(3);
    expect(d.letter!.step, LetterStep.sealed);
    d.thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading, within: 5);
    d
      ..thumbUp(0, s.now)
      ..thumbUp(1, s.now);
    expect(page.own, isNotNull, reason: 'ninguém leu ainda');

    // Nada pede os polegares enquanto o lápis corre, nem no instante em que ele para.
    await s.until(() => d.letter!.written, within: 5);
    expect(d.marks, isNull);
    await s.until(() => d.marks != null, within: 3);
    expect(d.marks!.label, Rotulo.guardem);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter == null, within: 5);
    expect((page.own, page.kept.length), (null, 1));
    expect(page.wrote(page.kept.single, 'Brasa'), hers);
    expect(s.stage.props, isEmpty);
    await s.until(() => d.caption != null, within: 2);
    expect(falas[Fala.cartaDeVocesLida], contains(d.caption!.text));

    // E a partida é como qualquer outra.
    s.hands = true;
    while (d.ending == null) {
      await s.step();
      s.check('depois da carta');
    }
    expect((d.arrived, d.oursNext), (null, false));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('o lápis leva o tempo do que se vê: uma família é um desenho só', () {
    const family = '👨‍👩‍👧‍👦';
    LetterView of(String a, [String b = 'Oi.']) => LetterView.own([Own.tidy(a), b], DateTime(2026, 10, 2), Address.ours('Ana', 'Beto'));
    expect(of(family * 10).letters, of('a' * 10).letters);
    expect(of('Oi.', family * Own.longest).letters, of('a' * Own.longest).letters, reason: 'dos dois lados');
  });

  test('a linha mais comprida que cabe segura as duas pessoas por oito segundos, e não mais', () async {
    for (final line in ['a' * Own.longest, '👨‍👩‍👧‍👦' * Own.longest]) {
      final l = book(), s = sit(l), d = s.d;
      l.page('Brasa', 'Cinza')!;
      l.ownRead(d.names);
      l.write(d.names, [line, 'Oi.'], DateTime(2026, 10, 3));
      d.play(own: l.page('Brasa', 'Cinza')!.own, guise: GameMode.classic);
      await s.until(() => d.letter?.step == LetterStep.sealed);
      d
        ..thumbDown(0, s.now)
        ..thumbDown(1, s.now);
      await s.until(() => d.letter!.step == LetterStep.reading, within: 5);
      final from = s.t;
      await s.until(() => d.marks != null, within: 60);
      expect(s.t - from, inInclusiveRange(7, 8.1));
      d.dispose();
    }
  });

  test('quem levanta antes de guardar encontra a carta lacrada na outra noite', () async {
    final l = book(), s = sit(l), d = s.d;
    d.play(own: l.ownDue(d.names));
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading);
    d.end(After.leave);
    await s.run(9);
    expect(l.ownDue(d.names), isNotNull);
  });

  test('a conta da partida anterior avisa que chegou carta, e a da casa vai na frente', () async {
    for (final (opened, mine) in const [(7, true), (6, false)]) {
      final l = book(wait: 1, opened: opened), s = sit(l, hands: true), d = s.d..play(first: 0);
      while (d.ending == null) {
        await s.step();
      }
      expect((d.oursNext, d.arrived), (mine, mine ? null : Gift.values.last), reason: '$opened abertas');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
