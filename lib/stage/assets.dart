import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../game/rules.dart';

/// Every texture and shader of the game, decoded once up front.
class GameAssets {
  final _img = <String, ui.Image>{};
  final _prog = <String, ui.FragmentProgram>{};
  final _made = <String, List<ui.FragmentShader>>{};
  final _used = <String, int>{};
  Map<String, dynamic> props = {}, passes = {}, menu = {}, aim = {};
  late final ui.Image _flat, _clear;

  /// Soft round dot used by every small particle.
  late final ui.Image dot;

  static const _shaders = [
    'table', 'sprite', 'plain', 'flame', 'smoke', 'flash', 'ring', 'overlay', 'post', 'menu', //
  ];
  static const menuLayers = ['menu_lamp', 'menu_can_near', 'menu_can_far', 'menu_red'];

  static List<String> get files => [
    for (final t in ['table_a', 'table_l1', 'table_l2', ...menuLayers]) '$t.jpg',
    'menu_depth.webp',
    'logo.webp',
    for (final s in [
      'gun', 'gun_sawed', 'pump', //
      for (final i in Item.values) 'item_${i.name}',
      for (final k in ['live', 'blank'])
        for (final x in ['', '_spent']) 'shell_$k$x',
      'coin_lead', 'coin_skull', 'candle_a', 'candle_b', 'candle_c', 'cuffs_shut',
      'stick', 'stick_burnt', 'rope_knot', 'rope_end_a', 'rope_end_b',
    ])
      for (final x in ['', '_n', '_sh']) '$s$x.webp',
    for (final s in [
      'gun_aim', 'gun_sawed_aim', 'gun_aim_flash', 'gun_sawed_aim_flash', //
      'shell_live_tumble', 'shell_blank_tumble', 'shell_live_spent_tumble', 'shell_blank_spent_tumble',
      'coin_spin', 'coin_spin_back', 'cuffs_snap',
      'card_back', 'card_live', 'card_blank',
      'candle_a_glow', 'candle_b_glow', 'candle_c_glow',
      'rope_strand', 'blind_cloth',
      for (var i = 1; i <= 4; i++) 'decal_hole_$i',
      for (var i = 1; i <= 2; i++) 'decal_crack_$i',
      for (var i = 1; i <= 3; i++) 'decal_blood_$i',
    ])
      '$s.webp',
  ];

  static Future<GameAssets> load({ValueChanged<double>? onProgress}) async {
    final a = GameAssets();
    a._flat = await _solid(const ui.Color(0xFF808080));
    a._clear = await _solid(const ui.Color(0x00000000));
    a.dot = await _softDot();
    for (final s in _shaders) {
      a._prog[s] = await ui.FragmentProgram.fromAsset('shaders/$s.frag');
    }
    a.props = await _json('props');
    a.passes = await _json('passes');
    a.menu = await _json('menu');
    a.aim = await _json('gun_aim');
    final queue = files.toList();
    var done = 0;
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final f = queue.removeLast();
        final key = f.substring(0, f.indexOf('.'));
        try {
          a._img[key] = await _decode('assets/img/$f');
        } catch (e) {
          debugPrint('CHUMBO asset $f: $e');
        }
        onProgress?.call(++done / files.length);
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
    return a;
  }

  static Future<Map<String, dynamic>> _json(String name) async {
    try {
      return jsonDecode(await rootBundle.loadString('assets/img/$name.json')) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('CHUMBO metadata $name: $e');
      return {};
    }
  }

  static Future<ui.Image> _decode(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<ui.Image> _solid(ui.Color c) {
    final r = ui.PictureRecorder();
    ui.Canvas(r).drawPaint(ui.Paint()..color = c);
    return r.endRecording().toImage(2, 2);
  }

  static Future<ui.Image> _softDot() {
    final r = ui.PictureRecorder();
    ui.Canvas(r).drawCircle(
      const ui.Offset(32, 32),
      32,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(32, 32),
          32,
          const [ui.Color(0xFFFFFFFF), ui.Color(0x99FFFFFF), ui.Color(0x22FFFFFF), ui.Color(0x00FFFFFF)],
          const [0, .25, .6, 1],
        ),
    );
    return r.endRecording().toImage(64, 64);
  }

  bool has(String k) => _img.containsKey(k);
  ui.Image image(String k) => _img[k] ?? _clear;

  /// To be called before the first drawing of a frame.
  void newFrame() => _used.clear();

  /// One shader for each name is enough where a drawing copies its numbers. On
  /// the web it keeps reading them until the frame is on the screen, and two
  /// candles sharing a shader would both burn like the last: there, every use in
  /// a frame has its own.
  ui.FragmentShader _own(String key, ui.FragmentShader Function() make) {
    final all = _made[key] ??= [], n = kIsWeb ? _used.update(key, (v) => v + 1, ifAbsent: () => 0) : 0;
    if (n >= all.length) all.add(make());
    return all[n];
  }

  /// Shader for a sprite with a normal map.
  ui.FragmentShader lit(String k) => _own(
    'lit $k',
    () => _prog['sprite']!.fragmentShader()
      ..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium)
      ..setImageSampler(1, _img['${k}_n'] ?? _flat, filterQuality: ui.FilterQuality.medium),
  );

  /// Shader for a sheet or sprite without one.
  ui.FragmentShader plain(String k) => _own('plain $k', () => _prog['plain']!.fragmentShader()..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium));

  /// Effect shader.
  ui.FragmentShader fx(String k) => _own(k, () => _build(k));

  ui.FragmentShader _build(String k) {
    final s = _prog[k]!.fragmentShader();
    final layers = switch (k) {
      'table' => ['table_a', 'table_l1', 'table_l2'],
      'menu' => [...menuLayers, 'menu_depth'],
      _ => const <String>[],
    };
    for (final (i, n) in layers.indexed) {
      s.setImageSampler(i, image(n), filterQuality: ui.FilterQuality.medium);
    }
    return s;
  }

  /// How far from the pivot the mouth of the raised gun is, in table pixels.
  late final muzzleReach = {
    for (final (k, other) in const [('gun', 355.0), ('gun_sawed', 310.0)]) k: _reach(k) ?? other,
  };

  double? _reach(String k) {
    final tips = (aim[k] as Map?)?['muzzle_px'] as List?, pivot = aim['pivot'] as List?, unit = aim['px_per_unit'] as num?;
    if (tips == null || pivot == null || unit == null) return null;
    return (((tips.last as List)[1] as num) - (pivot[1] as num)) * 100 / unit;
  }

  double pass(String k) => ((passes[k] ?? 4) as num).toDouble();

  /// Wick tip and base of a candle, relative to the sprite size.
  ({ui.Offset wick, ui.Offset base}) candle(String k) {
    final c = (props['candles'] as Map?)?[k] as Map?;
    if (c == null) return (wick: const ui.Offset(.5, .3), base: const ui.Offset(.5, .82));
    ui.Offset rel(Object? v) {
      final p = (v as List).cast<num>(), s = (c['size'] as List).cast<num>();
      return ui.Offset(p[0] / s[0], p[1] / s[1]);
    }

    return (wick: rel(c['wick']), base: rel(c['base']));
  }
}

/// Small deterministic value noise for flicker and shake.
double noise1(double x, [int seed = 0]) {
  double h(int n) {
    final v = sin(n * 127.1 + seed * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  final i = x.floor(), f = x - x.floor(), s = f * f * (3 - 2 * f);
  return h(i) + (h(i + 1) - h(i)) * s;
}
