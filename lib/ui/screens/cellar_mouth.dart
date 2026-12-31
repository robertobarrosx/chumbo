import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/porao.dart';
import '../../content/rotulos.dart';
import '../../game/cellar.dart';
import '../../game/day.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../hud/front_panel.dart' show ColdFire;
import '../icons.dart';
import '../lettering.dart';
import '../letters/cast.dart';
import '../letters/hush_sign.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';

/// The ring of the table with the stairs in it, to be laid in a square: which step
/// these two are on, and whom to tell that one was touched, open or not. The first
/// step begins at twelve o'clock and they go down clockwise, an eighth of a turn each.
typedef Stairs = Widget Function(Cellar chosen, ValueChanged<Cellar> onTouch);

/// The way down to the cellar, in the middle of the table where people sit: the ring
/// with the stairs, the red sign of the house screwed on it once for each person, and
/// a brass hand with a cold light, over the step where these two will play.
///
/// The hand goes to any step that is open. On its way to one that is not it runs into
/// the bolt and springs back, and the whole mouth shakes. Fills a square.
class CellarMouth extends StatefulWidget {
  final Cellar chosen, open;

  /// They will take all of the stairs, from the door to the bottom: the hand goes round
  /// past every step, and waits over the first one.
  final bool all;
  final Stairs stairs;

  /// Hears of every step that is touched, the ones still shut too.
  final ValueChanged<Cellar> onTouch;
  const CellarMouth({super.key, required this.chosen, required this.open, this.all = false, required this.stairs, required this.onTouch});

  /// How far the sign gets from the middle, in halves of the square.
  static const edge = 452 / HushArc.reach;

  @override
  State<CellarMouth> createState() => _CellarMouthState();
}

