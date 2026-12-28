/// The seven letters of the drawer (`docs/CARTAS.md`).
library;

/// What each letter brings, in the order they arrive. `Ledger` keeps how many
/// were opened; a `Match` receives the ones it may use. The first one does not
/// wait for a match to end when it can come between two rounds of the very first:
/// see `Ledger.midway`.
enum Gift {
  /// `Item.vest`.
  vest(1),

  /// What a match is worth: `Debt`.
  tab(1),

  /// `Item.watch`.
  watch(3),

  /// `Law.troco` and `Law.silencio`.
  laws(5),

  /// `GameMode.house`.
  house(8),

  /// The switch that brings a law with every load of the plain tables.
  lawful(12),

  /// The bar belongs to the pair: `Ledger.owners`.
  owners(17);

  /// Matches finished on this device before its letter arrives.
  final int after;
  const Gift(this.after);
}
