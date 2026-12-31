import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/carta_de_voces.dart';
import '../../content/cartas.dart';
import '../../game/letters.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'envelope.dart' show LetterArt;
import 'initials.dart';
import 'pen.dart';
import 'pencil.dart';

/// What one of the letters says.
class LetterText {
  /// Which of the seven, from 1.
  final int number;

  /// A line feed starts again at the margin.
  final String body;

  /// Both written with the pen: the name at the foot, the year at the head.
  final String signature, year;

  /// The first letter of [body] is a woodcut, three lines high.
  final bool capital;

  /// Whom one of the two wrote it to. Null when it was the house.
  final String? to;
  const LetterText(this.number, this.body, {required this.signature, this.year = '', this.capital = true, this.to});

  /// The letter that brings [gift]. The last one has no year: [year] is the night
  /// it was opened, "24 de dezembro".
  factory LetterText.of(Gift gift, {String year = ''}) {
    final c = gift.carta;
    return LetterText(gift.index + 1, c.corpo, signature: c.assinatura, year: c.ano.isEmpty ? year : c.ano, capital: c.capitular);
  }

  /// The one that the house does not write: [linha], in pencil, from [de] to [para], on the
  /// night the two of them sealed it. There is nothing on its other side.
  LetterText.own(String linha, {required String de, required String para, required DateTime noite}) : this(8, linha, signature: de, year: dataDaCarta(noite), capital: false, to: para);

  (int, String, String, String, bool, String?) get key => (number, body, signature, year, capital, to);

  /// All of it, for whoever listens.
  String get spoken => [if (year.isNotEmpty) year, if (to case final who?) CartaDeVoces.para(who), body, signature].join(' ');
}

/// What is written on a sheet, as one picture: [page] is what [paint] covers. Each of the
/// [strokes] is a strip of that picture, how far it lies from its place on the sheet, and
/// how long the hand takes over it, in letters.
abstract interface class Writing {
  LetterText get letter;
  Rect get page;
  List<(Rect, Offset, double)> get strokes;
  void paint(Canvas c);
}

/// Where every word of a letter goes on its sheet: the year at the head, a
/// woodcut capital three lines high, the largest type that fits beside and below
/// it, and the name at the foot.
class LetterPlan implements Writing {
  /// From the edge of the paper to the words, and to the line the name stands on.
  static const side = 56.0, foot = 47.0;
  static const _most = 7, _lead = 1.25;

  @override
  final LetterText letter;

  /// Size of the type.
  final double size;
  final Rect? cap;
  final List<(Label, Offset)> lines;
  final (Label, Offset) signature;
  final (Label, Offset)? year;

  /// What the ink does, in order.
  @override
  final List<(Rect, Offset, double)> strokes;

  @override
  Rect get page => _box;
  const LetterPlan._(this.letter, this.size, this.cap, this.lines, this.signature, this.year, this.strokes);

  static final _made = <Object, LetterPlan>{};
  static bool _heeds = false;

  static LetterPlan of(LetterText letter, Size sheet) {
    if (!_heeds) {
      _heeds = true;
      PaintingBinding.instance.systemFonts.addListener(_made.clear);
    }
    if (_made.length > 24) _made.clear();
    return _made[(letter.key, sheet)] ??= _lay(letter, sheet);
  }

  static TextStyle type(double size) => Face.body(size, weight: 580, height: _lead);

