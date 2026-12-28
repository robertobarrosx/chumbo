import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:chumbo/ui/grit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared helpers for the preview shots and the widget tests of lib/ui.
const phone = Size(1220, 2712), short = Size(1080, 1920), tall = Size(1080, 2520);

/// Density for tests that touch, read and measure but never look: the layout
/// is the same to the last unit, the painting is a sixteenth of the work.
const coarse = .25;

bool _fonts = false;

Future<void> prepare(WidgetTester tester, {Size physical = phone, double dpr = 3, bool sharp = true}) async {
  tester.view.physicalSize = physical * (sharp ? 1 : coarse);
  tester.view.devicePixelRatio = dpr * (sharp ? 1 : coarse);
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    if (!_fonts) {
      _fonts = true;
      Future<ByteData> file(String name) async => ByteData.sublistView(await File('assets/fonts/$name').readAsBytes());
      await (FontLoader('NewRocker')..addFont(file('NewRocker-Regular.ttf'))).load();
      await (FontLoader('HomemadeApple')..addFont(file('HomemadeApple-Regular.ttf'))).load();
      await (FontLoader('Bitter')
            ..addFont(file('Bitter-Variable.ttf'))
            ..addFont(file('Bitter-Italic-Variable.ttf')))
          .load();
    }
    await Grit.load();
  });
}

/// The bare minimum an app provides around the game.
Widget host(Widget child, {double textScale = 1, EdgeInsets padding = EdgeInsets.zero, EdgeInsets keyboard = EdgeInsets.zero}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Builder(
    builder: (context) => MediaQuery(
      data: MediaQueryData.fromView(View.of(context)).copyWith(textScaler: TextScaler.linear(textScale), padding: padding, viewInsets: keyboard),
      child: Overlay.wrap(child: child),
    ),
  ),
);

final _frame = GlobalKey();

Future<void> show(WidgetTester tester, Widget child, {double textScale = 1, EdgeInsets padding = EdgeInsets.zero, EdgeInsets keyboard = EdgeInsets.zero}) =>
    tester.pumpWidget(RepaintBoundary(key: _frame, child: host(child, textScale: textScale, padding: padding, keyboard: keyboard)));

/// Writes what is on screen to build/ui_preview/[name].png at device pixels.
Future<void> snap(WidgetTester tester, String name) async {
  final box = _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await box.toImage(pixelRatio: tester.view.devicePixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final out = File('build/ui_preview/$name.png')..parent.createSync(recursive: true);
    out.writeAsBytesSync(Uint8List.sublistView(png!));
  });
}

/// The pixels on screen, to measure instead of trusting the colour tokens.
class Shot {
  final int width, height;
  final double ratio;
  final Uint8List rgba;
  Shot(this.width, this.height, this.ratio, this.rgba);

  static double _lin(int v) {
    final s = v / 255;
    return s <= .04045 ? s / 12.92 : math.pow((s + .055) / 1.055, 2.4).toDouble();
  }

  /// Relative luminance of one pixel, 0 to 1.
  double light(int x, int y) {
    final o = (y * width + x) * 4;
    return .2126 * _lin(rgba[o]) + .7152 * _lin(rgba[o + 1]) + .0722 * _lin(rgba[o + 2]);
  }

  /// The strongest channel of any pixel inside [r] (logical pixels), 0 to 255.
  int brightest(Rect r) {
    var top = 0;
    for (var y = math.max(0, (r.top * ratio).round()); y < math.min(height, (r.bottom * ratio).round()); y++) {
      for (var x = math.max(0, (r.left * ratio).round()); x < math.min(width, (r.right * ratio).round()); x++) {
        final o = (y * width + x) * 4;
        top = math.max(top, math.max(rgba[o], math.max(rgba[o + 1], rgba[o + 2])));
      }
    }
    return top;
  }

  /// WCAG contrast between the lettering and what is behind it inside [r]
  /// (logical pixels): the extreme 3% against the calm middle of the other
  /// side. [pale] letters are lighter than their ground. [glare] is how much of the
  /// room the glass adds to both.
  double contrast(Rect r, {bool pale = false, double glare = 0}) {
    final l = <double>[];
    for (var y = math.max(0, (r.top * ratio).round()); y < math.min(height, (r.bottom * ratio).round()); y++) {
      for (var x = math.max(0, (r.left * ratio).round()); x < math.min(width, (r.right * ratio).round()); x++) {
        final o = (y * width + x) * 4;
        l.add(.2126 * _lin(rgba[o]) + .7152 * _lin(rgba[o + 1]) + .0722 * _lin(rgba[o + 2]));
      }
    }
    if (l.isEmpty) return 0;
    l.sort();
    double mean(double a, double b) {
      final part = l.sublist((l.length * a).floor(), math.max((l.length * a).floor() + 1, (l.length * b).ceil()));
      return part.reduce((a, b) => a + b) / part.length;
    }

    final ink = pale ? mean(.97, 1) : mean(0, .03), ground = pale ? mean(.15, .55) : mean(.45, .85);
    return (math.max(ink, ground) + glare + .05) / (math.min(ink, ground) + glare + .05);
  }
}

