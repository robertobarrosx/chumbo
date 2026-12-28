import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/screens/lamp_wick.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// "Luz da mesa": a lamp on a board of the options, for who plays where there is more
/// light than in a bar at night.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  /// The options, that keep what they are told.
  Widget options({OptionsData start = const OptionsData(), List<int>? heard, Widget Function(int light)? proof}) {
    var v = start;
    return StatefulBuilder(
      builder: (context, set) => OptionsScreen(
        value: v,
        onBack: nop,
        onResetHints: nop,
        proof: proof?.call(v.light),
        onChanged: (o) {
          heard?.add(o.light);
          set(() => v = o);
        },
      ),
    );
  }

  /// The middle of a notch, on the screen.
  Offset notch(WidgetTester tester, int i) {
    final r = tester.getRect(find.byType(LampWick));
    return r.topLeft + Offset(r.width * (118 + i * 198.67) / 832, r.height * .6);
  }

  testWidgets('the lamp: how it looks, from the night to the day', (tester) async {
    for (final (name, size, light) in const [('v8_light_0', phone, 0), ('v8_light_3', phone, 3), ('v8_light_short', short, 2)]) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      await loadTable(tester);
      await show(tester, Hero3(reading: true, child: options(start: OptionsData(light: light), proof: (n) => const RotatedBox(quarterTurns: 1, child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: 1000, height: 2222, child: TableScene(candles: 5)))))));
      await settle(tester, 2600);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the lamp: a tap on a notch, and a finger that drags the wheel', (tester) async {
    final heard = <int>[], ticks = <UiCue>[];
    UiSounds.onCue = (c, _) => ticks.add(c);
    addTearDown(() => UiSounds.onCue = null);
    await prepare(tester, sharp: false);
    await show(tester, options(heard: heard));
    await settle(tester, 1500);
    await tester.tapAt(notch(tester, 2));
    await settle(tester, 300);
    expect(heard, [2]);
    expect(find.bySemanticsLabel(Rotulo.luzDaMesaDetalhe(2)), findsOneWidget, reason: 'the board says what it is for');
    // Where it already is there is nothing to say.
    ticks.clear();
    await tester.tapAt(notch(tester, 2));
    await settle(tester, 300);
    expect(heard, [2]);
    expect(ticks, isNot(contains(UiCue.tick)));

    heard.clear();
    final finger = await tester.startGesture(notch(tester, 2)), way = (notch(tester, 0) - notch(tester, 2)) / 28;
    for (var i = 0; i < 30; i++) {
      await finger.moveBy(way);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await settle(tester, 400);
    expect(heard, [1, 0], reason: 'each notch once, on the way down');
  });

  testWidgets('the lamp: by ear', (tester) async {
    final hearing = tester.ensureSemantics(), heard = <int>[];
    await prepare(tester, sharp: false);
    await show(tester, options(heard: heard), textScale: 1.5);
    await settle(tester, 1500);
    SemanticsNode lamp() => tester.getSemantics(find.byType(LampWick));
    expect(lamp().label, Rotulo.luzDaMesa);
    expect(lamp().value, Rotulo.luzDaMesaDetalhe(0));
    expect(lamp().getSemanticsData().hasAction(SemanticsAction.decrease), isFalse, reason: 'no darker than the night');
    for (var i = 1; i < LampWick.notches; i++) {
      tester.binding.performSemanticsAction(SemanticsActionEvent(type: SemanticsAction.increase, viewId: tester.view.viewId, nodeId: lamp().id));
      await settle(tester, 300);
      expect(lamp().value, Rotulo.luzDaMesaDetalhe(i));
    }
    expect(heard, [1, 2, 3]);
    expect(lamp().getSemanticsData().hasAction(SemanticsAction.increase), isFalse);
    expect(tester.takeException(), isNull);
    hearing.dispose();
  });
}
