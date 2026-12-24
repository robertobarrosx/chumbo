import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/itens.dart';
import '../../content/rotulos.dart';
import '../../game/rules.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../deck.dart';
import '../grit.dart';
import '../hold.dart' show PadTone;
import '../hud/item_card.dart';
import '../hud/moon_pads.dart';
import '../icons.dart';
import '../lettering.dart';
import '../mode_emblems.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../shells.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'shared.dart';

/// Six plates and an index of the items, on the same stock as the posters.
/// The figures use the real pieces of the table wherever there is one.
class HowToScreen extends StatefulWidget {
  final VoidCallback onBack;

  /// Renders of the items, 1:1; initials stand in for them when null.
  final ui.Image Function(Item item)? sprite;
  const HowToScreen({super.key, required this.onBack, this.sprite});

  @override
  State<HowToScreen> createState() => _HowToScreenState();
}

class _HowToScreenState extends State<HowToScreen> {
  int _at = 0;

  void _go(int i) => setState(() => _at = i);

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final top = core.safe.top + 30, under = top + ScreenHead.height + 26, belt = core.height - core.safe.bottom - 40 - 60 * core.tall - Belt.height, count = comoJogar.length + 1;
      final h = math.min(1420.0, belt - 44 - under), at = under + (belt - 44 - under - h) * .5;
      return Stack(
        children: [
          Positioned(left: core.left, width: 1000, top: top, child: ScreenHead(title: Rotulo.comoJogar, onBack: widget.onBack)),
          Positioned(
            left: 0,
            right: 0,
            top: at,
            height: h,
            child: Entrance(
              distance: 260,
              child: Deck(count: count, index: _at, card: Size(760, h), onIndex: _go, builder: (context, i) => i < comoJogar.length ? _Page(i, widget.sprite) : _Index(widget.sprite)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: belt,
            child: Entrance(order: 3, child: Center(child: Belt(count: count, index: _at, onIndex: _go, step: 88))),
          ),
        ],
      );
    },
  );
}

