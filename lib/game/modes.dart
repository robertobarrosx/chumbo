/// What a cartridge does. Players read CHEIO and VAZIO.
enum Shell { live, blank }

enum Item {
  magnifier,
  aspirin,
  pliers,
  saw,
  cuffs,
  coin,

  /// Items for two, whose rules are in `docs/ITENS_DUO.md`: a sum of fingers, a
  /// tug and closed eyes.
  sticks(duo: true),
  rope(duo: true),
  blindfold(duo: true),

  /// These come in letters (`Gift`). A vest takes the next shot in the place of
  /// whoever put it on; the watch is a contest of counting in silence.
  vest,
  watch(duo: true);

  /// Needs both people at once.
  final bool duo;
  const Item({this.duo = false});
}

/// House rules, one per load until the chamber empties: always in
/// [GameMode.chaos], and in the plain tables for who turned the switch of
/// `Gift.lawful`. The last two come in a letter (`Gift.laws`).
enum Law { dobro, fartura, garrafa, apagao, decor, indenizacao, trocada, saque, firme, vira, troco, silencio }

/// What the table waits for, and the seconds of [fuse] it waits.
enum MatchPhase {
  /// Nothing pending: whoever is on the move plays or, in [GameMode.bluff] and
  /// [GameMode.wager], a new exchange or load must begin.
  idle(0),

  /// Both people hide one or two fingers. The stage times it.
  sticks(0),

  /// Both people pull. The stage times it.
  rope(0),

  /// Both people count seven seconds. The stage times it.
  watch(0),

  /// Who won the sticks picks an item of the rival's. In the end: any of them.
  take(8),

  /// `bluff`: the loader chooses the shell in secret. In the end: silence.
  load(20),

  /// `bluff`: the receiver faces it or returns it. In the end: faces it.
  answer(25),

  /// `wager`: each person peeks at one shell. In the end: moves on.
  peek(12),

  /// `wager`: raise or doubt. In the end: bids 1, or doubts.
  bid(20),

  /// `wager`: the last bidder shoots themselves. In the end: it fires.
  pull(8),

  /// `wager`: the bidder made it, the live shell goes to who doubted.
  payback(0),

  /// `house`: who steps in front of the gun? In the end: whoever is holding.
  front(6);

  final int fuse;
  const MatchPhase(this.fuse);
}

/// Modes without a clock: seconds of silence before the waiting side may press
/// for a move, and the fuse that lights.
const claimAfterSeconds = 25, claimFuseSeconds = 10;

/// Shells a blindfold lets its owner see, from the current one on.
const blindfoldShells = 2;

/// The watch, in milliseconds: what both people try to count, how close two
/// errors must be to call it a tie, and when whoever still holds has lost.
const watchGoal = 7000, watchTie = 50, watchLimit = 14000;

/// What a shot did to the vest in front of its target: a live shell burnt it in
/// the place of the candles, or a blank only knocked it down.
enum Vest { held, fell }

/// What put out the last candle of a round.
enum FinalBlow { self, rival, fear, silence, rope, timeout }

class RoundConfig {
  final int lives;
  final int itemsPerLoad;

  /// What the second load of a round without items brings to whoever is not on the
  /// move: something to know that the other side does not.
  final Item? taste;
  const RoundConfig(this.lives, this.itemsPerLoad, {this.taste});
}

/// The numbers of the balance. `docs/BALANCO.md` explains each of them.
enum GameMode {
  /// Pavio Curto: every decision burns a fuse.
  quick([RoundConfig(3, 2)], 2, lateLoad: 3, shells: (3, 6), fuse: [7, 6, 5, 4], duos: 1),

  /// Duelo: the canonical rules.
  classic([RoundConfig(2, 0, taste: Item.magnifier), RoundConfig(4, 2), RoundConfig(5, 4)], 2, lateLoad: 5),

  /// Lei da Casa: a new [Law] with every load.
  chaos([RoundConfig(6, 2)], 1, lateLoad: 5, shells: (3, 6), laws: true),

  /// Olho no Olho: one person loads, the other believes or not.
  bluff([RoundConfig(4, 0)], 1),

  /// Duvido: an auction of courage around a single live shell.
  wager([RoundConfig(3, 0)], 1, shells: (6, 8)),

  /// A Casa Joga: both people on the same side, against the house.
  house([RoundConfig(3, 2)], 1, shells: (4, 7), duos: 0, flames: 8);

  final List<RoundConfig> rounds;
  final int winsNeeded;

  /// Load of the round from which every live shell takes two candles. 0: never.
  final int lateLoad;

  /// Fewest and most shells in a load.
  final (int, int) shells;

  /// Seconds for each decision by load of the round, the last one repeating.
  /// Empty when turns have no clock.
  final List<int> fuse;

  /// Most items for two dealt to a tray that still holds some.
  final int duos;
  final bool laws;

  /// Blue flames in a row of the house: `houseRows`. 0: people play against each
  /// other.
  final int flames;

  /// The two tables of turns without laws of their own.
  bool get plain => this == quick || this == classic;

  const GameMode(
    this.rounds,
    this.winsNeeded, {
    this.lateLoad = 0,
    this.shells = (2, 8),
    this.fuse = const [],
    this.duos = 3,
    this.laws = false,
    this.flames = 0,
  });
}
