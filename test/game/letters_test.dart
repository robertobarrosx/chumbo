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
Match housed({required bool won, int asked = 0, int inTune = 0, Cellar depth = Cellar.door}) {
  final m = Match(GameMode.house, rng: Random(1), depth: depth)..startRound(first: 0);
  won ? m.flames = 0 : m.lives[0] = 0;
  m
    ..asked = asked
    ..inTune = inTune
    ..finishRound();
  return m;
}

Ledger reopened(Ledger l) => Ledger.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map);

/// What a phone kept after thirteen matches of v7, written by the rules of v7.
const _v7 = '''
{"version":1,"pages":[{"people":[{"name":"Bia","wins":{"chaos":1,"bluff":1,"quick":1},"best":3,"draw":204,"lies":1,"stuck":1},{"name":"Ana","wins":{},
"best":0,"lies":2,"stuck":0}],"holder":0,"streak":3,"owed":true,"debts":[{"who":1,"what":"passar o café","times":1,"at":"2026-12-24T21:36:00.000"}],
"houseWon":0,"houseLost":1,"asked":7,"inTune":3,"mode":"house","blow":"rival","at":"2026-12-24T22:48:00.000"},{"people":[{"name":"Ana",
"wins":{"wager":1,"classic":2},"best":3,"draw":200,"lies":0,"stuck":0},{"name":"Zé","wins":{"classic":1,"quick":2},"best":3,"lies":0,"stuck":0}],
"holder":0,"streak":3,"owed":true,"debts":[{"who":0,"what":"lavar a louça","times":2,"at":"2026-12-24T21:18:00.000"}],"houseWon":1,"houseLost":1,
"asked":19,"inTune":12,"mode":"house","blow":"rival","at":"2026-12-24T22:39:00.000"}],"matches":13,"mode":"house","names":["Bia","Ana"],
"hints":["cheio","vazioEmSi","pavio","casa"],"opened":5,"openedAt":11,"options":{"vibration":false,"lawful":true}}
''';

/// Everything in [old] is still in [now], maybe with more around it.
void kept(Object? old, Object? now, [String at = '']) {
  if (old is Map && now is Map) {
    for (final MapEntry(:key, :value) in old.entries) {
      expect(now, contains(key), reason: at);
      kept(value, now[key], '$at/$key');
    }
  } else if (old is List && now is List) {
    expect(now, hasLength(old.length), reason: at);
    for (var i = 0; i < old.length; i++) {
      kept(old[i], now[i], '$at/$i');
    }
  } else {
    expect(now, old, reason: at);
  }
}

