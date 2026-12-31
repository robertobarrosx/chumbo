/// What stays between matches (`docs/MODOS.md`, section 5): a page for every
/// pair, who holds the capsule, who may still claim a rematch, what is owed, the
/// letters already opened (`docs/CARTAS.md`) and the choices made on this device.
///
/// Pure Dart; `ledger_prefs.dart` has the storage of the device. Whatever
/// cannot be read is dropped field by field, so a damaged save never stops the
/// game nor takes the healthy pages with it.
library;

import 'dart:convert';
import 'dart:math' show max, min;

import 'letters.dart';
import 'rules.dart';

/// Where the ledger lives: one text, read once and always rewritten whole.
abstract interface class LedgerStore {
  Future<String?> read();
  Future<void> write(String text);
}

/// Forgets everything when the app closes.
class MemoryStore implements LedgerStore {
  String? text;
  MemoryStore([this.text]);

  @override
  Future<String?> read() async => text;
  @override
  Future<void> write(String text) async => this.text = text;
}

/// Switches of the device, with the position each one starts in.
enum Option {
  sound(true),
  music(true),
  vibration(true),

  /// Lines of the Table.
  voice(true),
  shake(true),
  flashes(true),
  bigText(false),

  /// The first tap aims and the second fires, instead of holding.
  tapToShoot(false),

  /// The count of the load stays in sight.
  alwaysCount(false),

  /// Luck decides who opens, instead of the quick draw.
  luck(false),

  /// Both people on the same side of the phone, instead of face to face.
  sideBySide(false),

  /// Seat 0 or 1 peeks with the left hand.
  lefty0(false),
  lefty1(false),

  /// Every [Gift] at once, without waiting for its letter.
  openDrawer(false),

  /// With [Gift.lawful]: a law with every load of the plain tables.
  lawful(false),

  /// With [Gift.tab]: people agree on what a match is worth when they sit down.
  stakes(false);

  final bool initial;
  const Option(this.initial);
}

/// One person's side of a [Page].
class Account {
  /// As typed the last time.
  String name;
  final Map<GameMode, int> winsByMode;

  /// Most matches won in a row against this rival.
  int bestStreak;

  /// Fastest quick draw, in milliseconds.
  int? fastestDraw;

  /// `bluff`: lies told, and lies the rival paid for.
  int lies, stuckLies;

  Account(
    this.name, {
    Map<GameMode, int>? winsByMode,
    this.bestStreak = 0,
    this.fastestDraw,
    this.lies = 0,
    this.stuckLies = 0,
  }) : winsByMode = winsByMode ?? {};

  int get wins => winsByMode.values.fold(0, (a, b) => a + b);

  static Account? _read(Object? j) {
    if (j is! Map || j['name'] is! String) return null;
    final wins = j['wins'], draw = _count(j['draw']);
    return Account(
      j['name'] as String,
      winsByMode: {
        if (wins is Map)
          for (final m in GameMode.values)
            if (_count(wins[m.name]) case final n when n > 0) m: n,
      },
      bestStreak: _count(j['best']),
      fastestDraw: draw > 0 ? draw : null,
      lies: _count(j['lies']),
      stuckLies: _count(j['stuck']),
    );
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'wins': {for (final MapEntry(:key, :value) in winsByMode.entries) key.name: value},
    'best': bestStreak,
    'draw': ?fastestDraw,
    'lies': lies,
    'stuck': stuckLies,
  };
}

/// Something one side of a [Page] owes the other, outside the game.
class Debt {
  final String what;

  /// How many times it counts.
  int times;

  /// When a match last moved it.
  DateTime at;
  final int _debtor;

  Debt._(this.what, this._debtor, this.at, {this.times = 1});

  static Debt? _read(Object? j) {
    if (j is! Map) return null;
    final what = j['what'], times = _count(j['times']), at = DateTime.tryParse('${j['at']}');
    if (what is! String || what.trim().isEmpty || times == 0 || at == null) return null;
    return Debt._(what.trim(), j['who'] == 1 ? 1 : 0, at, times: times);
  }

