import 'dart:convert';
import 'dart:math';

import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/app/shell.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/ledger_prefs.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart' hide Shell;
import 'package:chumbo/stage/bot.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/game_screen.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/first_bill.dart';
import 'package:chumbo/ui/hud/leaf_result.dart';
import 'package:chumbo/ui/hud/leaf_tag.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/leaf.dart';
import 'package:chumbo/ui/letters/key_switch.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../stage/sim.dart' show says;
import '../ui/kit.dart';

/// What two people do with a bill once they have read it.
enum Then {
  /// Both thumbs on the mark.
  again,

  /// Whoever lost picks another table.
  change,

  /// They get up, and sit down again from the title.
  leave,

  /// The game is swiped away with the bill on it, and opened again another time.
  sleep,

  /// There is something else to touch on it.
  stay,
}

/// Two people, and a phone that nobody has ever played on.
class Night {
  final WidgetTester tester;
  final Random _luck;

  /// What they make of the question on the house. Null leaves it to chance.
  final bool? right;

  /// They turn the key that makes every match worth something, as soon as there is one.
  final bool keen;

  /// Asked what whoever loses will owe, they agree on nothing.
  final bool idle;
  Night(this.tester, {required int seed, this.right, this.keen = false, this.idle = false}) : _luck = Random(seed);

  /// The match they are at, from 1; the one that the [first] letter comes to, and the [last]
  /// before the calendar, which the house takes over. A first match with a second round has
  /// its letter in between, and any other leaves it to the second.
  int match = 0;
  late final int first;
  int get last => first + Gift.house.index;

  /// What the table has done so far, and at which match: letters, after how many rounds, and
  /// all that became of each; questions on the house; and the sheet that asks what whoever
  /// loses will owe.
  final letters = <(int, int, Gift?)>[], steps = <List<LetterStep>>[], questions = <int>[], stakes = <int>{};
  LetterView? _letter;
  bool _asked = false;

  /// Matches that each of them has won off the other.
  final won = [0, 0];

  // ------------------------------------------------------------- the phone

  bool there(Type place) => find.byType(place).evaluate().isNotEmpty;
  List<T> all<T extends Widget>() => tester.widgetList<T>(find.bySubtype<T>()).toList();

  /// The table never moves by more than 50 ms in a frame.
  Future<void> frame([int? ms]) async {
    await tester.pump(Duration(milliseconds: ms ?? (there(GameScreen) ? 50 : 100)));
    if (there(GameScreen)) _see(table.director);
  }

  /// Frame after frame until [so]. Pictures are read by the real clock, which gets a moment on
  /// each of them.
  Future<void> until(bool Function() so, String what) async {
    final real = Stopwatch()..start();
    for (var n = 0; !so(); n++) {
      if (n > 1200 && real.elapsed > const Duration(seconds: 20)) fail('never got to $what');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await frame();
    }
  }

  Finder plate(String label) => find.byWidgetPredicate((w) => w is PlateButton && w.label == label);

  /// Where a finger may touch it, as soon as one can get to it.
  Future<Offset> reach(Finder what) async {
    await until(() => what.hitTestable().evaluate().isNotEmpty, '$what');
    return tester.getCenter(what.hitTestable().first);
  }

  Future<void> press(Finder what) async {
    await tester.tapAt(await reach(what));
    await frame();
  }

  Future<void> open() async {
    _ledger = null;
    await show(tester, const Shell());
    await reach(plate('JOGAR'));
  }

  /// The game is swiped away. What the phone has kept is all that the game knew.
  Future<void> close() async {
    Object? read(Ledger it) => jsonDecode(jsonEncode(it.toJson()));
    final knew = _ledger == null ? null : read(_ledger!);
    await tester.pumpWidget(const SizedBox());
    if (knew != null) expect(read(await Ledger.open(PrefsStore())), knew);
  }

  /// The one of the last table they sat at, since the game was opened.
  Ledger? _ledger;

  // ------------------------------------------------------------- the screens

  TitleScreen get title => tester.widget(find.byType(TitleScreen));
  SeatsScreen get seats => tester.widget(find.byType(SeatsScreen));

