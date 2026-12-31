import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../audio/audio.dart';
import '../audio/haptics.dart';
import '../content/roteiro.dart';
import '../game/ledger.dart';
import '../game/ledger_prefs.dart';
import '../game/letters.dart';
import '../game/rules.dart';
import '../stage/assets.dart';
import '../stage/backdrop.dart';
import '../stage/director.dart';
import '../stage/game_screen.dart';
import '../stage/glass.dart';
import '../stage/postcard.dart';
import '../stage/prebake.dart';
import '../stage/stock_view.dart';
import '../stage/well_view.dart';
import '../stage/warmup.dart';
import '../ui/bakery.dart';
import '../ui/core_space.dart' show Flipped;
import '../ui/grit.dart';
import '../ui/hud/pause.dart';
import '../ui/icons.dart';
import '../ui/letters/envelope.dart' show LetterArt;
import '../ui/screens/howto_screen.dart';
import '../ui/screens/ledger_screen.dart';
import '../ui/screens/mode_screen.dart';
import '../ui/screens/options_screen.dart';
import '../ui/screens/seats_screen.dart';
import '../ui/screens/title_screen.dart';
import 'cues.dart';
import 'curtain.dart';
import 'frame_keeper.dart';
import 'house_candle.dart';
import 'options.dart';
import 'probe.dart';
import 'sample_pages.dart';
import 'table_proof.dart';

enum Place { title, modes, seats, howTo, options, ledger, stock, table }

/// How far down the cellar two people sit: at the step they [pointed] at or, without
/// that, one below the deepest they ever won at, and whoever gave no names as far down
/// as this phone goes. Nobody sits on a step that is still shut.
Cellar stepFor(Ledger ledger, List<String> names, [Cellar? pointed]) {
  final won = ledger.page(names[0], names[1])?.houseBest, open = ledger.cellar;
  final at = pointed ?? (Ledger.guests(names[0], names[1]) ? open : (won == null ? Cellar.door : won.next ?? won));
  return at.index > open.index ? open : at;
}

/// Which of [names] has the trophy of the pair, and how many wins in a row. Until their
/// first duel nobody does: a page may have nothing but the house on it, or a leaf.
(int, int)? trophyFor(Ledger ledger, List<String> names) {
  final page = ledger.page(names[0], names[1]);
  if (page == null || page.streak == 0) return null;
  final who = names.indexWhere((n) => page[n].name == page.holder);
  return who < 0 ? null : (who, page.streak);
}

/// What the score of a bill goes on from: matches each of [names] has won off the other or, at
/// the table of the house, the two of them off her and she off them. A pair of guests begins
/// with nothing each time they sit down.
List<int> tallyOf(Ledger ledger, List<String> names, GameMode mode) {
  final page = ledger.page(names[0], names[1]);
  if (page == null) return [0, 0];
  return mode == GameMode.house ? [page.houseWon, page.houseLost] : [for (final n in names) page.wins(n)];
}

/// The whole game: loads everything, then walks between the screens and the
/// table with the lights going down and up in between.
class Shell extends StatefulWidget {
  /// Test entry, from the address bar: "demo-chaos~40" (seconds to skip),
  /// "demo-quick~end" (straight to the bill), "play-bluff", "modes". The screens
  /// that know of a mode take one too: "modes-house+gifts", "seats-house+step4". With
  /// "+rope,sticks" both sides start with those items and no ritual. "+luck",
  /// "+tap" and "+count" turn on the options of the same name. "+letter3" opens
  /// with the third letter sealed on the table, "+gifts" with everything the
  /// letters bring, "+lawful" also with a law in every load, and "+stakes" with
  /// the match worth something. "+brink" sits down at the end of the night: the
  /// deciding round, one candle each. "+tacks12" has twelve nicknames on the
  /// stock of the gun, the last two about to go in; "stock+tacks40" looks at it from
  /// close by. "+step4" opens the first four steps of the cellar and sits at the
  /// fourth. "+pages" has three pairs in the ledger, and the first of them, who sit
  /// down, have already won at the step asked for: "ledger+pages+step8" is what is
  /// left of a night at the bottom. "+midway" is the first night of a phone, with its
  /// letter between two rounds, and "modes-house+known" what it says of the house once its
  /// question has been answered. "+light2" turns the light up. "+day" tears the leaf of
  /// the day, and "+day24" that of the 24th of December of 2026: "seats-house+day" is
  /// where one does it. "+treat" is the second match of a phone, the one that ends with a
  /// question on the house. "+dawn" leaves the last flame of the house and a live shell to
  /// put it out with: "play-house+step8+dawn", and "title+morning" is the bar after that.
  /// "title+gifts+torn4" is the wall after today's leaf went as far as the fourth step.
  /// "+own" has on the table what the first of those pairs wrote to each other,
  /// "play-classic+own"; with "+own6" there are six matches to go, and "+kept2" has two more of
  /// them read and put away: "ledger+gifts+own6+kept2". "+seed12" is another night of bots.
  final String entry;
  const Shell({super.key, this.entry = ''});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final audio = GameAudio(), haptics = Haptics(), keeper = FrameKeeper();
  final _curtain = GlobalKey<CurtainState>(), _table = GlobalKey<GameScreenState>(), _book = GlobalKey<LedgerScreenState>();
  final _glass = Glass();
  GameAssets? _assets;
  Ledger _ledger = Ledger();
  double _loaded = 0;
  bool _warm = false;
  Place _place = Place.title;

