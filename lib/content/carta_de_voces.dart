/// A oitava carta, que a casa não escreve: uma linha de cada pessoa para a outra, a lápis,
/// lacrada numa noite e devolvida noutra (`docs/CARTAS.md`, "A oitava"). As regras dela estão
/// em `Own`, em `lib/game/ledger.dart`.
library;

import 'cartas.dart';

abstract final class CartaDeVoces {
  // ---------------------------------------------------------------- na gaveta

  /// A folha em branco com o lápis em cima, para quem só ouve a tela. Até 40.
  static const folha = 'Uma folha em branco e um toco de lápis';

  /// No pé da gaveta, com as sete cartas da casa abertas e a folha no lugar da próxima. Só aí,
  /// porque diz de quem eram as outras. Com a da dupla já lacrada, quem serve é
  /// `Rotulo.gavetaCompleta`. Até 40.
  static const rodape = 'Acabaram as minhas. Agora é com vocês.';

  /// O mesmo pé, enquanto a dupla nunca escreveu: que há papel, e as partidas que faltam para a
  /// próxima carta da casa. Até 40.
  static String temPapel(int n) => switch (n) {
    0 => 'Tem papel. Carta na próxima partida',
    1 => 'Tem papel. Próxima carta em 1 partida',
    _ => 'Tem papel. Próxima carta em $n partidas',
  };

  /// No envelope lacrado, a lápis.
  static String envelope(String a, String b) => '$a e $b';

  /// No pé da gaveta, quando alguém toca nele: partidas da dupla que faltam. Em zero ela espera a
  /// próxima, que pode ser só noutra noite. Até 40.
  static String falta(int n) => switch (n) {
    0 => 'Só falta vocês voltarem',
    1 => 'Falta 1 partida de vocês',
    _ => 'Faltam $n partidas de vocês',
  };

  /// O maço das que já foram lidas, para quem só ouve a tela. Até 40.
  static String maco(int n) => n == 1 ? 'Uma carta de vocês, já lida' : '$n cartas de vocês, já lidas';

  /// Embaixo de uma delas: a noite em que foi escrita e a noite em que foi lida. A que se escreve
  /// de madrugada pode ser lida no mesmo dia, e uma dupla que só se vê no Natal lê no outro. As
  /// datas não dizem o ano: quando ele passa, a frase diz. Até 64.
  static String datas(DateTime escrita, DateTime lida) {
    final de = dataDaCarta(escrita), a = dataDaCarta(lida), voltou = (lida.month, lida.day) == (escrita.month, escrita.day);
    if (voltou) return lida.year == escrita.year ? 'Escrita e lida em $a.' : 'Dormiu na gaveta de um $de a outro.';
    return lida.isAfter(DateTime(escrita.year + 1, escrita.month, escrita.day)) ? 'Mais de um ano na gaveta, de $de a $a.' : 'Dormiu na gaveta de $de a $a.';
  }

  // ----------------------------------------------------------------- escrever

  /// Título da tela. Até 22.
  static const titulo = 'Uma linha de cada lado';

  /// Quem escreve, e o que faz a outra pessoa enquanto isso. Até 40 cada, sem contar o nome.
  static String escreve(String nome) => '$nome escreve.';
  static String fecha(String nome) => '$nome fecha os olhos.';

  /// No alto da folha, a lápis.
  static String para(String nome) => 'Para $nome,';

  /// Onde a linha vai, antes da primeira letra: continua [para]. Por isso não diz "você", que ali
  /// seria quem vai ler. Até 40.
  static const convite = 'uma verdade pequena, para outra noite';

  /// Botão que dobra a folha. Até 10.
  static const pronto = 'DOBRAR';

  /// A passagem do celular: de quem é a vez, e que ninguém leu nada, nem a Mesa, que leu todas as
  /// da casa. Até 40 cada, sem contar o nome.
  static String agora(String nome) => 'Agora o lápis é de $nome.';
  static const dobrada = 'A folha está dobrada. Nem eu li.';

  /// Botão de quem pegou o celular. Até 10.
  static const minhaVez = 'ESCREVER';

  /// Voltar no meio perde o que já foi escrito: aviso, até 46, e os dois botões, até 10.
  static const perde = 'Rasgar a folha? Ninguém vai saber o que dizia.';
  static const rasgar = 'RASGAR', ficar = 'FICAR';

  /// No anel dos dois polegares, em cima da cera. Até 8.
  static const lacrem = 'LACREM';

  /// Depois que a cera assenta. É a Mesa, e é promessa: `Fala.cartaDeVoces` cumpre. Até 64.
  static const guardada = 'Guardei. Devolvo quando esquecerem.';

  // --------------------------------------------------------------- caderneta

  /// Ao arrancar a página de uma dupla que tem carta, junto do aviso de sempre. Até 46.
  static const vaiJunto = 'As cartas de vocês vão junto. Lidas ou não.';
}
