import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'screen_ledger_test.dart' show busy;

/// What a screen reader finds: each control on its own, by its own name.
void main() {
  void nop() {}
  Future<void> reads(WidgetTester tester, Widget screen, List<String> labels) async {
    await prepare(tester, sharp: false);
    await show(tester, screen);
    await settle(tester, 2000);
    for (final l in labels) {
      expect(find.bySemanticsLabel(l), findsOneWidget, reason: l);
    }
  }

  testWidgets('the cover', (t) => reads(t, TitleScreen(onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop), [Rotulo.jogo, Rotulo.jogar.toUpperCase(), Rotulo.comoJogar, Rotulo.opcoes, Rotulo.caderneta]));
  testWidgets('the modes', (t) => reads(t, ModeScreen(selected: GameMode.quick, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop), [Rotulo.voltar, Rotulo.confirmar.toUpperCase(), '1', '5']));
  testWidgets('the seats', (t) => reads(t, SeatsScreen(names: const ['Brasa', 'Cinza'], mode: GameMode.classic, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop), [Rotulo.voltar, 'SENTAR', Rotulo.sortearNomes]));
  testWidgets('the options', (t) => reads(t, OptionsScreen(value: const OptionsData(), onChanged: (_) {}, onBack: nop, onResetHints: nop), [Rotulo.voltar, Rotulo.efeitos, Rotulo.musica, Rotulo.vibracao, Rotulo.naSorte]));
  testWidgets('how to play', (t) => reads(t, HowToScreen(onBack: nop), [Rotulo.voltar, '1', '7']));
  testWidgets('the ledger', (t) => reads(t, LedgerScreen(ledger: busy(), onBack: nop, onChanged: nop), [Rotulo.voltar, Rotulo.apagarPagina, '1', '4']));
  testWidgets('the ledger, a rematch on offer', (t) => reads(t, LedgerScreen(ledger: busy(), onBack: nop, onChanged: nop, onRematch: (_, _) {}), [Rotulo.apagarPagina, Rotulo.revanche]));
}
