import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../content/carta_de_voces.dart';
import '../../game/ledger.dart' show Own;
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../grit.dart';
import '../hold.dart';
import '../hud/thumb_mark.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'drawer.dart' show LetterSpot, Parcel;
import 'envelope.dart' show LetterArt;
import 'letter_sheet.dart';
import 'own_envelope.dart';
import 'own_things.dart';
import 'pencil.dart';

/// Two people write to each other (`docs/CARTAS.md`, "A oitava"): a line each, in pencil, while
/// the other one keeps their eyes shut. Every sheet is folded with the writing inside before
/// the phone changes hands, both go into one envelope, and two thumbs seal it.
///
/// It covers the whole screen but the head, which belongs to whoever opened the drawer.
class OwnWriter extends StatefulWidget {
  final CoreMetrics core;

  /// Where the head ends.
  final double top;

  /// As they stand on their page.
  final List<String> names;

  /// The date on both sheets.
  final DateTime night;

  /// Where the blank sheet lies in the drawer, the pencil on it, and where an envelope of
  /// theirs goes.
  final LetterSpot from, pencil, home;

  /// A touch of each thumb seals it, instead of holding (`Option.tapToShoot`).
  final bool tap;

  /// The seal is in the wax: what each of them wrote, like [names].
  final void Function(List<String> lines) onSealed;

  /// Whatever became of it, the drawer is all there is to be seen again.
  final VoidCallback onDone;

  /// It is not here yet, only somebody wants it painted by the time it comes.
  final bool ghost;
  const OwnWriter({super.key, required this.core, required this.top, required this.names, required this.night, required this.from, required this.pencil, required this.home, this.tap = false, required this.onSealed, required this.onDone, this.ghost = false});

  @override
  State<OwnWriter> createState() => OwnWriterState();
}

/// What is going on, and for how long it goes on by itself.
enum _Act {
  /// One of them writes. It takes this long until the pencil waits at the line.
  write(1000),

  /// The sheet is folded, and the first of them lies there with the pencil on it.
  fold(1850),
  pass(0),

  /// Both go into the envelope, it closes, and it gets their names and its wax.
  shut(3500),

  /// It waits for two thumbs.
  thumbs(0),

  /// The seal, a second in which nothing happens, a promise, and the way to the drawer.
  seal(5000);

  final int long;
  const _Act(this.long);
}

class OwnWriterState extends State<OwnWriter> with TickerProviderStateMixin {
  _Act _act = _Act.write;

  /// Who writes, or has just written.
  int _who = 0;
  final _lines = ['', ''];

  /// A phone that is asked for less motion would run it, and the ones that somebody reads or
  /// waits for, twenty times as fast: here it is this screen that sees to that.
  static const _keeps = AnimationBehavior.preserve;
  late final _clock = AnimationController(vsync: this, duration: _long(_Act.write), animationBehavior: _keeps)..addListener(_listen);

  /// A stroke of the pencil, the hand that takes it up for the first one, and the words that
  /// step back when the line gets longer.
  late final _stroke = AnimationController(vsync: this, value: 1, duration: const Duration(milliseconds: 110));
  late final _grab = AnimationController(vsync: this, duration: const Duration(milliseconds: 170), reverseDuration: const Duration(milliseconds: 260));
  late final _glide = AnimationController(vsync: this, value: 1, duration: const Duration(milliseconds: 190));