  Map<String, Object?> toJson() => {'who': _debtor, 'what': what, 'times': times, 'at': at.toIso8601String()};
}

/// What the match just recorded did to what it was worth, by seat: [times] is 1
/// for a new debt, more when who owed lost again, and 0 when they won it away.
typedef Owed = ({int who, String what, int times});

/// A nickname that somebody won for the first time at this table: a brass tack in
/// the stock of the gun, for good.
class Tack {
  /// The nickname, and what it was for that night.
  final String name, why;

  /// Who won it, as typed: one person, or both of the pair. Empty for guests.
  final List<String> who;
  final DateTime at;
  const Tack(this.name, this.why, this.who, this.at);

  static Tack? _read(Object? j) {
    if (j is! Map) return null;
    final name = j['name'], why = j['why'], at = DateTime.tryParse('${j['at']}');
    if (name is! String || name.trim().isEmpty || at == null) return null;
    return Tack(name, why is String ? why : '', [..._list(j['who']).whereType<String>()], at);
  }

  Map<String, Object?> toJson() => {'name': name, 'why': why, if (who.isNotEmpty) 'who': who, 'at': at.toIso8601String()};
}

/// The eighth letter, which the house does not write: one line from each of a pair to the
/// other, sealed on one night and given back on another, when both have forgotten it.
class Own {
  /// Letters of the longest line, and matches of these two before it comes back.
  static const longest = 90, matches = 9;

  /// Nor does it come back on the night it was written, however much they play.
  static const _rest = Duration(hours: 12);

  /// What each of [Page.people] wrote, for the other to read.
  final List<String> _lines;

  /// When it was sealed, and when they read it.
  final DateTime at;
  DateTime? get read => _read;
  DateTime? _read;

  /// Matches to go: at 0 it waits for the next one to begin.
  int get wait => _wait;
  int _wait;

  Own._(this._lines, this.at, this._wait, [this._read]);

  bool _ripe(DateTime now) => _wait == 0 && now.difference(at).abs() >= _rest;

  /// What is left of [typed] on paper: one line, with no more air than there is ink. Whoever
  /// types it is stopped at [longest], as people count letters. For a phone one picture may be
  /// a dozen of them: here nobody is cut short, only what cannot have been typed.
  static String tidy(String typed) {
    final line = typed.trim().replaceAll(RegExp(r'\s+'), ' ');
    return line.runes.length <= longest * 12 ? line : String.fromCharCodes(line.runes.take(longest)).trimRight();
  }

  static Own? _from(Object? j) {
    if (j is! Map) return null;
    final lines = [for (final l in _list(j['lines'])) l is String ? tidy(l) : ''], at = DateTime.tryParse('${j['at']}');
    if (lines.length != 2 || lines.any((l) => l.isEmpty) || at == null) return null;
    return Own._(lines, at, min(_count(j['wait']), matches), DateTime.tryParse('${j['read']}'));
  }

  Map<String, Object?> toJson() => {
    'lines': _lines,
    'at': at.toIso8601String(),
    if (_wait > 0) 'wait': _wait,
    'read': ?_read?.toIso8601String(),
  };
}

/// How the last match of a pair ended.
typedef LastMatch = ({GameMode mode, FinalBlow blow, DateTime at});

/// The bill between two people. It does not matter who sits where.
class Page {
  /// Both sides, in the order they sat the first time.
  final List<Account> people;
  int _holder;
  bool _owed;

  /// Matches [holder] won in a row, counting the last one.
  int streak;

  /// How long the streak ended by the last [Ledger.record] was, or 0. Three or
  /// more is a drought worth a line. Not saved.
  int broken = 0;

  /// Null when these two have only torn a leaf and left, or when a damaged save lost it.
  LastMatch? last;

  /// What is still owed, newest first.
  final List<Debt> debts;

  /// `house`: matches these two won and lost together, times the house asked who
  /// steps in front, and times the right person did, alone.
  int houseWon, houseLost, asked, inTune;

  /// The deepest step of the cellar these two ever won at, or null.
  Cellar? houseBest;

