import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/fim.dart';
import '../../content/rotulos.dart';
import '../../game/day.dart';
import '../../game/ledger.dart';
import '../leaf.dart';
import '../lettering.dart';
import '../letters/owed_strip.dart' show paintTack;
import '../letters/pen.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The leaves two people tore off the calendar together, on their page of the ledger: some
/// weeks of it, in the print of the same grocer, pasted there.
///
/// Every week is a line, and from it hangs a lamp for each day with the fire of the house in
/// it, let down by as many steps as they went. Where they saw the sun, it is the sun that
/// hangs there. A day they tore nothing has its number and that is all; today has the red
/// pencil round it.
class LeafCalendar {
  final Page page;
  final Day today;

  /// Days in a row up to today, leaves in all, and how many of them saw the sun.
  final int run, torn, dawns;
  LeafCalendar._(this.page, this.today) : run = page.run(today), torn = page.days.length, dawns = page.days.where((m) => m.dawn).length;

  /// Null for people who never tore one: their page is what it always was.
  static LeafCalendar? of(Page page, Day today) => page.days.isEmpty ? null : LeafCalendar._(page, today);

  static const _red = Color(0xFF961410), _black = Color(0xFF1D110B), _bare = Color(0xFFFBF0D5), _faint = Color(0xFF735839);
  static const _pad = 12.0, _bar = 54.0, _letters = 46.0, _end = 12.0;

  /// The least a week can do with, and the most it has any use for.
  static const least = 64.0, most = 94.0;

  /// What it takes of a page with so many [weeks] on it, each [row] high.
  static double heightOf(int weeks, [double row = least]) => _pad + _bar + _letters + weeks * row + _end;

  /// How many weeks go into [room], from two on, or none.
  static int fit(double room) {
    final n = ((room - heightOf(0)) / least).floor();
    return n < 2 ? 0 : math.min(n, 9);
  }

  /// The Sunday it begins on. It ends with this week, or with the last one they tore anything
  /// if that was longer ago than what is in sight; and people who have only just begun see
  /// the weeks that wait for them, instead of the ones before they came.
  Day from(int weeks) {
    final now = _sunday(today), newest = _sunday(page.days.first.day), oldest = _sunday(page.days.last.day), back = -7 * (weeks - 1);
    final start = (newest.number < now.number + back ? newest : now) + back;
    return start.number >= oldest.number ? start : (oldest.number > now.number ? now : oldest);
  }

  static Day _sunday(Day d) => d + -(d.weekday % 7);

  /// Weeks since they began, with the one that runs.
  int get since => (_sunday(today).number - _sunday(page.days.last.day).number) ~/ 7 + 1;

  /// "12 dias seguidos", or how many leaves there are where nothing runs any more.
  String get _news => run > 0 ? Rotulo.diasSeguidos(run) : Rotulo.folhas(torn);
  static final _seen = Face.title(56);

  /// Everything on it, for whoever listens to it: the days in sight, newest first.
  String spoken(int weeks) {
    final first = from(weeks), end = first + 7 * weeks;
    return [
      '${Rotulo.folhinha}: ${Rotulo.folhas(torn)}.',
      if (run > 0) '${Rotulo.diasSeguidos(run)}.',
      if (dawns > 0) '${Rotulo.viramOSol(dawns)}.',
      for (final m in page.days)
        if (m.day.compareTo(first) >= 0 && m.day.compareTo(end) < 0) '${m.day == today ? '${Rotulo.hoje}, ' : ''}${Rotulo.diaDaFolhinha(m)}.',
    ].join(' ');
  }

