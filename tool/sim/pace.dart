import 'package:chumbo/game/rules.dart';

/// Seconds of a match, for the length estimates.
///
/// The scenes were timed on the real stage, playing whole matches on a fast
/// clock. How long people take to decide, talk and move their fingers is a
/// guess: with the scene on top it makes about 7 s per move, and half of the
/// fuse where every move has one.
abstract final class Pace {
  static double think(GameMode m) => m.fuse.isEmpty ? 4.8 : 2.5;

  /// How much of that is only thinking: the hands of who has already made up their mind,
  /// like the bots of the real stage, take the other .9.
  static const pause = 3.9;
  static const item = 1.7, blank = 2.0, live = 3.7, load = 4.9, law = 3.0, draw = 4.0;

  /// Items for two, from the moment they are used to the next decision, with
  /// quick fingers. Choosing among the spoils comes on top of the sticks, and
  /// the shot on top of the rope: 8 and 9 s in all.
  static const sticks = 5.5, spoils = 2.5, rope = 6.2, blindfold = 7.4, watch = 17.3;
  static double use(Item it) => switch (it) {
    Item.sticks => sticks,
    Item.rope => rope,
    Item.blindfold => blindfold,
    Item.watch => watch,
    _ => item,
  };

  /// `silencio`: somebody tells on the other and the gun turns to them.
  static const word = 2.5;

  /// `house`: a whole question. The shells come, thumbs down, the clock of the
  /// question, then two shots. From `Cellar.hurry` on that clock is [hurried]
  /// seconds shorter: a beat to think instead of a bar.
  static const front = 15.6, hurried = 2.0;

  /// Down a leaf: the leather opens, the flame goes down one step and the row is lit. Then
  /// what goes around it, from the seats to the bill, and the sun for who gets to see it.
  static const step = 6.5, leaf = 17.0, dawn = 8.0;

  /// Between two rounds, and around the match: the opening ritual and the end.
  static const round = 3.9, match = 8.0;

  /// `bluff`, a whole exchange: scenes, the secret and the word, the question
  /// read aloud and answered, the decision.
  static const exchange = 7.8 + 8 + 6 + 4;

  /// `wager`: a load with its peeks, each bid or doubt, each promised trigger.
  static const auction = 15.5 + 5, bid = 5.0, pull = 2.5;
}
