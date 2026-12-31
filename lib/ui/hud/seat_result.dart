import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../letters/owed_strip.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../theme.dart';
import '../worked.dart';
import 'end_bill.dart';
import 'first_bill.dart';

export 'end_bill.dart' show StatLine;

/// What one seat sees when a duel is over: the bill, stamped, with the pair's
/// score, and the mark for a rematch. Against the house it is `PairResult`.
class SeatResult extends EndBill {
  static const size = EndBill.size, origin = EndBill.origin;

  final bool won;

  /// The stamp: "VENCEU", "PERDEU".
  final String verdict;

  /// One sentence about the last blow, up to 64 characters.
  final String blow;

  /// Nickname earned tonight and why, and the picture of a tack when it is a new
  /// one: see [Nickname].
  final String? title, reason;
  final ui.Image? tack;
  final String me, rival;
  final int myScore, rivalScore;

  /// Up to four lines; without them the paper keeps more air.
  final List<StatLine> stats;

  /// What this match was worth, pinned across the bill: "Deve: lavar a louça" in
  /// front of whoever lost, "Brasa deve: lavar a louça" in front of the other.
  /// With [owedGone] it is struck out: whoever owed it has just won.
  final String? owed;
  final bool owedGone;

  /// How they answered the question of the first night, in front of whoever lost it: the house
  /// pays this bill, or puts ten per cent on it. Null for whoever won, and on any other night.
  final bool? treated;

  /// Only the losing seat gets to change the mode: pass a null [onChangeMode] on
  /// the other, and a [changeNote] that says so.
  const SeatResult({
    super.key,
    required this.won,
    required this.verdict,
    required this.blow,
    this.title,
    this.reason,
    this.tack,
    required this.me,
    required this.rival,
    required this.myScore,
    required this.rivalScore,
    this.stats = const [],
    super.mark,
    super.markProgress,
    super.markLabel,
    super.onChangeMode,
    super.changeNote,
    super.changeLabel,
    super.leaveLabel,
    super.leaveProgress,
    required super.onLeaveStart,
    required super.onLeaveCancel,
    super.arrived,
    super.arrivedHint,
    super.seal,
    super.hanging,
    this.owed,
    this.owedGone = false,
    this.treated,
  });

  double get wide => stats.isEmpty ? 790 : 488;

  /// What a debt pinned above the score takes away from the rest.
  double get _strip => owed == null ? 0 : 88;
  TextAlign get align => stats.isEmpty ? TextAlign.center : TextAlign.left;

  @override
  double get lean => won ? .03 : -.04;

  /// The bill with nothing written on it, [EndBill.sheet] in size.
  static PaperSheet blank(bool won, [Widget? child]) =>
      PaperSheet(seed: won ? 71 : 72, torn: const {AxisDirection.down}, ring: won ? null : const Alignment(.72, -.1), foldsY: const [.5], full: EndBill.sheet, child: child);

  @override
  Widget paper(double foot) => treated == true ? Jolt(at: HouseStamp.hit, child: _paper(foot)) : _paper(foot);

  Widget _paper(double foot) => blank(
    won,
    Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 40,
          right: stats.isEmpty ? 40 : 372,
          top: 14,
          bottom: 112 + _strip - (EndBill.length - foot),
          child: Column(
            crossAxisAlignment: stats.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              if (treated == true)
                HouseStamp(verdict)
              else
                SizedBox(
                  height: 114,
                  child: Center(
                    widthFactor: stats.isEmpty ? null : 1,
                    child: BillStamp(verdict, color: BillStamp.ink(won), angle: won ? -.045 : .05, maxWidth: stats.isEmpty ? 600 : 470),
                  ),
                ),
              // The blow, then who you were tonight: always at full size.
              Expanded(
                child: Column(
                  mainAxisAlignment: treated == true ? MainAxisAlignment.end : MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: stats.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    // With a debt under it there is no room for both jokes, nor for any where
                    // the house has just had the last word.
                    if (treated != true && (owed == null || stats.isEmpty || title == null))
                      WorkedText(blow, style: Face.body(36, weight: 700, height: 1.12), craft: Craft.letterpress, color: Tone.ink, maxWidth: wide, maxHeight: 82, maxLines: 2, align: align),
                    if (title case final name?) Nickname(name, treated == true && owed != null ? null : reason, maxWidth: wide, reasonLines: 2, align: align, tack: tack),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (stats.isNotEmpty)
          Positioned(
            right: 36,
            // Whatever goes on top of a bill is written at the head of the column.
            top: treated == false ? 22 + Surcharge.size.height : 30 - _strip * .12,
            width: 311,
            bottom: 122 + _strip - (EndBill.length - foot),
            child: BillStats(stats.take((owed == null ? 4 : 3) - (treated == false ? 1 : 0)).toList()),
          ),
        if (treated == false) const Positioned(right: 40, top: 16, child: Surcharge()),
        Positioned(left: 36, right: 36, bottom: 22 - (EndBill.length - foot), height: 84, child: BillScore(me: me, rival: rival, mine: myScore, theirs: rivalScore)),
        if (owed case final debt?)
          Positioned(
            left: -16,
            bottom: 112 - (EndBill.length - foot),
            child: Entrance(
              order: 6,
              arrival: Arrival.drop,
              lean: .05,
              onLand: () => UiSounds.play(UiCue.stamp, .7),
              child: Transform.rotate(angle: won ? .007 : -.007, child: OwedStrip(text: debt, gone: owedGone)),
            ),
          ),
      ],
    ),
  );
}
