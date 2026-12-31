import 'dart:math' as math;

import 'package:chumbo/content/carta_de_voces.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/own_writer.dart';
import 'package:chumbo/ui/letters/pencil.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/shared.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'drawer_test.dart' show Shelf, ShelfState, drawer;
import 'kit.dart';
import 'own_things_test.dart' show loadOwn;
import 'type_kit.dart';

const long = 'Eu ia escrever uma coisa bonita, mas você está de olho fechado e rindo. Já é bonito assim.';

/// A drawer in the room, and what a keyboard takes of the phone.
class Desk {
  final WidgetTester tester;
  final Ledger ledger;
  final double keys;
  final EdgeInsets padding;
  final double textScale;
  final bool tap;

  /// Without the room around it, for whoever does not look.
  final bool bare;
  Desk(this.tester, this.ledger, {this.keys = 0, this.padding = EdgeInsets.zero, this.textScale = 1, this.tap = false, this.bare = false});

  bool _up = false;

  Future<void> show_() => show(
    tester,
    bare ? Shelf(key: ObjectKey(ledger), ledger, tap: tap) : Hero3(reading: true, child: Shelf(key: ObjectKey(ledger), ledger, tap: tap)),
    padding: padding,
    textScale: textScale,
    keyboard: EdgeInsets.only(bottom: _up ? keys : 0),
  );

  Future<void> keyboard(bool up) {
    _up = up;
    return show_();
  }

  Future<void> open() async {
    await show_();
    await settle(tester, 1200);
    await tester.tap(find.byType(DrawerFront));
    await settle(tester, 1000);
    // What comes next is painted, one piece a frame.
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Finder get blank => find.bySemanticsLabel(CartaDeVoces.folha);
  Finder get button => find.bySemanticsLabel(CartaDeVoces.pronto);
  Finder get field => find.byType(EditableText);
  Finder get marks => find.descendant(of: find.byType(OwnWriter), matching: find.byType(HoldArea));
  LedgerScreenState get screen => tester.state<ShelfState>(find.byType(Shelf)).screen.currentState!;
  String get typed => tester.widget<EditableText>(field).controller.text;

  /// Somebody finds the sheet, and the keyboard comes up.
  Future<void> sit() async {
    await tester.tapAt(tester.getCenter(blank) + const Offset(20, 40));
    await settle(tester, 700);
    await keyboard(true);
    await settle(tester, 900);
  }

  Future<void> type(String line) async {
    await tester.enterText(field, line);
    await settle(tester, 300);
  }

  /// The sheet is folded, and the phone changes hands.
  Future<void> fold() async {
    await tester.tap(button);
    await keyboard(false);
    await settle(tester, 2100);
  }

  Future<void> pass() async {
    await tester.tap(find.bySemanticsLabel(CartaDeVoces.minhaVez));
    await settle(tester, 600);
    await keyboard(true);
    await settle(tester, 900);
  }

  /// Both have written, and the wax waits.
  Future<void> both(String a, String b) async {
    await sit();
    await type(a);
    await fold();
    await pass();
    await type(b);
    await fold();
    await settle(tester, 3900);
  }
}

void main() {
  final type = TypeAudit()..listen();
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null);

  const small = (short, 3.375, 252.0), usual = (phone, 3.0, 300.0), wide = (Size(800, 1280), 1.0, 380.0);
  Future<Desk> open(WidgetTester tester, {(Size, double, double) on = usual, String a = 'Ana', String b = 'Beto', EdgeInsets padding = EdgeInsets.zero, double textScale = 1, bool tap = false}) async {
    await prepare(tester, physical: on.$1, dpr: on.$2, sharp: false);
    final it = Desk(tester, drawer(7, after: 1, a: a, b: b), keys: on.$3, padding: padding, textScale: textScale, tap: tap, bare: true);
    await it.open();
    return it;
  }

