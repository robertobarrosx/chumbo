import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../buttons.dart';
import '../hold.dart';
import '../letters/arrived_tag.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../theme.dart';
import '../worked.dart';
import 'thumb_mark.dart';

/// What one seat finds in front of it when it is over: the bill ([paper]), the
/// mark for a rematch on the foot of it, the way to another table and the way
/// out, and the letter that has arrived. 1000 x 940, top-left corner at
/// seat-local (0, 1128); the thumb mark lands on (500, 1745). Rotate it for the
/// far seat.
abstract class EndBill extends StatelessWidget {
  static const size = Size(1000, 940), origin = Offset(0, 1128);

  /// The paper just slips under the collar of the mark.
  static const length = 500.0, sheet = Size(900, length);

  final ThumbState mark;
  final double markProgress;
  final String markLabel;

  /// Null where this seat has no say in it, and there [changeNote] tells who does.
  final VoidCallback? onChangeMode;
  final String? changeNote;
  final String changeLabel, leaveLabel;
  final double leaveProgress;
  final VoidCallback onLeaveStart, onLeaveCancel;

  /// A letter waits for the next match: its line (`carta.chegou`) and what opens
  /// it. It sticks out from under the bill, behind the mark; the buttons make
  /// room. [seal] is the picture of its wax.
  final String? arrived, arrivedHint;
  final ui.Image? seal;

  const EndBill({
    super.key,
    this.mark = ThumbState.idle,
    this.markProgress = 0,
    this.markLabel = 'REVANCHE',
    this.onChangeMode,
    this.changeNote,
    this.changeLabel = 'TROCAR MODO',
    this.leaveLabel = 'SAIR',
    this.leaveProgress = 0,
    required this.onLeaveStart,
    required this.onLeaveCancel,
    this.arrived,
    this.arrivedHint,
    this.seal,
  });

  /// What sticks out from under the foot of it, on either side of the mark, 880 x 168.
  /// The buttons make room.
  Widget? get tag => arrived == null ? null : ArrivedTag(title: arrived!, hint: arrivedHint ?? '', seal: seal);

  /// How it leans while it slides in.
  double get lean;

  /// The sheet itself, 900 wide and [foot] high.
  Widget paper(double foot);

  @override
  Widget build(BuildContext context) {
    // The lower buttons leave that in sight, and stay off the flames.
    final below = tag, low = below == null ? 548.0 : 588.0, foot = below == null ? length : length - 8;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // It slides out from under the bill once that lies still.
          if (below != null)
            Positioned(
              left: 60,
              top: 468,
              child: Entrance(order: 8, distance: -150, onLand: () => UiSounds.play(UiCue.cardSlide, .6), child: below),
            ),
          Positioned(
            left: 50,
            top: 0,
            width: sheet.width,
            height: foot,
            child: Entrance(distance: 260, lean: lean, child: RepaintBoundary(child: paper(foot))),
          ),
          Positioned(
            left: 500 - 130,
            top: 1745 - 128 - 1000 - 130,
            child: Entrance(order: 7, arrival: Arrival.drop, child: ThumbMark(state: mark, progress: markProgress, label: markLabel)),
          ),
          if (onChangeMode != null)
            Positioned(
              left: 44,
              top: low,
              width: 296,
              height: 150,
              child: Entrance(
                order: 9,
                child: PlateButton(label: changeLabel, onTap: onChangeMode, kind: PlateKind.secondary, height: 140, letter: 62),
              ),
            )
          else if (changeNote case final who?)
            Positioned(
              left: 44,
              top: low,
              width: 296,
              height: 140,
              child: Entrance(
                order: 9,
                child: Center(
                  child: WorkedText(who, style: Face.body(38, weight: 640, italic: true, height: 1.12), craft: Craft.night, color: Tone.ivorySoft, maxWidth: 260, maxHeight: 100, maxLines: 2, align: TextAlign.center),
                ),
              ),
            ),
          Positioned(
            right: 44,
            top: low,
            width: 296,
            height: 150,
            child: Entrance(
              order: 10,
              // Polished: on dull brass nobody reads that it has to be held.
              child: HoldPad(label: leaveLabel, detail: 'segure', progress: leaveProgress, onStart: onLeaveStart, onCancel: onLeaveCancel),
            ),
          ),
        ],
      ),
    );
  }
}

/// Who people were tonight, and why. A name that nobody ever had here comes with a
/// brass [tack]: the one that goes into the gun when they play again.
class Nickname extends StatelessWidget {
  final String name;
  final String? reason;
  final double maxWidth;
  final int reasonLines;
  final TextAlign align;
  final ui.Image? tack;
  const Nickname(this.name, this.reason, {super.key, required this.maxWidth, this.reasonLines = 1, this.align = TextAlign.left, this.tack});

  static const _head = 46.0;
  static final small = Face.body(35, weight: 620, italic: true, height: 1.1);

