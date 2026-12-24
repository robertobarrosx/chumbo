import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Tileable noise textures, computed once at start-up. They are what turns flat
/// gradients into metal, paper and wood. Await [Grit.load] during the splash;
/// otherwise the first bake starts it, comes out smooth and is repainted when
/// the textures arrive ([epoch]). The numbers are crunched off the UI thread.
abstract final class Grit {
  /// Fine neutral grain, opaque grey (use with overlay / softLight).
  static ui.Image? grain;

  /// Long horizontal streaks, opaque grey: brushed metal.
  static ui.Image? brushed;

  /// Wood figure, opaque grey: rings stretched along x.
  static ui.Image? figure;

  /// Big soft blotches, white with alpha (tint with a srcIn filter).
  static ui.Image? cloud;

  /// Sparse round specks, white with alpha: pits, foxing, soot.
  static ui.Image? speck;

  /// Flaky patches, white with alpha: where ink did not take.
  static ui.Image? wear;

  /// Bumped when textures become available; part of every bake key.
  static final epoch = ValueNotifier(0);
  static Future<void>? _loading;

  static bool get ready => epoch.value > 0;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    final all = await Future.wait([for (var i = 0; i < 6; i++) _image(i)]);
    grain = all[0];
    brushed = all[1];
    figure = all[2];
    cloud = all[3];
    speck = all[4];
    wear = all[5];
    epoch.value++;
  }

  static Future<ui.Image> _image(int kind) async {
    final px = await compute(_pixels, kind), side = kind < 3 ? 512 : 256, done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, side, side, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  /// The first three are opaque greys, the others are masks.
  static Uint8List _pixels(int kind) {
    final field = [_grain, _brushed, _figure, _cloud, _speck, _wear][kind](), px = Uint8List(field.length * 4);
    for (var i = 0, o = 0; i < field.length; i++, o += 4) {
      final v = (field[i] * 255).round().clamp(0, 255);
      px[o] = px[o + 1] = px[o + 2] = v;
      px[o + 3] = kind < 3 ? 255 : v;
    }
    return px;
  }

  static Float32List _grain() {
    final a = _fbm(512, 512, 11, 90, 90, 2, .6), r = math.Random(5);
    var prev = .5;
    for (var i = 0; i < a.length; i++) {
      // Slightly correlated white noise reads as tooth, not as static.
      prev = prev * .45 + r.nextDouble() * .55;
      a[i] = .5 + (a[i] - .5) * .55 + (prev - .5) * .62;
    }
    return a;
  }

  static Float32List _brushed() {
    final fine = _fbm(512, 512, 23, 3, 256, 1, .5), mid = _fbm(512, 512, 24, 2, 64, 2, .6);
    for (var i = 0; i < fine.length; i++) {
      fine[i] = .5 + (fine[i] - .5) * .75 + (mid[i] - .5) * .5;
    }
    return fine;
  }

  static Float32List _figure() {
    final bend = _fbm(512, 512, 31, 1, 3, 3, .5), pore = _fbm(512, 512, 32, 4, 200, 1, .5);
    final out = Float32List(512 * 512);
    for (var y = 0; y < 512; y++) {
      for (var x = 0; x < 512; x++) {
        final i = y * 512 + x;
        final ring = (y / 512 * 11 + bend[i] * 5.2) % 1.0;
        // Soft early wood, then a thin dark late-wood line.
        final late = math.pow(ring, 5).toDouble();
        out[i] = .66 - late * .5 + (pore[i] - .5) * .42;
      }
    }
    return out;
  }

  static Float32List _cloud() {
    final a = _fbm(256, 256, 41, 3, 3, 5, .56);
    for (var i = 0; i < a.length; i++) {
      a[i] = _step(.36, .72, a[i]);
    }
    return a;
  }

  static Float32List _speck() {
    final out = Float32List(256 * 256), r = math.Random(53);
    for (var i = 0; i < 520; i++) {
      final x = r.nextDouble() * 256, y = r.nextDouble() * 256, rad = .55 + 2.1 * math.pow(r.nextDouble(), 4), k = .25 + r.nextDouble() * .75;
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          final px = x.floor() + dx, py = y.floor() + dy;
          final d = math.sqrt((px + .5 - x) * (px + .5 - x) + (py + .5 - y) * (py + .5 - y));
          final v = k * (1 - _step(rad - .6, rad + .7, d)), at = (py % 256) * 256 + px % 256;
          if (v > out[at]) out[at] = v;
        }
      }
    }
    return out;
  }

  static Float32List _wear() {
    final a = _fbm(256, 256, 53, 60, 60, 2, .7), b = _fbm(256, 256, 54, 5, 5, 3, .5);
    for (var i = 0; i < a.length; i++) {
      a[i] = _step(.62, .74, a[i] * .82 + b[i] * .24);
    }
    return a;
  }

  static double _step(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// Tileable value noise, [px] x [py] cells in the first octave, stretched to
  /// use the whole 0..1 range.
  static Float32List _fbm(int w, int h, int seed, int px, int py, int octaves, double gain) {
    final out = Float32List(w * h), rnd = math.Random(seed);
    var amp = 1.0;
    for (var o = 0; o < octaves; o++) {
      final lw = px << o, lh = py << o;
      final cell = Float32List(lw * lh);
      for (var i = 0; i < cell.length; i++) {
        cell[i] = rnd.nextDouble();
      }
      final x0 = Int32List(w), x1 = Int32List(w), fx = Float32List(w);
      for (var x = 0; x < w; x++) {
        final t = x * lw / w, i = t.floor(), f = t - i;
        x0[x] = i % lw;
        x1[x] = (i + 1) % lw;
        fx[x] = f * f * (3 - 2 * f);
      }
      for (var y = 0; y < h; y++) {
        final t = y * lh / h, i = t.floor(), f = t - i, fy = f * f * (3 - 2 * f);
        final a = (i % lh) * lw, b = ((i + 1) % lh) * lw, row = y * w;
        for (var x = 0; x < w; x++) {
          final u = fx[x], p = x0[x], q = x1[x];
          final top = cell[a + p] + (cell[a + q] - cell[a + p]) * u;
          final low = cell[b + p] + (cell[b + q] - cell[b + p]) * u;
          out[row + x] += amp * (top + (low - top) * fy);
        }
      }
      amp *= gain;
    }
    var lo = double.infinity, hi = -double.infinity;
    for (final v in out) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    final k = 1 / (hi - lo);
    for (var i = 0; i < out.length; i++) {
      out[i] = (out[i] - lo) * k;
    }
    return out;
  }
}
