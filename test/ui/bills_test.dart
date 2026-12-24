import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:chumbo/ui/law_emblems.dart';
import 'package:chumbo/ui/mode_emblems.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  // Release builds swallow the asserts of dart:ui, so a crooked path would only
  // ever show up on somebody's debug run.
  test('every emblem and icon can be drawn and stays in its frame', () {
    for (final m in GameMode.values) {
      final b = modeArt(m).whole.getBounds();
      expect(b.isEmpty, isFalse, reason: m.name);
      expect(b.longestSide, lessThan(260), reason: m.name);
    }
    for (final l in Law.values) {
      expect(lawArt(l.index).whole.getBounds().isEmpty, isFalse, reason: l.name);
    }
    for (final g in Glyph.values) {
      final b = glyphPath(g).getBounds();
      expect(b.isEmpty, isFalse, reason: g.name);
      expect(const Rect.fromLTRB(-12, -12, 112, 112).expandToInclude(b), const Rect.fromLTRB(-12, -12, 112, 112), reason: g.name);
    }
  });

  // 1330 on a 20:9 phone, 1148 on 16:9, 940 on 16:9 with a notch and a bar.
  for (final h in [940.0, 1000.0, 1070.0, 1148.0, 1240.0, 1330.0]) {
    testWidgets('no bill $h tall hides its words under the wax', (tester) async {
      await prepare(tester);
      final plan = BillPlan(Size(760, h));
      for (final m in GameMode.values) {
        final (say, at) = plan.say(m);
        final box = at & say.size;
        expect(box.bottom, lessThanOrEqualTo(plan.seal.dy - BillPlan.wax * 1.1), reason: '${m.name}: wax');
        expect(box.top, greaterThan(plan.rule + 12), reason: '${m.name}: rule');
        expect(box.left, greaterThanOrEqualTo(60), reason: '${m.name}: frame');
        expect(say.cap, greaterThanOrEqualTo(34), reason: '${m.name}: small print');
      }
      expect(plan.art.height, greaterThanOrEqualTo(200));
    });
  }
}
