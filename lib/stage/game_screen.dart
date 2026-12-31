import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../audio/audio.dart';
import '../audio/haptics.dart';
import '../game/ledger.dart' show Ledger, Owed, Own;
import '../game/letters.dart';
import '../game/rules.dart';
import '../ui/core_space.dart';
import '../ui/hud/pause.dart' show PauseTool;
import '../ui/hud/step_card.dart' show StepNote;
import 'actors.dart';
import 'assets.dart';
import 'bot.dart';
import 'choreography.dart';
import 'director.dart';
import 'glass.dart';
import 'hud.dart';
import 'layout.dart';
import 'lens.dart';
import 'mood.dart';
import 'stage.dart';
import 'stage_painter.dart';

/// One sitting: a match and its rematches at the same table.
class GameScreen extends StatefulWidget {
  /// With it, the table begins in the dark: until [GameScreenState.seen] the fingers
  /// that are already there wait.
  final Glass? glass;
  final GameAssets assets;
  final GameAudio audio;
  final Haptics haptics;
  final GameMode mode;
  final List<String> names;
  final TableSetup setup;
  final Set<String>? hints;
  final VoidCallback? onHint;

  /// First match ever on this device.
  final bool lesson;

  /// Matches won so far at the table of a mode, by person or, against the house, by the two
  /// of them and by her. Updated here.
  final List<int> Function(GameMode mode)? tally;

  /// A match has just ended: the moment to save it.
  final void Function(Director d)? onOver;

  /// Who holds the capsule when people sit down, and wins in a row since.
  final (int, int)? capsule;

  /// Wins in a row of whoever has just won, after [onOver].
  final ({int run, int broken})? Function()? streak;

  /// People get up: to choose another mode, or for good. In the middle of a
  /// match `d.ending` is null.
  final void Function(After after, Director d)? onExit;

  final List<PauseTool> tools;
  final bool shake, flashes;

  /// Plainer picture for a phone that cannot keep up.
  final bool lite;

  /// Lets the bot play both seats.
  final bool demo;
  final int? seed;

  /// Seconds of the demo already gone by when it shows up.
  final double skip;

  /// For rehearsals: what both people have in front of them on the first turn,
  /// with no ritual before it.
  final List<Item> tray;

  /// For rehearsals too: the round that decides, with so many candles each.
  final List<int>? brink;

  /// And the last flame of the last row, with a live shell in the gun: what comes after.
  final bool dawn;

  /// What the letters opened so far bring to a match, and the one that waits in
  /// the drawer when people sit down or ask for a rematch.
  final Set<Gift> Function()? gifts;
  final Gift? Function()? letter;

  /// Both have read a letter: it will not come again.
  final void Function(Gift gift)? onLetter;

  /// What the plate on the ring says once this bar has owners, and whether it
  /// was there already when people sat down.
  final String? Function()? plate;
  final bool plated;

  /// The letter that comes between the first two rounds.
  final Gift? Function()? midway;

  /// What these two wrote to each other, when a match may begin with it.
  final Own? Function()? ours;

  /// `house`: how far down the cellar people sit. After a match that opened a
  /// step, [descent], they go down to it.
  final Cellar depth;
  final Cellar? Function()? descent;

  /// `house`: the leaf of the calendar this match is, if it is one, and where it is told
  /// how far down it they are. Another match after it is one like any other.
  final Day? leaf;
  final void Function(DayMark mark)? onTear;

  /// What the bill of a match shows of the calendar on the wall, after [onOver]: the leaf they
  /// have yet to tear, or how long until they may. Null without one.
  final Hanging? Function(bool together)? hangs;

  /// How many days in a row they have torn one, after [onOver], and where to tell of it.
  final int? Function()? days;
  final Future<bool> Function(DayMark leaf)? onShare;

  /// The house has a question for them once this match is over: `Treat`.
  final bool Function()? treats;
  final void Function(bool right)? onTreat;

  /// `Stage.daylight`.
  final double daylight;

  /// A law with every load of the plain tables.
  final bool lawful;

  /// What people may play for when they sit down, or right after the letter that
  /// brings it. Null when nothing is at stake tonight.
  final StakeView? Function({bool letter})? stakes;

  /// What the last match left owing, after [onOver].
  final Owed? Function()? owed;

