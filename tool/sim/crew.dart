import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'arena.dart';
import 'eval.dart';

/// Isolates in use at once. The machine is shared: never more than four.
const lanes = 4;

/// Runs [work] for every job number, [lanes] at a time, keeping the order.
Future<List<T>> spread<T>(int jobs, T Function(int job) work) async {
  final out = List<T?>.filled(jobs, null);
  var next = 0;
  Future<void> lane() async {
    while (next < jobs) {
      final job = next++;
      out[job] = await _run(work, job);
    }
  }

  await Future.wait([for (var i = 0; i < lanes && i < jobs; i++) lane()]);
  return out.cast<T>();
}

// Kept apart so the message sent to the isolate holds only [work] and [job].
Future<T> _run<T>(T Function(int) work, int job) => Isolate.run(() => work(job));

/// Weights of the learnt evaluation for [table], trained on first use.
///
/// Four learners play apart and are averaged after every lap. The cache is
/// keyed by the rules themselves, so editing a rule retrains the bots.
Future<Float64List> weightsFor(Table table, {int rounds = 24000, bool quiet = false}) async {
  final name = table.name, file = File('.dart_tool/chumbo_sim/$name-${_fingerprint(rounds)}.bin');
  if (file.existsSync()) return Float64List.sublistView(file.readAsBytesSync());
  final clock = Stopwatch()..start();
  var w = Float64List(Eval.size);
  const laps = [(.03, .015, .1), (.015, .006, .06), (.006, .002, .03), (.002, .0005, .02)];
  for (var lap = 0; lap < laps.length; lap++) {
    final (from, to, noise) = laps[lap];
    final start = w, each = rounds ~/ laps.length ~/ lanes;
    final all = await spread(
      lanes,
      (j) => train(table, each, 1000 * lap + j, weights: start, rate: from, floor: to, noise: noise),
    );
    w = Float64List(Eval.size);
    for (final one in all) {
      for (var i = 0; i < w.length; i++) {
        w[i] += one[i] / all.length;
      }
    }
  }
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(Uint8List.sublistView(w));
  if (!quiet) stderr.writeln('bots de $name treinados em ${clock.elapsed.inSeconds} s');
  return w;
}

/// Files that cannot change how a round is played or learnt.
const _harmless = ['ledger', 'sim.dart', 'pace', 'exact', 'bluff', 'wager', 'house', 'cellar', 'letters', 'nicknames', 'day', 'leaf', 'leaves'];

/// FNV-1a over everything that changes what a bot should learn.
String _fingerprint(int rounds) {
  var h = 0xcbf29ce484222325 ^ rounds;
  final sources = [
    ...Directory('lib/game').listSync(),
    ...Directory('tool/sim').listSync(),
  ].whereType<File>().where((f) => !_harmless.any(f.path.contains)).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in sources) {
    for (final c in f.readAsBytesSync()) {
      h = (h ^ c) * 0x100000001b3;
    }
  }
  return h.toUnsigned(60).toRadixString(36);
}
