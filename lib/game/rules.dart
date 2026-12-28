/// Pure game rules: no Flutter imports, fully unit-testable.
///
/// `docs/MODOS.md` rules over this library; `docs/BALANCO.md` says how the
/// stage drives it and records every number that was tuned.
library;

import 'dart:math' show Random, max, min, sqrt;

import 'cellar.dart';
import 'day.dart';
import 'letters.dart';
import 'modes.dart';
import 'results.dart';
import 'stats.dart';

export 'cellar.dart';
export 'day.dart';
export 'modes.dart';
export 'results.dart';
export 'stats.dart';

part 'bluff.dart';
part 'house.dart';
part 'wager.dart';

/// What every mode shares: people, candles, trays and the gun.
abstract class _Board {
  final GameMode mode;

  /// Luck. What a leaf of the calendar brings has one of its own.
  Random get rng => _dice ?? _luck;
  final Random _luck;
  Dice? _dice;

  /// What the letters opened so far bring to this match. With none, it is dealt
  /// and drawn exactly like before there were letters.
  final Set<Gift> gifts;

  /// First match ever on this device: it opens with one live and two blanks.
  final bool lesson;

  /// Keep [log]. Simulators that branch by the million turn it off.
  final bool record;

  int round = 0;
  int turn = 0;
  int maxLives = 0;
  final wins = [0, 0];
  final lives = [0, 0];
  final items = [
    List<Item?>.filled(Match.slots, null),
    List<Item?>.filled(Match.slots, null),
  ];
  final List<Shell> chamber = [];

  /// The barrel was cut for the next shot. Lasts until that shot or a [Match.load].
  bool sawed = false;

  /// `garrafa`: where the gun stopped, until it fires.
  int? spun;

  /// Player wears cuffs and will miss the next turn.
  final cuffed = [false, false];

  /// Player just missed a turn, and cannot be cuffed until they play.
  final immune = [false, false];

  /// Player has a vest up, which takes the next shot at them.
  final vests = [false, false];

  /// `house`: blue flames still lit.
  int flames = 0;

  final shotsFired = [0, 0], selfBlanks = [0, 0], itemsUsed = [0, 0], damageDealt = [0, 0];

  /// Loads made in this round.
  int loads = 0;

  /// House rule of the current load.
  Law? law;
  MatchPhase phase = MatchPhase.idle;

  /// A coin inverted the current shell.
  bool flipped = false;

  /// Everything that happened, oldest first. See [MatchStats].
  final List<GameEvent> log = [];

  int? _lastLoser;
  FinalBlow _blow = FinalBlow.rival;

  /// Positions each person has peeked at, one bit each.
  final _seen = [0, 0];

  _Board(this.mode, {Random? rng, this.lesson = false, this.record = true, Set<Gift> gifts = const {}})
    : _luck = rng ?? Random(),
      gifts = {...gifts};

  RoundConfig get config => mode.rounds[min(round, mode.rounds.length - 1)];
  bool get roundOver => lives[0] <= 0 || lives[1] <= 0 || mode.flames > 0 && flames <= 0;

  /// Who won the round. In [GameMode.house], here and in [wins], 0 stands for
  /// both people and 1 for the house.
  int get roundWinner => (mode.flames > 0 ? flames <= 0 : lives[0] > 0) ? 0 : 1;
  bool get matchOver => wins[0] >= mode.winsNeeded || wins[1] >= mode.winsNeeded;
  int get matchWinner => wins[0] >= wins[1] ? 0 : 1;

  /// Who lost the last round, or null before that: they open the next one.
  int? get nextStarter => _lastLoser;

  /// Who lost the last round and trails the match: the house gives them pliers
  /// in the first load, if the round has items. When the last round is the one
  /// that decides, nobody trails and nobody gets a gift.
  int? get _trailing => switch (_lastLoser) {
    final p? when wins[p] < wins[Match.other(p)] => p,
    _ => null,
  };

  /// The small hours: every live shell takes two candles until the round ends.
  bool get late => mode.lateLoad > 0 && loads >= mode.lateLoad;

  /// The next live shell takes two candles. Reasons never add up.
  bool get doubled => sawed || late || law == Law.dobro;

  /// Whoever wins this round wins the match.
  bool get deciding => mode != GameMode.house && wins.every((w) => w == mode.winsNeeded - 1);

