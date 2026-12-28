part of 'rules.dart';

/// Rows of blue flames the house plays with, lit one after the other.
const houseRows = 2;

/// How much of the drawer of the house is live, by row of flames: even, and then
/// two of every three. It never comes from the gun, so nobody can count it.
const houseDrawer = [1 / 2, 2 / 3];

/// On a leaf of the calendar there is a short row for each step of the cellar, all with the
/// fuller drawer: eight of them in less than ten minutes.
const dayFlames = [3, 3, 3, 3, 3, 3, 3, 4];

/// What a leaf may bring, in this order: whoever has a calendar has opened the letter of
/// the vest, and an item to come changes no day unless it is written here.
const dayItems = [Item.magnifier, Item.aspirin, Item.pliers, Item.saw, Item.coin, Item.vest];

/// With contests left to luck, how often the gun turns to the right person when
/// the two shells differ: a pair who asked for that wins about as much as one
/// whose people read each other well.
const houseLuck = .78;

/// `house`: both people against the house, which has blue flames for candles and
/// asks who steps in front after each of them plays.
///
/// The question works because each person is shown only the shell of the other
/// one. With everything in the open, two people would agree once on who steps in
/// and never look up again: `docs/CARTAS.md` has the numbers.
mixin _House on _Board {
  /// The house is about to ask. [turn] is already who plays after it.
  bool houseTurn = false;

  /// The row of flames that burns: 0, and 1 once the house lit them all again.
  int row = 0;

  /// The shot or the question just settled put out the first row.
  bool relit = false;

  /// The leaf of the calendar these two are at, if any (`docs/FOLHINHA.md`): one row at
  /// each step, from the first to as far as the same candles go.
  Day? get day;

  /// One question on the house, after a match at another table: a candle each, one flame,
  /// and for sure one live shell.
  bool get treat;

  /// How many rows the house has to light in all, and the flames of the one that burns.
  int get rows => day != null ? Cellar.values.length : (treat ? 1 : houseRows);
  int get rowFlames => _flamesOf(row);
  int _flamesOf(int row) => day != null ? dayFlames[row] : (treat ? 1 : mode.flames);

  /// How much of the drawer is live while this row burns.
  double get drawer => day != null ? houseDrawer.last : houseDrawer[row];

  /// Flames between the pair and the end, those of the rows still to come included.
  int get flamesLeft {
    var n = flames;
    for (var r = row + 1; r < rows; r++) {
      n += _flamesOf(r);
    }
    return n;
  }

  /// Flames put out so far, and those that came back put out again.
  int _out = 0;

  /// Who played first. What a leaf brings goes by that and not by seat: the day is the
  /// same whoever sits where, and whoever the gun points at to begin.
  int _opener = 0;

  /// At this row: loads so far, questions answered, and questions asked again. On a leaf
  /// they say which luck comes next, and nothing that happened further up does.
  int _loaded = 0, _settled = 0, _redone = 0;

  /// Somebody let go too soon, and the house will ask that same question again.
  bool _again = false;

  /// How far they got on their leaf, while they are at it and once it is over.
  DayMark? get mark => switch (day) {
    final it? => DayMark(it, steps: flames <= 0 ? rows : row, flames: _out, asked: asked, inTune: inTune),
    null => null,
  };

  /// Times the house asked, and times the right person stepped in front, alone.
  int asked = 0, inTune = 0;

  /// Times each person stepped in, both did, and nobody did.
  final stepped = [0, 0];
  int crashes = 0, blanks = 0;

  /// Who was in front each time there was one person there, in order.
  final List<int> _alone = [];

  /// Who had the blank, when the last question ended the match and it was not
  /// that person, alone, who stepped in.
  int? _missed;

  /// What [inTune] would be, on average, for two strangers who toss a coin each.
  double strangers = 0;

  /// The shells on the table, by who they are meant for.
  final List<Shell> _drawn = [];

  /// The house has already taken two shells back in this match.
  bool _tookBack = false;

  /// How far down the cellar these two are.
  Cellar get depth;
  bool under(Cellar rule) => mode == GameMode.house && depth.under(rule);

  @override
  RoundConfig get config => treat
      ? const RoundConfig(1, 0)
      : under(Cellar.bottom)
      ? const RoundConfig(2, 2)
      : (under(Cellar.lean) ? const RoundConfig(3, 1) : super.config);

  /// Nobody was told how many of the shells of this load are live, only how many
  /// shells there are.
  bool get untold => law == Law.apagao || under(Cellar.mute);

  /// The question about to be asked, or being asked, shows each person their own
  /// shell instead of the one of the other. On a leaf each step begins with a plain one,
  /// or it would depend on how many it took to get there.
  bool get mirrored => under(Cellar.mirror) && (day == null ? asked : _settled).isOdd;

  /// Times these two owned up to having talked.
  int talked = 0;

  /// Flames the house still has to light for it: there was no room at the time.
  int owedFlames = 0;

  /// Nobody has owned up since the last question, and there was one.
  bool _mayTell = false;

  /// Whether somebody may still own up to having talked during the last question.
  bool get canTell => _mayTell && !roundOver && !houseTurn;

  /// Nobody talks here, nor makes signs. Somebody did, and says so: the house
  /// lights a flame, or keeps it for when there is room. Returns how many it lit.
  int houseHears() {
    assert(canTell);
    _mayTell = false;
    talked++;
    owedFlames++;
    return houseCollects();
  }

  /// Lights what is owed, as much as there is room for, and returns how many: to
  /// be called after every shot and every question. What is still owed goes on to
  /// the next row, and is forgiven once there is no other.
  int houseCollects() {
    if (roundOver) return 0;
    final n = min(owedFlames, rowFlames - flames);
    flames += n;
    owedFlames -= n;
    return n;
  }

  /// Candles each person lost: to themselves, to questions that went wrong, and
  /// to those that went right with two live shells on the table.
  final _lost = [
    for (var p = 0; p < 2; p++) [0, 0, 0],
  ];

  /// Items come with the first load of each row and never again: two for each
  /// person, and one when the house lights the second. From [Cellar.lean] on the
  /// first row brings one as well. With a candle less, at the [Cellar.bottom],
  /// both bring two. A leaf brings one less than that at each step: one, none at all from
  /// [Cellar.lean] on, and one again at the bottom.
  bool _served = false;
  int _ration() {
    if (_served) return 0;
    _served = true;
    if (day != null) return config.itemsPerLoad - 1;
    return row == 0 || under(Cellar.bottom) ? config.itemsPerLoad : 1;
  }

  void _startHouse(int first) {
    _opener = first;
    row = _out = _loaded = _settled = _redone = 0;
    flames = rowFlames;
    relit = _served = _tookBack = _again = _mayTell = false;
    // Nothing else is asked of who stays for the one on the house.
    houseTurn = treat;
    owedFlames = 0;
    _drawn.clear();
  }

  /// One person plays: at [target], who is themselves or [Match.house].
  ShotResult _face(int target, {bool forced = false}) {
    assert(chamber.isNotEmpty && !roundOver && !houseTurn);
    final me = turn, self = target == me, strong = doubled, risk = self ? _risk(me) : 0.0;
    assert(self || target == Match.house);
    relit = false;
    final (:shell, :damage, :vest) = self
        ? _discharge(me, forced ? FinalBlow.timeout : FinalBlow.self)
        : _atFlames();
    shotsFired[me]++;
    self ? _lost[me][0] += damage : damageDealt[me] += damage;
    _note(
      Deed.shot,
      me,
      target: target,
      shell: shell,
      amount: damage,
      credit: self ? null : me,
      risk: risk,
      forced: forced,
      vest: vest,
    );
    final keeps = self && shell == Shell.blank && !forced;
    if (keeps) selfBlanks[me]++;
    final passes = !keeps && !roundOver;
    if (passes) {
      turn = Match.other(me);
      // A house that has just lost a row is busy lighting the next one.
      houseTurn = !relit;
      _mayTell = false;
    }
    return ShotResult(
      shell: shell,
      shooter: me,
      target: target,
      damage: damage,
      wasSawed: strong,
      killed: roundOver,
      turnPassed: passes,
      cuffsBroke: false,
      forced: forced,
      vest: vest,
    );
  }

  /// The house puts one shell in front of each person and asks who steps in.
  /// Returns them by who they are meant for: person `p` may be shown the one of
  /// `1 - p`, and never their own. To be settled by [houseFront].
  List<Shell> houseAsks() {
    assert(houseTurn && phase == MatchPhase.idle && !roundOver);
    phase = MatchPhase.front;
    _dice = _again ? day?.dice(DayLuck.again, depth, _redone++) : day?.dice(DayLuck.question, depth, _settled);
    if (treat) {
      _drawn.addAll([Shell.live, Shell.blank]..shuffle(rng));
    } else {
      final two = [for (var i = 0; i < 2; i++) rng.nextDouble() < drawer ? Shell.live : Shell.blank];
      _drawn.addAll(_seated(two));
    }
    return List.of(_drawn);
  }

  /// What is for whoever played first and for the other one, by person.
  List<T> _seated<T>(List<T> two) => day != null && _opener == 1 ? [two[1], two[0]] : two;

  /// Somebody let go before it was time to. Once in a match the house takes both
  /// shells back and will ask again, with two others: returns whether it did. The
  /// same ones would do for a pair who lets go on purpose, to tell something.
  /// People who are still learning, with [lesson], may do it again and again, and
  /// from [Cellar.hurry] on nobody else may.
  bool houseTakesBack({bool lesson = false}) {
    assert(phase == MatchPhase.front);
    if (!lesson && (_tookBack || under(Cellar.hurry))) return false;
    if (!lesson) _tookBack = true;
    _drawn.clear();
    _dice = null;
    _again = true;
    phase = MatchPhase.idle;
    return true;
  }

  /// Contests are left to luck: nobody holds anything, and the gun says who steps
  /// in front. It knows its drawer, and is right [houseLuck] of the time.
  List<bool> houseDraws() {
    assert(phase == MatchPhase.front && _drawn.length == 2);
    final int front;
    if (_drawn[0] == _drawn[1]) {
      front = lives[0] == lives[1] ? _seated(const [0, 1])[rng.nextInt(2)] : (lives[0] > lives[1] ? 0 : 1);
    } else {
      final blank = _drawn[0] == Shell.blank ? 0 : 1;
      front = rng.nextDouble() < houseLuck ? blank : Match.other(blank);
    }
    return [front == 0, front == 1];
  }

  /// The question is over: who was in front. Alone there, a person takes their
  /// own shell, and the one of the other person goes back at the flames. If not,
  /// each takes their own, and the house lights a flame again: two of them from
  /// [Cellar.greed] on.
  HouseResult houseFront(bool step0, bool step1) {
    assert(phase == MatchPhase.front && _drawn.length == 2);
    final shells = List.of(_drawn), steps = [step0, step1], alone = step0 != step1;
    final front = step0 ? 0 : 1, other = Match.other(front), same = shells[0] == shells[1];
    _drawn.clear();
    _dice = null;
    phase = MatchPhase.idle;
    houseTurn = relit = _again = false;
    _mayTell = true;

    final tuned = alone && (same || shells[front] == Shell.blank);
    asked++;
    _settled++;
    if (tuned) inTune++;
    strangers += same ? .5 : .25;
    for (final p in const [0, 1]) {
      if (steps[p]) stepped[p]++;
    }
    alone ? _alone.add(front) : (step0 ? crashes++ : blanks++);

    final saved = <Vest?>[null, null], lost = [0, 0];
    for (final p in alone ? [front] : const [0, 1]) {
      final live = shells[p] == Shell.live;
      if (vests[p]) saved[p] = live ? Vest.held : Vest.fell;
      vests[p] = false;
      if (live && saved[p] == null) lost[p] = _hurt(p, 1, FinalBlow.rival);
      _lost[p][tuned ? 2 : 1] += lost[p];
      _note(Deed.house, turn, target: p, shell: shells[p], amount: lost[p], fingers: _bits(steps), vest: saved[p]);
    }
    var out = 0, lit = 0;
    if (alone && !roundOver) {
      if (shells[other] == Shell.live) _douse(out = 1, FinalBlow.rival);
      damageDealt[other] += out;
      _note(Deed.house, turn, target: Match.house, shell: shells[other], amount: out, credit: other);
    } else if (!alone && !roundOver) {
      flames += lit = min(under(Cellar.greed) ? 2 : 1, rowFlames - flames);
    }
    if (roundOver && flames > 0 && !same && !tuned) _missed = shells[0] == Shell.blank ? 0 : 1;
    return HouseResult(
      stepped: steps,
      shells: shells,
      damage: lost,
      vests: saved,
      flames: out,
      lit: lit,
      inTune: tuned,
      relit: relit,
      killed: roundOver,
    );
  }

  static List<int> _bits(List<bool> steps) => [for (final s in steps) s ? 1 : 0];

  /// The shell in the gun, fired at the flames.
  ({Shell shell, int damage, Vest? vest}) _atFlames() {
    final strong = doubled, shell = _eject();
    sawed = false;
    final damage = shell == Shell.live ? min(strong ? 2 : 1, flames) : 0;
    if (damage > 0) _douse(damage, FinalBlow.rival);
    return (shell: shell, damage: damage, vest: null);
  }

  /// Puts out [n] flames. After the last one of a row the house lights the next,
  /// with a new load; after the last row it has lost. Down a leaf the next one is a step
  /// below, and at the [Cellar.bottom] everybody has the two candles of that step.
  void _douse(int n, FinalBlow how) {
    flames -= n;
    _out += n;
    if (flames > 0) return;
    chamber.clear();
    if (row + 1 < rows) {
      row++;
      flames = rowFlames;
      _loaded = _settled = _redone = 0;
      relit = true;
      _served = false;
      if (day != null && under(Cellar.bottom)) lives.fillRange(0, 2, maxLives = config.lives);
    } else {
      _blow = how;
    }
  }

  /// How these two did it, from what the shells and the thumbs tell.
  Tune get tune {
    final n = _alone.length, most = max(_alone.where((p) => p == 0).length, _alone.where((p) => p == 1).length);
    var swaps = 0;
    for (var i = 1; i < n; i++) {
      if (_alone[i] != _alone[i - 1]) swaps++;
    }
    if (asked >= 5 && inTune >= asked * .9) return Tune.breath;
    // Nobody looks up and always finds the same person, nor each in turn.
    if (n >= 5 && most >= n * .85) return Tune.shield;
    if (n >= 5 && swaps >= (n - 1) * .85) return Tune.turns;
    final apart = crashes + blanks;
    if (apart >= 3 && apart >= asked * .3) {
      if (crashes >= blanks * 2) return Tune.heroes;
      if (blanks >= crashes * 2) return Tune.polite;
    }
    // Two deviations of a coin above what coins would do.
    return inTune >= strangers + sqrt(asked * .24) * 1.6 ? Tune.tuned : Tune.strangers;
  }

  /// The one bill both people get.
  HouseBill get houseBill => (
    won: flames <= 0,
    row: row,
    flames: flames <= 0 ? 0 : flames,
    asked: asked,
    inTune: inTune,
    strangers: strangers.round(),
    stepped: List.of(stepped),
    crashes: crashes,
    blanks: blanks,
    tune: tune,
    missed: _missed,
    depth: depth,
    talked: talked,
    lost: [
      for (final [self, wrong, fated] in _lost) (self: self, wrong: wrong, fated: fated),
    ],
  );
}
