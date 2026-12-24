import 'package:chumbo/content/falas.dart';
import 'package:chumbo/content/linhas.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// What the letters bring, at the table.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Bots play until somebody has to decide under [law].
  Future<Sim> under(Law law) async {
    for (var seed = 0; ; seed++) {
      final s = Sim(GameMode.chaos, seed);
      s.m.receive(Gift.laws);
      s.d.play(first: 0);
      while (s.m.loads < 3 && !s.m.matchOver) {
        await s.step();
        if (s.d.lawSeal == law && s.d.phase == Phase.turn && s.d.open && s.d.holds.every((h) => h == null)) return s..hands = false;
      }
      if (seed > 5) fail('no $law in five matches');
    }
  }

  test('under the silence the table never stops asking, and nobody checks who tells', () async {
    final s = await under(Law.silencio), d = s.d, asked = <String>{};
    d.closeCard(d.asked);
    for (var i = 0; i < 45 * 30; i++) {
      await s.step();
      if (d.caption case final c? when falas[Fala.puxaConversa]!.contains(c.text)) asked.add(c.text);
    }
    expect(asked.length, greaterThan(2));

    final who = d.asked, by = 1 - who;
    expect(d.canAccuse, isTrue);
    d.padDown(by, 0);
    await s.until(() => d.phase == Phase.turn && d.open && d.asked == by, within: 6);
    expect(s.m.turn, by, reason: 'the turn went by');
    // Whoever has just lost it may tell too, and that is all for this load.
    expect(d.canAccuse, isTrue);
    d.padDown(who, 0);
    await s.until(() => d.phase == Phase.turn && d.open && d.asked == who, within: 6);
    expect(d.canAccuse, isFalse);
  });
}
