import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The ritual of the seven letters (`docs/CARTAS.md`, section 2), through the
/// real director.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Sim sit(Gift gift, {GameMode mode = GameMode.classic, List<Gift>? read, bool hands = false}) {
    final s = Sim(gift == Gift.house ? GameMode.house : mode, 4, gifts: {...Gift.values.take(gift.index)})..hands = hands;
    s.d.onLetter = read?.add;
    s.d.play(sealed: gift, guise: mode);
    return s;
  }

  test('one thumb warms the wax, and only two break it', () async {
    final read = <Gift>[], s = sit(Gift.saint, read: read), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d.thumbDown(0, s.now);
    await s.run(6);
    expect(d.letter!.step, LetterStep.sealed);
    expect(s.stage.seal!.warm[0], greaterThan(.9));
    expect(s.stage.seal!.warm[1], 0);
    expect(s.stage.seal!.crack, 0);

    // Letting go halfway cools it down.
    d.thumbDown(1, s.now);
    await s.run(.5);
    expect(s.stage.seal!.crack, inExclusiveRange(.3, .8));
    d.thumbUp(1, s.now);
    await s.run(1);
    expect(s.stage.seal!.crack, 0);
    expect(read, isEmpty);

    d.thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading, within: 5);
    expect(s.stage.seal, isNull);
    expect(read, isEmpty, reason: 'nobody has read it yet');
  });

  test('a thumb brings all the ink at once, and two turn the page', () async {
    final read = <Gift>[], s = sit(Gift.saint, read: read), d = s.d;
    Future<void> both(bool Function() then) async {
      await s.until(() => d.marks != null);
      d
        ..thumbDown(0, s.now)
        ..thumbDown(1, s.now);
      await s.until(then, within: 4);
      d
        ..thumbUp(0, s.now)
        ..thumbUp(1, s.now);
    }

    await both(() => d.letter!.step == LetterStep.opening);
    await s.until(() => d.letter!.step == LetterStep.reading);
    final from = s.t;
    await s.run(.3);
    expect(d.letter!.written, isFalse);
    d.thumbDown(1, s.now);
    expect(d.letter!.written, isTrue);
    d.thumbUp(1, s.now);
    await both(() => d.letter!.step == LetterStep.gift);
    expect(read, [Gift.saint], reason: 'both have seen what came with it');
    await both(() => d.letter == null);
    expect(s.t - from, lessThan(6), reason: 'whoever wants to play passes by in five seconds');
    expect(s.stage.props, isEmpty);

    // What came along is on both trays from the first load on.
    s.hands = true;
    await s.until(() => s.m.loads == 1 && d.phase == Phase.turn && d.open);
    for (final p in const [0, 1]) {
      expect(s.m.items[p], contains(Item.saint));
    }
    expect(read, [Gift.saint]);
  });

  test('getting up before the page is turned leaves the letter for another night', () async {
    final read = <Gift>[], s = sit(Gift.tab, read: read), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading);
    d.end(After.leave);
    await s.run(5);
    expect(read, isEmpty);
  });

  for (final gift in Gift.values) {
    test('letter ${gift.index + 1} is opened by the bots, and the match that follows ends', () async {
      final read = <Gift>[], moods = <Mood>{}, s = Sim(gift == Gift.house ? GameMode.house : GameMode.classic, 11, gifts: {...Gift.values.take(gift.index)});
      s.stage
        ..mood = Mood.classic
        ..addListener(() => moods.add(s.stage.mood));
      s.d.onLetter = read.add;
      await s.play(seed: 11, sealed: gift, guise: GameMode.classic);
      expect(read, [gift]);
      expect(moods, {Mood.classic, if (gift == Gift.house) Mood.house});
      if (gift == Gift.laws) expect(s.m.log, isNotEmpty);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('the last words of the seventh are followed by silence', () async {
    final s = sit(Gift.owners), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading);
    await s.until(() => d.letter!.written, within: 20);
    final from = s.t;
    await s.until(() => d.marks != null, within: 8);
    expect(s.t - from, greaterThan(3), reason: 'they were told to look up');
    expect(d.caption, isNull);
  });

  test('every letter opens before anybody has to draw, whatever the mode', () async {
    for (final mode in GameMode.values) {
      if (mode == GameMode.house) continue;
      final s = sit(Gift.lawful, mode: mode, hands: true), d = s.d;
      var drawn = false;
      await s.until(() {
        drawn = drawn || d.draw != null;
        expect(drawn && d.letter != null, isFalse, reason: mode.name);
        return drawn;
      }, within: 90);
    }
    expect(Gift.lawful.carta.corpo, startsWith('O'));
  });
}
