import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

import '../content/roteiro.dart';
import '../game/letters.dart';
import '../game/rules.dart';
import '../ui/core_space.dart';
import '../ui/bakery.dart';
import '../ui/lettering.dart';
import '../ui/surfaces.dart';
import '../ui/theme.dart';
import '../ui/hold.dart' show PadTone;
import '../ui/icons.dart' show Glyph;
import '../ui/hud/bet.dart';
import '../ui/hud/blind_cloth.dart';
import '../ui/hud/bluff.dart';
import '../ui/hud/caption.dart';
import '../ui/hud/card_fuse.dart';
import '../ui/hud/cord_tag.dart';
import '../ui/hud/front_panel.dart';
import '../ui/hud/ghost_thumb.dart';
import '../ui/hud/item_card.dart';
import '../ui/hud/law_card.dart';
import '../ui/hud/leaf_result.dart';
import '../ui/hud/moon_pads.dart';
import '../ui/hud/pause.dart';
import '../ui/hud/pair_result.dart';
import '../ui/hud/peek_pad.dart';
import '../ui/hud/question_card.dart';
import '../ui/hud/round_banner.dart';
import '../ui/hud/seat_plate.dart';
import '../ui/hud/seat_result.dart';
import '../ui/hud/shell_count.dart';
import '../ui/hud/slate.dart';
import '../ui/hud/step_card.dart';
import '../ui/hud/thumb_mark.dart';
import '../ui/hud/wager.dart';
import '../ui/letters/gift_card.dart';
import '../ui/letters/letter_sheet.dart';
import '../ui/letters/owners_plate.dart' show OwnersArrival;
import '../ui/letters/stake_sheet.dart';
import '../ui/motion.dart' show Arrival, Entrance, HudSlot;
import 'choreography.dart';
import 'clock_duel.dart';
import 'director.dart';
import 'eyes_shut.dart';
import 'in_the_sun.dart';
import 'layout.dart';
import 'quick_draw.dart';
import 'rope_tug.dart';
import 'stage.dart';
import 'stage_painter.dart';
import 'step_in.dart';
import 'sticks_duel.dart';
import 'sun_cord.dart';

/// Everything drawn over the table that people read or press: one identical
/// panel per person, turned to each of them, plus what lies in the middle.
class Hud extends StatelessWidget {
  /// The least light there is on anything people read. With one candle each the table
  /// goes down to half of what it had, just when every word weighs most, and at half
  /// there is no word that can be read from a chair.
  static const leastLight = .85;

  /// What the plates call each side once it is over.
  static const ends = (won: 'Venceu', lost: 'No escuro', paid: 'À luz de velas', day: 'Amanheceu');

  final Director d;

  /// Small switches on the cloth of the pause.
  final List<PauseTool> tools;
  const Hud(this.d, {super.key, this.tools = const []});

  /// What comes down next, for each side, from the moment it is known what it is going to say.
  (Object, Size, Widget? Function(int side))? get _coming {
    if (d.ending != null || d.treating) return null;
    // Both sides of the table get the same letter, unless they wrote it to each other.
    if (d.letter case final it? when it.step == LetterStep.coming) return (it, LetterSheet.size, (side) => side == 0 || it.lines != null ? _Seat(d, side)._letter(it) : null);
    if (d.due case final sum?) return (('bill', d.treated), SeatResult.size, (side) => _Result(d, side)._result(sum));
    if (d.adding case final r?) return (r, SumPlaque.size, (side) => _Seat(d, side)._sum(r));
    if (d.roundWinner != null && !d.match.matchOver) return (d.match.round, RoundBanner.size, (side) => _Seat(d, side)._banner(d.match.round + 1).board);
    return null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (context, _) => Stack(
      clipBehavior: Clip.none,
      children: [
        for (final side in const [1, 0]) _turned(side, _Plate(d, side), floor: .88),
        // What lies on the table moves with the camera; the plates frame it.
        _Camera(
          stage: d.stage,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final side in const [1, 0]) _turned(side, _Seat(d, side)),
              // The rope and the matches lie on top of the slates, under everybody's hands.
              _Above(d.stage, busy: ContestPainter.busy, painter: ContestPainter.new),
              for (final side in const [1, 0]) _turned(side, _Shout(d, side)),
              _Middle(d),
              if (d.plating case final text?) Positioned.fill(child: _Plating(d, text)),
            ],
          ),
        ),
        _Above(d.stage, busy: GlassPainter.busy, painter: GlassPainter.new),
        // All the words of a bill, or both halves of a score, painted on the very frame where
        // they come down, would stop the table for as long as it takes to notice.
        if (_coming case (final Object what, final Size size, final piece))
          Positioned(
            key: const ValueKey('coming'),
            left: 0,
            top: 0,
            child: Beforehand(
              key: ValueKey(what),
              child: Column(children: [for (final side in const [1, 0]) SizedBox.fromSize(size: size, child: piece(side))]),
            ),
          ),
        if (d.letter case final it? when it.step == LetterStep.coming) Meanwhile(key: ObjectKey(it), [it.address.image]),
        for (final side in const [1, 0]) _turned(side, _Result(d, side)),
        Positioned.fill(
          child: cloth(
            shown: d.paused,
            from: d.sideOf(d.pausedBy),
            held: [
              for (final side in const [0, 1]) d.pauseMarks.held(d.personAt(side)),
            ],
            progress: d.pauseMarks.progress,
            faceToFace: !d.setup.sideBySide,
            leaving: [
              for (final side in const [0, 1]) _leave(d.personAt(side)),
            ],
            short: [
              for (final side in const [0, 1]) d.leaveShort[d.personAt(side)] > 0,
            ],
            onLeaveStart: (side) => d.leaveDown(d.personAt(side)),
            onLeaveCancel: (side) => d.leaveUp(d.personAt(side)),
            tools: tools,
            day: d.stage.daylight,
          ),
        ),
      ],
    ),
  );

  /// The cloth of the pause, with all that lies on it. It is painted before the
  /// match, by whoever asks for it with the same words.
  static PauseCloth cloth({
    required bool shown,
    int from = 0,
    List<bool> held = const [false, false],
    double progress = 0,
    bool faceToFace = true,
    List<double> leaving = const [0, 0],
    List<bool> short = const [false, false],
    void Function(int side)? onLeaveStart,
    void Function(int side)? onLeaveCancel,
    required List<PauseTool> tools,
    double day = 0,
  }) => PauseCloth(
    shown: shown,
    from: from,
    held: held,
    progress: progress,
    title: Rotulo.pausa.toUpperCase(),
    markLabel: Rotulo.segure,
    faceToFace: faceToFace,
    leaveLabel: Rotulo.levantar.toUpperCase(),
    leaveProgress: leaving,
    leaveShort: short,
    shortLabel: Rotulo.fazSegurar.toUpperCase(),
    onLeaveStart: onLeaveStart,
    onLeaveCancel: onLeaveCancel,
    tools: tools,
    day: day,
  );

  Widget _turned(int side, Widget child, {double? floor}) => Positioned.fill(
    child: Transform.rotate(
      angle: seatAngle(side),
      child: _Lit(d, side, floor: floor, child: InTheSun(d.stage, side, child: child)),
    ),
  );
}

/// Follows the camera of the stage, as if glued to the leather.
class _Camera extends StatelessWidget {
  final Stage stage;
  final Widget child;
  const _Camera({required this.stage, required this.child});

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: AnimatedBuilder(
      animation: stage,
      child: RepaintBoundary(child: child),
      builder: (context, child) => Transform(
        transform: Matrix4.identity()
          ..translateByDouble(tableCenter.dx, tableCenter.dy, 0, 1)
          ..scaleByDouble(stage.zoom, stage.zoom, 1, 1)
          ..translateByDouble(-tableCenter.dx - stage.pan.dx, -tableCenter.dy - stage.pan.dy, 0, 1),
        child: child,
      ),
    ),
  );
}

