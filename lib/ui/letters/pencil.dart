import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../grit.dart';
import '../surfaces.dart';
import '../theme.dart';

/// What the two of a pair write to each other (`docs/CARTAS.md`, "A oitava"): by hand, in
/// pencil. A line lies the same way under the thumb of whoever writes it and on the table
/// some other night, so there is one layout for both.

/// How somebody writes. Of two people each has a hand of their own, and always the same.
class Hand {
  /// How much further back than the other the letters stand, how wide they are, and how much
  /// a line climbs on its way.
  final double slant, wide, climb;

  /// The lead of a carpenter's pencil is flat: so thick one way, at this angle, and thin
  /// the other.
  final double lead, angle;
  const Hand._(this.slant, this.wide, this.climb, this.lead, this.angle);

  static const _hands = [Hand._(0, 1, -.012, 3.4, -.7), Hand._(.17, .95, -.004, 4, -1.05)];

  factory Hand.of(String name, String beside) => _hands[name.toLowerCase().compareTo(beside.toLowerCase()) <= 0 ? 0 : 1];
}

/// One word, or a name, where the hand has put it.
class PencilWord {
  /// Where it begins in what was typed.
  final int from;
  final String text;

  /// The line it stands on, at its left end, and how it leans there.
  final Offset foot;
  final double size, lean;
  final Hand hand;
  const PencilWord(this.text, this.foot, this.size, this.hand, {this.from = 0, this.lean = 0});

  static final _shapes = <String, TextPainter>{};
  static bool _heeds = false;

  /// Set once at a hundred, whatever size it is written at: the line is laid out again with
  /// every letter that is typed.
  static TextPainter _shape(String s) {
    if (!_heeds) {
      _heeds = true;
      PaintingBinding.instance.systemFonts.addListener(_shapes.clear);
    }
    final known = _shapes.remove(s);
    if (known != null) return _shapes[s] = known;
    if (_shapes.length > 160) _shapes.remove(_shapes.keys.first)!.dispose();
    return _shapes[s] = TextPainter(text: TextSpan(text: s, style: Face.hand(100, color: const Color(0xFF000000))), textDirection: TextDirection.ltr)..layout();
  }

  /// As a part of its size.
  static double measure(String s, Hand hand) => _shape(s).width / 100 * hand.wide;

  double get width => measure(text, hand) * size;

  /// How far into it the first [letters] units of its text go.
  double upTo(int letters) => _shape(text).getOffsetForCaret(TextPosition(offset: letters), Rect.zero).dx / 100 * hand.wide * size;

  /// The letter of its text that begins nearest to [x] from its left end.
  int near(double x) => _shape(text).getPositionForOffset(Offset(x / size * 100 / hand.wide, 50)).offset;

  /// The point of the line it stands on that is [x] from its left end.
  Offset at(double x) => foot + Offset(math.cos(lean), math.sin(lean)) * x;

  /// Goes inside of [graphite].
  void paint(Canvas c) {
    // The same lead, held a little lighter for small letters.
    final k = size / 100, shape = _shape(text), line = shape.computeDistanceToActualBaseline(TextBaseline.alphabetic), lead = hand.lead * math.sqrt(size / 62).clamp(.9, 1.15);
    c
      ..save()
      ..translate(foot.dx, foot.dy)
      ..rotate(lean);
    for (final at in const [-.5, -.25, 0, .25, .5]) {
      c
        ..save()
        ..transform((Matrix4.translationValues(math.cos(hand.angle) * lead * at, math.sin(hand.angle) * lead * at, 0)
              ..multiply(Matrix4.identity()..setEntry(0, 1, hand.slant))
              ..scaleByDouble(k * hand.wide, k, 1, 1))
            .storage);
      shape.paint(c, Offset(0, -line));
      c.restore();
    }
    c.restore();
  }

  PencilWord moved(Offset by) => PencilWord(text, foot + by, size, hand, from: from, lean: lean);

  /// [now] on its way from where [old] stood.
  static PencilWord lerp(PencilWord old, PencilWord now, double t) =>
      PencilWord(now.text, Offset.lerp(old.foot, now.foot, t)!, old.size + (now.size - old.size) * t, now.hand, from: now.from, lean: old.lean + (now.lean - old.lean) * t);
}

/// Dark stays dark lead, and what a phone draws in colours comes out in pencil too: the
/// lighter it is, the less of it there is.
const _lead = ColorFilter.matrix([
  0, 0, 0, 0, 24, //
  0, 0, 0, 0, 21,
  0, 0, 0, 0, 23,
  -.18, -.6, -.06, 1, 0,
]);

/// Whatever [marks] draws in black, as soft lead on the tooth of a paper.
/// [firm] is how much of it stays on the paper.
void graphite(Canvas c, Rect area, void Function(Canvas c) marks, {double firm = 1}) {
  c.saveLayer(area, Paint()..blendMode = BlendMode.multiply..colorFilter = _lead..color = Color.fromRGBO(0, 0, 0, firm));
  marks(c);
  c
    ..drawRect(area, grit(Grit.wear, BlendMode.dstOut, .5, sx: .34, sy: .56, at: const Offset(30, 12), turn: 1.1))
    ..drawRect(area, grit(Grit.speck, BlendMode.dstOut, .75, sx: .42, at: const Offset(11, 70)))
    ..drawRect(area, grit(Grit.cloud, BlendMode.dstOut, .2, sx: .5, at: const Offset(90, 40)))
    ..restore();
}

/// A line of a letter, written as large as it goes into [room] in up to four rows.
class PencilLine {
  static const most = 4, least = 44.0;

