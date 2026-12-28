import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/porao.dart';
import '../../content/rotulos.dart';
import '../../game/cellar.dart';
import '../../game/day.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../grit.dart';
import '../leaf.dart';
import '../letters/hush_sign.dart';
import '../letters/pen.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart' show maskOf;
import 'front_panel.dart' show ColdFire;

/// The way down as it is seen from above, on a coin: eight steps round the hole,
/// clockwise from twelve o'clock and each one darker than the last, a cold flame
/// on every step whose rule is in force, and the number of [step] where the hole
/// is. Bake-time only.
void paintStepCoin(Canvas c, Offset at, double r, Cellar step, {double lift = 9, double ratio = 1}) {
  final box = Rect.fromCircle(center: at, radius: r), rim = PlateShape(box, corner: r, cut: Cut.round), out = r * .87, inn = r * .52;
  paintShadow(c, rim.at(), lift: lift);
  paintMetal(c, rim, seed: 40 + step.index, depth: r * .08, bevel: r * .055, groove: false, tarnish: .5, shine: 1.4);
  c.drawCircle(at.translate(0, r * .025), out, Paint()..color = const Color(0xD9FFF2C9));
  c.drawCircle(at, out, Paint()..color = const Color(0xFF03050C));

  Path wedge(int k, double a, double b) {
    final from = -math.pi / 2 + k * math.pi / 4, gap = r * .016;
    return Path()
      ..arcTo(Rect.fromCircle(center: at, radius: b), from + gap / b, math.pi / 4 - 2 * gap / b, true)
      ..arcTo(Rect.fromCircle(center: at, radius: a), from + math.pi / 4 - gap / a, -math.pi / 4 + 2 * gap / a, false)
      ..close();
  }

  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: out)));
  for (final it in Cellar.values) {
    final k = it.index, on = step.under(it), mid = -math.pi / 2 + (k + .5) * math.pi / 4, deep = k / 7;
    // Each tread is worn pale along the edge one steps on.
    final a = at + Offset(math.cos(mid - .39), math.sin(mid - .39)) * r * .7, b = at + Offset(math.cos(mid + .39), math.sin(mid + .39)) * r * .7;
    c.drawPath(
      wedge(k, inn, out),
      Paint()
        ..shader = ui.Gradient.linear(a, b, [
          Color.lerp(on ? const Color(0xFF9DB4E2) : const Color(0xFF5B6478), const Color(0xFF26304A), deep * (on ? .5 : .9))!,
          Color.lerp(on ? const Color(0xFF3C55A0) : const Color(0xFF333A49), const Color(0xFF0D1220), deep * (on ? .5 : .9))!,
        ]),
    );
    if (on) ColdFire.burn(c, at + Offset(math.cos(mid), math.sin(mid)) * (out + inn) / 2, r * (k == step.index ? .125 : .075), ratio, flare: k == step.index ? .3 : 0);
  }
  c.drawRect(box, grit(Grit.grain, BlendMode.overlay, .4, sx: .8, at: at));
  c.drawCircle(at, out, _pen(r * .1, const Color(0xCC000000), r * .05));
  c.restore();

  c.drawCircle(at, inn, Paint()..shader = ui.Gradient.radial(at.translate(0, -inn * .2), inn * 1.1, const [Color(0xFF14204A), Color(0xFF060A1A), Color(0xFF020308)], const [0, .6, 1]));
  c.drawCircle(at, inn, _pen(r * .035, const Color(0xFFB9873F)));
  final n = Label('${step.index + 1}', Face.title(r * .98));
  _ice(c, n, n.centredOn(at));
}

/// Letters of the house: pale as ice, raised from the dark they stand on.
void _ice(Canvas c, Label l, Offset at) {
  final k = l.cap / 70;
  l.stampAt(at.translate(0, 3.4 * k))(c, Paint()..color = const Color(0xE6000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * k));
  for (var i = 3.2 * k; i > 0; i -= .8) {
    l.stampAt(at.translate(0, i))(c, Paint()..color = Color.lerp(const Color(0xFF6B87C6), const Color(0xFF000000), .4 + .12 * i)!);
  }
  l.stampAt(at)(c, Paint()..shader = ui.Gradient.linear(Offset(0, at.dy), Offset(0, at.dy + l.cap), const [Color(0xFFFFFFFF), Color(0xFFE6EEFF), Color(0xFFB4CCFF)], const [.15, .5, .95]));
}

