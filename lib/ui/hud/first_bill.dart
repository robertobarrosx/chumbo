import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../letters/pen.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'end_bill.dart';
import 'front_panel.dart' show ColdFire;

/// What the question of the first night leaves on the bill of whoever lost
/// (`docs/FOLHINHA.md`): [HouseStamp] where they answered it, [Surcharge] where they did not.

/// The house pays. PAGA A CONTA lands as on any other night and, half a second later, there
/// comes the stamp of the house across it: a larger one, in the blue of its fire, that leans
/// the other way. Its ink is still burning when it hits; it cools as one looks, and prints
/// darker wherever there was red underneath.
///
/// It stands where the red one would, at the top left of the bill: [width] by [height], of
/// which the one of the house takes all and a little more.
class HouseStamp extends StatefulWidget {
  final String verdict;
  const HouseStamp(this.verdict, {super.key});

  static const width = 512.0, height = 226.0;

  /// When it hits, after the bill was put there, and how long it takes to come down.
  static const hit = Duration(milliseconds: 1180);
  static const _fall = 170, _cool = 1500;

  /// How the red one lies under it: as on the bill of a night when nobody pays for anybody.
  static const redTurn = .05, redWide = 470.0, _redMiddle = 53.0;

  /// Clear of the column next to it, and of the name under it.
  static const _turn = -.078, _size = Size(490, 170);
  static const _at = Offset(246, 133);

  /// It spills over that much: it leans, and there are drops of ink around it.
  static final _box = Rect.fromCenter(center: _at, width: 580, height: 290);

  /// Paints it ahead, over the stamp that says [verdict].
  static void prepare(double ratio, String verdict) => _HousePainter.images(ratio, verdict);

  @override
  State<HouseStamp> createState() => _HouseStampState();
}

class _HouseStampState extends State<HouseStamp> with SingleTickerProviderStateMixin {
  static final _hit = HouseStamp.hit.inMilliseconds, _all = _hit + HouseStamp._cool;
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: _all))..addListener(_land);
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  void _land() {
    if (_landed || _c.value * _all < _hit) return;
    _landed = true;
    UiSounds.sound('stamp_house', or: UiCue.stamp);
    UiSounds.sound('blue_lit', or: UiCue.tick, strength: .7);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: HouseStamp.width,
    height: HouseStamp.height,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          top: 0,
          height: 2 * HouseStamp._redMiddle,
          child: Center(child: BillStamp(widget.verdict, color: BillStamp.ink(false), angle: HouseStamp.redTurn, maxWidth: HouseStamp.redWide)),
        ),
        Positioned.fill(
          child: Semantics(
            label: Rotulo.porContaDaCasa,
            child: CustomPaint(painter: _HousePainter(_c, widget.verdict, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
          ),
        ),
      ],
    ),
  );
}

class _HousePainter extends CustomPainter {
  final AnimationController clock;
  final String verdict;
  final double ratio;
  final Color light;
  _HousePainter(this.clock, this.verdict, this.ratio, this.light) : super(repaint: Listenable.merge([clock, Grit.epoch]));

