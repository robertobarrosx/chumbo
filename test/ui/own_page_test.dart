import 'dart:convert';

import 'package:chumbo/content/carta_de_voces.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'drawer_test.dart' show Shelf, ShelfState, drawer;
import 'kit.dart';
import 'leaf_calendar_test.dart' show loadLeaf;
import 'ledger_back_test.dart' show book, pairOf;
import 'own_drawer_test.dart' show read, sealed;
import 'screen_ledger_test.dart' show page;
import 'type_kit.dart';

/// Whoever tears out a page tears out what is in the drawer of it, and is told so before.
void main() {
  final type = TypeAudit()..listen();
  final plain = page((name: 'Ana', wins: {'classic': 4, 'quick': 2}, best: 4, draw: 231), (name: 'Beto', wins: {'classic': 3}, best: 2, draw: 287), streak: 2);

  testWidgets('they go along', (tester) async {
    await prepare(tester, sharp: false);
    final l = drawer(4, after: 1, own: sealed, kept: read), shelf = GlobalKey<ShelfState>();
    await show(tester, Shelf(l, key: shelf));
    await settle(tester, 1200);
    final tear = find.bySemanticsLabel('${Rotulo.apagarPagina}. ${CartaDeVoces.vaiJunto}');
    expect(tear, findsOneWidget);
    Offset thumb() => tester.getRect(tear).centerRight - const Offset(16, 0);
    // Letting go in time tears nothing.
    final early = await tester.startGesture(thumb());
    await settle(tester, 500);
    await early.up();
    await settle(tester, 900);
    expect(l.page('Brasa', 'Cinza')!.own, isNotNull);
    final hand = await tester.startGesture(thumb());
    await settle(tester, 3400);
    await hand.up();
    await settle(tester, 1200);
    expect(l.page('Brasa', 'Cinza'), isNull);
    // Nothing of it is left, neither in the save nor in the drawer that is open now: it is that
    // of the next pair.
    expect(jsonEncode(l.toJson()), isNot(anyOf(contains('Volta logo'), contains('Obrigada por ficar'))));
    await tester.tap(find.byType(DrawerFront));
    await settle(tester, 1000);
    expect(tester.widget<DrawerInside>(find.byType(DrawerInside)).ours!.names, ['Zé', 'Jú']);
    expect(find.bySemanticsLabel(CartaDeVoces.folha), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Brasa e Cinza|cartas? de vocês')), findsNothing);
  });

  testWidgets('its foot says that the letters go along: previews', (tester) async {
    for (final (size, dpr, tag) in const [(Size(407, 904), 2.4, ''), (Size(320, 568), 2.7, '_short'), (Size(800, 1280), 1.2, '_wide')]) {
      await prepare(tester, physical: size * dpr, dpr: dpr);
      await loadHero(tester);
      await loadLeaf(tester);
      for (final (name, p) in [('leaves', {...pairOf(), 'own': sealed}), ('plain', {...plain, 'kept': read}), ('without', plain)]) {
        await show(tester, Hero3(reading: true, child: book(p)));
        await settle(tester, 2600);
        await snap(tester, 'v10_page_$name$tag');
        expect(tester.takeException(), isNull);
        expect(type.under(onTable), everyElement(endsWith(Rotulo.jogo)), reason: '$name$tag');
        final tear = find.bySemanticsLabel(name == 'without' ? Rotulo.apagarPagina : '${Rotulo.apagarPagina}. ${CartaDeVoces.vaiJunto}');
        expect(tear, findsOneWidget);
        if (name == 'without') continue;
        // The two red lines beside the thumb.
        final r = tester.getRect(tear), k = r.height / 116, shot = await pixels(tester);
        final firm = shot.contrast(Rect.fromLTRB(r.right - 520 * k, r.center.dy - 12 * k, r.right - 114 * k, r.center.dy + 64 * k));
        debugPrint('$name$tag ${firm.toStringAsFixed(1)}');
        expect(firm, greaterThanOrEqualTo(4.5), reason: '$name$tag');
      }
    }
  });
}