/// Paint on the enamel, small enough to be read and not looked at.
void _print(Canvas c, Label l, Offset at, Color color) {
  l.stampAt(at.translate(0, 2))(c, Paint()..color = const Color(0xE6000000));
  l.stampAt(at)(c, Paint()..color = color);
}

Paint _pen(double w, Color color, [double blur = 0]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..color = color
  ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

/// Brass with navy enamel let into it, the plates of the cellar.
void _enamel(Canvas c, Rect r, {required int seed, double lift = 15, double corner = 26}) {
  final shape = PlateShape(r, corner: corner);
  paintShadow(c, shape.at(), lift: lift);
  paintMetal(c, shape, seed: seed, depth: 8, bevel: 6, groove: false, tarnish: .5, shine: 1.3);
  final field = PlateShape(r.deflate(13), corner: corner - 7).at();
  c.drawPath(field.shift(const Offset(0, 1.6)), _pen(2.6, const Color(0xD9FFF2C9)));
  c.drawPath(field, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF040817), Color(0xFF081234), Color(0xFF10235C)], const [0, .55, 1]));
  c.save();
  c.clipPath(field);
  c.drawRect(r, grit(Grit.cloud, BlendMode.screen, .1, sx: 1.2, at: Offset(30 + seed * 9, 70), tint: const Color(0xFF5A7BC0)));
  c.drawPath(field, _pen(12, const Color(0xF2000000), 5));
  c.restore();
}

/// "Degrau 4. O espelho." and what it asks for, while the way down lies open in
/// the middle of the table: one for each person, on their own tray, which is still
/// empty. 920 x 306, top-left corner at seat-local (40, 1556).
class StepCard extends StatelessWidget {
  static const origin = Offset(40, 1556), size = Size(920, 306);
  final Cellar step;
  const StepCard({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final say = step.texto, ratio = CoreSpace.ratioOf(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: ['${Rotulo.degrau(step)}.', '${say.nome}.', say.regra, if (step.index > 0) '${Rotulo.somaComAsDeCima(step.index)}.'].join(' '),
      child: SizedBox.fromSize(
        size: size,
        // Up from the hole and over to their tray. As wide as the table almost, it
        // cannot fall from above: it would not fit the screen on the way.
        child: Entrance(
          distance: -260,
          lean: .05,
          onLand: () => UiSounds.play(UiCue.cardLand),
          child: RepaintBoundary(
            child: Baked(
              bakeKey: ('step-card', step),
              bleed: const EdgeInsets.fromLTRB(34, 14, 34, 50),
              paint: (c, s) => _paint(c, Offset.zero & s, ratio),
            ),
          ),
        ),
      ),
    );
  }

  /// A list goes on the first line and what comes of it on the second, even if the
  /// letters have to give way a little; anything else parts wherever it reads best.
  static Label _parted(String rule, double wide) {
    TextStyle style(double size) => Face.body(size, weight: 680, height: 1.14);
    final at = rule.lastIndexOf(', ') + 1;
    if (at == 0) return Label(rule, style(43), maxWidth: wide, maxHeight: 102, maxLines: 2);
    final two = rule.replaceRange(at, at + 1, '\n'), full = Label(two, style(43), maxLines: 2);
    return full.width <= wide ? full : Label(two, style(43 * wide / full.width), maxLines: 2);
  }

  void _paint(Canvas c, Rect r, double ratio) {
    _enamel(c, r, seed: 70 + step.index);
    final coin = Offset(r.left + 158, r.center.dy), say = step.texto;
    paintStepCoin(c, coin, 116, step, lift: 12, ratio: ratio);

    const left = 308.0;
    final wide = r.right - 44 - left;
    final which = Label(Rotulo.degrau(step), Face.title(44)), name = Label(say.nome, Face.title(84), maxWidth: wide);
    final rule = _parted(say.regra, wide);
    // The three of them share what is left of the height.
    const gap = 18.0;
    var y = r.center.dy - (which.cap + gap + name.cap + gap - 5 + rule.height) / 2;
    _print(c, which, Offset(left, y + which.cap / 2 - which.capMiddle), const Color(0xFFA9C6FF));
    if (step.index > 0) {
      final more = Label(Rotulo.somaComAsDeCima(step.index), Face.body(36, weight: 620, italic: true), maxWidth: wide - which.width - 40);
      _print(c, more, Offset(r.right - 44 - more.width, y + which.cap / 2 - more.height / 2 - 1), const Color(0xFFB4CCFF));
    }
    y += which.cap + gap;
    _ice(c, name, Offset(left, y + name.cap / 2 - name.capMiddle));
    y += name.cap + gap - 5;
    _print(c, rule, Offset(left, y), const Color(0xFFFFF3DA));
  }
}

/// The leaf that these two have just torn off, laid on the same plate before the first
/// step of its descent: the date, and what makes it unlike the cellar. One for each
/// person, 920 x 306 at [StepCard.origin].
class LeafCard extends StatelessWidget {
  final Day day;
  final LeafArt? art;
  const LeafCard({super.key, required this.day, this.art});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: Rotulo.folhaFalada(day),
    child: SizedBox.fromSize(
      size: StepCard.size,
      child: Entrance(
        distance: -260,
        lean: .05,
        onLand: () => UiSounds.play(UiCue.cardLand),
        child: RepaintBoundary(
          child: Baked(bakeKey: ('leaf-card', day, art), bleed: const EdgeInsets.fromLTRB(34, 34, 34, 50), paint: (c, s) => _paint(c, Offset.zero & s)),
        ),
      ),
    ),
  );

