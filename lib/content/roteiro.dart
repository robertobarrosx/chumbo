/// Todo o texto de CHUMBO. Dart puro, sem Flutter: importe só este arquivo.
///
/// - `voz.dart`: [VozDaMesa], que ouve as regras e escolhe a fala certa, e a
///   frase de [abertura].
/// - `falas.dart`: [Fala], [Olhar] e [Narrador], os baralhos por baixo dela.
/// - `linhas.dart`: [falas] e [perguntas], tudo o que a Mesa sabe dizer.
/// - `modos.dart`: textos dos modos e das leis de `chaos`.
/// - `fim.dart`: [golpeFinal] e os títulos de fim de partida.
/// - `itens.dart`: nome, efeito e sabor de cada item.
/// - `rotulos.dart`: rótulos, avisos, "como jogar", dicas e apelidos.
///
/// As regras de voz estão em `docs/ROTEIRO.md`.
library;

export 'falas.dart';
export 'fim.dart';
export 'itens.dart';
export 'linhas.dart';
export 'modos.dart';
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

  static const itemNome = 12, itemEfeito = 60, itemSabor = 60;
  static const cartaoTitulo = 22, cartaoCorpo = 120;

  /// Uma dica tem, além disso, no máximo oito palavras, como toda ordem.
  static const dica = 46;
  static const aviso = 40;
  static const tituloNome = 22, tituloMotivo = 60;
  static const modoNome = 16, modoGancho = 34, modoDescricao = 110, modoLinha = 46;
  static const leiNome = 16, leiFrase = 44, leiDetalhe = 90;
}
