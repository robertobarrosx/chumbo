import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/pair_result.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/letters/arrived_tag.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The bill of A Casa Joga, in front of both people.
void main() {
  final type = TypeAudit()..listen();
  void nothing() {}

  HouseBill house({bool won = true, int row = 1, int flames = 0, int asked = 9, int inTune = 7, int strangers = 4, (int, int) stepped = (4, 5), int crashes = 1, int blanks = 1, Tune tune = Tune.tuned, int? missed}) =>
      (won: won, row: row, flames: flames, asked: asked, inTune: inTune, strangers: strangers, stepped: [stepped.$1, stepped.$2], crashes: crashes, blanks: blanks, tune: tune, missed: missed, depth: Cellar.door, talked: 0);

  PairResult bill(HouseBill b, int seat, List<String> names, {FinalBlow blow = FinalBlow.rival, Gift? arrived, ThumbState mark = ThumbState.idle, VoidCallback? onChange}) {
    final summary = MatchSummary(mode: GameMode.house, winner: b.won ? 0 : 1, rounds: 1, wins: b.won ? const [1, 0] : const [0, 1], blow: blow, stats: MatchStats.of(const []), house: b), name = apelidoDaDupla(b);
    return PairResult(
      bill: b,
      seat: seat,
      blow: golpeFinal(summary, seat, names),
      title: name.nome,
      reason: name.motivo,
      won: 3,
      lost: 5,
      mark: mark,
      markProgress: mark == ThumbState.held ? .6 : 0,
      onChangeMode: onChange ?? nothing,
      onLeaveStart: nothing,
      onLeaveCancel: nothing,
      arrived: arrived?.carta.chegou,
      arrivedHint: arrived == null ? null : Rotulo.abreNaProxima,
    );
  }

  const short = ['Brasa', 'Cinza'];

  testWidgets('proof', (tester) async {
    Widget at(PairResult r) => Positioned(left: PairResult.origin.dx, top: PairResult.origin.dy, child: r);
    Widget plate(String name, bool won) => Positioned(left: 60, top: 2080, child: SeatPlate(name: name, mood: won ? SeatMood.winner : SeatMood.out, state: won ? 'Venceu' : 'No escuro'));
    final seal = await picture(tester, 'seal');
    for (final (i, (b, names, letter)) in [
      (house(), short, null),
      (house(won: false, flames: 2, asked: 12, inTune: 5, strangers: 6, stepped: (6, 8), crashes: 4, blanks: 2, tune: Tune.strangers, missed: 1), const [longA, longB], null),
      (house(won: false, flames: 5, asked: 14, inTune: 1, strangers: 7, stepped: (12, 13), crashes: 12, blanks: 0, tune: Tune.heroes, missed: 0), const [longB, longA], Gift.lawful),
      (house(asked: 10, inTune: 10, strangers: 5, stepped: (5, 5), crashes: 0, blanks: 0, tune: Tune.breath), short, Gift.owners),
    ].indexed) {
      await prepare(tester);
      await loadTable(tester);
      EndBill side(int seat) {
        final r = bill(b, seat, names, arrived: letter, mark: i == 0 && seat == 0 ? ThumbState.held : ThumbState.idle);
        return PairResult(bill: b, seat: seat, blow: r.blow, title: r.title, reason: r.reason, won: b.won ? 4 : 3, lost: 5, mark: r.mark, markProgress: r.markProgress, onChangeMode: nothing, onLeaveStart: nothing, onLeaveCancel: nothing, arrived: r.arrived, arrivedHint: r.arrivedHint, seal: seal);
      }

      await show(
        tester,
        TableScene(
          key: UniqueKey(),
          gun: null,
          candles: b.won ? 3 : 0,
          mine: [at(side(0) as PairResult), plate(names[0], b.won)],
          rival: [at(side(1) as PairResult), plate(names[1], b.won)],
        ),
      );
      if (i == 0) {
        await settle(tester, 1500);
        await snap(tester, 'v7_pair_count');
      }
      await settle(tester, 4200);
      expect(tester.takeException(), isNull);
      await snap(tester, 'v7_pair_${i + 1}');
    }
  });

  /// One bill alone, at its own size.
  Future<void> alone(WidgetTester tester, EndBill r, [int ms = 4200]) => type.table(tester, EndBill.size, r, ms);

  testWidgets('it lies exactly where the bill of a duel lies', (tester) async {
    await prepare(tester);
    for (final gift in [null, Gift.laws]) {
      final where = <List<Rect>>[];
      for (final r in <EndBill>[
        SeatResult(won: true, verdict: Rotulo.venceu, blow: 'Foi.', me: 'Brasa', rival: 'Cinza', myScore: 1, rivalScore: 2, onChangeMode: nothing, onLeaveStart: nothing, onLeaveCancel: nothing, arrived: gift?.carta.chegou, arrivedHint: gift == null ? null : Rotulo.abreNaProxima),
        bill(house(), 0, short, arrived: gift),
      ]) {
        await alone(tester, r);
        where.add([
          for (final t in [PaperSheet, ThumbMark, PlateButton, HoldPad, BillScore, if (gift != null) ArrivedTag]) tester.getRect(find.byType(t)),
        ]);
      }
      expect(where[1], where[0], reason: '$gift');
    }
  });

  testWidgets('nobody is asked to choose who may change the table', (tester) async {
    await prepare(tester);
    for (final won in [true, false]) {
      for (final seat in [0, 1]) {
        var asked = 0;
        await alone(tester, bill(house(won: won, flames: won ? 0 : 3), seat, short, onChange: () => asked++), 2000);
        await tester.tap(find.byType(PlateButton));
        await settle(tester, 300);
        expect(asked, 1, reason: 'won $won, seat $seat');
      }
    }
  });

  Iterable<String> words() => [for (final e in find.byType(WorkedText).evaluate()) (e.widget as WorkedText).text];

  testWidgets('each side reads its own number first, and one number for what both did', (tester) async {
    await prepare(tester);
    final b = house(stepped: (3, 6), crashes: 2, blanks: 0);
    for (final (seat, first) in [(0, '3:6'), (1, '6:3')]) {
      await alone(tester, bill(b, seat, short));
      final lines = [for (final e in find.descendant(of: find.byType(BillStats), matching: find.byType(InkText)).evaluate()) (e.widget as InkText).text];
      expect(lines.join(), '${first}20');
      expect(words(), containsAll([Rotulo.sintonia, Rotulo.naMoeda(4), 'A DUPLA', 'A CASA', '3 × 5']));
    }
  });

  testWidgets('the figure is counted out once the stamp has hit, and the better one is underlined', (tester) async {
    await prepare(tester);
    addTearDown(() => UiSounds.onCue = null);
    for (final (inTune, coins, drawn) in [(5, 3, true), (2, 4, true), (4, 4, false), (0, 0, false)]) {
      final cues = <UiCue>[];
      UiSounds.onCue = (cue, _) => cues.add(cue);
      await alone(tester, bill(house(inTune: inTune, strangers: coins), 0, short), 900);
      expect(words(), contains('0'), reason: 'nothing is told before the stamp');
      expect(cues.where((c) => c == UiCue.stamp), hasLength(1));
      cues.clear();
      await settle(tester, 3000);
      expect(words(), contains('$inTune'));
      expect(cues.where((c) => c == UiCue.tick), hasLength(inTune == 0 ? 0 : inTune - 1));
      expect(cues.where((c) => c == UiCue.stamp), hasLength(inTune == 0 ? 0 : 1), reason: 'the last one lands');
      expect(cues.where((c) => c == UiCue.cardSlide), hasLength(drawn ? 1 : 0), reason: '$inTune against $coins');
      UiSounds.onCue = null;
    }
  });

  testWidgets('another match in the same place starts over', (tester) async {
    await prepare(tester);
    Widget put(HouseBill b) => host(SizedBox.fromSize(size: EndBill.size, child: bill(b, 0, short)));
    await tester.pumpWidget(put(house(inTune: 7)));
    await settle(tester, 4000);
    await tester.pumpWidget(put(house(inTune: 3)));
    await settle(tester, 4000);
    expect(words(), contains('3'));
    expect(words(), isNot(contains('7')));
  });

  testWidgets('it can be heard', (tester) async {
    final handle = tester.ensureSemantics();
    await prepare(tester);
    await alone(tester, bill(house(), 0, short));
    expect(find.semantics.byLabel(RegExp('^Sintonia: 7 de 9')), findsOne);
    handle.dispose();
  });

  testWidgets('everything the house can say about a pair is printed large enough', (tester) async {
    await prepare(tester);
    final said = <String>{};
    for (final tune in Tune.values) {
      for (final (n, asked) in const [(0, 9), (1, 10), (2, 11), (3, 12), (4, 13), (5, 14)]) {
        final b = house(
          won: n == 0,
          row: n == 1 ? 0 : 1,
          flames: const [0, 6, 1, 2, 2, 4][n],
          asked: asked,
          inTune: tune == Tune.breath ? asked - n % 2 : 5 + n % 3,
          strangers: 6,
          stepped: (12, 10 + n % 2),
          crashes: 10,
          blanks: 12,
          tune: tune,
          missed: n == 1 || n == 3 || n == 5 ? n ~/ 2 % 2 : null,
        );
        for (final blow in FinalBlow.values) {
          final r = bill(b, n % 2, const [longA, longB], blow: blow, arrived: n.isOdd ? Gift.lawful : null);
          // Each sentence and each name once is enough.
          if (!{said.add(r.blow), said.add(r.reason)}.contains(true)) continue;
          await alone(tester, r, 3200);
        }
      }
    }
    expect(said.length, greaterThan(22), reason: '$said');
    expect(type.under(onTable), isEmpty);
  });
}
