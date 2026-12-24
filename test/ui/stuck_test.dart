import 'dart:math' as math;

import 'package:chumbo/ui/buttons.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/law_card.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// No piece may remember a finger that is gone. Each one goes through the same
/// accidents and has to look as good as new afterwards, pixel by pixel.
void main() {
  late List<String> log;
  setUp(() => log = []);
  void start([Object? _]) => log.add('start');
  void end() => log.add('end');

  const rival = Choice('NO RIVAL', 'A vez passa', PadTone.wax, arrow: MoonArrow.up), self = Choice('EM VOCÊ', 'Vazio: jogue de novo', PadTone.lead, arrow: MoonArrow.down);
  const keep = Choice('GUARDAR', 'Toque no item que vai roubar', PadTone.old);
  Widget moon({Choice? left = rival, Choice? right = self, bool shown = true, bool enabled = true, double progress = 0}) =>
      MoonPads(left: left, right: right, shown: shown, enabled: enabled, progress: progress, onStart: start, onCancel: end);

  /// The size, where to press, and the piece switched on or off.
  final holds = <String, (Size, List<Offset>, Widget Function(bool on))>{
    'two halves put away': (MoonPads.size, const [Offset(200, 90), Offset(560, 90)], (on) => moon(shown: on)),
    'two halves gone deaf': (MoonPads.size, const [Offset(200, 90), Offset(560, 90)], (on) => moon(enabled: on)),
    'halves whose choices are over': (MoonPads.size, const [Offset(200, 90)], (on) => on ? moon() : moon(left: null, right: null, shown: false)),
    'a whole half-moon': (MoonPads.size, const [Offset(380, 90)], (on) => moon(left: null, right: keep, shown: on)),
    'the peephole': (PeekPad.size, const [PeekPad.disc], (on) => PeekPad(known: const [], open: false, enabled: on, onHold: (v) => v ? start() : end())),
    'the nail': (PauseNail.size, const [Offset(46, 46)], (on) => PauseNail(enabled: on, onStart: start, onCancel: end)),
    'a hold pad': (const Size(400, 140), const [Offset(200, 70)], (on) => HoldPad(label: 'SAIR', detail: 'segure', enabled: on, onStart: start, onCancel: end)),
  };
  final taps = <String, (Size, List<Offset>, Widget Function(bool on))>{
    'a plate': (const Size(400, 142), const [Offset(200, 70)], (on) => PlateButton(label: 'JOGAR', onTap: on ? start : null)),
    'a stud': (const Size(122, 131), const [Offset(61, 61)], (on) => StudButton(glyph: Glyph.pause, label: 'Pausa', onTap: on ? start : null)),
    'a seal': (LawSeal.size, const [Offset(58, 58)], (on) => LawSeal(emblem: 3, nome: 'Apagão', onTap: on ? start : null)),
  };

  Future<void> put(WidgetTester tester, Size size, Widget? child) => show(
    tester,
    CoreSpace(pixelRatio: 1, child: Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: size, child: child))),
  );

  /// The biggest difference in any channel between two shots.
  int apart(Shot a, Shot b) {
    var most = 0;
    for (var i = 0; i < a.rgba.length; i++) {
      most = math.max(most, (a.rgba[i] - b.rgba[i]).abs());
    }
    return most;
  }

  for (final MapEntry(key: name, value: (size, spots, piece)) in {...holds, ...taps}.entries) {
    final held = holds.containsKey(name);
    testWidgets('$name: as good as new after every accident', (tester) async {
      await prepare(tester, physical: size + const Offset(60, 60), dpr: 1);
      await put(tester, size, piece(true));
      await settle(tester, 1200);
      final fresh = await pixels(tester);
      Future<void> asNew(String after) async {
        await settle(tester, 1200);
        expect(apart(fresh, await pixels(tester)), lessThan(5), reason: after);
      }

      for (final spot in spots) {
        // Off under the finger, which leaves later.
        log.clear();
        var finger = await tester.startGesture(spot);
        await settle(tester, 250);
        expect(apart(fresh, await pixels(tester)), greaterThan(20), reason: 'a finger on it shows');
        await put(tester, size, piece(false));
        await settle(tester, 400);
        await finger.up();
        await settle(tester, 100);
        if (held) expect(log, ['start', 'end']);
        await put(tester, size, piece(true));
        await asNew('off, lifted, on');

        // Off and on again while the finger never leaves.
        log.clear();
        finger = await tester.startGesture(spot, pointer: 11);
        await settle(tester, 250);
        await put(tester, size, piece(false));
        await settle(tester, 400);
        await put(tester, size, piece(true));
        if (held) {
          await asNew('off and on, still resting');
          // A new finger counts at once; the old one no longer has a say.
          final other = await tester.startGesture(spot + const Offset(9, 9), pointer: 12);
          expect(log, ['start', 'end', 'start']);
          await finger.up();
          expect(log, ['start', 'end', 'start']);
          await other.up();
          expect(log, ['start', 'end', 'start', 'end']);
        } else {
          await finger.up();
        }
        await asNew('off and on, then lifted');

        // Taken off the screen under the finger.
        log.clear();
        finger = await tester.startGesture(spot, pointer: 13);
        await settle(tester, 250);
        await put(tester, size, null);
        await settle(tester, 200);
        await finger.up();
        await settle(tester, 100);
        if (held) expect(log, ['start', 'end']);
        await put(tester, size, piece(true));
        await asNew('gone and back');

        // Slipped away, or taken by the system.
        log.clear();
        finger = await tester.startGesture(spot, pointer: 14);
        await finger.moveBy(const Offset(0, 400));
        await finger.moveBy(const Offset(0, -400));
        await finger.up();
        if (held) expect(log, ['start', 'end']);
        log.clear();
        finger = await tester.startGesture(spot, pointer: 15);
        await settle(tester, 100);
        await finger.cancel();
        if (held) expect(log, ['start', 'end']);
        await asNew('slipped or cancelled');
      }
    });
  }

  testWidgets('pads leave as they were pressed, then forget it all', (tester) async {
    await prepare(tester, physical: const Size(820, 345), dpr: 1);
    PadFace half(int i) => tester.widgetList<PadFace>(find.byType(PadFace)).elementAt(i);
    await put(tester, MoonPads.size, moon());
    await settle(tester, 600);
    final finger = await tester.startGesture(const Offset(200, 90));
    await put(tester, MoonPads.size, moon(progress: .97));
    await settle(tester, 300);
    expect((half(0).heat, half(0).aside, half(1).aside), (.97, false, true));
    // It fires: the owner has nothing left to offer and the clock is back at 0.
    await put(tester, MoonPads.size, moon(left: null, right: null, shown: false));
    await tester.pump(const Duration(milliseconds: 40));
    expect((half(0).heat, half(1).aside), (.97, true), reason: 'still white hot as it sinks');
    expect(half(0).opacity, inExclusiveRange(0, 1));
    await settle(tester, 200);
    expect(find.byType(PadFace), findsNothing);
    await finger.up();
    await put(tester, MoonPads.size, moon());
    await tester.pump(const Duration(milliseconds: 16));
    for (final i in [0, 1]) {
      expect((half(i).heat, half(i).aside, half(i).dim), (0, false, false), reason: 'from the very first frame');
    }
  });
}
