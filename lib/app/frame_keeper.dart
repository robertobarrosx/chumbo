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
/// cannot keep the pace. What it learns is kept for the next time.
class FrameKeeper {
  static const _screen = MethodChannel('chumbo/screen'), _key = 'power', window = 180;

  final power = ValueNotifier(Power.full);
  final _stamps = <int>[];
  int _slow = 0;
  bool _watching = false;

  Future<void> open() async {
    if (kIsWeb) return;
    try {
      final i = await SharedPreferencesAsync().getInt(_key);
      if (i != null) power.value = Power.values[i.clamp(0, Power.values.length - 1)];
    } catch (_) {}
    if (power.value != Power.full) _ask();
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
    _slow = frames * 1e6 / time < goal * .88 ? _slow + 1 : 0;
    if (_slow < 2) return;
    _slow = 0;
    power.value = Power.values[power.value.index + 1];
    _ask();
    _keep();
  }

  void _ask() => _screen.invokeMethod<void>('steady').ignore();

  Future<void> _keep() async {
    try {
      await SharedPreferencesAsync().setInt(_key, power.value.index);
    } catch (_) {}
  }
}