  static LetterPlan _lay(LetterText letter, Size sheet) {
    final initial = letter.capital ? letter.body.characters.first : '', wide = sheet.width - side * 2;
    // What stands in brackets is said in one breath, and so is "frente a frente".
    final said = letter.body.substring(initial.length).replaceAllMapped(RegExp(r'\([^)]{1,24}\)|(\w+) a \1'), (m) => m[0]!.replaceAll(' ', '\u00A0'));
    final parts = [for (final p in said.split('\n')) p.trim().split(' ')];
    // Set once at a hundred: everything else is a rule of three.
    final setter = TextPainter(textDirection: TextDirection.ltr);
    double measure(String s) => (setter..text = TextSpan(text: s, style: type(100))..layout()).width / 100;
    final known = [for (final p in parts) [for (final w in p) measure(w)]], space = measure('a a') - measure('aa');

    // The pen first: the type gets what it leaves. It writes on a line 1.03 of
    // its size below the top of its box.
    Offset stand(Label l, double x, double line) => Offset(x, line - l.cap * 1.03);
    final sign = Label(letter.signature, Face.hand(46), maxWidth: wide - 20), base = sheet.height - foot;
    final signed = (sign, stand(sign, sheet.width - side - 6 - sign.width, base));
    final year = letter.year.isEmpty ? null : Label(letter.year, Face.hand(44)), dated = year == null ? null : (year, stand(year, sheet.width - side - year.width, 54));
    // Figures stand on their line; a month in words hangs below it.
    final above = year == null ? 48.0 : (RegExp('[a-z]').hasMatch(letter.year) ? 86.0 : 68.0), limit = base - sign.cap * .93 - 16;

    // Bitter: a capital is .704 of the size, and its foot .97 below the top of
    // the box of its line.
    const rise = .266, sit = .97, tall = sit - rise, beside = 3;
    var size = 47.0, block = 0.0, hang = 0.0;
    var set = <(String, bool)>[];
    for (; size > 33; size -= .5) {
      block = letter.capital ? (beside - 1) * _lead * size + tall * size : 0;
      // Without a capital every line that carries on steps in, so that the
      // margin only shows how each one begins.
      hang = letter.capital ? 0 : size * 1.3;
      set = [];
      for (final (i, words) in parts.indexed) {
        final before = set.length, flown = _flow(words, known[i], space, (l) => (before + l < beside && letter.capital ? wide - block - 20 : wide - (l > 0 ? hang : 0)) / size);
        if (flown == null) {
          set = [];
          break;
        }
        set.addAll([for (final (l, words) in flown.indexed) (words, l > 0)]);
      }
      if (set.isNotEmpty && set.length <= _most && above + (set.length - 1) * _lead * size + tall * size <= limit) break;
    }
    setter.dispose();

    final lead = _lead * size, high = (math.max(set.length, letter.capital ? beside : 1) - 1) * lead + tall * size;
    // A short letter stands in the middle of what it has.
    final top = above + math.max(0, limit - above - high) * .45, cap = letter.capital ? Rect.fromLTWH(side, top, block, block) : null;
    final lines = <(Label, Offset)>[
      for (final (i, (words, on)) in set.indexed)
        (Label(words, type(size)), Offset(cap != null && i < beside ? cap.right + 20 : side + (on ? hang : 0), top - rise * size + i * lead)),
    ];
    Rect strip((Label, Offset) l, [double more = 0]) => (l.$2 & l.$1.size).inflate(more);
    return LetterPlan._(letter, size, cap, lines, signed, dated, [
      if (dated != null) (strip(dated, 12), Offset.zero, 4.0 + year!.text.length),
      if (cap != null) (cap.inflate(4), Offset.zero, 9),
      for (final l in lines) (strip(l), Offset.zero, l.$1.text.length.toDouble()),
      (strip(signed, 14), Offset.zero, sign.text.length * 1.5 + 5),
    ]);
  }

  /// The best way to part [words] into at most [_most] lines, or null.
  static List<String>? _flow(List<String> words, List<double> known, double space, double Function(int line) measure) {
    const small = {'a', 'o', 'e', '\u00e9', 'as', 'os', 'um', 'uma', 'de', 'do', 'da', 'em', 'no', 'na', '\u00e0', 'que', 'se', 'por', 'com', 'n\u00e3o', 's\u00f3', 'ao', 'at\u00e9', 'sem', 'eu', 'ou'};
    final n = words.length, best = <(int, int), (double, int)>{};
    double cost(int from, int line) {
      if (from == n) return 0;
      if (line == _most) return double.infinity;
      final hit = best[(from, line)];
      if (hit != null) return hit.$1;
      final room = measure(line);
      var top = double.infinity, cut = n, wide = -space;
      for (var to = from; to < n; to++) {
        wide += known[to] + space;
        if (wide > room) break;
        final last = to == n - 1, slack = (room - wide) / room;
        final here = last ? (wide < room * .22 ? .06 : 0.0) : slack * slack + (small.contains(words[to].toLowerCase()) ? .008 : 0);
        final all = here + cost(to + 1, line + 1);
        if (all < top) {
          top = all;
          cut = to + 1;
        }
      }
      best[(from, line)] = (top, cut);
      return top;
    }

    if (cost(0, 0) == double.infinity) return null;
    final out = <String>[];
    for (var from = 0, line = 0; from < n; line++) {
      final to = best[(from, line)]!.$2;
      out.add(words.sublist(from, to).join(' '));
      from = to;
    }
    return out;
  }

