import 'package:chumbo/ui/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// One at a time, whatever the order things come in: every piece of the HUD
/// and every phrase on the plates changes hands through a [Relay].
void main() {
  const enter = Duration(milliseconds: 120), exit = Duration(milliseconds: 90);

  Future<void> put(WidgetTester tester, String? key, {bool first = true}) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Relay(
        enter: enter,
        exit: exit,
        first: first,
        builder: (context, shown, leaving, t) => FadeTransition(opacity: t, child: shown),
        child: key == null ? null : Text(key, key: ValueKey(key)),
      ),
    ),
  );
  List<String> seen() => [for (final e in find.byType(Text).evaluate()) (e.widget as Text).data!];
  double solid(WidgetTester tester) => tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value;
  Future<void> ms(WidgetTester tester, int n) async {
    for (var t = 0; t < n; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(seen().length, lessThanOrEqualTo(1));
    }
  }

  testWidgets('replaced before its first frame, it never shows', (tester) async {
    await put(tester, 'a');
    await put(tester, 'b');
    await tester.pump();
    expect(seen(), ['b']);
    await ms(tester, 200);
    expect(seen(), ['b']);
    expect(solid(tester), 1);
  });

  testWidgets('emptied and filled again at every moment, the last one stands', (tester) async {
    for (var gap = 0; gap <= 260; gap += 20) {
      await put(tester, 'a');
      await ms(tester, 300);
      await put(tester, null);
      await ms(tester, gap);
      await put(tester, 'b');
      await ms(tester, 300);
      expect(seen(), ['b'], reason: 'gap of $gap ms');
      expect(solid(tester), 1);
      await put(tester, null);
      await ms(tester, 200);
      expect(seen(), isEmpty);
    }
  });

  testWidgets('a flurry ends on the last one, fully there', (tester) async {
    await put(tester, 'a', first: false);
    expect(solid(tester), 1);
    for (final (key, wait) in [('b', 10), ('c', 30), (null, 10), ('d', 60), ('a', 20), ('e', 90), ('f', 0), ('g', 100)]) {
      await put(tester, key, first: false);
      await ms(tester, wait);
    }
    await ms(tester, 400);
    expect(seen(), ['g']);
    expect(solid(tester), 1);
  });

  testWidgets('gone with its screen in the middle of a change, it leaves nothing behind', (tester) async {
    await put(tester, 'a');
    await ms(tester, 300);
    await put(tester, 'b');
    await ms(tester, 40);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
