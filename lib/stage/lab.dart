import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../game/rules.dart';
import 'actors.dart';
import 'assets.dart';
import 'layout.dart';
import 'stage.dart';
import 'stage_painter.dart';

/// Visual test bench: poses the stage by URL fragment (`#lab-aim-sawed`,
/// `#lab-cuffs`...).
class Lab extends StatefulWidget {
  final GameAssets assets;
  const Lab(this.assets, {super.key});
  @override
  State<Lab> createState() => _LabState();
}

class _LabState extends State<Lab> with SingleTickerProviderStateMixin {
  late final stage = Stage(widget.assets, rng: Random(5));
  late final Ticker _t;
  Duration _last = Duration.zero;
  int _frames = 0;

  @override
  void initState() {
    super.initState();
    _pose(Uri.base.fragment);
    _t = createTicker((e) {
      stage.tick((e - _last).inMicroseconds / 1e6);
      _last = e;
      if (++_frames == 30) debugPrint('CHUMBO READY');
    })..start();
  }

  void _pose(String f) {
    final s = stage;
    s.setCandles(5);
    for (var p = 0; p < 2; p++) {
      for (final c in s.candles[p]) {
        c.power = 1;
      }
      for (var i = 0; i < 8; i++) {
        s.items[p][i] = ItemActor(Item.values[(i + p * 3) % Item.values.length], slotPos(p, i), angle: seatAngle(p));
      }
    }
    s.shells.add(ShellActor(Shell.live, hullRest(0, s.rng), angle: .5, spent: true));
    s.shells.add(ShellActor(Shell.blank, hullRest(1, s.rng), angle: 2.5, spent: true));
    if (f.contains('dim')) {
      s.lamp = .06;
      s.candles[0].skip(2).forEach((c) => c.power = 0);
    }
    if (f.contains('last')) {
      s.lamp = s.lampBase = .3;
      for (final side in s.candles) {
        side.skip(1).forEach((c) => c.power = 0);
      }
    }
    if (f.contains('red')) {
      s.lamp = .2;
      s.red = 1;
    }
    if (f.contains('shells')) {
      s.gun.alpha = 0;
      for (var i = 0; i < 7; i++) {
        s.shells.add(ShellActor(i < 3 ? Shell.live : Shell.blank, shownShellPos(i, 7), angle: -pi / 2, scale: 1.1, lift: .01));
      }
    }
    if (f.contains('aim')) {
      s.gun
        ..angle = pi / 2
        ..aim = 1
        ..lift = 1
        ..scale = 1.12;
      s.fuse = .6;
      s.fuseAngle = pi / 2;
      s.focus = .8;
    }
    if (f.contains('flash')) {
      s.wait(1.2).then((_) {
        s.fire(angle: s.gun.angle, heavy: false);
        s.impact(0, heavy: false);
        s.timeScale = .02;
      });
    }
    if (f.contains('cuffs')) {
      s.cuffs[0] = 1;
      s.cuffs[1] = .72;
    }
    if (f.contains('coin')) {
      s.held = ItemActor(Item.coin, tableCenter)
        ..scale = 2
        ..lift = 1
        ..flip = .4;
      s.shells.add(ShellActor(Shell.live, tableCenter + const Offset(0, 300), lift: 1, scale: 2, tumble: .3, spent: true));
    }
    if (f.contains('sawed')) {
      s.gun.sawed = true;
      s.gun.heat = 1;
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: StagePainter(stage), size: Size.infinite);
}
