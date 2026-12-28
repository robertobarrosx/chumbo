import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../../game/day.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../letters/owners_sign.dart';
import '../letters/waiting_letter.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart' show grit;
import '../theme.dart';
import '../worked.dart';
import 'shared.dart';

/// The cover: the name of the game under the lamp, one brass plate where the
/// candlelight falls, and three studs in the dark. Transparent over the room.
class TitleScreen extends StatelessWidget {
  /// The cast-lead logo; lettering takes its place while it is null.
  final ui.Image? logo;

  /// What the table remembers about the last two people: a note slipped under the
  /// plate. With a [letter] waiting it is written on the envelope instead.
  final String? pending;
  final bool letter;

  /// The two names of `Ledger.owners`: their sign hangs where the motto was.
  final List<String>? owners;

  /// The leaf of today, while nobody of the last pair has torn it, and the way down.
  final Day? leaf;
  final VoidCallback? onLeaf;
  final VoidCallback onPlay, onHowTo, onOptions, onLedger;
  const TitleScreen({super.key, this.logo, this.pending, this.letter = false, this.owners, this.leaf, this.onLeaf, required this.onPlay, required this.onHowTo, required this.onOptions, required this.onLedger});

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      // The room is cover-fitted, so its landmarks move with its height: the
      // lamp hangs at the top and the table ends right under the candles.
      final h = core.height, art = math.max(h, 2111.0);
      final edge = math.min(h / 2 + .176 * art, h - core.safe.bottom - 590), sign = math.max(core.safe.top + 176, h / 2 - .338 * art);
      final image = logo;
      return Stack(
        children: [
          Positioned(left: core.left - 40, width: 1080, top: sign - 330, height: 760, child: const Pool(color: Color(0xA6080402), core: .12)),
          // Its chains come down from behind the letters.
          if (owners case [final a, final b])
            Positioned(left: core.left + 40, top: sign + 50, child: OwnersSign(text: Rotulo.casaDe(a, b), order: 9))
          else
            Positioned(left: core.left, width: 1000, top: sign + 168, child: const Entrance(order: 7, distance: 26, child: Center(child: _Motto()))),
          Positioned(
            left: core.left + 40,
            width: 920,
            top: sign - 170,
            height: 340,
            child: Entrance(
              order: 1,
              arrival: Arrival.drop,
              onLand: () => UiSounds.play(UiCue.cardLand),
              child: Semantics(
                header: true,
                label: Rotulo.jogo,
                child: Center(child: image == null ? const _Lettering() : RawImage(image: image, width: 920, fit: BoxFit.contain, filterQuality: FilterQuality.medium)),
              ),
            ),
          ),
          Positioned(left: core.left + 20, width: 960, top: edge - 120, height: 470, child: const _Candlelight()),
          // A corner of paper over the bodies of the candles, never over a flame.
          if (letter)
            Positioned(
              left: core.left + 100,
              width: WaitingLetter.size.width,
              top: edge - 98,
              height: WaitingLetter.size.height,
              child: Entrance(order: 12, distance: 150, lean: .06, onLand: () => UiSounds.play(UiCue.cardLand, .8), child: WaitingLetter(text: pending ?? Rotulo.cartaNaMesa, onTap: onPlay)),
            )
          else if (pending != null)
            Positioned(left: core.left + 128, width: 744, top: edge - 92, height: 168, child: Entrance(order: 13, distance: 70, lean: .05, child: _Note(pending!))),
          Positioned(
            left: core.left + 170,
            width: 660,
            top: edge + 26,
            child: Entrance(
              order: 8,
              arrival: Arrival.drop,
              onLand: () => UiSounds.play(UiCue.stamp),
              child: PlateButton(label: Rotulo.jogar.toUpperCase(), onTap: onPlay, height: 190, sweep: true, grand: true),
            ),
          ),
          for (final (i, (glyph, label, tap)) in [
            (Glyph.book, Rotulo.comoJogar, onHowTo),
            (Glyph.tally, Rotulo.caderneta, onLedger),
            (Glyph.gear, Rotulo.opcoes, onOptions),
          ].indexed)
            Positioned(
              left: core.left + 500 + (i - 1) * 290 - 145,
              width: 290,
              top: edge + 306,
              child: Entrance(
                order: 11 + i,
                distance: 60,
                child: Center(child: StudButton(glyph: glyph, label: label, caption: label, onTap: tap, diameter: 136)),
              ),
            ),
        ],
      );
    },
  );
}

/// Glow of the front row of candles on the edge of the table, never quite still.
class _Candlelight extends StatelessWidget {
  const _Candlelight();

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Breath(
      period: const Duration(milliseconds: 3400),
      child: const Pool(color: Color(0x66E0701C), core: .05),
      builder: (context, v, child) => Transform.scale(scaleX: 1 + .035 * v, scaleY: 1 + .06 * v, child: child),
    ),
  );
}

class _Motto extends StatelessWidget {
  const _Motto();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 22,
    children: [
      const Rule(width: 130, craft: Craft.night, color: Tone.brassLight, weight: 4.4),
      WorkedText(Rotulo.lema, style: Face.body(43, weight: 640, italic: true), craft: Craft.night, maxWidth: 620),
      const Rule(width: 130, craft: Craft.night, color: Tone.brassLight, weight: 4.4),
    ],
  );
}

/// A torn strip held by the plate on top of it.
class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.024,
    child: PaperSheet(
      seed: 71,
      torn: const {AxisDirection.up, AxisDirection.left, AxisDirection.right},
      foldsX: const [.38],
      child: Align(
        alignment: const Alignment(0, -.42),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 20,
          children: [
            const GlyphIcon(Glyph.tally, size: 52, color: Tone.redInk, craft: Craft.letterpress),
            WorkedText(text, style: Face.body(38, weight: 720), craft: Craft.letterpress, maxWidth: 590, maxHeight: 92, maxLines: 2),
          ],
        ),
      ),
    ),
  );
}

/// The name cast in lead, for as long as there is no logo.
class _Lettering extends StatelessWidget {
  const _Lettering();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 900,
    height: 260,
    child: Baked(
      bakeKey: 'lettering',
      bleed: const EdgeInsets.all(60),
      paint: (c, s) {
        final l = Label(Rotulo.jogo, Face.title(272, spacing: 5), maxWidth: 890), at = l.centredOn(s.center(Offset.zero)), box = (Offset.zero & s).inflate(50);
        l.stampAt(at)(
          c,
          Paint()
            ..color = const Color(0xF2040201)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
        );
        for (var i = 12.0; i > 0; i--) {
          l.stampAt(at.translate(0, i))(c, Paint()..color = Color.lerp(const Color(0xFF3B2A1E), const Color(0xFF0D0806), i / 12)!);
        }
        c.saveLayer(box, Paint());
        l.paint(c, at, Craft.embossed, color: const Color(0xFF6E7478));
        c.drawRect(box, grit(Grit.grain, BlendMode.srcATop, .16, sx: 1));
        c.drawRect(
          box,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..shader = ui.Gradient.linear(Offset(0, at.dy + 20), Offset(0, at.dy + l.cap * .78), const [Color(0x40DCEBFF), Color(0x00000000), Color(0x8CB4561A)], const [0, .5, 1]),
        );
        c.restore();
      },
    ),
  );
}
