import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  void nothing() {}
  Widget at(double x, double y, Widget child) => Positioned(left: x, top: y, child: child);
  Widget plate(String name, SeatMood mood, String state) => at(60, 2080, SeatPlate(name: name, mood: mood, state: state));
  Widget pads(Choice? l, Choice? r) => Positioned(
    left: MoonPads.origin.dx,
    top: MoonPads.origin.dy,
    child: MoonPads(left: l, right: r, onStart: (_) {}, onCancel: nothing),
  );

  testWidgets('bluff: somebody gives their word', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, TableScene(
      gun: 1.5708,
      mine: [
        at(100, 742, const WordPlaque(word: true, by: 'Palavra de Cinza')),
        pads(const Choice('DEVOLVO', 'Se for vazio, a vela é sua', PadTone.wax, arrow: MoonArrow.up), const Choice('ENCARO', 'Se for cheio, a vela é sua', PadTone.lead, arrow: MoonArrow.down)),
        for (var i = 0; i < 3; i++) at(300 + i * 234, 1590, VerdictTag(lied: i.isEven)),
        plate('Brasa', SeatMood.active, 'Acredita?'),
      ],
      rival: [plate('Cinza', SeatMood.waiting, 'Deu a palavra')],
    ));
    await settle(tester);
    await snap(tester, 'bluff_1');
  });

  testWidgets('bluff: verdicts and the other words', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, TableScene(
      gun: null,
      shared: [
        at(140, 941, const TruthStamp(lied: true)),
        at(100, 380, const WordPlaque(word: false, by: 'Palavra de Wanderleia')),
        at(100, 90, const WordPlaque(word: null, by: 'Cinza calou')),
        at(140, 1330, const TruthStamp(lied: false)),
        at(140, 1720, const TruthStamp(lied: false, twoWays: false)),
      ],
    ));
    await settle(tester);
    await snap(tester, 'bluff_2');
  });

  testWidgets('wager: bidding and pulling', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    Widget grid({required int chosen, required int committed, int? peeked}) => at(BidGrid.origin.dx, BidGrid.origin.dy, BidGrid(count: 7, chosen: chosen, committed: committed, peeked: peeked, onPick: (_) {}));
    await show(tester, TableScene(
      gun: null,
      mine: [
        grid(chosen: 5, committed: 3, peeked: 4),
        pads(const Choice('DUVIDO', 'Rival tem de cumprir', PadTone.wax, arrow: MoonArrow.up), Choice('AGUENTO 5', Rotulo.aguentoDetalhe(5), PadTone.lead, arrow: MoonArrow.down)),
        at(500 - BidPlaque.size.width / 2, 742, const BidPlaque(n: 3, by: 'Cinza aguenta')),
        plate('Brasa', SeatMood.active, 'Seu lance'),
      ],
      rival: [grid(chosen: 0, committed: 3, peeked: 1), plate('Cinza', SeatMood.waiting, 'Vez de Brasa')],
    ));
    await settle(tester);
    await snap(tester, 'wager_1');
    await show(tester, TableScene(
      gun: 1.5708,
      mine: [
        grid(chosen: 0, committed: 5, peeked: 4),
        pads(null, const Choice('PUXAR', 'Segure. Não tem volta', PadTone.lead, arrow: MoonArrow.down)),
        plate('Brasa', SeatMood.active, 'Faltam 3'),
      ],
      rival: [at(265, 1300, const PullCounter(left: 3)), at(265, 1480, const PullCounter(left: 1)), at(500 - BidPlaque.size.width / 2, 1640, const BidPlaque(n: 7)), plate('Cinza', SeatMood.waiting, 'Vez de Brasa')],
    ));
    await settle(tester, 400);
    await snap(tester, 'wager_2');
  });
}
