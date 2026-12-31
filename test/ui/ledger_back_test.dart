import 'dart:math' as math;

import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/content/modos.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/screens/calendar_card.dart';
import 'package:chumbo/ui/screens/cold_stub.dart';
import 'package:chumbo/ui/screens/leaf_calendar.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/overleaf.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'leaf_calendar_test.dart' show leafArt, loadLeaf, only;
import 'type_kit.dart';

/// The last day of a month and of a year: the week it is in goes on into January.
const eve = Day(2026, 12, 31);

/// Everything the game supports, in logical pixels, from the smallest to a tablet.
const sizes = [Size(320, 568), Size(375, 667), Size(360, 640), Size(407, 904), Size(412, 915), Size(430, 932), Size(800, 1280)];

/// The pair that has been through a bit of everything, with or without each part of it.
Map<String, Object?> pairOf({bool debts = true, bool house = true, bool claim = true, Day today = eve}) {
  final p = {...samplePages(Cellar.mirror, today)[0]};
  if (!debts) p.remove('debts');
  if (!house) {
    for (final k in const ['houseWon', 'houseLost', 'asked', 'inTune', 'houseBest']) {
      p.remove(k);
    }
  }
  p['owed'] = claim;
  return p;
}

Widget book(Map<String, Object?> page, {Day today = eve, List<Map<String, Object?>> more = const []}) =>
    LedgerScreen(key: UniqueKey(), ledger: Ledger.fromJson({'pages': [page, ...more], 'cellar': 'greed'}), today: today, leafArt: leafArt, onBack: () {}, onChanged: () {}, onRematch: (_, _) {});

/// What was printed on each surface, by the name it is baked under.
class Prints {
  final _on = <String, Set<String>>{};
  var _fresh = <String>{};

  Prints() {
    final before = Label.audit;
    Label.audit = (l) {
      before?.call(l);
      _fresh.add(l.text.replaceAll(RegExp('[\n\u00A0]'), ' '));
    };
    Bakery.onPaint = (key, _) {
      (_on['$key'] ??= {}).addAll(_fresh);
      _fresh = {};
    };
    addTearDown(() {
      Label.audit = before;
      Bakery.onPaint = null;
    });
  }

  void clear() {
    Bakery.clear();
    _on.clear();
    _fresh = {};
  }

  Set<String> _all(bool Function(String key) of) => {for (final MapEntry(:key, :value) in _on.entries) if (of(key)) ...value};

  /// On the page as it opens, and on the other side of whatever turns.
  Set<String> get front => _all((k) => k.startsWith('(ledger, ') || k.startsWith('((calendar, ') && k.endsWith(', false)'));
  Set<String> get back => _all((k) => k.startsWith('((ledger, ') || k.startsWith('((calendar, ') && k.endsWith(', true)'));
}

/// The paper that turns on the page in front, whichever kind it is, and where to tap it.
final _paper = find.byWidgetPredicate((w) => w is Overleaf && w.current);
OverleafState _it(WidgetTester tester) => tester.state<OverleafState>(_paper);
Offset _spot(WidgetTester tester) {
  final r = tester.getRect(_paper);
  return find.byType(CalendarCard).evaluate().isNotEmpty || _it(tester).over ? r.center : r.bottomLeft + const Offset(20, -20);
}

int _at(WidgetTester tester) => tester.widget<Deck>(find.byType(Deck)).index;
void _press(WidgetTester tester, Finder what) {
  final node = tester.getSemantics(what);
  node.owner!.performAction(node.id, SemanticsAction.tap);
}

/// Another pair with a calendar.
Map<String, Object?> others({Day today = eve}) => {
  ...pairOf(today: today),
  'people': [
    {'name': 'Lia', 'wins': {'classic': 6}, 'best': 4, 'draw': 301},
    {'name': 'Caio', 'wins': {'quick': 5}, 'best': 3, 'draw': 266},
  ],
};

