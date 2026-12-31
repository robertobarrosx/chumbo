import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../content/modos.dart';
import '../../content/rotulos.dart';
import '../../game/rules.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../deck.dart';
import '../icons.dart';
import '../lettering.dart';
import '../letters/house_poster.dart';
import '../letters/key_switch.dart';
import '../mode_emblems.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'shared.dart';

/// Order of the posters: the duel first, then from the quickest to learn. The
/// house comes last, and until its letter has been read it hangs the wrong way
/// round.
const modeOrder = [GameMode.classic, GameMode.quick, GameMode.bluff, GameMode.chaos, GameMode.wager, GameMode.house];

/// Six posters, one for each way to play. Transparent over the room; works
/// upside down too (see [Flipped]) for whoever lost and chooses the next one.
class ModeScreen extends StatefulWidget {
  final GameMode selected;
  final ValueChanged<GameMode> onSelect;
  final void Function(GameMode mode) onConfirm;
  final VoidCallback onBack;

  /// Takes the place of the title: "Cinza escolhe".
  final String? chooser;

  /// Whether the house plays already (`Gift.house`). Until then its poster is
  /// turned to the wall: one can look at it, but nobody is told that it was
  /// chosen and there is nothing to confirm.
  final bool house;

  /// Until then, for whoever has answered its question: how many matches there are left. They
  /// know the house by now, and find its name on the poster and a band round it. Null while
  /// it is nobody they have met.
  final int? houseIn;

  /// A law with every load of the plain tables (`Gift.lawful`): a lock on the
  /// brass that holds the foot of their posters. Null leaves it out.
  final bool? lawful;
  final ValueChanged<bool>? onLawful;
  const ModeScreen({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onConfirm,
    required this.onBack,
    this.chooser,
    this.house = false,
    this.houseIn,
    this.lawful,
    this.onLawful,
  });

  @override
  State<ModeScreen> createState() => _ModeScreenState();
}

class _ModeScreenState extends State<ModeScreen> {
  /// In front of the poster that is not to be had yet.
  late bool _wall = widget.selected == GameMode.house && !widget.house;

  /// How far the brass reaches up over the paper, and down from there.
  static const _grip = 14.0, _foot = KeySwitch.height - _grip;

  Widget _page(int i, double h) {
    final m = modeOrder[i], lawful = widget.lawful, shut = m == GameMode.house && !widget.house;
    final poster = ModePoster(m, shut: shut, wait: shut ? widget.houseIn : null, foot: lawful == null ? 0 : _grip + 10);
    if (lawful == null) return poster;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(left: 0, right: 0, top: 0, height: h, child: poster),
        if (m.plain)
          Positioned(
            left: (760 - KeySwitch.width) / 2,
            top: h - _grip,
            child: KeySwitch(value: lawful, label: Rotulo.comLeis, detail: Rotulo.comLeisDetalhe, onChanged: (on) => widget.onLawful?.call(on)),
          ),
      ],
    );
  }

  void _turn(int i) {
    final m = modeOrder[i], wall = m == GameMode.house && !widget.house;
    if (wall != _wall) setState(() => _wall = wall);
    if (!wall) widget.onSelect(m);
  }

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final chooser = widget.chooser, selected = widget.selected;
      final top = core.safe.top + 30, floor = core.height - core.safe.bottom - 44 - 76 * core.tall;
      final confirm = floor - 186, belt = confirm - 34 - Belt.height, under = top + ScreenHead.height + 26;
      final foot = widget.lawful == null ? 0.0 : _foot, room = belt - 40 - under - foot, h = math.min(1330.0, room), at = under + (room - h) * .5;
      final i = _wall ? modeOrder.length - 1 : modeOrder.indexOf(selected);
      return Stack(
        children: [
          Positioned(left: core.left, width: 1000, top: top, child: ScreenHead(title: chooser ?? Rotulo.modos, onBack: widget.onBack)),
          Positioned(
            left: 0,
            right: 0,
            top: at,
            height: h + foot,
            child: Entrance(
              distance: 260,
              child: Deck(
                count: modeOrder.length,
                index: i,
                card: Size(760, h + foot),
                onIndex: _turn,
                builder: (context, i) => _page(i, h),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: belt,
            child: Entrance(order: 3, child: Center(child: Belt(count: modeOrder.length, index: i, onIndex: _turn))),
          ),
          Positioned(
            left: core.left + 200,
            width: 600,
            top: confirm,
            child: Entrance(
              order: 4,
              child: PlateButton(label: Rotulo.confirmar.toUpperCase(), onTap: _wall ? null : () => widget.onConfirm(selected), height: 172, sweep: !_wall, grand: true),
            ),
          ),
        ],
      );
    },
  );
}