/// What of the stage has to be drawn over the interface, and only while it is
/// [busy] there.
class _Above extends StatelessWidget {
  final Stage stage;
  final bool Function(Stage) busy;
  final CustomPainter Function(Stage) painter;
  const _Above(this.stage, {required this.busy, required this.painter});

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: stage,
        builder: (context, _) => !busy(stage)
            ? const SizedBox.shrink()
            : RepaintBoundary(
                child: CustomPaint(painter: painter(stage), size: Size.infinite),
              ),
      ),
    ),
  );
}

/// Everything the pads can say. Left goes against the rival, right comes to you.
abstract final class Choices {
  static const claim = Choice(Rotulo.cobrar, Rotulo.cobrarDetalhe, PadTone.brass);
  static const claimTap = Choice(Rotulo.cobrar, Rotulo.cobrarToque, PadTone.brass);
  static const accuse = Choice(Rotulo.falou, Rotulo.falouDetalhe, PadTone.brass);
  static const accuseTap = Choice(Rotulo.falou, Rotulo.falouToque, PadTone.brass);
  static const tell = Choice(Rotulo.falamos, Rotulo.falamosDetalhe, PadTone.brass);
  static const tellTap = Choice(Rotulo.falamos, Rotulo.falamosToque, PadTone.brass);
  static const spin = Choice(Rotulo.girar, Rotulo.girarDetalhe, PadTone.brass, arrow: MoonArrow.spin);
  static const rival = Choice('NO RIVAL', 'A vez passa', PadTone.wax, arrow: MoonArrow.up);
  static const house = Choice(Rotulo.naCasa, Rotulo.naCasaDetalhe, PadTone.wax, arrow: MoonArrow.up);
  static const self = Choice('EM VOCÊ', 'Vazio: jogue de novo', PadTone.lead, arrow: MoonArrow.down);

  /// The same target, once it wears a vest: whatever comes, the vest takes it, and
  /// whoever aims has to know before and not after.
  static Choice vested(Choice c) => Choice(c.label, Rotulo.coleteLeva, c.tone, arrow: c.arrow);
  static const full = Choice(Rotulo.ehCheio, Rotulo.palavraDetalhe, PadTone.brass);
  static const empty = Choice(Rotulo.ehVazio, Rotulo.palavraDetalhe, PadTone.brass);
  static const giveBack = Choice(Rotulo.devolvo, Rotulo.devolvoDetalhe, PadTone.wax, arrow: MoonArrow.up);
  static const face = Choice(Rotulo.encaro, Rotulo.encaroDetalhe, PadTone.lead, arrow: MoonArrow.down);
  static const doubt = Choice(Rotulo.duvido, Rotulo.duvidoDetalhe, PadTone.wax, arrow: MoonArrow.up, letter: 54);
  static Choice pull(int left) => Choice(Rotulo.puxar, Rotulo.puxarDetalhe(left), PadTone.lead, arrow: MoonArrow.down);
  static Choice bid(int n) => Choice(Rotulo.aguento(n), Rotulo.aguentoDetalhe(n), PadTone.lead, arrow: MoonArrow.down);

  /// How high most wagers go. Above that they are painted when it comes to it.
  static const bids = [1, 2, 3, 4, 5];

  /// The pairs that come up in [mode].
  static List<(Choice?, Choice?)> of(GameMode mode) => switch (mode) {
    GameMode.bluff => const [(full, empty), (giveBack, face)],
    GameMode.wager => [for (final n in bids) ...[(n == 1 ? null : doubt, bid(n)), (null, pull(n))], (doubt, null)],
    GameMode.chaos => [(rival, self), (spin, null), (vested(rival), vested(self))],
    GameMode.house => [(house, self), (house, vested(self)), (tell, null), (tellTap, null)],
    _ => [(rival, self), (vested(rival), vested(self))],
  };
}

extension on Hud {
  double _leave(int p) => ((d.leaving[p] ?? 0) / Core.holdSeconds).clamp(0, 1);
}

/// Dims one panel along with the light on its side, in small steps.
class _Lit extends StatefulWidget {
  final Director d;
  final int side;

  /// It never gets darker than this, 0..1. Without it there is [Hud.leastLight], and
  /// half of that goes for as long as the table holds its breath: with the gun on
  /// somebody, or a candle just put out, a bright tag would be all that anybody saw.
  final double? floor;
  final Widget child;
  const _Lit(this.d, this.side, {super.key, this.floor, required this.child});

  @override
  State<_Lit> createState() => _LitState();
}

class _LitState extends State<_Lit> {
  int _level = 20;

  @override
  void initState() {
    super.initState();
    widget.d.stage.addListener(_read);
  }

  @override
  void dispose() {
    widget.d.stage.removeListener(_read);
    super.dispose();
  }

  void _read() {
    final d = widget.d, s = d.stage;
    final floor = switch (d.ending) {
      // What people read before there are candles.
      null when d.letter != null || d.staking != null => .86,
      // Whoever has just lost it all still wants to know if it was the truth.
      null when d.verdict != null => Hud.leastLight,
      // .34 is no more than the shade over whoever waits, and people read by it.
      null => widget.floor ?? Hud.leastLight * (1 - s.black) * (1 - max(max(s.gun.aim, s.cower), (s.dark[widget.side] - .34) * 2).clamp(0, 1) * .5),
      // The dark on the side of whoever lost is for the table. The bill has small print in red.
      _ => 1.0,
    };
    // From the last flame until it is day nothing shines by itself: there is what the fire
    // throws this far on its way up the stairs, and then the sun.
    // Only what is there to be read as they stand before the blind has to be readable by it.
    final read = d.cord == null ? s.dawn : max(s.dawn, min(.8, s.dawn + d.cord!.t));
    final v = (d.dawning ? max(read, min(.95, .8 * s.lamp + .2 * s.fill)) : max(floor, s.edgeLight(widget.side))) * 20;
    if ((v - _level).abs() > .75) setState(() => _level = v.round());
  }

  @override
  Widget build(BuildContext context) {
    // The candle side of dim is warm, and the first light of the day more than that. By day
    // the mode has no say in it.
    final d = widget.d, k = _level / 20, warm = (1 - k) * (d.dawning ? 1.7 : 1), tint = Color.lerp(d.stage.mood.hud, const Color(0xFFFFFFFF), d.stage.dawn)!;
    return CoreSpace(
      pixelRatio: CoreSpace.ratioOf(context),
      light: Color.from(alpha: 1, red: k * tint.r, green: k * (1 - warm * .16) * tint.g, blue: k * (1 - warm * .34) * tint.b),
      child: widget.child,
    );
  }
}

/// The clock of the hand that shows what a mark is for, while [Director.lonely]:
/// below zero there is none. Both sides count the same silence, so the two hands
/// come down together, and are gone at the first touch of anybody.
class _Shown extends StatefulWidget {
  final Director d;
  final int side;
  final Widget Function(BuildContext context, ValueNotifier<double> clock) builder;
  const _Shown(this.d, this.side, {required this.builder});

  @override
  State<_Shown> createState() => _ShownState();
}

class _ShownState extends State<_Shown> {
  final _clock = ValueNotifier(-1.0);
  double? _from;

  @override
  void initState() {
    super.initState();
    widget.d.stage.addListener(_read);
  }

  @override
  void dispose() {
    widget.d.stage.removeListener(_read);
    _clock.dispose();
    super.dispose();
  }

  void _read() {
    final d = widget.d, m = d.marks, was = _clock.value;
    if (m == null || !d.lonely) {
      _from = null;
      _clock.value = -1;
      return;
    }
    final t = _clock.value = m.alone - (_from ??= m.alone);
    // One sound for the two of them, and only until it has been understood.
    if (widget.side == 0 && t < GhostThumb.round * 3 && GhostThumb.presses(t) && !GhostThumb.presses(was)) d.audio.play('ghost_tap');
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _clock);
}

/// What to do with the end of the cord that lies before [p]: it says so on it and, to whoever
/// still waits for something, a hand shows it.
class _Cord extends StatefulWidget {
  final Director d;
  final SunCord cord;
  final int p;
  const _Cord(this.d, this.cord, this.p);

  @override
  State<_Cord> createState() => _CordState();
}

class _CordState extends State<_Cord> {
  /// Seconds before the hand comes for the first time.
  static const _patience = 1.5;
  final _clock = ValueNotifier(-1.0);

