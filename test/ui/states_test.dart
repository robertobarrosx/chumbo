import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/controls.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/theme.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  testWidgets('sheet: buttons at rest, pressed, disabled, crowded', (tester) async {
    await prepare(tester);
    void nop() {}
    Widget at(double x, double y, double w, Widget child) => Positioned(left: x, top: y, width: w, child: child);
    const long = 'Mostrar as dicas de novo, por favor';
    await show(
      tester,
      Room(
        child: CoreFit(
          builder: (context, core) => Stack(
            children: [
              at(60, 40, 420, PlateButton(label: 'REVANCHE', onTap: nop)),
              at(520, 40, 420, PlateButton(key: const ValueKey('down 1'), label: 'REVANCHE', onTap: nop)),
              at(60, 210, 420, const PlateButton(label: 'REVANCHE', onTap: null)),
              at(520, 210, 420, PlateButton(label: long, onTap: nop)),
              at(60, 400, 420, PlateButton(label: 'TROCAR MODO', kind: PlateKind.secondary, onTap: nop)),
              at(520, 400, 420, PlateButton(key: const ValueKey('down 2'), label: 'TROCAR MODO', kind: PlateKind.secondary, onTap: nop)),
              at(60, 570, 420, const PlateButton(label: 'TROCAR MODO', kind: PlateKind.secondary, onTap: null)),
              at(520, 570, 420, PlateButton(label: long, kind: PlateKind.secondary, onTap: nop)),
              at(60, 760, 420, PlateButton(label: 'SAIR', kind: PlateKind.danger, glyph: Glyph.close, onTap: nop)),
              at(520, 760, 420, PlateButton(key: const ValueKey('down 3'), label: 'SAIR', kind: PlateKind.danger, glyph: Glyph.close, onTap: nop)),
              at(180, 950, 640, PlateButton(label: Rotulo.jogar.toUpperCase(), height: 180, grand: true, onTap: nop)),
              for (final (i, g) in const [Glyph.back, Glyph.close, Glyph.chance, Glyph.check].indexed) at(100 + i * 220, 1190, 122, StudButton(key: ValueKey('stud $i'), glyph: g, label: g.name, onTap: i == 3 ? null : nop)),
              at(60, 1360, 216, BoltSwitch(value: true, label: 'a', onChanged: (_) {})),
              at(320, 1360, 216, BoltSwitch(value: false, label: 'b', onChanged: (_) {})),
              at(60, 1500, 880, SortPicker<int>(sorts: const [Sort(0, 'Reflexo', glyph: Glyph.quickDraw), Sort(1, 'Sorte', glyph: Glyph.chance), Sort(2, 'Quem perdeu a última', glyph: Glyph.tally)], value: 0, label: 'c', onChanged: (_) {})),
              at(60, 1720, 880, WorkedText(Rotulo.contagemSempre, style: Face.title(70), craft: Craft.night, maxWidth: 880)),
              at(60, 1830, 880, WorkedText('ÁÀÂÃÉÊÍÓÔÕÚÜÇ áàâãéêíóôõúüç', style: Face.title(64), craft: Craft.night, maxWidth: 880)),
              at(60, 1930, 880, WorkedText('ÁÀÂÃÉÊÍÓÔÕÚÜÇ áàâãéêíóôõúüç 0123456789 ?!:;—–', style: Face.body(36), craft: Craft.night, maxWidth: 880)),
            ],
          ),
        ),
      ),
    );
    await settle(tester, 900);
    for (final (i, k) in const ['down 1', 'down 2', 'down 3', 'stud 1'].indexed) {
      await tester.startGesture(tester.getCenter(find.byKey(ValueKey(k))), pointer: i + 1);
    }
    await settle(tester, 260);
    await snap(tester, 'states');
    expect(tester.takeException(), isNull);
  });

  testWidgets('sheet: every icon', (tester) async {
    await prepare(tester);
    await show(
      tester,
      Room(
        child: CoreFit(
          builder: (context, core) => Stack(
            children: [
              const Positioned(left: 40, right: 40, top: 40, height: 2140, child: PaperSheet(seed: 12, age: .6)),
              for (final g in Glyph.values)
                Positioned(
                  left: 80 + g.index % 5 * 175,
                  top: 80 + g.index ~/ 5 * 295,
                  width: 150,
                  child: Column(
                    children: [
                      GlyphIcon(g, size: 128, craft: Craft.letterpress, color: Tone.ink),
                      const SizedBox(height: 10),
                      Text(g.name, style: Face.body(26, weight: 640)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await settle(tester, 300);
    await snap(tester, 'icons');
  });
}
