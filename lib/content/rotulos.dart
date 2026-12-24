import '../game/rules.dart';

/// Rótulos e avisos da interface. Em maiúsculas, o que é carimbo ou botão da
/// mesa; o resto é frase comum.
abstract final class Rotulo {
  // Título
  static const jogo = 'CHUMBO';
  static const lema = 'Duas cadeiras. Uma conta.';
  static const tocarParaEntrar = 'Toque para sentar';

  // Menu
  static const jogar = 'Jogar';
  static const modos = 'Modos de jogo';
  static const comoJogar = 'Como jogar';
  static const caderneta = 'Caderneta';
  static const opcoes = 'Opções';
  static const creditos = 'Créditos';
  static const voltar = 'Voltar';
  static const confirmar = 'Confirmar';
  static const cancelar = 'Cancelar';
  static const fechar = 'Fechar';

  // Antes da partida
  static const quemSenta = 'Quem senta à mesa?';
  static const desteLado = 'Deste lado';
  static const doOutroLado = 'Do outro lado';
  static const seuNome = 'Seu nome';
  static const sortearNomes = 'Sortear apelidos';
  static const visita = 'Visita';
  static const visitaDetalhe = 'Sem nomes, nada entra na caderneta';
  static const frenteAFrente = 'Frente a frente';
  static const ladoALado = 'Lado a lado';
  static const melhorFrente = 'Melhor frente a frente';
  static const deitarCelular = 'Deitem o celular entre vocês';
  static const guardanapo = 'Um guardanapo embaixo segura.';

  /// As três regras de quem divide uma mesa.
  static const etiqueta = [
    'Fale à vontade.',
    'Toque só no seu lado.',
    'Quem espia usa a mão. Quem espera olha para a pessoa.',
  ];
  static String revanchePendente(String nome) => '$nome tem uma revanche a cobrar';
  static String escolhe(String nome) => '$nome escolhe';

  // Saque
  static const segure = 'SEGURE';

  /// No anel, no lugar de [segure], assim que o clarão vem.
  static const solte = 'SOLTE';
  static const soltemNoClarao = 'SOLTEM NO CLARÃO';
  static const umDedoSo = 'UM DEDO SÓ';
  static const queimou = 'QUEIMOU';
  static const empate = 'NO MESMO SEGUNDO';
  static const saqueComeca = 'Você começa';

  // Mesa
  static const suaVez = 'Sua vez';
  static String vezDe(String nome) => 'Vez de $nome';

  /// "EM CINZA": o alvo pelo nome, sem escolher entre "no" e "na".
  static String em(String nome) => 'EM ${nome.toUpperCase()}';
  static const emRivalDetalhe = 'A vez passa';
  static const emVoce = 'EM VOCÊ';
  static const emVoceDetalhe = 'Vazio: jogue de novo';
  static const atirarNoRival = 'Segure para atirar no rival';
  static const atirarEmSi = 'Segure para atirar em si';
  static const soltarCancela = 'Solte para desistir';
  static const usar = 'USAR';
  static const guardar = 'GUARDAR';
  static const espiar = 'Segure e cubra com a mão';
  static const espiarCobrir = 'Cubra com a mão';
  static const espiarSoltar = 'Solte para esconder';
  static const naoOlhe = 'Rival, olhe para o lado';
  static const algemado = 'Mãos presas';
  static const canoSerrado = 'Cano serrado';
  static const novaCarga = 'Nova carga';
  static const cheio = 'CHEIO';
  static const vazio = 'VAZIO';
  static const decisiva = 'Rodada decisiva';
  static String rodada(int n) => 'Rodada $n';

  /// "3 cheios, 1 vazio"
  static String carga(int cheios, int vazios) =>
      '${_conta(cheios, 'cheio', 'cheios')}, ${_conta(vazios, 'vazio', 'vazios')}';

  /// "5 CARTUCHOS", quando só o total é público.
  static String cartuchos(int n) => _conta(n, 'CARTUCHO', 'CARTUCHOS');

  /// "1 vela", "4 velas"
  static String velas(int n) => _conta(n, 'vela', 'velas');