  /// Whose nicknames are the tacks on the stock of the gun.
  final Ledger? ledger;
  const GameScreen({
    super.key,
    this.glass,
    required this.assets,
    required this.audio,
    required this.haptics,
    required this.mode,
    required this.names,
    this.setup = const TableSetup(),
    this.hints,
    this.onHint,
    this.lesson = false,
    this.tally,
    this.onOver,
    this.onExit,
    this.capsule,
    this.streak,
    this.tools = const [],
    this.shake = true,
    this.flashes = true,
    this.demo = false,
    this.seed,
    this.skip = 0,
    this.tray = const [],
    this.brink,
    this.dawn = false,
    this.lite = false,
    this.gifts,
    this.letter,
    this.onLetter,
    this.plate,
    this.plated = false,
    this.midway,
    this.ours,
    this.depth = Cellar.door,
    this.descent,
    this.leaf,
    this.onTear,
    this.hangs,
    this.days,
    this.onShare,
    this.treats,
    this.onTreat,
    this.daylight = 0,
    this.lawful = false,
    this.stakes,
    this.owed,
    this.ledger,
  });

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _rng = Random(widget.seed);
  late final stage = Stage(widget.assets, rng: Random(widget.seed));
  late final show = Choreography(stage, widget.audio, widget.haptics);
  late Director director;
  Bot? bot;

  /// The table people sit at. One of the letters takes them to another, where nobody has won
  /// anything yet.
  late GameMode _mode = widget.mode;
  late List<int> _tally = _won;
  List<int> get _won => widget.tally?.call(_mode) ?? [0, 0];
  late Cellar _depth = widget.depth;

  /// What they agreed to play for, until they get up.
  String? _worth;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  int _frames = 0;

  @override
  void initState() {
    super.initState();
    if (widget.capsule case (final who, final n)?) show.setCapsule(who, n - 1);
    if (widget.plated) stage.plate = widget.plate?.call();
    stage.tacks = widget.ledger?.driven ?? 0;
    if (stage.tacks != widget.assets.tacks) widget.assets.nail(stage.tacks).ignore();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
    WidgetsBinding.instance.pointerRouter.addGlobalRoute(_lifted);
    _open(from: _depth);
    _ticker = createTicker(_tick);
    widget.skip > 0 ? _hurry().then((_) => _ticker.start()) : _ticker.start();
  }

  /// Plays the first [GameScreen.skip] seconds of a demo in a blink. Forever
  /// means until the bill comes, and then the bots leave it to people.
  Future<void> _hurry() async {
    const step = 1 / 30;
    var t = 0.0;
    final at = _clock();
    for (; t < widget.skip && mounted; t += step) {
      if (widget.skip.isInfinite && director.phase == Phase.over) {
        bot = null;
        debugPrint('CHUMBO OVER ${t.toStringAsFixed(1)}');
        break;
      }
      director.now = () => at + Duration(microseconds: (t * 1e6).round());
      stage.tick(step);
      director.tick(step);
      if (!stage.paused) bot?.tick(step);
      for (var i = 0; i < 24; i++) {
        await null;
      }
    }
    // A contest may be half way through: its clock goes on from where it was.
    _ahead = at + Duration(microseconds: (t * 1e6).round()) - (_clock() - _ahead);
    director.now = _clock;
  }

  /// How far a demo that skipped a part is ahead of the clock of the fingers.
  Duration _ahead = Duration.zero;
  Duration _clock() => SchedulerBinding.instance.currentSystemFrameTimeStamp + _ahead;

  void _open({int? before, bool flipped = false, Cellar? from}) {
    final sealed = widget.letter?.call(), chosen = _mode;
    if (sealed == Gift.house && _mode != GameMode.house) {
      _mode = GameMode.house;
      _tally = _won;
    }
    stage
      ..shakeGain = widget.shake ? 1 : 0
      ..calmFlashes = !widget.flashes
      ..lite = widget.lite
      ..daylight = widget.daylight
      ..mood = Mood.of(chosen);
    director = Director(
      stage: stage,
      show: show,
      audio: widget.audio,
      hap: widget.haptics,
      match: Match(
        _mode,
        rng: _rng,
        lesson: widget.lesson && before == null,
        gifts: widget.gifts?.call() ?? const {},
        lawful: widget.lawful,
        depth: _depth,
        day: before == null && _mode == GameMode.house ? widget.leaf : null,
      ),
      names: widget.names,
      setup: widget.setup,
      rng: _rng,
      flipped: flipped,
      hints: widget.hints,
      tally: _tally,
    )
      ..now = _clock
      ..onHint = widget.onHint
      ..onOver = (() => widget.onOver?.call(director))
      ..onLetter = widget.onLetter
      ..plate = widget.plate
      ..worth = _worth
      ..owed = widget.owed
      ..ledger = widget.ledger
      ..next = widget.letter
      ..midway = widget.midway
      ..ours = widget.ours
      ..descent = widget.descent
      ..onStep = (() => widget.onTear?.call(director.match.mark!))
      ..hangs = widget.hangs
      ..days = widget.days
      ..onShare = widget.onShare
      ..treats = widget.treats
      ..onTreat = widget.onTreat
      ..streak = widget.streak
      ..resting = _resting;
    if (widget.brink != null) {
      final last = _mode.winsNeeded - 1;
      director.match
        ..round = last * 2
        ..wins.fillRange(0, 2, last);
    }
    if (widget.demo) bot = Bot(director, rng: _rng);
    _run(director, before, sealed, chosen, from);
  }

