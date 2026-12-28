import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'hold.dart';
import 'icons.dart';
import 'lettering.dart';
import 'motion.dart';
import 'ornaments.dart';
import 'sounds.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'worked.dart';

/// Reports press state right on contact (no gesture-arena delay) and fires on a
/// clean tap. Every tappable thing in the game goes through here.
class Pressable extends StatefulWidget {
  final VoidCallback? onTap;
  final String? label;
  final UiCue cue;

  /// [sink] is 0 at rest, 1 under the finger, springy in between.
  final Widget Function(BuildContext context, double sink) builder;
  const Pressable({super.key, required this.onTap, this.label, this.cue = UiCue.release, required this.builder});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      child: Listener(
        onPointerDown: (_) {
          UiSounds.play(on ? UiCue.press : UiCue.blocked);
          if (on) _set(true);
        },
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapCancel: () => _set(false),
          onTap: on
              ? () {
                  UiSounds.play(widget.cue);
                  widget.onTap!();
                }
              : null,
          // The label already says what is written on it.
          child: ExcludeSemantics(child: Springy(target: _down && on ? 1 : 0, builder: (context, v, _) => widget.builder(context, v))),
        ),
      ),
    );
  }
}

enum PlateKind {
  /// Polished brass, carved: the one thing to do here.
  primary,

  /// Cast lead, hand-stamped type.
  secondary,

  /// Red enamel: ends or loses something.
  danger;

  PadTone get tone => switch (this) {
    primary => PadTone.brass,
    secondary => PadTone.lead,
    danger => PadTone.wax,
  };
}

/// A button you could unscrew from the wall. Fills the width it is given.
class PlateButton extends StatelessWidget {
  final String label;

  /// Null disables: the plate goes dull and stops moving.
  final VoidCallback? onTap;
  final PlateKind kind;
  final Glyph? glyph;
  final double height;

  /// Cap on the lettering; long labels shrink on their own.
  final double? letter;

  /// Lets the lamp glide over it now and then (keep it to one per screen).
  final bool sweep;

  /// Screwed to the wall with ornaments: the invitation of a whole screen.
  final bool grand;

  /// Another metal than that of its [kind], and what the letters are filled with.
  final Metal? metal;
  final Color? ink;
  const PlateButton({super.key, required this.label, required this.onTap, this.kind = PlateKind.primary, this.glyph, this.height = 132, this.letter, this.sweep = false, this.grand = false, this.metal, this.ink});

  @override
  Widget build(BuildContext context) {
    final tone = kind.tone, craft = tone.craft, color = ink ?? tone.letter, plate = metal ?? tone.metal;
    void layout(Size s, void Function(Label l, Offset at) text, void Function(Rect r) icon) {
      final size = letter ?? math.min(s.height * (grand ? .62 : .56), 128.0), gw = glyph == null ? 0.0 : size * .86, gap = gw > 0 ? size * .28 : 0.0;
      final room = s.width - (grand ? 180 : 64) - gw - gap, jitter = kind == PlateKind.secondary ? .8 : 0.0;
      var l = Label(label, Face.title(size, spacing: size * .02), maxWidth: room, jitter: jitter, seed: label.length), drop = l.capMiddle;
      if (l.scale < .8 && label.contains(' ')) {
        // Two short lines read better than one tiny one.
        final two = Label(label, Face.title(size, spacing: size * .02), maxWidth: room + 16, maxHeight: s.height - 30, maxLines: 2, align: TextAlign.center, jitter: jitter, seed: label.length);
        if (two.scale > l.scale * 1.15) (l, drop) = (two, two.capMiddle + two.cap / 2);
      }
      final x = (s.width - l.width - gw - gap) / 2, mid = s.height / 2;
      if (gw > 0) icon(Rect.fromLTWH(x, mid - gw / 2, gw, gw));
      text(l, Offset(x + gw + gap, mid - drop));
    }

    return SizedBox(
      height: height + 10,
      child: Pressable(
        onTap: onTap,
        label: label,
        builder: (context, sink) => SweepClock(
          enabled: sweep && onTap != null,
          builder: (context, light) => PadFace(
            id: ('button', label, kind, glyph, letter, grand, ink),
            shape: (s) => PlateShape(
              Offset.zero & Size(s.width, s.height - 10),
              corner: math.min(30, height * (kind == PlateKind.primary ? .19 : .13)),
              cut: kind == PlateKind.primary ? Cut.scoop : Cut.chamfer,
            ),
            metal: plate,
            seed: label.codeUnits.fold(kind.index + 3, (a, b) => (a * 31 + b) & 0xffff),
            depth: 10,
            sink: sink,
            dim: onTap == null,
            sweep: light,
            marks: (c, s) {
              final face = Size(s.width, s.height - 10), mid = face.height / 2;
              layout(face, (l, at) {
                l.paint(c, at, craft, color: color);
                if (!grand) return;
                // Screws at the ends; three lozenges fill what the word leaves.
                final beads = Path();
                for (final side in const [-1.0, 1.0]) {
                  final x = face.width / 2 + side * (face.width / 2 - 44), room = face.width / 2 - 44 - l.width / 2;
                  paintScrew(c, Offset(x, mid), 15, turn: .7 + side, metal: plate);
                  if (room < 74) continue;
                  final b = face.width / 2 + side * (l.width / 2 + room * .5);
                  beads.addPath(lozenge(Offset(b, mid), 19, 30), Offset.zero);
                  for (final dy in const [-26.0, 26.0]) {
                    beads.addPath(lozenge(Offset(b, mid + dy), 9, 13), Offset.zero);
                  }
                }
                work(c, Offset.zero & face, (cv, p) => cv.drawPath(beads, p), craft, color: color, size: 34);
              }, (r) => paintGlyph(c, glyph!, r, craft, color: color));
            },
          ),
        ),
      ),
    );
  }
}

/// Round brass stud with a pictogram: back, close, pause. With a [caption] the
/// word is painted underneath and counts as part of the button.
class StudButton extends StatelessWidget {
  final Glyph? glyph;

  /// What it has on it instead of a [glyph], and the name it is baked under.
  final (Object, void Function(Canvas c, Rect r))? art;
  final String label;
  final String? caption;
  final VoidCallback? onTap;
  final double diameter, captionWidth;
  final PadTone tone;
  const StudButton({super.key, this.glyph, this.art, required this.label, required this.onTap, this.caption, this.captionWidth = 270, this.diameter = 122, this.tone = PadTone.old});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    builder: (context, sink) {
      final stud = SizedBox(
        width: diameter,
        height: diameter + 9,
        child: PadFace(
          id: ('stud', glyph ?? art!.$1, tone),
          shape: (s) => PlateShape(Offset.zero & Size(s.width, s.width), corner: s.width / 2, cut: Cut.round),
          metal: tone.metal,
          seed: (glyph?.index ?? -1) + 40,
          depth: 9,
          sink: sink,
          dim: onTap == null,
          marks: (c, s) {
            final r = Rect.fromCircle(center: Offset(s.width / 2, s.width / 2), radius: s.width * .27);
            glyph == null ? art!.$2(c, r) : paintGlyph(c, glyph!, r, tone.craft, color: tone.letter);
          },
        ),
      );
      if (caption == null) return stud;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          stud,
          const SizedBox(height: 14),
          WorkedText(caption!, style: Face.body(35, weight: 720, height: 1.1), craft: Craft.night, maxWidth: captionWidth, maxHeight: 84, maxLines: 2, align: TextAlign.center),
        ],
      );
    },
  );
}
