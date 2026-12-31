import 'dart:convert';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../stage/sim.dart' show says;
import 'phone.dart';

/// Time goes by with the game open: what the title knows is not only what it knew when it was
/// drawn.
void main() {
  testWidgets('what two people wrote to each other is there when they come back, without closing the game', (tester) async {
    // It sleeps for twelve hours, and there are a few seconds left of them.
    final ripe = DateTime.now().add(const Duration(seconds: 7));
    await openGame(tester, '', TitleScreen, kept: {
      'caderneta': jsonEncode({
        'matches': 40,
        'opened': 7,
        'openedAt': 1,
        'names': ['Ana', 'Beto'],
        'pages': [
          {
            'people': [
              {'name': 'Ana', 'wins': {'classic': 9}},
              {'name': 'Beto', 'wins': {'classic': 8}},
            ],
            'own': {'lines': ['Oi.', 'Oi.'], 'at': ripe.subtract(const Duration(hours: 12)).toIso8601String()},
          },
        ],
      }),
    });
    TitleScreen title() => tester.widget(find.byType(TitleScreen));
    if (DateTime.now().isBefore(ripe)) expect(title().letter, false);

    turn(tester, away);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(ripe.difference(DateTime.now()) + const Duration(milliseconds: 50)));
    turn(tester, back);
    await tester.pump();
    expect(title().letter, true);
    expect(says(Fala.cartaEspera, title().pending), true, reason: '${title().pending}');
    await shutGame(tester);
  });
}
