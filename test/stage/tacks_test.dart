import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/tacks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// Nicknames that nobody had seen go from the bill to the stock of the gun.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Sim sit(Ledger l, {int seed = 4, GameMode mode = GameMode.quick}) {
    final s = Sim(mode, seed);
    s.stage.tacks = l.driven;
    s.d.ledger = l;
    return s;
  }

  test('won tonight, nailed when they play again, and never twice', () async {
    final l = Ledger(), a = sit(l);
    await a.play(seed: 1);
    final won = [for (final b in a.d.bills!) b.title.nome];
    expect(won.toSet(), hasLength(2));
    expect([for (final b in a.d.bills!) b.fresh], [true, true]);
    expect({for (final t in l.tacks) t.name}, won.toSet());
    expect([for (final t in l.tacks) t.who], everyElement(hasLength(1)));
    expect((l.driven, a.stage.tacks), (0, 0), reason: 'the gun gets them when they sit down again');

    final b = sit(l)..hands = false;
    b.d.play();
    await b.until(() => b.d.caption != null, within: 1);
    expect(b.d.caption!.text, Dica.tacha.texto, reason: 'the first time, it is explained');
    await b.until(() => l.driven == 2, within: 2);
    expect((b.stage.tacks, b.stage.tackUp), (2, 0));

    // The table is the same from then on.
    await b.until(() => b.d.marks != null, within: 2);
    final c = sit(l)..hands = false;
    c.d.play();
    await c.until(() => c.d.marks != null, within: 1);
    expect(c.stage.tacks, 2);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('the next times the table has something to say about it', () async {
    final l = Ledger()..nail('Na Mosca', ''), s = sit(l)..hands = false;
    s.d
      ..hints.add(Dica.tacha.name)
      ..play();
    await s.until(() => s.d.caption != null, within: 1);
    expect([for (final t in falas[Fala.tacha]!) t.split('|').last], contains(s.d.caption!.text));
  });

  test('of the nicknames that fit, a new one comes first', () async {
    final first = sit(Ledger());
    await first.play(seed: 1);
    final common = [for (final b in first.d.bills!) if (raridadeDe(b.title.nome) != Raridade.raro) b.title.nome];
    expect(common, isNotEmpty, reason: 'choose another seed');
    final l = Ledger();
    for (final n in common) {
      l.nail(n, '');
    }
    final had = {...common}, again = sit(l);
    await again.play(seed: 1);
    for (final (p, b) in again.d.bills!.indexed) {
      expect(b.fresh, isNot(had.contains(b.title.nome)));
      if (b.fresh || raridadeDe(b.title.nome) == Raridade.raro) continue;
      final other = again.d.bills![1 - p].title.nome;
      expect([for (final t in titulosPara(p, again.d.match)) t.nome].where((n) => n != other && !had.contains(n)), isEmpty, reason: 'an old one only when nothing new fits');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('against the house both win the same one, and both names go with it', () async {
    final l = Ledger(), s = sit(l, mode: GameMode.house);
    await s.play(seed: 1);
    expect(l.tacks.single.who, ['Brasa', 'Cinza']);
    expect([for (final b in s.d.bills!) (b.title.nome, b.fresh)], everyElement((l.tacks.single.name, true)));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('the side of the stock starts flat and ends edge on', () {
    double seen(int i) => stockRoll[i].entry(0, 0) * stockRoll[i].entry(1, 1) - stockRoll[i].entry(0, 1) * stockRoll[i].entry(1, 0);
    expect(seen(0), closeTo(1, .001));
    for (var i = 1; i < stockRoll.length; i++) {
      expect(seen(i), lessThanOrEqualTo(seen(i - 1) + .001), reason: '$i');
    }
    expect(seen(stockRoll.length - 1), lessThan(.2));
  });
}
