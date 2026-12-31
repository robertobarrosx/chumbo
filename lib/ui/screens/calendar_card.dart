import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide Page;

import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../letters/owed_strip.dart' show paintTack;
import '../surfaces.dart';
import 'leaf_calendar.dart';
import 'overleaf.dart';
import 'pair_numbers.dart';

/// The calendar of a pair whose page has no room for all of their numbers: a paper of its own,
/// held by one tack, with those numbers on its back.
class CalendarCard extends StatelessWidget {
  final OverleafState it;
  final LeafCalendar leaves;
  final int weeks;
  final Rest rest;

  /// Where it lies on the page, and what the page is called when it is baked.
  final Rect on;
  final Object name;
  const CalendarCard(this.it, {super.key, required this.leaves, required this.weeks, required this.rest, required this.on, required this.name});

  Object get _key => ('calendar', name, weeks, rest.modes, rest.rows.length, rest.phrase);

  @override
  Widget build(BuildContext context) {
    final painter = _CardPainter(this, CoreSpace.ratioOf(context), CoreSpace.lightOf(context));
    return CustomPaint(
      painter: painter,
      // Both sides are there as soon as the corner is, which shows a bit of the other one.
      child: Soon([(_) => painter._inTheAir(), (ratio) => arrowOf(true, ratio)]),
    );
  }
}

class _CardPainter extends CustomPainter {
  final CalendarCard card;
  final double ratio;
  final Color light;
  _CardPainter(this.card, this.ratio, this.light) : super(repaint: Listenable.merge([card.it.moves, Grit.epoch]));

  Rect get _r => Offset.zero & card.on.size;

  Side side(bool back) {
    final box = _r.inflate(8);
    return (
      on: box,
      picture: Bakery.get((card._key, back), box, ratio, (c) {
        if (!back) return card.leaves.paint(c, _r, card.weeks, turns: true);
        card.leaves.paintBack(c, _r, card.weeks);
        c
          ..save()
          ..translate(-card.on.left, -card.on.top);
        card.rest.paintOver(c, card.on);
        c.restore();
      }),
    );
  }

  /// It is the same corner on both sides, so it goes over with the rest of the sheet.
  Curl _curl(bool back) => Curl(_r, back ? _r.topLeft : _r.topRight, card.it.corner);

  static const _soft = 70.0;
  ui.Image _inTheAir() => Bakery.get(
    ('calendar in the air', card.on.height.round()),
    _r.inflate(_soft),
    ratio * .16,
    (c) => c.drawRect(_r.deflate(8), Paint()..color = const Color(0xFF040100)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24)),
  );

  /// Its shadow while it lies there, close under it. Under the corner there is another one.
  void _under(Canvas c, bool back, [double much = 1]) {
    if (much <= 0) return;
    final all = _r.inflate(28);
    c.save();
    if (card.it.corner > .02) c.clipPath(_curl(back).flat(all));
    Bakery.draw(c, Bakery.get(('calendar shade', card.on.height.round()), all, ratio * .6, (c) => paintShadow(c, sheetPath(_r, 88, wear: 2.2), lift: 7, strength: .8)), all, opacity: much);
    c.restore();
  }

  /// And while it is up: soft, and to the right of it.
  void _below(Canvas c, double angle) {
    final air = math.sin(angle);
    if (air < .02) return;
    final half = _r.width / 2, high = 150 * air, ends = [-half * math.cos(angle) + .2 * math.max(0, high - half * air), half * math.cos(angle) + .2 * (high + half * air)]..sort();
    final image = _inTheAir(), to = Rect.fromLTRB(_r.center.dx + ends[0], _r.top + .16 * high, _r.center.dx + ends[1], _r.bottom + .3 * high).inflate(_soft), k = image.width / (_r.width + 2 * _soft);
    final cap = math.min(_soft + 40, to.width / 2), p = Paint()..filterQuality = FilterQuality.medium..color = Color.fromRGBO(0, 0, 0, .58 * math.min(1, air * 1.6));
    // Its two ends stay as soft as they are, however narrow it gets.
    for (final (a, b, x, y) in [(0.0, _soft + 40, to.left, to.left + cap), (_soft + 40, _r.width + _soft - 40, to.left + cap, to.right - cap), (_r.width + _soft - 40, _r.width + 2 * _soft, to.right - cap, to.right)]) {
      if (y - x > .1) c.drawImageRect(image, Rect.fromLTRB(a * k, 0, b * k, image.height.toDouble()), Rect.fromLTRB(x, to.top, y, to.bottom), p);
    }
  }

  void _lying(Canvas c, bool back, Color light) {
    final up = side(back), curl = _curl(back);
    if (card.it.corner <= .02) return Bakery.draw(c, up.picture, up.on, light: light);
    c
      ..save()
      ..clipPath(curl.flat(up.on));
    Bakery.draw(c, up.picture, up.on, light: light);
    c.restore();
    curl.paint(c, side(!back), light: light);
    drawArrow(c, curl, ratio, light);
  }

  /// The tack comes out for as long as the sheet is in the air: [out], from 0 to 1.
  void _tack(Canvas c, double out) {
    if (out >= 1) return;
    final head = Rect.fromCircle(center: Offset.zero, radius: 24), image = Bakery.get('calendar tack', head, ratio, (c) => paintTack(c, Offset.zero, 10, seed: 5));
    Bakery.draw(c, image, Rect.fromCircle(center: Offset(_r.center.dx, _r.top + 5 - 18 * out), radius: 24 * (1 + .7 * out)), opacity: 1 - out, light: light);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final it = card.it;
    if (it.turning && it.faint) {
      for (final (back, seen) in [(it.over, it.fade.$1), (!it.over, it.fade.$2)]) {
        if (seen <= 0) continue;
        canvas.saveLayer(_r.inflate(40), Paint()..color = Color.fromRGBO(0, 0, 0, seen));
        _under(canvas, back);
        _lying(canvas, back, light);
        canvas.restore();
      }
      return _tack(canvas, 0);
    }
    final t = it.turning ? overWay(it.way) : 0.0, angle = math.pi * t;
    _under(canvas, it.over != t > .5, 1 - 2.4 * math.sin(angle));
    _below(canvas, angle);
    if (t > 0 && it.corner <= .02) {
      paintTurn(canvas, _r, from: side(it.over), to: side(!it.over), t: t, light: light);
    } else {
      canvas.save();
      if (t > 0) canvas.transform(turned(_r.center, angle).storage);
      _lying(canvas, it.over, turnLight(angle, light));
      canvas.restore();
    }
    _tack(canvas, it.turning ? Curves.easeOut.transform(math.min(1, math.min(it.way / .2, (1 - it.way) / .16))) : 0);
  }

  @override
  bool shouldRepaint(_CardPainter old) => old.card._key != card._key || old.card.on != card.on || old.ratio != ratio || old.light != light;
}
