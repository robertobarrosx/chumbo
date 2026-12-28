// ignore_for_file: avoid_print
import 'dart:math';

import 'package:chumbo/game/leaves.dart';
import 'package:chumbo/game/rules.dart';

/// What a leaf brings at one step: the loads as they lie in the gun, what comes with the
/// first one, and the questions, plain and asked again. Items and shells are for whoever
/// began and for the other one, in this order.
typedef Brought = ({List<String> loads, List<Item> items, List<String> asked, List<String> again});

/// The luck of the phone, which no leaf ever asks for: the same seed is something else in a
/// browser, and nobody promised it to the next version of the language.
class NoLuck implements Random {
  const NoLuck();
  Never _asked() => throw StateError('the leaf of a day asked the phone for luck');
  @override
  bool nextBool() => _asked();
  @override
  double nextDouble() => _asked();
  @override
  int nextInt(int max) => _asked();
}

String shells(Iterable<Shell> all) => [for (final s in all) s == Shell.live ? 'C' : 'V'].join();

/// Goes down the leaf of [day] looking at everything and playing nothing: [many] loads and
/// questions of each step.
List<Brought> unrolled(Day day, {int first = 0, int many = 4}) {
  final m = Match(GameMode.house, rng: const NoLuck(), day: day)..startRound(first: first);
  List<T> byRole<T>(List<T> two) => [two[first], two[1 - first]];
  String ask() => shells(byRole((m..houseTurn = true).houseAsks()));
  return [
    for (final step in Cellar.values)
      () {
        assert(m.depth == step);
        final loads = <String>[], items = <Item>[], asked = <String>[], again = <String>[];
        for (var i = 0; i < many; i++) {
          final info = (m..chamber.clear()).load();
          loads.add(shells(m.chamber));
          items.addAll(byRole(info.dealt).expand((d) => d).map((d) => d.$2));
        }
        // Everything was spent: a third of a kind would have to be something else.
        for (final tray in m.items) {
          tray.fillRange(0, tray.length, null);
        }
        for (var i = 0; i < many; i++) {
          asked.add(ask());
          m.houseTakesBack(lesson: true);
          again.add(ask());
          m
            ..lives.fillRange(0, 2, m.maxLives)
            ..flames = m.rowFlames
            ..houseFront(true, false);
        }
        if (step != Cellar.bottom) descend(m);
        return (loads: loads, items: items, asked: asked, again: again);
      }(),
  ];
}

/// The last flame of this step goes out, and nothing else happens.
void descend(Match m) => m
  ..houseTurn = false
  ..flames = 1
  ..chamber.clear()
  ..chamber.add(Shell.live)
  ..shoot(Match.house);

/// A line for each step of [leaf].
String told(List<Brought> leaf) => [
  for (final (i, (:loads, :items, :asked, :again)) in leaf.indexed)
    '${Cellar.values[i].name}: ${loads.join(' ')} | ${[for (final it in items) it.name].join(' ')} | ${asked.join(' ')} | ${again.join(' ')}',
].join('\n');

/// The first things that [Dice] of [seed] say, asked in every way there is.
List<Object> thrown(int seed) {
  final dice = Dice(seed), first = <Object>[for (var i = 0; i < 6; i++) dice.nextInt(1000000), dice.nextDouble(), for (var i = 0; i < 6; i++) dice.nextBool()];
  final cards = [for (var i = 0; i < 12; i++) i];
  dice.mix(cards);
  return [...first, ...cards];
}

/// One number for all of them: another leaf, or the same ones in another order, give another.
int stamp(Iterable<int> all) => all.fold(0, (h, x) => (h * 31 + x) % 1000003);

/// Says in a few lines everything that a leaf may ever bring. `test/game/day_test.dart` has
/// some of them written down, and a browser has to say the same: `docs/BALANCO.md`.
void main() {
  for (final seed in const [0, 1, 269, 0xFFFFFFFF, 36526100003]) {
    print('dados $seed: ${thrown(seed)}');
  }
  for (final day in const [Day(2027, 1, 1), Day(2028, 2, 29)]) {
    print('$day, folha ${day.leaf}\n${told(unrolled(day))}');
  }
  print('a parede: ${stamp(dayLeaves)}');
  const first = Day(2026, 1, 1);
  print('as ${dayLeaves.length} folhas, com 40 de cada coisa: ${stamp([for (var i = 0; i < dayLeaves.length; i++) stamp(told(unrolled(first + i, first: i % 2, many: 40)).codeUnits)])}');
  // Hour by hour on the clock of the phone, wherever it is and whatever is done to it in summer.
  final passed = {for (var h = 0; h < 24 * 1096; h++) Day.of(DateTime(2026, 1, 1, h))};
  print('os dias de 2026 a 2028, pelo relógio: ${passed.length}, ${passed.first} a ${passed.last}, ${stamp([for (final d in passed) d.leaf])}');
}