void _sheet(Canvas c, Size s, int seed, {bool fans = true}) {
  final r = Offset.zero & s, sheet = sheetPath(r, 400 + seed, wear: 2.2);
  paintShadow(c, sheet, lift: 24);
  paintPaper(c, r, seed: 260 + seed, age: .78, thickness: 4, outline: sheet, shadow: false, foldsY: const [.5]);
  work(c, r, (cv, p) {
    for (final (inset, w) in [(26.0, 7.0), (38.0, 2.0)]) {
      cv.drawRRect(
        RRect.fromRectAndRadius(r.deflate(inset), const Radius.circular(12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = p.color
          ..maskFilter = p.maskFilter
          ..blendMode = p.blendMode,
      );
    }
  }, Craft.letterpress, size: 40);
  if (!fans) return;
  final corners = cornerFans(r.deflate(50), 66);
  work(c, r, (cv, p) => cv.drawPath(corners, p), Craft.letterpress, color: Tone.redInk, size: 34);
}

class _Page extends StatelessWidget {
  final int i;
  final ui.Image Function(Item item)? sprite;
  const _Page(this.i, this.sprite);

  @override
  Widget build(BuildContext context) {
    final card = comoJogar[i];
    return Semantics(
      label: '${card.titulo}. ${card.corpo}',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          // The figure lives above, the words below.
          final cut = box.maxHeight * .585, mid = Offset(380, 66 + (cut - 66) / 2);
          Widget piece(Offset at, Size size, double k, Widget child) => Positioned.fromRect(
            rect: Rect.fromCenter(center: at, width: size.width, height: size.height),
            child: IgnorePointer(child: Transform.scale(scale: k, child: child)),
          );
          return Baked(
            bakeKey: ('howto', i, sprite != null),
            bleed: const EdgeInsets.fromLTRB(56, 28, 56, 84),
            paint: (c, s) {
              _sheet(c, s, i);
              _figure(c, mid, cut);
              final title = Label(card.titulo, Face.title(92), maxWidth: 630), y = cut + 58;
              title.paint(c, title.centredOn(Offset(380, y)), Craft.letterpress, color: Tone.redInk);
              final rule = rulePath(Offset(380, y + 72), 460);
              work(c, Rect.fromLTWH(130, y + 58, 500, 28), (cv, p) => cv.drawPath(rule, p), Craft.letterpress, size: 30);
              final room = s.height - 70 - (y + 104), say = Label(card.corpo, Face.body(46, weight: 620, height: 1.24), maxWidth: 620, maxHeight: room, maxLines: 6, align: TextAlign.center);
              say.paint(c, Offset(380 - say.width / 2, y + 104 + (room - say.height) * .36), Craft.letterpress);
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (i == 2)
                  piece(
                    Offset(380, cut - 138),
                    MoonPads.size,
                    .9,
                    MoonPads(
                      left: const Choice('NO RIVAL', 'A vez passa', PadTone.wax, arrow: MoonArrow.up),
                      right: const Choice('EM VOCÊ', 'Vazio: jogue de novo', PadTone.lead, arrow: MoonArrow.down),
                      progress: .62,
                      holding: 0,
                      onStart: (_) {},
                      onCancel: () {},
                    ),
                  ),
                if (i == 3)
                  // Laid on the page, over its frame.
                  piece(
                    Offset(380, cut - 134),
                    ItemCard.size,
                    .8,
                    Transform.rotate(
                      angle: -.026,
                      child: ItemCard(name: Item.drink.texto.nome, effect: Item.drink.texto.efeito, flavour: '', onUse: () {}),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _print(Canvas c, Rect area, Stamp stamp, {Color? ink, double size = 60}) => work(c, area, stamp, Craft.letterpress, color: ink, size: size);

  /// Pale rays that every figure stands on.
  void _rays(Canvas c, Offset at, double from, double to) {
    final p = Path();
    const n = 36;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n, d = Offset(math.cos(a), math.sin(a)), e = Offset(-d.dy, d.dx), end = i.isEven ? to : from + (to - from) * .62;
      p.addPolygon([at + d * from + e * 3, at + d * end, at + d * from - e * 3], true);
    }
    _print(c, Rect.fromCircle(center: at, radius: to), (cv, q) => cv.drawPath(p, q), ink: Color.lerp(Tone.redInk, Tone.paper, .35), size: 34);
  }

  void _figure(Canvas c, Offset at, double cut) {
    switch (i) {
      case 0:
        _phone(c, at);
      case 1:
        for (final (live, x, word) in [(true, -140.0, Rotulo.cheio), (false, 140.0, Rotulo.vazio)]) {
          final h = math.min(430.0, cut - 240), r = Rect.fromCenter(center: at.translate(x, -34), width: h * .42, height: h);
          paintShell(c, r, live: live);
          final l = Label(word, Face.title(72), maxWidth: 260);
          l.paint(c, l.centredOn(Offset(at.dx + x, r.bottom + 64)), Craft.letterpress, color: shellInk(live));
        }
      case 2:
        final top = Offset(at.dx, 66 + (cut - 270 - 66) / 2 + 8), r = math.min(196.0, (cut - 270 - 66) * .47), art = modeArt(GameMode.classic);
        final place = (Matrix4.translationValues(top.dx, top.dy, 0)..scaleByDouble(r / 100, r / 100, 1, 1)).storage, area = Rect.fromCircle(center: top, radius: r * 1.2);
        final accent = art.accent.transform(place), ink = art.ink.transform(place);
        _print(c, area, (cv, p) => cv.drawPath(accent, p), ink: Tone.redInk);
        _print(c, area, (cv, p) => cv.drawPath(ink, p));
      case 3:
        // The one on the card, a friend of it, and the three for two people.
        final y = 66 + (cut - 256 - 66) / 2 + 10, two = cut > 640;
        if (two) _items(c, const [Item.drink, Item.magnifier], Offset(at.dx, y - 112), 206, 236);
        _items(c, const [Item.sticks, Item.rope, Item.blindfold], Offset(at.dx, two ? y + 82 : y), 222, 214);
      case 4:
        _rays(c, at.translate(0, 74), 156, 236);
        paintGlyph(c, Glyph.eye, Rect.fromCenter(center: at.translate(0, 74), width: 286, height: 286), Craft.letterpress, color: Tone.redInk);
        // Two hands meet above it like a roof.
        for (final side in const [-1.0, 1.0]) {
          c.save();
          c.translate(at.dx + side * 142, at.dy - 116);
          c.scale(-side, 1);
          c.rotate(1.02);
          paintGlyph(c, Glyph.hand, const Rect.fromLTWH(-140, -140, 280, 280), Craft.letterpress);
          c.restore();
        }
      case 5:
        c.drawCircle(
          at.translate(0, -40),
          300,
          Paint()..shader = ui.Gradient.radial(at.translate(0, -90), 290, const [Color(0x8CFFB04A), Color(0x00FFB04A)]),
        );
        _rays(c, at.translate(0, -96), 150, 224);
        for (final (x, k) in const [(-206.0, 196.0), (206.0, 196.0)]) {
          paintGlyph(c, Glyph.candleOut, Rect.fromCenter(center: at.translate(x, 104), width: k, height: k), Craft.letterpress);
        }
        paintGlyph(c, Glyph.candle, Rect.fromCenter(center: at.translate(0, 28), width: 330, height: 330), Craft.letterpress, color: Tone.redInk);
    }
  }

  void _items(Canvas c, List<Item> items, Offset at, double size, double step) {
    for (final (k, item) in items.indexed) {
      _item(c, item, sprite, Rect.fromCenter(center: at.translate((k - (items.length - 1) / 2) * step, k == 1 ? -14 : 10), width: size, height: size));
    }
  }

  /// The phone flat on the table, a person at each end.
  void _phone(Canvas c, Offset at) {
    for (final (side, ink) in const [(1.0, Tone.redInk), (-1.0, Tone.ink)]) {
      final body = Path()
        ..addOval(Rect.fromCircle(center: at.translate(0, side * 262), radius: 38))
        ..moveTo(at.dx - 178, at.dy + side * 150)
        ..quadraticBezierTo(at.dx - 150, at.dy + side * 214, at.dx, at.dy + side * 214)
        ..quadraticBezierTo(at.dx + 150, at.dy + side * 214, at.dx + 178, at.dy + side * 150)
        ..quadraticBezierTo(at.dx + 142, at.dy + side * 92, at.dx + 118, at.dy + side * 74)
        ..lineTo(at.dx + 104, at.dy + side * 98)
        ..quadraticBezierTo(at.dx + 124, at.dy + side * 124, at.dx + 128, at.dy + side * 150)
        ..lineTo(at.dx - 128, at.dy + side * 150)
        ..quadraticBezierTo(at.dx - 124, at.dy + side * 124, at.dx - 104, at.dy + side * 98)
        ..lineTo(at.dx - 118, at.dy + side * 74)
        ..quadraticBezierTo(at.dx - 142, at.dy + side * 92, at.dx - 178, at.dy + side * 150)
        ..close();
      _print(c, body.getBounds(), (cv, p) => cv.drawPath(body, p), ink: ink);
    }
    final r = Rect.fromCenter(center: at, width: 172, height: 336), phone = RRect.fromRectAndRadius(r, const Radius.circular(24));
    paintShadow(c, Path()..addRRect(phone), lift: 13);
    c.drawRRect(phone, Paint()..color = const Color(0xFF15100D));
    c.drawRRect(phone.deflate(1.5), Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF8A6A3C));
    final glass = RRect.fromRectAndRadius(r.deflate(10), const Radius.circular(15));
    c.save();
    c.clipRRect(glass);
    c.drawRRect(glass, Paint()..color = const Color(0xFF5A2A12));
    c.drawRect(r, grit(Grit.figure, BlendMode.overlay, .9, sx: .5, sy: .2, turn: math.pi / 2));
    for (final s in const [1.0, -1.0]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, s * 104), width: 138, height: 44), const Radius.circular(4)), Paint()..color = const Color(0xFF123A30));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, s * 104), width: 138, height: 44), const Radius.circular(4)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = const Color(0xFFD9A040));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, s * 148), width: 128, height: 15), const Radius.circular(4)), Paint()..color = const Color(0xFFE0AE50));
    }
    c.drawCircle(at, 66, Paint()..color = const Color(0xFFE0AE50));
    c.drawCircle(at, 57, Paint()..color = const Color(0xFF8E1814));
    final gun = modeArt(GameMode.classic).ink.transform((Matrix4.translationValues(at.dx, at.dy, 0)..rotateZ(.38 + math.pi / 2)..scaleByDouble(.62, .62, 1, 1)).storage);
    c.drawPath(gun.shift(const Offset(0, 3)), Paint()..color = const Color(0x99000000));
    c.drawPath(gun, Paint()..color = const Color(0xFF1B1613));
    c.restore();
    c.drawPath(
      Path()..addPolygon([r.topLeft + const Offset(14, 12), r.topLeft + const Offset(74, 12), r.topLeft + const Offset(12, 190)], true),
      Paint()..color = const Color(0x1FFFFFFF),
    );
  }
}

