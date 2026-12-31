import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../content/roteiro.dart';
import '../game/cellar.dart';
import '../game/day.dart';
import '../ui/leaf.dart';
import '../ui/lettering.dart';
import '../ui/surfaces.dart';
import '../ui/theme.dart';
import 'assets.dart';
import 'in_the_sun.dart';
import 'layout.dart';
import 'mood.dart';
import 'stage.dart';
import 'stage_painter.dart';

/// What goes to somebody who was not there (`docs/FOLHINHA.md`): a photograph of the table,
/// taken after those two had got up from it. The leaf they tore off lies on the leather, with
/// the gun on top so that it stays there, and over it burns a flame for each step they beat.
/// Nobody's name is on it.
///
/// It is painted by whatever paints the table, by the same light, and never shown in here.
abstract final class Postcard {
  static const size = Size(1080, 1350);

  /// Pixels of it for each unit of the table, and where the middle of the ring is.
  static const _k = 1.08, _ring = Offset(540, 748);

  /// How wide the leaf is, in units of the table.
  static const _wide = 540.0;

  /// How many of its rows are fetched at a time.
  static const _strip = 135;

  /// All the dots of it, row after row, four bytes to each. They are fetched a strip at a
  /// time: once it has handed over all six megabytes together, a virtual phone takes four
  /// times as long to draw anything, for as long as the game is open.
  static Future<Uint8List?> dots(GameAssets a, DayMark leaf) async {
    final image = await take(a, leaf), all = BytesBuilder(copy: false);
    try {
      for (var y = 0; y < image.height; y += _strip) {
        final it = ui.PictureRecorder();
        Canvas(it).drawImage(image, Offset(0, -y.toDouble()), Paint());
        final picture = it.endRecording(), strip = await picture.toImage(image.width, min(_strip, image.height - y));
        picture.dispose();
        final some = await strip.toByteData();
        strip.dispose();
        if (some == null) return null;
        all.add(some.buffer.asUint8List());
      }
      return all.takeBytes();
    } finally {
      image.dispose();
    }
  }

  static Future<ui.Image> take(GameAssets a, DayMark leaf) async {
    final s = _still(a, leaf);
    try {
      if (leaf.dawn) await a.holdDay(s);
      final it = ui.PictureRecorder(), c = Canvas(it, Offset.zero & size);
      final by = StagePainter(s, pixels: _k, under: (c, by) => _leaf(c, by, leaf));
      by.paint(c, size);
      _sign(c, s, leaf);
      final picture = it.endRecording();
      final image = await picture.toImage(size.width.round(), size.height.round());
      picture.dispose();
      return image;
    } finally {
      s.dispose();
    }
  }

  /// The table as it was found.
  static Stage _still(GameAssets a, DayMark leaf) {
    final s = Stage(a, rng: Random(leaf.day.number))
      ..mood = Mood.house
      ..zoom = _k / min(size.width / coreSize.width, size.height / coreSize.height)
      ..pan = (size.center(Offset.zero) - _ring) / _k
      ..time = 3.2;
    s.gun
      ..pos = tableCenter + const Offset(0, 268)
      ..angle = -.045;
    final steps = Cellar.values.length;
    for (var i = 0; i < steps; i++) {
      // Over the leaf, from the first step to the last.
      final way = (-158 + i * 136 / (steps - 1)) * pi / 180;
      s.cups.add(CupActor(tableCenter + Offset(cos(way), sin(way)) * 430, i * 2.7, angle: way, scale: .92)..power = i < leaf.steps ? 1.25 : 0);
    }
    if (leaf.dawn) {
      s
        ..dawn = 1
        ..slats = 1
        ..sun = 22
        ..lamp = 0
        ..gold = 1;
    }
    return s;
  }

