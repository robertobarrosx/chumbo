import 'dart:math';

/// What one person can honestly know about the chamber: the count announced
/// when it was loaded, every shell that left it since, and private peeks.
///
/// Values are kept "as loaded". A coin only marks the current shell as
/// [flipped], so the count never has to be guessed after an inversion.
final class Belief {
  /// Shells left.
  int n = 0;

  /// Live shells among them, as loaded. Meaningless when [total] is set.
  int live = 0;
  bool flipped = false;

  /// Bit i set: the shell at position i is known; [bits] holds its value.
  int mask = 0, bits = 0;

  /// `apagao`: only the size of the load was shown. Zero in any other load.
  int total = 0;

  /// `apagao`: live shells that already left.
  int gone = 0;

  /// `decor`: everybody saw the order, so passing the turn reveals nothing.
  bool common = false;

  void copyFrom(Belief o) {
    n = o.n;
    live = o.live;
    flipped = o.flipped;
    mask = o.mask;
    bits = o.bits;
    total = o.total;
    gone = o.gone;
    common = o.common;
  }

  void loaded(int live, int total) {
    n = total;
    this.live = live;
    flipped = common = false;
    mask = bits = this.total = gone = 0;
  }

  void loadedDark(int total) {
    loaded(max(1, total ~/ 2), total);
    this.total = total;
  }

  void loadedInOrder(List<bool> order) {
    loaded(order.where((l) => l).length, order.length);
    common = true;
    for (var i = 0; i < order.length; i++) {
      see(i, order[i]);
    }
  }

  bool get knowsCurrent => mask & 1 != 0;

  /// Whether looking at the next [n] shells could tell anything new.
  bool hidden(int n) => mask & (1 << n) - 1 != (1 << n) - 1 && unknownLive > 0 && unknownLive < 1;

  /// Live shells left, or the best guess in the dark.
  int get liveGuess => total == 0 ? live : (n * unknownLive).round();

  /// Chance that an unknown shell was loaded live.
  double get unknownLive {
    final u = n - _count(mask);
    if (u <= 0) return 0;
    if (total > 0) return _darkLive(u);
    return (live - _count(bits)) / u;
  }

  /// Without a count, weighs the three mixes `Match.load` can make by how well
  /// they explain the shells seen so far.
  double _darkLive(int u) {
    final seen = total - u, seenLive = gone + _count(bits), base = max(1, total ~/ 2);
    var sum = 0.0, mean = 0.0;
    for (var d = -1; d <= 1; d++) {
      if (d != 0 && total < 4) continue;
      final l = (base + d).clamp(1, total - 1);
      final w = (d == 0 ? .7 : .15) * _choose(l, seenLive) * _choose(total - l, seen - seenLive);
      sum += w;
      mean += w * (l - seenLive) / u;
    }
    return sum == 0 ? .5 : mean / sum;
  }

  static double _choose(int n, int k) {
    if (k < 0 || k > n) return 0;
    var r = 1.0;
    for (var i = 1; i <= k; i++) {
      r = r * (n - k + i) / i;
    }
    return r;
  }

  /// Chance that the current shell fires.
  double get pLive => liveAt(0);

  /// Chance that the shell at [position], from 0, would fire as it is now.
  double liveAt(int position) {
    final p = mask >> position & 1 == 1 ? (bits >> position & 1).toDouble() : unknownLive;
    return flipped && position == 0 ? 1 - p : p;
  }

  void see(int position, bool isLive) {
    final b = 1 << position;
    mask |= b;
    if ((position == 0 && flipped) ? !isLive : isLive) bits |= b;
  }

  /// The current shell left the chamber showing [isLive].
  void remove(bool isLive) {
    if (flipped ? !isLive : isLive) {
      live--;
      gone++;
    }
    n--;
    flipped = false;
    mask >>= 1;
    bits >>= 1;
  }

  /// Keeps only what the whole table knows.
  void forgetPeeks() {
    if (!common) mask = bits = 0;
  }

  static int _count(int v) {
    var c = 0;
    for (; v != 0; v &= v - 1) {
      c++;
    }
    return c;
  }
}