class _CellarMouthState extends State<CellarMouth> with SingleTickerProviderStateMixin {
  late final _no = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);

  /// Where the hand points, from twelve o'clock: it always takes the short way.
  late double _hand = _way(_at);

  /// The step that has the hand over it.
  Cellar get _at => widget.all ? Cellar.door : widget.chosen;

  /// From the hand to the step that would not open.
  double _off = 0;

  static double _way(Cellar c) => (c.index + .5) * math.pi / 4;
  static double _turn(double from, Cellar to) => (_way(to) - from + math.pi) % (2 * math.pi) - math.pi;

  @override
  void initState() {
    super.initState();
    UiSounds.sound('well_open', or: UiCue.cardSlide, strength: .7);
  }

  @override
  void didUpdateWidget(CellarMouth old) {
    super.didUpdateWidget(old);
    if (widget.all && !old.all) {
      // Down the stairs, the way they go, and never less than half of them.
      final way = (_way(Cellar.door) - _hand) % (2 * math.pi);
      _hand += way < math.pi ? way + 2 * math.pi : way;
    } else if (old.chosen != widget.chosen || old.all != widget.all) {
      _hand += _turn(_hand, _at);
    }
  }

  void _touch(Cellar c) {
    if (c.index > widget.open.index) {
      UiSounds.play(UiCue.blocked);
      _off = _turn(_hand, c);
      _no.forward(from: 0);
    } else if (widget.all || c != widget.chosen) {
      UiSounds.sound('well_step', or: UiCue.sort);
    }
    widget.onTouch(c);
  }

  @override
  void dispose() {
    _no.dispose();
    super.dispose();
  }

  // On the table: the middle, and half the side of what a finger gets on each step,
  // where its candle stands.
  static const _mid = HushArc.reach, _half = 90.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      child: CoreSpace(
        pixelRatio: CoreSpace.ratioOf(context) * box.maxWidth / (_mid * 2),
        light: CoreSpace.lightOf(context),
        child: SizedBox.square(
          dimension: _mid * 2,
          child: AnimatedBuilder(
            animation: _no,
            builder: (context, all) => Transform.rotate(angle: .035 * math.sin(_no.value * math.pi * 6) * math.pow(1 - _no.value, 2), child: all),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: ExcludeSemantics(child: widget.stairs(_at, _touch))),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Entrance(order: 2, arrival: Arrival.drop, onLand: () => UiSounds.play(UiCue.cardLand), child: const HushArc()),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Springy(
                      target: _hand,
                      spring: widget.all ? _sweep : _heavy,
                      child: const Align(
                        alignment: Alignment.topCenter,
                        child: Padding(padding: EdgeInsets.only(top: _mid - 390), child: Entrance(order: 5, arrival: Arrival.drop, child: _Hand())),
                      ),
                      builder: (context, at, hand) => AnimatedBuilder(
                        animation: _no,
                        child: hand,
                        // Off it goes, as far as the bolt, and back.
                        builder: (context, hand) => Transform.rotate(angle: at + _off.clamp(-.9, .9) * .3 * math.sin(math.min(1, _no.value * 3) * math.pi), child: hand),
                      ),
                    ),
                  ),
                ),
                for (final c in Cellar.values)
                  Positioned.fromRect(
                    rect: Rect.fromCircle(center: Offset(_mid + math.sin(_way(c)) * 246, _mid - math.cos(_way(c)) * 246), radius: _half),
                    child: Semantics(
                      container: true,
                      button: true,
                      selected: !widget.all && c == widget.chosen,
                      label: StepPlate.spoken(c, widget.open),
                      onTap: () => _touch(c),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  static final _heavy = SpringDescription(mass: 1, stiffness: 190, damping: 17), _sweep = SpringDescription(mass: 1, stiffness: 34, damping: 11.6);
}

/// The hand of the ring: brass, with a drop of the fire of the house in it. It is
/// painted at twelve o'clock, hung on the edge and pointing down into the hole.
class _Hand extends StatelessWidget {
  const _Hand();

  static const _size = Size(84, 84);

  @override
  Widget build(BuildContext context) => CustomPaint(size: _size, painter: _HandPainter(CoreSpace.ratioOf(context), CoreSpace.lightOf(context)));
}

class _HandPainter extends CustomPainter {
  final double ratio;
  final Color light;
  _HandPainter(this.ratio, this.light) : super(repaint: Grit.epoch);

  static const _lamp = Offset(42, 41);
  static final _box = const EdgeInsets.fromLTRB(20, 14, 20, 34).inflateRect(Offset.zero & _Hand._size);

  static void _brass(Canvas c) {
    final shape = Path()
      ..moveTo(42, 84)
      ..cubicTo(37, 70, 14, 63, 9, 45)
      ..cubicTo(5, 28, 20, 17, 29, 14)
      ..lineTo(29, 3)
      ..lineTo(55, 3)
      ..lineTo(55, 14)
      ..cubicTo(64, 17, 79, 28, 75, 45)
      ..cubicTo(70, 63, 47, 70, 42, 84)
      ..close();
    paintCast(c, shape, depth: 5, bevel: 4, lift: 9, tarnish: .5, seed: 17);
    ColdFire.socket(c, _lamp, 14);
  }

  @override
  void paint(Canvas canvas, Size size) {
    Bakery.draw(canvas, Bakery.get('cellar hand', _box, ratio, _brass), _box, light: light);
    ColdFire.burn(canvas, _lamp, 14, ratio);
  }

  @override
  bool shouldRepaint(_HandPainter old) => old.ratio != ratio || old.light != light;
}

/// What a step asks for: its number on brass, its name, how many more come with it from
/// above, its rule and, where there is room, what the house has to say about it. Navy
/// enamel for the ones that are open; on one still shut, bare iron, a lock, and what
/// opens it.
class StepPlate extends StatelessWidget {
  final Cellar step;

  /// The deepest one that is open.
  final Cellar open;
  const StepPlate({super.key, required this.step, required this.open});

  static String spoken(Cellar c, Cellar open) => c.index > open.index
      ? '${Rotulo.degrau(c)}. ${Rotulo.degrauFechado(open)}'
      : ['${Rotulo.degrau(c)}.', '${c.texto.nome}.', c.texto.regra, if (c.index > 0) '${Rotulo.somaComAsDeCima(c.index)}.'].join(' ');

  /// How much larger than usual the phone has its text. The plate is given more room.
  static double enlarged(BuildContext context) => MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3);

  @override
  Widget build(BuildContext context) {
    final large = enlarged(context);
    return Semantics(
      liveRegion: true,
      label: step.index > open.index ? spoken(step, open) : '${spoken(step, open)} ${step.texto.sabor}',
      child: Baked(
        bakeKey: ('step plate', step, step.index > open.index ? open : null, large),
        bleed: _bleed,
        paint: (c, s) => step.index > open.index
            ? _paintPlate(c, s, large, seed: step.index, name: Rotulo.degrau(step), rule: Rotulo.degrauFechado(open))
            : _paintPlate(c, s, large, seed: step.index, coin: '${step.index + 1}', name: step.texto.nome, more: step.index == 0 ? null : Rotulo.somaComAsDeCima(step.index), rule: step.texto.regra, joke: step.texto.sabor),
      ),
    );
  }
}