  void _paint(Canvas c, Rect r) {
    _enamel(c, r, seed: 66);
    // As it was left by whoever tore it, a little over the edge of the plate.
    const leaf = 248.0;
    c
      ..save()
      ..translate(r.left + 160, r.center.dy)
      ..rotate(-.055);
    paintTornLeaf(c, Rect.fromCenter(center: const Offset(0, -.15 * leaf), width: leaf, height: leaf * leafTall), day, art: art, lift: 13);
    c.restore();

    const left = 312.0, gap = 18.0;
    final wide = r.right - 44 - left, what = Label(Rotulo.descidaDoDia, Face.body(36, weight: 620, italic: true)), room = wide - what.width - 34;
    // A holiday goes by its own name, if that is not too long for the line.
    final week = day.semana, feast = day.feriado == null ? null : Label(day.feriado!, Face.title(44), maxWidth: room);
    final which = feast != null && feast.cap >= 36 ? feast : Label('${week[0].toUpperCase()}${week.substring(1)}', Face.title(44), maxWidth: room);
    final date = Label(day.data, Face.title(84), maxWidth: wide), rule = StepCard._parted(Rotulo.folhaRegra, wide);
    var y = r.center.dy - (which.cap + gap + date.cap + gap - 5 + rule.height) / 2;
    _print(c, which, Offset(left, y + which.cap / 2 - which.capMiddle), const Color(0xFFA9C6FF));
    _print(c, what, Offset(r.right - 44 - what.width, y + which.cap / 2 - what.height / 2 - 1), const Color(0xFFB4CCFF));
    y += which.cap + gap;
    _ice(c, date, Offset(left, y + date.cap / 2 - date.capMiddle));
    y += date.cap + gap - 5;
    _print(c, rule, Offset(left, y), const Color(0xFFFFF3DA));
  }
}

/// What is left of the card once people play: the coin, 116 x 116, where the seal
/// of a law would be. A tap opens the rules in force.
class StepSeal extends StatelessWidget {
  static const origin = Offset(0, 1122), size = Size(116, 116);
  final Cellar step;
  final VoidCallback? onTap;
  const StepSeal({super.key, required this.step, this.onTap});

