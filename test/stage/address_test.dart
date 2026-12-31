import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/stage/stage_painter.dart';
import 'package:chumbo/ui/letters/address.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart' show prepare;

/// Whom an envelope on the table is for (`docs/CARTAS.md`, section 2): it is written on both of
/// its ends, and goes with its flaps when it opens. Pictures: build/ui_preview/v10_address_*.
void main() {
  const wide = 648, high = 1440, k = wide / 1000;

  testWidgets('both people read who the letter is for, until its flaps have turned over', (tester) async {
    await prepare(tester);
    await tester.runAsync(() async {
      final a = await GameAssets.load();
      await a.bring(GameAssets.letterFiles);
      for (final (name, to) in [('house', Address.of(Gift.vest)), ('long', Address.ours('Wanderleia', 'Maximilian')), ('blank', null)]) {
        final s = Stage(a, rng: Random(3)), show = Choreography(s, GameAudio(), Haptics());
        Future<void> run(double seconds) async {
          for (var t = 0.0; t < seconds; t += 1 / 60) {
            s.tick(1 / 60);
            for (var i = 0; i < 4; i++) {
              await Future<void>.value();
            }
          }
        }

        PropActor env() => s.props.firstWhere((p) => p.sprite.startsWith('env'));

        /// How much of each end of the paper is far darker than the rest of it, where the flaps
        /// are [up] so high.
        Future<List<double>> ink(String tag, double up) async {
          final it = ui.PictureRecorder();
          StagePainter(s).paint(ui.Canvas(it), ui.Size(wide.toDouble(), high.toDouble()));
          final image = await it.endRecording().toImage(wide, high), dots = (await image.toByteData())!, png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/ui_preview/v10_address_${name}_$tag.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(Uint8List.sublistView(png!));
          image.dispose();
          return [
            for (final end in const [0, 1])
              () {
                final light = <double>[], turn = env().angle + pi * end;
                for (var x = -200.0; x <= 200; x += 3) {
                  for (var y = 88.0; y <= 150; y += 3) {
                    final low = 170 - (170 - y) * up, at = (env().pos - tableCenter) + ui.Offset(x * cos(turn) - low * sin(turn), x * sin(turn) + low * cos(turn));
                    final i = ((at.dy * k + high / 2).round() * wide + (at.dx * k + wide / 2).round()) * 4;
                    light.add(dots.getUint8(i) * .3 + dots.getUint8(i + 1) * .59 + dots.getUint8(i + 2) * .11);
                  }
                }
                light.sort();
                return light.where((v) => v < light[light.length ~/ 2] * .5).length / light.length;
              }(),
          ];
        }

        s
          ..lamp = 1
          ..fill = 1;
        show.letterComes(to ?? Address.of(Gift.vest)).ignore();
        await run(4);
        if (to == null) {
          final it = env();
          s.props
            ..remove(it)
            ..add(PropActor(it.sprite, it.size, it.pos, angle: it.angle));
        }
        final written = to == null ? lessThan(.03) : greaterThan(.05);
        expect(await ink('shut', 1), everyElement(written), reason: '$name, sealed');
        show.sealBreaks().ignore();
        Future<void> until(int frame) async {
          while (env().frame < frame) {
            await run(1 / 60);
          }
        }

        await until(3);
        expect(await ink('lifts', .52), everyElement(written), reason: '$name, as it opens');
        await until(4);
        expect(await ink('open', .52), everyElement(lessThan(.03)), reason: '$name, open: the lining has nothing on it');
      }
    });
  });
}
