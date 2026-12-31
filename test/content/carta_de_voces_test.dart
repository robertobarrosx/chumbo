import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:flutter_test/flutter_test.dart';

/// As palavras da carta que a dupla escreve para si: docs/CARTAS.md, "A oitava".
void main() {
  const ana = 'Wanderleia', beto = 'Montenegro'; // o pior caso de largura
  const novas = [Fala.cartaDeVoces, Fala.cartaDeVocesLida, Fala.aberturaPapel];

  test('cada frase cabe onde vai', () {
    final noites = [for (var mes = 1; mes <= 12; mes++) dataDaCarta(DateTime(2026, mes, 28))];
    final medidas = {
      Limite.aviso: [
        CartaDeVoces.folha, CartaDeVoces.rodape, CartaDeVoces.convite, CartaDeVoces.dobrada, //
        CartaDeVoces.escreve(ana), CartaDeVoces.fecha(ana), CartaDeVoces.agora(ana),
        for (final n in const [0, 1, 9]) CartaDeVoces.falta(n),
        for (final n in const [1, 99]) CartaDeVoces.maco(n),
      ],
      Limite.cartaoTitulo: const [CartaDeVoces.titulo],
      Limite.dica: const [CartaDeVoces.perde, CartaDeVoces.vaiJunto],
      Limite.fala: [CartaDeVoces.guardada, for (final a in noites) for (final b in noites) CartaDeVoces.datas(a, b)],
      10: const [CartaDeVoces.pronto, CartaDeVoces.minhaVez, CartaDeVoces.rasgar, CartaDeVoces.ficar],
      8: const [CartaDeVoces.lacrem],
    };
    for (final MapEntry(key: ate, value: frases) in medidas.entries) {
      for (final s in frases) {
        expect(s.length, lessThanOrEqualTo(ate), reason: s);
      }
    }
  });

  test('quanto falta, e de quando a quando ela dormiu', () {
    expect([for (final n in const [0, 1, 9]) CartaDeVoces.falta(n)], ['Só falta vocês voltarem', 'Falta 1 partida de vocês', 'Faltam 9 partidas de vocês']);
    expect([for (final n in const [1, 3]) CartaDeVoces.maco(n)], ['Uma carta de vocês, já lida', '3 cartas de vocês, já lidas']);
    expect(CartaDeVoces.datas('2 de outubro', '24 de dezembro'), 'Dormiu na gaveta de 2 de outubro a 24 de dezembro.');
    expect(CartaDeVoces.datas('3 de maio', '3 de maio'), 'Escrita e lida em 3 de maio.', reason: 'escrita de madrugada, lida à noite');
  });

  // A folha em branco aparece com a primeira carta da casa. A confissão é a sétima.
  test('antes da sétima, nada aqui conta quem escreveu as outras', () {
    final conta = RegExp(r'\bfui eu\b|\bminhas?\b|não escrevi|\bdonos?\b|árvore', caseSensitive: false);
    for (final s in [
      for (final f in novas) ...falas[f]!.where((l) => !l.contains('|')),
      CartaDeVoces.folha, CartaDeVoces.titulo, CartaDeVoces.convite, CartaDeVoces.dobrada, CartaDeVoces.guardada, CartaDeVoces.falta(0), //
    ]) {
      expect(s, isNot(matches(conta)), reason: s);
    }
    expect(CartaDeVoces.rodape, matches(conta), reason: 'este só existe com as sete abertas');

    final v = VozDaMesa(const [ana, beto], rng: Random(1)), outubro = DateTime(2026, 10, 2), natal = DateTime(2026, 12, 24);
    Set<String> diz({DateTime? confissao, DateTime? anterior}) => {for (var i = 0; i < 40; i++) v.cartaDeVoces(confissao: confissao, anterior: anterior).texto};
    final comuns = {for (final l in falas[Fala.cartaDeVoces]!) if (!l.contains('|')) l};
    expect(diz(), comuns);
    expect(diz(anterior: outubro), comuns);
    expect(diz(confissao: outubro), {'Esta não fui eu.'});
    expect(diz(confissao: natal, anterior: outubro), {'Esta não fui eu.'}, reason: 'leram uma das suas antes de abrir a sétima');
    expect(diz(confissao: outubro, anterior: natal), comuns, reason: 'uma vez só');
    expect(Gift.owners.carta.corpo, contains('Os sete fui eu'), reason: 'é a isto que ela responde');
  });

  test('a notícia do papel: cada linha diz sozinha o que há e onde, e não manda ninguém fazer nada', () {
    for (final l in falas[Fala.aberturaPapel]!) {
      expect(l, allOf(contains('gaveta'), matches(RegExp('papel|folha', caseSensitive: false))), reason: 'só uma delas se ouve: $l');
      expect(l, isNot(matches(RegExp(r'escrev|\b(abram|peguem|vejam|usem|olhem|contem)\b', caseSensitive: false))), reason: l);
    }
  });

  test('depois de lerem, a Mesa não comenta o que leram nem pede emoção', () {
    for (final l in falas[Fala.cartaDeVocesLida]!) {
      expect(l, isNot(matches(RegExp(r'chor|lágrima|emo[cç]|lind|bonit|amor|saudade|abra[cç]|beij|cora[cç]', caseSensitive: false))), reason: l);
    }
    // O palco segura cada uma por dois segundos e oito.
    for (final f in const [Fala.cartaDeVoces, Fala.cartaDeVocesLida]) {
      for (final l in falas[f]!) {
        expect(Dito(f, l.split('|').last, null).tempo, lessThan(2.8), reason: l);
      }
    }
  });
}