  /// All of it, with any paint, on a canvas turned to its middle.
  static void _mark(Canvas c, Paint p) {
    final r = Rect.fromCenter(center: Offset.zero, width: HouseStamp._size.width, height: HouseStamp._size.height);
    for (final (inset, round, wide) in const [(4.5, 17.0, 9.0), (16.0, 8.0, 2.6)]) {
      c.drawRRect(
        RRect.fromRectAndRadius(r.deflate(inset), Radius.circular(round)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..color = p.color,
      );
    }
    // Two lines of one width, so the second one is larger: it is what counts. The fire has the
    // end that comes up over the red stamp, and the words the clean paper.
    const words = Rotulo.porContaDaCasa, wide = 318.0, gap = 14.0;
    final cut = words.indexOf(' ', words.indexOf(' ') + 1), style = Face.title(200, spacing: 5);
    final over = Label(words.substring(0, cut), style, maxWidth: wide), under = Label(words.substring(cut + 1), style, maxWidth: wide);
    final a = over.cap * .74, b = under.cap * .74, x = r.left + 38, top = -(a + gap + b) / 2;
    over.stampAt(Offset(x, top + a / 2 - over.capMiddle))(c, p);
    under.stampAt(Offset(x, top + a + gap + b / 2 - under.capMiddle))(c, p);
    c.drawPath(firePath(118).shift(Offset((x + wide + r.right - 12) / 2, 57)), p);
  }

  /// Turned to where it lies.
  static void _lay(Canvas c, void Function() draw) {
    c
      ..save()
      ..translate(HouseStamp._at.dx, HouseStamp._at.dy)
      ..rotate(HouseStamp._turn);
    draw();
    c.restore();
  }

  static void _print(Canvas c, String verdict) {
    final box = HouseStamp._box, rnd = math.Random(12);
    c.saveLayer(box, Paint());
    _lay(c, () {
      final ink = Paint()..color = BillStamp.house.withValues(alpha: .95);
      _mark(c, ink);
      // What it threw about when it hit, more on the side it came from.
      for (var i = 0; i < 26; i++) {
        final side = Offset.fromDirection(rnd.nextDouble() * 2 * math.pi), far = 1 + math.pow(rnd.nextDouble(), 2) * .14;
        final edge = math.min(HouseStamp._size.width / 2 / side.dx.abs(), HouseStamp._size.height / 2 / side.dy.abs());
        c.drawCircle(side * (edge * far + 5), .9 + math.pow(rnd.nextDouble(), 3) * 3.4, ink);
      }
    });
    // Fresh ink, and plenty of it: only the tooth of the paper stays bare here and there.
    c
      ..drawRect(box, grit(Grit.cloud, BlendMode.dstOut, .16, sx: 1.7, turn: .5))
      ..drawRect(box, grit(Grit.wear, BlendMode.dstOut, .3, sx: 1.25, at: const Offset(40, 90)))
      // Where it runs over the red one there are two inks.
      ..saveLayer(box, Paint()..blendMode = BlendMode.srcATop)
      ..translate(BillStamp.sizeOf(verdict, HouseStamp.redWide).width / 2, HouseStamp._redMiddle)
      ..rotate(HouseStamp.redTurn);
    BillStamp.trace(c, Paint()..color = const Color(0x99120A2E), verdict, HouseStamp.redWide);
    c
      ..restore()
      ..restore();
  }

  /// The ink; all of it alight; the light of that, which follows the letters; and the shadow
  /// of the hand that brings it.
  static ({ui.Image inked, ui.Image glow, ui.Image bloom, ui.Image shade}) images(double ratio, String verdict) {
    final all = HouseStamp._box, round = all.inflate(60);
    return (
      inked: Bakery.get(('house stamp', verdict), all, ratio, (c) => _print(c, verdict)),
      glow: Bakery.get('house stamp glow', all, ratio, (c) => _lay(c, () => _mark(c, Paint()..color = const Color(0xFFFFFFFF)))),
      bloom: Bakery.get('house stamp bloom', round, ratio * .3, (c) {
        for (final (wide, power) in const [(26.0, .9), (9.0, .8)]) {
          c.saveLayer(null, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: wide, sigmaY: wide));
          _lay(c, () => _mark(c, Paint()..color = ColdFire.edge.withValues(alpha: power)));
          c.restore();
        }
      }),
      shade: Bakery.get('house stamp shade', round, ratio * .3, (c) {
        _lay(c, () => c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: HouseStamp._size.width + 26, height: HouseStamp._size.height + 26), const Radius.circular(26)),
          Paint()
            ..color = const Color(0xFF0B0402)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
        ));
      }),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ms = clock.value * _HouseStampState._all - _HouseStampState._hit;
    // It is there before it is needed, so that nothing has to be painted while it falls.
    if (ms < -HouseStamp._fall - 260) return;
    final (:inked, :glow, :bloom, :shade) = images(ratio, verdict);
    final all = HouseStamp._box;
    if (ms < -HouseStamp._fall) {
      Bakery.draw(canvas, inked, all, opacity: 1 / 255);
      Bakery.draw(canvas, glow, all, opacity: 1 / 255);
      Bakery.draw(canvas, bloom, all.inflate(60), opacity: 1 / 255);
      return Bakery.draw(canvas, shade, all.inflate(60), opacity: 1 / 255);
    }
    void scaled(double k, void Function() draw) {
      canvas
        ..save()
        ..translate(HouseStamp._at.dx, HouseStamp._at.dy)
        ..scale(k)
        ..translate(-HouseStamp._at.dx, -HouseStamp._at.dy);
      draw();
      canvas.restore();
    }

    if (ms < 0) {
      // On its way: the shadow of the hand comes together under it.
      final t = Curves.easeInCubic.transform(1 + ms / HouseStamp._fall);
      scaled(1.5 - .5 * t, () => Bakery.draw(canvas, shade, all.inflate(60), opacity: .5 * t));
      return scaled(2.1 - 1.1 * t, () => Bakery.draw(canvas, glow, all, opacity: .25 + .5 * t, light: ColdFire.body));
    }
    // The hand goes, with its shadow, and leaves the ink; which is on fire for a moment.
    final gone = (ms / 190).clamp(0.0, 1.0), heat = math.pow(1 - (ms / HouseStamp._cool).clamp(0.0, 1.0), 2.4).toDouble();
    if (gone < 1) scaled(1 + .16 * gone, () => Bakery.draw(canvas, shade, all.inflate(60), opacity: .5 * (1 - gone)));
    Bakery.draw(canvas, inked, all, light: light);
    if (heat <= .004) return;
    canvas.drawImageRect(
      bloom,
      Offset.zero & Size(bloom.width.toDouble(), bloom.height.toDouble()),
      all.inflate(60),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(0, 0, 0, heat),
    );
    Bakery.draw(canvas, glow, all, opacity: math.min(1, heat * 1.15), light: Color.lerp(ColdFire.body, ColdFire.heart, heat)!);
  }

  @override
  bool shouldRepaint(_HousePainter old) => old.verdict != verdict || old.ratio != ratio || old.light != light;
}