  group('what the paper takes', () {
    TextEditingValue at(String text, [int? caret]) => TextEditingValue(text: text, selection: TextSelection.collapsed(offset: caret ?? text.length));
    TextEditingValue put(TextEditingValue old, TextEditingValue now) => OneLine(Hand.of('Ana', 'Beto')).formatEditUpdate(old, now);

    testWidgets('ninety letters, and no ninety-first', (tester) async {
      await prepare(tester, sharp: false);
      expect(long.characters, hasLength(Own.longest));
      var now = at('');
      for (final c in long.characters) {
        now = put(now, at('${now.text}$c'));
      }
      expect(now.text, long);
      final cues = <UiCue>[];
      UiSounds.onCue = (c, _) => cues.add(c);
      addTearDown(() => UiSounds.onCue = null);
      final full = put(now, at('$long!'));
      expect(full.text, long);
      expect(cues, [UiCue.blocked]);
      // In the middle neither, and nothing falls off its end for that.
      expect(put(at(long, 11), at('${long.substring(0, 11)}X${long.substring(11)}', 12)).text, long);
    });

    testWidgets('a picture counts once, however many a phone makes it of', (tester) async {
      await prepare(tester, sharp: false);
      const thumb = '👍🏽', kiss = '👩‍❤️‍👨';
      final most = '${long.substring(0, 84)}$thumb$kiss$thumb$kiss$thumb$kiss';
      expect(most.characters, hasLength(Own.longest));
      expect(put(at(long.substring(0, 84)), at(most)).text, most);
      expect(put(at(most), at('$most$thumb')).text, most);
      // Two of them that begin alike: no half of one is left behind.
      final other = put(at('${long.substring(0, 88)}😀'), at('${long.substring(0, 88)}😁😂😃'));
      expect(other.text, '${long.substring(0, 88)}😁😂');
    });

    testWidgets('of what is too long, what goes on it', (tester) async {
      await prepare(tester, sharp: false);
      final much = '$long $long $long', cut = put(at('Oi. '), at('Oi. $much'));
      expect(cut.text.characters, hasLength(Own.longest));
      expect('Oi. $much', startsWith(cut.text));
      expect(cut.selection.extentOffset, cut.text.length);
      // Between two words that are there already.
      final middle = put(at('Oi. Tchau.', 4), at('Oi. $much Tchau.', 4 + much.length + 1));
      expect(middle.text, allOf(startsWith('Oi. Eu ia'), endsWith('Tchau.')));
      expect(middle.text.characters.length, Own.longest);
      expect(middle.selection.extentOffset, middle.text.length - 'Tchau.'.length);
      // Capitals take more of the paper than there are letters to spare.
      final wide = put(at(''), at('MMMMMMMM ' * 9)).text;
      expect(wide.length, inInclusiveRange(40, 80));
      expect(PencilLine(wide, OwnPlan.room, Hand.of('Ana', 'Beto')).whole, isTrue);
    });

    testWidgets('one line', (tester) async {
      await prepare(tester, sharp: false);
      expect(put(at(''), at('  Oi.')).text, 'Oi.');
      expect(put(at('Oi.'), at('Oi.\n\nVolta')).text, 'Oi. Volta');
      final back = put(at('Oi. Volta', 4), at('Oi.  Volta', 5));
      expect((back.text, back.selection.extentOffset), ('Oi. Volta', 4));
    });
  });

  testWidgets('one of them writes, and the other gets to see nothing of it', (tester) async {
    final it = await open(tester), handle = tester.ensureSemantics();
    void hidden(String line) {
      for (final word in line.split(' ')) {
        expect(find.semantics.byLabel(RegExp(RegExp.escape(word))), findsNothing);
        expect(find.semantics.byValue(RegExp(RegExp.escape(word))), findsNothing);
      }
    }

    const said = 'Sinto saudade disso';
    await it.sit();
    expect(find.bySemanticsLabel('${CartaDeVoces.escreve('Ana')} ${CartaDeVoces.fecha('Beto')}'), findsOneWidget);
    expect([for (final t in tester.widgetList<NightTitle>(find.byType(NightTitle))) t.text], [CartaDeVoces.titulo]);
    // Of what comes later, nobody hears yet.
    for (final later in [CartaDeVoces.rasgar, CartaDeVoces.minhaVez, CartaDeVoces.lacrem, CartaDeVoces.guardada]) {
      expect(find.semantics.byLabel(later), findsNothing);
    }
    expect(it.button, findsNothing);
    await it.type(' ');
    expect(it.button, findsNothing);
    await it.type(said);
    expect(it.button, findsOneWidget);
    await it.fold();
    expect(it.field, findsNothing);
    expect(find.bySemanticsLabel(CartaDeVoces.agora('Beto')), findsOneWidget);
    expect(find.bySemanticsLabel(CartaDeVoces.dobrada), findsOneWidget);
    hidden(said);
    expect([for (final s in tester.widgetList<LetterSheet>(find.byType(LetterSheet))) if (s.letter.body == said) s.open], [0.0]);
    await it.pass();
    expect(find.bySemanticsLabel('${CartaDeVoces.escreve('Beto')} ${CartaDeVoces.fecha('Ana')}'), findsOneWidget);
    expect(it.typed, isEmpty);
    expect(it.button, findsNothing);
    hidden(said);
    expect([for (final s in tester.widgetList<LetterSheet>(find.byType(LetterSheet))) s.letter.body], isNot(contains(said)));
    // Nor does the keyboard learn it.
    expect(tester.widget<EditableText>(it.field).enableIMEPersonalizedLearning, isFalse);
    handle.dispose();
  });