  @override
  void initState() {
    super.initState();
    widget.d.stage.addListener(_read);
  }

  @override
  void dispose() {
    widget.d.stage.removeListener(_read);
    _clock.dispose();
    super.dispose();
  }

  void _read() => setState(() => _clock.value = widget.cord.pulled[widget.p] > 0 || widget.cord.held(widget.p) || widget.cord.byItself ? -1 : widget.cord.t - _patience);

  @override
  Widget build(BuildContext context) {
    final it = widget.cord, lefty = widget.d.setup.leftHanded[widget.p], down = Offset(0, SunCord.travel * it.pulled[widget.p]);
    const knot = CordTag.knot;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: cordEnd.dx - (lefty ? CordTag.size.width - knot.dx : knot.dx),
            top: cordEnd.dy - knot.dy + down.dy,
            child: Opacity(
              opacity: (min(1.0, it.t / .25) * (1 - (it.pulled[widget.p] - .3) / .4)).clamp(0, 1),
              child: CordTag(leftHanded: lefty),
            ),
          ),
          Positioned.fromRect(
            rect: Rect.fromCircle(center: bigMark, radius: bigMarkRadius),
            child: GhostThumb(clock: _clock, leftHanded: lefty, reach: _Plate.origin.dy - bigMark.dy, pull: SunCord.travel * .8),
          ),
        ],
      ),
    );
  }
}

/// The plate of the owners on its way to the ring, in the light it will have
/// there.
class _Plating extends StatelessWidget {
  final Director d;
  final String text;
  const _Plating(this.d, this.text);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: d.stage,
      child: OwnersArrival(text: text, onLand: d.show.plateLands),
      builder: (context, child) => CoreSpace(pixelRatio: CoreSpace.ratioOf(context), light: StagePainter(d.stage).ringLight(0), child: child!),
    ),
  );
}

/// What lies in the middle of the table, for both people.
class _Middle extends StatelessWidget {
  final Director d;
  const _Middle(this.d);

  @override
  Widget build(BuildContext context) {
    final law = d.lawCard, word = d.word, bid = d.bidPlaque, both = !d.setup.sideBySide;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (word != null && d.verdict == null)
          _Slam(
            key: const ValueKey('word'),
            d: d,
            reader: d.sideOf(1 - word.by),
            size: WordPlaque.size,
            aside: d.wordAside ? .76 : null,
            child: WordPlaque(word: word.shell == Shell.live, by: Rotulo.palavraDe(d.names[word.by]), full: Rotulo.ehCheio, empty: Rotulo.ehVazio),
          ),
        if (bid != null && d.pullsLeft == null)
          _Slam(
            key: ValueKey(('bid', bid)),
            d: d,
            reader: d.sideOf(1 - bid.by),
            size: BidPlaque.size,
            aside: d.phase == Phase.bid ? .66 : null,
            child: BidPlaque(n: bid.n, by: Rotulo.aguenta(d.names[bid.by]), unit: bid.n == 1 ? 'clique' : 'cliques'),
          ),
        if (law != null)
          Positioned.fromRect(
            key: const ValueKey('law'),
            rect: Rect.fromCenter(center: tableCenter, width: LawCard.size.width, height: LawCard.size.height),
            child: LawCard(
              key: ValueKey(law),
              nome: law.texto.nome.toUpperCase(),
              frase: law == Law.vira && !both ? Rotulo.viraLadoALado : law.texto.frase,
              emblem: law.index,
              twoWays: both,
            ),
          ),
      ],
    );
  }
}

/// A plate slammed on the middle of the table, turned to [reader]. When it is
/// time to decide it slides to the far half of the ring, [aside] of its size.
class _Slam extends StatelessWidget {
  final Director d;
  final int reader;
  final Size size;
  final double? aside;
  final Widget child;
  const _Slam({super.key, required this.d, required this.reader, required this.size, required this.aside, required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: aside == null ? 0 : 1),
    duration: const Duration(milliseconds: 380),
    curve: Curves.easeInOutCubic,
    // The barrel rises over whatever lies on the leather.
    child: AnimatedBuilder(
      animation: d.stage,
      builder: (context, child) => Opacity(opacity: (1 - d.stage.gun.aim * 2.6).clamp(0, 1), child: child),
      child: RepaintBoundary(child: _Lit(d, reader, child: child)),
    ),
    builder: (context, t, child) {
      final at = Offset.lerp(tableCenter, seat(reader, const Offset(500, 874)), t)!;
      return Positioned.fromRect(
        rect: Rect.fromCenter(center: at, width: size.width, height: size.height),
        child: IgnorePointer(
          child: Transform.rotate(
            angle: seatAngle(reader),
            child: Transform.scale(scale: 1 + ((aside ?? 1) - 1) * t, child: child),
          ),
        ),
      );
    },
  );
}

/// Brass disc with the position of the shell being shown.
class _Ordinal extends StatelessWidget {
  final int n;
  const _Ordinal(this.n);

  @override
  Widget build(BuildContext context) => Entrance(
    key: ValueKey(n),
    arrival: Arrival.drop,
    child: Baked(
      bakeKey: ('ordinal', n),
      bleed: const EdgeInsets.fromLTRB(20, 14, 20, 34),
      paint: (c, s) {
        final shape = PlateShape(Offset.zero & s, corner: s.width / 2, cut: Cut.round);
        paintShadow(c, shape.at(), lift: 12);
        paintMetal(c, shape, seed: 60 + n, depth: 6);
        final l = Label('$nº', Face.title(96), maxWidth: s.width - 44);
        l.paint(c, l.centredOn(s.center(Offset.zero)), Craft.engraved);
      },
    ),
  );
}

/// One person's side of the table.
abstract class _Side extends StatelessWidget {
  final Director d;
  final int side;
  const _Side(this.d, this.side);

  int get p => d.personAt(side);
  bool get asked => d.asked == p;
  Match get m => d.match;

  /// The two halves of whatever this person can decide right now.
  (Choice?, Choice?) get choices {
    if (!asked) {
      final tap = d.setup.tapToArm, claim = d.canClaim ? (tap ? Choices.claimTap : Choices.claim) : null;
      if (d.canTell) return (tap ? Choices.tellTap : Choices.tell, claim);
      return d.canAccuse ? (tap ? Choices.accuseTap : Choices.accuse, claim) : (claim, null);
    }
    return switch (d.phase) {
      Phase.turn when m.law == Law.garrafa => (Choices.spin, null),
      Phase.turn => (m.mode == GameMode.house ? Choices.house : _aimed(Choices.rival, 1 - p), _aimed(Choices.self, p)),
      Phase.word => (Choices.full, Choices.empty),
      Phase.answer => (Choices.giveBack, Choices.face),
      Phase.bid => (m.bid > 0 ? Choices.doubt : null, d.pick <= m.maxBid && d.pick >= m.minBid ? Choices.bid(d.pick) : null),
      Phase.pull => (null, Choices.pull(m.pullsLeft)),
      _ => (null, null),
    };
  }

  Choice _aimed(Choice c, int target) => m.vests[target] ? Choices.vested(c) : c;

  /// The night ends, or has just ended: there is nothing left to pause, nor to look up.
  bool get dawns => d.dawning || d.stage.dawn > 0;

  /// The step of the cellar they play on, while its coin lies on the table. On the
  /// first one there is nothing that the table has not taught.
  Cellar? get depth => m.mode == GameMode.house && d.landing != Cellar.door && d.stepCard == null && m.loads > 0 && d.ending == null && !dawns ? d.landing : null;

  /// They are reading the small print of the law, or of all those steps; and that has
  /// to wait while the house asks.
  bool get noting => d.seats[p].note && !d.houses && (d.lawSeal != null || depth != null);

  /// Something of their own lies open on the leather, over the pads.
  bool get reading => d.seats[p].card != null || d.seats[p].eyeHeld || noting;

  /// A vest stands before the candles, or what a shell left of it is on its way out:
  /// that is what both people look at, and right where a paper on the tray would lie.
  bool get guarded => d.stage.props.any((it) => it.above && it.sprite.startsWith('vest') && (it.pos.dy > tableCenter.dy) == (side == 0));

