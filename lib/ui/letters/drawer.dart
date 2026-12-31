import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/carta_de_voces.dart';
import '../../content/cartas.dart';
import '../../content/rotulos.dart';
import '../../game/letters.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'envelope.dart';
import 'gift_card.dart';
import 'initials.dart';
import 'letter_sheet.dart';
import 'own_things.dart';

/// How a letter lies: its middle, its size and how far it is turned.
class LetterSpot {
  final Offset at;
  final double scale, turn;
  const LetterSpot(this.at, this.scale, this.turn);

  LetterSpot moved(Offset by) => LetterSpot(at + by, scale, turn);

  static LetterSpot lerp(LetterSpot a, LetterSpot b, double t) => LetterSpot(Offset.lerp(a.at, b.at, t)!, ui.lerpDouble(a.scale, b.scale, t)!, ui.lerpDouble(a.turn, b.turn, t)!);
}

/// Where everything lies in the drawer.
///
/// Until the last letter is open they make a pile, the way things end up in a
/// drawer: the newest on top, whole, and of the older ones only the foot, where
/// the name is. That is enough to find any of them, and their first letters stay
/// out of sight. With the seventh the pile gets put in order, the first one on
/// top and every page showing how it begins: whoever has just been told to read
/// the first letters finds them one under the other.
///
/// What two people have there of their own ([ours]) lies among all that, half under it, and
/// covers no name, no beginning and no foot of what the house wrote.
class DrawerPlan {
  /// How much of the drawer its sides take.
  static const wall = 34.0;

  /// The envelopes, and what each one sticks out from under the next.
  static const envelope = Size(780, 510), step = 13.0;

  final Size size;
  final int opened;
  final Ours? ours;

  /// By letter, for the ones already open.
  late final List<LetterSpot> letters;

  /// The next one, sealed, with the rest under it. Null when there is none left.
  late final Rect? next;

  static const _dx = [-8.0, 10.0, -5.0, 8.0, -11.0, 6.0], _turn = [-.011, .008, -.006, .012, -.008, .006];

  /// Things lie a little smaller in a short drawer.
  late final double scale;

  bool get whole => opened == Gift.values.length;
  int get sealed => Gift.values.length - opened;

  /// Theirs: a blank sheet and where the tip of the pencil lies, what they have sealed, and
  /// the bundle of those they have read. An envelope here is [envelope], before its scale.
  LetterSpot? blank, pencil, parcel, bundle;

