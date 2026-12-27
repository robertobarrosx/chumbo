import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/itens.dart';
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/controls.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// 4.5:1 is the floor for anything people read in a dim bar, measured on the
/// finished picture: textures and shading take their share after the tokens.
void main() {
  void nop() {}
  final results = <String, double>{}, poor = <String>[];
  // All the bad news at once.
  void verdict() => expect(poor, isEmpty);
  setUp(poor.clear);
  void check(Shot shot, String what, Rect r, {bool pale = false}) {
    final v = shot.contrast(r, pale: pale);
    results[what] = v;
    if (v < 4.5) poor.add('$what: ${v.toStringAsFixed(2)}');
  }

  tearDownAll(() {
    final all = results.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    for (final MapEntry(:key, :value) in all.take(24)) {
      // ignore: avoid_print
      print('${value.toStringAsFixed(2)}  $key');
    }
  });

  testWidgets('every label of the options', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(reading: true, child: OptionsScreen(value: const OptionsData(), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
    await settle(tester, 1800);
    final shot = await pixels(tester), floor = tester.view.physicalSize.height / tester.view.devicePixelRatio, seen = <String>{};
    void labels(Shot shot) {
      for (final e in find.byType(WorkedText).evaluate()) {
        final r = onScreen(e.renderObject! as RenderBox), w = e.widget as WorkedText;
        if (r.bottom > floor - 30 || !seen.add(w.text)) continue;
        check(shot, 'options, "${w.text}"', r, pale: w.text == Rotulo.opcoes);
      }
    }

    labels(shot);
    // The piece of type that is not chosen is still a choice.
    final tray = tester.getRect(find.byType(SortPicker<bool>)), half = tray.width / 2;
    check(shot, 'options, chosen type', Rect.fromLTWH(tray.left, tray.top, half, tray.height).deflate(12));
    check(shot, 'options, other type', Rect.fromLTWH(tray.left + half, tray.top, half, tray.height).deflate(12));
    final bolts = find.byType(BoltSwitch);
    final on = tester.getRect(bolts.at(0));
    check(shot, 'options, SIM', Rect.fromLTRB(on.left + on.width * .1, on.top + on.height * .24, on.left + on.width * .46, on.top + on.height * .72), pale: true);
    // The rest of the board only shows once it is pulled up.
    await tester.ensureVisible(find.byType(PlateButton));
    await settle(tester, 600);
    final foot = await pixels(tester);
    labels(foot);
    check(foot, 'options, lead plate', tester.getRect(find.byType(PlateButton)).deflate(16));
    expect(seen, containsAll([for (final e in find.byType(WorkedText).evaluate()) (e.widget as WorkedText).text]), reason: 'some words were never measured');
    verdict();
  });

  testWidgets('every word of the posters', (tester) async {
    await prepare(tester);
    for (final m in modeOrder) {
      // The bill of the house is printed the other way round: light on black.
      final night = m == GameMode.house;
      await show(tester, Room(child: ModeScreen(key: ValueKey(m), selected: m, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, house: true)));
      await settle(tester, 1500);
      final shot = await pixels(tester), card = tester.getRect(find.byWidgetPredicate((w) => w is ModePoster && w.mode == m)), k = card.width / 760, plan = BillPlan(card.size / k);
      Rect on(Rect r) => Rect.fromLTWH(card.left + r.left * k, card.top + r.top * k, r.width * k, r.height * k);
      final (say, at) = plan.say(m);
      check(shot, 'poster ${m.name}, description', on(at & say.size), pale: night);
      check(shot, 'poster ${m.name}, hook', on(const Rect.fromLTRB(120, 60, 640, 120)), pale: true);
      check(shot, 'poster ${m.name}, name', on(Rect.fromCenter(center: Offset(380, plan.nameMiddle), width: 420, height: 100)), pale: night);
      check(shot, 'poster ${m.name}, time', on(Rect.fromLTWH(142, plan.seal.dy - 24, 170, 48)), pale: night);
    }
    verdict();
  });

  testWidgets('the table before the match', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(reading: true, child: SeatsScreen(names: const ['Brasa', 'Cinza'], mode: GameMode.quick, rules: GameMode.quick.texto.primeiraVez, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop)));
    await settle(tester, 1800);
    final shot = await pixels(tester);
    for (final e in find.byType(SeatPlate).evaluate()) {
      final box = e.renderObject! as RenderBox;
      check(shot, 'seats, plate of ${(e.widget as SeatPlate).name}', onScreen(box, (Offset.zero & box.size).deflate(26)));
    }
    check(shot, 'seats, SENTAR', tester.getRect(find.byType(PlateButton)).deflate(20));
    verdict();
  });

  testWidgets('the pieces of the table', (tester) async {
    await prepare(tester);
    await show(
      tester,
      Room(
        child: FittedBox(
          child: SizedBox(
            width: 1000,
            height: 1600,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                SizedBox.fromSize(
                  size: MoonPads.size,
                  child: MoonPads(
                    left: const Choice('NO RIVAL', Rotulo.emRivalDetalhe, PadTone.wax, arrow: MoonArrow.up),
                    right: const Choice(Rotulo.emVoce, Rotulo.emVoceDetalhe, PadTone.lead, arrow: MoonArrow.down),
                    progress: 0,
                    onStart: (_) {},
                    onCancel: nop,
                  ),
                ),
                SizedBox.fromSize(
                  size: ItemCard.size,
                  child: ItemCard(name: Item.aspirin.texto.nome, effect: Item.aspirin.texto.efeito, flavour: Item.aspirin.texto.sabor, onUse: nop),
                ),
                SizedBox.fromSize(
                  size: LawNote.size,
                  child: LawNote(emblem: 5, nome: Law.indenizacao.texto.nome, frase: Law.indenizacao.texto.frase, regra: Law.indenizacao.texto.detalhe),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await settle(tester, 1500);
    final shot = await pixels(tester);
    Rect at(Type t, Rect r) => onScreen(tester.renderObject<RenderBox>(find.byType(t)), r);

    check(shot, 'pads, enamel', at(MoonPads, const Rect.fromLTWH(120, 60, 200, 110)), pale: true);
    check(shot, 'pads, lead', at(MoonPads, const Rect.fromLTWH(450, 60, 190, 110)));
    check(shot, 'item card', at(ItemCard, const Rect.fromLTWH(60, 30, 460, 240)));
    check(shot, 'law note', at(LawNote, const Rect.fromLTWH(260, 40, 600, 220)));
    verdict();
  });

  testWidgets('a pad can be read all the way through a hold', (tester) async {
    await prepare(tester);
    for (final heat in const [.15, .3, .5, .75, .95]) {
      for (final side in const [0, 1]) {
        await show(
          tester,
          Room(
            child: Center(
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: MoonPads.size,
                  child: MoonPads(
                    left: const Choice('NO RIVAL', Rotulo.emRivalDetalhe, PadTone.wax, arrow: MoonArrow.up),
                    right: const Choice(Rotulo.emVoce, Rotulo.emVoceDetalhe, PadTone.lead, arrow: MoonArrow.down),
                    progress: heat,
                    holding: side,
                    onStart: (_) {},
                    onCancel: nop,
                  ),
                ),
              ),
            ),
          ),
        );
        await settle(tester, 700);
        final shot = await pixels(tester), pads = tester.renderObject<RenderBox>(find.byType(MoonPads)), what = 'held at $heat, ${side == 0 ? 'enamel' : 'lead'}';
        check(shot, '$what, name', onScreen(pads, side == 0 ? const Rect.fromLTWH(90, 24, 230, 54) : const Rect.fromLTWH(430, 24, 230, 54)), pale: true);
        check(shot, '$what, detail', onScreen(pads, side == 0 ? const Rect.fromLTWH(140, 96, 180, 36) : const Rect.fromLTWH(440, 96, 180, 36)), pale: true);
      }
    }
    verdict();
  });
}
