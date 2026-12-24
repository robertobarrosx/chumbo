import 'package:chumbo/game/rules.dart' show Shell;
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/item_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

Widget put(Offset at, Widget child) => Positioned(left: at.dx, top: at.dy, child: child);
const strip = Offset(60, 2075);

const rival = Choice('EM RIVAL', 'Cheio ou vazio, a vez passa', PadTone.wax, arrow: MoonArrow.up);
const self = Choice('EM VOCÊ', 'Se for vazio, a vez continua sua', PadTone.lead, arrow: MoonArrow.down);

MoonPads moons({Choice? left, Choice? right, double progress = 0, int? holding, bool shown = true}) =>
    MoonPads(left: left, right: right, progress: progress, holding: holding, shown: shown, onStart: (_) {}, onCancel: () {});

void main() {
  Future<void> scene(WidgetTester tester, String name, TableScene table, [int ms = 1400]) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, table);
    await settle(tester, ms);
    await snap(tester, name);
  }

  testWidgets('table: deciding', (t) => scene(t, 'table_1', TableScene(
    mine: [
      put(strip, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      put(MoonPads.origin, moons(left: rival, right: self)),
      put(PeekPad.origin, PeekPad(known: const [(1, Shell.blank)], open: false, onHold: (_) {})),
    ],
    rival: [
      put(strip, const SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      put(MoonPads.origin, moons(left: const Choice('COBRAR', 'Dez segundos para decidir', PadTone.brass))),
    ],
  )));

  testWidgets('table: holding', (t) => scene(t, 'table_2', TableScene(
    gun: -1.5708,
    mine: [
      put(strip, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez', prompt: 'Solte para desistir')),
      put(MoonPads.origin, moons(left: rival, right: self, holding: 0, progress: .66)),
    ],
    rival: [
      put(strip, const SeatPlate(name: 'Cinza', mood: SeatMood.cuffed, state: 'Mãos presas')),
      put(MoonPads.origin, moons(left: const Choice('GIRAR', 'A arma escolhe quem leva', PadTone.brass, arrow: MoonArrow.spin))),
    ],
  )));

  testWidgets('table: peeking', (t) => scene(t, 'table_3', TableScene(
    mine: [
      put(strip, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      put(MoonPads.origin, moons(left: rival, right: self, shown: false)),
      put(PeekPad.origin, PeekPad(known: const [(1, Shell.blank), (4, Shell.live)], open: true, canSwap: true, onHold: (_) {})),
    ],
    rival: [
      put(strip, const SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      put(MoonPads.origin, moons(left: const Choice('É CHEIO', null, PadTone.brass), right: const Choice('É VAZIO', null, PadTone.brass))),
      put(PeekPad.origin, PeekPad(known: const [(1, Shell.live)], open: false, canSwap: true, leftHanded: true, onHold: (_) {})),
    ],
  )));

  testWidgets('table: talking', (t) => scene(t, 'table_4', const TableScene(
    gun: null,
    shared: [Positioned.fill(child: NarratorCaption(text: 'O gatilho não conhece ninguém nesta mesa, e a casa agradece.'))],
    mine: [
      Positioned(left: 60, top: 2075, child: SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      Positioned(left: 170, top: 1650, child: ShellCount(live: 3, blank: 2)),
    ],
    rival: [
      Positioned(left: 60, top: 2075, child: SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      Positioned(left: 170, top: 1650, child: ShellCount(live: 3, blank: 2, hidden: true)),
    ],
  ), 1300));

  testWidgets('table: the count in sight', (t) => scene(t, 'table_6', TableScene(
    mine: [
      const SpentShells(5),
      put(strip, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      put(MoonPads.origin, moons(left: rival, right: self)),
      put(PeekPad.origin, PeekPad(known: const [(1, Shell.blank)], open: false, onHold: (_) {})),
      put(CountTag.origin, const CountTag(live: 3, total: 5, coin: true)),
    ],
    rival: [
      const SpentShells(4, right: true),
      put(strip, const SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      put(PeekPad.origin, PeekPad(known: const [(1, Shell.live)], open: false, leftHanded: true, onHold: (_) {})),
      put(CountTag.originLeftHanded, const CountTag(live: null, total: 5, leftHanded: true)),
    ],
  )));

  testWidgets('table: card and marks', (t) => scene(t, 'table_5', TableScene(
    mine: [
      put(strip, const SeatPlate(name: 'Brasa', mood: SeatMood.active, state: 'Sua vez')),
      put(const Offset(40, 1240), ItemCard(name: 'Serra', effect: 'O próximo tiro, se for cheio, apaga duas velas.', flavour: 'Menos cano, menos conversa.', onUse: () {})),
    ],
    rival: [
      put(strip, const SeatPlate(name: 'Cinza', mood: SeatMood.waiting, state: 'Vez de Brasa')),
      put(const Offset(382, 1227), const ThumbMark(radius: 118, label: 'SEGURE')),
      put(const Offset(8, 1382), const ThumbMark(radius: 84, state: ThumbState.held, progress: .4)),
      put(const Offset(370, 1615), const ThumbMark(label: 'REVANCHE')),
    ],
  )));
}
