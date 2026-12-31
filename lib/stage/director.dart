import 'dart:async';
import 'dart:math';
import 'dart:ui' show Color, Offset;

import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_soloud/flutter_soloud.dart' show SoundHandle;

import '../audio/audio.dart';
import '../audio/haptics.dart';
import '../content/roteiro.dart';
import '../game/ledger.dart' show Ledger, Owed, Own;
import '../game/letters.dart';
import '../game/rules.dart';
import '../ui/letters/address.dart';
import '../ui/letters/owners_plate.dart' show OwnersArrival;
import 'actors.dart' show ItemActor;
import 'choreography.dart';
import 'clock_duel.dart';
import 'eyes_shut.dart';
import 'layout.dart';
import 'mood.dart';
import 'quick_draw.dart';
import 'rope_tug.dart';
import 'stage.dart';
import 'step_in.dart';
import 'sticks_duel.dart';
import 'sun_cord.dart';

part 'flow_duo.dart';
part 'flow_turns.dart';
part 'flow_bluff.dart';
part 'flow_wager.dart';
part 'flow_house.dart';
part 'flow_treat.dart';
part 'flow_letter.dart';
part 'flow_stake.dart';

/// What the table waits for.
enum Phase {
  /// Nothing: something is being shown.
  busy,

  /// Both thumbs on the marks: see [Core.marks].
  thumbs,

  /// `classic`, `quick`, `chaos`: items, then a shot.
  turn,

  /// Both people are at the same thing: see [Duo].
  contest,

  /// Which item of the rival's the sticks have won.
  take,

  /// `bluff`: the loader chooses the shell and gives their word.
  word,

  /// `bluff`: the receiver faces it or returns it.
  answer,

  /// `wager`: each person looks at one shell.
  eyes,
  bid,
  pull,

  /// The match is over: see [Core.ending].
  over,
}

/// A decision somebody made.
sealed class Move {
  const Move();
}

class Fire extends Move {
  final int target;
  const Fire(this.target);
}

class Spin extends Move {
  const Spin();
}

class UseItem extends Move {
  final int owner, slot;
  const UseItem(this.owner, this.slot);
}

class Take extends Move {
  final int slot;
  const Take(this.slot);
}

class Say extends Move {
  final Shell word;
  const Say(this.word);
}

class Answer extends Move {
  final bool face;
  const Answer({required this.face});
}

class Raise extends Move {
  final int n;
  const Raise(this.n);
}

class Doubt extends Move {
  const Doubt();
}

class Pull extends Move {
  const Pull();
}

/// `silencio`: whoever waits says that the other person has talked.
class Accuse extends Move {
  const Accuse();
}

/// `wager`: everybody who had to has looked at their shell.
class Seen extends Move {
  const Seen();
}

/// The fuse reached the end.
class TimeUp extends Move {
  const TimeUp();
}

/// A thumb being held on something that cannot be undone.
class Hold {
  /// 0 is the left pad, against the rival; 1 the right one, to oneself.
  final int pad;
  final double seconds;
  final Move? move;

  /// Person the gun turns to while it lasts.
  final int? aimAt;
  final VoidCallback? done;
  double t = 0;

  /// The fuse ended under this finger: letting go now is the end of it.
  bool late = false;

  /// Confirmed by a second tap: it goes on by itself, whatever the finger does.
  final bool sure;
  Hold(this.pad, this.seconds, {this.move, this.aimAt, this.done, this.sure = false});
}

/// What the panel of one person shows, beyond the phase.
class SeatView {
  /// Item being read: owner and slot, and since when.
  (int, int)? card;
  double cardSince = 0;

  /// The peephole: a thumb on the disc, and what it covers in sight.
  bool eyeHeld = false, eyeOpen = false;
  double eyeTime = 0;
  bool looked = false;

  /// They let go of a pad too soon for it to answer: the plate says so.
  int nudges = 0;

  /// Reading the small print of the law.
  bool note = false;

  /// How many times they have watched the other one make up their mind.
  int waits = 0;

  /// A word stamped over the mark: QUEIMOU, UM DEDO SÓ.
  String? notice;
}

/// Round marks both people rest a thumb on.
class Marks {
  final Offset at;
  final double radius;
  final String label;

  /// Seconds with both thumbs down that complete it. Null: somebody else decides.
  final double? need;

  /// Seconds after which it ends without them. Null: it waits forever.
  final double? patience;
  final fingers = [0, 0];
  final done = Completer<void>();
  double together = 0, age = 0;

  /// Seconds since anybody last touched either of them.
  double alone = 0;
  Marks(this.at, this.radius, this.label, {this.need, this.patience});

  bool held(int p) => fingers[p] == 1;
  double get progress => need == null ? 0 : (together / need!).clamp(0, 1);
}

/// How the table is set, from the options and the seats.
class TableSetup {
  /// Both people on the same edge of the phone.
  final bool sideBySide;
  final bool alwaysCount, byLuck, tapToArm, voiceOn;
  final List<bool> leftHanded;
  const TableSetup({this.sideBySide = false, this.alwaysCount = false, this.byLuck = false, this.tapToArm = false, this.voiceOn = true, this.leftHanded = const [false, false]});
}


/// What the end of a match offers.
enum After { rematch, change, leaf, leave }

/// What the result says to one person. A [fresh] title is one that nobody ever
/// had here. [lines] are label, theirs, the rival's.
typedef Bill = ({String blow, Titulo title, bool fresh, List<(String, int, int)> lines});

abstract class Core extends ChangeNotifier {
  final Stage stage;
  final Choreography show;
  final GameAudio audio;
  final Haptics hap;

  /// The match people are at. While the house asks its one question between two of them,
  /// it is that one: see [Treat].
  Match match;
  final List<String> names;
  VozDaMesa voice;
  final TableSetup setup;
  final Random rng;

  /// Clock of the pointer events, at the frame being built.
  Duration Function() now = () => SchedulerBinding.instance.currentSystemFrameTimeStamp;

  /// Names of the hints already seen, shared with what is saved.
  final Set<String> hints;
  VoidCallback? onHint;

  Core({
    required this.stage,
    required this.show,
    required this.audio,
    required this.hap,
    required this.match,
    required this.names,
    required this.setup,
    required this.rng,
    required this.flipped,
    Set<String>? hints,
    List<int>? tally,
  }) : voice = VozDaMesa(names, casa: match.mode == GameMode.house),
       hints = hints ?? {},
       tally = tally ?? [0, 0];

  /// People traded edges of the table: person 0 now sits above.
  bool flipped;
  int sideOf(int p) => flipped ? 1 - p : p;
  int personAt(int side) => flipped ? 1 - side : side;

  static const holdSeconds = .9, eyeSeconds = .25, deafSeconds = .25;

  Phase phase = Phase.busy;

  /// Who has to decide.
  int asked = 0;

  /// The deaf quarter of a second after every scene is over.
  bool open = false;
  final seats = [SeatView(), SeatView()];
  final holds = <Hold?>[null, null];
  final progress = [ValueNotifier(0.0), ValueNotifier(0.0)];
  Marks? marks;

  // ------------------------------------------------------------- public signs

  /// Line being spoken and who it is turned to (null: both). A [rule] is not
  /// spoken but printed: it has to be learnt.
  ({String text, int? to, int id, bool rule})? caption;
  int _captionId = 0, _captionWeight = 0;
  double _captionAge = 0, _captionNeeds = 0;

  /// Seconds since the first word of [caption].
  double get captionAge => _captionAge;
  ({int? live, int total})? count;
  int? roundBanner;

  /// Law card on the table, and the law in force.
  Law? lawCard, lawSeal;

  /// `house`: the card of the step these two sit at, while the table shows it.
  Cellar? stepCard;

