import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/app/shell.dart' show stepFor, tallyOf, trophyFor;
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// A phone open down to [open], where Ana and Beto have won at [best].
  Ledger phone(Cellar open, [Cellar? best]) => Ledger.fromJson({
    'cellar': open.name,
    'pages': [
      {
        'people': [
          {'name': 'Ana'},
          {'name': 'Beto'},
        ],
        if (best != null) ...{'houseWon': 1, 'houseBest': best.name},
      },
    ],
  });
  const pair = ['Beto', 'ana'], guests = ['', 'Visita'], others = ['Lia', 'Caio'];

  test('a pair sits one step below the deepest it won at', () {
    expect(stepFor(phone(Cellar.hurry, Cellar.lean), pair), Cellar.mirror);
    expect(stepFor(phone(Cellar.bottom, Cellar.bottom), pair), Cellar.bottom, reason: 'there is nothing below that');
  });

  test('a pair that never won against the house begins at the door, however deep the phone goes', () {
    expect(stepFor(phone(Cellar.hurry), pair), Cellar.door);
    expect(stepFor(phone(Cellar.hurry), others), Cellar.door);
  });

  test('nobody knows how far guests have been: they go as deep as there is', () {
    expect(stepFor(phone(Cellar.hurry, Cellar.lean), guests), Cellar.hurry);
  });

  test('where they point comes first, and a shut step is never where anybody sits', () {
    final ledger = phone(Cellar.mirror, Cellar.lean);
    expect(stepFor(ledger, pair, Cellar.door), Cellar.door);
    expect(stepFor(ledger, guests, Cellar.blink), Cellar.blink);
    expect(stepFor(ledger, pair, Cellar.greed), Cellar.mirror);
  });

  test('the trophy waits for a duel: a leaf, or a night against the house, gives it to nobody', () {
    final ledger = phone(Cellar.mirror, Cellar.lean)..tear(['Lia', 'Caio'], const DayMark(Day(2026, 12, 30)));
    expect(ledger.page('Caio', 'Lia'), isNotNull, reason: 'a leaf opens a page');
    expect([trophyFor(ledger, others), trophyFor(ledger, pair), trophyFor(ledger, guests)], everyElement(null));

    final duel = Match(GameMode.classic);
    while (!duel.matchOver) {
      duel
        ..startRound(first: 1)
        ..lives[0] = 1
        ..chamber.add(Shell.live)
        ..shoot(0)
        ..finishRound();
    }
    ledger.record(duel, others);
    expect(trophyFor(ledger, others), (1, 1));
    expect(trophyFor(ledger, others.reversed.toList()), (0, 1), reason: 'whichever side they sit on');
    expect(trophyFor(ledger, pair), null);
  });

  test('what they won off each other is no score against the house', () {
    final ledger = Ledger.fromJson({
      'pages': [
        {
          'people': [
            {'name': 'Ana', 'wins': {'classic': 2, 'chaos': 1}},
            {'name': 'Beto', 'wins': {'quick': 1}},
          ],
          'houseWon': 4,
          'houseLost': 6,
        },
      ],
    });
    for (final mode in GameMode.values) {
      expect(tallyOf(ledger, pair, mode), mode == GameMode.house ? [4, 6] : [1, 3], reason: mode.name);
      expect(tallyOf(ledger, guests, mode), [0, 0]);
      expect(tallyOf(ledger, others, mode), [0, 0]);
    }
  });

  test('the pages of a rehearsal are read as they were meant', () {
    for (final best in Cellar.values) {
      final ledger = Ledger.fromJson({'pages': samplePages(best)}), pages = ledger.recent;
      expect(pages, hasLength(3));
      expect(pages.first.houseBest, best);
      expect(pages.first.debts, hasLength(1));
      expect(pages[1].streak, 0, reason: 'these two only ever sat against the house');
      expect(pages[2].houseWon + pages[2].houseLost, 0);
      expect(ledger.bottomed, best == Cellar.bottom);
      expect(ledger.cellar, best.next ?? best);
    }
  });
}
