import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/linhas.dart' show perguntas;
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/hud/bet.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/round_banner.dart';
import 'package:chumbo/ui/hud/rule_strip.dart';
import 'package:chumbo/ui/hud/slate.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// Every text on the cards, slates and plaques that come and go.
void main() {
  void nop() {}
  final type = TypeAudit()..listen();

  testWidgets('items', (tester) async {
    await prepare(tester);
    for (final i in Item.values) {
      for (final why in [null, ...reasons()]) {
        await type.table(tester, ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeito, flavour: i.texto.sabor, blockedReason: why, onUse: nop, onClose: nop), 50);
      }
      for (final close in [null, nop]) {
        await type.table(tester, ItemCard.size, ItemCard(name: i.texto.nome, effect: i.texto.efeitoNaSorte, flavour: i.texto.sabor, useLabel: Rotulo.levar, onUse: nop, onClose: close), 50);
      }
    }
    final small = type.under(toAct);
    bool of(Iterable<String> texts, String t) => texts.any((s) => t.replaceAll(RegExp('[\n\u00A0]'), ' ').endsWith(s));
    // Only the flavour, and a long reason next to a long name.
    expect([for (final t in small) if (!of([for (final i in Item.values) i.texto.sabor, ...reasons()], t)) t], isEmpty);
    expect([for (final t in small) if (double.parse(t.split(' ').first) < onTable) t], isEmpty);
  });

  testWidgets('laws', (tester) async {
    await prepare(tester);
    for (final l in Law.values) {
      final name = l.texto.nome.toUpperCase();
      for (final both in [true, false]) {
        await type.table(tester, LawCard.size, LawCard(nome: name, frase: !both && l == Law.vira ? Rotulo.viraLadoALado : l.texto.frase, emblem: l.index, twoWays: both, instant: true), 100);
      }
      await type.table(tester, LawNote.size, LawNote(emblem: l.index, nome: name, frase: l.texto.frase, regra: l.texto.detalhe), 100);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the steps down', (tester) async {
    await prepare(tester);
    for (final step in Cellar.values) {
      await type.table(tester, StepCard.size, StepCard(step: step), 600);
      await type.table(tester, StepNote.sizeOf(step), StepNote(depth: step), 600);
      expect(type.under(onTable), isEmpty, reason: step.name);
    }
    for (final step in Cellar.values.skip(1)) {
      await type.table(tester, StepSeal.size, StepSeal(step: step));
      for (final beside in [false, true]) {
        await type.table(tester, StepTag.size, StepTag(opened: step, beside: beside), 600);
      }
      expect(type.under(onTable), isEmpty, reason: 'the coin and the tag of ${step.name}');
    }
  });

  testWidgets('slates, tickets and tags', (tester) async {
    await prepare(tester);
    for (final last in [true, false]) {
      await type.table(tester, RoundBanner.size, RoundBanner(round: 5, myWins: 2, rivalWins: 2, last: last), 1500);
    }
    for (final (live, blank) in [(4, 4), (1, 1), (0, 8)]) {
      for (final hidden in [true, false]) {
        await type.table(tester, ShellCount.size, ShellCount(live: live, blank: blank, hidden: hidden), 100);
      }
    }
    for (final live in [0, 3, null]) {
      await type.table(tester, CountTag.size, CountTag(live: live, total: 8, coin: true), 300);
    }
    for (final lied in [true, false]) {
      await type.table(tester, VerdictTag.size, VerdictTag(lied: lied), 100);
    }
    await type.table(tester, BidGrid.size, BidGrid(count: 8, chosen: 3, committed: 1, onPick: (_) {}), 300);
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('questions are read out loud at a glance', (tester) async {
    await prepare(tester);
    await type.table(tester, QuestionCard.size, const QuestionCard('?'), 50);
    expect(type.under(onTable), isEmpty, reason: 'the heading');
    for (final q in perguntas) {
      await type.table(tester, QuestionCard.size, QuestionCard(q), 50);
    }
    expect(type.under(44).where((t) => !const ['LEIA', 'EM VOZ', 'ALTA'].any(t.endsWith)), isEmpty);
    // The same card tells whoever used the blindfold what to wait for.
    for (final a in [Rotulo.espereFechar(longB), Rotulo.segureEcubra, Rotulo.tirouDedo(longB)]) {
      await type.table(tester, QuestionCard.size, QuestionCard(a, heading: Item.blindfold.texto.nome.toUpperCase()), 50);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('what has to be learnt, about whoever has the longest name', (tester) async {
    await prepare(tester);
    for (final t in {for (final d in Dica.values) ...{d.texto, d.para(longA), d.para(longB)}}) {
      await type.table(tester, RuleStrip.sizeFor(t), RuleStrip(t), 50);
    }
    expect(type.under(toAct), isEmpty);
  });

  testWidgets('both games of fingers', (tester) async {
    await prepare(tester);
    for (final text in [Rotulo.parEhSeu, Rotulo.imparEhSeu]) {
      await type.table(tester, BetPlaque.size, BetPlaque(text: text, seal: Rotulo.pronto, ready: true));
    }
    for (final (n, detail) in [(2, Rotulo.voceLeva), (3, Rotulo.ninguemLeva), (4, Rotulo.levaDeVoce)]) {
      await type.table(tester, SumPlaque.size, SumPlaque(sum: n, parity: n.isEven ? Rotulo.par : Rotulo.impar, detail: detail, mine: n == 2));
    }
    await type.table(tester, SumPlaque.size, const SumPlaque(sum: null, parity: Rotulo.ninguem, detail: Rotulo.ninguemLeva, mine: false));
    for (final (words, line) in [(('', ''), Rotulo.mostreDedos), (('', ''), Rotulo.dedosDemais), (('', ''), Rotulo.armaGira), (Rotulo.segureCorda, Rotulo.ritmo), (Rotulo.bataDedo, Rotulo.ritmo)]) {
      await type.table(tester, SlateBoard.size, SlateBoard(left: words.$1, right: words.$2, line: line, warning: line == Rotulo.dedosDemais));
    }
    expect(type.under(toAct), isEmpty);
    for (final words in [Rotulo.naoMostrou, Rotulo.naoSegurou, Rotulo.cordaPartiu]) {
      await type.table(tester, SlateBoard.size, SlateBoard(left: words.$1, right: words.$2, line: ''));
    }
    await type.table(tester, GoStamp.size, const GoStamp(text: Rotulo.ja));
    expect(type.under(96), isEmpty);
  });

  // Once read, plaques step aside and shrink: lib/stage/hud.dart.
  testWidgets('plaques, at the size they are left on the table', (tester) async {
    await prepare(tester);
    for (final w in [true, false, null]) {
      for (final by in [Rotulo.palavraDe(longA), Rotulo.palavraDe(longB), null]) {
        await type.table(tester, WordPlaque.size, WordPlaque(word: w, by: by, full: Rotulo.ehCheio, empty: Rotulo.ehVazio, mute: Rotulo.semPalavra), 600);
      }
    }
    expect(type.under(onTable, scale: .76), isEmpty, reason: 'word');
    for (var n = 1; n <= 7; n++) {
      await type.table(tester, BidPlaque.size, BidPlaque(n: n, by: Rotulo.aguenta(n.isEven ? longA : longB), unit: n == 1 ? 'clique' : 'cliques'), 600);
    }
    expect(type.under(onTable, scale: .66), isEmpty, reason: 'bid');
    for (var n = 1; n <= 7; n++) {
      await type.table(tester, PullCounter.size, PullCounter(left: n), 600);
    }
    expect(type.under(onTable, scale: .74), isEmpty, reason: 'counter');
    for (final lied in [true, false]) {
      await type.table(tester, TruthStamp.size, TruthStamp(lied: lied, lie: Rotulo.mentiu, truth: Rotulo.verdade, twoWays: false), 1000);
    }
    expect(type.under(onTable, scale: .7), isEmpty, reason: 'truth');
  });
}
