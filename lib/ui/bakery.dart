import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'core_space.dart';
import 'grit.dart';

typedef Painting = void Function(Canvas canvas);

/// Rasterises expensive, static paintings once and keeps the images. Impeller
/// has no raster cache of its own, so blurs, layers and thousands of strokes
/// are only affordable when they end up as a single textured quad per frame.
abstract final class Bakery {
  /// The longest unused first, and what is not let go of.
  static final _shelf = <Object, ui.Image>{}, _kept = <Object, ui.Image>{};
  static int _loose = 0, _held = 0;
  static bool _keeping = false;

  /// About ten full card faces on a 1220-wide phone. What is kept counts too,
  /// but never leaves less than [room] for all that comes and goes.
  static int budget = 120 << 20, room = 48 << 20;

  static int get bytes => _loose + _held;

  /// Whatever is painted or asked for from here until [kept] stays, however long
  /// nobody looks at it: the cloth of the pause may wait for an hour, and has to
  /// be there at once. Lets go of what was kept before.
  static void keep() {
    release();
    _keeping = true;
  }

  static void kept() {
    _keeping = false;
    _tidy();
  }

  static void release() {
    _shelf.addAll(_kept);
    _kept.clear();
    _loose += _held;
    _held = 0;
    _keeping = false;
  }

  static int _size(ui.Image i) => i.width * i.height * 4;

  /// The phone is short of memory: all that can be painted again goes.
  static void spare() => _tidy(0);

  static void _tidy([int? limit]) {
    final most = limit ?? math.max(room, budget - _held);
    while (_loose > most && _shelf.length > 1) {
      final old = _shelf.remove(_shelf.keys.first)!;
      _loose -= _size(old);
      // Pictures already recorded keep their own reference to the pixels.
      old.dispose();
    }
  }

  /// Hears of every painting as it is made, and its size in pixels: in the
  /// middle of a match there should be none.
  static void Function(Object key, int pixels)? onPaint;

  /// The image of [paint] over [bounds] (core pixels, bleed included).
  static ui.Image get(Object key, Rect bounds, double ratio, Painting paint) {
    if (!Grit.ready) Grit.load();
    final full = (key, bounds, (ratio * 1000).round(), Grit.epoch.value);
    if (_kept[full] case final hit?) return hit;
    if (_shelf.remove(full) case final hit?) {
      _loose -= _size(hit);
      return _put(full, hit);
    }
    final w = (bounds.width * ratio).ceil().clamp(1, 4096), h = (bounds.height * ratio).ceil().clamp(1, 4096);
    final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
    canvas.scale(w / bounds.width, h / bounds.height);
    canvas.translate(-bounds.left, -bounds.top);
    paint(canvas);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    _put(full, image);
    onPaint?.call(key, w * h);
    _tidy();
    return image;
  }

  static ui.Image _put(Object full, ui.Image image) {
    if (_keeping) {
      _held += _size(image);
      return _kept[full] = image;
    }
    _loose += _size(image);
    return _shelf[full] = image;
  }

  static void draw(Canvas canvas, ui.Image image, Rect to, {double opacity = 1, Color light = const Color(0xFFFFFFFF), Color? wash}) {
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    if (wash != null) {
      p.colorFilter = ColorFilter.mode(wash, BlendMode.srcATop);
    } else if (light != const Color(0xFFFFFFFF)) {
      p.colorFilter = ColorFilter.mode(light, BlendMode.modulate);
    }
    canvas.drawImageRect(image, Offset.zero & Size(image.width.toDouble(), image.height.toDouble()), to, p);
  }

  static void clear() {
    release();
    for (final i in _shelf.values) {
      i.dispose();
    }
    _shelf.clear();
    _loose = 0;
  }
}

/// Paints what will be needed next while nothing on the table moves, one piece a
/// frame: whatever is painted costs a phone a part of the frame that it is painted in.
class Meanwhile extends StatefulWidget {
  final List<void Function(double ratio)> pieces;
  const Meanwhile(this.pieces, {super.key});

  @override
  State<Meanwhile> createState() => _MeanwhileState();
}

class _MeanwhileState extends State<Meanwhile> {
  int _at = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _at >= widget.pieces.length) return;
    widget.pieces[_at++](CoreSpace.ratioOf(context));
    _next();
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Paints [paint] once into an image and shows that image. [bakeKey] must name
/// everything the painting depends on except its size.
class Baked extends StatelessWidget {
  final Object bakeKey;
  final void Function(Canvas canvas, Size size) paint;

  /// How far the painting spills out of the box (shadows, wax, torn edges).
  final EdgeInsets bleed;
  final Widget? child;

  const Baked({super.key, required this.bakeKey, required this.paint, this.bleed = EdgeInsets.zero, this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: BakedPainter(bakeKey, paint, bleed, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
    child: child,
  );
}

class BakedPainter extends CustomPainter {
  final Object bakeKey;
  final void Function(Canvas canvas, Size size) art;
  final EdgeInsets bleed;
  final double ratio;
  final Color light;
  BakedPainter(this.bakeKey, this.art, this.bleed, this.ratio, this.light) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = bleed.inflateRect(Offset.zero & size);
    final image = Bakery.get(bakeKey, bounds, ratio, (c) => art(c, size));
    Bakery.draw(canvas, image, bounds, light: light);
  }

  @override
  bool shouldRepaint(BakedPainter old) => old.bakeKey != bakeKey || old.ratio != ratio || old.light != light || old.bleed != bleed;
}
