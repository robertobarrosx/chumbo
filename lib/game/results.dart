import 'cellar.dart';
import 'day.dart';
import 'modes.dart';
import 'stats.dart';

/// An item and the tray slot it landed on.
typedef Dealt = (int, Item);

/// A new load. Everything automatic is here, in the order it happened:
/// [mended], [law], [turned], [lateStarted], the shells, [dealt], [relit],
/// [freed] and finally [draw].
class LoadInfo {
  /// Live shells first, unless [ordered].
  final List<Shell> shown;

  /// Dealt (slot, item) per person, extras last.
  final List<List<Dealt>> dealt;

  /// House rule of this load, when `Match.lawful`.
  final Law? law;

  /// Only the total may be shown (`apagao`, `Cellar.mute`). `Match.untold` says it
  /// for as long as this load lasts.
  final bool hidden;

  /// [shown] is the real order, to be shown once (`decor`).
  final bool ordered;

  /// Candles relit per person (`fartura`).
  final List<int> relit;

  /// Candles, items, cuffs and vests have just changed owners (`vira`).
  final bool turned;

  /// A cut barrel whose shot never came was mended.
  final bool mended;

  /// The small hours begin: from this load on every live shell takes two.
  final bool lateStarted;

  /// Who got a pair of pliers on the house, last in [dealt], for trailing the
  /// match after losing the round before.
  final int? consoled;

  /// Who was waiting when the second load of a round without items came: they got a
  /// magnifier (`RoundConfig.taste`).
  final int? tasted;

  /// Who lost the first draw to the cuffs and broke free of them (`saque`).
  final List<int> freed;

  /// A quick draw must decide who plays: call `takeTurn` (`saque`).
  final bool draw;

  /// The item of a letter just opened, first in [dealt] for both people.
  final Item? gift;

  const LoadInfo(
    this.shown,
    this.dealt, {
    this.law,
    this.hidden = false,
    this.ordered = false,
    this.relit = const [0, 0],
    this.turned = false,
    this.mended = false,
    this.lateStarted = false,
    this.consoled,
    this.tasted,
    this.freed = const [],
    this.draw = false,
    this.gift,
  });
  int get live => shown.where((s) => s == Shell.live).length;
  int get blank => shown.length - live;
}

class ShotResult {
  final Shell shell;

  /// People, or [Match.house] when it was the house's flames.
  final int shooter, target;

  /// Candles lost by [target]. None when a [vest] held the shell.
  final int damage;

  /// A live shell was worth two candles, whatever the reason.
  final bool wasSawed;
  final bool killed, turnPassed, cuffsBroke;

  /// The fuse ran out and the gun turned on who was deciding.
  final bool forced;

  /// Fired by a tug: [shooter] won it, [target] lost it, and the turn stays
  /// with whoever used the rope.
  final bool rope;

  /// Items given to [target] for the candle just lost (`indenizacao`).
  final List<Dealt> dealt;

  /// A quick draw must decide who plays next: call `takeTurn` (`saque`).
  final bool draw;

  /// Blanks spat out before this shot (`wager`, payback).
  final int skipped;

  /// The vest [target] had up, if any, is gone, and this is how.
  final Vest? vest;

  /// `troco`: the gun turned at once and gave [shooter] the next shell. What
  /// [turnPassed] and [cuffsBroke] tell happened after it.
  final ShotResult? back;

  const ShotResult({
    required this.shell,
    required this.shooter,
    required this.target,
    required this.damage,
    required this.wasSawed,
    required this.killed,
    required this.turnPassed,
    required this.cuffsBroke,
    this.forced = false,
    this.rope = false,
    this.dealt = const [],
    this.draw = false,
    this.skipped = 0,
    this.vest,
    this.back,
  });
}

/// An item was spent. Sticks, rope and watch only begin here: `Match.phase` says
/// what the table waits for.
class ItemResult {
  final Item item;

  /// Shells shown to who used it and nobody else (magnifier, blindfold): each
  /// position, from 1, and what is there.
  final List<(int, Shell)> seen;

  /// Shell thrown out for all to see (pliers).
  final Shell? shell;

  /// Candles relit (aspirin).
  final int delta;
  const ItemResult(this.item, {this.seen = const [], this.shell, this.delta = 0});
}

/// How the sticks came out.
class SticksResult {
  /// Shown by each person: 1, 2, or 0 for who was late.
  final List<int> fingers;

  /// Who used the sticks wins on an even sum. If they did, the table now waits
  /// for `Match.take`; if not, only the sticks are gone.
  final int winner;
  const SticksResult(this.fingers, this.winner);
}

/// An item that changed trays: from a slot of the rival's to one of its new
/// owner's.
typedef Taken = ({Item item, int from, int to});

/// How the watch came out.
class WatchResult {
  /// When each person let go, in milliseconds from the signal. Null: they were
  /// still holding at [watchLimit].
  final List<int?> times;

  /// Who misses the next turn, just like in cuffs. Null for a tie.
  final int? loser;
  const WatchResult(this.times, this.loser);
}

/// `silencio`: somebody was told on. [turnPassed] is false when who told wore
/// cuffs: they broke free of them, and that was all.
typedef Accusation = ({int by, bool turnPassed, bool cuffsBroke});

