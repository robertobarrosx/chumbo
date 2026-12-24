import 'package:chumbo/app/options.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/core_space.dart';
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

/// Every screen on a phone of this [size], with the text blown up, a notch and
/// a gesture bar. One file per size (fit_*_test.dart), so that they run side
/// by side.
void fits(Size size) => testWidgets('fit ${size.width.round()} x ${size.height.round()}, text at 1.3, with notch and gesture bar', (tester) async {
  void nop() {}
  await prepare(tester, physical: size, sharp: false);
  const pad = EdgeInsets.only(top: 40, bottom: 24);
  final all = <String, Widget>{
    'title': TitleScreen(pending: 'Wanderleia tem uma revanche a cobrar', onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop),
    'mode': ModeScreen(selected: GameMode.bluff, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, chooser: 'Wanderleia escolhe'),
    'flipped': Flipped(child: ModeScreen(selected: GameMode.wager, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop)),
    'seats': SeatsScreen(names: const ['Wanderleia', 'Maximilian'], mode: GameMode.wager, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
    'options': OptionsScreen(value: const OptionsData(), onChanged: (_) {}, onBack: nop, onResetHints: nop),
    'howto': HowToScreen(onBack: nop),
    'ledger': LedgerScreen(ledger: busy(3), onBack: nop, onChanged: nop, onRematch: (_, _) {}),
    'blank ledger': LedgerScreen(ledger: Ledger(), onBack: nop, onChanged: nop),
  };
  for (final MapEntry(:key, :value) in all.entries) {
    await show(tester, KeyedSubtree(key: ValueKey(key), child: value), textScale: 1.3, padding: pad);
    await settle(tester, 1500);
    expect(tester.takeException(), isNull, reason: key);
  }
});
