import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The first time anything comes to a table, two people have to find out what it is,
/// and tell each other. The table waits for that, and takes nothing for it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Person 0 has the turn, and [it] on the tray.
  Future<Sim> holding(Item it) async {
    final s = Sim(GameMode.classic, 4)..hands = false;
    s.m.receive(Gift.watch);
    s.d.play(first: 0);
    await s.until(() => s.d.phase == Phase.turn && s.d.open);
    for (final p in [0, 1]) {
      for (var i = 0; i < Match.slots; i++) {
        s.m.items[p][i] = s.stage.items[s.d.sideOf(p)][i] = null;
      }
    }
    s
      ..load(const [Shell.live, Shell.blank, Shell.live, Shell.blank])
      ..deal(0, 0, it)
      ..deal(1, 0, Item.coin);
    return s;
  }

  for (final it in const [Item.sticks, Item.rope, Item.watch]) {
    test('${it.name}: nobody comes the first time, and it is back on the tray', () async {
      final s = await holding(it), d = s.d, m = s.m, side = d.sideOf(0);
      Future<double> leftAlone() async {
        d.tapItem(side, 0);
        await s.run(.4);
        d.useCard();
        await s.until(() => d.contest, within: 4);
        final from = s.t;
        await s.until(() => !d.contest, within: 40);
        final waited = s.t - from;
        await s.until(() => d.phase == Phase.turn && d.open, within: 14);
        await s.run(1);
        return waited;
      }

      // How long somebody thought stays true.
      int written() => m.log.where((e) => e.deed != Deed.thought).length;
      final used = m.itemsUsed[0], before = written();
      expect(await leftAlone(), greaterThan(19), reason: 'time to read, and to explain');
      s.check('it came back');
      expect((m.items[0][0], m.itemsUsed[0], written(), d.asked), (it, used, before, 0));
      expect(d.caption?.text, Dica.ninguemVeio.texto);
      await s.run(2);
      expect(d.hints, contains(Dica.ninguemVeio.name));

      // Once they know what it is, a table that is left alone goes on.
      expect(await leftAlone(), lessThan(11));
      s.check('it is gone');
      expect((m.items[0][0], m.itemsUsed[0], d.asked), (null, used + 1, 0));
      expect(written(), before + 2);
    });
  }

  test('in the first round of a duel, who waits for the second load learns the first secret', () async {
    final s = Sim(GameMode.classic, 6)..hands = false, d = s.d, m = s.m;
    d.play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    expect(m.items.expand((i) => i).nonNulls, isEmpty);
    s.load(const [Shell.blank]);
    final read = <(String, int?)>[];
    d.padDown(0, 0);
    await s.until(() {
      if (d.caption case final c? when read.isEmpty || read.last.$1 != c.text) read.add((c.text, c.to));
      return m.loads == 2 && d.phase == Phase.turn && d.open;
    });
    d.padUp(0);
    for (var i = 0; i < 12 * 30; i++) {
      await s.step();
      if (d.caption case final c? when read.last.$1 != c.text) read.add((c.text, c.to));
    }
    // The turn went on to person 1: it is 0 who waits.
    expect(m.turn, 1);
    expect(m.items[0].nonNulls, [Item.magnifier]);
    expect(m.items[1].nonNulls, isEmpty);
    s.check('after the second load');
    // It breathes on the tray for as long as nobody has touched it.
    final lens = s.stage.items[d.sideOf(0)].nonNulls.single;
    expect(s.stage.fresh, lens);
    expect(read, containsAllInOrder([(Dica.provinha.texto, null), (Dica.tocarItem.texto, 0)]));
    d.tapItem(d.sideOf(0), s.stage.items[d.sideOf(0)].indexOf(lens));
    expect((s.stage.fresh, d.seats[0].card != null), (null, true));
  });
}