  static void _leaf(Canvas c, StagePainter by, DayMark leaf) {
    if (!leaf.dawn) _gone(c, by.s.cups[leaf.steps]);
    const at = Offset(500, 1091), turn = -.045;
    final s = by.s, area = Rect.fromCenter(center: at, width: _wide * 1.3, height: _wide * 1.3);
    // By day the sun falls on it as it does on the wood; by night, what the lamp and the
    // flames leave of it.
    final day = s.dawn > 0;
    c.saveLayer(area, Paint()..colorFilter = day ? InTheSun.light(s) : null);
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn);
    paintTornLeaf(c, Rect.fromCenter(center: const Offset(0, -.15 * _wide), width: _wide, height: _wide * leafTall), leaf.day, art: s.assets.leaf, lift: 12);
    c.restore();
    c.drawRect(
      area,
      Paint()
        ..blendMode = BlendMode.modulate
        ..shader = day
            ? InTheSun.stripes(s.assets.blind(), s, coreSize)
            : ui.Gradient.radial(tableCenter + const Offset(-30, -90), 430, const [Color(0xFFFFFFFF), Color(0xFFDDE3F2), Color(0xFF8E9BC4)], const [0, .55, 1]),
    );
    c.restore();
  }

  /// The flame that went out on them has only just done so: its wick still glows, and in a
  /// picture the thread of its smoke stands still.
  static void _gone(Canvas c, CupActor k) {
    const long = 128.0, beads = 74;
    final out = Offset(sin(k.lean), -cos(k.lean)), side = Offset(-out.dy, out.dx);
    for (var i = 0; i < beads; i++) {
      final t = i / (beads - 1), r = 1.8 + 7.5 * pow(t, 1.3);
      c.drawCircle(
        k.pos + out * (6 + long * t) + side * (sin(t * 7.4 + k.seed) - sin(k.seed)) * 13 * t,
        r,
        Paint()
          ..color = Color.fromRGBO(186, 204, 246, .34 * pow(1 - t, 1.15) * min(1, t * 9))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, .55 * r),
      );
    }
    c.drawCircle(
      k.pos,
      22,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(k.pos, 22, const [Color(0xFFFFC070), Color(0xB0FF5A18), Color(0x30C02000), Color(0x00000000)], const [0, .2, .5, 1]),
    );
  }

  /// Whose table it is, and what there is to say of it.
  static void _sign(Canvas c, Stage s, DayMark leaf) {
    final logo = s.assets.image('logo'), day = s.dawn > 0;
    const top = Rect.fromLTWH(195, 14, 690, 690 * 434 / 1600);
    c.drawRect(const Rect.fromLTWH(0, 0, 1080, 300), Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 300), const [Color(0xE6060302), Color(0xA6060302), Color(0x00060302)], const [0, .5, 1]));
    c.drawImageRect(logo, Offset.zero & Size(logo.width.toDouble(), logo.height.toDouble()), top, Paint()..filterQuality = FilterQuality.medium);

    const plate = PlateShape(Rect.fromLTWH(40, 1148, 1000, 180), corner: 26);
    final area = plate.rect.inflate(40);
    c.saveLayer(area, Paint()..colorFilter = day ? InTheSun.light(s) : const ColorFilter.mode(Color(0xFFD6DAE8), BlendMode.modulate));
    paintShadow(c, plate.at(), lift: 16);
    paintMetal(c, plate, seed: 21, depth: 9, bevel: 8);
    void line(String text, TextStyle style, double y) {
      final l = Label(text, style, maxWidth: 890);
      l.paint(c, l.centredOn(Offset(540, y)), Craft.engraved);
    }

    line(placaDaFoto(leaf), Face.title(68, spacing: 2), 1196);
    line(Rotulo.oJogoNumaFrase, Face.body(35, weight: 700), 1254);
    line(Rotulo.endereco, Face.body(33, weight: 800), 1297);
    if (day) {
      c.transform(sceneMatrix(size, s).storage);
      c.drawRect(
        MatrixUtils.inverseTransformRect(sceneMatrix(size, s), area),
        Paint()
          ..blendMode = BlendMode.modulate
          ..shader = InTheSun.stripes(s.assets.blind(), s, coreSize),
      );
    }
    c.restore();
  }
}
