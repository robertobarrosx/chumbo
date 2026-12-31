import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../theme.dart';

/// Paper with something on its other side. What tells is always the same: a corner that will
/// not lie flat, with an arrow on the back of it. A tap turns it over, another one turns it back.
class Overleaf extends StatefulWidget {
  /// The page it belongs to is the one in the middle. On its way out it goes back to its
  /// first side by itself: nobody finds a page the way somebody else left it.
  final bool current;
  final Duration time;

  /// Whether a finger may turn it now; without it, at any time.
  final bool Function()? free;
  final Widget Function(BuildContext context, OverleafState it) builder;
  const Overleaf({super.key, required this.current, this.time = const Duration(milliseconds: 460), this.free, required this.builder});

  @override
  State<Overleaf> createState() => OverleafState();
}

class OverleafState extends State<Overleaf> with TickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: widget.time)..addListener(_land);

  /// The corner: down while the paper turns, up a little more under a finger, and once by itself,
  /// a moment after its page came to the front.
  late final _rest = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);
  late final _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 110), reverseDuration: const Duration(milliseconds: 240));
  late final _call = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  static const _wait = .5;
  bool _called = false, _landed = true, _faint = false;

  /// The side that is up, or that was when it set off.
  bool over = false;

  /// Whatever paints it, paints again when this moves.
  late final Listenable moves = Listenable.merge([_turn, _rest, _press, _call]);
  bool get turning => _turn.isAnimating;
  Listenable get going => _turn;

  /// From the side it was on, 0, to the other one, 1.
  double get way => _turn.value;

  /// Whoever asked their phone for less movement sees one side fade into the other.
  bool get faint => _faint;

  /// How much of each there is to be seen on the way: the side it was on, and the other one.
  /// The new one comes up over the old one, and only then does the old one go.
  (double, double) get fade => (1 - math.max(0, (way - .6) / .4), math.min(1, way / .6));

  /// How far the corner stands up: 1 at rest, 0 flat.
  double get corner {
    final t = (_call.value - _wait) / (1 - _wait);
    final wave = t <= 0 || t >= 1 ? 0.0 : math.sin(math.pi * math.pow(t, .62)) * (1 - .3 * t) + .1 * math.sin(t * math.pi * 5) * (1 - t);
    return Curves.easeOutBack.transform(_rest.value) * (1 + .34 * Curves.easeOut.transform(_press.value) + .95 * wave);
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _invite() {
    if (_called || !widget.current || _still) return;
    _called = true;
    _call.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _invite();
  }

  @override
  void didUpdateWidget(Overleaf oldWidget) {
    super.didUpdateWidget(oldWidget);
    _invite();
    if (oldWidget.current && !widget.current && over && !turning) turn(heard: false);
  }

  void touch(bool on) => on && !turning ? _press.forward() : _press.reverse();

  void turn({bool heard = true}) {
    if (turning || heard && !(widget.free?.call() ?? true)) return;
    if (_call.isAnimating) _call.value = 1;
    _press.reverse();
    if (heard) UiSounds.sound('paper_turn', or: UiCue.cardSlide, strength: .8);
    _landed = !heard;
    _faint = _still;
    if (!_faint) _rest.animateBack(0, duration: const Duration(milliseconds: 90), curve: Curves.easeIn);
    _turn.duration = _faint ? const Duration(milliseconds: 200) : widget.time;
    _turn.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        over = !over;
        _turn.value = 0;
      });
      if (!_faint) _rest.forward(from: 0);
      if (over && !widget.current) turn(heard: false);
    });
    setState(() {});
  }

  /// It is heard as it meets the page, a little before it has settled.
  void _land() {
    if (_landed || _turn.value < .84) return;
    _landed = true;
    UiSounds.play(UiCue.cardLand, .35);
  }

  @override
  void dispose() {
    _turn.dispose();
    _rest.dispose();
    _press.dispose();
    _call.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}

/// The part of a paper that turns it when it is tapped. A finger that goes sideways belongs to
/// the deck, and only the page in the middle answers at all.
class OverleafTouch extends StatelessWidget {
  final OverleafState it;
  const OverleafTouch(this.it, {super.key});

  @override
  Widget build(BuildContext context) => it.widget.current
      ? GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTapDown: (_) => it.touch(true), onTapCancel: () => it.touch(false), onTapUp: (_) => it.touch(false), onTap: it.turn)
      : const SizedBox.shrink();
}

