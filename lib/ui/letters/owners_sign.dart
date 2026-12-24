import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../grit.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';

/// The names of the owners on the cover, where the motto was: a small board like
/// the plates of the table, on two chains that go up behind the name of the game.
/// It drops, swings and hangs still; whoever pokes it makes it swing again.
class OwnersSign extends StatefulWidget {
  /// `Rotulo.casaDe(a, b)`; it is set in capitals.
  final String text;

  /// How many steps it waits, like an `Entrance`.
  final int order;
  const OwnersSign({super.key, required this.text, this.order = 0});

  /// From the ends of the chains to the foot of the board.
  static const size = Size(920, 196);

  @override
  State<OwnersSign> createState() => _OwnersSignState();
}

class _OwnersSignState extends State<OwnersSign> with SingleTickerProviderStateMixin {
  static const _fall = .24, _rest = 3.4;
  late final double _wait = Pace.stagger.inMicroseconds * widget.order / 1e6;
  late final _c = AnimationController(vsync: this, duration: Duration(microseconds: ((_wait + _fall + _rest) * 1e6).round()));
  bool _taut = false;

  /// Where it swings to first, in radians.
  double _push = .034;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_listen)
      ..forward();
  }

  void _listen() {
    if (_taut || _time < 0) return;
    _taut = true;
    UiSounds.play(UiCue.chain, .5);
  }

  /// Seconds since the chains pulled tight.
  double get _time => _c.value * (_wait + _fall + _rest) - _wait - _fall;

  void _poke(TapDownDetails d) {
    if (_time < .3) return;
    _push = d.localPosition.dx < OwnersSign.size.width / 2 ? -.03 : .03;
    _taut = false;
    _c.forward(from: (_wait + _fall) / (_wait + _fall + _rest));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _poke,
          child: SizedBox.fromSize(
            size: OwnersSign.size,
            child: Baked(bakeKey: ('owners-sign', widget.text), bleed: const EdgeInsets.all(30), paint: (c, s) => _paint(c, widget.text)),
          ),
        ),
        builder: (context, child) {
          final t = _time, up = (-t / _fall).clamp(0.0, 1.0);
          final lift = t < 0 ? 104 * (1 - math.pow(1 - up, 2)) : 7 * math.exp(-9 * t) * math.sin(t * 34).abs();
          final turn = t < 0 ? 0.0 : _push * math.exp(-1.7 * t) * math.sin(t * 7.4);
          return Opacity(
            opacity: t < 0 ? math.min(1, (1 - up) * 3) : 1,
            child: Transform(
              alignment: Alignment.topCenter,
              transform: Matrix4.translationValues(0, -lift.toDouble(), 0)..rotateZ(turn),
              child: child,
            ),
          );
        },
      ),
    ),
  );

  static const _chains = 208.0, _top = 88.0, _high = 98.0;

  static void _paint(Canvas c, String text) {
    final caps = text.toUpperCase(), words = Label(caps, Face.title(48, spacing: 2.6), maxWidth: 780), middle = OwnersSign.size.width / 2;
    final past = reach(caps).past * words.cap, ink = words.width + past, marks = ink < 640, wide = ink + (marks ? 176 : 90);
    final board = PlateShape(Rect.fromCenter(center: Offset(middle, _top + _high / 2), width: math.max(560, wide), height: _high), corner: 20), r = board.rect;

    for (final side in const [-1, 1]) {
      _chain(c, middle + side * _chains);
    }
    paintShadow(c, board.at(), lift: 12, strength: .8);
    paintMetal(c, board, seed: 23, depth: 6, bevel: 5, groove: false, tarnish: .5, shine: 1.3);

    // The ground is bitten away and filled with enamel, a little below the rim.
    final field = PlateShape(r.deflate(9), corner: 15).at();
    c.drawPath(
      field.shift(const Offset(0, 1.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xD9FFF2C9),
    );
    c.drawPath(field, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF0B0503), Color(0xFF120906), Color(0xFF2B1610)], const [0, .55, 1]));
    c.save();
    c.clipPath(field);
    c.drawRect(r, grit(Grit.cloud, BlendMode.screen, .1, sx: 1.2, at: const Offset(30, 70), tint: const Color(0xFF8A5A3C)));
    c.drawPath(
      field,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = const Color(0xF2000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.restore();

    final area = r.inflate(20), at = Offset(middle - ink / 2, r.center.dy - words.capMiddle);
    gild(c, area, words.stampAt(at), size: words.cap);
    if (marks) {
      for (final side in const [-1, 1]) {
        final o = Offset(middle + side * (ink / 2 + 38), r.center.dy);
        gild(c, area, (c, p) => c.drawPath(Path()..addPolygon([o.translate(-7, 0), o.translate(0, -13), o.translate(7, 0), o.translate(0, 13)], true), p), size: 34);
      }
    }
  }

  /// Links seen by turns from the front and from the side, from the eye that is
  /// screwed into the board up to where the letters above hide the last one.
  static void _chain(Canvas c, double x) {
    void wire(Path path, double w) {
      for (final (color, width, shift) in [
        (const Color(0xFF1E0F04), w + 2.6, const Offset(0, 1.2)),
        (const Color(0xFF7A4C18), w, Offset.zero),
        (const Color(0xFFC08A3A), w * .66, const Offset(-.3, -.5)),
        (const Color(0xFFFFEBB8), w * .26, const Offset(-.6, -1)),
      ]) {
        c.drawPath(
          path.shift(shift),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width
            ..color = color,
        );
      }
    }

    wire(Path()..addOval(Rect.fromCenter(center: Offset(x, _top - 6), width: 19, height: 19)), 5);
    const pitch = 15.0;
    for (var i = 0, y = _top - 18; i < 4; i++, y -= pitch) {
      final front = i.isOdd;
      wire(front ? (Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: 15, height: 22), const Radius.circular(7.5)))) : (Path()..moveTo(x, y - 8)..lineTo(x, y + 8)), front ? 4.4 : 5.4);
    }
  }
}
