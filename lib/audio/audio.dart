import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_soloud/flutter_soloud.dart';

/// Where people are, as far as the music is concerned.
enum _Scene { silence, menu, table }

/// Every sound of the game. Never throws: without a working audio device the
/// game simply stays silent, and a sound that is late comes in when it arrives.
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
    'drawer_knock', 'drawer_open', 'drawer_shut', 'wax_tick', 'wax_break', 'paper_open', 'paper_unfold', 'paper_turn',
    'pen_write', 'pen_sign', 'gift', 'saint_up', 'saint_burn', 'saint_fall',
    'use_watch', 'watch_go', 'watch_tick', 'watch_run', 'watch_stop',
    'house_breath', 'house_beat_1', 'house_beat_2', 'house_beat_3', 'house_open', 'blue_row', 'blue_lit', 'blue_out', 'cup_break',
    'pair_win', 'house_win',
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
    'watch_tick': ['watch_tick', 'watch_tick_2', 'watch_tick_3'],
  };

  /// Brings the takes of one thing to the same loudness, measured by the
  /// loudest 400 ms of each recording.
  static const _trim = {'shot_2': .95, 'shot_3': 1.08, 'shot_sawed_2': .99, 'rack_back_2': .95, 'rack_back_3': .91, 'rack_fwd_2': .96, 'rack_fwd_3': .95, 'candle_out_2': .96, 'candle_out_3': 1.08, 'shell_insert_3': .90};

  /// Loops that lie under one scene.
  static const beds = ['fuse_loop', 'sticks_wait', 'rope_creak', 'blind_hush'];

  /// Loops that are always at hand. The music of a table comes when somebody
  /// chooses it: see [prepare].
  static const loops = ['music_menu', 'amb_room', ...beds];

  /// Every table has its own music, in three parts as long as each other and
  /// always in step: `a` and `b` take turns, and `t` is the tension over them.
  /// These are the seconds in one bar, for they change places at a barline.
  /// The waltz counts its phrase of eleven beats as one, and every file begins
  /// 27 ms before its first downbeat.
  static const bars = {'classic': 157500 / 44100, 'quick': 66150 / 44100, 'bluff': 211680 / 44100, 'chaos': 253000 / 44100, 'wager': 112000 / 44100, 'house': 3.0};

  final _so = SoLoud.instance;
  final _rng = Random();
  final _src = <String, AudioSource>{};
  final _loop = <String, SoundHandle>{};
  final _level = <String, double>{};
  final _last = <String, int>{};
  bool _ready = false, _sound = true, _music = true;
  Timer? _clearEars;

  /// What should be heard now, whether or not it can be already.
  _Scene _scene = _Scene.silence;
  String? _mode;
  double _tension = 0;
  bool _hushed = false;

  /// Sounds on their way here.
  final _coming = <String>{};

  /// Completes when everything there is to load has come or failed. Nobody has
  /// to wait for it: whatever is ready already sounds.
  Future<void> init() async {
    try {
      await _so.init(bufferSize: kIsWeb ? 2048 : 1024);
      _so.setMaxActiveVoiceCount(32);
    } catch (e) {
      return debugPrint('CHUMBO audio off: $e');
    }
    _ready = true;
    await Future.wait([
      for (final n in {...effects, for (final t in takes.values) ...t, ...loops, ..._parts}) _load(n),
    ]);
  }

  Future<void> _load(String n) async {
    if (_src.containsKey(n) || !_coming.add(n)) return;
    final loop = n.startsWith('music') || loops.contains(n);
    try {
      final AudioSource s;
      if (loop) {
        // The long ones are kept as they are and decoded while they play.
        final data = await rootBundle.load('assets/audio/$n.ogg');
        s = await _so.loadMem('$n.ogg', data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), mode: LoadMode.disk);
        // The blast closes a low-pass over them: ringing ears.
        if (!kIsWeb) s.filters.biquadResonantFilter.activate();
      } else {
        s = await _so.loadAsset('assets/audio/$n.ogg');
      }
      _src[n] = s;
    } catch (e) {
      debugPrint('CHUMBO sound $n: $e');
    }
    _coming.remove(n);
    if (loop) _guard(() => _mix(1.5));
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

  /// Puts a loop at its beginning, silent and still.
  void _start(String n) {
    final s = _src[n];
    if (s == null || _alive(n)) return;
    final h = _so.play(s, volume: 0, looping: true, paused: true);
    // With every voice taken there may be none for it: the next call tries again.
    if (!_so.getIsValidVoiceHandle(h)) return;
    _so
      ..setProtectVoice(h, true)
      // One that nobody hears goes on all the same, in step with the others.
      ..setInaudibleBehavior(h, true, false);
    _loop[n] = h;
    _level[n] = 0;
    if (!kIsWeb) {
      s.filters.biquadResonantFilter
        ..wet(soundHandle: h).value = 0
        ..resonance(soundHandle: h).value = .8;
    }
  }

  /// Stops or lets go several loops on the same sample.
  void _hold(Iterable<String> names, bool still) {
    final voices = [
      for (final n in names)
        if (_alive(n)) _loop[n]!,
    ];
    if (voices.isEmpty) return;
    final all = _so.createVoiceGroup();
    _so
      ..addVoicesToGroup(all, voices)
      ..setPause(all, still)
      ..destroyVoiceGroup(all);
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

  // ------------------------------------------------------------- music

  /// The three parts of the music of the table, once somebody has chosen it.
  List<String> get _parts => [
    if (_mode case final m?) ...['music_${m}_a', 'music_${m}_b', 'music_${m}_t'],
  ];

  /// How loud each loop should be right now, the [beds] apart. One that is not
  /// here has no business playing.
  Map<String, double> get _levels {
    if (_still && _scene == _Scene.table) return {for (final n in _parts) n: 0, 'amb_room': .3};
    final base = _hushed ? .10 : .46 * (1 - _tension * .35);
    return switch (_scene) {
      _Scene.silence => const {},
      _Scene.menu => const {'music_menu': .55, 'amb_room': .5},
      _Scene.table => {
        'music_${_mode}_a': _second ? 0 : base,
        'music_${_mode}_b': _second ? base : 0,
        'music_${_mode}_t': (_hushed ? .10 : .60) * _tension,
        'amb_room': _hushed ? .35 : .7,
      },
    };
  }

  /// Brings every loop to where it should be, in so many [seconds], starting
  /// whichever is missing and stopping whichever is over.
  void _mix(double seconds) {
    final want = _levels, parts = _parts;
    for (final n in const ['music_menu', 'amb_room']) {
      if (want.containsKey(n)) _wake([n]);
    }
    // The three parts start together or not at all.
    if (_scene == _Scene.table && parts.every(_src.containsKey) && !parts.every(_alive)) {
      for (final n in parts) {
        if (_alive(n)) _so.stop(_loop[n]!).ignore();
        _loop.remove(n);
      }
      _wake(parts);
      _at = 0;
      _sinceTurn = 0;
      _conductor ??= Timer.periodic(const Duration(milliseconds: _beatMs), (_) => _guard(_conduct));
    }
    for (final n in _loop.keys.toList()) {
      if (beds.contains(n)) continue;
      if (want[n] case final to?) {
        if (_level[n] != to) _fade(n, to, seconds);
      } else if (_loop.remove(n) case final h?) {
        _so.fadeVolume(h, 0, _d(seconds), thenStop: true);
      }
    }
  }

  void _wake(List<String> names) {
    names.forEach(_start);
    _hold(names, false);
  }

  void menuMusic() {
    _scene = _Scene.menu;
    _conductor?.cancel();
    _conductor = null;
    _guard(() => _mix(2));
  }

  /// The music of [mode], from its beginning unless it is on already.
  void tableMusic(String mode) {
    _scene = _Scene.table;
    _tension = 0;
    _hushed = _still = false;
    prepare(mode);
    _guard(() => _mix(1.5));
  }

  /// Brings the music of [mode] to hand, and lets go of any other. A table that
  /// is known beforehand does not start in silence.
  void prepare(String mode) {
    _mode = mode;
    _guard(() {
      final parts = _parts;
      for (final n in _src.keys.where((n) => n.startsWith('music') && !loops.contains(n) && !parts.contains(n)).toList()) {
        _loop.remove(n);
        _so.disposeSource(_src.remove(n)!, fadeOut: const Duration(milliseconds: 600)).ignore();
      }
      parts.forEach(_load);
    });
  }

  // Which of the two parts is on, and what makes them change places.
  static const _beatMs = 200;
  Timer? _conductor;
  bool _second = false, _turnPage = false;
  double _at = 0, _sinceTurn = 0;

  /// A new round: the other part takes over at the next barline.
  void turnPage() => _turnPage = true;

  /// Keeps time for the two parts. No part is heard three times over.
  void _conduct() {
    final first = _loop[_parts.first];
    if (first == null || !_so.getIsValidVoiceHandle(first) || _so.getPause(first)) return;
    final bar = bars[_mode] ?? 3.5, at = _so.getPosition(first).inMicroseconds / 1e6;
    final again = at < _at - bar, barline = again || (at / bar).floor() != (_at / bar).floor();
    _sinceTurn += _beatMs / 1000;
    _at = at;
    if (!(again && _sinceTurn > bar * 6 || barline && _turnPage)) return;
    _turnPage = false;
    _second = !_second;
    _sinceTurn = 0;
    _mix(bar * .9);
  }

  /// Seconds until the next beat of the table, one every [beat]. What has to
  /// fall on the music waits this long; without music it waits for nothing.
  double beatIn(double beat) {
    final first = _ready && _music ? _loop[_parts.firstOrNull] : null;
    if (first == null || !_so.getIsValidVoiceHandle(first) || _so.getPause(first)) return 0;
    return beat - _so.getPosition(first).inMicroseconds / 1e6 % beat;
  }

  /// 0 calm table .. 1 last candle.
  void tension(double v) {
    if ((v - _tension).abs() < .02) return;
    _tension = v;
    _guard(() => _mix(1.6));
  }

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
  void hush(bool on) {
    if (on == _hushed) return;
    _hushed = on;
    _guard(() => _mix(on ? .35 : 1.2));
  }

  /// Not even the music, in so many seconds: nothing but the room itself, or
  /// everything again.
  void still(bool on, {double? within}) {
    if (on == _still) return;
    _still = on;
    _guard(() => _mix(within ?? (on ? 2.4 : 3.5)));
  }

  bool _still = false;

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
    _hold(_loop.keys, on);
  });
}