  /// The end is in sight: one more live shell and there may be no other. It
  /// takes both people down to what a shell costs, or one of them where a round
  /// that decides starts with so many candles that both hardly ever get there.
  bool get finale {
    if (!deciding || maxLives < 2 || roundOver) return false;
    final cost = late ? 2 : 1;
    return mode == GameMode.classic ? lives.any((n) => n <= cost) : lives.every((n) => n <= cost);
  }

  /// Sticks, rope or watch were used and wait to be settled, spoils included:
  /// until then nobody can shoot or use anything.
  bool get duel => switch (phase) {
    MatchPhase.sticks || MatchPhase.rope || MatchPhase.watch || MatchPhase.take => true,
    _ => false,
  };

  /// Seconds for the decision at hand; 0 when nothing is burning.
  int get fuseSeconds {
    if (phase != MatchPhase.idle) return phase.fuse;
    return mode.fuse.isEmpty || loads == 0 ? 0 : mode.fuse[min(loads, mode.fuse.length) - 1];
  }

  /// What [p] has seen and is still in the gun: position from 1, current shell.
  List<(int, Shell)> knownBy(int p) => [
    for (var i = 0; i < chamber.length; i++)
      if (_seen[p] >> i & 1 == 1) (i + 1, chamber[i]),
  ];

  /// Live shells left counted as they were loaded: what the whole table can
  /// know, since a coin ([flipped]) hides what it did to the current one.
  int get liveLeft {
    var n = 0;
    for (var i = 0; i < chamber.length; i++) {
      if ((chamber[i] == Shell.live) != (i == 0 && flipped)) n++;
    }
    return n;
  }

  /// Chance that the current shell is live for someone who only counted.
  double get odds {
    if (chamber.isEmpty) return 0;
    final p = liveLeft / chamber.length;
    return flipped ? 1 - p : p;
  }

  /// Tells how long the person on [turn] took to decide.
  void thought(Duration time) => _note(Deed.thought, turn, amount: time.inMilliseconds);

  /// Takes the current shell out of the gun.
  Shell _eject() {
    flipped = false;
    _seen[0] >>= 1;
    _seen[1] >>= 1;
    return chamber.removeAt(0);
  }

  /// Puts out up to [n] candles of [p]. The last one ends the round at once:
  /// the shells left are discarded and [how] is remembered.
  int _hurt(int p, int n, FinalBlow how) {
    final lost = min(n, lives[p]);
    lives[p] -= lost;
    if (lives[p] <= 0) {
      _blow = how;
      chamber.clear();
    }
    return lost;
  }

  /// Sends the current shell through the barrel at [target], whose vest, if one
  /// is up, takes it. Returns what it was and what it cost.
  ({Shell shell, int damage, Vest? vest}) _discharge(int target, FinalBlow how) {
    final strong = doubled, shell = _eject(), live = shell == Shell.live;
    final vest = !vests[target] ? null : (live ? Vest.held : Vest.fell);
    sawed = vests[target] = false;
    spun = null;
    return (shell: shell, damage: live && vest == null ? _hurt(target, strong ? 2 : 1, how) : 0, vest: vest);
  }

  void _note(
    Deed deed,
    int who, {
    int? target,
    Shell? shell,
    Item? item,
    int amount = 0,
    int? credit,
    double risk = 0,
    bool forced = false,
    bool lied = false,
    bool stuck = false,
    List<int>? fingers,
    Vest? vest,
  }) {
    if (!record) return;
    log.add(
      GameEvent(
        deed,
        who,
        round: round,
        lives0: lives[0],
        lives1: lives[1],
        target: target,
        shell: shell,
        item: item,
        amount: amount,
        credit: credit,
        risk: risk,
        forced: forced,
        lied: lied,
        stuck: stuck,
        fingers: fingers,
        vest: vest,
      ),
    );
  }

  /// Chance that the current shell ends the round for [p], as far as they know.
  double _risk(int p) {
    if (!record || vests[p] || lives[p] > (doubled ? 2 : 1)) return 0;
    return _seen[p] & 1 == 0 ? odds : (chamber.first == Shell.live ? 1 : 0);
  }
}

/// A match of any [GameMode].
///
/// People are 0 and 1 and never change index, even when a law makes them swap
/// sides. Every change the rules make on their own is in the returned result.
class Match extends _Board with _Bluff, _Wager, _House {
  static const slots = 8;

