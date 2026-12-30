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
import '../icons.dart' show pathOp;
import '../leaf.dart';
import '../lettering.dart';
import '../letters/owed_strip.dart' show paintTack;
import '../letters/pen.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'end_bill.dart';
import 'front_panel.dart' show ColdFire;
import 'pair_result.dart' show PencilLines;

/// The bill of the leaf of the day (`docs/FOLHINHA.md`). There is nothing on it of who won
/// and who lost: it says how far down these two got, with a flame for each step, how many
/// days in a row they have come for it, and how to tell somebody who was not there. Those
/// who saw the sun get the best piece of printing there is in the house, on paper that the
/// morning falls on.
///
/// Both people read the same one, each on their side. Same place, size, mark and buttons as
/// any other bill.
class LeafResult extends EndBill {
  static const size = EndBill.size, origin = EndBill.origin;

  /// How far they got, and the picture of the paper it was on.
  final DayMark leaf;
  final LeafArt? art;

  /// Days in a row, with this one. Null for people who left no name.
  final int? run;

  /// The nickname they earned together, and why. With the picture of a tack when it is a new
  /// one: see [Nickname].
  final String title, reason;
  final ui.Image? tack;

  /// Tells somebody else; without it there is no such slip. Where all it could do was to
  /// copy it, it says so for as long as [copied].
  final VoidCallback? onShare;
  final bool copied;

  const LeafResult({
    super.key,
    required this.leaf,
    this.art,
    this.run,
    required this.title,
    required this.reason,
    this.tack,
    this.onShare,
    this.copied = false,
    super.mark,
    super.markProgress,
    super.markLabel,
    required super.onChangeMode,
    super.changeLabel,
    super.leaveLabel,
    super.leaveProgress,
    required super.onLeaveStart,
    required super.onLeaveCancel,
    super.arrived,
    super.arrivedHint,
    super.seal,
  });

  @override
  double get lean => leaf.dawn ? .02 : .03;

  static const _torn = {AxisDirection.down};

  /// How wide the story goes, next to the leaf and the slip under it.
  static const _story = 540.0;

  /// The bill with nothing written on it, [EndBill.sheet] in size: that of a night, or of the
  /// [dawn] after it.
  static Widget blank(bool dawn, [Widget? child]) => dawn
      ? Baked(bakeKey: 'leaf bill by day', bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52), full: EndBill.sheet, paint: _morning, child: child)
      : PaperSheet(seed: 75, torn: _torn, foldsY: const [.5], full: EndBill.sheet, child: child);

  /// Paints ahead all that is known of it before they go down on [day], but for the two
  /// papers: [blank]. What is left for the frame it comes in are the words of these two.
  static void prepare(double ratio, {required Day day, LeafArt? art}) {
    _TornOff.image(ratio, day, art);
    _StairsPainter.band(ratio, null);
    _StairsPainter.band(ratio, DayMark(day, steps: Cellar.values.length));
    _StairsPainter.warmth(ratio);
    MorningStamp.images(ratio, day);
    _Tell.slip(ratio, false);
  }

  /// No candle ever made a paper as white as this. The sun that is printed on it comes up
  /// behind the mark, that lies on the foot of the bill.
  static void _morning(Canvas c, Size s) {
    final r = Offset.zero & s;
    paintPaper(c, r, seed: 76, torn: _torn, age: .22);
    c
      ..save()
      ..clipPath(sheetPath(r, 76, torn: _torn))
      ..drawRect(r, Paint()..blendMode = BlendMode.screen..color = const Color(0xFF6E6048));
    const from = Offset(450, 617), rays = 44;
    final burst = Path();
    for (var i = 0; i < rays; i++) {
      final a = -math.pi + (i + .25) * math.pi / rays, b = a + math.pi / rays / 2;
      burst.addPolygon([for (final (way, far) in [(a, 60.0), (a, 900.0), (b, 900.0), (b, 60.0)]) from + Offset.fromDirection(way, far)], true);
    }
    c.drawPath(burst, Paint()..shader = ui.Gradient.radial(from, 800, const [Color(0xCCFFB92E), Color(0x80FFC84F), Color(0x2EFFD777)], const [.16, .45, 1]));
    // A line of gold round it all, down to where it was torn.
    for (final (inset, wide) in const [(13.0, 3.2), (20.0, 1.3)]) {
      c.drawPath(
        Path()..addPolygon([Offset(inset, r.bottom + 9), Offset(inset, inset), Offset(r.right - inset, inset), Offset(r.right - inset, r.bottom + 9)], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..color = const Color(0xD9A96A12),
      );
    }
    c.restore();
  }

  @override
  Widget paper(double foot) => blank(
    leaf.dawn,
    Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(left: 624, top: 18, child: _TornOff(leaf.day, art)),
        Positioned(
          left: 32,
          top: 7,
          width: MorningStamp.size.width,
          height: MorningStamp.size.height,
          child: leaf.dawn
              ? MorningStamp(leaf.day)
              : Semantics(
                  label: '${Rotulo.pararamNo} ${Rotulo.degrau(leaf.at)}, ${leaf.at.texto.nome}'.toLowerCase(),
                  child: ExcludeSemantics(
                    child: Center(child: BillStamp(Rotulo.degrau(leaf.at).toUpperCase(), over: Rotulo.pararamNo, under: leaf.at.texto.nome.toUpperCase(), color: BillStamp.house, angle: -.045, maxWidth: 540, size: 1.1)),
                  ),
                ),
        ),
        Positioned(
          left: 40,
          top: 202,
          width: _story,
          height: 130,
          child: Align(alignment: Alignment.centerLeft, child: Nickname(title, reason, maxWidth: _story, reasonLines: 2, tack: tack)),
        ),
        Positioned(left: 36, right: 36, top: 341, child: _Account(leaf, run)),
        if (onShare case final tell?) Positioned(left: 593, top: 207, width: _Tell.size.width, height: _Tell.reach, child: _Tell(onTap: tell, copied: copied)),
      ],
    ),
  );
}