  /// Leaves of the calendar these two tore together, newest first.
  List<DayMark> get days => List.unmodifiable(_days);
  final List<DayMark> _days;

  /// A year of them, and a bit: nobody turns back further than that.
  static const _mostDays = 400;

  /// The letter these two have sealed and not read yet, or null.
  Own? get own => _own;
  Own? _own;

  /// Those they have read, newest first.
  List<Own> get kept => List.unmodifiable(_kept);
  final List<Own> _kept;

  Page._(
    this.people, {
    this._holder = 0,
    this._owed = false,
    this.streak = 0,
    this.last,
    List<Debt>? debts,
    this.houseWon = 0,
    this.houseLost = 0,
    this.asked = 0,
    this.inTune = 0,
    this.houseBest,
    List<DayMark>? days,
    this._own,
    List<Own>? kept,
  }) : debts = debts ?? [],
       _days = days ?? [],
       _kept = kept ?? [];

  /// Who won the last match: the capsule is on their side, with a notch for
  /// every other match of the [streak].
  String get holder => people[_holder].name;

  /// Who lost the last match and still has a rematch to claim, or null.
  String? get pending => _owed ? people[1 - _holder].name : null;

  /// Who owes [debt], and who strikes it out once it is paid.
  String debtor(Debt debt) => people[debt._debtor].name;
  String creditor(Debt debt) => people[1 - debt._debtor].name;

  /// The side of [name], which must be one of the pair.
  Account operator [](String name) => people.firstWhere((a) => _key(a.name) == _key(name));

  /// What [name] wrote on [letter], for the other one to read.
  String wrote(Own letter, String name) => letter._lines[people.indexOf(this[name])];

  /// Matches these two have finished, whoever they were against.
  int get played => people[0].wins + people[1].wins + houseWon + houseLost + _days.length;

  /// Matches won by [name], in total or in one [mode].
  int wins(String name, [GameMode? mode]) => mode == null ? this[name].wins : this[name].winsByMode[mode] ?? 0;

  /// What they did on [day], or null.
  DayMark? on(Day day) => _days.where((m) => m.day == day).firstOrNull;

  /// Days in a row they have torn a leaf, up to [today]. One that is still there today
  /// does not break it, and neither do days to come: somebody had set the clock ahead.
  int run(Day today) {
    final last = today.number;
    var n = 0, due = last;
    for (final mark in _days) {
      final day = mark.day.number;
      if (day > last) continue;
      if (n == 0 && day == last - 1) due = day;
      if (day != due) break;
      n++;
      due--;
    }
    return n;
  }

  void _mark(DayMark mark) {
    _days.removeWhere((m) => m.day == mark.day);
    // The oldest one makes room, and never the one being written: the clock may have been
    // set back, and this leaf was torn all the same.
    if (_days.length >= _mostDays) _days.removeRange(_mostDays - 1, _days.length);
    final at = _days.indexWhere((m) => m.day.compareTo(mark.day) < 0);
    _days.insert(at < 0 ? _days.length : at, mark);
  }

  bool _is(String a, String b) => _pair(people[0].name, people[1].name) == _pair(a, b);

  void _add(MatchSummary s, List<String> names, List<int?> draws, DateTime at) {
    final seats = [for (final n in names) this[n]];
    for (final (p, a) in seats.indexed) {
      a
        ..name = names[p].trim()
        ..lies += s.lies[p]
        ..stuckLies += s.stuckLies[p];
      final ms = draws[p] ?? 0, best = a.fastestDraw;
      if (ms > 0 && (best == null || ms < best)) a.fastestDraw = ms;
    }
    last = (mode: s.mode, blow: s.blow, at: at);
    if (_own case final it? when it._wait > 0) it._wait--;
    // Side by side against the house nobody beats anybody: the capsule, the
    // streak and the rematch wait for the next duel.
    if (s.house case final bill?) {
      asked += bill.asked;
      inTune += bill.inTune;
      // A leaf is as far as one gets, and next to nobody gets to the end of it.
      if (s.leaf case final leaf?) return _mark(leaf);
      bill.won ? houseWon++ : houseLost++;
      if (bill.won && bill.depth.index > (houseBest?.index ?? -1)) houseBest = bill.depth;
      return;
    }
    final winner = seats[s.winner], again = streak > 0 && identical(winner, people[_holder]);
    broken = again ? 0 : streak;
    streak = again ? streak + 1 : 1;
    if (streak > winner.bestStreak) winner.bestStreak = streak;
    winner.winsByMode.update(s.mode, (n) => n + 1, ifAbsent: () => 1);
    _holder = people.indexOf(winner);
    _owed = true;
  }

