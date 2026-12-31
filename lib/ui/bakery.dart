import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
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

  static List<VoidCallback>? _later;
  static final _bare = () {
    final recorder = ui.PictureRecorder();
    Canvas(recorder);
    return recorder.endRecording().toImageSync(1, 1);
  }();

  /// Whatever [show] would paint is not painted: how to do it goes to [list], one surface
  /// each, and what comes out of [show] meanwhile is not to be looked at.
  static void putOff(List<VoidCallback> list, VoidCallback show) {
    final before = _later;
    _later = list;
    show();
    _later = before;
  }

  /// Sizes come out of sums and halves, and a piece that is being moved about finds itself
  /// a hair wider than it was: to a sixteenth, that is the same piece.
  static (int, int, int, int) _near(Rect r) => ((r.left * 16).round(), (r.top * 16).round(), (r.right * 16).round(), (r.bottom * 16).round());

  /// Whether something has already been painted for this very frame. Whoever can wait for the
  /// next one, waits.
  static bool get busy => _lately == SchedulerBinding.instance.currentSystemFrameTimeStamp;
  static Duration? _lately;

  /// The image of [paint] over [bounds] (core pixels, bleed included).
  static ui.Image get(Object key, Rect bounds, double ratio, Painting paint) {
    if (!Grit.ready) Grit.load();
    final full = (key, _near(bounds), (ratio * 1000).round(), Grit.epoch.value);
    if (_kept[full] case final hit?) return hit;
    if (_shelf.remove(full) case final hit?) {
      _loose -= _size(hit);
      return _put(full, hit);
    }
    if (_later case final list?) {
      list.add(() => get(key, bounds, ratio, paint));
      return _bare;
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
    _lately = SchedulerBinding.instance.currentSystemFrameTimeStamp;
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

/// After the next frame, and there is one even where nothing moves.
void _afterNextFrame(VoidCallback paint) => WidgetsBinding.instance
  ..addPostFrameCallback((_) => paint())
  ..ensureVisualUpdate();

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

  void _next() => _afterNextFrame(() {
    if (!mounted || _at >= widget.pieces.length) return;
    widget.pieces[_at++](CoreSpace.ratioOf(context));
    _next();
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Something that is about to be put on the table, for whoever wants it painted by then:
/// [child] is laid out for one frame, out of everybody's sight, and all that it is made of
/// is painted after that, one surface a frame. Its clocks do not run: on a frame that takes
/// long, it would land and be heard before anybody has seen it.
class Beforehand extends StatefulWidget {
  final Widget child;
  const Beforehand({super.key, required this.child});

  @override
  State<Beforehand> createState() => _BeforehandState();
}

class _BeforehandState extends State<Beforehand> {
  final _left = <VoidCallback>[];
  bool _known = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _known = true);
      _next();
    });
  }

  void _next() => _afterNextFrame(() {
    if (!mounted || _left.isEmpty) return;
    _left.removeAt(0)();
    _next();
  });

  @override
  Widget build(BuildContext context) => _known ? const SizedBox.shrink() : TickerMode(enabled: false, child: ExcludeSemantics(child: IgnorePointer(child: _PutOff(_left, child: widget.child))));
}

class _PutOff extends SingleChildRenderObjectWidget {
  final List<VoidCallback> list;
  const _PutOff(this.list, {required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPutOff(list);
}

class _RenderPutOff extends RenderProxyBox {
  final List<VoidCallback> list;
  _RenderPutOff(this.list);

  @override
  void paint(PaintingContext context, Offset offset) => Bakery.putOff(list, () => super.paint(context, offset + const Offset(0, 1e5)));
}

/// Paints [paint] once into an image and shows that image. [bakeKey] must name
/// everything the painting depends on except its size.
class Baked extends StatelessWidget {
  final Object bakeKey;
  final void Function(Canvas canvas, Size size) paint;

  /// How far the painting spills out of the box (shadows, wax, torn edges).
  final EdgeInsets bleed;

  /// The size it is painted at, for a piece that now and then finds a little less room than
  /// it is used to: the same picture is squeezed into that.
  final Size? full;
  final Widget? child;

  const Baked({super.key, required this.bakeKey, required this.paint, this.bleed = EdgeInsets.zero, this.full, this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: BakedPainter(bakeKey, paint, bleed, CoreSpace.ratioOf(context), CoreSpace.lightOf(context), full),
    child: child,
  );
}

class BakedPainter extends CustomPainter {
  final Object bakeKey;
  final void Function(Canvas canvas, Size size) art;
  final EdgeInsets bleed;
  final double ratio;
  final Color light;
  final Size? full;
  BakedPainter(this.bakeKey, this.art, this.bleed, this.ratio, this.light, [this.full]) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final whole = full ?? size, all = bleed.inflateRect(Offset.zero & whole), x = size.width / whole.width, y = size.height / whole.height;
    final image = Bakery.get(bakeKey, all, ratio, (c) => art(c, whole));
    Bakery.draw(canvas, image, Rect.fromLTRB(all.left * x, all.top * y, all.right * x, all.bottom * y), light: light);
  }

  @override
  bool shouldRepaint(BakedPainter old) => old.bakeKey != bakeKey || old.ratio != ratio || old.light != light || old.bleed != bleed || old.full != full;
}
