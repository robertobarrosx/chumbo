import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/carta_de_voces.dart';
import '../../content/cartas.dart';
import '../../game/ledger.dart';
import '../deck.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../theme.dart';
import '../worked.dart';
import 'drawer.dart' show LetterSpot;
import 'letter_sheet.dart';

/// What two people have written to each other and read, out of the bundle in their drawer: the
/// newest first, both sheets of it one under the other, and how long it lay there. The older
/// ones are to its side. A touch puts it back.
///
/// Fills its box; [room] is the part of it to read in.
class OwnReader extends StatefulWidget {
  final Page page;

  /// Where the bundle lies.
  final LetterSpot from;
  final Rect room;

  /// It is back in the drawer.
  final VoidCallback onDone;
  const OwnReader({super.key, required this.page, required this.from, required this.room, required this.onDone});

  /// Both sheets of [letter], by whoever wrote them.
  static List<LetterText> sheets(Page page, Own letter) {
    final [a, b] = [for (final p in page.people) p.name];
    return [for (final (de, para) in [(a, b), (b, a)]) LetterText.own(page.wrote(letter, de), de: de, para: para, noite: letter.at)];
  }

  @override
  State<OwnReader> createState() => OwnReaderState();
}

class OwnReaderState extends State<OwnReader> with SingleTickerProviderStateMixin {
  static const _gap = 24.0, _under = 34.0, _sheet = LetterSheet.size;
  static final _card = Size(_sheet.width, _sheet.height * 2 + _gap + _under + 46);

  /// 0 in the bundle, 1 in the hand.
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 960), reverseDuration: const Duration(milliseconds: 560))..forward();
  int _at = 0;

  @override
  void initState() {
    super.initState();
    UiSounds.sound('paper_open', or: UiCue.cardSlide, strength: .8);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  /// Puts it back. True, because there is something to put back.
  bool back() {
    if (_t.status == AnimationStatus.reverse) return true;
    UiSounds.sound('paper_turn', or: UiCue.cardSlide, strength: .6);
    _t.reverse().then((_) => mounted ? widget.onDone() : null);
    return true;
  }

  double _part(double from, double to, [Curve curve = Curves.easeInOutCubic]) => curve.transform(((_t.value - from) / (to - from)).clamp(0, 1));

  Widget _dates(Own letter) => Center(
    child: WorkedText(CartaDeVoces.datas(dataDaCarta(letter.at), dataDaCarta(letter.read ?? letter.at)), style: Face.body(40, weight: 620, italic: true, height: 1.1), craft: Craft.night, color: Tone.ivorySoft, maxWidth: 900),
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.room, all = widget.page.kept, belt = all.length > 1 ? Belt.height + 26 : 0.0, x = r.center.dx, top = r.top + math.max(0, r.height - _card.height - belt) * .44;
    final letter = all[math.min(_at, all.length - 1)], both = OwnReader.sheets(widget.page, letter);
    return BlockSemantics(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final there = _t.isCompleted;

          /// One of the sheets on its way: it unfolds when it is clear of the drawer.
          Widget flying(int i) {
            final to = LetterSpot(Offset(x, top + _sheet.height / 2 + (_sheet.height + _gap) * i), 1, 0), from = LetterSpot(widget.from.at, widget.from.scale * .86, widget.from.turn);
            final v = _part(.09 * i, .64 + .09 * i), at = LetterSpot.lerp(from, to, v), k = at.scale * (1 + .06 * math.sin(math.pi * v));
            return Positioned(
              left: at.at.dx - _sheet.width / 2,
              top: at.at.dy - _sheet.height / 2,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationZ(at.turn)..scaleByDouble(k, k, 1, 1),
                child: LetterSheet(letter: both[i], open: _part(.26 + .09 * i, .88 + .1 * i, Curves.linear), still: true),
              ),
            );
          }

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: back, child: ColoredBox(color: Color.fromRGBO(6, 3, 2, .84 * _part(0, .6, Curves.easeOut)))),
              ),
              if (there)
                Positioned(
                  left: 0,
                  right: 0,
                  top: top,
                  height: _card.height,
                  child: Deck(count: all.length, index: _at, card: _card, pitch: 960, onIndex: (i) => setState(() => _at = i), builder: (context, i) => _pair(all[i])),
                )
              else ...[
                // The lower one leaves the bundle last.
                flying(1),
                flying(0),
              ],
              if (all.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  top: top + _card.height + 26 + 60 * (1 - _part(.7, 1, Curves.easeOutCubic)),
                  child: IgnorePointer(
                    ignoring: !there,
                    child: Opacity(
                      opacity: _part(.7, 1, Curves.easeOut),
                      child: Center(child: Belt(count: all.length, index: _at, onIndex: (i) => setState(() => _at = i))),
                    ),
                  ),
                ),
              if (!there)
                Positioned(
                  left: 0,
                  right: 0,
                  top: top + _sheet.height * 2 + _gap + _under,
                  child: Opacity(opacity: _part(.78, 1, Curves.easeOut), child: _dates(letter)),
                ),
            ],
          );
        },
      ),
    );
  }

  /// One letter in the hand.
  Widget _pair(Own letter) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: back,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (i, sheet) in OwnReader.sheets(widget.page, letter).indexed) Positioned(left: 0, top: (_sheet.height + _gap) * i, child: LetterSheet(letter: sheet)),
        Positioned(left: 0, right: 0, top: _sheet.height * 2 + _gap + _under, child: _dates(letter)),
      ],
    ),
  );
}
