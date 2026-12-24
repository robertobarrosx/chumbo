import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'core_space.dart';
import 'grit.dart';

typedef Painting = void Function(Canvas canvas);

/// Rasterises expensive, static paintings once and keeps the images. Impeller
/// has no raster cache of its own, so blurs, layers and thousands of strokes
/// are only affordable when they end up as a single textured quad per frame.
abstract final class Bakery {
  static final _shelf = <Object, ui.Image>{};
  static int _bytes = 0;

  /// About ten full card faces on a 1220-wide phone.
  static int budget = 120 << 20;

  static int get bytes => _bytes;

  /// The image of [paint] over [bounds] (core pixels, bleed included).
  static ui.Image get(Object key, Rect bounds, double ratio, Painting paint) {
    if (!Grit.ready) Grit.load();
    final full = (key, bounds, (ratio * 1000).round(), Grit.epoch.value);
    final hit = _shelf.remove(full);
    if (hit != null) return _shelf[full] = hit;
    final w = (bounds.width * ratio).ceil().clamp(1, 4096), h = (bounds.height * ratio).ceil().clamp(1, 4096);
    final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
    canvas.scale(w / bounds.width, h / bounds.height);
    canvas.translate(-bounds.left, -bounds.top);
    paint(canvas);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    _shelf[full] = image;
    _bytes += w * h * 4;
    while (_bytes > budget && _shelf.length > 1) {
      final old = _shelf.remove(_shelf.keys.first)!;
      _bytes -= old.width * old.height * 4;
      // Pictures already recorded keep their own reference to the pixels.
      old.dispose();
    }
    return image;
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
    for (final i in _shelf.values) {
      i.dispose();
    }
    _shelf.clear();
    _bytes = 0;
  }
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