/// The same plate for the leaf on the wall: what the descent of [day] is or, with a [mark]
/// on it, how far these two got and what there is left to wait for.
class DayPlate extends StatelessWidget {
  final Day day;
  final DayMark? mark;

  /// There is room for the calendar on the wall of the phone, and another touch puts it there.
  final bool nail;
  const DayPlate({super.key, required this.day, this.mark, this.nail = false});

  @override
  Widget build(BuildContext context) {
    final large = StepPlate.enlarged(context), mark = this.mark;
    return Semantics(
      liveRegion: true,
      label: nail ? '${Rotulo.folhaFalada(day, mark)} ${Rotulo.folhaNaTela}' : Rotulo.folhaFalada(day, mark),
      child: Baked(
        bakeKey: ('day plate', day, mark?.at, mark?.dawn, nail, large),
        bleed: _bleed,
        paint: (c, s) => _paintPlate(
          c,
          s,
          large,
          seed: 9,
          coin: '${day.day}',
          name: Rotulo.descidaDoDia,
          more: day.data,
          rule: mark == null ? Rotulo.folhaRegra : Rotulo.folhaArrancada(mark),
          joke: mark == null ? Rotulo.folhaSabor : (nail ? Rotulo.folhaNaTela : Rotulo.amanhaTemOutra),
          owed: nail,
        ),
      ),
    );
  }
}

const _bleed = EdgeInsets.fromLTRB(34, 14, 34, 50);

