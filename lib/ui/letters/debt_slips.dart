import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/rotulos.dart';
import '../../game/ledger.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../hold.dart';
import '../hud/thumb_mark.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'owed_strip.dart';
import 'pen.dart';

/// What two people still owe each other, on their page of the ledger: yellow
/// slips, each with a mark for the thumb of whoever has been paid. Holding it
/// draws a red pencil through the slip; once it is all the way across, down
/// comes the stamp and off goes the slip. What counted for more leaves one that
/// counts for less.
///
/// Shows [slots] of them at a time and a small plate that turns to the rest;
/// [width] wide and [heightOf] tall.
class DebtSlips extends StatefulWidget {
  static const width = 744.0, heading = 70.0, step = 118.0;
  static double heightOf(int slots) => heading + step * slots;

  final Page page;
  final int slots;

  /// A tap draws the line and another one takes it back, instead of holding.
  final bool tap;

  /// This page is the one in the middle.
  final bool current;

  /// The stamp just hit the slip of [debt]: strike it out for good, once.
  final void Function(Debt debt) onPaid;
  const DebtSlips({super.key, required this.page, required this.slots, this.tap = false, this.current = true, required this.onPaid});

  @override
  State<DebtSlips> createState() => _DebtSlipsState();
}

class _DebtSlipsState extends State<DebtSlips> {
  /// What lies in every place, and how many have lain there: the next one is a
  /// new slip even when it is the same debt.
  late final _places = [for (var i = 0; i < widget.slots; i++) (i < _all.length ? _all[i] : null, 0)];

  /// Places whose slip is on its way out, and what lies underneath.
  final _leaving = <int, Debt?>{};

  List<Debt> get _all => widget.page.debts;
  bool _placed(Debt d) => _places.any((p) => identical(p.$1, d)) || _leaving.values.any((n) => identical(n, d));

  /// What is under the slip of place [i], which has just been paid.
  Debt? _next(int i) {
    final paid = _places[i].$1;
    if (_all.any((d) => identical(d, paid))) return paid;
    return _all.where((d) => !_placed(d)).firstOrNull;
  }

  void _gone(int i) => setState(() => _places[i] = (_leaving.remove(i), _places[i].$2 + 1));

