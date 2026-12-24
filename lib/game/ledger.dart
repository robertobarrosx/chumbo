/// What stays between matches (`docs/MODOS.md`, section 5): a page for every
/// pair, who holds the capsule, who may still claim a rematch, and the choices
/// made on this device.
///
/// Pure Dart; `ledger_prefs.dart` has the storage of the device. Whatever
/// cannot be read is dropped field by field, so a damaged save never stops the
/// game nor takes the healthy pages with it.
library;

import 'dart:convert';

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
  lefty1(false);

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

  /// Null only when a damaged save lost it.
  LastMatch? last;

  Page._(this.people, {this._holder = 0, this._owed = false, this.streak = 0, this.last});

  /// Who won the last match: the capsule is on their side, with a notch for
  /// every other match of the [streak].
  String get holder => people[_holder].name;

  /// Who lost the last match and still has a rematch to claim, or null.
  String? get pending => _owed ? people[1 - _holder].name : null;

  /// The side of [name], which must be one of the pair.
  Account operator [](String name) => people.firstWhere((a) => _key(a.name) == _key(name));

  /// Matches won by [name], in total or in one [mode].
  int wins(String name, [GameMode? mode]) => mode == null ? this[name].wins : this[name].winsByMode[mode] ?? 0;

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
    final winner = seats[s.winner], again = streak > 0 && identical(winner, people[_holder]);
    broken = again ? 0 : streak;
    streak = again ? streak + 1 : 1;
    if (streak > winner.bestStreak) winner.bestStreak = streak;
    winner.winsByMode.update(s.mode, (n) => n + 1, ifAbsent: () => 1);
    _holder = people.indexOf(winner);
    _owed = true;
    last = (mode: s.mode, blow: s.blow, at: at);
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
      last: mode == null || blow == null || at == null ? null : (mode: mode, blow: blow, at: at),
    );
  }

  Map<String, Object?> toJson() => {
    'people': [for (final a in people) a.toJson()],
    'holder': _holder,
    'streak': streak,
    'owed': _owed,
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
      ..hints.addAll(_list(json['hints']).whereType<String>());
    final names = _list(json['names']);
    if (names case [final String a, final String b]) l.names = [a, b];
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
  Page? record(Match m, List<String> names, {List<int?> bestReaction = const [null, null], DateTime? at}) {
    assert(m.matchOver);
    final guest = guests(names[0], names[1]);
    matches++;
    lastMode = m.mode;
    this.names = guest ? const ['', ''] : [for (final n in names) n.trim()];
    Page? page;
    if (!guest) {
      page = this.page(names[0], names[1]) ?? Page._([for (final n in names) Account(n)]);
      page._add(m.summary(), names, bestReaction, at ?? DateTime.now());
      _pages
        ..remove(page)
        ..insert(0, page);
    }
    save();
    return page;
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
