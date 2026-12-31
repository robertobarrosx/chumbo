import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:chumbo/content/cartas.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/gift_card.dart';
import 'package:chumbo/ui/letters/initials.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/owed_strip.dart';
import 'package:chumbo/ui/letters/stake_sheet.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// Pieces at their own size on dark wood, one image pixel per unit.
Future<void> board(WidgetTester tester, String name, Size size, List<Widget> children, [int ms = 0]) async {
  await prepare(tester, physical: size, dpr: 1);
  await show(tester, Room(child: Stack(clipBehavior: Clip.none, children: children)));
  if (ms > 0) await settle(tester, ms);
  await snap(tester, name);
}

LetterText letter(Gift g) => LetterText.of(g, year: '24 de dezembro');

/// The last bill, with whatever has been pinned to it.
Widget bill({required bool won, bool stats = true, bool long = false, String? owed, bool gone = false, Gift? arrived, ui.Image? seal}) => Positioned(
  left: SeatResult.origin.dx,
  top: SeatResult.origin.dy,
  child: SeatResult(
    won: won,
    verdict: won ? Rotulo.venceu : Rotulo.perdeu,
    blow: won ? 'Voc\u00ea apagou a \u00faltima. Eu vi a sua cara.' : 'Foi Brasa. Decore essa cara.',
    title: won ? 'Corpo Fechado' : 'Ganhou, N\u00e3o Levou',
    reason: won ? 'Terminou com todas as velas acesas.' : 'Fez mais estrago e pagou a conta assim mesmo.',
    me: won ? (long ? 'Wanderleia' : 'Brasa') : (long ? 'Maximilian' : 'Cinza'),
    rival: won ? (long ? 'Maximilian' : 'Cinza') : (long ? 'Wanderleia' : 'Brasa'),
    myScore: won ? 7 : 5,
    rivalScore: won ? 5 : 7,
    stats: stats ? [StatLine('Tiros', won ? 9 : 11, won ? 11 : 9), StatLine('Vazios em si', won ? 4 : 2, won ? 2 : 4), const StatLine(Rotulo.estatEstouros, 1, 1), StatLine('Velas apagadas', won ? 7 : 4, won ? 4 : 7)] : const [],
    onChangeMode: won ? null : () {},
    onLeaveStart: () {},
    onLeaveCancel: () {},
    owed: owed,
    owedGone: gone,
    arrived: arrived?.carta.chegou,
    arrivedHint: arrived == null ? null : Rotulo.abreNaProxima,
    seal: seal,
  ),
);

/// The leaf where both choose, with these three lines out of all the bets.
StakeSheet stake(List<int> bets, {int? mine, int? theirs, double agreed = 0, bool again = false, ValueChanged<int>? onPick}) => StakeSheet(
  heading: Rotulo.quemPerderDeve,
  options: [for (final b in bets) apostas[b], Rotulo.fiadoNada],
  mine: mine,
  theirs: theirs,
  agreed: agreed,
  badge: again ? Rotulo.dobroOuNada : null,
  onPick: onPick ?? (_) {},
);

/// The longest of them, by letters.
final longest = [for (var i = 0; i < apostas.length; i++) i]..sort((a, b) => apostas[b].length - apostas[a].length);

