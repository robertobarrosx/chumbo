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

  /// House rule of this load, in [GameMode.chaos].
  final Law? law;

  /// Only the total may be shown (`apagao`).
  final bool hidden;

  /// [shown] is the real order, to be shown once (`decor`).
  final bool ordered;

  /// Candles relit per person (`fartura`).
  final List<int> relit;

  /// Candles, items and cuffs have just changed owners (`vira`).
  final bool turned;

  /// A cut barrel whose shot never came was mended.
  final bool mended;

  /// The small hours begin: from this load on every live shell takes two.
  final bool lateStarted;

  /// Who got a pair of pliers on the house, last in [dealt], for trailing the
  /// match after losing the round before.
  final int? consoled;

  /// Who lost the first draw to the cuffs and broke free of them (`saque`).
  final List<int> freed;

  /// A quick draw must decide who plays: call `takeTurn` (`saque`).
  final bool draw;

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
    this.freed = const [],
    this.draw = false,
  });
  int get live => shown.where((s) => s == Shell.live).length;
  int get blank => shown.length - live;
}

class ShotResult {
  final Shell shell;
  final int shooter, target, damage;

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
  });
}

/// An item was spent. Sticks and rope only begin here: `Match.phase` says what
/// the table waits for.
class ItemResult {
  final Item item;

  /// Shells shown to who used it and nobody else (magnifier, blindfold): each
  /// position, from 1, and what is there.
  final List<(int, Shell)> seen;

  /// Shell thrown out for all to see (pliers).
  final Shell? shell;

  /// Candles relit (drink).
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

/// What a match leaves for the results screen and the ledger.
class MatchSummary {
  final GameMode mode;
  final int winner, rounds;
  final List<int> wins;
  final FinalBlow blow;
  final MatchStats stats;
  const MatchSummary({
    required this.mode,
    required this.winner,
    required this.rounds,
    required this.wins,
    required this.blow,
    required this.stats,
  });

  /// Lies told and lies the rival paid for, per person (`bluff`).
  List<int> get lies => [for (final p in stats.people) p.lies];
  List<int> get stuckLies => [for (final p in stats.people) p.stuckLies];
}
