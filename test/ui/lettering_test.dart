import 'package:chumbo/content/modos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The words of each line, read back from where the letters ended up.
List<List<String>> linesOf(Label l) {
  final boxes = l.boxes(), lines = <double, StringBuffer>{};
  var y = double.nan;
  for (var i = 0; i < l.text.length; i++) {
    if (!boxes[i].isEmpty) y = lines.keys.firstWhere((k) => (k - boxes[i].center.dy).abs() < 4, orElse: () => boxes[i].center.dy);
    lines.putIfAbsent(y, StringBuffer.new).write(l.text[i]);
  }
  return [for (final b in lines.values) b.toString().trim().split(RegExp(r'\s'))];
}

void main() {
  testWidgets('a word is never cut in two, however narrow the plate', (tester) async {
    await prepare(tester);
    const words = {'TROCAR', 'MODO', 'Mostrar', 'as', 'dicas', 'de', 'novo'};
    for (final text in ['TROCAR MODO', 'Mostrar as dicas de novo']) {
      for (var room = 60.0; room < 500; room += 17) {
        final l = Label(text, Face.title(62), maxWidth: room, maxHeight: 110, maxLines: 2, align: TextAlign.center);
        expect(l.width, lessThanOrEqualTo(room + 1.5), reason: '$text in $room');
        expect(linesOf(l).expand((w) => w), everyElement(isIn(words)), reason: '$text in $room');
      }
    }
  });

  testWidgets('in running text a one-letter word never ends a line', (tester) async {
    await prepare(tester);
    for (final m in GameMode.values) {
      for (var room = 380.0; room < 700; room += 23) {
        final lines = linesOf(Label(m.texto.descricao, Face.body(43), maxWidth: room, maxLines: 9, align: TextAlign.center));
        for (final l in lines.take(lines.length - 1)) {
          expect(l.last.length, greaterThan(1), reason: '$lines');
        }
      }
    }
  });

  testWidgets('one line shrinks to fit and never grows', (tester) async {
    await prepare(tester);
    final small = Label('Sim', Face.title(60), maxWidth: 400), tight = Label('Wanderleia tem uma revanche', Face.title(60), maxWidth: 200);
    expect(small.scale, 1);
    expect(tight.width, closeTo(200, .5));
  });
}