void _item(Canvas c, Item item, ui.Image Function(Item item)? sprite, Rect r) {
  if (sprite == null) {
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(r.deflate(r.width * .1))
      ..addOval(r.deflate(r.width * .14));
    work(c, r, (cv, p) => cv.drawPath(ring, p), Craft.letterpress, color: Tone.redInk, size: 34);
    final l = Label(item.texto.nome[0], Face.title(r.width * .56));
    l.paint(c, l.centredOn(r.center), Craft.letterpress);
    return;
  }
  final image = sprite(item);
  void draw(Rect to, Paint p) => c.drawImageRect(image, Offset.zero & Size(image.width.toDouble(), image.height.toDouble()), to, p..filterQuality = FilterQuality.medium);
  // Its shadow on the paper, then the thing itself.
  draw(
    r.shift(Offset(0, r.width * .05)),
    Paint()
      ..colorFilter = const ColorFilter.mode(Color(0x8C1A0A02), BlendMode.srcIn)
      ..imageFilter = ui.ImageFilter.blur(sigmaX: r.width * .03, sigmaY: r.width * .03),
  );
  draw(r, Paint());
}

/// Everything that can fall on a tray, with what it does.
class _Index extends StatelessWidget {
  final ui.Image Function(Item item)? sprite;
  const _Index(this.sprite);

