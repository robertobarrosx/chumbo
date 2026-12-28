import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

void main() {
  void nothing() {}
  final tools = [
    PauseTool(on: Glyph.sound, off: Glyph.soundOff, label: 'Efeitos sonoros', active: true, onTap: nothing),
    PauseTool(on: Glyph.music, off: Glyph.musicOff, label: 'Música', active: false, onTap: nothing),
    PauseTool(on: Glyph.vibration, off: Glyph.vibrationOff, label: 'Vibração', active: true, onTap: nothing),
  ];

  Widget nail({double progress = 0}) => Positioned(
    left: PauseNail.origin.dx,
    top: PauseNail.origin.dy,
    child: PauseNail(progress: progress, onStart: nothing, onCancel: nothing),
  );

  Widget result({required bool won, bool stats = false, ThumbState mark = ThumbState.idle, double markProgress = 0, bool long = false}) => Positioned(
    left: SeatResult.origin.dx,
    top: SeatResult.origin.dy,
    child: SeatResult(
      won: won,
      verdict: won ? Rotulo.venceu : Rotulo.perdeu,
      blow: won ? 'Você apagou a última. Eu vi a sua cara.' : 'Foi Brasa. Decore essa cara.',
      title: won ? 'Corpo Fechado' : 'Ganhou, Não Levou',
      reason: won ? 'Terminou com todas as velas acesas.' : 'Fez mais estrago e pagou a conta assim mesmo.',
      me: won ? (long ? 'Wanderleia' : 'Brasa') : (long ? 'Maximilian' : 'Cinza'),
      rival: won ? (long ? 'Maximilian' : 'Cinza') : (long ? 'Wanderleia' : 'Brasa'),
      myScore: won ? (long ? 128 : 7) : (long ? 119 : 5),
      rivalScore: won ? (long ? 119 : 5) : (long ? 128 : 7),
      stats: stats ? [StatLine('Tiros', won ? 9 : 11, won ? 11 : 9), StatLine('Vazios em si', won ? 4 : 2, won ? 2 : 4), const StatLine(Rotulo.estatEstouros, 1, 1), StatLine('Velas apagadas', won ? 7 : 4, won ? 4 : 7)] : const [],
      mark: mark,
      markProgress: markProgress,
      onChangeMode: won ? null : nothing,
      onLeaveStart: nothing,
      onLeaveCancel: nothing,
    ),
  );

  Widget plate(String name, SeatMood mood, String state) => Positioned(left: 60, top: 2080, child: SeatPlate(name: name, mood: mood, state: state));

  testWidgets('end: both results', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, TableScene(
      gun: null,
      mine: [result(won: true, mark: ThumbState.held, markProgress: .6), plate('Brasa', SeatMood.winner, 'Venceu')],
      rival: [result(won: false), plate('Cinza', SeatMood.out, 'No escuro')],
    ));
    await settle(tester);
    await snap(tester, 'end_1');
  });

  testWidgets('end: results with the bill and long names', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    await show(tester, TableScene(
      gun: null,
      mine: [result(won: false, stats: true, long: true), plate('Maximilian', SeatMood.out, 'No escuro')],
      rival: [result(won: true, stats: true, long: true), plate('Wanderleia', SeatMood.winner, 'Venceu')],
    ));
    await settle(tester);
    await snap(tester, 'end_2');
  });

  testWidgets('pause: nails, cloth in the air, cloth at rest', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    Widget scene(bool shown) => TableScene(
      mine: [nail(progress: shown ? 0 : .7), plate('Brasa', SeatMood.active, 'Sua vez')],
      rival: [nail(), plate('Cinza', SeatMood.waiting, 'Vez de Brasa')],
      over: Positioned.fill(
        child: PauseCloth(shown: shown, held: const [true, false], progress: 0, leaveLabel: 'LEVANTAR', tools: tools, onLeaveStart: (_) {}, onLeaveCancel: (_) {}),
      ),
    );
    await show(tester, scene(false));
    await settle(tester, 600);
    await snap(tester, 'pause_nail');
    await show(tester, scene(true));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 210));
    await snap(tester, 'pause_flying');
    await settle(tester);
    await snap(tester, 'pause_cloth');
  });

  testWidgets('on the cloth nothing touches anything else, face to face or side by side, and it is as light as the table', (tester) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final bright = <double>[];
    for (final (faceToFace, light) in const [(true, 0), (false, 1), (true, 3)]) {
      await show(
        tester,
        SizedBox.fromSize(
          size: const Size(1000, 2222),
          child: PauseCloth(
            key: UniqueKey(),
            shown: true,
            faceToFace: faceToFace,
            day: light / 3,
            leaveLabel: Rotulo.levantar.toUpperCase(),
            onLeaveStart: (_) {},
            onLeaveCancel: (_) {},
            tools: [...tools, PauseTool.lamp(light: light, label: Rotulo.luzDaMesa, onTap: nothing)],
          ),
        ),
      );
      List<Rect> pieces() => [for (final t in const [StudButton, HoldPad, ThumbMark]) for (final e in find.byType(t).evaluate()) onScreen(e.renderObject! as RenderBox)];
      // Not on their way there either.
      for (var ms = 0; ms < 1600; ms += 30) {
        final all = pieces();
        for (final (i, a) in all.indexed) {
          expect([for (final b in all.skip(i + 1)) if (a.deflate(1).overlaps(b.deflate(1))) b], isEmpty, reason: '$a after $ms ms');
        }
        await tester.pump(const Duration(milliseconds: 30));
      }
      final all = pieces();
      expect(all, hasLength(2 * (4 + 1 + 1)));
      for (final (i, a) in all.indexed) {
        expect(a.width >= 110 && a.height >= 110, true, reason: '$a is too small for a finger');
        // Inside the hem, which runs 58 from the edge.
        expect(a.left >= 60 && a.right <= 940, true, reason: '$a lies on the hem');
        for (final b in all.skip(i + 1)) {
          expect(a.inflate(5).overlaps(b.inflate(5)), false, reason: '$a and $b, ${faceToFace ? 'face to face' : 'side by side'}');
        }
      }
      final shot = await pixels(tester);
      var sum = 0.0;
      for (var y = 640; y < 800; y += 4) {
        sum += shot.light(45, y) + shot.light(455, y);
      }
      bright.add(sum);
    }
    expect(bright[1], greaterThan(bright[0] * 1.2));
    expect(bright[2], greaterThan(bright[1] * 1.5));
  });
}