  /// The "back" of the system: whoever is reading the bill gets up, and
  /// everybody else gets the cloth.
  void back() => director.phase == Phase.over ? director.end(After.leave) : director.askPause();

  Future<void> _run(Director d, int? before, Gift? sealed, GameMode chosen, Cellar? from) async {
    // Against the house nobody loses to anybody, also when it is a letter that takes them there.
    final fresh = sealed == Gift.tab, stakes = _mode != GameMode.house && (before == null || fresh) ? widget.stakes?.call(letter: fresh) : null;
    d.play(rematch: before != null, before: before, first: widget.tray.isEmpty && widget.brink == null && !widget.dawn ? null : 0, sealed: sealed, own: sealed == null ? widget.ours?.call() : null, guise: chosen, stakes: stakes, from: from);
    if (widget.brink case final left?) _burnDown(d, left);
    if (widget.tray.isNotEmpty) _rehearse(d);
    if (widget.dawn && before == null) _lastFlame(d);
    final after = await d.after;
    if (!mounted) return;
    _worth = d.worth;
    final was = _depth;
    _depth = d.opened ?? _depth;
    if (after != After.rematch) return widget.onExit?.call(after, d);
    await show.resetTable();
    if (!mounted) return;
    // On the same step again there is nothing new to be shown. But a leaf has stairs of its
    // own: whoever stopped half way down them has to be told which step is theirs.
    final above = d.match.mark?.dawn == false ? Cellar.door : (_depth == was ? null : was);
    setState(() => _open(before: d.match.matchWinner, flipped: d.flipped, from: above));
    d.dispose();
  }

  Future<void> _burnDown(Director d, List<int> left) async {
    while (mounted && !(d.match.maxLives > 0 && stage.litCount(0) == d.match.maxLives && stage.litCount(1) == d.match.maxLives)) {
      await stage.wait(.05);
    }
    // The last of them is still flaring up.
    await stage.wait(.7);
    for (final p in const [0, 1]) {
      d.match.lives[p] = min(left[p], d.match.maxLives);
      stage.candles[d.sideOf(p)].where((c) => c.index >= left[p]).forEach(stage.snuff);
    }
  }

  Future<void> _lastFlame(Director d) async {
    while (mounted && !(d.phase == Phase.turn && d.open)) {
      await stage.wait(.05);
    }
    bot = null;
    d.match
      ..row = d.match.rows - 1
      ..flames = 1
      ..chamber[0] = Shell.live;
    d.landing = d.match.depth;
    for (final c in stage.cups.skip(1)) {
      c
        ..lit = false
        ..power = 0;
    }
    await stage.wait(.6);
    final p = d.asked;
    d.padDown(p, 0);
    while (mounted && d.phase == Phase.turn) {
      await stage.wait(.05);
    }
    d.padUp(p);
  }

  Future<void> _rehearse(Director d) async {
    while (mounted && d.phase != Phase.turn) {
      await stage.wait(.05);
    }
    for (final p in const [0, 1]) {
      final side = d.sideOf(p);
      for (var i = 0; i < Match.slots; i++) {
        final it = widget.tray.elementAtOrNull(i);
        d.match.items[p][i] = it;
        stage.items[side][i] = it == null ? null : ItemActor(it, slotPos(side, i), angle: seatAngle(side));
      }
    }
  }

