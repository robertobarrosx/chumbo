import 'dart:convert';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:chumbo/ui/letters/own_writer.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../stage/sim.dart' show says;
import '../ui/kit.dart';
import 'phone.dart';

/// Two people who come here often, have never written to each other, and have nothing to hear
/// first.
Map<String, Object> often({int? told}) => {
  'caderneta': jsonEncode({
    'matches': 11,
    'opened': 6,
    'openedAt': 8,
    'names': ['Ana', 'Beto'],
    'hints': ['parede'],
    if (told != null) ...{'told': told, 'toldAt': 9},
    'pages': [
      {
        'people': [
          {'name': 'Ana', 'wins': {'classic': 4}},
          {'name': 'Beto', 'wins': {'classic': 3}},
        ],
      },
    ],
  }),
};

/// The paper in the drawer: from what the table says at the door to the sheet itself.
void main() {
  TitleScreen title(WidgetTester tester) => tester.widget(find.byType(TitleScreen));
  bool paper(WidgetTester tester) => says(Fala.aberturaPapel, title(tester).pending);
  Future<void> go(WidgetTester tester, void Function() how) async {
    how();
    await settle(tester, 1600);
  }

  testWidgets('what the table says leads to the sheet, and whoever touches it does not hear it again', (tester) async {
    await openGame(tester, '', TitleScreen, kept: often());
    expect(paper(tester), isTrue, reason: '${title(tester).pending}');
    await tester.tap(find.bySemanticsLabel(RegExp('^${Rotulo.gaveta}. ')));
    await settle(tester, 2600);
    expect(find.byType(LedgerScreen), findsOneWidget);
    expect(find.byType(DrawerInside), findsOneWidget);
    // Half of it lies under the letters.
    const corner = Alignment(.7, .8);
    final sheet = find.bySemanticsLabel(CartaDeVoces.folha);
    expect(sheet.hitTestable(at: corner), findsOneWidget, reason: 'the drawer is out, and it lies there');
    expect(find.bySemanticsLabel(RegExp('^${Rotulo.gaveta}. Tem papel')), findsOneWidget);
    await tester.tapAt(corner.withinRect(tester.getRect(sheet)));
    await settle(tester, 700);
    expect(find.byType(OwnWriter), findsOneWidget);

    // Back out of all of it, and in again.
    final book = tester.state<LedgerScreenState>(find.byType(LedgerScreen));
    while (book.back()) {
      await settle(tester, 900);
    }
    await go(tester, book.widget.onBack);
    for (var i = 0; i < 3; i++) {
      expect(paper(tester), isFalse);
      await go(tester, title(tester).onOptions);
      await go(tester, tester.widget<OptionsScreen>(find.byType(OptionsScreen)).onBack);
    }
    await shutGame(tester);
  });

  testWidgets('whoever has torn the leaf of today leaves knowing that there is another tomorrow', (tester) async {
    for (var i = 0; i < 6; i++) {
      await openGame(tester, 'title+gifts+torn4', TitleScreen);
      expect(says(Fala.aberturaAmanha, title(tester).pending), isTrue, reason: '${title(tester).pending}');
      expect(title(tester).ofLeaf, isTrue);
      await shutGame(tester);
    }
  });

  testWidgets('a rehearsal with a letter of theirs has a drawer that opens', (tester) async {
    await openGame(tester, 'ledger+gifts+own6+kept2', LedgerScreen);
    await tester.tap(find.byType(DrawerFront));
    await settle(tester, 900);
    for (final what in [RegExp('^Ana e Beto'), CartaDeVoces.maco(2)]) {
      expect(find.bySemanticsLabel(what), findsOneWidget);
    }
    await shutGame(tester);
  });

  testWidgets('it is said again some matches later, and not the next time they pass by', (tester) async {
    await openGame(tester, '', TitleScreen, kept: often(told: 1));
    expect(paper(tester), isTrue);
    await go(tester, title(tester).onOptions);
    await go(tester, tester.widget<OptionsScreen>(find.byType(OptionsScreen)).onBack);
    expect(paper(tester), isFalse);
    expect(title(tester).onPaper, isNull);
    await shutGame(tester);
    // The fourth time never comes.
    await openGame(tester, '', TitleScreen, kept: often(told: 3));
    expect(paper(tester), isFalse);
    await shutGame(tester);
  });
}
