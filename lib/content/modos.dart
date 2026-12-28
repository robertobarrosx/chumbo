import '../game/rules.dart';

class TextoModo {
  const TextoModo(
    this.nome,
    this.gancho,
    this.descricao,
    this.primeiraVez, {
    required this.duracao,
    this.seloFrente = false,
  });

  final String nome;

  /// Uma linha para o cartaz do modo.
  final String gancho;
  final String descricao;

  /// Três regras. Na primeira vez em cada modo, aparecem dos dois lados
  /// enquanto as velas acendem.
  final List<String> primeiraVez;
  final String duracao;

  /// Mostra "Melhor frente a frente" a quem joga lado a lado.
  final bool seloFrente;
}

/// `GameMode.bluff.texto.nome`
extension TextoDoModo on GameMode {
  TextoModo get texto => textosModo[this]!;
}

const textosModo = <GameMode, TextoModo>{
  GameMode.classic: TextoModo(
    'Duelo',
    'A sorte carrega. Você aponta.',
    'O jogo como a casa serve: conte os cartuchos, use o que tiver na bandeja e decida em quem apontar.',
    [
      'Cheio apaga uma vela. Vazio, só o susto.',
      'Vazio em você: jogue de novo.',
      'Melhor de três. Cada rodada traz mais itens.',
    ],
    duracao: '5 a 10 min',
  ),
  GameMode.quick: TextoModo(
    'Pavio Curto',
    'Demorou, a arma vira para você.',
    'Rodadas curtas, com um pavio aceso para cada decisão. Quem pensa demais vira alvo da própria vez.',
    [
      'Cada decisão tem o seu pavio.',
      'Acabou, a arma vira para você.',
      'Fale, distraia, provoque. Só não encoste.',
    ],
    duracao: '3 a 6 min',
  ),
  GameMode.bluff: TextoModo(
    'Olho no Olho',
    'Rival carrega. Você acredita?',
    'Sem sorte nenhuma. Quem carrega dá a palavra, e pode mentir. Quem está na frente decide se acredita.',
    [
      'Carregue em segredo. Dê a sua palavra.',
      'Quem ouviu encara ou devolve.',
      'Devolver vazio custa uma vela. Calar também.',
    ],
    duracao: '3 a 5 min',
    seloFrente: true,
  ),
  GameMode.chaos: TextoModo(
    'Lei da Casa',
    'Cada carga, uma lei nova.',
    'A cada carga, a casa vira uma carta e muda as regras. Girem o celular, segurem firme, obedeçam.',
    [
      'Cada carga traz uma lei.',
      'A lei vale até a arma esvaziar.',
      'Leiam em voz alta. Depois não reclamem.',
    ],
    duracao: '4 a 8 min',
  ),
  GameMode.wager: TextoModo(
    'Duvido',
    'Quantos cliques você aguenta?',
    'Um cheio entre os vazios e um leilão: diga quantos cliques aguenta, ou duvide de quem disse.',
    [
      'Só um cheio na arma. Espie um cartucho.',
      'Diga quantos cliques aguenta, ou duvide.',
      'Cumpriu? Quem duvidou paga a vela.',
    ],
    duracao: '2 a 4 min',
  ),
  // Só depois da carta 5. Aqui não há rival: vale o nome da pessoa, e o par é "a dupla".
  GameMode.house: TextoModo(
    'A Casa Joga',
    'Vocês dois contra mim.',
    'Apaguem as chamas azuis da casa antes que alguém fique no escuro. Aqui ninguém fala nem faz sinal.',
    [
      'Cheio na casa apaga chama. São duas fileiras.',
      'Cada lado vê o cartucho do outro. Só um entra.',
      'Aqui ninguém fala nem faz sinal.',
    ],
    duracao: '4 a 7 min',
    seloFrente: true,
  ),
};

/// Uma carta de `chaos`.
class TextoLei {
  const TextoLei(this.nome, this.frase, this.detalhe);

  final String nome;

  /// O que se lê em voz alta quando a carta vira.
  final String frase;

  /// A letra miúda, para quem toca no selo e relê com calma.
  final String detalhe;
}

/// `Law.vira.texto.frase`
extension TextoDaLei on Law {
  TextoLei get texto => textosLei[this]!;
}

const textosLei = <Law, TextoLei>{
  Law.dobro: TextoLei(
    'Dose dupla',
    'Todo cheio apaga duas velas.',
    'Vale para qualquer tiro. Serrar o cano não soma: o máximo é dois.',
  ),
  Law.fartura: TextoLei(
    'A casa paga',
    'Uma vela e dois itens para cada lado.',
    'Já foi servido. O resto da carga segue as regras de sempre.',
  ),
  Law.garrafa: TextoLei(
    'Garrafa',
    'A arma gira e escolhe quem leva.',
    'Itens, só antes de girar. Se for vazio em quem girou, a vez continua.',
  ),
  Law.apagao: TextoLei(
    'Apagão',
    'Ninguém sabe o que entrou.',
    'Só o total é público. Quantos cheios, nem a conta sabe.',
  ),
  Law.decor: TextoLei(
    'De cor',
    'A ordem é esta. Decorem agora.',
    'A ordem passou uma vez só. Vale contar nos dedos.',
  ),
  Law.indenizacao: TextoLei(
    'Indenização',
    'Perdeu vela num tiro, ganhou dois itens.',
    'Só paga a quem ainda tem vela, e se couber na bandeja.',
  ),
  Law.trocada: TextoLei(
    'Mão trocada',
    'Só valem os itens do outro lado.',
    'Use a bandeja da frente, com efeito para você. A sua fica trancada.',
  ),
  Law.saque: TextoLei(
    'Saque',
    'A vez é de quem soltar primeiro.',
    'Sempre que a vez passaria, há um saque. Vazio em si ainda joga de novo.',
  ),
  Law.firme: TextoLei(
    'Mão firme',
    'Polegar na marca. Tremeu no tiro, apagou.',
    'Um polegar de cada pessoa. Soltar no susto apaga uma vela, nunca a última.',
  ),
  Law.vira: TextoLei(
    'Vira a mesa',
    'Girem o celular. Tudo muda de mãos.',
    'Tudo na mesa mudou de mãos: velas, itens, algemas. A vez não mudou.',
  ),
  // Estas duas vêm na carta 4.
  Law.troco: TextoLei(
    'Chumbo trocado',
    'Quem leva cheio devolve na hora.',
    'A arma gira sozinha e dispara o cartucho seguinte em quem atirou. Uma vez por tiro.',
  ),
  Law.silencio: TextoLei(
    'Silêncio',
    'Quem falar perde a vez.',
    'Quem espera acusa uma vez por carga, no FALOU. A Mesa acredita. Reclamar é falar.',
  ),
};