  /// All of it, dry. Bake-time only.
  @override
  void paint(Canvas c) {
    final area = Offset.zero & LetterSheet.size;
    if (cap case final r?) paintInitial(c, r, letter.body.characters.first.toUpperCase(), seed: letter.number - 1);
    work(c, area, (cv, p) {
      for (final (l, at) in lines) {
        l.stampAt(at)(cv, p);
      }
    }, Craft.letterpress, color: Tone.ink, size: size);
    c.saveLayer(area, Paint());
    final (name, at) = signature;
    _pen(c, name, at, -.026, (foot) => _paraph(foot.translate(name.width * .1, 17), name.width * .84));
    if (year case (final l, final at)) _pen(c, l, at, -.03);
    // Ink runs dry here and there.
    c.drawRect(area, grit(Grit.cloud, BlendMode.dstOut, .16, sx: .5, at: const Offset(90, 40)));
    c.restore();
  }

  /// Written by hand: a little uphill, and with a nib of some width.
  static void _pen(Canvas c, Label l, Offset at, double turn, [Path Function(Offset foot)? more]) {
    const ink = Color(0xFF15111F);
    final foot = Offset(at.dx, at.dy + l.cap * 1.03);
    c.save();
    c.translate(foot.dx, foot.dy);
    c.rotate(turn);
    c.translate(-foot.dx, -foot.dy);
    for (final by in const [Offset.zero, Offset(.9, 0), Offset(.3, .8)]) {
      l.stampAt(at + by)(c, Paint()..color = ink);
    }
    if (more != null) c.drawPath(more(foot), Paint()..color = ink);
    c.restore();
  }

  /// The stroke under a name: away, and back in a loop. Always the same hand.
  static Path _paraph(Offset at, double w) {
    const n = 60;
    Offset p(double t) => t < .62
        ? at + Offset(w * (t / .62), 7 * math.sin(t / .62 * math.pi * 1.15) - 13 * (t / .62))
        : at + Offset(w * (1 - (t - .62) / .38 * .46) + 15 * math.sin((t - .62) / .38 * math.pi), -13 + 17 * math.pow((t - .62) / .38, .8).toDouble());
    final up = <Offset>[], down = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n, a = p(t), d = p(math.min(1, t + .004)) - p(math.max(0, t - .004)), e = Offset(-d.dy, d.dx) / math.max(.001, d.distance);
      final half = .5 + 1.35 * math.pow(math.sin(math.pi * math.min(1, t * 1.04)).abs(), .7);
      up.add(a + e * half.toDouble());
      down.add(a - e * half.toDouble());
    }
    return Path()..addPolygon([...up, ...down.reversed], true);
  }
}

/// Where everything goes on the sheet of a letter that somebody wrote by hand: whom it is for
/// and the night at the head, the line, and the name at the foot with a stroke under it.
class OwnPlan implements Writing {
  @override
  final LetterText letter;
  final PencilWord to, date, name;
  final PencilLine line;
  final List<Offset> _under;

  @override
  final List<(Rect, Offset, double)> strokes;
  @override
  final Rect page;
  OwnPlan._(this.letter, this.to, this.date, this.name, this.line, this._under, this.strokes, this.page);

  /// What the line may cover.
  static const room = Rect.fromLTRB(LetterPlan.side, 90, 900 - LetterPlan.side, 400);
  static const _head = 62.0;
  static final _made = <Object, OwnPlan>{};

