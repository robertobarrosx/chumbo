import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../buttons.dart';
import '../hold.dart';
import '../icons.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';

/// The note that comes up when an item is lifted: 920 x 305.
class ItemCard extends StatelessWidget {
  static const size = Size(920, 305);

  final String name, effect, flavour;
  final String useLabel;

  /// Set when the item cannot be used now: replaces the button.
  final String? blockedReason;
  final VoidCallback? onUse;

  /// Puts the note away: a small plate in its corner. Null leaves no plate.
  final VoidCallback? onClose;
  const ItemCard({super.key, required this.name, required this.effect, required this.flavour, this.useLabel = 'USAR', this.blockedReason, this.onUse, this.onClose});

  static const _left = 44.0, _top = 20.0, _head = 110.0, _gap = 18.0;

  /// Four sheets do for all the items: one for each of them would be a fifth of the
  /// whole shelf, and nobody can tell them apart.
  static const _sheets = [3784, 1505, 2022, 188];

  @override
  Widget build(BuildContext context) {
    final why = blockedReason, close = onClose, seed = _sheets[name.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xfff) % _sheets.length];
    // What the heading leaves on the right; a reason, which nobody presses, may
    // stand closer to the plate than the button.
    final right = close == null ? 34.0 : _PutAway.size.width + (why == null ? 12 : 4);
    final title = Label(name, Face.title(94), maxWidth: why == null ? size.width - _left - right - _gap - 280 : 350);
    return SizedBox.fromSize(
      size: size,
      child: RepaintBoundary(
        child: Stack(
          children: [
            Positioned.fill(child: PaperSheet(seed: seed, torn: const {AxisDirection.up, AxisDirection.right}, foldsX: const [.505])),
            Positioned(
              left: _left,
              top: _top,
              right: right,
              height: _head,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: const Alignment(-1, -.12),
                      child: WorkedText(name, style: Face.title(94), craft: Craft.letterpress, maxWidth: title.width, capBox: true),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  if (why == null)
                    SizedBox(width: 280, child: PlateButton(label: useLabel, onTap: onUse, height: 108, letter: 64))
                  else
                    _Blocked(why, room: size.width - _left - right - _gap - title.width),
                ],
              ),
            ),
            Positioned(
              left: _left,
              top: _top + _head + 6,
              right: 18,
              bottom: 18,
              child: Align(
                // One line of effect does not hang from the top edge.
                alignment: const Alignment(-1, -.4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    WorkedText(effect, style: Face.body(42, weight: 680, height: 1.12), craft: Craft.letterpress, maxWidth: 842, maxHeight: 96, maxLines: 2),
                    if (flavour.isNotEmpty) WorkedText(flavour, style: Face.body(34.5, weight: 580, italic: true, height: 1.15), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: 858),
                  ],
                ),
              ),
            ),
            if (close != null) Positioned(top: 0, right: 0, child: _PutAway(close)),
          ],
        ),
      ),
    );
  }
}

/// The plate that puts the note away. Duller and smaller than the button next
/// to it; it answers up to the edges of the paper, and stops short of the
/// button.
class _PutAway extends StatelessWidget {
  static const size = Size(130, 138), _face = Rect.fromLTRB(12, 20, 104, 130);
  final VoidCallback onTap;
  const _PutAway(this.onTap);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Pressable(
      onTap: onTap,
      label: Rotulo.guardar,
      builder: (context, sink) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: _face,
            child: PadFace(
              id: 'put away',
              shape: (s) => PlateShape(Offset.zero & Size(s.width, s.height - 10), corner: 17),
              metal: PadTone.old.metal,
              seed: 61,
              groove: false,
              sink: sink,
              marks: (c, s) => paintGlyph(c, Glyph.close, Rect.fromCircle(center: Offset(s.width / 2, s.height / 2 - 5), radius: 34), PadTone.old.craft, color: PadTone.old.letter),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The reason in a red pencil box, where the button would be, and a padlock
/// that hangs on its side.
class _Blocked extends StatelessWidget {
  static const _lock = 46.0, _in = EdgeInsets.fromLTRB(32, 12, 20, 12);
  final String why;

  /// How wide the box may get.
  final double room;
  const _Blocked(this.why, {required this.room});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: _lock / 2 - ItemCard._gap / 2),
    child: SizedBox(
      height: ItemCard._head,
      child: CustomPaint(
        painter: _PencilBox(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: _in,
              child: Align(
                widthFactor: 1,
                child: WorkedText(
                  why,
                  style: Face.body(38, weight: 760, height: 1.06),
                  craft: Craft.letterpress,
                  // As small as this, and by one candle, pure red would be lost.
                  color: Color.lerp(Tone.redInk, Tone.ink, .6),
                  maxWidth: room - (_lock - ItemCard._gap) / 2 - _in.horizontal,
                  maxHeight: 84,
                  maxLines: 2,
                ),
              ),
            ),
            const Positioned(left: -_lock / 2, top: (ItemCard._head - _lock) / 2, child: GlyphIcon(Glyph.lock, size: _lock, color: Tone.redInk, craft: Craft.letterpress)),
          ],
        ),
      ),
    ),
  );
}

class _PencilBox extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.6
      ..color = Tone.redInk.withValues(alpha: .85);
    // Drawn by hand: sides overshoot and bow.
    canvas.drawPath(
      Path()
        ..moveTo(-6, 5)
        ..quadraticBezierTo(s.width * .5, -3, s.width + 5, 4)
        ..moveTo(s.width - 2, -5)
        ..quadraticBezierTo(s.width + 3, s.height * .5, s.width - 3, s.height + 6)
        ..moveTo(s.width + 6, s.height - 3)
        ..quadraticBezierTo(s.width * .5, s.height + 4, -4, s.height - 2)
        // Broken where the padlock hangs.
        ..moveTo(3, s.height + 6)
        ..quadraticBezierTo(1.5, s.height * .9, .5, s.height * .76)
        ..moveTo(0, s.height * .25)
        ..quadraticBezierTo(.5, s.height * .1, 2, -6),
      p,
    );
  }

  @override
  bool shouldRepaint(_PencilBox old) => false;
}
