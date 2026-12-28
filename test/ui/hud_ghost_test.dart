import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/ghost_thumb.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The engraved hand that shows what a mark is for.
void main() {
  testWidgets('the wrist goes under the plate with the name, all through a round and with either hand', (tester) async {
    await prepare(tester, physical: const Size(500, 555), dpr: .5);
    const reach = 335.0;
    for (final lefty in const [false, true]) {
      final clock = ValueNotifier(-1.0);
      await show(
        tester,
        ColoredBox(
          color: const Color(0xFF000000),
          child: CoreSpace(
            pixelRatio: .5,
            child: Stack(
              clipBehavior: Clip.none,
              children: [Positioned(left: 370, top: 270, child: GhostThumb(key: ValueKey(lefty), clock: clock, leftHanded: lefty, reach: reach))],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect((await pixels(tester)).brightest(const Rect.fromLTWH(0, 0, 1000, 1110)), 0, reason: 'nobody asked for it yet');
      var over = 0;
      for (var t = 0.0; t < GhostThumb.round; t += .2) {
        clock.value = t;
        await tester.pump();
        final shot = await pixels(tester);
        if (shot.brightest(const Rect.fromLTWH(0, 0, 1000, 400 + reach)) > 60) over++;
        expect(shot.brightest(const Rect.fromLTRB(0, 400 + reach + 2, 1000, 1110)), 0, reason: 'over the plate at $t, ${lefty ? 'left' : 'right'} hand');
      }
      // Hovering, pressing or letting go: for most of the round there is a hand.
      expect(over, greaterThan(11));
    }
  });
}