/// The leaf itself, that came off the wall tonight, tacked to the corner of the bill.
class _TornOff extends StatelessWidget {
  final Day day;
  final LeafArt? art;
  const _TornOff(this.day, this.art);

  static const _wide = 214.0, _size = Size(_wide, .9 * _wide), _bleed = EdgeInsets.all(32);

  static Object _key(Day day, LeafArt? art) => ('leaf on the bill', day, art);
  static ui.Image image(double ratio, Day day, LeafArt? art) => Bakery.get(_key(day, art), _bleed.inflateRect(Offset.zero & _size), ratio, (c) => _paint(c, day, art));

  static void _paint(Canvas c, Day day, LeafArt? art) {
    c
      ..save()
      ..translate(_size.width / 2, _size.height / 2)
      ..rotate(.045)
      ..translate(-_size.width / 2, -_size.height / 2);
    paintTornLeaf(c, const Rect.fromLTWH(0, -.3 * _wide, _wide, leafTall * _wide), day, art: art, lift: 8);
    paintTack(c, const Offset(_wide / 2, .06 * _wide), 12, seed: 7);
    c.restore();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: day.data,
    child: Baked(bakeKey: _key(day, art), bleed: _bleed, paint: (c, s) => _paint(c, day, art), child: SizedBox.fromSize(size: _size)),
  );
}

