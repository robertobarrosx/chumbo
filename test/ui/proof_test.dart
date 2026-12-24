import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/linhas.dart' show perguntas;
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/hud.dart' show Choices;
import 'package:chumbo/stage/layout.dart' show handMarkRadius, midMarkRadius;
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:chumbo/ui/screens/seats_screen.dart' show RulesMat;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart' show longA, longB;

/// Proof sheets: the pieces with the words the game really prints on them, at
/// their own size, one unit per pixel.
void main() {
  void nop() {}

  Future<void> proof(WidgetTester tester, String name, double wide, double high, List<(Size, Widget)> pieces, [int ms = 1400]) async {
    await prepare(tester, physical: Size(wide, high), dpr: 1);
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF1B4A3E),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Wrap(spacing: 28, runSpacing: 30, children: [for (final (size, w) in pieces) SizedBox.fromSize(size: size, child: w)]),
        ),
      ),
    );
    await settle(tester, ms);
    expect(tester.takeException(), isNull);
    await snap(tester, name);
  }

  (Size, Widget) scaled(Size s, double k, Widget w) => (s * k, FittedBox(child: SizedBox.fromSize(size: s, child: w)));

  testWidgets('pads', (tester) => proof(tester, 'proof_pads', 1624, 1960, [
    for (final (l, r) in {for (final m in GameMode.values) ...Choices.of(m), (Choices.claim, null)}) (MoonPads.size, MoonPads(left: l, right: r, onStart: (_) {}, onCancel: nop)),
  ]));

  testWidgets('cards', (tester) => proof(tester, 'proof_cards', 1920, 2360, [
    for (final i in Item.values) (ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeito, flavour: i.texto.sabor, onUse: nop)),
    for (final (i, why) in [(Item.drink, 'Suas velas já estão todas acesas'), (Item.sticks, 'Nada para ganhar do outro lado'), (Item.cuffs, 'Rival já está sem a próxima vez'), (Item.sticks, 'As bandejas já estão trocadas'), (Item.rope, Rotulo.agoraNao)])
      (ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeito, flavour: i.texto.sabor, blockedReason: why, onUse: nop)),
  ]));

  // The mat of every mode, on the longest screen and on the shortest.
  for (final (name, side) in const [('proof_mats', 836.0), ('proof_mats_short', 690.0)]) {
    testWidgets(name, (tester) => proof(tester, name, side * 3 + 160, side * 2 + 150, [
      for (final m in GameMode.values) (Size.square(side), RulesMat(mode: m, rules: m.texto.primeiraVez)),
    ]));
  }

  testWidgets('laws', (tester) => proof(tester, 'proof_laws', 1920, 1730, [
    for (final l in Law.values) (LawNote.size, LawNote(emblem: l.index, nome: l.texto.nome.toUpperCase(), frase: l.texto.frase, regra: l.texto.detalhe)),
  ]));

  testWidgets('questions', (tester) {
    final all = [...perguntas]..sort((a, b) => a.length.compareTo(b.length));
    return proof(tester, 'proof_questions', 1880, 1700, [for (var i = 0; i < 16; i++) (QuestionCard.size, QuestionCard(all[(i * (all.length - 1) / 15).round()]))]);
  });

  testWidgets('small pieces', (tester) => proof(tester, 'proof_small', 1920, 2640, [
    for (final (hint, state) in [
      (null, Rotulo.vezDe(longB)), (Rotulo.fazAtirar, Rotulo.suaVez), (Rotulo.fazEsperar, Rotulo.vezDe(longB)), (Rotulo.fazPuxar, Rotulo.faltam(3)), (Rotulo.fazEspiar, 'Espie'), (Rotulo.naoEhSuaVez, Rotulo.vezDe(longB)), (Rotulo.fazCarregar, 'Você carrega'), (Rotulo.fazContar, Rotulo.vezDe(longB)), //
      (Dica.carga.texto, Rotulo.suaVez), (Dica.moeda.texto, Rotulo.suaVez), (Dica.soltou.texto, Rotulo.suaVez), (Rotulo.fazResponder, Rotulo.suaVez), //
    ])
      (SeatPlate.size, SeatPlate(name: longA, mood: SeatMood.active, state: state, prompt: hint)),
    for (var n = 1; n <= 8; n++) (PeekPad.box.size, PeepBox(open: true, known: [for (var i = 1; i <= n; i++) (i, i % 3 == 2 ? Shell.live : Shell.blank)], hint: '')),
    (PeekPad.box.size, const PeepBox(open: false, known: [], hint: 'Cubra com a mão')),
    for (final lied in [true, false]) (VerdictTag.size, VerdictTag(lied: lied)),
    for (final (r, l) in [(handMarkRadius, Rotulo.segure), (midMarkRadius, Rotulo.maoNaMarca), (midMarkRadius, Rotulo.empate), (130.0, Rotulo.soltemNoClarao)]) (Size.square(r * 2), ThumbMark(radius: r, label: l)),
    for (final (w, by) in [(true, longA), (false, longB), (null, 'Zé')]) scaled(WordPlaque.size, .76, WordPlaque(word: w, by: Rotulo.palavraDe(by), full: Rotulo.ehCheio, empty: Rotulo.ehVazio, mute: Rotulo.semPalavra)),
    for (final (n, by) in [(3, longA), (7, longB), (1, 'Zé')]) scaled(BidPlaque.size, .66, BidPlaque(n: n, by: Rotulo.aguenta(by), unit: n == 1 ? 'clique' : 'cliques')),
  ]));

  testWidgets('bills', (tester) => proof(tester, 'proof_bills', 1920, 2140, [
    for (final (won, blow, title, reason, stats) in const [
      (false, 'Wanderleia cumpriu. Acontece nas melhores mesas.', 'Pulga Atrás da Orelha', 'Duvidou na hora errada 12 vezes. A pulga agradece.', [StatLine(Rotulo.estatDano, 1, 2), StatLine(Rotulo.estatTiros, 9, 12)]),
      (true, 'Você leu a cara de Wanderleia. Estava escrito cheio.', 'Palavra de Honra', 'Venceu sem contar uma mentira. Suspeito.', [StatLine(Rotulo.estatDano, 3, 2), StatLine(Rotulo.estatMentiras, 0, 5), StatLine(Rotulo.estatMentirasColadas, 0, 4)]),
      (false, 'Foi Brasa. Decore essa cara.', 'Ganhou, Não Levou', 'Fez mais estrago e pagou a conta assim mesmo.', [StatLine(Rotulo.estatDano, 11, 9), StatLine(Rotulo.estatVazios, 2, 14), StatLine(Rotulo.estatItens, 12, 10), StatLine(Rotulo.estatEstouros, 2, 1)]),
      (true, 'Venceu na farmácia. Vale igual.', 'A Última Luz', 'Quando tudo apagou, a sua ficou.', [StatLine(Rotulo.estatDano, 6, 4), StatLine(Rotulo.estatVazios, 2, 3), StatLine(Rotulo.estatItens, 7, 7)]),
    ])
      (
        SeatResult.size * .92,
        FittedBox(
          child: SizedBox.fromSize(
            size: SeatResult.size,
            child: SeatResult(won: won, verdict: won ? Rotulo.venceu : Rotulo.perdeu, blow: blow, title: title, reason: reason, me: won ? longB : 'Zé', rival: longA, myScore: 7, rivalScore: 12, stats: stats, onChangeMode: won ? null : nop, onLeaveStart: nop, onLeaveCancel: nop),
          ),
        ),
      ),
  ]));
}
