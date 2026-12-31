import 'package:chumbo/app/shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../ui/kit.dart';

/// The whole game from [entry], until it is at [place], on a phone with nothing but [kept] in
/// it. What the game asks of the phone goes to [answers].
Future<void> openGame(WidgetTester tester, String entry, Type place, {Map<String, Object> kept = const {}, Object? Function(MethodCall call)? answers}) async {
  await prepare(tester, sharp: false);
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.withData(kept);
  // What it keeps from an earlier test waits for a clock that has stopped.
  rootBundle.clear();
  final wire = tester.binding.defaultBinaryMessenger;
  const screen = MethodChannel('chumbo/screen');
  wire.setMockMethodCallHandler(screen, (call) async => answers?.call(call));
  addTearDown(() => wire.setMockMethodCallHandler(screen, null));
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

/// Somebody leaves the game for something else, and comes back to it.
const away = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused], back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];
void turn(WidgetTester tester, List<AppLifecycleState> to) => to.forEach(tester.binding.handleAppLifecycleStateChanged);

/// Nothing of it keeps ticking after the test.
Future<void> shutGame(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 20));
}