  testWidgets('the paper says how much of it is left when that is little', (tester) async {
    final it = await open(tester);
    await it.sit();
    for (final (n, left) in const [(10, null), (69, null), (70, '20'), (89, '1'), (90, '0')]) {
      await it.type(long.substring(0, n));
      final says = find.descendant(of: find.byType(OwnWriter), matching: find.bySemanticsLabel(RegExp(r'^\d+$')));
      expect([for (final e in says.evaluate()) (e.widget as Semantics).properties.label], [?left], reason: '$n');
    }
  });

  testWidgets('two thumbs for nine tenths of a second, and it is in the ledger', (tester) async {
    final it = await open(tester), heard = <String>[];
    UiSounds.onSound = (name, _) => heard.add(name);
    addTearDown(() => UiSounds.onSound = null);
    await it.both('Volta logo.', 'Você riu primeiro.');
    expect(heard.toSet(), {'paper_open', 'pencil', 'letter_fold', 'paper_turn'});
    expect(it.marks, findsNWidgets(2));
    Future<TestGesture> thumb(int i) => tester.startGesture(tester.getCenter(it.marks.at(i)));
    final page = it.ledger.page('Ana', 'Beto')!;
    // One is not enough, however long, and neither are two that let go.
    final a = await thumb(0);
    await settle(tester, 2000);
    expect(page.own, isNull);
    final b = await thumb(1);
    await settle(tester, 700);
    await a.up();
    await settle(tester, 700);
    expect(page.own, isNull);
    final again = await thumb(0);
    await settle(tester, 700);
    expect(page.own, isNull);
    await settle(tester, 300);
    expect(page.own, isNotNull);
    expect(heard, contains('wax_seal'));
    expect((page.wrote(page.own!, 'Ana'), page.wrote(page.own!, 'Beto'), page.own!.wait), ('Volta logo.', 'Você riu primeiro.', Own.matches));
    expect(tester.state<ShelfState>(find.byType(Shelf)).changes, 1);
    await again.up();
    await b.up();
    // A second in which nothing happens, and then the promise.
    await settle(tester, 1000);
    expect(find.bySemanticsLabel(CartaDeVoces.guardada), findsNothing);
    await settle(tester, 900);
    expect(find.bySemanticsLabel(CartaDeVoces.guardada), findsOneWidget);
    await settle(tester, 3200);
    expect(find.byType(OwnWriter), findsNothing);
    expect(it.blank, findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Ana e Beto')), findsOneWidget);
    expect(find.bySemanticsLabel('${Rotulo.gaveta}. ${Rotulo.gavetaCompleta}'), findsOneWidget);
    expect(it.screen.back(), isTrue);
    await settle(tester, 900);
    expect(find.byType(DrawerInside), findsNothing);
  });

  testWidgets('with taps, a touch of each', (tester) async {
    final it = await open(tester, tap: true), page = it.ledger.page('Ana', 'Beto')!;
    await it.both('Oi.', 'Oi, você.');
    await tester.tap(it.marks.first);
    await settle(tester, 1500);
    await tester.tap(it.marks.first);
    await settle(tester, 300);
    expect(page.own, isNull);
    // That one stays, for whoever comes second.
    expect(tester.widget<ThumbMark>(find.descendant(of: it.marks.first, matching: find.byType(ThumbMark))).progress, 1);
    await tester.tap(it.marks.last);
    await settle(tester, 100);
    expect(page.own, isNotNull);
    await settle(tester, 5200);
    expect(find.byType(OwnWriter), findsNothing);
  });

  testWidgets('nothing that somebody wrote is lost without a word', (tester) async {
    final it = await open(tester), ask = find.bySemanticsLabel(CartaDeVoces.perde);
    Future<void> stay() async {
      await tester.tap(find.bySemanticsLabel(CartaDeVoces.ficar));
      await settle(tester, 400);
      expect(ask, findsNothing);
    }

    // A blank one goes back the way it came.
    await it.sit();
    expect(it.screen.back(), isTrue);
    await it.keyboard(false);
    expect(ask, findsNothing);
    await settle(tester, 900);
    expect(find.byType(OwnWriter), findsNothing);
    expect(find.byType(DrawerInside), findsOneWidget);

    // One with something on it asks. Whoever stays goes on where they were.
    await it.sit();
    await it.type('Volta logo.');
    expect(it.screen.back(), isTrue);
    await settle(tester, 400);
    expect(ask, findsOneWidget);
    await stay();
    expect(it.typed, 'Volta logo.');
    // Back once more means the same as staying.
    it.screen.back();
    await settle(tester, 400);
    it.screen.back();
    await settle(tester, 400);
    expect(ask, findsNothing);
    expect(it.typed, 'Volta logo.');
    await it.fold();
    it.screen.back();
    await settle(tester, 400);
    expect(ask, findsOneWidget);
    await stay();
    await it.pass();
    // Even if the second one has not written a thing: there is the first one's.
    it.screen.back();
    await settle(tester, 400);
    expect(ask, findsOneWidget);
    await stay();
    await it.type('Tá.');
    await it.fold();
    await settle(tester, 3900);
    it.screen.back();
    await settle(tester, 400);
    expect(ask, findsOneWidget);
    await tester.tap(find.bySemanticsLabel(CartaDeVoces.rasgar));
    await settle(tester, 1000);
    expect(find.byType(OwnWriter), findsNothing);
    expect(it.blank, findsOneWidget);
    expect(it.ledger.page('Ana', 'Beto')!.own, isNull);
    // And the next one is blank again.
    await it.sit();
    expect(it.typed, isEmpty);
    expect(find.bySemanticsLabel('${CartaDeVoces.escreve('Ana')} ${CartaDeVoces.fecha('Beto')}'), findsOneWidget);
  });

  testWidgets('all of it is over the keyboard', (tester) async {
    for (final (on, padding, textScale) in const [
      (usual, EdgeInsets.zero, 1.0), (small, EdgeInsets.zero, 1.0), (wide, EdgeInsets.zero, 1.0), //
      (usual, EdgeInsets.only(top: 40, bottom: 24), 1.5), (small, EdgeInsets.only(top: 28, bottom: 16), 1.5), (wide, EdgeInsets.only(top: 24), 1.5),
    ]) {
      final it = await open(tester, on: on, a: longA, b: longB, padding: padding, textScale: textScale), why = '$on $padding $textScale';
      await it.sit();
      await it.type(long);
      expect(tester.takeException(), isNull, reason: why);
      final view = tester.view.physicalSize / tester.view.devicePixelRatio, k = view.width / math.max(1000, view.width / view.height * 1700);
      final button = tester.getRect(it.button), over = tester.getRect(find.bySemanticsLabel(RegExp(CartaDeVoces.escreve(longA)))), sheet = tester.getRect(find.bySemanticsLabel(CartaDeVoces.para(longB)));
      expect(button.bottom, lessThanOrEqualTo(view.height - on.$3), reason: why);
      expect(button.height / k, greaterThanOrEqualTo(88), reason: why);
      expect(over.bottom, lessThan(sheet.top), reason: why);
      expect(sheet.bottom, lessThan(button.top), reason: why);
      // The letters come out at thirty of the thousand units, or more.
      final line = PencilLine(long, OwnPlan.room, Hand.of(longA, longB)), scale = sheet.width / OwnPlan.room.width / k;
      expect(line.size * scale, greaterThanOrEqualTo(30), reason: '$why: ${line.size} x $scale');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('type: large enough and nothing cut', (tester) async {
    for (final (size, dpr, keys) in const [usual, small, wide]) {
      for (final (a, b) in const [('Ana', 'Beto'), (longA, longB)]) {
        await prepare(tester, physical: size, dpr: size.width / 1000, sharp: false);
        final it = Desk(tester, drawer(7, after: 1, a: a, b: b), keys: keys * dpr / (size.width / 1000), bare: true);
        await it.open();
        await it.both('Volta logo.', 'Você riu primeiro.');
        it.screen.back();
        await settle(tester, 500);
        expect(tester.takeException(), isNull);
        type.read(tester);
        await tester.tap(find.bySemanticsLabel(CartaDeVoces.ficar));
        await settle(tester, 300);
        final thumbs = [await tester.startGesture(tester.getCenter(it.marks.first)), await tester.startGesture(tester.getCenter(it.marks.last))];
        await settle(tester, 3400);
        type.read(tester);
        for (final t in thumbs) {
          await t.up();
        }
        await settle(tester, 3000);
        await tester.tap(find.bySemanticsLabel(RegExp('^$a e $b')));
        await settle(tester, 300);
        await tester.pumpWidget(const SizedBox());
      }
      // What lies in the drawer lies there small, and says so little.
      expect(type.under(onTable).where((l) => !l.contains('painting')), isEmpty, reason: '$size');
    }
  });

  Future<void> walk(WidgetTester tester, String tag, {required Size size, required double dpr, required double keys, String a = 'Ana', String b = 'Beto', double textScale = 1, int opened = 7, bool brief = false}) async {
    await prepare(tester, physical: size, dpr: dpr);
    await loadHero(tester);
    await loadOwn(tester);
    final it = Desk(tester, drawer(opened, after: 1, a: a, b: b), keys: keys, textScale: textScale);
    Future<void> snapAt(String name) async {
      if (brief && !const {'02_waits', '04_few', '06_all', '09_pass', '13_shut_a', '15_held', '17_kept', '19_home', '20_tells'}.contains(name)) return;
      await snap(tester, 'v10_w_$name$tag');
      expect(tester.takeException(), isNull, reason: name);
    }

    await it.open();
    await tester.tapAt(tester.getCenter(it.blank) + const Offset(20, 40));
    await tester.pump();
    for (final ms in const [120, 120, 200]) {
      await tester.pump(Duration(milliseconds: ms));
    }
    await snapAt('01_comes');
    await it.keyboard(true);
    await settle(tester, 1200);
    await snapAt('02_waits');
    final field = find.byType(EditableText);
    Future<void> type(String s) async {
      await tester.enterText(field, s);
      await settle(tester, 400);
    }

    await type('V');
    await snapAt('03_one');
    await type('Volta logo, tá');
    await snapAt('04_few');
    await type(long.substring(0, 74));
    await snapAt('05_many');
    await type(long);
    await snapAt('06_all');
    tester.widget<EditableText>(field).controller.selection = const TextSelection.collapsed(offset: 33);
    await settle(tester, 300);
    await snapAt('07_between');
    await tester.tap(find.byType(PlateButton).hitTestable());
    await it.keyboard(false);
    for (final (ms, name) in const [(300, '08_fold_a'), (300, '08_fold_b'), (300, '08_fold_c'), (220, '08_fold_d'), (900, '09_pass')]) {
      await settle(tester, ms);
      await snapAt(name);
    }
    await tester.tap(find.byType(PlateButton).hitTestable());
    await tester.pump();
    await settle(tester, 350);
    await snapAt('10_turn');
    await it.keyboard(true);
    await settle(tester, 1200);
    await snapAt('11_other');
    await type('Você riu primeiro. Eu vi.');
    await snapAt('12_other_says');
    await tester.tap(find.byType(PlateButton).hitTestable());
    await it.keyboard(false);
    await settle(tester, 1850);
    for (final (ms, name) in const [(400, '13_shut_a'), (400, '13_shut_b'), (450, '13_shut_c'), (400, '13_shut_d'), (300, '13_shut_e'), (500, '13_shut_f'), (800, '13_shut_g'), (500, '14_thumbs')]) {
      await settle(tester, ms);
      await snapAt(name);
    }
    final marks = find.descendant(of: find.byType(OwnWriter), matching: find.byType(HoldArea));
    final one = await tester.startGesture(tester.getCenter(marks.first));
    await settle(tester, 100);
    final two = await tester.startGesture(tester.getCenter(marks.last));
    await settle(tester, 500);
    await snapAt('15_held');
    await settle(tester, 450);
    await tester.pump(const Duration(milliseconds: 60));
    await snapAt('16_seal_a');
    for (final (ms, name) in const [(150, '16_seal_b'), (200, '16_seal_c'), (300, '16_seal_d'), (700, '16_seal_e'), (900, '17_kept'), (1900, '18_flies'), (250, '18_flies_b'), (900, '19_home')]) {
      await settle(tester, ms);
      await snapAt(name);
    }
    await one.up();
    await two.up();
    await tester.tapAt(tester.getCenter(find.bySemanticsLabel(RegExp('$a e $b'))));
    await settle(tester, 400);
    await snapAt('20_tells');
    await settle(tester, 4000);
  }

  testWidgets('one can read all of it with the lamp down', (tester) async {
    for (final (on, tag) in const [(usual, 'usual'), (small, 'small')]) {
      await prepare(tester, physical: on.$1, dpr: on.$2);
      await loadHero(tester);
      await loadOwn(tester);
      final it = Desk(tester, drawer(7, after: 1, a: 'Ana', b: 'Beto'), keys: on.$3);
      final seen = <(double, String)>[];
      Future<void> pale(List<String> texts) async {
        final shot = await pixels(tester);
        for (final t in texts) {
          final at = find.descendant(of: find.byType(OwnWriter), matching: find.byWidgetPredicate((w) => w is WorkedText && w.text == t));
          seen.add((shot.contrast(onScreen(tester.renderObject<RenderBox>(at)), pale: true), '$t, $tag'));
        }
      }

      Future<void> pencil(Iterable<PencilWord> words) async {
        final shot = await pixels(tester), room = tester.getRect(it.field), k = room.width / OwnPlan.room.width;
        for (final w in words) {
          final r = Rect.fromLTRB(w.foot.dx, w.foot.dy - w.size * .72, w.foot.dx + w.width, w.foot.dy + w.size * .16).translate(-OwnPlan.room.left, -OwnPlan.room.top);
          seen.add((shot.contrast(room.topLeft + r.topLeft * k & r.size * k), '${w.text} in pencil, $tag'));
        }
      }

      await it.open();
      await it.sit();
      for (final (a, b) in const [('Ana', 'Beto'), ('Beto', 'Ana')]) {
        final hand = Hand.of(a, b), tight = on == small, plan = OwnPlan.of(LetterText.own('', de: a, para: b, noite: DateTime.now()));
        await pale(tight ? ['${CartaDeVoces.escreve(a)} ${CartaDeVoces.fecha(b)}'] : [CartaDeVoces.escreve(a), CartaDeVoces.fecha(b)]);
        await pencil(PencilLine(CartaDeVoces.convite, OwnPlan.room, hand, top: 59).words);
        await it.type(long);
        await pencil([...PencilLine(long, OwnPlan.room, hand).words, plan.to, plan.date, plan.name, PencilWord('0', Offset(LetterPlan.side, LetterSheet.size.height - LetterPlan.foot), 50, hand)]);
        await it.fold();
        if (a != 'Ana') continue;
        await pale([CartaDeVoces.agora('Beto'), CartaDeVoces.dobrada]);
        it.screen.back();
        await settle(tester, 600);
        await pale([CartaDeVoces.perde]);
        await tester.tap(find.bySemanticsLabel(CartaDeVoces.ficar));
        await settle(tester, 300);
        await it.pass();
      }
      await settle(tester, 3900);
      final thumbs = [await tester.startGesture(tester.getCenter(it.marks.first)), await tester.startGesture(tester.getCenter(it.marks.last))];
      await settle(tester, 3400);
      await pale([CartaDeVoces.guardada]);
      for (final t in thumbs) {
        await t.up();
      }
      seen.sort((a, b) => a.$1.compareTo(b.$1));
      debugPrint(seen.take(6).map((s) => '${s.$1.toStringAsFixed(1)} ${s.$2}').join('\n'));
      expect([for (final (c, what) in seen) if (c < 4.5) '${c.toStringAsFixed(2)} $what'], isEmpty);
      await settle(tester, 3000);
    }
  });

  testWidgets('leaving in the middle: previews', (tester) async {
    for (final (size, dpr, tag, a, b) in const [(phone, 3.0, '', 'Ana', 'Beto'), (short, 3.375, '_short', 'Wanderleia', 'Maximilian')]) {
      await prepare(tester, physical: size, dpr: dpr);
      await loadHero(tester);
      await loadOwn(tester);
      final it = Desk(tester, drawer(7, after: 1, a: a, b: b), keys: 252, padding: const EdgeInsets.only(top: 24, bottom: 16));
      await it.open();
      await tester.tapAt(tester.getCenter(it.blank) + const Offset(20, 40));
      await settle(tester, 700);
      await it.keyboard(true);
      await settle(tester, 1200);
      await tester.enterText(find.byType(EditableText), 'Sinto sua falta até quando você está aqui.');
      await settle(tester, 500);
      await tester.tap(find.bySemanticsLabel(Rotulo.voltar));
      await it.keyboard(false);
      await settle(tester, 900);
      await snap(tester, 'v10_l_1_asks$tag');
      await tester.tap(find.bySemanticsLabel(CartaDeVoces.rasgar));
      await tester.pump();
      for (final (ms, name) in const [(120, '2_a'), (150, '2_b'), (200, '2_c')]) {
        await settle(tester, ms);
        await snap(tester, 'v10_l_$name$tag');
        expect(tester.takeException(), isNull);
      }
      await settle(tester, 900);
      await snap(tester, 'v10_l_3_home$tag');
      expect(find.byType(OwnWriter), findsNothing);
      expect(it.blank, findsOneWidget);
    }
  });

  testWidgets('with less motion, larger letters and a touch instead of holding: previews', (tester) async {
    await prepare(tester, physical: short, dpr: 3.375);
    await loadHero(tester);
    await loadOwn(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final it = Desk(tester, drawer(7, after: 1, a: 'Ana', b: 'Beto'), keys: 252, padding: const EdgeInsets.only(top: 28, bottom: 16), textScale: 1.5, tap: true);
    Future<void> look(String name, [int ms = 60]) async {
      await settle(tester, ms);
      await snap(tester, 'v10_c_$name');
      expect(tester.takeException(), isNull, reason: name);
    }

    await it.open();
    await tester.tapAt(tester.getCenter(it.blank) + const Offset(20, 40));
    await tester.pump();
    await look('01_comes', 120);
    await it.keyboard(true);
    await look('02_waits', 500);
    await tester.enterText(find.byType(EditableText), 'Boa noite, você.');
    await look('03_says');
    await tester.tap(find.byType(PlateButton).hitTestable());
    await it.keyboard(false);
    await look('04_pass', 500);
    await tester.tap(find.byType(PlateButton).hitTestable());
    await it.keyboard(true);
    await look('05_other', 500);
    await tester.enterText(find.byType(EditableText), 'Boa noite, você também.');
    await look('06_says');
    await tester.tap(find.byType(PlateButton).hitTestable());
    await it.keyboard(false);
    await look('07_thumbs', 900);
    final marks = find.descendant(of: find.byType(OwnWriter), matching: find.byType(HoldArea));
    await tester.tap(marks.first);
    await look('08_one', 300);
    await tester.tap(marks.last);
    await tester.pump();
    await look('09_seal_a', 160);
    await look('09_seal_b', 400);
    await look('10_kept', 1900);
    await look('11_goes', 2200);
    await look('12_home', 800);
    expect(find.byType(OwnWriter), findsNothing);
    expect(it.ledger.writes(const ['Ana', 'Beto']), isFalse);
  });

  testWidgets('writing: previews', (tester) => walk(tester, '', size: phone, dpr: 3, keys: 300));
  testWidgets('writing on a short phone: previews', (tester) => walk(tester, '_short', size: short, dpr: 3.375, keys: 252, a: 'Wanderleia', b: 'Maximilian', opened: 5, brief: true));
  testWidgets('writing on a tablet: previews', (tester) => walk(tester, '_wide', size: const Size(800, 1280), dpr: 1, keys: 380, opened: 3, brief: true));
}