  /// It gets smaller by steps: whoever writes sees it move only now and then.
  static const _sizes = [92.0, 84.0, 77.0, 70.0, 64.0, 59.0, 54.0, 49.0, least];

  /// From one row to the next, above the first and below the last, all of the size.
  static const _pitch = 1.2, _up = .95, _down = .6;

  final double size;
  final Rect room;
  final Hand hand;

  /// The line each row stands on, at its left end, and the words on it.
  final List<(Offset, List<PencilWord>)> rows;

  /// Whether the paper had room for all of it.
  final bool whole;
  const PencilLine._(this.size, this.room, this.hand, this.rows, this.whole);

  /// No larger than [top].
  factory PencilLine(String text, Rect room, Hand hand, {double top = 92}) {
    final known = [for (final m in RegExp(r'\S+').allMatches(text)) (m.start, m[0]!, PencilWord.measure(m[0]!, hand))];
    for (final size in _sizes.where((s) => s <= top)) {
      final set = _flow(known, size, room, hand);
      if (size > least && (set.length > most || set.length > 1 && (_up + (set.length - 1) * _pitch + _down) * size > room.height)) continue;
      return _put(set, size, room, hand);
    }
    throw StateError('no size');
  }

  /// All the words, in the order they were written.
  Iterable<PencilWord> get words => rows.expand((r) => r.$2);

  /// Where the pencil stands before letter [at] of what was typed, and on which row. After a
  /// space it stands clear of the last word.
  (int, Offset) caret(int at) {
    var row = 0, foot = rows.first.$1;
    for (final (i, (_, words)) in rows.indexed) {
      for (final w in words) {
        if (at < w.from) return (row, foot);
        if (at <= w.from + w.text.length) return (i, w.at(w.upTo(at - w.from)));
        (row, foot) = (i, w.at(w.width + _space * hand.wide * size));
      }
    }
    return (row, foot);
  }

  /// The letter of what was typed that begins nearest to [p].
  int near(Offset p) {
    final all = rows.where((r) => r.$2.isNotEmpty);
    if (all.isEmpty) return 0;
    // A row is as high as its small letters, and those stand over its line.
    double off((Offset, List<PencilWord>) r) => (p.dy - r.$1.dy + size * .3).abs();
    final words = all.reduce((a, b) => off(b) < off(a) ? b : a).$2;
    for (final w in words) {
      if (p.dx <= w.foot.dx + w.width + _space * hand.wide * size * .5) return w.from + w.near(p.dx - w.foot.dx);
    }
    return words.last.from + words.last.text.length;
  }

  /// Whether [text] still goes on the paper.
  static bool fits(String text, Rect room, Hand hand) => PencilLine(text, room, hand).whole;

  /// A first line steps in. The left margin of the others is never quite straight.
  static double _margin(int row, double size) => row == 0 ? size * .75 : const [0.0, 7.0, 2.0, 10.0][row % 4];

  static final double _space = PencilWord.measure('a a', _plain) - PencilWord.measure('aa', _plain);
  static const _plain = Hand._(0, 1, 0, 0, 0);

  static List<List<(int, String, double, double)>> _flow(List<(int, String, double)> words, double size, Rect room, Hand hand) {
    final set = <List<(int, String, double, double)>>[[]], space = _space * hand.wide * size;
    var x = _margin(0, size);
    void put(int from, String text, double wide) {
      set.last.add((from, text, x, wide));
      x += wide + space;
    }

    void next() {
      set.add([]);
      x = _margin(set.length - 1, size);
    }

    for (final (from, text, part) in words) {
      final wide = part * size;
      if (x + wide <= room.width) {
        put(from, text, wide);
        continue;
      }
      if (set.last.isNotEmpty) next();
      if (x + wide <= room.width) {
        put(from, text, wide);
        continue;
      }
      // No word is this long. Whoever writes one goes on at the next line, where it ends.
      var at = from, piece = '';
      for (final letter in text.characters) {
        if (piece.isNotEmpty && x + PencilWord.measure(piece + letter, hand) * size > room.width) {
          put(at, piece, PencilWord.measure(piece, hand) * size);
          next();
          at += piece.length;
          piece = '';
        }
        piece += letter;
      }
      put(at, piece, PencilWord.measure(piece, hand) * size);
    }
    return set;
  }

  static PencilLine _put(List<List<(int, String, double, double)>> set, double size, Rect room, Hand hand) {
    final n = set.length, high = (_up + (n - 1) * _pitch + _down) * size;
    // A short one stands a little above the middle of what it has.
    final top = room.top + math.max(0, room.height - high) * .42 + _up * size;
    var nth = 0;
    PencilWord write(Offset foot, (int, String, double, double) word) {
      // Not every word comes down exactly on the line. Each one always does the same.
      final (from, text, x, _) = word;
      final chance = math.Random(nth++ * 71 + 5), drop = (chance.nextDouble() - .5) * .05 * size, lean = (chance.nextDouble() - .5) * .022;
      return PencilWord(text, Offset(room.left + x, foot.dy + x * hand.climb + drop), size, hand, from: from, lean: hand.climb + lean);
    }

    final rows = <(Offset, List<PencilWord>)>[];
    for (final (i, all) in set.indexed) {
      final foot = Offset(room.left + _margin(i, size), top + i * _pitch * size);
      rows.add((foot, [for (final w in all) write(foot, w)]));
    }
    return PencilLine._(size, room, hand, rows, n <= most && high <= room.height + 2);
  }
}