  @override
  Widget build(BuildContext context) {
    final ratio = CoreSpace.ratioOf(context);
    return SizedBox.fromSize(
      size: size,
      child: Pressable(
        onTap: onTap,
        label: '${Rotulo.degrau(step)}. ${step.texto.nome}',
        builder: (context, sink) => Entrance(
          arrival: Arrival.drop,
          lean: -.4,
          onLand: () => UiSounds.play(UiCue.tick),
          child: Transform.scale(
            scale: 1 - .05 * sink,
            child: Baked(
              bakeKey: ('step-seal', step),
              bleed: const EdgeInsets.fromLTRB(16, 10, 16, 26),
              paint: (c, s) => paintStepCoin(c, s.center(Offset.zero), 54, step, ratio: ratio),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every rule in force, for whoever touched the coin: the one of silence, on the red
/// sign it always is on, and then one line for each step down to the one where these
/// two sit, the last of them in the colour of its fire. 920 wide, top-left corner at
/// seat-local (40, 1240); it grows down over the tray of whoever asked, and stops
/// short of the flames.
class StepNote extends StatelessWidget {
  static const origin = Offset(40, 1240);
  final Cellar depth;
  const StepNote({super.key, required this.depth});

  static const _sign = Rect.fromLTWH(26, 24, 868, 84), _top = 122.0, _foot = 26.0;

  /// As airy as the longest list allows.
  static double _pitch(Cellar depth) => math.min(66, (622 - _top - _foot) / (depth.index + 1));
  static Size sizeOf(Cellar depth) => Size(920, _top + _pitch(depth) * (depth.index + 1) + _foot);

  static const _blue = Color(0xFF12307E);

  /// Down at the bottom the items are back: the step that took one of them has nothing
  /// left to say, and the same pen that wrote the last rule has gone through it.
  bool _struck(Cellar rule) => rule == Cellar.lean && depth == Cellar.bottom;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: [HushSign.text, for (final it in Cellar.values) if (depth.under(it) && !_struck(it)) '${it.index + 1}. ${it.texto.regra}'].join(' '),
    child: SizedBox.fromSize(
      size: sizeOf(depth),
      child: RepaintBoundary(
        child: Baked(bakeKey: ('step-note', depth), bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52), paint: (c, s) => _paint(c, Offset.zero & s)),
      ),
    ),
  );

  void _paint(Canvas c, Rect r) {
    final pitch = _pitch(depth);
    paintPaper(c, r, seed: 46, torn: const {AxisDirection.down}, foldsX: const [.5]);
    HushSign.paint(c, _sign);
    for (final it in Cellar.values) {
      if (!depth.under(it)) break;
      final y = _top + pitch * (it.index + .5), last = it == depth, struck = _struck(it), ink = last ? _blue : (struck ? Tone.inkSoft : Tone.ink), at = Offset(66, y);
      if (it.index > 0) {
        final dots = Paint()..color = Tone.inkSoft.withValues(alpha: .5);
        for (var x = 104.0; x < r.right - 40; x += 9) {
          c.drawCircle(Offset(x, y - pitch / 2), 1.3, dots);
        }
      }
      final disc = Path()..addOval(Rect.fromCircle(center: at, radius: 24));
      work(c, disc.getBounds(), (c, p) => c.drawPath(disc, p), Craft.letterpress, color: ink, size: 40);
      final n = Label('${it.index + 1}', Face.title(38));
      n.stampAt(n.centredOn(at))(c, Paint()..color = const Color(0xFFFBF0D6));
      final rule = Label(it.texto.regra, Face.body(38, weight: last ? 760 : 620), maxWidth: r.right - 34 - 106);
      rule.paint(c, Offset(106, y - rule.height / 2 - 1), Craft.letterpress, color: ink);
      if (struck) {
        final pen = Paint()..color = _blue.withValues(alpha: .9), wide = rule.width + 34;
        c.drawPath(penLine([for (var i = 0; i <= 30; i++) Offset(92 + wide * i / 30, y + 5 - 7 * i / 30 + 1.4 * math.sin(i * .55))], 5), pen);
      }
    }
  }
}

/// What a win at the deepest step brings: it slides out from under the foot of the
/// bill, on either side of the mark that takes these two down there. With no step
/// left to open, [opened] is null, and all the flames are lit.
///
/// 880 x 168 at seat-local (60, 1596), under everything else, like the letter that has
/// arrived. Only its first 120 are meant to be seen and the middle belongs to the
/// mark. With a letter there as well it keeps to its own side of it: [beside].
class StepTag extends StatelessWidget {
  static const size = Size(880, 168);
  static const _band = 75.0;
  final Cellar? opened;
  final bool beside;
  const StepTag({super.key, required this.opened, this.beside = false});

  String get _line => opened == null ? Rotulo.chegaramAoFundo : Rotulo.abriuDegrau;

  Rect get _plate => Rect.fromLTRB(beside ? size.width / 2 : 0, 0, size.width, size.height);
  static const _coin = Offset(802, _band), _round = 52.0;

  @override
  Widget build(BuildContext context) {
    final ratio = CoreSpace.ratioOf(context), to = opened ?? Cellar.bottom;
    return Semantics(
      container: true,
      label: opened == null ? _line : '$_line. ${Rotulo.degrau(to)}, ${to.texto.nome}',
      child: SizedBox.fromSize(
        size: size,
        child: _Burning(
          to: to,
          all: opened == null,
          plate: _plate,
          child: Baked(
            bakeKey: ('step-tag', opened, beside),
            bleed: const EdgeInsets.fromLTRB(34, 14, 34, 50),
            paint: (c, s) {
              _enamel(c, _plate, seed: 90 + to.index);
              // Between the foot of the bill and the buttons there are 96 to be seen.
              Label words(String text, double wide, TextAlign align) => Label(text, Face.title(42), maxWidth: wide, maxHeight: 82, maxLines: 2, align: align);
              final line = words(_line, 250, TextAlign.left), name = words(to.texto.nome, 172, TextAlign.right);
              if (!beside) _ice(c, line, Offset(38, _band - line.height / 2));
              _ice(c, name, Offset(_coin.dx - _round - 14 - name.width, _band - name.height / 2));
              paintStepCoin(c, _coin, _round, to, ratio: ratio);
            },
          ),
        ),
      ),
    );
  }
}

/// What burns on the tag: the flame that has just been lit or, with none left to light,
/// [all] of them one after the other, and a cold light from under the paper.
class _Burning extends StatefulWidget {
  final Cellar to;
  final bool all;
  final Rect plate;
  final Widget child;
  const _Burning({required this.to, required this.all, required this.plate, required this.child});

  @override
  State<_Burning> createState() => _BurningState();
}

class _BurningState extends State<_Burning> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = CoreSpace.ratioOf(context);
    return CustomPaint(
      painter: widget.all ? _ColdLight(_c, widget.plate, ratio) : null,
      foregroundPainter: _Lamps(_c, widget.to, widget.all, ratio),
      child: widget.child,
    );
  }
}

class _Lamps extends CustomPainter {
  final Animation<double> clock;
  final Cellar to;
  final bool all;
  final double ratio;
  _Lamps(this.clock, this.to, this.all, this.ratio) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size s) {
    for (final it in all ? Cellar.values : [to]) {
      final turn = (it.index + .5) / 8, at = StepTag._coin + Offset.fromDirection((turn - .25) * 2 * math.pi, StepTag._round * .695);
      final v = .5 + .5 * math.sin((clock.value - (all ? turn : 0)) * 2 * math.pi);
      ColdFire.burn(canvas, at, StepTag._round * .13, ratio, flare: v, power: .25 + .5 * v);
    }
  }

  @override
  bool shouldRepaint(_Lamps old) => old.to != to || old.all != all || old.ratio != ratio;
}

/// The light of the cellar itself, all round the plate.
class _ColdLight extends CustomPainter {
  final Animation<double> clock;
  final Rect plate;
  final double ratio;
  _ColdLight(this.clock, this.plate, this.ratio) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size s) {
    final box = plate.inflate(76), v = .5 - .5 * math.cos(clock.value * 2 * math.pi);
    final light = maskOf(('step-light', plate), box, ratio * .4, (c, p) {
      for (final (grow, blur, a) in const [(6.0, 30.0, .9), (2.0, 9.0, .8)]) {
        c.drawRRect(RRect.fromRectAndRadius(plate.inflate(grow), const Radius.circular(30)), Paint()..color = p.color.withValues(alpha: a)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur));
      }
    });
    Bakery.draw(canvas, light, box, opacity: .55 + .45 * v, light: ColdFire.body);
  }

  @override
  bool shouldRepaint(_ColdLight old) => old.plate != plate || old.ratio != ratio;
}
