import 'dart:math' as math;

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/leaf_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/lettering.dart' show Craft;
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'leaf_calendar_test.dart' show loadLeaf, leafArt, today;
import 'type_kit.dart';

/// The bill of the leaf of the day, by night and by day.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  LeafResult bill(int steps, {Key? key, int? run = 12, int asked = 21, int inTune = 14, String title = 'Olho no Olho', String reason = 'Acertaram 14 de 21. Um olhar bastava, quase sempre.', VoidCallback? share, bool alone = false, bool copied = false, String? letter, Day day = today}) => LeafResult(
    key: key,
    leaf: DayMark(day, steps: steps, flames: steps * 3, asked: asked, inTune: inTune),
    art: leafArt,
    run: run,
    title: title,
    reason: reason,
    onShare: alone ? null : share ?? nop,
    copied: copied,
    onChangeMode: nop,
    onLeaveStart: nop,
    onLeaveCancel: nop,
    arrived: letter,
    arrivedHint: letter == null ? null : Rotulo.abreNaProxima,
  );
  LeafResult morning({int? run = 12, bool copied = false}) => bill(8, run: run, copied: copied, asked: 31, inTune: 26, title: 'Viraram a Noite', reason: 'Da porta ao fundo numa folha só. Saíram de dia.');

  /// Two in a row, on the table of the house or on one that the sun has got to.
  Future<void> lay(WidgetTester tester, List<Widget> all, {double dpr = 1.22, Color ground = const Color(0xFF241310), Color light = const Color(0xFFFFFFFF), bool sharp = true, ColorFilter? sun}) async {
    final rows = (all.length / 2).ceil(), wide = all.length == 1 ? 1020.0 : 2040.0;
    await prepare(tester, physical: Size(wide, rows * 900) * dpr, dpr: dpr, sharp: sharp);
    final table = ColoredBox(
      color: ground,
      child: CoreSpace(
        pixelRatio: dpr * (sharp ? 1 : coarse),
        light: light,
        child: Stack(
          children: [
            for (final (i, w) in all.indexed) Positioned(left: 10 + (i % 2) * 1020, top: 20 + (i ~/ 2) * 900, width: EndBill.size.width, height: EndBill.size.height, child: KeyedSubtree(key: ValueKey(i), child: w)),
          ],
        ),
      ),
    );
    await show(tester, sun == null ? table : ColorFiltered(colorFilter: sun, child: table));
  }

  testWidgets('how far they got: how it looks', (tester) async {
    await loadLeaf(tester);
    await lay(tester, [bill(4), bill(0, run: 1, asked: 3, inTune: 1, title: 'Visita de Médico', reason: 'Não passaram da porta. A porta passa bem.', letter: 'Carta a cobrar'), bill(7, run: 400, copied: true), bill(5, run: null, alone: true)]);
    await settle(tester, 4200);
    expect(tester.takeException(), isNull);
    await snap(tester, 'v9_leaf_bill');
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('all the way down: how it looks', (tester) async {
    await loadLeaf(tester);
    await lay(tester, [morning(), morning(run: 400, copied: true)], ground: const Color(0xFF1D5A50));
    await settle(tester, 5000);
    expect(tester.takeException(), isNull);
    await snap(tester, 'v9_leaf_dawn');
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('whatever there is to say of two people fits, on every step and on any day of the year', (tester) async {
    final told = <(String, String)>{};
    for (final tune in Tune.values) {
      for (final (asked, inTune) in const [(0, 0), (40, 40), (40, 38), (40, 28), (40, 20), (40, 12)]) {
        for (final (talked, steps, days) in const [(0, 0, 0), (12, 4, 0), (0, 5, 1001), (12, 7, 0), (0, 8, 0), (12, 8, 7)]) {
          final HouseBill c = (won: steps == 8, row: 0, flames: 1, asked: asked, inTune: inTune, strangers: 20, stepped: const [28, 12], crashes: 12, blanks: 12, tune: tune, missed: null, depth: Cellar.bottom, talked: talked, lost: const [(self: 0, wrong: 0, fated: 0), (self: 0, wrong: 0, fated: 0)]);
          for (final t in [...facanhasDaDupla(c, folha: DayMark(today, steps: steps, asked: asked, inTune: inTune), dias: days), apelidoDaDupla(c)]) {
            told.add((t.nome, t.motivo));
          }
        }
      }
    }
    expect(told, hasLength(greaterThan(20)));
    // The longest names of a month, of a step and of a number are all in there.
    await lay(tester, [for (final (i, (title, reason)) in told.indexed) bill(i % 9, key: ValueKey(title + reason), run: 1000 + i, asked: 40, inTune: 38, title: title, reason: reason, copied: i.isOdd, day: Day(2026, i % 12 + 1, 20 + i % 9))], sharp: false);
    await settle(tester, 2600);
    expect(tester.takeException(), isNull);
    type.read(tester);
    expect(type.under(onTable), isEmpty);
    for (final e in find.byType(Nickname).evaluate()) {
      expect((e.renderObject! as RenderBox).size.height, lessThanOrEqualTo(130), reason: (e.widget as Nickname).reason);
    }
  });

  /// What is printed or written on a piece, in units of the paper it lies on.
  const night = [('where they stopped', Rect.fromLTWH(74, 66, 470, 84), 2.7), ('the name of the step', Rect.fromLTWH(150, 150, 330, 42), 4.5)];
  const both = [('the day', Rect.fromLTWH(640, 40, 170, 110), 4.5), ('the month', Rect.fromLTWH(660, 158, 90, 38), 4.5), ('to tell somebody', Rect.fromLTWH(664, 230, 200, 80), 4.5)];

  testWidgets('all of it can be read, at night, by day, and right in the sun', (tester) async {
    await loadLeaf(tester);
    // What a stripe of it does to all that lies there: `in_the_sun.dart`.
    const sun = ColorFilter.matrix([1.08, 0, 0, 0, 0, 0, 1.15, 0, 0, 0, 0, 0, 1.22, 0, 0, 0, 0, 0, 1, 0]);
    for (final (name, dawn, light, stripe) in [('at night', false, Mood.house.hud, null), ('by day', true, const Color(0xFFFFFFFF), null), ('in the sun', true, const Color(0xFFFFFFFF), sun)]) {
      await lay(tester, [KeyedSubtree(key: UniqueKey(), child: dawn ? morning() : bill(4))], ground: dawn ? const Color(0xFF1D5A50) : const Color(0xFF05060C), light: light, sun: stripe);
      await settle(tester, 4400);
      final shot = await pixels(tester), said = find.byType(WorkedText).evaluate(), low = <String, (double, double)>{};
      void note(String what, Rect r, double least, {bool pale = false}) => low[what] = (shot.contrast(r, pale: pale), least);

      expect(said, hasLength(greaterThan(5)));
      for (final e in said) {
        final w = e.widget as WorkedText;
        note(w.text, onScreen(e.renderObject! as RenderBox).inflate(5), w.craft == Craft.rubber ? 2.7 : 4.5);
      }
      final paper = tester.getTopLeft(find.byType(Nickname)) - const Offset(40, 202);
      Rect on(Rect r) => r.shift(Offset(paper.dx, paper.dy.roundToDouble()));
      for (final (what, r, least) in [if (!dawn) ...night, ...both]) {
        note(what, on(r), least);
      }
      if (dawn) {
        for (final (what, r) in const [('for whom', Rect.fromLTWH(190, 30, 240, 36)), ('that it dawned', Rect.fromLTWH(80, 64, 460, 74)), ('which day', Rect.fromLTWH(110, 146, 120, 34)), ('which month', Rect.fromLTWH(350, 138, 200, 36))]) {
          note(what, on(r), 4.5, pale: true);
        }
      }
      for (final plate in const [HoldPad, PlateButton]) {
        note('$plate', tester.getRect(find.byType(plate)).deflate(16), 4.5);
      }
      // ignore: avoid_print
      print('INK $name: ${[for (final MapEntry(:key, value: (k, _)) in low.entries) '$key ${k.toStringAsFixed(1)}'].join(' · ')}');
      expect([for (final MapEntry(:key, value: (k, least)) in low.entries) if (k <= least) '$key ${k.toStringAsFixed(2)}'], isEmpty, reason: name);
    }
  });

  testWidgets('each flame is heard as it catches, and nothing is left to paint by then', (tester) async {
    await loadLeaf(tester);
    var t = 0;
    final heard = <(int, String)>[], painted = <(int, Object, int)>[];
    UiSounds.onCue = (cue, _) => heard.add((t, cue.name));
    UiSounds.onSound = (name, _) => heard.add((t, name));
    addTearDown(() {
      UiSounds.onCue = null;
      UiSounds.onSound = null;
      Bakery.onPaint = null;
    });
    for (final (steps, inTune, flames, line) in const [(4, 14, 5, 1), (0, 1, 1, 0), (7, 10, 8, 0), (8, 14, 8, 1)]) {
      Bakery.clear();
      Bakery.onPaint = null;
      // As behind the curtain, where nobody knows yet how it ends.
      await lay(tester, [
        for (final dawn in const [false, true]) Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: EndBill.sheet, child: LeafResult.blank(dawn))),
        const Align(alignment: Alignment.topLeft, child: ThumbMark(radius: 130, label: Rotulo.revanche)),
        for (final (_, size, w) in EndBill.buttons(change: Rotulo.trocarModo, leave: Rotulo.sair)) Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: size, child: w)),
        Builder(
          builder: (context) {
            LeafResult.prepare(CoreSpace.ratioOf(context), day: today, art: leafArt);
            return const SizedBox();
          },
        ),
      ]);
      heard.clear();
      painted.clear();
      t = 0;
      Bakery.onPaint = (key, pixels) => painted.add((t, key, pixels));
      await lay(tester, [bill(steps, key: UniqueKey(), inTune: inTune)]);
      while (t < 3600) {
        await tester.pump(const Duration(milliseconds: 10));
        t += 10;
      }
      List<int> times(String name) => [for (final (at, what) in heard) if (what == name) at];
      expect(times('stamp'), [closeTo(655, 25)], reason: '$steps steps');
      expect(times('tick'), hasLength(flames), reason: '$steps steps');
      expect(times('tick').first, closeTo(1070, 25));
      expect(times('tick').last, closeTo(1070 + 105 * (flames - 1), 25));
      expect(times('cardSlide').where((at) => at > 1000), hasLength(line), reason: 'a line only under what is better than half');
      // What is said of these two comes with the bill itself: words, and the flames that burn.
      // The cold light has been burning all night by then.
      painted.removeWhere((p) => p.$2 == 'cold-fire');
      final other = [for (final (at, key, pixels) in painted) if (pixels > 20000 && !'$key'.contains('text, ') && !'$key'.startsWith('(leaf stairs')) '$key at $at: ${pixels ~/ 1000}k'], late = [for (final (at, key, _) in painted) if (at > 50) '$key at $at'];
      // ignore: avoid_print
      print('PAINTED $steps steps: ${[for (final (at, key, pixels) in painted) '${'$key'.split(',').take(2).join(',')} ${pixels ~/ 1000}k at $at'].join(' · ')}');
      expect(other, isEmpty, reason: '$steps steps');
      expect(late, isEmpty, reason: '$steps steps');
    }
  });

  testWidgets('it is spoken as it is read, and a finger finds the slip', (tester) async {
    final semantics = tester.ensureSemantics();
    await loadLeaf(tester);
    var told = 0;
    await lay(tester, [bill(4, share: () => told++), bill(8, title: 'Viraram a Noite', reason: 'Da porta ao fundo numa folha só. Saíram de dia.', run: 1, copied: true)], sharp: false);
    await settle(tester, 3000);
    for (final label in ['Pararam no degrau 5, ${Cellar.mute.texto.nome}', today.data, '${Rotulo.sintonia}: 14 de 21', Rotulo.diasSeguidos(12), Rotulo.contarParaAlguem, '${Rotulo.paraVoces}: ${Rotulo.amanheceu}', Rotulo.diasSeguidos(1), Rotulo.contarCopiado]) {
      expect(find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}', caseSensitive: false)), findsWidgets, reason: label);
    }
    final slip = tester.getRect(find.descendant(of: find.byKey(const ValueKey(0)), matching: find.byWidgetPredicate((w) => w is Pressable && w.label == Rotulo.contarParaAlguem)));
    final leave = tester.getRect(find.descendant(of: find.byKey(const ValueKey(0)), matching: find.byType(HoldPad)));
    expect(math.min(slip.width, slip.height), greaterThanOrEqualTo(134), reason: '48 dp on a phone of 360');
    expect(leave.top - slip.bottom, greaterThan(134), reason: 'a whole finger away from the way out');
    for (final at in [slip.topLeft + const Offset(3, 3), slip.center, slip.bottomRight - const Offset(3, 3)]) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(told, 3);
    await tester.tapAt(leave.center);
    await tester.pump(const Duration(milliseconds: 60));
    expect(told, 3);
    semantics.dispose();
  });
}