/// How an exchange opens in [GameMode.bluff].
class BluffStart {
  final int loader;

  /// Three blanks were faced in a row: the house cut the barrel.
  final bool sawedByHouse;
  const BluffStart(this.loader, {required this.sawedByHouse});
}

/// How an exchange ended in [GameMode.bluff].
class BluffResult {
  /// Who loaded. The other person answered.
  final int loader;

  /// The trigger pulled by the receiver; its damage excludes fear. Null when
  /// [bySilence], like [said], [lied] and [faced].
  final ShotResult? shot;

  /// What was loaded. Never to be shown when [bySilence].
  final Shell secret;
  final Shell? said;

  /// The receiver aimed at themselves.
  final bool? faced;

  /// Who lost [damage] candles, or null.
  final int? loser;
  final int damage;

  /// The receiver returned a blank: no shell hurt them, fear did.
  final bool byFear;

  /// The loader ran out of time without giving their word.
  final bool bySilence;
  final bool killed;
  const BluffResult({
    required this.loader,
    required this.secret,
    required this.damage,
    required this.killed,
    this.shot,
    this.said,
    this.faced,
    this.loser,
    this.byFear = false,
    this.bySilence = false,
  });

  bool? get lied => said == null ? null : said != secret;

  /// The receiver lost candles for trusting a lie.
  bool get stuck => lied == true && loser == 1 - loader;
}

/// How a question of the house came out, in [GameMode.house].
class HouseResult {
  /// Who stepped in front, and the shell meant for each person.
  final List<bool> stepped;
  final List<Shell> shells;

  /// Candles each person lost, and what became of their vests.
  final List<int> damage;
  final List<Vest?> vests;

  /// Flames put out by the shell sent back, and flames the house lit again, up to
  /// two, because it was not exactly one person.
  final int flames, lit;

  /// Exactly one person stepped in, and it was the right one: with a blank, or
  /// either of them when both shells were the same.
  final bool inTune;

  /// The first row of flames is over, and the second one burns.
  final bool relit;
  final bool killed;
  const HouseResult({
    required this.stepped,
    required this.shells,
    this.damage = const [0, 0],
    this.vests = const [null, null],
    this.flames = 0,
    this.lit = 0,
    this.inTune = false,
    this.relit = false,
    this.killed = false,
  });

  /// Who stepped in by themselves, if exactly one person did.
  int? get alone => stepped[0] == stepped[1] ? null : (stepped[0] ? 0 : 1);

  /// The shell that went back at the flames, if there was one. Whoever stepped
  /// in has to be standing for the other person to fire it, and a match may end
  /// with either of the two shots.
  Shell? get back => alone == null || killed && flames == 0 ? null : shells[1 - alone!];
}

/// What the questions of a match say about two people. The number alone cannot
/// tell those who looked from those who agreed on something beforehand: this can.
enum Tune {
  /// The right person, alone, nearly every time.
  breath,

  /// It was almost always the same person who stepped in.
  shield,

  /// They took turns, whatever the shells were.
  turns,

  /// Both jumped in, again and again.
  heroes,

  /// After you. No, after you.
  polite,

  /// Clearly better than two strangers.
  tuned,

  /// No better than two strangers.
  strangers,
}

/// The one bill of [GameMode.house].
typedef HouseBill = ({
  bool won,

  /// The row of flames it ended at, 0 or 1, and how many of that row were left.
  int row,
  int flames,

  /// Times the house asked, times the right person stepped in front, alone, and
  /// what two people tossing coins would have made of the same shells.
  int asked,
  int inTune,
  int strangers,

  /// Times each person stepped in, both did at once, and nobody did.
  List<int> stepped,
  int crashes,
  int blanks,

  /// How they did it.
  Tune tune,

  /// Who should have stepped in, when it was the last question that ended the
  /// match and somebody had a blank.
  int? missed,

  /// How far down the cellar they were.
  Cellar depth,

  /// Times they owned up to having talked.
  int talked,

  /// Where each person's candles went: to a shot at themselves, to a question that
  /// went wrong, and to one that went right with two live shells, when somebody
  /// had to pay. That last one is how a pair may get ten out of eleven and lose.
  List<({int self, int wrong, int fated})> lost,
});

/// What a match leaves for the results screen and the ledger.
class MatchSummary {
  final GameMode mode;
  final int winner, rounds;
  final List<int> wins;
  final FinalBlow blow;
  final MatchStats stats;

  /// How it went for the pair, in [GameMode.house] and only there. [winner] is
  /// then 0 for both people and 1 for the house.
  final HouseBill? house;

  /// How far they got on the leaf of the day, when that is what it was.
  final DayMark? leaf;
  const MatchSummary({
    required this.mode,
    required this.winner,
    required this.rounds,
    required this.wins,
    required this.blow,
    required this.stats,
    this.house,
    this.leaf,
  });

  /// Lies told and lies the rival paid for, per person (`bluff`).
  List<int> get lies => [for (final p in stats.people) p.lies];
  List<int> get stuckLies => [for (final p in stats.people) p.stuckLies];
}
