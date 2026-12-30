import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'rule_strip.dart';

/// The Table speaks: a strip of paper on which the words burn themselves in.
///
/// Covers the whole core (1000 x 2222) and ignores touches. [seat] picks who it
/// faces; null shows it to both. Change [text] to say something else, null to
/// take the strip away: it goes with all its words on, even if they were still
/// burning.
class NarratorCaption extends StatelessWidget {
  final String? text;

  /// Names this utterance, for instance with a running number. A strip taken
  /// away and brought back for the same one is not written a second time.
  final Object? line;
  final int? seat;

  /// From the middle of the table to the middle of the strip. The strip is
  /// pushed to a new place in 220 ms, burning on as it goes; one on its way out
  /// stays where it lies, and the next one comes up where it belongs.
  final double distance;

  /// Another place that is free right now, if there is one. A strip that is
  /// already there stays: paper only moves when something needs its place.
  final double? also;

  /// How far from the middle of the table the far edge of a strip may get: the
  /// flames begin there. Taller ones lie a little closer.
  final double limit;

  /// Said a while ago: whoever had no room for it then is not told now, out of
  /// its time. A strip that is already lying here stays.
  final bool late;

  /// To be learnt, not enjoyed: see [RuleStrip].
  final bool rule;

  /// False when people sit side by side: nothing is turned around, and one
  /// strip is enough.
  final bool faceToFace;

  /// Skips the burning (reduced motion).
  final bool instant;
  const NarratorCaption({
    super.key,
    required this.text,
    this.line,
    this.seat,
    this.distance = 214,
    this.also,
    this.limit = double.infinity,
    this.late = false,
    this.rule = false,
    this.faceToFace = true,
    this.instant = false,
  });

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        final mid = box.maxHeight / 2;
        Widget strip(int s, bool talks) => Positioned(
          left: 0,
          right: 0,
          top: mid - 100,
          height: 200,
          child: RotatedBox(
            quarterTurns: s == 1 && faceToFace ? 2 : 0,
            child: Center(child: _Voice(this, talks: talks, sign: s == 1 && !faceToFace ? -1 : 1)),
          ),
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (seat != 1) strip(0, true),
            if (seat == 1 || (seat == null && faceToFace)) strip(1, seat == 1),
          ],
        );
      },
    ),
  );
}

/// The slot in front of one person.
class _Voice extends StatefulWidget {
  final NarratorCaption says;
  final bool talks;
  final int sign;
  const _Voice(this.says, {required this.talks, required this.sign});

  @override
  State<_Voice> createState() => _VoiceState();
}

class _VoiceState extends State<_Voice> {
  /// The last utterance that was written here.
  Object? _written;

  /// The one that lies here now, and how far from the middle.
  Object? _lying;
  double _far = 0;

  @override
  Widget build(BuildContext context) {
    final w = widget.says, line = w.line, text = w.late && line != _lying ? null : w.text;
    if (text == null) {
      _lying = null;
    } else {
      if (line == null || line != _lying || _far != w.also) _far = w.distance;
      _lying = line;
    }
    return HudSlot(
      place: (shown, piece) => TweenAnimationBuilder<double>(
        key: shown.key,
        tween: Tween(end: (shown as _Slip).away),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, y, child) => Transform.translate(offset: Offset(0, y), child: child),
        child: piece,
      ),
      child: text == null
          ? null
          : _Slip(
              key: ValueKey((line, text)),
              away: math.min(_far, w.limit - (w.rule ? RuleStrip.sizeFor(text) : CaptionStrip.sizeFor(text)).height / 2) * widget.sign,
              child: w.rule
                  ? RuleStrip(text, quiet: !widget.talks || line != null && line == _written, onBegin: () => _written = line)
                  : CaptionStrip(text: text, instant: w.instant || line != null && line == _written, talks: widget.talks, onBegin: () => _written = line),
            ),
    );
  }
}

/// A strip and the place it was given.
class _Slip extends StatelessWidget {
  final double away;
  final Widget child;
  const _Slip({super.key, required this.away, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

/// One strip, sized to its text: up to two lines, at most 620 wide.
class CaptionStrip extends StatefulWidget {
  static const maxText = 560.0;
  final String text;

  /// Written from the start. Only read when the strip appears.
  final bool instant;

  /// Only one of two mirrored strips reports the burning cue.
  final bool talks;
  final VoidCallback? onBegin;
  const CaptionStrip({super.key, required this.text, this.instant = false, this.talks = true, this.onBegin});

  /// How long the burn-in takes, for whoever schedules what comes next.
  static Duration timeFor(String text) => Pace.burnLetter * text.length + const Duration(milliseconds: 460);

  static Label _set(String text) => Label(text, Face.body(46, weight: 720, height: 1.16), maxWidth: maxText, maxLines: 2, align: TextAlign.center);
  static Size sizeFor(String text) => _cut(_set(text));

  /// The paper comes in a few widths, so that most lines find theirs ready:
  /// tearing a sheet is the longest part of saying something.
  static Size _cut(Label l) {
    const widest = maxText + 60, step = 50.0;
    return Size(widest - math.max(0, ((widest - l.width - 60) / step).floor()) * step, l.height + 40);
  }

  @override
  State<CaptionStrip> createState() => _CaptionStripState();
}

class _CaptionStripState extends State<CaptionStrip> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: CaptionStrip.timeFor(widget.text));
  late final Label _label;
  late final List<Rect> _boxes;
  int _burnt = 0;

  @override
  void initState() {
    super.initState();
    // Always in the lower segment of the disc: as big as two lines allow.
    final t = widget.text;
    _label = CaptionStrip._set(t);
    _boxes = _label.boxes();
    _c.addListener(() {
      final n = (_c.value * _c.duration!.inMilliseconds / Pace.burnLetter.inMilliseconds).floor();
      while (_burnt < n && _burnt < t.length) {
        if (widget.talks && t[_burnt] != ' ') UiSounds.play(UiCue.burn, .6);
        _burnt++;
      }
    });
    widget.instant ? _finish() : _c.forward();
    widget.onBegin?.call();
  }

  /// Every word at once, without the crackle.
  void _finish() {
    _burnt = widget.text.length;
    _c.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No blank paper ever folds: what was being said leaves in full.
    if (HudSlot.leaving(context)) _finish();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: widget.text,
    child: SizedBox.fromSize(
      size: CaptionStrip._cut(_label),
      child: RepaintBoundary(child: CustomPaint(painter: _BurnPainter(_c, _label, _boxes, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)))),
    ),
  );
}

