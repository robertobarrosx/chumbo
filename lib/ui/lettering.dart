import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'grit.dart';
import 'surfaces.dart';
import 'theme.dart';

/// Draws a mark (text, icon) with the paint it is given.
typedef Stamp = void Function(Canvas canvas, Paint paint);

/// How a mark is worked into its material. Bake-time only.
enum Craft {
  /// Cut into metal, filled with dark enamel.
  engraved,

  /// Hammered into soft lead.
  stamped,

  /// Ink pressed into paper.
  letterpress,

  /// Rubber stamp: patchy ink on top of the paper.
  rubber,

  /// Burnt into wood or paper.
  burnt,

  /// Raised out of wax or metal.
  embossed,

  /// Satin stitch in gold thread over cloth.
  stitched,

  /// Chalk on slate.
  chalk,

  /// Soft pencil on paper: skips the tooth and leaves a rubbed halo.
  pencil,

  /// Pale paint over the dark room, with its own shadow around it.
  night,
}

/// Works [stamp] into the surface. [area] bounds the mark (used for layers) and
/// [size] is its cap height or icon size, which sets how deep the effect reads.
void work(Canvas c, Rect area, Stamp stamp, Craft craft, {Color? color, double size = 48}) {
  final k = (size / 48).clamp(.62, 2.2), box = area.inflate(14 * k);
  Paint flat(Color color, [double blur = 0]) {
    final p = Paint()..color = color;
    if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    return p;
  }

  void shifted(Offset by, Paint p) {
    c.save();
    c.translate(by.dx, by.dy);
    stamp(c, p);
    c.restore();
  }

  /// Shades the inside of the mark: everything that is not the mark, moved by
  /// [by], darkens its inner edge.
  void inner(Offset by, double blur, Color color) {
    c.saveLayer(box, Paint()..blendMode = BlendMode.srcATop);
    c.drawRect(box, Paint()..color = color);
    c.saveLayer(box, Paint()..blendMode = BlendMode.dstOut);
    shifted(by, flat(const Color(0xFF000000), blur));
    c.restore();
    c.restore();
  }

  switch (craft) {
    case Craft.engraved:
      final ink = color ?? const Color(0xFF241205);
      shifted(Offset(0, 2.1 * k), flat(const Color(0xE0FFF0C4)));
      shifted(Offset.zero, flat(const Color(0x73200F02), 2.4 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(ink));
      c.drawRect(box, Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = ui.Gradient.linear(area.topCenter, area.bottomCenter, [const Color(0x00FFCF8A), const Color(0x2EFFCF8A)]));
      inner(Offset(0, 2.6 * k), 1.1 * k, const Color(0xF0080200));
      c.restore();
    case Craft.stamped:
      final ink = color ?? const Color(0xFF171B1D);
      shifted(Offset(0, 2.4 * k), flat(const Color(0xBFF1F5F2)));
      shifted(Offset(0, -1.4 * k), flat(const Color(0x59F1F5F2), 1.6 * k));
      shifted(Offset.zero, flat(const Color(0x80101416), 3 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(ink));
      inner(Offset(0, 3 * k), 1.3 * k, const Color(0xF2050708));
      c.restore();
    case Craft.letterpress:
      final ink = color ?? Tone.ink;
      shifted(Offset(0, 1.5 * k), flat(const Color(0x8CFFF8E2)));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(ink));
      inner(Offset(0, 1.6 * k), 1 * k, Color.lerp(ink, const Color(0xFF000000), .55)!.withValues(alpha: .8));
      // Ink never covers the tooth of the paper completely.
      c.drawRect(box, grit(Grit.wear, BlendMode.dstOut, .24, sx: .8 * k, at: area.topLeft));
      c.drawRect(box, grit(Grit.cloud, BlendMode.dstOut, .13, sx: .7 * k, at: area.topLeft));
      c.restore();
    case Craft.rubber:
      final ink = color ?? Tone.redInk;
      c.saveLayer(box, Paint()..blendMode = BlendMode.multiply);
      shifted(Offset.zero, flat(ink.withValues(alpha: .9)));
      shifted(Offset.zero, flat(ink.withValues(alpha: .35), 1.2 * k));
      c.drawRect(box, grit(Grit.cloud, BlendMode.dstOut, .3, sx: 1.1 * k, at: area.topLeft * .7, turn: .4));
      c.drawRect(box, grit(Grit.wear, BlendMode.dstOut, .6, sx: .95 * k, at: area.topLeft));
      c.restore();
    case Craft.burnt:
      final ink = color ?? const Color(0xFF170802);
      shifted(Offset(0, 1.6 * k), flat(const Color(0x47FFD9A0)));
      shifted(Offset.zero, flat(const Color(0x8C401A05), 6 * k));
      shifted(Offset.zero, flat(const Color(0xCC2A0F03), 2.6 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(ink));
      inner(Offset(0, 2 * k), 1.6 * k, const Color(0xE6000000));
      c.restore();
    case Craft.embossed:
      final body = color ?? Tone.wax;
      shifted(Offset(0, 3 * k), flat(const Color(0xB3180203), 2.2 * k));
      shifted(Offset(0, -1.7 * k), flat(Color.lerp(body, const Color(0xFFFFE9DC), .72)!, .5 * k));
      shifted(Offset(0, 1.7 * k), flat(Color.lerp(body, const Color(0xFF120102), .7)!, .5 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(Color.lerp(body, const Color(0xFFFFB9A0), .16)!));
      inner(Offset(0, 2 * k), 1.8 * k, Color.lerp(body, const Color(0xFFFFE4D4), .5)!.withValues(alpha: .7));
      c.restore();
    case Craft.stitched:
      final thread = color ?? const Color(0xFFD69A3A), rnd = math.Random(area.width.round());
      // The cloth puckers around the thread and falls into its shadow.
      shifted(Offset(0, 4.5 * k), flat(const Color(0xCC060001), 4 * k));
      shifted(Offset(0, -2 * k), flat(const Color(0x33FFC9A8), 2.4 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(thread));
      final gap = 2.3 * k, run = box.height * .42;
      for (var x = box.left - run; x < box.right; x += gap) {
        final t = rnd.nextDouble();
        c.drawLine(
          Offset(x, box.bottom),
          Offset(x + run, box.top),
          Paint()
            ..blendMode = BlendMode.srcATop
            ..strokeWidth = gap * .62
            ..color = Color.lerp(const Color(0xFF5E3508), const Color(0xFFFFE9AE), t)!.withValues(alpha: .34 + .3 * (t - .5).abs()),
        );
      }
      inner(Offset(0, 2.2 * k), 1.5 * k, const Color(0x80FFF3C8));
      inner(Offset(0, -3 * k), 2 * k, const Color(0xB3381C04));
      c.restore();
    case Craft.chalk:
      final dust = color ?? const Color(0xFFF4EDDF);
      shifted(Offset(0, 1.4 * k), flat(dust.withValues(alpha: .2), 5 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(dust.withValues(alpha: .97)));
      c.drawRect(box, grit(Grit.wear, BlendMode.dstOut, .5, sx: .5 * k, at: area.topLeft));
      c.drawRect(box, grit(Grit.speck, BlendMode.dstOut, .8, sx: .5 * k, at: area.topLeft * 1.3));
      c.drawRect(box, grit(Grit.cloud, BlendMode.dstOut, .22, sx: .6 * k, at: area.topLeft));
      c.restore();
    case Craft.pencil:
      final lead = color ?? const Color(0xFF1F1A19);
      shifted(Offset(0, .8 * k), flat(lead.withValues(alpha: .2), 3.4 * k));
      c.saveLayer(box, Paint()..blendMode = BlendMode.multiply);
      shifted(Offset.zero, flat(lead.withValues(alpha: .96)));
      c.drawRect(box, grit(Grit.wear, BlendMode.dstOut, .46, sx: .3, sy: .52, at: area.topLeft, turn: 1.1));
      c.drawRect(box, grit(Grit.speck, BlendMode.dstOut, .7, sx: .4, at: area.topLeft * 1.3));
      c.restore();
    case Craft.night:
      final body = color ?? Tone.ivory;
      shifted(Offset(0, 2 * k), flat(const Color(0xD9000000), 9 * k));
      shifted(Offset(0, 2.6 * k), flat(const Color(0xF0050200), 1.4 * k));
      c.saveLayer(box, Paint());
      shifted(Offset.zero, flat(body));
      // Lit from above, warm at the foot.
      c.drawRect(box, Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = ui.Gradient.linear(area.topCenter, area.bottomCenter, const [Color(0x00B4681E), Color(0x59B4681E)], const [.35, 1]));
      c.restore();
  }
}

/// What a line in capitals of the title face does outside of its box, in ems: how
/// high it rises from its foot, how low a tail hangs, and how far the last letter
/// runs past its own width.
({double up, double down, double past}) reach(String caps) {
  final all = caps.split('');
  return (
    up: caps.contains(RegExp(r"[^A-Z0-9 .'!?Ç-]")) ? .945 : .77,
    down: all.fold(.1, (low, l) => math.max(low, const {'J': .256, 'Q': .246, 'L': .231, 'N': .209, 'Ñ': .209, 'Ç': .283}[l] ?? 0)),
    past: const {'N': .445, 'Ñ': .445, 'L': .264}[all.lastOrNull] ?? .05,
  );
}

/// One laid-out label that can be painted with any paint, shrunk to fit.
class Label {
  /// As it was set: a small word or a number goes with the one after it, and
  /// two lines are parted by a line feed.
  final String text;
  final TextStyle style;
  final int maxLines;
  final TextAlign align;

  /// Hand-set type: every letter leans and sits a little differently.
  final double jitter;
  final int seed;
  final double scale;

  /// Line measure in unscaled pixels.
  final double wrap;
  final TextPainter _shape;

  Label._(this.text, this.style, this.maxLines, this.align, this.jitter, this.seed, this.scale, this.wrap, this._shape);

  /// Tests listen here to everything that gets printed; never called in release.
  static void Function(Label label)? audit;

  /// Setting several lines takes dozens of trials, and pieces ask for the same
  /// words every time they are rebuilt: the latest ones stay on the shelf until
  /// a font changes.
  static final _set = <Object, Label>{};
  static bool _heeds = false;

  /// The largest size, up to the one of [style], that fits the box. Two lines
  /// may leave less room to the last one: [lastWidth].
  factory Label(
    String text,
    TextStyle style, {
    double maxWidth = double.infinity,
    double maxHeight = double.infinity,
    double? lastWidth,
    int maxLines = 1,
    TextAlign align = TextAlign.left,
    double jitter = 0,
    int seed = 1,
  }) {
    if (!_heeds) {
      _heeds = true;
      PaintingBinding.instance.systemFonts.addListener(_set.clear);
    }
    final key = (text, style, maxWidth, maxHeight, lastWidth, maxLines, align, jitter, seed), known = _set.remove(key);
    if (known != null) return _set[key] = known;
    if (_set.length >= 320) _set.remove(_set.keys.first);
    final (words, scale, wrap, shape) = _fit(text, style, maxWidth, maxHeight, lastWidth ?? maxWidth, maxLines, align);
    return _set[key] = Label._(words, style, maxLines, align, jitter, seed, scale, wrap, shape);
  }

  static final _loose = RegExp(r'(?<!\S)(\S|\d+) (?=\S)');

  static (String, double, double, TextPainter) _fit(String words, TextStyle style, double maxWidth, double maxHeight, double lastWidth, int maxLines, TextAlign align) {
    double most(double wide, double high) => math.min(1, math.min(maxWidth / math.max(1, wide), maxHeight / math.max(1, high)));
    final text = maxLines == 1 ? words : words.replaceAllMapped(_loose, (m) => '${m[1]}\u00A0');
    final one = _painter(text, style, maxLines, align)..layout(), flat = most(one.width, one.height);
    if (flat == 1 || maxLines == 1) return (text, flat, double.infinity, one);

    // Two lines: every way to part them, each as big as it goes. The biggest
    // wins; between equals, the one that reads best.
    final parts = _parts(text, style);
    if (parts.isEmpty) return (text, flat, double.infinity, one);
    final high = (_painter('H\nH', style, 2, align)..layout()).height;
    double size((int, double, double, double) p) => math.min(most(p.$2, high), lastWidth / math.max(1, p.$3));
    final top = math.min(1.0, parts.map(size).reduce(math.max));
    if (top == 1 || maxLines == 2) {
      if (flat >= top) return (text, flat, double.infinity, one);
      final best = parts.where((p) => size(p) >= top - .004).reduce((a, b) => b.$4 < a.$4 ? b : a);
      final two = text.replaceRange(best.$1, best.$1 + 1, '\n'), wrap = math.max(best.$2, best.$3).ceilToDouble() + 1;
      one.dispose();
      return (two, math.min(1.0, size(best)), wrap, _painter(two, style, 2, align)..layout(maxWidth: wrap));
    }

    // More of them: the largest size that wraps into the box, starting from the
    // one where the longest word fits in one piece...
    final shape = one;
    var k = math.min(1.0, maxWidth / math.max(1, shape.minIntrinsicWidth));
    for (;; k -= .02) {
      shape.layout(maxWidth: maxWidth / k);
      if (k < .5 || (!shape.didExceedMaxLines && shape.height * k <= maxHeight && shape.width * k <= maxWidth + .5)) break;
    }
    // ...then narrow the measure while the line count holds, so that no word is
    // left alone on the last line.
    final lines = shape.computeLineMetrics().length;
    var lo = 0.0, hi = maxWidth / k;
    if (lines > 1) {
      for (var i = 0; i < 12; i++) {
        final mid = (lo + hi) / 2;
        shape.layout(maxWidth: mid);
        final fits = !shape.didExceedMaxLines && shape.computeLineMetrics().length == lines && shape.minIntrinsicWidth <= mid;
        fits ? hi = mid : lo = mid;
      }
    }
    return (text, k, hi.ceilToDouble(), shape..layout(maxWidth: hi.ceilToDouble()));
  }

  /// Words that lean on the one after them, and words that open a phrase.
  static const _leans = {
    'as', 'os', 'um', 'uma', 'de', 'do', 'da', 'dos', 'das', 'em', 'no', 'na', 'nos', 'nas', 'ao', 'aos', 'à', 'às', 'ou', 'que', 'se', 'por', 'pelo', 'pela', //
    'para', 'com', 'sem', 'até', 'não', 'mais', 'seu', 'sua', 'seus', 'suas', 'meu', 'minha', 'este', 'esta', 'esse', 'essa', 'cada', 'todo', 'toda', 'vai', 'foi', 'só',
  };
  static const _opens = {'e', 'ou', 'que', 'se', 'mas', 'para', 'por', 'com', 'sem', 'quando', 'como', 'até', 'antes', 'depois', 'nem'};

  /// How badly a line that ends with [first] reads before one with [rest]. Best
  /// is a full stop, then a breath, then the opening of a phrase; worst is after
  /// a small word or before a lone one.
  static double _pause(String first, String rest) {
    final end = first[first.length - 1], before = first.split(' ').last.toLowerCase(), after = rest.split(RegExp('[ \u00A0]'));
    if ('.?!:\u2026'.contains(end)) return 0;
    if (',;'.contains(end)) return .1;
    return (_leans.contains(before) ? .45 : (_opens.contains(after.first.toLowerCase()) ? .15 : .3)) + (after.length == 1 ? .25 : 0);
  }

  static double _width(String s, TextStyle style) {
    final p = _painter(s, style, 1, TextAlign.left)..layout(), w = p.width;
    p.dispose();
    return w;
  }

  /// Every way to part [text] in two: where, how wide each line comes out, and
  /// how badly it reads; the lines should be as even as that allows.
  static List<(int, double, double, double)> _parts(String text, TextStyle style) => [
    for (var at = text.indexOf(' '); at > 0; at = text.indexOf(' ', at + 1))
      () {
        final first = text.substring(0, at), rest = text.substring(at + 1), a = _width(first, style), b = _width(rest, style);
        return (at, a, b, _pause(first, rest) + .5 * (a - b).abs() / (a + b));
      }(),
  ];

  /// A line that stops one word into a sentence.
  static final _barely = RegExp('(?:^|[.?!:\u2026] )[^ \u00A0.?!:\u2026]+\$');

  /// Every way to set [words] in up to three lines, for shapes that are not a
  /// box: the text with its line feeds, the width of each line, and how badly
  /// the breaks read, 0 at best.
  static List<(String, List<double>, double)> ways(String words, TextStyle style) {
    final text = words.replaceAllMapped(_loose, (m) => '${m[1]}\u00A0'), line = _painter(text, style, 1, TextAlign.left)..layout();
    // Laid out once: where each word stands tells how wide any piece of it is.
    final known = <int, double>{};
    double x(int at) => known[at] ??= line.getOffsetForCaret(TextPosition(offset: at), Rect.zero).dx;
    Iterable<(String, List<double>, double)> part(int from, int lines) sync* {
      yield (text.substring(from), [x(text.length) - x(from)], 0);
      if (lines == 1) return;
      for (var at = text.indexOf(' ', from); at > from; at = text.indexOf(' ', at + 1)) {
        final first = text.substring(from, at), pause = _pause(first, text.substring(at + 1)) + (_barely.hasMatch(first) ? .25 : 0);
        for (final (rest, wide, bad) in part(at + 1, lines - 1)) {
          yield ('$first\n$rest', [x(at) - x(from), ...wide], bad + pause);
        }
      }
    }

    final all = part(0, 3).toList();
    line.dispose();
    return all;
  }

  double get width => _shape.width * scale;

  /// Width of each line.
  List<double> get lines => [for (final m in _shape.computeLineMetrics()) m.width * scale];
  double get height => _shape.height * scale;
  double get cap => style.fontSize! * scale;
  Size get size => Size(width, height);

  /// Distance from the top of the box to the middle of the capitals: what the
  /// eye takes for the centre of a one-line label.
  double get capMiddle {
    final em = cap;
    return style.fontFamily == Face.display ? em * .4035 : height / 2;
  }

  /// Top-left corner that centres the first line optically on [middle].
  Offset centredOn(Offset middle) => Offset(middle.dx - width / 2, middle.dy - capMiddle);

  /// One box per UTF-16 unit, in label space (empty for spaces).
  List<Rect> boxes() => [
    for (var i = 0; i < text.length; i++)
      () {
        final b = _shape.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
        if (b.isEmpty || _blank.contains(text[i])) return Rect.zero;
        final r = b.first.toRect();
        return Rect.fromLTRB(r.left * scale, r.top * scale, r.right * scale, r.bottom * scale);
      }(),
  ];

  static const _blank = {' ', '\u00A0', '\n'};

  static TextPainter _painter(String text, TextStyle style, int maxLines, TextAlign align) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: align,
    maxLines: maxLines,
  );

  /// Paints the label with its top-left corner on [at].
  void paint(Canvas c, Offset at, Craft craft, {Color? color}) =>
      work(c, at & size, stampAt(at), craft, color: color, size: cap);

  Stamp stampAt(Offset at) => (canvas, paint) {
    assert(() {
      audit?.call(this);
      return true;
    }());
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale);
    // `foreground` and `color` cannot live in the same style.
    final s = TextStyle(
      fontFamily: style.fontFamily,
      fontSize: style.fontSize,
      height: style.height,
      letterSpacing: style.letterSpacing,
      fontStyle: style.fontStyle,
      fontWeight: style.fontWeight,
      fontVariations: style.fontVariations,
      foreground: paint,
    );
    if (jitter == 0) {
      final p = _painter(text, s, maxLines, align)..layout(maxWidth: wrap);
      p.paint(canvas, Offset.zero);
      p.dispose();
    } else {
      final rnd = math.Random(seed * 131 + text.length);
      var i = 0;
      double? first;
      for (final g in text.characters) {
        final boxes = _shape.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + g.length));
        i += g.length;
        final lean = (rnd.nextDouble() - .5) * .052 * jitter, drop = (rnd.nextDouble() - .5) * style.fontSize! * .055 * jitter;
        if (boxes.isEmpty || _blank.contains(g)) continue;
        final b = boxes.first.toRect(), mid = style.fontSize! * .4, line = b.top - (first ??= b.top);
        final p = _painter(g, s, 1, align)..layout();
        canvas.save();
        canvas.translate(b.center.dx, line + mid + drop);
        canvas.rotate(lean);
        p.paint(canvas, Offset(-b.width / 2, -mid));
        canvas.restore();
        p.dispose();
      }
    }
    canvas.restore();
  };
}
