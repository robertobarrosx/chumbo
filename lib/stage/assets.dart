import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/rules.dart';
import 'tacks.dart';

/// Every texture and shader of the game, decoded once up front.
class GameAssets {
  final _img = <String, ui.Image>{};
  final _prog = <String, ui.FragmentProgram>{};
  final _made = <String, List<ui.FragmentShader>>{};
  final _used = <String, int>{};
  Duration? _frame;
  Map<String, dynamic> props = {}, passes = {}, menu = {}, aim = {};
  late final ui.Image _flat, _clear;

  /// Soft round dot used by every small particle.
  late final ui.Image dot;

  static const _shaders = [
    'table', 'sprite', 'seal', 'plain', 'flame', 'smoke', 'flash', 'ring', 'overlay', 'glass', 'post', 'menu', 'stock', 'well', //
  ];
  static const menuLayers = ['menu_lamp', 'menu_can_near', 'menu_can_far', 'menu_red'];

  static List<String> get files => [
    for (final t in ['table_a', 'table_l1', 'table_l2', ...menuLayers]) '$t.jpg',
    'menu_depth.webp',
    'logo.webp',
    'seal.webp',
    for (final s in [
      'gun', 'gun_sawed', 'pump', //
      for (final i in Item.values) 'item_${i.name}',
      for (final k in ['live', 'blank'])
        for (final x in ['', '_spent']) 'shell_$k$x',
      'coin_lead', 'coin_skull', 'candle_a', 'candle_b', 'candle_c', 'cuffs_shut',
      'stick', 'stick_burnt', 'rope_knot', 'rope_end_a', 'rope_end_b',
      'watch_dial', 'watch_hand', 'vest_up', 'vest_shot', 'vest_limp', 'vest_lid', 'pill', 'cup', 'cup_broken', 'shell_stand',
    ])
      for (final x in ['', '_n', '_sh']) '$s$x.webp',
    for (final s in [
      'gun_aim', 'gun_sawed_aim', 'gun_aim_flash', 'gun_sawed_aim_flash', //
      'shell_live_tumble', 'shell_blank_tumble', 'shell_live_spent_tumble', 'shell_blank_spent_tumble',
      'coin_spin', 'coin_spin_back', 'cuffs_snap',
      'card_back', 'card_live', 'card_blank',
      'candle_a_glow', 'candle_b_glow', 'candle_c_glow',
      'rope_strand', 'blind_cloth', 'cup_glow', 'vest_shot_glow', 'tack', 'tack_n',
      for (var i = 1; i <= 4; i++) 'decal_hole_$i',
      for (var i = 1; i <= 2; i++) 'decal_crack_$i',
      for (var i = 1; i <= 3; i++) 'decal_blood_$i',
    ])
      '$s.webp',
  ];

  /// What only a letter of the drawer needs. It is big, it is seen seven times
  /// in a lifetime, and there is time to [bring] it once one waits.
  static List<String> get letterFiles => [
    for (final s in ['env', 'seal', 'seal_l', 'seal_r', 'letter_paper'])
      for (final x in ['', '_n', '_sh'])
        if (s != 'letter_paper' || x.isEmpty) '$s$x.webp',
    'env_open.webp', 'env_open_sh.webp', 'seal_cracks.webp',
  ];