  /// O que a lupa e a venda mostram: um par de `ItemResult.seen`.
  static String espiada(Shell s, int posicao) =>
      '${posicao <= 1 ? 'No cano' : '$posicaoº cartucho'}: ${s == Shell.live ? cheio : vazio}';

  // Itens de duas pessoas. Um par de textos é uma ordem enorme em duas metades: na
  // lousa, uma de cada lado da marca; no pano, uma sobre a outra.

  /// Estado da faixa do nome enquanto os dois lados agem: a vez não é de ninguém.
  static const valendo = 'Valendo';

  // Palitinho
  /// Para quem usou. O outro lado lê [imparEhSeu].
  static const parEhSeu = 'PAR É SEU';
  static const imparEhSeu = 'ÍMPAR É SEU';
  static const mostreDedos = 'Uma mão faz parede. Ponha 1 ou 2 dedos.';
  static const pronto = 'PRONTO';

  /// Três dedos no campo apagam o [pronto].
  static const dedosDemais = 'Só 1 ou 2 dedos';

  /// No meio da mesa, junto do número. Só quando os dois lados mostraram: quem não
  /// mostra perde, e a conta diria outra coisa.
  static const par = 'PAR';
  static const impar = 'ÍMPAR';

  /// No lugar da conta, quando nenhum lado mostrou.
  static const ninguem = 'NINGUÉM';

  /// No campo de quem não mostrou um dedo nem dois, e aí sem a conta.
  static const naoMostrou = ('NÃO', 'MOSTROU');

  /// O que deu, em cada lado.
  static const voceLeva = 'Você leva um item';
  static const levaDeVoce = 'Você perde um item';
  static const ninguemLeva = 'Ninguém leva nada';

  /// No cartão de um item de rival, onde seria [usar].
  static const levar = 'LEVAR';

  // Corda
  static const segureCorda = ('SEGURE', 'A CORDA');
  static const ja = 'JÁ!';
  static const bataDedo = ('BATA', 'O DEDO');
  static const ritmo = 'Ponta do dedo. Ritmo, não força.';

  /// Na sorte, no lugar de [ritmo]: ninguém puxa.
  static const armaGira = 'A arma escolhe';

  /// Empate, nos dois lados.
  static const cordaPartiu = ('A CORDA', 'PARTIU');

  /// No campo de quem não veio, ou nos dois se ninguém veio.
  static const naoSegurou = ('NÃO', 'SEGUROU');

  // Venda, no lado de rival
  static const fecheOsOlhos = ('FECHE', 'OS OLHOS');
  static const dedoAteOSino = 'Dedo aqui até o sino';
  static const olhosFechados = ('OLHOS', 'FECHADOS');
  static const podeOlhar = ('PODE', 'OLHAR');

  /// Na sorte, no lugar de [fecheOsOlhos].
  static const olheParaOLado = ('OLHE PARA', 'O LADO');

  // Venda, no lado de quem usou
  static const espereFechar = 'Espere rival fechar os olhos';
  static const segureEcubra = 'Segure o olho e cubra';
  static const tirouDedo = 'Rival soltou. Espere voltar';

  // Quem espera cobra quem demora
  static const cobrar = 'COBRAR';
  static const cobrarDetalhe = 'Segure: pavio de $claimFuseSeconds segundos';

  /// Com [tocarParaAtirar] ligado.
  static const cobrarToque = 'Toque: pavio de $claimFuseSeconds segundos';

  // Olho no Olho
  static const ehCheio = 'É CHEIO';
  static const ehVazio = 'É VAZIO';
  static const palavraDetalhe = 'Diga em voz alta';
  static String palavraDe(String nome) => 'Palavra de $nome';
  static const encaro = 'ENCARO';
  static const encaroDetalhe = 'Se for cheio, você paga';
  static const devolvo = 'DEVOLVO';
  static const devolvoDetalhe = 'Se for vazio, você paga';
  static const mentiu = 'MENTIU';
  static const verdade = 'FALOU A VERDADE';
  static const semPalavra = 'SEM PALAVRA';
  static const semOlhar = 'CARREGOU SEM OLHAR';
  static const valeDuas = 'Esta troca vale duas velas';

