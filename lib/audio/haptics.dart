import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Vibration vocabulary. The phone lies between two people, so what one hand
/// feels, the other feels too: patterns must never leak private information.
class Haptics {
  bool enabled = true;
  bool _custom = false, _any = false;

  Future<void> init() async {
    if (kIsWeb) return;
    try {
      _any = await Vibration.hasVibrator();
      _custom = _any && await Vibration.hasAmplitudeControl();
    } catch (_) {}
  }

  void _go(List<int> pattern, List<int> force) {
    if (!enabled || !_any) return;
    if (_custom) {
      Vibration.vibrate(pattern: pattern, intensities: force).ignore();
    } else {
      Vibration.vibrate(pattern: pattern).ignore();
    }
  }

  void tick() {
    if (enabled && _any) HapticFeedback.selectionClick().ignore();
  }

  void tap() => _go([0, 14], [0, 90]);
  void clunk() => _go([0, 26], [0, 190]);
  void rack() => _go([0, 28, 110, 34], [0, 170, 0, 220]);
  void insert() => _go([0, 18, 26, 12], [0, 150, 0, 90]);
  void heartbeat(double v) => _go([0, 34, 95, 26], [0, (70 + 150 * v).round().clamp(1, 255), 0, (45 + 105 * v).round().clamp(1, 255)]);
  void dryClick() => _go([0, 9], [0, 255]);
  void blast({required bool heavy}) => _go(
    [0, 180, 20, 160, 30, 220, 40, heavy ? 320 : 180],
    [0, 255, 0, 220, 0, 130, 0, 60],
  );
  void snuff() => _go([0, 50, 60, 90], [0, 60, 0, 30]);
  void saw() => _go([0, 120, 60, 120, 60, 160], [0, 110, 0, 120, 0, 150]);

  /// They land at .18 s and lock at .34 s, with the sound.
  void cuffs() => _go([180, 28, 46, 10, 30, 10, 36, 56], [0, 170, 0, 90, 0, 90, 0, 240]);

  /// The ring clicks as fast as the gun turns and stops with it, at .48 s.
  void ratchet() => _go([120, 8, 57, 8, 40, 8, 37, 8, 52, 8, 62, 8, 64, 40], [0, 60, 0, 70, 0, 80, 0, 80, 0, 70, 0, 60, 0, 200]);
  void alarm() => _go([0, 90, 50, 90], [0, 255, 0, 255]);

  /// The order to pull, for two hands at once.
  void go() => _go([0, 70, 30, 40], [0, 255, 0, 160]);

  /// The gun stops dead on somebody.
  void lock() => _go([0, 90], [0, 255]);

  /// Eyes may open: a finger feels it where nobody would hear it.
  void bell() => _go([0, 110, 120, 160], [0, 200, 0, 255]);
  void win() => _go([0, 60, 80, 60, 80, 260], [0, 120, 0, 160, 0, 230]);
  void stop() {
    if (_any) Vibration.cancel().ignore();
  }
}
