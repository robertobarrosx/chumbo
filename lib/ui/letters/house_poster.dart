import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/modos.dart';
import '../../content/rotulos.dart';
import '../../game/rules.dart';
import '../bakery.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../mode_emblems.dart';
import '../screens/mode_screen.dart' show BillPlan;
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'envelope.dart';
import 'figures.dart';
import 'hush_sign.dart';
import 'owed_strip.dart' show paintTack;

/// The sixth bill, "A Casa Joga": black paper, brass and blue fire, on the same
/// lines as the other five. Where they have an ornament under the name it has its
/// rule, on a sign screwed over the frame. `ModePoster(GameMode.house)` shows it.
/// With a [band] round it, that takes the place of the rules. Bake-time only.
void paintHousePoster(Canvas c, Size s, {double foot = 0, String? band}) {
  const mode = GameMode.house, ivory = Color(0xFFF1E3C2), blue = Color(0xFF2B7BE0);
  final t = mode.texto, r = Offset.zero & s, plan = BillPlan(s, foot: foot), sheet = sheetPath(r, 300 + mode.index, wear: 2.2);
  paintShadow(c, sheet, lift: 24);
  c.saveLayer(r.inflate(8), Paint());
  paintPaper(c, r, seed: 210 + mode.index, age: .5, thickness: 4, outline: sheet, shadow: false, foldsY: const [.5]);
  c
    ..save()
    ..clipPath(sheet)
    ..drawRect(r.inflate(8), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFF272A35))
    ..restore()
    ..restore();

  final frame = RRect.fromRectAndRadius(r.deflate(26), const Radius.circular(12)), field = frame.deflate(12), art = plan.art;
  // On a low picture the slip of the corner goes up, and the fire leaves it room.
  final roomy = ((s.height - foot - 1000) / 330).clamp(0.0, 1.0), big = math.min(art.height * .455, 262.0), low = big < 150, at = Offset(s.width / 2 - (low ? 46 : 0), art.center.dy - 2);

  // The room it burns in.
  c.save();
  c.clipRRect(field.deflate(2));
  final rays = Path();
  const n = 18;
  for (var i = 0; i < n; i++) {
    final a = (i + .25) * 2 * math.pi / n, b = (i + .75) * 2 * math.pi / n;
    rays.addPolygon([at, at + Offset(math.cos(a), math.sin(a)) * 900, at + Offset(math.cos(b), math.sin(b)) * 900], true);
  }
  c.clipRect(Rect.fromLTRB(0, 0, s.width, art.bottom + 6));
  c.drawPath(
    rays,
    Paint()..shader = ui.Gradient.radial(at, big * 1.9, [blue.withValues(alpha: .5), blue.withValues(alpha: .2), blue.withValues(alpha: 0)], const [0, .5, 1]),
  );
  c.drawRect(r, Paint()
    ..blendMode = BlendMode.plus
    ..shader = ui.Gradient.radial(at.translate(0, -big * .2), big * 1.45, [const Color(0xFF1E5AB4).withValues(alpha: .62), const Color(0xFF102A5C).withValues(alpha: .3), const Color(0x00000000)], const [0, .5, 1]));
  c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .3, sx: .9));
  c.restore();

  // Brass foil: the frame and its corners.
  final leaf = Path()..fillType = PathFillType.evenOdd;
  void line(RRect rr, double w) => leaf
    ..addRRect(rr.inflate(w / 2))
    ..addRRect(rr.deflate(w / 2));
  line(frame, 7);
  line(field, 2.4);
  gild(c, r, (cv, p) => cv.drawPath(leaf, p), size: 34, across: true);

  // The hook, out of a solid blue band.
  final strip = Rect.fromLTRB(field.left + 9, field.top + 9, field.right - 9, field.top + 104);
  c.drawRect(strip.inflate(1.5), Paint()..color = const Color(0xFF05080F));
  work(c, strip, (cv, p) => cv.drawRect(strip, p), Craft.letterpress, color: modeColor(mode), size: 60);
  final hook = Label(t.gancho, Face.body(43, weight: 760, italic: true), maxWidth: strip.width - 44);
  hook.stampAt(Offset(strip.center.dx - hook.width / 2, strip.center.dy - hook.height / 2))(c, Paint()..color = const Color(0xFFF8EBCB));

  paintHouseFire(c, at, big);

  // Pale words, a hair of dark around them to sit in the paper.
  void pale(Label l, Offset at, [Color color = ivory]) {
    l.stampAt(at.translate(0, 2))(c, Paint()..color = const Color(0xE6000000));
    l.stampAt(at)(c, Paint()..color = color);
  }

  final name = Label(t.nome, Face.title(plan.name), maxWidth: 640), nameAt = Offset((s.width - name.width) / 2, plan.nameMiddle - name.capMiddle);
  gild(c, nameAt & name.size, name.stampAt(nameAt), size: name.cap);
  // Right under the tail of the name; the words have what is left above the wax.
  final sign = Rect.fromLTWH((s.width - 712) / 2, plan.rule - 5 + 9 * roomy, 712, 86), under = sign.bottom + 14 + 12 * roomy;
  if (band == null) {
    HushSign.paint(c, sign, lift: 12);
    final say = Label(t.descricao.replaceFirst(HushSign.text, '').trim(), Face.body(39, weight: 620, height: 1.22), maxWidth: 628, maxHeight: plan.words.bottom + 4 - under, maxLines: 3, align: TextAlign.center);
    pale(say, Offset((s.width - say.width) / 2, under + (plan.words.bottom + 4 - under - say.height) * .35));
  }

  final seal = plan.seal, time = Label(t.duracao, Face.body(39, weight: 780), maxWidth: 300), clock = Rect.fromCenter(center: Offset(field.left + 58, seal.dy), width: 60, height: 60);
  gild(c, clock, glyphStamp(Glyph.clock, clock), size: 36);
  pale(time, Offset(field.left + 104, seal.dy - time.height / 2));
  if (t.seloFrente) paintFaceStamp(c, Offset(field.right - 128, low ? art.top + 58 : art.bottom - 52));
  paintWax(c, seal, BillPlan.wax, seed: 30 + mode.index, wax: modeColor(mode));
  const k = BillPlan.wax * .6 / 100;
  final die = modeArt(mode).whole.transform((Matrix4.translationValues(seal.dx, seal.dy, 0)..scaleByDouble(k, k, 1, 1)).storage);
  work(c, Rect.fromCircle(center: seal, radius: 60), (cv, p) => cv.drawPath(die, p), Craft.embossed, color: Color.lerp(modeColor(mode), const Color(0xFFFFFFFF), .14), size: 40);
  if (band != null) _band(c, s, (sign.top + plan.words.bottom) / 2, band);
}

