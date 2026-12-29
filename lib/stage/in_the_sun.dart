import 'dart:math';
import 'dart:ui' show FragmentShader;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'layout.dart';
import 'stage.dart';

/// Papers and plates lie on the same table as everything else, and in the morning the sun
/// comes through the blind onto them too, and onto what is written on them. As large as the
/// stage, seen from [side]. While it is night, and on a phone that has to save, it is not
/// there.
class InTheSun extends SingleChildRenderObjectWidget {
  final Stage stage;
  final int side;
  const InTheSun(this.stage, this.side, {super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderInTheSun(stage, side);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) => (renderObject as _RenderInTheSun)
    ..side = side
    ..stage = stage;
}

class _RenderInTheSun extends RenderProxyBox {
  _RenderInTheSun(this._stage, this.side);

  int side;
  Stage _stage;
  set stage(Stage it) {
    if (it == _stage) return;
    if (attached) {
      _stage.removeListener(_look);
      it.addListener(_look);
    }
    _stage = it;
    _look();
  }

  bool _on = false;
  final _stripes = LayerHandle<_Stripes>();
  FragmentShader? _blind;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _stage.addListener(_look);
    _look();
  }

  @override
  void detach() {
    _stage.removeListener(_look);
    super.detach();
  }

  @override
  void dispose() {
    _goes();
    super.dispose();
  }

  /// First the layer, and then what it draws with.
  void _goes() {
    _stripes.layer = null;
    _blind?.dispose();
    _blind = null;
  }

  /// The sun climbs all the time. Nothing has to be painted again for that: only the
  /// stripes over it are others.
  void _look() {
    final on = _stage.dawn > 0 && !_stage.lite && _stage.assets.hasDay;
    if (on != _on) {
      _on = on;
      markNeedsCompositingBitsUpdate();
      markNeedsPaint();
    } else if (on) {
      (layer as ColorFilterLayer?)?.colorFilter = _light;
      _stripes.layer?.move(_slats);
    }
  }

  /// What the sun gives to red, green and blue. All of it is painted for candles, and the sun
  /// is whiter than they are; more red than this would burn out on the brass. Behind the slats
  /// everything stays as it was painted, so that nothing there is harder to read than at night.
  static const _sun = [1.08, 1.15, 1.22];

  List<double> get _gives => [for (final v in _sun) 1 + (v - 1) * min(1, _stage.dawn * 3)];

  /// It falls on all of them, less what the slats have taken away before.
  ColorFilter get _light {
    final [r, g, b] = _gives;
    return ColorFilter.matrix([r, 0, 0, 0, 0, 0, g, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, 1, 0]);
  }

  /// `shade_day.frag`, with nothing on the table but the light and the blind. The engine only
  /// reads its numbers when all of the frame is laid out, so everybody has one of their own.
  Shader get _slats {
    final s = _stage, way = side == 0 ? .01 : -.01, sh = _blind ??= s.assets.blind();
    for (final (i, v) in [size.width, size.height, 0.0, 0.0, -1.0, 0.0, way, 0.0, -tableCenter.dx * way, -tableCenter.dy * way, tan(s.sun * pi / 180), s.slats, 0.0, for (final v in _gives) 1 / v].indexed) {
      sh.setFloat(i, v);
    }
    return sh;
  }

  @override
  bool get alwaysNeedsCompositing => _on && child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!alwaysNeedsCompositing) {
      layer = null;
      _goes();
      return super.paint(context, offset);
    }
    layer = context.pushColorFilter(offset, _light, (context, offset) {
      final it = _stripes.layer ??= _Stripes();
      it
        ..maskRect = offset & size
        ..blendMode = BlendMode.modulate
        ..move(_slats);
      context.pushLayer(it, super.paint, offset);
    }, oldLayer: layer as ColorFilterLayer?);
  }
}

class _Stripes extends ShaderMaskLayer {
  /// It may well be the shader it already has, with other numbers in it.
  void move(Shader to) {
    shader = to;
    markNeedsAddToScene();
  }
}
