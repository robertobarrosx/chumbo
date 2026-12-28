/// The steps down to the cellar of the house (`docs/CARTAS.md`, section 5).
library;

/// One step for each way the house makes `GameMode.house` harder. They add up:
/// at [mirror] the windows also shut early and there are fewer items. A pair
/// that wins at the deepest one open here opens the next: see `Ledger.cellar`.
enum Cellar {
  /// As the letter that brings the house tells it.
  door,

  /// The windows shut on the first beat.
  blink,

  /// One item less for each person: the first row brings one, like the second.
  lean,

  /// Every other question shows each person their own shell.
  mirror,

  /// Nobody is told the count of a load.
  mute,

  /// A beat to think instead of a bar, and no second chance.
  hurry,

  /// Every question that goes wrong lights two flames.
  greed,

  /// Two candles each and, so that there is something to do about it, two items
  /// each with either row.
  bottom;

  /// Whether [rule] is in force this far down.
  bool under(Cellar rule) => index >= rule.index;

  /// The one below, or null.
  Cellar? get next => this == bottom ? null : values[index + 1];
}