/// What it comes to: how often they stepped in as they should, the days in a row, and the
/// stairs in one line, on the red of the calendar. Its flames catch one after the other, down
/// to where these two stopped; and then the house draws its line under the figure, if it is
/// better than what two coins would have made.
class _Account extends StatefulWidget {
  final DayMark mark;
  final int? run;
  const _Account(this.mark, this.run);

  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> with SingleTickerProviderStateMixin {
  /// When the first flame catches, after the bill was put there, how long it is until the
  /// next one does, how long each of them flares up, and how long a line takes.
  static const _wait = 1060, _each = 105, _flare = 560, _line = 420;
  int get _lit => widget.mark.at.index + 1;
  int get _down => _wait + _each * _lit + 260;
  int get _all => _down + math.max(_line, _flare);
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: _all))..addListener(_hear);
  int _caught = 0;
  bool _drawn = false;

  double get _ms => _c.value * _all;
  bool get _well => widget.mark.asked > 0 && widget.mark.inTune * 2 > widget.mark.asked;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  void _hear() {
    final n = ((_ms - _wait) / _each).ceil().clamp(0, _lit);
    if (n > _caught) {
      _caught = n;
      UiSounds.play(UiCue.tick, .35 + .6 * n / 8);
    }
    if (_drawn || !_well || _ms < _down) return;
    _drawn = true;
    UiSounds.play(UiCue.cardSlide, .35);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _press(String text, TextStyle style, [Color? color]) => WorkedText(text, style: style, craft: Craft.letterpress, color: color, capBox: true);

  Widget _tuned(BuildContext context) {
    final m = widget.mark, said = Rotulo.deTantas(m.inTune, m.asked), at = said.indexOf(' '), red = lit(Tone.redInk, CoreSpace.lightOf(context));
    return Semantics(
      container: true,
      label: '${Rotulo.sintonia}: $said',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _press(Rotulo.sintonia, Face.title(46), Tone.redInk),
            const SizedBox(width: 18),
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) => CustomPaint(foregroundPainter: _well ? PencilLines(((_ms - _down) / _line).clamp(0, 1), 1, red) : null, child: child),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 9,
                children: [_press(said.substring(0, at), Face.title(54)), _press(said.substring(at + 1), Face.title(46))],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 40,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const SizedBox(width: 4),
            if (widget.mark.asked > 0) _tuned(context),
            const Spacer(),
            if (widget.run case final days? when days > 0) ...[
              // As it says over their page of the ledger.
              Baked(
                bakeKey: 'leaf run',
                bleed: const EdgeInsets.all(8),
                paint: (c, s) => work(c, Offset.zero & s, (c, p) => c.drawPath(firePath(40).shift(Offset(s.width / 2, s.height)), p), Craft.letterpress, color: const Color(0xFF961410), size: 40),
                child: const SizedBox(width: 30, height: 40),
              ),
              const SizedBox(width: 9),
              WorkedText(Rotulo.diasSeguidos(days), style: Face.body(41, weight: 820, height: 1), craft: Craft.letterpress, maxWidth: 360),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
      const SizedBox(height: 17),
      CustomPaint(
        size: _StairsPainter.size,
        painter: _StairsPainter(_c, _wait, _each, _flare, _all, widget.mark, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)),
      ),
    ],
  );
}

class _StairsPainter extends CustomPainter {
  final Animation<double> clock;
  final int wait, each, flare, all;
  final DayMark mark;
  final double ratio;
  final Color light;
  _StairsPainter(this.clock, this.wait, this.each, this.flare, this.all, this.mark, this.ratio, this.light) : super(repaint: Listenable.merge([clock, Grit.epoch]));

  static const size = Size(828, 80), _row = Rect.fromLTWH(22, 7, 784, 66), _step = 98.0;
  static final _box = (Offset.zero & size).inflate(10), _glow = Rect.fromCircle(center: Offset.zero, radius: 90);

  /// The red bar with the flames of [mark] on it, or with all of them out.
  static ui.Image band(double ratio, DayMark? mark) => Bakery.get(('leaf stairs', mark?.at, mark?.dawn), _box, ratio, (c) {
    final bar = Offset.zero & size;
    work(c, bar, (c, p) => c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(9)), p), Craft.letterpress, color: const Color(0xFF961410), size: 44);
    if (mark?.dawn ?? false) {
      c.drawRRect(RRect.fromRectAndRadius(bar.deflate(5), const Radius.circular(5)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.2..color = const Color(0xFFF2B63C));
    }
    if (mark != null) return paintFlames(c, _row, mark);
    for (var i = 0; i < 8; i++) {
      final flame = firePath(_row.height, heart: false).shift(_foot(i));
      c
        ..drawPath(flame.shift(const Offset(0, 3.4)), Paint()..color = const Color(0x4DFFC9A8))
        ..drawPath(flame, Paint()..color = const Color(0xFF570B09));
    }
  });
  static Offset _foot(int i) => Offset(_row.left + (i + .5) * _step, _row.bottom);

  /// The light of a flame that sees the sun.
  static ui.Image warmth(double ratio) => Bakery.get('leaf warmth', _glow, ratio * .5, (c) {
    c.drawCircle(Offset.zero, 90, Paint()..shader = ui.Gradient.radial(Offset.zero, 90, const [Color(0xF2FFE9A8), Color(0x80FFB23A), Color(0x00FF8A1E)], const [0, .36, 1]));
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ms = clock.value * all - wait, n = mark.at.index + 1, lit = band(ratio, mark), done = ms >= n * each + flare;
    if (done) return Bakery.draw(canvas, lit, _box, light: light);
    Bakery.draw(canvas, band(ratio, null), _box, light: light);
    for (var i = 0; i < n && ms > i * each; i++) {
      final t = math.min(1.0, (ms - i * each) / flare), k = math.pow(1 - t, 2).toDouble(), at = _foot(i).translate(0, -_row.height * .4);
      canvas
        ..save()
        ..clipRect(Rect.fromCenter(center: at, width: _step, height: 140));
      Bakery.draw(canvas, lit, _box, opacity: math.min(1, t * 7), light: light);
      canvas.restore();
      if (mark.dawn) {
        final warm = warmth(ratio);
        canvas.drawImageRect(
          warm,
          Offset.zero & Size(warm.width.toDouble(), warm.height.toDouble()),
          _glow.shift(at),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..blendMode = BlendMode.plus
            ..color = Color.fromRGBO(0, 0, 0, k),
        );
      } else {
        ColdFire.burn(canvas, at, 24, ratio, power: .8 * k);
      }
    }
  }

  @override
  bool shouldRepaint(_StairsPainter old) => old.mark != mark || old.ratio != ratio || old.light != light;
}