  @override
  Widget build(BuildContext context) {
    final pin = tack;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align == TextAlign.center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: 11,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            if (pin != null)
              // As high as the capitals next to it: the line is no taller for it.
              SizedBox(
                width: _head,
                height: 0,
                child: OverflowBox(
                  maxHeight: _head * 1.3,
                  maxWidth: _head * 1.3,
                  child: Entrance(order: 9, arrival: Arrival.drop, onLand: () => UiSounds.sound('tack', or: UiCue.stamp, strength: .7), child: RawImage(image: pin, width: _head * 1.3, height: _head * 1.3, filterQuality: FilterQuality.medium)),
                ),
              ),
            WorkedText(name, style: Face.title(54), craft: Craft.letterpress, color: Tone.redInk, maxWidth: maxWidth - (pin == null ? 0 : _head + 14), capBox: true),
          ],
        ),
        if (reason case final why?)
          WorkedText(why, style: small, craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: maxWidth, maxHeight: reasonLines > 1 ? 78 : double.infinity, maxLines: reasonLines, align: align),
      ],
    );
  }
}

/// Rubber stamp that hits the paper a moment after it lands. [over] is a smaller
/// word that breaks its frame at the top, and [under] a yet smaller one that breaks it
/// at the foot: "A DUPLA" over "VENCEU" over "NO DEGRAU 4".
class BillStamp extends StatefulWidget {
  final String text;
  final String? over, under;
  final Color color;
  final double angle, maxWidth;
  const BillStamp(this.text, {super.key, this.over, this.under, required this.color, required this.angle, required this.maxWidth});

  /// Blue-black for whoever won, red for whoever did not.
  static Color ink(bool won) => won ? const Color(0xFF17353B) : Tone.redInk;

  /// When it touches the paper, after the bill was put there.
  static const hit = Duration(milliseconds: 654);

  @override
  State<BillStamp> createState() => _BillStampState();
}

class _BillStampState extends State<BillStamp> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 860));
  bool _hit = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_hit && _c.value > .76) {
        _hit = true;
        UiSounds.play(UiCue.stamp);
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = ((_c.value - .58) / .18).clamp(0.0, 1.0), after = ((_c.value - .76) / .24).clamp(0.0, 1.0);
      if (t <= 0) return const SizedBox.shrink();
      final s = 1 + 1.1 * (1 - Curves.easeInCubic.transform(t)) - .035 * math.sin(after * math.pi);
      return Opacity(opacity: t, child: Transform.scale(scale: s, child: child));
    },
    child: Transform.rotate(angle: widget.angle, child: widget.over == null ? _plain() : _double()),
  );

  Widget _word(String text, double size, [Craft craft = Craft.rubber]) =>
      WorkedText(text, style: Face.title(size, spacing: 3), craft: craft, color: widget.color, maxWidth: widget.maxWidth - 60, capBox: true);

  Widget _plain() => CustomPaint(
    painter: _StampFrame(widget.color),
    child: Padding(padding: const EdgeInsets.fromLTRB(30, 20, 30, 20), child: _word(widget.text, 98)),
  );

  /// The small words sit on the edges of the frame, which make way for them.
  static const _small = 42.0, _foot = 38.0, _rise = 11.0, _sink = 9.0;
  Widget _double() {
    final under = widget.under;
    double gap(String text, double size) => Label(text, Face.title(size, spacing: 3), maxWidth: widget.maxWidth - 60).width + 26;
    return Padding(
      padding: EdgeInsets.only(top: _rise, bottom: under == null ? 0 : _sink),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          CustomPaint(
            painter: _StampFrame(widget.color, gap: gap(widget.over!, _small), foot: under == null ? 0 : gap(under, _foot)),
            child: Padding(padding: EdgeInsets.fromLTRB(25, 33, 25, under == null ? 18 : 29), child: _word(widget.text, under == null ? 94 : 84)),
          ),
          Positioned(top: 5 - _small * .37, child: _word(widget.over!, _small)),
          // So small, and with a number in it, it takes the ink better.
          if (under != null) Positioned(bottom: 5 - _foot * .37, child: _word(under, _foot, Craft.letterpress)),
        ],
      ),
    );
  }
}

class _StampFrame extends CustomPainter {
  final Color color;

  /// How much of the upper edge is left open, in the middle, and of the lower one.
  final double gap, foot;
  _StampFrame(this.color, {this.gap = 0, this.foot = 0});

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = color.withValues(alpha: .74);
    canvas.save();
    for (final (y, open) in [(0.0, gap), (s.height, foot)]) {
      if (open > 0) canvas.clipRect(Rect.fromCenter(center: Offset(s.width / 2, y), width: open, height: 40), clipOp: ui.ClipOp.difference);
    }
    canvas.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(4), const Radius.circular(10)), p);
    canvas.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(12), const Radius.circular(5)), p..strokeWidth = 1.8);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StampFrame old) => old.color != color || old.gap != gap || old.foot != foot;
}

/// One line of the bill: a label and both numbers, mine first. Without [theirs]
/// it counts something that both of them did.
class StatLine {
  final String label;
  final int mine;
  final int? theirs;
  const StatLine(this.label, this.mine, [this.theirs]);
}

