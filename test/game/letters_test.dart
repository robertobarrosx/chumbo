import 'dart:convert';
import 'dart:math';

import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

/// A finished match won by [winner].
Match won(int winner) {
  final m = Match(GameMode.wager, rng: Random(1));
  m.startRound(first: winner);
  m.lives[1 - winner] = 0;
  m.finishRound();
  return m;
}

/// The bill of a match against the house, won or lost.
Match housed({required bool won, int asked = 0, int inTune = 0}) {
  final m = Match(GameMode.house, rng: Random(1))..startRound(first: 0);
  won ? m.flames = 0 : m.lives[0] = 0;
  m
    ..asked = asked
    ..inTune = inTune
    ..finishRound();
  return m;
}

Ledger reopened(Ledger l) => Ledger.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map);

void main() {
  group('gaveta', () {
    test('cada carta chega na sua partida, uma de cada vez', () {
      expect([for (final g in Gift.values) g.after], [1, 2, 4, 7, 11, 16, 22]);
      final l = Ledger(), opened = <int, Gift>{};
      expect([l.due, l.matchesToNext, l.gifts], [null, 1, <Gift>{}]);
      for (var n = 1; n <= 30; n++) {
        l.record(won(0), const ['', '']);
        if (l.due case final g?) {
          opened[n] = g;
          expect(l.matchesToNext, 0);
          l.openLetter();
          expect([l.due, l.gifts], [null, {...opened.values}]);
        }
      }
      expect(opened, {for (final g in Gift.values) g.after: g});
      expect((l.opened, l.matchesToNext), (7, null));
      l.openLetter();
      expect(l.opened, 7);
    });

    test('quem já jogava antes recebe uma por partida até pôr em dia', () {
      final l = Ledger.fromJson(const {'version': 1, 'matches': 9});
      expect(l.opened, 0, reason: 'o salvamento de antes não tinha cartas');
      final got = <Gift>[];
      for (var n = 9; l.opened < 5; n++) {
        expect(l.matches, n);
        got.add(l.due!);
        l.openLetter();
        expect(l.due, null, reason: 'no máximo uma por partida');
        expect(l.matchesToNext, greaterThan(0));
        l.openLetter();
        expect(l.opened, got.length, reason: 'sem carta esperando, nada se abre');
        l.record(won(0), const ['Ana', 'Bia']);
      }
      expect(got, Gift.values.take(5));
      expect((l.matches, l.due, l.matchesToNext), (14, null, 2));
    });

    test('carta que ninguém terminou de ler continua lacrada, e nada se perde ao salvar', () {
      final l = Ledger()..record(won(0), const ['', '']);
      final again = reopened(l);
      expect((again.due, again.opened), (Gift.saint, 0));
      again.openLetter();
      final later = reopened(again);
      expect([later.due, later.opened, later.matchesToNext, later.gifts], [null, 1, 1, {Gift.saint}]);
    });

    test('abrir a gaveta libera tudo, e as cartas continuam no seu tempo', () {
      final l = Ledger()..[Option.openDrawer] = true;
      expect([l.gifts, l.opened, l.due], [{...Gift.values}, 0, null]);
      l.record(won(0), const ['', '']);
      expect(l.due, Gift.saint);
      l[Option.openDrawer] = false;
      expect(l.gifts, isEmpty);
    });

    test('estrago no salvamento não derruba nem tranca a gaveta', () {
      for (final junk in ['x', -3, 1e12, null, [], 2.5, true]) {
        final l = Ledger.fromJson({'matches': 12, 'opened': junk, 'openedAt': junk, 'owners': junk});
        expect(l.opened, inInclusiveRange(0, 7), reason: '$junk');
        l.record(won(0), const ['', '']);
        expect(l.due == null, l.opened == 7, reason: '$junk');
        expect(l.owners, null);
      }
      final l = Ledger.fromJson(const {'matches': 3, 'opened': 99, 'openedAt': 99});
      expect((l.opened, l.due, l.gifts.length), (7, null, 7));
    });

    test('a sétima guarda a noite em que foi aberta, e só ela', () {
      final l = Ledger(), night = DateTime(2026, 12, 24, 23, 40);
      while (l.opened < 7) {
        l.record(won(0), const ['', '']);
        if (l.due == null) continue;
        final last = l.due == Gift.owners;
        l.openLetter(last ? night : DateTime(2000));
        expect(l.night, last ? night : null);
      }
      expect(reopened(l).night, night);
      l.openLetter(DateTime(2030));
      expect(l.night, night, reason: 'não havia carta esperando');
      for (final junk in ['x', '2026-12-24T23:4', '', -3, true, [], {}, null]) {
        expect(Ledger.fromJson({'matches': 4, 'night': junk}).night, null, reason: '$junk');
      }
    });

    test('as chaves das cartas começam desligadas e ficam como a pessoa deixou', () {
      const keys = [Option.openDrawer, Option.lawful, Option.stakes];
      final l = Ledger();
      expect([for (final o in keys) l[o]], [false, false, false]);
      l[Option.stakes] = true;
      expect([for (final o in keys) reopened(l)[o]], [false, false, true]);
    });

    test('os donos do bar ficam gravados', () {
      final l = Ledger()..owners = [' Ana ', 'Zé'];
      expect(reopened(l).owners, ['Ana', 'Zé']);
      l.owners = null;
      expect(reopened(l).owners, null);
      for (final bad in [
        ['Ana'],
        ['Ana', 3],
        ['', 'Zé'],
        ['Ana', 'ana'],
      ]) {
        expect(Ledger.fromJson({'owners': bad}).owners, null);
      }
    });
  });

  group('fiado', () {
    const two = ['Ana', 'Zé'];
    List<(String, String, int)> open(Page p) => [for (final d in p.debts) (p.debtor(d), d.what, d.times)];

    test('quem perde deve; a mesma aposta de novo é dobro ou nada', () {
      final l = Ledger(), page = l.record(won(0), two, stake: ' lavar a louça ')!;
      expect(open(page), [('Zé', 'lavar a louça', 1)]);
      expect(page.creditor(page.debts.single), 'Ana');
      expect(l.owed, (who: 1, what: 'lavar a louça', times: 1));
      l.record(won(0), two, stake: 'Lavar a louca');
      expect(open(page), [('Zé', 'lavar a louça', 2)]);
      expect(l.owed!.times, 2);
      l.record(won(1), two, stake: 'lavar a louça');
      expect(open(page), isEmpty, reason: 'quem devia ganhou: nada fica, nem do outro lado');
      expect(l.owed, (who: 0, what: 'lavar a louça', times: 0));
      l.record(won(1), two, stake: 'lavar a louça');
      expect(open(page), [('Ana', 'lavar a louça', 1)]);
    });

    test('vale por pessoa, não por cadeira', () {
      final l = Ledger(), page = l.record(won(0), two, stake: 'passar o café')!;
      l.record(won(1), const ['Zé', 'Ana'], stake: 'passar o café');
      expect(open(page), [('Zé', 'passar o café', 2)]);
      expect(l.owed, (who: 0, what: 'passar o café', times: 2));
    });

    test('mudar a aposta não mexe na dívida aberta, e jogar por nada também não', () {
      final l = Ledger(), page = l.record(won(0), two, stake: 'lavar a louça')!;
      l.record(won(1), two, stake: 'buscar o pão');
      expect(open(page), [('Ana', 'buscar o pão', 1), ('Zé', 'lavar a louça', 1)]);
      l
        ..record(won(1), two)
        ..record(won(1), two, stake: '  ');
      expect(open(page), hasLength(2));
      expect(l.owed, null);
      l.record(won(1), two, stake: 'lavar a louça');
      expect(open(page), [('Ana', 'buscar o pão', 1)]);
    });

    test('quem recebe risca uma vez de cada vez', () {
      final l = Ledger();
      final page = l.record(won(0), two, stake: 'escolher o filme')!;
      l.record(won(0), two, stake: 'escolher o filme');
      l.settle(page, page.debts.single);
      expect(open(page), [('Zé', 'escolher o filme', 1)]);
      l.settle(page, page.debts.single);
      expect(open(page), isEmpty);
    });

    test('visitas jogam valendo sem página, e o dobro ou nada vale enquanto ficam na mesa', () {
      final l = Ledger();
      expect(l.record(won(0), const ['', ''], stake: 'buscar o pão'), null);
      expect(l.owed, (who: 1, what: 'buscar o pão', times: 1));
      l.record(won(0), const ['', ''], stake: 'buscar o pão');
      expect(l.owed!.times, 2);
      l.record(won(1), const ['', ''], stake: 'buscar o pão');
      expect(l.owed, (who: 0, what: 'buscar o pão', times: 0));
      l.record(won(1), const ['', ''], stake: 'buscar o pão');
      expect(l.owed, (who: 0, what: 'buscar o pão', times: 1));
      l
        ..owed = null
        ..record(won(1), const ['', ''], stake: 'buscar o pão');
      expect(l.owed!.times, 1, reason: 'levantaram da mesa');
      expect([l.recent, reopened(l).owed], [isEmpty, null]);
    });

    test('contra a Casa ninguém deve a ninguém', () {
      final l = Ledger()..record(won(0), two, stake: 'lavar a louça');
      final page = l.record(housed(won: false), two, stake: 'lavar a louça')!;
      expect([open(page), l.owed], [[('Zé', 'lavar a louça', 1)], null]);
    });

    test('sobrevive ao salvamento, e linha estragada some sozinha', () {
      final l = Ledger(), at = DateTime(2026, 12, 24, 23);
      l
        ..record(won(0), two, stake: 'lavar a louça', at: at)
        ..record(won(0), two, stake: 'buscar o pão', at: at);
      final json = jsonDecode(jsonEncode(l.toJson())) as Map;
      final page = Ledger.fromJson(json).recent.single;
      expect(open(page), [('Zé', 'buscar o pão', 1), ('Zé', 'lavar a louça', 1)]);
      expect(page.debts.first.at, at);
      final debts = ((json['pages'] as List).single as Map)['debts'] as List;
      (debts[0] as Map)['times'] = 'muitas';
      debts.addAll([
        null,
        7,
        {'who': 0, 'what': '', 'times': 1, 'at': '$at'},
        {'who': 9, 'what': 'passar o café', 'times': 3, 'at': '$at'},
        {'who': 0, 'what': 'regar a planta', 'times': 1, 'at': 'ontem'},
      ]);
      expect(open(Ledger.fromJson(json).recent.single), [('Zé', 'lavar a louça', 1), ('Ana', 'passar o café', 3)]);
    });
  });

  test('partida contra a Casa conta para as cartas e tem a sua conta na página', () {
    const two = ['Ana', 'Zé'];
    final l = Ledger()..record(won(0), two);
    final page = l.record(housed(won: true, asked: 7, inTune: 5), two)!;
    l.record(housed(won: false, asked: 4, inTune: 1), two);
    expect((page.houseWon, page.houseLost, page.asked, page.inTune), (1, 1, 11, 6));
    expect((page.holder, page.streak, page.wins('Ana'), page.wins('Zé')), ('Ana', 1, 1, 0));
    expect((l.matches, l.lastMode, page.last!.mode), (3, GameMode.house, GameMode.house));
    final again = reopened(l).recent.single;
    expect((again.houseWon, again.houseLost, again.asked, again.inTune), (1, 1, 11, 6));
  });

  group('presente na mesa', () {
    final turns = {GameMode.quick, GameMode.classic, GameMode.chaos};

    test('receive diz se já vale nesta partida', () {
      final now = {
        for (final g in Gift.values)
          g: {
            for (final mode in GameMode.values)
              if (Match(mode, rng: Random(1)).receive(g)) mode,
          },
      };
      expect(now, {
        Gift.saint: {...turns, GameMode.house},
        Gift.tab: {...GameMode.values},
        Gift.watch: turns,
        Gift.laws: turns,
        Gift.house: {GameMode.house},
        Gift.lawful: {GameMode.quick, GameMode.classic},
        Gift.owners: {...GameMode.values},
      });
    });

    test('item novo vai para as duas bandejas na primeira carga, e só nela', () {
      for (final mode in turns) {
        for (final (gift, item) in [(Gift.saint, Item.saint), (Gift.watch, Item.watch)]) {
          final m = Match(mode, rng: Random(2))
            ..receive(gift)
            ..startRound(first: 0);
          final l = m.load();
          expect(l.gift, item);
          for (var p = 0; p < 2; p++) {
            expect(l.dealt[p].first, (0, item), reason: '${mode.name} ${item.name}');
            expect(l.dealt[p], hasLength(1 + mode.rounds.first.itemsPerLoad));
          }
          m.chamber.clear();
          expect(m.load().gift, null);
        }
      }
    });

    test('as leis novas vêm nas duas primeiras cargas, em ordem, e depois volta ao normal', () {
      for (final mode in turns) {
        final m = Match(mode, rng: Random(3))
          ..receive(Gift.laws)
          ..startRound(first: 0);
        final laws = <Law?>[];
        for (var i = 0; i < 6; i++) {
          m.chamber.clear();
          laws.add(m.load().law);
        }
        expect(laws.take(2), [Law.troco, Law.silencio], reason: mode.name);
        final rest = laws.skip(2);
        expect(rest, mode.laws ? everyElement(isNotNull) : everyElement(isNull), reason: mode.name);
        expect(rest, isNot(anyOf(contains(Law.troco), contains(Law.silencio))), reason: 'acabaram de vir');
      }
    });

    test('a chave das leis só pega nas mesas que não têm lei', () {
      for (final mode in GameMode.values) {
        final plain = mode == GameMode.quick || mode == GameMode.classic;
        expect(Match(mode, lawful: true).lawful, plain || mode == GameMode.chaos, reason: mode.name);
        expect(Match(mode).lawful, mode == GameMode.chaos);
        final m = Match(mode, rng: Random(1), gifts: all)..receive(Gift.lawful);
        expect(m.lawful, plain || mode == GameMode.chaos);
      }
    });

    test('a partida não mexe no conjunto que recebeu', () {
      final given = {Gift.saint};
      Match(GameMode.classic, gifts: given).receive(Gift.watch);
      expect(given, {Gift.saint});
    });
  });
}