  /// Where the paper with the words may lie on this side right now, from the
  /// middle of the table, the best place first. Often there is none: no word is
  /// worth hiding what somebody reads, holds, aims with or chooses from.
  List<double> get room {
    // The card of a step takes the whole tray, and the list of them most of it.
    if (d.stepCard != null || noting && depth != null) return const [];
    // The table counts out loud over the dial, while there is nothing on it.
    if (d.clock case final c? when d.ending == null) return c.state == ClockState.done || c.state == ClockState.luck ? const [] : const [214];
    // Under the window of the question, whose wings hang lower as a looking glass, or
    // under what came of it.
    if ((d.front != null || d.stepped != null || d.slip != null) && d.ending == null) return d.gunUp ? const [] : [d.front != null && m.mirrored ? 388 : 365];
    if (d.ending != null || d.question?.to == p || d.contest && (d.blind == null || !asked)) return const [];
    if (d.letter case final it? when it.step.index >= LetterStep.opening.index) return const [];
    final (left, right) = choices;
    final at = d.marks?.at;
    final leather =
        left == null &&
        right == null &&
        !reading &&
        !d.gunUp &&
        m.spun == null &&
        d.aimedAt == null &&
        d.count == null &&
        d.lawCard == null &&
        d.verdict == null &&
        d.roundBanner == null &&
        d.staking == null &&
        at != midMark &&
        !(d.wordAside && d.word != null && !asked) &&
        !(d.phase == Phase.bid && d.bidPlaque != null && !asked);
    // The other place is the far row of the tray, where it is empty, or with the
    // round over and all of it about to be swept away. A law is the one thing
    // read over whatever lies there: its card has the middle, and nobody is
    // choosing.
    final far = [for (var i = Match.slots ~/ 2; i < Match.slots; i++) m.items[p][i] ?? d.stage.items[side][i]];
    final bare = d.roundWinner != null || (m.mode == GameMode.wager ? d.stage.slips[side].length <= 4 : far.nonNulls.isEmpty);
    return [
      // A bid that has just been slammed in the middle leaves it less room.
      if (leather) d.bidPlaque != null && d.pullsLeft == null ? 264 : 214,
      if (at != bigMark && !guarded && !d.contest && (bare || d.lawCard != null)) tray,
    ];
  }

  /// From the middle to the far row of the tray, and to the tips of the flames.
  static const tray = 724.0, flames = 759.0;

  /// [id] keeps a piece itself when others come and go around it: without one,
  /// a tag on the tray would make the caption forget what it was saying.
  Widget _at(String id, Offset at, Size size, Widget child) => Positioned(key: ValueKey(id), left: at.dx, top: at.dy, width: size.width, height: size.height, child: child);
}

/// Everything within reach of one person, on their half of the ring and on
/// their tray.
class _Seat extends _Side {
  const _Seat(super.d, super.side);

