import 'package:chumbo/stage/step_in.dart';
import 'package:flutter_test/flutter_test.dart';

class Ask {
  final StepIn q;
  final int hz;
  Duration now = const Duration(seconds: 100);

  /// When the windows opened, and what was heard since, in seconds after it.
  late Duration start;
  final heard = <(String, double)>[];
  Ask({this.hz = 120, bool taps = false, int bars = 1, bool blink = false, bool hurry = false, double lead = 0}) : q = StepIn(tapHolds: taps, bars: bars, blink: blink, hurry: hurry) {
    q
      ..onState = (s) {
        if (s == StepState.asking) start = now;
        if (s == StepState.shut) heard.add((s.name, since));
      }
      ..onBreath = (() => heard.add(('breath', since)))
      ..onBeat = ((n) => heard.add(('$n', since)))
      ..lead = () => lead;
  }

  double get since => (now - start).inMicroseconds / 1e6;

  void frame() {
    now += Duration(microseconds: (1e6 / hz).round());
    q.tick(1 / hz, now);
  }

  void run(double seconds) {
    for (var i = 0; i < (seconds * hz).round(); i++) {
      frame();
    }
  }

  void until(StepState s) {
    for (var i = 0; i < 30 * hz && q.state != s; i++) {
      frame();
    }
    expect(q.state, s);
  }

  /// Both hold, and the windows open.
  void go() {
    q
      ..down(0, now)
      ..down(1, now);
    until(StepState.asking);
  }

  /// Plays on to [at] seconds after the windows opened.
  void to(double at) {
    while (since < at) {
      frame();
    }
  }

  void lift(int p, double at) => q.up(p, start + Duration(microseconds: (at * 1e6).round()));
}

