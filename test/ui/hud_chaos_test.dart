import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  // The stage prints the names in capitals; both ways, to compare.
  for (final caps in [false, true]) {
    testWidgets('laws: the whole deck${caps ? ', capitals' : ''}', (tester) async {
    await prepare(tester);
    await show(tester, Room(
      child: FittedBox(
        child: SizedBox(
          width: 1740,
          height: 4000,
          child: Stack(
            children: [
              for (final l in Law.values)
                Positioned(
                  left: 45 + (l.index % 2) * 850,
                  top: 20 + (l.index ~/ 2) * 796,
                  child: LawCard(nome: caps ? l.texto.nome.toUpperCase() : l.texto.nome, frase: l.texto.frase, emblem: l.index, twoWays: l.index < 6, instant: true),
                ),
            ],
          ),
        ),
      ),
    ));
    await settle(tester, 300);
    await snap(tester, caps ? 'laws_caps' : 'laws');
    });
  }

  testWidgets('laws: on the table, in the air, seal and small print', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    const l = Law.indenizacao;
    Widget plate(String name, SeatMood mood, String state) => Positioned(left: 60, top: 2080, child: SeatPlate(name: name, mood: mood, state: state));
    Widget scene({Widget? card, List<Widget> extra = const []}) => TableScene(
      gun: null,
      shared: [
        if (card != null) Positioned(left: 100, top: 731, child: card),
        for (final e in Law.values) Positioned(left: 20 + e.index * 96, top: 570 + (e.index % 2) * 30, child: LawSeal(emblem: e.index, nome: e.texto.nome, onTap: () {})),
      ],
      mine: [...extra, plate('Brasa', SeatMood.waiting, 'Nova lei')],
      rival: [plate('Cinza', SeatMood.waiting, 'Nova lei')],
    );
    await show(tester, scene(card: LawCard(nome: l.texto.nome, frase: l.texto.frase, emblem: l.index)));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 200));
    await snap(tester, 'law_flying');
    await settle(tester, 1200);
    await snap(tester, 'law_table');
    await show(tester, scene(
      card: LawCard(key: const ValueKey('one'), nome: l.texto.nome, frase: l.texto.frase, emblem: l.index, twoWays: false, instant: true),
      extra: [Positioned(left: LawNote.origin.dx, top: LawNote.origin.dy + 340, child: LawNote(emblem: l.index, nome: l.texto.nome, frase: l.texto.frase, regra: l.texto.detalhe))],
    ));
    await settle(tester, 600);
    await snap(tester, 'law_note');
  });
}