Future<Shot> pixels(WidgetTester tester) async {
  final box = _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary, ratio = tester.view.devicePixelRatio;
  return (await tester.runAsync(() async {
    final image = await box.toImage(pixelRatio: ratio), raw = await image.toByteData();
    final shot = Shot(image.width, image.height, ratio, Uint8List.sublistView(raw!));
    image.dispose();
    return shot;
  }))!;
}

/// Where a widget, or a part of it in its own pixels, ends up on the screen.
Rect onScreen(RenderBox box, [Rect? part]) {
  final r = part ?? Offset.zero & box.size;
  return Rect.fromPoints(box.localToGlobal(r.topLeft), box.localToGlobal(r.bottomRight));
}

/// Advances past every entrance without waiting for endless idle loops.
Future<void> settle(WidgetTester tester, [int ms = 2600]) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Where drafts are kept, out of the repository. Without them the pieces are
/// still tested, only against a plain ground.
final _drafts = Platform.environment['CHUMBO_DRAFTS'] ?? 'build/keep/design';

ui.Image? _table, _gun;

/// The black cloth of the workshop, once [loadTable] found it.
ui.Image? clothSprite;

/// Spent shells, live and blank.
final spentSprites = <ui.Image?>[];
final _candles = <ui.Image?>[];

/// Loads a draft render of the real table and the gun, when this machine has
/// them, so HUD pieces are judged where they will live.
Future<void> loadTable(WidgetTester tester) => tester.runAsync(() async {
  Future<ui.Image?> read(String path) async {
    final f = File(path);
    if (!f.existsSync()) return null;
    final codec = await ui.instantiateImageCodec(await f.readAsBytes());
    return (await codec.getNextFrame()).image;
  }

  _table ??= await read('$_drafts/table_real.png');
  _gun ??= await read('assets/img/gun.webp');
  clothSprite ??= await read('assets/img/blind_cloth.webp');
  if (spentSprites.isEmpty) spentSprites.addAll([await read('assets/img/shell_live_spent.webp'), await read('assets/img/shell_blank_spent.webp')]);
  if (_candles.isEmpty) {
    for (final v in 'abc'.split('')) {
      _candles.addAll([await read('assets/img/candle_$v.webp'), await read('assets/img/candle_${v}_glow.webp')]);
    }
  }
});

/// The table in core coordinates (1000 x 2222), with HUD children placed from
/// each seat's own point of view.
class TableScene extends StatelessWidget {
  final List<Widget> mine, rival, shared;
  final double? gun;

  /// How many stand along each edge, where the game puts them.
  final int candles;

  /// Covers everything, seats included.
  final Widget? over;
  const TableScene({super.key, this.mine = const [], this.rival = const [], this.shared = const [], this.gun = 0, this.candles = 0, this.over});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF070302),
    child: FittedBox(
      child: SizedBox(
        width: 1000,
        height: 2222,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: CustomPaint(painter: _TablePainter(gun, candles))),
            ...shared,
            Positioned.fill(child: RotatedBox(quarterTurns: 2, child: Stack(clipBehavior: Clip.none, children: rival))),
            Positioned.fill(child: Stack(clipBehavior: Clip.none, children: mine)),
            ?over,
          ],
        ),
      ),
    ),
  );
}

class _TablePainter extends CustomPainter {
  final double? gun;
  final int candles;
  _TablePainter(this.gun, this.candles);
  @override
  void paint(Canvas c, Size s) {
    void image(ui.Image? i, Rect to) {
      if (i != null) c.drawImageRect(i, Offset.zero & Size(i.width.toDouble(), i.height.toDouble()), to, Paint()..filterQuality = FilterQuality.medium);
    }

    image(_table, const Rect.fromLTWH(-200, -189, 1400, 2600));
    for (final p in [0, 1]) {
      c.save();
      if (p == 1) {
        c.translate(1000, 2222);
        c.rotate(math.pi);
      }
      for (var i = 0; i < candles; i++) {
        final at = Rect.fromLTWH(500 + (i - (candles - 1) / 2) * 122 - 48, 2011 - 126, 96, 160), v = (i * 2 + p) % 3 * 2;
        image(_candles[v], at);
        image(_candles[v + 1], at);
      }
      c.restore();
    }
    final a = gun;
    if (a == null) return;
    c.save();
    c.translate(500, 1111);
    c.rotate(a);
    image(_gun, const Rect.fromLTWH(-420, -140, 840, 240));
    c.restore();
  }

