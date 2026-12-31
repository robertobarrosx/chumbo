import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/prebake.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

const _names = ['Brasa', 'Cinza'], _eve = Day(2026, 12, 31);

/// One of the words that the plates end with.
bool _last(Object key) => [Hud.ends.won, Hud.ends.lost, Hud.ends.paid, Hud.ends.day].any((word) => '$key'.startsWith('(text, $word,'));

/// What the table says is written when it says it, and an icon is next to nothing.
bool _spoken(Object key) => switch (key) {
  'caption-paper' || ('burnt', _, _) || ('mask', ('caption', _, _)) => true,
  _ => '$key'.startsWith('(glyph,'),
};

/// Every word on a bill is a painting of its own, with three or four layers in it, and a
/// phone feels thirty of them on one frame. They are made one by one, from the moment the
/// smoke of the last shot clears. So is whatever else comes down on the table all at once.
void main() {
  tearDown(() {
    Bakery.onPaint = null;
    UiSounds.onCue = null;
    UiSounds.onSound = null;
    Bakery.clear();
  });

  /// What comes next is on its only frame out of sight. A phone that chokes chokes there: the
  /// frame after that one is a second late, and whatever is not on the table yet stays quiet.
  bool fresh() => find.descendant(of: find.byType(Beforehand), matching: find.byType(IgnorePointer)).evaluate().isNotEmpty;

  Future<void> table(WidgetTester tester, Sim s, {Day? leaf, bool treat = false, Hanging? hanging}) async {
    await prepare(tester, sharp: false);
    Bakery.clear();
    var done = false;
    await show(tester, Prebake(mode: s.m.mode, names: _names, depth: s.m.depth, letters: true, leaf: leaf, treat: treat, hanging: hanging, onDone: () => done = true));
    for (var i = 0; i < 200 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(done, isTrue);
    await show(
      tester,
      FittedBox(
        child: SizedBox.fromSize(
          size: coreSize,
          child: CoreSpace(pixelRatio: tester.view.physicalSize.width / 1000, child: Hud(s.d)),
        ),
      ),
    );
  }

  /// Plays until there is nothing left to be played for, with an eye on the panel now and then.
  Future<void> plays(WidgetTester tester, Sim s) async {
    s.d.play();
    for (var n = 1; !s.m.matchOver; n++) {
      await s.step();
      if (n % 60 == 0) await tester.pump(const Duration(milliseconds: 33));
      if (s.t > 7200) fail('parado em ${s.d.phase}');
    }
  }

  /// Plays on until the bill lies still, at sixty frames a second, and tells how many paintings
  /// were made on the way to it, the most of them on one frame, and those that came at a bad
  /// time: with the smoke of the last shot in the air, or with the bill already there. Whatever
  /// can be heard of a bill that nobody sees yet comes at a bad time too.
  Future<(int, int, List<Object>)> watch(WidgetTester tester, Sim s) async {
    final d = s.d, late = <Object>[];
    var before = 0, most = 0, now = 0, still = 0;
    Bakery.onPaint = (key, _) {
      if (_spoken(key) || d.treating) return;
      if (d.ending != null) return late.add(key);
      // Nobody has seen every frame of this match, and some of it is only painted now. What the
      // plates call both sides once it is over has been ready since before it began.
      if (d.due == null) return _last(key) ? late.add(key) : null;
      now++;
      before++;
    };
    void hear(Object what) => d.due != null && d.ending == null && !d.treating && what != UiCue.burn ? late.add(what) : null;
    UiSounds.onCue = (cue, _) => hear(cue);
    UiSounds.onSound = (name, _) => hear(name);
    while (still < 60) {
      await s.step();
      for (var i = 0; i < 2; i++) {
        now = 0;
        await tester.pump(fresh() ? const Duration(seconds: 1) : const Duration(microseconds: 16667));
        most = max(most, now);
      }
      if (d.ending != null) still++;
      if (s.t > 7200) fail('nunca acabou: ${d.phase}');
    }
    Bakery.onPaint = null;
    UiSounds.onCue = null;
    UiSounds.onSound = null;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 9));
    return (before, most, late);
  }

  testWidgets('a lousa da rodada e a soma dos palitos descem prontas, e o meio da partida não pinta muito de uma vez', (tester) async {
    for (final (mode, seed, until) in const [(GameMode.classic, 7, 60.0), (GameMode.wager, 7, 60.0), (GameMode.chaos, 7, 40.0)]) {
      final s = Sim(mode, seed), d = s.d, seen = <String>{}, late = <Object>[], ready = <String>{};
      await table(tester, s);
      var frame = 0, most = 0;
      Bakery.onPaint = (key, pixels) {
        // The workshop is not here, and a cloth has to be sewn in its place.
        if ('$key'.startsWith('blind-')) return;
        frame += (pixels / (coarse * coarse)).round();
        if (key case (('slate' || 'sum') && final String what, _, _, _, _)) (what == 'sum' ? d.sum != null : d.roundBanner != null) ? late.add(key) : ready.add(what);
      };
      UiSounds.onCue = (cue, _) => d.adding != null && cue != UiCue.burn ? late.add(cue) : null;
      d.play();
      while (s.t < until) {
        await s.step();
        frame = 0;
        await tester.pump(fresh() ? const Duration(seconds: 1) : const Duration(milliseconds: 33));
        // The first line of the night finds nothing ready.
        if (s.t > 1) most = max(most, frame);
        if (d.sum != null) seen.add('sum');
        if (d.roundBanner != null) seen.add('slate');
      }
      expect(late, isEmpty, reason: mode.name);
      expect(ready, seen, reason: mode.name);
      if (mode == GameMode.classic) expect(seen, {'slate', 'sum'});
      expect(most, lessThan(760000), reason: '${mode.name}: pixels painted on one frame, on the phone');
      Bakery.onPaint = null;
      UiSounds.onCue = null;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 9));
    }
  });

  testWidgets('a carta é pintada enquanto a gaveta bate, uma folha por quadro', (tester) async {
    for (final gift in Gift.values) {
      final s = Sim(gift == Gift.house ? GameMode.house : GameMode.classic, 3), d = s.d;
      await table(tester, s);
      var knocking = 0;
      final now = <Object>[], late = <Object>[];
      Bakery.onPaint = (key, _) {
        // The plates and the marks have a word of their own to say meanwhile.
        if (_spoken(key) || '$key'.contains('thumb') || '$key'.startsWith('(text,')) return;
        (d.letter?.step == LetterStep.coming ? now : late).add(key);
      };
      d.play(sealed: gift, guise: GameMode.classic);
      while (d.letter?.step != LetterStep.opening) {
        await s.step();
        for (var i = 0; i < 2; i++) {
          now.clear();
          await tester.pump(const Duration(microseconds: 16667));
          expect(now.length, lessThan(2), reason: '${gift.name} aos ${s.t.toStringAsFixed(2)}: ${now.join('\n')}');
          knocking += now.length;
        }
        if (s.t > 60) fail('a carta não abriu: ${d.letter?.step}');
      }
      expect(knocking, greaterThan(3), reason: gift.name);
      expect(late, isEmpty, reason: gift.name);
      Bakery.onPaint = null;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 9));
    }
  });

  for (final mode in GameMode.values) {
    testWidgets('${mode.name}: a conta já está pintada quando chega', (tester) async {
      for (final (seed, coming, wait) in const [(3, null, null), (8, Gift.tab, 2)]) {
        final s = Sim(mode, seed);
        s.d
          ..next = (() => coming)
          // The calendar on the wall, with a leaf for these two or with a seal on it.
          ..hangs = (together) => together || wait != null ? (day: _eve, wait: together ? null : wait) : null;
        await table(tester, s);
        await plays(tester, s);
        final (before, most, late) = await watch(tester, s);
        expect(before, greaterThan(12), reason: 'as palavras das duas contas');
        expect(most, 1, reason: 'uma de cada vez');
        expect(late, isEmpty, reason: 'semente $seed, em má hora: ${late.join('\n')}');
      }
    });
  }

  testWidgets('a conta da folha do dia também', (tester) async {
    const today = Day(2026, 12, 28);
    for (final sharp in const [true, false]) {
      final s = Sim(GameMode.house, 2, day: today)..sharp = sharp, d = s.d;
      await table(tester, s, leaf: today);
      await plays(tester, s);
      final (before, most, late) = await watch(tester, s);
      expect(before, greaterThan(4));
      expect(most, 1);
      expect(late, isEmpty, reason: 'até o degrau ${d.ending!.leaf!.steps}: ${late.join('\n')}');
    }
  });

  testWidgets('e a que vem depois da pergunta por conta da casa, certa ou errada', (tester) async {
    const Hanging sealed = (day: _eve, wait: 2);
    for (final right in const [true, false]) {
      final s = Sim(GameMode.classic, 4), d = s.d;
      var asked = false;
      d
        ..treats = (() => !asked)
        ..onTreat = ((_) => asked = true)
        ..next = (() => Gift.watch)
        ..hangs = (_) => asked ? sealed : null;
      await table(tester, s, treat: true, hanging: sealed);
      await s.brink(1, 1);
      await s.until(() => d.treating, within: 200);
      s.hands = false;
      await s.until(() => d.front?.state == StepState.invite, within: 30);
      await s.run(.2);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
      final f = d.front!, live = d.knownBy(0).single.$2 == Shell.live ? 1 : 0;
      await s.until(() => f.elapsed > f.call - .1, within: 20);
      if (right) d.eyeUp(live);
      await s.until(() => f.state == StepState.shut, within: 4);
      final (before, most, late) = await watch(tester, s);
      expect([d.treated, d.hanging], [right, sealed]);
      expect(before, greaterThan(12));
      expect(most, 1);
      expect(late, isEmpty, reason: '${right ? 'certa' : 'errada'}: ${late.join('\n')}');
    }
  });
}
