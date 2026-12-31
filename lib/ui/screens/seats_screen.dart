import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../content/modos.dart';
import '../../content/rotulos.dart';
import '../../game/rules.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../hud/seat_plate.dart';
import '../icons.dart';
import '../leaf.dart';
import '../lettering.dart';
import '../letters/hush_sign.dart';
import '../letters/key_switch.dart';
import '../mode_emblems.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'cellar_mouth.dart';
import 'shared.dart';
import 'turning_mat.dart';

/// The table before the match, seen from above: a name plate at each end, right
/// where the game keeps them, and the rules of the mode printed on a round beer
/// mat that covers the ring and turns to each of them. Transparent over the room.
class SeatsScreen extends StatefulWidget {
  /// Longest name that can be cut into a plate.
  static const nameLimit = 10;

  /// Person 0 sits at the bottom.
  final List<String> names;
  final void Function(int person, String name) onName;

  /// Draws a new pair of nicknames.
  final VoidCallback onShuffle;
  final VoidCallback onStart, onBack;
  final GameMode mode;

  /// Three lines; the ones of the first time in [mode] when empty.
  final List<String> rules;

  /// Whether the match will be worth something (`Gift.tab`): a lock on the
  /// table, where a pair that never opened that letter reads how to lay the
  /// phone. Null leaves it out, and so does the house: nobody loses to anybody.
  final bool? stakes;
  final ValueChanged<bool>? onStakes;

  /// `house`: the step of the cellar these two will sit at, the deepest one that is
  /// open, and the stairs themselves. While only the first step is open, and there is no
  /// [leaf], there is nothing to choose, and the mat stays.
  final Cellar depth, cellar;
  final ValueChanged<Cellar>? onDepth;
  final Stairs? well;

  /// `house`: the leaf of today, hung on the mouth of the stairs once for each person,
  /// what these two did with it if they have torn it, and whether it is what they are
  /// about to sit down to. It goes up when a step is chosen: [onDepth].
  final Day? leaf;
  final DayMark? torn;
  final bool leafChosen;
  final ValueChanged<bool>? onLeaf;
  final LeafArt? leafArt;

  /// Hangs the calendar on the wall of the phone as well, for the leaves to come. Null where it
  /// hangs already, or there is no such wall.
  final VoidCallback? onHang;

  /// Both people on the same edge of the phone: nothing is upside down.
  final bool sideBySide;
  const SeatsScreen({
    super.key,
    required this.names,
    required this.onName,
    required this.onShuffle,
    required this.onStart,
    required this.onBack,
    required this.mode,
    this.rules = const [],
    this.stakes,
    this.onStakes,
    this.depth = Cellar.door,
    this.cellar = Cellar.door,
    this.onDepth,
    this.well,
    this.leaf,
    this.torn,
    this.leafChosen = false,
    this.onLeaf,
    this.leafArt,
    this.onHang,
    this.sideBySide = false,
  });

  @override
  State<SeatsScreen> createState() => _SeatsScreenState();
}

