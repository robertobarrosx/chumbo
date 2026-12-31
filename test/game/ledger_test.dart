import 'dart:convert';
import 'dart:math';

import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// A finished match won by [winner].
Match won(int winner, {GameMode mode = GameMode.classic, FinalBlow blow = FinalBlow.rival}) {
  final m = Match(mode, rng: Random(1));
  while (!m.matchOver) {
    final loser = Match.other(winner);
    m.startRound(first: blow == FinalBlow.self ? loser : winner);
    m.lives[loser] = 1;
    m.chamber.add(Shell.live);
    m.shoot(loser);
    m.finishRound();
  }
  return m;
}

/// The same ledger after a trip through the storage.
Ledger reopened(Ledger l) => Ledger.fromJson(jsonDecode(jsonEncode(l.toJson())) as Map);

/// A save written by the rules of v8, before there was a calendar on the wall: thirty-one
/// matches, two pages, every letter, two debts and three steps of the cellar.
const _v8 =
    '{"version":1,'
    '"pages":[{"people":[{"name":"Bia","wins":{"quick":2,"classic":2,"chaos":1},"best":5,"lies":0,"stuck":0},{"name":"Caio","wins":{},"best":0,"lies":0,"stuck":0}],'
    '"holder":0,"streak":5,"owed":true,"houseWon":0,"houseLost":1,"asked":3,"inTune":3,"mode":"house","blow":"self","at":"2026-10-02T22:40:00.000"},'
    '{"people":[{"name":"Ana","wins":{"quick":4,"classic":5,"chaos":3},"best":2,"draw":231,"lies":0,"stuck":0},{"name":"José","wins":{"chaos":3,"quick":2,"classic":1},"best":1,"draw":198,"lies":0,"stuck":0}],'
    '"holder":0,"streak":1,"owed":true,"debts":[{"who":0,"what":"o café","times":1,"at":"2026-09-04T22:40:00.000"},{"who":1,"what":"a louça","times":2,"at":"2026-09-02T22:40:00.000"}],"houseWon":3,"houseLost":3,"asked":18,"inTune":18,"houseBest":"lean","mode":"house","blow":"rival","at":"2026-10-01T22:40:00.000"}],'
    '"matches":31,"mode":"house","names":["Bia","Caio"],"hints":["tocarItem","espiar","casa","casaOlho"],"opened":7,"openedAt":17,'
    '"tacks":[{"name":"Na Mosca","why":"Nove tiros, sete no alvo.","who":["Ana"],"at":"2026-09-03T22:40:00.000"},{"name":"Dedo Mole","why":"Três cliques seguidos.","at":"2026-10-03T22:40:00.000"}],"driven":1,'
    '"cellar":"mirror","light":2,"night":"2026-10-03T01:12:00.000","owners":["Ana","José"],"options":{"music":false,"lefty1":true}}';

/// The leaf of [day] after [steps] steps, over or not: at the end of the last one, it dawns.
Match leafed(Day day, int steps, {int asked = 0}) {
  final m = Match(GameMode.house, rng: Random(1), day: day)..startRound(first: 0);
  for (var i = 0; i < asked; i++) {
    m
      ..houseTurn = true
      ..houseAsks()
      ..houseFront(true, false)
      ..lives.setAll(0, [3, 3])
      ..flames = 3;
  }
  m.houseTurn = false;
  for (var i = 0; i < steps; i++) {
    m
      ..flames = 1
      ..chamber.clear()
      ..chamber.add(Shell.live)
      ..shoot(Match.house)
      ..houseTurn = false;
  }
  if (steps < 8) {
    m
      ..lives[m.turn] = 1
      ..chamber.clear()
      ..chamber.add(Shell.live)
      ..shoot(m.turn);
  }
  return m..finishRound();
}

/// A store that fails to read, to write, or both.
class Broken extends MemoryStore {
  final bool reads, writes;
  Broken(super.text, {this.reads = false, this.writes = false});
  @override
  Future<String?> read() => reads ? super.read() : throw StateError('no storage');
  @override
  Future<void> write(String text) => writes ? super.write(text) : throw StateError('no storage');
}