class _BurnPainter extends CustomPainter {
  final AnimationController clock;
  final Label label;
  final List<Rect> boxes;
  final double ratio;
  final Color light;
  _BurnPainter(this.clock, this.label, this.boxes, this.ratio, this.light) : super(repaint: clock);

  static const _cool = .42;

  @override
  void paint(Canvas canvas, Size size) {
    final paperBox = const EdgeInsets.fromLTRB(34, 20, 34, 52).inflateRect(Offset.zero & size), at = Offset((size.width - label.width) / 2, (size.height - label.height) / 2 - 1);
    // The paper, the words and their glow are painted a frame apart while it swings up, long
    // before there is a letter to be seen: the table speaks in the middle of everything.
    bool enough() => clock.value < .1 && Bakery.busy;
    final paper = Bakery.get('caption-paper', paperBox, ratio, (c) => paintPaper(c, Offset.zero & size, seed: 37, torn: const {AxisDirection.left, AxisDirection.right}, age: .8));
    Bakery.draw(canvas, paper, paperBox, light: light);
    if (enough()) return;

    const pad = 16.0;
    final box = (at & label.size).inflate(pad);
    final burnt = Bakery.get(('burnt', label.text, label.cap), box, ratio, (c) {
      work(c, at & label.size, label.stampAt(at), Craft.letterpress, color: const Color(0xFF1C0A03), size: 40);
    });
    if (enough()) return;
    final now = clock.value * clock.duration!.inMicroseconds / 1e6, step = Pace.burnLetter.inMicroseconds / 1e6;
    if (clock.value >= 1) return Bakery.draw(canvas, burnt, box, light: light);

    final glow = maskOf(('caption', label.text, label.cap), box, ratio, (c, p) {
      label.stampAt(at)(c, Paint()..color = p.color.withValues(alpha: .55)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      label.stampAt(at)(c, p);
    });
    final scale = burnt.width / box.width, src = Paint()..filterQuality = FilterQuality.medium;
    for (var i = 0; i < boxes.length; i++) {
      final age = (now - i * step) / _cool;
      if (age <= 0) break;
      final b = boxes[i];
      if (b.isEmpty) continue;
      final to = Rect.fromLTRB(at.dx + b.left, at.dy + b.top - 6, at.dx + b.right, at.dy + b.bottom + 6);
      final from = Rect.fromLTRB((to.left - box.left) * scale, (to.top - box.top) * scale, (to.right - box.left) * scale, (to.bottom - box.top) * scale);
      canvas.drawImageRect(burnt, from, to, src..color = Color.fromRGBO(0, 0, 0, math.min(1, age * 2.4)));
      if (age < 1) {
        final heat = 1 - age, wide = to.inflate(5), wideFrom = Rect.fromLTRB(from.left - 5 * scale, from.top - 5 * scale, from.right + 5 * scale, from.bottom + 5 * scale);
        canvas.drawImageRect(
          glow,
          wideFrom,
          wide,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(0, 0, 0, Curves.easeOut.transform(heat))
            ..colorFilter = ColorFilter.mode(heatColor(heat), BlendMode.modulate),
        );
        // Two sparks per letter, thrown up from the iron.
        for (var k = 0; k < 2; k++) {
          final a = i * 2.399 + k * 1.7, v = 70 + (i * 37 + k * 53) % 60, s = age * _cool;
          final p = to.center + Offset(math.cos(a) * v * s * 1.3, -v * 1.5 * s + 210 * s * s);
          canvas.drawCircle(p, 2.6 * heat + .6, Paint()..color = heatColor(.5 + heat * .5).withValues(alpha: heat)..blendMode = BlendMode.plus);
        }
      }
    }
    // The iron itself: a hot point where the next letter will be.
    final n = math.min(boxes.length - 1, (now / step).floor());
    if (now / step < boxes.length && n >= 0) {
      final p = at + boxes[n].center;
      canvas.drawCircle(p, 34, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(p, 34, [Tone.ember.withValues(alpha: .55), Tone.ember.withValues(alpha: 0)]));
    }
  }

  @override
  bool shouldRepaint(_BurnPainter old) => old.label != label || old.light != light || old.ratio != ratio;
}