/// Navy enamel in a brass frame, with a [coin] on it; without one it is bare iron, and has
/// a lock. The [joke] is only told where there is room for it, unless it is [owed]: then the
/// rule makes way for it.
void _paintPlate(Canvas c, Size s, double large, {required int seed, String? coin, required String name, String? more, required String rule, String? joke, bool owed = false}) {
  final r = Offset.zero & s, shape = PlateShape(r, corner: 26), shut = coin == null;
  paintShadow(c, shape.at(), lift: 15);
  paintMetal(c, shape, metal: shut ? Metal.iron : Metal.brass, seed: 70 + seed, depth: 8, bevel: 6, groove: false, tarnish: shut ? .8 : .5, shine: shut ? 1 : 1.3);

  // Let into it, a field for the words.
  final field = PlateShape(r.deflate(13), corner: 19).at();
  Paint pen(double w, Color color, [double blur = 0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = color
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
  c.drawPath(field.shift(const Offset(0, 1.6)), pen(2.6, shut ? const Color(0x73FFF6E8) : const Color(0xD9FFF2C9)));
  c.drawPath(field, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, shut ? const [Color(0xFF07080A), Color(0xFF0E1012), Color(0xFF1C1F22)] : const [Color(0xFF040817), Color(0xFF081234), Color(0xFF10235C)], const [0, .55, 1]));
  c.save();
  c.clipPath(field);
  c.drawRect(r, grit(Grit.cloud, BlendMode.screen, .1, sx: 1.2, at: Offset(30 + seed * 90, 70), tint: shut ? const Color(0xFF8A7A6C) : const Color(0xFF5A7BC0)));
  c.drawPath(field, pen(12, const Color(0xF2000000), 5));

  final tall = s.height > 160 * large + 30, row = tall ? 60.0 : 50.0, big = tall ? 43.0 : 35.0, at = Offset(big + 40, row + 3);
  final ice = shut ? const [Color(0xFFF1EEE8), Color(0xFFCFCDC8), Color(0xFFA6A8A9)] : const [Color(0xFFFFFFFF), Color(0xFFDDE9FF), Color(0xFFA9C6FF)];
  void raise(Label l, Offset at) {
    l.stampAt(at.translate(0, 3))(c, Paint()..color = const Color(0xE6000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    l.stampAt(at)(c, Paint()..shader = ui.Gradient.linear(Offset(0, at.dy), Offset(0, at.dy + l.cap), ice, const [.15, .5, .9]));
  }

  void print(Label l, Offset at, Color color) {
    l.stampAt(at.translate(0, 2))(c, Paint()..color = const Color(0xE6000000));
    l.stampAt(at)(c, Paint()..color = color);
  }

  if (!shut) c.drawCircle(at, big * 2.1, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(at, big * 2.1, const [Color(0x8C3E78FF), Color(0x331E4BD6), Color(0x001E4BD6)], const [0, .5, 1]));
  c.restore();
  paintCast(c, Path()..addOval(Rect.fromCircle(center: at, radius: big)), metal: shut ? Metal.iron : Metal.brass, depth: 5, bevel: 4, lift: 9, tarnish: .6, seed: 5 + seed);
  if (shut) {
    final lock = Rect.fromCircle(center: at, radius: big * .62);
    work(c, lock, glyphStamp(Glyph.lock, lock), Craft.engraved, color: const Color(0xFF08090A), size: 48);
  } else {
    final n = Label(coin, Face.title(big * (coin.length > 1 ? 1.3 : 1.5)));
    n.paint(c, n.centredOn(at), Craft.engraved);
  }

  const cream = Color(0xFFF4EAD2), blue = Color(0xFFB4CCFF);
  // Beside the name, in two short lines where the plate is high enough for them.
  final left = at.dx + big + 26, beside = more == null ? null : Label(more, Face.body(35 * math.min(large, 1.1), weight: 620, italic: true, height: 1.12), maxWidth: tall ? 200 * math.min(large, 1.1) : 420, maxLines: tall ? 2 : 1, align: TextAlign.right);
  final title = Label(name, Face.title(tall ? 72 : 61), maxWidth: s.width - left - 46 - (beside == null ? 0 : beside.width + 34));
  raise(title, Offset(left, row - title.capMiddle));
  if (beside != null) print(beside, Offset(s.width - 46 - beside.width, row - beside.height / 2 + (tall ? 2 : 4)), cream);

  // The rule, in one line unless its letters would have to shrink for it, and under
  // it whatever fits without taking anything from it.
  final top = row + big + 3, room = s.height - 21 - top;
  Label asked(String text) {
    Label set(int lines) => Label(text, Face.body(41 * large, weight: 640, height: 1.16), maxWidth: s.width - 84, maxHeight: room, maxLines: lines, align: TextAlign.center);
    final one = set(1);
    return one.scale > .92 ? one : set(2);
  }

  var says = asked(rule);
  final laugh = joke == null ? null : Label(joke, Face.body(36 * math.min(large, 1.1), weight: 580, italic: true, height: 1.14), maxWidth: s.width - 84), both = laugh != null && says.height + laugh.height <= room;
  if (owed && !both) says = asked(joke!);
  final from = top + (room - says.height - (both ? laugh.height : 0)) / 2;
  print(says, Offset((s.width - says.width) / 2, from), shut ? const Color(0xFFE6E3DC) : cream);
  if (both) print(laugh, Offset((s.width - laugh.width) / 2, from + says.height), blue);
}