  Widget _scaled(String id, Offset centre, Size size, double k, Widget child) => Positioned.fromRect(
    key: ValueKey(id),
    rect: Rect.fromCenter(center: centre, width: size.width, height: size.height),
    child: IgnorePointer(
      child: k == 1 ? child : Transform.scale(scale: k, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final v = d.seats[p], card = v.card;
    final (left, right) = choices;
    final law = d.lawSeal, step = depth, pads = (left != null || right != null) && !reading;
    final hold = d.holds[p], marks = d.marks, blind = d.blind, lefty = d.setup.leftHanded[p];
    // In a contest only who used the blindfold has something to look at.
    final front = d.front, asks = front != null && front.state.index < StepState.shut.index;
    final eye = asks || d.hasEye(p) && (!d.contest || blind != null && asked);
    final question = d.question?.to == p ? d.question!.text : null;
    final line = _paper, places = room, speaks = line != null && places.isNotEmpty;
    final slips = m.mode == GameMode.wager ? d.stage.slips[side].length : 0, count = d.count;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (count != null && !d.contest)
          _at('count', const Offset(170, 1238), ShellCount.size, ShellCount(live: count.live ?? 0, blank: count.total - (count.live ?? 0), hidden: count.live == null)),
        if (d.counted case final n? when count == null && !d.contest && d.ending == null)
          _at(
            'tag',
            lefty ? CountTag.originLeftHanded : CountTag.origin,
            CountTag.size,
            IgnorePointer(
              child: Entrance(
                arrival: Arrival.drop,
                child: CountTag(live: n.live, total: n.total, coin: n.coin, leftHanded: lefty),
              ),
            ),
          ),
        _at('banner', RoundBanner.origin, RoundBanner.size, IgnorePointer(child: HudSlot(child: d.roundBanner == null ? null : _banner(d.roundBanner!)))),
        if (slips > 0)
          _at('bids', BidGrid.origin, BidGrid.size, BidGrid(count: slips, chosen: asked && d.phase == Phase.bid ? d.pick : 0, committed: m.bid)),
        if (m.mode == GameMode.bluff)
          for (final (k, truth) in d.verdicts[p].indexed)
            _at(
              'verdict$k',
              slotPos(0, Bluff.cells[k]) + Bluff.tagged - VerdictTag.size.center(Offset.zero),
              VerdictTag.size,
              Entrance(
                key: ValueKey((k, truth)),
                arrival: Arrival.drop,
                child: VerdictTag(lied: !truth),
              ),
            ),
        // The paper lies on top of whatever is on the tray, and is read by the
        // light of its own burning when there is no other.
        Positioned.fill(
          key: const ValueKey('caption'),
          child: _Lit(
            d,
            side,
            floor: Hud.leastLight,
            child: NarratorCaption(
              seat: 0,
              text: speaks ? line.text : null,
              line: line?.id,
              distance: places.firstOrNull ?? _Side.tray,
              also: places.length > 1 ? places.last : null,
              limit: _Side.flames,
              rule: line?.rule ?? false,
              late: line != null && line.id == d.caption?.id && !line.rule && d.captionAge > .6,
            ),
          ),
        ),
        if (d.pullsLeft case final left? when !asked) _scaled('pulls', const Offset(500, 1325), PullCounter.size, 1, PullCounter(left: left)),
        _at('question', QuestionCard.origin, QuestionCard.size, IgnorePointer(child: HudSlot(child: question == null ? null : QuestionCard(question)))),
        if (d.paradeAt case final n?) _scaled('ordinal', const Offset(500, 1400), const Size(170, 170), 1, _Ordinal(n)),
        if (d.verdict case final truth?)
          _scaled('truth', const Offset(500, 1380), TruthStamp.size, .70, TruthStamp(lied: !truth, twoWays: false, lie: Rotulo.mentiu, truth: Rotulo.verdade)),
        _at(
          'pads',
          MoonPads.origin,
          MoonPads.size,
          _Lit(
            d,
            side,
            floor: Hud.leastLight,
            child: ValueListenableBuilder(
              valueListenable: d.progress[p],
              builder: (context, t, _) => MoonPads(
                left: left,
                right: right,
                shown: pads,
                enabled: asked ? d.open : true,
                progress: t,
                holding: hold?.pad ?? (asked ? d.armedPad : null),
                bare: d.aimedAt == p,
                armed: asked && d.armedPad != null,
                onStart: (i) => d.padDown(p, i),
                onCancel: () => d.padUp(p),
              ),
            ),
          ),
        ),
        if (eye || v.eyeHeld)
          _at(
            'peek',
            PeekPad.origin,
            PeekPad.size,
            PeekPad(
              known: d.knownBy(p),
              open: v.eyeOpen,
              leftHanded: lefty,
              enabled: hold == null && d.holds.every((h) => h?.aimAt == null) && (blind == null || blind.state == BlindState.shut),
              canSwap: d.phase == Phase.word,
              onHold: (on) => on ? d.eyeDown(p) : d.eyeUp(p),
              boxed: asks,
              mirror: asks && m.mirrored,
              taps: asks && d.setup.tapToArm,
              whose: asks ? _whose : null,
              hint: asks ? _lid(front) : Rotulo.espiarCobrir,
              day: d.stage.daylight,
            ),
          ),
        _at('beats', BeatMarks.origin, BeatMarks.size, IgnorePointer(child: HudSlot(instant: true, child: front == null || !_counting(front, speaks) ? null : BeatMarks(beat: front.beats)))),
        _at('front', FrontPlate.origin, FrontPlate.size, IgnorePointer(child: HudSlot(instant: true, child: d.gunUp ? null : _step()))),
        _at(
          'card',
          const Offset(40, 1240),
          ItemCard.size,
          IgnorePointer(
            ignoring: card == null,
            child: HudSlot(child: card == null ? null : _card(card)),
          ),
        ),
        _at('bet', BetPlaque.origin, BetPlaque.size, IgnorePointer(child: HudSlot(instant: true, child: _bet()))),
        _at('advice', QuestionCard.origin, QuestionCard.size, IgnorePointer(child: HudSlot(child: _advice()))),
        _at(
          'slate',
          SlateBoard.origin,
          SlateBoard.size,
          IgnorePointer(
            child: HudSlot(edge: SlateBoard.travel, child: _slate(context)),
          ),
        ),
        if (d.phase == Phase.answer && !asked)
          Positioned.fromRect(
            key: const ValueKey('hand'),
            rect: Rect.fromCircle(center: handMark, radius: handMarkRadius),
            child: IgnorePointer(
              child: ThumbMark(radius: handMarkRadius, label: Rotulo.segure, state: d.handOn ? ThumbState.held : ThumbState.idle),
            ),
          ),
        if (law != null && d.ending == null) _at('seal', const Offset(0, 1122), LawSeal.size, LawSeal(emblem: law.index, nome: law.texto.nome, onTap: () => d.readLaw(p))),
        _at('step', StepSeal.origin, StepSeal.size, HudSlot(instant: true, child: step == null ? null : StepSeal(step: step, onTap: d.houses ? null : () => d.readLaw(p)))),
        _at(
          'note',
          LawNote.origin,
          LawNote.size,
          IgnorePointer(
            child: HudSlot(
              child: !noting || law == null ? null : LawNote(key: ValueKey(law), emblem: law.index, nome: law.texto.nome.toUpperCase(), frase: law.texto.frase, regra: law.texto.detalhe),
            ),
          ),
        ),
        // Paper to be read in a dark room, and by whoever asked for it.
        _at('steps', StepNote.origin, StepNote.sizeOf(d.landing), IgnorePointer(child: HudSlot(child: !noting || step == null ? null : _Lit(d, side, floor: Hud.leastLight, child: StepNote(depth: step))))),
        _at(
          'descent',
          StepCard.origin,
          StepCard.size,
          IgnorePointer(
            child: HudSlot(
              instant: true,
              child: switch ((d.leafCard, d.stepCard)) {
                (final day?, _) => _Lit(d, side, key: ValueKey(day), floor: Hud.leastLight, child: LeafCard(day: day, art: d.stage.assets.leaf)),
                (_, final it?) => _Lit(d, side, key: ValueKey(it), floor: Hud.leastLight, child: StepCard(step: it)),
                _ => null,
              },
            ),
          ),
        ),
        if (d.ending == null && !d.paused)
          _at(
            'nail',
            PauseNail.origin,
            PauseNail.size,
            // Not while the gun lies on it, laid aside for the shells or the matches.
            HudSlot(
              child: d.gunAside == (side == 0 ? 1 : -1) || dawns
                  ? null
                  : PauseNail(
                      progress: ((d.nails[p] ?? 0) / Core.nailSeconds).clamp(0, 1),
                      pending: d.pausePending,
                      short: d.nailShort[p] > 0,
                      onStart: () => d.nailDown(p),
                      onCancel: () => d.nailUp(p),
                    ),
            ),
          ),
        // Folded shut it shows nothing. The paper is ready since the drawer knocked, and the next
        // marks of the ceremony are made while the seal waits for people.
        if (d.letter case final it? when it.step != LetterStep.coming) ...[
          _at(
            'letter',
            LetterSheet.origin,
            LetterSheet.size,
            IgnorePointer(
              child: AnimatedBuilder(animation: it.pages, builder: (context, _) => _letter(it)),
            ),
          ),
          Meanwhile(
            key: const ValueKey('letter marks'),
            [
              for (final word in [if (it.gift != null) Rotulo.virem, it.gift == Gift.owners ? Rotulo.assinem : Rotulo.guardem])
                (ratio) => ThumbMark.prepare(ratio, radius: bigMarkRadius, label: word),
            ],
          ),
        ],
        _at('stake', StakeSheet.origin, StakeSheet.size, HudSlot(child: d.staking == null ? null : _stake(d.staking!))),
        if (d.cord case final it?) Positioned.fill(key: const ValueKey('cord'), child: _Cord(d, it, p)),
        if (marks != null && d.ending == null)
          Positioned.fromRect(
            key: const ValueKey('mark'),
            rect: Rect.fromCircle(center: marks.at, radius: marks.radius),
            child: IgnorePointer(
              child: _Shown(
                d,
                side,
                builder: (context, clock) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ValueListenableBuilder(
                      valueListenable: clock,
                      builder: (context, t, _) => ThumbMark(
                        radius: marks.radius,
                        label: v.notice ?? (d.draw?.state == DrawState.signal && !d.setup.byLuck ? Rotulo.solte : marks.label),
                        progress: max(marks.progress, GhostThumb.fill(t)),
                        state: v.notice != null ? ThumbState.warning : (marks.held(p) || GhostThumb.presses(t) ? ThumbState.held : ThumbState.idle),
                      ),
                    ),
                    GhostThumb(clock: clock, radius: marks.radius, leftHanded: lefty, reach: _Plate.origin.dy - marks.at.dy),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// What the paper on this side says: what the house whispers to this person,
  /// where a shell is going, or what the table tells everybody.
  ({String text, Object id, bool rule})? get _paper {
    if (d.whispers case final w?) return (text: w[p].texto, id: ('whisper', m.asked), rule: false);
    if (d.goingBack) return (text: Rotulo.voltaNaCasa, id: ('back', m.asked), rule: false);
    if (d.slip == Slip.again) return (text: Rotulo.casaDaOutros, id: ('slip', m.asked), rule: true);
    final line = d.caption;
    return line == null || (line.to ?? p) != p ? null : (text: line.text, id: line.id, rule: line.rule);
  }

  /// Whose shell stands behind the window, over the word itself.
  String get _whose => m.mirrored ? Rotulo.esteEhSeu : d.names[1 - p];

  /// What is on the lid of the window: whose shell that is, from before anybody holds
  /// it, and the question itself once it has shut for good.
  String _lid(StepIn f) => f.strayed(p)
      ? Rotulo.volte
      : f.blink && f.beats > 0
      ? Rotulo.quemEntra
      : (m.mirrored ? Rotulo.esteEhSeu : Rotulo.esteEhDe(d.names[1 - p]));

  /// The lamps come up once nothing covers their place, and always with a beat.
  bool _counting(StepIn f, bool papered) => f.state == StepState.asking && (f.beats > 0 || !papered && !d.murmuring);

  /// Who stepped in, and who has let go too soon.
  Widget? _step() {
    if (d.slip != null) return FrontPlate(key: const ValueKey('slip'), inFront: null, text: '${Rotulo.soltaramCedo.$1} ${Rotulo.soltaramCedo.$2}');
    final s = d.stepped;
    return s == null ? null : FrontPlate(key: ValueKey(s[p]), inFront: s[p], text: s[p] ? Rotulo.entrou : Rotulo.ficou);
  }

  /// One of the seven, and what came along on its other side.
  Widget _letter(LetterView it) {
    final assets = d.stage.assets, name = switch (it.gift) {
      Gift.vest => 'item_vest',
      Gift.watch => 'item_watch',
      _ => null,
    };
    final gift = it.gift;
    return LetterSheet(
      letter: gift == null
          ? LetterText.own(it.lines![p], de: d.names[1 - p], para: d.names[p], noite: it.wrote!)
          : LetterText.of(gift, year: dataDaCarta(it.night)),
      open: it.open.value,
      ink: it.ink.value,
      turn: it.turn.value,
      paper: assets.has('letter_paper') ? assets.image('letter_paper') : null,
      back: gift == null ? null : GiftCard(gift: gift, picture: name != null && assets.has(name) ? assets.image(name) : null, note: it.here ? gift.carta.agora : null),
    );
  }

  Widget _stake(StakeView v) => StakeSheet(
    key: ObjectKey(v),
    heading: Rotulo.quemPerderDeve,
    options: v.options,
    mine: v.picks[p],
    theirs: v.picks[1 - p],
    agreed: v.agreed,
    badge: v.again ? Rotulo.dobroOuNada : null,
    onPick: (line) => d.pickStake(p, line),
  );

  /// What this person bet on, and then what it added up to.
  Widget? _bet() {
    final s = d.sticks, r = d.sum;
    if (s == null) return null;
    if (r == null) {
      return BetPlaque(key: const ValueKey('bet'), text: asked ? Rotulo.parEhSeu : Rotulo.imparEhSeu, seal: Rotulo.pronto, ready: s.byLuck || s.ready(p), beat: s.knocks);
    }
    return _sum(r);
  }

  Widget? _sum(SticksResult r) {
    final sum = r.fingers[0] + r.fingers[1], won = r.winner == d.asked;
    // One side did not show: its slate says so, and there is nothing to add.
    if (sum > 0 && r.fingers.contains(0)) return null;
    return SumPlaque(
      key: const ValueKey('sum'),
      sum: sum > 0 ? sum : null,
      parity: sum == 0 ? Rotulo.ninguem : (sum.isEven ? Rotulo.par : Rotulo.impar),
      detail: !won ? Rotulo.ninguemLeva : (asked ? Rotulo.voceLeva : Rotulo.levaDeVoce),
      mine: sum > 0 && r.winner == p,
    );
  }

  /// The slate over the tray, for as long as fingers are wanted there.
  Widget? _slate(BuildContext context) {
    SlateBoard words((String, String) w, String line, {bool lit = false}) => SlateBoard(left: w.$1, right: w.$2, line: line, lit: lit);
    if (d.sticks case final s? when !s.byLuck) {
      if (d.sum case final r? when r.fingers[p] == 0) return words(Rotulo.naoMostrou, '');
      final many = s.tooMany(p);
      return SlateBoard(line: many ? Rotulo.dedosDemais : Rotulo.mostreDedos, warning: many, fingers: true);
    }
    if (d.clock case final c?) return c.byLuck || c.state == ClockState.luck ? null : _count(c, context);
    final r = d.tug;
    if (r == null || r.byLuck || r.state == RopeState.luck) return null;
    final go = r.contested, over = r.state == RopeState.done;
    final (String, String)? verdict = over && r.broke
        ? Rotulo.cordaPartiu
        : over && !go && r.winner != p
        ? Rotulo.naoSegurou
        : null;
    if (r.state == RopeState.tying) {
      // Nothing may be left to paint on the frame of the signal.
      final ratio = CoreSpace.ratioOf(context);
      SlateBoard.prepare(ratio, left: Rotulo.bataDedo.$1, right: Rotulo.bataDedo.$2, lit: true);
      GoStamp.prepare(ratio, Rotulo.ja);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        verdict != null ? words(verdict, '') : words(go ? Rotulo.bataDedo : Rotulo.segureCorda, Rotulo.ritmo, lit: r.state == RopeState.pull),
        if (verdict == null)
          Positioned.fromRect(
            rect: Rect.fromCircle(center: SlateBoard.mark, radius: bigMarkRadius),
            child: ThumbMark(radius: bigMarkRadius, progress: go ? 0 : r.grip, state: r.held(p) ? ThumbState.held : ThumbState.idle),
          ),
      ],
    );
  }

  /// Where to hold while counting, and then how long it was. From the signal on
  /// it looks the same whatever anybody does.
  Widget _count(ClockDuel c, BuildContext context) {
    if (c.state == ClockState.coming) GoStamp.prepare(CoreSpace.ratioOf(context), Rotulo.ja);
    SlateBoard words((String, String) w, String line, {bool bad = false}) => SlateBoard(left: w.$1, right: w.$2, line: line, warning: bad);
    final v = d.times, over = c.state == ClockState.done, ms = v?.result.times[p], pays = v != null && v.judged && v.result.loser == p, crowded = c.crowded(p);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (v != null && v.told[p])
          ms == null ? words(Rotulo.segurouDemais, '', bad: pays) : SlateBoard(number: Rotulo.segundos(ms), line: Rotulo.errouPor(ms), warning: pays)
        else if (over && !c.contested && c.let[p] == null)
          words(Rotulo.naoSegurou, '', bad: true)
        else if (v != null)
          // Wiped, while its hand is still on the way.
          const SlateBoard(line: '')
        else
          words(Rotulo.segureConte, Rotulo.solteNosSete),
        if (!over)
          Positioned.fromRect(
            rect: Rect.fromCircle(center: SlateBoard.mark, radius: bigMarkRadius),
            child: ThumbMark(
              radius: bigMarkRadius,
              label: crowded ? Rotulo.umDedoSo : null,
              progress: c.grip,
              state: crowded ? ThumbState.warning : (c.held(p) ? ThumbState.held : ThumbState.idle),
            ),
          ),
      ],
    );
  }

  /// What whoever used the blindfold has to wait for, and then do.
  Widget? _advice() {
    final b = d.blind;
    if (b == null || !asked || b.state == BlindState.over) return null;
    final text = switch (b.state) {
      BlindState.shut => b.dark ? Rotulo.segureEcubra : Rotulo.tirouDedo(d.names[1 - p]),
      _ => Rotulo.espereFechar(d.names[1 - p]),
    };
    return QuestionCard(text, key: ValueKey(text), heading: Item.blindfold.texto.nome.toUpperCase());
  }

  RoundBanner _banner(int round) => RoundBanner(round: round, myWins: m.wins[p], rivalWins: m.wins[1 - p], last: m.wins.every((w) => w == m.mode.winsNeeded - 1));

  Widget _card((int, int) card) {
    final it = m.items[card.$1][card.$2]!, t = it.texto;
    return Stack(
      key: ValueKey(card),
      clipBehavior: Clip.none,
      children: [
        ItemCard(
          name: t.nome,
          effect: d.setup.byLuck ? t.efeitoNaSorte : t.efeito,
          flavour: t.sabor,
          useLabel: d.phase == Phase.take ? Rotulo.levar : Rotulo.usar,
          blockedReason: d.whyNot(p, card),
          onUse: d.useCard,
          onClose: () => d.closeCard(p),
        ),
        // The card lies over the last seconds of the ring: whoever reads has
        // them round what they are reading.
        if (asked) Positioned.fill(child: CardFuse(clock: d.stage, sight: _fuse)),
      ],
    );
  }

  FuseSight _fuse() => (left: d.stage.cord, on: d.stage.cordOn, alarm: d.stage.alarm, time: d.stage.time);
}

/// What is said over the rope and the hands: the order to pull, and the cloth
/// over the eyes of one person, which hides everything else on their side.
class _Shout extends _Side {
  const _Shout(super.d, super.side);

  @override
  Widget build(BuildContext context) {
    if (d.blind case final b? when !asked && b.state == BlindState.falling && d.stage.cloth[side] == 0) {
      // Nothing may be left to paint while it falls.
      BlindCloth.prepare(
        CoreSpace.ratioOf(context),
        words: [
          if (b.byLuck) Rotulo.olheParaOLado else ...[Rotulo.fecheOsOlhos, Rotulo.olhosFechados],
          Rotulo.podeOlhar,
        ],
        note: b.byLuck ? null : Rotulo.dedoAteOSino,
        painted: !d.stage.assets.has('blind_cloth'),
      );
    }
    return IgnorePointer(child: _layers());
  }

  Widget _layers() => Stack(
    clipBehavior: Clip.none,
    children: [
      _at('go', GoStamp.origin, GoStamp.size, HudSlot(instant: true, child: d.shout ? const GoStamp(text: Rotulo.ja) : null)),
      if (d.blind case final b? when !asked) _at('cloth', BlindCloth.origin, BlindCloth.size, AnimatedBuilder(animation: d.stage, builder: (context, _) => _veil(b))),
    ],
  );

  Widget _veil(EyesShut b) {
    final shut = b.state == BlindState.shut, over = b.state == BlindState.over, assets = d.stage.assets;
    return BlindCloth(
      cloth: assets.has('blind_cloth') ? assets.image('blind_cloth') : null,
      fall: d.stage.cloth[side],
      words: over ? Rotulo.podeOlhar : (b.byLuck ? Rotulo.olheParaOLado : (shut ? Rotulo.olhosFechados : Rotulo.fecheOsOlhos)),
      dim: shut,
      note: over || b.byLuck ? null : Rotulo.dedoAteOSino,
      mark: over || b.byLuck
          ? null
          : b.finger
          ? ThumbState.held
          : (shut && !b.dark ? ThumbState.warning : ThumbState.idle),
      progress: shut ? 0 : b.progress,
    );
  }
}

/// The bill of one person.
class _Result extends _Side {
  const _Result(super.d, super.side);

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [_at('bill', SeatResult.origin, SeatResult.size, HudSlot(child: d.ending == null || d.closed ? null : _result(d.ending!)))],
  );

  Widget _result(MatchSummary sum) {
    final won = d.wins(p, sum.winner), bill = d.bills![p], m = d.marks, assets = d.stage.assets;
    final held = m != null && m.held(p) ? ThumbState.held : ThumbState.idle, leaving = ((d.leaving[p] ?? 0) / Core.holdSeconds).clamp(0.0, 1.0);
    final arrived = d.arrived?.carta.chegou ?? (d.oursNext ? Rotulo.chegouCarta : null), opens = arrived == null ? null : Rotulo.abreNaProxima, seal = assets.has('seal') ? assets.image('seal') : null;
    final tack = bill.fresh ? assets.image('tack') : null;
    void change() => d.end(After.change);
    if (sum.leaf case final leaf?) {
      return LeafResult(
        leaf: leaf,
        art: assets.leaf,
        run: d.daysRunning,
        title: bill.title.nome,
        reason: bill.title.motivo,
        tack: tack,
        onShare: d.onShare == null ? null : d.share,
        copied: d.copied,
        mark: held,
        markProgress: m?.progress ?? 0,
        markLabel: Rotulo.revanche,
        onChangeMode: change,
        changeLabel: Rotulo.trocarModo,
        leaveLabel: Rotulo.sair,
        leaveProgress: leaving,
        onLeaveStart: () => d.leaveDown(p),
        onLeaveCancel: () => d.leaveUp(p),
        arrived: arrived,
        arrivedHint: opens,
        seal: seal,
      );
    }
    if (sum.house case final house?) {
      return PairResult(
        bill: house,
        seat: p,
        names: d.names,
        blow: bill.blow,
        title: bill.title.nome,
        reason: bill.title.motivo,
        tack: tack,
        won: d.tally[0],
        lost: d.tally[1],
        opened: d.opened,
        hanging: d.hanging,
        onLeaf: () => d.end(After.leaf),
        mark: held,
        markProgress: m?.progress ?? 0,
        // With a step just open, there is only one way to go.
        markLabel: d.opened != null ? Rotulo.descer : Rotulo.revanche,
        onChangeMode: change,
        changeLabel: Rotulo.trocarModo,
        leaveLabel: Rotulo.sair,
        leaveProgress: leaving,
        onLeaveStart: () => d.leaveDown(p),
        onLeaveCancel: () => d.leaveUp(p),
        arrived: arrived,
        arrivedHint: opens,
        seal: seal,
      );
    }
    final debt = d.settled, gone = debt?.times == 0;
    return SeatResult(
      won: won,
      verdict: won ? Rotulo.venceu : Rotulo.perdeu,
      blow: bill.blow,
      title: bill.title.nome,
      reason: bill.title.motivo,
      tack: tack,
      me: d.names[p],
      rival: d.names[1 - p],
      myScore: d.tally[p],
      rivalScore: d.tally[1 - p],
      stats: [for (final (label, mine, theirs) in bill.lines) StatLine(label, mine, theirs)],
      mark: held,
      markProgress: m?.progress ?? 0,
      markLabel: Rotulo.revanche,
      onChangeMode: won ? null : change,
      changeNote: Rotulo.quemPerdeuTroca,
      changeLabel: Rotulo.trocarModo,
      leaveLabel: Rotulo.sair,
      leaveProgress: leaving,
      onLeaveStart: () => d.leaveDown(p),
      onLeaveCancel: () => d.leaveUp(p),
      // Won away, it is whoever has just won that owed it.
      owed: switch (debt) {
        null => null,
        (:final who, :final what, :final times) => (who == p) != gone ? Rotulo.deve(what, times) : Rotulo.quemDeve(d.names[1 - p], what, times),
      },
      owedGone: gone,
      treated: won ? null : d.treated,
      arrived: arrived,
      arrivedHint: opens,
      seal: seal,
      hanging: d.hanging,
    );
  }
}

/// The brass plate at the edge: who, whose turn, and what to do now.
class _Plate extends _Side {
  static const origin = Offset(60, 2080);
  const _Plate(super.d, super.side);

  @override
  Widget build(BuildContext context) {
    // Whatever it had to say goes with the light, and what comes next is there when the sun
    // gets to it: it is made anew with every step of the light.
    CoreSpace.lightOf(context);
    final dark = d.dawning && d.stage.dawn < .001;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _at(
          'plate',
          origin,
          SeatPlate.size,
          dark || dawns && d.cord == null && d.stage.slats < 1
              ? SeatPlate(name: d.names[p], mood: SeatMood.waiting, state: '')
              // By day nobody needs a candle.
              : SeatPlate(
                  name: d.names[p],
                  mood: d.cord == null ? _mood : (d.cord!.all(p) ? SeatMood.waiting : SeatMood.active),
                  state: d.cord == null ? _state : Rotulo.puxemCorda,
                  prompt: d.cord != null ? _pulling(d.cord!) : dawns ? null : _news ?? _rule ?? _task,
                  sign: dawns ? Glyph.candleOut : null,
                ),
        ),
      ],
    );
  }

