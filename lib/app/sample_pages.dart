import '../game/cellar.dart';
import '../game/day.dart';

/// Three pairs for a rehearsal of the ledger, as they are saved: one that has been
/// through a bit of everything and won against the house at [best], one that only ever
/// sat against the house, and one with long names and a long score. The first two tear
/// leaves off the calendar, up to [today]; that of today still hangs there for the first.
List<Map<String, Object?>> samplePages(Cellar best, [Day? today]) => [
  {
    ..._page(('Ana', {'classic': 4, 'quick': 2, 'chaos': 1}, 3, 231), ('Beto', {'classic': 3, 'bluff': 2}, 2, 287), streak: 2, at: '2026-12-26T23:40:00'),
    'debts': [
      {'who': 1, 'what': 'a louça da semana', 'times': 2, 'at': '2026-12-26T23:40:00'},
    ],
    ..._house(9, 14, 41, 29, best),
    'days': _days(today, '.64957385264.735..4921.38.5'),
  },
  {..._page(('Lia', {}, 0, null), ('Caio', {}, 0, null), streak: 0, at: '2026-12-24T22:10:00'), 'owed': false, ..._house(3, 5, 19, 13, best.index > 2 ? Cellar.lean : best), 'days': _days(today, '43.62..5.319..2')},
  _page(('Wanderleia', {'classic': 9, 'quick': 6, 'bluff': 5, 'chaos': 4, 'wager': 1}, 6, 1204), ('Maximilian', {'classic': 14, 'bluff': 13, 'wager': 12}, 11, 198), streak: 11, holder: 1, at: '2026-12-19T21:05:00'),
];

/// What the first of them have written to each other: one to be read [own] matches from now,
/// and [kept] that they have read already.
Map<String, Object?> sampleLetters({int? own, int kept = 0}) => {
  if (own != null) 'own': {'lines': _wrote.first, 'at': '2026-12-02T23:10:00', 'wait': own},
  if (kept > 0)
    'kept': [
      for (var i = 0; i < kept; i++) {'lines': _wrote[(i + 1) % _wrote.length], 'at': '2026-1${1 - i % 2}-0${9 - i % 9}T23:10:00', 'read': '2026-1${1 - i % 2}-2${8 - i % 9}T21:40:00'},
    ],
};

/// By Ana, and by Beto.
const _wrote = [
  ['Se você está lendo isto, ainda me deve aquele café.', 'Eu deixei você ganhar uma vez. Uma só.'],
  ['Oi.', 'Hoje choveu o dia inteiro e mesmo assim você veio. Achei bom você saber que eu notei isso.'],
  ['Na próxima, quem traz o amendoim é você.', 'Trago. Se eu lembrar.'],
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

/// One sign for each day, from [today] back: the step where they stopped, 9 for the sun, and
/// a dot for a day without a leaf.
List<Object> _days(Day? today, String signs) => [
  for (final (ago, sign) in signs.split('').indexed)
    if (int.tryParse(sign) case final step?) DayMark((today ?? Day.today()) + -ago, steps: step - 1, flames: 4 * step, asked: 3 * step, inTune: 2 * step).toJson(),
];
