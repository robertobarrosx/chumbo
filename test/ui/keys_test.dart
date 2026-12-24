import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/controls.dart';
import 'package:chumbo/ui/letters/key_switch.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

void nop() {}

/// The locks that three of the letters leave on the walls of the bar.
void main() {
  final type = TypeAudit()..listen();

  testWidgets('a lock at rest and half way', (tester) async {
    await prepare(tester, physical: const Size(900, 620), dpr: 1);
    Widget at(double top, bool on, String label, String detail, [Key? key]) => Positioned(left: 60, top: top, child: KeySwitch(key: key, value: on, label: label, detail: detail, onChanged: (_) {}));
    Widget all(bool on) => Room(
      child: Stack(
        children: [
          at(40, true, Rotulo.comLeis, Rotulo.comLeisDetalhe),
          at(230, false, Rotulo.valendo, Rotulo.quemPerderDeve),
          at(420, on, Rotulo.comLeis, Rotulo.comLeisDetalhe),
        ],
      ),
    );
    await show(tester, all(false));
    expect(type.under(onTable), isEmpty);
    await show(tester, all(true));
    await tester.pump(const Duration(milliseconds: 70));
    await snap(tester, 'v7_keys');
    // Engraved in brass, as easy to read as a name plate.
    final shot = await pixels(tester);
    expect(shot.contrast(const Rect.fromLTWH(104, 60, 370, 84)), greaterThan(4.5));
  });

  testWidgets('laws at the foot of the plain posters', (tester) async {
    await loadHero(tester);
    for (final (name, size, mode, on) in [('v7_laws', phone, GameMode.classic, false), ('v7_laws_on', phone, GameMode.quick, true), ('v7_laws_none', phone, GameMode.bluff, true), ('v7_laws_short', short, GameMode.quick, true), ('v7_laws_house', short, GameMode.house, true)]) {
      await prepare(tester, physical: size);
      await show(tester, Hero3(reading: true, child: ModeScreen(key: ValueKey(name), selected: mode, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, house: true, lawful: on, onLawful: (_) {})));
      await settle(tester, 1600);
      expect(type.under(onTable), isEmpty, reason: name);
      await snap(tester, name);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('worth something', (tester) async {
    await loadHero(tester);
    for (final (name, size, mode, on) in [('v7_worth', phone, GameMode.classic, true), ('v7_worth_short', short, GameMode.wager, false)]) {
      await prepare(tester, physical: size);
      await show(tester, Hero3(reading: true, child: SeatsScreen(key: ValueKey(name), names: const ['Wanderleia', 'Maximilian'], mode: mode, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop, stakes: on, onStakes: (_) {})));
      await settle(tester, 1800);
      expect(type.under(onTable), isEmpty, reason: name);
      await snap(tester, name);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the drawer set free', (tester) async {
    await loadHero(tester);
    for (final (name, on) in [('v7_free', false), ('v7_free_on', true)]) {
      await prepare(tester);
      await show(tester, Hero3(reading: true, child: OptionsScreen(key: ValueKey(name), value: OptionsData(openDrawer: on), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
      await settle(tester, 1500);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
      await settle(tester, 900);
      expect(type.under(onTable), isEmpty, reason: name);
      await snap(tester, name);
    }
  });

  testWidgets('the whole brass is the switch, and the poster still goes by', (tester) async {
    await prepare(tester, sharp: false);
    var mode = GameMode.classic;
    final laws = <bool>[];
    await show(
      tester,
      StatefulBuilder(
        builder: (context, set) => ModeScreen(selected: mode, onSelect: (m) => set(() => mode = m), onConfirm: (_) {}, onBack: nop, lawful: laws.lastOrNull ?? false, onLawful: (on) => set(() => laws.add(on))),
      ),
    );
    await settle(tester, 1500);
    // The one in the middle comes last: it lies over its neighbours.
    final bar = tester.getRect(find.byType(KeySwitch).last);
    expect(bar.height * 3, greaterThanOrEqualTo(110));
    await tester.tapAt(bar.centerLeft.translate(40, 0));
    await settle(tester, 500);
    await tester.tap(find.byType(BoltSwitch).last);
    await settle(tester, 500);
    expect(laws, [true, false]);
    // A finger that starts on the brass and goes sideways turns the page.
    await tester.dragFrom(bar.center, const Offset(-240, 0));
    await settle(tester, 1200);
    expect((mode, laws.length), (modeOrder[1], 2));
    // The tables with laws of their own, or none at all, have no lock.
    final heard = find.semantics.byLabel(RegExp('^${Rotulo.comLeis}'));
    expect(heard, findsOne);
    await tester.dragFrom(const Offset(300, 300), const Offset(-240, 0));
    await settle(tester, 1200);
    expect(mode, modeOrder[2]);
    expect(heard, findsNothing);
  });

  testWidgets('before the letters nothing gives them away', (tester) async {
    await prepare(tester, sharp: false);
    await show(tester, ModeScreen(selected: GameMode.classic, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop));
    await settle(tester, 1500);
    expect(find.byType(KeySwitch), findsNothing);
    Widget seats(GameMode m, bool? on) => SeatsScreen(key: ValueKey((m, on)), names: const ['Brasa', 'Cinza'], mode: m, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop, stakes: on, onStakes: (_) {});
    for (final (m, on, locks) in const [(GameMode.classic, null, 0), (GameMode.classic, false, 1), (GameMode.house, true, 0)]) {
      await show(tester, seats(m, on));
      await settle(tester, 1500);
      expect(find.byType(KeySwitch), findsNWidgets(locks), reason: '$m $on');
    }
  });
}
