import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  testWidgets('title: cover, with a debt, and on a short phone', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    void nop() {}
    Future<void> shot(String name, {String? pending, bool letter = false, bool logo = true, int ms = 2600}) async {
      await show(tester, Hero3(child: TitleScreen(key: ValueKey(name), logo: logo ? heroLogo : null, pending: pending, letter: letter, onPlay: nop, onHowTo: nop, onOptions: nop, onLedger: nop)));
      await settle(tester, ms);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }

    await shot('title_1');
    await shot('title_2', pending: 'Wanderleia tem uma revanche a cobrar');
    await shot('title_painted', pending: 'Ningu\u00e9m mexeu no lacre. Eu vigiei.', letter: true, ms: 1800);
    LetterArt.seal = await picture(tester, 'seal');
    LetterArt.envelope = await picture(tester, 'env');
    addTearDown(() => LetterArt.seal = LetterArt.envelope = null);
    await shot('title_letter', pending: 'Tem carta na mesa. Uma pessoa s\u00f3 n\u00e3o abre.', letter: true, ms: 4400);
    tester.view.physicalSize = short;
    await shot('title_short', pending: 'Cinza tem uma revanche a cobrar', logo: false);
    await shot('title_letter_short', letter: true, logo: false);
  });
}