class _SeatsScreenState extends State<SeatsScreen> with TickerProviderStateMixin {
  /// The plate in the hand of whoever holds the phone, on its way up or down.
  late final _lift = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), reverseDuration: const Duration(milliseconds: 300));

  /// Lifted gently; put back with a knock, so it is still moving when it lands.
  late final _way = CurvedAnimation(parent: _lift, curve: Curves.easeInOutCubic, reverseCurve: const Cubic(.35, .4, .6, 1));
  final _text = TextEditingController();
  final _focus = FocusNode();
  int? _who;
  bool _writing = false;

  /// The keyboard has come up since the plate was picked.
  bool _keys = false;

  /// The step somebody touched that is still shut, while its plate says so.
  Cellar? _shut;
  Timer? _reading;

  /// They have asked for the leaf that they tore already, and the plates say how it went.
  bool _asked = false;

  /// So long that another touch is an answer to [SeatsScreen.onHang], and not the second half
  /// of the same one.
  bool _offered = false;

  /// For as long as it takes to read, the plates of both people say something else.
  void _tell({Cellar? shut, bool leaf = false}) {
    _reading?.cancel();
    _offered = false;
    setState(() {
      _shut = shut;
      _asked = leaf;
    });
    void quiet() => setState(() {
      _shut = null;
      _asked = _offered = false;
    });
    if (leaf && widget.onHang != null) {
      _reading = Timer(const Duration(milliseconds: 700), () {
        _offered = true;
        _reading = Timer(const Duration(milliseconds: 3700), quiet);
      });
    } else if (shut != null || leaf) {
      _reading = Timer(const Duration(milliseconds: 2800), quiet);
    }
  }

  void _step(Cellar c) {
    if (_gone) return;
    final shut = c.index > widget.cellar.index;
    _tell(shut: shut ? c : null);
    if (!shut && (_day || c != widget.depth)) widget.onDepth?.call(c);
  }

  /// How far the leaf of today has come off, as [LeafPad] counts it. Both blocks have the
  /// same one: what a person pulls, the other sees going.
  late final _off = AnimationController.unbounded(vsync: this);

  /// What a finger has pulled so far, and whether the leaf was chosen when it came.
  double _pulled = 0;
  bool? _firm;

  /// It came off, and they are on their way down: whatever else a finger does until they are
  /// there would sit them down to something else.
  bool _gone = false;
  Timer? _down;

  /// They will sit down to the leaf of today.
  bool get _day => widget.leafChosen && widget.leaf != null && (widget.torn == null || _gone);

  void _touchLeaf() {
    if (_gone) return;
    if (widget.torn != null) {
      final hang = _offered ? widget.onHang : null;
      _tell(leaf: hang == null);
      return hang?.call();
    }
    _tell();
    UiSounds.sound('leaf_lift', or: UiCue.cardSlide, strength: .8);
    // Whoever touches it again is shown what it wants: it gives a little, and holds.
    widget.leafChosen ? _off.animateWith(SpringSimulation(Pace.key, 0, 0, 13)) : widget.onLeaf?.call(true);
  }

  /// The leaf goes with the finger, and comes off after a little more than half of its
  /// width. Not at the first pull, that only chooses it: there is one a day, and it takes
  /// both people down.
  void _pull(double? by) {
    if (widget.torn != null || _gone) return;
    if (by == null) {
      if (_off.value != 0) _off.animateWith(SpringSimulation(Pace.key, _off.value, 0, 0));
      _pulled = 0;
      _firm = null;
      return;
    }
    if (!(_firm ??= widget.leafChosen) && !widget.leafChosen && _pulled == 0) _touchLeaf();
    _pulled = math.max(0, _pulled + by);
    _off.value = math.min(_pulled / .56, _firm! ? 1 : .35);
    if (_off.value == 1) _start();
  }

  void _start() {
    // Whoever still had a finger on the button when the other one tore it is on the way
    // down already.
    if (_gone) return;
    if (!_day) return widget.onStart();
    _gone = true;
    UiSounds.sound('leaf_tear', or: UiCue.cardSlide);
    _off.animateTo(1, duration: const Duration(milliseconds: 130) * (1 - _off.value.clamp(0, 1)), curve: Curves.easeIn).then((_) => _off.animateTo(2, duration: const Duration(milliseconds: 460), curve: Curves.linear));
    // There is one a day: the lights wait until everybody has seen it come off.
    _down = Timer(const Duration(milliseconds: 380), () => widget.onStart());
  }

  void _pick(int person) {
    if (_who != null || _gone) return;
    UiSounds.play(UiCue.cardSlide);
    _text.value = TextEditingValue(text: widget.names[person], selection: TextSelection(baseOffset: 0, extentOffset: widget.names[person].length));
    setState(() {
      _who = person;
      _writing = true;
      _keys = false;
    });
    _lift.forward();
  }

  void _put() {
    final who = _who;
    if (who == null || !_writing) return;
    _writing = false;
    _focus.unfocus();
    final name = _text.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isNotEmpty && name != widget.names[who]) {
      UiSounds.play(UiCue.stamp, .6);
      widget.onName(who, name);
    }
    setState(() {});
    _lift.reverse().whenComplete(() {
      if (!mounted) return;
      UiSounds.play(UiCue.cardLand);
      setState(() => _who = null);
    });
  }

  @override
  void initState() {
    super.initState();
    // Hiding the keyboard any other way also puts the plate back.
    _focus.addListener(() {
      if (!_focus.hasFocus && _writing && _lift.isCompleted) _put();
    });
  }

  @override
  void dispose() {
    _reading?.cancel();
    _down?.cancel();
    _off.dispose();
    _way.dispose();
    _lift.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _side(int person) => person == 0 ? Rotulo.desteLado : Rotulo.doOutroLado;

  Widget _plate(int person) => _who == person
      ? const SizedBox.shrink()
      : GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => UiSounds.play(UiCue.press),
          onTap: () => _pick(person),
          child: Semantics(
            button: true,
            hint: Rotulo.seuNome,
            child: SeatPlate(name: widget.names[person], mood: SeatMood.active, state: _side(person), sign: Glyph.pencil),
          ),
        );

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final h = core.height, mid = h / 2, far = widget.sideBySide ? 0.0 : math.pi;
      // Where the game itself keeps the plates.
      final near = math.min(mid + 969, h - core.safe.bottom - 142), other = math.max(h - near - 135, core.safe.top + 7);
      final house = widget.mode == GameMode.house, stairs = house && (widget.cellar != Cellar.door || widget.leaf != null) ? widget.well : null;
      // The ring where the game will have it, or the mat over it. Whoever needs large
      // text gets a smaller one: the words of the steps are what there is to read.
      final large = stairs == null ? 0.0 : (StepPlate.enlarged(context) - 1) / .3;
      final r = stairs != null ? 352 + 104 * core.tall - 52 * large : 345 + 73 * core.tall, low = mid + (stairs != null ? r * CellarMouth.edge : r);
      final strip = stairs != null ? 160 + 66 * core.tall + 66 * large : (house ? 140.0 : 118.0), gap = (near - low - strip - 186) / 3, start = low + gap * 2 + strip;
      // The house has a sign for what comes before any other rule.
      final rules = [...widget.rules.isEmpty ? widget.mode.texto.primeiraVez : widget.rules]..remove(HushSign.text), stakes = house ? null : widget.stakes;
      // The leaf hangs where there is no step to touch: over the wall of the well, at the
      // left hand of each person, as large as that lets it be.
      final wide = math.min(240.0, 494 - .6 * r);
      // What each person has under the mat, or beside the stairs.
      final lay = stairs != null
          ? HudSlot(child: _says())
          : house
          ? const _Hush()
          : const _Lay(wide: 880);
      return Stack(
        children: [
          Positioned(left: core.left + 500 - r - 170, width: (r + 170) * 2, top: mid - r - 170, height: (r + 170) * 2, child: const Pool(color: Color(0xB3050201), core: .5)),
          // With the light of the table up, the wall is as pale as the words on it. The
          // shade keeps away from the mat, where there are flames to be seen.
          if (stairs == null)
            for (final y in [if (!widget.sideBySide) h - low - gap - strip / 2 - 25, low + gap + strip / 2 + 25])
              Positioned(left: core.left - 200, width: 1400, top: y - 150, height: 300, child: const Pool(color: Color(0x75050201), core: .55)),
          Positioned(
            left: core.left + 60,
            top: other,
            width: 880,
            height: 135,
            child: Entrance(order: 4, distance: -170, child: Transform.rotate(angle: far, child: _plate(1))),
          ),
          if (!widget.sideBySide)
            Positioned(
              left: core.left + 60,
              width: 880,
              top: h - low - gap - strip,
              height: strip,
              child: Entrance(order: 7, distance: -30, child: Transform.rotate(angle: math.pi, child: ExcludeSemantics(child: lay))),
            ),
          Positioned(
            left: core.left + 500 - r,
            top: mid - r,
            width: r * 2,
            height: r * 2,
            child: stairs != null
                ? CellarMouth(chosen: widget.depth, open: widget.cellar, all: _day, stairs: stairs, onTouch: _step)
                : Entrance(
                    arrival: Arrival.drop,
                    lean: -1.1,
                    onLand: () => UiSounds.play(UiCue.cardLand),
                    child: widget.sideBySide ? RulesMat(mode: widget.mode, rules: rules) : TurningMat(child: RulesMat(mode: widget.mode, rules: rules)),
                  ),
          ),
          Positioned(
            left: core.left + 60,
            width: 880,
            top: low + gap,
            height: strip,
            child: Entrance(
              order: 7,
              distance: 30,
              child: stakes == null
                  ? lay
                  : OverflowBox(
                      maxHeight: KeySwitch.height,
                      child: Center(
                        child: KeySwitch(value: stakes, label: Rotulo.valendo, detail: Rotulo.quemPerderDeve, onChanged: (on) => widget.onStakes?.call(on)),
                      ),
                    ),
            ),
          ),
          Positioned(
            left: core.left + 215,
            width: 570,
            top: start,
            child: Entrance(
              order: 8,
              child: PlateButton(label: stairs != null && (_day || widget.depth != Cellar.door) ? Rotulo.descer : 'SENTAR', onTap: _start, height: 176, sweep: true, grand: true),
            ),
          ),
          for (final (x, glyph, label, caption, tap) in [(121.0, Glyph.back, Rotulo.voltar, Rotulo.voltar, widget.onBack), (879.0, Glyph.chance, Rotulo.sortearNomes, Rotulo.sortear, () => _gone ? null : widget.onShuffle())])
            Positioned(
              left: core.left + x - 80,
              width: 160,
              top: start + 24,
              child: Entrance(
                order: 10,
                arrival: Arrival.drop,
                // The words need the room that only a long screen has.
                child: StudButton(glyph: glyph, label: label, caption: gap > 52 ? caption : null, captionWidth: 160, onTap: tap, diameter: 128),
              ),
            ),
          Positioned(
            left: core.left + 60,
            top: near,
            width: 880,
            height: 135,
            child: Entrance(order: 4, distance: 170, child: _plate(0)),
          ),
          // Over everything else, or it would fall under the plates.
          if (widget.leaf case final day? when stairs != null)
            for (final far in [if (!widget.sideBySide) true, false])
              Positioned(
                left: far ? null : core.left + 6,
                right: far ? core.left + 6 : null,
                width: wide,
                top: mid - wide * LeafPad.tall / 2,
                height: wide * LeafPad.tall,
                child: _block(day, far),
              ),
          if (_who != null) Positioned.fill(child: _hand(core, near, other)),
        ],
      );
    },
  );

  Widget _says() {
    if (_shut == null && (_day || _asked)) return DayPlate(key: ValueKey(_asked), day: widget.leaf!, mark: _asked ? widget.torn : null, nail: _asked && widget.onHang != null);
    final step = _shut ?? widget.depth;
    return StepPlate(key: ValueKey(step), step: step, open: widget.cellar);
  }

  Widget _block(Day day, bool far) {
    final block = Entrance(
      order: 9,
      arrival: Arrival.drop,
      lean: .1,
      onLand: far ? null : () => UiSounds.play(UiCue.cardLand, .7),
      // On its way down it is still the leaf they had, whatever is written about it already.
      child: LeafPad(day: day, torn: _gone ? null : widget.torn, chosen: widget.leafChosen, off: _off, art: widget.leafArt, onTap: _touchLeaf, onPull: _pull),
    );
    return far ? Transform.rotate(angle: math.pi, child: ExcludeSemantics(child: block)) : block;
  }

  /// The plate picked up from the table, over everything else.
  Widget _hand(CoreMetrics core, double near, double other) {
    final who = _who!, sight = core.height - core.keyboard.bottom, up = math.max(core.safe.top + 250, sight * .5 - 60);
    // On Android the "back" that hides the keyboard leaves the focus where it was.
    final keys = core.keyboard.bottom > 0;
    if (_keys && !keys && _writing) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _put() : null);
    _keys = keys;
    return AnimatedBuilder(
      animation: _lift,
      builder: (context, plate) {
        final t = _way.value, y = ui.lerpDouble(who == 0 ? near : other, up, t)!;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _put,
                child: ColoredBox(color: Color.fromRGBO(5, 2, 1, .93 * t)),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: up - 150,
              child: Opacity(opacity: Curves.easeIn.transform(_lift.value), child: Center(child: NightTitle('${Rotulo.seuNome}: ${_side(who).toLowerCase()}', size: 58, maxWidth: 800))),
            ),
            Positioned(
              left: core.left + 60,
              top: y,
              width: 880,
              height: 168,
              child: Transform.rotate(
                angle: who == 1 && !widget.sideBySide ? math.pi * (1 - t) : 0,
                child: Transform.scale(scale: 1 + .035 * math.sin(math.pi * t) + .03 * t, child: plate),
              ),
            ),
          ],
        );
      },
      child: _Engraver(text: _text, focus: _focus, onDone: _put),
    );
  }
}

