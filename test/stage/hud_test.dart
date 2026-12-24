import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';

/// The interface as the director drives it: pieces that stay must stay
/// themselves while others come and go around them.
void main() {
  Future<Director> sit(WidgetTester tester, GameMode mode) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final stage = Stage(GameAssets(), rng: Random(3)), audio = GameAudio(), hap = Haptics();
    final d = Director(stage: stage, show: Choreography(stage, audio, hap), audio: audio, hap: hap, match: Match(mode, rng: Random(3)), names: const ['Brasa', 'Cinza'], rng: Random(3));
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
    return d;
  }

  testWidgets('a tag on the tray does not make the caption start over', (tester) async {
    final d = await sit(tester, GameMode.bluff);
    d.set(() => d.caption = (text: 'Honestidade custa vela nesta casa.', to: 0, id: 1));
    await tester.pump(const Duration(milliseconds: 400));
    final strip = tester.state(find.byType(CaptionStrip));
    d.set(() {
      d.verdicts[0].add(true);
      d.count = (live: 1, total: 2);
    });
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(VerdictTag), findsOneWidget);
    expect(tester.state(find.byType(CaptionStrip)), same(strip));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 6));
  });

  testWidgets('the word stays turned to whoever hears it, and so does the question', (tester) async {
    final d = await sit(tester, GameMode.bluff);
    d.set(() {
      d.word = (shell: Shell.live, by: 0);
      d.question = (text: 'Quer contar antes?', to: 1);
    });
    await tester.pump(const Duration(milliseconds: 700));
    final plaque = tester.widget<WordPlaque>(find.byType(WordPlaque));
    expect(plaque.by, contains('Brasa'));
    // Turned to the far side: its left edge is on the right of the screen.
    expect(tester.getTopLeft(find.byType(WordPlaque)).dx, greaterThan(tester.getBottomRight(find.byType(WordPlaque)).dx));
    expect(tester.getCenter(find.byType(QuestionCard)).dy, lessThan(tableCenter.dy));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the pads keep their state when the peek disc and the seal appear', (tester) async {
    final d = await sit(tester, GameMode.classic);
    final pads = tester.stateList(find.byType(MoonPads)).toList();
    d.set(() {
      d.lawSeal = Law.values.first;
      d.count = (live: 1, total: 3);
    });
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.stateList(find.byType(MoonPads)).toList(), pads);
    await tester.pump(const Duration(seconds: 1));
  });
}