  DrawerPlan(this.size, this.opened, [this.ours]) {
    final h = size.height, w = size.width, sheet = LetterSheet.size, mine = ours != null && !ours!.nothing;
    if (whole) {
      // As much of each page as its woodcut takes, and the last one whole. Where the next
      // envelope always was, there is one more, if these two want to: under the last page,
      // or beside all of them where the drawer is short.
      const show = 226.0, theirs = 300.0;
      final all = show * 6 + sheet.height, under = (h - 60 - theirs) / all, beside = math.min((h - 60) / all, (w - wall * 2 - 354) / sheet.width), aside = mine && beside > under;
      final k = scale = math.min(.92, !mine ? (h - 60) / all : math.max(under, beside)), room = mine && !aside ? h - theirs : h, pitch = math.min(show * 1.08 * k, (room - 60 - sheet.height * k) / 6);
      final top = (room - pitch * 6 - sheet.height * k) * .45, x = aside ? wall + 14 + sheet.width * k / 2 : w / 2;
      letters = [for (var i = 0; i < opened; i++) LetterSpot(Offset(x, top + sheet.height * k / 2 + pitch * i), k, 0)];
      next = null;
      if (!mine) return;
      final foot = top + pitch * 6 + sheet.height * k, side = (x + sheet.width * k / 2 + w - wall) / 2, two = ours!.kept.isNotEmpty;
      if (aside) {
        _write(Offset(w - wall - 34, h - 74), .74, .13, Offset(side + 2, h - 205), -.42);
        parcel = LetterSpot(Offset(side + 1, h - 60 - 140), .4, .05);
        bundle = LetterSpot(Offset(side - 2, h - 60 - 140 - 340), .385, -.07);
      } else {
        _write(Offset(w - wall - (two ? 28 : 74), h - 30), .84, .04, Offset(two ? w - 250 : w / 2 + 40, foot + 128), -.2);
        parcel = LetterSpot(Offset(two ? w - 270 : w / 2, foot + 154), .5, two ? .04 : -.02);
        bundle = LetterSpot(Offset(248, foot + 140), .43, -.06);
      }
      return;
    }
    // A thumb has to find the strip that each of the older ones shows. Where the drawer is so
    // short that nothing of theirs would show, all of it moves closer together.
    final t = ((h - 1400) / 400).clamp(0.0, 1.0), least = mine ? ui.lerpDouble(90, 114, t)! : 114.0, tight = mine ? ((1400 - h) / 150).clamp(0.0, 1.0) : 0.0;
    final k = scale = ui.lerpDouble(.84, .92, t)! - .04 * tight, seal = envelope * (k / .92), under = 44 - 24 * tight;
    final tall = sheet.height * k, room = h - 30 - under - seal.height - step * (sealed - 1);
    final pitch = opened < 2 ? 0.0 : (least + (room - tall - least * (opened - 1)) / (opened + 3)).clamp(least, least + 34);
    final pile = opened == 0 ? 0.0 : tall + pitch * (opened - 1), free = math.max(0.0, room - pile), top = 30 + free * .3;
    letters = [
      for (var i = 0; i < opened; i++) LetterSpot(Offset(w / 2 + _dx[i], top + tall / 2 + pitch * (opened - 1 - i)), k, _turn[i]),
    ];
    final foot = opened == 0 ? (h + seal.height) / 2 : h - under - step * (sealed - 1) - free * .3, wax = Rect.fromLTWH((w - seal.width) / 2, foot - seal.height, seal.width, seal.height);
    next = wax;
    if (!mine || opened == 0) return;
    // Between the oldest of those and the wax of the next one, over its upper address:
    // that one can be read at its foot too. To the sides of the wax there is more room.
    final from = top + pile, gap = wax.center.dy - from, low = wax.top + wax.height * .7, mid = math.max(from + 134 * k / .84, math.min((from + low) / 2, (from + wax.top + 60) / 2));
    // The less room there is over the wax, the more askew the sheet lies beside it.
    final askew = ui.lerpDouble(.1, .17, ((190 - gap) / 70).clamp(0, 1))!, shows = math.min(250.0, gap - 89 + (w / 2 - wall - 51) * math.tan(askew));
    _write(Offset(w - wall - 51, from + shows), k, askew, Offset(w - 262, from + shows * .47), ui.lerpDouble(.06, -.26, ((shows - 120) / 130).clamp(0, 1))!);
    parcel = LetterSpot(Offset(w - wall - 4 - 416 * k / 2, mid), .5 * k, .055);
    bundle = LetterSpot(Offset(wall + 6 + 376 * k / 2, mid - 6), .45 * k, -.07);
  }

  /// The blank sheet with its lower right corner on [corner], and the pencil across [over].
  void _write(Offset corner, double scale, double turn, Offset over, double lies) {
    final half = LetterSheet.size.bottomRight(Offset.zero) * (scale / 2), c = math.cos(turn), s = math.sin(turn);
    blank = LetterSpot(corner - Offset(half.dx * c - half.dy * s, half.dx * s + half.dy * c), scale, turn);
    pencil = LetterSpot(over - Offset.fromDirection(lies, 106), 1, lies);
  }
}

/// What of theirs somebody touched.
enum Theirs { blank, parcel, bundle }

/// The inside of the drawer, seen from above: what has been read, what waits and
/// what is still to come. 1000 wide.
class DrawerInside extends StatefulWidget {
  final Size size;

  /// Letters open so far, and whether the next one has arrived.
  final int opened;
  final bool waiting;

  /// The date of the last one, as it was written on it.
  final String night;

  /// The drawer is out all the way.
  final bool shown;

