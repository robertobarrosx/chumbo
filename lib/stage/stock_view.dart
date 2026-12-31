import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../content/roteiro.dart';
import '../game/ledger.dart';
import '../game/letters.dart';
import '../ui/core_space.dart';
import '../ui/lettering.dart';
import '../ui/motion.dart';
import '../ui/screens/shared.dart';
import '../ui/sounds.dart';
import '../ui/theme.dart';
import '../ui/worked.dart';
import 'assets.dart';
import 'tacks.dart';

/// The stock of the gun from close by, on its end: a brass tack for every nickname
/// won at this table, in the order they came. The finger carries a flame over
/// them, and what it stops at is read on the tag below.
class StockScreen extends StatefulWidget {
  final GameAssets assets;
  final Ledger ledger;

  /// `GameAssets.stock` with as many tacks as there are. It is let go of here.
  final (ui.Image, ui.Image) wood;
  final VoidCallback onBack;
  const StockScreen({super.key, required this.assets, required this.ledger, required this.wood, required this.onBack});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

/// Where things go on a screen of so many units: the gun stands on its butt, with
/// the muzzle to the top, and the tag lies at its foot.
class StockPlan {
  static final _figures = tackPlaces.fold(tackPlaces.first & Size.zero, (r, p) => r.expandToInclude(p & Size.zero));

  /// The end of the title.
  final double under;
  final Rect tag;

  /// Units to a pixel of `gun.webp`.
  final double k;
  StockPlan._(this.under, this.tag, this.k);

  factory StockPlan(Size size, EdgeInsets safe) {
    final under = safe.top + 30 + ScreenHead.height, tag = Rect.fromLTWH(size.width / 2 - 440, size.height - safe.bottom - 48 - 404, 880, 404);
    return StockPlan._(under, tag, min(4.9, (tag.top - under - 70) / _figures.width));
  }

  Offset get middle => Offset(tag.center.dx, (under + tag.top) / 2);

  /// From a place on the screen to one in `gun.webp`, and back.
  Offset gun(Offset at) => _figures.center + Offset(middle.dy - at.dy, at.dx - middle.dx) / k;
  Offset screen(Offset px) => middle + Offset(px.dy - _figures.center.dy, _figures.center.dx - px.dx) * k;
}

class _StockScreenState extends State<StockScreen> with SingleTickerProviderStateMixin {
  late final _tacks = widget.ledger.tacks;
  late final Ticker _ticker;
  final _flame = _Flame();
  Duration _last = Duration.zero;

  /// The place being read, and whether a finger is on the wood.
  int? _at;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _flame.dispose();
    widget.assets.forget('stock');
    widget.wood.$1.dispose();
    widget.wood.$2.dispose();
    super.dispose();
  }

  void _tick(Duration t) {
    final dt = min((t - _last).inMicroseconds / 1e6, .05), time = t.inMicroseconds / 1e6;
    _last = t;
    // In nobody's hand it wanders over what is there to be seen.
    if (!_touched && _at == null) _flame.to = StockPlan._figures.center + Offset(74 * sin(time * .43), 52 * sin(time * .61 + 1));
    _flame.step(dt, time, _at == null ? null : tackPlaces[_at!]);
  }

  void _over(Offset px) {
    _touched = true;
    _flame.to = px;
    var best = 11.0;
    int? at;
    for (final (i, p) in tackPlaces.indexed) {
      final d = (p - px).distance;
      if (d < best) (best, at) = (d, i);
    }
    // Between two of them, the last one is still the one.
    if (at == null || at == _at) return;
    UiSounds.play(UiCue.tick, at < _tacks.length ? .8 : .35);
    setState(() => _at = at);
  }

  void _down(Offset px) {
    if (tackPlaces.every((p) => (p - px).distance > 16)) setState(() => _at = null);
    _over(px);
  }

  void _up() => _touched = false;

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final plan = StockPlan(core.size, core.safe);
      return Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _down(plan.gun(e.localPosition)),
              onPointerMove: (e) => _over(plan.gun(e.localPosition)),
              onPointerUp: (_) => _up(),
              onPointerCancel: (_) => _up(),
              child: RepaintBoundary(
                child: CustomPaint(painter: _StockPainter(widget.assets, widget.wood, _flame, plan), size: Size.infinite),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, top: 0, height: plan.under + 60, child: const Dusk()),
          Positioned.fromRect(
            rect: plan.tag,
            child: Entrance(
              distance: 220,
              lean: -.02,
              child: IgnorePointer(
                child: PaperSheet(
                  seed: 83,
                  torn: const {AxisDirection.up},
                  foldsX: const [.5],
                  child: AnimatedSwitcher(
                    duration: Pace.exit,
                    transitionBuilder: fades,
                    child: KeyedSubtree(key: ValueKey(_at), child: _read()),
                  ),
                ),
              ),
            ),
          ),
          Positioned(left: core.left, width: 1000, top: core.safe.top + 30, child: ScreenHead(title: Rotulo.coronha, onBack: widget.onBack)),
        ],
      );
    },
  );

  Widget _read() {
    final at = _at;
    if (at == null) return _Count(_tacks, together: widget.ledger.gifts.contains(Gift.house));
    if (at >= _tacks.length) return _Words(Rotulo.lugarVago, Rotulo.faltamTachas(totalDeApelidos - _tacks.length));
    final t = _tacks[at];
    return _Words(t.name, t.why, over: raridadeDe(t.name)?.nome, under: Rotulo.assinaTacha(t.who, dataDaCarta(t.at)));
  }
}