/// A strip of kraft round the whole bill, with its middle at [y], shut with the wax of the
/// letters: one of them takes it off. [line] says when.
void _band(Canvas c, Size s, double y, String line) {
  final r = Rect.fromCenter(center: Offset.zero, width: s.width + 10, height: 190), sheet = sheetPath(r, 322, wear: 1.4);
  c.save();
  c.translate(s.width / 2, y);
  c.rotate(-.04);
  paintShadow(c, sheet, lift: 15);
  c.saveLayer(r.inflate(8), Paint());
  paintPaper(c, r, seed: 78, age: .9, thickness: 3, outline: sheet, shadow: false);
  c
    ..save()
    ..clipPath(sheet)
    ..drawRect(r.inflate(8), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFFDCBF97))
    // It goes on behind the bill.
    ..drawRect(r.inflate(8), Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, const [Color(0xA6140800), Color(0x00140800), Color(0x00140800), Color(0xA6140800)], const [0, .035, .965, 1]))
    ..restore()
    ..restore();
  const wax = 86.0;
  final at = Offset(r.left + 134, 0), words = Label(line, Face.title(78), maxWidth: 470, maxHeight: 156, maxLines: 2, align: TextAlign.center);
  drawLetterSeal(c, at, wax, LetterArt.seal);
  // Kraft drinks the ink: it takes a second hand.
  final middle = (at.dx + wax + r.right - 30) / 2;
  for (var i = 0; i < 2; i++) {
    words.paint(c, Offset(middle - words.width / 2, -words.height / 2), Craft.letterpress);
  }
  c.restore();
}

/// "Melhor frente a frente", a slip stamped on the corner of a picture.
void paintFaceStamp(Canvas c, Offset at) {
  final l = Label(Rotulo.melhorFrente, Face.body(35, weight: 820, height: 1.06), maxWidth: 236, maxHeight: 84, maxLines: 2, align: TextAlign.center), box = Rect.fromCenter(center: Offset.zero, width: l.width + 40, height: l.height + 26);
  final slip = RRect.fromRectAndRadius(box, const Radius.circular(8));
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(-.1);
  c.drawRRect(slip, Paint()..color = const Color(0xF2E9D3A2));
  work(c, box, (cv, p) {
    l.stampAt(Offset(-l.width / 2, -l.height / 2))(cv, p);
    cv.drawRRect(
      slip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = p.color
        ..maskFilter = p.maskFilter
        ..blendMode = p.blendMode,
    );
  }, Craft.rubber, color: Tone.redInk, size: 34);
  c.restore();
}

