enum StepState {
  /// Each person has to hold their eye. There is nothing to be seen yet.
  invite,

  /// Both do. It begins on the next beat of the music.
  ready,

  /// Each sees the shell meant for the other one, and time runs.
  asking,

  /// The third beat is over, and with it the choice.
  shut,
}

/// "Who steps in front?", the question of the house. Both people hold the eye,
/// which shows each of them the shell of the other one. On the third beat,
/// whoever still holds steps in and whoever has let go stays out.
///
/// The choice has to be made by both at once. If a thumb could leave for good
/// before that, whoever left first would be telling the other one what to do,
/// and nobody would have to read anybody. So a thumb that is gone when the beat
/// comes has not chosen anything: see [missing].
///
/// Pure logic. Times are [Duration]s on the clock of the pointer events.
class StepIn {
  /// "Tap instead of hold": one tap holds, the next one lets go.
  final bool tapHolds;

  /// Bars before the first of the three beats: one, and one more for each thing
  /// that has to be read before anybody can choose.
  final int bars;

  /// `Cellar.blink`: the windows shut on the first beat.
  final bool blink;

  /// `Cellar.hurry`: a beat to think instead of a bar.
  final bool hurry;
  void Function(StepState state)? onState;

  /// The house draws breath, one bar before the first of three beats.
  void Function()? onBreath;
  void Function(int n)? onBeat;

  /// Seconds until the music is on a beat.
  double Function()? lead;
  StepIn({this.tapHolds = false, this.bars = 1, this.blink = false, this.hurry = false});

  /// A bar of the music of the house, and a beat of it.
  static const bar = 3.0, beat = 1.0, together = .3;

  /// How much before the third beat, and after it, a thumb may leave. Any more
  /// and one person would have the time to see what the other one does.
  static const early = .3, late = .35, settle = .04;

  /// When the three beats begin, in seconds from [StepState.asking], and the
  /// last one, which is when to choose.
  double get first => _rushed ? beat : bar * bars;
  double get call => first + 2 * beat;

  /// Nobody is hurried while there is something to learn. Whoever is does not hear
  /// the house draw breath: there is no time for it.
  bool get _rushed => hurry && bars == 1;

  StepState state = StepState.invite;

  /// Seconds in the current state.
  double t = 0;

  /// Seconds since [StepState.asking] began, by the clock of the fingers.
  double elapsed = 0;

  /// Beats heard so far.
  int beats = 0;

  /// Who stepped in front, and who had no thumb there when it was time to
  /// choose. Final from [StepState.shut] on.
  final steps = [false, false], missing = [false, false];

  /// Nobody has chosen anything unless both have.
  bool get valid => !missing[0] && !missing[1];

  final _down = [false, false];
  final _left = <Duration?>[null, null];
  double _both = 0, _wait = 0;
  Duration _start = Duration.zero;
  bool _breathed = false;

  bool held(int p) => _down[p];

  /// [p] has let go too soon, and there is still time to come back. Only their
  /// own side may say so.
  bool strayed(int p) => state == StepState.asking && !_down[p] && beats < 3;

  /// The windows are open for whoever holds.
  bool get showing => state == StepState.asking && beats < (blink ? 1 : 3);

  void _go(StepState s) {
    state = s;
    t = _both = 0;
    onState?.call(s);
  }

  void down(int p, Duration when) {
    if (tapHolds && _down[p]) {
      _lift(p, when);
    } else {
      _down[p] = true;
    }
  }

  void up(int p, Duration when) {
    if (!tapHolds) _lift(p, when);
  }

  void _lift(int p, Duration when) {
    if (!_down[p]) return;
    _down[p] = false;
    _left[p] = when;
  }

  /// The app went away in the middle of it: the same shells, from the start.
  void interrupted() {
    _down.fillRange(0, 2, false);
    if (state == StepState.ready || state == StepState.asking) _go(StepState.invite);
  }

  /// [now] is the time of the frame about to be shown.
  void tick(double dt, Duration now) {
    t += dt;
    switch (state) {
      case StepState.invite:
        _both = _down[0] && _down[1] ? _both + dt : 0;
        if (_both < together) return;
        _go(StepState.ready);
        _wait = lead?.call() ?? 0;
      case StepState.ready:
        if (!_down[0] || !_down[1]) return _go(StepState.invite);
        if (t < _wait) return;
        _start = now;
        elapsed = 0;
        beats = 0;
        _breathed = _rushed;
        _left.fillRange(0, 2, null);
        _go(StepState.asking);
        _score(now);
      case StepState.asking:
        _score(now);
        if (elapsed < call + late + settle) return;
        for (final p in const [0, 1]) {
          steps[p] = _down[p];
          missing[p] = !_down[p] && (_left[p] == null || _since(_left[p]!) < call - early);
        }
        _go(StepState.shut);
      case StepState.shut:
        break;
    }
  }

  double _since(Duration at) => (at - _start).inMicroseconds / 1e6;

  void _score(Duration now) {
    elapsed = _since(now);
    if (!_breathed && elapsed >= first - bar) {
      _breathed = true;
      onBreath?.call();
    }
    while (beats < 3 && elapsed >= first + beats * beat) {
      onBeat?.call(++beats);
    }
  }
}