  @override
  bool shouldRepaint(_TablePainter old) => old.gun != gun || old.candles != candles;
}

/// Shells where the gun drops them, in the corner beside the ring.
class SpentShells extends StatelessWidget {
  final int count;
  final bool right;
  const SpentShells(this.count, {super.key, this.right = false});

  @override
  Widget build(BuildContext context) => Positioned.fill(child: CustomPaint(painter: _SpentPainter(count, right)));
}

class _SpentPainter extends CustomPainter {
  final int count;
  final bool right;
  _SpentPainter(this.count, this.right);
  @override
  void paint(Canvas c, Size s) {
    final rnd = math.Random(4);
    for (var i = 0; i < count; i++) {
      final image = spentSprites.isEmpty ? null : spentSprites[i % 2], at = Offset((right ? 908 : 92) + (rnd.nextDouble() - .5) * 130, 1466 + (rnd.nextDouble() - .5) * 130);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(rnd.nextDouble() * math.pi * 2);
      if (image != null) c.drawImageRect(image, Offset.zero & Size(image.width.toDouble(), image.height.toDouble()), const Rect.fromLTWH(-58, -26, 116, 52), Paint()..filterQuality = FilterQuality.medium);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_SpentPainter old) => old.count != count || old.right != right;
}

ui.Image? _menu, _reading, heroLogo;

/// Loads drafts of the menu room (and of the logo) that this machine has.
Future<void> loadHero(WidgetTester tester) => tester.runAsync(() async {
  Future<ui.Image?> read(String name) async {
    final f = File('$_drafts/$name');
    if (!f.existsSync()) return null;
    final codec = await ui.instantiateImageCodec(await f.readAsBytes());
    return (await codec.getNextFrame()).image;
  }

  _menu ??= await read('hero_menu.png');
  _reading ??= await read('hero_reading.png');
  heroLogo ??= await read('hero_logo.png');
});

/// The menu room behind a screen, cover-fitted like the real backdrop.
class Hero3 extends StatelessWidget {
  final bool reading;
  final Widget child;
  const Hero3({super.key, this.reading = false, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF060403)),
      RawImage(image: reading ? _reading : _menu, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
      child,
    ],
  );
}

/// Dark placeholder room: a lamp pool over nearly black wood.
class Room extends StatelessWidget {
  final Widget child;
  final double lamp;
  const Room({super.key, required this.child, this.lamp = 1});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [CustomPaint(painter: _RoomPainter(lamp)), child],
  );
}

class _RoomPainter extends CustomPainter {
  final double lamp;
  _RoomPainter(this.lamp);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = const Color(0xFF0D0806));
    final boards = 7, w = size.width / boards;
    for (var i = 0; i < boards; i++) {
      final b = Rect.fromLTWH(i * w, 0, w, size.height);
      canvas.drawRect(b, Paint()..color = Color.lerp(const Color(0xFF3A251A), const Color(0xFF4B3122), (i * 37 % 10) / 10)!);
      if (Grit.figure != null) {
        final m = Matrix4.translationValues(b.left, i * 91, 0)
          ..rotateZ(1.5708)
          ..multiply(Matrix4.diagonal3Values(1.1, .3, 1));
        canvas.drawRect(b, Paint()
          ..blendMode = BlendMode.overlay
          ..shader = ui.ImageShader(Grit.figure!, TileMode.repeated, TileMode.repeated, m.storage));
      }
      canvas.drawRect(Rect.fromLTWH(b.right - 1, 0, 1, size.height), Paint()..color = const Color(0xFF0A0503));
    }
    canvas.drawRect(r, Paint()
      ..shader = ui.Gradient.radial(Offset(size.width * .5, size.height * .42), size.height * .62, [
        Color.fromRGBO(10, 5, 2, .25 + .5 * (1 - lamp)),
        const Color(0xF2060302),
      ]));
  }

  @override
  bool shouldRepaint(_RoomPainter old) => old.lamp != lamp;
}

/// A picture of the game, when it is already there.
Future<ui.Image?> picture(WidgetTester tester, String name) => tester.runAsync<ui.Image?>(() async {
  for (final path in ['assets/img/$name.webp', '${Platform.environment['CHUMBO_ART'] ?? 'build/keep/v7/img'}/$name.webp']) {
    if (!File(path).existsSync()) continue;
    final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
    return (await codec.getNextFrame()).image;
  }
  return null;
});
