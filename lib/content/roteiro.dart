/// Todo o texto de CHUMBO. Dart puro, sem Flutter: importe só este arquivo.
///
/// - `voz.dart`: [VozDaMesa], que ouve as regras e escolhe a fala certa, e a
///   frase de [abertura].
/// - `falas.dart`: [Fala], [Olhar] e [Narrador], os baralhos por baixo dela.
/// - `linhas.dart`: [falas] e [perguntas], tudo o que a Mesa sabe dizer.
/// - `modos.dart`: textos dos modos e das leis de `chaos`.
/// - `fim.dart`: [golpeFinal], os títulos de fim de partida e o que se manda para alguém
///   depois da descida do dia.
/// - `apelidos.dart`: a coleção dos títulos, que viram tachas na coronha da arma.
/// - `itens.dart`: nome, efeito e sabor de cada item.
/// - `porao.dart`: os degraus do porão da casa, um por regra nova.
/// - `cartas.dart`: as sete cartas da gaveta. Conta o segredo do jogo.
/// - `carta_de_voces.dart`: a oitava, que cada dupla escreve: [CartaDeVoces].
/// - `rotulos.dart`: rótulos, avisos, "como jogar", dicas, apelidos em pares e os dias da folhinha.
///
/// As regras de voz estão em `docs/ROTEIRO.md`.
library;

export 'apelidos.dart';
export 'carta_de_voces.dart';
export 'cartas.dart';
export 'falas.dart';
export 'fim.dart';
export 'itens.dart';
export 'linhas.dart';
export 'modos.dart';
export 'porao.dart';
export 'rotulos.dart';
export 'voz.dart';

/// Tamanhos máximos, em caracteres, que a interface pode assumir. O teste
/// `test/content/roteiro_test.dart` garante cada um deles.
abstract final class Limite {
  /// Nome de quem joga. O campo de texto deve cortar aqui.
  static const nome = 10;

  /// Fala da Mesa e frase do golpe final, já com os nomes no lugar.
  static const fala = 64;

  /// Fala que divide a tela com outra coisa, com os nomes: Palitinho, Corda, Venda,
  /// a carta da lei e o saque que ninguém solta. Dá para ler num relance.
  static const falaCena = 30;

  static const itemNome = 14, itemEfeito = 60, itemSabor = 60;
  static const cartaoTitulo = 22, cartaoCorpo = 120;

  /// Uma dica tem, além disso, no máximo oito palavras, como toda ordem.
  static const dica = 46;
  static const aviso = 40;
  static const tituloNome = 22, tituloMotivo = 60;
  static const modoNome = 16, modoGancho = 34, modoDescricao = 110, modoLinha = 46;
  static const leiNome = 16, leiFrase = 44, leiDetalhe = 90;

  /// A regra de um presente, no cartão que vem com a carta.
  static const presenteRegra = 120;

  /// O que fica valendo, da lista da casa ou da linha em branco: o campo corta aqui.
  static const aposta = 26;

  /// O que se escreve num anel de polegar, e cada linha da placa do nome, que tem duas.
  static const anel = 12, placa = 20;

  /// Embaixo da marca, na lousa das disputas.
  static const lousa = 38;

  /// Um degrau do porão.
  static const degrauNome = 14, degrauRegra = 44, degrauSabor = 40;
}