void main() {
  final type = TypeAudit()..listen();

  testWidgets('both sides, and the way from one to the other: how they look', (tester) async {
    for (final (name, size, dpr) in const [('tall', Size(407, 904), 2.4), ('short', Size(375, 667), 2.4), ('tablet', Size(800, 1280), 1.2)]) {
      await prepare(tester, physical: size * dpr, dpr: dpr);
      await loadHero(tester);
      await loadLeaf(tester);
      await show(tester, Hero3(reading: true, child: book(pairOf())));
      await settle(tester, 1250);
      await snap(tester, 'v91_${name}_corner');
      await settle(tester, 1200);
      await snap(tester, 'v91_${name}_front');
      await tester.tapAt(_spot(tester));
      await tester.pump();
      for (final ms in const [130, 200, 270, 340]) {
        await tester.pump(const Duration(milliseconds: 10));
        while (tester.state<OverleafState>(_paper).way * tester.state<OverleafState>(_paper).widget.time.inMilliseconds < ms) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        await snap(tester, 'v91_${name}_turn_$ms');
      }
      await settle(tester, 900);
      await snap(tester, 'v91_${name}_back');
      expect(tester.takeException(), isNull);
      expect(type.under(onTable), everyElement(endsWith(Rotulo.jogo)), reason: name);
    }
  });

  testWidgets('whatever is missing: how the back of it looks', (tester) async {
    for (final (name, size, top, debts, house) in const [
      ('one_row', Size(407, 904), 0.0, true, false),
      ('rows', Size(430, 932), 0.0, true, false),
      ('modes', Size(430, 932), 24.0, false, true),
      ('brief', Size(407, 904), 24.0, true, true),
      ('two_weeks', Size(430, 932), 24.0, true, true),
      ('house', Size(375, 667), 0.0, false, true),
      ('line', Size(375, 667), 0.0, true, false),
      ('wide', Size(800, 1280), 24.0, false, false),
    ]) {
      final dpr = size.width > 500 ? 1.0 : 1.7;
      await prepare(tester, physical: size * dpr, dpr: dpr);
      await loadHero(tester);
      await loadLeaf(tester);
      await show(tester, Hero3(reading: true, child: book(pairOf(debts: debts, house: house))), padding: EdgeInsets.only(top: top));
      await settle(tester, 2400);
      await snap(tester, 'v91_more_${name}_front');
      await tester.tapAt(_spot(tester));
      await settle(tester, 1400);
      await snap(tester, 'v91_more_${name}_back');
      expect(tester.takeException(), isNull);
      expect(type.under(onTable), everyElement(endsWith(Rotulo.jogo)), reason: name);
    }
  });

  testWidgets('a month that ends today, and the first days of the next: how they look', (tester) async {
    for (final today in const [eve, Day(2027, 1, 1), Day(2027, 1, 2), Day(2027, 1, 3), Day(2027, 1, 5), Day(2027, 1, 31), Day(2027, 2, 1)]) {
      await prepare(tester, physical: const Size(407, 904) * 1.7, dpr: 1.7);
      await loadHero(tester);
      await loadLeaf(tester);
      await show(tester, Hero3(reading: true, child: book(pairOf(today: today), today: today)));
      await settle(tester, 2400);
      await snap(tester, 'v91_day_${today.month}_${today.day}');
      expect(tester.takeException(), isNull);
    }
  });

  // The defect of version 9: on a page with a calendar the score by mode, the quickest draw, the
  // longest run and sometimes the account against the house were nowhere at all.
  testWidgets('every number is on the page, or a tap away on the back of it', (tester) async {
    final prints = Prints(), wrong = <String>[], ways = <String>{};
    for (final size in sizes) {
      await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
      for (final pad in const [EdgeInsets.zero, EdgeInsets.only(top: 24), EdgeInsets.only(top: 40, bottom: 24)]) {
        for (var kind = 0; kind < 8; kind++) {
          final debts = kind & 1 > 0, house = kind & 2 > 0, claim = kind & 4 > 0, name = '${size.width.round()}x${size.height.round()} ${pad.top.round()}/${pad.bottom.round()}${debts ? ' debts' : ''}${house ? ' house' : ''}${claim ? ' claim' : ''}';
          final page = pairOf(debts: debts, house: house, claim: claim);
          page['people'] = [for (final (i, p) in (page['people']! as List).indexed) {...p as Map<String, Object?>, 'best': const [47, 58][i]}];
          prints.clear();
          await show(tester, book(page), padding: pad);
          for (final ms in const [400, 400, 20, 20, 20, 20]) {
            await tester.pump(Duration(milliseconds: ms));
          }
          final numbers = ['4 × 3', '2 × 0', '0 × 2', '1 × 0', Rotulo.saqueMaisRapido, '0,231 s', '0,287 s', Rotulo.melhorSequencia, '47', '58', if (house) ...[Rotulo.contraACasa, '9 a 14', 'Um olhar bastava. Quase sempre.']];
          final front = prints.front, back = prints.back, away = [for (final n in numbers) if (!front.contains(n)) n];
          expect(front, contains('Ana'), reason: '$name: the page was not painted');
          for (final n in away) {
            if (!back.contains(n)) wrong.add('$name: $n');
          }
          for (final n in numbers) {
            // The house may have said part of it on the page: then the back has all of it.
            if (front.contains(n) && back.contains(n) && !(house && numbers.indexOf(n) > 9)) wrong.add('$name: $n twice');
          }
          expect(_paper, away.isEmpty ? findsNothing : findsOneWidget, reason: '$name: a corner is there when there is something behind it');
          if (away.isEmpty) continue;
          ways.add(find.byType(CalendarCard).evaluate().isEmpty ? 'page' : 'calendar');
          await tester.tapAt(_spot(tester));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 520));
          expect(_it(tester).over, isTrue, reason: '$name: one tap');
          expect(tester.takeException(), isNull, reason: name);
        }
      }
    }
    expect(wrong, isEmpty);
    expect(ways, {'page', 'calendar'}, reason: 'both kinds were seen');
  });

  testWidgets('without a calendar, or with everything on it, a page has nothing to turn', (tester) async {
    final samples = samplePages(Cellar.mirror, eve);
    for (final size in sizes) {
      await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
      for (final (name, page) in [('no leaves', {...pairOf()}..remove('days')), ('never played', samples[1]), ('only leaves', only(const {0: 4, 3: 2}, now: eve)), ('long names', samples[2])]) {
        await show(tester, book(page));
        await settle(tester, 300);
        expect(find.byType(Overleaf), findsNothing, reason: '$name, $size');
      }
    }
  });

  testWidgets('the blue candle stands before the foot of a low page, and leaves its corner alone', (tester) async {
    final heard = <String>[];
    UiSounds.onSound = (name, _) => heard.add(name);
    addTearDown(() => UiSounds.onSound = null);
    var covered = 0;
    for (final size in const [...sizes, Size(360, 720), Size(384, 800)]) {
      await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
      for (final more in [const <Map<String, Object?>>[], [others()]]) {
        final reason = '$size, ${more.length + 1} pages';
        await show(tester, LedgerScreen(key: UniqueKey(), ledger: Ledger.fromJson({'pages': [pairOf(), ...more], 'cellar': 'greed', 'bottomed': true}), today: eve, leafArt: leafArt, onBack: () {}, onChanged: () {}, onRematch: (_, _) {}));
        await settle(tester, 2600);
        final stub = tester.getRect(find.byType(ColdStub)), unit = stub.width / ColdStub.size.width;
        // Where there is room only the calendar turns, high above the candle.
        if (find.byType(CalendarCard).evaluate().isEmpty) {
          for (final (x, y) in const [(14.0, 60.0), (34.0, 34.0), (60.0, 14.0)]) {
            await tester.tapAt(_spot(tester));
            await settle(tester, 700);
            expect(_it(tester).over, isTrue, reason: reason);
            final corner = tester.getRect(_paper).bottomRight - Offset(x, y) * unit;
            if (stub.contains(corner)) covered++;
            await tester.tapAt(corner);
            await settle(tester, 700);
            expect(_it(tester).over, isFalse, reason: '$reason: ($x, $y) from the corner');
          }
          expect(heard, isNot(contains('blue_lit')), reason: reason);
        }
        // The tip of the flame, the wick and the wax are still the candle's.
        for (final at in const [Offset(87, 52), Offset(87, 120), Offset(70, 200)]) {
          heard.clear();
          await tester.tapAt(stub.topLeft + at * unit);
          await settle(tester, 200);
          expect(heard, contains('blue_lit'), reason: '$reason: $at of the candle');
        }
        expect((_at(tester), _it(tester).over), (0, false), reason: reason);
        heard.clear();
        await settle(tester, 3600);
      }
    }
    expect(covered, greaterThan(3), reason: 'it was in the way on some screens');
    expect(tester.takeException(), isNull);
  });

  for (final (kind, size, label) in [('the calendar', const Size(407, 904), Rotulo.virarFolhinha), ('the page', const Size(375, 667), Rotulo.virarPagina)]) {
    group('$kind turns:', () {
      /// Long after everything has arrived, and the corner has called.
      Future<Ledger> open(WidgetTester tester, {List<Map<String, Object?>> more = const [], bool still = false}) async {
        await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
        final ledger = Ledger.fromJson({'pages': [pairOf(), ...more], 'cellar': 'greed'});
        final screen = LedgerScreen(key: UniqueKey(), ledger: ledger, today: eve, leafArt: leafArt, onBack: () {}, onChanged: () {}, onRematch: (_, _) {});
        await show(tester, Builder(builder: (context) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: still), child: screen)));
        await settle(tester, 2600);
        return ledger;
      }

      testWidgets('one tap over, one tap back', (tester) async {
        await open(tester);
        expect(find.byType(CalendarCard), kind == 'the page' ? findsNothing : findsOneWidget);
        expect(_it(tester).over, isFalse, reason: 'it opens on the side of the calendar');
        await tester.tapAt(_spot(tester));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));
        expect(_it(tester).way, inExclusiveRange(.1, .9));
        // Another tap on the way is lost, and does not send it back.
        await tester.tapAt(tester.getRect(_paper).center);
        await settle(tester, 700);
        expect((_it(tester).over, _it(tester).turning), (true, false));
        await tester.tapAt(_spot(tester));
        await settle(tester, 700);
        expect((_it(tester).over, _it(tester).turning), (false, false));
        expect(tester.takeException(), isNull);
      });

      testWidgets('a finger that goes sideways moves the pages, from either side of it', (tester) async {
        await open(tester, more: [others()]);
        final first = _it(tester), spot = _spot(tester);
        await tester.dragFrom(spot, Offset(-size.width * .6, 0));
        await settle(tester, 1400);
        expect((_at(tester), first.over), (1, false));
        expect(_it(tester), isNot(first));
        await tester.dragFrom(spot, Offset(size.width * .6, 0));
        await settle(tester, 1400);
        expect(_at(tester), 0);
        await tester.tapAt(spot);
        await settle(tester, 700);
        expect(first.over, isTrue);
        await tester.dragFrom(spot, Offset(-size.width * .6, 0));
        await settle(tester, 1400);
        expect(_at(tester), 1);
        // Nobody finds a page the way it was left.
        expect(first.over, isFalse);
      });

      testWidgets('a page at the side comes to the middle, and does not turn', (tester) async {
        await open(tester, more: [others()]);
        await tester.tapAt(Offset(size.width - 5, tester.getRect(_paper).center.dy));
        await settle(tester, 1400);
        expect(_at(tester), 1);
        expect([for (final s in tester.stateList<OverleafState>(find.byType(Overleaf))) s.over], [false, false]);
      });

      testWidgets('whoever only listens has one button, and hears the numbers on both sides', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(tester, more: [others()]);
        final numbers = find.bySemanticsLabel(RegExp('Contra a casa: 9 a 14.*${GameMode.classic.texto.nome}: 4 a 3.*Saque mais rápido, Ana: 231 ms.*Melhor sequência, Ana: 3.*Melhor sequência, Beto: 2', dotAll: true));
        for (final over in const [false, true, false]) {
          expect(_it(tester).over, over);
          expect(find.bySemanticsLabel(label), findsOneWidget);
          expect(find.bySemanticsLabel(kind == 'the page' ? Rotulo.virarFolhinha : Rotulo.virarPagina), findsNothing);
          expect(find.bySemanticsLabel(RegExp('^A folhinha: ')), findsOneWidget);
          expect(numbers, findsOneWidget);
          // What is on the side that is away cannot be reached.
          expect(find.bySemanticsLabel(Rotulo.revanche), kind == 'the page' && over ? findsNothing : findsOneWidget);
          expect(find.bySemanticsLabel(Rotulo.apagarPagina), kind == 'the page' && over ? findsNothing : findsOneWidget);
          final node = tester.getSemantics(find.bySemanticsLabel(label)), box = tester.getSize(find.bySemanticsLabel(label));
          expect(node.flagsCollection.isButton, isTrue);
          expect(box.shortestSide, greaterThanOrEqualTo(88));
          _press(tester, find.bySemanticsLabel(label));
          await settle(tester, 700);
        }
        semantics.dispose();
      });

      testWidgets('there is enough of it for a finger', (tester) async {
        await open(tester);
        for (final e in find.byType(OverleafTouch).evaluate()) {
          expect(e.size!.shortestSide, greaterThanOrEqualTo(88));
        }
        expect(find.byType(OverleafTouch), findsWidgets);
      });

      testWidgets('nothing is painted on the way', (tester) async {
        await open(tester);
        final painted = <Object>[];
        Bakery.onPaint = (key, _) => painted.add(key);
        addTearDown(() => Bakery.onPaint = null);
        for (var i = 0; i < 2; i++) {
          await tester.tapAt(_spot(tester));
          for (var ms = 0; ms < 1000; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        expect(_it(tester).over, isFalse);
        expect(painted, isEmpty);
      });

      testWidgets('it is heard when a finger turns it, and not when it goes back by itself', (tester) async {
        final heard = <String>[];
        UiSounds.onSound = (name, _) => heard.add(name);
        UiSounds.onCue = (cue, _) => heard.add(cue.name);
        addTearDown(() => UiSounds.onSound = UiSounds.onCue = null);
        await open(tester, more: [others()]);
        heard.clear();
        await tester.tapAt(_spot(tester));
        await settle(tester, 700);
        expect(heard, ['paper_turn', 'cardLand']);
        heard.clear();
        await tester.dragFrom(_spot(tester), Offset(-size.width * .6, 0));
        await settle(tester, 1400);
        expect(heard, ['cardSlide'], reason: 'that is the page that comes');
      });

      testWidgets('the corner calls once, and lies down again', (tester) async {
        await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
        await show(tester, book(pairOf(), more: [others()]));
        final paper = _it(tester);
        Future<double> most(int ms) async {
          var top = 0.0;
          for (var t = 0; t < ms; t += 25) {
            await tester.pump(const Duration(milliseconds: 25));
            top = math.max(top, paper.corner);
          }
          return top;
        }

        expect(await most(900), closeTo(1, .01), reason: 'not while the page is still arriving');
        expect(await most(1600), greaterThan(1.6));
        expect(paper.corner, closeTo(1, .01));
        await tester.dragFrom(_spot(tester), Offset(-size.width * .6, 0));
        await settle(tester, 1400);
        await tester.dragFrom(Offset(size.width * .5, tester.getRect(_paper).center.dy), Offset(size.width * .6, 0));
        await settle(tester, 1000);
        expect(_it(tester), paper);
        expect(await most(2400), closeTo(1, .01));
      });

      testWidgets('with less movement on the phone one side fades into the other, and nothing calls', (tester) async {
        await prepare(tester, physical: size * 2, dpr: 2, sharp: false);
        await show(tester, Builder(builder: (context) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: book(pairOf()))));
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          expect(_it(tester).corner, closeTo(1, .001));
        }
        final before = await pixels(tester);
        await tester.tapAt(_spot(tester));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final it = _it(tester);
        expect((it.turning, it.faint), (true, true));
        final paper = tester.getRect(_paper), plate = tester.getRect(find.byType(PlateButton)).inflate(12);
        Rect? lit;
        final half = await pixels(tester);
        for (var i = 0; i < before.rgba.length; i += 4) {
          if ((before.rgba[i] - half.rgba[i]).abs() < 24) continue;
          final at = Offset((i ~/ 4 % before.width) / before.ratio, (i ~/ 4 ~/ before.width) / before.ratio), dot = Rect.fromLTWH(at.dx, at.dy, 1, 1);
          // The gleam on the plate goes on.
          if (!plate.overlaps(dot)) lit = lit == null ? dot : lit.expandToInclude(dot);
        }
        expect(paper.inflate(12).expandToInclude(lit!), paper.inflate(12), reason: 'it stays where it is');
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 20));
        expect((it.turning, it.over), (false, true));
        expect(tester.takeException(), isNull);
      });

      testWidgets('its thumb still tears the page out, and a debt is still struck out', (tester) async {
        final ledger = await open(tester);
        final slip = find.bySemanticsLabel(RegExp('a louça da semana.*${Rotulo.pagou}'));
        // Over and back first: what was there before is there again.
        for (var i = 0; i < 2; i++) {
          await tester.tapAt(_spot(tester));
          await settle(tester, 700);
        }
        final pay = await tester.startGesture(tester.getRect(slip).centerRight - const Offset(9, 0));
        await settle(tester, 1300);
        await pay.up();
        await settle(tester, 1500);
        expect(ledger.recent.single.debts.single.times, 1);
        final seal = tester.getRect(find.bySemanticsLabel(Rotulo.apagarPagina)), hand = await tester.startGesture(seal.centerRight - const Offset(18, 0));
        await settle(tester, 300);
        if (kind == 'the page') {
          // Not out of the hand that is tearing it out.
          await tester.tapAt(_spot(tester));
          await settle(tester, 100);
          expect((_it(tester).turning, _it(tester).over), (false, false));
        }
        await settle(tester, 800);
        await hand.up();
        await settle(tester, 1500);
        expect(ledger.recent, isEmpty);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('the back of it can be read', (tester) async {
    final low = <String, double>{};
    for (final (name, size, debts, house) in const [('calendar', Size(407, 904), true, true), ('rows', Size(430, 932), true, false), ('page', Size(375, 667), true, true), ('house', Size(375, 667), false, true)]) {
      await prepare(tester, physical: size * 3, dpr: 3);
      await show(tester, ColoredBox(color: const Color(0xFF000000), child: book(pairOf(debts: debts, house: house))));
      await settle(tester, 2600);
      await tester.tapAt(_spot(tester));
      await settle(tester, 900);
      // The calendar has a test of its own.
      final leaves = find.byWidgetPredicate((w) => w is Semantics && (w.properties.label ?? '').startsWith(Rotulo.folhinha)), other = name == 'page' ? tester.getRect(leaves) : Rect.zero;
      final shot = await pixels(tester), paper = tester.getRect(_paper), k = size.width / 1000, inside = find.byType(CalendarCard).evaluate().isNotEmpty ? paper.deflate(10 * k) : Rect.fromLTRB(paper.left, paper.top + 210 * k, paper.right, paper.bottom - 96 * k);
      // Line by line down each column of the page: what each of the two has, and what it is.
      for (final (what, from, to) in const [('mine', 56.0, 160.0), ('what', 250.0, 550.0), ('theirs', 640.0, 744.0)]) {
        final left = tester.getRect(find.byType(Deck)).center.dx - 400 * k, x0 = left + from * k, x1 = left + to * k;
        double? top;
        for (var y = inside.top; y < inside.bottom; y += 1 / 3) {
          var dark = 0;
          for (var x = x0; x < x1; x += 1 / 3) {
            if (shot.light((x * 3).round(), (y * 3).round()) < .16) dark++;
          }
          if (dark > 5) {
            top ??= y;
          } else if (top != null) {
            final line = Rect.fromLTRB(x0, top, x1, y), high = (y - top) / k;
            top = null;
            if (high < 20 || high > 90 || line.overlaps(other)) continue;
            low['$name $what'] = math.min(low['$name $what'] ?? 99, shot.contrast(line.inflate(3 * k)));
          }
        }
      }
    }
    // ignore: avoid_print
    print('THE BACK ${low.map((k, v) => MapEntry(k, v.toStringAsFixed(1)))}');
    expect(low.keys, containsAll(['calendar mine', 'calendar what', 'calendar theirs', 'rows mine', 'rows what', 'page mine', 'page what', 'page theirs', 'house mine', 'house what']));
    expect(low.values, everyElement(greaterThan(4.5)));
  });

  // The first of January: red pencil round a red number, beside the red line where a month ends.
  testWidgets('the ring round today keeps clear of the end of a month', (tester) async {
    await prepare(tester, physical: const Size(800, 400) * 2, dpr: 2);
    for (final today in const [Day(2027, 1, 1), Day(2027, 1, 2), Day(2027, 1, 3), Day(2027, 2, 1), Day(2027, 3, 1), eve]) {
      final page = Ledger.fromJson({'pages': [pairOf(today: today)]}).recent.single, c = LeafCalendar.of(page, today)!, r = Rect.fromLTWH(34, 30, 732, LeafCalendar.heightOf(3));
      await show(tester, ColoredBox(key: UniqueKey(), color: const Color(0xFFFFFFFF), child: CustomPaint(size: const Size(800, 400), painter: _Art((canvas) => c.paint(canvas, r, 3)))));
      await tester.pump();
      final shot = await pixels(tester), n = today.number - c.from(3).number, x = r.left + 18 + (n % 7) * (732 - 36) / 7, y = r.top + 112 + n ~/ 7 * 64;
      expect(n, inInclusiveRange(0, 20));
      bool red(double x, double y) {
        final o = ((y * 2).round() * shot.width + (x * 2).round()) * 4;
        return shot.rgba[o] - shot.rgba[o + 1] > 70;
      }

      // From the line to the number and from the line above down to it: how often red begins.
      int times(Iterable<bool> all) {
        var count = 0, before = false;
        for (final now in all) {
          if (now && !before) count++;
          before = now;
        }
        return count;
      }

      final across = times([for (var d = -8.0; d < 18; d += .5) red(x + d, y + 34)]), down = times([for (var d = -8.0; d < 13; d += .5) red(x + 32, y + d)]);
      final first = today.day == 1 && n % 7 > 0, over = today.day <= 7 && n >= today.day - 1 && !(today.day == 1 && n == 0);
      expect(across, first ? 2 : 1, reason: '$today: ${first ? 'the line, and then the ring' : 'only the ring'}');
      expect(down, over ? 2 : 1, reason: '$today, from above');
    }
  });
}

class _Art extends CustomPainter {
  final void Function(Canvas canvas) art;
  _Art(this.art);

  @override
  void paint(Canvas canvas, Size size) => art(canvas);

  @override
  bool shouldRepaint(_Art old) => true;
}