  static OwnPlan of(LetterText letter) {
    if (_made.length > 24) _made.clear();
    return _made[letter.key] ??= OwnPlan._lay(letter, letter.to ?? '');
  }

  factory OwnPlan._lay(LetterText letter, String to) {
    final hand = Hand.of(letter.signature, to), wide = LetterSheet.size.width - LetterPlan.side * 2;
    PencilWord write(String s, double size, double most, Offset Function(double width) at) {
      final all = PencilWord.measure(s, hand), fit = math.min(size, most / all);
      return PencilWord(s, at(all * fit), fit, hand, lean: hand.climb);
    }

    final date = write(letter.year, 46, wide * .46, (w) => Offset(LetterPlan.side + wide - w, _head));
    final greeting = write(CartaDeVoces.para(to), 54, wide - date.width - 30, (_) => const Offset(LetterPlan.side - 4, _head + 4));
    final name = write(letter.signature, 58, wide * .6, (w) => Offset(LetterPlan.side + wide - 14 - w, LetterSheet.size.height - LetterPlan.foot));
    final line = PencilLine(letter.body, room, hand);
    final from = name.foot + const Offset(-12, 19), long = name.width + 26;
    final under = [for (var i = 0; i <= 20; i++) from + Offset(long * i / 20, -9 * i / 20 - 4 * math.sin(i / 20 * math.pi))];

    // A tail of one row hangs over the next one. Each gets a strip of its own in the
    // picture, so that no letter shows before the hand gets there.
    final strokes = <(Rect, Offset, double)>[];
    var y = 0.0;
    void strip(Rect r, double long) {
      strokes.add((r.shift(Offset(0, y - r.top)), Offset(0, r.top - y), long));
    }

    Rect round(PencilWord w) => Rect.fromLTRB(math.max(0, w.foot.dx - w.size * .5), w.foot.dy - w.size * 1.3 - 8, math.min(LetterSheet.size.width, w.foot.dx + w.width + w.size * .45), w.foot.dy + w.size * .95 + 8);
    // Those two share a row: they never meet.
    strip(round(greeting), greeting.text.length + 4);
    strip(Rect.fromLTRB(date.foot.dx - 18, round(greeting).top, LetterSheet.size.width, round(greeting).bottom), date.text.length * .8);
    y += round(greeting).height;
    for (final (foot, words) in line.rows) {
      final r = Rect.fromLTRB(0, foot.dy - line.size * 1.3 - 12, LetterSheet.size.width, foot.dy + line.size * .95 + 12);
      strip(r, words.fold(2.0, (n, w) => n + w.text.characters.length + 1));
      y += r.height;
    }
    strip(round(name), name.text.length * 1.4 + 3);
    y += round(name).height;
    final u = Rect.fromLTRB(from.dx - 6, from.dy - 22, from.dx + long + 6, from.dy + 10);
    strip(u, 4);
    y += u.height;
    return OwnPlan._(letter, greeting, date, name, line, under, strokes, Rect.fromLTWH(0, 0, LetterSheet.size.width, y));
  }

  @override
  void paint(Canvas c) => _put(c, page, (i) => -strokes[i].$2);

  /// All of it in its place on the sheet.
  void lay(Canvas c) => _put(c, Offset.zero & LetterSheet.size, (_) => Offset.zero);

  /// Each part [by] so much from its place, in the same order as the strokes.
  void _put(Canvas c, Rect area, Offset Function(int i) by) => graphite(c, area, (c) {
    to.moved(by(0)).paint(c);
    date.moved(by(1)).paint(c);
    for (final (i, (_, words)) in line.rows.indexed) {
      for (final w in words) {
        w.moved(by(2 + i)).paint(c);
      }
    }
    name.moved(by(strokes.length - 2)).paint(c);
    c.drawPath(penLine([for (final p in _under) p + by(strokes.length - 1)], 5.4), Paint());
  });
}

