import 'dart:io';
import 'dart:ui' as ui;

import 'package:chumbo/app/options.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/hud/round_banner.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void nop() {}

void main() {
  testWidgets('seats: the table before the match', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    Widget seats(String key, GameMode m, List<String> names) => Hero3(
      reading: true,
      child: SeatsScreen(key: ValueKey(key), names: names, mode: m, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
    );
    await show(tester, seats('a', GameMode.bluff, ['Brasa', 'Cinza']));
    await settle(tester, 1800);
    await snap(tester, 'seats_1');
    // Picking up the far plate, with the keyboard on screen.
    await tester.tapAt(const Offset(200, 30));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await snap(tester, 'seats_lift');
    await show(tester, seats('a', GameMode.bluff, ['Brasa', 'Cinza']), keyboard: const EdgeInsets.only(bottom: 330));
    await settle(tester, 800);
    await snap(tester, 'seats_typing');
    tester.view.physicalSize = short;
    await show(tester, seats('b', GameMode.wager, ['Wanderleia', 'Maximilian']));
    await settle(tester, 1800);
    await snap(tester, 'seats_short');
    expect(tester.takeException(), isNull);
  });

  testWidgets('options: the switchboard', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(reading: true, child: OptionsScreen(value: const OptionsData(music: false, shake: false, leftHanded: [false, true]), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
    await settle(tester, 1800);
    await snap(tester, 'options_1');
    await show(tester, Hero3(reading: true, child: OptionsScreen(value: const OptionsData(byLuck: true), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
    await settle(tester, 900);
    await snap(tester, 'options_2');
    tester.view.physicalSize = short;
    await show(tester, Hero3(reading: true, child: OptionsScreen(key: const ValueKey('s'), value: const OptionsData(byLuck: true), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
    await settle(tester, 1800);
    // Beside the title: the room at rest, and no board to be read once they go up.
    const beside = Rect.fromLTWH(250, 4, 106, 50);
    final rest = (await pixels(tester)).brightest(beside);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await settle(tester, 900);
    expect((await pixels(tester)).brightest(beside), inInclusiveRange(0, 24), reason: 'at rest it was $rest');
    await snap(tester, 'options_short');
    expect(tester.takeException(), isNull);
  });

  testWidgets('how to play: every page', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    final sprites = <Item, ui.Image>{};
    await tester.runAsync(() async {
      for (final i in Item.values) {
        final codec = await ui.instantiateImageCodec(await File('assets/img/item_${i.name}.webp').readAsBytes());
        sprites[i] = (await codec.getNextFrame()).image;
      }
    });
    await show(tester, Hero3(reading: true, child: HowToScreen(onBack: nop, sprite: (i) => sprites[i]!)));
    await settle(tester, 1500);
    final belt = find.byType(Belt);
    for (var i = 0; i < 7; i++) {
      if (i > 0) {
        final box = tester.getRect(belt), step = box.width / (7 * 88 + 60) * 88;
        await tester.tapAt(Offset(box.left + box.width / 2 + (i - 3) * step, box.center.dy));
        await settle(tester, 1500);
      }
      await snap(tester, 'howto_${i + 1}');
    }
    // The two pages about items, where the paper is shortest.
    tester.view.physicalSize = short;
    for (final page in [6, 3]) {
      await tester.pump();
      final box = tester.getRect(belt), step = box.width / (7 * 88 + 60) * 88;
      await tester.tapAt(Offset(box.left + box.width / 2 + (page - 3) * step, box.center.dy));
      await settle(tester, 1500);
      await snap(tester, 'howto_short_${page + 1}');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('how to play: what the letters add', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    final sprites = <Item, ui.Image>{for (final i in Item.values) i: (await picture(tester, 'item_${i.name}'))!};
    LetterArt.seal = await picture(tester, 'seal');
    addTearDown(() => LetterArt.seal = null);
    for (final (name, size) in const [('howto_gift', phone), ('howto_gift_short', short)]) {
      tester.view.physicalSize = size;
      await show(tester, Hero3(reading: true, child: HowToScreen(key: UniqueKey(), onBack: nop, sprite: (i) => sprites[i]!, gifts: Gift.values.toSet())));
      await settle(tester, 1500);
      for (final page in const [7, 8, 9]) {
        await tester.tap(find.bySemanticsLabel('$page'));
        await settle(tester, 1500);
        await snap(tester, '${name}_$page');
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('round: chalk on slate', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    List<Widget> seat(int round, int me, int it, bool last) => [
      Positioned(left: 60, top: 2080, width: 880, height: 135, child: SeatPlate(name: 'Brasa', mood: SeatMood.waiting, state: '$me a $it')),
      Positioned(left: RoundBanner.origin.dx, top: RoundBanner.origin.dy, child: RoundBanner(round: round, myWins: me, rivalWins: it, last: last)),
    ];
    await show(tester, TableScene(mine: seat(3, 1, 1, true), rival: seat(1, 0, 0, false)));
    await settle(tester, 900);
    await snap(tester, 'round');
    expect(tester.takeException(), isNull);
  });
}
