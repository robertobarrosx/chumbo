/// The seven letters of the drawer (`docs/CARTAS.md`).
library;

/// What each letter brings, in the order they arrive. `Ledger` keeps how many
/// were opened; a `Match` receives the ones it may use.
enum Gift {
  /// `Item.saint`.
  saint(1),

  /// What a match is worth: `Debt`.
  tab(2),

  /// `Item.watch`.
  watch(4),

  /// `Law.troco` and `Law.silencio`.
  laws(7),

  /// `GameMode.house`.
  house(11),

  /// The switch that brings a law with every load of the plain tables.
  lawful(16),

  /// The bar belongs to the pair: `Ledger.owners`.
  owners(22);

  /// Matches finished on this device before its letter arrives.
  final int after;
  const Gift(this.after);
}