  /// The match was worth [what] and [loser] lost it. The same thing already
  /// owed makes it double or nothing; anything else is left as it was. Returns
  /// how many times it is owed now.
  int _stake(String what, String loser, DateTime at) {
    final who = people.indexOf(this[loser]), open = debts.where((d) => _key(d.what) == _key(what)).firstOrNull;
    debts.remove(open);
    if (open != null && open._debtor != who) return 0;
    final debt = Debt._(open?.what ?? what.trim(), who, at, times: (open?.times ?? 0) + 1);
    debts.insert(0, debt);
    return debt.times;
  }

  static Page? _read(Object? j) {
    if (j is! Map) return null;
    final people = [for (final p in _list(j['people'])) ?Account._read(p)];
    if (people.length != 2 || Ledger.guests(people[0].name, people[1].name)) return null;
    final mode = _named(GameMode.values, j['mode']), blow = _named(FinalBlow.values, j['blow']);
    final at = DateTime.tryParse('${j['at']}');
    return Page._(
      people,
      holder: j['holder'] == 1 ? 1 : 0,
      owed: j['owed'] == true,
      streak: _count(j['streak']),
      debts: [for (final d in _list(j['debts'])) ?Debt._read(d)],
      houseWon: _count(j['houseWon']),
      houseLost: _count(j['houseLost']),
      asked: _count(j['asked']),
      inTune: min(_count(j['inTune']), _count(j['asked'])),
      // Before there was a cellar, whoever beat the house did it at the door.
      houseBest: _named(Cellar.values, j['houseBest']) ?? (_count(j['houseWon']) > 0 ? Cellar.door : null),
      days: _readDays(j['days']),
      own: Own._from(j['own']),
      kept: [for (final it in _list(j['kept'])) ?Own._from(it)],
      last: mode == null || blow == null || at == null ? null : (mode: mode, blow: blow, at: at),
    );
  }

  static List<DayMark> _readDays(Object? j) {
    final seen = <Day>{};
    return [
      for (final it in _list(j))
        if (DayMark.read(it) case final m? when seen.add(m.day)) m,
    ]..sort((a, b) => b.day.compareTo(a.day));
  }

  Map<String, Object?> toJson() => {
    'people': [for (final a in people) a.toJson()],
    'holder': _holder,
    'streak': streak,
    'owed': _owed,
    if (debts.isNotEmpty) 'debts': [for (final d in debts) d.toJson()],
    if (_days.isNotEmpty) 'days': [for (final m in _days) m.toJson()],
    'own': ?_own?.toJson(),
    if (_kept.isNotEmpty) 'kept': [for (final it in _kept) it.toJson()],
    if (houseWon + houseLost > 0 || asked > 0) ...{
      'houseWon': houseWon,
      'houseLost': houseLost,
      'asked': asked,
      'inTune': inTune,
      'houseBest': ?houseBest?.name,
    },
    if (last case final l?) ...{'mode': l.mode.name, 'blow': l.blow.name, 'at': l.at.toIso8601String()},
  };
}

/// The ledger of the house.
class Ledger {
  /// Format of the save. Raise it, and convert in [Ledger.fromJson], if a field
  /// ever changes its meaning; a new field needs neither.
  static const version = 1;

  final LedgerStore? _store;
  final List<Page> _pages = [];
  final Map<Option, bool> _options = {};

  /// Matches finished on this device, guests included. At 0, the next one is
  /// the first ever.
  int matches = 0;
  GameMode? lastMode;

  /// Names typed the last time, by seat. Blank for guests.
  List<String> names = const ['', ''];

