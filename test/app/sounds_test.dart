import 'dart:io';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/game/modes.dart';
import 'package:flutter_test/flutter_test.dart';

/// A sound that is asked for by the wrong name, or that nobody loads, is only
/// silence: the game never complains. So this does.
void main() {
  final files = {
    for (final f in Directory('assets/audio').listSync())
      if (f.path.endsWith('.ogg')) f.uri.pathSegments.last.replaceAll('.ogg', ''),
  };
  final loaded = {
    for (final n in GameAudio.effects)
      if (!GameAudio.takes.containsKey(n)) n,
    for (final t in GameAudio.takes.values) ...t,
    ...GameAudio.loops,
    for (final m in GameMode.values) ...['music_${m.name}_a', 'music_${m.name}_b', 'music_${m.name}_t'],
    'music_last',
  };

  /// The names in the first argument of every call of one of [calls].
  Map<String, String> asked(String calls) {
    final names = <String, String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      for (final m in RegExp('\\b(?:$calls)\\(').allMatches(text)) {
        var depth = 0, end = m.end;
        while (end < text.length && !(depth == 0 && (text[end] == ',' || text[end] == ')'))) {
          if (text[end] == '(') depth++;
          if (text[end] == ')') depth--;
          end++;
        }
        for (final n in RegExp(r"'([a-z][a-z0-9_]*)'").allMatches(text.substring(m.end, end))) {
          names[n[1]!] = f.path;
        }
      }
    }
    return names;
  }

  test('every sound the game plays is one it loads', () {
    final played = asked('play');
    expect(played.length, greaterThan(80), reason: 'the search itself must work');
    expect({
      for (final MapEntry(key: n, value: at) in played.entries)
        if (!GameAudio.effects.contains(n) && !GameAudio.takes.containsKey(n)) n: at,
    }, isEmpty);
    expect(asked('sound').keys.toSet().difference({...GameAudio.effects, ...GameAudio.takes.keys}), isEmpty, reason: 'what the interface asks for by name');
    expect(asked('bed').keys.toSet().difference(GameAudio.beds.toSet()), isEmpty);
  });

  test('everything it loads is there, and nothing is there for nothing', () {
    expect(loaded.difference(files), isEmpty, reason: 'loaded, without a file');
    expect(files.difference(loaded), isEmpty, reason: 'in the package, but nobody loads it');
  });

  test('every table knows how long a bar of its music is', () {
    expect(GameAudio.bars.keys.toSet(), {for (final m in GameMode.values) m.name});
  });
}