  /// Target of a shot at the flames, in [GameMode.house].
  static const house = 2;
  static int other(int p) => 1 - p;

  /// [gifts] is `Ledger.gifts`, and the others only matter to `house`: the step people
  /// sit at, the leaf they tore, which goes by all of them, or one question on the house.
  Match(super.mode, {super.rng, super.lesson, super.record, super.gifts, bool lawful = false, this._depth = Cellar.door, this.day, this.treat = false})
    : assert(mode == GameMode.house || day == null && !treat),
      _lawful = lawful && mode.plain;

  @override
  Cellar get depth => day == null ? _depth : Cellar.values[row];
  final Cellar _depth;

  @override
  final Day? day;
  @override
  final bool treat;

  bool _lawful;

  /// Every load brings a [Law]: always in [GameMode.chaos] and, for who turned
  /// the switch of `Gift.lawful`, in the plain tables.
  bool get lawful => mode.laws || _lawful;

  /// `saque`: a quick draw must decide who plays before anything else.
  bool drawPending = false;

  /// `silencio`: who has already told on the other person in this load.
  final accused = [false, false];

  final List<Law> _deck = [];

  /// The item and the laws of a letter opened at this table, until they come.
  Item? _newItem;
  final List<Law> _newLaws = [];

  /// Those laws, once they came: the first deck does not bring them again.
  final Set<Law> _taught = {};

  /// The first items of this match were dealt: see [_joinHands].
  bool _joined = false;

  /// Both people have just read a letter, before the first load of a round. Returns whether
  /// what it brings is already in this match: a new item goes to both trays with
  /// the first load, the new laws come with the first two, and the switch of
  /// `Gift.lawful` is on.
  bool receive(Gift gift) {
    assert(!matchOver && (loads == 0 || round > 0));
    gifts.add(gift);
    final here = reaches(gift);
    switch (gift) {
      case Gift.vest when here:
        _newItem = Item.vest;
      case Gift.watch when here:
        _newItem = Item.watch;
      case Gift.laws when here:
        _newLaws.addAll([Law.troco, Law.silencio]);
      case Gift.lawful:
        _lawful = here;
      case _:
    }
    return here;
  }

  /// What [receive] will say of [gift], before anybody has opened it.
  bool reaches(Gift gift) => switch (gift) {
    // A leaf brings the same to everybody, whatever they have just been given.
    Gift.vest => day == null && _hasPlace(Item.vest),
    Gift.watch => _hasPlace(Item.watch),
    Gift.laws => mode.laws || mode.plain,
    Gift.lawful => mode.plain,
    Gift.house => mode == GameMode.house,
    Gift.tab || Gift.owners => true,
  };

  void startRound({required int first}) {
    turn = first;
    maxLives = config.lives;
    for (var p = 0; p < 2; p++) {
      lives[p] = maxLives;
      items[p].fillRange(0, slots, null);
      cuffed[p] = immune[p] = vests[p] = accused[p] = false;
    }
    _startHouse(first);
    chamber.clear();
    sawed = flipped = drawPending = false;
    loads = 0;
    law = null;
    spun = null;
    phase = MatchPhase.idle;
    if (mode == GameMode.bluff) _startBluff(first);
    _note(Deed.round, first);
  }

  /// Closes the round. Returns the winner.
  int finishRound() {
    final w = roundWinner;
    _note(Deed.end, w);
    wins[w]++;
    round++;
    _lastLoser = other(w);
    return w;
  }

  /// What the match leaves behind. Call after the last [finishRound].
  MatchSummary summary() => MatchSummary(
    mode: mode,
    winner: matchWinner,
    rounds: round,
    wins: List.of(wins),
    blow: _blow,
    stats: MatchStats.of(log),
    house: mode == GameMode.house ? houseBill : null,
    leaf: mark,
  );

  // ---------------------------------------------------------------- loading

  /// Refills the empty gun. The turn never changes because of it.
  LoadInfo load() {
    _dice = day?.dice(DayLuck.load, depth, _loaded++);
    final info = _load();
    _dice = null;
    return info;
  }

