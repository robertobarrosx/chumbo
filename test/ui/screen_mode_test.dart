import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  testWidgets('modes: the five posters', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    void nop() {}
    Future<void> shot(String name, GameMode m, {String? chooser}) async {
      await show(tester, Hero3(reading: true, child: ModeScreen(key: ValueKey(name), selected: m, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, chooser: chooser)));
      await settle(tester, 1600);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }

    for (final m in modeOrder) {
      await shot('mode_${m.name}', m, chooser: m == GameMode.wager ? 'Wanderleia escolhe' : null);
    }
    tester.view.physicalSize = short;
    await shot('mode_short', GameMode.bluff);
  });
}
