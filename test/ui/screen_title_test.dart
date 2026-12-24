import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  testWidgets('title: cover, with a debt, and on a short phone', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    void nop() {}
    Future<void> shot(String name, {String? pending, bool logo = true, int ms = 2600}) async {
      await show(tester, Hero3(child: TitleScreen(key: ValueKey(name), logo: logo ? heroLogo : null, pending: pending, onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop)));
      await settle(tester, ms);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }

    await shot('title_1');
    await shot('title_2', pending: 'Wanderleia tem uma revanche a cobrar');
    tester.view.physicalSize = short;
    await shot('title_short', pending: 'Cinza tem uma revanche a cobrar', logo: false);
  });
}
