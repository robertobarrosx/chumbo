import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/controls.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void nop() {}

/// What a finger does on each screen. What fits is in fit_*_test.dart, what is
/// read aloud in screens_voice_test.dart.
void main() {
  Future<void> run(WidgetTester tester, [int ms = 900]) => settle(tester, ms);

  testWidgets('the cover has four ways out', (tester) async {
    final log = <String>[];
    await prepare(tester, sharp: false);
    await show(tester, TitleScreen(onPlay: () => log.add('play'), onHowTo: () => log.add('how'), onOptions: () => log.add('opt'), onLedger: () => log.add('book')));
    await run(tester, 2000);
    for (final l in [Rotulo.jogar.toUpperCase(), Rotulo.comoJogar, Rotulo.opcoes, Rotulo.caderneta]) {
      await tester.tap(find.bySemanticsLabel(l).first);
      await run(tester, 200);
    }
    expect(log, ['play', 'how', 'opt', 'book']);
  });

  testWidgets('a mode is swiped to, then confirmed', (tester) async {
    await prepare(tester, sharp: false);
    var mode = GameMode.classic;
    GameMode? sure;
    await show(tester, StatefulBuilder(builder: (context, set) => ModeScreen(selected: mode, onSelect: (m) => set(() => mode = m), onConfirm: (m) => sure = m, onBack: nop)));
    await run(tester, 1200);
    await tester.dragFrom(const Offset(300, 400), const Offset(-240, 0));
    await run(tester, 1200);
    expect(mode, modeOrder[1]);
    await tester.tap(find.bySemanticsLabel(Rotulo.confirmar.toUpperCase()));
    expect(sure, modeOrder[1]);
  });

  testWidgets('a name is cut to ten letters and only good ones', (tester) async {
    await prepare(tester, sharp: false);
    final names = <(int, String)>[];
    await show(tester, SeatsScreen(names: const ['Brasa', 'Cinza'], mode: GameMode.classic, onName: (p, n) => names.add((p, n)), onShuffle: nop, onStart: nop, onBack: nop));
    await run(tester, 1500);
    await tester.tapAt(const Offset(200, 30)); // the far plate
    await run(tester, 700);
    await tester.enterText(find.byType(EditableText), 'Zé #Ramalho do Norte');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await run(tester, 700);
    expect(names, [(1, 'Zé Ramalho')]);
    expect(find.byType(EditableText), findsNothing);
    // An empty name leaves the plate as it was.
    await tester.tapAt(const Offset(200, 880));
    await run(tester, 700);
    await tester.enterText(find.byType(EditableText), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await run(tester, 700);
    expect(names, hasLength(1));
  });

  testWidgets('hiding the keyboard keeps the name and puts the plate back', (tester) async {
    await prepare(tester, sharp: false);
    final names = <(int, String)>[];
    final seats = SeatsScreen(names: const ['Brasa', 'Cinza'], mode: GameMode.classic, onName: (p, n) => names.add((p, n)), onShuffle: nop, onStart: nop, onBack: nop);
    await show(tester, seats);
    await run(tester, 1500);
    await tester.tapAt(const Offset(200, 880));
    await run(tester, 700);
    await show(tester, seats, keyboard: const EdgeInsets.only(bottom: 320));
    await run(tester, 300);
    await tester.enterText(find.byType(EditableText), 'Bia');
    expect(names, isEmpty);
    await show(tester, seats);
    await run(tester, 700);
    expect(names, [(0, 'Bia')]);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets('every option changes its own field', (tester) async {
    await prepare(tester, sharp: false);
    var v = const OptionsData();
    var again = 0;
    await show(tester, StatefulBuilder(builder: (context, set) => OptionsScreen(value: v, onChanged: (n) => set(() => v = n), onBack: nop, onResetHints: () => again++)));
    await run(tester, 1500);
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await run(tester, 300);
      await tester.tap(f);
      await run(tester, 300);
    }

    for (final l in [Rotulo.efeitos, Rotulo.musica, Rotulo.falasDaMesa, Rotulo.vibracao, Rotulo.contagemSempre, Rotulo.tocarParaAtirar, Rotulo.tremor, Rotulo.clarao]) {
      await tap(find.byWidgetPredicate((w) => w is BoltSwitch && w.label == l));
    }
    await tap(find.bySemanticsLabel(Rotulo.naSorte));
    await tap(find.byWidgetPredicate((w) => w is BoltSwitch && w.label.endsWith(Rotulo.doOutroLado)));
    await tap(find.bySemanticsLabel(Rotulo.reverDicas));
    expect([v.sound, v.music, v.voice, v.haptics, v.shake, v.flashes], everyElement(isFalse));
    expect([v.alwaysCount, v.tapToArm, v.byLuck], everyElement(isTrue));
    expect(v.leftHanded, [false, true]);
    expect(again, 1);
  });

  testWidgets('the belt moves the cards, on the very first touch too', (tester) async {
    await prepare(tester, sharp: false);
    await show(tester, const HowToScreen(onBack: nop));
    await run(tester, 1500);
    await tester.tap(find.bySemanticsLabel('3'));
    await run(tester, 1500);
    // Only the card in the middle is read aloud.
    final card = find.bySemanticsLabel(RegExp('^${RegExp.escape(comoJogar[2].titulo)}'));
    expect(tester.getCenter(card).dx, closeTo(phone.width / 3 / 2, 2));
  });

  testWidgets('how to play tells only what this phone has already been given', (tester) async {
    await prepare(tester, sharp: false);
    Finder says(String words) => find.bySemanticsLabel(RegExp(RegExp.escape(words)));
    Future<void> open(Set<Gift> gifts, int page) async {
      await show(tester, HowToScreen(key: UniqueKey(), onBack: nop, gifts: gifts));
      await run(tester, 1500);
      await tester.tap(find.bySemanticsLabel('$page'));
      await run(tester, 1500);
    }

    final saint = '${Item.saint.texto.nome}:', watch = '${Item.watch.texto.nome}:', blindfold = '${Item.blindfold.texto.nome}:';
    await open(const {}, 7);
    expect(find.bySemanticsLabel('8'), findsNothing);
    expect(says(blindfold), findsOne);
    expect(says(saint), findsNothing);
    expect(says(watch), findsNothing);

    // Ten do not fit on one sheet.
    await open(const {Gift.saint}, 8);
    expect(find.bySemanticsLabel('9'), findsNothing);
    expect(says(saint), findsOne);
    expect(says(watch), findsNothing);

    await open(Gift.values.toSet(), 7);
    expect(says(comoJogarNaCasa.titulo), findsOne);
    await tester.tap(find.bySemanticsLabel('9'));
    await run(tester, 1500);
    expect(says(saint), findsOne);
    expect(says(watch), findsOne);
  });
}