/// What the house says before anybody sits down with it, and what there is to win.
class _Hush extends StatelessWidget {
  const _Hush();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 16,
    children: [
      const SizedBox(width: 688, height: 78, child: HushSign()),
      WorkedText(Rotulo.vencerAbrePorao, style: Face.body(38, weight: 620, italic: true, height: 1), craft: Craft.night, color: Tone.ivorySoft),
    ],
  );
}

/// How the phone goes on the table, in one line and a half.
class _Lay extends StatelessWidget {
  final double wide;
  const _Lay({required this.wide});

  @override
  Widget build(BuildContext context) => Center(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        const GlyphIcon(Glyph.faceToFace, size: 104, color: Tone.brassLight, craft: Craft.night),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            WorkedText(Rotulo.deitarCelular, style: Face.title(57), craft: Craft.night, maxWidth: wide - 140, capBox: true),
            WorkedText(Rotulo.guardanapo, style: Face.body(36, weight: 620, italic: true, height: 1), craft: Craft.night, color: Tone.ivorySoft, maxWidth: wide - 140),
          ],
        ),
      ],
    ),
  );
}

/// Brass under the graver: the name being cut, one hole filled per letter.
class _Engraver extends StatelessWidget {
  final TextEditingController text;
  final FocusNode focus;
  final VoidCallback onDone;
  const _Engraver({required this.text, required this.focus, required this.onDone});

