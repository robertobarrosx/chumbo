import 'dart:math' as math;

import 'package:chumbo/content/modos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/screens/seats_screen.dart' show RulesMat;
import 'package:chumbo/ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The round mat with the rules of a mode: the words follow the circle.
void main() {
  const ratio = .5;
  final type = TypeAudit()..listen();

  Future<void> lay(WidgetTester tester, GameMode mode, List<String> rules, double radius) async {
    await show(
      tester,
      Center(
        child: SizedBox.square(
          dimension: radius * 2,
          child: CoreSpace(pixelRatio: ratio, child: RulesMat(key: ValueKey((mode, rules.length, radius)), mode: mode, rules: rules)),
        ),
      ),
    );
    await tester.pump();
  }

  Future<Shot> mat(WidgetTester tester, GameMode mode, List<String> rules, double radius) async {
    await lay(tester, mode, rules, radius);
    return pixels(tester);
  }

  /// How far from the middle the rules leave ink, in core units.
  double reach(Shot a, Shot b) {
    var far = 0.0;
    for (var y = 0; y < a.height; y++) {
      for (var x = 0; x < a.width; x++) {
        final o = (y * a.width + x) * 4;
        if ((a.rgba[o] - b.rgba[o]).abs() < 24) continue;
        far = math.max(far, Offset(x + .5 - a.width / 2, y + .5 - a.height / 2).distance / ratio);
      }
    }
    return far;
  }

  // Every size between the longest screen and the shortest.
  for (final radius in const [418.0, 400.0, 382.0, 363.0, 345.0]) {
    testWidgets('no rule comes near the ring, radius ${radius.round()}', (tester) async {
      await prepare(tester, physical: const Size(900, 900) * ratio, dpr: ratio);
      final ring = radius - 63.5 * radius / 418;
      for (final m in GameMode.values) {
        final blank = await mat(tester, m, const [], radius);
        type.under(0);
        final set = await mat(tester, m, m.texto.primeiraVez, radius);
        expect(type.under(onTable), isEmpty, reason: '$m');
        expect(reach(set, blank), inInclusiveRange(ring - 120, ring - 20), reason: '$m');
      }
    });
  }

  testWidgets('the rules stay large on every screen in between', (tester) async {
    await prepare(tester, physical: const Size(900, 900) * ratio, dpr: ratio);
    type.under(0);
    for (var radius = 345.0; radius <= 418; radius += 6) {
      for (final m in GameMode.values) {
        await lay(tester, m, m.texto.primeiraVez, radius);
        expect(type.under(onTable), isEmpty, reason: '$m, $radius');
      }
    }
  });

  testWidgets('every way to break a rule knows how wide its lines are', (tester) async {
    await prepare(tester);
    final style = Face.body(100, weight: 700);
    for (final m in GameMode.values) {
      for (final rule in m.texto.primeiraVez) {
        for (final (text, wide, _) in Label.ways(rule, style)) {
          for (final (i, line) in text.split('\n').indexed) {
            expect(wide[i], closeTo(Label(line, style).width, 1), reason: line);
          }
        }
      }
    }
  });

  testWidgets('a line does not stop one word into a sentence', (tester) async {
    await prepare(tester);
    final ways = Label.ways('Cumpriu? Quem duvidou paga a vela.', Face.body(100, weight: 700));
    double bad(String text) => ways.singleWhere((w) => w.$1.replaceAll('\u00A0', ' ') == text).$3;
    expect(bad('Cumpriu?\nQuem duvidou paga a vela.'), 0);
    expect(bad('Cumpriu? Quem\nduvidou paga a vela.'), greaterThan(bad('Cumpriu? Quem duvidou\npaga a vela.')));
  });

  testWidgets('rules nobody has written yet still go in', (tester) async {
    await prepare(tester, physical: const Size(900, 900) * ratio, dpr: ratio);
    const radius = 345.0, ring = radius - 63.5 * radius / 418;
    for (final rules in const [
      ['Uma só.'],
      ['Quem perder paga a próxima rodada inteira para a mesa, e ainda leva a caderneta.', 'Sem exceção, nem para quem trouxe a cachaça de casa.', 'Reclamações com a parede.'],
      ['Um.', 'Dois.', 'Três.', 'Quatro.'],
    ]) {
      final blank = await mat(tester, GameMode.classic, const [], radius), set = await mat(tester, GameMode.classic, rules, radius);
      expect(reach(set, blank), inInclusiveRange(10, ring - 20), reason: '$rules');
    }
  });
}
