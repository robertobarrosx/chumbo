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
import '../leaf.dart';
import '../lettering.dart';
import '../letters/envelope.dart' show LetterArt;
import '../letters/own_things.dart' show paintPencil;
import '../letters/owners_sign.dart';
import '../letters/waiting_letter.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart' show grit, paintPaper;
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

  /// It is the calendar that it talks about: that has its name over it. Or it is the blank
  /// sheet in the drawer, and then this is the way there.
  final bool ofLeaf;
  final VoidCallback? onPaper;

  /// The two names of `Ledger.owners`: their sign hangs where the motto was.
  final List<String>? owners;

  /// The leaf of today, and the way down. Once the last pair has [torn] it there is tomorrow's,
  /// under what is left of this one. Those who have met the house and not had its letter have
  /// [leafIn] so many matches to go: there is a seal on it, and it leads to the poster that
  /// says so.
  final Day? leaf;
  final DayMark? torn;
  final int? leafIn;
  final VoidCallback? onLeaf;
  final LeafArt? leafArt;
  final VoidCallback onPlay, onHowTo, onOptions, onLedger;
  const TitleScreen({super.key, this.logo, this.pending, this.letter = false, this.ofLeaf = false, this.onPaper, this.owners, this.leaf, this.torn, this.leafIn, this.onLeaf, this.leafArt, required this.onPlay, required this.onHowTo, required this.onOptions, required this.onLedger});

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
          // A corner of paper over the bodies of the candles, never over a flame: what is as
          // high as the calendar stands on the left, where the candle is the tallest.
          if (letter)
            Positioned(
              // It makes room for the calendar, but for a corner.
              left: core.left + (leaf == null ? 100 : 188),
              width: WaitingLetter.size.width,
              top: edge - 98,
              height: WaitingLetter.size.height,
              child: Entrance(order: 12, distance: 150, lean: .06, onLand: () => UiSounds.play(UiCue.cardLand, .8), child: WaitingLetter(text: pending ?? Rotulo.cartaNaMesa, onTap: onPlay)),
            )
          else if (leaf == null && pending != null)
            Positioned(left: core.left + 128, width: 744, top: edge - 92, height: 168, child: Entrance(order: 13, distance: 70, lean: .05, child: _Note(pending!, onPaper))),
          if (leaf case final day?)
            () {
              final rise = (edge - h / 2 - .0905 * art).clamp(116.0, 200.0);
              return Positioned(
                left: core.left + 12,
                width: letter ? _Today.block : _Today.wide,
                top: edge - rise,
                height: rise + _Today.under,
                child: Entrance(
                  order: letter ? 14 : 12,
                  distance: 150,
                  lean: .05,
                  onLand: () => UiSounds.play(UiCue.cardLand, .8),
                  child: _Today(day: day, torn: torn, says: pending, named: ofLeaf || pending == null, card: !letter, wait: leafIn, rise: rise, art: leafArt, onTap: onLeaf, onPaper: onPaper),
                ),
              );
            }(),
          Positioned(
            // It makes room for the calendar, so that a low screen shows the whole of its day.
            left: core.left + (leaf == null ? 170 : 204),
            width: leaf == null ? 660 : 612,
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

/// A torn strip held by the plate on top of it. What it says may lead somewhere.
class _Note extends StatelessWidget {
  final String text;
  final VoidCallback? onPaper;
  const _Note(this.text, this.onPaper);

  @override
  Widget build(BuildContext context) {
    final strip = Transform.rotate(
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
    return onPaper == null ? strip : Pressable(onTap: onPaper, label: _toDrawer(text), builder: (context, sink) => Transform.translate(offset: Offset(0, 5 * sink), child: strip));
  }
}

String _toDrawer(String says) => '${Rotulo.gaveta}. $says';

/// The calendar of the bar, held by the plate: the block with the leaf of today, or tomorrow's
/// once that one is [torn], and the [card] it is stapled to, with what the table has to say. The
/// upper [rise] units of it are above the edge of the table. The plate only has the right side
/// of the block under it: the month and the moon are to be seen next to it. A letter has a
/// line of its own, and takes the place of the card. With so many matches to [wait], it is not
/// to be torn yet.
///
/// The card is [named] after the leaf only when that is what the table talks about. When it is
/// the paper in the drawer, a pencil lies on it, and it leads there.
class _Today extends StatelessWidget {
  static const wide = 918.0, block = 212.0, under = 164.0;
  final Day day;
  final DayMark? torn;
  final String? says;
  final bool named, card;
  final int? wait;
  final double rise;
  final LeafArt? art;
  final VoidCallback? onTap, onPaper;
  const _Today({required this.day, required this.torn, required this.says, required this.named, required this.card, required this.wait, required this.rise, required this.art, required this.onTap, required this.onPaper});

  /// Where the card comes out from behind the block.
  static const _from = 160.0;

  /// Of the card, how much is above the edge; what can be touched begins a little higher.
  static const _card = 100.0, _air = 14.0;

  @override
  Widget build(BuildContext context) {
    final pad = LeafPad(day: day, torn: torn, wait: wait, art: art, onTap: onTap);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (card)
          Positioned(
            left: _from,
            right: 0,
            top: rise - _card - _air,
            height: _air + _card + 120,
            child: Pressable(
              onTap: onPaper ?? onTap,
              label: onPaper != null
                  ? _toDrawer(says!)
                  : '${switch ((wait, torn)) {
                      (final n?, _) => Rotulo.folhinhaLacrada(n),
                      (_, final mark?) => Rotulo.folhaFalada(day, mark),
                      _ => '${Rotulo.descidaDoDia} ${day.day}.',
                    }} ${says ?? ''}'.trim(),
              builder: (context, sink) => Transform.translate(
                offset: Offset(0, 5 * sink),
                child: Transform.rotate(
                  angle: -.016,
                  child: Padding(
                    padding: const EdgeInsets.only(top: _air),
                    child: Baked(bakeKey: ('today', day, torn != null, says, named, onPaper == null ? null : (LetterArt.pencil,)), bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52), paint: _paint),
                  ),
                ),
              ),
            ),
          ),
        // It hangs loose from its rivet, and the draught knows.
        Positioned(
          left: 0,
          top: 0,
          width: block,
          height: block * LeafPad.tall,
          child: ExcludeSemantics(
            excluding: card && onPaper == null,
            child: SweepClock(
              every: const Duration(milliseconds: 5100),
              builder: (context, draft) => AnimatedBuilder(
                animation: draft,
                child: pad,
                builder: (context, pad) {
                  final t = math.max(0.0, draft.value);
                  return Transform.rotate(alignment: const Alignment(0, -.87), angle: .02 + .03 * math.sin(t * 4 * math.pi) * (1 - t), child: pad);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _paint(Canvas c, Size s) {
    paintPaper(c, Offset.zero & s, seed: 71, age: .8, thickness: 4);
    // All of it above the plate, as far as the lines let it breathe.
    const left = block + 26 - _from, high = _card + 22;
    if (!named) {
      final pencil = onPaper != null, room = s.width - left - (pencil ? 244 : 28);
      final line = Label(says!, Face.body(40, weight: 680, height: 1.08), maxWidth: room, maxHeight: 92, maxLines: 2);
      line.paint(c, Offset(left, (high - line.height) / 2 + 2), Craft.letterpress);
      if (!pencil) return;
      c
        ..save()
        ..translate(s.width - 228, 78)
        ..rotate(-.17);
      paintPencil(c);
      c.restore();
      return;
    }
    final room = s.width - left - 28;
    final name = Label((torn == null ? '${Rotulo.descidaDoDia} ${day.day}' : Rotulo.amanhaOutra).toUpperCase(), Face.body(says == null ? 54 : 42, weight: 900, height: 1), maxWidth: room);
    final line = says == null ? null : Label(says!, Face.body(36, weight: 660, height: 1.06), maxWidth: room, maxHeight: 80, maxLines: 2);
    final cap = .7 * name.cap, gap = line == null ? 0.0 : 10.0, top = math.max(9.0, (high - cap - gap - (line?.height ?? 0)) / 2);
    name.paint(c, Offset(left, top - .08 * name.cap), Craft.letterpress, color: const Color(0xFF9C1814));
    line?.paint(c, Offset(left, top + cap + gap), Craft.letterpress);
  }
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