  /// Names of the hints already shown.
  final Set<String> hints = {};

  /// Letters already opened, and [matches] when the last one was.
  int get opened => _opened;
  int _opened = 0, _openedAt = 0;

  /// Times the table has mentioned that there is paper in the drawer, and [matches] when it
  /// last did.
  int _told = 0, _toldAt = 0;
  static const _mostTold = 3;

  /// The deepest step of the cellar that is open on this device.
  Cellar get cellar => _cellar;
  Cellar _cellar = Cellar.door;

  /// The step the last [record] opened, or null. Not saved.
  Cellar? descended;

  /// Somebody has won at the bottom.
  bool get bottomed => _bottomed;
  bool _bottomed = false;

  /// How much brighter than a bar at night the table is, 0 to [brightest], for
  /// who plays by day.
  int get light => _light;
  int _light = 0;
  static const brightest = 3;
  set light(int n) {
    _light = n.clamp(0, brightest);
    save();
  }

  /// The house has had its one question answered, after a match at another table, and
  /// whether it was right. It asks once in the life of a device.
  bool get treated => _treat != null;
  bool? get treat => _treat;
  bool? _treat;
  set treat(bool? right) {
    _treat = right;
    save();
  }

  /// It is time for that question: the second match is over, or a later one, and nobody
  /// here has ever sat against the house.
  bool get treats => !treated && matches >= 2 && !gifts.contains(Gift.house) && lastMode != GameMode.house;

  /// The last match ended with the sun coming in, and it is still morning.
  bool get morning => _morning;
  bool _morning = false;

  /// What guests, who have no page, did with the last leaf they tore.
  DayMark? _guestDay;

  /// When the last of the seven was opened: it has no other date.
  DateTime? get night => _night;
  DateTime? _night;

  List<String>? _owners;

  /// The tacks on the stock of the gun, in the order they went in.
  List<Tack> get tacks => List.unmodifiable(_tacks);
  final List<Tack> _tacks = [];

  /// How many of them people have already seen go in. The others wait for the
  /// next match to begin.
  int get driven => _driven;
  int _driven = 0;

  /// What the last [record] left owing, guests included; null when nothing was
  /// at stake. Not saved. Guests have no page, so this is all that remembers a
  /// double or nothing between them: clear it when they get up.
  Owed? owed;

  Ledger([this._store]);

  /// Reads what [store] kept, or starts blank.
  static Future<Ledger> open(LedgerStore store) async {
    final String? text;
    try {
      text = await store.read();
    } catch (_) {
      // The storage failed, but may still hold a good ledger: play without it
      // rather than write a blank one over it.
      return Ledger();
    }
    Object? json;
    try {
      json = jsonDecode(text ?? '{}');
    } on FormatException {
      // Damaged beyond reading: a new ledger, not a crash.
    }
    return Ledger.fromJson(json is Map ? json : const {}, store);
  }