  LoadInfo _load() {
    loads++;
    final mended = sawed;
    sawed = flipped = drawPending = false;
    accused.fillRange(0, 2, false);
    spun = null;
    _seen.fillRange(0, 2, 0);
    if (mode == GameMode.wager) return _newAuction();

    if (_newLaws.isNotEmpty) {
      _taught.add(law = _newLaws.removeAt(0));
    } else {
      law = lawful ? _drawLaw() : null;
    }
    if (law == Law.vira) _turnTables();
    final shown = _shells();
    chamber
      ..clear()
      ..addAll(shown);
    if (law != Law.decor) _dice == null ? chamber.shuffle(rng) : _dice!.mix(chamber);

    final gift = _newItem;
    _newItem = null;
    final dealt = [for (var p = 0; p < 2; p++) gift == null ? <Dealt>[] : _deal(p, 1, gift)];
    final consoled = loads == 1 && config.itemsPerLoad > 0 ? _trailing : null;
    final solace = consoled == null ? const <Dealt>[] : _deal(consoled, 1, Item.pliers);
    final ration = mode == GameMode.house ? _ration() : config.itemsPerLoad;
    for (var p = 0; p < 2; p++) {
      dealt[p].addAll(_deal(p, ration));
    }
    final tasted = loads == 2 && config.taste != null ? other(turn) : null;
    if (tasted != null) dealt[tasted].addAll(_deal(tasted, 1, config.taste));
    if (ration > 0 && mode.duos > 0 && !_joined) _joinHands(dealt, gift == null ? 0 : 1);
    if (consoled != null) dealt[consoled].addAll(solace);
    final relit = [0, 0];
    if (law == Law.fartura) {
      for (var p = 0; p < 2; p++) {
        relit[p] = min(1, maxLives - lives[p]);
        lives[p] += relit[p];
        dealt[p].addAll(_deal(p, 2));
      }
    }
    final freed = law == Law.saque ? _openDraw() : const <int>[];
    _note(Deed.load, turn, amount: shown.length);
    return LoadInfo(
      shown,
      dealt,
      law: law,
      hidden: untold,
      ordered: law == Law.decor,
      relit: relit,
      turned: law == Law.vira,
      mended: mended,
      lateStarted: late && loads == mode.lateLoad,
      consoled: consoled,
      tasted: tasted,
      freed: freed,
      draw: drawPending,
      gift: gift,
    );
  }

  /// Shells of a new load, live first unless the order is to be shown.
  List<Shell> _shells() {
    final opening = round == 0 && loads == 1;
    if (opening && lesson && day == null) return [Shell.live, Shell.blank, Shell.blank];
    final (lo, hi) = switch (law) {
      Law.garrafa => (3, 4),
      Law.decor => (6, 8),
      Law.saque => (3, 5),
      // The opening load is always short, so the first round teaches itself.
      _ => opening ? (3, 4) : mode.shells,
    };
    var total = lo + rng.nextInt(hi - lo + 1);
    // An odd load favours whoever is on the move, so half of them are evened.
    if (total.isOdd && rng.nextBool()) total += total < hi ? 1 : -1;
    var live = max(1, total ~/ 2);
    if (total >= 4 && rng.nextDouble() < .3) live += rng.nextBool() ? 1 : -1;
    // With the order known, an even count favours nobody.
    if (law == Law.decor) live = rng.nextBool() || !_spares(2) ? 2 : 4;
    live = live.clamp(1, total - 1);
    final all = [for (var i = 0; i < total; i++) i < live ? Shell.live : Shell.blank];
    return law == Law.decor ? (all..shuffle(rng)) : all;
  }

  /// Gives [n] items to [p], as many as fit: drawn, unless [what] says which.
  List<Dealt> _deal(int p, int n, [Item? what]) {
    final out = <Dealt>[];
    for (; n > 0; n--) {
      final slot = items[p].indexOf(null);
      if (slot < 0) break;
      final it = what ?? (day == null ? _drawItem(p) : _dayItem(p, n));
      items[p][slot] = it;
      out.add((slot, it));
    }
    return out;
  }