/// Itemised column, like a bar tab: the better number is boxed in pencil, unless
/// nobody plays against the other ([ringed]).
class BillStats extends StatelessWidget {
  final List<StatLine> lines;
  final bool ringed;

  /// The most each line may take, and in how many lines of type.
  final double pitch;
  final int maxLines;
  const BillStats(this.lines, {super.key, this.ringed = true, this.pitch = 87, this.maxLines = 2});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final l in lines)
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: pitch),
          child: CustomPaint(
            painter: _Dots(),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    // Long entries take a second line rather than shrink: every
                    // label of the column has the same size.
                    builder: (context, box) => Align(
                      alignment: Alignment.centerLeft,
                      child: WorkedText(l.label, style: Face.body(34, weight: 680, height: 1.04), craft: Craft.letterpress, maxWidth: box.maxWidth, maxHeight: 82, maxLines: maxLines),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _number(l.mine, l.theirs != null && l.mine > l.theirs!),
                if (l.theirs case final theirs?) ...[
                  // Clear of the pencil on either side.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _level(InkText(':', style: Face.body(35, weight: 700, color: Tone.inkSoft))),
                  ),
                  _number(theirs, theirs > l.mine),
                ],
              ],
            ),
          ),
        ),
    ],
  );

  Widget _number(int n, bool best) => SizedBox(
    width: 52,
    height: math.min(50, pitch),
    child: CustomPaint(
      painter: best && ringed ? _Ringed() : null,
      child: Center(
        child: _level(InkText('$n', style: Face.body(best && ringed ? 40 : 36, weight: best && ringed ? 860 : (ringed ? 600 : 780), height: 1))),
      ),
    ),
  );

  /// On one line the figures stand on the line of their label.
  Widget _level(Widget child) => maxLines > 1 ? child : Transform.translate(offset: const Offset(0, -5), child: child);
}

class _Dots extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = Tone.inkSoft.withValues(alpha: .6);
    for (var x = 1.0; x < s.width; x += 9) {
      canvas.drawCircle(Offset(x, s.height - 3), 1.5, p);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

class _Ringed extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = (Offset.zero & s).deflate(1.5);
    canvas.drawPath(
      Path()
        ..moveTo(r.left + 6, r.center.dy + 6)
        ..cubicTo(r.left - 4, r.top - 2, r.right + 2, r.top - 6, r.right - 1, r.center.dy)
        ..cubicTo(r.right, r.bottom + 6, r.left + 2, r.bottom + 5, r.left + 3, r.center.dy - 6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..color = Tone.redInk.withValues(alpha: .85),
    );
  }

  @override
  bool shouldRepaint(_Ringed old) => false;
}

/// "BRASA 7 x 5 CINZA": the running account, under a double rule with what is being
/// counted set into it. 84 high, with room for a small mark on the outside of each name.
class BillScore extends StatelessWidget {
  final String me, rival;
  final int mine, theirs;
  final Widget? myMark, rivalMark;
  const BillScore({super.key, required this.me, required this.rival, required this.mine, required this.theirs, this.myMark, this.rivalMark});

  /// The account sinks under the word. Down there the paper is dirty, and its red a
  /// little darker for that.
  static const _sunk = 14.0;
  static final _red = Color.lerp(Tone.redInk, Tone.ink, .28)!;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DoubleRule(),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: _sunk,
          bottom: -_sunk,
          child: Row(
            children: [
              Expanded(child: _side(Alignment.centerRight, [?myMark, _name(me)])),
              const SizedBox(width: 20),
              WorkedText('$mine × $theirs', style: Face.title(82), craft: Craft.letterpress, color: _red, maxWidth: 240, capBox: true),
              const SizedBox(width: 20),
              Expanded(child: _side(Alignment.centerLeft, [_name(rival), ?rivalMark])),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: _DoubleRule.at + 4 - 20,
          height: 40,
          child: Center(child: WorkedText(Rotulo.partidas, style: _DoubleRule.word, craft: Craft.letterpress, color: Tone.inkSoft, capBox: true)),
        ),
      ],
    ),
  );

  Widget _side(Alignment to, List<Widget> parts) => Align(alignment: to, child: Row(mainAxisSize: MainAxisSize.min, spacing: 16, children: parts));
  Widget _name(String name) => WorkedText(name, style: Face.title(50), craft: Craft.letterpress, maxWidth: 270, capBox: true);
}

/// It leaves off on either side of the word in the middle.
class _DoubleRule extends CustomPainter {
  static const at = 4.0;
  static final word = Face.title(34, spacing: 5);
  static final _half = Label(Rotulo.partidas, word).width / 2 + 16;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = Tone.ink.withValues(alpha: .8), wide = s.width / 2 - _half;
    for (final x in [0.0, s.width - wide]) {
      canvas
        ..drawRect(Rect.fromLTWH(x, at, wide, 4), p)
        ..drawRect(Rect.fromLTWH(x, at + 7, wide, 1.6), p);
    }
  }

  @override
  bool shouldRepaint(_DoubleRule old) => false;
}