/// The same bill before the fifth letter. It hangs with its face to the wall by a string
/// on a nail, says nothing, and there is a seal on it. Whoever has met the house already, in
/// its question, finds out who that was: the bill has turned round, and a band on it says how
/// many matches there are left to [wait]. Touching it only makes it swing.
class ShutPoster extends StatefulWidget {
  final int? wait;

  /// `BillPlan.foot`.
  final double foot;
  const ShutPoster({super.key, this.wait, this.foot = 0});

  @override
  State<ShutPoster> createState() => _ShutPosterState();
}

class _ShutPosterState extends State<ShutPoster> with SingleTickerProviderStateMixin {
  late final _swing = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700), value: 1);

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  static const _nail = Offset(380, 34), _hang = 122.0;
  static const _bleed = EdgeInsets.fromLTRB(56, 28, 56, 84);

  String? get _band => switch (widget.wait) {
    null => null,
    0 => Rotulo.abreNaProxima,
    final n => Rotulo.faltamPartidas(n),
  };

  @override
  Widget build(BuildContext context) => Semantics(
    label: _band == null ? Rotulo.cartazVirado : '${GameMode.house.texto.nome}. $_band.',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        UiSounds.play(UiCue.blocked, .6);
        _swing.forward(from: 0);
      },
      child: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _swing,
          builder: (context, child) {
            final t = _swing.value;
            return Transform.rotate(angle: .03 * math.sin(t * math.pi * 5) * (1 - t) * (1 - t), origin: _nail - box.biggest.center(Offset.zero), child: child);
          },
          child: switch (_band) {
            null => Baked(bakeKey: ('turned poster', LetterArt.seal), bleed: _bleed, paint: _paint, child: const SizedBox.expand()),
            final line => Baked(bakeKey: ('poster', GameMode.house, widget.foot, line, LetterArt.seal), bleed: _bleed, paint: (c, s) => paintHousePoster(c, s, foot: widget.foot, band: line), child: const SizedBox.expand()),
          },
        ),
      ),
    ),
  );

  static void _paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(8, _hang, s.width - 8, s.height - 6), sheet = sheetPath(r, 311, wear: 2.6);
    paintShadow(c, sheet, lift: 26);
    c.saveLayer(r.inflate(8), Paint());
    paintPaper(c, r, seed: 77, age: 1.25, thickness: 4, outline: sheet, shadow: false, foldsY: const [.5]);
    c.save();
    c.clipPath(sheet);
    // The paper is thin: what is printed on the other side darkens it a little,
    // the wrong way round.
    final frame = RRect.fromRectAndRadius(r.deflate(30), const Radius.circular(12)), through = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(frame)
      ..addRRect(frame.deflate(7));
    final k = r.width * .27 / 100, ghost = modeArt(GameMode.house).whole.transform((Matrix4.translationValues(r.center.dx, r.center.dy, 0)..scaleByDouble(-k, k, 1, 1)).storage);
    final dull = Paint()
      ..blendMode = BlendMode.multiply
      ..color = const Color(0x2B3A3A48)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    c
      ..drawPath(through, dull)
      ..drawPath(ghost, dull)
      ..drawRect(r.inflate(8), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFFC4AE92));
    // Two strips of gummed paper hold the string.
    for (final x in const [168.0, 592.0]) {
      final slip = Rect.fromCenter(center: Offset(x, r.top + 58), width: 108, height: 52);
      c.save();
      c.translate(slip.center.dx, slip.center.dy);
      c.rotate(x < 380 ? -.12 : .1);
      c.translate(-slip.center.dx, -slip.center.dy);
      paintShadow(c, Path()..addRect(slip), lift: 3);
      paintPaper(c, slip, seed: x.round(), age: .4, thickness: 1.4, shadow: false);
      c.restore();
    }
    c.restore();
    c.restore();

    // The string, from one strip over the nail to the other.
    for (final x in const [168.0, 592.0]) {
      paintTwine(c, _nail.translate(x < 380 ? -7 : 7, 2), Offset(x, r.top + 46));
    }
    paintShadow(c, Path()..addOval(Rect.fromCircle(center: _nail, radius: 13)), lift: 9);
    paintTack(c, _nail, 15, seed: 9);
    drawLetterSeal(c, Offset(s.width / 2, r.center.dy), 132, LetterArt.seal);
  }
}