/// Where things go on a bill. The words come first: the longest of them has
/// to end above the wax, and all the bills share the same lines so nothing jumps
/// from one to the next. The picture takes what is left.
class BillPlan {
  /// Radius of the seal; the blob never spills further than [_spill] times it.
  static const wax = 84.0, _spill = 1.1;
  final Size size;

  /// What something else covers of the lower edge: the seal keeps above it.
  final double foot;
  late final Offset seal;
  late final Rect art, words;
  late final double name, nameMiddle, rule;

  BillPlan(this.size, {this.foot = 0}) {
    final roomy = ((size.height - foot - 1000) / 330).clamp(0.0, 1.0), tallest = GameMode.values.map((m) => _say(m).height).reduce(math.max);
    seal = Offset(size.width - 128, size.height - 88 - foot);
    name = 150 + 14 * roomy;
    // From the wax upwards: words, rule, name, picture.
    const band = 142.0, least = 210.0;
    final half = name * .37, over = half * 2 + 46 + 10 * roomy + 26 + 8 * roomy + 20, floor = seal.dy - wax * _spill - 10;
    final top = math.max(floor - tallest - 10 * roomy, band + least + over);
    words = Rect.fromLTRB((size.width - 628) / 2, top, (size.width + 628) / 2, floor);
    rule = top - 26 - 8 * roomy;
    nameMiddle = rule - 46 - 10 * roomy - half;
    art = Rect.fromLTRB(38, band, size.width - 38, nameMiddle - half - 20);
  }

  static Label _say(GameMode m, [double height = double.infinity]) => Label(m.texto.descricao, Face.body(39, weight: 620, height: 1.22), maxWidth: 628, maxHeight: height, maxLines: 5, align: TextAlign.center);

  /// The description and where its top-left corner goes.
  (Label, Offset) say(GameMode m) {
    final l = _say(m, words.height);
    return (l, Offset(words.center.dx - l.width / 2, words.top + (words.height - l.height) * .42));
  }
}

/// A bill printed in two inks and sealed with the wax of the mode. Fills the
/// box it is given: 760 wide, 940 to 1330 tall.
///
/// The house has a bill of its own, black and blue; while it is [shut] that is a
/// [ShutPoster], with so many matches to [wait].
class ModePoster extends StatelessWidget {
  final GameMode mode;
  final bool shut;
  final int? wait;

  /// What of the lower edge is under a bar ([BillPlan.foot]).
  final double foot;
  const ModePoster(this.mode, {super.key, this.shut = false, this.wait, this.foot = 0});

  @override
  Widget build(BuildContext context) {
    if (shut) return ShutPoster(wait: wait, foot: foot);
    final t = mode.texto;
    return Semantics(
      label: '${t.nome}. ${t.gancho} ${t.descricao} ${t.duracao}.${t.seloFrente ? ' ${Rotulo.melhorFrente}.' : ''}',
      child: Baked(bakeKey: ('poster', mode, foot), bleed: const EdgeInsets.fromLTRB(56, 28, 56, 84), paint: _paint),
    );
  }