  /// In somebody's hand: its place is empty.
  final Gift? held;
  final void Function(Gift gift, LetterSpot from) onRead;

  /// Somebody tried the seal of the next one.
  final VoidCallback onSealed;

  /// What the pair of the open page has here, which of it is in somebody's hand, and what
  /// they do with it.
  final Ours? ours;
  final Theirs? away;
  final void Function(Theirs it, LetterSpot from)? onOurs;
  const DrawerInside({super.key, required this.size, required this.opened, required this.waiting, required this.night, required this.shown, this.held, required this.onRead, required this.onSealed, this.ours, this.away, this.onOurs});

  @override
  State<DrawerInside> createState() => _DrawerInsideState();
}

class _DrawerInsideState extends State<DrawerInside> with SingleTickerProviderStateMixin {
  /// Once everything has been read, a light goes down the pile and leaves the
  /// first letters in gold.
  late final _light = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void didUpdateWidget(DrawerInside old) {
    super.didUpdateWidget(old);
    if (widget.shown && !old.shown && widget.opened == Gift.values.length) _light.forward();
  }

  @override
  void initState() {
    super.initState();
    if (widget.shown && widget.opened == Gift.values.length) _light.forward();
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  /// On top of the envelopes, under the letters.
  List<Widget> _theirs(Ours it, DrawerPlan plan) {
    final names = it.names;
    VoidCallback tell(Theirs what, LetterSpot from) => () => widget.onOurs?.call(what, from);
    return [
      if (plan.blank case final spot? when it.blank)
        _Lying(
          key: const ValueKey(Theirs.blank),
          spot: spot,
          size: LetterSheet.size,
          label: CartaDeVoces.folha,
          away: widget.away == Theirs.blank,
          bakeKey: ('blank', LetterArt.paper, LetterArt.pencil, spot.turn, plan.pencil!.turn),
          bleed: const EdgeInsets.all(40),
          paint: (c, s) {
            _lies(c, s);
            paintBlank(c);
            // Where the drawer has it, seen from the sheet.
            final tip = _within(plan.pencil!.at, spot);
            c
              ..translate(tip.dx, tip.dy)
              ..rotate(plan.pencil!.turn - spot.turn)
              ..scale(1 / spot.scale);
            paintPencil(c);
          },
          onTap: tell(Theirs.blank, spot),
        ),
      if (plan.parcel case final spot? when it.sealed != null) Parcel(key: const ValueKey(Theirs.parcel), spot: spot, names: names, wait: it.sealed!.wait, away: widget.away == Theirs.parcel, onTap: tell(Theirs.parcel, spot)),
      if (plan.bundle case final spot? when it.kept.isNotEmpty)
        _Lying(
          key: const ValueKey(Theirs.bundle),
          spot: spot,
          size: DrawerPlan.envelope,
          label: CartaDeVoces.maco(it.kept.length),
          away: widget.away == Theirs.bundle,
          bakeKey: ('bundle', names[0], names[1], math.min(4, it.kept.length), LetterArt.envelope, spot.scale),
          bleed: const EdgeInsets.fromLTRB(50, 30, 50, 130),
          paint: (c, s) => paintBundle(c, names, it.kept.length, 37 / spot.scale),
          onTap: tell(Theirs.bundle, spot),
        ),
    ];
  }

  /// [at] of the drawer, in the units of the sheet that lies on [spot].
  static Offset _within(Offset at, LetterSpot spot) {
    final d = at - spot.at, c = math.cos(-spot.turn), s = math.sin(-spot.turn);
    return LetterSheet.size.center(Offset.zero) + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c) / spot.scale;
  }

