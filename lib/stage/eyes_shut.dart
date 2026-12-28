enum BlindState { falling, waiting, shut, over }

/// The blindfold: one person closes their eyes with a finger on the glass, the
/// other looks into the box for a few seconds. Whoever looks decides when.
///
/// Pure logic, told every frame whether the box is open.
class EyesShut {
  /// Nobody has to close their eyes, nor keep a finger there.
  final bool byLuck;

  /// "Tap instead of hold": one touch stands for the finger.
  final bool tapHolds;
  void Function(BlindState state)? onState;
  /// Seconds the table waits for people to come.
  final double waits;
  EyesShut({this.byLuck = false, this.tapHolds = false, this.waits = patience});

  static const falling = .86, patience = 8.0, trust = .5;

  /// Seconds the box may stay open, in all; closed after a look; closed before
  /// any; and with somebody in the dark, whatever happens.
  static const view = 5.0, gap = .8, start = 8.0, longest = 15.0;

  BlindState state = BlindState.falling;

  /// Seconds in the current state.
  double t = 0;

  /// The finger of whoever is in the dark is on the mark.
  bool finger = false;
  int slips = 0;
  bool _excused = false, _looked = false;
  double _on = 0, seen = 0, _closed = 0;

  /// The box may open: eyes are shut, as far as anybody can tell.
  bool get dark => state == BlindState.shut && (finger || _excused);

  /// How far the finger is from being believed, 0..1.
  double get progress => state == BlindState.shut ? 1 : (_on / trust).clamp(0, 1);

  void _go(BlindState s) {
    state = s;
    t = 0;
    onState?.call(s);
  }

  void down() => finger = true;

  void up() {
    if (!finger || tapHolds) return;
    finger = false;
    // Letting go for the third time: it goes on without them.
    if (state == BlindState.shut && ++slips >= 3) _excused = true;
  }

  /// The app went away. What was left to see is still there, and never less
  /// than a glance.
  void interrupted() {
    finger = false;
    _on = _closed = 0;
    if (seen > view - 1.5) seen = view - 1.5;
    if (state == BlindState.shut) _go(BlindState.waiting);
  }

  /// [holding]: a finger is on the disc, whether or not the box is [open] yet.
  void tick(double dt, {required bool holding, required bool open}) {
    t += dt;
    switch (state) {
      case BlindState.falling:
        if (t < falling) break;
        if (byLuck) _excused = true;
        _go(byLuck ? BlindState.shut : BlindState.waiting);
      case BlindState.waiting:
        _on = finger ? _on + dt : 0;
        if (_on >= trust) {
          _go(BlindState.shut);
        } else if (t >= waits) {
          // Being stubborn does not undo the item.
          _excused = true;
          _go(BlindState.shut);
        }
      case BlindState.shut:
        if (t >= longest) return _go(BlindState.over);
        if (!dark) break;
        if (open) {
          _looked = true;
          _closed = 0;
          if ((seen += dt) >= view) _go(BlindState.over);
        } else if (!holding) {
          if ((_closed += dt) >= (_looked ? gap : start)) _go(BlindState.over);
        }
      case BlindState.over:
        break;
    }
  }
}
