import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Every sound of the game. Never throws: without a working audio device the
/// game simply stays silent.
class GameAudio {
  static const effects = [
    'shot', 'shot_sawed', 'click_empty', 'rack_back', 'rack_fwd', 'shell_insert', 'shell_drop', 'shells_reveal', //
    'gun_lift', 'gun_down', 'aim_swing', 'heartbeat', 'tension_riser', 'ear_ring', 'candle_out', 'candle_lit',
    'item_pick', 'item_deal', 'use_magnifier', 'use_drink', 'use_pliers', 'use_saw', 'use_cuffs', 'use_coin',
    'use_sticks', 'sticks_show', 'sticks_win', 'use_rope', 'rope_go', 'rope_snap', 'rope_break',
    'use_blindfold', 'blind_open', 'good', 'bad', 'turn_change', 'round_start', 'round_win', 'match_win',
    'ui_tap', 'ui_back', 'peek_open', 'ritual_hold', 'draw_signal', 'spin_ring',
    'fuse_lit', 'fuse_snap', 'whip', 'bottle_spin', 'shell_swap', 'word_slam', 'stamp', 'fear_blow', 'law_card',
    'wax_seal', 'table_creak', 'lure', 'chips', 'counter', 'cloth', 'capsule', 'ui_press', 'ui_tick', 'ui_bolt',
    'ui_card', 'ui_burn', 'ui_chain', 'ui_blocked', 'ui_shutter',
  ];

  /// Several recordings of the same thing, so nobody hears the same bang twice
  /// in a row.
  static const takes = {
    'shot': ['shot', 'shot_2', 'shot_3'],
    'shot_sawed': ['shot_sawed', 'shot_sawed_2'],
    'click_empty': ['click_empty', 'click_empty_2', 'click_empty_3'],
    'rack_back': ['rack_back', 'rack_back_2', 'rack_back_3'],
    'rack_fwd': ['rack_fwd', 'rack_fwd_2', 'rack_fwd_3'],
    'heartbeat': ['heartbeat', 'heartbeat_2'],
    'candle_out': ['candle_out', 'candle_out_2', 'candle_out_3'],
    'shell_insert': ['shell_insert', 'shell_insert_2', 'shell_insert_3'],
    'knock': ['knock_1', 'knock_2', 'knock_3'],
    'rope_tug': ['rope_tug_1', 'rope_tug_2', 'rope_tug_3'],
  };

  /// Brings the takes of one thing to the same loudness, measured by the
  /// loudest 400 ms of each recording.
  static const _trim = {'shot_2': .95, 'shot_3': 1.08, 'shot_sawed_2': .99, 'rack_back_2': .95, 'rack_back_3': .91, 'rack_fwd_2': .96, 'rack_fwd_3': .95, 'candle_out_2': .96, 'candle_out_3': 1.08, 'shell_insert_3': .90};

  /// Loops that lie under one scene.
  static const beds = ['fuse_loop', 'sticks_wait', 'rope_creak', 'blind_hush'];
  static const loops = ['music_menu', 'music_table', 'music_tension', 'amb_room', ...beds];

  final _so = SoLoud.instance;
  final _rng = Random();
  final _src = <String, AudioSource>{};
  final _loop = <String, SoundHandle>{};
  final _level = <String, double>{};
  final _last = <String, int>{};
  bool _ready = false, _sound = true, _music = true;
  double _tension = 0;
  Timer? _clearEars;

  Future<void> init() async {
    try {
      await _so.init(bufferSize: kIsWeb ? 2048 : 1024);
      _so.setMaxActiveVoiceCount(32);
      await Future.wait([
        for (final n in {...effects, for (final t in takes.values) ...t, ...loops}) _load(n),
      ]);
      _ready = true;
    } catch (e) {
      debugPrint('CHUMBO audio off: $e');
    }
  }

  Future<void> _load(String n) async {
    try {
      final s = await _so.loadAsset('assets/audio/$n.ogg');
      // Music gets a low-pass that the blast closes: ringing ears.
      if (!kIsWeb && loops.contains(n)) s.filters.biquadResonantFilter.activate();
      _src[n] = s;
    } catch (e) {
      debugPrint('CHUMBO sound $n: $e');
    }
  }

  void configure({required bool sound, required bool music}) {
    _sound = sound;
    _music = music;
    for (final n in _loop.keys) {
      _fade(n, _level[n] ?? 0, .3);
    }
  }

  /// Plays an effect. [jitter] detunes repeated sounds slightly so they never
  /// come out identical; [skip] leaves out its first seconds.
  SoundHandle? play(String name, {double vol = 1, double pan = 0, double rate = 1, double jitter = .03, double skip = 0}) {
    final take = _take(name), s = _src[take];
    if (!_ready || !_sound || s == null) return null;
    try {
      final h = _so.play(s, volume: vol * (_trim[take] ?? 1), pan: pan.clamp(-1, 1).toDouble(), paused: skip > 0);
      if (skip > 0) {
        _so.seek(h, _d(skip));
        _so.setPause(h, false);
      }
      final r = rate * (1 + (_rng.nextDouble() * 2 - 1) * jitter);
      if ((r - 1).abs() > .002) _so.setRelativePlaySpeed(h, r);
      return h;
    } catch (_) {
      return null;
    }
  }