  @override
  Widget build(BuildContext context) {
    final plan = DrawerPlan(widget.size, widget.opened, widget.ours), ratio = CoreSpace.ratioOf(context), light = CoreSpace.lightOf(context);
    return SizedBox.fromSize(
      size: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CoreSpace(pixelRatio: ratio * .7, light: light, child: const Baked(bakeKey: 'drawer', paint: _paintDrawer)),
          ),
          if (plan.next case final r?)
            Positioned.fromRect(
              rect: r,
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: DrawerPlan.envelope,
                  child: _Sealed(gift: Gift.values[widget.opened], count: plan.sealed, waiting: widget.waiting, onTap: widget.onSealed),
                ),
              ),
            ),
          if (widget.ours case final it?) ..._theirs(it, plan),
          // The newest over the older ones; in order, each over the one before.
          for (final i in [for (var i = 0; i < widget.opened; i++) i])
            Positioned(
              left: plan.letters[i].at.dx - LetterSheet.size.width / 2,
              top: plan.letters[i].at.dy - LetterSheet.size.height / 2,
              child: _Read(
                gift: Gift.values[i],
                spot: plan.letters[i],
                night: widget.night,
                away: widget.held == Gift.values[i],
                light: plan.whole ? _light : null,
                onTap: () => widget.onRead(Gift.values[i], plan.letters[i]),
              ),
            ),
          // The table keeps the light off the back of it.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 150,
            child: IgnorePointer(
              child: CoreSpace(
                pixelRatio: .2,
                child: Baked(
                  bakeKey: 'drawer back',
                  paint: (c, s) => c.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), const [Color(0xE6050200), Color(0x73050200), Color(0x00050200)], const [0, .35, 1])),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What two people have sealed, at [spot] of the drawer, with [wait] matches to go.
class Parcel extends StatelessWidget {
  final LetterSpot spot;
  final List<String> names;
  final int wait;
  final bool away;
  final VoidCallback onTap;
  const Parcel({super.key, required this.spot, required this.names, required this.wait, this.away = false, required this.onTap});

  @override
  Widget build(BuildContext context) => _Lying(
    spot: spot,
    size: DrawerPlan.envelope,
    label: '${CartaDeVoces.envelope(names[0], names[1])}. ${CartaDeVoces.falta(wait)}',
    away: away,
    bakeKey: ('parcel', names[0], names[1], LetterArt.envelope, LetterArt.seal, spot.scale),
    bleed: const EdgeInsets.fromLTRB(50, 30, 50, 70),
    paint: (c, s) => paintParcel(c, names, 37 / spot.scale),
    onTap: onTap,
  );
}

/// Something of theirs, where it lies.
class _Lying extends StatelessWidget {
  final LetterSpot spot;
  final Size size;
  final String label;
  final bool away;
  final Object bakeKey;
  final EdgeInsets bleed;
  final void Function(Canvas c, Size s) paint;
  final VoidCallback onTap;
  const _Lying({super.key, required this.spot, required this.size, required this.label, required this.away, required this.bakeKey, required this.bleed, required this.paint, required this.onTap});