  // Lei da Casa
  static const girar = 'GIRAR';
  static const girarDetalhe = 'A arma escolhe quem leva';
  static const maoNaMarca = 'SEGURE FIRME';
  static const girem = 'GIREM E SEGUREM';

  /// Lado a lado, no lugar da frase de `Law.vira`: ninguém gira nada.
  static const viraLadoALado = 'Velas e itens mudam de lado.';

  // Duvido
  static String aguento(int n) => 'AGUENTO $n';
  static String aguentoDetalhe(int n) => n == 1 ? 'clique em você' : 'cliques em você';
  static String aguenta(String nome) => '$nome aguenta';
  static const duvido = 'DUVIDO';
  static const duvidoDetalhe = 'Se cumprir, você paga';
  static const puxar = 'PUXAR';
  static String puxarDetalhe(int n) => n == 1 ? 'Falta 1. Não tem volta' : 'Faltam $n. Não tem volta';
  static String faltam(int n) => n == 1 ? 'FALTA 1' : 'FALTAM $n';
  static const ultimaVelaAviso = 'ÚLTIMA VELA';

  // O que fazer agora, para a placa do nome: até duas linhas de vinte letras. Quem
  // espera também tem serviço.

  /// Saque, passo a passo: falta o seu polegar, falta o de rival, os dois seguram.
  static const fazMarca = 'Segure a sua marca';
  static const fazEsperarMarca = 'Falta o outro lado';
  static const fazSoltar = 'Solte no clarão';

  /// O clarão veio e ninguém soltou. Ele vale até alguém soltar.
  static const fazSoltarJa = 'Solte agora';
  static const fazAtirar = 'Use itens ou segure para atirar';
  static const fazSoAtirar = 'Segure em quem vai levar';

  /// Com [tocarParaAtirar] ligado, no lugar das duas de cima.
  static const fazAtirarToque = 'Use itens ou toque para mirar';
  static const fazSoAtirarToque = 'Toque em quem vai levar';

  /// As mesmas quatro na lei Garrafa, em que ninguém escolhe o alvo.
  static const fazGirar = 'Use itens ou segure para girar';
  static const fazSoGirar = 'Segure para girar';
  static const fazGirarToque = 'Use itens ou toque para girar';
  static const fazSoGirarToque = 'Toque para girar';

  /// Depois do primeiro toque, seja tiro, palavra ou lance.
  static const fazConfirmar = 'Toque de novo para confirmar';

  /// Quem tocou de leve num botão de segurar.
  static const fazSegurar = 'Segure até o fim';

  /// Com o cartão de um item aberto diante de quem decide.
  static const fazGuardar = 'Toque fora para guardar';
  static const fazEsperar = 'Olhe para a pessoa, não para a tela';

  /// Para quem espera, quando [cobrar] aparece.
  static const fazCobrar = 'Demora? Segure COBRAR';
  static const fazCobrarToque = 'Demora? Toque em COBRAR';

  /// Quem carrega, um passo de cada vez: ver, trocar, dar a palavra.
  static const fazVer = 'Segure o olho para ver';
  static const fazTrocar = 'Toque no olho troca o cartucho';
  static const fazDizer = 'Diga cheio ou vazio';
  static const fazVigiar = 'Vigie a mão de quem carrega';
  static const fazPerguntar = 'Leia a pergunta em voz alta';
  static const fazDecidir = 'Olhe bem. Encare ou devolva';
  static const fazResponder = 'Polegar na marca. Olho no olho.';
  static const fazEspiar = 'Segure o olho e cubra';
  static const fazAguardar = 'Falta o outro lado espiar';
  static const fazLance = 'Toque até onde você aguenta';
  static const fazPuxar = 'Um clique de cada vez';
  static const fazContar = 'Conte em voz alta';

  /// Palitinho: quem ganhou escolhe, e o outro lado espera.
  static const fazLevar = 'Toque no item que vai levar';
  static const fazPerder = 'Espere. Rival vai levar um item seu';

  // Avisos
  static const naoEhSuaVez = 'Não é a sua vez';
  static const agoraNao = 'Agora não';
  static const bandejaVazia = 'Nada na sua bandeja';
  static const bandejaCheia = 'Bandeja cheia, nada novo coube';
  static const esperePouco = 'Espere a arma parar';