/// One of the letters, all the way through: it comes folded in three out of the
/// middle of the table and unfolds ([open]), writes itself ([ink]) and turns
/// over to what it brought ([turn], with [back] on the other side). Folding it
/// again puts it away, whichever side is up.
///
/// It lies at (50, 1130) of each seat. All three run from 0 to 1 and belong to
/// whoever tells the story. Put it on the table as soon as the envelope is
/// there: while [open] is 0 nothing shows, but the paper, the words and the
/// gift get ready, so that nothing stutters later.
class LetterSheet extends StatelessWidget {
  static const size = Size(900, 500), origin = Offset(50, 1130);

  /// From the middle of the sheet to the middle of the table.
  static const fromCentre = -269.0;

  final LetterText letter;
  final double open, ink, turn;
  final Widget? back;

  /// A picture of the paper, 9 x 5: [LetterArt.paper] without one, and without
  /// that the paper of the house.
  final ui.Image? paper;

  /// It is folded where it lies, and stays there: at 0 it is a small packet with the writing
  /// inside, as long as the sheet and a third as high.
  final bool still;
  const LetterSheet({super.key, required this.letter, this.open = 1, this.ink = 1, this.turn = 0, this.back, this.paper, this.still = false});

  /// Paints all of [letter] beforehand, for a sheet that will not wait.
  static void prepare(LetterText letter, double ratio) => _SheetPainter(letter.to == null ? LetterPlan.of(letter, size) : OwnPlan.of(letter), const Fold(0), 1, LetterArt.paper, ratio, const Color(0xFFFFFFFF)).prepare();