  /// The first items of a match bring sticks or a rope to one of the trays, at
  /// least: nobody should get up without having touched the same thing at once.
  /// When luck brought neither, one of them takes the place of an item drawn to
  /// either side, from the one at [from] on.
  void _joinHands(List<List<Dealt>> dealt, int from) {
    _joined = true;
    if (dealt.expand((d) => d).any((d) => d.$2 == Item.sticks || d.$2 == Item.rope)) return;
    final p = rng.nextInt(2), mine = dealt[p];
    // Where there is no room for one more item for two, one of those gives way.
    final full = items[p].nonNulls.where((e) => e.duo).length >= mode.duos;
    final drawn = [
      for (var i = from; i < mine.length; i++)
        if (!full || mine[i].$2.duo) i,
    ];
    if (drawn.isEmpty) return;
    final i = drawn[rng.nextInt(drawn.length)], slot = mine[i].$1;
    mine[i] = (slot, items[p][slot] = rng.nextBool() ? Item.sticks : Item.rope);
  }

  /// What [p] may be dealt now: at most two copies of an item, one of those for
  /// two, and no saw in the small hours, when it could never be used.
  Item _drawItem(int p) {
    final mine = items[p].nonNulls, duos = mine.where((e) => e.duo).length;
    final free = [
      for (final it in Item.values)
        if (_dealable(it) &&
            (it.duo
                ? duos < mode.duos && !mine.contains(it)
                : mine.where((e) => e == it).length < 2 && !(late && it == Item.saw)))
          it,
    ];
    return free[rng.nextInt(free.length)];
  }

  /// On a leaf: the [n]th item of this step for [p]. It has an order of its own to try
  /// them in, the same for everybody, and is the first that finds a place on the tray.
  Item _dayItem(int p, int n) {
    final order = day!.dice(DayLuck.items, depth, (p == _opener ? 0 : 8) + n);
    while (true) {
      final it = dayItems[order.nextInt(dayItems.length)];
      if (items[p].where((e) => e == it).length < 2) return it;
    }
  }

  /// Whether [it] is out of the drawer and has a place at this table.
  bool _dealable(Item it) =>
      switch (it) {
        Item.vest => gifts.contains(Gift.vest),
        Item.watch => gifts.contains(Gift.watch),
        _ => true,
      } &&
      _hasPlace(it);

  bool _hasPlace(Item it) =>
      // They would take away the one question that table is about.
      (it != Item.cuffs || mode != GameMode.house) && mode.rounds.any((r) => r.itemsPerLoad > 0) && (!it.duo || mode.duos > 0);

  // ------------------------------------------------------------------- turns

  /// Fires at [target]. A blank at oneself keeps the turn. In [GameMode.house]
  /// people shoot at themselves or at [house].
  ShotResult shoot(int target) => mode == GameMode.house ? _face(target) : _fire(target);

  /// The fuse ran out: the gun turns on who was deciding, and not even a blank
  /// keeps the turn.
  ShotResult timeout() => mode == GameMode.house ? _face(turn, forced: true) : _fire(turn, forced: true);

  ShotResult _fire(int target, {bool forced = false}) {
    assert(chamber.isNotEmpty && !roundOver && !duel);
    assert(spun == null || forced || target == spun, 'The gun has already chosen');
    final shooter = turn, self = target == shooter, strong = doubled, risk = _risk(target);
    final (:shell, :damage, :vest) = _discharge(
      target,
      forced ? FinalBlow.timeout : (self ? FinalBlow.self : FinalBlow.rival),
    );
    shotsFired[shooter]++;
    if (!self) damageDealt[shooter] += damage;
    _note(
      Deed.shot,
      shooter,
      target: target,
      shell: shell,
      amount: damage,
      credit: self ? null : shooter,
      risk: risk,
      forced: forced,
      vest: vest,
    );
    final returns = law == Law.troco && !self && shell == Shell.live && chamber.isNotEmpty;
    final back = returns ? _return(target, shooter) : null;
    final keeps = shell == Shell.blank && self && !forced;
    if (keeps) selfBlanks[shooter]++;
    var passed = false, broke = false;
    if (!keeps && !roundOver) {
      immune[shooter] = false;
      passed = _passTurn();
      broke = !passed;
    }
    drawPending = law == Law.saque && passed && chamber.isNotEmpty;
    return ShotResult(
      shell: shell,
      shooter: shooter,
      target: target,
      damage: damage,
      wasSawed: strong,
      killed: lives[target] <= 0,
      turnPassed: passed,
      cuffsBroke: broke,
      forced: forced,
      dealt: _damages(target, damage),
      draw: drawPending,
      vest: vest,
      back: back,
    );
  }

