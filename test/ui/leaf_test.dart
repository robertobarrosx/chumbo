import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/well_view.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:chumbo/ui/leaf.dart';
import 'package:chumbo/ui/letters/envelope.dart' show LetterArt;
import 'package:chumbo/ui/letters/waiting_letter.dart';
import 'package:chumbo/ui/screens/cellar_mouth.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The calendar on the wall, one leaf a day: the leaf itself, its tip on the cover, the
/// block on the mouth of the stairs, and the card on the table.
void main() {
  final type = TypeAudit()..listen();
  const today = Day(2026, 12, 28), stopped = DayMark(today, steps: 4), dawn = DayMark(today, steps: 8);
  const sizes = [('phone', phone), ('short', short), ('tall', tall)];
  void nop() {}

  /// The sounds that have a name of their own.
  List<String> hear() {
    final heard = <String>[];
    UiSounds.onSound = (s, _) => heard.add(s);
    addTearDown(() => UiSounds.onSound = null);
    return heard;
  }

  /// What it is made of on a phone, as the game has it.
  Future<LeafArt> real(WidgetTester tester) async => (pad: await picture(tester, 'leaf_pad'), page: await picture(tester, 'leaf_page'));

  // ------------------------------------------------------------- the leaf

  test('the moon is the one up there', () {
    // The sun goes dark at a new moon and the moon at a full one, and everybody saw it.
    for (final day in const [Day(2017, 8, 21), Day(2024, 4, 8), Day(2026, 8, 12), Day(2027, 8, 2)]) {
      expect(Moon.on(day + -1).round, greaterThan(345), reason: '$day');
      expect(Moon.on(day).round, lessThan(15), reason: '$day');
      expect(Rotulo.luas[Moon.on(day).phase], 'Lua nova');
    }
    for (final day in const [Day(2018, 7, 27), Day(2022, 5, 16), Day(2025, 3, 14), Day(2026, 3, 3)]) {
      expect(Moon.on(day + -1).round, lessThan(180), reason: '$day');
      expect(Moon.on(day).round, inInclusiveRange(180, 195), reason: '$day');
      expect(Rotulo.luas[Moon.on(day).phase], 'Lua cheia');
      expect(Moon.on(day).lit, greaterThan(.98));
    }
    // A C while it grows, as it is seen from Brazil, and the other half on its way out.
    expect(const Moon(80).face(Offset.zero, 10).getBounds().right, lessThan(3));
    expect(const Moon(280).face(Offset.zero, 10).getBounds().left, greaterThan(-3));
    expect((const Moon(80).phase, const Moon(280).phase), (1, 3));
    // Every day it moves on, twelve degrees more or less, whatever the year.
    for (var i = 0; i < 4000; i++) {
      final day = const Day(2026, 1, 1) + i, step = (Moon.on(day + 1).round - Moon.on(day).round) % 360;
      expect(step, inInclusiveRange(10.5, 16), reason: '$day');
    }
  });

  testWidgets('the press: every weekday, month and number can be read', (tester) async {
    await prepare(tester, physical: const Size(2200, 1500), dpr: 1);
    final art = await real(tester);
    const days = [today, Day(2026, 12, 25), Day(2027, 1, 1), Day(2026, 5, 13), Day(2026, 3, 1), Day(2026, 8, 12), Day(2026, 9, 22)];
    await show(
      tester,
      CustomPaint(
        size: const Size(2200, 1500),
        painter: _Sheet((c) {
          for (final (i, day) in days.indexed) {
            for (final (y, w) in const [(60.0, 206.0), (380.0, 193.0)]) {
              final r = Rect.fromLTWH(60 + i * 300, y, w, w * leafTall);
              paintPaper(c, r, seed: day.number % 97, age: .35, thickness: 2);
              printLeaf(c, r, day);
            }
          }
          paintTornLeaf(c, const Rect.fromLTWH(60, 680, 560, 560 * leafTall), days.first, art: art);
          for (var i = 0; i < 30; i++) {
            paintMoon(c, Offset(760 + i % 10 * 140, 850 + i ~/ 10 * 180), 56, Moon(i * 12));
          }
        }),
      ),
    );
    await tester.pump();
    await snap(tester, 'v9_press');
    // A year and a bit of them, as small as they are ever printed.
    await show(
      tester,
      CustomPaint(
        size: const Size(400, 400),
        painter: _Sheet((c) {
          for (var i = 0; i < 380; i += 3) {
            printLeaf(c, const Rect.fromLTWH(0, 0, 193, 193 * leafTall), today + i, foot: i.isEven ? null : Rotulo.amanha.toUpperCase());
          }
        }),
      ),
    );
    await tester.pump();
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the block, from hanging there to gone', (tester) async {
    await prepare(tester, physical: const Size(2470, 1700), dpr: 1);
    // The real one, and the one that is painted while there is no picture of it.
    for (final (name, art) in [('v9_block', await real(tester)), ('v9_block_painted', null)]) {
      Widget pad(double x, double y, double w, {Day day = today, double off = 0, bool chosen = false, DayMark? torn}) => Positioned(
        left: x,
        top: y,
        width: w,
        height: w * LeafPad.tall,
        child: LeafPad(day: day, chosen: chosen, torn: torn, off: AlwaysStoppedAnimation(off), art: art, onTap: nop),
      );
      await show(
        tester,
        Room(
          key: UniqueKey(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              pad(70, 60, 220),
              pad(370, 60, 220, chosen: true),
              pad(670, 60, 220, chosen: true, off: .5),
              pad(970, 60, 220, chosen: true, off: 1),
              pad(1270, 60, 220, chosen: true, off: 1.25),
              pad(1570, 60, 220, torn: stopped),
              pad(1870, 60, 220, torn: dawn),
              pad(2170, 60, 220, day: const Day(2026, 12, 25)),
              pad(90, 640, 480),
              pad(670, 640, 480, chosen: true),
              pad(1250, 640, 480, chosen: true, off: .9),
              pad(1790, 640, 460, torn: stopped),
            ],
          ),
        ),
      );
      await settle(tester, 1500);
      await snap(tester, name);
      expect(tester.takeException(), isNull);
      expect(type.under(onTable), isEmpty);

      // What is written on the smallest ones, against its own paper.
      final shot = await pixels(tester);
      Rect on(double x, double left, double top, double right, double bottom) => Rect.fromLTRB(x + left * 220, 60 + top * 220, x + right * 220, 60 + bottom * 220);
      // Of a number this fat there is more ink than paper, and the calm half is the ink.
      for (final (what, area, pale) in [
        ('the weekday', on(70, .07, .215, .93, .42), true),
        ('the day', on(70, .1, .47, .9, .98), true),
        ('the month', on(70, .16, 1.05, .55, 1.2), false),
        ('tomorrow, once it is torn', on(1570, .06, 1.02, .94, 1.26), false),
        ('its number', on(1570, .1, .5, .9, .98), true),
        ('Christmas', on(2170, .1, .47, .9, .98), true),
        ('its month', on(2170, .16, 1.05, .55, 1.2), false),
      ]) {
        expect(shot.contrast(area, pale: pale), greaterThan(4.5), reason: '$what in $name');
      }
    }
  });

  testWidgets('the card on the table: the date and the rule, whatever the day', (tester) async {
    await prepare(tester, physical: const Size(2000, 1200), dpr: 1);
    final art = await real(tester);
    const days = [today, Day(2026, 12, 25), Day(2027, 2, 21), Day(2026, 11, 20), Day(2027, 9, 7), Day(2027, 1, 1)];
    await show(tester, Room(child: Stack(children: [for (final (i, day) in days.indexed) Positioned(left: 40 + i % 2 * 980, top: 40 + i ~/ 2 * 390, child: LeafCard(day: day, art: art))])));
    await settle(tester, 1500);
    await snap(tester, 'v9_leaf_card');
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(Rotulo.folhaFalada(today)), findsOneWidget);
    final shot = await pixels(tester);
    for (final (what, area) in const [('weekday', Rect.fromLTRB(350, 60, 630, 112)), ('name', Rect.fromLTRB(670, 60, 920, 104)), ('date', Rect.fromLTRB(350, 128, 920, 210)), ('rule', Rect.fromLTRB(350, 226, 800, 318))]) {
      expect(shot.contrast(area, pale: true), greaterThan(4.5), reason: what);
    }
    expect(type.under(onTable), isEmpty);
    // The holidays of a year, and the months with the longest names.
    for (final day in const [Day(2027, 2, 9), Day(2027, 3, 26), Day(2027, 3, 28), Day(2027, 4, 21), Day(2027, 5, 1), Day(2027, 10, 12), Day(2027, 11, 2), Day(2027, 11, 15), Day(2027, 9, 28), Day(2027, 2, 28), Day(2028, 2, 29)]) {
      await type.table(tester, StepCard.size, LeafCard(day: day), 600);
      expect(type.under(onTable), isEmpty, reason: '$day');
    }
  });

  // ------------------------------------------------------------- the cover

  /// Sixty-four letters, the longest that the table ever says at the door.
  const long = 'Wanderleia, a última conta desta mesa ainda está bem atravessada.';
  Widget cover({Day? leaf = today, DayMark? torn, int? wait, LeafArt? art, bool letter = false, String? pending = long, bool ofLeaf = false, VoidCallback? onPaper, VoidCallback? onLeaf, VoidCallback? onPlay, List<String>? owners}) =>
      TitleScreen(key: UniqueKey(), logo: heroLogo, pending: pending, ofLeaf: ofLeaf, onPaper: onPaper, letter: letter, leaf: leaf, torn: torn, leafIn: wait, leafArt: art, onLeaf: onLeaf ?? nop, owners: owners, onPlay: onPlay ?? nop, onHowTo: nop, onOptions: nop, onLedger: nop);

  testWidgets('the tip on the cover: how it looks', (tester) async {
    for (final (name, size) in sizes) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      final art = await real(tester);
      LetterArt.seal = await picture(tester, 'seal');
      LetterArt.envelope = await picture(tester, 'env');
      LetterArt.pencil = await picture(tester, 'pencil_stub');
      addTearDown(() => LetterArt.envelope = LetterArt.seal = LetterArt.pencil = null);
      final papers = falas[Fala.aberturaPapel]!;
      for (final (look, it) in [
        ('', cover(art: art, ofLeaf: true, pending: 'A folha de hoje está inteira. Eu não alcanço.')),
        ('_usual', cover(art: art, pending: falas[Fala.abertura]!.first)),
        for (final (i, says) in papers.indexed) if (i == 0 || size == phone) ('_paper$i', cover(art: art, onPaper: nop, pending: says)),
        ('_paper_alone', cover(leaf: null, onPaper: nop, pending: papers.last)),
        ('_long_leaf', cover(art: art, ofLeaf: true, owners: const [longA, longB])),
        ('_shut', cover(art: art, letter: true, wait: 2, pending: falas[Fala.aberturaLacre]!.last)),
        ('_long', cover(art: art, owners: const [longA, longB])),
        ('_alone', cover(art: art, pending: null)),
        ('_torn', cover(art: art, ofLeaf: true, torn: const DayMark(today, steps: 4), pending: falas[Fala.aberturaAmanha]!.first)),
        ('_torn_letter', cover(art: art, torn: const DayMark(today, steps: 8), letter: true, pending: 'Tem carta na mesa. Uma pessoa só não abre.')),
        ('_letter', cover(art: art, letter: true, owners: const [longA, longB], pending: 'Tem carta na mesa. Uma pessoa só não abre.')),
      ]) {
        await show(tester, Hero3(key: UniqueKey(), child: it));
        await settle(tester, 2600);
        await snap(tester, 'v9_title_$name$look');
        expect(tester.takeException(), isNull);
      }
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the tip on the cover: it leads to the stairs, and only the plate makes way for it', (tester) async {
    for (final (_, size) in sizes) {
      await prepare(tester, physical: size, sharp: false);
      var down = 0, played = 0;
      List<Rect> of(Type t) => [for (final e in find.byType(t).evaluate()) onScreen(e.renderObject! as RenderBox)];
      final unit = size.width / 3 / 1000;
      await show(tester, cover(leaf: null));
      await settle(tester);
      final before = of(StudButton), alone = of(PlateButton).single;
      // A little of it on either side, and still in the middle to the eye: the day is to be seen
      // whole on a low screen too.
      void rest() {
        expect(of(StudButton), before);
        final now = of(PlateButton).single;
        expect((now.top, now.bottom), (alone.top, alone.bottom), reason: 'at $size');
        expect((now.center.dx - alone.center.dx).abs() / unit, lessThanOrEqualTo(10), reason: 'at $size');
        expect((tester.getRect(find.byType(LeafPad)).right - now.left) / unit, lessThanOrEqualTo(24), reason: 'at $size');
      }

      await show(tester, cover(onLeaf: () => down++, onPlay: () => played++));
      await settle(tester);
      rest();

      // What there is to touch of it above the plate: a thumb fits on the block, and on the card.
      final plate = tester.getRect(find.byType(PlateButton)), block = tester.getRect(find.byType(LeafPad)), card = tester.getRect(find.byType(Pressable).first);
      for (final (what, r) in [('the block', block), ('the card', Rect.fromLTRB(block.right, card.top, card.right, card.bottom))]) {
        expect(r.width, greaterThanOrEqualTo(48), reason: '$what at $size');
        expect(plate.top - r.top, greaterThanOrEqualTo(48), reason: '$what at $size');
        await tester.tapAt(Offset(r.center.dx, (r.top + plate.top) / 2));
        await settle(tester, 300);
      }
      expect((down, played), (2, 0));
      await tester.tap(find.byType(PlateButton));
      await settle(tester, 300);
      expect((down, played), (2, 1));
      expect(find.bySemanticsLabel(RegExp('^${Rotulo.descidaDoDia} 28')), findsOneWidget);

      // Torn, tomorrow's hangs in its place, and the way down is the same: to how far they got.
      await show(tester, cover(torn: const DayMark(today, steps: 4), onLeaf: () => down++));
      await settle(tester);
      rest();
      await tester.tapAt(Offset(block.center.dx, (block.top + plate.top) / 2));
      await settle(tester, 300);
      expect(down, 3);
      expect(find.bySemanticsLabel(RegExp(RegExp.escape(Rotulo.amanhaTemOutra))), findsOneWidget);

      // The paper in the drawer: the strip leads to it, and the block still down the stairs.
      var drawer = 0;
      final says = falas[Fala.aberturaPapel]!.first;
      await show(tester, cover(pending: says, onPaper: () => drawer++, onLeaf: () => down++));
      await settle(tester);
      rest();
      for (final (x, want) in [(block.center.dx, (4, 0)), ((block.right + card.right) / 2, (4, 1)), (card.right - 40 * unit, (4, 2))]) {
        await tester.tapAt(Offset(x, (card.top + plate.top) / 2));
        await settle(tester, 300);
        expect((down, drawer), want, reason: 'at $size');
      }
      expect(find.bySemanticsLabel('${Rotulo.gaveta}. $says'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^${RegExp.escape(Rotulo.folhaFalada(today))}')), findsOneWidget);
      await show(tester, cover(leaf: null, pending: says, onPaper: () => drawer++));
      await settle(tester);
      await tester.tapAt(Offset(plate.center.dx, plate.top - 34 * unit));
      await settle(tester, 300);
      expect(drawer, 3, reason: 'at $size');

      // A letter has the word, and the block hangs next to it: whole, or with its seal on.
      for (final wait in const [null, 2, 0]) {
        await show(tester, cover(letter: true, wait: wait, onLeaf: () => down++, onPlay: () => played++));
        await settle(tester, 2600);
        rest();
        (down, played) = (0, 0);
        final paper = tester.getRect(find.byType(WaitingLetter)), pad = tester.getRect(find.byType(LeafPad)), k = size.width / 3 / 1000;
        expect(paper.left + 32 * k, greaterThan(pad.right - 8 * k), reason: 'the wax of the letter is clear of it at $size');
        expect(paper.right, lessThanOrEqualTo(size.width / 3));
        await tester.tapAt(Offset((pad.left + plate.left) / 2, (pad.top + plate.top) / 2));
        await settle(tester, 300);
        expect((down, played), (1, 0), reason: '$wait at $size');
        await tester.tapAt(Offset((pad.right + paper.right) / 2, (paper.top + plate.top) / 2));
        await settle(tester, 300);
        expect((down, played), (1, 1), reason: '$wait at $size');
        expect(find.bySemanticsLabel(wait == null ? RegExp('^${Rotulo.descidaDoDia}') : Rotulo.folhinhaLacrada(wait)), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the tip on the cover: it can be read by candlelight', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(child: cover(art: await real(tester), ofLeaf: true)));
    await settle(tester);
    final shot = await pixels(tester), block = tester.getRect(find.byType(LeafPad)), plate = tester.getRect(find.byType(PlateButton)), card = tester.getRect(find.byType(Pressable).first);
    expect(shot.contrast(Rect.fromLTRB(block.left + 8, block.top + block.width * .5, block.right - 8, plate.top - 4)), greaterThan(4.5), reason: 'the day');
    // The month and the moon, next to the plate and not under it.
    expect(shot.contrast(Rect.fromLTRB(block.left + 8, block.top + block.width * 1.02, plate.left - 2, block.top + block.width * 1.24)), greaterThan(4.5), reason: 'the month');
    expect(shot.contrast(Rect.fromLTRB(block.right + 8, card.top + 6, card.right - 12, plate.top - 4)), greaterThan(4.5), reason: 'the card');

    // With nothing over them, the words of the table; and next to the pencil.
    for (final (it, right) in [(cover(art: await real(tester)), 12.0), (cover(art: await real(tester), onPaper: nop, pending: falas[Fala.aberturaPapel]!.first), card.width * .36)]) {
      await show(tester, Hero3(key: UniqueKey(), child: it));
      await settle(tester);
      final alone = await pixels(tester);
      expect(alone.contrast(Rect.fromLTRB(block.right + 8, card.top + 6, card.right - right, plate.top - 4)), greaterThan(4.5), reason: 'what the table says');
    }

    // Tomorrow's has less of the light: it is not its turn yet. It is to be read all the same.
    await show(tester, Hero3(key: UniqueKey(), child: cover(art: await real(tester), ofLeaf: true, torn: const DayMark(today, steps: 4))));
    await settle(tester);
    final next = await pixels(tester);
    expect(next.contrast(Rect.fromLTRB(block.left + 8, block.top + block.width * .5, block.right - 8, plate.top - 4)), greaterThan(4.5), reason: 'the day after');
    expect(next.contrast(Rect.fromLTRB(block.right + 8, card.top + 6, card.right - 12, plate.top - 4)), greaterThan(4.5), reason: 'the card of the day after');

    // The string goes under the day, and the wax with it.
    await show(tester, Hero3(key: UniqueKey(), child: cover(art: await real(tester), letter: true, wait: 2)));
    await settle(tester, 2600);
    final shut = await pixels(tester);
    expect(shut.contrast(Rect.fromLTRB(block.left + 8, block.top + block.width * .5, block.right - 8, block.top + block.width * .95)), greaterThan(4.5), reason: 'the day behind the string');
  });

  // ------------------------------------------------------------- the stairs

  /// The seats of the house, for two people who can go down to [cellar] and are at [at].
  /// Remembers what they touch, as the shell does.
  Widget stairs({Day? leaf = today, LeafArt? art, DayMark? torn, bool chosen = false, Cellar at = Cellar.mirror, Cellar cellar = Cellar.mute, bool side = false, bool nail = false, List<Object>? log, List<String> names = const ['Brasa', 'Cinza']}) {
    var depth = at, up = chosen;
    return StatefulBuilder(
      key: UniqueKey(),
      builder: (context, set) => SeatsScreen(
        names: names,
        mode: GameMode.house,
        onName: (_, _) {},
        onShuffle: () => log?.add('shuffle'),
        onStart: () => log?.add('start'),
        onBack: nop,
        cellar: cellar,
        depth: depth,
        onDepth: (c) {
          log?.add(c);
          set(() => (depth, up) = (c, false));
        },
        leaf: leaf,
        leafArt: art,
        torn: torn,
        leafChosen: up,
        onHang: nail ? () => log?.add('hang') : null,
        onLeaf: (on) {
          log?.add(on);
          set(() => up = on);
        },
        sideBySide: side,
        well: (chosen, onTouch) => WellView(assets: GameAssets(), open: cellar, chosen: chosen, onChoose: onTouch),
      ),
    );
  }

  /// The middle of the candle of a step.
  Offset step(WidgetTester tester, Cellar c) {
    final r = tester.getRect(find.byType(WellView));
    return r.center + Offset.fromDirection((c.index + .5) * pi / 4 - pi / 2) * r.width / 2 * .62 * 394 / 456;
  }

  Iterable<T> all<T extends Widget>(WidgetTester tester) => tester.widgetList<T>(find.byType(T));

  testWidgets('the leaf on the stairs: how it looks', (tester) async {
    for (final (name, size) in sizes) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      final art = await real(tester);
      for (final (look, it, scale) in [
        ('wait', stairs(art: art, names: const [longA, longB]), 1.0),
        ('chosen', stairs(art: art, chosen: true), 1.0),
        ('torn', stairs(art: art, torn: stopped), 1.0),
        ('torn_nail', stairs(art: art, torn: stopped, nail: true), 1.0),
        ('torn_nail_large', stairs(art: art, torn: stopped, nail: true), 1.5),
        ('dawn', stairs(art: art, torn: dawn), 1.0),
        ('large', stairs(art: art, chosen: true), 1.5),
        ('side', stairs(art: art, chosen: true, side: true), 1.0),
      ]) {
        await show(tester, Hero3(key: UniqueKey(), reading: true, child: it), textScale: scale);
        await settle(tester, 2600);
        if (look.startsWith('torn') || look == 'dawn') {
          await tester.tap(find.byType(LeafPad).last);
          await settle(tester, 900);
        }
        await snap(tester, 'v9_seats_${name}_$look');
        expect(tester.takeException(), isNull);
      }
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the leaf on the stairs: one touch, and the whole way down is theirs', (tester) async {
    final heard = hear(), log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(at: Cellar.door, log: log));
    await settle(tester);
    expect(find.byType(LeafPad), findsNWidgets(2), reason: 'one for each person');
    expect(find.bySemanticsLabel('${Rotulo.folhaFalada(today)} Lua minguante.'), findsOneWidget, reason: 'and read out once');
    expect(find.byType(DayPlate), findsNothing);
    expect(find.bySemanticsLabel('SENTAR'), findsOneWidget);

    // Whoever sits on the other side may do it too.
    await tester.tap(find.byType(LeafPad).first);
    await settle(tester, 1500);
    expect(log, [true]);
    expect(heard, contains('leaf_lift'));
    expect(all<DayPlate>(tester).map((p) => (p.day, p.mark)), [(today, null), (today, null)], reason: 'both are told what it is');
    expect(find.byType(StepPlate), findsNothing);
    expect(tester.widget<CellarMouth>(find.byType(CellarMouth)).all, isTrue);
    expect(find.bySemanticsLabel(Rotulo.descer), findsOneWidget);

    // Touched again it gives a little, and holds: it wants to be pulled.
    await tester.tap(find.byType(LeafPad).last);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 48));
    expect(all<LeafPad>(tester).last.off.value, inExclusiveRange(.1, .9));
    await settle(tester, 1200);
    expect(all<LeafPad>(tester).last.off.value, closeTo(0, .005));

    // A shut step only answers, and the leaf is still theirs.
    log.clear();
    await tester.tapAt(step(tester, Cellar.bottom));
    await settle(tester, 900);
    expect(all<StepPlate>(tester).map((p) => p.step), [Cellar.bottom, Cellar.bottom]);
    await settle(tester, 3200);
    expect(find.byType(DayPlate), findsNWidgets(2));
    expect(log, isEmpty);

    // Any open step takes them back to the cellar, the one they came from as well.
    await tester.tapAt(step(tester, Cellar.door));
    await settle(tester, 1200);
    expect(log, [Cellar.door]);
    expect(all<StepPlate>(tester).map((p) => p.step), [Cellar.door, Cellar.door]);
    expect(tester.widget<CellarMouth>(find.byType(CellarMouth)).all, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the leaf on the stairs: it is there to be torn', (tester) async {
    final heard = hear(), log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(log: log));
    await settle(tester);
    final near = find.byType(LeafPad).last, far = find.byType(LeafPad).first, high = tester.getRect(near).height;
    double off() => tester.widget<LeafPad>(near).off.value;

    // The first pull only chooses it, however long it is: it would take both of them down.
    await tester.timedDrag(near, Offset(0, high * 2), const Duration(milliseconds: 300));
    await settle(tester, 1200);
    expect(log, [true]);
    expect(off(), closeTo(0, .005));
    expect(heard, isNot(contains('leaf_tear')));

    // From then on it goes with the finger, on both blocks, and goes back if they think twice.
    final hand = await tester.startGesture(tester.getCenter(near));
    await hand.moveBy(Offset(0, high * .2));
    await hand.moveBy(Offset(0, high * .3));
    await tester.pump();
    expect(off(), inExclusiveRange(.2, .95));
    expect(tester.widget<LeafPad>(far).off, same(tester.widget<LeafPad>(near).off));
    await hand.up();
    await settle(tester, 1200);
    expect(off(), closeTo(0, .005));
    expect(log, [true]);

    // Upwards is nothing for one and down for the other, who sits at the far end.
    await tester.timedDrag(near, Offset(0, -high), const Duration(milliseconds: 200));
    await settle(tester, 600);
    expect(log, [true]);
    await tester.timedDrag(far, Offset(0, -high), const Duration(milliseconds: 300));
    expect(heard.where((s) => s == 'leaf_tear'), hasLength(1));
    await settle(tester, 900);
    expect(off(), 2, reason: 'and it is gone');
    expect(log, [true, 'start']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the leaf on the stairs: two people at once go down once', (tester) async {
    final heard = hear(), log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(chosen: true, log: log));
    await settle(tester);
    // One of them has a finger on the button already when the other one tears the leaf. The
    // lights are going down by the time it is lifted, and that finger still counts.
    final thumb = await tester.startGesture(tester.getCenter(find.bySemanticsLabel(Rotulo.descer)));
    await tester.pump(const Duration(milliseconds: 16));
    final far = find.byType(LeafPad).first;
    await tester.timedDrag(far, Offset(0, -tester.getRect(far).height), const Duration(milliseconds: 200));
    await thumb.up();
    await settle(tester, 900);
    expect(log, ['start']);
    expect(heard.where((s) => s == 'leaf_tear'), hasLength(1));
    expect(all<LeafPad>(tester).last.off.value, 2);
  });

  testWidgets('the leaf on the stairs: all of it is painted before the lights go up', (tester) async {
    await prepare(tester, sharp: false);
    final art = await real(tester), late = <String>{};
    var when = 'on the way in';
    addTearDown(() => Bakery.onPaint = null);
    await show(tester, stairs(art: art, at: Cellar.door));
    // The shell keeps a place in the dark for its first three frames.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    Bakery.onPaint = (key, _) {
      if ('$key'.contains('leaf')) late.add('$key $when');
    };
    await settle(tester);
    when = 'at the first touch';
    await tester.tap(find.byType(LeafPad).last);
    await settle(tester, 1200);
    when = 'under the finger';
    final hand = await tester.startGesture(tester.getCenter(find.byType(LeafPad).last));
    for (var i = 0; i < 40; i++) {
      await hand.moveBy(const Offset(0, 4));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester, 900);
    expect(all<LeafPad>(tester).last.off.value, 2);
    expect(late, isEmpty, reason: late.join('\n'));
  });

  testWidgets('the leaf on the stairs: the button tears it too, and only when it is chosen', (tester) async {
    final heard = hear(), log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(chosen: true, log: log));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(Rotulo.descer));
    await tester.pump();
    expect(heard, contains('leaf_tear'));
    for (var i = 0; i < 22; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(log, isEmpty, reason: 'there is one a day, and it comes off in the light');
    expect(all<LeafPad>(tester).last.off.value, greaterThan(1), reason: 'on its way down');
    await tester.pump(const Duration(milliseconds: 40));
    expect(log, ['start']);
    await settle(tester, 900);
    expect(all<LeafPad>(tester).last.off.value, 2);

    // Whoever leaves the place as it comes off does not go down to the table later.
    await show(tester, stairs(chosen: true, log: log));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(Rotulo.descer));
    await tester.pump(const Duration(milliseconds: 100));
    await show(tester, const SizedBox());
    await settle(tester, 900);
    expect(log, ['start']);

    heard.clear();
    await show(tester, stairs(log: log));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(Rotulo.descer));
    await settle(tester, 900);
    expect(log, ['start', 'start']);
    expect(heard, isNot(contains('leaf_tear')));
    expect(all<LeafPad>(tester).last.off.value, 0);
  });

  testWidgets('the leaf on the stairs: while it comes off, no other finger sits them down to something else', (tester) async {
    final log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(chosen: true, log: log));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(Rotulo.descer));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final off = all<LeafPad>(tester).last.off.value;
    await tester.tapAt(step(tester, Cellar.values[1]));
    await tester.tap(find.byType(LeafPad).last);
    await tester.tap(find.bySemanticsLabel(Rotulo.sortearNomes));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(all<LeafPad>(tester).last.off.value, greaterThan(off), reason: 'it does not go back on the block');
    await settle(tester, 900);
    expect(log, ['start']);
  });

  testWidgets('the leaf on the stairs: once torn, how far they got, and tomorrow', (tester) async {
    final log = <Object>[];
    await prepare(tester, sharp: false);
    for (final mark in const [stopped, dawn]) {
      // Even if the shell still has it for chosen: the names may be those of another pair now.
      await show(tester, stairs(torn: mark, chosen: mark == dawn, log: log));
      await settle(tester);
      expect(find.byType(DayPlate), findsNothing);
      expect(tester.widget<CellarMouth>(find.byType(CellarMouth)).all, isFalse);
      expect(find.bySemanticsLabel(RegExp('^${RegExp.escape(Rotulo.folhaFalada(today, mark))}')), findsOneWidget);
      await tester.tap(find.byType(LeafPad).last);
      await settle(tester, 900);
      expect(all<DayPlate>(tester).map((p) => p.mark), [mark, mark]);
      await settle(tester, 3200);
      expect(all<StepPlate>(tester).map((p) => p.step), [Cellar.mirror, Cellar.mirror], reason: 'and then where they were');
      await tester.timedDrag(find.byType(LeafPad).last, const Offset(0, 90), const Duration(milliseconds: 200));
      await settle(tester, 600);
      expect(all<LeafPad>(tester).last.off.value, 0);
    }
    expect(log, isEmpty);
  });

  testWidgets('the leaf on the stairs: once torn, the phone may keep it on its own wall', (tester) async {
    final log = <Object>[];
    await prepare(tester, sharp: false);
    await show(tester, stairs(torn: stopped, nail: true, log: log));
    await settle(tester);
    final pad = find.byType(LeafPad).last, told = '${Rotulo.folhaFalada(today, stopped)} ${Rotulo.folhaNaTela}';
    expect(find.bySemanticsLabel(told), findsNothing, reason: 'nobody asked');

    // A double tap is one touch: a window of the system is not to come up out of nowhere.
    await tester.tap(pad);
    await settle(tester, 200);
    expect(find.bySemanticsLabel(told), findsOneWidget);
    await tester.tap(pad);
    await settle(tester, 600);
    expect(log, isEmpty);
    expect(all<DayPlate>(tester).map((p) => p.nail), [true, true]);

    // Once it had time to be read, another one is a yes, and the plate has nothing left to ask.
    await settle(tester, 300);
    await tester.tap(find.byType(LeafPad).first);
    await settle(tester, 200);
    expect(log, ['hang']);
    expect(find.byType(DayPlate), findsNothing);

    // Nobody answered: the offer goes with the plate, and what comes next only asks again.
    await tester.tap(pad);
    await settle(tester, 4000);
    expect(find.byType(DayPlate), findsNWidgets(2));
    await settle(tester, 700);
    expect(find.byType(DayPlate), findsNothing);
    await tester.tap(pad);
    await settle(tester, 300);
    // Nor does it wait behind a step that they went to in the meantime.
    await tester.tapAt(step(tester, Cellar.door));
    await settle(tester, 1000);
    await tester.tap(pad);
    await settle(tester, 300);
    expect(log, ['hang', Cellar.door]);

    // Where it hangs already, the second touch only says the same.
    log.clear();
    await show(tester, stairs(torn: stopped, log: log));
    await settle(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(pad);
      await settle(tester, 1200);
      expect(all<DayPlate>(tester).map((p) => p.nail), [false, false]);
    }
    expect(log, isEmpty);
  });

  testWidgets('the leaf on the stairs: it has its place, and everything else keeps its own', (tester) async {
    const notch = EdgeInsets.only(top: 40, bottom: 24);
    for (final (name, size) in sizes) {
      for (final scale in const [1.0, 1.3]) {
        await prepare(tester, physical: size, sharp: false);
        List<Rect> rest() => [
          for (final f in [find.byType(SeatPlate), find.byType(StepPlate), find.byType(PlateButton), find.byType(StudButton), find.byType(CellarMouth)])
            for (final e in f.evaluate()) onScreen(e.renderObject! as RenderBox),
        ];
        await show(tester, stairs(leaf: null, names: const [longA, longB]), textScale: scale, padding: notch);
        await settle(tester);
        final before = rest(), log = <Object>[];
        await show(tester, stairs(log: log, names: const [longA, longB], cellar: Cellar.bottom), textScale: scale, padding: notch);
        await settle(tester);
        expect(rest(), before, reason: '$name at $scale');

        final pads = [for (final e in find.byType(LeafPad).evaluate()) onScreen(e.renderObject! as RenderBox)], glass = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(pads, hasLength(2));
        for (final pad in pads) {
          expect(pad.shortestSide, greaterThanOrEqualTo(48), reason: '$name at $scale');
          expect(glass.contains(pad.topLeft) && glass.contains(pad.bottomRight), isTrue, reason: '$name at $scale');
          // The ring is what it hangs from; it lies on nothing else.
          for (final other in before.take(before.length - 1)) {
            expect(pad.overlaps(other), isFalse, reason: '$name at $scale: $other');
          }
        }
        // Each of them the other one seen from the far end.
        expect(pads.first.center.dx + pads.last.center.dx, closeTo(glass.width, .01));
        expect(pads.first.center.dy + pads.last.center.dy, closeTo(glass.height, .01));
        // Every step is still there to be touched.
        for (final c in Cellar.values.reversed) {
          await tester.tapAt(step(tester, c));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(log, Cellar.values.reversed);
        await settle(tester, 1200);
        expect(tester.takeException(), isNull);
      }
    }
    // Side by side there is one, for both.
    await show(tester, stairs(side: true));
    await settle(tester, 1200);
    expect(find.byType(LeafPad), findsOneWidget);
    // With nothing open but the door, the stairs are there for it alone.
    for (final leaf in [today, null]) {
      await show(tester, stairs(leaf: leaf, at: Cellar.door, cellar: Cellar.door));
      await settle(tester, 1200);
      expect([for (final f in [find.byType(LeafPad), find.byType(CellarMouth), find.byType(RulesMat)]) f.evaluate().length], leaf == null ? [0, 0, 1] : [2, 1, 0]);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the plates of the leaf can be read, and by whoever only listens', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(reading: true, child: stairs(chosen: true)));
    await settle(tester);
    var shot = await pixels(tester);
    void read(Finder plate, {bool turned = false}) {
      final r = onScreen(plate.evaluate().single.renderObject! as RenderBox);
      for (final (what, from, to) in const [('the name', .05, .48), ('the rule', .5, .69), ('what comes with it', .71, .9)]) {
        final a = r.top + r.height * (turned ? 1 - to : from), b = r.top + r.height * (turned ? 1 - from : to);
        expect(shot.contrast(Rect.fromLTRB(r.left + 14, a, r.right - 14, b), pale: true), greaterThan(4.5), reason: '$what, ${turned ? 'over there' : 'over here'}');
      }
    }

    read(find.byType(DayPlate).first, turned: true);
    read(find.byType(DayPlate).last);
    expect(find.bySemanticsLabel(Rotulo.folhaFalada(today)), findsOneWidget);

    await show(tester, Hero3(key: UniqueKey(), reading: true, child: stairs(torn: stopped)));
    await settle(tester);
    await tester.tap(find.byType(LeafPad).last);
    await settle(tester, 900);
    shot = await pixels(tester);
    read(find.byType(DayPlate).last);
    expect(find.bySemanticsLabel(Rotulo.folhaFalada(today, stopped)), findsOneWidget);
    // The step they stopped at has the same number everywhere.
    expect(Rotulo.folhaArrancada(stopped), contains('${stopped.at.index + 1}'));
    expect(stopped.at.texto.nome, isNotEmpty);
  });
}

class _Sheet extends CustomPainter {
  final void Function(Canvas c) draw;
  _Sheet(this.draw);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF8C7A5E));
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}