  /// The next ones, and from the last back to the first.
  void _turn() {
    if (_leaving.isNotEmpty) return;
    final last = _places.lastWhere((p) => p.$1 != null).$1, from = _all.indexWhere((d) => identical(d, last)) + 1;
    setState(() {
      for (var i = 0; i < _places.length; i++) {
        _places[i] = (i < _all.length ? _all[(from + i) % _all.length] : null, _places[i].$2 + 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final none = _places.every((p) => p.$1 == null), more = _all.length > widget.slots;
    return SizedBox(
      width: DebtSlips.width,
      height: DebtSlips.heightOf(widget.slots),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: DebtSlips.heading,
            child: Baked(
              bakeKey: ('debts', none, more, widget.tap),
              bleed: const EdgeInsets.all(6),
              paint: (c, s) {
                final name = Label(Rotulo.emAberto, Face.title(more ? 49 : 52));
                name.paint(c, Offset(4, 32 - name.capMiddle), Craft.letterpress);
                if (none) return;
                final hint = Label(widget.tap ? Rotulo.pagouToque : Rotulo.pagouDetalhe, Face.body(35, weight: 660, italic: true));
                hint.paint(c, Offset(s.width - 6 - (more ? _More.width + 22 : 0) - hint.width, 34 - hint.height / 2), Craft.letterpress, color: Tone.inkSoft);
              },
            ),
          ),
          if (none)
            Positioned(
              left: 0,
              right: 0,
              top: DebtSlips.heading,
              height: DebtSlips.step,
              child: Entrance(
                distance: 30,
                child: Semantics(
                  label: Rotulo.nadaEmAberto,
                  child: Baked(
                    bakeKey: 'debts none',
                    paint: (c, s) {
                      final say = Label(Rotulo.nadaEmAberto, Face.title(54), maxWidth: s.width - 40);
                      say.paint(c, say.centredOn(Offset(s.width / 2, s.height / 2 - 12)), Craft.pencil);
                    },
                  ),
                ),
              ),
            ),
          // The ones that fall do it in front of the others.
          for (final late in const [false, true])
            for (final (i, (debt, n)) in _places.indexed)
              if (debt != null && _leaving.containsKey(i) == late)
                Positioned(
                  key: ValueKey((i, n)),
                  left: 0,
                  right: 0,
                  top: DebtSlips.heading + DebtSlips.step * i,
                  height: DebtSlips.step,
                  child: _Slip(
                    page: widget.page,
                    debt: debt,
                    first: n == 0,
                    tap: widget.tap,
                    current: widget.current,
                    onPaid: () {
                      widget.onPaid(debt);
                      final next = _next(i);
                      if (mounted) setState(() => _leaving[i] = next);
                      return next;
                    },
                    onGone: () => _gone(i),
                  ),
                ),
          if (more) Positioned(right: 0, top: -40, width: _More.width, height: 112, child: _More(Rotulo.deTantas(widget.slots, _all.length), _turn)),
        ],
      ),
    );
  }
}

/// "2 de 5", and an arrow: there are more under these.
class _More extends StatelessWidget {
  static const width = 176.0;
  final String text;
  final VoidCallback onTap;
  const _More(this.text, this.onTap);

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: '${Rotulo.emAberto}, $text',
    cue: UiCue.cardSlide,
    builder: (context, sink) => Transform.translate(
      offset: Offset(0, 3 * sink),
      child: Baked(
        bakeKey: ('debts more', text),
        bleed: const EdgeInsets.fromLTRB(20, 0, 20, 30),
        paint: (c, s) {
          final plate = PlateShape(Rect.fromLTWH(0, 44, s.width, 58), corner: 10, cut: Cut.chamfer);
          paintShadow(c, plate.at(), lift: 6);
          paintMetal(c, plate, metal: Metal.brass, depth: 4, bevel: 3.5, groove: false, seed: 44);
          final say = Label(text, Face.body(36, weight: 780), maxWidth: s.width - 76), y = plate.rect.center.dy;
          say.paint(c, Offset(18, y - say.height / 2), Craft.engraved);
          paintGlyph(c, Glyph.down, Rect.fromCenter(center: Offset(s.width - 34, y), width: 38, height: 38), Craft.engraved);
        },
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _Slip extends StatefulWidget {
  static const hold = Duration(milliseconds: 900);
  final Page page;
  final Debt debt;

  /// It was already here when the page came up.
  final bool first;
  final bool tap, current;

  /// Strikes the debt out and tells what lies underneath.
  final Debt? Function() onPaid;
  final VoidCallback onGone;
  const _Slip({required this.page, required this.debt, required this.first, required this.tap, required this.current, required this.onPaid, required this.onGone});

  @override
  State<_Slip> createState() => _SlipState();
}

class _SlipState extends State<_Slip> with TickerProviderStateMixin {
  late final _line = AnimationController(vsync: this, duration: _Slip.hold, reverseDuration: Pace.exit)..addListener(_sound);

  /// The stamp comes down in the first [_hit] of it, then everybody gets to see
  /// it, and then the slip goes.
  late final _end = AnimationController(vsync: this, duration: const Duration(milliseconds: 1350));
  static const _hit = .085, _off = .62;

  /// What it says. The debt itself changes before the slip is gone.
  late final _says = _words(widget.debt);
  Debt? _under;
  int _heard = 0;

  (String, String) _words(Debt d) {
    final all = Rotulo.quemDeve(widget.page.debtor(d), d.what, d.times), at = all.indexOf(':');
    return (all.substring(0, at + 1), all.substring(at + 1).trim());
  }

  @override
  void initState() {
    super.initState();
    _end.addListener(_stamp);
  }

  /// Graphite on paper, in short strokes.
  void _sound() {
    final n = (_line.value * 6).floor();
    if (n > _heard && _line.status == AnimationStatus.forward) UiSounds.play(UiCue.tick, .35 + .08 * n);
    _heard = n;
  }

  void _stamp() {
    if (_end.value < _hit) return;
    _end.removeListener(_stamp);
    UiSounds.play(UiCue.stamp);
    final under = widget.onPaid();
    if (mounted) setState(() => _under = under);
  }

  bool get _paid => _line.isCompleted || _end.value > 0;

  void _start() {
    if (_paid) return;
    // The whole way every time, even while the line was still fading.
    _line.animateTo(1, duration: _Slip.hold).then((_) {
      if (mounted) _end.forward().then((_) => widget.onGone());
    });
  }

  void _stop() {
    if (mounted && !_paid) _line.reverse();
  }

  void _tap() => _line.status == AnimationStatus.forward ? _stop() : _start();

  @override
  void dispose() {
    _line.dispose();
    _end.dispose();
    super.dispose();
  }

  static const _paper = Rect.fromLTWH(0, 5, DebtSlips.width, 106);

  Widget _sheet((String, String) says, Widget? child) => Baked(
    bakeKey: ('debt', says),
    bleed: const EdgeInsets.fromLTRB(30, 14, 30, 40),
    paint: (c, s) {
      paintSlip(c, _paper, seed: 60 + says.$2.length % 7);
      final (lead, what) = says;
      final red = Label(lead, Face.title(49), maxWidth: 544), ink = Label(what, Face.body(40, weight: 720), maxWidth: 552);
      red.paint(c, Offset(66, 37 - red.capMiddle), Craft.letterpress, color: Tone.redInk);
      ink.paint(c, Offset(66, 81 - ink.capMiddle), Craft.letterpress);
      paintTack(c, const Offset(32, 56), 11, seed: 3);
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final (lead, what) = _says;
    final under = _under;
    final mark = AnimatedBuilder(
      animation: _line,
      builder: (context, _) => ThumbMark(radius: 46, state: _line.value > 0 ? ThumbState.held : ThumbState.idle, progress: _line.value),
    );
    final slip = RepaintBoundary(
      child: _sheet(
        _says,
        Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: 14,
              top: 58 - 46,
              child: TickerMode(enabled: widget.current, child: mark),
            ),
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _Mark(_line, _end, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)))),
            ),
          ],
        ),
      ),
    );
    final touch = widget.tap ? GestureDetector(behavior: HitTestBehavior.opaque, onTap: _tap) : HoldArea(slip: 44, onStart: (_) => _start(), onCancel: _stop, builder: (_, _) => const SizedBox.expand());
    final whole = Stack(
      clipBehavior: Clip.none,
      children: [
        if (under != null)
          Positioned.fill(
            child: _sheet(
              _words(under),
              const Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.only(right: 14, bottom: 2),
                  child: TickerMode(enabled: false, child: ThumbMark(radius: 46)),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _end,
            child: slip,
            builder: (context, child) {
              final v = _end.value, f = Curves.easeInQuad.transform(((v - _off) / (1 - _off)).clamp(0, 1)), jolt = v < _hit ? 0.0 : math.sin(math.pi * ((v - _hit) / .09).clamp(0, 1));
              return Opacity(
                opacity: f < .7 ? 1 : (1 - f) / .3,
                child: Transform(
                  // Torn off from the left, where the tack was.
                  alignment: const Alignment(-.9, 0),
                  transform: Matrix4.identity()
                    ..translateByDouble(-30 * f, 1300 * f + 3 * jolt, 0, 1)
                    ..rotateZ(-.5 * f)
                    ..scaleByDouble(1 - .012 * jolt, 1 - .012 * jolt, 1, 1),
                  child: child,
                ),
              );
            },
          ),
        ),
        // The mark, and room for a thumb that misses it.
        Positioned(right: 0, top: 0, bottom: 0, width: 300, child: touch),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      label: '$lead $what. ${Rotulo.pagou}',
      excludeSemantics: true,
      onTap: widget.tap ? _tap : null,
      onLongPress: widget.tap ? null : _start,
      child: widget.first ? whole : Entrance(distance: 26, child: whole),
    );
  }
}