void main() {
  group('gaveta', () {
    /// Plays [n] matches and opens each letter as soon as it may be: what came, by
    /// how many matches were over by then.
    Map<int, Gift> letters(Ledger l, int n) {
      final opened = <int, Gift>{}, had = l.gifts;
      while (true) {
        if (l.due case final g?) {
          expect([opened, l.matchesToNext], [isNot(contains(l.matches)), 0]);
          opened[l.matches] = g;
          l.openLetter();
          expect([l.due, l.gifts], [null, {...had, ...opened.values}]);
        }
        if (n-- == 0) return opened;
        l.record(won(0), const ['', '']);
      }
    }

    test('cada carta chega na sua partida, uma de cada vez', () {
      final l = Ledger();
      expect([l.due, l.matchesToNext, l.gifts], [null, 1, <Gift>{}]);
      expect(letters(l, 30), {1: Gift.vest, 2: Gift.tab, 3: Gift.watch, 4: Gift.laws, 5: Gift.house, 8: Gift.lawful, 13: Gift.owners});
      expect((l.opened, l.matchesToNext), (7, null));
      l.openLetter();
      expect(l.opened, 7);
    });

    test('a primeira pode chegar no meio da primeira partida, e a segunda no fim dela', () {
      final l = Ledger();
      expect([l.midway, l.due], [Gift.vest, null]);
      l.openLetter();
      expect([l.opened, l.gifts, l.midway, l.due, l.matchesToNext], [1, {Gift.vest}, null, null, 1]);
      l.openLetter();
      expect(l.opened, 1, reason: 'a partida ainda não acabou');
      final again = reopened(l);
      expect([again.midway, again.due], [null, null], reason: 'levantaram sem terminar: ela não volta');
      expect(letters(again, 30), {1: Gift.tab, 2: Gift.watch, 3: Gift.laws, 4: Gift.house, 8: Gift.lawful, 13: Gift.owners}, reason: 'até a Casa, uma por partida');
      final late = Ledger()..record(won(0), const ['', '']);
      expect([late.midway, late.due], [null, Gift.vest], reason: 'a primeira partida não tinha meio');
    });

    test('a caderneta da v7 abre inteira, com as mesmas cartas', () {
      final old = jsonDecode(_v7) as Map, l = Ledger.fromJson(old);
      kept(old, jsonDecode(jsonEncode(l.toJson())));
      expect([l.matches, l.opened, l.gifts], [13, 5, {...Gift.values.take(5)}]);
      expect([l.midway, l.due], [null, Gift.lawful], reason: 'a sexta agora chega antes');
      expect(letters(l, 10), {13: Gift.lawful, 14: Gift.owners});
      // Ana and Zé had beaten the house, and its first step was the only one.
      expect([l.cellar, l.bottomed, l.page('Ana', 'Zé')!.houseBest, l.page('Ana', 'Bia')!.houseBest], [Cellar.blink, false, Cellar.door, null]);
    });

    test('de qualquer ponto da v7 ou da v9, nenhuma carta se repete nem se pula', () {
      for (final before in const [[1, 2, 4, 7, 11, 16, 22], [1, 1, 3, 5, 8, 12, 17]]) {
        for (var n = 0; n <= 30; n++) {
          // With the last letter read at once, or still waiting on the table.
          for (final slack in const [0, 1]) {
            final had = max(0, before.where((after) => after <= n).length - slack);
            final l = Ledger.fromJson({'version': 1, 'matches': n, if (had > 0) ...{'opened': had, 'openedAt': before[had - 1]}});
            expect(l.gifts, {...Gift.values.take(had)}, reason: '$n partidas');
            expect(letters(l, 40).values, Gift.values.skip(had), reason: '$n partidas');
          }
        }
      }
    });

    test('quantas partidas faltam para a carta da Casa, para quem já respondeu a uma pergunta dela', () {
      // The first came between two rounds, the second at the end of that match, and the house
      // asks its question at the end of the next one.
      final l = Ledger()..openLetter();
      expect(l.matchesTo(Gift.house), 4);
      l
        ..record(won(0), const ['', ''])
        ..openLetter()
        ..record(won(0), const ['', '']);
      expect([l.treats, l.due, l.matchesTo(Gift.house)], [true, Gift.watch, 2]);
      l.openLetter();
      expect(l.matchesTo(Gift.house), 2, reason: 'abrir a que esperava não encurta o caminho');
      for (var left = 1; left >= 0; left--) {
        l.record(won(0), const ['', '']);
        expect(l.matchesTo(Gift.house), left);
        l.openLetter();
      }
      expect([l.gifts.contains(Gift.house), l.matchesTo(Gift.house), l.matchesTo(Gift.vest)], [true, null, null]);

      // Whoever leaves one shut on the table has to wait for one more.
      final slow = Ledger()..record(won(0), const ['', ''])..record(won(0), const ['', '']);
      expect([slow.due, slow.matchesTo(Gift.vest), slow.matchesTo(Gift.house)], [Gift.vest, 0, 4]);
      // And it always tells the truth, whatever they had before.
      for (var n = 0; n <= 12; n++) {
        final it = Ledger.fromJson({'version': 1, 'matches': n}), wait = it.matchesTo(Gift.house)!;
        final at = letters(it, 20).entries.firstWhere((e) => e.value == Gift.house).key;
        expect(at - n, wait, reason: '$n partidas');
      }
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
      expect((l.matches, l.due, l.matchesToNext), (14, Gift.lawful, 0));
    });

    test('carta que ninguém terminou de ler continua lacrada, e nada se perde ao salvar', () {
      final l = Ledger()..record(won(0), const ['', '']);
      final again = reopened(l);
      expect((again.due, again.opened), (Gift.vest, 0));
      again.openLetter();
      final later = reopened(again);
      expect([later.due, later.opened, later.matchesToNext, later.gifts], [null, 1, 1, {Gift.vest}]);
    });

    test('abrir a gaveta libera tudo, e as cartas continuam no seu tempo', () {
      final l = Ledger()..[Option.openDrawer] = true;
      expect([l.gifts, l.opened, l.due], [{...Gift.values}, 0, null]);
      l.record(won(0), const ['', '']);
      expect(l.due, Gift.vest);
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

  group('o porão do aparelho', () {
    const two = ['Ana', 'Zé'];

    test('vencer no mais fundo abre o seguinte, e no último é chegar ao fundo', () {
      final l = Ledger();
      for (final d in Cellar.values) {
        expect([l.cellar, l.bottomed], [d, false]);
        l.record(housed(won: false, depth: d), two);
        expect([l.cellar, l.descended], [d, null]);
        // Whoever has no page goes down too.
        final page = l.record(housed(won: true, depth: d), d == Cellar.lean ? const ['', ''] : two);
        expect([l.cellar, l.descended, l.bottomed], [d.next ?? d, d.next, d == Cellar.bottom]);
        expect(page?.houseBest, d == Cellar.lean ? null : d);
        final again = reopened(l);
        expect([again.cellar, again.descended, again.bottomed], [l.cellar, null, l.bottomed]);
      }
      l.record(housed(won: true, depth: Cellar.bottom), two);
      expect([l.cellar, l.descended, l.bottomed], [Cellar.bottom, null, true]);
    });

    test('vencer mais acima não abre nada nem apaga o mais fundo da dupla', () {
      final l = Ledger();
      for (final d in const [Cellar.door, Cellar.blink, Cellar.door]) {
        l.record(housed(won: true, depth: d), two);
      }
      expect([l.cellar, l.descended, l.page('Ana', 'Zé')!.houseBest], [Cellar.lean, null, Cellar.blink]);
      l.record(won(0), two);
      expect([l.cellar, l.descended], [Cellar.lean, null]);
    });

    test('com o campo estragado, vale o que as páginas contam', () {
      final l = Ledger();
      for (final d in Cellar.values) {
        l.record(housed(won: true, depth: d), two);
      }
      final json = jsonDecode(jsonEncode(l.toJson())) as Map
        ..['cellar'] = 'sótão'
        ..['bottomed'] = 7;
      expect([Ledger.fromJson(json).cellar, Ledger.fromJson(json).bottomed], [Cellar.bottom, true]);
      ((json['pages'] as List).single as Map)['houseBest'] = 3;
      expect([Ledger.fromJson(json).cellar, Ledger.fromJson(json).bottomed], [Cellar.blink, false]);
    });

    test('a luz da mesa fica guardada, dentro do que existe', () {
      final l = Ledger();
      for (final (set, got) in const [(2, 2), (9, Ledger.brightest), (-1, 0)]) {
        l.light = set;
        expect([l.light, reopened(l).light], [got, got]);
      }
      expect(Ledger.fromJson(const {'light': 'sol'}).light, 0);
    });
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
        Gift.vest: {...turns, GameMode.house},
        Gift.tab: {...GameMode.values},
        Gift.watch: turns,
        Gift.laws: turns,
        Gift.house: {GameMode.house},
        Gift.lawful: {GameMode.quick, GameMode.classic},
        Gift.owners: {...GameMode.values},
      });
      for (final MapEntry(key: g, value: modes) in now.entries) {
        for (final mode in GameMode.values) {
          expect(Match(mode, rng: Random(1)).reaches(g), modes.contains(mode), reason: 'e diz antes de abrir: ${g.name}, ${mode.name}');
        }
      }
    });

    test('item novo vai para as duas bandejas na primeira carga, e só nela', () {
      for (final mode in turns) {
        for (final (gift, item) in [(Gift.vest, Item.vest), (Gift.watch, Item.watch)]) {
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

    test('no meio da partida, vai com a primeira carga da rodada seguinte', () {
      for (final mode in turns.where((m) => m.winsNeeded > 1)) {
        final m = Match(mode, rng: Random(2))..startRound(first: 0);
        while (!m.roundOver) {
          if (m.chamber.isEmpty) m.load();
          randomMove(m, m.rng);
        }
        m.finishRound();
        expect(m.receive(Gift.vest), true);
        m.startRound(first: m.nextStarter!);
        final l = m.load();
        expect([l.gift, for (final d in l.dealt) d.first], [Item.vest, (0, Item.vest), (0, Item.vest)], reason: mode.name);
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
      final given = {Gift.vest};
      Match(GameMode.classic, gifts: given).receive(Gift.watch);
      expect(given, {Gift.vest});
    });
  });
}