  /// From the title, or from the bill of the last match, by its poster: to their seats, or
  /// right to the table for whoever has them already.
  Future<void> choose(GameMode mode) async {
    if (there(TitleScreen)) await press(plate('JOGAR'));
    await until(() => there(ModeScreen), 'the posters');
    bool chosen() => tester.widget<ModeScreen>(find.byType(ModeScreen)).selected == mode;
    if (!chosen()) await press(find.descendant(of: find.byType(Belt), matching: find.byType(GestureDetector)).at(modeOrder.indexOf(mode)));
    await until(chosen, 'the poster of ${mode.name}');
    await press(plate('CONFIRMAR'));
    await until(() => there(SeatsScreen) || there(GameScreen), 'their seats');
  }

  Future<void> sit() async {
    if (keen && seats.stakes == false) {
      await press(find.byType(KeySwitch));
      expect(seats.stakes, true);
    }
    await press(plate('SENTAR'));
    await until(() => there(GameScreen), 'the table');
  }

  /// To the stairs, with the leaf of today off its block.
  Future<void> descend() async {
    await press(plate(Rotulo.descer));
    await until(() => there(GameScreen) && table.director.leafCard != null, 'the leaf on the table');
  }

  /// The same with a finger, which pulls it down slowly enough to be seen.
  Future<void> pull() async {
    final leaf = find.byType(LeafPad).last, finger = await tester.startGesture(await reach(leaf)), tall = tester.getRect(leaf).height;
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(Offset(0, tall / 10));
      await frame(50);
    }
    await until(() => there(GameScreen), 'the table');
    await finger.up();
  }

  /// Somebody holds the pad that says so for long enough, and both of them get up.
  Future<void> leave([String label = Rotulo.sair]) async {
    final d = table.director, finger = await tester.startGesture(await reach(find.byWidgetPredicate((w) => w is HoldPad && w.label == label)));
    await until(() => d.closed, label);
    await finger.up();
    await reach(plate('JOGAR'));
  }

  // ------------------------------------------------------------- the table

  GameScreenState get table => tester.state(find.byType(GameScreen));
  Director? _at;

  /// How far the clock of the fingers is ahead of the frames.
  Duration _ahead = Duration.zero;

  void _see(Director d) {
    if (!identical(d, _at)) {
      _at = d;
      match++;
      _ledger = tester.widget<GameScreen>(find.byType(GameScreen)).ledger!;
    }
    // Whoever has the hands leaves the bill to people. And to get the question wrong, it is
    // enough that nobody lets go.
    if (d.phase == Phase.over || right == false && d.treating && d.front?.state == StepState.asking) table.bot = null;
    if (d.staking != null) stakes.add(match);
    if (d.treating && !_asked) questions.add(match);
    _asked = d.treating;
    final it = d.letter;
    if (it == null) return;
    if (!identical(it, _letter)) {
      _letter = it;
      letters.add((match, d.match.round, it.gift));
      steps.add([]);
    }
    if (steps.last.lastOrNull != it.step) steps.last.add(it.step);
  }

  /// The table moves twenty times a second, and what lies around it is built once every two:
  /// as in a demo that skips its first part.
  Future<void> _hurry(bool Function() enough) async {
    final t = table, d = t.director;
    for (var i = 0; i < 40 && !enough(); i++) {
      _ahead += const Duration(milliseconds: 50);
      t.stage.tick(.05);
      d.tick(.05);
      if (!t.stage.paused) t.bot?.tick(.05);
      for (var n = 0; n < 8; n++) {
        await null;
      }
      _see(d);
    }
    await frame(33);
  }

  /// How the table asked them for one more question, for how many seconds it did before the
  /// room changed, and for how many of those it lay on paper in front of both.
  String? offer;
  double said = 0, lain = 0;

  /// One match, from the first light to a bill that lies still.
  Future<Director> play() async {
    final t = table, d = t.director, m = d.match, from = t.stage.time;
    void goesOn() {
      if (t.stage.time - from > 3600) fail('match $match has stopped at ${d.phase}');
    }

    d.now = () => SchedulerBinding.instance.currentSystemFrameTimeStamp + _ahead;
    // Two people who will get the question right take care that night.
    t.bot = right == true && match == 2 ? Bot(d, rng: _luck, folly: 0, blur: 0) : Bot(d, rng: _luck);
    while (!m.matchOver) {
      goesOn();
      if (idle && d.staking != null) await _nothing(d);
      await _hurry(() => m.matchOver || idle && d.staking != null);
    }
    // Between the last shot of the second match and the question there is something to read.
    while (match == 2 && t.stage.mood != Mood.house && d.ending == null) {
      goesOn();
      final line = d.caption?.text, at = t.stage.time, lies = all<CaptionStrip>().where((it) => it.text == line).length == 2;
      await frame();
      if (t.stage.mood == Mood.house || !says(Fala.cortesia, line)) continue;
      offer = line;
      said += t.stage.time - at;
      if (lies) lain += t.stage.time - at;
    }
    while (d.ending == null) {
      goesOn();
      await _hurry(() => d.ending != null);
    }
    if (m.mode != GameMode.house) won[m.matchWinner]++;
    printOnFailure('match $match, ${m.mode.name}: a bill after ${(t.stage.time - from).round()} s, treated ${d.treated}, won $won');
    for (var i = 0; i < 40; i++) {
      await frame();
    }
    return d;
  }

  /// Both of them touch the last line, which is nothing at all.
  Future<void> _nothing(Director d) async {
    final bot = table.bot, line = find.byKey(ValueKey(('stake', d.staking!.options.length - 1)));
    table.bot = null;
    await until(() => line.hitTestable().evaluate().length == 2, 'the last line');
    for (final i in const [0, 1]) {
      await tester.tap(line.at(i));
    }
    await until(() => d.staking == null, 'an agreement');
    table.bot = bot;
  }

  /// The letter that waits for them is read and put away, by whoever has the hands.
  Future<void> letterRead() async {
    final d = table.director;
    d.now = () => SchedulerBinding.instance.currentSystemFrameTimeStamp + _ahead;
    table.bot = Bot(d, rng: _luck);
    for (var n = 0; d.letter == null || d.letter!.step != LetterStep.leaving; n++) {
      if (n > 200) fail('no letter was put away');
      await _hurry(() => d.letter?.step == LetterStep.leaving);
    }
    await _hurry(() => d.letter == null);
    table.bot = null;
  }

  // ------------------------------------------------------------- the night

  /// The letter that comes to match [n], if any does, and the matches to go after this one
  /// until the letter that brings the calendar: null once that has come.
  Gift? _due(int n) => n < first || n > last ? null : Gift.values[n - first];
  int? get _wait => match < last ? last - match - 1 : null;

  /// From the first title to the first bill against the house: the tables they choose, and
  /// what they do with each bill.
  Future<void> evening(List<(GameMode, Then)> tables) async {
    first = tables.first.$1.winsNeeded > 1 ? 1 : 2;
    expect(tables.length, last, reason: 'the letter of the house takes over the last of them');
    expect([title.leaf, title.leafIn, title.torn, title.letter], [null, null, null, false]);
    for (final (mode, then) in tables) {
      if (!there(GameScreen)) await choose(mode);
      if (there(SeatsScreen)) await sit();
      final d = await play();
      expect(d.match.mode, match < last ? mode : GameMode.house);
      _reads(d);
      switch (then) {
        case Then.again:
          final thumbs = [for (final i in const [0, 1]) await tester.startGesture(tester.getCenter(find.byType(ThumbMark).at(i)))];
          await until(() => table.director != d, 'a rematch');
          for (final it in thumbs) {
            await it.up();
          }
        case Then.change:
          await press(plate(Rotulo.trocarModo));
          await until(() => there(ModeScreen), 'the posters');
        case Then.leave:
          await leave();
        case Then.sleep:
          await close();
          await open();
        case Then.stay:
      }
      if (there(TitleScreen)) _hangs();
    }
    expect(letters, [for (var n = first; n <= last; n++) (n, n == 1 ? 1 : 0, _due(n))]);
    expect(steps, everyElement(LetterStep.values));
    expect(offer, isNotNull, reason: 'nobody was asked before the room changed');
    final needs = Dito(Fala.cortesia, offer!, null).tempo;
    expect(said, greaterThan(needs - .01), reason: offer);
    // The strip that lay there before it leaves first, and that comes off its time.
    expect(lain, greaterThan(needs - .2), reason: offer);
  }

  /// The bill that lies in front of both.
  void _reads(Director d) {
    final next = _due(match + 1)?.carta.chegou, seats = all<SeatResult>();
    expect([for (final it in all<EndBill>()) it.arrived], [next, next]);
    expect([for (final it in all<LeafTag>()) it.wait], [if (match > 1) ...[_wait, _wait]]);
    // Only the second match ends with the question, and whoever lost it reads what came of it.
    expect(d.treated, match == 2 ? right ?? isNotNull : isNull);
    expect([for (final it in seats) it.treated], [for (final it in seats) it.won ? null : d.treated]);
    expect([all<HouseStamp>().length, all<Surcharge>().length], [d.treated == true ? 1 : 0, d.treated == false ? 1 : 0]);
    // What they have won off each other is no score against the house.
    final scores = all<BillScore>(), house = d.match.mode == GameMode.house ? (d.match.houseBill.won ? [1, 0] : [0, 1]) : null;
    int off(String name) => won[d.names.indexOf(name)];
    expect(scores.length, 2);
    expect([for (final it in scores) [it.mine, it.theirs]], [for (final it in scores) house ?? [off(it.me), off(it.rival)]]);
  }

  /// The calendar in the bar between two matches: behind a seal since the question, and whole
  /// after the letter that brings it.
  void _hangs() {
    expect([title.leaf, title.leafIn, title.torn, title.letter], match < 2 ? [null, null, null, true] : [Day.today(), _wait, null, match < last]);
    expect([for (final it in all<LeafPad>()) it.wait], [if (match > 1) _wait]);
    // The first time it is whole, the table speaks of nothing else.
    if (match == last) expect(falas[Fala.aberturaFolha], contains(title.pending));
  }

  /// The same with the leaf of today torn as far as [mark]: it says that there is one tomorrow.
  void torn(DayMark mark) {
    expect([title.leaf, title.leafIn, title.torn?.toJson(), title.letter], [Day.today(), null, mark.toJson(), false]);
    expect([for (final it in all<LeafPad>()) it.torn?.toJson()], [mark.toJson()]);
    expect(all<Pressable>().where((it) => it.label?.contains(Rotulo.amanhaTemOutra) ?? false), isNotEmpty);
  }
}