  @override
  Widget build(BuildContext context) => GestureDetector(
    // Touching the plate itself never puts it back.
    onTap: focus.requestFocus,
    child: MetalPlate(
      seed: 12,
      corner: 30,
      lift: 26,
      tarnish: .7,
      child: Stack(
        children: [
          Positioned(
            left: 60,
            right: 168,
            top: 22,
            height: 96,
            child: Center(
              child: Semantics(
                enabled: true,
                label: Rotulo.seuNome,
                child: EditableText(
                  controller: text,
                  focusNode: focus,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: Face.title(84, color: const Color(0xFF241205)).copyWith(shadows: const [Shadow(color: Color(0xCCFFF0C4), offset: Offset(0, 2.2))]),
                  cursorColor: Tone.wax,
                  cursorWidth: 5,
                  cursorRadius: const Radius.circular(2),
                  backgroundCursorColor: Tone.brassDeep,
                  selectionColor: const Color(0x73FF9A3C),
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\p{M}\p{N} '.\-]", unicode: true)),
                    LengthLimitingTextInputFormatter(SeatsScreen.nameLimit),
                  ],
                  textScaler: TextScaler.noScaling,
                  onSubmitted: (_) => onDone(),
                ),
              ),
            ),
          ),
          Positioned(
            left: 60,
            right: 168,
            bottom: 26,
            height: 16,
            child: ValueListenableBuilder(
              valueListenable: text,
              builder: (context, v, _) => CustomPaint(painter: _Holes(v.text.characters.length)),
            ),
          ),
          Positioned(
            right: 34,
            top: 20,
            child: StudButton(glyph: Glyph.check, label: Rotulo.confirmar, onTap: onDone, diameter: 118),
          ),
        ],
      ),
    ),
  );
}

