import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// What a match is worth (`docs/CARTAS.md`, section 3), agreed face to face.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const coffee = 'passar o café', bread = 'buscar o pão';
  StakeView view({bool again = false}) => StakeView([coffee, bread, Rotulo.fiadoNada], again: again);

  Future<Sim> sit({bool again = false}) async {
    final s = Sim(GameMode.quick, 3, gifts: {Gift.saint, Gift.tab})..hands = false;
    s.d.play(stakes: view(again: again));
    await s.until(() => s.d.staking != null, within: 5);
    return s;
  }

  test('nothing is agreed until both want the same line, and for a while', () async {
    final s = await sit(), d = s.d;
    await s.run(4);
    d.pickStake(0, 0);
    await s.run(4);
    d.pickStake(1, 1);
    await s.run(4);
    expect(d.staking!.common, isNull);
    expect(d.worth, isNull);
    expect(d.draw, isNull, reason: 'nobody draws before that');

    d.pickStake(1, 0);
    await s.run(.6);
    expect(d.staking!.agreed, inExclusiveRange(.4, .8));
    d.pickStake(0, 1);
    expect(d.staking!.agreed, 0, reason: 'somebody had second thoughts');
    await s.run(2);
    expect(d.worth, isNull);

    d.pickStake(1, 1);
    await s.until(() => d.staking == null, within: 4);
    expect(d.worth, bread);
    await s.until(() => d.marks != null, within: 8);
  });

  test('the same line twice in a row does not start it over', () async {
    final s = await sit(), d = s.d;
    d
      ..pickStake(0, 0)
      ..pickStake(1, 0);
    await s.run(.6);
    d.pickStake(1, 0);
    expect(d.staking!.agreed, greaterThan(.4));
    await s.until(() => d.worth == coffee, within: 1);
    // Too late to change it.
    d.pickStake(1, 1);
    expect(d.staking!.picks, [0, 0]);
  });

  test('"nothing this time" is an answer too', () async {
    final s = await sit(), d = s.d;
    d
      ..pickStake(0, 2)
      ..pickStake(1, 2);
    await s.until(() => d.staking == null, within: 4);
    expect(d.worth, isNull);
  });

  test('the cloth of the pause stops it', () async {
    final s = await sit(), d = s.d;
    d
      ..pickStake(0, 0)
      ..pickStake(1, 0)
      ..askPause();
    await s.run(3);
    expect(d.staking!.agreed, lessThan(.2));
    d.pickStake(0, 1);
    expect(d.staking!.picks, [0, 0]);
  });

  test('the bots agree on something, right after the letter that brings it', () async {
    for (var seed = 0; seed < 6; seed++) {
      final s = Sim(GameMode.quick, seed, gifts: {Gift.saint}), read = <Gift>[];
      s.d.onLetter = read.add;
      s.d.play(sealed: Gift.tab, guise: GameMode.quick, stakes: view());
      await s.until(() => s.d.staking != null, within: 60);
      expect(read, [Gift.tab]);
      await s.until(() => s.d.staking == null, within: 30);
      expect(s.d.worth, isIn([coffee, bread, null]));
      await s.until(() => s.m.loads == 1 && s.d.phase == Phase.turn, within: 60);
    }
  });

  test('a rematch is double or nothing, for guests too', () {
    for (final names in const [
      ['Ana', 'Bia'],
      ['', ''],
    ]) {
      final ledger = Ledger();
      void lost(int by) {
        final m = Match(GameMode.quick);
        while (!m.matchOver) {
          m
            ..startRound(first: 0)
            ..lives[by] = 0
            ..finishRound();
        }
        ledger.record(m, names, stake: coffee);
      }

      lost(1);
      expect(ledger.owed, (who: 1, what: coffee, times: 1));
      lost(1);
      expect(ledger.owed, (who: 1, what: coffee, times: 2));
      lost(0);
      expect(ledger.owed, (who: 0, what: coffee, times: 0), reason: 'whoever owed won it all away');
      lost(0);
      expect(ledger.owed, (who: 0, what: coffee, times: 1));
    }
  });
}