  /// [weeks] of it on [r], which should be [heightOf] them high. Where the days in a row are
  /// [told] already, it only counts the leaves. One that [turns] has neither tacks nor a
  /// shadow of its own, which do not go over with it, and its news makes room for the corner.
  /// Bake-time only.
  void paint(Canvas c, Rect r, int weeks, {bool told = false, bool turns = false}) {
    final sheet = sheetPath(r, 88, wear: 2.2), row = (r.height - heightOf(0)) / weeks, wide = (r.width - 36) / 7, left = r.left + 18, top = r.top + _pad + _bar + _letters, clear = turns ? 60.0 : 0.0;
    if (!turns) paintShadow(c, sheet, lift: 7, strength: .8);
    paintPaper(c, r, seed: 88, age: .12, thickness: 2, outline: sheet, shadow: false);
    // Whiter than the pad: another paper, from another shop.
    c.drawPath(sheet, Paint()..color = const Color(0x59FFFCF0));
    void press(Rect area, Stamp stamp, Color ink, [double size = 36]) => work(c, area, stamp, Craft.letterpress, color: ink, size: size);

    final bar = Rect.fromLTWH(r.left + _pad, r.top + _pad, r.width - 2 * _pad, _bar);
    // The corner that turns is bare paper: from behind, all there is on it is the arrow.
    final cut = Path()..addPolygon([r.topRight.translate(-84, 0), r.topRight, r.topRight.translate(0, 86)], true), short = turns ? Path.combine(PathOperation.difference, Path()..addRRect(RRect.fromRectAndRadius(bar, const Radius.circular(7))), cut) : null;
    press(bar, (c, p) => short == null ? c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(7)), p) : c.drawPath(short, p), _red, 44);
    final running = run > 0 && !told, name = Label(Rotulo.folhinha.toUpperCase(), Face.body(40, weight: 900, height: 1)), bare = Paint()..color = _bare;
    final news = Label(running ? _news : Rotulo.folhas(torn), Face.body(39, weight: 840, height: 1), maxWidth: turns ? 306 : 380), at = Offset(bar.right - 26 - clear - news.width, bar.center.dy - news.capMiddle);
    name.stampAt(Offset(bar.left + 26, bar.center.dy - name.capMiddle))(c, bare);
    news.stampAt(at)(c, bare);
    if (running) c.drawPath(firePath(38, heart: true).shift(Offset(at.dx - 27, bar.center.dy + 18)), bare);
    for (final (i, x) in (turns ? const <double>[] : [r.left + 13, r.right - 13]).indexed) {
      paintTack(c, Offset(x, r.top + 13), 10, seed: 5 + i);
    }

    final first = from(weeks), lines = Path(), threads = Path(), months = Path(), words = <Color, List<(Label, Offset)>>{}, hung = <(DayMark, double)>[];
    void say(Label l, Offset at, Color ink) => (words[ink] ??= []).add((l, at));
    for (final (i, letter) in Rotulo.colunasDaSemana.indexed) {
      final l = Label(letter, Face.body(35, weight: 900, height: 1));
      say(l, Offset(left + (i + .5) * wide - l.width / 2, top - _letters / 2 - l.capMiddle + 1), i == 0 ? _red : _black);
    }
    // A lamp and all that it hangs from: its wires part over the flame, and end in a saucer.
    final high = math.min(46.0, row * .56), drop = (row - high - 5) / 7, saucer = high * .33;
    Offset foot(Day day, int step) {
      final n = day.number - first.number;
      return Offset(left + (n % 7) * wide + wide * .78, top + (n ~/ 7) * row + 2 + drop * step + high);
    }

    void wire(Offset a, Offset b, [double w = 2]) {
      final d = (b - a) / math.max(.1, (b - a).distance), e = Offset(-d.dy, d.dx) * w / 2;
      threads.addPolygon([a + e, b + e, b - e, a - e], true);
    }

    for (var n = 0; n < 7 * weeks; n++) {
      final day = first + n, x = left + (n % 7) * wide, y = top + (n ~/ 7) * row, mark = page.on(day), l = Label('${day.day}', Face.body(36, weight: 820, height: 1));
      if (n % 7 == 0) lines.addRect(Rect.fromLTWH(left - 2, y - 1.4, 7 * wide + 4, 2.8));
      // Where a month ends the line goes round it, as on the calendars of the big shops.
      if (day.day == 1 && n > 0) {
        if (n % 7 > 0) months.addRect(Rect.fromLTWH(x - 1.6, y, 3.2, row));
        months.addRect(Rect.fromLTRB(x - (n % 7 > 0 ? 1.6 : 0), y - 1.6, left + 7 * wide, y + 1.6));
        if (n % 7 > 0 && n ~/ 7 < weeks - 1) months.addRect(Rect.fromLTRB(left, y + row - 1.6, x + 1.6, y + row + 1.6));
      }
      final number = Offset(x + 9 + (42 - l.width) / 2, y + 12);
      say(l, number, day.compareTo(today) > 0 ? _faint : (n % 7 == 0 || day.feriado != null ? _red : _black));
      if (day == today) hung.insert(0, (DayMark(day), -1));
      if (mark == null) continue;
      final end = foot(day, mark.at.index), hook = end.translate(0, -high);
      wire(Offset(end.dx, y), hook);
      hung.add((mark, end.dy));
      if (mark.dawn) continue;
      for (final side in const [-1.0, 1.0]) {
        wire(hook, end.translate(side * (saucer - 1), -high * .17), 1.7);
      }
      threads.addPath(
        Path()
          ..moveTo(end.dx - saucer - 1.5, end.dy - high * .19)
          ..lineTo(end.dx + saucer + 1.5, end.dy - high * .19)
          ..cubicTo(end.dx + saucer * .8, end.dy + 1, end.dx - saucer * .8, end.dy + 1, end.dx - saucer - 1.5, end.dy - high * .19)
          ..close(),
        Offset.zero,
      );
    }
    press(r, (c, p) {
      c
        ..drawPath(lines, p)
        ..drawPath(threads, p);
    }, Tone.inkSoft, 30);
    press(r, (c, p) => c.drawPath(months, p), _red, 30);
    for (final MapEntry(key: ink, value: all) in words.entries) {
      press(r, (c, p) {
        for (final (l, at) in all) {
          l.stampAt(at)(c, p);
        }
      }, ink);
    }
    for (final (mark, y) in hung) {
      final n = mark.day.number - first.number, x = left + (n % 7) * wide;
      if (y < 0) {
        // In the first days of a month there is a red line over it, and beside the first of them.
        final over = top + (n ~/ 7) * row + (mark.day.day > 7 ? 5 : 8), first = mark.day.day == 1 && n % 7 > 0;
        c.drawPath(penLoop(Rect.fromLTRB(x + (first ? 8 : -1), over, x + (first ? 57 : 61), top + (n ~/ 7) * row + 53), 1, 3), Paint()..color = _red.withValues(alpha: .92));
      } else if (mark.dawn) {
        _sun(c, Offset(x + wide * .78, y - high * .42), high * .58);
      } else {
        _cold(c, Offset(x + wide * .78, y - high * .16), high * .7);
      }
    }
  }

  /// The other side of that same sheet: bare paper, with the print of the first one showing
  /// through the wrong way round. Bake-time only.
  void paintBack(Canvas c, Rect r, int weeks) {
    final sheet = sheetPath(r, 88, wear: 2.2);
    c
      ..save()
      ..translate(r.left + r.right, 0)
      ..scale(-1, 1);
    paintPaper(c, r, seed: 91, age: .3, thickness: 2, outline: sheet, shadow: false);
    c
      ..drawPath(sheet, Paint()..color = const Color(0x4DFFF8E4))
      ..saveLayer(r.inflate(4), Paint()..color = const Color(0x12000000));
    paint(c, r, weeks, turns: true);
    c
      ..restore()
      ..restore();
  }

  /// What is left of it where not even two weeks have a place: a [line] of the page, as the
  /// house has one, from [top].
  static const line = 40.0;
  void paintLine(Canvas c, double top) {
    const left = 176.0, right = 744.0;
    final mid = top + line / 2, name = Label(Rotulo.folhinha, Face.title(46), maxWidth: 280), news = Label(_news, Face.body(40, weight: 800, height: 1), maxWidth: 330), dots = Path();
    _cold(c, Offset(102, mid + 20), 42);
    name.paint(c, Offset(left, mid - name.capMiddle), Craft.letterpress);
    news.paint(c, Offset(right - news.width, mid - news.capMiddle), Craft.letterpress);
    for (var x = left + name.width + 18; x < right - news.width - 14; x += 13) {
      dots.addOval(Rect.fromCircle(center: Offset(x, mid + 12), radius: 1.9));
    }
    work(c, Rect.fromLTRB(left, mid, right, mid + 24), (c, p) => c.drawPath(dots, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
  }

  /// The fire of the house as it prints on paper, [h] high from [foot] up.
  static void _cold(Canvas c, Offset foot, double h) {
    final flame = firePath(h, heart: false).shift(foot), box = flame.getBounds();
    c
      ..drawPath(flame, Paint()..shader = ui.Gradient.linear(box.bottomCenter, box.topCenter, const [Color(0xFF2E6BF0), Color(0xFF1E4BD6), Color(0xFF14318F)], const [0, .5, 1]))
      ..drawPath(firePath(h * .56, heart: false).shift(foot.translate(-h * .01, -h * .05)), Paint()..color = const Color(0xFFD6E6FF));
  }

  /// A morning, in the gold of a prize: [r] is as far as its rays go.
  static void _sun(Canvas c, Offset at, double r) {
    const rays = 14;
    final sun = Path()
      ..addPolygon([
        for (var i = 0; i < rays * 2; i++) at + Offset.fromDirection(-math.pi / 2 + i * math.pi / rays, i.isEven ? r * 1.06 : r * .78),
      ], true);
    c
      ..drawPath(sun.shift(const Offset(0, 1.8)), Paint()..color = const Color(0x8C4A2606))
      ..drawPath(sun, Paint()..shader = ui.Gradient.linear(at.translate(0, -r), at.translate(0, r), const [Color(0xFFFFE07A), Color(0xFFF2A71F), Color(0xFFC46A0B)], const [0, .5, 1]))
      ..drawPath(sun, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.8..strokeJoin = StrokeJoin.round..color = const Color(0xFF7A3F06));
    final flame = firePath(r * 1.16, heart: false).shift(at.translate(0, r * .56));
    c
      ..drawPath(flame, Paint()..color = const Color(0xFFFFFBE6))
      ..drawPath(flame, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = const Color(0xB37A3F06));
  }

  /// A page with nothing else on it: the last leaf they tore, what they have to show for all
  /// of them, and under that as many weeks as there is room for.
  ///
  /// [weeksAlone] and [calendarAlone] say which and where.
  void paintAlone(Canvas c, Rect zone, LeafArt? art) {
    final under = calendarAlone(zone), high = under.top - zone.top - 24, last = page.days.first;
    paint(c, under, weeksAlone(zone), told: true);

    // The leaf without its bar, that stayed on the block: it stands that much higher.
    final wide = (high * .6).clamp(190.0, 304.0), leaf = Rect.fromCenter(center: Offset.zero, width: wide, height: wide * leafTall);
    c
      ..save()
      ..translate(zone.left + 16 + wide / 2, zone.top + high / 2 - wide * .15)
      ..rotate(-.055);
    paintTornLeaf(c, leaf, last.day, art: art, lift: 9);
    paintTack(c, Offset(0, leaf.top + .36 * wide), 12, seed: 7);
    c.restore();

    // What there is to show for it, as large as the score of a night.
    final from = zone.left + 16 + wide + 34, x = (from + zone.right) / 2, room = zone.right - from, k = (high / 440).clamp(.62, 1.2), cut = _news.indexOf(' ');
    final n = Label(_news.substring(0, cut), Face.title(190 * k), maxWidth: room), what = Label(_news.substring(cut + 1), _seen, maxWidth: room);
    final sun = dawns == 0 ? null : Label(Rotulo.viramOSol(dawns), Face.body(39, weight: 760, height: 1.1), maxWidth: room);
    final asked = page.days.fold(0, (a, m) => a + m.asked), tuned = page.days.fold(0, (a, m) => a + m.inTune);
    final say = Label(fraseDaSintonia(tuned, asked), Face.body(37, weight: 640, italic: true, height: 1.12), maxWidth: room, maxLines: 2, align: TextAlign.center);
    var all = n.cap * .76 + 22 + what.cap * .8 + (sun == null ? 0 : sun.height + 14);
    final both = all + say.height + 18 <= high;
    if (both) all += say.height + 18;
    var y = zone.top + (high - all) / 2;
    n.paint(c, n.centredOn(Offset(x, y + n.cap * .38)), Craft.pencil);
    y += n.cap * .76 + 22;
    what.paint(c, what.centredOn(Offset(x, y + what.cap * .4)), Craft.letterpress);
    y += what.cap * .8;
    if (sun != null) {
      sun.paint(c, Offset(x - sun.width / 2, y + 14), Craft.letterpress, color: Tone.ink);
      y += sun.height + 14;
    }
    if (both) say.paint(c, Offset(x - say.width / 2, y + 18), Craft.letterpress, color: Tone.inkSoft);
  }

  /// All of those, if the page has room for them.
  int weeksAlone(Rect zone) => math.min(since.clamp(5, 9), math.max(2, ((zone.height - _over(zone) - heightOf(0)) / 76).floor()));

  static double _over(Rect zone) => (zone.height * .36).clamp(290, 440);

  Rect calendarAlone(Rect zone) {
    final weeks = weeksAlone(zone), high = heightOf(weeks, math.min(most, (zone.height - _over(zone) - heightOf(0)) / weeks));
    return Rect.fromLTRB(zone.left - 26, zone.bottom - high, zone.right + 26, zone.bottom);
  }
}