  @override
  Widget build(BuildContext context) => Semantics(
    label: [for (final i in Item.values) '${i.texto.nome}: ${i.texto.efeito}'].join(' '),
    child: Baked(
      bakeKey: ('howto-items', sprite != null),
      bleed: const EdgeInsets.fromLTRB(56, 28, 56, 84),
      paint: (c, s) {
        _sheet(c, s, 9, fans: false);
        final title = Label(Rotulo.osNoveItens, Face.title(92), maxWidth: 600);
        title.paint(c, title.centredOn(Offset(s.width / 2, 106)), Craft.letterpress, color: Tone.redInk);
        const top = 172.0, left = 186.0;
        final row = (s.height - top - 62) / Item.values.length, icon = math.min(row + 8, 132.0);
        for (final (k, item) in Item.values.indexed) {
          final y = top + row * (k + .5), t = item.texto;
          _item(c, item, sprite, Rect.fromCenter(center: Offset(112, y), width: icon, height: icon));
          final name = Label(t.nome, Face.title(47), maxWidth: 480), what = Label(t.efeito, Face.body(34.5, weight: 640, height: 1.08), maxWidth: 520, maxHeight: 76, maxLines: 2);
          final high = name.cap * .74 + 9 + what.height, from = y - high / 2;
          name.paint(c, Offset(left, from + name.cap * .37 - name.capMiddle), Craft.letterpress);
          what.paint(c, Offset(left, from + name.cap * .74 + 9), Craft.letterpress, color: Tone.inkSoft);
          if (k > 0) c.drawLine(Offset(left, y - row / 2), Offset(left + 520, y - row / 2), Paint()..strokeWidth = 1.6..color = const Color(0x40241209));
        }
      },
    ),
  );
}