/// Paints what a tap will ask for before anybody taps: when the page has long arrived, one
/// piece a frame, and only in frames where nobody else paints anything.
class Soon extends StatefulWidget {
  final List<void Function(double ratio)> pieces;
  const Soon(this.pieces, {super.key});

  @override
  State<Soon> createState() => _SoonState();
}

class _SoonState extends State<Soon> {
  static const _wait = Duration(milliseconds: 700);
  Duration? _since;
  int _at = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() => WidgetsBinding.instance.addPostFrameCallback((now) {
    if (!mounted || _at >= widget.pieces.length) return;
    if (now - (_since ??= now) >= _wait && !Bakery.busy) widget.pieces[_at++](CoreSpace.ratioOf(context));
    _next();
    WidgetsBinding.instance.scheduleFrame();
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

/// Where the lamp hangs: over the head of the page and a little to the left.
const _lamp = (-.3, -.4, .866);

/// How much light falls on paper that looks to ([x], [y], [z]); all of it, on what lies flat.
Color _lit(double x, double y, double z, Color light) {
  final g = (.4 + .6 * math.max(0, x * _lamp.$1 + y * _lamp.$2 + z * _lamp.$3) / _lamp.$3).clamp(0.0, 1.0);
  // The less of it, the warmer.
  return Color.from(alpha: 1, red: (1 - (1 - g) * .88) * light.r, green: g * light.g, blue: (1 - (1 - g) * 1.12).clamp(0, 1) * light.b);
}

/// The light on a stiff sheet of which one side has come up by [angle], as [paintTurn] has it.
Color turnLight(double angle, Color light) => angle < math.pi / 2 ? _lit(-math.sin(angle), 0, math.cos(angle), light) : _lit(math.sin(angle), 0, -math.cos(angle), light);

/// Triangles of a picture, to be drawn in one go.
class _Mesh {
  final _at = <double>[], _tex = <double>[], _ink = <int>[];

  void add(List<(Offset at, Offset tex, Color ink)> shape) {
    for (var i = 2; i < shape.length; i++) {
      for (final (at, tex, ink) in [shape[0], shape[i - 1], shape[i]]) {
        _at
          ..add(at.dx)
          ..add(at.dy);
        _tex
          ..add(tex.dx)
          ..add(tex.dy);
        _ink.add(ink.toARGB32());
      }
    }
  }

  void draw(Canvas c, ui.Image picture) {
    if (_ink.isEmpty) return;
    final all = ui.Vertices.raw(ui.VertexMode.triangles, Float32List.fromList(_at), textureCoordinates: Float32List.fromList(_tex), colors: Int32List.fromList(_ink));
    c.drawVertices(all, BlendMode.modulate, Paint()..shader = ui.ImageShader(picture, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage, filterQuality: FilterQuality.medium));
    all.dispose();
  }
}

/// A picture of something, and the part of the page it covers.
typedef Side = ({ui.Image picture, Rect on});

/// The corner of a sheet that will not lie flat. Up to a line across it the sheet stays where
/// it is; from there on it goes round a roll, and what is left of it goes on from there with
/// its back to us.
class Curl {
  final Rect sheet;
  final Offset corner;

  /// Which way the corner points, one unit long; how much of it is off the ground; and the
  /// [r]adius of the roll it goes round, and how far.
  final Offset way;
  final double up, r, round;
  const Curl._(this.sheet, this.corner, this.way, this.up, this.r, this.round);

  /// At rest [lift] is 1. The flap is as large as the arrow on it needs.
  factory Curl(Rect sheet, Offset corner, double lift) {
    final way = Offset((corner.dx - sheet.center.dx).sign * .717, (corner.dy - sheet.center.dy).sign * .697);
    return Curl._(sheet, corner, way, math.max(.5, _size * lift), math.max(.1, _size * .145 * math.pow(math.max(0, lift), .7)), 2.62 + .24 * lift.clamp(0, 1));
  }

  static const _size = 66.0;
  double _off(Offset p) => _dot(p - corner, way) + up;

  /// Where a point of the sheet ends up.
  Offset put(Offset p) {
    final d = _off(p);
    if (d <= 0) return p;
    final a = math.min(d / r, round);
    return p + way * (r * math.sin(a) + (d - a * r) * math.cos(a) - d);
  }

  /// The part of [box] that is between [a] and [b] from where the sheet starts to rise.
  List<Offset> _between(Rect box, double a, double b) {
    List<Offset> cut(List<Offset> shape, double Function(Offset) keep) => [
      for (final (i, q) in shape.indexed) ...() {
        final p = shape[(i + shape.length - 1) % shape.length], x = keep(p), y = keep(q);
        return [if (x * y < 0) Offset.lerp(p, q, x / (x - y))!, if (y >= 0) q];
      }(),
    ];
    return cut(cut([box.topLeft, box.topRight, box.bottomRight, box.bottomLeft], (p) => _off(p) - a), (p) => b - _off(p));
  }

  /// What still lies flat of what is painted on [box], and what of it the sheet no longer covers.
  Path flat(Rect box) => Path()..addPolygon(_between(box, -1e5, r), true);
  Path gap(Rect box) => Path()..addPolygon(_between(box, r - .7, 1e5), true);

  /// The line where it turns its back to us.
  double get _crest => r * math.pi / 2;

  /// The middle of the flap, where the arrow goes: always as far from the tip of the paper, and
  /// a little farther from the side it points to.
  Offset get heart => put(corner) + Offset(way.dx.sign * 21.5, way.dy.sign * 16.5);

  /// The shade on whatever it has come off, then the flap: its [back], as one would see it from
  /// there. The sheet itself is there already, cut off along [flat].
  void paint(Canvas c, Side back, {Color light = const Color(0xFFFFFFFF)}) {
    final bend = corner - way * (up - r), crest = _between(sheet, _crest - .01, _crest + .01);
    if (crest.length < 2) return;
    final from = put(crest.first), to = put(crest[crest.length ~/ 2]);
    // Deepest by the bend, and nothing at all where the sheet still touches what it lies on.
    c
      ..save()
      ..clipPath(gap(sheet.inflate(40)));
    for (var i = 1; i < 29; i++) {
      final far = Offset.lerp(from, to, .5)! + way * ((up - r) * i * .057);
      c.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(far.dx, far.dy, to.dx, to.dy)
          ..close(),
        Paint()..color = const Color(0x0A140903),
      );
    }
    c.restore();
    // The last of what lies flat is on its way up already, and looks away from the lamp.
    final foot = bend - way * r * 1.6;
    c.drawPath(Path()..addPolygon(_between(sheet, -r, r), true), Paint()..shader = ui.Gradient.linear(foot, bend, const [Color(0x00281304), Color(0x8C281304)]));

    final flap = Path()..addPolygon([for (final p in _between(sheet, _crest, 1e5)) put(p)], true), wide = 2 + 1.3 * r;
    for (var i = 9; i > 0; i--) {
      c.drawPath(flap.shift(Offset(0, i * wide * .05)), Paint()..style = PaintingStyle.stroke..strokeJoin = StrokeJoin.round..strokeWidth = i * wide * .24..color = const Color(0x0C120701));
    }
    const steps = 9;
    final mesh = _Mesh(), box = back.on, sum = sheet.left + sheet.right, x = back.picture.width / box.width, y = back.picture.height / box.height, stops = [for (var i = 0; i <= steps; i++) ui.lerpDouble(_crest, round * r, i / steps)!, 1e5];
    for (var i = 1; i < stops.length; i++) {
      mesh.add([
        for (final p in _between(Rect.fromLTRB(sum - box.right, box.top, sum - box.left, box.bottom), stops[i - 1], stops[i]))
          () {
            final a = math.min(_off(p) / r, round), s = math.sin(a);
            return (put(p), Offset((sum - p.dx - box.left) * x, (p.dy - box.top) * y), _lit(way.dx * s, way.dy * s, -math.cos(a), light));
          }(),
      ]);
    }
    mesh.draw(c, back.picture);
    // The bend catches the lamp.
    c.drawLine(from, to, Paint()..strokeWidth = 1.6..color = lit(const Color(0x66FFF6DD), light));
  }
}

/// A card of paper turning over in the air, [t] of the way, right side first: [from] is what
/// is up on [sheet] at 0, and [to] at 1. Paper is no board: its sides come after its middle, and
/// its foot after its head.
void paintTurn(Canvas c, Rect sheet, {required Side from, required Side to, required double t, Color light = const Color(0xFFFFFFFF)}) {
  const near = .00052, columns = 30, rows = 5;
  final box = from.on, half = sheet.width / 2, eye = sheet.center, angle = math.pi * t, loose = math.sin(angle), high = 170 * loose, wide = box.width / columns;
  final at = List.generate(rows + 1, (_) => List.filled(columns + 1, Offset.zero)), slope = List.generate(rows + 1, (_) => List.filled(columns + 1, 0.0));
  for (var j = 0; j <= rows; j++) {
    final y = box.top + box.height * j / rows - eye.dy, lead = angle + .2 * loose * (.5 - j / rows);
    double tilt(double s) => (lead - .62 * loose * math.pow(math.min(1.2, s.abs() / half), 1.5)).clamp(0, math.pi);
    for (final side in const [-1, 1]) {
      // From the middle out, a little at a time.
      var x = 0.0, z = high;
      for (var i = columns ~/ 2; i >= 0 && i <= columns; i += side) {
        final s = box.left + i * wide - eye.dx;
        at[j][i] = eye + Offset(x, y) / (1 - z * near);
        slope[j][i] = tilt(s);
        final next = tilt(s + side * wide / 2);
        x += side * wide * math.cos(next);
        z += side * wide * math.sin(next);
      }
    }
  }
  // From the far side to the near one, each part with whichever of its faces looks up.
  var mesh = _Mesh(), up = true;
  void done() => mesh.draw(c, up ? from.picture : to.picture);
  for (var i = 0; i < columns; i++) {
    const mid = rows ~/ 2;
    final face = at[mid][i + 1].dx > at[mid][i].dx;
    if (face != up) {
      done();
      mesh = _Mesh();
      up = face;
    }
    final picture = face ? from.picture : to.picture, x = picture.width / columns, y = picture.height / rows;
    (Offset, Offset, Color) corner(int j, int i) {
      final a = slope[j][i], k = face ? -1 : 1;
      return (at[j][i], Offset((face ? i : columns - i) * x, j * y), _lit(k * math.sin(a), 0, -k * math.cos(a), light));
    }

    for (var j = 0; j < rows; j++) {
      mesh.add([corner(j, i), corner(j, i + 1), corner(j + 1, i + 1), corner(j + 1, i)]);
    }
  }
  done();
}

/// A stiff sheet around [middle] of which the right side has come up by [angle]; or its [other]
/// side, as it comes round.
Matrix4 turned(Offset middle, double angle, {bool other = false}) => Matrix4.translationValues(middle.dx, middle.dy, 0)
  ..multiply(Matrix4.identity()..setEntry(3, 2, .00052))
  ..translateByDouble(0, 0, -170 * math.sin(angle), 1)
  ..rotateY(other ? angle - math.pi : angle)
  ..translateByDouble(-middle.dx, -middle.dy, 0, 1);

/// How far a turn has got after [t] of its time: off the page at once, and down softly.
double overWay(double t) => const Cubic(.42, .06, .24, 1).transform(t.clamp(0, 1));

/// An arrow that goes up, over and down on the other side, printed on the back of a corner.
/// Bake-time only.
void printArrow(Canvas c, Offset at, double r, {bool right = false}) {
  final w = r * .21, start = math.pi * .24, sweep = -math.pi * 1.2, end = start + sweep, arrow = Path()
    ..arcTo(Rect.fromCircle(center: Offset.zero, radius: r + w), start, sweep, true)
    ..arcTo(Rect.fromCircle(center: Offset.zero, radius: r - w), end, -sweep, false)
    ..close();
  final out = Offset(math.cos(end), math.sin(end)), on = Offset(math.sin(end), -math.cos(end)), tip = out * r;
  arrow.addPolygon([tip + out * r * .72, tip + on * r * 1.02, tip - out * r * .72], true);
  final all = arrow.transform((Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(right ? -1 : 1, 1, 1, 1)).storage);
  work(c, Rect.fromCircle(center: at, radius: r * 1.8), (c, p) => c.drawPath(all, p), Craft.letterpress, color: Tone.redInk, size: 30);
}

/// The one for the corner of the left side points to the [right].
Side arrowOf(bool right, double ratio) {
  final box = Rect.fromCircle(center: Offset.zero, radius: 30);
  return (on: box, picture: Bakery.get(('overleaf arrow', right), box, ratio, (c) => printArrow(c, Offset.zero, 10.8, right: right)));
}

/// The arrow on the flap of [curl], as it stands now: it shows the way the corner will go.
void drawArrow(Canvas c, Curl curl, double ratio, Color light) {
  final arrow = arrowOf(curl.way.dx < 0, ratio);
  Bakery.draw(c, arrow.picture, arrow.on.shift(curl.heart), light: light);
}