void main() {
  testWidgets('capitals', (tester) async {
    await board(tester, 'v7_capitals', const Size(1800, 1060), [
      CustomPaint(
        size: const Size(1800, 1060),
        painter: BakedPainter('capitals', (c, s) {
          paintPaper(c, Offset.zero & s, seed: 3);
          for (final (i, l) in 'CHUMBO'.split('').indexed) {
            paintInitial(c, Rect.fromLTWH(40 + i % 4 * 440, 30 + i ~/ 4 * 440, 410, 410), l, seed: i);
            paintInitial(c, Rect.fromLTWH(40 + i * 150, 905, 132, 132), l, seed: i);
            // As they lie in the drawer: the word has to jump out at this size.
            paintInitial(c, Rect.fromLTWH(1000 + i * 78, 940, 60, 60), l, seed: i);
          }
        }, EdgeInsets.zero, 1, const Color(0xFFFFFFFF)),
      ),
    ]);
  });

  testWidgets('the seven letters', (tester) async {
    await board(tester, 'v7_letters', const Size(1960, 2240), [
      for (final (i, g) in Gift.values.indexed) Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: LetterSheet(letter: letter(g))),
    ]);
  });

  testWidgets('a folded letter shows nothing of what it brings', (tester) async {
    await prepare(tester, physical: const Size(960, 560), dpr: 1);
    Widget table(Widget? sheet) => ColoredBox(color: const Color(0xFF80603C), child: Stack(children: [if (sheet != null) Positioned(left: 30, top: 30, child: sheet)]));
    await show(tester, table(LetterSheet(letter: letter(Gift.watch), open: 0, ink: 0, back: const GiftCard(gift: Gift.watch))));
    await settle(tester, 2400);
    final shot = await pixels(tester);
    var most = 0;
    for (var i = 0; i < shot.rgba.length; i += 4) {
      for (final (k, v) in const [0x80, 0x60, 0x3C].indexed) {
        most = math.max(most, (shot.rgba[i + k] - v).abs());
      }
    }
    expect(most, lessThanOrEqualTo(2), reason: 'somebody could see the gift through the sealed envelope');

    // Nor is it read out loud to anybody before it is turned.
    final gift = find.bySemanticsLabel(RegExp(RegExp.escape(Gift.watch.carta.presente)));
    expect(gift, findsNothing);
    await show(tester, table(LetterSheet(letter: letter(Gift.watch), open: 1, ink: 1, turn: 1, back: const GiftCard(gift: Gift.watch))));
    await settle(tester, 100);
    expect(gift, findsOneWidget);
  });

  testWidgets('a letter opens', (tester) async {
    await board(tester, 'v7_letter_open', const Size(1960, 2800), [
      for (final (i, o) in const [.02, .15, .3, .4, .5, .6, .72, .9].indexed)
        Positioned(left: 50 + i % 2 * 960, top: 320 + i ~/ 2 * 640, child: LetterSheet(letter: letter(Gift.vest), open: o, ink: 0)),
    ]);
  });

  testWidgets('a letter writes itself', (tester) async {
    await board(tester, 'v7_letter_ink', const Size(1960, 1680), [
      for (final (i, k) in const [.04, .2, .45, .7, .9, 1.0].indexed)
        Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 540, child: LetterSheet(letter: letter(i.isEven ? Gift.vest : Gift.owners), ink: k)),
    ]);
  });

  testWidgets('the seven gifts', (tester) async {
    await board(tester, 'v7_gifts', const Size(1960, 2240), [
      for (final (i, g) in Gift.values.indexed)
        Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: GiftCard(gift: g, note: g.carta.agora)),
    ], 2000);
  });

  testWidgets('what it is worth', (tester) async {
    final all = [
      stake(const [0, 1, 11]),
      stake(const [0, 1, 11], mine: 1, theirs: 2, again: true),
      stake(const [3, 9, 16], mine: 1, theirs: 1, agreed: .62),
      stake(const [3, 9, 16], mine: 1, theirs: 1, agreed: 1),
      stake(longest.take(3).toList(), mine: 0, theirs: 0, agreed: .3, again: true),
      stake(longest.skip(3).take(3).toList(), mine: 3, theirs: 3, agreed: 1),
      stake(const [5, 7, 20], mine: 2, theirs: 2, agreed: 1, again: true),
      stake(const [5, 7, 20], mine: 0, theirs: 0, agreed: 1),
    ];
    await board(tester, 'v7_stake', const Size(1960, 2240), [
      for (final (i, s) in all.indexed) Positioned(left: 50 + i % 2 * 960, top: 40 + i ~/ 2 * 550, child: s),
    ], 900);
  });

  testWidgets('both choose at the same time', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    Widget at(Widget child) => Positioned(left: StakeSheet.origin.dx, top: StakeSheet.origin.dy, child: child);
    await show(
      tester,
      TableScene(
        candles: 6,
        gun: .5,
        mine: [at(stake(const [0, 11, 8], mine: 1, theirs: 2, again: true))],
        rival: [at(stake(const [0, 11, 8], mine: 2, theirs: 1, again: true))],
      ),
    );
    await settle(tester, 900);
    await snap(tester, 'v7_stake_table');
  });

  testWidgets('slips of debt', (tester) async {
    final words = [
      (Rotulo.deve(apostas[0]), false),
      ('Cinza deve: ${apostas[11]}', true),
      ('Maximilian deve: ${apostas[8]}', false),
      ('Wanderleia deve 3 vezes: ${apostas[8]}', true),
      ('Wanderleia deve 12 vezes: ${apostas[15]}', false),
    ];
    await board(tester, 'v7_strips', const Size(1060, 760), [
      for (final (i, w) in words.indexed) Positioned(left: 64, top: 50 + i * 136, child: OwedStrip(text: w.$1, gone: w.$2)),
    ], 2400);
  });

  testWidgets('what the bill brings along', (tester) async {
    final seal = await picture(tester, 'seal');
    Widget plate(String name, SeatMood mood, String state) => Positioned(left: 60, top: 2080, child: SeatPlate(name: name, mood: mood, state: state));
    for (final (i, (gift, debt, long, stats)) in const [(Gift.tab, 0, false, true), (Gift.house, 8, true, true), (null, 11, false, false), (Gift.laws, null, true, false)].indexed) {
      await prepare(tester);
      await loadTable(tester);
      final a = long ? 'Wanderleia' : 'Brasa', b = long ? 'Maximilian' : 'Cinza', bet = debt == null ? null : apostas[debt];
      await show(
        tester,
        TableScene(
          gun: null,
          candles: i.isEven ? 6 : 3,
          mine: [bill(won: false, long: long, stats: stats, owed: bet == null ? null : Rotulo.deve(bet, i == 1 ? 2 : 1), gone: i == 2, arrived: gift, seal: seal), plate(b, SeatMood.out, 'No escuro')],
          rival: [bill(won: true, long: long, stats: stats, owed: bet == null ? null : '$b ${Rotulo.deve(bet, i == 1 ? 2 : 1).replaceFirst('D', 'd')}', gone: i == 2, arrived: gift, seal: seal), plate(a, SeatMood.winner, 'Venceu')],
        ),
      );
      await settle(tester, 2600);
      await snap(tester, 'v7_bill_${i + 1}');
    }
  });

  testWidgets('the sixth poster, and before the fifth letter', (tester) async {
    LetterArt.seal = await picture(tester, 'seal');
    addTearDown(() => LetterArt.seal = null);
    await board(tester, 'v7_poster', const Size(3400, 1440), [
      for (final (i, (shut, wait)) in const [(false, null), (true, null), (true, 2), (true, 0)].indexed) Positioned(left: 60 + i * 840, top: 50, width: 760, height: 1330, child: ModePoster(GameMode.house, shut: shut, wait: wait)),
    ]);
    await board(tester, 'v7_poster_short', const Size(3400, 1060), [
      for (final (i, (mode, shut, wait)) in const [(GameMode.house, false, null), (GameMode.house, true, null), (GameMode.house, true, 1), (GameMode.chaos, false, null)].indexed)
        Positioned(left: 60 + i * 840, top: 40, width: 760, height: 960, child: ModePoster(mode, shut: shut, wait: wait)),
    ]);
  });

  testWidgets('a letter turns over', (tester) async {
    await board(tester, 'v7_letter_turn', const Size(1960, 2240), [
      for (final (i, t) in const [.12, .3, .45, .55, .75, .92].indexed)
        Positioned(left: 50 + i % 2 * 960, top: 60 + i ~/ 2 * 560, child: LetterSheet(letter: letter(Gift.vest), turn: t, back: const GiftCard(gift: Gift.vest))),
      for (final (i, o) in const [.8, .4].indexed)
        Positioned(left: 50 + i % 2 * 960, top: 60 + 3 * 560, child: LetterSheet(letter: letter(Gift.vest), turn: 1, open: o, back: const GiftCard(gift: Gift.vest))),
    ], 400);
  });
}