void main() {
  test('nada acontece antes de os dois segurarem', () {
    final a = Ask();
    a.run(20);
    a.q.down(1, a.now);
    a.run(20);
    expect((a.q.state, a.q.showing), (StepState.invite, false));
    a.q.down(0, a.now);
    a.run(.25);
    expect(a.q.state, StepState.invite);
    a.until(StepState.asking);
    expect(a.q.showing, true);
  });

  test('respiração e três batidas nos tempos da música', () {
    for (final (bars, hurry, times) in const [
      (1, false, [0.0, 3.0, 4.0, 5.0, 5.39]),
      (3, false, [6.0, 9.0, 10.0, 11.0, 11.39]),
      // Nobody is hurried while there is something to read.
      (2, true, [3.0, 6.0, 7.0, 8.0, 8.39]),
    ]) {
      for (final hz in const [60, 120]) {
        final a = Ask(bars: bars, hurry: hurry, hz: hz, lead: .7)
          ..go()
          ..until(StepState.shut);
        expect([for (final (n, _) in a.heard) n], ['breath', '1', '2', '3', 'shut']);
        for (final (i, (n, t)) in a.heard.indexed) {
          expect(t, closeTo(times[i], 1.5 / hz), reason: '$n a $hz Hz');
        }
        expect(a.q.elapsed, closeTo(times.last, 1.5 / hz));
      }
    }
  });

  test('na pressa há uma batida para pensar, e nenhuma respiração', () {
    final a = Ask(hurry: true)
      ..go()
      ..until(StepState.shut);
    expect([for (final (n, _) in a.heard) n], ['1', '2', '3', 'shut']);
    for (final (i, (_, t)) in a.heard.indexed) {
      expect(t, closeTo(const [1.0, 2.0, 3.0, 3.39][i], .013));
    }
    // The choice is made as at any other step.
    final b = Ask(hurry: true)..go();
    b
      ..to(3.1)
      ..lift(0, 3.05)
      ..until(StepState.shut);
    expect([b.q.steps, b.q.valid], [
      [false, true],
      true,
    ]);
  });

  test('na piscada, a janela fecha na primeira batida, e a escolha continua na terceira', () {
    final a = Ask(blink: true)..go();
    a.to(2.95);
    expect(a.q.showing, true);
    a.to(3.01);
    expect((a.q.state, a.q.showing), (StepState.asking, false));
    // Whoever strays may still come back, though there is nothing left to see.
    a.lift(1, 3.0);
    expect(a.q.strayed(1), true);
    a.to(3.5);
    a.q.down(1, a.now);
    expect((a.q.strayed(1), a.q.showing), (false, false));
    a.until(StepState.shut);
    expect([a.q.steps, a.q.valid], [
      [true, true],
      true,
    ]);
  });

  test('começa no próximo tempo da música, se ninguém soltar até lá', () {
    final a = Ask(lead: .8);
    a.q
      ..down(0, a.now)
      ..down(1, a.now);
    a.until(StepState.ready);
    final from = a.now;
    a.run(.4);
    a.q.up(1, a.now);
    a.frame();
    expect(a.q.state, StepState.invite);
    a.q.down(1, a.now);
    a.until(StepState.ready);
    final again = a.now;
    a.until(StepState.asking);
    expect((a.now - again).inMilliseconds, closeTo(800, 17));
    expect(again, greaterThan(from));
  });

  test('na terceira batida, quem segura entra e quem solta fica', () {
    for (final off in const [-.29, -.1, 0.0, .2, .34]) {
      for (final p in const [0, 1]) {
        final a = Ask()..go();
        a.to(5 + off + .01);
        a.lift(p, 5 + off);
        a.until(StepState.shut);
        expect([a.q.steps[p], a.q.steps[1 - p], a.q.valid], [false, true, true], reason: '$off s');
      }
    }
    final both = Ask()..go();
    both.until(StepState.shut);
    expect([both.q.steps, both.q.valid], [
      [true, true],
      true,
    ]);
    final none = Ask()..go();
    none
      ..to(5.1)
      ..lift(0, 4.9)
      ..lift(1, 5.05)
      ..until(StepState.shut);
    expect([none.q.steps, none.q.valid], [
      [false, false],
      true,
    ]);
  });

  test('quem solta tarde demais já tinha entrado', () {
    final a = Ask()..go();
    a.to(5.41);
    a.lift(0, 5.4);
    a.frame();
    expect([a.q.state, a.q.steps], [
      StepState.shut,
      [true, true],
    ]);
  });

  test('soltar antes não escolhe nada, e dá para voltar', () {
    final a = Ask()..go();
    a.to(2);
    a.lift(0, 1.99);
    a.run(.5);
    expect((a.q.strayed(0), a.q.strayed(1), a.q.showing), (true, false, true));
    a.q.down(0, a.now);
    expect(a.q.strayed(0), false);
    a.until(StepState.shut);
    expect([a.q.steps, a.q.valid], [
      [true, true],
      true,
    ]);

    // Gone for good is no way to tell the other one something.
    final b = Ask()..go();
    b.to(4.65);
    b.lift(1, 4.64);
    b.until(StepState.shut);
    expect([b.q.steps, b.q.missing, b.q.valid], [
      [true, false],
      [false, true],
      false,
    ]);
  });

  test('as janelas fecham na terceira batida', () {
    final a = Ask()..go();
    a.to(4.9);
    expect(a.q.showing, true);
    a.to(5.01);
    expect((a.q.showing, a.q.strayed(0)), (false, false));
  });

  test('com toque no lugar de segurar, o segundo toque solta', () {
    final a = Ask(taps: true);
    for (final p in const [0, 1]) {
      a.q
        ..down(p, a.now)
        ..up(p, a.now);
    }
    a.until(StepState.asking);
    a.to(5.02);
    a.q
      ..down(1, a.now)
      ..up(1, a.now);
    a.until(StepState.shut);
    expect([a.q.steps, a.q.valid], [
      [true, false],
      true,
    ]);
  });

  test('sair do jogo volta ao convite, com a escolha por fazer', () {
    final a = Ask()..go();
    a.to(4);
    a.q.interrupted();
    expect((a.q.state, a.q.held(0), a.q.held(1)), (StepState.invite, false, false));
    a.heard.clear();
    a.go();
    a.until(StepState.shut);
    expect([for (final (n, _) in a.heard) n], ['breath', '1', '2', '3', 'shut']);
  });
}