  /// The step that the table is laid for. Down a leaf, the rules are on the next one as soon
  /// as the last flame is paid for, and the table only once the leather has opened over it.
  late Cellar landing = match.depth;

  /// The leaf they have just torn off the calendar, while it lies in front of both.
  Day? leafCard;

  /// From the last flame of the last step until it is day: whatever is not on the table
  /// itself stays out of sight, and lights up with [Stage.dawn].
  bool dawning = false;

  /// There is something to see and nothing to do: from here on a touch says that somebody has
  /// seen enough of it.
  void look() => _view = _beheld = Completer<void>();
  Completer<void> _beheld = Completer<void>();
  Completer<void>? _view;

  /// Whether that is what a touch was for.
  bool seenEnough() {
    final view = _view;
    _view = null;
    view?.complete();
    return view != null;
  }

  /// Both marks have been there for a while with no thumb on either: the table
  /// shows how it is done.
  bool get lonely => phase == Phase.thumbs && marks != null && marks!.alone > _shy;
  static const lonelySeconds = 6.0;
  double get _shy => lonelySeconds;

  /// Position being shown by `decor`.
  int? paradeAt;

  /// The word given in `bluff`, whose it is, and the verdict on it.
  ({Shell shell, int by})? word;
  bool? verdict;

  /// The word made room for the answer.
  bool wordAside = false;

  /// What the receiver reads out loud before answering. Null when the loader
  /// never looked: there is nothing to ask.
  ({String text, int to})? question;

  /// `bluff`: lies and truths of the shells on each tray, newest first.
  final verdicts = [<bool>[], <bool>[]];

  /// `wager`: number chosen on the tray, last bid on the table, triggers left.
  int pick = 1;
  ({int n, int by})? bidPlaque;
  int? pullsLeft;

  /// Reaction times of the last draw, by person.
  List<int?>? reactions;
  int? drawWinner;
  final bestReaction = <int?>[null, null];

  int? roundWinner;

  /// Whether [p] is on the side of [winner]: against the house both people win,
  /// or nobody does.
  bool wins(int p, int winner) => match.mode == GameMode.house ? winner == 0 : winner == p;

  /// The lamp is dead and the table keeps its word: see [mindFinale].
  bool _vigil = false;

  /// [p] would lose the match along with this round.
  bool _hangs(int p) => match.mode != GameMode.house && match.wins[1 - p] == match.mode.winsNeeded - 1;

  /// A live shell at [target] would end the match right there.
  bool decides(int target) => _hangs(target) && match.lives[target] <= (match.doubled ? 2 : 1) && !match.vests[target];

  /// Whether [r] did.
  bool _ends(ShotResult r) => r.killed && _hangs(r.target);

  /// Goes into the finale of the match, or out of it when somebody gets a candle
  /// back. In between the table says nothing at all: it gives its word, and
  /// keeps it.
  Future<void> mindFinale() async {
    if (match.finale == _vigil) return;
    _vigil = match.finale;
    audio.finale(_vigil);
    stage.lampBase = lampRest;
    if (!_vigil) {
      await show.vigilOver();
      // It held its tongue for as long as the dark lasted, and no longer.
      return speak(voice.vigilia(match));
    }
    _nextLine = null;
    // What was being said is heard out.
    if (caption != null) await stage.wait(reading(.4, 1.6));
    await show.vigil();
    cutIn(voice.vigilia(match), hold: 2.6);
    await stage.wait(reading(1.2, 3));
  }

  /// It is the house that plays now.
  bool get houses => match.mode == GameMode.house && match.houseTurn && phase != Phase.turn;

  /// Set when the match is over, with a bill for each person and the matches
  /// each has won at this table: in [GameMode.house], the pair and the house.
  MatchSummary? ending;
  List<Bill>? bills;
  final List<int> tally;

  /// The same, some seconds before that: all that the bill is going to say is known as soon as
  /// the smoke of the last shot clears, and whoever paints it can begin.
  MatchSummary? due;

  /// People are still learning this mode: the plates say what to do.
  late final bool guided = !hints.contains(_learnt);
  String get _learnt => 'modo:${match.mode.name}';