  /// What has to be learnt, when the paper it is printed on finds no room.
  String? get _rule {
    final c = d.caption;
    return c != null && c.rule && (c.to ?? p) == p && room.isEmpty ? c.text : null;
  }

  /// Orders that come before any advice, for everybody and not only for those
  /// who are learning.
  String? get _news {
    if (d.pausePending) return d.contest ? Rotulo.pausaDepoisDaDisputa : Rotulo.pausaDepoisDoTiro;
    // Not over an order with no time to lose.
    if (d.nailShort[p] > 0 && !d.contest && !(d.draw?.held[p] ?? false)) return Rotulo.fazPausar;
    if (d.letter case final it?) return _opening(it);
    if (d.staking case final it?) return _agreeing(it);
    if (d.sticks?.cut ?? d.tug?.cut ?? d.clock?.cut ?? false) {
      return d.sticks?.state == SticksState.luck || d.tug?.state == RopeState.luck || d.clock?.state == ClockState.luck ? Rotulo.toqueCortadoSorte : Rotulo.toqueCortado;
    }
    if (d.clock?.slipped ?? false) return Rotulo.dedoEscapou;
    if (d.front case final it?) return _stepping(it);
    if (d.choosing) return Rotulo.armaGira;
    if (d.heard case final it?) return it;
    if (d.times case final v? when v.judged) {
      return switch (v.result.loser) {
        null => Rotulo.ninguemPerdeAVez,
        final who => who == p ? Rotulo.vocePerdeAProxima : Rotulo.rivalPerdeAProxima,
      };
    }
    if (d.draw case final it?) return _drawing(it);
    // Nobody to draw against, only two thumbs to wait for: the house, and the
    // law that turns the table round.
    if (d.phase == Phase.thumbs && d.marks != null) return d.marks!.held(p) ? Rotulo.falta(d.names[1 - p]) : Rotulo.fazMarca;
    if (asked && d.armedPad != null) return Rotulo.fazConfirmar;
    if (d.seats[p].nudges > 0) return Rotulo.fazSegurar;
    // Somebody lit a fuse under them: the paper told the other side.
    if (asked && d.claiming) return Rotulo.cobraram;
    if (!asked && d.canAccuse) return Rotulo.fazAcusar;
    if (!asked && d.canClaim) return d.setup.tapToArm ? Rotulo.fazCobrarToque : Rotulo.fazCobrar;
    if (d.guided && d.seats[p].card != null && d.phase != Phase.take) return Rotulo.fazGuardar;
    // The irons lie open over their tray: this turn is still theirs.
    if (_owing && asked && d.phase == Phase.turn) return Rotulo.vocePerdeAProxima;
    return null;
  }

