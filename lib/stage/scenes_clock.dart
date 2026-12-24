part of 'choreography.dart';

/// The watch. `ClockDuel` keeps the time; here is what it looks, sounds and
/// feels like. While people count the table is as good as dark, and nothing on
/// it may tell that a thumb has left.
extension ClockScenes on Choreography {
  /// It comes to the middle and opens into its own dial, without hands, on the
  /// leather the gun has just left: there at .66 s.
  Future<void> openWatch(ItemActor it) async {
    audio
      ..play('use_watch', jitter: 0)
      // Music is something to count with.
      ..still(true, within: 1);
    _gunAside();
    await _move(it, .3, to: tableCenter, scale: 2, lift: 1, arc: .3);
    final w = s.watch = WatchActor(tableCenter, scale: .62, alpha: 0, lift: 1);
    _move(it, .14, scale: 2.5, alpha: 0).then((_) => s.held = null);
    _move(w, .12, alpha: 1);
    await _move(w, .36, scale: 1, lift: 0, curve: Curves.easeInCubic);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .26)
      ..puff(w.pos, size: 760, life: 1.1, density: .3);
  }

  /// The same light for both sides, whoever has the turn.
  void _even(double depth, {double t = .4}) {
    final from = s.dark.toList();
    s.stop('shade');
    s.run(t, (v) {
      for (final side in const [0, 1]) {
        s.dark[side] = _lerp(from[side], depth, v);
      }
    }, tag: 'shade');
  }

  /// What the lamp does not light, as the law of the load leaves it.
  double get _night => s.lampBase < .1 ? .55 : 1;

  /// The lamp up to [k]: to find the marks, or to see what came of it.
  void watchLit(double k) {
    final w = s.watch, f = s.fill, l = w?.light ?? 0;
    s
      ..cower = 0
      ..zoomTo = 1;
    s.run(.4, (v) {
      s.fill = _lerp(f, _night, v);
      w?.light = l * (1 - v);
    }, tag: 'watch');
    _even(0);
    lampTo(t: .4, k: k);
  }

  /// The signal: with a snap every light is gone but the one on the brass.
  void watchGo() {
    audio.play('watch_go', vol: 1.15, jitter: 0);
    hap.go();
    s.stop('watch');
    lampOff(t: .04);
    _even(.5, t: .04);
    s
      ..fill = .16
      ..cower = 1
      ..trauma = .34
      ..zoomTo = 1.04;
    s.watch
      ?..light = 1.1
      ..shine = s.rng.nextDouble() * 2 * pi
      ..glow = 1;
  }

  /// A tick, and the light on the brass jumps with it, as a second hand would.
  /// Both are wrong.
  void watchTick(double vol) {
    audio.play('watch_tick', vol: vol, jitter: .05);
    hap.tick();
    final w = s.watch;
    if (w == null) return;
    final from = w.shine, step = .3 + s.rng.nextDouble();
    w.glow = max(w.glow, .5 * vol);
    s.run(.1, (v) => w.shine = from + step * v, curve: Curves.easeOutBack, tag: 'watch');
  }

  /// Nobody counted: a single hand goes round and round, and it stops on the
  /// [side] that pays.
  Future<void> watchDraws(int side, double t) async {
    final w = s.watch;
    if (w == null) return;
    final running = audio.play('watch_run', jitter: 0), from = watchGoal / 1000 - (3 + s.rng.nextDouble()) * watchLimit / 1000;
    s.run(.2, (v) => w.shown[side] = v);
    await s.run(t, (v) => w.run[side] = _lerp(from, watchGoal / 1000, v), curve: Curves.easeOutCubic);
    audio.stop(running);
    w.loser = side;
    _stops(w, side);
  }

  /// Both hands leave together and run to the moment their owner let go:
  /// [seconds], by side. They slow down on the way there, and whoever was first
  /// is seen first.
  Future<void> watchTells(List<double> seconds, void Function(int side) stopped) async {
    final w = s.watch;
    if (w == null) return;
    w.run.fillRange(0, 2, 0);
    s.run(.25, (v) => w.shown[0] = w.shown[1] = v);
    await s.wait(.5);
    final last = seconds.reduce(max), there = [false, false], running = audio.play('watch_run', jitter: 0);
    await s.run(1.1 + last * .12, (v) {
      for (final side in const [0, 1]) {
        w.run[side] = min(last * v, seconds[side]);
        if (there[side] || v < 1 && w.run[side] < seconds[side]) continue;
        there[side] = true;
        _stops(w, side);
        stopped(side);
      }
    }, curve: Curves.easeInOutQuad);
    audio.stop(running);
  }

  void _stops(WatchActor w, int side) {
    final way = w.angleOf(side), tip = w.pos + s.dir(way) * 236 * w.scale;
    audio.play('watch_stop', pan: _pan(tip));
    hap.clunk();
    w.glow = 1;
    s
      ..trauma = max(s.trauma, .16)
      ..sparks(tip, way, 12, spread: 2.6, speed: 420);
  }

  /// What each hand is off by lights up on the rim, and then who pays for it.
  Future<void> watchJudges(int? loser) async {
    final w = s.watch;
    if (w == null) return;
    await s.run(.4, (v) => w.miss[0] = w.miss[1] = v, curve: Curves.easeOutCubic);
    await s.wait(.15);
    w.loser = loser;
    if (loser == null) return;
    audio.play('stamp', vol: .8);
    hap.clunk();
    s.trauma = max(s.trauma, .3);
  }

  /// It goes over to who lost and closes on their hands, as cuffs do. [later]:
  /// they still have this turn to play, and the irons lie there open.
  Future<void> watchPays(int side, {bool later = false}) async {
    if (s.watch case final w?) {
      await _move(w, .34, to: seat(side, const Offset(500, 1745)), scale: .34, alpha: 0, lift: .8, curve: Curves.easeInCubic);
      s.watch = null;
    }
    await irons(side, open: later);
  }

  /// Nobody pays: it shuts, and that is the end of it.
  Future<void> shutWatch() async {
    final w = s.watch;
    if (w == null) return;
    audio.play('use_watch', vol: .5, rate: 1.4);
    await _move(w, .3, scale: .4, alpha: 0, curve: Curves.easeInCubic);
    s.watch = null;
  }
}