  factory Ledger.fromJson(Map<dynamic, dynamic> json, [LedgerStore? store]) {
    final l = Ledger(store);
    for (final j in _list(json['pages'])) {
      final p = Page._read(j);
      if (p != null && l.page(p.people[0].name, p.people[1].name) == null) l._pages.add(p);
    }
    l
      ..matches = _count(json['matches'])
      ..lastMode = _named(GameMode.values, json['mode'])
      ..hints.addAll(_list(json['hints']).whereType<String>())
      .._night = DateTime.tryParse('${json['night']}')
      .._opened = min(_count(json['opened']), Gift.values.length)
      .._openedAt = min(_count(json['openedAt']), l.matches)
      .._told = _count(json['told'])
      .._toldAt = min(_count(json['toldAt']), l.matches)
      .._cellar = _named(Cellar.values, json['cellar']) ?? Cellar.door
      .._bottomed = json['bottomed'] == true || l._pages.any((p) => p.houseBest == Cellar.bottom)
      .._light = min(_count(json['light']), brightest)
      .._treat = json['treat'] is bool ? json['treat'] as bool : null
      .._morning = json['morning'] == true
      .._guestDay = DayMark.read(json['guestDay']);
    // A step once won keeps the one below it open, whatever became of the field.
    for (final p in l._pages) {
      if (p.houseBest case final best? when best.index >= l._cellar.index) l._cellar = best.next ?? best;
    }
    for (final j in _list(json['tacks'])) {
      final t = Tack._read(j);
      if (t != null && !l.holds(t.name)) l._tacks.add(t);
    }
    l._driven = min(_count(json['driven']), l._tacks.length);
    final names = _list(json['names']);
    if (names case [final String a, final String b]) l.names = [a, b];
    if (_list(json['owners']) case [final String a, final String b] when !guests(a, b)) l._owners = [a, b];
    if (json['options'] case final Map<dynamic, dynamic> on) {
      for (final o in Option.values) {
        if (on[o.name] case final bool v) l._options[o] = v;
      }
    }
    return l;
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'pages': [for (final p in _pages) p.toJson()],
    'matches': matches,
    'mode': ?lastMode?.name,
    'names': names,
    'hints': [...hints],
    if (_opened > 0) ...{'opened': _opened, 'openedAt': _openedAt},
    if (_told > 0) ...{'told': _told, 'toldAt': _toldAt},
    if (_tacks.isNotEmpty) ...{
      'tacks': [for (final t in _tacks) t.toJson()],
      'driven': _driven,
    },
    if (_cellar != Cellar.door) 'cellar': _cellar.name,
    if (_bottomed) 'bottomed': true,
    if (_light > 0) 'light': _light,
    'treat': ?_treat,
    if (_morning) 'morning': true,
    'guestDay': ?_guestDay?.toJson(),
    'night': ?_night?.toIso8601String(),
    'owners': ?_owners,
    'options': {for (final MapEntry(:key, :value) in _options.entries) key.name: value},
  };

  /// Writes everything down. The methods below do it on their own; call it
  /// after changing a public field or [hints].
  Future<void> save() async {
    try {
      await _store?.write(jsonEncode(toJson()));
    } catch (_) {
      // No room or no storage: the night goes on without a ledger.
    }
  }

  bool operator [](Option o) => _options[o] ?? o.initial;
  void operator []=(Option o, bool on) {
    _options[o] = on;
    save();
  }

  // ----------------------------------------------------------------- letters

  /// Matches to go before the next letter arrives: 0 while one waits, null once
  /// all seven are open. No match brings more than one, so whoever played before
  /// there were letters gets one per match until they catch up.
  int? get matchesToNext => _opened >= Gift.values.length ? null : matchesTo(Gift.values[_opened]);

  /// The same for the letter that brings [gift], when each of those before it is opened as
  /// soon as it may be. Null once it is open.
  int? matchesTo(Gift gift) {
    if (gift.index < _opened) return null;
    var at = _openedAt;
    for (final it in Gift.values.getRange(_opened, gift.index + 1)) {
      at = max(matches, max(it.after, at + 1));
    }
    return at - matches;
  }

  /// The letter that waits, sealed, for the next match to begin.
  Gift? get due => matchesToNext == 0 ? Gift.values[_opened] : null;

  /// The first letter, for a device where nobody has finished a match yet: it
  /// comes between the first two rounds, if there are two.
  Gift? get midway => matches == 0 && _opened == 0 ? Gift.values.first : null;

  /// Both people have read the letter that was [due], or came [midway]. Without
  /// one, it does nothing.
  void openLetter([DateTime? at]) {
    if ((due ?? midway) == null) return;
    _opened++;
    _openedAt = matches;
    if (_opened == Gift.values.length) _night = at ?? DateTime.now();
    save();
  }

  /// What a `Match` may use: what came in the letters opened so far or, with
  /// [Option.openDrawer], everything.
  Set<Gift> get gifts => {...Gift.values.take(this[Option.openDrawer] ? Gift.values.length : _opened)};

  /// Whether there is a blank sheet in the drawer for these two: they have a page, have
  /// opened a letter at this table, and none of their own is on its way.
  bool writes(List<String> names) {
    final it = page(names[0], names[1]);
    return _opened > 0 && it != null && it._own == null;
  }

