import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../buttons.dart';
import '../hold.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../theme.dart';
import '../worked.dart';
import 'thumb_mark.dart';

/// One line of the bill: a label and both numbers, mine first.
class StatLine {
  final String label;
  final int mine, theirs;
  const StatLine(this.label, this.mine, this.theirs);
}

/// What one seat sees when it is over: the bill, stamped, with the pair's
/// score, and the mark for a rematch. 1000 x 940, top-left corner at seat-local
/// (0, 1128); the thumb mark lands on (500, 1745). Rotate it for the far seat.
class SeatResult extends StatelessWidget {
  static const size = Size(1000, 940), origin = Offset(0, 1128);

  /// The paper just slips under the collar of the mark.
  static const bill = 500.0;

  final bool won;

  /// The stamp: "VENCEU", "PERDEU".
  final String verdict;

  /// One sentence about the last blow, up to 64 characters.
  final String blow;

  /// Nickname earned tonight and why.
  final String? title, reason;
  final String me, rival;
  final int myScore, rivalScore;

  /// Up to four lines; without them the paper keeps more air.
  final List<StatLine> stats;

  final ThumbState mark;
  final double markProgress;
  final String markLabel;

  /// Only the losing seat gets to change the mode: pass null on the other.
  final VoidCallback? onChangeMode;
  final String changeLabel, leaveLabel;
  final double leaveProgress;
  final VoidCallback onLeaveStart, onLeaveCancel;

  const SeatResult({
    super.key,
    required this.won,
    required this.verdict,
    required this.blow,
    this.title,
    this.reason,
    required this.me,
    required this.rival,
    required this.myScore,
    required this.rivalScore,
    this.stats = const [],
    this.mark = ThumbState.idle,
    this.markProgress = 0,
    this.markLabel = 'REVANCHE',
    this.onChangeMode,
    this.changeLabel = 'TROCAR MODO',
    this.leaveLabel = 'SAIR',
    this.leaveProgress = 0,
    required this.onLeaveStart,
    required this.onLeaveCancel,
  });

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 50,
          top: 0,
          width: 900,
          height: bill,
          child: Entrance(distance: 260, lean: won ? .03 : -.04, child: RepaintBoundary(child: _bill())),
        ),
        Positioned(
          left: 500 - 130,
          top: 1745 - 128 - 1000 - 130,
          child: Entrance(order: 7, arrival: Arrival.drop, child: ThumbMark(state: mark, progress: markProgress, label: markLabel)),
        ),
        if (onChangeMode != null)
          Positioned(
            left: 44,
            top: 548,
            width: 296,
            height: 150,
            child: Entrance(
              order: 9,
              child: PlateButton(label: changeLabel, onTap: onChangeMode, kind: PlateKind.secondary, height: 140, letter: 62),
            ),
          ),
        Positioned(
          right: 44,
          top: 548,
          width: 296,
          height: 150,
          child: Entrance(
            order: 10,
            child: HoldPad(label: leaveLabel, detail: 'segure', tone: PadTone.old, progress: leaveProgress, onStart: onLeaveStart, onCancel: onLeaveCancel),
          ),
        ),
      ],
    ),
  );

  double get wide => stats.isEmpty ? 790 : 488;
  TextAlign get align => stats.isEmpty ? TextAlign.center : TextAlign.left;

  Widget _bill() => PaperSheet(
    seed: won ? 71 : 72,
    torn: const {AxisDirection.down},
    ring: won ? null : const Alignment(.72, -.1),
    foldsY: const [.5],
    child: Stack(
      children: [
        Positioned(
          left: 40,
          right: stats.isEmpty ? 40 : 372,
          top: 14,
          bottom: 112,
          child: Column(
            crossAxisAlignment: stats.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              SizedBox(height: 114, child: Center(widthFactor: stats.isEmpty ? null : 1, child: _Stamp(verdict, won: won, maxWidth: stats.isEmpty ? 600 : 470))),
              // The blow, then who you were tonight: always at full size.
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: stats.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    WorkedText(blow, style: Face.body(36, weight: 700, height: 1.12), craft: Craft.letterpress, color: Tone.ink, maxWidth: wide, maxHeight: 82, maxLines: 2, align: align),
                    if (title != null)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: stats.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                        spacing: 11,
                        children: [
                          WorkedText(title!, style: Face.title(54), craft: Craft.letterpress, color: Tone.redInk, maxWidth: wide, capBox: true),
                          if (reason != null) WorkedText(reason!, style: Face.body(35, weight: 620, italic: true, height: 1.1), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: wide, maxHeight: 78, maxLines: 2, align: align),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (stats.isNotEmpty) Positioned(right: 36, top: 30, width: 311, bottom: 122, child: _Stats(stats)),
        Positioned(left: 36, right: 36, bottom: 22, height: 84, child: _Score(me: me, rival: rival, mine: myScore, theirs: rivalScore)),
      ],
    ),
  );
}

/// Rubber stamp that hits the paper a moment after it lands.
class _Stamp extends StatefulWidget {
  final String text;
  final bool won;
  final double maxWidth;
  const _Stamp(this.text, {required this.won, required this.maxWidth});

  @override
  State<_Stamp> createState() => _StampState();
}

class _StampState extends State<_Stamp> with SingleTickerProviderStateMixin {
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
  Widget build(BuildContext context) {
    final color = widget.won ? const Color(0xFF17353B) : Tone.redInk;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = ((_c.value - .58) / .18).clamp(0.0, 1.0), after = ((_c.value - .76) / .24).clamp(0.0, 1.0);
        if (t <= 0) return const SizedBox.shrink();
        final s = 1 + 1.1 * (1 - Curves.easeInCubic.transform(t)) - .035 * math.sin(after * math.pi);
        return Opacity(opacity: t, child: Transform.scale(scale: s, child: child));
      },
      child: Transform.rotate(
        angle: widget.won ? -.045 : .05,
        child: CustomPaint(
          painter: _StampFrame(color),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(30, 20, 30, 20),
            child: WorkedText(widget.text, style: Face.title(98, spacing: 3), craft: Craft.rubber, color: color, maxWidth: widget.maxWidth - 60, capBox: true),
          ),
        ),
      ),
    );
  }
}

