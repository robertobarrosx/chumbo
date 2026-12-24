import 'dart:math' as math;

import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/hud/bet.dart';
import 'package:chumbo/ui/hud/blind_cloth.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/slate.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// Proof sheets of what comes to the table for Palitinho, Corda and Venda:
/// every state on its own, then both people face to face on the real table.
void main() {
  const even = Rotulo.parEhSeu, odd = Rotulo.imparEhSeu;
  SlateBoard words((String, String) w, {String line = '', bool lit = false}) => SlateBoard(left: w.$1, right: w.$2, line: line, lit: lit);
  final slates = [
    const SlateBoard(line: Rotulo.mostreDedos, fingers: true),
    const SlateBoard(line: Rotulo.dedosDemais, warning: true, fingers: true),
    words(Rotulo.segureCorda, line: Rotulo.ritmo),
    words(Rotulo.bataDedo, line: Rotulo.ritmo, lit: true),
    words(Rotulo.naoMostrou),
    words(Rotulo.cordaPartiu),
  ];
  Widget at(Offset o, Size size, Widget child) => Positioned(left: o.dx, top: o.dy, width: size.width, height: size.height, child: child);
  Widget mark(ThumbState state, [double progress = 0]) => Positioned(left: 370, top: 1615, child: ThumbMark(state: state, progress: progress));

  testWidgets('the slate', (tester) async {
    await prepare(tester, physical: const Size(2040, 1870), dpr: 1);
    await loadTable(tester);
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF1B4A3F),
        child: Stack(
          children: [
            for (final (i, s) in slates.indexed) ...[
              Positioned(left: 60 + 1000.0 * (i % 2), top: 50 + 610.0 * (i ~/ 2), child: s),
              if (i == 2 || i == 3) Positioned(left: 60 + 1000.0 * (i % 2) + 330, top: 50 + 610.0 * (i ~/ 2) + 75, child: ThumbMark(state: i == 2 ? ThumbState.idle : ThumbState.held)),
            ],
          ],
        ),
      ),
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    await snap(tester, 'proof_slate');
  });

  testWidgets('bets, sums and the signal', (tester) async {
    await prepare(tester, physical: const Size(1720, 1560), dpr: 1);
    await loadTable(tester);
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF6E1410),
        child: Stack(
          children: [
            for (final (i, w) in const [
              BetPlaque(text: even),
              BetPlaque(text: odd, ready: true),
              BetPlaque(text: even, ready: true, beat: 2),
              BetPlaque(text: odd, ready: true, beat: 3),
              SumPlaque(sum: 4, parity: Rotulo.par, detail: Rotulo.voceLeva, mine: true),
              SumPlaque(sum: 3, parity: Rotulo.impar, detail: Rotulo.ninguemLeva, mine: false),
              SumPlaque(sum: null, parity: Rotulo.ninguem, detail: Rotulo.ninguemLeva, mine: false),
              GoStamp(text: Rotulo.ja),
            ].indexed)
              at(Offset(60 + 840.0 * (i % 2) + (i == 7 ? 130 : 0), 100 + 370.0 * (i ~/ 2)), i == 7 ? GoStamp.size : BetPlaque.size, w),
          ],
        ),
      ),
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    await snap(tester, 'proof_bet');
  });

  testWidgets('the cloth, from the first turn to the last', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    const shut = Rotulo.fecheOsOlhos, dark = Rotulo.olhosFechados, open = Rotulo.podeOlhar, note = Rotulo.dedoAteOSino;
    final advice = at(QuestionCard.origin, QuestionCard.size, QuestionCard(Rotulo.espereFechar('Maximilian'), heading: Item.blindfold.texto.nome.toUpperCase()));
    BlindCloth veil(double fall, (String, String) words, {String? note, ThumbState? mark, double progress = 0, bool dim = false}) =>
        BlindCloth(cloth: clothSprite, fall: fall, words: words, note: note, mark: mark, progress: progress, dim: dim);
    for (final (name, cloth) in [
      ('game_blind_1', veil(.42, shut, note: note, mark: ThumbState.idle)),
      ('game_blind_2', veil(1, shut, note: note, mark: ThumbState.held, progress: .6)),
      ('game_blind_3', veil(1, dark, note: note, mark: ThumbState.held, dim: true)),
      ('game_blind_4', veil(1, open)),
      // What the game shows on a machine that lost the picture.
      ('game_blind_painted', const BlindCloth(fall: 1, words: shut, note: note, mark: ThumbState.held, progress: .6)),
    ]) {
      await show(tester, TableScene(key: ValueKey(name), candles: 5, gun: 0, mine: [advice], rival: [at(BlindCloth.origin, BlindCloth.size, cloth)]));
      await settle(tester, 1200);
      expect(tester.takeException(), isNull);
      await snap(tester, name);
    }
  });

  testWidgets('both games face to face', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    Widget board(int i) => at(SlateBoard.origin, SlateBoard.size, HudSlot(edge: SlateBoard.travel, child: slates[i]));
    Widget plaque(Widget w) => at(BetPlaque.origin, BetPlaque.size, HudSlot(instant: true, child: w));
    Widget signal() => at(GoStamp.origin, GoStamp.size, const HudSlot(instant: true, child: GoStamp(text: Rotulo.ja)));
    for (final (name, gun, mine, rival) in [
      ('game_sticks', null, [board(0), plaque(const BetPlaque(text: even, ready: true, beat: 1))], [board(1), plaque(const BetPlaque(text: odd, beat: 1))]),
      ('game_sum', null, [board(0), plaque(const SumPlaque(sum: 4, parity: Rotulo.par, detail: Rotulo.voceLeva, mine: true))], [board(0), plaque(const SumPlaque(sum: 4, parity: Rotulo.par, detail: Rotulo.levaDeVoce, mine: false))]),
      ('game_rope', math.pi / 2, [board(2), mark(ThumbState.idle)], [board(3), mark(ThumbState.held)]),
      ('game_go', -math.pi / 2, [board(3), mark(ThumbState.held), signal()], [board(3), mark(ThumbState.held), signal()]),
    ]) {
      await show(tester, TableScene(candles: 5, gun: gun, mine: mine, rival: rival));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await snap(tester, name);
    }
  });
}
