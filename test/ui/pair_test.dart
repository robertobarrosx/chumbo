import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/leaf_tag.dart';
import 'package:chumbo/ui/hud/pair_result.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/letters/arrived_tag.dart';
import 'package:chumbo/ui/letters/envelope.dart' show LetterArt;
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

typedef Lost = ({int self, int wrong, int fated});

/// The bill of A Casa Joga, in front of both people.
void main() {
  final type = TypeAudit()..listen();
  void nothing() {}

  HouseBill house({bool won = true, int row = 1, int flames = 0, int asked = 9, int inTune = 7, int strangers = 4, (int, int) stepped = (4, 5), int crashes = 1, int blanks = 1, Tune tune = Tune.tuned, int? missed, Cellar depth = Cellar.door, int talked = 0, List<Lost> lost = const [(self: 1, wrong: 0, fated: 0), (self: 0, wrong: 1, fated: 0)]}) =>
      (won: won, row: row, flames: flames, asked: asked, inTune: inTune, strangers: strangers, stepped: [stepped.$1, stepped.$2], crashes: crashes, blanks: blanks, tune: tune, missed: missed, depth: depth, talked: talked, lost: lost);

  PairResult bill(HouseBill b, int seat, List<String> names, {FinalBlow blow = FinalBlow.rival, Gift? arrived, Cellar? opened, Day? hanging, ThumbState mark = ThumbState.idle, VoidCallback? onChange, VoidCallback? onLeaf, Titulo? title}) {
    final summary = MatchSummary(mode: GameMode.house, winner: b.won ? 0 : 1, rounds: 1, wins: b.won ? const [1, 0] : const [0, 1], blow: blow, stats: MatchStats.of(const []), house: b), name = title ?? apelidoDaDupla(b);
    return PairResult(
      bill: b,
      seat: seat,
      names: names,
      blow: golpeFinal(summary, seat, names),
      title: name.nome,
      reason: name.motivo,
      won: 3,
      lost: 5,
      opened: opened,
      hanging: hanging == null ? null : (day: hanging, wait: null),
      onLeaf: onLeaf,
      mark: mark,
      markProgress: mark == ThumbState.held ? .6 : 0,
      markLabel: opened == null ? Rotulo.revanche : Rotulo.descer,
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
    final seal = await picture(tester, 'seal'), tack = await picture(tester, 'tack');
    for (final (i, (b, names, letter, opened)) in [
      (house(), short, null, Cellar.blink),
      // Ten out of eleven and lost all the same: the bill has to say why.
      (house(won: false, flames: 1, asked: 11, inTune: 10, strangers: 5, stepped: (6, 8), crashes: 1, depth: Cellar.lean, lost: const [(self: 0, wrong: 0, fated: 3), (self: 1, wrong: 1, fated: 1)]), const [longA, longB], null, null),
      (house(won: false, flames: 5, asked: 14, inTune: 1, strangers: 7, stepped: (12, 13), crashes: 12, blanks: 0, tune: Tune.heroes, missed: 0, talked: 4, depth: Cellar.greed, lost: const [(self: 0, wrong: 4, fated: 1), (self: 1, wrong: 3, fated: 0)]), const [longB, longA], Gift.lawful, null),
      (house(asked: 10, inTune: 10, strangers: 5, stepped: (5, 5), crashes: 0, blanks: 0, tune: Tune.breath, depth: Cellar.mirror), short, Gift.owners, Cellar.mute),
      (house(asked: 24, inTune: 21, strangers: 11, depth: Cellar.bottom, talked: 2), short, null, null),
    ].indexed) {
      await prepare(tester);
      await loadTable(tester);
      EndBill side(int seat) {
        final r = bill(b, seat, names, arrived: letter, opened: opened, mark: i == 0 && seat == 0 ? ThumbState.held : ThumbState.idle, title: [...facanhasDaDupla(b), apelidoDaDupla(b)].first);
        return PairResult(bill: b, seat: seat, names: names, blow: r.blow, title: r.title, reason: r.reason, tack: i.isEven ? null : tack, won: b.won ? 4 : 3, lost: 5, opened: opened, mark: r.mark, markProgress: r.markProgress, markLabel: r.markLabel, onChangeMode: nothing, onLeaveStart: nothing, onLeaveCancel: nothing, arrived: r.arrived, arrivedHint: r.arrivedHint, seal: seal);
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
        await snap(tester, 'v8_pair_count');
      }
      await settle(tester, 4200);
      expect(tester.takeException(), isNull);
      await snap(tester, 'v8_pair_${i + 1}');
    }
  });

  const eve = Day(2026, 12, 31), sunday = Day(2027, 1, 3);

  testWidgets('the leaf of today sticks out from under it: how it looks', (tester) async {
    LetterArt.seal = await picture(tester, 'seal');
    addTearDown(() => LetterArt.seal = null);
    Widget at(PairResult r) => Positioned(left: PairResult.origin.dx, top: PairResult.origin.dy, child: r);
    for (final (i, (a, b)) in [
      (bill(house(won: false, flames: 2), 0, short, hanging: eve), bill(house(won: false, flames: 2), 1, short, hanging: sunday)),
      (bill(house(), 0, short, opened: Cellar.blink, hanging: eve), bill(house(), 1, short, arrived: Gift.lawful, hanging: eve)),
    ].indexed) {
      await prepare(tester);
      await loadTable(tester);
      await show(tester, TableScene(key: UniqueKey(), gun: null, candles: 3 * i, mine: [at(a)], rival: [at(b)]));
      await settle(tester, 4200);
      expect(tester.takeException(), isNull);
      await snap(tester, 'v91_leaf_tag_${i + 1}');
    }
    expect(type.under(onTable), isEmpty);
  });

  /// One bill alone, at its own size.
  Future<void> alone(WidgetTester tester, EndBill r, [int ms = 4200]) => type.table(tester, EndBill.size, r, ms);

  testWidgets('the leaf of today: a touch on what sticks out leads there, and on nothing else', (tester) async {
    await prepare(tester);
    for (final (opened, arrived) in const [(null, null), (Cellar.blink, null), (null, Gift.lawful)]) {
      var led = 0;
      await alone(tester, bill(house(won: opened != null), 0, short, hanging: eve, opened: opened, arrived: arrived, onLeaf: () => led++));
      final strip = tester.getRect(find.byType(LeafTag)), k = strip.width / LeafTag.size.width;
      Future<int> touch(double x, double y) async {
        led = 0;
        await tester.tapAt(strip.topLeft + Offset(x, y) * k);
        await settle(tester, 200);
        return led;
      }

      final why = '$opened, $arrived';
      expect(await touch(200, 75), arrived == null ? 1 : 0, reason: 'at the left of the mark, $why');
      expect(await touch(730, 75), opened == null ? 1 : 0, reason: 'and at the right, $why');
      expect([await touch(440, 75), await touch(200, 5), await touch(200, 150)], [0, 0, 0], reason: 'the mark, the bill and the button lie over it, $why');
      expect([await touch(298, 98), await touch(582, 98)], [0, 0], reason: 'whoever holds the mark by its rim holds only that, $why');
      expect(find.bySemanticsLabel('${Rotulo.folhinhaNaParede}. ${Rotulo.umaPorDia}.'), findsOneWidget);
    }
    // Somebody may still be tapping at the sun when the bill comes down.
    var early = 0;
    await alone(tester, bill(house(won: false), 0, short, hanging: eve, onLeaf: () => early++), 700);
    final strip = tester.getRect(find.byType(LeafTag)), left = strip.topLeft + const Offset(200, 75) * (strip.width / LeafTag.size.width);
    await tester.tapAt(left);
    await settle(tester, 1200);
    expect(early, 0);
    await tester.tapAt(left);
    await settle(tester, 200);
    expect(early, 1);
    // Three are too many: the leaf is still there after the next match.
    await alone(tester, bill(house(), 0, short, hanging: eve, opened: Cellar.blink, arrived: Gift.lawful));
    expect([find.byType(LeafTag), find.byType(StepTag), find.byType(ArrivedTag)].map((f) => f.evaluate().length), [0, 1, 1]);
  });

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

  testWidgets('where every candle went: the figures of each person under their own name', (tester) async {
    await prepare(tester);
    final b = house(lost: const [(self: 1, wrong: 0, fated: 2), (self: 0, wrong: 3, fated: 0)]);
    for (final (seat, told) in const [(0, [('1', '0'), ('0', '3'), ('2', '0')]), (1, [('0', '1'), ('3', '0'), ('0', '2')])]) {
      await alone(tester, bill(b, seat, short));
      expect(words(), containsAllInOrder([
        Rotulo.velasPerdidas, short[seat], short[1 - seat],
        for (final (i, what) in const [Rotulo.perdidaEmSi, Rotulo.perdidaNoErro, Rotulo.perdidaNoAcerto].indexed) ...[told[i].$1, what, told[i].$2],
      ]));
      expect(words(), containsAll([Rotulo.sintonia, Rotulo.naMoeda(4), 'A DUPLA', 'A CASA', '3 × 5']));
      // Nothing but the place says whose each figure is.
      Finder said(String word) => find.byWidgetPredicate((w) => w is WorkedText && w.text == word);
      final (mine, theirs) = (onScreen(tester.renderObject<RenderBox>(said(short[seat]))), onScreen(tester.renderObject<RenderBox>(said(short[1 - seat]))));
      for (final (i, what) in const [Rotulo.perdidaEmSi, Rotulo.perdidaNoErro, Rotulo.perdidaNoAcerto].indexed) {
        final row = find.ancestor(of: said(what), matching: find.byType(Row)).first;
        final figures = [for (final e in find.descendant(of: row, matching: find.byType(WorkedText)).evaluate()) onScreen(e.renderObject! as RenderBox)];
        expect(figures, hasLength(3), reason: 'line $i');
        expect(figures.first.left, moreOrLessEquals(mine.left, epsilon: 2));
        expect(figures.last.right, moreOrLessEquals(theirs.right, epsilon: 2));
      }
    }
  });

  testWidgets('what took nobody a candle is not on the bill', (tester) async {
    await prepare(tester);
    const all = [Rotulo.perdidaEmSi, Rotulo.perdidaNoErro, Rotulo.perdidaNoAcerto];
    for (final (lost, left) in const <(List<Lost>, List<String>)>[
      ([(self: 0, wrong: 0, fated: 3), (self: 0, wrong: 0, fated: 0)], [Rotulo.perdidaNoAcerto]),
      ([(self: 0, wrong: 0, fated: 0), (self: 0, wrong: 0, fated: 0)], []),
    ]) {
      await alone(tester, bill(house(lost: lost), 0, short));
      expect(words().where(all.contains), left);
      expect(words().contains(Rotulo.nenhumaVela), left.isEmpty);
      expect(words().contains(short.first), left.isNotEmpty);
    }
  });

  testWidgets('how often they talked is there for whoever did, and how far down it was', (tester) async {
    await prepare(tester);
    for (final (talked, depth) in const [(0, Cellar.door), (3, Cellar.mirror), (12, Cellar.bottom)]) {
      await alone(tester, bill(house(talked: talked, depth: depth), 0, short));
      expect(words().where((w) => w.startsWith(Rotulo.estatFalaram)), [if (talked > 0) '${Rotulo.estatFalaram} $talked']);
      expect(words().where((w) => w.startsWith('DEGRAU')), [if (depth != Cellar.door) Rotulo.degrau(depth).toUpperCase()]);
    }
  });

  testWidgets('the step that has just been opened lies under the bill, clear of the buttons, and the mark leads there', (tester) async {
    await prepare(tester);
    final low = <Rect>{};
    for (final (gift, opened, b) in [
      (null, Cellar.mute, house(depth: Cellar.mirror)),
      (Gift.owners, Cellar.mute, house(depth: Cellar.mirror)),
      // Won at the bottom there is nothing left to open, and that is something too.
      (null, null, house(depth: Cellar.bottom)),
      (Gift.laws, null, house(depth: Cellar.bottom)),
      (Gift.laws, null, house()),
    ]) {
      await alone(tester, bill(b, 0, short, arrived: gift, opened: opened));
      final tag = find.byType(StepTag), deep = b.depth == Cellar.bottom;
      expect(tag, opened != null || deep ? findsOne : findsNothing);
      expect(find.byType(ArrivedTag), gift == null ? findsNothing : findsOne);
      expect(tester.widget<ThumbMark>(find.byType(ThumbMark)).label, opened == null ? Rotulo.revanche : Rotulo.descer);
      low.add(tester.getRect(find.byType(PlateButton)));
      if (tag.evaluate().isEmpty) continue;
      final shown = tester.widget<StepTag>(tag), at = tester.getRect(tag);
      expect((shown.opened, shown.beside), (opened, gift != null));
      expect(tester.getRect(find.byType(PlateButton)).top - tester.getRect(find.byType(PaperSheet)).bottom, greaterThan(90), reason: 'that is all there is to read it in');
      expect(at.top, lessThan(tester.getRect(find.byType(PaperSheet)).bottom));
    }
    expect(low, hasLength(1), reason: 'the buttons make the same room for a letter and for a step');

    // Lost, or on a step they had already opened, there is nothing new.
    for (final b in [house(won: false, flames: 3, depth: Cellar.bottom), house(depth: Cellar.mirror)]) {
      await alone(tester, bill(b, 0, short));
      expect(find.byType(StepTag), findsNothing);
      expect(tester.getRect(find.byType(PlateButton)), isNot(low.single));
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
    await alone(tester, bill(house(talked: 2, depth: Cellar.mirror), 0, short, opened: Cellar.mute));
    expect(find.semantics.byLabel(RegExp('^Sintonia: 7 de 9.*Falaram 2\$')), findsOne);
    expect(find.semantics.byLabel('${Rotulo.abriuDegrau}. Degrau 5, ${Cellar.mute.texto.nome}'), findsOne);
    handle.dispose();
  });

  testWidgets('everything the house can say about a pair is printed large enough', (tester) async {
    await prepare(tester);
    final said = <String>{};
    Future<void> read(HouseBill b, int n, {FinalBlow blow = FinalBlow.rival}) async {
      for (final title in [...facanhasDaDupla(b), apelidoDaDupla(b)]) {
        final r = bill(b, n % 2, const [longA, longB], blow: blow, arrived: n.isOdd ? Gift.lawful : null, opened: b.won ? b.depth.next : null, title: title);
        // Each sentence and each name once is enough.
        if (!{said.add(r.blow), said.add(r.reason)}.contains(true)) continue;
        await alone(tester, r, 3200);
      }
    }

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
          await read(b, n, blow: blow);
        }
      }
    }
    expect(said.length, greaterThan(22), reason: '$said');

    // Those who read each other well and lost: what took their candles, by how much.
    final before = said.length;
    for (final lost in const <List<Lost>>[
      [(self: 3, wrong: 0, fated: 0), (self: 2, wrong: 1, fated: 1)],
      [(self: 0, wrong: 0, fated: 3), (self: 1, wrong: 1, fated: 2)],
      [(self: 0, wrong: 3, fated: 0), (self: 1, wrong: 2, fated: 1)],
    ]) {
      for (final (n, flames) in const [(0, 1), (1, 2), (2, 5), (3, 5)]) {
        await read(house(won: false, flames: flames, asked: 24 + n, inTune: 22, strangers: 12, lost: lost, depth: Cellar.values[n * 2], talked: n * 4), n);
      }
    }
    // And those who won with something to tell, all the way down.
    for (final depth in Cellar.values) {
      for (final talked in const [0, 12]) {
        await read(house(asked: 24 + talked ~/ 12, inTune: 21, strangers: 11, depth: depth, talked: talked), depth.index);
      }
    }
    expect(said.length - before, greaterThan(14), reason: '$said');
    expect(type.under(onTable), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
