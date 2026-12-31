import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/rotulos.dart';
import '../../game/ledger.dart';
import '../../game/rules.dart' show GameMode;
import '../lettering.dart';
import '../mode_emblems.dart';
import '../theme.dart';
import 'house_account.dart';
import 'mode_screen.dart' show modeOrder;

/// The ways to play against each other. What goes against the house has a place
/// of its own.
final duels = [for (final m in modeOrder) if (m != GameMode.house) m];

/// Five small emblems with the score of each mode, [y] in the middle of what they take of a
/// page; the ones this pair has not played yet are barely inked.
void paintModes(Canvas c, double y, Page page, {double r = 46, double step = 144, double middle = 400, double type = 37}) {
  for (final (i, m) in duels.indexed) {
    final [a, b] = [for (final p in page.people) page.wins(p.name, m)];
    final played = a + b > 0, at = Offset(middle + (i - 2) * step, y - 22);
    final art = modeArt(m), k = (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(r / 100, r / 100, 1, 1)).storage, area = Rect.fromCircle(center: at, radius: r * 1.2);
    Color ink(Color color) => played ? color : Color.lerp(color, Tone.paper, .66)!;
    work(c, area, (cv, p) => cv.drawPath(art.accent.transform(k), p), Craft.letterpress, color: ink(modeColor(m)), size: 32);
    work(c, area, (cv, p) => cv.drawPath(art.ink.transform(k), p), Craft.letterpress, color: ink(Tone.ink), size: 32);
    final l = Label(played ? '$a × $b' : '–', Face.body(type, weight: 780), maxWidth: step - 10);
    l.paint(c, Offset(at.dx - l.width / 2, at.dy + r + 12), Craft.letterpress, color: ink(Tone.ink));
  }
}

/// What it is, and what each of the two has of it.
typedef PairRow = (String what, String mine, String theirs);

/// The quickest draw, if anybody ever drew, then the longest run.
List<PairRow> rowsOf(Page page) {
  final [a, b] = page.people;
  String time(int? ms) => ms == null ? '–' : '${(ms / 1000).toStringAsFixed(3).replaceAll('.', ',')} s';
  String run(int n) => n == 0 ? '–' : '$n';
  return [
    if (a.fastestDraw != null || b.fastestDraw != null) (Rotulo.saqueMaisRapido, time(a.fastestDraw), time(b.fastestDraw)),
    (Rotulo.melhorSequencia, run(a.bestStreak), run(b.bestStreak)),
  ];
}

/// Small table with dotted leaders, from [top] on, one row every [step].
void paintRows(Canvas c, double top, List<PairRow> rows, {double step = 60}) {
  if (rows.isEmpty) return;
  final dots = Path();
  for (final (i, (label, mine, theirs)) in rows.indexed) {
    final y = top + i * step, l = Label(label, Face.body(35, weight: 640), maxWidth: 336);
    l.paint(c, Offset(400 - l.width / 2, y - l.height / 2), Craft.letterpress, color: Tone.inkSoft);
    for (final (side, value) in [(-1, mine), (1, theirs)]) {
      final v = Label(value, Face.body(39, weight: 780), maxWidth: 170), x = side < 0 ? 56.0 : 744 - v.width;
      v.paint(c, Offset(x, y - v.height / 2), Craft.letterpress);
      final from = side < 0 ? x + v.width + 14 : 400 + l.width / 2 + 14, to = side < 0 ? 400 - l.width / 2 - 14 : x - 14;
      for (var d = from + ((to - from) % 13) / 2; d <= to; d += 13) {
        dots.addOval(Rect.fromCircle(center: Offset(d, y + 9), radius: 1.9));
      }
    }
  }
  work(c, Rect.fromLTRB(40, top - 30, 760, top + 100), (cv, p) => cv.drawPath(dots, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
}

/// What a page has no room for, and so goes on the back of something.
class Rest {
  final Page page;
  final bool modes;
  final List<PairRow> rows;

  /// The account against the house, and whether all of it is missing or only what it says
  /// about how well these two know each other.
  final HouseAccount? house;
  final bool phrase;
  const Rest(this.page, {required this.modes, required this.rows, this.house, this.phrase = false});
  bool get none => !modes && rows.isEmpty && house == null;

  /// The parts of it from top to bottom, as high as there is ink on them, and the least there
  /// has to be between them.
  static const _air = 17.0, _small = 39.0;
  List<double> get _parts => [if (modes) 2 * _small + 47, for (final _ in rows) 28, if (house case final h?) phrase ? h.phrase - 14 : h.height() - 20];

  /// The least it needs on the back of the calendar.
  double get least => _parts.fold(_air, (a, h) => a + h + _air);

  /// On the back of the calendar, which is [r]. The corner that turns it is at the top on the
  /// left, so the emblems make room for it.
  void paintOver(Canvas c, Rect r) {
    final parts = _parts, alone = parts.length == 1;
    var spare = r.height - least, y = r.top;
    // On their own the rows are the news, and are written as such.
    if (!modes && rows.isNotEmpty) {
      final foot = house == null ? 0.0 : parts.last + _air * 1.4, high = (r.height - 24 - foot) / rows.length;
      for (final (i, row) in rows.indexed) {
        _large(c, r.top + 12 + (i + .5) * high, row, high);
      }
      y = r.bottom - foot;
    } else if (modes) {
      final big = math.min(alone ? 62.0 : 48.0, _small + spare * (alone ? .3 : .08));
      spare -= 2 * (big - _small);
      final gap = _air + spare / (parts.length + 1), top = alone ? math.max(gap, 92.0) : gap;
      paintModes(c, y + top + big + 22, page, r: big, step: alone ? 141 : 133, middle: alone ? 400 : 434, type: alone ? 46 : 37);
      y += top + 2 * big + 47 + gap;
      paintRows(c, y + 14, rows, step: 28 + gap * .94);
      y += rows.length * (28 + gap * .94) + gap * .06;
    } else {
      y += _air + spare / 2;
    }
    if (house case final h?) phrase ? h.paintPhrase(c, y - 7 + h.phrase / 2) : h.paint(c, y - 10);
  }

  static void _large(Canvas c, double y, PairRow row, double high) {
    final (what, mine, theirs) = row;
    final name = Label(what, Face.title((high * .3).clamp(44.0, 58.0)), maxWidth: 420), size = (high * .42).clamp(60.0, 118.0), from = name.cap * .8 + 20 + size * .08, top = y - (from + size * .8) / 2;
    name.paint(c, name.centredOn(Offset(400, top + name.cap * .4)), Craft.letterpress);
    for (final (x, v) in [(215.0, mine), (585.0, theirs)]) {
      final n = Label(v, Face.title(size), maxWidth: 270);
      n.paint(c, n.centredOn(Offset(x, top + from + size * .4)), Craft.pencil);
    }
  }
}