class _Holes extends CustomPainter {
  final int used;
  _Holes(this.used);

  @override
  void paint(Canvas canvas, Size size) {
    const n = SeatsScreen.nameLimit, step = 40.0;
    for (var i = 0; i < n; i++) {
      final at = Offset(size.width / 2 + (i - (n - 1) / 2) * step, size.height / 2), on = i < used;
      canvas.drawPath(lozenge(at.translate(0, 1.6), 14, 14), Paint()..color = const Color(0xB3FFF0C4));
      canvas.drawPath(lozenge(at, 14, 14), Paint()..color = on ? Tone.wax : const Color(0xFF4A2B0C));
    }
  }

  @override
  bool shouldRepaint(_Holes old) => old.used != used;
}

/// A round beer mat with the three rules of the mode, as big as the ring.
class RulesMat extends StatelessWidget {
  final GameMode mode;
  final List<String> rules;
  const RulesMat({super.key, required this.mode, required this.rules});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${mode.texto.nome}. ${rules.join(' ')}',
    child: Baked(bakeKey: ('mat', mode, rules.join('|')), bleed: const EdgeInsets.fromLTRB(50, 26, 50, 78), paint: _paint),
  );

  void _paint(Canvas c, Size s) {
    final at = s.center(Offset.zero), r = s.width / 2, k = r / 418, color = modeColor(mode), all = Offset.zero & s, edge = Path()..addOval(all);
    paintShadow(c, edge, lift: 22);
    paintPaper(c, all, seed: 140 + mode.index, age: .8, thickness: 7, outline: edge, shadow: false, ring: at + Offset(-118, 96) * k);
    Path band(double a, double b) => Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: at, radius: r - a * k))
      ..addOval(Rect.fromCircle(center: at, radius: r - b * k));
    void print(Rect area, Stamp stamp, {Color? ink, double size = 40}) => work(c, area, stamp, Craft.letterpress, color: ink, size: size);
    print(all, (cv, p) {
      cv.drawPath(band(14, 52), p);
      cv.drawPath(band(60, 63.5), p);
    }, ink: color, size: 60);
    final beads = beadsAlong(Path()..addOval(Rect.fromCircle(center: at, radius: r - 33 * k)), gap: 38 * k, size: 19 * k);
    c.drawPath(beads, Paint()..color = const Color(0xFFF3E3BC));

    // On a small mat the rules stay as large to read, so the heading makes room.
    final low = ((1 - k) / .175).clamp(0.0, 1.0), big = (82 - 15 * low) * k;
    final emblem = modeArt(mode), top = at.translate(0, -340 * k + big);
    final place = (Matrix4.translationValues(top.dx, top.dy, 0)..scaleByDouble(big / 100, big / 100, 1, 1)).storage, area = Rect.fromCircle(center: top, radius: big * 1.2);
    final accent = emblem.accent.transform(place), ink = emblem.ink.transform(place);
    print(area, (cv, p) => cv.drawPath(accent, p), ink: color);
    print(area, (cv, p) => cv.drawPath(ink, p));

    final name = Label(mode.texto.nome, Face.title((104 - 4 * low) * k), maxWidth: 560 * k), nameAt = name.centredOn(at.translate(0, (-128 - 28 * low) * k));
    print(nameAt & name.size, (cv, p) => name.stampAt(nameAt.translate(3.6, 4.4))(cv, p), ink: Color.lerp(color, Tone.paper, .12), size: name.cap);
    name.paint(c, nameAt, Craft.letterpress);
    final under = at.translate(0, (-66 - 32 * low) * k), rule = rulePath(under, 420 * k);
    print(Rect.fromCenter(center: under, width: 420 * k, height: 24), (cv, p) => cv.drawPath(rule, p), ink: color, size: 30);

    // The rules, a lozenge between them.
    final (says, step) = _set(rules, r, k, under.dy - at.dy + 26 * k);
    for (final (i, (l, y)) in says.indexed) {
      if (i > 0) {
        final bead = lozenge(at.translate(0, y - step / 2 + 1), 17 * k, 14 * k);
        print(bead.getBounds(), (cv, p) => cv.drawPath(bead, p), ink: color, size: 30);
      }
      l.paint(c, at.translate(-l.width / 2, y), Craft.letterpress);
    }
  }

  /// Each rule with its top, from the middle of a mat of radius [r], and the gap
  /// between them. A mat is round: no line is longer than there is room at its
  /// own height, [_air] short of the inner ring.
  ///
  /// Every way to break the rules is weighed: letters that shrink and breaks that
  /// read badly cost the most, then tight gaps, then more lines.
  static (List<(Label, double)>, double) _set(List<String> rules, double r, double k, double from) {
    if (rules.isEmpty) return (const [], 0);
    TextStyle type(double size) => Face.body(size, weight: 700, height: _line);
    final inside = r - 63.5 * k - _air, to = inside - 30 * k, large = math.max(34.5, (rules.length > 2 ? 39 : 46) * k), shares = math.pow(3, rules.length).toInt();
    final ways = [
      for (final t in rules.map((t) => Label.ways(t, type(100))))
        [for (var n = 1; n <= 3; n++) t.where((w) => w.$2.length == n).toList()],
    ];
    bool holds(List<double> lines, double top, double size) {
      for (final (i, wide) in lines.indexed) {
        // From the top of the capitals to just under the feet.
        final y = top + i * size * _line, far = math.max((y + size * .16).abs(), (y + size * .95).abs()), half = wide * size / 200;
        if (half * half + far * far > inside * inside) return false;
      }
      return true;
    }

    var least = double.infinity, best = const <(String, double)>[], set = (large, 0.0);
    double shrunk(double size) => (large - size) * .13;
    // Under 34 only when nothing else goes in.
    for (var size = large; size >= 20 && shrunk(size) < least && (size >= 34 || best.isEmpty); size -= .5) {
      for (final (gap, tight) in const [(46.0, 0.0), (40.0, .02), (34.0, .05), (28.0, .1)]) {
        // How many lines each rule takes: the digits of [share] in base three.
        for (var share = 0; share < shares; share++) {
          final counts = [for (var i = 0, n = share; i < rules.length; i++, n ~/= 3) n % 3 + 1], lines = counts.fold(0, (a, n) => a + n);
          final spare = to - from - lines * size * _line - (rules.length - 1) * gap * k;
          if (spare < 0) continue;
          for (final sink in const [.4, .2, 0.0]) {
            var y = from + spare * sink, cost = shrunk(size) + tight + (.4 - sink) * .1 + lines * .03;
            final out = <(String, double)>[];
            for (final (i, n) in counts.indexed) {
              if (cost >= least) break;
              var bad = double.infinity;
              for (final (text, wide, b) in ways[i][n - 1]) {
                if (b >= bad || !holds(wide, y, size)) continue;
                bad = b;
                if (out.length > i) out.removeLast();
                out.add((text, y));
              }
              cost += bad;
              y += n * size * _line + gap * k;
            }
            if (cost < least) (least, best, set) = (cost, out, (size, gap * k));
          }
        }
      }
    }
    final (size, gap) = set;
    return ([for (final (t, y) in best) (Label(t, type(size), maxLines: 3, align: TextAlign.center), y)], gap);
  }

  static const _line = 1.12, _air = 24.0;
}
