import 'package:chumbo/app/frame_keeper.dart';
import 'package:flutter_test/flutter_test.dart';

/// A window of frames [fps] apart, starting at [from].
List<int> frames(double fps, {int from = 0, int n = FrameKeeper.window}) => [for (var i = 0; i < n; i++) from + (i * 1e6 / fps).round()];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a phone that keeps the pace is left alone', () {
    final k = FrameKeeper();
    for (var i = 0; i < 20; i++) {
      k.judge(frames(118), 120);
    }
    expect(k.power.value, Power.full);
  });

  test('one bad moment costs nothing, two in a row cost a step', () {
    final k = FrameKeeper()
      ..judge(frames(80), 120)
      ..judge(frames(119), 120)
      ..judge(frames(80), 120);
    expect(k.power.value, Power.full);
    k.judge(frames(80), 120);
    expect(k.power.value, Power.steady);
  });

  test('at 60 Hz the goal is 60, whatever the screen says', () {
    final k = FrameKeeper()
      ..judge(frames(90), 120)
      ..judge(frames(90), 120);
    expect(k.power.value, Power.steady);
    for (var i = 0; i < 10; i++) {
      k.judge(frames(59), 120);
    }
    expect(k.power.value, Power.steady);
    k
      ..judge(frames(40), 60)
      ..judge(frames(40), 60);
    expect(k.power.value, Power.light);
    k
      ..judge(frames(20), 60)
      ..judge(frames(20), 60);
    expect(k.power.value, Power.light, reason: 'there is nothing below');
  });

  group('a bad night is not a slow phone', () {
    test('it starts where it was left for a day, and then gets another chance, each one twice as far away', () {
      for (final (nights, days) in const [(1, 1), (2, 2), (3, 4), (4, 8), (7, 64), (20, 64)]) {
        for (final (later, power) in [(0, Power.light), (days - 1, Power.light), (days, Power.full), (days + 30, Power.full)]) {
          final k = FrameKeeper()..recall(Power.light.index, nights, 100, 100 + later);
          expect(k.power.value, power, reason: '$nights nights, $later days later');
        }
      }
    });

    test('what an older version left says nothing about when, and counts for nothing', () {
      final k = FrameKeeper()..recall(Power.light.index, 0, null, 100);
      expect((k.power.value, k.bad), (Power.full, 0));
      expect((FrameKeeper()..recall(null, 0, null, 100)).power.value, Power.full);
      expect((FrameKeeper()..recall(9, 1, 100, 100)).power.value, Power.light, reason: 'whatever is written there');
    });

    test('a night counts once however far down it goes, and a good one clears them all', () {
      final k = FrameKeeper()..recall(Power.steady.index, 2, 100, 100 + 2);
      expect(k.power.value, Power.full);
      for (var i = 0; i < 4; i++) {
        k.judge(frames(30), 60);
      }
      expect((k.power.value, k.bad), (Power.light, 3));

      final good = FrameKeeper()..recall(Power.steady.index, 2, 100, 100 + 2);
      for (var i = 0; i < FrameKeeper.sure - 1; i++) {
        good.judge(frames(119), 120);
      }
      expect(good.bad, 2);
      good.judge(frames(119), 120);
      expect((good.power.value, good.bad), (Power.full, 0));
    });

    test('running well at 60 Hz is no proof that it can do more', () {
      final k = FrameKeeper()..recall(Power.steady.index, 2, 100, 101);
      for (var i = 0; i < FrameKeeper.sure * 2; i++) {
        k.judge(frames(60), 120);
      }
      expect((k.power.value, k.bad), (Power.steady, 2));
    });
  });

  test('pauses are not slowness', () {
    final k = FrameKeeper();
    for (var w = 0; w < 6; w++) {
      final stamps = [for (var i = 0; i < FrameKeeper.window; i++) (i * 1e6 / 120).round() + i ~/ 30 * 900000];
      k.judge(stamps, 120);
    }
    expect(k.power.value, Power.full);
  });
}