void main() {
  group('página', () {
    test('é a mesma em qualquer cadeira e de qualquer jeito que se escreva o nome', () {
      final l = Ledger();
      expect(l.page('Ana', 'José'), isNull);
      final page = l.record(won(0), ['Ana', 'José'])!;
      expect(l.record(won(0), ['  JOSE ', 'ana']), same(page));
      for (final (a, b) in [('Ana', 'José'), ('josé', 'ANA'), ('Jose', ' ana ')]) {
        expect(l.page(a, b), same(page));
      }
      expect(page.wins('Ana'), 1);
      expect(page.wins('José'), 1);
      expect([for (final a in page.people) a.name], ['ana', 'JOSE'], reason: 'como foi escrito da última vez');
      expect(l.page('Ana', 'Bia'), isNull);
      expect(l.recent, [page]);
    });

    test('conta vitórias por modo', () {
      final l = Ledger();
      l
        ..record(won(0), ['Ana', 'Bia'])
        ..record(won(1, mode: GameMode.quick), ['Ana', 'Bia'])
        ..record(won(1, mode: GameMode.quick), ['Ana', 'Bia']);
      final page = l.page('Bia', 'Ana')!;
      expect((page.wins('Ana'), page.wins('Bia')), (1, 2));
      expect(page.wins('Bia', GameMode.quick), 2);
      expect(page.wins('Bia', GameMode.classic), 0);
      expect(() => page.wins('Caio'), throwsStateError);
    });

    test('lembra como acabou a última partida', () {
      final l = Ledger(), at = DateTime(2026, 12, 24, 23, 59);
      final page = l.record(won(1, blow: FinalBlow.self), ['Ana', 'Bia'], at: at)!;
      expect(page.last, (mode: GameMode.classic, blow: FinalBlow.self, at: at));
    });

    test('guarda o saque mais rápido de cada pessoa', () {
      final l = Ledger();
      final page = l.record(won(0), ['Ana', 'Bia'], bestReaction: [240, null])!;
      expect((page['Ana'].fastestDraw, page['Bia'].fastestDraw), (240, null));
      l.record(won(0), ['Bia', 'Ana'], bestReaction: [310, 260]);
      expect((page['Ana'].fastestDraw, page['Bia'].fastestDraw), (240, 310));
      l.record(won(0), ['Ana', 'Bia'], bestReaction: [198, 0]);
      expect((page['Ana'].fastestDraw, page['Bia'].fastestDraw), (198, 310));
    });

    test('soma mentiras por pessoa, não por cadeira', () {
      // Seat 0 always lies and is always believed; seat 1 tells the truth.
      Match bluff() {
        final m = Match(GameMode.bluff)..startRound(first: 0);
        while (!m.roundOver) {
          m.bluffBegin();
          final secret = m.secretFor(m.loader)!, lie = Shell.values[1 - secret.index];
          final said = m.loader == 0 ? lie : secret;
          m
            ..bluffSay(said)
            ..bluffAnswer(face: said == Shell.blank);
        }
        return m..finishRound();
      }

      final l = Ledger();
      final page = l.record(bluff(), ['Ana', 'Bia'])!, ana = page['Ana'], bia = page['Bia'];
      expect(ana.lies, greaterThan(0));
      expect(bia.lies, 0);
      final before = ana.lies;
      l.record(bluff(), ['Bia', 'Ana']);
      expect(ana.lies, before, reason: 'desta vez Ana sentou no lado honesto');
      expect(bia.lies, greaterThan(0));
      expect((ana.stuckLies, bia.stuckLies), (ana.lies, bia.lies));
    });
  });

  test('a cápsula ganha risco a cada vitória e atravessa a mesa na derrota', () {
    final l = Ledger(), names = ['Ana', 'Bia'];
    final page = l.record(won(0), names)!;
    expect((page.holder, page.streak, page.broken), ('Ana', 1, 0));
    l
      ..record(won(0), names)
      ..record(won(1), ['Bia', 'Ana']);
    expect((page.holder, page.streak, page.broken), ('Ana', 3, 0));
    l.record(won(1), names);
    expect((page.holder, page.streak, page.broken), ('Bia', 1, 3));
    l.record(won(1), names);
    expect((page.holder, page.streak, page.broken), ('Bia', 2, 0));
    expect((page['Ana'].bestStreak, page['Bia'].bestStreak), (3, 2));
  });

  test('quem perdeu tem revanche a cobrar até cobrar', () {
    final l = Ledger();
    final page = l.record(won(0), ['Ana', 'Bia'])!;
    expect(page.pending, 'Bia');
    expect(reopened(l).recent.single.pending, 'Bia', reason: 'não expira');
    l.clearPending(page);
    expect(page.pending, isNull);
    expect(reopened(l).recent.single.pending, isNull);
    l.record(won(1), ['Ana', 'Bia']);
    expect(page.pending, 'Ana');
  });

  test('visita não deixa página, mas o aparelho conta a partida', () {
    final l = Ledger();
    for (final (a, b) in [('', ''), ('Ana', '  '), ('Visita', 'Bia'), ('Ana', 'ana')]) {
      expect(Ledger.guests(a, b), isTrue);
      expect(l.record(won(0, mode: GameMode.quick), [a, b]), isNull);
      expect(l.page(a, b), isNull);
    }
    expect(l.recent, isEmpty);
    expect((l.matches, l.lastMode), (4, GameMode.quick));
    expect(l.names, ['', '']);
  });

  test('páginas vêm da mais nova para a mais velha e podem ser arrancadas', () {
    final l = Ledger();
    final ab = l.record(won(0), ['Ana', 'Bia'])!, ac = l.record(won(0), ['Ana', 'Caio'])!;
    expect(l.recent, [ac, ab]);
    l.record(won(0), ['Bia', 'Ana']);
    expect(l.recent, [ab, ac]);
    expect(reopened(l).recent.first.wins('Bia'), 1);
    l.erase(ab);
    expect(l.recent, [ac]);
    expect(l.page('Ana', 'Bia'), isNull);
  });

  group('tachas', () {
    test('cada apelido entra uma vez, e fica com quem o ganhou', () {
      final l = Ledger();
      expect(l.nail('Na Mosca', 'Nove tiros, sete no alvo.', who: [' Ana '], at: DateTime(2026, 12, 24)), isTrue);
      expect(l.nail('Na Mosca', 'De novo.', who: ['Bia']), isFalse);
      expect(l.nail('Deu Zebra', 'Virou.', who: ['']), isTrue);
      expect([for (final t in l.tacks) (t.name, t.who.join())], [('Na Mosca', 'Ana'), ('Deu Zebra', '')]);
      expect((l.holds('Na Mosca'), l.holds('Dedo Mole')), (true, false));
    });

    test('esperam a próxima partida para entrar na madeira, mesmo com o jogo fechado', () {
      final l = Ledger()..nail('Na Mosca', '');
      expect(l.driven, 0);
      l.drove();
      l.nail('Deu Zebra', '');
      final r = reopened(l);
      expect((r.tacks.length, r.driven), (2, 1));
      expect(r.tacks.first.at, l.tacks.first.at);
      r.drove();
      expect(reopened(r).driven, 2);
    });

    test('página arrancada não tira tacha', () {
      final l = Ledger();
      final page = l.record(won(0), ['Ana', 'Bia'])!;
      l
        ..nail('Na Mosca', '', who: ['Ana'])
        ..erase(page);
      expect(l.tacks, hasLength(1));
    });

    test('o que está estragado não entra, e nada se conta duas vezes', () {
      final l = Ledger.fromJson({
        'tacks': [
          {'name': 'Na Mosca', 'why': 3, 'who': ['Ana', 7], 'at': '2026-12-24T22:10:00'},
          {'name': 'Na Mosca', 'why': '', 'at': '2026-12-25T22:10:00'},
          {'name': '', 'at': '2026-12-24T22:10:00'},
          {'name': 'Deu Zebra', 'at': 'ontem'},
          'x',
        ],
        'driven': 9,
      });
      expect([for (final t in l.tacks) (t.name, t.why, t.who.join())], [('Na Mosca', '', 'Ana')]);
      expect(l.driven, 1);
    });
  });

  group('a folhinha', () {
    const eve = Day(2026, 12, 31), pair = ['Ana', 'Bia'];

    test('aparece com a carta da Casa, na primeira noite, e ninguém precisa ter vencido', () {
      final l = Ledger()..openLetter();
      for (var n = 0; n < 4; n++) {
        expect((l.daily, l.matches), (false, n));
        l
          ..record(won(0), pair)
          ..openLetter();
      }
      expect((l.gifts.last, l.cellar, l.daily, reopened(l).daily), (Gift.house, Cellar.door, true, true));
      expect((Ledger()..[Option.openDrawer] = true).daily, true, reason: 'quem abre a gaveta também a tem');
    });

    test('uma folha por dia para cada dupla, em qualquer ordem e em qualquer cadeira', () {
      final l = Ledger()..tear(pair, const DayMark(eve));
      for (final it in [l, reopened(l)]) {
        for (final names in const [['Ana', 'Bia'], ['bia ', 'ANA']]) {
          expect((it.torn(names, eve)!.steps, it.torn(names, eve + 1)), (0, null));
        }
        expect(it.torn(const ['Ana', 'Caio'], eve), isNull);
        expect(it.torn(const ['', ''], eve), isNull);
      }
      l
        ..tear(['Bia', 'Ana'], const DayMark(eve, steps: 2, flames: 7, asked: 5, inTune: 4))
        ..tear(pair, DayMark(eve + 1));
      final days = reopened(l).page('Ana', 'Bia')!.days;
      expect([for (final m in days) (m.day, m.steps, m.flames, m.asked, m.inTune)], [(eve + 1, 0, 0, 0, 0), (eve, 2, 7, 5, 4)]);
    });

    test('quem abandona no meio não tem a folha de volta, nem partida contada', () {
      final l = Ledger()..tear(pair, const DayMark(eve, steps: 3, flames: 9, asked: 6, inTune: 5));
      final r = reopened(l), page = r.page('Ana', 'Bia')!;
      expect((r.torn(pair, eve)!.steps, page.run(eve), page.last, page.pending), (3, 1, null, null));
      expect([r.matches, page.asked, page.houseWon, page.houseLost, r.recent], [0, 0, 0, 0, [page]]);
    });

    test('acabada, fica escrita, e não conta como partida ganha nem abre degrau', () {
      final l = Ledger()..tear(pair, const DayMark(eve, steps: 1));
      final page = l.record(leafed(eve, 5, asked: 2), pair)!, mark = page.on(eve)!;
      expect((mark.steps, mark.at, mark.asked, mark.dawn), (5, Cellar.hurry, 2, false));
      expect(mark.flames, inInclusiveRange(5, 7), reason: 'uma por degrau, e as das perguntas');
      expect((page.days.length, page.asked, l.matches, l.morning), (1, 2, 1, false));
      l.record(leafed(eve + 1, 8), pair);
      expect((page.days.first.dawn, l.morning, l.cellar, l.bottomed, l.descended), (true, true, Cellar.door, false, null));
      expect((page.houseWon, page.houseLost, page.houseBest, page.streak, page.pending), (0, 0, null, 0, null));
      final r = reopened(l);
      expect((r.morning, r.page('Ana', 'Bia')!.run(eve + 1), r.page('Ana', 'Bia')!.on(eve + 1)!.at), (true, 2, Cellar.bottom));
      r.dusk();
      expect((r.morning, reopened(r).morning), (false, false));
    });

    test('visitas só têm a última, e nenhuma página', () {
      final l = Ledger()..tear(['', ''], const DayMark(eve, steps: 4));
      expect((l.torn(['', ''], eve)!.steps, l.torn(['Ana', ''], eve)!.steps, l.torn(['', ''], eve + 1)), (4, 4, null));
      expect(reopened(l).torn(['Visita', 'Visita'], eve)!.steps, 4);
      l.record(leafed(eve + 1, 6), ['', '']);
      expect([l.torn(['', ''], eve), l.torn(['', ''], eve + 1)!.steps, l.recent], [null, 6, isEmpty]);
    });

    test('dias seguidos atravessam o ano, e a folha de hoje ainda na parede não quebra a fila', () {
      final l = Ledger();
      for (final back in const [0, 1, 2, 3, 5]) {
        l.tear(pair, DayMark(const Day(2027, 1, 2) + -back));
      }
      final page = l.page('Ana', 'Bia')!;
      expect([for (final d in const [-4, -3, -1, 0, 1, 2]) page.run(const Day(2027, 1, 2) + d)], [1, 1, 3, 4, 4, 0]);
    });

    test('o relógio que volta não apaga nada, não soma dias e não devolve folha', () {
      final l = Ledger();
      for (var i = 0; i < 6; i++) {
        l.tear(pair, DayMark(eve + i, steps: i));
      }
      final page = l.page('Ana', 'Bia')!;
      expect((page.run(eve + 2), page.days.length, l.torn(pair, eve + 2)!.steps), (3, 6, 2));
      // Before all of them, with today torn and then not.
      expect(page.run(eve + -1), 0);
      l.tear(pair, DayMark(eve + -9));
      expect((page.run(eve + -9), page.run(eve + -8), page.run(eve + 5)), (1, 1, 6));
    });

    test('quatrocentos dias ficam, e o de agora fica sempre, mesmo com o relógio atrasado', () {
      final l = Ledger();
      for (var i = 0; i < 430; i++) {
        l.tear(pair, DayMark(eve + i, steps: i % 9));
      }
      final page = l.page('Ana', 'Bia')!;
      expect((page.days.length, page.days.first.day, page.days.last.day, page.run(eve + 429)), (400, eve + 429, eve + 30, 400));
      l.tear(pair, const DayMark(eve, steps: 5));
      expect((page.days.length, page.days.last.day, l.torn(pair, eve)!.steps, page.on(eve + 30)), (400, eve, 5, null));
      final r = reopened(l).page('Ana', 'Bia')!;
      expect([for (final m in r.days) '${m.toJson()}'], [for (final m in page.days) '${m.toJson()}']);
    });

    test('dias em qualquer ordem dão a mesma conta que procurar um por um', () {
      final rng = Random(5);
      for (var i = 0; i < 60; i++) {
        final l = Ledger();
        for (var n = 0; n < 25; n++) {
          l.tear(pair, DayMark(eve + rng.nextInt(40)));
        }
        final page = l.page('Ana', 'Bia')!, order = [for (final m in page.days) m.day.number];
        expect(order, [...order]..sort((a, b) => b - a));
        for (var d = -2; d < 44; d++) {
          final today = eve + d;
          var slow = 0, day = page.on(today) == null ? today + -1 : today;
          for (; page.on(day) != null; day += -1) {
            slow++;
          }
          expect(page.run(today), slow);
        }
      }
    });

    test('a data que se lê guarda o dia, e o que não se lê dele vale zero', () {
      final l = Ledger()
        ..tear(pair, DayMark(eve + -1, steps: 2))
        ..tear(pair, const DayMark(eve, steps: 8, flames: 25, asked: 14, inTune: 12));
      DayMark? spoiled(int at, Object? junk) {
        final json = jsonDecode(jsonEncode(l.toJson())) as Map, days = (json['pages'] as List).single['days'] as List;
        (days.first as List)[at] = junk;
        final page = Ledger.fromJson(json).page('Ana', 'Bia')!;
        expect(page.on(eve + -1)!.steps, 2);
        return page.on(eve);
      }

      for (final junk in [null, true, -3, 1e300, double.infinity, double.nan, 'x', 1000, <Object>[], <String, Object>{}]) {
        expect(spoiled(0, junk), isNull);
        final now = [for (var i = 1; i < 5; i++) spoiled(i, junk)!];
        expect([for (final m in now) m.steps], [0, 8, 8, 8], reason: '$junk');
        expect([for (final m in now) m.flames], [25, 0, 25, 25], reason: '$junk');
        expect([for (final m in now) m.asked], [14, 14, 0, 14], reason: '$junk');
        expect([for (final m in now) m.inTune], [12, 12, 0, 0], reason: '$junk');
      }
      expect(spoiled(1, 9)!.dawn, false, reason: 'não há nono degrau');
      for (final day in ['["2026-12-31"]', '["2026-12-31", 1e999, 3]']) {
        final mark = DayMark.read(jsonDecode(day))!;
        expect((mark.day, mark.steps, mark.asked), (eve, 0, 0));
      }
      for (final day in ['[]', '{}', '7', '"2026-12-31"', '["2026-02-31", 1, 1, 1, 1]']) {
        expect(DayMark.read(jsonDecode(day)), isNull);
      }
    });
  });

  group('por conta da casa', () {
    test('no fim da segunda partida da vida do aparelho, uma vez só', () {
      final l = Ledger();
      expect(l.treats, false);
      l.record(won(0), ['Ana', 'Bia']);
      expect(l.treats, false);
      l.record(won(1), ['', '']);
      expect((l.treats, reopened(l).treats), (true, true));
      for (final right in const [true, false]) {
        final r = reopened(l)..treat = right;
        expect((r.treats, r.treated, r.treat), (false, true, right));
        expect((reopened(r).treats, reopened(r).treat), (false, right));
      }
      // Whoever got up in the middle finds it at the end of the next one.
      l.record(won(1), ['Ana', 'Bia']);
      expect(l.treats, true);
    });

    test('nunca para quem já senta com a Casa', () {
      final l = Ledger()
        ..record(won(0), ['Ana', 'Bia'])
        ..record(won(0), ['Ana', 'Bia'])
        ..[Option.openDrawer] = true;
      expect(l.treats, false);
      l[Option.openDrawer] = false;
      expect(l.treats, true);
      l.record(leafed(const Day(2027, 1, 1), 2), ['Ana', 'Bia']);
      expect(l.treats, false);
    });

    test('nada dela chega à Caderneta', () {
      final m = Match(GameMode.house, rng: Random(1), treat: true)..startRound(first: 0);
      m
        ..houseAsks()
        ..houseFront(true, true)
        ..finishRound();
      final l = Ledger();
      expect(() => l.record(m, ['Ana', 'Bia']), throwsA(isA<AssertionError>()));
      expect([l.matches, l.recent, m.mark], [0, isEmpty, null]);
    });
  });

  test('uma Caderneta da v8 abre igual, sem perder nem ganhar nada', () async {
    final store = MemoryStore(_v8), l = await Ledger.open(store);
    expect(jsonDecode(jsonEncode(l.toJson())), jsonDecode(_v8));
    await l.save();
    expect(jsonDecode(store.text!), jsonDecode(_v8));
    final page = l.page('José', 'Ana')!;
    expect((page.wins('Ana'), page.wins('José'), page.holder, page.pending), (12, 6, 'Ana', 'José'));
    expect([page.houseWon, page.houseLost, page.houseBest, page.days], [3, 3, Cellar.lean, isEmpty]);
    expect((l.cellar, l.daily, l.treats, l.morning, l.tacks.length, l.light), (Cellar.mirror, true, false, false, 2, 2));
    expect(l.torn(['Ana', 'José'], const Day(2026, 12, 31)), isNull);
  });

  group('armazenamento', () {
    Ledger full() => Ledger()
      ..record(won(0), ['Ana', 'Bia'], bestReaction: [240, 260], at: DateTime(2026, 12, 24))
      ..tear(['Bia', 'Ana'], const DayMark(Day(2026, 12, 24), steps: 5, flames: 17, asked: 11, inTune: 9))
      ..tear(['', ''], const DayMark(Day(2026, 12, 25), steps: 8, flames: 25, asked: 14, inTune: 12))
      ..treat = true
      ..record(won(1, mode: GameMode.quick), ['Ana', 'Caio'], at: DateTime(2026, 12, 25))
      ..hints.addAll(['tocarItem', 'espiar'])
      ..nail('Na Mosca', 'Nove tiros, sete no alvo.', who: ['Ana'], at: DateTime(2026, 12, 24))
      ..drove()
      ..[Option.music] = false;

    test('nada se perde na ida e na volta', () {
      final l = full(), r = reopened(l);
      expect(jsonEncode(r.toJson()), jsonEncode(l.toJson()));
      expect(r.recent.first.last, l.recent.first.last);
      expect(r.hints, l.hints);
      expect((r.matches, r.lastMode), (2, GameMode.quick));
      expect(r.names, ['Ana', 'Caio']);
    });

    test('opções começam como está escrito e ficam guardadas', () {
      final l = Ledger();
      expect([for (final o in Option.values) l[o]], [for (final o in Option.values) o.initial]);
      l
        ..[Option.sound] = false
        ..[Option.luck] = true;
      final r = reopened(l);
      expect((r[Option.sound], r[Option.luck], r[Option.music]), (false, true, true));
    });

    test('toda mudança é gravada na hora', () async {
      final store = MemoryStore(), l = await Ledger.open(store);
      Future<Ledger> again() => Ledger.open(MemoryStore(store.text));
      final page = l.record(won(0), ['Ana', 'Bia'])!;
      expect((await again()).recent.single.holder, 'Ana');
      l.clearPending(page);
      expect((await again()).recent.single.pending, isNull);
      l[Option.shake] = false;
      expect((await again())[Option.shake], isFalse);
      l.erase(page);
      expect((await again()).recent, isEmpty);
      l.hints.add('espiar');
      await l.save();
      expect((await again()).hints, {'espiar'});
    });

    test('sem armazenamento, o jogo segue', () async {
      for (final store in [Broken(null), Broken(null, reads: true)]) {
        final l = await Ledger.open(store);
        expect(l.record(won(0), ['Ana', 'Bia'])!.streak, 1);
        await l.save();
      }
    });

    test('se a leitura falha, a caderneta que estava lá não é apagada', () async {
      final kept = jsonEncode(full().toJson()), store = Broken(kept, writes: true);
      final l = await Ledger.open(store);
      l.record(won(0), ['Ana', 'Bia']);
      await l.save();
      expect(store.text, kept);
    });

    test('texto cortado em qualquer ponto abre uma caderneta nova', () async {
      final text = jsonEncode(full().toJson());
      for (var n = 0; n < text.length; n++) {
        final l = await Ledger.open(MemoryStore(text.substring(0, n)));
        expect(l.recent, isEmpty);
      }
      expect((await Ledger.open(MemoryStore(text))).recent, hasLength(2));
      expect((await Ledger.open(MemoryStore())).matches, 0);
    });

    test('lixo em um campo leva só o campo, ou a página dele', () {
      const junk = [null, true, -3, 2.5, 1e300, 'x', <Object>[], <String, Object>{}];
      final good = full().toJson();
      // Walks every node of the save, trading it for each kind of junk.
      void spoil(Object? node, void Function(Object? junk) put, String path) {
        for (final j in junk) {
          put(j);
          final Ledger l;
          try {
            l = Ledger.fromJson(jsonDecode(jsonEncode(good)) as Map);
          } catch (e) {
            fail('$path = $j: $e');
          }
          if (path.startsWith('/pages/0')) expect(l.page('Ana', 'Bia')?.wins('Ana'), 1, reason: '$path = $j');
          if (!path.startsWith('/pages')) expect(l.recent, hasLength(2), reason: '$path = $j');
          l
            ..record(won(0), ['Ana', 'Bia'])
            ..record(won(1), ['Ana', 'Caio']);
          for (final p in l.recent) {
            expect(p.wins(p.holder), greaterThan(0));
            expect(p.pending, isNotNull);
          }
          jsonEncode(l.toJson());
        }
        put(node);
        if (node is Map) {
          for (final k in [...node.keys]) {
            spoil(node[k], (x) => node[k] = x, '$path/$k');
          }
        } else if (node is List) {
          for (var i = 0; i < node.length; i++) {
            spoil(node[i], (x) => node[i] = x, '$path/$i');
          }
        }
      }

      final copy = jsonDecode(jsonEncode(good)) as Map;
      good
        ..clear()
        ..addAll(copy.cast());
      for (final k in [...good.keys]) {
        spoil(good[k], (x) => good[k] = x, '/$k');
      }
    });
  });
}