  // Pausa
  static const pausa = 'Pausa';

  /// Nos dois lados, assim que alguém segura o prego com o pavio aceso. Nem sempre
  /// sai tiro: item, palavra e lance também são jogada.
  static const pausaDepoisDoTiro = 'A pausa vem depois da jogada';

  /// O mesmo, no meio de Palitinho, Corda ou Venda.
  static const pausaDepoisDaDisputa = 'A pausa vem depois da disputa';

  /// Nos dois lados, no meio de Palitinho ou Corda: o sistema do celular tirou os
  /// dedos da tela, como faz quem captura a tela com três deles. A disputa recomeça
  /// uma vez; na segunda, sai por sorteio.
  static const toqueCortado = 'O celular cortou o toque. De novo';
  static const toqueCortadoSorte = 'O toque caiu outra vez. Vai na sorte';
  static const voltarAoJogo = 'Voltar ao jogo';
  static const retomar = 'Dois polegares para voltar';
  static const recomecar = 'Recomeçar a partida';
  static const recomecarPergunta = 'Recomeçar? A partida atual se perde.';
  static const levantar = 'Levantar da mesa';
  static const levantarPergunta = 'Levantar agora? A partida se perde.';
  static const ficar = 'Ficar';

  // Opções
  static const efeitos = 'Efeitos sonoros';
  static const musica = 'Música';
  static const vibracao = 'Vibração';
  static const falasDaMesa = 'Falas da Mesa';
  static const tremor = 'Tremor de tela';
  static const clarao = 'Clarões fortes';
  static const claraoDetalhe = 'Desligue se luz piscando incomoda';
  static const textoMaior = 'Texto maior';

  /// Como se decidem o saque, o Palitinho e a Corda. Na sorte ninguém precisa de
  /// pressa nem de dedo, e a Venda só pede que rival olhe para o lado.
  static const disputas = 'Disputas';
  static const naMao = 'Na mão';
  static const naSorte = 'Na sorte';
  static const naMaoDetalhe = 'Saque, palitinho e corda no dedo';
  static const naSorteDetalhe = 'Saque, palitinho e corda no sorteio';
  static const tocarParaAtirar = 'Tocar em vez de segurar';
  static const tocarParaAtirarDetalhe = 'O primeiro toque mira, o segundo atira';
  static const maoEsquerda = 'Espiar com a mão esquerda';
  static const contagemSempre = 'Contagem sempre à vista';
  static const reverDicas = 'Mostrar as dicas de novo';
  static const dicasDeVolta = 'As dicas voltam na próxima partida';
  static const ligado = 'Ligado';
  static const desligado = 'Desligado';

  // Resultado
  static const venceu = 'VENCEU';
  static const perdeu = 'PAGA A CONTA';
  static String venceuRodada(String nome) => 'Rodada de $nome';
  static String venceuPartida(String nome) => '$nome venceu';
  static const revanche = 'REVANCHE';
  static const trocarModo = 'TROCAR MODO';
  static const trocarModoDetalhe = 'Quem perdeu escolhe';
  static const sair = 'SAIR';
  static const proximaRodada = 'Próxima rodada';
  static const placar = 'Placar';
  static const estatTiros = 'Tiros';
  static const estatVazios = 'Vazios em si';
  static const estatItens = 'Itens usados';
  static const estatDisputas = 'Disputas vencidas';
  static const estatDano = 'Velas apagadas';
  static const estatMentiras = 'Mentiras';
  static const estatMentirasColadas = 'Mentiras coladas';
  static const estatDemora = 'Maior demora';
  static const estatEstouros = 'Pavios estourados';

  // Caderneta
  static const cadernetaVazia = 'Nenhuma conta aberta. Por enquanto.';

  /// Na faixa de pano da caderneta, como em todo boteco.
  static const fiado = 'Fiado só amanhã';

  /// No alto da folha de itens de "Como jogar".
  static const osNoveItens = 'Os nove itens';
  static String seguidas(int n) => n == 1 ? '1 vitória' : '$n seguidas';
  static const melhorSequencia = 'Melhor sequência';
  static const saqueMaisRapido = 'Saque mais rápido';
  static const apagarPagina = 'Arrancar esta página';
}

