import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'stage.dart';

/// Shock wave, double vision and colour loss after a blast. Reads the scene
/// back only while something is happening, so a calm table costs nothing.
class Lens extends StatelessWidget {
  final Stage stage;
  final Widget child;
  const Lens({super.key, required this.stage, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!ui.ImageFilter.isShaderFilterSupported) return child;
    return ListenableBuilder(
      listenable: stage,
      // Blood and sparks fly past the edge of the screen. The filter works on
      // whatever was drawn, so without this its picture would be larger than
      // the table and the shock would start from the wrong place.
      child: ClipRect(child: child),
      builder: (context, child) {
        final s = stage, on = !s.lite && (s.shock > .01 || s.sway > .01 || s.grey > .01);
        final ui.ImageFilter filter;
        if (on) {
          // The engine fills the first two floats with the texture size.
          final sh = s.assets.fx('post');
          for (final (i, v) in [s.shock, s.sway, s.grey, s.time, s.shockCenter.dx, s.shockCenter.dy].indexed) {
            sh.setFloat(i + 2, v);
          }
          filter = ui.ImageFilter.shader(sh, filterQuality: FilterQuality.low);
        } else {
          filter = ui.ImageFilter.blur();
        }
        return ImageFiltered(imageFilter: filter, enabled: on, child: child);
      },
    );
  }
}
