import 'package:chumbo/game/rules.dart' show Shell;
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hold.dart' show PadTone;
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

Widget at(double x, double y, Widget child) => Positioned(left: x, top: y, child: child);

const rival = Choice('NO RIVAL', 'A vez passa', PadTone.wax, arrow: MoonArrow.up), me = Choice('EM VOCÊ', 'Vazio: jogue de novo', PadTone.lead, arrow: MoonArrow.down);

void main() {
  testWidgets('hud: sheet 1', (tester) async {
    await prepare(tester);
    await show(tester, Room(child: CoreFit(builder: (context, core) => Stack(children: [
      at(60, 20, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      at(60, 185, const SeatPlate(name: 'Trovão', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      at(60, 350, const SeatPlate(name: 'MAXIMILIANO1', mood: SeatMood.active, state: 'Sua vez', prompt: 'Segure para atirar no rival')),
      at(60, 515, const SeatPlate(name: 'Martelo', mood: SeatMood.cuffed, state: 'Mãos presas', prompt: 'A vez volta depois')),
      // At rest, on the way, about to go, switched off, and a single choice.
      at(120, 690, MoonPads(left: rival, right: me, onStart: (_) {}, onCancel: () {})),
      at(120, 975, MoonPads(left: rival, right: me, progress: .62, holding: 0, onStart: (_) {}, onCancel: () {})),
      at(120, 1260, MoonPads(left: rival, right: me, progress: .97, holding: 1, onStart: (_) {}, onCancel: () {})),
      at(120, 1545, MoonPads(left: rival, right: me, enabled: false, onStart: (_) {}, onCancel: () {})),
      at(120, 1800, MoonPads(left: const Choice('GIRAR', 'A arma escolhe quem leva', PadTone.brass, arrow: MoonArrow.spin), onStart: (_) {}, onCancel: () {})),
      at(170, 2070, const ShellCount(live: 3, blank: 1)),
    ]))));
    await settle(tester, 1200);
    await snap(tester, 'hud_1');
  });

  testWidgets('hud: sheet 2', (tester) async {
    await prepare(tester);
    await show(tester, Room(child: CoreFit(builder: (context, core) => Stack(children: [
      at(40, 30, ItemCard(name: 'Serra', effect: 'O próximo tiro, se for cheio, apaga duas velas.', flavour: 'Menos cano, menos conversa.', onUse: () {})),
      at(40, 370, const ItemCard(name: 'Algemas', effect: 'O rival perde a próxima vez.', flavour: 'A chave se perdeu em 1962. Ninguém procurou.', blockedReason: 'Rival acabou de se soltar')),
      at(40, 710, ItemCard(name: 'Moeda', effect: 'Inverte o cartucho do cano: cheio vira vazio e vice-versa.', flavour: 'Pagou a passagem de alguém que não chegou.', onUse: () {})),
      at(40, 1010, PeekPad(known: const [(1, Shell.blank)], open: false, onHold: (_) {})),
      at(40, 1240, PeekPad(known: const [(1, Shell.blank), (4, Shell.live)], open: true, onHold: (_) {})),
      at(60, 1600, const ThumbMark(label: 'REVANCHE')),
      at(370, 1600, const ThumbMark(state: ThumbState.held, progress: .7, label: 'Segure')),
      at(680, 1600, const ThumbMark(state: ThumbState.warning, label: 'Um dedo só')),
      at(60, 1900, const ThumbMark(radius: 90, label: 'POLEGAR')),
      at(270, 1900, const ThumbMark(radius: 90, state: ThumbState.off)),
      at(480, 1900, const ThumbMark(radius: 90, state: ThumbState.held, progress: .3)),
      at(40, 1400, PeekPad(known: const [(1, Shell.blank), (3, Shell.live), (4, Shell.blank), (6, Shell.live)], open: true, leftHanded: true, onHold: (_) {})),
    ]))));
    await settle(tester, 1200);
    await snap(tester, 'hud_2');
  });

  testWidgets('hud: caption burning in', (tester) async {
    await prepare(tester);
    Widget scene(String t, {int? seat}) => Room(child: CoreFit(builder: (context, core) => NarratorCaption(text: t, seat: seat)));
    await show(tester, scene('A sorte carrega. Você escolhe o alvo.'));
    await settle(tester, 950);
    await snap(tester, 'hud_caption_1');
    await show(tester, scene('O gatilho não conhece ninguém nesta mesa, e a casa agradece.'));
    await settle(tester, 6000);
    await snap(tester, 'hud_caption_2');
  });
}
