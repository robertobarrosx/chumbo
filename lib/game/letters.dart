/// The seven letters of the drawer (`docs/CARTAS.md`).
library;

/// What each letter brings, in the order they arrive. `Ledger` keeps how many
/// were opened; a `Match` receives the ones it may use. The first one does not
/// wait for a match to end when it can come between two rounds of the very first:
/// see `Ledger.midway`. Up to the house there is one for each match of the first
/// night, or whoever plays a single one never gets to know what there is to go back to.
enum Gift {
  /// `Item.vest`.
  vest(1),

  /// What a match is worth: `Debt`.
  tab(1),

  /// `Item.watch`.
  watch(2),

  /// `Law.troco` and `Law.silencio`.
  laws(3),

  /// `GameMode.house`, and with it the calendar on the wall: `Ledger.daily`.
  house(4),

  /// The switch that brings a law with every load of the plain tables.
  lawful(8),

  /// The bar belongs to the pair: `Ledger.owners`.
  owners(13);

  /// Matches finished on this device before its letter arrives.
  final int after;
  const Gift(this.after);
}