/// Two strokes of a red pencil as far as the thumb has held, and the stamp.
class _Mark extends CustomPainter {
  final Animation<double> line, end;
  final double ratio;
  final Color light;
  _Mark(this.line, this.end, this.ratio, this.light) : super(repaint: Listenable.merge([line, end]));

  static const _box = Rect.fromLTWH(-190, -66, 380, 132);

  static void _paintStamp(Canvas c) {
    final say = Label(Rotulo.pagou, Face.title(88, spacing: 5)), frame = Rect.fromCenter(center: Offset.zero, width: say.width + 52, height: 104);
    void stamp(Canvas cv, Paint p) {
      say.stampAt(Offset(-say.width / 2 + 2, -say.capMiddle))(cv, p);
      for (final (by, w) in const [(0.0, 6.0), (9.0, 2.4)]) {
        cv.drawRRect(
          RRect.fromRectAndRadius(frame.deflate(by), Radius.circular(12 - by * .6)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..color = p.color
            ..maskFilter = p.maskFilter
            ..blendMode = p.blendMode,
        );
      }
    }

    // Plenty of ink: it has to be read over a line that was struck out.
    stamp(c, Paint()..color = const Color(0x8C16305F));
    work(c, _box, stamp, Craft.rubber, color: const Color(0xFF122A55), size: 60);
  }

  @override
  void paint(Canvas c, Size s) {
    final t = line.value, red = Paint()..color = lit(const Color(0xFFB0201A), light).withValues(alpha: .9);
    void stroke(double x0, double y0, double x1, double y1, double t) {
      if (t > 0) c.drawPath(penLine([for (var i = 0; i <= 36; i++) Offset(x0 + (x1 - x0) * i / 36, y0 + (y1 - y0) * i / 36 + 2 * math.sin(i * .37 + y0))], 8, t), red);
    }

    stroke(56, 43, 596, 33, t / .47);
    stroke(588, 78, 60, 86, (t - .53) / .47);
    final v = end.value;
    if (v <= 0) return;
    final fall = Curves.easeInCubic.transform((v / _SlipState._hit).clamp(0, 1)), k = 1 + .8 * (1 - fall);
    c.save();
    c.translate(424, 58);
    c.rotate(-.085 - .05 * (1 - fall));
    c.scale(k);
    Bakery.draw(c, Bakery.get('debt stamp', _box.inflate(12), ratio, _paintStamp), _box.inflate(12), opacity: fall, light: light);
    c.restore();
  }

  @override
  bool shouldRepaint(_Mark old) => old.ratio != ratio || old.light != light;
}