  /// Whoever has pulled all there was is waiting for the other one, who reads that it is them.
  String? _pulling(SunCord it) => switch (it.missing) {
    null => null,
    final who => who == p ? Rotulo.cartaFaltaVoce : Rotulo.falta(d.names[who]),
  };

  /// A letter wants both thumbs: whoever is late reads that it is them.
  String? _opening(LetterView it) => switch (it.step) {
    LetterStep.sealed => switch ((d.marks?.held(p) ?? false, d.marks?.held(1 - p) ?? false)) {
      (false, true) => Rotulo.cartaFaltaVoce,
      (true, false) => Rotulo.cartaFaltaRival,
      _ => Rotulo.cartaDoisPolegares,
    },
    LetterStep.reading => it.gift == null ? Rotulo.cartaLida : Rotulo.cartaVirar,
    LetterStep.gift => it.gift == Gift.owners ? Rotulo.cartaAssinar : Rotulo.cartaGuardar,
    _ => null,
  };

  /// What it is worth takes both of them too.
  String? _agreeing(StakeView it) => switch ((it.picks[p], it.picks[1 - p])) {
    (final mine?, final theirs?) => mine == theirs ? null : Rotulo.fiadoSemAcordo,
    (null, _?) => Rotulo.fiadoFaltaVoce,
    (_?, null) => Rotulo.cartaFaltaRival,
    _ => Rotulo.fiadoCombinar,
  };

