import 'package:flutter/gestures.dart';

/// Every finger on the glass and where it is, wherever it landed: also on the dark
/// between two places, which nobody listens to.
class Glass {
  final fingers = <int, Offset>{};
  Glass() {
    GestureBinding.instance.pointerRouter.addGlobalRoute(_follow);
  }

  void _follow(PointerEvent e) {
    if (e is PointerDownEvent || e is PointerMoveEvent) fingers[e.pointer] = e.position;
    if (e is PointerUpEvent || e is PointerCancelEvent) fingers.remove(e.pointer);
  }

  void dispose() => GestureBinding.instance.pointerRouter.removeGlobalRoute(_follow);
}
