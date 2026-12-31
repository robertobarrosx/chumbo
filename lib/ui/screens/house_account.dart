import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/fim.dart';
import '../../content/porao.dart';
import '../../content/rotulos.dart';
import '../../game/ledger.dart';
import '../../game/rules.dart' show Cellar, GameMode;
import '../lettering.dart';
import '../mode_emblems.dart';
import '../ornaments.dart';
import '../theme.dart';

/// What two people did against the house, side by side, on their page of the ledger:
/// won and lost, and how far down its cellar they have won.
class HouseAccount {
  final int won, lost;

  /// The deepest step these two ever won at, and the deepest that is open here.
  final Cellar? best;
  final Cellar open;
  final Label _say;
  HouseAccount._(this.won, this.lost, this.best, this.open, this._say);

  /// Null when they never sat down with it.
  static HouseAccount? of(Page p, Cellar open) => p.houseWon + p.houseLost == 0
      ? null
      : HouseAccount._(p.houseWon, p.houseLost, p.houseBest, open, Label(fraseDaSintonia(p.inTune, p.asked), Face.body(37, weight: 640, italic: true, height: 1.12), maxWidth: 600, maxLines: 2));

  String get _score => '$won a $lost';

  String get spoken => [
    '${Rotulo.contraACasa}: $_score.',
    if (best case final c?) '${Rotulo.venceramNo(c)}: ${c.texto.nome}.',
    _say.text,
  ].join(' ');

  static const _head = 84.0, _step = 48.0;

  /// What it takes of a page, with how well they know each other or without it.
  double height({bool brief = false}) => _head + (best == null ? 0 : _step) + (brief ? 0 : _say.height);

  void _emblem(Canvas c, Offset at, double r) {
    if (best case final deep?) return printStairs(c, at, r * 1.09, won: deep, open: open);
    final art = modeArt(GameMode.house), k = (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(r / 100, r / 100, 1, 1)).storage, area = Rect.fromCircle(center: at, radius: r * 1.2);
    work(c, area, (cv, p) => cv.drawPath(art.accent.transform(k), p), Craft.letterpress, color: _blue, size: math.max(34, r * .6));
    work(c, area, (cv, p) => cv.drawPath(art.ink.transform(k), p), Craft.letterpress, color: Tone.ink, size: math.max(34, r * .6));
  }

  /// All there is between these two, in the middle of [zone].
  void paintAlone(Canvas c, Rect zone) {
    final low = best, x = zone.center.dx;
    // In parts of a page of 640: the picture, the name, the score, the step.
    final sign = low == null ? 232.0 : 322.0, step = low == null ? 0.0 : 66.0, all = sign + 92 + 172 + step;
    final k = ((zone.height - 110) / all).clamp(.72, 1.35), read = k.clamp(.85, 1.1);
    final phrase = Label(_say.text, Face.body(41 * read, weight: 640, italic: true, height: 1.16), maxWidth: 620, maxLines: 2, align: TextAlign.center);
    final name = Label(Rotulo.contraACasa, Face.title(74 * k), maxWidth: 640), n = Label(_score, Face.title(150 * k), maxWidth: 560);
    var y = zone.center.dy - (all * k + phrase.height) / 2;
    final r = (low == null ? 104 : 142) * k;
    _emblem(c, Offset(x, y + r), r);
    y += sign * k;
    name.paint(c, name.centredOn(Offset(x, y + 34 * k)), Craft.letterpress);
    y += 92 * k;
    n.paint(c, n.centredOn(Offset(x, y + 70 * k)), Craft.pencil);
    y += 172 * k;
    if (low != null) {
      final where = Label('${Rotulo.venceramNo(low)}: ${low.texto.nome}', Face.body(43 * read, weight: 760), maxWidth: 650);
      where.paint(c, Offset(x - where.width / 2, y - 6 * k), Craft.letterpress, color: _blue);
      y += step * k;
    }
    phrase.paint(c, Offset(x - phrase.width / 2, y), Craft.letterpress, color: Tone.inkSoft);
  }

