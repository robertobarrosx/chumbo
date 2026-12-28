import 'dart:math';

import 'package:chumbo/game/leaves.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sim/day.dart';
import 'table.dart';

/// Any day will do, and these are as good as any other.
final days = [for (var i = 0; i < 40; i++) const Day(2026, 12, 20) + i * 9];

void main() {
  group('o dia', () {
    test('escreve-se como no resto do mundo, e só se lê o que foi escrito', () {
      for (final d in const [Day(2026, 1, 1), Day(2026, 12, 31), Day(2028, 2, 29), Day(2199, 10, 9)]) {
        expect(Day.read('$d'), d);
      }
      expect('${const Day(2027, 3, 4)}', '2027-03-04');
      for (final junk in const ['2027-02-29', '2027-02-31', '2027-13-01', '2027-3-4', '27-03-04', '1999-12-31', '2201-01-01', '2027-03-04T10', '20270304', '', 'x', null, 5, true, <Object>[]]) {
        expect(Day.read(junk), isNull, reason: '$junk');
      }
    });

    test('vira o mês, o ano e o ano bissexto', () {
      expect(const Day(2026, 12, 31) + 1, const Day(2027, 1, 1));
      expect(const Day(2027, 1, 1) + -1, const Day(2026, 12, 31));
      expect(const Day(2028, 2, 28) + 1, const Day(2028, 2, 29));
      expect(const Day(2026, 3, 1) + 365, const Day(2027, 3, 1));
      var d = const Day(2026, 1, 1);
      for (var i = 0; i < 1500; i++) {
        final next = d + 1;
        expect((next.number - d.number, next.weekday, next.compareTo(d) > 0), (1, d.weekday % 7 + 1, true));
        d = next;
      }
    });

    test('é o do relógio do aparelho, e o número dele não depende de fuso nem de hora de verão', () {
      expect(Day.of(DateTime(2026, 12, 31, 23, 59, 59)), const Day(2026, 12, 31));
      expect({const Day(2027, 1, 1), Day.of(DateTime(2027, 1, 1, 12))}, hasLength(1));
      expect([for (final d in const [Day(2000, 1, 1), Day(2027, 1, 1), Day(2028, 2, 29), Day(2028, 3, 1)]) d.number], [0, 9862, 10286, 10287]);
      for (var d = const Day(2027, 1, 1); d.year < 2029; d += 1) {
        for (var h = 0; h < 24; h++) {
          expect([Day.of(DateTime(d.year, d.month, d.day, h, 59)), Day.of(DateTime.utc(d.year, d.month, d.day, h, 59))], [d, d]);
        }
      }
    });
  });

  group('a folha', () {
    test('uma por dia, todas diferentes, e depois da última volta a primeira', () {
      expect((dayLeaves.length, dayLeaves.toSet().length), (372, 372));
      final first = days.first;
      expect([for (var i = 0; i < 800; i++) (first + i).leaf], [for (var i = 0; i < 800; i++) dayLeaves[(first.number + i) % 372]]);
    });

    test('a mesma data nunca traz a folha que trouxe no ano anterior', () {
      for (var d = const Day(2026, 1, 1); d.year < 2066; d += 1) {
        // A week before, or six days with a 29th of February in between.
        final next = Day(d.year + 1, d.month, d.day), days = next.number - d.number;
        expect(next.leaf, (d + (days - 372)).leaf);
        expect(next.leaf, isNot(d.leaf), reason: '$d');
      }
    });

    test('uma fileira curta por degrau, com as mesmas velas até o fundo', () {
      final m = Match(GameMode.house, rng: Random(1), gifts: all, day: days.first)..startRound(first: 0);
      m.lives.setAll(0, [2, 1]);
      for (final (i, step) in Cellar.values.indexed) {
        expect((m.depth, m.row, m.rows, m.flames, m.rowFlames), (step, i, 8, dayFlames[i], dayFlames[i]));
        expect([for (final rule in Cellar.values) if (m.under(rule)) rule], Cellar.values.take(i + 1));
        expect(m.flamesLeft, dayFlames.skip(i).reduce((a, b) => a + b));
        expect([...m.lives, m.maxLives], step == Cellar.bottom ? [2, 2, 2] : [2, 1, 3]);
        expect((m.mark!.steps, m.mark!.dawn), (i, false));
        descend(m);
      }
      expect((m.roundOver, m.mark!.steps, m.mark!.dawn), (true, 8, true));
      expect(m.mark!.flames, 8, reason: 'uma chama por degrau, que foi só o que se apagou');
      m.finishRound();
      expect((m.summary().leaf!.dawn, m.houseBill.won), (true, true));
    });

    test('um item por pessoa nos dois primeiros degraus e no fundo, com a primeira carga', () {
      for (final day in days) {
        final leaf = unrolled(day);
        expect([for (final step in leaf) step.items.length], [2, 2, 0, 0, 0, 0, 0, 2]);
        expect(leaf.expand((s) => s.items).toSet().difference({...dayItems}), isEmpty);
      }
    });

    test('a primeira carga do dia é curta, e as outras são as de sempre', () {
      for (final day in days) {
        for (final (i, step) in unrolled(day).indexed) {
          for (final (n, load) in step.loads.indexed) {
            final (least, most) = i + n == 0 ? (3, 4) : GameMode.house.shells;
            expect(load.length, inInclusiveRange(least, most));
            expect({...load.split('')}, {'C', 'V'});
          }
        }
      }
    });

    test('do espelho em diante, cada degrau começa com uma pergunta das comuns', () {
      final m = Match(GameMode.house, rng: Random(1), day: days.first)..startRound(first: 0);
      for (final step in Cellar.values) {
        for (final odd in const [false, true, false, true]) {
          expect(m.mirrored, step.under(Cellar.mirror) && odd, reason: step.name);
          m
            ..houseTurn = true
            ..houseAsks()
            ..lives.fillRange(0, 2, m.maxLives)
            ..flames = m.rowFlames
            ..houseFront(false, true);
        }
        if (step != Cellar.bottom) descend(m);
      }
    });
  });

  // Whoever changes one of these changes the days of everybody, and those already torn on
  // other phones. If that is what is wanted, `dart tool/sim/day.dart` says the new ones.
  group('nenhuma versão muda um dia sem querer', () {
    test('os dados', () {
      expect(thrown(0), [223272, 146202, 467327, 545049, 615251, 648985, .45600721263326705, false, true, true, false, true, false, 3, 10, 2, 11, 9, 4, 1, 0, 5, 6, 8, 7]);
      expect(thrown(1), [527447, 981050, 968377, 281103, 612838, 720743, .425796952098608, false, true, true, true, true, true, 4, 7, 8, 10, 9, 11, 2, 6, 3, 0, 5, 1]);
      expect(thrown(0xFFFFFFFF), [715652, 944059, 845236, 539139, 680497, 475572, .13585773925296962, false, false, true, true, false, true, 8, 2, 0, 4, 7, 5, 6, 3, 11, 1, 10, 9]);
      // Larger than any seed of a day, and past what fits in 32 bits.
      expect(thrown(36526100003), [963833, 939384, 139727, 560691, 331526, 217605, .8994837906211615, false, false, false, true, false, true, 1, 9, 2, 0, 4, 11, 8, 6, 5, 7, 10, 3]);
      expect(thrown(36526100003 % 0x100000000), thrown(36526100003));
    });

    test('duas folhas inteiras', () {
      expect((const Day(2027, 1, 1).leaf, const Day(2028, 2, 29).leaf), (70025, 89284));
      expect(told(unrolled(const Day(2027, 1, 1))), '''
door: VCCV VVVVC VCVCVC VVCVVC | vest vest | CC CC CV VV | CC CC CC VC
blink: CVVVCV CVCVCC CVCCVV VCVVCVC | vest magnifier | VC VC CC CC | CV CV VC CC
lean: VCVCVC CVCVVV VVVVCC VVCCV |  | CC CC CV VV | VC VC CC VC
mirror: VVCCV VVCCVC CVCCCV CCVVV |  | VC CV CV CC | CC VC CC VC
mute: VVCV CVCC CVVVC CCVV |  | VC CC CV VC | CV CC VC CC
hurry: CVVVCC VVVVCCC VVVVC VCVCVC |  | CV VC VV VV | CC CV CV VC
greed: CVCVCV VVCCVC VCCV CVVVCC |  | VV VV VC CV | CC CC CC CC
bottom: VVVCCC CCVCVV VVVCC CCVC | saw saw | CV CC CC VC | CV VV VC CV''');
      expect(told(unrolled(const Day(2028, 2, 29))), '''
door: VVVC CVVVCC VCVC CCVVCV | vest aspirin | CV VC VC CC | VC CC CV CC
blink: CCVVVV VCCVVC VVCVVC VCVV | vest pliers | CV CC CV VV | VV CC CV CC
lean: VVCVV VVCVCVV VCVCCV CCVV |  | CC CV CC CC | VC CC CV VC
mirror: CVVVCC CCVCVV CVCVVC CCCV |  | CV CC VV VC | VV CC VC VC
mute: VCVCCV CCCVVV CVCV CCVVCV |  | VV VV CC CC | CC CV VC CV
hurry: CCVVC VCVVV VVCVCC VCCV |  | VV VC CC CV | CC CC VC CC
greed: VCVCVVV CCVCVV CCVV VCCCVV |  | VC CC CC CV | VV VC CV VV
bottom: VVCC VCCVCV CCVV VCVC | vest magnifier | VV VC VC VC | CC CC CV VC''');
    });

    test('a parede inteira', () {
      // The largest seed there is, for a browser that counts with 53 bits.
      expect(dayLeaves.reduce(max) * 100003 + 7 * 4099 + 3 * 1021 + 999, lessThan(1 << 53));
      expect(stamp(dayLeaves), 28997);
      final days = [for (var i = 0; i < dayLeaves.length; i++) unrolled(const Day(2026, 1, 1) + i, first: i % 2, many: 40)];
      expect(stamp([for (final leaf in days) stamp(told(leaf).codeUnits)]), 960042);
    });
  });

  group('a mesma sorte', () {
    test('para quem começa, em qualquer cadeira, em qualquer aparelho', () {
      final seen = <String>{};
      for (final day in days) {
        final leaf = told(unrolled(day));
        expect(told(unrolled(day, first: 1)), leaf);
        expect(seen.add(leaf), true, reason: '$day é igual a outro dia');
      }
    });

    /// Two people who do anything at all, and never run out of candles. Whatever they do,
    /// nobody asks the phone for luck: see [NoLuck].
    void wander(Day day, List<Brought> leaf, int seed, void Function(Match m, int row, Brought leaf) onLoad, void Function(List<Shell> two, int first, Brought leaf, int n) onAsk) {
      final rng = Random(seed), first = seed % 2;
      final m = Match(GameMode.house, rng: const NoLuck(), lesson: seed % 3 == 0, gifts: seed.isEven ? all : const {}, day: day)..startRound(first: first);
      var row = -1, loads = 0, asked = 0, again = 0;
      while (!m.roundOver) {
        if (m.row != row) (row, loads, asked, again) = (m.row, 0, 0, 0);
        m.lives.fillRange(0, 2, m.maxLives);
        if (m.houseTurn) {
          var two = m.houseAsks();
          onAsk(two, first, leaf[row], asked);
          while (rng.nextInt(4) == 0) {
            m.houseTakesBack(lesson: true);
            two = m.houseAsks();
            expect(shells(first == 0 ? two : two.reversed), leaf[row].again[again++], reason: '$day, degrau $row');
          }
          asked++;
          m.houseFront(rng.nextBool(), rng.nextBool());
        } else if (m.chamber.isEmpty) {
          onLoad(m, row, leaf[row]);
          expect(shells(m.chamber), leaf[row].loads[loads++], reason: '$day, degrau $row');
        } else {
          randomMove(m, rng);
        }
      }
    }

    test('nem o que se gastou, nem o que se errou, nem quem soltou antes muda o que vem', () {
      var dealt = 0, kept = 0;
      for (final (i, day) in days.indexed) {
        final leaf = unrolled(day, many: 400);
        for (var seed = 0; seed < 6; seed++) {
          wander(day, leaf, i * 6 + seed, (m, row, leaf) {
            final first = seed % 2, before = [for (final tray in m.items) [...tray.nonNulls]];
            final gave = m.load().dealt;
            for (final (role, p) in [first, 1 - first].indexed) {
              for (final (_, it) in gave[p]) {
                dealt++;
                // Two of a kind are already there: that one gives its place to the next.
                final full = before[p].where((e) => e == leaf.items[role]).length == 2;
                expect(it == leaf.items[role], !full);
                if (!full) kept++;
              }
            }
          }, (two, first, leaf, n) => expect(shells(first == 0 ? two : two.reversed), leaf.asked[n]));
        }
      }
      expect((dealt, kept > dealt * .95), (days.length * 6 * 6, true));
    });

    test('com as disputas na sorte, também é o dia que diz quem entra', () {
      var right = 0, mixed = 0;
      for (final day in days) {
        List<List<bool>> front(int first) {
          final m = Match(GameMode.house, rng: const NoLuck(), day: day)..startRound(first: first);
          return [
            for (var i = 0; i < 12; i++)
              () {
                final two = (m
                      ..houseTurn = true
                      ..lives.fillRange(0, 2, 3)
                      ..flames = 3)
                    .houseAsks();
                final steps = m.houseDraws();
                expect(steps.where((s) => s), hasLength(1));
                if (two[0] != two[1]) {
                  mixed++;
                  if (two[steps.indexOf(true)] == V) right++;
                }
                m.houseFront(steps[0], steps[1]);
                return [steps[first], steps[1 - first]];
              }(),
          ];
        }

        expect(front(1), front(0));
      }
      expect(right / mixed, closeTo(houseLuck, .06));
    });

    test('uma carta aberta na hora da folha não traz nada a mais', () {
      final m = Match(GameMode.house, rng: Random(1), day: days.first);
      expect(m.receive(Gift.vest), false);
      m.startRound(first: 0);
      expect(m.load().dealt.map((d) => d.length), [1, 1]);
    });
  });
}