  /// Hands the turn over, unless who should get it wears cuffs: then those break
  /// and it stays. Returns whether it changed hands.
  bool _passTurn() {
    final o = other(turn);
    if (cuffed[o]) {
      cuffed[o] = false;
      immune[o] = true;
      return false;
    }
    turn = o;
    return true;
  }

  /// `troco`: whoever got the live shell gives [to] the next one at once. That
  /// one is never returned.
  ShotResult _return(int from, int to) {
    final strong = doubled, risk = _risk(to);
    final (:shell, :damage, :vest) = _discharge(to, FinalBlow.rival);
    damageDealt[from] += damage;
    _note(Deed.back, from, target: to, shell: shell, amount: damage, credit: from, risk: risk, vest: vest);
    return ShotResult(
      shell: shell,
      shooter: from,
      target: to,
      damage: damage,
      wasSawed: strong,
      killed: roundOver,
      turnPassed: false,
      cuffsBroke: false,
      vest: vest,
    );
  }

  /// `indenizacao`: a candle lost to a shot pays two items.
  List<Dealt> _damages(int p, int lost) =>
      law == Law.indenizacao && lost > 0 && !roundOver ? _deal(p, 2) : const [];

  /// Why [item] cannot be used now by the active player, or null when it can.
  /// [stolen] means it lies on the rival's tray (`trocada`).
  String? blocked(Item item, {bool stolen = false}) {
    if (duel) return 'A disputa ainda não acabou';
    if (spun != null) return 'A arma já girou';
    if (law == Law.trocada && !stolen) return 'Hoje só valem os itens do outro lado';
    final o = other(turn);
    switch (item) {
      case Item.saw:
        if (sawed) return 'O cano já está serrado';
        return doubled ? 'Já vale por dois' : null;
      case Item.cuffs:
        if (law == Law.saque) return 'No saque, só vale o reflexo';
        if (cuffed[o]) return 'Rival já está nas algemas';
        return immune[o] ? 'Rival acabou de se soltar' : null;
      case Item.aspirin:
        return lives[turn] >= maxLives ? 'Suas velas já estão acesas' : null;
      case Item.sticks:
        if (stolen) return 'As bandejas já estão trocadas';
        return items[o].nonNulls.isEmpty ? 'Nada para ganhar do outro lado' : null;
      case Item.vest:
        return vests[turn] ? 'Você já está de colete' : null;
      case Item.watch:
        if (law == Law.saque) return 'No saque, só vale o reflexo';
        if (cuffed[turn]) return 'Você já perde a próxima vez';
        if (cuffed[o]) return 'Rival já está nas algemas';
        return immune[o] ? 'Rival acabou de se soltar' : null;
      case Item.magnifier || Item.pliers || Item.coin || Item.rope || Item.blindfold:
        return null;
    }
  }

  /// Consumes the item in [slot] of [owner] and applies it for the active
  /// player. Sticks, rope and watch then wait for [settleSticks], [settleRope]
  /// or [settleWatch].
  ItemResult use(int owner, int slot) {
    final item = items[owner][slot]!;
    assert(blocked(item, stolen: owner != turn) == null);
    items[owner][slot] = null;
    _brought = (owner, slot, item);
    final me = turn;
    itemsUsed[me]++;
    final result = _apply(item, me);
    _note(Deed.item, me, item: item, shell: result.shell, amount: result.delta);
    return result;
  }

  /// Whose tray the last item used came from, and which it was.
  (int, int, Item)? _brought;

  /// Nobody came to the contest of that item, and it has just been settled so: it goes
  /// back where it was, as if it had never left. Returns whose tray, and what to deal.
  (int, Dealt) takeBack() {
    final (owner, slot, item) = _brought!;
    assert(phase == MatchPhase.idle && item.duo && items[owner][slot] == null);
    items[owner][slot] = item;
    itemsUsed[turn]--;
    // The item, and what became of it.
    if (record) log.removeRange(log.length - 2, log.length);
    return (owner, (slot, item));
  }

