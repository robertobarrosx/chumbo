import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/linhas.dart' show perguntas;
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/hud.dart' show Choices;
import 'package:chumbo/stage/layout.dart' show handMarkRadius, midMarkRadius;
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/rule_strip.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:chumbo/ui/screens/seats_screen.dart' show RulesMat;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart' show longA, longB, reasons;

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

  testWidgets('cards', (tester) => proof(tester, 'proof_cards', 1920, 1740, [
    for (final i in Item.values) (ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeito, flavour: i.texto.sabor, onUse: nop, onClose: nop)),
    (ItemCard.size, ItemCard(name: Item.rope.texto.nome, effect: Item.rope.texto.efeitoNaSorte, flavour: Item.rope.texto.sabor, onUse: nop)),
  ]));

  // Every reason, next to the shortest name and to the longest.
  testWidgets('cards that say no', (tester) {
    final all = reasons();
    return proof(tester, 'proof_blocked', 1920, 340.0 * all.length + 30, [
      for (final why in all)
        for (final i in [why.startsWith('Suas velas') ? Item.aspirin : Item.magnifier, why.contains('Rival') || why.contains('reflexo') ? Item.cuffs : Item.sticks])
          (ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeito, flavour: i.texto.sabor, blockedReason: why, onUse: nop, onClose: nop)),
    ]);
  });

  // The count in short, twice its size, and caught while it turns.
  testWidgets('counts', (tester) async {
    const wide = 1740.0, high = 1500.0;
    await prepare(tester, physical: const Size(wide, high), dpr: 1);
    Future<void> page(bool later) => show(
      tester,
      ColoredBox(
        color: const Color(0xFF4A2A18),
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Wrap(
            spacing: 50,
            runSpacing: 50,
            children: [
              for (final (live, total, coin, left) in const [(3, 5, false, false), (1, 2, true, false), (null, 5, false, false), (4, 8, true, true)]) scaled(CountTag.size, 2.1, CountTag(live: live, total: total, coin: coin, leftHanded: left)).$2,
              // The last row turns: one shell less, then a new load.
              scaled(CountTag.size, 2.1, later ? const CountTag(live: 2, total: 4, coin: true) : const CountTag(live: 3, total: 5)).$2,
              scaled(CountTag.size, 2.1, later ? const CountTag(live: 4, total: 8) : const CountTag(live: 0, total: 0)).$2,
              scaled(CountTag.size, 2.1, later ? const CountTag(live: null, total: 6) : const CountTag(live: null, total: 7)).$2,
              for (var n = 0; n <= 9; n++) SizedBox.fromSize(size: CountTag.size, child: CountTag(live: n, total: n * 2, coin: n.isOdd)),
              SizedBox.fromSize(size: CountTag.size, child: const CountTag(live: null, total: 8, leftHanded: true)),
            ].map((w) => w is SizedBox ? w : SizedBox.fromSize(size: CountTag.size * 2.1, child: w)).toList(),
          ),
        ),
      ),
    );
    await page(false);
    await settle(tester, 400);
    await page(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 85));
    await snap(tester, 'proof_count');
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('rules', (tester) => proof(tester, 'proof_rules', 1500, 1750, [
    for (final d in Dica.values) (RuleStrip.sizeFor(d.texto), RuleStrip(d.texto)),
    (CaptionStrip.sizeFor(Dica.cheio.texto), CaptionStrip(text: Dica.cheio.texto, instant: true)),
    (const Size(100, 100), const GlyphIcon(Glyph.point, size: 100, color: Color(0xFFF6E7C6))),
    (const Size(300, 300), const GlyphIcon(Glyph.point, size: 300, color: Color(0xFFF6E7C6))),
  ]));

  testWidgets('small pieces', (tester) => proof(tester, 'proof_small', 1920, 3560, [
    for (final (hint, state) in [
      (null, Rotulo.vezDe(longB)), (Rotulo.fazAtirar, Rotulo.suaVez), (Rotulo.fazEsperar, Rotulo.vezDe(longB)), (Rotulo.fazPuxar, Rotulo.faltam(3)), (Rotulo.fazEspiar, 'Espie'), (Rotulo.naoEhSuaVez, Rotulo.vezDe(longB)), (Rotulo.fazTrocar, 'Você carrega'), (Rotulo.fazContar, Rotulo.vezDe(longB)), //
      (Dica.carga.texto, Rotulo.suaVez), (Dica.moeda.texto, Rotulo.suaVez), (Dica.soltou.texto, Rotulo.suaVez), (Rotulo.fazResponder, Rotulo.suaVez), //
    ])
      for (final mood in [SeatMood.active, SeatMood.waiting]) (SeatPlate.size, SeatPlate(name: longA, mood: mood, state: state, prompt: hint)),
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