  /// The table mentions that sheet to a pair that comes here often and has never written: once,
  /// and again some matches later, for as long as nobody has reached for it.
  bool mentionsPaper(List<String> names) {
    final it = page(names[0], names[1]);
    return _told < _mostTold && (_told == 0 || matches >= _toldAt + 2) && it != null && it.played >= 5 && it._kept.isEmpty && writes(names);
  }

  void paperMentioned() {
    _told++;
    _toldAt = matches;
    save();
  }

  /// Somebody has reached for it: they know where it is.
  void paperFound() {
    if (_told >= _mostTold) return;
    _told = _mostTold;
    save();
  }

  /// Both have sealed what they wrote to each other: [lines] goes by seat, like [names].
  void write(List<String> names, List<String> lines, [DateTime? at]) {
    final clean = [for (final l in lines) Own.tidy(l)], it = page(names[0], names[1]);
    if (it == null || !writes(names) || clean.any((l) => l.isEmpty)) return;
    it._own = Own._([for (final a in it.people) clean[_key(a.name) == _key(names[0]) ? 0 : 1]], at ?? DateTime.now(), Own.matches);
    save();
  }

  /// The one that waits for the next match of these two to begin. A letter of the house
  /// goes before it: no match brings two.
  Own? ownDue(List<String> names, [DateTime? now]) => due != null ? null : switch (page(names[0], names[1])?._own) {
    final it? when it._ripe(now ?? DateTime.now()) => it,
    _ => null,
  };

  /// Both have read what the other wrote: it goes back to the drawer, and stays.
  void ownRead(List<String> names, [DateTime? at]) {
    final it = page(names[0], names[1]);
    if (it?._own case final letter?) {
      it!
        .._own = null
        .._kept.insert(0, letter.._read = at ?? DateTime.now());
      save();
    }
  }

  /// The two names engraved on the ring, once the bar is theirs.
  List<String>? get owners => _owners;
  set owners(List<String>? two) {
    _owners = two == null ? null : [for (final n in two) n.trim()];
    save();
  }

  // ---------------------------------------------------------------- the leaf

  /// Whether there is a calendar on the wall: here the house plays. It starts at its door,
  /// and whoever knows that much may go as far down in a day as they are able to.
  bool get daily => gifts.contains(Gift.house);

  /// What these two, or whoever gives no name, did with the leaf of [day]. Null while it
  /// is still there to be torn.
  DayMark? torn(List<String> names, Day day) =>
      guests(names[0], names[1]) ? (_guestDay?.day == day ? _guestDay : null) : page(names[0], names[1])?.on(day);

  /// These two are as far as [mark] on their leaf. Written at each step, and before the
  /// first: a phone that is put away in the middle does not give the day back.
  void tear(List<String> names, DayMark mark) {
    _tear(names, mark);
    save();
  }

  void _tear(List<String> names, DayMark mark) {
    if (guests(names[0], names[1])) {
      _guestDay = mark;
      return;
    }
    var page = this.page(names[0], names[1]);
    if (page == null) _pages.insert(0, page = Page._([for (final n in names) Account(n.trim())]));
    page._mark(mark);
  }

  /// The next match begins, and it is night again.
  void dusk() {
    if (!_morning) return;
    _morning = false;
    save();
  }

  // ------------------------------------------------------------------- tacks

  bool holds(String nickname) => _tacks.any((t) => t.name == nickname);

  /// [who] left the table with [nickname]. True when nobody ever had here: there
  /// is a new tack.
  bool nail(String nickname, String why, {List<String> who = const [], DateTime? at}) {
    if (holds(nickname)) return false;
    _tacks.add(Tack(nickname, why, [for (final n in who) if (_key(n).isNotEmpty) n.trim()], at ?? DateTime.now()));
    save();
    return true;
  }

  /// People have seen every one of them go in.
  void drove() {
    if (_driven == _tacks.length) return;
    _driven = _tacks.length;
    save();
  }

  // ------------------------------------------------------------------- pages