  ItemResult _apply(Item item, int me) {
    switch (item) {
      case Item.magnifier:
        return ItemResult(item, seen: _look(me, 1));
      case Item.blindfold:
        return ItemResult(item, seen: _look(me, blindfoldShells));
      case Item.aspirin:
        lives[me]++;
        return ItemResult(item, delta: 1);
      case Item.pliers:
        return ItemResult(item, shell: _eject());
      case Item.saw:
        sawed = true;
        return ItemResult(item);
      case Item.cuffs:
        cuffed[other(me)] = true;
        return ItemResult(item);
      case Item.coin:
        chamber[0] = chamber[0] == Shell.live ? Shell.blank : Shell.live;
        flipped = !flipped;
        return ItemResult(item);
      case Item.sticks:
        phase = MatchPhase.sticks;
        return ItemResult(item);
      case Item.rope:
        phase = MatchPhase.rope;
        return ItemResult(item);
      case Item.vest:
        vests[me] = true;
        return ItemResult(item);
      case Item.watch:
        phase = MatchPhase.watch;
        return ItemResult(item);
    }
  }

  /// Shows [p] the next [n] shells, as many as there are.
  List<(int, Shell)> _look(int p, int n) {
    n = min(n, chamber.length);
    _seen[p] |= (1 << n) - 1;
    return [for (var i = 0; i < n; i++) (i + 1, chamber[i])];
  }

  // ------------------------------------------------------------------- duels

  // Fingers and arms are measured by the stage; only the score comes in, so a
  // match still depends on nothing but its seed and these calls.

  /// Both people showed 1 or 2 fingers, or 0 if they did not. An even sum is of
  /// who used the sticks, and not showing always loses.
  SticksResult settleSticks(int fingers0, int fingers1) {
    assert(phase == MatchPhase.sticks);
    final fingers = [fingers0, fingers1], o = other(turn);
    final won = fingers[turn] > 0 && (fingers[o] == 0 || (fingers0 + fingers1).isEven);
    phase = won ? MatchPhase.take : MatchPhase.idle;
    final result = SticksResult(fingers, won ? turn : o);
    _note(Deed.sticks, turn, credit: result.winner, fingers: fingers);
    return result;
  }

  /// Who won the sticks takes the item in [slot] of the rival's tray, or any of
  /// them if the time ran out. It is theirs at once, like an item just dealt.
  Taken take(int? slot) {
    assert(phase == MatchPhase.take);
    final his = items[other(turn)], mine = items[turn];
    if (slot == null) {
      final full = [
        for (var i = 0; i < slots; i++)
          if (his[i] != null) i,
      ];
      slot = full[rng.nextInt(full.length)];
    }
    final item = his[slot]!, to = mine.indexOf(null);
    his[slot] = null;
    mine[to] = item;
    phase = MatchPhase.idle;
    _note(Deed.take, turn, item: item);
    return (item: item, from: slot, to: to);
  }

  /// The tug is over: the gun fires the current shell at who lost it, and the
  /// turn stays with who used the rope. Null when the rope broke or nobody came:
  /// nothing fires.
  ShotResult? settleRope(int? winner) {
    assert(phase == MatchPhase.rope);
    phase = MatchPhase.idle;
    if (winner == null) {
      _note(Deed.rope, turn);
      return null;
    }
    final loser = other(winner), strong = doubled, risk = _risk(loser);
    final (:shell, :damage, :vest) = _discharge(loser, FinalBlow.rope);
    damageDealt[winner] += damage;
    _note(Deed.rope, turn, target: loser, shell: shell, amount: damage, credit: winner, risk: risk, vest: vest);
    return ShotResult(
      shell: shell,
      shooter: winner,
      target: loser,
      damage: damage,
      wasSawed: strong,
      killed: roundOver,
      turnPassed: false,
      cuffsBroke: false,
      rope: true,
      dealt: _damages(loser, damage),
      vest: vest,
    );
  }

  /// The watch is over: when each person let go, in milliseconds from the
  /// signal, or null for who was still holding at [watchLimit]. Whoever is
  /// further from [watchGoal] misses the next turn as if in cuffs.
  ///
  /// What counts is what the table shows, in hundredths of a second.
  WatchResult settleWatch(int? ms0, int? ms1) {
    assert(phase == MatchPhase.watch);
    phase = MatchPhase.idle;
    final times = [
      for (final ms in [ms0, ms1]) ms == null || ms >= watchLimit ? null : (ms / 10).round() * 10,
    ];
    final [a, b] = [for (final t in times) t == null ? watchLimit : (t - watchGoal).abs()];
    final loser = (a - b).abs() <= watchTie ? null : (a > b ? 0 : 1);
    if (loser != null) cuffed[loser] = true;
    _note(
      Deed.watch,
      turn,
      credit: loser == null ? null : other(loser),
      fingers: [for (final t in times) t ?? watchLimit],
    );
    return WatchResult(times, loser);
  }