  void _tick(Duration t) {
    final dt = min((t - _last).inMicroseconds / 1e6, .1);
    _last = t;
    // A ticker that throws never ticks again: one bad frame must not take the
    // match with it.
    try {
      stage.tick(dt);
      director.tick(dt);
      if (!stage.paused) bot?.tick(dt);
    } catch (e, trace) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: trace, library: 'the table'));
    }
    if (++_frames == 30) debugPrint('CHUMBO READY');
  }

  @override
  void didUpdateWidget(GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    stage
      ..lite = widget.lite
      ..daylight = widget.daylight;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) director.interrupted();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_key);
    WidgetsBinding.instance.pointerRouter.removeGlobalRoute(_lifted);
    _ticker.dispose();
    director.dispose();
    stage.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- touch

  /// Where a finger is on the table, wherever the camera is. The cloth of the
  /// pause does not move with it.
  Offset _core(Offset p, Size size) {
    final k = min(size.width / coreSize.width, size.height / coreSize.height), o = (p - size.center(Offset.zero)) / k;
    return director.paused ? o + tableCenter : o / stage.zoom + tableCenter + stage.pan;
  }

  /// Fingers resting on marks: side and place. The loader's hand is apart, and
  /// so are the fingers of a contest, each of the side where it landed.
  final _thumbs = <int, (int, Offset)>{};
  final _fielders = <int, int>{};
  int? _hand;
  final _trail = <(Duration, Offset)>[];

  void _down(PointerDownEvent e, Size size) {
    final d = director, c = _core(e.localPosition, size), marks = d.paused ? d.pauseMarks : d.marks;
    if (marks != null) {
      if (_on(marks, c) case final s?) {
        _thumbs[e.pointer] = (s, marks.at);
        d.paused ? d.pauseThumb(d.personAt(s), true) : d.thumbDown(d.personAt(s), e.timeStamp + _ahead);
        return;
      }
    }
    if (d.paused || d.seenEnough()) return;
    if (d.contest || d.dawning) {
      for (final s in [0, 1]) {
        if (!contestField.contains(seat(s, c))) continue;
        _fielders[e.pointer] = s;
        d.fieldDown(d.personAt(s), e.pointer, seat(s, c), e.timeStamp + _ahead);
      }
      return;
    }
    if (d.phase == Phase.answer && _hand == null) {
      final s = d.sideOf(1 - d.asked);
      if ((seat(s, c) - handMark).distance < handMarkRadius + 24) {
        _hand = e.pointer;
        _trail.clear();
        d.handDown();
        return;
      }
    }
    // The rules of the steps lie over the tray: a touch folds them, and that is all.
    for (final s in const [0, 1]) {
      final p = d.personAt(s);
      if (d.match.mode == GameMode.house && d.seats[p].note && (StepNote.origin & StepNote.sizeOf(d.landing)).contains(seat(s, c))) return d.readLaw(p);
    }
    for (var s = 0; s < 2; s++) {
      for (var i = 0; i < Match.slots; i++) {
        final o = c - slotPos(s, i);
        if (o.dx.abs() > 116 || o.dy.abs() > 89) continue;
        if (d.phase == Phase.bid) {
          d.choose(d.personAt(s), i);
        } else {
          d.tapItem(s, i);
        }
        return;
      }
    }
    final s = c.dy > tableCenter.dy ? 0 : 1, p = d.personAt(s);
    if (d.seats[p].card != null) {
      // A touch anywhere but on the card puts it away.
      if (!const Rect.fromLTWH(30, 1230, 940, 325).contains(seat(s, c))) d.closeCard(p);
    } else if ((c - tableCenter).distance < ringRadius) {
      d.knock(p, c);
    }
  }

  /// The side whose mark is under [c], if any.
  int? _on(Marks m, Offset c) {
    for (final s in const [0, 1]) {
      if ((seat(s, c) - m.at).distance <= m.radius + 26) return s;
    }
    return null;
  }

  /// Thumbs that are where a mark has just come up: left there by another in the same
  /// place, or there before anybody could see one.
  List<int> _resting(Marks m) {
    if (widget.glass case final g? when _seen) {
      final box = context.findRenderObject()! as RenderBox;
      g.fingers.forEach((pointer, at) {
        if (_thumbs.containsKey(pointer) || _fielders.containsKey(pointer) || pointer == _hand) return;
        if (_on(m, _core(box.globalToLocal(at), box.size)) case final s?) _thumbs[pointer] = (s, m.at);
      });
    }
    return [
      for (final (side, at) in _thumbs.values)
        if (at == m.at) director.personAt(side),
    ];
  }

  late bool _seen = widget.glass == null;

  /// The light comes up over the table. Whoever already has a thumb on a mark has it
  /// there, and does not have to find out that it must be lifted and put down again.
  void seen() {
    _seen = true;
    final m = director.marks;
    if (m == null || director.paused) return;
    for (final p in _resting(m)) {
      if (m.fingers[p] == 0) director.thumbDown(p, _clock());
    }
  }

  /// A finger that landed on the dark is not lifted from the table, as far as the
  /// table is told.
  void _lifted(PointerEvent e) {
    if (e is PointerUpEvent || e is PointerCancelEvent) _up(e, cancelled: e is PointerCancelEvent);
  }

  void _move(PointerMoveEvent e, Size size) {
    if (_fielders[e.pointer] case final s?) director.fieldMove(e.pointer, seat(s, _core(e.localPosition, size)));
    if (e.pointer != _hand) return;
    // How far the thumb wandered in the last 300 ms, full at 6 px.
    _trail.add((e.timeStamp, e.localPosition));
    _trail.removeWhere((s) => e.timeStamp - s.$1 > const Duration(milliseconds: 300));
    var path = 0.0;
    for (var i = 1; i < _trail.length; i++) {
      path += (_trail[i].$2 - _trail[i - 1].$2).distance;
    }
    director.tremor = min(1, path / 6);
  }

  void _up(PointerEvent e, {bool cancelled = false}) {
    if (e.pointer == _hand) {
      _hand = null;
      director.handLeft();
    }
    if (_fielders.remove(e.pointer) != null) director.fieldUp(e.pointer, e.timeStamp + _ahead, cancelled: cancelled);
    final s = _thumbs.remove(e.pointer);
    if (s == null) return;
    final p = director.personAt(s.$1);
    director.paused ? director.pauseThumb(p, false) : director.thumbUp(p, e.timeStamp + _ahead, cancelled: cancelled);
  }

  /// Without multitouch (desktop): A and L are the two thumbs, S and K two
  /// fingers at once.
  bool _key(KeyEvent e) {
    final hand = switch (e.logicalKey) {
      LogicalKeyboardKey.keyA => (0, 1),
      LogicalKeyboardKey.keyS => (0, 2),
      LogicalKeyboardKey.keyL => (1, 1),
      LogicalKeyboardKey.keyK => (1, 2),
      _ => null,
    };
    if (hand == null || !kIsWeb && !kDebugMode || e is KeyRepeatEvent) return false;
    final now = _clock(), down = e is KeyDownEvent, d = director;
    final (p, fingers) = hand;
    if (d.contest && !d.paused || !down && fingers == 2) {
      for (var i = 0; i < fingers; i++) {
        final id = -1 - p * 4 - fingers - i;
        down ? d.fieldDown(p, id, bigMark + Offset((i * 2 - fingers + 1) * 70, 0), now) : d.fieldUp(id, now);
      }
      return true;
    }
    if (fingers == 2) return false;
    if (d.paused) {
      d.pauseThumb(p, down);
    } else {
      down ? d.thumbDown(p, now) : d.thumbUp(p, now);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest, k = min(size.width / coreSize.width, size.height / coreSize.height);
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _down(e, size),
        onPointerMove: (e) => _move(e, size),
        onPointerUp: _up,
        onPointerCancel: (e) => _up(e, cancelled: true),
        child: Lens(
          stage: stage,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: StagePainter(stage, pixels: MediaQuery.devicePixelRatioOf(context)), size: Size.infinite)),
              AnimatedBuilder(
                // The stage says nothing while it is paused, not even that it is.
                animation: Listenable.merge([stage, director]),
                builder: (context, child) {
                  final s = stage.shake;
                  return Transform.translate(
                    offset: s.offset * k,
                    child: Transform.rotate(
                      angle: s.angle,
                      // The cloth of a pause may fall in the middle of a flash.
                      child: Opacity(opacity: stage.paused ? 1 : 1 - stage.burnt, child: child),
                    ),
                  );
                },
                child: RepaintBoundary(
                  child: FittedBox(
                    child: SizedBox.fromSize(
                      size: coreSize,
                      child: CoreSpace(
                        pixelRatio: MediaQuery.devicePixelRatioOf(context) * k,
                        child: Hud(director, tools: widget.tools),
                      ),
                    ),
                  ),
                ),
              ),
              // The blast also lights what lies on top of the table.
              IgnorePointer(child: CustomPaint(painter: _Glare(stage), size: Size.infinite)),
            ],
          ),
        ),
      );
    },
  );
}

class _Glare extends CustomPainter {
  final Stage s;
  _Glare(this.s) : super(repaint: s);

  @override
  void paint(Canvas canvas, Size size) {
    // What comes from the middle has burnt all of that away, and is gone before it is back.
    final v = s.heart > 0 ? 0.0 : min(1.0, s.white * .55);
    if (v < .01) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.plus
        ..color = const Color(0xFFFFE9C4).withValues(alpha: v),
    );
  }

  @override
  bool shouldRepaint(_Glare old) => old.s != s;
}
