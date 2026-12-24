import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The plate of the owners falls into place once, and stays.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const owners = 'ANA E BETO';

  test('it falls when the last letter has been read, before anything else is said', () async {
    final s = Sim(GameMode.classic, 11, gifts: {...Gift.values.take(Gift.owners.index)}), d = s.d;
    String? text;
    d
      ..plate = (() => text)
      ..onLetter = ((g) => text = owners)
      ..play(sealed: Gift.owners, guise: GameMode.classic);
    await s.until(() => d.plating != null, within: 90);
    expect(d.plating, owners);
    expect(d.letter, isNull, reason: 'the table is empty when it falls');
    expect(s.stage.plate, isNull, reason: 'it is still in the air');
    final cord = s.stage.cordRadius;
    await s.until(() => s.stage.plate != null, within: 4);
    expect((s.stage.plate, d.plating), (owners, null));
    expect(s.stage.cordRadius, greaterThan(cord), reason: 'the cord goes round it');
    // The match that follows is like any other.
    while (d.ending == null) {
      await s.step();
      s.check('after the plate');
    }
    expect(s.stage.plate, owners);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a pair that gives its names later finds it falling when they sit down, and is greeted', () async {
    final s = Sim(GameMode.classic, 4)..hands = false, d = s.d;
    d
      ..plate = (() => owners)
      ..play();
    await s.until(() => d.plating != null, within: 4);
    await s.until(() => s.stage.plate == owners, within: 4);
    await s.until(() => d.caption != null, within: 1);
    final said = [for (final l in falas[Fala.aberturaDonos]!) l.replaceAll('{a}', 'Brasa').replaceAll('{b}', 'Cinza')];
    expect(said, contains(d.caption!.text));
  });

  test('once it is there, nobody waits for it again', () async {
    final times = <double>[];
    for (final there in [false, true]) {
      final s = Sim(GameMode.classic, 4)..hands = false, d = s.d;
      if (there) s.stage.plate = owners;
      d
        ..plate = (() => there ? owners : null)
        ..play(first: 0);
      await s.until(() => d.open && d.phase == Phase.turn);
      expect(d.plating, isNull);
      times.add(s.t);
    }
    expect(times[1], times[0]);
  });
}