  GameMode _mode = GameMode.classic;

  /// The step of the cellar they pointed at, or where the last match left them.
  Cellar? _depth;

  /// The leaf of the calendar they are about to tear.
  Day? _leaf;
  List<String> _names = ['', ''];

  /// The pair has just got up to change tables: names and places stay.
  bool _seated = false;

  /// Who picks the next mode, after losing, and from which edge of the phone.
  int? _chooser;
  bool _chooserAbove = false;

  bool get _testing => widget.entry.startsWith('demo') || widget.entry.startsWith('play');
  bool get _rehearsing => _testing || widget.entry.contains(RegExp('[-+]'));
  /// "+owned" is not "+own".
  bool _asked(String option) => widget.entry.contains(RegExp('\\+$option(?![a-z])'));
  int _number(String option, int otherwise) => int.tryParse(RegExp('\\+$option(\\d+)').firstMatch(widget.entry)?[1] ?? '') ?? otherwise;

  /// A rehearsal has a ledger of its own, with the letters and the switches the
  /// entry asks for. Nothing of it is kept.
  Ledger _rehearsal() {
    final letter = Gift.values.where((g) => _asked('letter${g.index + 1}')).firstOrNull, owned = _asked('owned');
    // Whoever has written has opened a few letters before that: without any the drawer is stuck.
    final wrote = !_testing && letter == null && (_asked('own') || _asked('kept'));
    final tacks = _number('tacks', 0);
    Cellar step(int otherwise) => Cellar.values[(_number('step', otherwise) - 1).clamp(0, 7)];
    return Ledger.fromJson({
      'cellar': step(1).name,
      if (_asked('treat')) ...{'matches': 1, 'mode': 'classic'},
      if (_asked('known')) ...{'matches': 2, 'opened': 2, 'openedAt': 1, 'treat': true},
      if (_asked('morning')) 'morning': true,
      if (_asked('pages') || _asked('own')) ...{
        'names': ['Ana', 'Beto'],
        'pages': samplePages(step(4), _today)..first.addAll(sampleLetters(own: _asked('own') ? _number('own', 0) : null, kept: _number('kept', 0))),
      },
      'light': _number('light', 0),
      if (wrote) ...{'matches': 5, 'opened': 5, 'openedAt': 5},
      if (!wrote && !_asked('treat') && !_asked('known')) ...{'matches': owned ? 99 : letter?.after ?? 0, 'opened': owned ? Gift.values.length : letter?.index ?? 0},
      if (owned) ...{'owners': ['Ana', 'Beto'], 'night': '2026-12-24T22:10:00'},
      if (tacks > 0) ...{
        'tacks': [
          for (final (i, n) in [for (final l in apelidos.values) ...l].take(tacks).indexed)
            {'name': n, 'why': 'O motivo de ter ganhado $n naquela noite.', 'who': [i.isEven ? 'Ana' : 'Beto'], 'at': '2026-12-24T22:10:00'},
        ],
        'driven': max(0, tacks - 2),
      },
      'options': {
        Option.alwaysCount.name: _asked('count'),
        Option.luck.name: _asked('luck'),
        Option.tapToShoot.name: _asked('tap'),
        Option.openDrawer.name: _asked('gifts') || _asked('lawful') || _asked('stakes') || _asked('day'),
        Option.lawful.name: _asked('lawful'),
        Option.stakes.name: _asked('stakes'),
      },
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemNavigator.setFrameworkHandlesBack(true).ignore();
    wireCues(audio, haptics);
    keeper.power.addListener(() => mounted ? setState(() {}) : null);
    _load();
  }

  /// How long the opening waits for what the game can do without. A phone whose
  /// sound never answers opens all the same, and the sound comes in when it can.
  static const _patience = Duration(seconds: 3);

  Future<void> _load() async {
    final extras = Future.wait([audio.init(), haptics.init(), keeper.open()]).timeout(_patience, onTimeout: () {
      debugPrint('CHUMBO opens without waiting for the sound');
      return const [];
    });
    final got = await Future.wait([
      GameAssets.load(onProgress: (v) {
        if (mounted) setState(() => _loaded = v);
      }),
      Ledger.open(PrefsStore()),
      Grit.load(),
    ]);
    await extras;
    final assets = got[0] as GameAssets, ledger = _rehearsing ? _rehearsal() : got[1] as Ledger;
    final place = _testing ? Place.table : Place.values.asNameMap()[widget.entry.split(RegExp('[-+]')).first] ?? Place.title;
    if (place == Place.stock) _wood = await assets.stock(ledger.tacks.length);
    if (!mounted) return;
    setState(() {
      _assets = assets;
      _ledger = ledger;
      _place = place;
      _mode = GameMode.values.firstWhere((m) => widget.entry.contains(m.name), orElse: () => _ledger.lastMode ?? GameMode.classic);
      _names = _ledger.names.every((n) => n.isEmpty) ? [duplas.first.$1, duplas.first.$2] : _ledger.names.toList();
      _plated = _ledger.owners != null;
      if (_asked('step') && !_asked('pages')) _depth = _ledger.cellar;
      if (_asked('day')) _leaf = _today;
      if (_testing && !_asked('own')) _names = ['Brasa', 'Cinza'];
      if (_asked('torn')) {
        _ledger.names = _names.toList();
        _tear(DayMark(_today, steps: _number('torn', 5) - 1));
      }
      _mat = _green;
      _opening = _greet();
    });
    _applyOptions();
    _letterArt();
    _turnPage();
    _lookForNail();
  }

  /// What every calendar in here says. It turns at midnight, or when somebody comes back to
  /// a phone that slept through it: the wall, the plates and the table, all at once.
  late Day _today = _calendar;
  Timer? _midnight;

  /// The day it is. A rehearsal may ask for another.
  Day get _calendar => switch (_number('day', 0)) {
    0 => Day.today(),
    final n => Day(2026, 12, n),
  };

  void _turnPage() {
    final now = DateTime.now();
    _midnight?.cancel();
    _midnight = Timer(DateTime(now.year, now.month, now.day + 1, 0, 0, 1).difference(now), _later);
    // On the way to the table they have just torn one, and at the table that is the one.
    if (_walking || _today == _calendar) return;
    _today = _calendar;
    if (_place == Place.table) return;
    setState(() {
      if (_leaf != null) _leaf = _ledger.torn(_names, _today) == null ? _today : null;
      if (_place == Place.title) _opening = _greet();
    });
  }

  /// Time went by with the game open. What these two wrote to each other may have slept enough
  /// by now: the title has it, and at the table so does their next match.
  void _later() {
    _turnPage();
    if (_walking) return;
    final had = _ours;
    _letterArt();
    if (_place == Place.title && _ours != had) setState(() => _opening = _greet());
  }

  /// The leaf of today, for a phone that has a calendar.
  Day? get _hanging => _ledger.daily ? _today : null;

  /// How far these two got with it, once they have torn it.
  DayMark? get _torn => _hanging == null ? null : _ledger.torn(_names, _today);

  /// The leaf of today, while these two have not torn it.
  Day? get _whole => _torn == null ? _hanging : null;

  /// There is a seal on it: they have answered the question of the house, and there are so many
  /// matches left before the letter that brings its calendar.
  int? get _sealed => _ledger.treated && !_ledger.daily ? _ledger.matchesTo(Gift.house) : null;

  /// What the question will leave on the wall, if it is asked in the match they are sitting
  /// down to: one less is to be played by then.
  Hanging? get _ahead => _treat ? (day: _today, wait: max(0, _ledger.matchesTo(Gift.house)! - 1)) : null;

  /// Nobody here has ever sat down against the house. The first time they find its rules on
  /// the mat: the stairs come after that, or with the leaf already in their hand.
  bool get _green => _ledger.cellar == Cellar.door && _leaf == null && !_ledger.hints.contains(Dica.casa.name);

  /// The same as they came to the seats: under their hands nothing changes places.
  bool _mat = false;

  /// They tear it as they sit down, and may not change their minds later.
  void _tear(DayMark mark) => _ledger.tear(_names, mark);

  /// What they did with it, for whoever they want to tell: a photograph, and a few lines under
  /// it. True where there was nobody to hand it to but the clipboard, and that took the lines:
  /// a browser may refuse.
  Future<bool> _share(DayMark leaf) async {
    final text = textoParaContar(leaf);
    try {
      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: text));
        return true;
      }
      await _screen.invokeMethod<void>('share', {'text': text, 'picture': await _photograph(leaf), 'wide': Postcard.size.width.round()});
      return false;
    } on PlatformException catch (e) {
      debugPrint('CHUMBO could not share: ${e.code}');
      return false;
    }
  }

  /// The same calendar on the wall of the phone, for whoever has put it there: they see it when
  /// they leave, and by then nobody is about to tear another. It hangs there for the last two
  /// who sat down: other names, tried on and left, have torn nothing.
  void _toWall() {
    if (kIsWeb) return;
    final torn = _hanging == null ? null : _ledger.torn(_ledger.names, _today);
    _screen.invokeMethod<void>('leaf', {'day': torn == null ? -1 : _today.number, 'steps': torn?.steps ?? 0}).ignore();
  }

  /// There is such a wall here, and nothing of ours on it.
  bool _nail = false;
  Future<void> _lookForNail() async {
    if (kIsWeb) return;
    final nail = await _screen.invokeMethod<bool>('nail').onError((_, _) => false) ?? false;
    if (mounted && nail != _nail) setState(() => _nail = nail);
  }

  void _hang() {
    _toWall();
    _screen.invokeMethod<void>('hang').ignore();
  }

  /// Whatever may be wrong with the picture, the words go.
  Future<Uint8List?> _photograph(DayMark leaf) async {
    try {
      return await Postcard.dots(_assets!, leaf);
    } catch (e) {
      debugPrint('CHUMBO took no photograph: $e');
      return null;
    }
  }

  /// The question on the house is still to be asked here. It may come at the end of the
  /// next match, or of any other of the night.
  bool get _treat => _mode != GameMode.house && !_options.byLuck && !_ledger.treated && !_ledger.gifts.contains(Gift.house);

  /// The letter of the first night, between two rounds. A rehearsal is always a
  /// first night: there it comes only when asked for.
  Gift? get _midway => _rehearsing && !_asked('midway') ? null : _ledger.midway;

  /// What these two once wrote to each other, when it is time: their next match begins with
  /// it. Found out when its pictures are, so that neither comes without the other.
  Own? _ours;

  /// A letter that waits needs its pictures, and so does the one that comes in the
  /// middle of the first match, which nothing announces.
  Future<void> _letterArt() async {
    final a = _assets!;
    _ours = _ledger.ownDue(_names);
    // The wax also closes the poster of the sixth table, and the rest of it lies
    // in the drawer.
    await a.bring([
      ...(_ledger.due ?? _midway ?? _ours) != null ? GameAssets.letterFiles : ['seal.webp', if (_ledger.opened > 0) ...['env.webp', 'letter_paper.webp']],
      if (_ledger.opened > 0) ...GameAssets.ownFiles,
    ]);
    ui.Image? of(String name) => a.has(name) ? a.image(name) : null;
    LetterArt.seal = of('seal');
    LetterArt.envelope = of('env');
    LetterArt.paper = of('letter_paper');
    LetterArt.pencil = of('pencil_stub');
    LetterArt.inside = of('env_inside');
    // After the first match there may be a calendar on the wall, with a seal on it.
    if (_ledger.daily || _ledger.matches > 0) await a.bring(GameAssets.leafFiles);
    if (mounted && _place != Place.table) setState(() {});
  }

  Future<void> _ready() async {
    setState(() {
      _warm = true;
      if (_place == Place.table) _baking = Completer();
    });
    if (!await _bake()) return;
    if (_place != Place.table) {
      audio.menuMusic(morning: _ledger.morning);
      debugPrint('CHUMBO READY');
    }
    _lightsUp();
  }

  /// At the table people put their thumbs down as soon as they see where, or before.
  void _lightsUp({bool slow = false}) {
    final table = _place == Place.table;
    _curtain.currentState?.open(slow: slow, touch: table);
    if (table) _table.currentState?.seen();
  }

  // ------------------------------------------------------------- options

  OptionsData get _options => OptionsData.of(_ledger);

  void _applyOptions() {
    final o = _options;
    audio.configure(sound: o.sound, music: o.music);
    haptics.enabled = o.haptics;
  }

  void _setOptions(OptionsData o) {
    o.saveTo(_ledger);
    _applyOptions();
    setState(() {});
  }

  List<PauseTool> get _tools {
    final o = _options;
    return [
      PauseTool(on: Glyph.sound, off: Glyph.soundOff, label: Rotulo.efeitos, active: o.sound, onTap: () => _setOptions(o.copyWith(sound: !o.sound))),
      PauseTool(on: Glyph.music, off: Glyph.music, label: Rotulo.musica, active: o.music, onTap: () => _setOptions(o.copyWith(music: !o.music))),
      PauseTool(on: Glyph.vibration, off: Glyph.vibration, label: Rotulo.vibracao, active: o.haptics, onTap: () => _setOptions(o.copyWith(haptics: !o.haptics))),
      // Whoever finds the table too dark finds it out in the middle of a match.
      PauseTool.lamp(light: o.light, label: '${Rotulo.luzDaMesa}. ${Rotulo.luzDaMesaDetalhe(o.light)}', onTap: () => _setOptions(o.copyWith(light: (o.light + 1) % (Ledger.brightest + 1)))),
    ];
  }

  // ------------------------------------------------------------- walking

  /// The last day whose leaf they were told is gone, and that tomorrow brings another.
  Day? _gone;

  /// What the table has to say at the door, drawn once per visit.
  late Dito _opening = _greet();
  Dito _greet() {
    final letter = _ledger.due != null || _ledger.ownDue(_names) != null, still = !letter && !_ledger.morning;
    // One thing at a time: the calendar when it is first seen there, and tomorrow's leaf once
    // today's has gone; and the blank sheet in the drawer on some other visit.
    final hung = still && _whole != null && _ledger.hints.add('parede'), gone = still && _torn != null && _gone != _today;
    if (hung) _ledger.save();
    if (gone) _gone = _today;
    final paper = still && !hung && !gone && _sealed == null && _ledger.mentionsPaper(_names);
    if (paper) _ledger.paperMentioned();
    return abertura(
      devedor: _ledger.recent.firstOrNull?.pending,
      carta: letter,
      manha: _ledger.morning,
      folha: _whole != null,
      estreia: hung || gone,
      arrancada: _torn != null,
      lacre: _sealed != null,
      papel: paper,
      donos: switch (_ledger.owners) {
        [final a, final b] => (a, b),
        _ => null,
      },
    );
  }

  bool _walking = false;

  /// [change] what people sit down to. A finger that was on a screen when the curtain began
  /// to fall comes up to nothing: the other person has already said that they are ready.
  void _set(VoidCallback change) {
    if (!_walking) setState(change);
  }

  /// The stock of the gun from close by, while people look at it.
  late (ui.Image, ui.Image) _wood;

  /// Set while the surfaces of the table are being painted in the dark, and how
  /// far that has got.
  Completer<void>? _baking;
  double _laid = 0;

  /// Waits for that, if there is any of it to do. False when nobody is here any
  /// more to see the table.
  Future<bool> _bake() async {
    final b = _baking;
    if (b == null) return true;
    _laid = 0;
    final watch = Stopwatch()..start();
    await b.future;
    if (!mounted) return false;
    if (probing) debugPrint('CHUMBO BAKED ${_mode.name} in ${watch.elapsedMilliseconds} ms, ${Bakery.bytes >> 20} MB');
    setState(() => _baking = null);
    return true;
  }

  /// Lights down, change of place, lights up.
  Future<void> _go(Place to, {VoidCallback? then}) async {
    if (_walking) return;
    _walking = true;
    final table = to == Place.table || _place == Place.table;
    await _curtain.currentState?.close(slow: table);
    if (to == Place.stock) _wood = await _assets!.stock(_ledger.tacks.length);
    // The title says whether a letter waits, and they may have read it at the table they left.
    if (to == Place.table || to == Place.title) await _letterArt();
    if (!mounted) return;
    setState(() {
      then?.call();
      if (to == Place.table) {
        _baking = Completer();
      } else {
        Bakery.release();
      }
      if (to == Place.title) _opening = _greet();
      if (to == Place.seats) _mat = _green;
      _place = to;
    });
    if (to == Place.seats) _lookForNail();
    if (!await _bake()) return;
    _edges(to == Place.table);
    if (to == Place.table) {
      WakelockPlus.enable().ignore();
    } else {
      if (table) WakelockPlus.disable().ignore();
      audio.menuMusic(morning: _ledger.morning);
    }
    // The first frames of a place bake its surfaces: keep them in the dark.
    for (var i = 0; i < 3; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    _walking = false;
    _turnPage();
    keeper.watching = to == Place.table;
    _lightsUp(slow: table);
  }

  /// Fingers rest and pull all over the glass at the table: there, a swipe that
  /// starts at the border is a move, and not the "back" of the system.
  void _edges(bool ours) {
    if (!kIsWeb) _screen.invokeMethod<void>('edges', ours).ignore();
  }

  static const _screen = MethodChannel('chumbo/screen');

  /// The "back" of the system. No Navigator is here to catch it, and without an
  /// answer Android would close the game, in the middle of a match too.
  @override
  Future<bool> didPopRoute() async {
    if (!_warm) return false;
    if (!_walking) _back();
    return true;
  }

  void _back() {
    switch (_place) {
      case Place.title:
        SystemNavigator.pop();
      case Place.table:
        _table.currentState?.back();
      case Place.seats:
        _go(Place.modes);
      // What is out of the drawer goes back into it first.
      case Place.ledger when _book.currentState?.back() ?? false:
        break;
      case Place.stock:
        _go(Place.ledger);
      case Place.modes || Place.howTo || Place.options || Place.ledger:
        _go(Place.title, then: _getUp);
    }
  }

  void _getUp() {
    _seated = false;
    _chooser = null;
    _depth = _leaf = null;
    _ledger.owed = null;
  }


  void _sit() {
    // A finger that was on the plate when another one left still counts as it comes up.
    // The leaf of the day must not be spent on a table that never opens.
    if (_walking) return;
    _turnPage();
    final guest = Ledger.guests(_names[0], _names[1]);
    final page = _ledger.page(_names[0], _names[1]);
    _ledger
      ..names = guest ? const ['', ''] : _names.toList()
      ..lastMode = _mode
      ..save();
    if (page?.pending != null) _ledger.clearPending(page!);
    // One leaf a day for each pair, whoever has typed their names since.
    if (_mode != GameMode.house || _leaf != null && _ledger.torn(_names, _leaf!) != null) _leaf = null;
    if (_leaf case final day?) _tear(DayMark(day));
    _ledger.dusk();
    _own();
    _go(Place.table, then: () => _chooser = null);
  }

  /// The bar belongs to the pair that opened the last letter. If they gave no
  /// names, to the next one that does.
  void _own() {
    _plated = _ledger.owners != null;
    if (_ledger.opened < Gift.values.length || _ledger.owners != null || Ledger.guests(_names[0], _names[1])) return;
    _ledger.owners = _names;
  }

  void _letterRead(Gift g) {
    _ledger.openLetter();
    _own();
  }

  /// What the plate on the ring says once the bar has owners, and whether it was
  /// there already when these two sat down. Until then the ring of the house has a
  /// motto of its own, also when it is a letter that takes them there.
  String? get _plate => switch (_ledger.owners) {
    [final a, final b] => Rotulo.casaDe(a, b),
    _ => null,
  };
  bool _plated = false;

  /// What the table suggests that whoever loses will owe: first what is already
  /// owed between these two, and nothing at all in the end.
  StakeView? _stakes({bool letter = false}) {
    if (_mode == GameMode.house || !letter && !(_ledger[Option.stakes] && _ledger.gifts.contains(Gift.tab))) return null;
    final owed = _ledger.owed, open = _ledger.page(_names[0], _names[1])?.debts.firstOrNull?.what ?? (owed != null && owed.times > 0 ? owed.what : null);
    final ideas = apostas.where((a) => a != open).toList()..shuffle();
    return StakeView([?open, ...ideas.take(open == null ? 3 : 2), Rotulo.fiadoNada], again: open != null);
  }

  /// A mode was picked: the pair that has just played goes straight back, unless
  /// there is a step to be chosen first, or a leaf.
  void _picked(GameMode m) {
    if (_walking) return;
    _mode = m;
    _leaf = null;
    audio.prepare(m.name);
    _seated && (m != GameMode.house || _ledger.cellar == Cellar.door && (_whole == null || _green)) ? _sit() : _go(Place.seats);
  }

  /// The calendar is on the wall with a seal on it: the poster of the house says how long for.
  void _toPoster() => _go(Place.modes, then: () => _mode = GameMode.house).ignore();

  /// To the blank sheet that the table has just mentioned: the page of these two is in front, and
  /// once they have seen where the drawer is it comes out on its own.
  Future<void> _toPaper() async {
    if (_walking) return;
    await _go(Place.ledger, then: () => WidgetsBinding.instance.addPostFrameCallback((_) => _book.currentState?.turnTo(_names)));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    _book.currentState?.pull();
  }

  /// Off the wall, and to where they tear it.
  void _toLeaf({bool seated = false}) => _go(Place.seats, then: () {
    _seated = seated;
    _mode = GameMode.house;
    _leaf = _whole;
  }).ignore();

  void _matchOver(Director d) {
    _ledger.record(d.match, d.names, bestReaction: d.bestReaction, stake: d.worth);
    // Whoever has just won goes on down, and whoever has not stays where they are. A leaf
    // is another staircase: it leaves this one as it was.
    if (d.match.day != null) {
      _leaf = null;
    } else if (d.match.mode == GameMode.house) {
      _depth = d.match.houseBill.won ? d.match.depth.next ?? d.match.depth : d.match.depth;
    }
    _letterArt();
  }

  void _leaveTable(After after, Director d) {
    if (after == After.leaf) return _toLeaf(seated: true);
    if (after != After.change) return _go(Place.title, then: _getUp).ignore();
    final together = d.match.mode == GameMode.house, loser = 1 - d.match.matchWinner;
    _go(Place.modes, then: () {
      _seated = true;
      _chooser = together ? null : loser;
      _chooserAbove = !together && d.sideOf(loser) == 1;
    });
  }

  void _shuffleNames() {
    final other = duplas.where((p) => p.$1 != _names[0]).toList();
    final p = other[Random().nextInt(other.length)];
    _rename([p.$1, p.$2]);
  }

  /// Other people sit down. How far the last two got in the cellar says nothing of
  /// them, but a step that they pointed at themselves stays.
  void _rename(List<String> names) => _set(() {
    _names = names;
    if (_seated) _depth = null;
  });

  @override
  void didHaveMemoryPressure() => Bakery.spare();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // While hidden there are no frames at all: from outside it looks frozen.
    debugPrint('CHUMBO ${state.name}');
    audio.suspend(state != AppLifecycleState.resumed);
    if (_assets == null) return;
    if (state == AppLifecycleState.resumed) {
      _later();
      _lookForNail();
    } else if (state == AppLifecycleState.hidden) {
      _toWall();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    keeper.watching = false;
    _glass.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- building

  /// The room is as light as people want the table.
  BackdropMood get _mood => _ledger.morning
      ? (_place == Place.title ? BackdropMood.morning : BackdropMood.morningReading)
      : BackdropMood.lerp(_place == Place.title ? BackdropMood.menu : BackdropMood.reading, _day, _options.light / Ledger.brightest);
  static const _day = BackdropMood(lamp: 1.15, near: .8, far: .85, dim: 1.1);

  Widget _page(GameAssets a) => switch (_place) {
    Place.title => TitleScreen(
      logo: a.has('logo') ? a.image('logo') : null,
      pending: _opening.texto,
      ofLeaf: const [Fala.aberturaFolha, Fala.aberturaAmanha, Fala.aberturaLacre].contains(_opening.fala),
      onPaper: _opening.fala == Fala.aberturaPapel ? _toPaper : null,
      letter: _ledger.due != null || _ours != null,
      owners: _ledger.owners,
      // Whoever has only been to look at the poster of the house has chosen nothing.
      onPlay: () => _go(Place.modes, then: () => _mode == GameMode.house && !_ledger.gifts.contains(Gift.house) ? _mode = _ledger.lastMode ?? GameMode.classic : null),
      onHowTo: () => _go(Place.howTo),
      onOptions: () => _go(Place.options),
      onLedger: () => _go(Place.ledger),
      leaf: _hanging ?? (_sealed == null ? null : _today),
      torn: _torn,
      leafIn: _sealed,
      onLeaf: _sealed == null ? _toLeaf : _toPoster,
      leafArt: a.leaf,
    ),
    Place.modes => Flipped(
      on: _chooser != null && _chooserAbove,
      child: ModeScreen(
        selected: _mode,
        onSelect: (m) => _set(() => _mode = m),
        onConfirm: _picked,
        onBack: _back,
        house: _ledger.gifts.contains(Gift.house),
        houseIn: _sealed,
        lawful: _ledger.gifts.contains(Gift.lawful) ? _options.lawful : null,
        onLawful: (on) => _setOptions(_options.copyWith(lawful: on)),
        chooser: _chooser == null ? null : Rotulo.escolhe(_names[_chooser!]),
      ),
    ),
    Place.seats => SeatsScreen(
      names: _names,
      mode: _mode,
      rules: _mode.texto.primeiraVez,
      stakes: _ledger.gifts.contains(Gift.tab) ? _ledger[Option.stakes] : null,
      onStakes: (on) => _set(() => _ledger[Option.stakes] = on),
      onName: (p, n) => _rename([for (final (i, was) in _names.indexed) i == p ? n : was]),
      depth: stepFor(_ledger, _names, _depth),
      cellar: _ledger.cellar,
      onDepth: (c) => _set(() {
        _depth = c;
        _leaf = null;
      }),
      leaf: _mat ? null : _hanging,
      torn: _ledger.torn(_names, _today),
      leafChosen: _leaf != null,
      onLeaf: (on) => _set(() => _leaf = on ? _today : null),
      leafArt: a.leaf,
      onHang: _nail ? _hang : null,
      // A leaf goes down steps that no key of theirs has opened yet.
      well: (chosen, onTouch) => WellView(assets: a, open: _leaf != null && _ledger.torn(_names, _leaf!) == null ? Cellar.bottom : _ledger.cellar, chosen: chosen, onChoose: onTouch, daylight: _options.light / Ledger.brightest),
      onShuffle: _shuffleNames,
      onStart: _sit,
      onBack: _back,
    ),
    Place.howTo => HowToScreen(onBack: _back, sprite: (i) => a.image('item_${i.name}'), gifts: _ledger.gifts),
    Place.options => OptionsScreen(
      value: _options,
      onChanged: _setOptions,
      onBack: _back,
      proof: TableProof(assets: a, daylight: _options.light / Ledger.brightest),
      drawer: _ledger.opened < Gift.values.length,
      onResetHints: () {
        _ledger.hints.clear();
        _ledger.save();
      },
    ),
    Place.ledger => LedgerScreen(
      key: _book,
      ledger: _ledger,
      today: _today,
      leafArt: a.leaf,
      tapToPay: _options.tapToArm,
      picture: (g) => switch (g) {
        Gift.vest => a.image('item_vest'),
        Gift.watch => a.image('item_watch'),
        _ => null,
      },
      onBack: _back,
      onChanged: () => setState(() {}),
      onRematch: (a, b) {
        _names = [a, b];
        _mode = _ledger.page(a, b)?.last?.mode ?? _mode;
        _go(Place.seats);
      },
      capsule: a.has('shell_live_spent') ? a.image('shell_live_spent') : null,
      tack: a.image('tack'),
      flame: (flare) => HouseCandle(assets: a, flare: flare),
      onStock: () => _go(Place.stock),
    ),
    Place.stock => StockScreen(assets: a, ledger: _ledger, wood: _wood, onBack: _back),
    Place.table => _game(a),
  };

  Widget _game(GameAssets a) {
    final o = _options, demo = widget.entry.startsWith('demo');
    return GameScreen(
      key: _table,
      glass: _glass,
      assets: a,
      audio: audio,
      haptics: haptics,
      mode: _mode,
      names: _names,
      setup: TableSetup(
        sideBySide: false,
        alwaysCount: o.alwaysCount,
        byLuck: o.byLuck,
        tapToArm: o.tapToArm,
        voiceOn: o.voice,
        leftHanded: o.leftHanded,
      ),
      hints: _testing ? null : _ledger.hints,
      onHint: _ledger.save,
      lesson: !_testing && _ledger.matches == 0,
      tally: (mode) => tallyOf(_ledger, _names, mode),
      capsule: trophyFor(_ledger, _names),
      streak: () => switch (_ledger.page(_names[0], _names[1])) {
        final p? => (run: p.streak, broken: p.broken),
        null => null,
      },
      gifts: () => _ledger.gifts,
      letter: () => _ledger.due,
      ours: () => _ours,
      midway: () => _midway,
      onLetter: _letterRead,
      depth: stepFor(_ledger, _names, _depth),
      descent: () => _ledger.descended,
      leaf: _leaf,
      onTear: _tear,
      // The house reminds them of its leaf. The other tables only say when it is theirs.
      hangs: (together) => switch ((together ? _whole : null, _sealed)) {
        (final day?, _) => (day: day, wait: null),
        (_, final n?) => (day: _today, wait: n),
        _ => null,
      },
      days: () => _ledger.page(_names[0], _names[1])?.run(_today),
      onShare: _share,
      treats: () => !o.byLuck && _ledger.treats,
      onTreat: (right) => _ledger.treat = right,
      daylight: o.light / Ledger.brightest,
      plate: () => _plate,
      plated: _plated,
      lawful: o.lawful && _ledger.gifts.contains(Gift.lawful),
      stakes: _stakes,
      owed: () => _ledger.owed,
      ledger: _ledger,
      onOver: _matchOver,
      onExit: _leaveTable,
      tools: _tools,
      shake: o.shake,
      flashes: o.flashes,
      lite: keeper.power.value == Power.light,
      demo: demo,
      brink: _testing && _asked('brink') ? [for (final d in (RegExp(r'\+brink(\d\d)').firstMatch(widget.entry)?[1] ?? '11').split('')) int.parse(d)] : null,
      dawn: _testing && _asked('dawn'),
      seed: _testing ? int.parse(RegExp(r'\+seed(\d+)').firstMatch(widget.entry)?[1] ?? '7') : null,
      tray: [
        if (_testing)
          for (final name in widget.entry.split('~').first.split('+').skip(1).expand((s) => s.split(',')))
            ?Item.values.asNameMap()[name],
      ],
      skip: widget.entry.endsWith('~end') ? double.infinity : double.tryParse(widget.entry.split('~').last) ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _assets;
    return Curtain(
      key: _curtain,
      progress: !_warm
          ? _loaded
          : _baking != null
          ? _laid
          : null,
      child: a == null
          ? const SizedBox.expand()
          : Stack(
              fit: StackFit.expand,
              children: [
                if (!_warm) Warmup(assets: a, onDone: _ready),
                if (_warm && _place != Place.table) Backdrop(assets: a, mood: _mood),
                if (_baking case final b?)
                  Prebake(
                    // One of the letters takes them to the house, whatever they had chosen.
                    mode: _ledger.due == Gift.house ? GameMode.house : _mode,
                    names: _names,
                    tools: _tools,
                    count: _options.alwaysCount,
                    leftHanded: _options.leftHanded,
                    plate: _plate ?? (_mode == GameMode.house || _ledger.due == Gift.house || _treat ? Rotulo.osDoisOuNinguem : null),
                    depth: stepFor(_ledger, _names, _depth),
                    letters: _ledger.opened < Gift.values.length,
                    leaf: _mode == GameMode.house ? _leaf : null,
                    leafArt: a.leaf,
                    treat: _treat,
                    hanging: _ahead,
                    onProgress: (t) => setState(() => _laid = t),
                    onDone: b.complete,
                  )
                else if (_warm)
                  KeyedSubtree(key: ValueKey(_place), child: _page(a)),
              ],
            ),
    );
  }
}
