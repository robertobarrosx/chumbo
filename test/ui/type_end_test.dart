import 'dart:io';

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// Everything the Table can say, and every bill it can present.
void main() {
  void nop() {}
  final type = TypeAudit()..listen();

  /// What the endings can say, read from the script itself.
  (List<String>, List<(String, String)>) endings() {
    String real(String s) => s.replaceAll(RegExp(r'\{(vencedor|perdedor)\}'), longA).replaceAll(RegExp(r'\$\{[^}]*\}|\$\w+'), '12');
    // The house has a bill of its own: test/ui/pair_test.dart.
    final all = File('lib/content/fim.dart').readAsStringSync(), house = all.indexOf('String _golpeDaCasa'), source = all.replaceRange(house, all.indexOf('class Titulo', house), ''), at = source.indexOf('titulosPara');
    return (
      [for (final m in RegExp(r"^    '([^']+)',$", multiLine: true).allMatches(source.substring(0, at))) real(m[1]!)],
      [for (final m in RegExp(r"Titulo\('([^']+)', '([^']+)'\)").allMatches(source)) (m[1]!, real(m[2]!))],
    );
  }

  testWidgets('every bill', (tester) async {
    await prepare(tester);
    final (blows, titles) = endings();
    expect(blows.length, greaterThan(30));
    expect(titles.length, greaterThan(40));
    // As lib/stage/director.dart draws them up.
    const bills = [
      [StatLine(Rotulo.estatDano, 11, 9), StatLine(Rotulo.estatVazios, 2, 14), StatLine(Rotulo.estatItens, 12, 10), StatLine(Rotulo.estatEstouros, 2, 1)],
      [StatLine(Rotulo.estatDano, 11, 9), StatLine(Rotulo.estatMentiras, 4, 12), StatLine(Rotulo.estatMentirasColadas, 4, 12)],
      [StatLine(Rotulo.estatDano, 1, 9), StatLine(Rotulo.estatTiros, 21, 18)],
    ];
    for (var i = 0; i < titles.length; i++) {
      final won = i.isEven;
      final (title, reason) = titles[i];
      await type.table(
        tester,
        SeatResult.size,
        SeatResult(
          won: won,
          verdict: won ? Rotulo.venceu : Rotulo.perdeu,
          blow: blows[i % blows.length],
          title: title,
          reason: reason,
          me: longA,
          rival: longB,
          myScore: 128,
          rivalScore: 119,
          stats: bills[i % bills.length],
          onChangeMode: won ? null : nop,
          onLeaveStart: nop,
          onLeaveCancel: nop,
        ),
        1300,
      );
      // One size for the whole column of labels.
      final labels = [for (final l in bills[i % bills.length]) TypeAudit.printed(find.byWidgetPredicate((w) => w is WorkedText && w.text == l.label).evaluate().single).toStringAsFixed(1)];
      expect(labels.toSet(), hasLength(1), reason: '$labels');
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the longest captions', (tester) async {
    await prepare(tester);
    final lines = <String>[
      for (final f in ['falas', 'linhas', 'roteiro'])
        if (File('lib/content/$f.dart') case final File s when s.existsSync())
          for (final m in RegExp(r"'([^'\n]{40,})'").allMatches(s.readAsStringSync()))
            // "caso=conta|" only tells when a line is said: it never reaches the table.
            m[1]!.replaceFirst(RegExp(r'^\w+=\w+\|'), '').replaceAll(RegExp(r'\{([nN]|[cC]heios|[vV]azios)\}|\$\{[^}]*\}|\$\w+'), 'Quinze').replaceAll(RegExp(r'\{\w+\}'), longA),
    ]..sort((a, b) => b.length.compareTo(a.length));
    for (final l in lines.take(24)) {
      await type.table(tester, const Size(1000, 2222), NarratorCaption(text: l, seat: 0, instant: true), 100);
    }
    expect(type.under(onTable), isEmpty, reason: '${lines.length} lines, the longest has ${lines.first.length}');
  });

  testWidgets('the pause', (tester) async {
    await prepare(tester);
    await type.table(
      tester,
      const Size(1000, 2222),
      PauseCloth(
        shown: true,
        held: const [false, false],
        progress: 0,
        title: Rotulo.pausa,
        hint: Rotulo.retomar,
        markLabel: Rotulo.segure,
        leaveLabel: Rotulo.levantar.toUpperCase(),
        onLeaveStart: (_) {},
        onLeaveCancel: (_) {},
        tools: [for (final l in [Rotulo.efeitos, Rotulo.musica, Rotulo.vibracao]) PauseTool(on: Glyph.sound, off: Glyph.soundOff, label: l, active: true, onTap: nop), PauseTool.lamp(light: 2, label: Rotulo.luzDaMesa, onTap: nop)],
      ),
      1600,
    );
    expect(type.under(onTable), isEmpty);
  });
}