  /// On its line of the page, from [top].
  void paint(Canvas c, double top, {bool brief = false}) {
    const left = 176.0, right = 744.0;
    final mid = top + 34, high = height(brief: brief), low = best;
    _emblem(c, Offset(102, top + high / 2 - 4), math.min(56, high / 2));
    final name = Label(Rotulo.contraACasa, Face.title(50), maxWidth: 380), n = Label(_score, Face.title(66), maxWidth: 240);
    name.paint(c, Offset(left, mid - name.capMiddle), Craft.letterpress);
    n.paint(c, Offset(right - n.width, mid - n.capMiddle), Craft.pencil);
    final dots = Path();
    for (var x = left + name.width + 18; x < right - n.width - 16; x += 13) {
      dots.addOval(Rect.fromCircle(center: Offset(x, mid + 14), radius: 1.9));
    }
    work(c, Rect.fromLTRB(left, mid, right, mid + 30), (cv, p) => cv.drawPath(dots, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
    var y = top + 70;
    if (low != null) {
      Label(Rotulo.venceramNo(low), Face.body(38, weight: 760), maxWidth: right - left).paint(c, Offset(left, y), Craft.letterpress, color: _blue);
      y += _step;
    }
    if (!brief) _say.paint(c, Offset(left, y), Craft.letterpress, color: Tone.inkSoft);
  }

  /// Only what it has to say about how well they know each other, for a page that told the
  /// rest: [phrase] high, with its middle on [y].
  late final Label _alone = Label(_say.text.replaceAll('\n', ' '), _say.style, maxWidth: 640, maxLines: 2, align: TextAlign.center);
  double get phrase => _alone.height;
  void paintPhrase(Canvas c, double y) => _alone.paint(c, Offset(400 - _alone.width / 2, y - _alone.height / 2), Craft.letterpress, color: Tone.inkSoft);

  static Color get _blue => modeColor(GameMode.house);
}

/// The stairs of the cellar from above, as a print of [r] around [at]: going down
/// clockwise from the top, each step a little smaller than the one before, with more of
/// the wall showing over it. The ones down to [won] are inked in the blue of the house,
/// the others down to [open] only drawn, and what is still shut can barely be seen. At
/// the bottom of it all there is a hole or, for whoever has won there, a fire.
void printStairs(Canvas c, Offset at, double r, {required Cellar won, required Cellar open}) {
  const eighth = math.pi / 4;
  final blue = modeColor(GameMode.house), area = Rect.fromCircle(center: at, radius: r * 1.1), type = math.max(34.0, r * .3), fine = r > 90;
  void print(Color color, Stamp stamp) => work(c, area, stamp, Craft.letterpress, color: color, size: type);
  Paint line(Paint p, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w
    ..color = p.color
    ..maskFilter = p.maskFilter
    ..blendMode = p.blendMode;
  double from(int i) => -math.pi / 2 + i * eighth;
  double far(int i) => r * (.86 - .058 * i);

  final walked = Path()..fillType = PathFillType.evenOdd, drawn = Path(), shut = Path(), wall = Path(), dim = Path();
  for (final s in Cellar.values) {
    final i = s.index, there = i <= open.index, end = far(i), near = r * .27, gap = r * .018;
    final tread = Path()
      ..arcTo(Rect.fromCircle(center: at, radius: end), from(i) + gap / end * 1.4, eighth - gap / end * 2.8, true)
      ..arcTo(Rect.fromCircle(center: at, radius: near), from(i + 1) - gap / near * 1.2, -eighth + gap / near * 2.4, false)
      ..close();
    if (i > won.index) {
      (there ? drawn : shut).addPath(tread, Offset.zero);
    } else {
      walked.addPath(tread, Offset.zero);
      // Its candle is left out of the ink.
      if (fine) walked.addPath(firePath(end * .3, heart: false), at + Offset.fromDirection(from(i) + eighth / 2, end * .66) + Offset(0, end * .135));
    }
    // The wall, hatched as in an old book.
    final lines = fine ? 13 : 7;
    for (var k = 0; k < lines && i > 0; k++) {
      final way = Offset.fromDirection(from(i) + eighth * (k + .5) / lines), a = at + way * (end + r * .035), b = at + way * r * .875;
      (there ? wall : dim)
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }
  }
  print(Color.lerp(Tone.ink, Tone.paper, .62)!, (cv, p) {
    cv.drawPath(shut, line(p, math.max(2, r * .022)));
    cv.drawPath(dim, line(p, math.max(1.3, r * .011)));
  });
  print(Tone.ink, (cv, p) {
    cv.drawPath(wall, line(p, math.max(1.5, r * .012)));
    cv.drawPath(drawn, line(p, math.max(2.4, r * .03)));
    cv.drawCircle(at, r * .965, line(p, math.max(3.4, r * .05)));
    if (won != Cellar.bottom) cv.drawCircle(at, r * .17, p);
  });
  print(blue, (cv, p) {
    cv.drawPath(walked, p);
    cv.drawCircle(at, r * .895, line(p, math.max(1.8, r * .014)));
    if (won == Cellar.bottom) cv.drawPath(firePath(r * .4, heart: fine).shift(at.translate(0, r * .18)), p);
  });
}
