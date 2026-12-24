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

  test('pauses are not slowness', () {
    final k = FrameKeeper();
    for (var w = 0; w < 6; w++) {
      final stamps = [for (var i = 0; i < FrameKeeper.window; i++) (i * 1e6 / 120).round() + i ~/ 30 * 900000];
      k.judge(stamps, 120);
    }
    expect(k.power.value, Power.full);
  });
}
