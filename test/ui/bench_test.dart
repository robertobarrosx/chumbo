import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:chumbo/ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// Raw materials side by side, to judge them before any widget exists.
void main() {
  testWidgets('bench: materials', (tester) async {
    await prepare(tester);
    Widget slab(double x, double y, double w, double h, String key, void Function(Canvas, Size) paint) =>
        Positioned(left: x, top: y, width: w, height: h, child: Baked(bakeKey: key, bleed: const EdgeInsets.all(60), paint: paint));
    void text(Canvas c, Size s, String t, double size, Craft craft, {Color? color, double jitter = 0, double dy = 0}) {
      final l = Label(t, Face.title(size), maxWidth: s.width - 60, jitter: jitter);
      l.paint(c, l.centredOn(s.center(Offset(0, dy))), craft, color: color);
    }

    await show(tester, Room(child: CoreFit(builder: (context, core) => Stack(children: [
      slab(110, 60, 780, 190, 'a', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 30);
        paintShadow(c, p.at());
        paintMetal(c, p, depth: 11, seed: 3);
        text(c, s, 'JOGAR', 118, Craft.engraved);
      }),
      slab(60, 310, 420, 130, 'b', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 14, cut: Cut.chamfer);
        paintShadow(c, p.at());
        paintMetal(c, p, metal: Metal.lead, depth: 9, seed: 5, groove: false);
        text(c, s, 'OPÇÕES', 66, Craft.stamped, jitter: 1);
      }),
      slab(520, 310, 420, 130, 'c', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 14, cut: Cut.chamfer);
        paintShadow(c, p.at());
        paintMetal(c, p, metal: Metal.enamel, depth: 9, seed: 8, groove: true);
        text(c, s, 'DESISTIR', 62, Craft.engraved, color: const Color(0xFFF6E3BE));
      }),
      slab(60, 500, 880, 135, 'd', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 26);
        paintShadow(c, p.at(), lift: 8);
        paintMetal(c, p, metal: Metal.oldBrass, depth: 5, seed: 12);
        paintScrew(c, const Offset(34, 67), 12, turn: .7);
        paintScrew(c, Offset(s.width - 34, 67), 12, turn: 2);
        text(c, s, 'Beto  ·  sua vez', 66, Craft.engraved);
      }),
      slab(40, 700, 920, 305, 'e', (c, s) {
        paintPaper(c, Offset.zero & s, seed: 4, torn: {AxisDirection.right, AxisDirection.down});
        final l = Label('Serrote', Face.title(86));
        l.paint(c, const Offset(40, 26), Craft.letterpress);
        final b = Label('O próximo disparo causa dano dobrado, se o cartucho estiver cheio.', Face.body(36), maxWidth: 600, maxLines: 3);
        b.paint(c, const Offset(42, 128), Craft.letterpress);
        text(c, s, 'USADO', 90, Craft.rubber, dy: 60);
      }),
      slab(40, 1070, 440, 600, 'f', (c, s) => paintPaper(c, Offset.zero & s, seed: 9, foldsX: [.5], foldsY: [.33, .66], ring: const Offset(300, 430))),
      slab(520, 1070, 440, 600, 'g', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 22, cut: Cut.chamfer);
        paintShadow(c, p.at(), lift: 24);
        paintWood(c, p, seed: 2, planks: 4, pale: .8);
        text(c, s, 'PAUSA', 120, Craft.burnt);
      }),
      slab(120, 1750, 260, 260, 'h', (c, s) {
        paintWax(c, s.center(Offset.zero), 120);
        text(c, s, 'III', 104, Craft.embossed);
      }),
      slab(520, 1750, 400, 260, 'i', (c, s) {
        final p = PlateShape(Offset.zero & s, corner: 20, cut: Cut.round);
        paintShadow(c, p.at());
        paintMetal(c, p, metal: Metal.lead, depth: 10, seed: 15, groove: false);
        text(c, s, 'Chumbo', 100, Craft.stamped, jitter: 1.2);
      }),
    ]))));
    await tester.pump();
    await snap(tester, 'bench_materials');
  });
}
