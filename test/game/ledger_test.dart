import 'dart:convert';
import 'dart:math';

import 'package:chumbo/game/ledger.dart';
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

  group('armazenamento', () {
    Ledger full() => Ledger()
      ..record(won(0), ['Ana', 'Bia'], bestReaction: [240, 260], at: DateTime(2026, 12, 24))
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
