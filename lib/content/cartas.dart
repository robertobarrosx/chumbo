import '../game/letters.dart';

/// Uma das sete cartas da gaveta. **Aqui mora o segredo do jogo**: `docs/CARTAS.md`.
///
/// Antes de mudar uma palavra, o que não pode quebrar:
/// - os corpos das seis primeiras começam com C, H, U, M, B, O;
/// - nas seis, alguém volta, promete voltar ou é esperado. É a letra da Mesa;
/// - todo dono tem sobrenome de árvore, e somam sete: a carta 5 tem dois;
/// - a carta 2 já diz "as primeiras letras", como quem não quer nada;
/// - a sétima é linha por linha, e a primeira letra de cada linha também se lê.
class Carta {
  const Carta({
    required this.envelope,
    required this.ano,
    required this.corpo,
    required this.assinatura,
    required this.presente,
    required this.regra,
    required this.sabor,
    required this.chegou,
    required this.linhaDaMesa,
    this.agora,
    this.capitular = true,
  });

  /// O endereço, igual nas duas pontas. Na sétima muda uma letra só.
  final String envelope;

  /// No alto da folha. Vazio na sétima: ali vai a data da noite em que foi aberta.
  final String ano;

  /// Até 45 palavras. `\n` começa outra linha na margem.
  final String corpo;

  /// "Sobrenome, ofício"
  final String assinatura;

  /// O presente, no verso: nome, a regra inteira e uma linha só pelo gosto.
  final String presente, regra, sabor;

  /// Na plaquinha, quando a carta chega. Até vinte letras, sem ponto.
  final String chegou;

  /// O que a Mesa diz quando a carta volta para a gaveta. Na sétima, só depois de um
  /// silêncio.
  final String linhaDaMesa;

  /// No cartão, quando o presente já vale nesta partida, como diz `Match.receive`. Relida
  /// na gaveta, não.
  final String? agora;

  /// A primeira letra do [corpo] sai grande, em bloco de madeira. Na sétima não: ela
  /// tomaria a margem das outras linhas.
  final bool capitular;
}

/// A data da sétima, no lugar do ano: "24 de dezembro". Guarde a da noite em que ela foi
/// aberta, para quem reler.
String dataDaCarta(DateTime noite) => '${noite.day == 1 ? '1º' : noite.day} de ${_meses[noite.month - 1]}';

const _meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', //
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];

