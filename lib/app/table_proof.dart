import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/rules.dart';
import '../stage/actors.dart';
import '../stage/assets.dart';
import '../stage/layout.dart';
import '../stage/stage.dart';
import '../stage/stage_painter.dart';

/// The table of the game with somebody's night still on it, lying across a window of
/// the options no larger than a model. The same painter lights it, so that whoever
/// turns the lamp up sees there what it will do: the trays come out of the dark, and
/// the candles stay candles.
class TableProof extends StatefulWidget {
  final GameAssets assets;

  /// `Stage.daylight`.
  final double daylight;
  const TableProof({super.key, required this.assets, required this.daylight});

  @override
  State<TableProof> createState() => _TableProofState();
}

class _TableProofState extends State<TableProof> with SingleTickerProviderStateMixin {
  late final _s = Stage(widget.assets, rng: Random(9))..daylight = widget.daylight;
  late final _clock = createTicker(_tick)..start();
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _s.setCandles(5);
    for (final (p, (lit, things)) in const [
      (4, [Item.magnifier, Item.saw, Item.aspirin, Item.rope]),
      (3, [Item.coin, Item.pliers, Item.sticks]),
    ].indexed) {
      for (final c in _s.candles[p].take(lit)) {
        c.power = 1;
      }
      for (final (i, it) in things.indexed) {
        _s.items[p][i] = ItemActor(it, slotPos(p, i), angle: seatAngle(p));
      }
      _s.shells.add(ShellActor(Shell.values[p], hullRest(p, _s.rng), angle: 1.1 + 2 * p, spent: true));
    }
    _clock;
  }

  void _tick(Duration t) {
    final dt = min((t - _last).inMicroseconds / 1e6, .05);
    _last = t;
    // As slow as a wick that somebody is turning up.
    _s
      ..daylight += (widget.daylight - _s.daylight) * (1 - exp(-dt * 7))
      ..tick(dt);
  }

  @override
  void dispose() {
    _clock.dispose();
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotatedBox(
    quarterTurns: 1,
    child: RepaintBoundary(child: CustomPaint(painter: StagePainter(_s, pixels: MediaQuery.devicePixelRatioOf(context)), size: Size.infinite)),
  );
}
