import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ledger_test.dart' show reopened, won;

/// A notebook where these two have played once and know there is a drawer.
Ledger known({int opened = 1}) {
  final l = Ledger()..record(won(0), ['Ana', 'Beto']);
  while (l.opened < opened) {
    l
      ..matches += 20
      ..openLetter();
  }
  return l;
}

final december = DateTime(2026, 12, 30, 23, 40), january = DateTime(2027, 1, 9, 21);

void main() {
  const two = ['Ana', 'Beto'], lines = ['Você ainda me deve um café.', 'Eu deixei você ganhar.'];

  group('a carta de vocês', () {
    test('só quem tem página, e já abriu uma carta aqui, acha papel na gaveta', () {
      expect(known(opened: 0).writes(two), isFalse, reason: 'ninguém sabe ainda que há uma gaveta');
      final l = known();
      expect(l.writes(two), isTrue);
      expect(l.writes(['beto ', 'ANA']), isTrue);
      expect(l.writes(['Ana', 'Caio']), isFalse, reason: 'nunca jogaram');
      expect(l.writes(['', 'Beto']), isFalse, reason: 'visita');
      l.write(['Ana', 'Caio'], lines);
      l.write(['', ''], lines);
      expect(l.recent.every((p) => p.own == null), isTrue);
    });

    test('a Mesa fala do papel a quem já jogou bastante, três vezes se tanto, com partidas no meio', () {
      var l = known();
      void play(int n) {
        for (var i = 0; i < n; i++) {
          l.record(won(0), two);
        }
        while (l.due != null) {
          l.openLetter();
        }
      }

      play(3);
      expect(l.mentionsPaper(two), isFalse, reason: 'jogaram quatro');
      play(1);
      for (var i = 0; i < 3; i++) {
        expect(l.mentionsPaper(two), isTrue, reason: 'vez ${i + 1}');
        expect(l.mentionsPaper(['', '']), isFalse);
        expect(l.mentionsPaper(['Ana', 'Caio']), isFalse, reason: 'nunca jogaram');
        l.paperMentioned();
        l = reopened(l);
        expect(l.mentionsPaper(two), isFalse, reason: 'acabaram de ouvir');
        play(1);
        expect(l.mentionsPaper(two), isFalse);
        play(1);
      }
      play(30);
      expect(l.mentionsPaper(two), isFalse, reason: 'quem quis saber já sabe');
    });

    test('ninguém ouve falar do papel depois de encostar nele, nem quem já escreveu', () {
      Ledger often() {
        final l = known(opened: Gift.values.length);
        for (var i = 0; i < 6; i++) {
          l.record(won(0), two);
        }
        return l;
      }

      final found = often()..paperFound();
      expect(reopened(found).mentionsPaper(two), isFalse);
      final once = often()
        ..paperMentioned()
        ..record(won(0), two)
        ..record(won(0), two);
      expect(once.mentionsPaper(two), isTrue);
      expect(reopened(once..paperFound()).mentionsPaper(two), isFalse);

      final wrote = often()..write(two, lines, december);
      expect(wrote.mentionsPaper(two), isFalse, reason: 'a deles está a caminho');
      for (var i = 0; i < Own.matches; i++) {
        wrote.record(won(0), two);
      }
      wrote.ownRead(two, january);
      expect(wrote.writes(two), isTrue);
      expect(wrote.mentionsPaper(two), isFalse, reason: 'já sabem o caminho');
    });

    test('guarda a linha de cada pessoa, em qualquer cadeira, e volta a mesma do aparelho', () {
      final l = known()..write(['BETO', 'ana'], [lines[1], '  Você ainda\n me  deve um café. '], december);
      for (final it in [l, reopened(l)]) {
        final page = it.page('Ana', 'Beto')!, own = page.own!;
        expect([page.wrote(own, 'Ana'), page.wrote(own, 'béto')], lines);
        expect((own.at, own.read, own.wait), (december, null, Own.matches));
        expect(it.writes(two), isFalse, reason: 'uma por vez');
      }
      l.write(two, ['outra', 'outra']);
      expect(l.page('Ana', 'Beto')!.wrote(l.page('Ana', 'Beto')!.own!, 'Ana'), lines[0]);
    });

    test('sem linha de alguém não há o que lacrar, e ninguém passa de noventa letras', () {
      final l = known();
      for (final blank in ['', '   ', '\n']) {
        l.write(two, ['oi', blank]);
        expect(l.page('Ana', 'Beto')!.own, isNull);
      }
      l.write(two, ['a' * 2000, 'ç' * 90]);
      final page = l.page('Ana', 'Beto')!;
      expect(page.wrote(page.own!, 'Ana'), 'a' * 90);
      expect(page.wrote(page.own!, 'Beto'), 'ç' * 90);
    });

    test('volta na décima partida dos dois depois dela, e só deles', () {
      var l = known()..write(two, lines, december);
      l.record(won(0), ['Ana', 'Caio']);
      l.record(won(0), ['', '']);
      expect(l.page('Ana', 'Beto')!.own!.wait, 9, reason: 'as partidas dos outros não contam');
      for (var i = 0; i < Own.matches; i++) {
        l.openLetter();
        expect(l.ownDue(two, january), isNull, reason: 'faltam ${Own.matches - i}');
        l.record(won(i % 2, mode: i.isEven ? GameMode.classic : GameMode.chaos), i.isEven ? two : ['Beto', 'Ana']);
        l = reopened(l);
      }
      while (l.due != null) {
        expect(l.ownDue(two, january), isNull, reason: 'a da casa vai na frente');
        l.openLetter();
      }
      expect(l.ownDue(two, january), isNotNull);
      expect(l.ownDue(['Ana', 'Caio'], january), isNull);
      l.record(won(0), two);
      l.openLetter();
      expect(l.ownDue(two, january), isNotNull, reason: 'quem não abriu hoje abre na outra');
    });

    test('nunca na noite em que foi escrita, nem com o relógio atrasado', () {
      final l = known(opened: Gift.values.length)..write(two, lines, december);
      for (var i = 0; i < Own.matches; i++) {
        l.record(won(0), two);
      }
      expect(l.ownDue(two, december.add(const Duration(hours: 5))), isNull);
      expect(l.ownDue(two, december.add(const Duration(hours: 13))), isNotNull);
      expect(l.ownDue(two, december.subtract(const Duration(days: 40))), isNotNull, reason: 'o relógio voltou, a carta não some');
    });

    test('lida, fica na gaveta, da mais nova para a mais velha, e cabe outra folha', () {
      var l = known(opened: Gift.values.length);
      for (final (i, year) in const [(0, 2026), (1, 2027)]) {
        l.write(two, ['de Ana $i', 'de Beto $i'], DateTime(year, 5));
        for (var i = 0; i < Own.matches; i++) {
          l.record(won(0), two);
        }
        l.ownRead(two, DateTime(year, 8));
        l = reopened(l);
        expect(l.writes(two), isTrue);
      }
      final page = l.page('Ana', 'Beto')!;
      expect([for (final it in page.kept) page.wrote(it, 'Beto')], ['de Beto 1', 'de Beto 0']);
      expect([for (final it in page.kept) (it.at.year, it.read!.month)], [(2027, 8), (2026, 8)]);
      l.ownRead(two);
      expect(page.kept.length, 2, reason: 'sem carta lacrada não há o que ler');
      l.erase(page);
      expect(reopened(l).page('Ana', 'Beto'), isNull, reason: 'a página leva as cartas junto');
    });

    test('uma carta estragada some sozinha, e a página fica', () {
      final l = known()..write(two, lines, december), json = l.toJson();
      final page = (json['pages']! as List).first as Map;
      for (final junk in <Object?>[
        3,
        {'lines': ['só uma'], 'at': '2026-12-30'},
        {'lines': ['a', ''], 'at': '2026-12-30'},
        {'lines': ['a', 'b'], 'at': 'ontem'},
        {'at': '2026-12-30'},
      ]) {
        page['own'] = junk;
        page['kept'] = [junk];
        final it = Ledger.fromJson(json).page('Ana', 'Beto')!;
        expect((it.own, it.kept.length, it.wins('Ana')), (null, 0, 1), reason: '$junk');
      }
      page['own'] = {'lines': ['a', 'b'], 'at': '2026-12-30T10:00:00.000', 'wait': 4000};
      expect(Ledger.fromJson(json).page('Ana', 'Beto')!.own!.wait, Own.matches);
    });

    test('conta as partidas da dupla em qualquer mesa', () {
      final l = known();
      expect(l.page('Ana', 'Beto')!.played, 1);
      l.record(won(1, mode: GameMode.quick), two);
      expect(l.page('Ana', 'Beto')!.played, 2);
    });
  });
}
