import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../../game/day.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../leaf.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'step_card.dart' show StepTag;

/// What sticks out from under the bill of the house while today's leaf is still on the wall
/// for these two: a strip off the same block, with the red bar of its leaves and the day that
/// it is. It says that there is one a day, on either side of the mark, and a touch on it leads
/// to where one tears it.
///
/// Whoever has answered the one question of the house, and not had its letter yet, reads on it
/// how many matches they still have to [wait] for the calendar. That leads nowhere.
///
/// Laid out as [StepTag] is, which may have the right half of it [covered]. Over a letter that
/// has arrived it only takes that half, [beside] its seal.
class LeafTag extends StatelessWidget {
  static const size = StepTag.size;

  /// What the bill and the buttons leave in sight, but for the mark in the middle, and where
  /// the words go in it.
  static const _seen = Rect.fromLTRB(0, 22, 880, 120), _band = 75.0;

  /// The mark, with all that it takes for a finger on it.
  static final _mark = Rect.fromCircle(center: const Offset(440, 149), radius: 156);
  final Day day;
  final int? wait;
  final bool beside, covered;
  final VoidCallback? onTap;
  const LeafTag({super.key, required this.day, this.wait, this.beside = false, this.covered = false, this.onTap});

  Rect get _strip => Rect.fromLTRB(beside ? size.width / 2 : 0, 0, size.width, size.height);

  @override
  Widget build(BuildContext context) {
    final half = size.width / 2, box = Rect.fromLTRB(beside ? half : _seen.left, _seen.top, covered ? half : _seen.right, _seen.bottom);
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: Baked(bakeKey: ('leaf-tag', day, wait, beside), bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52), paint: _paint)),
          Positioned.fromRect(
            rect: box,
            child: wait != null
                ? Semantics(label: Rotulo.folhinhaLacrada(wait!), child: const SizedBox.expand())
                : ClipPath(
                    clipper: _Around(_mark.shift(-box.topLeft)),
                    child: _Lain(
                      child: Pressable(
                        onTap: onTap,
                        label: '${Rotulo.folhinhaNaParede}. ${Rotulo.umaPorDia}.',
                        // It gives a little light under the finger: there is no room for it to sink.
                        builder: (context, sink) => ColoredBox(color: Color.fromRGBO(255, 240, 205, .22 * sink.clamp(0, 1)), child: const SizedBox.expand()),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _paint(Canvas c, Size s) {
    final r = _strip, sheet = sheetPath(r, day.number % 90, wear: 1.6);
    paintShadow(c, sheet, lift: 12);
    paintPaper(c, r, seed: day.number % 90, age: 0, thickness: 2, outline: sheet, shadow: false);
    // The press goes over the edge of the strip on either side, as where many were printed at once.
    final bar = Rect.fromLTRB(r.left + 3, 14, r.right - 3, 126);
    c
      ..save()
      ..clipPath(sheet);
    work(c, bar, (c, p) => c.drawRect(bar, p), Craft.letterpress, color: leafRed, size: 60);
    c.restore();

    const cream = Color(0xFFFFF6E0);
    void print(Label l, Offset at) {
      l.stampAt(at.translate(0, 2))(c, Paint()..color = const Color(0x99300402));
      l.stampAt(at)(c, Paint()..color = cream);
    }

    // Towards the edge of the table, or the mark would cover it.
    final at = Offset(beside ? 814 : 58, _band - 1);
    final what = Label(wait == null ? Rotulo.folhinhaNaParede : Rotulo.folhinhaEspera(wait!), Face.title(43), maxWidth: 214, maxHeight: 84, maxLines: 2, align: beside ? TextAlign.right : TextAlign.left);
    print(what, Offset(beside ? at.dx - 58 - what.width : at.dx + 58, _band - what.height / 2 + what.cap * .04));
    if (!beside) {
      final when = Label(Rotulo.umaPorDia, Face.body(37, weight: 760, height: 1.05), maxWidth: 290, maxHeight: 82, maxLines: 2, align: TextAlign.center);
      print(when, Offset(715 - when.width / 2, _band - when.height / 2));
    }

    // Today's, on a slant: no larger than a stamp, and with nothing on it but its number.
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(beside ? .1 : -.1);
    printStampLeaf(c, Rect.fromCenter(center: Offset.zero, width: 74, height: 88), day);
    c.restore();
  }
}

/// All of it but [hole]: whoever holds the mark by its rim holds only the mark.
class _Around extends CustomClipper<Path> {
  final Rect hole;
  const _Around(this.hole);

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(hole);

  @override
  bool shouldReclip(_Around old) => old.hole != hole;
}

/// Deaf until it has lain there for a moment: people may still be tapping at the sun, to make
/// it hurry.
class _Lain extends StatefulWidget {
  final Widget child;
  const _Lain({required this.child});

  @override
  State<_Lain> createState() => _LainState();
}

class _LainState extends State<_Lain> {
  bool _on = false;
  late final Timer _wait;

  @override
  void initState() {
    super.initState();
    _wait = Timer(const Duration(milliseconds: 1500), () => setState(() => _on = true));
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(ignoring: !_on, child: widget.child);
}