  // -------------------------------------------------------------------- laws

  /// Laws that need no explaining, for the first load of a match. The plain
  /// tables open with too few candles for `dobro`.
  late final _openers = {Law.garrafa, Law.indenizacao, mode.laws ? Law.dobro : Law.apagao};

  /// Next card of the deck. One that cannot be played now goes to the bottom;
  /// when nothing left can, which takes 8 loads or more, a new deck joins it.
  Law _drawLaw() {
    if (loads == 1 && round == 0) _deck.clear();
    while (true) {
      for (var n = _deck.length; n > 0; n--) {
        final card = _deck.removeAt(0);
        if (_fits(card)) return card;
        _deck.add(card);
      }
      _deck.addAll([
        for (final l in Law.values)
          if (l != Law.troco && l != Law.silencio || gifts.contains(Gift.laws) && !_taught.contains(l)) l,
      ]..shuffle(rng));
      _taught.clear();
    }
  }

  bool _fits(Law card) {
    if (loads == 1 && round == 0 && !_openers.contains(card)) return false;
    return switch (card) {
      Law.dobro => !late && _spares(3),
      // With every candle lit it would only arm whoever is on the move.
      Law.fartura => mode.laws || min(lives[0], lives[1]) < maxLives,
      Law.trocada => mode.laws || config.itemsPerLoad > 0,
      Law.decor => _spares(1),
      Law.vira => loads >= 3 && lives[0] != lives[1] && _spares(1),
      Law.saque => law != Law.firme,
      Law.firme => law != Law.saque,
      _ => true,
    };
  }

  /// Whether both people would live through [hits] live shells. The plain tables
  /// have few candles, and there a law must not kill before one can play: with
  /// the order known, two people just hand each other the live shells, and with
  /// the candles swapped somebody may find themselves with the last one.
  bool _spares(int hits) => mode.laws || min(lives[0], lives[1]) > hits * (late ? 2 : 1);

  /// `vira`: candles, items, cuffs and vests change owners; the turn stays.
  void _turnTables() {
    void swap<T>(List<T> pair) => pair.setAll(0, [pair[1], pair[0]]);
    swap(lives);
    swap(cuffed);
    swap(immune);
    swap(vests);
    for (var i = 0; i < slots; i++) {
      final mine = items[0][i];
      items[0][i] = items[1][i];
      items[1][i] = mine;
    }
  }

  /// `garrafa`: the gun chooses who takes the next shot. Fire at the result.
  int spin() {
    assert(law == Law.garrafa && spun == null && !roundOver);
    return spun = rng.nextInt(2);
  }

  /// `saque`: whoever wears cuffs loses the first draw and breaks free.
  List<int> _openDraw() {
    final held = [for (var p = 0; p < 2; p++) if (cuffed[p]) p];
    for (final p in held) {
      cuffed[p] = false;
      immune[p] = true;
    }
    if (held.length == 1) turn = other(held.first);
    drawPending = held.length != 1;
    return held;
  }

  /// `saque`: [p] let go first and plays now. Skipping the call keeps the
  /// normal order.
  void takeTurn(int p) {
    assert(drawPending);
    drawPending = false;
    turn = p;
  }

  /// `firme`: [p] let go of the mark. Returns the candles lost, never the last.
  int flinch(int p) {
    assert(law == Law.firme);
    if (roundOver || lives[p] <= 1) return 0;
    lives[p]--;
    _note(Deed.flinch, p, amount: 1);
    return 1;
  }

  /// `silencio`: whether [p] may say that the other person talked. Only who
  /// waits can, once per load.
  bool canAccuse(int p) =>
      law == Law.silencio &&
      p != turn &&
      !accused[p] &&
      phase == MatchPhase.idle &&
      chamber.isNotEmpty &&
      !roundOver;

  /// `silencio`: [p] says so, nobody checks, and the turn is theirs. The gun
  /// stays as it is, saw and coin included.
  Accusation accuse(int p) {
    assert(canAccuse(p));
    accused[p] = true;
    _note(Deed.accuse, p, target: other(p));
    final passed = _passTurn();
    return (by: p, turnPassed: passed, cuffsBroke: !passed);
  }
}