  String _take(String name) {
    final all = takes[name];
    if (all == null) return name;
    // One heart beats at a time: it only changes between scenes, or it limps.
    if (name == 'heartbeat') {
      final gone = _beat.elapsedMilliseconds;
      _beat.reset();
      _beat.start();
      if (_last[name] case final n? when gone < 2500) return all[n];
    }
    final was = _last[name], n = was == null ? _rng.nextInt(all.length) : (was + 1 + _rng.nextInt(all.length - 1)) % all.length;
    return all[_last[name] = n];
  }

  final _beat = Stopwatch();

  void stop(SoundHandle? h, {double fade = .05}) {
    if (h == null || !_ready) return;
    try {
      _so.fadeVolume(h, 0, _d(fade), thenStop: true);
    } catch (_) {}
  }

  Duration _d(double s) => Duration(milliseconds: (s * 1000).round());

  bool _alive(String n) => _loop[n] != null && _so.getIsValidVoiceHandle(_loop[n]!);

  void _start(String n) {
    final s = _src[n];
    if (s == null || _alive(n)) return;
    final h = _so.play(s, volume: 0, looping: true, paused: true);
    // With every voice taken there may be none for it: the next call tries again.
    if (!_so.getIsValidVoiceHandle(h)) return;
    _so.setProtectVoice(h, true);
    _loop[n] = h;
    _level[n] = 0;
    if (!kIsWeb) {
      s.filters.biquadResonantFilter
        ..wet(soundHandle: h).value = 0
        ..resonance(soundHandle: h).value = .8;
    }
  }

  void _fade(String n, double to, double seconds) {
    _level[n] = to;
    final h = _loop[n];
    if (h == null) return;
    try {
      _so.fadeVolume(h, n.startsWith('music') ? (_music ? to : 0) : (_sound ? to : 0), _d(seconds));
    } catch (_) {}
  }

  void _guard(void Function() f) {
    if (!_ready) return;
    try {
      f();
    } catch (e, at) {
      debugPrint('CHUMBO audio: $e');
      if (!kReleaseMode) debugPrintStack(stackTrace: at, maxFrames: 8);
    }
  }

  void menuMusic() => _guard(() {
    for (final n in ['music_menu', 'amb_room']) {
      _start(n);
      if (_loop[n] case final h?) _so.setPause(h, false);
    }
    _fade('music_menu', .55, 2);
    _fade('amb_room', .5, 2);
    _fade('music_table', 0, 1.2);
    _fade('music_tension', 0, 1.2);
  });

  void tableMusic() => _guard(() {
    // Both layers start together and stay in sync; tension is only a fader.
    const layers = ['music_table', 'music_tension'];
    if (!layers.every(_alive)) {
      for (final n in layers) {
        if (_alive(n)) _so.stop(_loop[n]!).ignore();
        _loop.remove(n);
      }
    }
    for (final n in [...layers, 'amb_room']) {
      _start(n);
    }
    for (final n in [...layers, 'amb_room']) {
      if (_loop[n] case final h?) _so.setPause(h, false);
    }
    _fade('music_menu', 0, 1.5);
    _fade('amb_room', .7, 1);
    _tension = -1;
    tension(0);
  });

  /// 0 calm table .. 1 last candle.
  void tension(double v) => _guard(() {
    if ((v - _tension).abs() < .02) return;
    _tension = v;
    _fade('music_table', .46 * (1 - v * .35), 1.6);
    _fade('music_tension', .60 * v, 1.6);
  });

  /// The hiss of a burning fuse.
  void fuse(bool on) => bed('fuse_loop', on ? .5 : 0, t: on ? .12 : .18);

  /// Raises, lowers or silences one of the [beds].
  void bed(String name, double level, {double t = .2}) => _guard(() {
    if (level > 0) _start(name);
    final h = _loop[name];
    if (h == null || (_level[name] ?? 0) == level || !_alive(name)) return;
    if (level > 0) _so.setPause(h, false);
    _fade(name, level, t);
  });

  /// Whatever scene was on, it is over.
  void clearBeds() {
    for (final n in beds) {
      bed(n, 0);
    }
  }

  /// Pulls the music down for a held breath, or back up.
  void hush(bool on) => _guard(() {
    final t = max(_tension, 0.0);
    _fade('music_table', on ? .10 : .46 * (1 - t * .35), on ? .35 : 1.2);
    _fade('music_tension', on ? .10 * t : .60 * t, on ? .35 : 1.2);
    _fade('amb_room', on ? .35 : .7, .35);
  });

  /// Blast deafness: everything but the gun goes under water, then clears.
  void deafen() => _guard(() {
    play('ear_ring', vol: .5, jitter: 0);
    if (kIsWeb) return;
    for (final MapEntry(key: n, value: h) in _loop.entries) {
      final f = _src[n]!.filters.biquadResonantFilter;
      f.wet(soundHandle: h).value = 1;
      f.frequency(soundHandle: h).value = 260;
      f.frequency(soundHandle: h).fadeFilterParameter(to: 9000, time: const Duration(milliseconds: 4200));
    }
    _clearEars?.cancel();
    _clearEars = Timer(const Duration(milliseconds: 4300), () {
      _guard(() {
        for (final MapEntry(key: n, value: h) in _loop.entries) {
          _src[n]!.filters.biquadResonantFilter.wet(soundHandle: h).fadeFilterParameter(to: 0, time: const Duration(milliseconds: 400));
        }
      });
    });
  });

  /// App in background.
  void suspend(bool on) => _guard(() {
    _so.fadeGlobalVolume(on ? 0 : 1, _d(on ? .1 : .5));
    for (final n in _loop.keys.where(_alive)) {
      _so.setPause(_loop[n]!, on);
    }
  });
}
