import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/carta_de_voces.dart';
import '../../game/ledger.dart';
import '../grit.dart';
import '../surfaces.dart';
import 'envelope.dart';
import 'letter_sheet.dart';
import 'pencil.dart';

/// What two people keep of their own among the letters of the house: a blank sheet with a
/// stub of a pencil, or what they have sealed, and those they have read. Bake-time only.
class Ours {
  final Page page;

  /// Nothing of theirs is on its way: there is paper.
  final bool blank;
  const Ours(this.page, {required this.blank});

  Own? get sealed => page.own;
  List<Own> get kept => page.kept;
  bool get nothing => !blank && sealed == null && kept.isEmpty;

  /// As they stand on the page.
  List<String> get names => [for (final a in page.people) a.name];
}

/// The stub of a carpenter's pencil: 212 long and 42 thick. Its tip is on the origin, the rest
/// of it lies towards the right.
final pencilShape = Path()..addPolygon(const [Offset(0, -4), Offset(26, -11), Offset(80, -20), Offset(206, -20), Offset(210, 19), Offset(80, 20), Offset(24, 10), Offset(0, 5)], true);

/// Without a [shadow] it is in somebody's hand, and whoever holds it knows where that falls.
void paintPencil(Canvas c, {bool shadow = true}) {
  // The picture has a little air around it.
  const box = Rect.fromLTWH(-9.7, -30, 230, 60);
  if (shadow) c.drawPath(pencilShape.shift(const Offset(2, 6)), Paint()..color = const Color(0xA61C0D04)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  if (LetterArt.pencil case final p?) {
    c.drawImageRect(p, Offset.zero & Size(p.width.toDouble(), p.height.toDouble()), box, Paint()..filterQuality = FilterQuality.medium);
    return;
  }
  Paint across(List<Color> colors) => Paint()..shader = ui.Gradient.linear(const Offset(0, -21), const Offset(0, 21), colors, const [0, .28, .72, 1]);
  c
    ..save()
    ..clipPath(pencilShape)
    ..drawRect(box, across(const [Color(0xFF6E1512), Color(0xFF8E211C), Color(0xFF7A1814), Color(0xFF3E0A09)]))
    ..drawPath(Path()..addPolygon(const [Offset(-10, -30), Offset(60, -30), Offset(70, -13), Offset(60, 0), Offset(72, 12), Offset(58, 30), Offset(-10, 30)], true), across(const [Color(0xFFC79A62), Color(0xFFD8AE74), Color(0xFFB98A52), Color(0xFF7E5630)]))
    ..drawRect(const Rect.fromLTRB(-10, -30, 21, 30), across(const [Color(0xFF3A3A3E), Color(0xFF6A6A70), Color(0xFF3E3E42), Color(0xFF1E1E20)]))
    ..drawRect(box, grit(Grit.grain, BlendMode.overlay, .4, sx: 1.6, sy: .3))
    ..restore();
}

/// The paper of the letters with nothing on it, 900 x 500.
void paintBlank(Canvas c) {
  final r = Offset.zero & LetterSheet.size, p = LetterArt.paper;
  if (p == null) return paintLetterPaper(c, r);
  c.drawImageRect(p, Offset.zero & Size(p.width.toDouble(), p.height.toDouble()), r, Paint()..filterQuality = FilterQuality.medium);
}

/// Both names on an envelope of 780 x 510, [size] high at the most: under the middle, or one
/// over it and one under it when they are long.
List<PencilWord> namesOn(List<String> names, double size) {
  const wide = 640.0;
  final all = CartaDeVoces.envelope(names[0], names[1]), hand = Hand.of(names[0], names[1]), whole = PencilWord.measure(all, hand) * size;
  PencilWord line(String s, double y) {
    final w = PencilWord.measure(s, hand), k = math.min(size, wide / w);
    return PencilWord(s, Offset(390 - w * k / 2, y), k, hand, lean: hand.climb);
  }

  return whole > wide && all.startsWith('${names[0]} ') ? [line(names[0], 146), line(all.substring(names[0].length + 1), 440)] : [line(all, 436)];
}

/// The same, in pencil.
void writeNames(Canvas c, List<String> names, double size) => graphite(c, const Rect.fromLTWH(0, 0, 780, 510), (c) {
  for (final w in namesOn(names, size)) {
    w.paint(c);
  }
});

/// The paper of an envelope, 780 x 510. It is not the one that lies under it: its stains
/// are somewhere else.
void paintTheirEnvelope(Canvas c, {int seed = 31, bool shadow = true}) {
  const box = Rect.fromLTWH(0, 0, 780, 510);
  // It lies the other way round, but the lamp hangs where it always does.
  if (shadow) paintShadow(c, Path()..addRect(box.deflate(3)), lift: 18);
  c
    ..save()
    ..translate(780, 510)
    ..rotate(math.pi);
  drawEnvelope(c, box, seed: seed, shadow: false);
  c.restore();
}

/// The wax over the middle of an envelope of theirs: how far it goes.
const ownWax = 74.0;

/// Sealed by the two of them, 780 x 510: their names, [size] high at the most, and the wax.
void paintParcel(Canvas c, List<String> names, double size) {
  paintTheirEnvelope(c);
  writeNames(c, names, size);
  drawLetterSeal(c, const Offset(390, 255), ownWax, LetterArt.seal);
}

/// The ones they have read, tied up with string: 780 x 510 for the one on top.
void paintBundle(Canvas c, List<String> names, int count, double size) {
  const box = Rect.fromLTWH(0, 0, 780, 510), knot = Offset(390, 248);
  for (var i = math.min(count, 4) - 1; i > 0; i--) {
    c
      ..save()
      ..translate(390 + 9.0 * (i.isEven ? 1 : -1), 255 + 17.0 * i)
      ..rotate(.011 * (i.isEven ? -1 : 1))
      ..translate(-390, -255);
    i.isEven ? drawEnvelope(c, box, seed: 30 + i) : paintTheirEnvelope(c, seed: 30 + i);
    c.restore();
  }
  drawEnvelope(c, box, seed: 29);
  writeNames(c, names, size);
  // Once across and once down, and round the edges.
  final low = 510 + 17.0 * (math.min(count, 4) - 1);
  paintCord(c, Path()..moveTo(-3, 236)..quadraticBezierTo(200, 246, 390, 248)..quadraticBezierTo(600, 250, 783, 262), k: 1.5);
  paintCord(c, Path()..moveTo(398, -3)..quadraticBezierTo(392, 120, 390, 248)..quadraticBezierTo(388, 400, 380, low), k: 1.5);
  // A bow that somebody means to undo again.
  Path loop(double way) => Path()
    ..moveTo(knot.dx, knot.dy)
    ..cubicTo(knot.dx + 40 * way, knot.dy - 92, knot.dx + 168 * way, knot.dy - 104, knot.dx + 158 * way, knot.dy - 34)
    ..cubicTo(knot.dx + 148 * way, knot.dy + 18, knot.dx + 56 * way, knot.dy + 14, knot.dx, knot.dy + 2);
  paintCord(c, Path()..moveTo(knot.dx, knot.dy)..cubicTo(knot.dx - 30, knot.dy + 40, knot.dx - 104, knot.dy + 44, knot.dx - 122, knot.dy + 96), k: 1.35);
  paintCord(c, Path()..moveTo(knot.dx, knot.dy)..cubicTo(knot.dx + 34, knot.dy + 30, knot.dx + 84, knot.dy + 66, knot.dx + 138, knot.dy + 70), k: 1.35);
  paintCord(c, loop(-1), k: 1.45);
  paintCord(c, loop(1), k: 1.45);
  paintCord(c, Path()..moveTo(knot.dx - 13, knot.dy - 10)..quadraticBezierTo(knot.dx + 4, knot.dy + 2, knot.dx + 11, knot.dy + 15), k: 2.4);
}

/// The twine of the drawer along any way, [k] times its eight units thick.
void paintCord(Canvas c, Path way, {double k = 1}) {
  Paint line(double w, Color color, [double blur = 0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * k
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur * k) : null;
  c
    ..drawPath(way.shift(Offset(2 * k, 7 * k)), line(8, const Color(0x8C0A0400), 3.4))
    ..drawPath(way, line(8, const Color(0xFF6B5232)))
    ..drawPath(way.shift(Offset(-.6 * k, -1.2 * k)), line(4.6, const Color(0xFFC9AC78)));
  for (final m in way.computeMetrics()) {
    for (var x = 3.0 * k; x < m.length - 2 * k; x += 7 * k) {
      final t = m.getTangentForOffset(x)!, u = t.vector, e = Offset(-u.dy, u.dx), p = t.position;
      c.drawLine(p - e * 3.6 * k - u * 2 * k, p + e * 3.6 * k + u * 3 * k, Paint()..strokeWidth = 1.7 * k..color = const Color(0xB34A3318));
    }
  }
}
