import 'package:chumbo/app/shell.dart';
import 'package:chumbo/game/rules.dart' hide Shell;
import 'package:chumbo/ui/leaf.dart';
import 'package:chumbo/ui/screens/cellar_mouth.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/screens/title_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../ui/kit.dart';

/// The calendar on the wall of the phone: what the game tells it, and when. The one that hangs
/// there is `LeafWidget.kt`.
void main() {
  final told = <(String, Object?)>[];
  var nail = true;

  /// The whole game from [entry], on a phone that answers for its wall, until it is at [place].
  Future<void> open(WidgetTester tester, String entry, Type place) async {
    await prepare(tester, sharp: false);
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    // What it keeps from an earlier test waits for a clock that has stopped.
    rootBundle.clear();
    told.clear();
    nail = true;
    final wire = tester.binding.defaultBinaryMessenger;
    const phone = MethodChannel('chumbo/screen');
    wire.setMockMethodCallHandler(phone, (call) async {
      if (call.method == 'edges' || call.method == 'steady') return null;
      told.add((call.method, call.arguments));
      return call.method == 'nail' ? nail : null;
    });
    addTearDown(() => wire.setMockMethodCallHandler(phone, null));
    wire.setMockStreamHandler(const EventChannel('dev.fluttercommunity.plus/sensors/accelerometer'), MockStreamHandler.inline(onListen: (_, _) {}));
    wire.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/sensors/method'), (_) async => null);
    await show(tester, Shell(entry: entry));
    for (var i = 0; find.byType(place).evaluate().isEmpty; i++) {
      if (i > 2000) fail('never got to $place');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  void turn(WidgetTester tester, List<AppLifecycleState> to) => to.forEach(tester.binding.handleAppLifecycleStateChanged);
  const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused], back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

  /// Nothing of it keeps ticking after the test.
  Future<void> shut(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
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
    await shut(tester);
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
      await shut(tester);
    }
  });
}
