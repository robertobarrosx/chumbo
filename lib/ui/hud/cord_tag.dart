import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../lettering.dart';
import '../letters/pen.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The label tied to each end of the cord of the blind, on the morning after: what to do, and
/// that one of them alone will not do it. It hangs from the wood by a piece of string, on the
/// side where the thumb does not come from, and goes with it as it is pulled.
///
/// Laid out round the end of the cord, which is at [knot], or as far from the other edge for
/// who is [leftHanded].
class CordTag extends StatelessWidget {
  static const size = Size(440, 250), knot = Offset(420, 26);

  final bool leftHanded;
  const CordTag({super.key, this.leftHanded = false});

  static const _card = Rect.fromLTWH(0, 0, 340, 172), _hole = Offset(309, 84);
  static final _bleed = const EdgeInsets.fromLTRB(26, 20, 26, 40);

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${Rotulo.puxem.toLowerCase()} ${Rotulo.asDuasPontas}',
    child: Baked(bakeKey: ('cord-tag', leftHanded), bleed: _bleed, paint: (c, s) => _paint(c), child: SizedBox.fromSize(size: size)),
  );

  /// Of manila, with two corners off at the end with the eyelet.
  static final _outline = Path()
    ..addPolygon([
      _card.topLeft, _card.topRight - const Offset(34, 0), _card.topRight + const Offset(0, 34), _card.bottomRight - const Offset(0, 34), _card.bottomRight - const Offset(34, 0), _card.bottomLeft, //
    ], true);

  void _paint(Canvas c) {
    void turnsOver(double wide) {
      if (!leftHanded) return;
      c
        ..translate(wide, 0)
        ..scale(-1, 1);
    }

    c.save();
    turnsOver(size.width);
    const at = Offset(16, 62), turn = -.06;
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn);
    paintShadow(c, _outline, lift: 10);
    paintPaper(c, _card, seed: 41, age: .8, thickness: 2.4, outline: _outline, shadow: false);
    // The eyelet, and the ring of red board that keeps the string from tearing it.
    c
      ..drawCircle(_hole, 21, Paint()..color = const Color(0xFF9A2B1C))
      ..drawCircle(_hole, 21, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0x66300402))
      ..drawCircle(_hole, 9.5, Paint()..color = const Color(0xFF140A05));
    c.save();
    turnsOver(290);
    final what = Label(Rotulo.puxem, Face.title(80), maxWidth: 250, maxHeight: 90), all = Label(Rotulo.asDuasPontas, Face.body(41, weight: 760, height: 1.05), maxWidth: 256, maxHeight: 50);
    work(c, Rect.fromLTWH(16, 14, 258, 92), (c, p) => what.stampAt(Offset(145 - what.width / 2, 14))(c, p), Craft.letterpress, color: Tone.redInk, size: 80);
    work(c, Rect.fromLTWH(16, 104, 262, 54), (c, p) => all.stampAt(Offset(145 - all.width / 2, 106))(c, p), Craft.letterpress, color: Tone.ink, size: 41);
    c
      ..restore()
      ..restore();

    // Twine, twice through the hole and round the cord.
    final hole = at + Offset(_hole.dx * math.cos(turn) - _hole.dy * math.sin(turn), _hole.dx * math.sin(turn) + _hole.dy * math.cos(turn));
    for (final (bow, wide) in const [(26.0, 5.0), (-10.0, 4.4)]) {
      final way = knot - hole;
      final line = [
        for (var i = 0; i <= 18; i++) hole + way * (i / 18) + Offset(-way.dy, way.dx) / way.distance * bow * math.sin(math.pi * i / 18),
      ];
      c
        ..drawPath(penLine([for (final p in line) p + const Offset(3, 7)], wide), Paint()..color = const Color(0x73000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3))
        ..drawPath(penLine(line, wide), Paint()..color = const Color(0xFFB99058));
    }
    c.restore();
  }
}
