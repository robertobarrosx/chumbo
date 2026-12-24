import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('bots finish matches in house', () async {
    final times = <double>[];
    var asked = 0, checks = 0, wins = 0;
    for (var seed = 0; seed < 16; seed++) {
      final s = Sim(GameMode.house, seed);
      times.add(await s.play(ritual: seed.isEven, seed: seed));
      asked += s.m.asked;
      checks += s.checks;
      if (s.m.matchWinner == 0) wins++;
    }
    times.sort();
    // ignore: avoid_print
    print('house: median ${(times[8] / 60).toStringAsFixed(1)} min, longest ${(times.last / 60).toStringAsFixed(1)}, $asked questions, $checks checks, $wins wins of 16');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
