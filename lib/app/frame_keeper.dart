import 'dart:math';
import 'dart:ui' show FramePhase;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much this phone can take, from best to plainest.
enum Power {
  /// The fastest refresh rate the screen has.
  full,

  /// An even 60 Hz, which looks better than an uneven 90.
  steady,

  /// 60 Hz without film grain and lens effects.
  light,
}

/// Watches the frames while the table is up and steps down when the phone
/// cannot keep the pace. What it learns is kept for the next time, but not for
/// ever: a phone that was charging, saving its battery or still busy with the
/// installation is not a slow phone. It gets another chance the next day, and
/// each time it does not make it the one after that waits twice as long.
class FrameKeeper {
  static const _screen = MethodChannel('chumbo/screen'), _key = 'power', window = 180;

  final power = ValueNotifier(Power.full);
  final _stamps = <int>[];
  int _slow = 0, _even = 0;
  bool _watching = false;

  /// Nights in which it had to step down, and whether this is one of them.
  int _bad = 0;
  bool _counted = false;

  Future<void> open() async {
    if (kIsWeb) return;
    try {
      final p = SharedPreferencesAsync();
      recall(await p.getInt(_key), await p.getInt('$_key.nights') ?? 0, await p.getInt('$_key.day'), today);
    } catch (_) {}
    if (power.value != Power.full) _ask();
  }

  static int get today => DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

  /// Where a phone starts on day [now], if it was left at [step] on day [since] after
  /// so many bad [nights].
  @visibleForTesting
  void recall(int? step, int nights, int? since, int now) {
    _bad = nights;
    if (step == null || since == null || (now - since).abs() >= 1 << (nights - 1).clamp(0, 6)) return;
    power.value = Power.values[step.clamp(0, Power.values.length - 1)];
  }

  /// Only the table is measured: it is the heaviest place and never stands still.
  set watching(bool on) {
    if (on == _watching || kIsWeb || kDebugMode) return;
    _watching = on;
    _stamps.clear();
    _slow = 0;
    on ? SchedulerBinding.instance.addTimingsCallback(_look) : SchedulerBinding.instance.removeTimingsCallback(_look);
  }

  void _look(List<FrameTiming> batch) {
    final hz = WidgetsBinding.instance.platformDispatcher.views.first.display.refreshRate;
    judge([for (final f in batch) f.timestampInMicroseconds(FramePhase.vsyncStart)], hz);
  }

  /// Takes the moments, in microseconds, at which frames started. Two slow
  /// windows in a row cost one step of [power].
  @visibleForTesting
  void judge(List<int> stamps, double hz) {
    _stamps.addAll(stamps);
    if (_stamps.length < window || power.value == Power.light) return;
    var time = 0, frames = 0;
    for (var i = 1; i < _stamps.length; i++) {
      final d = _stamps[i] - _stamps[i - 1];
      // Longer gaps are pauses, not pace.
      if (d <= 0 || d > 100000) continue;
      time += d;
      frames++;
    }
    _stamps.clear();
    if (frames < window / 2) return;
    final screen = hz > 1 ? hz : 60.0, goal = power.value == Power.full ? screen : min(screen, 60.0);
    final slow = frames * 1e6 / time < goal * .88;
    _slow = slow ? _slow + 1 : 0;
    _even = slow ? 0 : _even + 1;
    if (_bad > 0 && power.value == Power.full && _even >= sure) {
      _bad = 0;
      _keep();
    }
    if (_slow < 2) return;
    _slow = 0;
    if (!_counted) _bad++;
    _counted = true;
    power.value = Power.values[power.value.index + 1];
    _ask();
    _keep();
  }

  /// Even windows in a row after which the bad nights are forgotten.
  static const sure = 20;

  @visibleForTesting
  int get bad => _bad;

  void _ask() => _screen.invokeMethod<void>('steady').ignore();

  Future<void> _keep() async {
    try {
      final p = SharedPreferencesAsync();
      await p.setInt(_key, power.value.index);
      await p.setInt('$_key.nights', _bad);
      await p.setInt('$_key.day', today);
    } catch (_) {}
  }
}
