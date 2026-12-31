import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/leaf.dart';
import 'package:chumbo/ui/screens/cellar_mouth.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'phone.dart';

/// The calendar on the wall of the phone: what the game tells it, and when. The one that hangs
/// there is `LeafWidget.kt`.
void main() {
  final told = <(String, Object?)>[];
  var nail = true;

  /// The whole game from [entry], on a phone that answers for its wall, until it is at [place].
  Future<void> open(WidgetTester tester, String entry, Type place) {
    told.clear();
    nail = true;
    return openGame(tester, entry, place, answers: (call) {
      if (call.method == 'edges' || call.method == 'steady') return null;
      told.add((call.method, call.arguments));
      return call.method == 'nail' ? nail : null;
    });
  }

  testWidgets('it is offered to whoever asks a torn leaf for another, until it hangs there', (tester) async {
    await open(tester, 'seats-house+gifts+step4+torn4', SeatsScreen);
    final today = Day.today().number, pad = find.byType(LeafPad).last;
    List<bool> offered() => [for (final p in tester.widgetList<DayPlate>(find.byType(DayPlate))) p.nail];
    expect(told.toSet(), {('nail', null)}, reason: 'it looks for a wall, and says nothing yet');

    await tester.tap(pad);
    await settle(tester, 1000);
    expect(offered(), [true, true]);
    told.clear();
    await tester.tap(pad);
    await settle(tester, 100);
    expect([for (final (what, _) in told) what], ['leaf', 'hang'], reason: 'how it goes first, and then the nail');
    expect(told.first.$2, {'day': today, 'steps': 3});

    // They said yes to the phone, and come back.
    nail = false;
    turn(tester, [...away, ...back]);
    await settle(tester, 300);
    await tester.tap(pad);
    await settle(tester, 1000);
    expect(offered(), [false, false]);
    told.clear();
    await tester.tap(pad);
    await settle(tester, 100);
    expect(told, isEmpty);
    await shutGame(tester);
  });

  testWidgets('names that somebody tries on, and leaves, have torn nothing', (tester) async {
    await open(tester, 'seats-house+gifts+step4+torn4', SeatsScreen);
    List<String> names() => tester.widget<SeatsScreen>(find.byType(SeatsScreen)).names;
    final sat = names();
    tester.widget<SeatsScreen>(find.byType(SeatsScreen)).onShuffle();
    await settle(tester, 300);
    expect(names(), isNot(sat));
    told.clear();
    turn(tester, away);
    await tester.pump();
    expect(told.single.$1, 'leaf');
    expect(told.single.$2, {'day': Day.today().number, 'steps': 3});
    turn(tester, back);
    await shutGame(tester);
  });

  testWidgets('it is told when they leave, and not before', (tester) async {
    final today = Day.today().number;
    for (final (entry, day, steps) in [('title+gifts+torn4', today, 3), ('title+gifts+torn9', today, 8), ('title+gifts', -1, 0), ('title', -1, 0)]) {
      await open(tester, entry, TitleScreen);
      told.removeWhere((t) => t.$1 == 'nail');
      expect(told, isEmpty, reason: entry);
      turn(tester, away);
      await tester.pump();
      expect([for (final (what, how) in told) (what, how.toString())], [('leaf', {'day': day, 'steps': steps}.toString())], reason: entry);
      turn(tester, back);
      await shutGame(tester);
    }
  });
}