/// Ten per cent on top, as any bar does it: in red pencil next to the stamp, stroke by
/// stroke, by whoever adds up the bill.
class Surcharge extends StatefulWidget {
  const Surcharge({super.key});

  static const size = Size(300, 99);

  /// It is there to be read: a little darker than the ink of the stamp.
  static final _red = Color.lerp(Tone.redInk, Tone.ink, .22)!;

  /// When the pencil comes down, after the bill was put there.
  static const _wait = 1000, _all = _wait + 1610;

  /// Every stroke of it: from when to when, and along what, on a piece of paper 316 wide.
  static final _strokes = <(int, int, List<Offset>)>[
    (0, 100, _line(const Offset(4, 47), const Offset(58, 43), 1.5)),
    (140, 235, _line(const Offset(32, 17), const Offset(29, 73), -1.5)),
    (280, 400, [..._line(const Offset(88, 27), const Offset(112, 8), 0), ..._line(const Offset(112, 8), const Offset(106, 80), 2)]),
    (430, 740, _ring(const Offset(161, 45), 25, 37, 1.12)),
    (860, 980, _ring(const Offset(216, 25), 14, 16, 1.1)),
    (1010, 1120, _line(const Offset(272, 5), const Offset(210, 82), -3)),
    (1150, 1270, _ring(const Offset(264, 64), 14, 16, 1.1)),
    (1290, 1600, _line(const Offset(78, 99), const Offset(306, 92), 5)),
  ];

  static List<Offset> _line(Offset a, Offset b, double belly) {
    final d = b - a, e = Offset(-d.dy, d.dx) / d.distance;
    return [for (var i = 0; i <= 16; i++) Offset.lerp(a, b, i / 16)! + e * (belly * math.sin(math.pi * i / 16))];
  }

  /// Round, from the top and against the clock, and a little past where it began.
  static List<Offset> _ring(Offset at, double w, double h, double turns) => [
    for (var i = 0; i <= 40; i++)
      () {
        final a = -math.pi / 2 + .35 - i / 40 * turns * 2 * math.pi;
        return at + Offset(math.cos(a) * w * (1 - .1 * i / 40), math.sin(a) * h);
      }(),
  ];

  @override
  State<Surcharge> createState() => _SurchargeState();
}

class _SurchargeState extends State<Surcharge> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: Surcharge._all))..addListener(_hear);
  bool _heard = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  /// All eight strokes are in one recording, made over the times of [Surcharge._strokes].
  void _hear() {
    if (_heard || _c.value * Surcharge._all < Surcharge._wait) return;
    _heard = true;
    UiSounds.sound('pencil_ten', or: UiCue.cardSlide);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: Rotulo.maisDezFalado,
    child: CustomPaint(size: Surcharge.size, painter: _PencilPainter(_c, lit(Surcharge._red, CoreSpace.lightOf(context)))),
  );
}

class _PencilPainter extends CustomPainter {
  final AnimationController clock;
  final Color color;
  _PencilPainter(this.clock, this.color) : super(repaint: clock);

  @override
  void paint(Canvas c, Size s) {
    final ms = clock.value * Surcharge._all - Surcharge._wait, red = Paint()..color = color;
    c.scale(s.width / 316);
    for (final (from, to, way) in Surcharge._strokes) {
      if (ms > from) c.drawPath(penLine(way, 8.5, (ms - from) / (to - from)), red);
    }
  }

  @override
  bool shouldRepaint(_PencilPainter old) => old.color != color;
}

/// A sheet that takes a blow [at] some moment: it goes down with it, turns a hair, and is
/// still again before anybody is sure of what they saw.
class Jolt extends StatefulWidget {
  final Duration at;
  final Widget child;
  const Jolt({super.key, required this.at, required this.child});

  @override
  State<Jolt> createState() => _JoltState();
}

class _JoltState extends State<Jolt> with SingleTickerProviderStateMixin {
  static const _long = 420;
  late final _c = AnimationController(vsync: this, duration: widget.at + const Duration(milliseconds: _long))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final t = (_c.value * (widget.at.inMilliseconds + _long) - widget.at.inMilliseconds) / _long;
      final k = t <= 0 || t >= 1 ? 0.0 : (1 - t) * (1 - t) * math.cos(t * 4.5 * math.pi);
      return Transform(
        alignment: const Alignment(-.4, -.4),
        transform: Matrix4.identity()
          ..translateByDouble(-3 * k, 11 * k, 0, 1)
          ..rotateZ(-.012 * k)
          ..scaleByDouble(1 - .01 * k, 1 - .01 * k, 1, 1),
        child: child,
      );
    },
  );
}