  /// What two people write to each other with, and close it in. The notebook has a blank sheet
  /// for them once the house has written.
  static const ownFiles = ['pencil_stub.webp', 'env_inside.webp'];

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
    var done = 0;
    await a.bring(files, onEach: () => onProgress?.call(++done / files.length));
    return a;
  }

  /// Decodes whatever of [names] is not here yet.
  Future<void> bring(List<String> names, {VoidCallback? onEach}) async {
    final queue = [for (final f in names) if (!_asked.contains(f)) f];
    _asked.addAll(queue);
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final f = queue.removeLast(), key = f.substring(0, f.indexOf('.'));
        try {
          _img[key] = await _decode('assets/img/$f');
          // Whoever drew it before it came was holding an empty picture.
          for (final made in ['lit $key', 'plain $key', if (key.startsWith('seal')) 'seal']) {
            _made.remove(made);
          }
        } catch (e) {
          debugPrint('CHUMBO asset $f: $e');
        }
        onEach?.call();
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
  }

  final _asked = <String>{};

  /// Lets go of what [bring] brought, and of the shaders that were drawing it.
  void _putAway(List<String> names) {
    for (final f in names) {
      final key = f.substring(0, f.indexOf('.'));
      _asked.remove(f);
      _img.remove(key)?.dispose();
    }
  }

  /// The stairs to the cellar, 14 MB of them: alive only while somebody looks.
  static const wellFiles = ['well.webp', 'well_light.webp'];
  final _looking = <Object>{};
  Future<void>? _opening;
  bool _opened = false;

  /// Whoever shows the stairs holds them first, and drops them in the end. Doing
  /// either twice does no harm.
  Future<void> holdWell(Object who) {
    _looking.add(who);
    return _opening ??= bring(wellFiles).then((_) {
      _opened = true;
      if (_looking.isEmpty) _shut();
    });
  }

  void dropWell(Object who) {
    if (_looking.remove(who) && _looking.isEmpty && _opened) _shut();
  }

  void _shut() {
    _opening = null;
    _opened = false;
    forget('well');
    _putAway(wellFiles);
  }

  /// Both pictures of it are here.
  bool get hasWell => _opened && has('well') && has('well_light');

  /// The morning at the end of a cellar: 22 MB of sun on this same table, and what draws
  /// by its light. Like the stairs, it is here while somebody holds it.
  late final _day = _Loan(
    this,
    const ['table_sun.webp', 'cord_pull.webp', 'cord_pull_n.webp', 'cord_pull_sh.webp', 'cord_ring.webp', 'cord_ring_n.webp', 'cord_ring_sh.webp', 'cord_rise.webp'],
    const ['table_day', 'sprite_day', 'shade_day'],
    'day ',
  );
  Future<void> holdDay(Object who) => _day.hold(who);
  void dropDay(Object who) => _day.drop(who);
  bool get hasDay => _day.here;

  /// And that same morning in the bar behind the menus, 17 MB.
  late final _menuDay = _Loan(this, const ['menu_sun.webp'], const ['menu_day']);
  Future<void> holdMenuDay(Object who) => _menuDay.hold(who);
  void dropMenuDay(Object who) => _menuDay.drop(who);
  bool get hasMenuDay => _menuDay.here;

  /// Loads whatever of [shaders] is not here yet: those the first frames do without.
  Future<void> learn(List<String> shaders) async {
    for (final s in shaders) {
      if (_prog.containsKey(s)) continue;
      try {
        _prog[s] = await ui.FragmentProgram.fromAsset('shaders/$s.frag');
      } catch (e) {
        debugPrint('CHUMBO shader $s: $e');
      }
    }
  }

  /// What was measured on them: the light the bar throws in and that of one flame,
  /// where they are strongest, and for each step where its wick is, 0..1, and how
  /// large things look that far down.
  late final well = () {
    final m = props['well'] as Map? ?? const {}, at = m['wicks'] as List?, far = m['scale'] as List?;
    return (
      room: ((m['room'] ?? .33) as num).toDouble(),
      flame: ((m['flame'] ?? .36) as num).toDouble(),
      wicks: [
        for (var i = 0; i < 8; i++)
          if (at?[i] case [final num x, final num y]) ui.Offset(x.toDouble(), y.toDouble()) else const ui.Offset(.5, .5) + ui.Offset.fromDirection((i * 2 - 3) * pi / 8, .31 / (1 + .1 * i)),
      ],
      scale: [for (var i = 0; i < 8; i++) ((far?[i] ?? .9 - .07 * i) as num).toDouble()],
    );
  }();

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

  /// The calendar on the wall, as far as it is here: see `LeafArt`.
  static const leafFiles = ['leaf_pad.webp', 'leaf_page.webp'];
  ({ui.Image? pad, ui.Image? page}) get leaf => (pad: _img['leaf_pad'], page: _img['leaf_page']);

  ui.Image image(String k) => _img[k] ?? _clear;

  /// One shader for each name is enough where a drawing copies its numbers. On
  /// the web it keeps reading them until the frame is on the screen, and two
  /// candles sharing a shader would both burn like the last: there, every use in
  /// a frame has its own.
  ui.FragmentShader _own(String key, ui.FragmentShader Function() make) {
    if (kIsWeb && SchedulerBinding.instance.currentSystemFrameTimeStamp != _frame) {
      _frame = SchedulerBinding.instance.currentSystemFrameTimeStamp;
      _used.clear();
    }
    final all = _made[key] ??= [], n = kIsWeb ? _used.update(key, (v) => v + 1, ifAbsent: () => 0) : 0;
    if (n >= all.length) all.add(make());
    return all[n];
  }

  /// A shader keeps the pictures it was given alive, whoever disposes of them:
  /// this lets go of [key] and of what it holds.
  void forget(String key) {
    for (final s in _made.remove(key) ?? const <ui.FragmentShader>[]) {
      s.dispose();
    }
  }

  /// Shader for a sprite with a normal map.
  ui.FragmentShader lit(String k) => _own(
    'lit $k',
    () => _prog['sprite']!.fragmentShader()
      ..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium)
      ..setImageSampler(1, _img['${k}_n'] ?? _flat, filterQuality: ui.FilterQuality.medium),
  );

  /// The same for a sprite with the sun on it.
  ui.FragmentShader sunlit(String k) => _own(
    'day $k',
    () => _prog['sprite_day']!.fragmentShader()
      ..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium)
      ..setImageSampler(1, _img['${k}_n'] ?? _flat, filterQuality: ui.FilterQuality.medium),
  );

  /// And for a picture made on this phone, which lies flat.
  ui.FragmentShader sunlitPicture(ui.Image i) => _own('day picture', () => _prog['sprite_day']!.fragmentShader()..setImageSampler(1, _flat))..setImageSampler(0, i, filterQuality: ui.FilterQuality.medium);

  /// Shader for the shadow that [k] throws in it.
  ui.FragmentShader shade(String k) => _own('day shade $k', () => _prog['shade_day']!.fragmentShader()..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium));

  /// And for the blind alone, for whoever keeps it in a layer. That one is drawn as often as
  /// the engine likes, also once after the morning is over, and a shader that is gone by then
  /// takes the whole game with it: whoever has the layer disposes of it, and nobody else.
  ui.FragmentShader blind() => _prog['shade_day']!.fragmentShader()..setImageSampler(0, _flat);

  /// Shader for the wax of a letter, whose cracks come from a picture of their own.
  ui.FragmentShader seal() => _own(
    'seal',
    () => _prog['seal']!.fragmentShader()
      ..setImageSampler(0, image('seal'), filterQuality: ui.FilterQuality.medium)
      ..setImageSampler(1, _img['seal_n'] ?? _flat, filterQuality: ui.FilterQuality.medium)
      ..setImageSampler(2, image('seal_cracks'), filterQuality: ui.FilterQuality.medium),
  );

  /// Shader for a sheet or sprite without one.
  ui.FragmentShader plain(String k) => _own('plain $k', () => _prog['plain']!.fragmentShader()..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium));

  /// Shader for the broken glass of the phone.
  ui.FragmentShader glass(String k) => _own('glass $k', () => _prog['glass']!.fragmentShader()..setImageSampler(0, image(k), filterQuality: ui.FilterQuality.medium));

  /// Nothing was loaded: a test of what goes round the pictures. One that lasts till the
  /// morning finds the shaders of that all the same.
  bool get bare => !_prog.containsKey('glass');

  /// Effect shader.
  ui.FragmentShader fx(String k) => _own(k, () => _build(k));

  ui.FragmentShader _build(String k) {
    final s = _prog[k]!.fragmentShader();
    final layers = switch (k) {
      'table' => ['table_a', 'table_l1', 'table_l2'],
      'table_day' => ['table_a', 'table_l1', 'table_l2', 'table_sun'],
      'menu' => [...menuLayers, 'menu_depth'],
      'menu_day' => [...menuLayers, 'menu_depth', 'menu_sun'],
      'well' => ['well', 'well_light'],
      _ => const <String>[],
    };
    for (final (i, n) in layers.indexed) {
      s.setImageSampler(i, image(n), filterQuality: ui.FilterQuality.medium);
    }
    return s;
  }

  /// How many tacks the picture `tacks` has, of the part of the stock with all of
  /// them in it.
  int tacks = 0;

  /// Puts the first [n] in it: one more thing to draw, instead of eighty.
  Future<void> nail(int n) async {
    final [color, normal] = await _nailed(n, stockPart, 1.5);
    _img
      ..['tacks'] = color
      ..['tacks_n'] = normal;
    _made
      ..remove('lit tacks')
      ..remove('day tacks');
    tacks = n;
  }

  /// The part of `gun.webp` that `stock.webp` shows from close by.
  static const nearPart = ui.Rect.fromLTRB(36, 150, 400, 400);

  /// That close view with the first [n] tacks, and its normals. Both are large, and
  /// whoever asks for them has to dispose of them.
  Future<(ui.Image, ui.Image)> stock(int n) async {
    final wood = await Future.wait([_decode('assets/img/stock.webp'), _decode('assets/img/stock_n.webp')]);
    final [color, normal] = await _nailed(n, nearPart, wood[0].width / nearPart.width, wood);
    for (final w in wood) {
      w.dispose();
    }
    return (color, normal);
  }

  /// [part] of the gun with [n] tacks, [k] pixels to each of `gun.webp`: its picture
  /// and its normals. Over [wood], where there is any, the places still to be
  /// taken are marked.
  Future<List<ui.Image>> _nailed(int n, ui.Rect part, double k, [List<ui.Image>? wood]) {
    const r = 13 / 2;
    Future<ui.Image> bake(int layer) {
      final rec = ui.PictureRecorder(), c = ui.Canvas(rec), paint = ui.Paint()..filterQuality = ui.FilterQuality.medium, normals = layer == 1, tack = image(normals ? 'tack_n' : 'tack');
      void put(ui.Image i, ui.Rect to) => c.drawImageRect(i, ui.Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), to, paint);
      if (normals) c.drawColor(const ui.Color(0xFF8080FF), ui.BlendMode.src);
      c
        ..scale(k)
        ..translate(-part.left, -part.top);
      if (wood != null) put(wood[layer], part);
      for (final (i, at) in tackPlaces.indexed) {
        if (i >= n) {
          if (wood != null && !normals) c.drawCircle(at, 1.2, ui.Paint()..color = const ui.Color(0xA0100603));
          continue;
        }
        c.save();
        // The shadow round a head belongs to the wood.
        if (normals) c.clipPath(ui.Path()..addOval(ui.Rect.fromCircle(center: at, radius: r)));
        put(tack, ui.Rect.fromCircle(center: at, radius: r / tackHead));
        c.restore();
      }
      return rec.endRecording().toImage((part.width * k).round(), (part.height * k).round());
    }

    return Future.wait([bake(0), bake(1)]);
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

  /// What the whole picture of [k] takes of the table, in table pixels: one
  /// frame of it, for a sheet.
  ui.Size frame(String k, ui.Size other) {
    final about = (props['sprites'] as Map?)?[k] ?? (props['sheets'] as Map?)?[k];
    return switch ((about as Map?)?['units']) {
      [final num w, final num h] => ui.Size(w * 100, h * 100),
      _ => other,
    };
  }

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

/// Pictures and programs that are here only while somebody holds them. Shaders that carry
/// those pictures go with them: their own, and all whose name begins with [made].
class _Loan {
  final GameAssets a;
  final List<String> files, shaders;
  final String? made;
  _Loan(this.a, this.files, this.shaders, [this.made]);

  final _who = <Object>{};
  Future<void>? _coming;
  bool _here = false;

  Future<void> hold(Object who) {
    _who.add(who);
    return _coming ??= Future.wait([a.bring(files), a.learn(shaders)]).then((_) {
      _here = true;
      if (_who.isEmpty) _back();
    });
  }

  void drop(Object who) {
    if (_who.remove(who) && _who.isEmpty && _here) _back();
  }

  void _back() {
    _coming = null;
    _here = false;
    for (final k in a._made.keys.where((k) => shaders.contains(k) || (made != null && k.startsWith(made!))).toList()) {
      a.forget(k);
    }
    a._putAway(files);
  }

  /// All of it has come.
  bool get here => _here && files.every((f) => a.has(f.substring(0, f.indexOf('.')))) && shaders.every(a._prog.containsKey);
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