  /// Both thumbs are on it; the sheet is torn; and with less motion, one picture after the other.
  late final _hold = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), reverseDuration: Pace.exit, animationBehavior: _keeps);
  late final _tear = AnimationController(vsync: this, duration: const Duration(milliseconds: 700), animationBehavior: _keeps);
  late final _blink = AnimationController(vsync: this, value: 1, duration: const Duration(milliseconds: 320), animationBehavior: _keeps);
  late final _moves = Listenable.merge([_clock, _hold, _tear, _blink]);

  final _text = TextEditingController(), _focus = FocusNode(), _field = GlobalKey<EditableTextState>();
  final _down = [false, false], _touched = [false, false];

  /// Somebody wants to leave and would lose something; and it is on its way out.
  bool _asking = false, _leaving = false;

  /// Everything of the first moment is there: time to paint what comes after it.
  bool _calm = false, _settled = false;

  /// The first picture comes out of the drawer, and the table with it. Every other one comes
  /// out of the dark on that table.
  bool get _opens => _act == _Act.write && _who == 0;

  static Duration _long(_Act act) => Duration(milliseconds: math.max(1, act.long));
  double get _now => _clock.value * _act.long;

  // ------------------------------------------------------------- the line

  late PencilLine _line = PencilLine('', OwnPlan.room, _hand(0));
  String _said = '';

  /// Where every word stood before the last letter.
  List<PencilWord?> _old = const [];

  /// Where the pencil was on the sheet, and where it goes; and whether it leaves a line.
  late Offset _was = _line.caret(0).$2, _is = _was;
  bool _draws = false;

  Hand _hand(int who) => Hand.of(widget.names[who], widget.names[1 - who]);
  LetterText _letter(int who, String line) => LetterText.own(line, de: widget.names[who], para: widget.names[1 - who], noite: widget.night);

  Offset get _tip {
    final t = Curves.easeOut.transform(_stroke.value), at = Offset.lerp(_was, _is, t)!;
    return _draws ? at.translate(0, -math.sin(_stroke.value * math.pi * 2) * _line.size * .1) : at;
  }

  void _typed() {
    final v = _text.value, text = v.text, from = _tip;
    if (text != _said) {
      final more = text.length > _said.length, on = more && text.startsWith(_said), old = _line.words.toList();
      _line = PencilLine(text, OwnPlan.room, _hand(_who));
      final now = _line.words.toList();
      _old = _stood(old, now);
      final moved = [for (final (i, w) in now.indexed) if (_old[i] case final was? when (was.foot - w.foot).distance > .5 || was.size != w.size) i].isNotEmpty;
      moved && !_calm ? _glide.forward(from: 0) : _glide.value = 1;
      if (more) UiSounds.sound('pencil', or: UiCue.tick, strength: .8);
      _draws = on;
      _said = text;
      _calm ? _grab.value = text.isEmpty ? 0 : 1 : (text.isEmpty ? _grab.reverse() : _grab.forward());
    } else {
      _draws = false;
    }
    _was = from;
    _is = _line.caret(v.selection.isValid ? v.selection.extentOffset : text.length).$2;
    _calm ? _stroke.value = 1 : _stroke.forward(from: 0);
    setState(() {});
  }

  /// For every word of [now], the one of [old] that it was: what comes before and after the
  /// place where somebody writes is still the same.
  static List<PencilWord?> _stood(List<PencilWord> old, List<PencilWord> now) {
    final both = math.min(old.length, now.length);
    var head = 0, tail = 0;
    while (head < both && old[head].text == now[head].text) {
      head++;
    }
    while (tail < both - head && old[old.length - 1 - tail].text == now[now.length - 1 - tail].text) {
      tail++;
    }
    return [for (var i = 0; i < now.length; i++) i >= now.length - tail ? old[old.length - now.length + i] : (i < head || i < old.length - tail ? old[i] : null)];
  }

  /// A finger on the paper: the pencil goes there, and the keyboard comes back.
  void _point(Offset at) {
    if (_said.isNotEmpty) _text.selection = TextSelection.collapsed(offset: _line.near(at));
    _focus.hasFocus ? _field.currentState?.requestKeyboard() : _focus.requestFocus();
  }

  // ------------------------------------------------------- one after the other

  int _heard = 0;

  /// What is heard and done on the way, in milliseconds.
  List<(int, VoidCallback)> get _cues {
    void Function() sound(String name, UiCue or, [double strength = 1]) => () => UiSounds.sound(name, or: or, strength: strength);
    return switch (_act) {
      _Act.write => [(0, sound(_who == 0 ? 'paper_open' : 'paper_turn', UiCue.cardSlide, .7)), (_who == 0 ? 300 : 420, _focus.requestFocus)],
      // The recording folds twice and runs a nail along it.
      _Act.fold => [(570, sound('letter_fold', UiCue.cardSlide)), if (_who == 0) (1760, () => UiSounds.play(UiCue.tick, .6))],
      _Act.shut => [
        (60, () => UiSounds.play(UiCue.cardSlide, .8)),
        (560, sound('paper_turn', UiCue.cardSlide, .8)),
        (1400, sound('letter_fold', UiCue.cardSlide)),
        for (final at in const [2130, 2270, 2420, 2590, 2730]) (at, sound('pencil', UiCue.tick, .9)),
      ],
      _Act.seal => [(0, sound('wax_seal', UiCue.stamp)), (4900, () => UiSounds.play(UiCue.cardLand, .8))],
      _ => const [],
    };
  }

  void _listen() {
    if (_leaving) return;
    final all = _cues;
    while (_heard < all.length && _now >= all[_heard].$1) {
      all[_heard++].$2();
    }
  }

  void _go(_Act act) {
    setState(() {
      _act = act;
      _heard = 0;
    });
    _clock.duration = _long(act);
    if (_calm && act != _Act.seal) {
      // Nothing travels: the next picture comes out of the dark, and of all there was to be
      // heard on the way there is one sound.
      _cues.firstOrNull?.$2();
      if (act == _Act.fold) return _go(_who == 0 ? _Act.pass : _Act.thumbs);
      _heard = _cues.length;
      _clock.value = 1;
      if (act == _Act.write) _focus.requestFocus();
      _blink.forward(from: 0).then((_) => _then(act));
    } else {
      _clock.forward(from: 0).then((_) => _then(act));
    }
  }

  void _then(_Act act) {
    if (!mounted || act != _act || _leaving) return;
    switch (act) {
      case _Act.write:
        setState(() => _settled = true);
      case _Act.fold:
        _go(_who == 0 ? _Act.pass : _Act.shut);
      case _Act.shut:
        _go(_Act.thumbs);
      case _Act.seal:
        widget.onDone();
      case _Act.pass || _Act.thumbs:
        break;
    }
  }

  bool get _blank => _text.text.trim().isEmpty;

  /// The writing goes inside.
  void _fold() {
    if (_act != _Act.write || _blank || _asking || _leaving) return;
    _lines[_who] = _text.text.trim();
    _focus.unfocus();
    _go(_Act.fold);
  }

  /// The other one has the phone.
  void _next() {
    if (_act != _Act.pass || _asking || _leaving) return;
    _who = 1;
    _settled = false;
    _text.removeListener(_typed);
    _text.clear();
    _text.addListener(_typed);
    _line = PencilLine(_said = '', OwnPlan.room, _hand(1));
    _old = const [];
    _grab.value = 0;
    _was = _is = _line.caret(0).$2;
    _go(_Act.write);
  }

  void _thumb(int i, bool on) {
    if (_act != _Act.thumbs || _asking) return;
    setState(() => _down[i] = on);
    if (widget.tap) {
      if (on) _touched[i] = true;
      if (_touched.every((t) => t)) _seal();
    } else if (_down.every((d) => d)) {
      // The whole time every time.
      _hold.animateTo(1, duration: _hold.duration).then((_) => _seal());
    } else if (_hold.value < 1) {
      _hold.reverse();
    }
  }

  void _seal() {
    if (!mounted || _act != _Act.thumbs) return;
    widget.onSealed([..._lines]);
    _go(_Act.seal);
  }

  /// Whoever has read it does not have to wait.
  void _home() {
    if (_act == _Act.seal && _now > 1900 && _now < _flies) _clock.forward(from: _flies / _act.long).then((_) => _then(_Act.seal));
  }

  static const _flies = 4150.0;

  /// The way out. True as long as there is something to put away first; nothing that somebody
  /// wrote is lost without a word.
  bool back() {
    if (_leaving) return true;
    if (_asking) {
      _stay();
    } else if (_act == _Act.write && _who == 0 && _blank) {
      _leaving = true;
      _focus.unfocus();
      UiSounds.sound('paper_turn', or: UiCue.cardSlide, strength: .6);
      // From where the sheet sets off: by then only the last words are still coming in.
      (_calm ? _blink.reverse() : _clock.reverse(from: math.min(_clock.value, .66))).then((_) => mounted ? widget.onDone() : null);
    } else if (_act == _Act.write || _act == _Act.pass || _act == _Act.thumbs) {
      _focus.unfocus();
      setState(() {
        _asking = true;
        _down.fillRange(0, 2, false);
      });
      if (_hold.value < 1) _hold.reverse();
    } else {
      _home();
    }
    return true;
  }

  void _stay() {
    setState(() => _asking = false);
    if (_act == _Act.write) _focus.requestFocus();
  }

  void _rip() {
    if (_leaving) return;
    if (_act == _Act.write) _lines[_who] = _text.text.trim();
    UiSounds.sound('leaf_tear', or: UiCue.cardSlide);
    setState(() {
      _asking = false;
      _leaving = true;
    });
    _tear.forward().then((_) => mounted ? widget.onDone() : null);
  }

  @override
  void initState() {
    super.initState();
    if (widget.ghost) return;
    _text.addListener(_typed);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _go(_Act.write) : null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    for (final c in [_clock, _stroke, _grab, _glide, _hold, _tear, _blink]) {
      c.dispose();
    }
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- all of it

  @override
  Widget build(BuildContext context) {
    final core = widget.core;
    if (widget.ghost) return _scene(_Room(core, widget.top, core.height - core.safe.bottom), _Act.write, 1000, 0, live: false);
    final keys = core.keyboard.bottom;
    return BlockSemantics(
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _asking || _leaving,
              child: ExcludeSemantics(
                excluding: _asking,
                child: TweenAnimationBuilder(
                  tween: Tween(end: core.height - math.max(keys, core.safe.bottom)),
                  duration: _calm ? Duration.zero : const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  builder: (context, sight, _) => AnimatedBuilder(
                    animation: _moves,
                    builder: (context, _) => Opacity(opacity: _opens ? _blink.value : 1, child: _scene(_Room(core, widget.top, sight), _act, _now, _who)),
                  ),
                ),
              ),
            ),
          ),
          if (_asking) Positioned.fill(child: _Warning(core: core, top: widget.top, onStay: _stay, onTear: _rip)),
          // Whoever writes takes their time: what comes next is painted meanwhile.
          if (_settled && _act == _Act.write) Positioned.fill(child: Beforehand(key: ValueKey(_who), child: _soon(_Room(core, widget.top, core.height - core.safe.bottom)))),
        ],
      ),
    );
  }

  Widget _soon(_Room room) => Stack(
    children: [
      if (_who == 0) ...[
        _scene(room, _Act.pass, 0, 0, live: false),
        _scene(room, _Act.write, 1000, 1, live: false),
        _Warning(core: widget.core, top: widget.top, onStay: () {}, onTear: () {}),
      ] else ...[
        _scene(room, _Act.thumbs, 0, 1, live: false),
        _scene(room, _Act.seal, 2500, 1, live: false),
        // And in the drawer, where it lands.
        Parcel(spot: widget.home, names: widget.names, wait: Own.matches, onTap: () {}),
        Builder(
          builder: (context) => CustomPaint(
            painter: _Preparing((ratio) {
              EnvelopePainter.prepare(ratio);
              SealingPainter.prepare(ratio, widget.names, _nameSize);
              SealStampPainter.prepare(ratio);
            }, CoreSpace.ratioOf(context) * room.envelope.scale),
            size: const Size.square(1),
          ),
        ),
      ],
    ],
  );

  /// The names on it are as large as in the drawer, where they have to be read from further away.
  double get _nameSize => 37 / widget.home.scale;

  /// Everything there is to be seen [t] milliseconds into [act], while [who] writes. Only a
  /// [live] one can be touched.
  Widget _scene(_Room room, _Act act, double t, int who, {bool live = true}) {
    double part(double from, double to, [Curve curve = Curves.easeInOutCubic]) => curve.transform(((t - from) / (to - from)).clamp(0, 1));
    final write = act == _Act.write, fold = act == _Act.fold, shut = act == _Act.shut, seal = act == _Act.seal, closed = act.index >= _Act.thumbs.index || shut && t >= 1840;
    final torn = live && _tear.value > 0 ? _tear.value : 0.0, gone = _calm ? part(_flies, 4900) : 0.0;
    final flight = _calm ? 0.0 : part(_flies, 4900, Curves.easeInOutCubic);

    // How much there is of the table, and of whatever is said on it.
    final table = switch (act) {
      _Act.write when who == 0 => part(0, 460, Curves.easeOut),
      _Act.seal => 1 - part(_flies + 120, 4850, Curves.easeIn),
      _ => 1.0,
    } * (1 - ((torn - .45) / .55).clamp(0.0, 1.0));
    final says = (write ? (who == 0 ? part(260, 620) : part(420, 760)) : (fold ? 1 - part(0, 240) : 0.0)) * (1 - torn * 4).clamp(0.0, 1.0);
    final passing = switch (act) {
      _Act.fold when who == 0 => part(1350, 1700),
      _Act.pass => 1.0,
      _Act.write when who == 1 => 1 - part(0, 180),
      _ => 0.0,
    } * (1 - torn * 4).clamp(0.0, 1.0);

    // The sheets: out of the drawer, or over the edge of the table; folded, aside; and in.
    LetterSpot way(LetterSpot from, List<(double, double, LetterSpot)> stops, [Curve curve = Curves.easeInOutCubic]) => stops.fold(from, (at, s) => LetterSpot.lerp(at, s.$3, part(s.$1, s.$2, curve)));
    LetterSpot paper(int w) => switch (act) {
      _Act.write when who == 0 => way(widget.from, [(0, 520, room.desk)]),
      _Act.write => w == 0 ? way(room.packet, [(0, 480, room.aside)], Curves.easeInCubic) : way(room.fresh, [(200, 800, room.desk)], Curves.easeOutCubic),
      _Act.fold => w != who ? room.aside : (who == 0 ? way(room.desk, [(1120, 1640, room.packet)]) : room.desk),
      _Act.shut => way(w == 0 ? room.aside : room.desk, [(0, 520, room.over(w)), (640, 1120, room.within(w))]),
      _ => room.packet,
    };
    final box = seal ? LetterSpot.lerp(room.envelope, widget.home, flight) : way(room.below, [(shut ? 60 : -2, shut ? 620 : -1, room.envelope)], Curves.easeOutCubic);
    final give = seal ? 1 - .02 * math.sin(math.pi * part(205, 420, Curves.linear)) + .05 * math.sin(math.pi * flight) : 1.0;

    Widget sheet(int w) {
      final spot = paper(w);
      if (write && w == who && torn == 0) return _put(spot, LetterSheet.size, _surface(room, w, part, live));
      final open = fold && w == who ? 1 - part(80, 1080, Curves.linear) : (write && w == who ? 1.0 : 0.0), line = live ? _lines[w] : '';
      return _put(
        spot,
        LetterSheet.size,
        _Torn(
          torn,
          still: _calm,
          child: Stack(
            children: [
              LetterSheet(letter: _letter(w, line), open: open, still: true),
              if (fold && w == who && t > 1060 && t < 1380) Positioned.fill(child: CustomPaint(painter: _Nail(part(1070, 1370, Curves.easeInOut)))),
            ],
          ),
        ),
      );
    }

    Widget envelope({required bool front}) => _put(
      LetterSpot(box.at, box.scale * give, box.turn),
      const Size(780, 510),
      _Torn(torn, still: _calm, child: Builder(builder: (context) {
        final ratio = CoreSpace.ratioOf(context), light = CoreSpace.lightOf(context);
        final lower = shut ? part(1200, 1600, Curves.easeInOutSine) : 1.0, upper = shut ? part(1400, 1820, Curves.easeInOutSine) : 1.0;
        final all = CustomPaint(painter: EnvelopePainter(front: front, lower: lower, upper: upper, ratio: ratio, light: light), size: Size.infinite);
        if (!front || !closed) return all;
        final since = t - 205;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: all),
            Positioned.fill(
              child: CustomPaint(
                painter: SealingPainter(
                  names: widget.names,
                  size: _nameSize,
                  written: shut ? part(2120, 2820, Curves.linear) : 1,
                  wax: shut ? part(3080, 3500, Curves.linear) : 1,
                  sealed: seal && since >= 0,
                  heat: seal ? (since < 0 ? .32 : .62 * math.pow(1 - (since / 1900).clamp(0.0, 1.0), 1.6).toDouble()) : (shut ? .32 * part(3080, 3300) : .32),
                  ratio: ratio,
                  light: light,
                ),
              ),
            ),
            // In the recording it is in the wax from here to there, and then somebody takes it away.
            if (seal && t < 860 && !_calm)
              Positioned.fill(
                child: CustomPaint(
                  painter: SealStampPainter(near: t < 205 ? Curves.easeIn.transform(t / 205) : 1 - part(420, 700, Curves.easeInOutSine), away: part(470, 860, Curves.easeInCubic), opacity: math.min(1, t / 80), ratio: ratio, light: light),
                ),
              ),
          ],
        );
      })),
    );

    final lies = [
      if (says > 0) _heading(room, who, says),
      if (passing > 0) ..._between(room, passing, live && act == _Act.pass),
      if (seal && t > 1500) _promise(room, part(1500, 1900) * (1 - part(_flies - 40, _flies + 200))),
      if (act.index >= _Act.shut.index) Positioned.fill(child: Opacity(opacity: 1 - gone, child: Stack(clipBehavior: Clip.none, children: [envelope(front: false), if (shut && !closed) ...[sheet(0), sheet(1)], envelope(front: true)])))
      else ...[
        if (who == 1 && (write && t < 480)) sheet(0),
        sheet(who),
      ],
      if (table > 0 && torn == 0) Positioned.fill(child: IgnorePointer(child: Opacity(opacity: table, child: _pencil(room, act, t, who, paper(who), live, part, way)))),
      if (write || fold) _button(room, on: live ? write && !_blank && !_leaving : true, live: live),
      if (act == _Act.thumbs || seal && t < 160) ..._marks(room, seal ? 1 - t / 160 : 1, live && !seal),
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (table > 0)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: live ? (seal ? _home : _focus.unfocus) : null,
              child: Opacity(
                opacity: table,
                child: RepaintBoundary(
                  child: CoreSpace(pixelRatio: CoreSpace.ratioOf(context) * .5, child: const Baked(bakeKey: 'own table', paint: _paintTable, child: SizedBox.expand())),
                ),
              ),
            ),
          ),
        Positioned.fill(child: Opacity(opacity: live && !_opens ? _blink.value : 1, child: Stack(clipBehavior: Clip.none, children: lies))),
      ],
    );
  }

  static Widget _put(LetterSpot s, Size size, Widget child) => Positioned(
    left: s.at.dx - size.width / 2,
    top: s.at.dy - size.height / 2,
    width: size.width,
    height: size.height,
    child: Transform(
      alignment: Alignment.center,
      transform: Matrix4.rotationZ(s.turn)..scaleByDouble(s.scale, s.scale, 1, 1),
      child: Builder(builder: (context) => CoreSpace(pixelRatio: CoreSpace.ratioOf(context), light: CoreSpace.lightOf(context), child: child)),
    ),
  );

  /// Who writes, and what the other one does meanwhile.
  Widget _heading(_Room room, int who, double opacity) {
    final writes = CartaDeVoces.escreve(widget.names[who]), rests = CartaDeVoces.fecha(widget.names[1 - who]);
    return Positioned(
      left: room.x - 460,
      width: 920,
      top: room.head - 100,
      height: 200,
      child: Opacity(
        opacity: opacity,
        child: Semantics(
          container: true,
          liveRegion: true,
          label: '$writes $rests',
          excludeSemantics: true,
          child: Center(
            child: room.tight
                ? WorkedText('$writes $rests', style: Face.body(44, weight: 640, height: 1), craft: Craft.night, maxWidth: 920)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      WorkedText(writes, style: Face.title(88), craft: Craft.night, maxWidth: 900, capBox: true),
                      const SizedBox(height: 34),
                      WorkedText(rests, style: Face.body(46, weight: 620, italic: true, height: 1), craft: Craft.night, color: Tone.ivorySoft, maxWidth: 900),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// The phone changes hands: whose turn it is, and that nobody has read a thing.
  List<Widget> _between(_Room room, double opacity, bool live) {
    final now = CartaDeVoces.agora(widget.names[1]), at = room.packet.at.dy;
    return [
      Positioned(
        left: room.x - 450,
        width: 900,
        top: at - 400,
        height: 210,
        child: Opacity(
          opacity: opacity,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Semantics(liveRegion: true, child: WorkedText(now, style: Face.title(92, spacing: .5), craft: Craft.night, maxWidth: 880, maxHeight: 200, maxLines: 2, align: TextAlign.center)),
          ),
        ),
      ),
      Positioned(
        left: room.x - 450,
        width: 900,
        top: at + 128,
        child: Opacity(
          opacity: opacity,
          child: Center(child: WorkedText(CartaDeVoces.dobrada, style: Face.body(46, weight: 620, italic: true, height: 1.1), craft: Craft.night, color: Tone.ivorySoft, maxWidth: 880)),
        ),
      ),
      Positioned(
        left: room.x - 285,
        width: 570,
        top: at + 262 + 40 * (1 - opacity),
        child: Opacity(
          opacity: opacity,
          child: IgnorePointer(ignoring: !live, child: PlateButton(label: CartaDeVoces.minhaVez, onTap: _next, height: 164, sweep: live, grand: true)),
        ),
      ),
    ];
  }

  Widget _promise(_Room room, double opacity) => Positioned(
    left: room.x - 450,
    width: 900,
    top: room.envelope.at.dy + 255 * room.envelope.scale + 60,
    child: Opacity(
      opacity: opacity,
      child: Center(
        child: Semantics(liveRegion: true, child: WorkedText(CartaDeVoces.guardada, style: Face.title(76), craft: Craft.night, maxWidth: 860, maxHeight: 180, maxLines: 2, align: TextAlign.center)),
      ),
    ),
  );

  Widget _button(_Room room, {required bool on, required bool live}) => Positioned(
    left: room.x - 230,
    width: 460,
    top: room.button,
    child: IgnorePointer(
      ignoring: !on,
      child: ExcludeSemantics(
        excluding: !on,
        child: Springy(
          target: on ? 1 : 0,
          builder: (context, v, child) => Transform.translate(offset: Offset(0, 46 * (1 - v)), child: Faint(opacity: v.clamp(0, 1), child: child!)),
          // As soon as there is a finger on it, the line is painted the way it will be folded.
          child: Listener(
            onPointerDown: (_) => live ? LetterSheet.prepare(_letter(_who, _text.text.trim()), CoreSpace.ratioOf(context)) : null,
            child: PlateButton(label: CartaDeVoces.pronto, onTap: _fold, height: room.plate),
          ),
        ),
      ),
    ),
  );

  List<Widget> _marks(_Room room, double opacity, bool live) {
    // Between the two names, or over both of them.
    final r = 112.0, at = room.envelope;
    return [
      for (final (i, side) in const [(0, -1), (1, 1)])
        Positioned(
          left: at.at.dx + (side < 0 ? -420 : 0),
          width: 420,
          top: at.at.dy - 210,
          height: 420,
          child: Semantics(
            button: true,
            label: CartaDeVoces.lacrem,
            excludeSemantics: true,
            onTap: live
                ? () {
                    _touched[i] = true;
                    _touched.every((t) => t) ? _seal() : setState(() {});
                  }
                : null,
            child: HoldArea(
              enabled: live,
              onStart: (_) => _thumb(i, true),
              onCancel: () => _thumb(i, false),
              builder: (context, held) {
                final pressed = live && _down[i] || _touched[i];
                return Align(
                  alignment: Alignment(side * -.13, 0),
                  child: Opacity(
                    opacity: opacity,
                    child: Entrance(
                      order: i,
                      arrival: Arrival.drop,
                      onLand: live ? () => UiSounds.play(UiCue.cardLand, .5) : null,
                      child: ThumbMark(radius: r, label: CartaDeVoces.lacrem, state: pressed || !live && opacity < 1 ? ThumbState.held : ThumbState.idle, progress: _touched[i] ? 1 : _hold.value),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
    ];
  }

  // ------------------------------------------------------ paper and pencil

  /// The sheet that somebody writes on: whom it is for, when, and the name are there already.
  Widget _surface(_Room room, int who, double Function(double from, double to, [Curve curve]) part, bool live) {
    final hand = _hand(who), empty = _letter(who, ''), line = live ? _line : PencilLine('', OwnPlan.room, hand), left = Own.longest - (live ? _said.characters.length : 0);
    final come = who == 0 ? part(120, 520) : 1.0, asks = who == 0 ? part(420, 760) : part(620, 960), blank = !live || _said.isEmpty, sel = _text.selection;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: RepaintBoundary(child: Baked(bakeKey: ('own paper', LetterArt.paper), bleed: const EdgeInsets.fromLTRB(34, 20, 34, 52), paint: _paintSheet))),
        Positioned.fill(
          child: Faint(
            opacity: come,
            child: Baked(bakeKey: ('own head', empty.key), paint: (c, _) => OwnPlan.of(empty).lay(c)),
          ),
        ),
        Positioned.fill(
          child: ExcludeSemantics(
            child: AnimatedOpacity(
              opacity: blank ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Faint(
                opacity: asks,
                child: Baked(
                  bakeKey: ('own asks', hand.slant),
                  paint: (c, s) => graphite(c, Offset.zero & s, firm: .74, (c) {
                    for (final w in PencilLine(CartaDeVoces.convite, OwnPlan.room, hand, top: 59).words) {
                      w.paint(c);
                    }
                  }),
                ),
              ),
            ),
          ),
        ),
        if (live)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _LinePainter(line, _old, _glide, _stroke, reach: () => _draws && _stroke.value < 1 ? _tip.dx + _line.size * .06 : null, marked: sel.isValid && !sel.isCollapsed ? sel : null, gap: sel.isValid && sel.isCollapsed && sel.extentOffset < _said.length ? _is : null),
              ),
            ),
          ),
        if (left <= 20) Positioned.fill(child: Semantics(label: '$left', child: CustomPaint(painter: _LeftPainter('$left', hand)))),
        if (live)
          Positioned.fromRect(
            rect: OwnPlan.room,
            child: Semantics(
              // A browser lets nobody type where nothing says that they may.
              enabled: true,
              label: CartaDeVoces.para(widget.names[1 - who]),
              child: EditableText(
                key: _field,
                controller: _text,
                focusNode: _focus,
                // The pencil writes it: this one only listens to the keyboard.
                style: Face.hand(60, color: const Color(0x00000000)),
                cursorColor: const Color(0x00000000),
                backgroundCursorColor: const Color(0x00000000),
                showCursor: false,
                rendererIgnoresPointer: true,
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                // In a browser a tap on the paper takes the keyboard away for a moment.
                selectAllOnFocus: false,
                // Whatever is written here is nobody else's business, and the next one to use
                // this keyboard is the other one.
                enableIMEPersonalizedLearning: false,
                inputFormatters: [OneLine(hand)],
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
        if (live)
          Positioned.fill(
            child: GestureDetector(excludeFromSemantics: true, behavior: HitTestBehavior.opaque, onTapUp: (d) => _point(d.localPosition)),
          ),
      ],
    );
  }

  /// The pencil: out of the drawer onto the sheet, at the line, aside while that is folded, on
  /// the packet while the phone changes hands, over the names on the envelope, and to the edge
  /// of the table.
  Widget _pencil(_Room room, _Act act, double t, int who, LetterSpot sheet, bool live, double Function(double from, double to, [Curve curve]) part, LetterSpot Function(LetterSpot from, List<(double, double, LetterSpot)> stops, [Curve curve]) way) {
    _Grip lies(LetterSpot s) => _Grip(s.at, s.turn, 0, 0);
    _Grip line() {
      // As long as there is nothing, it lies under what the paper asks for.
      final waits = lies(LetterSpot(_out(sheet, const Offset(138, 354)), 1, .19));
      if (!live) return waits;
      final off = _text.selection.isValid && _text.selection.extentOffset < _said.length;
      // Between two letters it keeps off the ones that come after it.
      return waits.to(_Grip(_out(sheet, _tip + Offset(5, off ? 12 : 3)), off ? .98 : .7, off ? 1.0 : .78, off ? 9 : 3), Curves.easeInOut.transform(_grab.value), up: 30);
    }

    _Grip grip() {
      final onIt = lies(room.onPacket), aside = lies(LetterSpot(_out(room.desk, const Offset(548, 584)), 1, .17)), rest = lies(room.rest);
      final envelope = room.envelope;
      Offset on(double part) => envelope.at + (SealingPainter.pencil(widget.names, _nameSize, part) - const Offset(390, 255)) * envelope.scale;
      _Grip name(double part) => _Grip(on(part).translate(4, 3), .7, .78, 3);
      return switch (act) {
        _Act.write when who == 0 => lies(widget.pencil).to(line(), part(60, 640), up: 70),
        _Act.write => onIt.to(line(), part(360, 900), up: 80),
        _Act.fold when who == 0 => line().to(aside, part(0, 380), up: 40).to(onIt, part(1300, 1780), up: 60),
        _Act.fold => line().to(aside, part(0, 380), up: 40),
        _Act.pass => onIt,
        _Act.shut when t < 2120 => aside.to(rest, part(0, 480), up: 30).to(name(0), part(1660, 2110), up: 80),
        _Act.shut => name(part(2120, 2820, Curves.linear)).wiggled(t < 2820 ? math.sin(t / 26) * 7 : 0).to(rest, part(2830, 3300), up: 70),
        _ => rest,
      };
    }

    return RepaintBoundary(child: Builder(builder: (context) => CustomPaint(painter: _PencilPainter(grip, act == _Act.write && live ? Listenable.merge([_stroke, _grab]) : null, CoreSpace.ratioOf(context), CoreSpace.lightOf(context)), size: Size.infinite)));
  }

  /// [at] of a sheet that lies on [s].
  static Offset _out(LetterSpot s, Offset at) {
    final d = (at - LetterSheet.size.center(Offset.zero)) * s.scale, c = math.cos(s.turn), n = math.sin(s.turn);
    return s.at + Offset(d.dx * c - d.dy * n, d.dx * n + d.dy * c);
  }
}

/// Where everything goes. [sight] is how far down one can see, over the keyboard.
class _Room {
  final CoreMetrics core;
  final double top, sight;
  _Room(this.core, this.top, this.sight);

  late final double x = core.width / 2, foot = core.height - core.safe.bottom;

  /// On a short phone who writes and who does not share one line.
  late final bool tight = core.height < 1950;
  late final double plate = tight ? 116 : 132, _head = tight ? 52 : 150;

  // The three of them over the keyboard, with as much air as there is. The paper gives way
  // when there is none.
  late final double _spare = sight - top - _head - plate - 10;
  late final double _k = ((_spare - 36) / 500).clamp(.4, 1.0), _air = ((_spare - 500 * _k) / 4).clamp(12.0, 56.0);
  late final double _from = top + math.max(0, _spare - 500 * _k - _air * 2) * .4;
  double get head => _from + _head / 2;
  double get button => _from + _head + _air * 2 + 500 * _k;
  LetterSpot get desk => LetterSpot(Offset(x, _from + _head + _air + 250 * _k), _k, 0);

  /// A new sheet comes from the lower right, one that is folded lies in the middle, with the
  /// pencil across it, and waits out of sight for the other one.
  LetterSpot get fresh => LetterSpot(Offset(x + 460, core.height + 460), 1, .34);
  LetterSpot get packet => LetterSpot(Offset(x, top + (foot - top) * (tight ? .47 : .45)), .92, -.022);
  LetterSpot get onPacket => LetterSpot(packet.at + const Offset(-86, 36), 1, -.3);
  LetterSpot get aside => LetterSpot(packet.at + const Offset(-1240, -90), .9, -.42);

  LetterSpot get envelope => LetterSpot(Offset(x, top + (foot - top) * .47), tight ? 1.04 : 1.12, 0);
  LetterSpot get below => LetterSpot(Offset(x + 40, core.height + 680), envelope.scale, .07);

  /// The two packets over the envelope, and inside of it.
  LetterSpot over(int who) => LetterSpot(envelope.at + Offset(who == 0 ? -10 : 9, who == 0 ? -500 : -474) * envelope.scale, .78 * envelope.scale, who == 0 ? -.022 : .012);
  LetterSpot within(int who) => LetterSpot(envelope.at + Offset(who == 0 ? -5 : 5, who == 0 ? -36 : -13) * envelope.scale, .78 * envelope.scale, who == 0 ? -.012 : .008);

  /// Where the pencil is out of the way of both thumbs.
  LetterSpot get rest => LetterSpot(Offset(x + 40, foot - (tight ? 96 : 210)), 1, .1);
}

/// How the pencil is held: where its tip is, where it points away to, how steep it stands on
/// that, and how far all of it is off the paper.
class _Grip {
  final Offset tip;
  final double turn, tilt, high;
  const _Grip(this.tip, this.turn, this.tilt, this.high);

  /// On its way to [other], over something.
  _Grip to(_Grip other, double t, {double up = 0}) => t <= 0
      ? this
      : _Grip(Offset.lerp(tip, other.tip, t)!, ui.lerpDouble(turn, other.turn, t)!, ui.lerpDouble(tilt, other.tilt, t)!, ui.lerpDouble(high, other.high, t)! + up * math.sin(math.pi * t));

  _Grip wiggled(double by) => _Grip(tip.translate(0, by), turn, tilt, high);
}

class _PencilPainter extends CustomPainter {
  final _Grip Function() grip;
  final double ratio;
  final Color light;
  _PencilPainter(this.grip, Listenable? moves, this.ratio, this.light) : super(repaint: moves == null ? Grit.epoch : Listenable.merge([moves, Grit.epoch]));

  static const _box = Rect.fromLTRB(-14, -34, 226, 34);

  @override
  void paint(Canvas c, Size size) {
    final it = grip(), wood = Bakery.get(('own pencil', LetterArt.pencil), _box, ratio, (c) => paintPencil(c, shadow: false));
    final dark = Bakery.get('own pencil shade', _box.inflate(16), ratio / 2, (c) => c.drawPath(pencilShape, Paint()..color = const Color(0xFF1C0D04)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)));
    // Its far end stands over the paper, and there the shadow falls further from it.
    final way = Offset.fromDirection(it.turn, 212 * math.cos(it.tilt)), falls = way + const Offset(.3, .62) * (212 * math.sin(it.tilt) * .62), far = it.high * .9;
    c
      ..save()
      ..translate(it.tip.dx + 2 + far * .4, it.tip.dy + 5 + far)
      ..rotate(falls.direction)
      ..scale(falls.distance / 212, 1 + it.high * .004);
    Bakery.draw(c, dark, _box.inflate(16), opacity: (.66 - it.high * .0035).clamp(.2, .66));
    c
      ..restore()
      ..save()
      ..translate(it.tip.dx, it.tip.dy)
      ..rotate(it.turn)
      ..scale(1 + it.high * .0016);
    if (it.tilt > 0) c.transform((Matrix4.identity()..setEntry(3, 2, .0011)..rotateY(it.tilt)).storage);
    Bakery.draw(c, wood, _box, light: light);
    c.restore();
  }

  @override
  bool shouldRepaint(_PencilPainter old) => true;
}

/// The line as far as it is written.
class _LinePainter extends CustomPainter {
  final PencilLine line;

  /// Where each word stood before.
  final List<PencilWord?> old;
  final Animation<double> glide;

  /// How far the pencil has come on the last word, while it still writes there.
  final double? Function() reach;

  /// What a keyboard has marked, and where the pencil is between two letters.
  final TextSelection? marked;
  final Offset? gap;
  _LinePainter(this.line, this.old, this.glide, Animation<double> stroke, {required this.reach, this.marked, this.gap}) : super(repaint: Listenable.merge([glide, stroke, Grit.epoch]));

  @override
  void paint(Canvas c, Size size) {
    final words = line.words.toList(), t = Curves.easeOutCubic.transform(glide.value), end = reach();
    if (words.isEmpty) return;
    if (marked case final m?) {
      for (final w in words) {
        final from = math.max(m.start, w.from) - w.from, to = math.min(m.end, w.from + w.text.length) - w.from;
        if (from < to) c.drawRect(Rect.fromLTRB(w.foot.dx + w.upTo(from) - 3, w.foot.dy - w.size * .8, w.foot.dx + w.upTo(to) + 3, w.foot.dy + w.size * .3), Paint()..color = const Color(0x4D7A4A18));
      }
    }
    graphite(c, Offset.zero & size, (c) {
      for (final (i, w) in words.indexed) {
        final was = old.elementAtOrNull(i), cut = end != null && t >= 1 && i == words.length - 1;
        if (cut) c..save()..clipRect(Rect.fromLTRB(0, 0, end, size.height));
        (was == null || t >= 1 ? w : PencilWord.lerp(was, w, t)).paint(c);
        if (cut) c.restore();
      }
      if (gap case final at?) c.drawLine(at + Offset(0, line.size * .16), at + Offset(line.hand.slant * line.size * .5, -line.size * .62), Paint()..strokeWidth = 3.4..strokeCap = StrokeCap.round);
    });
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.line != line || old.marked != marked || old.gap != gap || old.old != this.old;
}

/// How many letters the paper still takes.
class _LeftPainter extends CustomPainter {
  final String left;
  final Hand hand;
  _LeftPainter(this.left, this.hand) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas c, Size size) => graphite(c, Rect.fromLTWH(20, size.height - 130, 200, 120), PencilWord(left, Offset(LetterPlan.side, size.height - LetterPlan.foot), 50, hand).paint);

  @override
  bool shouldRepaint(_LeftPainter old) => old.left != left || old.hand != hand;
}

/// A nail that runs along the fold, a [part] of the way: the paper shines a little where it is.
class _Nail extends CustomPainter {
  final double part;
  _Nail(this.part);

  @override
  void paint(Canvas c, Size size) {
    final at = Offset(-60 + (size.width + 120) * part, Fold.third * 2 - 7);
    c.clipRect(Fold.strip(1));
    c.drawOval(
      Rect.fromCenter(center: at, width: 250, height: 74),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(at, 125, const [Color(0x66FFE9BE), Color(0x2EFFDCA0), Color(0x00FFDCA0)], const [0, .4, 1], TileMode.clamp, (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(1, 74 / 250, 1, 1)..translateByDouble(-at.dx, -at.dy, 0, 1)).storage),
    );
  }

  @override
  bool shouldRepaint(_Nail old) => old.part != part;
}

/// Paper that somebody tears down the middle: at 0 it is whole, at 1 there is nothing left. A
/// [still] one does not fall.
class _Torn extends StatelessWidget {
  final double t;
  final bool still;
  final Widget child;
  const _Torn(this.t, {this.still = false, required this.child});

  @override
  Widget build(BuildContext context) {
    if (t <= 0) return child;
    final apart = Curves.easeOut.transform(math.min(1, t / .3)), falls = still ? 0.0 : Curves.easeInQuad.transform(((t - .16) / .84).clamp(0, 1));
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        for (final side in const [-1.0, 1.0])
          Opacity(
            opacity: 1 - Curves.easeIn.transform(((t - .4) / .6).clamp(0, 1)),
            child: Transform(
              alignment: Alignment(side * .4, side < 0 ? 1 : .6),
              transform: Matrix4.translationValues(side * (26 * apart + 150 * falls), (side < 0 ? 620 : 760) * falls, 0)..rotateZ(side * (.05 * apart + .5 * falls)),
              child: ClipPath(clipper: _Half(side), child: child),
            ),
          ),
      ],
    );
  }
}

class _Half extends CustomClipper<Path> {
  final double side;
  const _Half(this.side);

  @override
  Path getClip(Size size) {
    final rnd = math.Random(8), x = size.width * .52, edge = [for (var y = -60.0; y <= size.height + 60; y += 17) Offset(x + (y / size.height - .5) * 60 + (rnd.nextDouble() - .5) * 22, y)];
    final far = side < 0 ? -60.0 : size.width + 60;
    return Path()..addPolygon([Offset(far, -60), ...edge, Offset(far, size.height + 60)], true);
  }

  @override
  bool shouldReclip(_Half old) => old.side != side;
}

/// Asks before anything is lost.
class _Warning extends StatelessWidget {
  final CoreMetrics core;
  final double top;
  final VoidCallback onStay, onTear;
  const _Warning({required this.core, required this.top, required this.onStay, required this.onTear});

  @override
  Widget build(BuildContext context) {
    final mid = top + (core.height - core.safe.bottom - top) * .44, x = core.width / 2;
    return Stack(
      children: [
        Positioned.fill(
          child: TweenAnimationBuilder(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Pace.enter,
            builder: (context, t, _) => GestureDetector(behavior: HitTestBehavior.opaque, onTap: onStay, child: ColoredBox(color: Color.fromRGBO(6, 3, 2, .92 * t))),
          ),
        ),
        Positioned(
          left: x - 440,
          width: 880,
          top: mid - 250,
          height: 210,
          child: Entrance(
            distance: 40,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Semantics(liveRegion: true, child: WorkedText(CartaDeVoces.perde, style: Face.title(78), craft: Craft.night, maxWidth: 860, maxHeight: 200, maxLines: 2, align: TextAlign.center)),
            ),
          ),
        ),
        for (final (side, label, kind, tap) in [(-1, CartaDeVoces.rasgar, PlateKind.danger, onTear), (1, CartaDeVoces.ficar, PlateKind.primary, onStay)])
          Positioned(
            left: x + (side < 0 ? -424 : 24),
            width: 400,
            top: mid + 40,
            child: Entrance(order: side < 0 ? 1 : 2, distance: 60, child: PlateButton(label: label, onTap: tap, kind: kind)),
          ),
      ],
    );
  }
}

class _Preparing extends CustomPainter {
  final void Function(double ratio) prepare;
  final double ratio;
  _Preparing(this.prepare, this.ratio);

  @override
  void paint(Canvas c, Size size) => prepare(ratio);
  @override
  bool shouldRepaint(_Preparing old) => old.ratio != ratio;
}

/// One line, as far as the paper and [Own.longest] go. What is too much of something that was
/// pasted, or of a word that a keyboard guessed, is left out at its end.
class OneLine extends TextInputFormatter {
  final Hand hand;
  OneLine(this.hand);

  bool _goes(String text) => text.characters.length <= Own.longest && PencilLine.fits(text, OwnPlan.room, hand);

  /// No line begins with a space, and none has two of them in a row.
  static String _clean(String text) => text.replaceAll(RegExp(r'\s+'), ' ').replaceFirst(RegExp('^ '), '');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) {
    final text = _clean(now.text);
    if (_goes(text)) return text == now.text ? now : _with(text, _clean(now.text.substring(0, math.max(0, now.selection.extentOffset))).length);
    // What both have in common stays, and as much of the rest as goes in.
    var head = 0, tail = 0;
    final least = math.min(old.text.length, text.length);
    while (head < least && old.text[head] == text[head]) {
      head++;
    }
    while (tail < least - head && old.text[old.text.length - 1 - tail] == text[text.length - 1 - tail]) {
      tail++;
    }
    // Two different pictures can begin or end with the same half of a letter.
    if (_half(text, head)) head--;
    if (_half(text, text.length - tail)) tail--;
    final before = text.substring(0, head), after = text.substring(text.length - tail);
    var more = text.substring(head, text.length - tail).characters;
    while (more.isNotEmpty && !_goes('$before$more$after')) {
      more = more.skipLast(1);
    }
    if (more.isEmpty && '$before$after' != old.text && !_goes('$before$after')) return old;
    UiSounds.play(UiCue.blocked, .6);
    return more.isEmpty && old.text.length >= before.length + after.length ? old : _with('$before$more$after', head + more.string.length);
  }

  /// Whether cutting [text] at [at] goes through the middle of a sign.
  static bool _half(String text, int at) => at > 0 && at < text.length && text.codeUnitAt(at) & 0xFC00 == 0xDC00 && text.codeUnitAt(at - 1) & 0xFC00 == 0xD800;

  static TextEditingValue _with(String text, int at) => TextEditingValue(text: text, selection: TextSelection.collapsed(offset: math.min(at, text.length)));
}

/// The paper, and the shadow it throws on the table.
void _paintSheet(Canvas c, Size s) {
  paintShadow(c, Path()..addRect((Offset.zero & s).deflate(2)), lift: 15);
  paintBlank(c);
}

/// Dark boards at night, with a lamp over the sheet and nothing else to look at.
void _paintTable(Canvas c, Size s) {
  final r = Offset.zero & s, lamp = Offset(s.width / 2, s.height * .42);
  c
    ..save()
    ..clipRect(r);
  paintWood(c, PlateShape(r, corner: 0, cut: Cut.chamfer), seed: 44, planks: math.max(3, (s.height / 390).round()), depth: 0);
  c
    ..drawRect(r, Paint()..blendMode = BlendMode.multiply..color = const Color(0xFF8A7565))
    ..drawRect(
      r,
      Paint()
        ..blendMode = BlendMode.multiply
        ..shader = ui.Gradient.radial(lamp, s.height * .56, const [Color(0xFFB79C80), Color(0xFF7E6550), Color(0xFF34231A), Color(0xFF0F0804)], const [0, .36, .72, 1]),
    )
    ..restore();
}
