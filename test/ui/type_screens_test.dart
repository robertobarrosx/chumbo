import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'screen_ledger_test.dart' show busy;
import 'type_kit.dart';

/// Every text of the screens, on a tall phone and on a 16:9 one.
void main() {
  void nop() {}
  final type = TypeAudit()..listen();

  for (final size in [phone, short]) {
    testWidgets('screens at ${size.width.round()} x ${size.height.round()}', (tester) async {
      await prepare(tester, physical: size, dpr: size.width / 1000, sharp: false);
      for (final screen in [
        TitleScreen(pending: Rotulo.revanchePendente(longA), onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop),
        for (final m in GameMode.values) ModeScreen(selected: m, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, chooser: Rotulo.escolhe(longA)),
        for (final m in GameMode.values) SeatsScreen(names: const [longA, longB], mode: m, rules: m.texto.primeiraVez, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
        OptionsScreen(value: const OptionsData(), onChanged: (_) {}, onBack: nop, onResetHints: nop),
        LedgerScreen(ledger: busy(), onBack: nop, onChanged: nop, onRematch: (_, _) {}),
        // What the letters add.
        for (final letter in [true, false]) TitleScreen(owners: const [longA, longB], letter: letter, onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop),
        for (final m in GameMode.values) ModeScreen(selected: m, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, house: true, lawful: true, onLawful: (_) {}),
        SeatsScreen(names: const [longA, longB], mode: GameMode.house, stakes: true, onStakes: (_) {}, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
        OptionsScreen(value: const OptionsData(), drawer: true, onChanged: (_) {}, onBack: nop, onResetHints: nop),
      ]) {
        await show(tester, KeyedSubtree(key: UniqueKey(), child: screen));
        await settle(tester, 1500);
        type.read(tester);
      }
      for (final (gifts, pages) in [(const <Gift>{}, 7), (Gift.values.toSet(), 9)]) {
        await show(tester, HowToScreen(key: UniqueKey(), onBack: nop, gifts: gifts));
        await settle(tester, 1500);
        type.read(tester);
        for (var i = 2; i <= pages; i++) {
          await tester.tap(find.bySemanticsLabel('$i'));
          await settle(tester, 900);
          type.read(tester);
        }
      }
      // The maker's name on the pencil is an ornament; the pads and the card in
      // the figures are smaller than the real ones, but never too small.
      final figures = [Rotulo.emRivalDetalhe, Rotulo.emVoceDetalhe, Item.aspirin.texto.efeito];
      bool fine(String s) => s.endsWith(Rotulo.jogo) || figures.any(s.endsWith) && double.parse(s.split(' ').first) >= least - .4 || s.contains('scaled');
      expect(type.under(onTable).where((s) => !fine(s)), isEmpty);
    });
  }
}