/// What is stuck on the bill of those who saw the sun, where any other has a rubber stamp:
/// one of the kind the post prints for great days, with the teeth it was torn along. Its
/// letters are of gold leaf, and the light runs over them now and then.
class MorningStamp extends StatefulWidget {
  final Day day;
  const MorningStamp(this.day, {super.key});

  static const size = Size(556, 184);
  static const _turn = -.028, _fall = 150, _shine = 1300;

  /// It leans, and throws a shadow.
  static final _box = Rect.fromCenter(center: Offset.zero, width: 640, height: 280);

  /// The stamp of [day], and what of it is gold.
  static (ui.Image, ui.Image) images(double ratio, Day day) => (
    Bakery.get(('morning stamp', day), _box, ratio, (c) => _print(c, day)),
    Bakery.get('morning gold', _box, ratio, (c) {
      c.rotate(_turn);
      _gold(c, Paint()..color = const Color(0xFFFFE9A8));
    }),
  );

  static final _all = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height), _field = _all.deflate(16);
  static final _word = Label(Rotulo.amanheceu, Face.title(92, spacing: 3), maxWidth: 480);
  static const _middle = -2.0;
  static Offset get _wordAt => Offset(-_word.width / 2, _middle - _word.capMiddle);

  /// Everything on it that is gold: the word, the line round the picture, and the sun.
  static void _gold(Canvas c, Paint p) {
    _word.stampAt(_wordAt)(c, p);
    c.drawRect(
      _field.deflate(5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = p.color
        ..shader = p.shader,
    );
    c
      ..save()
      ..clipRect(_field.deflate(6))
      ..drawCircle(_field.bottomCenter, _sun, p)
      ..restore();
  }

  static const _sun = 35.0;

  static void _print(Canvas c, Day day) {
    c.rotate(_turn);
    // Torn off a sheet of them, tooth by tooth.
    final holes = Path();
    for (final (wide, from, to) in [
      (true, _all.topLeft, _all.topRight),
      (true, _all.bottomLeft, _all.bottomRight),
      (false, _all.topLeft, _all.bottomLeft),
      (false, _all.topRight, _all.bottomRight),
    ]) {
      final n = wide ? 28 : 9;
      for (var i = wide ? 0 : 1; i <= n - (wide ? 0 : 1); i++) {
        holes.addOval(Rect.fromCircle(center: Offset.lerp(from, to, i / n)!, radius: 6));
      }
    }
    final paper = pathOp(PathOperation.difference, Path()..addRect(_all), holes);
    paintShadow(c, paper, lift: 9);
    c.drawPath(paper.shift(const Offset(0, 1.8)), Paint()..color = const Color(0xFFAA8A56));
    paintPaper(c, _all, seed: 61, age: .06, thickness: 0, outline: paper, shadow: false);
    c.drawPath(paper, Paint()..color = const Color(0x8CFFFDF4));

    // The picture: the sun comes up at the foot of it, in the reds of the calendar.
    final sun = _field.bottomCenter;
    c
      ..save()
      ..clipRect(_field)
      ..drawRect(_field, Paint()..shader = ui.Gradient.radial(sun, 300, const [Color(0xFFE8781C), Color(0xFFB02D17), Color(0xFF831511), Color(0xFF560A10)], const [.1, .26, .55, 1]));
    const rays = 23;
    final burst = Path();
    for (var i = 0; i < rays; i++) {
      final a = -math.pi + (i + .25) * math.pi / rays, b = a + math.pi / rays / 2;
      burst.addPolygon([sun, sun + Offset.fromDirection(a, 420), sun + Offset.fromDirection(b, 420)], true);
    }
    c
      ..drawPath(burst, Paint()..shader = ui.Gradient.radial(sun, 300, const [Color(0xB3FFC54A), Color(0x4DFF9A2E), Color(0x26FF8A2E)], const [.1, .4, 1]))
      ..restore();

    void small(String text, Offset at, double wide) {
      final l = Label(text, Face.title(36, spacing: 1.5), maxWidth: wide), to = Offset(at.dx - l.width / 2, at.dy - l.capMiddle);
      l
        ..stampAt(to.translate(0, 1.6))(c, Paint()..color = const Color(0xB3240305)..style = PaintingStyle.stroke..strokeWidth = 5..strokeJoin = StrokeJoin.round)
        ..stampAt(to)(c, Paint()..color = const Color(0xFFFFF1CE));
    }

    small(Rotulo.paraVoces, Offset(0, _field.top + 25), 400);
    // The day stands on both sides of the sun: "28 DE" and "DEZEMBRO".
    final date = day.data.toUpperCase(), cut = date.lastIndexOf(' '), half = (_field.width - 10) / 2 - _sun;
    small(date.substring(0, cut), Offset(-_sun - half / 2 + 2, _field.bottom - 24), half - 14);
    small(date.substring(cut + 1), Offset(_sun + half / 2 - 2, _field.bottom - 24), half - 14);

    // The gold lies on its own dark ground, and takes the light in bands.
    final area = Rect.fromLTRB(_field.left, _middle - _word.cap * .4, _field.right, _middle + _word.cap * .42);
    for (final (dy, wide, color) in const [(4.0, 9.0, Color(0xB31D0203)), (0.0, 8.0, Color(0xFF2E0507))]) {
      _word.stampAt(_wordAt.translate(0, dy))(c, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = wide..strokeJoin = StrokeJoin.round);
    }
    c.saveLayer(_box, Paint());
    _gold(c, Paint()..color = const Color(0xFFF2B63C));
    c
      ..drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.linear(area.topCenter, area.bottomCenter, const [Color(0xFFFFF9DC), Color(0xFFFFDF82), Color(0xFFF2B234), Color(0xFFFFF3C2), Color(0xFFF5BE4A), Color(0xFFE39A24)], const [0, .3, .52, .56, .78, 1]),
      )
      ..drawRect(
        Rect.fromCircle(center: sun, radius: _sun),
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.radial(sun, _sun, const [Color(0xFFFFFBE4), Color(0xFFFFE07A), Color(0xFFF5B030)], const [0, .55, 1]),
      )
      ..restore();
  }

  @override
  State<MorningStamp> createState() => _MorningStampState();
}