  @override
  Widget build(BuildContext context) => Positioned(
    left: spot.at.dx - size.width / 2,
    top: spot.at.dy - size.height / 2,
    width: size.width,
    height: size.height,
    child: Transform(
      alignment: Alignment.center,
      transform: Matrix4.rotationZ(spot.turn)..scaleByDouble(spot.scale, spot.scale, 1, 1),
      child: CoreSpace(
        pixelRatio: CoreSpace.ratioOf(context) * spot.scale,
        light: CoreSpace.lightOf(context),
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => UiSounds.play(UiCue.press, .5),
            onTap: onTap,
            child: Visibility(
              visible: !away,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: RepaintBoundary(
                child: Baked(bakeKey: bakeKey, bleed: bleed, paint: paint),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Bare boards between two sides, and a front seen from behind.
void _paintDrawer(Canvas c, Size s) {
  final r = Offset.zero & s;
  c.save();
  c.clipRect(r);
  paintWood(c, PlateShape(r, corner: 0, cut: Cut.chamfer), seed: 71, planks: math.max(3, (s.height / 420).round()), depth: 0);
  c.drawRect(r, Paint()..blendMode = BlendMode.multiply..color = const Color(0xFF8F7E70));
  void side(Rect lip, Offset from, Offset to) {
    // The face of the board falls into the dark, its edge has the lamp on it.
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(from, to, const [Color(0xF0080302), Color(0x99080302), Color(0x00080302)], const [0, .4, 1]));
    final along = lip.height > lip.width, turn = along ? math.pi / 2 : 0.0;
    c.drawRect(lip, Paint()..shader = ui.Gradient.linear(lip.topLeft, along ? lip.topRight : lip.bottomLeft, const [Color(0xFF54351F), Color(0xFF6E482B), Color(0xFF3C2414)], const [0, .5, 1]));
    c.drawRect(lip, grit(Grit.figure, BlendMode.softLight, .6, sx: 2.4, sy: .5, turn: turn));
    c.drawRect(lip, grit(Grit.grain, BlendMode.overlay, .3, sx: .8));
    // Worn round where hands have been.
    for (final (at, color) in [(from, const Color(0x99140802)), (along ? Offset(lip.center.dx - (from.dx - lip.center.dx), 0) : Offset(0, lip.bottom), const Color(0x4DFFD9A0))]) {
      c.drawLine(along ? Offset(at.dx, lip.top) : Offset(lip.left, at.dy), along ? Offset(at.dx, lip.bottom) : Offset(lip.right, at.dy), Paint()..strokeWidth = 3..color = color);
    }
  }

  const w = DrawerPlan.wall, lip = 15.0;
  side(Rect.fromLTRB(0, 0, lip, s.height), const Offset(lip, 0), const Offset(w + 62, 0));
  side(Rect.fromLTRB(s.width - lip, 0, s.width, s.height), Offset(s.width - lip, 0), Offset(s.width - w - 62, 0));
  side(Rect.fromLTRB(0, s.height - lip, s.width, s.height), Offset(0, s.height - lip), Offset(0, s.height - lip - 70));
  c.restore();
}

void _lies(Canvas c, Size s) => c.drawRect((Offset.zero & s).deflate(3), Paint()
  ..color = const Color(0xB8120702)
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11));

/// One that has been read, in its place.
class _Read extends StatelessWidget {
  final Gift gift;
  final LetterSpot spot;
  final String night;
  final bool away;
  final Animation<double>? light;
  final VoidCallback onTap;
  const _Read({required this.gift, required this.spot, required this.night, required this.away, required this.light, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final letter = LetterText.of(gift, year: night), plan = LetterPlan.of(letter, LetterSheet.size), lamp = light;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.rotationZ(spot.turn)..scaleByDouble(spot.scale, spot.scale, 1, 1),
      child: CoreSpace(
        pixelRatio: CoreSpace.ratioOf(context) * spot.scale,
        light: CoreSpace.lightOf(context),
        child: Semantics(
          button: true,
          label: '${letter.signature}. ${gift.carta.presente}',
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => UiSounds.play(UiCue.press, .5),
            onTap: onTap,
            child: Visibility(
              visible: !away,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: RepaintBoundary(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Lifts it off the one below, also along the upper edge.
                    const Positioned.fill(
                      child: CoreSpace(
                        pixelRatio: .3,
                        child: Baked(bakeKey: 'letter lies', bleed: EdgeInsets.all(40), paint: _lies),
                      ),
                    ),
                    LetterSheet(letter: letter),
                    if (lamp != null) Positioned.fill(child: CustomPaint(painter: _Lamp(lamp, plan, gift.index, CoreSpace.ratioOf(context) * spot.scale))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The light that goes down the first letters: six capitals, and then the lines
/// of the last page.
class _Lamp extends CustomPainter {
  final Animation<double> light;
  final LetterPlan plan;
  final int index;
  final double ratio;
  _Lamp(this.light, this.plan, this.index, this.ratio) : super(repaint: Listenable.merge([light, Grit.epoch]));

  /// From one letter to the next, and how long the light stays on each.
  static const _each = .078, _long = .17;

  void _glow(Canvas c, Offset at, double r, double v) {
    if (v <= 0) return;
    const box = Rect.fromLTRB(-100, -100, 100, 100);
    final halo = Bakery.get('lamp', box, .4, (c) => c.drawRect(box, Paint()..shader = ui.Gradient.radial(Offset.zero, 100, const [Color(0xFFFFC46A), Color(0x99F09A3A), Color(0x33A04E10), Color(0x00000000)], const [0, .32, .66, 1])));
    c.drawImageRect(halo, Offset.zero & Size(halo.width.toDouble(), halo.height.toDouble()), Rect.fromCircle(center: at, radius: r), Paint()
      ..blendMode = BlendMode.plus
      ..filterQuality = FilterQuality.low
      ..color = Color.fromRGBO(0, 0, 0, v));
  }

  @override
  void paint(Canvas c, Size s) {
    double swell(int i) => math.sin(math.pi * ((light.value - _each * i) / _long).clamp(0.0, 1.0));
    if (plan.cap case final r?) {
      final gold = ((light.value - _each * index) / _long * 2).clamp(0.0, 1.0);
      if (gold > 0) {
        final box = r.inflate(10), leaf = Bakery.get(('golden', plan.letter.key), box, ratio, (c) => gildInitial(c, r, plan.letter.body.characters.first.toUpperCase()));
        Bakery.draw(c, leaf, box, opacity: gold);
      }
      _glow(c, r.center, r.width * 1.5, .7 * swell(index));
      return;
    }
    var i = index;
    for (final (l, at) in plan.lines) {
      if (at.dx > LetterPlan.side + 1) continue;
      _glow(c, at + Offset(l.cap * .34, l.capMiddle), l.cap * 1.9, .8 * swell(i++));
    }
  }

  @override
  bool shouldRepaint(_Lamp old) => old.light != light || old.plan != plan || old.ratio != ratio;
}

/// The next letter, sealed, on top of the ones that will come after it.
class _Sealed extends StatelessWidget {
  static const _wax = 78.0;
  final Gift gift;
  final int count;
  final bool waiting;
  final VoidCallback onTap;
  const _Sealed({required this.gift, required this.count, required this.waiting, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final light = CoreSpace.lightOf(context), r = Offset.zero & DrawerPlan.envelope;
    return Semantics(
      button: true,
      label: waiting ? Rotulo.cartaNaMesa : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CoreSpace(
                pixelRatio: CoreSpace.ratioOf(context),
                // Not yet: it lies where the lamp does not reach.
                light: waiting ? light : lit(const Color(0xFF9C8B7E), light),
                child: RepaintBoundary(
                  child: Baked(
                    bakeKey: ('sealed', gift, count, LetterArt.envelope, LetterArt.seal),
                    bleed: EdgeInsets.fromLTRB(50, 30, 50, 60 + DrawerPlan.step * count),
                    paint: (c, s) => _paint(c, r),
                  ),
                ),
              ),
            ),
            if (waiting) Positioned.fromRect(rect: Rect.fromCircle(center: r.center, radius: 224), child: const IgnorePointer(child: SealGlow())),
          ],
        ),
      ),
    );
  }

  void _paint(Canvas c, Rect r) {
    for (var i = count - 1; i >= 0; i--) {
      final turn = i == 0 ? -.005 : .008 * (i.isEven ? 1 : -1);
      c.save();
      c.translate(r.center.dx + (i == 0 ? 0 : 7.0 * (i.isEven ? 1 : -1)), r.center.dy + DrawerPlan.step * i);
      c.rotate(turn);
      c.translate(-r.center.dx, -r.center.dy);
      drawEnvelope(c, r, seed: 17 + i);
      if (i == 0) {
        // The address, once for each side of the table.
        final to = Label(gift.carta.envelope, Face.hand(62), maxWidth: 640);
        for (final up in const [true, false]) {
          c.save();
          if (up) {
            c.translate(r.center.dx * 2, r.center.dy * 2);
            c.rotate(math.pi);
          }
          to.stampAt(Offset(r.center.dx - to.width / 2, r.top + r.height * .853 - to.height / 2))(c, Paint()..color = const Color(0xFF17101A));
          c.restore();
        }
        drawLetterSeal(c, r.center, _wax, LetterArt.seal);
      }
      c.restore();
    }
  }
}

/// A letter in the hands of whoever opened the drawer: out of its place, up to
/// its full size, and what it brought from under it. A touch anywhere puts it
/// back. Fills its box; [room] is the part of it to read in.
class LetterReader extends StatelessWidget {
  static const _gap = 24.0;

  /// 0 in the drawer, 1 in the hand.
  final Animation<double> t;
  final Gift gift;
  final String night;
  final ui.Image? picture;
  final LetterSpot from;
  final Rect room;
  final VoidCallback onClose;
  const LetterReader({super.key, required this.t, required this.gift, required this.night, this.picture, required this.from, required this.room, required this.onClose});

  @override
  Widget build(BuildContext context) {
    const sheet = LetterSheet.size;
    final to = LetterSpot(room.center.translate(0, -(sheet.height + _gap) / 2), 1, 0);
    final letter = RepaintBoundary(child: LetterSheet(letter: LetterText.of(gift, year: night)));
    final card = RepaintBoundary(child: BackSide(up: true, old: true, child: GiftCard(gift: gift, picture: picture)));
    Widget put(LetterSpot s, Widget child) => Positioned(
      left: s.at.dx - sheet.width / 2,
      top: s.at.dy - sheet.height / 2,
      width: sheet.width,
      height: sheet.height,
      child: Transform(alignment: Alignment.center, transform: Matrix4.rotationZ(s.turn)..scaleByDouble(s.scale, s.scale, 1, 1), child: child),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: AnimatedBuilder(
        animation: t,
        builder: (context, _) {
          final v = Curves.easeInOutCubic.transform(t.value), out = Curves.easeOutCubic.transform(((t.value - .38) / .62).clamp(0, 1));
          final at = LetterSpot.lerp(from, to, v), up = LetterSpot(at.at, at.scale * (1 + .05 * math.sin(math.pi * v)), at.turn);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: ColoredBox(color: Color.fromRGBO(6, 3, 2, .8 * v))),
              if (out > 0) put(LetterSpot(up.at.translate(0, (sheet.height + _gap) * out), up.scale, up.turn * (1 - out)), card),
              put(up, letter),
            ],
          );
        },
      ),
    );
  }
}

/// The front of the drawer, always at the foot of the ledger: two knobs and a
/// card in a frame that says what there is to know, [line]. Fills its box, of
/// which the last [under] belong to the phone.
class DrawerFront extends StatelessWidget {
  final String line;
  final double under;
  final VoidCallback onTap;

  /// The hand is on the knobs.
  final VoidCallback? onTouch;
  const DrawerFront({super.key, required this.line, this.under = 0, required this.onTap, this.onTouch});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${Rotulo.gaveta}. $line',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        UiSounds.play(UiCue.press, .7);
        onTouch?.call();
      },
      onTap: onTap,
      // An old hand pulls instead.
      onVerticalDragEnd: (_) => onTap(),
      child: RepaintBoundary(
        child: Baked(bakeKey: ('drawer front', line, under), bleed: const EdgeInsets.only(bottom: 4), paint: _paint, child: const SizedBox.expand()),
      ),
    ),
  );

  void _paint(Canvas c, Size s) {
    final all = Offset.zero & s, mid = s.width / 2, high = s.height - under, board = Rect.fromLTRB(mid - 482, 22, mid + 482, high - 10);
    // The frame of the table around it.
    paintWood(c, PlateShape(all, corner: 0, cut: Cut.chamfer), seed: 88, planks: 1, depth: 0);
    c.drawRect(all, Paint()..blendMode = BlendMode.multiply..color = const Color(0xFF6B5748));
    c.drawRRect(RRect.fromRectAndRadius(board.inflate(6), const Radius.circular(6)), Paint()..color = const Color(0xF2050200));
    paintWood(c, PlateShape(board, corner: 7, cut: Cut.chamfer), seed: 34, planks: 1, depth: 4);
    for (final x in [mid - 425, mid + 425]) {
      _knob(c, Offset(x, board.center.dy), math.min(43, board.height * .32));
    }

    final frame = Rect.fromCenter(center: board.center, width: 724, height: board.height - 20), window = frame.deflate(13);
    final brass = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(9)))
      ..addRRect(RRect.fromRectAndRadius(window, const Radius.circular(4)));
    paintPaper(c, window.inflate(4), seed: 12, age: .45, thickness: 0, shadow: false);
    c.save();
    c.clipRect(window);
    c.drawRect(window.translate(0, -4).inflate(3), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = const Color(0xA6200E02)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    c.restore();
    paintCast(c, brass, depth: 4, bevel: 3, lift: 7, seed: 5);
    for (final x in [frame.left + 6.5, frame.right - 6.5]) {
      for (final y in [frame.top + 6.5, frame.bottom - 6.5]) {
        c.drawCircle(Offset(x, y), 2.6, Paint()..color = const Color(0xCC3A2208));
      }
    }

    // Its name, and how things stand.
    final k = (window.height / 92).clamp(.92, 1.12), name = Label(Rotulo.gaveta, Face.title(47 * k), maxWidth: 400), say = Label(line, Face.body(36 * k, weight: 720), maxWidth: window.width - 40);
    final block = name.cap * .8 + 11 * k + say.cap * .72, top = window.center.dy - block / 2 - 5 * k;
    name.paint(c, Offset(mid - name.width / 2, top + name.cap * .4 - name.capMiddle), Craft.letterpress);
    say.paint(c, Offset(mid - say.width / 2, top + name.cap * .8 + 11 * k + say.cap * .36 - say.capMiddle), Craft.letterpress);
    final beads = Path();
    for (final side in const [-1.0, 1.0]) {
      beads.addPath(lozenge(Offset(mid + side * (name.width / 2 + 34), top + name.cap * .4), 9, 15), Offset.zero);
    }
    work(c, window, (cv, p) => cv.drawPath(beads, p), Craft.letterpress, color: Tone.redInk, size: 30);
  }

  /// Turned brass on a rosette.
  static void _knob(Canvas c, Offset at, double r) {
    Path disc(double r) => Path()..addOval(Rect.fromCircle(center: at, radius: r));
    paintCast(c, disc(r * 1.22), metal: Metal.oldBrass, depth: 3, bevel: 3, lift: 6, seed: 12);
    paintCast(c, disc(r).shift(const Offset(0, -2)), depth: 7, bevel: 7, lift: 17, seed: 3, shine: 1.3);
    c.drawPath(
      disc(r * .62).shift(const Offset(0, -3)),
      Paint()..shader = ui.Gradient.radial(at.translate(-r * .2, -r * .42), r * .95, const [Color(0xCCFFF6D8), Color(0x59E9BE6C), Color(0x00805020)], const [0, .45, 1]),
    );
  }
}

/// The edge of the table over the drawer: it goes up and back as the drawer
/// comes out, and takes its shadow along.
class TableEdge extends StatelessWidget {
  static const height = 30.0;
  const TableEdge({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: Baked(
        bakeKey: 'table edge',
        bleed: const EdgeInsets.only(bottom: 74),
        paint: (c, s) {
          final r = Offset.zero & s;
          c.drawRect(Rect.fromLTRB(0, s.height, s.width, s.height + 74), Paint()..shader = ui.Gradient.linear(Offset(0, s.height), Offset(0, s.height + 74), const [Color(0xE6040100), Color(0x66040100), Color(0x00040100)], const [0, .35, 1]));
          paintWood(c, PlateShape(r, corner: 0, cut: Cut.chamfer), seed: 19, planks: 1, depth: 3);
          c.drawRect(r, Paint()
            ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0x4DFFE2B0), Color(0x1AFFE2B0), Color(0x00000000), Color(0x8C0A0402)], const [0, .22, .5, 1]));
          c.drawRect(Rect.fromLTWH(0, 0, s.width, 2), Paint()..color = const Color(0x8CFFE6BE));
        },
        child: const SizedBox(height: height, width: double.infinity),
      ),
    ),
  );
}
