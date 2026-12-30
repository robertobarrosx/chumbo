import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'core_space.dart';
import 'lettering.dart';
import 'surfaces.dart';
import 'theme.dart';

/// A label carved, stamped or printed into whatever is behind it. It sizes
/// itself to the text and shrinks to fit [maxWidth] x [maxHeight].
class WorkedText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Craft craft;
  final Color? color;
  final double maxWidth, maxHeight;
  final int maxLines;
  final TextAlign align;
  final double jitter;

  /// Reported height covers only the capitals, for tight optical stacking.
  final bool capBox;
  const WorkedText(
    this.text, {
    super.key,
    required this.style,
    this.craft = Craft.engraved,
    this.color,
    this.maxWidth = double.infinity,
    this.maxHeight = double.infinity,
    this.maxLines = 1,
    this.align = TextAlign.left,
    this.jitter = 0,
    this.capBox = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = Label(text, style, maxWidth: maxWidth, maxHeight: maxHeight, maxLines: maxLines, align: align, jitter: jitter);
    final cap = label.cap * .74, lift = label.capMiddle - cap / 2, box = capBox ? Size(label.width, cap) : label.size;
    return Semantics(
      label: text,
      child: SizedBox.fromSize(
        size: box,
        child: Baked(
          bakeKey: ('text', text, style, craft, color, maxLines, align, jitter, capBox),
          bleed: EdgeInsets.all(label.cap * .34 + 10),
          paint: (c, s) => label.paint(c, Offset(0, capBox ? -lift : 0), craft, color: color),
        ),
      ),
    );
  }
}

/// Live text (wraps, scales with the system setting) with a pressed-ink lip.
class InkText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign align;
  final int? maxLines;
  final bool pressed;
  const InkText(this.text, {super.key, required this.style, this.align = TextAlign.left, this.maxLines, this.pressed = true});

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? TextOverflow.visible : TextOverflow.ellipsis,
    textHeightBehavior: const TextHeightBehavior(applyHeightToFirstAscent: false, applyHeightToLastDescent: false),
    style: style.copyWith(color: lit(style.color!, CoreSpace.lightOf(context)), shadows: pressed ? Face.pressed : null),
  );
}

/// A metal plate behind [child]. Static: buttons and pads do their own thing.
class MetalPlate extends StatelessWidget {
  final Metal metal;
  final double corner, depth, bevel, lift, tarnish;
  final Cut cut;
  final int seed;
  final bool groove, screws;
  final Widget? child;
  const MetalPlate({
    super.key,
    this.metal = Metal.brass,
    this.corner = 22,
    this.cut = Cut.scoop,
    this.depth = 6,
    this.bevel = 7,
    this.lift = 12,
    this.tarnish = 1,
    this.seed = 1,
    this.groove = true,
    this.screws = false,
    this.child,
  });

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: ('plate', metal, corner, cut, depth, bevel, lift, tarnish, seed, groove, screws),
    bleed: EdgeInsets.fromLTRB(lift * 2, lift, lift * 2, lift * 3 + depth),
    paint: (c, s) {
      final shape = PlateShape(Offset.zero & s, corner: corner, cut: cut);
      if (lift > 0) paintShadow(c, shape.at(), lift: lift);
      paintMetal(c, shape, metal: metal, depth: depth, bevel: bevel, seed: seed, groove: groove, tarnish: tarnish);
      if (screws) {
        paintScrew(c, Offset(corner + 12, s.height / 2), 12, turn: seed * 1.3, metal: metal);
        paintScrew(c, Offset(s.width - corner - 12, s.height / 2), 12, turn: seed * 2.1 + 1, metal: metal);
      }
    },
    child: child,
  );
}

/// A sheet of old paper behind [child].
class PaperSheet extends StatelessWidget {
  final int seed;
  final Set<AxisDirection> torn;
  final double age;
  final List<double> foldsX, foldsY;

  /// Wet glass ring, as a fraction of the sheet.
  final Alignment? ring;

  /// See [Baked.full].
  final Size? full;
  final Widget? child;
  const PaperSheet({super.key, this.seed = 1, this.torn = const {}, this.age = 1, this.foldsX = const [], this.foldsY = const [], this.ring, this.full, this.child});

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: ('paper', seed, torn.map((e) => e.index).fold(0, (a, b) => a | 1 << b), age, foldsX.join(), foldsY.join(), ring),
    bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52),
    full: full,
    paint: (c, s) => paintPaper(c, Offset.zero & s, seed: seed, torn: torn, age: age, foldsX: foldsX, foldsY: foldsY, ring: ring?.alongSize(s)),
    child: child,
  );
}

/// A white mask of a stamp, to be tinted while something heats up or glows.
ui.Image maskOf(Object key, Rect bounds, double ratio, Stamp stamp) => Bakery.get(('mask', key), bounds, ratio, (c) => stamp(c, Paint()..color = const Color(0xFFFFFFFF)));

/// Colour of metal at [heat]: dull red, orange, almost white.
Color heatColor(double heat) => heat < .5
    ? Color.lerp(const Color(0xFFB3200A), Tone.ember, heat * 2)!
    : Color.lerp(Tone.ember, const Color(0xFFFFE9A8), heat * 2 - 1)!;