  bool _gone = false;
  void set(VoidCallback f) {
    if (_gone) return;
    f();
    notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    for (final p in progress) {
      p.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------- voice

  /// The table speaks, for [hold] seconds or as long as reading it takes. Small
  /// talk ([Fala.peso] under 3) needs a silence to fall into, and is let go if
  /// there is none. A line that matters cuts it short, and waits for the end of
  /// another one like itself. [now] asks nobody.
  void speak(Dito? d, {double hold = 2, bool now = false}) {
    // With the gun looking for somebody there is nothing left to say.
    if (d == null || !setup.voiceOn || aimedAt != null || _vigil && d.fala != Fala.finale && !match.matchOver) return;
    final w = d.fala.peso;
    if (!now) {
      if (w < 3 && (caption != null || stage.time - _spoke < _breath * (3 - w))) return;
      if (caption != null && w <= _captionWeight && _captionAge < _captionNeeds) {
        _nextLine = d;
        _nextAt = stage.time;
        return;
      }
    }
    _put(d.texto, d.para, weight: now ? _heard : w, needs: d.tempo, hold: max(hold, d.tempo + linger));
  }

  /// Heavier than any line: rules, and what is said come what may. Nothing takes
  /// their place before they could be read.
  static const _heard = 4;

  /// Eyes come from the other person to the paper: with nothing to cut them
  /// short, words stay this much longer than it takes to read them.
  static const linger = .5;

  void _put(String text, int? to, {required int weight, required double needs, required double hold, bool rule = false}) {
    final id = ++_captionId;
    // Something that could not wait takes the place of a rule. Another rule never does
    // before the last one could be read.
    if (!rule && caption?.rule == true) _learn(_printed!);
    _captionWeight = weight;
    _captionNeeds = needs;
    _captionAge = 0;
    _nextLine = null;
    set(() => caption = (text: text, to: to, id: id, rule: rule));
    stage.wait(hold).then((_) {
      if (id != _captionId) return;
      // Words that waited too long would be about something else by now.
      final next = caption == null || stage.time - _nextAt > 2.5 ? null : _nextLine;
      set(() => caption = null);
      _rules.isEmpty ? speak(next, now: true) : _print();
    });
  }

  Dito? _nextLine;
  double _nextAt = 0;

  /// When the last word left the table, and how long it keeps quiet after that:
  /// much longer with one candle on each side.
  double _spoke = -99;
  double get _breath => match.lives.every((n) => n == 1) && match.maxLives > 1 ? 4.5 : 2;

  /// Nobody talks over a gun that is looking for somebody. What has to be
  /// learnt stays.
  void _hush() {
    _nextLine = null;
    if (caption?.rule ?? true) return;
    _captionId++;
    set(() => caption = null);
  }

  /// How long to wait for what the table is saying to be read, between [least]
  /// and [most].
  double reading(double least, double most) => caption == null ? least : (_captionNeeds - _captionAge).clamp(least, most);

  /// Speaks at once: whatever was being said is about something else by now.
  void cutIn(Dito? d, {double hold = 2}) => speak(d, hold: hold, now: true);

  void say(Fala f, {int? by, int? at, Map<String, String> vars = const {}, double hold = 2}) =>
      speak(voice.dizer(f, vez: by, alvo: at, vars: vars), hold: hold);

  /// What has to be learnt, each thing once ever, by whom it serves. It takes
  /// the paper the table speaks on, whatever was being said there. Some of them
  /// are [about] somebody, and call them by their name.
  void hint(Dica d, [int? person, int? about]) {
    if (hints.contains(d.name) || !_unread.add(d)) return;
    _rules.add((about == null ? d.texto : d.para(names[about]), person, d));
    _print();
  }

  final _rules = <(String, int?, Dica)>[];
  Dica? _printed;

  /// On paper or waiting for it, and nobody could have read them yet. A game that is
  /// closed by now says them again the next time.
  final _unread = <Dica>{};

  void _learn(Dica d) {
    if (_unread.remove(d) && hints.add(d.name)) onHint?.call();
  }

  /// The next rule goes on paper, as soon as the last one could be read.
  void _print() {
    if (_rules.isEmpty || caption != null && _captionWeight == _heard && _captionAge < _captionNeeds) return;
    final (text, to, d) = _rules.removeAt(0);
    _printed = d;
    final needs = 1 + text.length / 18;
    _put(text, to, weight: _heard, needs: needs, hold: needs + .8, rule: true);
  }

  /// What was to be learnt from something leaves with it. Of [again], what nobody
  /// had the time to read comes back another time.
  void _dropRules([List<Dica> again = const []]) {
    _unread.removeAll(again);
    [..._unread].forEach(_learn);
    _rules.clear();
    if (caption?.rule != true) return;
    _captionId++;
    set(() => caption = null);
  }

  /// [d] is about something that is over, read or not. The others stay.
  void _dropRule(Dica d) {
    _learn(d);
    _rules.removeWhere((r) => r.$3 == d);
    if (caption?.rule != true || _printed != d) return;
    _captionId++;
    set(() => caption = null);
  }

  // ------------------------------------------------------------- decisions

  Completer<Move>? _ask;
  double _thinking = 0;

  /// Who is waiting, or was the last time somebody did.
  int? _watching;

  /// How bright the lamp burns between events. With one candle left on each
  /// side it steps back, and two flames light the rest of the night. In the first round
  /// of a duel that comes after a shot each, to people who are still finding out what is
  /// on the table: it steps back less.
  double get lampRest => _vigil ? .05 : (match.lives.every((n) => n == 1) && match.maxLives > 1 ? (match.config.taste == null ? .3 : .6) : (match.late ? .62 : 1));

  void _settleLamp() {
    if (match.law == Law.apagao || (stage.lampBase - lampRest).abs() < .01) return;
    final down = lampRest < stage.lampBase;
    stage.lampBase = lampRest;
    show.lampTo(t: down ? 1.8 : .8);
    if (down) audio.play('lure', vol: .35, rate: .8);
  }

  /// Waits for [who] to decide, for [fuse] seconds at most (0: forever).
  Future<Move> ask(Phase p, int who, {double fuse = 0}) async {
    if (_pauseWanted) _applyPause();
    if (p == Phase.turn || p == Phase.word || p == Phase.bid) _settleLamp();
    if ((p == Phase.turn || p == Phase.bid) && _watching != 1 - who) seats[_watching = 1 - who].waits++;
    final c = _ask = Completer<Move>();
    set(() {
      phase = p;
      asked = who;
      open = false;
    });
    _knocks = 0;
    stage
      ..ringTint = const Color(0xFFFFA04A)
      ..ringIdle = fuse > 0 ? 0 : 1;
    if (fuse > 0) _lay(fuse, who);
    await stage.wait(deafSeconds);
    set(() => open = true);
    _thinking = 0;
    if (fuse > 0) _light();
    final m = await c.future;
    _ask = null;
    _armed = null;
    _quench();
    // The fuse waits for nobody any more.
    _dropRule(Dica.pavioEspera);
    if (_thinking > .05) match.thought(Duration(milliseconds: (_thinking * 1000).round()));
    stage.ringIdle = 0;
    for (final q in [0, 1]) {
      holds[q] = null;
      progress[q].value = 0;
    }
    for (final q in [0, 1]) {
      if (q != who) closeCard(q, quiet: true);
    }
    set(() {
      phase = Phase.busy;
      open = false;
      claiming = false;
      for (final s in seats) {
        s.card = null;
        s.nudges = 0;
      }
    });
    return m;
  }

  void _finish(Move m) {
    if (_ask case final c? when !c.isCompleted) c.complete(m);
  }

  // ------------------------------------------------------------- fuse

  double _fuse = 0, _fuseFull = 0;
  bool _burning = false;
  int _warned = 0;
  bool _hurried = false;

  /// Seconds left on the fuse.
  double get fuseLeft => _fuse;
  bool get burning => _burning;

  void _lay(double seconds, int who) {
    _fuse = _fuseFull = seconds;
    _warned = 0;
    _hurried = seconds < claimFuseSeconds || phase == Phase.eyes;
    stage
      ..cord = 1
      ..alarm = 0
      ..cordAngle = aimAngle(sideOf(who));
    stage.stop('cord');
    final from = stage.cordOn;
    stage.run(.2, (v) => stage.cordOn = from + (1 - from) * v, tag: 'cord');
  }

  void _light() {
    _burning = true;
    audio.play('fuse_lit', vol: .7);
    audio.fuse(true);
  }

  void _quench() {
    if (!_burning && stage.cordOn == 0) return;
    _burning = false;
    audio.fuse(false);
    stage.stop('cord');
    final from = stage.cordOn;
    stage.run(.25, (v) => stage.cordOn = from * (1 - v), tag: 'cord').then((_) => stage.alarm = 0);
  }

  void _burn(double dt) {
    _fuse = max(0, _fuse - dt);
    stage.cord = _fuse / _fuseFull;
    if (_fuse < 3.5 && !_hurried) {
      _hurried = true;
      say(Fala.pavioAcabando, by: asked);
    }
    if (_fuse < 2 && _fuse > 0) {
      stage.alarm = min(1, stage.alarm + dt * 3);
      final beat = ((2 - _fuse) / .5).floor() + 1;
      if (beat > _warned) {
        _warned = beat;
        audio.play('heartbeat', vol: .37 + beat * .06, rate: 1.1, jitter: 0);
        hap.heartbeat(beat / 4);
      }
    }
    _fizz(dt);
    if (_fuse > 0) return;
    _burning = false;
    audio.fuse(false);
    audio.play('fuse_snap');
    if (holds[asked] case final h?) {
      h.late = true;
    } else {
      _finish(const TimeUp());
    }
  }

  /// Whoever opens an item for the first time with a fuse burning is still
  /// learning to read: the fuse waits for them, once each, for so many seconds.
  static const courtesy = 12.0;
  late final bool _patient = !hints.contains(Dica.pavioEspera.name);
  final _spared = <double?>[null, null];

  /// It is waiting right now.
  bool get _stands => (_spared[asked] ?? courtesy) < courtesy;

  /// Whether the fuse stands still, [dt] seconds later.
  bool _spares(double dt) {
    final reading = seats[asked].card != null;
    final t = _spared[asked];
    if (t == null) {
      if (!_patient || !reading) return false;
      _spared[asked] = 0;
      if (hints.add(Dica.pavioEspera.name)) onHint?.call();
      _rules.add((Dica.pavioEspera.texto, asked, Dica.pavioEspera));
      _print();
      audio.fuse(false);
      return true;
    }
    if (t >= courtesy) return false;
    _spared[asked] = reading ? t + dt : courtesy;
    if (_spared[asked]! < courtesy) return true;
    _dropRule(Dica.pavioEspera);
    audio.fuse(true);
    return false;
  }

  /// Burns a cord round the ring for nothing, in so many [seconds]: everybody
  /// sees what it does before it does it to them.
  Future<void> burnForShow(double seconds, int who) async {
    _lay(seconds, who);
    await stage.wait(.35);
    audio
      ..play('fuse_lit', vol: .7)
      ..fuse(true);
    var was = 0.0;
    await stage.run(seconds, (v) {
      stage
        ..cord = 1 - v
        ..alarm = ((v - .7) / .2).clamp(0, 1);
      _fizz((v - was) * seconds);
      was = v;
    });
    audio
      ..fuse(false)
      ..play('fuse_snap');
    stage.run(.25, (v) => stage.cordOn = 1 - v, tag: 'cord').then((_) => stage.alarm = 0);
  }

  /// Sparks at both ends of what is left of the cord.
  void _fizz(double dt) {
    if (stage.rng.nextDouble() >= dt * 60) return;
    for (final s in const [1, -1]) {
      final a = stage.cordAngle + s * stage.cord * pi;
      stage.sparks(tableCenter + stage.dir(a) * stage.cordRadius, a, 1, spread: 5, speed: 240);
    }
  }

  // ------------------------------------------------------------- holding

  /// The move a pad stands for right now, and who the gun would turn to.
  (Move, int?)? moveOf(int pad) => null;

  /// A thumb lands on a half-moon of [p]'s seat.
  void padDown(int p, int pad) {
    if (holds[p] != null || paused || !open) return;
    if (p != asked) {
      if (waiting(pad) case final done?) _start(p, Hold(pad, setup.tapToArm ? .16 : holdSeconds, done: done, sure: setup.tapToArm));
      return;
    }
    if (seats[p].eyeHeld) return;
    final m = moveOf(pad);
    if (m == null) return;
    final (move, aimAt) = m;
    if (setup.tapToArm) return _arm(p, Hold(pad, holdSeconds, move: move, aimAt: aimAt));
    _start(p, Hold(pad, holdSeconds, move: move, aimAt: aimAt));
  }

  void _start(int p, Hold h) {
    set(() => holds[p] = h);
    progress[p].value = 0;
    if (h.aimAt case final t?) {
      _hush();
      closeCard(1 - p, quiet: true);
      stage.ringIdle = 0;
      show.holdAim(sideOf(t), h.seconds, fate: decides(t));
    } else {
      audio.play('ritual_hold', vol: .5, rate: 1.3);
      hap.tap();
    }
  }

  (int, Hold)? _armed;
  double _armedFor = 0;

  /// How long the first tap waits for the second one.
  static const armSeconds = 4.0;

  /// "Tap instead of hold": the first tap points, the second one confirms.
  void _arm(int p, Hold h) {
    if (_armed case (final q, final a) when q == p && a.pad == h.pad) {
      _armed = null;
      return _start(p, Hold(h.pad, .16, move: h.move, aimAt: h.aimAt, sure: true));
    }
    _armedFor = 0;
    if (h.aimAt case final t?) {
      _hush();
      closeCard(1 - p, quiet: true);
      stage.ringIdle = 0;
      show.holdAim(sideOf(t), armSeconds, fate: decides(t));
    } else {
      if (_armed?.$2.aimAt != null) show.releaseAim();
      audio.play('ritual_hold', vol: .5, rate: 1.3);
      hap.tap();
    }
    set(() => _armed = (p, h));
  }

  /// The second tap never came, or something else did.
  void _disarm() {
    final a = _armed;
    if (a == null) return;
    set(() => _armed = null);
    if (a.$2.aimAt == null) return;
    show.releaseAim();
    stage.ringIdle = _burning ? 0 : 1;
  }

  /// Pad waiting for its second tap, for whoever is asked.
  int? get armedPad => _armed?.$2.pad;

  /// Person the gun is turning to because a thumb said so.
  int? get aimedAt => holds[0]?.aimAt ?? holds[1]?.aimAt ?? _armed?.$2.aimAt;

  void padUp(int p) {
    final h = holds[p];
    if (h == null || h.sure || h.t >= h.seconds) return;
    set(() => holds[p] = null);
    progress[p].value = 0;
    if (h.late) {
      _finish(const TimeUp());
      return;
    }
    if (h.t < touch) _nudge(p);
    if (h.aimAt != null) {
      show.releaseAim();
      stage.ringIdle = _burning ? 0 : 1;
      if (h.t > .4 && h.aimAt != p && rng.nextDouble() < .5) say(Fala.desistiu, by: p, hold: 1.6);
    }
  }

  /// A thumb that stays for less than this only touched.
  static const touch = .3;

  /// Says on the plate of [p] that a touch is not enough, however many times.
  void _nudge(int p) {
    set(() => seats[p].nudges++);
    stage.wait(1.8).then((_) => set(() => seats[p].nudges = max(0, seats[p].nudges - 1)));
  }

  void _holding(double dt) {
    for (final p in [0, 1]) {
      final h = holds[p];
      if (h == null || h.t >= h.seconds) continue;
      h.t += dt;
      progress[p].value = min(1, h.t / h.seconds);
      if (h.t < h.seconds) continue;
      if (h.move case final m?) {
        _finish(m);
      } else {
        holds[p] = null;
        progress[p].value = 0;
        h.done?.call();
        notifyListeners();
      }
    }
    if (_armed != null && (_armedFor += dt) > armSeconds) _disarm();
  }

  // ------------------------------------------------------------- pressing for a move

  /// A fuse was lit by the waiting side.
  bool claiming = false;

  /// What a pad does for whoever waits, if anything.
  VoidCallback? waiting(int pad) => canAccuse && pad == 0 ? () => _finish(const Accuse()) : (canTell && pad == 0 ? tell : (canClaim ? _claim : null));

  /// `house`: they have talked, and one of them says so.
  void tell() {}

  /// The waiting side may say that the other one has talked.
  bool get canAccuse => false;

  /// `house`: the waiting side may say that they have talked, both of them.
  bool get canTell => false;

  /// The waiting side may now press for a move.
  bool get canClaim => false;
  void _claim() {
    claiming = true;
    say(Fala.cobrar, by: asked);
    _lay(claimFuseSeconds.toDouble(), asked);
    stage.ringIdle = 0;
    _light();
  }

  // ------------------------------------------------------------- the peephole

  /// Lines [p] may read by holding the disc.
  List<(int, Shell)> knownBy(int p) => const [];

  /// The disc of [p] is lit.
  bool hasEye(int p) => knownBy(p).isNotEmpty;

  void eyeDown(int p) {
    final s = seats[p];
    if (paused || contest && p != asked || !hasEye(p) || holds.any((h) => h?.aimAt != null) || holds[p] != null) return;
    _disarm();
    set(() {
      s.eyeHeld = true;
      s.eyeTime = 0;
    });
  }

  void eyeUp(int p) {
    final s = seats[p];
    if (!s.eyeHeld) return;
    final tap = s.eyeTime < eyeSeconds;
    set(() => s.eyeHeld = s.eyeOpen = false);
    if (tap) eyeTap(p);
  }

  /// A touch too short to reveal anything.
  void eyeTap(int p) {}

  /// Nothing stands between a held disc and what it hides.
  bool get _mayLook => true;

  void _looking(double dt) {
    for (final s in seats) {
      if (!s.eyeHeld) continue;
      if (!_mayLook) {
        s.eyeOpen = false;
        s.eyeTime = 0;
        continue;
      }
      s.eyeTime += dt;
      if (s.eyeOpen || s.eyeTime < eyeSeconds) continue;
      set(() => s.eyeOpen = s.looked = true);
    }
  }

  void _shutEyes() {
    for (final s in seats) {
      s.eyeHeld = s.eyeOpen = false;
    }
  }

  // ------------------------------------------------------------- thumbs

  void thumbDown(int p, Duration at) {
    final m = marks;
    if (m == null || paused) return;
    set(() {
      m.fingers[p]++;
      m.alone = 0;
    });
    if (m.fingers[p] == 1) {
      audio.play('ritual_hold', vol: .7);
      hap.tap();
      _draw?.down(p);
    } else {
      // Two fingers could hide which one let go.
      set(() => seats[p].notice = Rotulo.umDedoSo);
      _draw?.cancel(p);
    }
  }

  void thumbUp(int p, Duration at, {bool cancelled = false}) {
    final m = marks;
    if (m == null || m.fingers[p] == 0) return;
    set(() => m.fingers[p]--);
    if (m.fingers[p] == 0) {
      seats[p].notice = null;
      cancelled ? _draw?.cancel(p) : _draw?.up(p, at);
    }
  }

  /// Both thumbs on the marks for [seconds]. Returns who was there at the end.
  Future<List<bool>> thumbs(String label, {double seconds = .8, bool big = true, double? patience}) async {
    final m = Marks(big ? bigMark : midMark, big ? bigMarkRadius : midMarkRadius, label, need: seconds, patience: patience);
    set(() {
      phase = Phase.thumbs;
      marks = m;
    });
    await m.done.future;
    final there = [m.held(0), m.held(1)];
    set(() {
      phase = Phase.busy;
      marks = null;
    });
    return there;
  }

  /// The marks of the first screen of a match, and when the table asks for a thumb
  /// on them if nobody comes: once the drawn ones have shown it, and a good while
  /// later. After that it waits, like everybody else.
  Marks? _first;
  final _calls = [lonelySeconds + 3.6, 30.0];
  void _welcomes() {
    _first = marks;
    show.waitsForThumbs();
  }

  void _resting(double dt) {
    final m = marks, shy = lonely;
    if (m == null) return;
    m
      ..age += dt
      ..alone = m.fingers.every((n) => n == 0) ? m.alone + dt : 0;
    if (lonely != shy) notifyListeners();
    if (m == _first && _calls.isNotEmpty && m.alone > _calls.first) {
      _calls.removeAt(0);
      say(Fala.ninguemSegura, hold: 2.4);
    }
    if (m.need == null || m.done.isCompleted) return;
    final was = m.together;
    m.together = m.held(0) && m.held(1) ? m.together + dt : max(0, m.together - dt * 3);
    if (m.together >= m.need! || (m.patience != null && m.age > m.patience! && m.together == 0)) m.done.complete();
    if (m.together != was) notifyListeners();
  }

  // ------------------------------------------------------------- the draw

  /// People whose thumb is on the glass, where a mark has just come up. Set by
  /// the screen.
  List<int> Function(Marks m)? resting;

  QuickDraw? _draw;
  QuickDraw? get draw => _draw;
  Completer<int?>? _drawn;
  double _alone = 0;

  /// Both hold, the first to let go at the flash wins. Null when nobody came
  /// to the mark of a short one.
  Future<int?> drawLots({required bool short, bool first = false}) async {
    final d = _draw = QuickDraw(
      rng: rng,
      byLuck: setup.byLuck,
      short: short,
      allowLure: !first && !match.lesson,
      lightSeconds: first ? 1.2 : .6,
    );
    _drawn = Completer();
    _alone = 0;
    var urged = false;
    d
      ..onLure = show.lure
      ..onRemind = (() {
        show.drawSignal(short: short);
        if (!urged) say(Fala.saqueDemora);
        urged = true;
      })
      ..onState = (s) => _drawState(d, s);
    set(() {
      phase = Phase.thumbs;
      reactions = null;
      drawWinner = null;
      marks = Marks(short ? midMark : bigMark, short ? midMarkRadius : bigMarkRadius, Rotulo.segure);
    });
    if (!short) _welcomes();
    // The thumbs that asked for the rematch are already in place for the draw.
    for (final p in resting?.call(marks!) ?? const <int>[]) {
      thumbDown(p, now());
    }
    final w = await _drawn!.future;
    _draw = null;
    // Of a short one people may simply walk away.
    audio.hush(false);
    set(() {
      phase = Phase.busy;
      marks = null;
      for (final s in seats) {
        s.notice = null;
      }
    });
    return w;
  }

  void _drawState(QuickDraw d, DrawState s) {
    switch (s) {
      case DrawState.waiting:
        if (!d.short && stage.candles[0].isNotEmpty) show.blowAll();
      case DrawState.lighting:
        for (final p in [0, 1]) {
          seats[p].notice = null;
        }
        show.lightCandles(match.config.lives, seconds: d.lightSeconds);
      case DrawState.steady:
        audio.hush(true);
        show.lampTo(t: .4, k: .5);
      case DrawState.signal:
        show.drawSignal(short: d.short);
      case DrawState.falseStart:
        seats[d.burnt!].notice = Rotulo.queimou;
        _dropNotices();
        audio.play('bad');
        hap.alarm();
        stage.trauma = .4;
        say(Fala.largadaQueimada, by: d.burnt);
      case DrawState.tie:
        for (final p in [0, 1]) {
          seats[p].notice = Rotulo.empate;
        }
        _dropNotices();
        hint(Dica.empate);
        say(Fala.saqueEmpate);
      case DrawState.luck:
        say(Fala.saqueSorte);
        final w = d.winner!;
        show.bottle(sideOf(w), QuickDraw.luckSeconds - .3);
      case DrawState.done:
        final w = d.winner!;
        for (final p in [0, 1]) {
          final r = d.reaction[p];
          if (r != null && (bestReaction[p] == null || r < bestReaction[p]!)) bestReaction[p] = r;
        }
        audio.hush(false);
        reactions = d.reaction.toList();
        drawWinner = w;
        show.lampTo(t: .3);
        if (stage.gun.aim > 0) show.bottleDone(sideOf(w));
        _drawn?.complete(w);
    }
    if (!_gone) notifyListeners();
  }

  /// The word stamped on the marks makes room for the order to hold again.
  void _dropNotices() {
    final was = [for (final s in seats) s.notice];
    stage.wait(1.3).then((_) => set(() {
      for (final (p, s) in seats.indexed) {
        if (s.notice == was[p]) s.notice = null;
      }
    }));
  }

  void _drawing(double dt) {
    final d = _draw;
    if (d == null) return;
    d.tick(dt, now());
    // A short draw does not wait for whoever is not playing along.
    if (!d.short || d.state != DrawState.waiting || _drawn!.isCompleted) return;
    _alone += dt;
    if (_alone < 5) return;
    final m = marks!;
    _drawn!.complete(m.held(0) == m.held(1) ? null : (m.held(0) ? 0 : 1));
  }

  // ------------------------------------------------------------- pause

  bool paused = false, _pauseWanted = false;

  /// Who asked for the pause: the cloth comes from that side.
  int pausedBy = 0;

  /// Seconds each person has been holding the nail; null when not.
  final nails = <double?>[null, null];
  static const nailSeconds = .6;

  /// Seconds for which each is still told that a touch is not enough, on the
  /// nail and on LEAVE.
  final nailShort = <double>[0, 0], leaveShort = <double>[0, 0];
  static const shortSeconds = 1.8;

  /// Whether what was said to [p] has just run out.
  static bool _forgets(List<double> short, int p, double dt) {
    if (short[p] <= 0) return false;
    short[p] -= dt;
    return short[p] <= 0;
  }

  void nailDown(int p) => set(() {
    nails[p] = 0;
    nailShort[p] = 0;
  });

  void nailUp(int p) => set(() {
    if (nails[p] != null) nailShort[p] = shortSeconds;
    nails[p] = null;
  });

  void _nailing(double dt) {
    for (final p in [0, 1]) {
      if (_forgets(nailShort, p, dt)) notifyListeners();
      final t = nails[p];
      if (t == null) continue;
      set(() => nails[p] = t + dt);
      if (t + dt < nailSeconds) continue;
      nails[p] = null;
      pausedBy = p;
      askPause();
    }
  }

  /// Asked during a fuse: it waits for the decision, so nobody buys time.
  bool get pausePending => _pauseWanted;
  final pauseMarks = Marks(bigMark, bigMarkRadius, Rotulo.segure, need: .8);

  void askPause() {
    if (paused || _pauseWanted || phase == Phase.over) return;
    if (_burning || contest) {
      set(() => _pauseWanted = true);
    } else {
      _applyPause();
    }
  }

  void _applyPause() {
    _pauseWanted = false;
    if (paused) return;
    audio
      ..freeze(true)
      ..play('cloth')
      ..fuse(false)
      ..tension(0);
    _shutEyes();
    if (aimedAt != null) show.releaseAim();
    // Thumbs will lift during the pause: they have to come back afterwards.
    _draw?.cancel(0);
    _draw?.cancel(1);
    marks?.fingers.fillRange(0, 2, 0);
    set(() {
      holds[0] = holds[1] = _armed = null;
      nails.fillRange(0, 2, null);
      nailShort.fillRange(0, 2, 0);
      leaveShort.fillRange(0, 2, 0);
      pauseMarks
        ..fingers.fillRange(0, 2, 0)
        ..together = 0;
      paused = stage.paused = true;
    });
  }

  /// The app went away: pause now, and the decision starts over later.
  void interrupted() {
    if (phase == Phase.over) return;
    if (_burning) _fuse = _fuseFull;
    _applyPause();
  }

  /// Seconds each person has been holding LEAVE, on the bill or on the cloth.
  final leaving = <double?>[null, null];

  void leaveDown(int p) {
    if (!paused && phase != Phase.over) return;
    set(() {
      leaving[p] = 0;
      leaveShort[p] = 0;
    });
  }

  void leaveUp(int p) => set(() {
    if (leaving[p] != null) leaveShort[p] = shortSeconds;
    leaving[p] = null;
  });

  void _getUp(double dt) {
    for (final p in [0, 1]) {
      if (_forgets(leaveShort, p, dt)) notifyListeners();
      final t = leaving[p];
      if (t == null) continue;
      set(() => leaving[p] = t + dt);
      if (t + dt < holdSeconds) continue;
      leaving[p] = null;
      end(After.leave);
    }
  }

  void end(After a);

  void pauseThumb(int p, bool down) => set(() => pauseMarks.fingers[p] = down ? 1 : 0);

  void resume() {
    if (!paused) return;
    audio
      ..freeze(false)
      ..play('cloth', rate: 1.15);
    if (_burning && !_stands) audio.fuse(true);
    set(() {
      paused = stage.paused = false;
      leaving.fillRange(0, 2, null);
    });
    // With somebody leaning over the stock, the paper would not fit what they see. And from
    // the last flame until the sun has been spoken for, nobody says a word.
    if (stage.zoom < 1.25 && !dawning && stage.dawn == 0) say(Fala.voltaDaPausa);
  }

  // ------------------------------------------------------------- frame

  /// The barrel stands over the leather: nothing lies there now.
  bool gunUp = false;

  /// The edge of the table where the gun was laid aside, -1 on the left as the
  /// person below sees it and 1 on the right; 0 when it is in its place.
  int gunAside = 0;

  /// Called every frame with the seconds elapsed.
  void tick(double dt) {
    final up = stage.gun.aim >= .3, x = stage.gun.pos.dx - 500, aside = x.abs() < 200 ? 0 : x.sign.toInt();
    if (up != gunUp || aside != gunAside) {
      set(() {
        gunUp = up;
        gunAside = aside;
      });
    }
    _getUp(dt);
    if (paused) {
      final m = pauseMarks;
      m.together = m.held(0) && m.held(1) ? m.together + dt : 0;
      if (m.held(0) || m.held(1)) notifyListeners();
      if (m.together >= m.need!) resume();
      return;
    }
    _captionAge += dt;
    if (caption case final c?) {
      _spoke = stage.time;
      if (c.rule && _captionAge >= _captionNeeds) _learn(_printed!);
    }
    if (_rules.isNotEmpty) _print();
    _nailing(dt);
    if (paused) return;
    _looking(dt);
    _drawing(dt);
    _resting(dt);
    contesting(dt);
    if (!open) return;
    _thinking += dt;
    _holding(dt);
    if (_burning && _ask?.isCompleted == false && !_spares(dt)) _burn(dt);
    waited(dt);
  }

  /// Time passing over an open decision.
  void waited(double dt) {}

  /// Something that needs both people at once is going on.
  bool get contest => false;
  void contesting(double dt) {}

  // ------------------------------------------------------------- touch

  void tapItem(int side, int slot) {}

  /// Sets what [p] is reading, or folds it. A card and the small print would lie on
  /// top of each other.
  void _hold(int p, (int, int)? card) {
    final v = seats[p];
    v
      ..card = card
      ..cardSince = stage.time
      ..note = v.note && card == null;
  }

  /// How long the small print stays open: of a law, or of every step of the
  /// cellar down to where these two sit. Null when nothing of the kind is in force.
  double? get _smallPrint => lawSeal != null ? 6 : (match.mode == GameMode.house && landing != Cellar.door ? 6 + 1.4 * landing.index : null);

  /// Opens or folds it, for [p] alone.
  int _notes = 0;
  void readLaw(int p) {
    final stays = _smallPrint;
    if (stays == null || paused || holds[p] != null) return;
    if (p == asked) _disarm();
    final v = seats[p], id = ++_notes;
    audio.play(v.note ? 'ui_back' : 'ui_card', vol: .6);
    set(() {
      v.note = !v.note;
      if (v.note) v.card = null;
    });
    stage.wait(stays).then((_) {
      if (id == _notes && v.note) set(() => v.note = false);
    });
  }

  void closeCard(int p, {bool quiet = false}) {
    if (seats[p].card == null) return;
    _glowCard(seats[p].card, 0);
    if (!quiet) audio.play('ui_back', vol: .5);
    set(() => seats[p].card = null);
  }

  /// Whoever waits may rap on the leather, at [at], to get on the other's
  /// nerves. The flames feel it; the rules do not.
  void knock(int p, Offset at) {
    if (!open || paused || p == asked || canClaim || stage.time - _knocked < .45) return;
    if (!const {Phase.turn, Phase.word, Phase.answer, Phase.bid, Phase.pull}.contains(phase)) return;
    _knocked = stage.time;
    show.rap(at, sideOf(asked));
    if (++_knocks == 4) say(Fala.foraDaVez, by: asked);
  }

  double _knocked = -9;
  int _knocks = 0;

  void _glowCard((int, int)? at, double to) {
    if (at == null) return;
    final a = stage.items[sideOf(at.$1)][at.$2];
    if (a == null) return;
    final g0 = a.glow, s0 = a.scale;
    stage.run(.14, (v) {
      a.glow = g0 + (to - g0) * v;
      a.scale = s0 + ((to > 0 ? 1.13 : 1) - s0) * v;
    });
  }
}

/// Runs a match: asks the rules what happens, tells the choreography to show
/// it, and exposes to the interface what can be touched.
class Director extends Core with Duo, Turns, Bluff, Wager, House, Treat, Letters, Stakes {
  Director({
    required super.stage,
    required super.show,
    required super.audio,
    required super.hap,
    required super.match,
    required super.names,
    required super.rng,
    super.setup = const TableSetup(),
    super.flipped = false,
    super.hints,
    super.tally,
  });

  final _after = Completer<After>();

  /// The match has just ended, before anybody chooses what to do next.
  VoidCallback? onOver;

  /// What the match that has just ended left owing.
  Owed? settled;

  /// Where the nicknames of this device are kept, and nailed, and the letters of these two.
  @override
  Ledger? ledger;

  /// The letter that waits after it, asked right after [onOver].
  Gift? Function()? next;
  Gift? arrived;

  /// The one these two sealed for each other, when it is its turn, and whether it waits for
  /// the match after this one.
  Own? Function()? ours;
  bool oursNext = false;

  /// The letter that waits for the first round to end, asked then and there. See
  /// `Ledger.midway`.
  Gift? Function()? midway;

  /// The step of the cellar that has just been opened, asked right after
  /// [onOver].
  Cellar? Function()? descent;
  Cellar? opened;

  /// The calendar on the wall for these two, when a strip of it is to stick out from under the
  /// bill: a touch leads to the leaf of today, [After.leaf], if there is no seal on it. Asked
  /// right after [onOver], and again after the question that puts it on the wall, and told
  /// whether they were [together] against the house: a letter may have taken them there.
  Hanging? Function(bool together)? hangs;
  Hanging? hanging;

  /// How many days in a row these two have torn a leaf, asked right after [onOver].
  /// Null for people who left no name.
  int? Function()? days;
  int? daysRunning;

  /// Hands how far they got today to somebody who is not here. True where all it could do
  /// was to copy it, and then the bill says so for a moment.
  Future<bool> Function(DayMark leaf)? onShare;
  bool copied = false, _telling = false;

  /// Somebody at the table wants to tell somebody else. Each of them has a slip to do it
  /// with, and two taps are still one.
  Future<void> share() async {
    final leaf = ending?.leaf;
    if (leaf == null || onShare == null || _telling) return;
    _telling = true;
    audio.play('ui_tap');
    hap.tap();
    final copies = await onShare!(leaf);
    set(() => copied = copies);
    await stage.wait(copies ? 2.4 : 1);
    _telling = false;
    set(() => copied = false);
  }

  /// What there is to [look] at lasts [most] seconds more, or until that touch: but never less
  /// than [least], which is what it takes to read what was said. An earlier touch waits for it.
  Future<void> _looks(double least, double most) async {
    await Future.wait([stage.wait(least), Future.any([_beheld.future, stage.wait(most)])]);
    _view = null;
  }

  /// How long they have the morning for themselves, words included.
  static const sunny = 8.0;

  /// How many matches in a row the winner has now, asked right after [onOver].
  /// Null for people who left no name.
  ({int run, int broken})? Function()? streak;

  /// How it ended. Also completes when people get up in the middle of it, and
  /// then [ending] is null.
  Future<After> get after => _after.future;

  /// Plays the whole match. [first] skips the ritual, for tests and demos.
  /// After a rematch, [before] is who won the last one. A [sealed] letter comes
  /// before anything else, and one of them turns the table people had chosen,
  /// [guise], into another; or it is their [own]. With [stakes], both agree on what it is worth. In the
  /// cellar, the flame comes down [from] another step, or from the one they sit at.
  Future<After> play({int? first, bool rematch = false, int? before, Gift? sealed, Own? own, GameMode? guise, StakeView? stakes, Cellar? from}) async {
    landing = match.depth;
    final letter = sealed != null || own != null;
    final down = match.mode == GameMode.house && landing != Cellar.door ? from : null, leaf = match.day;
    // Whoever asks for another one with the sun still on the table brings the night back.
    final morning = ledger?.morning ?? false;
    ledger?.dusk();
    // They are big, and there is a moment before anybody sees them. Down a leaf there are
    // stairs between any two rows.
    if (down != null || leaf != null) stage.assets.holdWell(this).ignore();
    audio.tableMusic((guise ?? match.mode).name);
    stage
      ..lampBase = 1
      ..stop(Stage.curtain)
      ..lamp = .02
      ..fill = 1
      ..black = 1;
    ringSays(guise ?? match.mode);
    stage.run(rematch ? .4 : 1, (v) => stage.black = 1 - v, tag: Stage.curtain);
    show.lampTo(t: 1, k: .3);
    final nailed = await _nailTacks();
    // What comes next takes the middle of the table, and that is where the paper lies.
    if (nailed && (letter || stakes != null || down != null || leaf != null)) await stage.wait(reading(0, 3));
    if (letter) {
      await stage.wait(.6);
      await (sealed == null ? openOwn(own!) : openLetter(sealed));
      if (guise != null && guise != match.mode) await _tableOf(match.mode);
    } else if (await plateComes(after: 1.1)) {
      cutIn(voice.dizer(Fala.aberturaDonos, vars: {'a': names[0], 'b': names[1]}), hold: 2.4);
      await stage.wait(reading(1.6, 3.4));
    }
    if (stakes != null) {
      if (!letter) await stage.wait(.6);
      await agreeStake(stakes);
    }
    // After a hammer, a letter or a stake, the table has already said what it had to.
    if (leaf != null) {
      await stage.wait(reading(letter ? 0 : .5, 2.6));
      _hush();
      await _tearsOff(leaf);
      cutIn(voice.inicio(match), hold: 2.4);
    } else if (down != null) {
      // Nobody reads over an open well.
      await stage.wait(reading(letter || stakes != null ? 0 : .6, 2.6));
      _hush();
      await _goesDown(down);
      cutIn(voice.degrau(match), hold: 2.4);
    } else if (nailed || letter || stakes != null) {
      if (caption == null) speak(voice.inicio(match), hold: 3);
    } else if (before != null) {
      speak(voice.revanche(before, manha: morning), hold: 2);
    } else if (first == null) {
      speak(voice.inicio(match), hold: 3);
    }
    final together = match.mode == GameMode.house;
    final starter = first ?? await (together ? houseRitual() : _ritual(rematch));
    while (!match.matchOver) {
      final opener = match.nextStarter ?? starter;
      match.startRound(first: opener);
      show.rest = stage.gun.angle = restAngle(sideOf(opener));
      if (match.round == 1) {
        if (midway?.call() case final gift?) await _comesMidway(gift);
      }
      if (match.round > 0) await _roundOpens(opener);
      if (first != null && match.round == 0) await show.lightCandles(match.maxLives, seconds: .6);
      await show.lampOn(t: .5);
      switch (match.mode) {
        case GameMode.bluff:
          await bluffRound();
        case GameMode.wager:
          await wagerRound();
        case GameMode.house:
          await houseRound();
        case GameMode.classic || GameMode.quick || GameMode.chaos:
          await turnsRound();
      }
      final w = match.finishRound(), last = match.matchOver;
      if (last) _dropRules(Dica.values);
      set(() {
        caption = null;
        lawSeal = word = bidPlaque = pullsLeft = counted = null;
        roundWinner = w;
      });
      if (last) break;
      await show.roundOver(sideOf(w));
      speak(voice.fimRodada(w, match), hold: 2);
      await stage.wait(1.6);
      await show.resetTable();
      // In the dark: the plates go from who won it straight to the score.
      set(() => roundWinner = null);
      // The gun that ended the round was holding the music back.
      audio.hush(false);
    }
    // Everything at once, so the bill is there three seconds and a half after
    // the shot: nobody should cool down on the way to a rematch.
    final won = wins(0, match.matchWinner), dawn = won && match.under(Cellar.bottom);
    if (dawn) set(() => dawning = true);
    final over = !together ? show.roundOver(sideOf(match.matchWinner), last: true) : (dawn ? daybreak() : show.houseOver(won));
    onOver?.call();
    final s = streak?.call(), debt = worth == null ? null : owed?.call(), step = descent?.call();
    match.day == null ? hanging = hangs?.call(together) : daysRunning = days?.call();
    // What people are called is written down now: the bill may be a long way off, and they may
    // put the phone away before it. The table looks first whether anybody ever saw the sun.
    final sum = match.summary(), sunrise = dawn ? voice.amanhece(ledger?.holds) : null;
    bills = _bills(sum);
    settled = debt;
    arrived = next?.call();
    oursNext = arrived == null && ours?.call() != null;
    opened = step;
    // A leaf is as far as they got, and no match won nor lost.
    if (match.day == null) tally[sum.winner]++;
    stage.wait(.6).then((_) => set(() => due = sum));
    speak(
      dawn
          // Nobody says a word until it is day.
          ? null
          : debt != null
          ? voice.fiado(debt.times == 0 ? Fala.fiadoSumiu : Fala.fiadoDeve, match.matchWinner)
          : _vigil
          ? voice.fimDaVigilia(match)
          : step != null
          ? voice.dizer(Fala.degrauAbriu, vars: {'degrau': step.name})
          : voice.fimPartida(match.matchWinner, seguidas: s?.run ?? 1, jejum: (s?.broken ?? 0) >= 3, m: match, naSorte: setup.byLuck),
      hold: 2.6,
    );
    if (together) {
      await over;
      if (dawn) {
        set(() => dawning = false);
        cutIn(sunrise, hold: 2.6);
        // The sun is what there was to win. The bill lies over it, so it waits.
        await _looks(reading(1.6, 3.6), sunny);
      }
    } else {
      // They sit in what is left of the light: nobody turns the lamp on just yet.
      await stage.wait(_vigil ? 2.8 : .2);
      show.sweep(sideOf(match.matchWinner));
      verdicts[0].clear();
      verdicts[1].clear();
      await stage.wait(.6);
      if (treats?.call() ?? false) {
        // The lamp has been waiting for the last of them to look up.
        if (_vigil) audio.finale(_vigil = false);
        await _treat(owing: (debt?.times ?? 0) > 0 ? worth : null);
        hanging = hangs?.call(together);
      }
    }
    final m = Marks(bigMark, bigMarkRadius, Rotulo.revanche.toUpperCase(), need: .6);
    if (hints.add(_learnt)) onHint?.call();
    if (!together) {
      // The capsule changes hands before the bill covers the table.
      await show.award(sideOf(sum.winner), max(0, (s?.run ?? 1) - 1));
      show.afterglow(treated == true ? null : sideOf(1 - sum.winner));
    }
    if (_vigil) audio.finale(_vigil = false);
    // There is nothing left to be afraid of, nor anybody to hold the music back.
    audio
      ..tension(0)
      ..hush(false)
      ..still(false, within: 3);
    set(() {
      phase = Phase.over;
      // Nobody hurries anybody over a bill: that is a pause already.
      _pauseWanted = false;
      asked = 1 - sum.winner;
      ending = sum;
      caption = null;
      marks = m;
      open = true;
    });
    m.done.future.then((_) => end(After.rematch));
    if (arrived != null || oursNext) _knocking().ignore();
    return _after.future;
  }

  /// Down to the step they sit at, before anything else is on the table: the
  /// leather opens, and a card on each tray says what is new there.
  Future<void> _goesDown(Cellar from) async {
    await show.descends(from, match.depth, card: (on) => set(() => stepCard = on ? match.depth : null));
    stage.assets.dropWell(this);
  }

  /// The leaf of the day comes off the calendar, and lies in front of each of them for as
  /// long as it takes to read what it says.
  Future<void> _tearsOff(Day leaf) async {
    audio.play('leaf_tear', jitter: 0);
    hap.clunk();
    stage
      ..knock(tableCenter, .2)
      ..gust(tableCenter, .6);
    set(() => leafCard = leaf);
    await stage.wait(2.8);
    set(() => leafCard = null);
    await stage.wait(.3);
  }

  /// The first letter of a device does not wait for the first match to end: it
  /// comes on the bare table, between two rounds, as any other would.
  Future<void> _comesMidway(Gift gift) async {
    audio.tension(0);
    stage.lampBase = 1;
    await show.lull();
    await openLetter(gift);
  }

  /// Nicknames that nobody had seen here go into the stock of the gun. Whether
  /// there were any.
  Future<bool> _nailTacks() async {
    final from = stage.tacks, n = ledger?.tacks.length ?? from;
    if (n <= from) return false;
    await stage.wait(.35);
    await show.nailTacks(n);
    ledger!.drove();
    // Seen from close by, and only then put into words.
    hints.contains(Dica.tacha.name) ? speak(voice.tachas(from, n), hold: 1.6) : hint(Dica.tacha);
    return true;
  }

  /// There is something in the drawer, and it wants out.
  Future<void> _knocking() async {
    await stage.wait(1.6);
    for (var i = 0; i < 3 && !closed; i++) {
      audio.play('drawer_knock', vol: .6 - i * .06, jitter: .03);
      hap.clunk();
      stage
        ..knock(tableCenter, .3)
        ..trauma = max(stage.trauma, .1);
      await stage.wait(i == 1 ? .42 : .24);
    }
  }

  /// The loser never gets the nickname the winner has just earned, and against the
  /// house both people get the same one. One that nobody ever had here is written
  /// down, to be nailed when they play again.
  List<Bill> _bills(MatchSummary s) {
    bool given(String nickname) => ledger?.holds(nickname) ?? false;
    final best = escolheApelido(titulosPara(s.winner, match, dias: daysRunning ?? 0), given);
    final rest = [if (s.house == null) for (final t in titulosPara(1 - s.winner, match)) if (t.nome != best.nome) t];
    final won = {s.winner: best, 1 - s.winner: rest.isEmpty ? best : escolheApelido(rest, given)}, fresh = {for (final t in won.values) if (!given(t.nome)) t.nome};
    final known = !Ledger.guests(names[0], names[1]);
    for (final MapEntry(key: p, value: t) in won.entries) {
      ledger?.nail(t.nome, t.motivo, who: [if (known) ...s.house != null ? names : [names[p]]]);
    }
    return [for (final p in const [0, 1]) _billFor(p, s, won[p]!, ledger != null && fresh.contains(won[p]!.nome))];
  }

  Bill _billFor(int p, MatchSummary s, Titulo title, bool fresh) {
    // Of two people together the bill has its own sums.
    if (s.house != null) return (blow: golpeFinal(s, p, names, rng), title: title, fresh: fresh, lines: const []);
    final me = s.stats[p], it = s.stats[1 - p];
    final quick = s.mode == GameMode.quick, duels = me.duelsWon + it.duelsWon > 0;
    return (
      blow: golpeFinal(s, p, names, rng),
      title: title,
      fresh: fresh,
      lines: [
        (Rotulo.estatDano, me.damage, it.damage),
        ...switch (s.mode) {
          GameMode.bluff => [(Rotulo.estatMentiras, me.lies, it.lies), (Rotulo.estatMentirasColadas, me.stuckLies, it.stuckLies)],
          GameMode.wager => [(Rotulo.estatTiros, me.shots, it.shots)],
          _ => [
            (Rotulo.estatVazios, me.selfBlanks, it.selfBlanks),
            // The paper has room for four.
            if (!quick || !duels) (Rotulo.estatItens, me.itemsUsed, it.itemsUsed),
            if (duels) (Rotulo.estatDisputas, me.duelsWon, it.duelsWon),
            if (quick) (Rotulo.estatEstouros, me.timeouts, it.timeouts),
          ],
        },
      ],
    );
  }

  Future<int> _ritual(bool rematch) async {
    final w = await drawLots(short: false, first: !rematch);
    speak(voice.saque(w!, reactions), hold: 1.6);
    await show.spinTo(sideOf(w));
    await stage.wait(.7);
    set(() => reactions = drawWinner = null);
    return w;
  }

  Future<void> _roundOpens(int opener) async {
    audio
      ..tension(0)
      ..turnPage();
    set(() => roundBanner = match.round + 1);
    audio.play('round_start', vol: .8, jitter: 0);
    stage.trauma = .3;
    speak(voice.rodada(match), hold: 2);
    await show.lightCandles(match.maxLives, seconds: 1);
    await stage.wait(.5);
    set(() => roundBanner = null);
  }

  /// People may get up with the stairs in sight.
  @override
  void dispose() {
    stage.assets
      ..dropWell(this)
      ..dropWell(stage);
    super.dispose();
  }

  /// Whether the bill was put away.
  bool get closed => _after.isCompleted;

  @override
  void end(After a) {
    if (closed) return;
    audio.play(switch (a) {
      After.rematch => 'stamp',
      After.leaf => 'leaf_lift',
      After.change || After.leave => 'ui_back',
    });
    audio.clearBeds();
    hap.clunk();
    _after.complete(a);
    set(() {
      marks = null;
      open = false;
    });
  }
}