class _StampFrame extends CustomPainter {
  final Color color;
  _StampFrame(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = color.withValues(alpha: .74);
    canvas.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(4), const Radius.circular(10)), p);
    canvas.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(12), const Radius.circular(5)), p..strokeWidth = 1.8);
  }

  @override
  bool shouldRepaint(_StampFrame old) => old.color != color;
}

/// Itemised column, like a bar tab: the better number is boxed in pencil.
class _Stats extends StatelessWidget {
  final List<StatLine> lines;
  const _Stats(this.lines);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final l in lines.take(4))
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 87),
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
                      child: WorkedText(l.label, style: Face.body(34, weight: 680, height: 1.04), craft: Craft.letterpress, maxWidth: box.maxWidth, maxHeight: 82, maxLines: 2),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _number(l.mine, l.mine > l.theirs),
                // Clear of the pencil on either side.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: InkText(':', style: Face.body(35, weight: 700, color: Tone.inkSoft)),
                ),
                _number(l.theirs, l.theirs > l.mine),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _number(int n, bool best) => SizedBox(
    width: 52,
    height: 50,
    child: CustomPaint(
      painter: best ? _Ringed() : null,
      child: Center(child: InkText('$n', style: Face.body(best ? 40 : 36, weight: best ? 860 : 600, height: 1))),
    ),
  );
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

/// "BRASA 7 x 5 CINZA": the pair's running account.
class _Score extends StatelessWidget {
  final String me, rival;
  final int mine, theirs;
  const _Score({required this.me, required this.rival, required this.mine, required this.theirs});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DoubleRule(),
    child: Row(
      children: [
        Expanded(child: Align(alignment: Alignment.centerRight, child: WorkedText(me, style: Face.title(50), craft: Craft.letterpress, maxWidth: 270, capBox: true))),
        const SizedBox(width: 20),
        WorkedText('$mine × $theirs', style: Face.title(82), craft: Craft.letterpress, color: Tone.redInk, maxWidth: 240, capBox: true),
        const SizedBox(width: 20),
        Expanded(child: Align(alignment: Alignment.centerLeft, child: WorkedText(rival, style: Face.title(50), craft: Craft.letterpress, maxWidth: 270, capBox: true))),
      ],
    ),
  );
}

class _DoubleRule extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = Tone.ink.withValues(alpha: .8);
    canvas.drawRect(Rect.fromLTWH(0, 0, s.width, 4), p);
    canvas.drawRect(Rect.fromLTWH(0, 7, s.width, 1.6), p);
  }

  @override
  bool shouldRepaint(_DoubleRule old) => false;
}