class _MorningStampState extends State<MorningStamp> with SingleTickerProviderStateMixin {
  static final _hit = BillStamp.hit.inMilliseconds, _all = _hit + MorningStamp._shine;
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
    UiSounds.play(UiCue.stamp);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${Rotulo.paraVoces}: ${Rotulo.amanheceu}, ${widget.day.data}'.toLowerCase(),
    child: SweepClock(
      every: const Duration(milliseconds: 4600),
      phase: .4,
      builder: (context, sweep) => CustomPaint(painter: _MorningPainter(_c, sweep, widget.day, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
    ),
  );
}

class _MorningPainter extends CustomPainter {
  final AnimationController clock;
  final ValueNotifier<double> sweep;
  final Day day;
  final double ratio;
  final Color light;
  _MorningPainter(this.clock, this.sweep, this.day, this.ratio, this.light) : super(repaint: Listenable.merge([clock, sweep, Grit.epoch]));

  @override
  void paint(Canvas canvas, Size size) {
    final ms = clock.value * _MorningStampState._all - _MorningStampState._hit, box = MorningStamp._box;
    if (ms < -MorningStamp._fall - 260) return;
    final (stamp, gold) = MorningStamp.images(ratio, day);
    final src = Offset.zero & Size(gold.width.toDouble(), gold.height.toDouble());
    void shine(double much) => canvas.drawImageRect(
      gold,
      src,
      box,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(0, 0, 0, much),
    );

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2);
    if (ms < 0) {
      final t = Curves.easeInCubic.transform((1 + ms / MorningStamp._fall).clamp(0.0, 1.0));
      canvas.scale(1.7 - .7 * t);
      Bakery.draw(canvas, stamp, box, opacity: math.max(1 / 255, t), light: light);
    } else {
      Bakery.draw(canvas, stamp, box, light: light);
      final flash = math.pow(1 - math.min(1.0, ms / MorningStamp._shine), 2.2).toDouble();
      if (flash > .004) shine(flash);
      if (sweep.value > 0 && ms > MorningStamp._shine) {
        final x = -360 + 720 * sweep.value;
        for (final (wide, much) in const [(74.0, .22), (44.0, .3), (18.0, .45)]) {
          canvas
            ..save()
            ..clipPath(Path()..addPolygon([Offset(x - wide + 34, -130), Offset(x + wide + 34, -130), Offset(x + wide - 34, 130), Offset(x - wide - 34, 130)], true));
          shine(much);
          canvas.restore();
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MorningPainter old) => old.day != day || old.ratio != ratio || old.light != light;
}

/// A slip of the pad that orders are taken on, for whoever wants to tell somebody else. It is
/// small, and out of the way of the one that ends it all; the finger has [reach] to hit.
class _Tell extends StatelessWidget {
  final VoidCallback onTap;
  final bool copied;
  const _Tell({required this.onTap, required this.copied});

  /// 48 dp on a phone of 360.
  static const reach = 134.0, size = Size(280, 98);
  static const _ink = Color(0xFF16306E), _bleed = EdgeInsets.fromLTRB(30, 20, 30, 44);
  static ui.Image slip(double ratio, bool copied) => Bakery.get(('leaf tell', copied), _bleed.inflateRect(Offset.zero & size), ratio, (c) => _paint(c, size, copied));

  static void _paint(Canvas c, Size s, bool copied) {
    final r = Offset.zero & s, sheet = sheetPath(r, 64, torn: const {AxisDirection.left}, tear: 4);
    c
      ..save()
      ..translate(s.width / 2, s.height / 2)
      ..rotate(-.02)
      ..translate(-s.width / 2, -s.height / 2);
    paintPaper(c, r, seed: 64, torn: const {AxisDirection.left}, age: .1, thickness: 1.6, outline: sheet);
    c.drawPath(sheet, Paint()..color = const Color(0x73FFFDF6));
    c
      ..save()
      ..clipPath(sheet);
    for (final y in const [30.0, 67.0]) {
      c.drawRect(Rect.fromLTWH(0, y + 13, s.width, 1.6), Paint()..color = const Color(0x3D4470B8));
    }
    c.restore();
    final pen = Paint()..color = _ink;
    if (!copied) {
      // Away from here.
      c
        ..drawPath(penLine([for (var i = 0; i <= 20; i++) Offset(14 + 32 * i / 20, 72 - 38 * math.sin(i / 20 * math.pi / 2))], 6.5), pen)
        ..drawPath(penLine([for (var i = 0; i <= 8; i++) Offset(29 + 21 * i / 8, 22 + 12 * i / 8)], 6.5), pen)
        ..drawPath(penLine([for (var i = 0; i <= 8; i++) Offset(50 - 14 * i / 8, 34 + 20 * i / 8)], 6.5), pen);
    }
    final say = Label(copied ? Rotulo.contarCopiado : Rotulo.contarParaAlguem, Face.body(36, weight: 780, height: 1.03), maxWidth: copied ? 262 : 214, maxHeight: 80, maxLines: 2, align: copied ? TextAlign.center : TextAlign.left);
    say.paint(c, Offset(copied ? (s.width - say.width) / 2 : 61, (s.height - say.height) / 2 - 1), Craft.letterpress, color: _ink);
    c.restore();
  }

  @override
  Widget build(BuildContext context) => Entrance(
    order: 11,
    distance: -60,
    child: Pressable(
      onTap: onTap,
      label: copied ? Rotulo.contarCopiado : Rotulo.contarParaAlguem,
      builder: (context, sink) => Center(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(0, 3 * sink, 0, 1)
            ..scaleByDouble(1 - .03 * sink, 1 - .03 * sink, 1, 1),
          child: Baked(bakeKey: ('leaf tell', copied), bleed: _bleed, paint: (c, s) => _paint(c, s, copied), child: SizedBox.fromSize(size: size)),
        ),
      ),
    ),
  );
}