  /// Each step of the draw stays in sight until it is done: nobody loses it for
  /// not knowing what was wanted.
  String? _drawing(QuickDraw it) => switch (it.state) {
    DrawState.waiting || DrawState.tie => it.held[p] ? Rotulo.fazEsperarMarca : Rotulo.fazMarca,
    DrawState.lighting || DrawState.steady || DrawState.luck when it.byLuck => Rotulo.armaGira,
    DrawState.lighting || DrawState.steady => d.guided ? Rotulo.fazSoltarPrimeira : Rotulo.fazSoltar,
    DrawState.signal => it.held[p] ? Rotulo.fazSoltarJa : null,
    DrawState.luck => Rotulo.armaGira,
    DrawState.falseStart || DrawState.done => null,
  };

  /// The question of the house. Once both hold it says the same to both, and
  /// nothing of who still does; and nothing at all while the paper is teaching
  /// it, because two orders at a time are none.
  String? _stepping(StepIn it) => switch (it.state) {
    StepState.invite => it.held(p) ? Rotulo.falta(d.names[1 - p]) : (d.setup.tapToArm ? Rotulo.segureEcubraToque : Rotulo.segureEcubra),
    StepState.ready || StepState.asking when d.caption?.rule ?? false => null,
    StepState.ready || StepState.asking => d.setup.tapToArm ? Rotulo.fazEntrarToque : Rotulo.fazEntrar,
    _ => null,
  };

  bool get _peeking => d.phase == Phase.eyes && d.hasEye(p) && !d.hasSeen(p);

  /// The watch has cost them their next turn, not the one they are playing.
  bool get _owing => m.cuffed[p] && m.turn == p;

  /// Their turn goes by without them, as far as the table has told by now.
  bool get _bound => m.cuffed[p] && !_owing && d.clock == null;

  SeatMood get _mood {
    if (d.drawWinner == p || d.letter != null || d.staking != null) return SeatMood.active;
    // Where the house has paid, the candles burn again on both sides.
    if (d.roundWinner case final w?) return d.wins(p, w) || (d.treated ?? false) ? SeatMood.winner : SeatMood.out;
    if (_bound) return SeatMood.cuffed;
    if (d.houses) return SeatMood.active;
    // Whoever is still missing: the table waits for them.
    if (d.phase == Phase.thumbs) return d.marks == null || d.marks!.held(p) ? SeatMood.waiting : SeatMood.active;
    if (d.phase == Phase.eyes) return _peeking ? SeatMood.active : SeatMood.waiting;
    if (d.phase == Phase.contest) return d.blind == null || asked ? SeatMood.active : SeatMood.waiting;
    return asked && d.phase != Phase.busy ? SeatMood.active : SeatMood.waiting;
  }

  /// What to do now, for people still learning this mode. Never something that
  /// cannot be done.
  String? get _task {
    if (d.phase == Phase.eyes) return _peeking ? Rotulo.fazEspiar : Rotulo.fazAguardar;
    if (d.phase == Phase.take) return asked ? Rotulo.fazLevar : Rotulo.fazPerder;
    if (!d.guided) return null;
    final items = m.items[d.trayOwner].any((it) => it != null);
    return switch (d.phase) {
      Phase.turn when asked => switch ((m.law == Law.garrafa, items, d.setup.tapToArm)) {
        (false, true, false) => Rotulo.fazAtirar,
        (false, false, false) => Rotulo.fazSoAtirar,
        (false, true, true) => Rotulo.fazAtirarToque,
        (false, false, true) => Rotulo.fazSoAtirarToque,
        (true, true, false) => Rotulo.fazGirar,
        (true, false, false) => Rotulo.fazSoGirar,
        (true, true, true) => Rotulo.fazGirarToque,
        (true, false, true) => Rotulo.fazSoGirarToque,
      },
      Phase.turn => _idle,
      Phase.word => asked ? const [Rotulo.fazVer, Rotulo.fazTrocar, Rotulo.fazDizer][d.loaderStep] : Rotulo.fazVigiar,
      Phase.answer => asked ? (d.question == null ? Rotulo.fazDecidir : Rotulo.fazPerguntar) : Rotulo.fazResponder,
      Phase.bid => asked ? Rotulo.fazLance : _idle,
      Phase.pull => asked ? Rotulo.fazPuxar : Rotulo.fazContar,
      _ => null,
    };
  }

  /// What there is to do in somebody else's turn: another thing every time, and
  /// in the end nothing. Against the house nobody at the table is a rival.
  String? get _idle => m.mode == GameMode.house ? (d.canTell ? Rotulo.fazAssumir : Rotulo.fazEsperar) : Rotulo.esperas.elementAtOrNull(d.seats[p].waits - 1);

  String get _state {
    if (d.reactions?[p] case final ms?) return '${(ms / 1000).toStringAsFixed(3).replaceAll('.', ',')} s';
    if (d.roundWinner case final w?) {
      if (!d.wins(p, w)) return d.treated ?? false ? Hud.ends.paid : Hud.ends.lost;
      return m.under(Cellar.bottom) ? Hud.ends.day : Hud.ends.won;
    }
    if (d.houses || d.treating) return Rotulo.vezDaCasa;
    if (_bound) return Rotulo.algemado;
    if (d.letter != null) return Rotulo.chegouCarta;
    if (d.phase == Phase.thumbs || m.loads == 0 && m.mode != GameMode.bluff) return m.wins[0] + m.wins[1] > 0 ? '${m.wins[p]} a ${m.wins[1 - p]}' : 'À mesa';
    if (d.phase == Phase.eyes) return _peeking ? 'Espie' : 'Espiou';
    if (d.phase == Phase.contest) return Rotulo.valendo;
    final mine = (d.phase == Phase.busy ? m.turn : d.asked) == p;
    if (!mine) return Rotulo.vezDe(d.names[1 - p]);
    return switch (d.phase) {
      Phase.word => 'Você carrega',
      Phase.answer => 'Acredita?',
      Phase.bid => 'Seu lance',
      Phase.pull => m.pullsLeft == 1 ? 'Falta um' : Rotulo.faltam(m.pullsLeft),
      _ => Rotulo.suaVez,
    };
  }
}