/// A nickname as it was given that night.
class _Words extends StatelessWidget {
  final String name, why;
  final String? over, under;
  const _Words(this.name, this.why, {this.over, this.under});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(48, 36, 48, 30),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        if (over case final text?) WorkedText(text, style: Face.body(35, weight: 640, italic: true), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: 780),
        WorkedText(name, style: Face.title(76), craft: Craft.letterpress, color: Tone.redInk, maxWidth: 780, capBox: true),
        WorkedText(why, style: Face.body(39, weight: 640, height: 1.14), craft: Craft.letterpress, color: Tone.ink, maxWidth: 780, maxHeight: 94, maxLines: 2, align: TextAlign.center),
        if (under case final text?) WorkedText(text, style: Face.hand(47), craft: Craft.pencil, maxWidth: 780),
      ],
    ),
  );
}

/// How many there are of each kind. The names that are missing are not told.
class _Count extends StatelessWidget {
  final List<Tack> tacks;

  /// The table for two against the house is open, and with it its nicknames.
  final bool together;
  const _Count(this.tacks, {required this.together});

  @override
  Widget build(BuildContext context) {
    final body = Face.body(38, weight: 660);
    return Padding(
      padding: const EdgeInsets.fromLTRB(48, 34, 48, 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          WorkedText(Rotulo.tachas(tacks.length), style: Face.title(70), craft: Craft.letterpress, color: Tone.redInk, maxWidth: 780, capBox: true),
          for (final MapEntry(key: kind, value: names) in apelidos.entries)
            if (kind != Raridade.dupla || together)
              Row(
                spacing: 14,
                children: [
                  WorkedText(kind.nome, style: body, craft: Craft.letterpress, color: Tone.ink, maxWidth: 560),
                  const Expanded(child: SizedBox(height: 4, child: CustomPaint(painter: _Dots()))),
                  WorkedText('${tacks.where((t) => names.contains(t.name)).length} de ${names.length}', style: body, craft: Craft.letterpress, color: Tone.ink, maxWidth: 200),
                ],
              ),
          WorkedText(tacks.isEmpty ? Rotulo.coronhaVazia : Rotulo.passeODedo, style: Face.body(35, weight: 620, italic: true), craft: Craft.letterpress, color: Tone.inkSoft, maxWidth: 780),
        ],
      ),
    );
  }
}

/// From a word to its figure.
class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas c, Size s) {
    final ink = Paint()..color = Tone.inkSoft.withValues(alpha: .7);
    for (var x = s.width; x > 0; x -= 13) {
      c.drawCircle(Offset(x, s.height + 7), 1.9, ink);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

/// The flame over the wood, in pixels of `gun.webp`, and the tack that shines.
class _Flame extends ChangeNotifier {
  Offset at = const Offset(205, 420), to = const Offset(205, 276);
  Offset pick = Offset.zero;
  double shine = 0, power = 0;

  void step(double dt, double time, Offset? on) {
    at += (to - at) * (1 - exp(-dt * 9));
    power += (1 - power) * (1 - exp(-dt * 2.4));
    burn = power * (.90 + .16 * noise1(time * 6.5, 3) + .06 * noise1(time * 17, 4));
    if (on != null && on != pick) {
      pick = on;
      shine = .2;
    }
    shine += ((on == null ? 0 : 1) - shine) * (1 - exp(-dt * 11));
    notifyListeners();
  }

  double burn = 0;
}

class _StockPainter extends CustomPainter {
  final GameAssets a;
  final (ui.Image, ui.Image) wood;
  final _Flame flame;
  final StockPlan plan;
  _StockPainter(this.a, this.wood, this.flame, this.plan) : super(repaint: flame);

  @override
  void paint(Canvas c, Size size) {
    if (a.bare) return;
    final (color, normal) = wood;
    const part = GameAssets.nearPart;
    final wide = part.size * plan.k, sh = a.fx('stock')
      ..setImageSampler(0, color, filterQuality: FilterQuality.medium)
      ..setImageSampler(1, normal, filterQuality: FilterQuality.medium);
    var i = 0;
    void f(double v) => sh.setFloat(i++, v);
    void place(Offset px) {
      f((px.dx - part.left) / part.width);
      f((px.dy - part.top) / part.height);
    }

    f(wide.width);
    f(wide.height);
    place(flame.at);
    // It comes down to the one being read, and leaves the others in the dark.
    f(.19 - .06 * flame.shine);
    f(2.3 * flame.burn);
    place(flame.pick);
    f(6.5 / part.width);
    f(flame.shine);
    final off = (part.center - StockPlan._figures.center) * plan.k;
    c
      ..translate(plan.middle.dx, plan.middle.dy)
      ..rotate(-pi / 2)
      ..translate(off.dx - wide.width / 2, off.dy - wide.height / 2)
      ..drawRect(Offset.zero & wide, Paint()..shader = sh);
  }

  @override
  bool shouldRepaint(_StockPainter old) => old.wood != wood || old.plan.k != plan.k || old.plan.middle != plan.middle;
}
