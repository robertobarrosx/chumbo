import '../game/cellar.dart';

/// Three pairs for a rehearsal of the ledger, as they are saved: one that has been
/// through a bit of everything and won against the house at [best], one that only ever
/// sat against the house, and one with long names and a long score.
List<Map<String, Object?>> samplePages(Cellar best) => [
  {
    ..._page(('Ana', {'classic': 4, 'quick': 2, 'chaos': 1}, 3, 231), ('Beto', {'classic': 3, 'bluff': 2}, 2, 287), streak: 2, at: '2026-12-26T23:40:00'),
    'debts': [
      {'who': 1, 'what': 'a louça da semana', 'times': 2, 'at': '2026-12-26T23:40:00'},
    ],
    ..._house(9, 14, 41, 29, best),
  },
  {..._page(('Lia', {}, 0, null), ('Caio', {}, 0, null), streak: 0, at: '2026-12-24T22:10:00'), 'owed': false, ..._house(3, 5, 19, 13, best.index > 2 ? Cellar.lean : best)},
  _page(('Wanderleia', {'classic': 9, 'quick': 6, 'bluff': 5, 'chaos': 4, 'wager': 1}, 6, 1204), ('Maximilian', {'classic': 14, 'bluff': 13, 'wager': 12}, 11, 198), streak: 11, holder: 1, at: '2026-12-19T21:05:00'),
];

typedef _Side = (String name, Map<String, int> wins, int best, int? draw);

Map<String, Object?> _page(_Side a, _Side b, {required int streak, int holder = 0, required String at}) => {
  'people': [
    for (final (name, wins, best, draw) in [a, b]) {'name': name, 'wins': wins, 'best': best, 'draw': ?draw},
  ],
  'holder': holder,
  'streak': streak,
  'owed': true,
  'mode': 'classic',
  'blow': 'rival',
  'at': at,
};

Map<String, Object?> _house(int won, int lost, int asked, int inTune, Cellar best) => {'houseWon': won, 'houseLost': lost, 'asked': asked, 'inTune': inTune, 'houseBest': best.name};
