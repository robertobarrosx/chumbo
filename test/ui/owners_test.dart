import 'dart:typed_data';

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/letters/owners_plate.dart';
import 'package:chumbo/ui/letters/owners_sign.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The bar has owners: their plate on the ring of the table and their sign on
/// the cover.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}
  testWidgets('plate: proof', (tester) async {
    for (final (i, (a, b, gun)) in const [('Ana', 'Beto', null), (longA, longB, null), ('Brasa', 'Cinza', .0), ('Jô', 'Li', null), ('João', 'Conceição', null), ('Íris', 'Zé', null)].indexed) {
      await prepare(tester);
      await loadTable(tester);
      await show(tester, TableScene(key: UniqueKey(), gun: gun, candles: 3, shared: [Positioned.fill(child: OwnersPlate(text: Rotulo.casaDe(a, b)))]));
      await settle(tester, 100);
      expect(tester.takeException(), isNull);
      await snap(tester, 'v7_owners_${i + 1}');
    }
  });

  testWidgets('plate: how it falls', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, TableScene(shared: [Positioned.fill(child: OwnersArrival(text: Rotulo.casaDe('Ana', 'Beto')))]));
    var at = 0;
    for (final ms in const [240, 380, 700, 1000, 1700]) {
      await tester.pump(Duration(milliseconds: ms - at));
      at = ms;
      await snap(tester, 'v7_owners_fall_$ms');
    }
  });

  testWidgets('plate: every pair can read its names', (tester) async {
    await prepare(tester);
    for (final (a, b) in const [('Ana', 'Beto'), (longA, longB), (longB, longA), ('Washington', 'Wellington'), ('Guilhermin', 'Wanderleia'), ('Conceição', 'João'), ('Ângela', 'Joaquim'), ('J', 'Ç'), ('Zé D\'Água', 'Ana-Lúcia')]) {
      final size = OwnersPlate.lettering(Rotulo.casaDe(a, b));
      // ignore: avoid_print
      print('${size.toStringAsFixed(1)}  $a, $b');
      expect(size, greaterThan(onTable - .4), reason: '$a, $b');
    }
  });

  testWidgets('plate: contrast, whole shadow inside its picture, no touch swallowed', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    var touched = 0;
    final text = Rotulo.casaDe(longA, longB);
    await show(tester, TableScene(gun: null, shared: [Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => touched++)), Positioned.fill(child: OwnersPlate(text: text))]));
    await settle(tester, 100);
    final k = tester.view.physicalSize.width / tester.view.devicePixelRatio / 1000, top = (tester.view.physicalSize.height / tester.view.devicePixelRatio - 2222 * k) / 2;
    final shot = await pixels(tester);
    for (final r in const [Rect.fromLTRB(420, 1500, 580, 1545), Rect.fromLTRB(420, 677, 580, 722)]) {
      expect(shot.contrast(Rect.fromLTRB(r.left * k, r.top * k + top, r.right * k, r.bottom * k + top), pale: true), greaterThan(4.5));
    }
    await tester.tapAt(Offset(500 * k, 1525 * k + top));
    expect(touched, 1);

    final image = OwnersPlate.image(text, 1);
    final raw = (await tester.runAsync(() async => Uint8List.sublistView((await image.toByteData())!)))!, w = image.width, h = image.height;
    for (var x = 0; x < w; x++) {
      expect(raw[x * 4 + 3], lessThan(3));
      expect(raw[((h - 1) * w + x) * 4 + 3], lessThan(3));
    }
    for (var y = 0; y < h; y++) {
      expect(raw[y * w * 4 + 3], lessThan(3));
      expect(raw[(y * w + w - 1) * 4 + 3], lessThan(3));
    }
  });

  testWidgets('plate: against the house, the motto of the ring and not a trophy', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    const text = Rotulo.osDoisOuNinguem;
    expect(OwnersPlate.lettering(text), greaterThan(onTable));
    await show(tester, TableScene(gun: null, candles: 3, shared: [Positioned.fill(child: OwnersPlate(text: text))]));
    await settle(tester, 100);
    await snap(tester, 'v8_motto');
    final k = tester.view.physicalSize.width / tester.view.devicePixelRatio / 1000, top = (tester.view.physicalSize.height / tester.view.devicePixelRatio - 2222 * k) / 2;
    Rect seen(Rect r) => Rect.fromLTRB(r.left * k, r.top * k + top, r.right * k, r.bottom * k + top);
    final shot = await pixels(tester), dark = [for (final r in const [Rect.fromLTRB(430, 1500, 570, 1545), Rect.fromLTRB(430, 677, 570, 722)]) shot.contrast(seen(r))];
    // ignore: avoid_print
    print('motto: ${dark.map((d) => d.toStringAsFixed(1))} to 1, letters of ${OwnersPlate.lettering(text).toStringAsFixed(1)}');
    expect(dark, everyElement(greaterThan(4.5)));

    // Nobody's lamp runs along it, as along the names of the owners.
    Future<int> glow(String text) async {
      await show(tester, TableScene(key: UniqueKey(), gun: null, shared: [Positioned.fill(child: OwnersArrival(text: text))]));
      await settle(tester, 1770);
      final lit = (await pixels(tester)).brightest(seen(const Rect.fromLTRB(430, 1500, 570, 1545)));
      await settle(tester, 700);
      return lit - (await pixels(tester)).brightest(seen(const Rect.fromLTRB(430, 1500, 570, 1545)));
    }

    expect(await glow(text), 0);
    expect(await glow(Rotulo.casaDe('Ana', 'Beto')), greaterThan(0));
  });

  testWidgets('plate: falls, is screwed down and stays', (tester) async {
    await prepare(tester);
    final text = Rotulo.casaDe('Ana', 'Beto'), said = <String>[];
    UiSounds.onCue = (cue, _) => said.add(cue.name);
    addTearDown(() => UiSounds.onCue = null);
    Widget table(Widget plate) => TableScene(gun: null, shared: [Positioned.fill(child: plate)]);
    await show(tester, table(OwnersPlate(text: text)));
    await settle(tester, 100);
    final rest = await pixels(tester);

    await show(tester, table(OwnersArrival(text: text, onLand: () => said.add('land'), onDone: () => said.add('done'))));
    expect(find.semantics.byLabel(text), findsOne);
    await settle(tester, 350);
    expect(said, isEmpty);
    await settle(tester, 100);
    expect(said, ['stamp', 'land']);
    await settle(tester, 2000);
    expect(said, ['stamp', 'land', 'boltOn', 'boltOn', 'done']);
    final there = await pixels(tester);
    expect(there.rgba, rest.rgba);
  });

  testWidgets('sign: takes the place of the motto, drops once and swings when poked', (tester) async {
    await prepare(tester);
    final said = <String>[], played = <String>[];
    UiSounds.onCue = (cue, _) => said.add(cue.name);
    addTearDown(() => UiSounds.onCue = null);
    Widget cover(List<String>? owners) => TitleScreen(owners: owners, onPlay: () => played.add('play'), onHowTo: nop, onOptions: nop, onLedger: nop);
    await show(tester, cover(null));
    await settle(tester, 1600);
    expect(find.semantics.byLabel(Rotulo.casaDe('Ana', 'Beto')), findsNothing);
    final motto = find.semantics.byLabel(Rotulo.lema);
    expect(motto, findsOne);

    await show(tester, cover(const ['Ana', 'Beto']));
    await settle(tester, 1600);
    expect(motto, findsNothing);
    expect(find.semantics.byLabel(Rotulo.casaDe('Ana', 'Beto')), findsOne);
    expect(said.where((c) => c == 'chain').length, 1);
    await settle(tester, 4000);
    expect(tester.binding.transientCallbackCount, lessThanOrEqualTo(3), reason: 'the sign hangs still');

    double lean() => tester.renderObject<RenderBox>(find.descendant(of: find.byType(OwnersSign), matching: find.byType(GestureDetector))).getTransformTo(null).entry(1, 0);
    expect(lean(), moreOrLessEquals(0, epsilon: 1e-4));
    await tester.tap(find.byType(OwnersSign));
    await settle(tester, 200);
    expect(lean().abs(), greaterThan(.004));
    expect(said.where((c) => c == 'chain').length, 2);
    expect(played, isEmpty);
  });

  testWidgets('sign: the longest names are still read from across the table', (tester) async {
    await prepare(tester);
    await type.table(tester, OwnersSign.size, OwnersSign(text: Rotulo.casaDe(longA, longB)));
    expect(type.under(toAct), isEmpty);
    await type.table(tester, OwnersSign.size, OwnersSign(text: Rotulo.casaDe('Washington', 'Wellington')));
    expect(type.under(toAct), isEmpty);
  });
}