  void _paint(Canvas c, Size s) {
    if (mode == GameMode.house) return paintHousePoster(c, s, foot: foot);
    final t = mode.texto, color = modeColor(mode), r = Offset.zero & s, plan = BillPlan(s, foot: foot);
    final sheet = sheetPath(r, 300 + mode.index, wear: 2.2);
    paintShadow(c, sheet, lift: 24);
    paintPaper(c, r, seed: 210 + mode.index, age: .82, thickness: 4, outline: sheet, shadow: false, foldsY: const [.5]);

    // Everything printed stays inside the frame.
    final frame = RRect.fromRectAndRadius(r.deflate(26), const Radius.circular(12)), field = frame.deflate(12);
    const band = 104.0;
    final art = plan.art, at = Offset(s.width / 2, art.center.dy - 2);
    final big = math.min(art.height * .455, 262.0);

    // Broad pale rays behind the emblem, in the second ink.
    c.save();
    c.clipRect(art);
    final rays = Path();
    const n = 18;
    for (var i = 0; i < n; i++) {
      final a = (i + .25) * 2 * math.pi / n, b = (i + .75) * 2 * math.pi / n;
      rays.addPolygon([at + Offset(math.cos(a), math.sin(a)) * big * .7, at + Offset(math.cos(a), math.sin(a)) * 900, at + Offset(math.cos(b), math.sin(b)) * 900, at + Offset(math.cos(b), math.sin(b)) * big * .7], true);
    }
    work(c, art, (cv, p) => cv.drawPath(rays, p), Craft.rubber, color: Color.lerp(color, Tone.paper, .62), size: 80);
    c.restore();

    void print(Rect area, Stamp stamp, {Color? ink, double size = 40}) => work(c, area, stamp, Craft.letterpress, color: ink, size: size);
    print(r, (cv, p) {
      for (final (rr, w) in [(frame, 7.0), (field, 2.0)]) {
        cv.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..color = p.color
            ..maskFilter = p.maskFilter
            ..blendMode = p.blendMode,
        );
      }
    }, ink: color);

    // The hook, reversed out of a solid band.
    final strip = Rect.fromLTRB(field.left + 9, field.top + 9, field.right - 9, field.top + band);
    print(strip, (cv, p) => cv.drawRect(strip, p), ink: color, size: 60);
    final hook = Label(t.gancho, Face.body(43, weight: 760, italic: true), maxWidth: strip.width - 44);
    hook.stampAt(Offset(strip.center.dx - hook.width / 2, strip.center.dy - hook.height / 2))(c, Paint()..color = const Color(0xFFF8EBCB));

    final emblem = modeArt(mode), place = (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(big / 100, big / 100, 1, 1)).storage, area = Rect.fromCircle(center: at, radius: big * 1.2);
    final ink = emblem.ink.transform(place), accent = emblem.accent.transform(place);
    print(area, (cv, p) => cv.drawPath(accent, p), ink: color, size: 60);
    print(area, (cv, p) => cv.drawPath(ink, p), size: 60);

    // Wood type in two colours, a little out of register.
    final name = Label(t.nome, Face.title(plan.name), maxWidth: 640);
    final nameAt = Offset((s.width - name.width) / 2, plan.nameMiddle - name.capMiddle);
    print(nameAt & name.size, (cv, p) => name.stampAt(nameAt.translate(5, 6))(cv, p), ink: Color.lerp(color, Tone.paper, .12), size: name.cap);
    name.paint(c, nameAt, Craft.letterpress);
    final rule = rulePath(Offset(s.width / 2, plan.rule), 520);
    print(Rect.fromLTWH(100, plan.rule - 12, 560, 24), (cv, p) => cv.drawPath(rule, p), ink: color, size: 30);
    final (say, sayAt) = plan.say(mode);
    say.paint(c, sayAt, Craft.letterpress);

    // The foot: how long it takes, and the seal.
    final seal = plan.seal, time = Label(t.duracao, Face.body(39, weight: 780), maxWidth: 300);
    paintGlyph(c, Glyph.clock, Rect.fromCenter(center: Offset(field.left + 58, seal.dy), width: 60, height: 60), Craft.letterpress, color: color);
    time.paint(c, Offset(field.left + 104, seal.dy - time.height / 2), Craft.letterpress);
    if (t.seloFrente) paintFaceStamp(c, Offset(field.right - 128, art.bottom - 52));
    paintWax(c, seal, BillPlan.wax, seed: 30 + mode.index, wax: color);
    const k = BillPlan.wax * .6 / 100;
    final die = emblem.whole.transform((Matrix4.translationValues(seal.dx, seal.dy, 0)..scaleByDouble(k, k, 1, 1)).storage);
    work(c, Rect.fromCircle(center: seal, radius: 60), (cv, p) => cv.drawPath(die, p), Craft.embossed, color: Color.lerp(color, const Color(0xFFFFFFFF), .14), size: 40);
  }
}
