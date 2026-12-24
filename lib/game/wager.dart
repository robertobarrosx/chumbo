part of 'rules.dart';

/// `wager`: an auction of courage around a single live shell. Every load costs
/// exactly one candle, and who lost it opens the next.
mixin _Wager on _Board {
  /// Triggers promised by the last bid, 0 before the first.
  int bid = 0;
  int? bidder;

  /// Bids of this load in order: who, how many.
  final List<(int, int)> bids = [];
  int pullsLeft = 0;

  int get minBid => bid + 1;
  int get maxBid => chamber.length - 1;

  final List<(int, Shell)> _spots = [];

  LoadInfo _newAuction() {
    final (lo, hi) = mode.shells;
    final total = min(lo + loads - 1, hi);
    chamber
      ..clear()
      ..addAll(List.filled(total, Shell.blank));
    chamber[rng.nextInt(total)] = Shell.live;
    final a = rng.nextInt(total), b = (a + 1 + rng.nextInt(total - 1)) % total;
    _spots
      ..clear()
      ..addAll([(a + 1, chamber[a]), (b + 1, chamber[b])]);
    _seen.setAll(0, [1 << a, 1 << b]);
    bid = pullsLeft = 0;
    bidder = null;
    bids.clear();
    phase = MatchPhase.peek;
    _note(Deed.load, turn, amount: total);
    return LoadInfo([for (var i = 0; i < total; i++) i == 0 ? Shell.live : Shell.blank], [[], []]);
  }

  /// The one shell [p] may peek at: position from 1, as loaded.
  (int, Shell) spotFor(int p) => _spots[p];

  /// Both have peeked, or ran out of time to.
  void wagerOpen() {
    assert(phase == MatchPhase.peek);
    phase = MatchPhase.bid;
  }

  void raise(int n) {
    assert(phase == MatchPhase.bid && n >= minBid && n <= maxBid);
    bid = n;
    bidder = turn;
    bids.add((turn, n));
    turn = 1 - turn;
  }

  /// Calls the last bid: its owner must now pull the trigger [bid] times.
  void doubt() {
    assert(phase == MatchPhase.bid && bid > 0);
    phase = MatchPhase.pull;
    pullsLeft = bid;
    turn = bidder!;
  }

  /// One of the promised triggers. The live shell ends the load; enduring them
  /// all leads to [payback].
  ShotResult pull() {
    assert(phase == MatchPhase.pull);
    final me = turn, risk = _risk(me), live = _eject() == Shell.live;
    shotsFired[me]++;
    pullsLeft--;
    if (!live) {
      selfBlanks[me]++;
      if (pullsLeft == 0) phase = MatchPhase.payback;
    }
    return _trigger(me, me, live: live, risk: risk);
  }

  /// The bidder made it: the gun spits out the blanks left and the live shell
  /// goes to who doubted.
  ShotResult payback() {
    assert(phase == MatchPhase.payback);
    final skipped = chamber.indexOf(Shell.live);
    shotsFired[turn]++;
    return _trigger(turn, 1 - turn, live: true, skipped: skipped);
  }

  ShotResult _trigger(int shooter, int target, {required bool live, double risk = 0, int skipped = 0}) {
    var damage = 0;
    if (live) {
      damage = _hurt(target, 1, shooter == target ? FinalBlow.self : FinalBlow.rival);
      damageDealt[1 - target] += damage;
      chamber.clear();
      pullsLeft = 0;
      phase = MatchPhase.idle;
      turn = target;
    }
    _note(
      Deed.shot,
      shooter,
      target: target,
      shell: live ? Shell.live : Shell.blank,
      amount: damage,
      credit: live ? 1 - target : null,
      risk: risk,
    );
    return ShotResult(
      shell: live ? Shell.live : Shell.blank,
      shooter: shooter,
      target: target,
      damage: damage,
      wasSawed: false,
      killed: roundOver,
      turnPassed: live && shooter != target,
      cuffsBroke: false,
      skipped: skipped,
    );
  }
}