String _conta(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';

class Cartao {
  const Cartao(this.titulo, this.corpo);
  final String titulo, corpo;
}

const comoJogar = <Cartao>[
  Cartao(
    'O celular é a mesa',
    'Deitem o celular entre vocês, uma pessoa em cada ponta. O lado da tela mais perto é o seu.',
  ),
  Cartao(
    'Cheio ou vazio',
    'A carga aparece, vocês contam, a arma embaralha. Vermelho é cheio. Osso com duas faixas é vazio.',
  ),
  Cartao(
    'Em quem atirar',
    'Segure em quem vai levar. Cheio apaga uma vela. Vazio em você, jogue de novo. No resto, a vez passa.',
  ),
  Cartao(
    'Os itens',
    'Usar item não gasta a vez: use quantos quiser antes de atirar. Palitinho, corda e venda chamam os dois lados.',
  ),
  Cartao(
    'Os segredos',
    'Lupa e venda mostram só a você. Cubra a tela com a mão, olhe, e depois conte o que quiser.',
  ),
  Cartao(
    'A última vela',
    'Quem fica sem velas perde a rodada. O modo escolhido diz quantas rodadas valem a partida.',
  ),
];

/// Regras da primeira partida, com até oito palavras. Cada uma sai impressa no
/// papel da Mesa uma única vez, no momento do seu comentário, e a piada espera.
/// Guarde as já vistas por [Enum.name].
enum Dica {
  /// Primeira carga à mostra: um cheio e dois vazios.
  carga('Contem agora. A arma embaralha.'),

  /// Para quem espera a decisão de rival pela primeira vez: tocar no couro da
  /// roleta bate na mesa, treme as chamas e não muda nada nas regras.
  batida('Bata no couro. Quem decide sente.'),

  /// Primeira vez que alguém soltou antes do disparo.
  soltou('Soltou, cancelou.'),

  /// Estas três valem para as duas pessoas, e saem nos dois lados.
  vazioEmSi('Vazio em si: a vez continua.'),
  vazioNoRival('Vazio em rival: a vez passa.'),
  cheio('Cheio apaga vela. Sem velas, acabou.'),

  /// Primeiros itens na bandeja.
  tocarItem('Toque num item para ver.'),

  /// Primeira lupa. A venda já traz a ordem na tela.
  espiada('Cubra com a mão e segure.'),
  serra('O corte vale para um tiro só.'),

  /// No lado de quem ficou de mãos presas.
  algemas('Você perde esta vez e se solta.'),
  moeda('Refaçam a conta: este cartucho virou.'),

  /// As duas seguintes vão para os dois lados quando a cena começa: rival não leu
  /// o cartão e precisa saber o que está em jogo.
  palitinho('Deu par, um item troca de lado.'),
  corda('Quem perder leva o tiro.'),

  /// No lado de rival, depois que o pano sai: antes disso ele cobre a placa, e as
  /// ordens já estão nele. Quem fechou os olhos fica sabendo o que perdeu.
  venda('Rival viu o que vem no cano.');

  const Dica(this.texto);
  final String texto;
}

/// Nomes para quem não quer digitar, sempre em par. O primeiro é o padrão.
const duplas = <(String, String)>[
  ('Brasa', 'Cinza'),
  ('Unha', 'Carne'),
  ('Faca', 'Queijo'),
  ('Cara', 'Coroa'),
  ('Limão', 'Sal'),
  ('Prego', 'Martelo'),
  ('Raio', 'Trovão'),
  ('Pavio', 'Fósforo'),
  ('Copo', 'Garrafa'),
  ('Gato', 'Sapato'),
  ('Alho', 'Bugalho'),
  ('Eira', 'Beira'),
  ('Trancos', 'Barrancos'),
  ('Mala', 'Cuia'),
  ('Tampa', 'Panela'),
  ('Corda', 'Caçamba'),
  ('Pena', 'Chumbo'),
  ('Osso', 'Ofício'),
  ('Arroz', 'Feijão'),
  ('Truco', 'Seis'),
];