/// The first night of a phone, from a title that nobody has played from to a calendar with its
/// first leaf torn, through the real [Shell]: no entry, and nothing kept.
///
/// A rehearsal begins in the middle, with a ledger made up for it, and what happens once in a
/// life hid there for two versions: nobody had the time to read the invitation to the question
/// on the house, and the first bill against it had the score of the two people against each
/// other. Here the table knows nothing but what was played before.
///
/// Fingers go through the screens, and the [Bot] of the demos has the hands during a match. A
/// table that is not rehearsing takes no seed: the one of a [Night] rules the hands alone, and
/// no two runs are the same night. All of this has to hold in any of them.
void main() {
  /// Whatever happens on a phone that remembers [kept], or has never been played on.
  Future<void> phone(WidgetTester tester, Future<void> Function() live, {Map<String, Object?>? kept}) async {
    // What the game has to say only matters when something is wrong.
    final aloud = debugPrint;
    debugPrint = (text, {wrapWidth}) => printOnFailure('$text');
    try {
      await prepare(tester, sharp: false);
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
      if (kept != null) await PrefsStore().write(jsonEncode(kept));
      // What it keeps from an earlier test waits for a clock that has stopped.
      rootBundle.clear();
      final wire = tester.binding.defaultBinaryMessenger;
      wire.setMockStreamHandler(const EventChannel('dev.fluttercommunity.plus/sensors/accelerometer'), MockStreamHandler.inline(onListen: (_, _) {}));
      wire.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/sensors/method'), (_) async => null);
      await live();
    } finally {
      debugPrint = aloud;
    }
  }

  void night(
    String name,
    Night Function(WidgetTester tester) people, {
    required List<(GameMode, Then)> tables,
    required Set<int> stakes,
    required Future<void> Function(Night n) leaf,
  }) => testWidgets(name, (tester) => phone(tester, () async {
    final n = people(tester);
    await n.open();
    await n.evening(tables);
    expect(n.stakes, stakes);
    await leaf(n);
    await n.close();
    expect(n.questions, [2], reason: 'one question on the house in the life of a phone');
  }));

  night(
    'the same table all night, and the leaf off the wall',
    (tester) => Night(tester, seed: 1, right: true, keen: true),
    tables: const [(GameMode.classic, Then.again), (GameMode.classic, Then.leave), (GameMode.classic, Then.leave), (GameMode.classic, Then.leave), (GameMode.classic, Then.leave)],
    // With the letter that brings them, then each time they sit down, and never against the house.
    stakes: {2, 3, 4},
    leaf: (n) async {
      await n.press(find.byType(LeafPad));
      await n.descend();
      // They get up before the first question. There is one a day all the same.
      expect(await n.tester.binding.handlePopRoute(), true);
      await n.leave(Rotulo.levantar.toUpperCase());
      n.torn(DayMark(Day.today()));
      await n.close();
      await n.open();
      n.torn(DayMark(Day.today()));
    },
  );

  night(
    'another table each time, and the leaf off the bill',
    (tester) => Night(tester, seed: 2, right: false, idle: true),
    tables: const [(GameMode.quick, Then.change), (GameMode.bluff, Then.sleep), (GameMode.chaos, Then.leave), (GameMode.classic, Then.again), (GameMode.classic, Then.stay)],
    stakes: {2},
    leaf: (n) async {
      // The strip under the bill, clear of the mark.
      await n.tester.tapAt(n.tester.renderObject<RenderBox>(find.byType(LeafTag).last).localToGlobal(const Offset(120, 75)));
      await n.until(() => n.there(SeatsScreen), 'the stairs');
      await n.pull();
      final mark = (await n.play()).match.mark!;
      expect([for (final it in n.all<LeafResult>()) it.leaf.toJson()], [mark.toJson(), mark.toJson()]);
      await n.leave();
      n.torn(mark);
      await n.close();
      await n.open();
      n.torn(mark);
    },
  );

  night(
    'a single round first, and the leaf from the poster',
    (tester) => Night(tester, seed: 3),
    tables: const [(GameMode.wager, Then.leave), (GameMode.chaos, Then.leave), (GameMode.bluff, Then.change), (GameMode.quick, Then.leave), (GameMode.wager, Then.leave), (GameMode.classic, Then.leave)],
    stakes: {3},
    leaf: (n) async {
      await n.choose(GameMode.house);
      expect([n.seats.leaf, n.seats.leafChosen], [Day.today(), false]);
      await n.press(find.byType(LeafPad).last);
      await n.descend();
      // The phone goes away with the leaf on the table: it was torn as they sat down.
      await n.close();
      await n.open();
      n.torn(DayMark(Day.today()));
    },
  );

  testWidgets('another night: what they wrote to each other is announced until they read it', (tester) => phone(tester, kept: {
    'matches': 99,
    'opened': Gift.values.length,
    'owners': ['Ana', 'Beto'],
    'night': '2026-12-24T22:10:00',
    'names': ['Ana', 'Beto'],
    'pages': samplePages(Cellar.door, Day.today())..first.addAll(sampleLetters(own: 0)),
  }, () async {
    final n = Night(tester, seed: 4);
    await n.open();
    expect((n.title.letter, says(Fala.cartaEspera, n.title.pending)), (true, true));
    await n.choose(GameMode.classic);
    await n.sit();
    await n.letterRead();
    expect(n.steps, [LetterStep.values.where((it) => it != LetterStep.gift)], reason: 'it brings nothing but what it says');
    // They get up in the middle of that match, and the bar has no letter for them any more.
    expect(await tester.binding.handlePopRoute(), true);
    await n.leave(Rotulo.levantar.toUpperCase());
    expect((n.title.letter, says(Fala.cartaEspera, n.title.pending)), (false, false));
    await n.close();
    await n.open();
    expect(n.title.letter, false);
    await n.close();
  }));
}
