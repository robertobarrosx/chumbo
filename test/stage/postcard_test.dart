import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/cellar.dart';
import 'package:chumbo/game/day.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/postcard.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart' show prepare;

/// The photograph that goes to somebody who was not there (`docs/FOLHINHA.md`). It is never
/// shown in the game, so this is where anybody looks at it: build/ui_preview/v10_card_*.png.
void main() {
  final wide = Postcard.size.width.round(), high = Postcard.size.height.round();
  final photographs = <String, (DayMark, Uint8List)>{}, printed = <String, List<Label>>{};

  testWidgets('it is taken after any night', (tester) async {
    await prepare(tester);
    await tester.runAsync(() async {
      final a = await GameAssets.load();
      for (final (name, leaf) in [
        ('porta', const DayMark(Day(2027, 5, 1), flames: 2, asked: 3)),
        ('cinco', const DayMark(Day(2026, 12, 30), steps: 4, flames: 20, asked: 12, inTune: 7)),
        ('ultimo', const DayMark(Day(2027, 1, 8), steps: 7, flames: 36, asked: 20, inTune: 14)),
        ('sol', const DayMark(Day(2026, 12, 31), steps: 8, flames: 40, asked: 12, inTune: 12)),
      ]) {
        Label.audit = (printed[name] = []).add;
        photographs[name] = (leaf, (await Postcard.dots(a, leaf))!);
        Label.audit = null;
        final image = await Postcard.take(a, leaf), png = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(listEquals(photographs[name]!.$2, (await image.toByteData())!.buffer.asUint8List()), true, reason: '$name: fetched in strips, it is still the same photograph');
        image.dispose();
        File('build/ui_preview/v10_card_$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(Uint8List.sublistView(png!));
      }
    });
    for (final (_, dots) in photographs.values) {
      expect(dots, hasLength(wide * high * 4));
      expect([for (var i = 3; i < dots.length; i += 4) dots[i]].every((v) => v == 255), true, reason: 'a hole in it is black in one app and white in the next');
    }
  });

  test('the flames on it tell how far they got', () {
    for (final MapEntry(key: name, value: (leaf, dots)) in photographs.entries) {
      /// What is seen in the middle of the cup of a step, at the wick.
      List<double> seen(int step) {
        final way = (-158 + step * 136 / 7) * pi / 180, r = 430 * 1.08;
        final x = (540 + cos(way) * r).round(), y = (748 + sin(way) * r).round(), sum = [0.0, 0.0, 0.0];
        for (var dy = -4; dy <= 4; dy++) {
          for (var dx = -4; dx <= 4; dx++) {
            final at = ((y + dy) * wide + x + dx) * 4;
            for (var i = 0; i < 3; i++) {
              sum[i] += dots[at + i] / 81;
            }
          }
        }
        return sum;
      }

      for (final c in Cellar.values) {
        final [r, g, b] = seen(c.index);
        final which = '$name, step ${c.index + 1}: $r $g $b';
        if (leaf.dawn) {
          expect(r, greaterThan(max(200, b + 40)), reason: '$which: gold');
        } else if (c.index < leaf.steps) {
          expect(b, greaterThan(max(200, r + 60)), reason: '$which: blue');
        } else if (c == leaf.at) {
          expect(r, greaterThan(b + 40), reason: '$which: it has only just gone out');
        } else {
          expect(max(r, max(g, b)), lessThan(110), reason: '$which: nobody got there');
        }
      }
    }
  });

  test('what is written on it fits as it was set, and names nobody', () {
    for (final MapEntry(key: name, value: labels) in printed.entries) {
      final (leaf, _) = photographs[name]!;
      expect([for (final l in labels) l.text], containsAll([placaDaFoto(leaf), Rotulo.oJogoNumaFrase, Rotulo.endereco]), reason: name);
      for (final l in labels) {
        // The headline is large enough to lose something, and never to end up smaller than the rest.
        expect(l.scale, greaterThanOrEqualTo(l.text == placaDaFoto(leaf) ? .75 : .94), reason: '"${l.text}" on $name');
      }
    }
  });

  test('there is a line for each step, and none of them is too long', () {
    final lines = [for (var n = 0; n <= Cellar.values.length; n++) placaDaFoto(DayMark(const Day(2027, 1, 1), steps: n))];
    expect(lines.toSet(), hasLength(lines.length));
    for (final line in lines) {
      expect(line.length, lessThanOrEqualTo(24), reason: line);
    }
  });

  test('it is as tall as a photograph may be in a feed', () => expect(Postcard.size, const Size(1080, 1350)));
}