/// `Gift.vest.carta.corpo`
extension CartaDe on Gift {
  Carta get carta => switch (this) {
    Gift.vest => const Carta(
      envelope: 'Para quem voltar',
      ano: '1911',
      corpo:
          'Cortei um confessionário e fiz esta mesa. Quatro pernas iguais. Uma encolheu com o peso do que ouviu. '
          'Do couro do banco fiz um colete, com tampa de fogão no peito. Quem levou não voltou. Fiz mais dois. '
          'Voltem, nem que seja para reclamar.',
      assinatura: 'Carvalho, marceneiro',
      presente: 'Colete caseiro',
      regra: 'O próximo tiro em você não apaga vela, venha de onde vier. Cheio amassa a chapa. Vazio solta a fivela.',
      sabor: 'Couro bom e uma tampa de fogão no peito.',
      chegou: 'Chegou carta',
      linhaDaMesa: 'Carvalho. Madeira boa. Digo, gente boa.',
      agora: 'Já está nas bandejas',
    ),
    Gift.tab => const Carta(
      envelope: 'Para quem voltar',
      ano: '1929',
      corpo:
          'Herdei o bar e uma caderneta que eu não sabia ler. Quem mais devia pagou com aula: as primeiras letras, '
          'toda noite, uma página por café. A dívida acabou em agosto. Eu já sabia ler. Não avisei. '
          'Quem deve volta.',
      assinatura: 'Pereira, do balcão',
      presente: 'Fiado',
      regra: 'Antes de jogar, escolham o que quem perder vai dever: uma tarefa para hoje. Na revanche, dobro ou nada.',
      sabor: 'Dinheiro eu não guardo. Palavra, sim.',
      chegou: 'Carta a cobrar',
      linhaDaMesa: 'Eu também aprendi a ler nessas noites.',
    ),
    Gift.watch => const Carta(
      envelope: 'Para quem voltar',
      ano: '1947',
      corpo:
          'Um relógio e um bilhete no balcão: já volto. Consertei em dois dias. Dou corda há onze anos. '
          'Da porta até esta cadeira são sete segundos. Toda noite eu conto de cabeça. '
          'Tirei os ponteiros: assim ainda não é tarde.',
      assinatura: 'Nogueira, relojoeira',
      presente: 'Relógio',
      regra: 'Os dois seguram e contam sete segundos de cabeça. Quem erra por mais perde a próxima vez.',
      sabor: 'Sem ponteiros, ninguém chega tarde.',
      chegou: 'Carta atrasada',
      linhaDaMesa: 'Eu também conto. Só não acerto.',
      agora: 'Já está nas bandejas',
    ),
    Gift.laws => const Carta(
      envelope: 'Para quem voltar',
      ano: '1962',
      corpo:
          'Mandei pôr na mesma algema dois irmãos que só trocavam chumbo. Quem falasse primeiro perdia. '
          'Às quatro da manhã perderam os dois. E a chave? Perdi também, eu disse. Estava no bolso. '
          'Na sexta voltaram, por livre e espontânea vontade.',
      assinatura: 'Pinheiro, delegado',
      presente: 'Duas leis',
      regra: 'Chumbo trocado: quem leva cheio devolve na hora. Silêncio: quem falar perde a vez. Saem na Lei da Casa.',
      sabor: 'Pinheiro assinou sem ler.',
      chegou: 'Chegou intimação',
      linhaDaMesa: 'Da chave eu não digo nada.',
      agora: 'As duas saem nesta partida',
    ),
    Gift.house => const Carta(
      envelope: 'Para quem voltar',
      ano: '1978',
      corpo:
          'Brigamos por sal, troco e janela aberta. Nesta mesa, nunca. A casa mirava e, sem combinar, '
          'uma pessoa entrava na frente. Só uma. (Sempre eu.) (Sempre eu.) Do outro lado não tinha ninguém. '
          'Voltamos toda noite para ver quem era.',
      assinatura: 'Oliveira e Oliveira, sócios',
      presente: 'A Casa Joga',
      regra: 'Vocês dois contra a Mesa. Cada lado vê o cartucho do outro, e só um entra na frente. Aqui ninguém fala nem faz sinal.',
      sabor: 'Eu não preciso de cadeira.',
      chegou: 'Carta a quatro mãos',
      linhaDaMesa: 'Eu estava lá. De que lado, não digo.',
      agora: 'E é para já',
    ),
    Gift.lawful => const Carta(
      envelope: 'Para quem voltar',
      ano: '1991',
      corpo:
          'Obrigatório limpar os pés. Proibido assobiar. Multei até a chuva, por entrar sem bater. '
          'São cento e onze artigos a tinta. O último está a lápis, porque nisso ninguém manda. '
          'Diz assim: voltem.',
      assinatura: 'Salgueiro, síndico',
      presente: 'Com leis',
      regra: 'Uma chave na escolha da mesa. Ligada, o Duelo e o Pavio Curto ganham uma lei nova a cada carga.',
      sabor: 'Salgueiro choraria de alegria.',
      chegou: 'Carta registrada',
      linhaDaMesa: 'Quem pede é Salgueiro. Eu não peço nada.',
      agora: 'Já vale nesta partida',
    ),
    Gift.owners => const Carta(
      envelope: 'Para quem voltou',
      ano: '',
      corpo:
          'Vou confessar: nunca houve dono.\n'
          'Os sete fui eu, com nome de árvore.\n'
          'Leiam as primeiras letras.\n'
          'Tudo para ver se alguém voltava.\n'
          'E vocês voltaram. Não foi por mim.\n'
          'Mesa só serve para pôr duas pessoas frente a frente. Levantem os olhos.',
      assinatura: 'Peroba, mesa',
      presente: 'O bar é de vocês',
      regra: 'Assinem com o polegar. Os dois nomes ficam gravados no latão desta mesa.',
      sabor: 'Estes ninguém lixa.',
      chegou: 'A última carta',
      linhaDaMesa: 'Não é nada. É cera.',
      capitular: false,
    ),
  };
}
