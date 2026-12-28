import 'dart:io';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/stage/tacks.dart';
import 'package:flutter_test/flutter_test.dart';

/// A coleção de apelidos e a coronha têm de contar a mesma história que `fim.dart`.
void main() {
  final fonte = File('lib/content/fim.dart').readAsStringSync();
  List<String> nomes(String de, String ate) {
    final a = fonte.indexOf(de), b = fonte.indexOf(ate, a);
    expect(a, greaterThan(0), reason: de);
    expect(b, greaterThan(a), reason: ate);
    return [
      for (final m in RegExp(r"Titulo\('([^']+)'").allMatches(fonte.substring(a, b))) m[1]!,
    ];
  }

  test('todo apelido que a Mesa sabe dar está na coleção, na raridade em que é procurado', () {
    final [noite, fundo, ...contraACasa] = [...nomes('List<Titulo> facanhasDaDupla', '\n];'), ...nomes('Titulo apelidoDaDupla', '\n}\n')];
    final medio = nomes('// De vez em quando', '// Toda noite tem'), comum = nomes('// Toda noite tem', '\n}\n');
    final partes = {
      Raridade.raro: [...nomes('// Uma vez na vida', '// De vez em quando'), fundo, noite],
      Raridade.medio: medio,
      Raridade.comum: comum,
      // Contra a casa também se ganham alguns de outra mesa. A tacha é a de lá.
      Raridade.dupla: [for (final n in contraACasa) if (!medio.contains(n) && !comum.contains(n)) n],
    };
    for (final MapEntry(key: r, value: dados) in partes.entries) {
      expect(apelidos[r]!.toSet(), dados.toSet(), reason: r.name);
      expect(apelidos[r], hasLength(dados.toSet().length), reason: 'repetido em ${r.name}');
    }
    final todos = [for (final l in apelidos.values) ...l];
    expect(todos.toSet(), hasLength(totalDeApelidos));
    expect(doSol, unorderedEquals([noite, fundo]), reason: 'sem um deles, ninguém viu o sol aqui');
  });

  test('a coronha tem um lugar para cada um, e eles cabem lado a lado', () {
    expect(tackPlaces, hasLength(totalDeApelidos));
    expect(desenhos.values.last, totalDeApelidos);
    for (final (i, a) in tackPlaces.indexed) {
      expect(stockPart.deflate(9).contains(a), isTrue, reason: '$i');
      for (final b in tackPlaces.take(i)) {
        expect((a - b).distance, greaterThan(13), reason: 'cabeças de 13 pixels, $a e $b');
      }
    }
  });

  test('a Mesa prefere um que nunca deu, mas não esconde o que é uma vez na vida', () {
    final cabem = [for (final n in ['Virou a Mesa', 'Deu Zebra', 'Por um Triz', 'Na Mosca']) Titulo(n, '')];
    String escolhe(int pula, Set<String> dados) => escolheApelido(cabem.skip(pula).toList(), dados.contains).nome;
    expect(escolhe(0, {}), 'Virou a Mesa');
    expect(escolhe(0, {'Virou a Mesa'}), 'Virou a Mesa');
    expect(escolhe(1, {}), 'Deu Zebra');
    expect(escolhe(1, {'Deu Zebra'}), 'Por um Triz');
    expect(escolhe(1, {'Deu Zebra', 'Por um Triz'}), 'Na Mosca');
    expect(escolhe(1, {'Deu Zebra', 'Por um Triz', 'Na Mosca'}), 'Deu Zebra', reason: 'sem novidade, o mais raro');
  });

  test('quando um desenho fecha, a Mesa diz qual, e só nessa hora', () {
    final voz = VozDaMesa(const ['Brasa', 'Cinza']);
    final proprias = {for (final l in falas[Fala.tacha]!) if (l.startsWith('caso=')) l.split('|').last};
    expect(proprias, hasLength(desenhos.length));
    for (final d in desenhos.entries) {
      final diz = falas[Fala.tacha]!.singleWhere((l) => l.startsWith('caso=${d.key}|')).split('|').last;
      expect({for (var i = 0; i < 12; i++) voz.tachas(d.value - 2, d.value).texto}, contains(diz), reason: d.key);
      expect({for (var i = 0; i < 40; i++) voz.tachas(d.value - 3, d.value - 1).texto}, isNot(contains(diz)), reason: 'ainda falta uma para ${d.key}');
    }
    expect({for (var i = 0; i < 40; i++) voz.tachas(40, 42).texto}.intersection(proprias), isEmpty, reason: 'no meio da beirada, nada se fecha');
  });
}
