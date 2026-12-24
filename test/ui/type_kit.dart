import 'dart:math' as math;

import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// Longest names a plate takes.
const longA = 'Wanderleia', longB = 'Maximilian';

/// What is read with the phone lying on the table is printed at 34 of the 1000
/// units of its width; what somebody has to act on, at 38; nothing anywhere
/// goes under 30.
const onTable = 34.0, toAct = 38.0, least = 30.0;

/// How big the things inside [box] come out, whatever their angle.
double zoomOf(RenderObject box) {
  final m = box.getTransformTo(null).storage;
  return math.sqrt(m[0] * m[0] + m[1] * m[1]);
}

/// Sizes of everything the game prints, taken where it ends up: after a label
/// has shrunk to fit and after every scale around it.
class TypeAudit {
  final _seen = <String, double>{};

  /// Call once at the top of `main`.
  void listen() {
    setUpAll(() => Label.audit = (l) => _note(l.text, l.cap));
    tearDownAll(() => Label.audit = null);
    // Baked pieces only print again when the shelf is empty.
    setUp(() {
      _seen.clear();
      Bakery.clear();
    });
  }

  void _note(String text, double size) {
    if (text.trim().isNotEmpty && size < (_seen[text] ?? double.infinity)) _seen[text] = size;
  }

  /// Everything under [floor] so far, smallest first, and starts over. [scale]
  /// is how much the stage shrinks the pieces shown since the last call.
  List<String> under(double floor, {double scale = 1}) {
    final all = [for (final MapEntry(:key, :value) in _seen.entries) if (value * scale < floor - .4) (value * scale, key)]..sort((a, b) => a.$1.compareTo(b.$1));
    _seen.clear();
    return [for (final (size, text) in all) '${size.toStringAsFixed(1)}  $text'];
  }

  /// Notes what is on screen and only the tree knows about.
  void read(WidgetTester tester) {
    for (final e in find.byType(RichText).evaluate()) {
      final p = e.renderObject! as RenderParagraph;
      _note(p.text.toPlainText(), (p.text.style?.fontSize ?? 14) * zoomOf(p));
    }
    for (final e in find.byType(WorkedText).evaluate()) {
      _note((e.widget as WorkedText).text, printed(e));
    }
    // A whole painting that came out smaller hides its letters from both.
    for (final e in find.byType(Baked).evaluate()) {
      final k = zoomOf(e.renderObject!);
      if (k < .985 && e.findAncestorWidgetOfExactType<WorkedText>() == null) _note('painting ${(e.widget as Baked).bakeKey} scaled', 0);
    }
  }

  /// The size a [WorkedText] comes out at.
  static double printed(Element e) {
    final w = e.widget as WorkedText;
    return Label(w.text, w.style, maxWidth: w.maxWidth, maxHeight: w.maxHeight, maxLines: w.maxLines, align: w.align).cap * zoomOf(e.renderObject!);
  }

  /// Lays one piece of the table out at its own size, one unit per logical pixel.
  Future<void> table(WidgetTester tester, Size size, Widget child, [int ms = 700]) async {
    tester.view.physicalSize = const Size(1000, 2222) * coarse;
    tester.view.devicePixelRatio = coarse;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: size, child: KeyedSubtree(key: UniqueKey(), child: child)))));
    await settle(tester, ms);
    expect(tester.takeException(), isNull);
    read(tester);
  }
}
