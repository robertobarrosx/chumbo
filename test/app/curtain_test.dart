import 'package:chumbo/app/curtain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final key = GlobalKey<CurtainState>();
  Future<void> show(WidgetTester tester, double? progress) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Curtain(key: key, progress: progress, child: const SizedBox.expand()),
    ),
  );
  final fuse = find.descendant(of: find.byType(Curtain), matching: find.byType(CustomPaint));

  /// Frames, as the phone would show them.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  testWidgets('a fuse burns while a table is laid, but not if it is ready at once', (tester) async {
    await show(tester, 1);
    await show(tester, null);
    key.currentState!.open();
    await run(tester, 900);
    expect(fuse, findsNothing, reason: 'the lights are up');

    // Ready in no time: nothing but the dark.
    key.currentState!.close(slow: true);
    await run(tester, 460);
    await show(tester, 0);
    await run(tester, 200);
    expect(fuse, paintsNothing);
    await show(tester, null);
    key.currentState!.open(slow: true);
    await run(tester, 760);
    expect(fuse, findsNothing, reason: 'nobody waits for a fuse that was never seen');

    // One that takes longer.
    key.currentState!.close(slow: true);
    await run(tester, 460);
    await show(tester, 0);
    await run(tester, 700);
    expect(fuse, paints..circle());
    await show(tester, .6);
    await run(tester, 300);
    expect(fuse, paints..circle());
    await show(tester, null);
    key.currentState!.open(slow: true);
    await run(tester, 200);
    expect(fuse, findsOneWidget, reason: 'it burns to the end first');
    await run(tester, 900);
    expect(fuse, findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'something still burns in the light');
  });

  testWidgets('fingers go through it as soon as it begins to rise over a table, and never while it falls', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Curtain(
          key: key,
          progress: null,
          child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: (_) => taps++, child: const SizedBox.expand()),
        ),
      ),
    );
    Future<bool> through() async {
      final was = taps;
      await tester.tapAt(const Offset(100, 100));
      return taps > was;
    }

    expect(await through(), isFalse, reason: 'nobody sees anything yet');
    key.currentState!.open(slow: true, touch: true);
    for (final ms in const [20, 200, 300, 900]) {
      await run(tester, ms);
      expect(await through(), isTrue);
    }
    key.currentState!.close(slow: true);
    await run(tester, 40);
    expect(await through(), isFalse);
    await run(tester, 460);
    key.currentState!.open();
    await run(tester, 100);
    expect(await through(), isFalse, reason: 'the second of two quick taps would press what comes next');
    await run(tester, 400);
    expect(await through(), isTrue);
  });
}
