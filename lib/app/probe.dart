import 'dart:developer' show Timeline;
import 'dart:ui' show FramePhase;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../ui/bakery.dart';

/// Frame times in the log every two seconds, for builds made with
/// `--dart-define=PROBE=true`: median, 95th and worst of each thread, and how
/// many frames missed the refresh of the screen. A frame that anybody would
/// notice also gets a line of its own, with the time it reached the screen, and all
/// that is painted goes by its name into the timeline of the engine.
const probing = bool.fromEnvironment('PROBE');

void startProbe() {
  if (!probing) return;
  Bakery.onPaint = (key, pixels) => Timeline.instantSync('PAINT', arguments: {'what': '$key', 'px': pixels});
  final frames = <FrameTiming>[];
  var since = DateTime.now();
  SchedulerBinding.instance.addTimingsCallback((batch) {
    frames.addAll(batch);
    for (final f in batch) {
      if (f.buildDuration.inMilliseconds < 50 && f.rasterDuration.inMilliseconds < 50) continue;
      final at = DateTime.fromMicrosecondsSinceEpoch(f.timestampInMicroseconds(FramePhase.rasterFinishWallTime));
      debugPrint('CHUMBO SLOW ${at.toString().substring(11, 23)} ui ${f.buildDuration.inMilliseconds} gpu ${f.rasterDuration.inMilliseconds}');
    }
    final now = DateTime.now();
    if (now.difference(since).inMilliseconds < 2000 || frames.isEmpty) return;
    final hz = WidgetsBinding.instance.platformDispatcher.views.first.display.refreshRate, budget = 1e6 / (hz > 1 ? hz : 60);
    String line(Duration Function(FrameTiming f) of) {
      final v = [for (final f in frames) of(f).inMicroseconds]..sort();
      String ms(int i) => (v[i] / 1000).toStringAsFixed(1);
      return '${ms(v.length ~/ 2)}/${ms((v.length - 1) * 95 ~/ 100)}/${ms(v.length - 1)}';
    }

    final late = frames.where((f) => f.buildDuration.inMicroseconds > budget || f.rasterDuration.inMicroseconds > budget).length;
    debugPrint(
      'CHUMBO PROBE ${hz.toStringAsFixed(0)}Hz fps ${(frames.length * 1000 / now.difference(since).inMilliseconds).toStringAsFixed(0)} '
      'ui ${line((f) => f.buildDuration)} gpu ${line((f) => f.rasterDuration)} late $late/${frames.length}',
    );
    frames.clear();
    since = now;
  });
}