  /// Whether these two leave no trace: a blank name (or "Visita") or the same
  /// name twice, which could not tell who won.
  static bool guests(String a, String b) => _key(a).isEmpty || _key(b).isEmpty || _key(a) == _key(b);

  /// The page of a pair, in any order. Null for guests and for a new pair.
  Page? page(String a, String b) => guests(a, b) ? null : _pages.where((p) => p._is(a, b)).firstOrNull;

  /// Pages, newest first.
  List<Page> get recent => List.unmodifiable(_pages);

  /// Writes a finished match down: call it once, after the last `finishRound`.
  ///
  /// [names] and [bestReaction] (fastest quick draw of each person, in
  /// milliseconds) go by seat. Returns the page, or null for guests.
  ///
  /// [stake] is what whoever loses will owe. While that same thing is still
  /// owed, by either of them, the match is double or nothing: who owes loses
  /// again and it counts once more, or wins and it is gone. A different [stake]
  /// leaves what is owed alone and opens its own line, and none moves nothing.
  /// Against the house nobody loses to anybody, so nothing is at stake. [owed]
  /// tells what came of it.
  Page? record(
    Match m,
    List<String> names, {
    List<int?> bestReaction = const [null, null],
    String? stake,
    DateTime? at,
  }) {
    // The one on the house belongs to the match before it, already written down.
    assert(m.matchOver && !m.treat);
    at ??= DateTime.now();
    final guest = guests(names[0], names[1]);
    final loser = 1 - m.matchWinner, before = owed;
    owed = null;
    descended = null;
    final leaf = m.mark, won = m.mode == GameMode.house && m.houseBill.won;
    _morning = won && m.depth == Cellar.bottom;
    if (won && leaf == null && m.depth == _cellar) {
      descended = _cellar.next;
      _cellar = _cellar.next ?? _cellar;
      if (descended == null) _bottomed = true;
    }
    matches++;
    lastMode = m.mode;
    this.names = guest ? const ['', ''] : [for (final n in names) n.trim()];
    Page? page;
    if (!guest) {
      page = this.page(names[0], names[1]) ?? Page._([for (final n in names) Account(n)]);
      page._add(m.summary(), names, bestReaction, at);
      _pages
        ..remove(page)
        ..insert(0, page);
    } else if (leaf != null) {
      _guestDay = leaf;
    }
    if (stake != null && stake.trim().isNotEmpty && m.mode != GameMode.house) {
      final int times;
      if (page != null) {
        times = page._stake(stake, names[loser], at);
      } else {
        final again = before != null && before.times > 0 && _key(before.what) == _key(stake);
        times = again ? (before.who == loser ? before.times + 1 : 0) : 1;
      }
      owed = (who: loser, what: stake.trim(), times: times);
    }
    save();
    return page;
  }

  /// Who is owed [debt] says that it was paid, once: when it counts for more,
  /// the rest stays.
  void settle(Page page, Debt debt) {
    if (--debt.times <= 0) page.debts.remove(debt);
    save();
  }

  /// The rematch was claimed, or given up for good.
  void clearPending(Page page) {
    page._owed = false;
    save();
  }

  /// Tears [page] out.
  void erase(Page page) {
    _pages.remove(page);
    save();
  }
}

/// The same person however the name was typed: "JOSÉ " and "Jose" share a page.
/// Empty for who did not give a name.
String _key(String name) {
  const marks = 'áàâãäéèêëíìîïóòôõöúùûüçñ', plain = 'aaaaaeeeeiiiiooooouuuucn';
  final clean = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ').split('').map((c) {
    final i = marks.indexOf(c);
    return i < 0 ? c : plain[i];
  }).join();
  return clean == 'visita' ? '' : clean;
}

String _pair(String a, String b) => ([_key(a), _key(b)]..sort()).join('\n');

List<dynamic> _list(Object? x) => x is List ? x : const [];

/// Nobody plays a billion matches: a number like that is junk too.
int _count(Object? x) => x is num && x > 0 && x < 1e9 ? x.toInt() : 0;
T? _named<T extends Enum>(List<T> all, Object? name) => all.asNameMap()[name];