  @override
  Widget build(BuildContext context) {
    final t = turn.clamp(0.0, 1.0), over = t >= .5 && back != null, turning = t > 0 && t < 1;
    final light = CoreSpace.lightOf(context), ratio = CoreSpace.ratioOf(context), fold = Fold(open.clamp(0, 1), still: still);
    var m = Matrix4.identity(), dim = light;
    if (turning) {
      // Lifted off the table, the near edge first.
      m
        ..setEntry(3, 2, .0007)
        ..translateByDouble(0, 0, -90 * math.sin(t * math.pi), 1)
        ..rotateX(over ? math.pi * (1 - t) : -math.pi * t);
      final k = .45 + .55 * math.cos(t * math.pi).abs();
      dim = lit(Color.from(alpha: 1, red: k, green: k * .97, blue: k * .92), light);
    }
    // Under the paper while the first words appear, so that it is ready for the
    // turn; then out of the way until its side comes up.
    final warming = !over && !turning && (fold.open == 0 || ink > 0 && ink < .25);
    return Semantics(
      label: over || fold.open == 0 ? null : letter.spoken,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (back case final gift?)
              Positioned.fill(
                key: const ValueKey('back'),
                child: Offstage(
                  offstage: !over && !warming || over && fold.open == 0,
                  child: CoreSpace(
                    pixelRatio: ratio,
                    light: dim,
                    child: BackSide(
                      up: over,
                      soon: warming && ink > 0,
                      child: over && fold.open < 1
                          ? _FoldedBack(fold, ratio, dim, gift)
                          : Transform(
                              transform: over ? m : Matrix4.identity(),
                              alignment: Alignment.center,
                              // Before the letter opens there is no paper over it: it gets
                              // painted, but nobody can see it.
                              child: Opacity(
                                opacity: fold.open == 0 ? 1 / 255 : 1,
                                child: ClipRect(clipBehavior: over ? Clip.none : Clip.hardEdge, clipper: over ? null : const _Hidden(), child: gift),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            if (!over)
              Positioned.fill(
                key: const ValueKey('front'),
                child: Transform(
                  transform: m,
                  alignment: Alignment.center,
                  child: CustomPaint(painter: _SheetPainter(letter.to == null ? LetterPlan.of(letter, size) : OwnPlan.of(letter), fold, ink.clamp(0, 1), paper ?? LetterArt.paper, ratio, dim)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tells the other side of a sheet whether it is up yet: until then it only gets
/// ready, and whatever it wants to celebrate waits.
class BackSide extends InheritedWidget {
  final bool up;

  /// It lies under the paper while somebody reads, and nothing on the table moves:
  /// the time to draw what has never been drawn, which costs a frame. The one in
  /// which the sheet turns would be seen.
  final bool soon;

  /// Already seen: no celebration any more.
  final bool old;
  const BackSide({super.key, required this.up, this.soon = false, this.old = false, required super.child});

  static BackSide? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BackSide>();

  @override
  bool updateShouldNotify(BackSide old) => old.up != up || old.soon != soon || old.old != this.old;
}

class _Hidden extends CustomClipper<Rect> {
  const _Hidden();
  @override
  Rect getClip(Size size) => (Offset.zero & size).deflate(14);
  @override
  bool shouldReclip(_Hidden old) => false;
}

/// A sheet folded in three across, [open] so far.
class Fold {
  final double open;

  /// It does not come from anywhere.
  final bool still;
  const Fold(this.open, {this.still = false});

  static const _w = 900.0, _h = 500.0, third = _h / 3;

  double _part(double a, double b, Curve curve) => curve.transform(((open - a) / (b - a)).clamp(0, 1));

  /// How much of the way from the middle of the table is behind it.
  double get way => still ? 1 : _part(0, .66, Curves.easeOutQuad);

  /// Out of the envelope, not out of thin air.
  double get alpha => still ? 1 : _part(0, .1, Curves.linear);

  /// What is left to turn of the upper flap and of the lower one.
  double get upper => math.pi * (1 - _part(.12, .74, Curves.easeInOutSine));
  double get lower => math.pi * (1 - _part(.34, .98, Curves.easeInOutSine));

  /// Folded it is as wide as the sheet; in the air it looks a little larger.
  Matrix4 get whole {
    if (still) return Matrix4.identity();
    final k = ui.lerpDouble(.58, 1, way)! * (1 + .06 * math.sin(math.pi * open));
    return Matrix4.translationValues(_w / 2, _h / 2 + LetterSheet.fromCentre * (1 - way), 0)
      ..scaleByDouble(k, k, 1, 1)
      ..translateByDouble(-_w / 2, -_h / 2, 0, 1);
  }

  /// The strip that third [i] takes of the sheet, with [spill] over the edges.
  static Rect strip(int i, [double spill = 0]) =>
      Rect.fromLTRB(-spill, i == 0 ? -spill : i * third, _w + spill, i == 2 ? _h + spill : (i + 1) * third);

  double angle(int i) => switch (i) { 0 => upper, 1 => 0, _ => -lower };
  bool hidden(int i) => angle(i).abs() > math.pi / 2;

  Matrix4 turned(int i) {
    final a = angle(i), hinge = i == 0 ? third : third * 2;
    if (a == 0) return Matrix4.identity();
    return Matrix4.translationValues(_w / 2, _h / 2, 0)
      ..multiply(Matrix4.identity()..setEntry(3, 2, .0009))
      ..translateByDouble(-_w / 2, hinge - _h / 2, 0, 1)
      ..rotateX(a)
      ..translateByDouble(0, -hinge, 0, 1);
  }

  /// Light on third [i]: less of it the steeper it stands, and warmer.
  Color shade(int i, Color light) {
    final g = .42 + .58 * math.cos(angle(i)).abs();
    return lit(Color.from(alpha: 1, red: 1 - (1 - g) * .86, green: g, blue: 1 - (1 - g) * 1.12), light);
  }

  /// What of the table is covered.
  Rect get reach => Rect.fromLTRB(0, third - third * math.max(0, math.cos(upper)), _w, third * 2 + third * math.max(0, math.cos(lower)));
}

/// The other side being folded away: the same widget three times, a third each.
class _FoldedBack extends StatelessWidget {
  final Fold fold;
  final double ratio;
  final Color light;
  final Widget child;
  const _FoldedBack(this.fold, this.ratio, this.light, this.child);

  @override
  Widget build(BuildContext context) => Transform(
    transform: fold.whole,
    child: Opacity(
      opacity: fold.alpha,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final i in const [1, 2, 0])
            Positioned.fill(
              child: Transform(
                transform: fold.turned(i),
                child: ClipRect(
                  clipper: _Third(i),
                  child: CoreSpace(
                    pixelRatio: ratio,
                    light: fold.shade(i, light),
                    child: fold.hidden(i) ? CustomPaint(painter: _BlankPainter(ratio, fold.shade(i, light))) : BackSide(up: true, old: true, child: child),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Third extends CustomClipper<Rect> {
  final int i;
  const _Third(this.i);
  @override
  Rect getClip(Size size) => Fold.strip(i, 40);
  @override
  bool shouldReclip(_Third old) => old.i != i;
}

/// The paper of the letters, front or [reverse]. Bake-time only.
void paintLetterPaper(Canvas c, Rect r, {bool reverse = false}) =>
    paintPaper(c, r, seed: reverse ? 47 : 23, age: reverse ? 1.15 : .9, thickness: 2.4, foldsY: const [1 / 3, 2 / 3], shadow: false);

const _spill = 8.0;
final _box = Offset.zero & LetterSheet.size, _out = _box.inflate(_spill);
ui.Image _blank(double ratio) => Bakery.get('letter back', _out, ratio, (c) => paintLetterPaper(c, _box, reverse: true));

class _BlankPainter extends CustomPainter {
  final double ratio;
  final Color light;
  _BlankPainter(this.ratio, this.light) : super(repaint: Grit.epoch);
  @override
  void paint(Canvas c, Size size) => Bakery.draw(c, _blank(ratio), _out, light: light);
  @override
  bool shouldRepaint(_BlankPainter old) => old.ratio != ratio || old.light != light;
}

class _SheetPainter extends CustomPainter {
  final Writing plan;
  final Fold fold;
  final double ink;
  final ui.Image? picture;
  final double ratio;
  final Color light;
  _SheetPainter(this.plan, this.fold, this.ink, this.picture, this.ratio, this.light) : super(repaint: Grit.epoch);

  static const _dark = EdgeInsets.fromLTRB(34, 20, 34, 52);

  ui.Image get _front => picture ?? Bakery.get('letter paper', _out, ratio, (c) => paintLetterPaper(c, _box));
  ui.Image get _words => Bakery.get(('letter ink', plan.letter.key), plan.page, ratio, plan.paint);
  ui.Image get _shade => Bakery.get('letter shadow', _dark.inflateRect(_box), ratio / 2, (c) => paintShadow(c, Path()..addRect(_box.deflate(2)), lift: 15));

  void prepare() => (_front, _words, _shade, _blank(ratio));

  @override
  void paint(Canvas c, Size size) {
    final front = _front, whole = picture == null ? _out : _box, words = _words, shade = _shade;
    if (fold.open >= 1) {
      Bakery.draw(c, shade, _dark.inflateRect(_box));
      Bakery.draw(c, front, whole, light: light);
      _write(c, words, light);
      return;
    }
    final back = _blank(ratio), open = fold.open, alpha = fold.alpha;
    if (open <= 0 && !fold.still) return;
    c
      ..save()
      ..transform(fold.whole.storage);
    // What lies still throws no more of it than there is paper.
    final less = fold.still ? fold.reach.height / _box.height : 1.0, dark = EdgeInsets.fromLTRB(_dark.left, _dark.top * less, _dark.right, _dark.bottom * less);
    Bakery.draw(c, shade, dark.inflateRect(fold.reach).translate(0, 10 * math.sin(math.pi * open)), opacity: alpha);

    void third(int i) {
      final over = fold.hidden(i), tone = fold.shade(i, light), part = Fold.strip(i, _spill), image = over ? back : front, all = over ? _out : whole;
      final px = image.width / all.width, py = image.height / all.height, cut = part.intersect(all), bend = math.sin(fold.angle(i)).abs();
      c
        ..save()
        ..transform(fold.turned(i).storage)
        ..drawImageRect(
          image,
          Rect.fromLTRB((cut.left - all.left) * px, (cut.top - all.top) * py, (cut.right - all.left) * px, (cut.bottom - all.top) * py),
          cut,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(0, 0, 0, alpha)
            ..colorFilter = ColorFilter.mode(tone, BlendMode.modulate),
        );
      if (!over && ink > 0) {
        c.clipRect(part);
        _write(c, words, tone);
      }
      // The paper bends rather than breaks: the light rolls off at the fold.
      if (!over && i != 1) _gloom(c, i == 0 ? Rect.fromLTRB(0, Fold.third * .5, size.width, Fold.third) : Rect.fromLTRB(0, Fold.third * 2, size.width, Fold.third * 2.5), up: i == 2, alpha: .4 * bend);
      c.restore();
    }

    third(1);
    // The flap towards the lamp keeps the light off the middle as it stands.
    _gloom(c, Rect.fromLTWH(0, Fold.third, size.width, Fold.third), up: true, alpha: .62 * math.sin(fold.upper) * alpha);
    _gloom(c, Rect.fromLTWH(0, Fold.third * 1.45, size.width, Fold.third * .55), up: false, alpha: .34 * math.sin(fold.lower) * alpha);
    third(2);
    third(0);
    c.restore();
  }

  /// Darkness that gathers along one long side of [r].
  static void _gloom(Canvas c, Rect r, {required bool up, required double alpha}) {
    if (alpha < .01) return;
    final from = up ? r.topCenter : r.bottomCenter, to = up ? r.bottomCenter : r.topCenter;
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(from, to, [Color.fromRGBO(24, 10, 2, alpha), Color.fromRGBO(24, 10, 2, alpha * .3), const Color.fromRGBO(24, 10, 2, 0)], const [0, .4, 1]));
  }

  /// The ink so far.
  void _write(Canvas c, ui.Image words, Color light) {
    if (ink <= 0) return;
    final page = plan.page, dry = plan is OwnPlan;
    if (ink >= 1 && !dry) return Bakery.draw(c, words, page, light: light);
    final px = words.width / page.width, py = words.height / page.height;
    void lay(Rect r, Offset by, double opacity, {Color? wet, double grow = 1}) {
      if (r.width <= 0 || opacity <= 0) return;
      final to = r.shift(by);
      c.drawImageRect(
        words,
        Rect.fromLTRB(r.left * px, r.top * py, r.right * px, r.bottom * py),
        grow == 1 ? to : Rect.fromCenter(center: to.center, width: r.width * grow, height: r.height * grow),
        Paint()
          ..isAntiAlias = false
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, opacity)
          ..colorFilter = ColorFilter.mode(wet ?? light, wet == null ? BlendMode.modulate : BlendMode.srcIn),
      );
    }

    // A pencil leaves all of it at once, a pen what has already dried.
    final soft = dry ? 26.0 : 72.0, steps = dry ? 4 : 9;
    var left = ink * plan.strokes.fold(0.0, (a, s) => a + s.$3);
    for (final (r, by, long) in plan.strokes) {
      final f = math.min(1.0, left / long);
      left -= long;
      if (f <= 0) break;
      if (f >= 1) {
        lay(r, by, 1);
      } else if (plan case LetterPlan(cap: final cap?) when cap.inflate(4) == r) {
        // The capital comes down like a stamp.
        lay(r, by, Curves.easeOut.transform(f), grow: 1 + .16 * math.pow(1 - f, 3));
      } else {
        final body = r.left + (r.width + soft) * f - soft;
        lay(Rect.fromLTRB(r.left, r.top, math.min(body, r.right), r.bottom), by, 1);
        for (var s = 0; s < steps; s++) {
          final x = body + soft / steps * s;
          lay(Rect.fromLTRB(math.max(r.left, x), r.top, math.min(r.right, x + soft / steps), r.bottom), by, 1 - (s + .5) / steps);
        }
        // Wet, it still shines.
        for (var s = 0; !dry && s < steps; s++) {
          final x = body - soft * 1.2 + soft * 2 / steps * s, k = math.sin((s + .5) / steps * math.pi);
          lay(Rect.fromLTRB(math.max(r.left, x), r.top, math.min(r.right, x + soft * 2 / steps), r.bottom), by, .34 * k, wet: const Color(0xFF9A6A38));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SheetPainter old) => old.plan != plan || old.fold.open != fold.open || old.fold.still != fold.still || old.ink != ink || old.picture != picture || old.ratio != ratio || old.light != light;
}
