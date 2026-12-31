import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// How many short matches to play in a row: `--dart-define=CELLAR=1000` for a long
/// night.
const _nights = int.fromEnvironment('CELLAR', defaultValue: 40);

/// Down the stairs of the house (`docs/CARTAS.md`, section 5), through the real
/// director: the way there, what each step changes at the table, and the way out.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Two people who know everything, at the first turn on the step [depth], with
  /// their hands off the table.
  Future<Sim> seated(Cellar depth) async {
    final s = Sim(GameMode.house, 3, depth: depth);
    s.d.hints.addAll([for (final d in Dica.values) d.name]);
    s.d.play(first: 0);
    await s.until(() => s.d.open && s.d.phase == Phase.turn);
    return s..hands = false;
  }

  for (final depth in Cellar.values) {
    test('degrau ${depth.index + 1}, ${depth.name}: os robôs chegam ao fim', () async {
      final times = <double>[];
      var asked = 0, told = 0, wins = 0;
      for (var seed = 0; seed < 5; seed++) {
        final s = Sim(GameMode.house, seed, depth: depth, setup: TableSetup(alwaysCount: seed.isOdd)), d = s.d, m = s.m, said = <String>{};
        d.play(first: seed % 2, from: depth);
        while (d.ending == null) {
          await s.step();
          final where = 'degrau ${depth.name}, semente $seed, ${s.t.toStringAsFixed(1)} s';
          s.check(where);
          if (d.caption case final c?) said.add(c.text);
          if (d.front case final f? when f.state == StepState.asking) {
            // With nothing to be read, it goes as fast as the step says, and the
            // windows shut when the step says so.
            if (f.bars == 1) expect(f.first, depth.under(Cellar.hurry) ? StepIn.beat : StepIn.bar, reason: where);
            final shut = f.first + (depth.under(Cellar.blink) ? 0 : 2 * StepIn.beat);
            if (f.elapsed > shut + .05) expect([d.seats[0].eyeOpen, d.seats[1].eyeOpen], [false, false], reason: where);
          }
          if (depth.under(Cellar.mute)) expect([d.count?.live, d.counted?.live], [null, null], reason: 'ninguém disse quantos são cheios, $where');
          if (s.t > 3600) fail('parado em ${d.phase}, ${d.front?.state}, $where');
        }
        s.quiet();
        if (depth.under(Cellar.mute)) expect(said.where((t) => says(Fala.ultimoCartucho, t)), isEmpty, reason: 'seria dizer a conta');
        expect((d.ending!.winner, d.ending!.house!.depth), (m.matchWinner, depth));
        times.add(s.t);
        asked += m.asked;
        told += m.talked;
        if (m.matchWinner == 0) wins++;
      }
      times.sort();
      // ignore: avoid_print
      print('${depth.name}: median ${(times[2] / 60).toStringAsFixed(1)} min, longest ${(times.last / 60).toStringAsFixed(1)}, $asked questions, $told owned up to, $wins wins of 5');
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('antes de sentar em um degrau o couro abre, e a folha fica sozinha na mesa', () async {
    for (final (from, to) in const [(Cellar.mirror, Cellar.mirror), (Cellar.mirror, Cellar.mute), (Cellar.door, Cellar.bottom)]) {
      final s = Sim(GameMode.house, 3, depth: to)..hands = false, d = s.d, again = from != to;
      d.play(from: from, rematch: again, before: again ? 0 : null);
      double? opens, shuts, on, off;
      final said = <String>[];
      while (d.marks == null || s.t - (shuts ?? s.t) < 3) {
        await s.step();
        if (d.caption?.text case final t? when !said.contains(t)) said.add(t);
        if (s.stage.well > 0) {
          opens ??= s.t;
          shuts = null;
          expect(d.caption, null, reason: 'ninguém lê por cima do poço');
        } else if (opens != null) {
          shuts ??= s.t;
        }
        if (d.stepCard case final c?) {
          on ??= s.t;
          expect(c, to);
          expect([d.marks, d.letter, d.caption], [null, null, null], reason: 'uma coisa de cada vez');
          expect(s.stage.items.expand((side) => side).nonNulls, isEmpty);
        } else if (on != null) {
          off ??= s.t;
        }
        if (s.t > 30) fail('parado em ${d.phase}');
      }
      expect(shuts! - opens!, inInclusiveRange(4, 5));
      expect(off! - on!, inInclusiveRange(2.8, 3.8), reason: 'dá para ler o nome e a regra');
      expect(said.map((t) => says(Fala.degrau, t)), [true], reason: '$said');
      // ignore: avoid_print
      print('${from.name} to ${to.name}: open for ${(shuts - opens).toStringAsFixed(2)} s, the card for ${(off - on).toStringAsFixed(2)}');
    }

    // On the step they already sat at tonight, or at the door, there is nothing to see.
    for (final (from, depth) in const [(null, Cellar.mirror), (Cellar.door, Cellar.door)]) {
      final s = Sim(GameMode.house, 3, depth: depth)..hands = false, d = s.d..play(from: from, rematch: true, before: 0);
      while (d.marks == null) {
        await s.step();
        expect((s.stage.well, d.stepCard), (0, null));
      }
      expect(s.t, lessThan(1.5));
    }
  });

  test('o que se lê antes da descida sai da mesa antes de o couro abrir', () async {
    for (final sealed in const [null, Gift.vest]) {
      final l = Ledger()..nail('Na Mosca', ''), s = Sim(GameMode.house, 3, depth: Cellar.blink), d = s.d..ledger = l;
      d.play(sealed: sealed, from: Cellar.door, rematch: true, before: 0);
      final read = <String, double>{};
      while (s.stage.well == 0) {
        await s.step();
        if (d.caption?.text case final t?) read[t] = (read[t] ?? 0) + dt;
        if (s.t > 40) fail('parado em ${d.phase}');
      }
      expect(d.caption, null);
      expect(read.keys.first, Dica.tacha.texto);
      expect(read.length, sealed == null ? 1 : 3, reason: '$read');
      // The one that comes with the envelope waits for nobody: these two break the seal at once.
      for (final MapEntry(key: t, value: v) in read.entries.where((e) => !says(Fala.cartaChega, e.key))) {
        expect(v, greaterThan(.5 + t.length / 18 - .1), reason: t);
      }
    }
  });

  test('sair do jogo com o poço aberto, e voltar ou levantar', () async {
    for (final back in const [true, false]) {
      final s = Sim(GameMode.house, 3, depth: Cellar.greed), d = s.d..play(from: Cellar.greed);
      await s.until(() => d.stepCard != null);
      await s.run(1);
      d.interrupted();
      final well = s.stage.well, fire = s.stage.wellAt;
      await s.run(10);
      expect((d.stepCard, s.stage.well, s.stage.wellAt), (Cellar.greed, well, fire));
      if (back) {
        d.resume();
        await s.until(() => d.marks != null, within: 8);
        expect((d.stepCard, s.stage.well, s.ears.stilled), (null, 0, false));
      } else {
        d.leaveDown(1);
        await s.run(1);
        expect((d.closed, d.ending), (true, null));
        d.dispose();
      }
    }
  });

  test('a nota do degrau abre com um toque, e fica o tempo de ler todas as regras', () async {
    for (final depth in const [Cellar.door, Cellar.blink, Cellar.bottom]) {
      final s = await seated(depth), d = s.d..readLaw(1);
      expect(d.seats[1].note, depth != Cellar.door);
      if (depth == Cellar.door) continue;
      final from = s.t;
      await s.until(() => !d.seats[1].note, within: 20);
      expect(s.t - from, closeTo(6 + 1.4 * depth.index, .1));
      expect(d.seats[0].note, false);
    }
    // The question folds it, and it does not lie over the turn that comes after.
    final s = await seated(Cellar.bottom), d = s.d..readLaw(1);
    s.hands = true;
    await s.until(() => d.phase == Phase.busy && d.match.houseTurn && !d.seats[1].note, within: 12);
  });

  test('na conta calada ninguém ouve quantos são cheios, nem que só sobrou um', () async {
    final s = await seated(Cellar.mute), d = s.d;
    s
      ..row(6)
      ..load([Shell.blank, Shell.live]);
    final said = <String>{};
    d.addListener(() {
      if (d.caption?.text case final t?) said.add(t);
    });
    d.padDown(d.asked, 0);
    await s.until(() => s.m.houseTurn && d.front != null, within: 20);
    expect(said.where((t) => says(Fala.ultimoCartucho, t)), isEmpty, reason: '$said');
  });

  test('na pressa a casa não faz a pergunta de novo', () async {
    for (final depth in const [Cellar.mute, Cellar.hurry]) {
      final s = await seated(depth), d = s.d;
      d.padDown(d.asked, 0);
      await s.until(() => d.front?.state == StepState.invite, within: 20);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
      await s.run(.5);
      d.eyeUp(0);
      await s.until(() => d.slip != null, within: 8);
      expect(d.slip, depth == Cellar.hurry ? Slip.counts : Slip.again);
    }
  });

  test('o fim conta o degrau que abriu, e o fundo tem a sua fala', () async {
    for (final (depth, opens, f) in const [(Cellar.lean, Cellar.mirror, Fala.degrauAbriu), (Cellar.bottom, null, Fala.amanhece), (Cellar.lean, null, Fala.casaPerdeu)]) {
      final s = await seated(depth), d = s.d..descent = (() => opens), said = <String>{};
      s.m.row = 1;
      s
        ..row(1)
        ..load([Shell.live, Shell.live]);
      d.padDown(d.asked, 0);
      await s.until(() => s.m.roundOver, within: 4);
      while (d.ending == null) {
        await s.step();
        if (d.caption?.text case final t?) said.add(t);
      }
      s.quiet();
      expect((s.m.matchWinner, d.opened), (0, opens));
      expect(said.where((t) => says(f, t)), hasLength(1), reason: '${depth.name}: $said');
    }
  });

  test('$_nights partidas curtas, do degrau 1 ao 8, com pausa e FALAMOS a qualquer hora', () async {
    final rng = Random(8), clock = Stopwatch()..start();
    var asked = 0, told = 0, owed = 0, paused = 0, wins = 0, checks = 0, longest = 0.0;
    for (var n = 0; n < _nights; n++) {
      final depth = Cellar.values[n % 8], s = Sim(GameMode.house, 1000 + n, depth: depth, folly: .15), d = s.d, m = s.m;
      // One pair in three has never been here.
      if (n % 3 > 0) d.hints.addAll([for (final h in Dica.values) h.name]);
      d.play(first: n ~/ 8 % 2, from: n.isEven ? depth : null);
      await s.until(() => d.open && d.phase == Phase.turn);
      // Not much is left of anything: of the last row, or of the first.
      m.row = n % 5 == 0 ? 0 : 1;
      s
        ..row(m.row == 0 ? 1 : 1 + rng.nextInt(4))
        ..left(1 + rng.nextInt(m.maxLives), 1 + rng.nextInt(m.maxLives));
      await s.run(.3);
      final from = s.t;
      var out = 0.0;
      while (d.ending == null) {
        if (!d.paused && rng.nextDouble() < .003) {
          paused++;
          rng.nextBool() ? d.askPause() : d.interrupted();
        }
        if (d.paused && (out += dt) > .4) {
          out = 0;
          d
            ..pauseThumb(0, true)
            ..pauseThumb(1, true);
        }
        await s.step();
        if (!d.paused) s.check('partida $n, degrau ${depth.name}, ${(s.t - from).toStringAsFixed(1)} s');
        owed = max(owed, m.owedFlames);
        if (s.t - from > 900) fail('parada: partida $n, ${d.phase}, ${d.front?.state}, marcas ${d.marks?.label}');
      }
      s.quiet();
      asked += m.asked;
      told += m.talked;
      checks += s.checks;
      if (m.matchWinner == 0) wins++;
      longest = max(longest, s.t - from);
      d.dispose();
    }
    // ignore: avoid_print
    print('$_nights short matches in ${clock.elapsed.inSeconds} s: $checks checks, $asked questions, $told owned up to, $owed owed at most, $paused pauses, $wins won, the longest ${(longest / 60).toStringAsFixed(1)} min');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
