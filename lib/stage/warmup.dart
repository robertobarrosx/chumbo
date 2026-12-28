import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/rules.dart';
import 'actors.dart';
import 'assets.dart';
import 'backdrop.dart';
import 'layout.dart';
import 'lens.dart';
import 'stage.dart';
import 'stage_painter.dart';

/// Draws every shader, blend and sheet of the table once, behind a curtain,
/// so the first shot of the night does not stutter while the GPU compiles.
class Warmup extends StatefulWidget {
  final GameAssets assets;
  final VoidCallback onDone;
  const Warmup({super.key, required this.assets, required this.onDone});

  @override
  State<Warmup> createState() => _WarmupState();
}

class _WarmupState extends State<Warmup> {
  late final _stage = _everything(widget.assets);
  int _frames = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  /// Three different frames: flat gun, raised gun, sawn gun.
  void _next() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (++_frames > 3) return widget.onDone();
    setState(() {
      final g = _stage.gun;
      g.aim = _frames == 1 ? 1 : 0;
      g.sawed = _frames == 2;
      g.flash = 1;
    });
    WidgetsBinding.instance.scheduleFrame();
    _next();
  });

  @override
  void dispose() {
    _stage.dispose();
    // It was drawn without its pictures, which come and go.
    widget.assets.forget('well');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(left: 0, top: 0, width: 90, height: 200, child: Backdrop(assets: widget.assets)),
      Positioned(
        left: 90,
        top: 0,
        width: 90,
        height: 200,
        child: Lens(
          stage: _stage,
          child: CustomPaint(key: ValueKey(_frames), painter: StagePainter(_stage), size: Size.infinite),
        ),
      ),
      Positioned(
        left: 180,
        top: 0,
        width: 90,
        height: 200,
        child: CustomPaint(key: ValueKey(-_frames), painter: ContestPainter(_stage), size: Size.infinite),
      ),
      Positioned(left: 180, top: 0, width: 40, height: 40, child: CustomPaint(painter: _Stairs(widget.assets))),
    ],
  );
}

/// The stairs under the leather, whose pictures are not here yet.
class _Stairs extends CustomPainter {
  final GameAssets a;
  const _Stairs(this.a);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Offset.zero & size, Paint()..shader = (a.fx('well')..setFloat(0, size.width)..setFloat(1, size.height)));

  @override
  bool shouldRepaint(_Stairs old) => false;
}

Stage _everything(GameAssets assets) {
  final s = Stage(assets, rng: Random(1))
    ..setCandles(3)
    ..shock = .5
    ..sway = .5
    ..grey = .1
    ..cordOn = 1
    ..cord = .5
    ..fuse = .5
    ..alarm = .5
    ..focus = .5
    ..well = .5
    ..wellFire = 1;
  for (final side in s.candles) {
    side[0].power = 1;
    side[1].smoke = .5;
  }
  s.cuffs[0] = .5;
  for (final (i, it) in Item.values.indexed) {
    if (i < Match.slots) s.items[0][i] = ItemActor(it, slotPos(0, i))..glow = .5;
  }
  s
    ..seal = SealActor(tableCenter)
    ..watch = (WatchActor(tableCenter)
      ..shown[0] = 1
      ..run[0] = 5
      ..miss[0] = 1)
    ..held = (ItemActor(Item.coin, tableCenter)..flip = .5)
    ..barrel = Actor(tableCenter);
  for (final k in Shell.values) {
    s.shells
      ..add(ShellActor(k, tableCenter))
      ..add(ShellActor(k, tableCenter, spent: true, lift: 1))
      ..add(ShellActor(k, tableCenter, lift: 1, tumble: .3))
      ..add(ShellActor(k, tableCenter, spent: true, lift: 1, tumble: .3));
    s.slips[0].add(SlipActor(k, tableCenter)..flip = 1);
  }
  s.slips[1].add(SlipActor(Shell.live, tableCenter));
  s.sticks.add(StickActor(0, tableCenter)
    ..flame = 1
    ..burnt = .5);
  s.rope = RopeActor()
    ..out = 1
    ..knot = .8
    ..loose[1] = .3
    ..marks.add(PullMark(tableCenter, strong: true));
  for (final d in ['decal_hole_1', 'decal_blood_1']) {
    s.decals.add(Decal(d, tableCenter, 0, 300));
  }
  s.decals.add(Crack('decal_crack_1', tableCenter, 0, 300)..age = .2);
  s.puff(tableCenter);
  s.blasts.add(Blast(tableCenter, 0, 900, 1, .3)..age = .2);
  s
    ..sparks(tableCenter, 0, 4)
    ..embers(tableCenter, 4, 80)
    ..splinters(tableCenter, 4);
  return s;
}
