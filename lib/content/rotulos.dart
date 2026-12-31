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

  /// Nunca "apelidos": apelido é o que a Mesa dá na conta.
  static const sortearNomes = 'Sortear nomes', sortear = 'Sortear';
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

  // Cartas da gaveta
  static const chegouCarta = 'Chegou carta';

  /// Nos anéis de polegar, um passo de cada vez. A sétima se assina em vez de se guardar.
  static const quebrem = 'QUEBREM', virem = 'VIREM', guardem = 'GUARDEM', assinem = 'ASSINEM';

  /// Nas placas. É um polegar de cada pessoa: os dois de uma só não abrem nada.
  static const cartaDoisPolegares = 'Um polegar de cada lado';
  static const cartaFaltaVoce = 'Só falta o seu polegar';
  static const cartaFaltaRival = 'Só falta o outro lado';
  static const cartaVirar = 'Leram? Segurem para virar';
  static const cartaGuardar = 'Segurem para guardar';

  /// Na carta que a dupla escreveu não há o que virar: quem leu já guarda.
  static const cartaLida = 'Leram? Segurem para guardar';
  static const cartaAssinar = 'Assinem com o polegar';

  /// No título, com a carta em cima da mesa.
  static const cartaNaMesa = 'Carta lacrada. Só abre a dois';

  /// A gaveta, dentro da Caderneta. No pé dela, uma destas: antes da primeira carta, com
  /// uma à espera (e também na conta final, embaixo de [chegouCarta]), contando para a
  /// próxima, e depois da sétima, quando a Mesa enfim pede.
  static const gaveta = 'A gaveta';
  static const gavetaVazia = 'Emperrada. Joguem uma partida.';
  static const abreNaProxima = 'Abre na próxima partida';
  static String faltamPartidas(int n) => n == 1 ? 'Falta 1 partida' : 'Faltam $n partidas';
  static const gavetaCompleta = 'Acabou o pretexto. Voltem mesmo assim.';

  // A coronha: uma tacha para cada apelido que alguém ganhou neste aparelho
  static const coronha = 'A coronha';
  static String tachas(int n) => switch (n) {
    0 => 'Nenhuma tacha',
    1 => '1 tacha',
    _ => '$n tachas',
  };
  static const passeODedo = 'Passem o dedo para ler cada uma.';
  static const coronhaVazia = 'Cada apelido novo vira uma. Joguem.';

  /// Na etiqueta, quando o dedo está sobre um lugar sem tacha.
  static const lugarVago = 'Lugar vago';
  static String faltamTachas(int n) => n == 1 ? 'Falta um apelido. Só um.' : 'Faltam $n apelidos. Alguém ainda vai merecer.';

  /// Quem ganhou o apelido, e em que dia. Visita não deixa nome.
  static String assinaTacha(List<String> quem, String dia) => '${quem.isEmpty ? 'Alguém de passagem' : quem.join(' e ')}, $dia';

  // Fiado: o que a partida vale
  /// No alto da lista, e cada opção termina a frase: "Quem perder deve passar o café",
  /// "Quem perder deve nada desta vez". As da casa estão em [apostas].
  static const quemPerderDeve = 'Quem perder deve';
  static const fiadoNada = 'Nada desta vez';
  static const fiadoSortear = 'Sortear';

  /// Nas placas, enquanto as duas pessoas não marcam a mesma linha.
  static const fiadoCombinar = 'Toquem na mesma linha';
  static const fiadoFaltaVoce = 'O outro lado já marcou';
  static const fiadoSemAcordo = 'Ainda não combinaram';

  /// O carimbo que cai na folha quando as duas pessoas marcam a mesma linha.
  static const combinado = 'Combinado';

  /// Na linha em branco, e a regra dela.
  static const fiadoEscrever = 'Escrevam outra coisa';
  static const fiadoEscreverDetalhe = 'Nada de dinheiro, bebida ou castigo';

  /// Quando o que está em jogo já é devido por alguém da mesa.
  static const dobroOuNada = 'Dobro ou nada';

  /// "Deve: passar o café". Da segunda vez em diante, "Deve 2 vezes: passar o café".
  static String deve(String aposta, [int vezes = 1]) => vezes > 1 ? 'Deve $vezes vezes: $aposta' : 'Deve: $aposta';

  /// Na conta de quem tem a receber: "Brasa deve: passar o café".
  static String quemDeve(String nome, String aposta, [int vezes = 1]) => '$nome ${deve(aposta, vezes).replaceFirst('D', 'd')}';

  static const emAberto = 'Em aberto';
  static const nadaEmAberto = 'Ninguém deve nada. Estranho.';

  /// Do lado de quem tem a receber.
  static const pagou = 'PAGOU';
  static const pagouDetalhe = 'Segure para riscar';

  /// Com [tocarParaAtirar] ligado.
  static const pagouToque = 'Toque para riscar';

  // O bar é de vocês
  /// No latão parafusado sobre a frase do anel.
  static String casaDe(String a, String b) => 'Casa de $a e $b';

  // Mesa
  static const suaVez = 'Sua vez';
  static String vezDe(String nome) => 'Vez de $nome';

  /// "EM CINZA": o alvo pelo nome, sem escolher entre "no" e "na".
  static String em(String nome) => 'EM ${nome.toUpperCase()}';
  static const emRivalDetalhe = 'A vez passa';
  static const emVoce = 'EM VOCÊ';
  static const emVoceDetalhe = 'Vazio: jogue de novo';
  static const soltarCancela = 'Solte para desistir';
  static const usar = 'USAR';
  static const guardar = 'GUARDAR';
  static const espiar = 'Segure e cubra com a mão';

  /// O mesmo na vez da casa, com [tocarParaAtirar] ligado.
  static const espiarToque = 'Toque e cubra com a mão';
  static const espiarCobrir = 'Cubra com a mão';
  static const espiarSoltar = 'Solte para esconder';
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
  static String espereFechar(String nome) => 'Espere $nome fechar os olhos';
  static const segureEcubra = 'Segure o olho e cubra';

  /// O mesmo na vez da casa, com [tocarParaAtirar] ligado: ali um toque segura e outro solta.
  static const segureEcubraToque = 'Toque no olho e cubra';
  static String tirouDedo(String nome) => '$nome soltou. Espere voltar';

  // Relógio
  static const segureConte = ('SEGURE', 'E CONTE');
  static const solteNosSete = 'Solte aos sete segundos, em segredo.';

  /// No campo de quem ainda segurava quando a corda do relógio acabou.
  static const segurouDemais = ('SEGUROU', 'DEMAIS');

  /// O que o ponteiro de cada pessoa marcou: "6,41". [ms] vem de `WatchResult.times`.
  static String segundos(int ms) => (ms / 1000).toStringAsFixed(2).replaceAll('.', ',');

  /// Embaixo dele: "Errou por 0,59", ou [naMosca].
  static String errouPor(int ms) => ms == watchGoal ? naMosca : 'Errou por ${segundos((ms - watchGoal).abs())}';
  static const naMosca = 'NA MOSCA';

  /// O que deu, em cada lado.
  static const vocePerdeAProxima = 'Você perde a próxima vez';
  static const rivalPerdeAProxima = 'O outro lado perde a próxima vez';
  static const ninguemPerdeAVez = 'Ninguém perde a vez';

  // Quem espera cobra quem demora
  static const cobrar = 'COBRAR';
  static const cobrarDetalhe = 'Segure: pavio de $claimFuseSeconds segundos';

  /// Com [tocarParaAtirar] ligado.
  static const cobrarToque = 'Toque: pavio de $claimFuseSeconds segundos';

  /// Na placa de quem foi cobrado, até decidir.
  static const cobraram = 'Cobraram você: $claimFuseSeconds segundos';

  // Em quem está de colete, no lugar do que o tiro faria
  static const coleteLeva = 'O colete leva o tiro';

  // Lei Silêncio: quem espera acusa, uma vez por carga
  static const falou = 'FALOU';
  static const falouDetalhe = 'Segure e tome a vez';

  /// Com [tocarParaAtirar] ligado.
  static const falouToque = 'Toque e tome a vez';

  // A Casa Joga. Aqui ninguém é rival: vale o nome, e o par é "a dupla".
  /// No lugar de "NO RIVAL".
  static const naCasa = 'NA CASA';
  static const naCasaDetalhe = 'Cheio apaga chama';
  static const vezDaCasa = 'Vez da casa';

  /// Sobre o cartucho que só você vê.
  static String esteEhDe(String nome) => 'Este é o de $nome';
  static const quemEntra = 'Quem entra na frente?';

  /// O mesmo no espelho, `Match.mirrored`: a janela mostra o seu.
  static const esteEhSeu = 'Este é o seu';

  /// Quem espera, na vez seguinte a uma pergunta: alguém falou ou fez sinal. No plural,
  /// como tudo o que é da dupla.
  static const falamos = 'FALAMOS';
  static const falamosDetalhe = 'Segure: acende uma chama';

  /// Com [tocarParaAtirar] ligado.
  static const falamosToque = 'Toque: acende uma chama';

  /// Na fileira cheia não cabe a chama de quem falou: a casa anota, e acende depois.
  static const casaAnotou = 'A casa anotou uma chama';

  /// O outro caso, quando a Mesa não pode dizer: com a arma procurando alguém ela se cala.
  static const casaAcendeu = 'A casa acendeu uma chama';

  /// Na conta da dupla, só se houve alguma: "Falaram", 2.
  static const estatFalaram = 'Falaram';

  /// Na mesma conta, por onde cada vela foi embora, `HouseBill.lost`. A última é a de quem
  /// acertou a pergunta: com os dois cartuchos cheios, alguém tinha de pagar.
  static const velasPerdidas = 'Velas perdidas', nenhumaVela = 'Nenhuma';
  static const perdidaEmSi = 'Tiro em si', perdidaNoErro = 'Olhar mal lido', perdidaNoAcerto = 'Dois cheios';

  /// Na placa da roleta, no lugar de "SÓ UM SE LEVANTA".
  static const osDoisOuNinguem = 'OS DOIS OU NINGUÉM';

  // O porão: `Cellar`, os textos estão em `porao.dart`
  static const porao = 'O porão';
  static String degrau(Cellar c) => 'Degrau ${c.index + 1}';

  /// Na tela dos lugares, enquanto só há um degrau aberto.
  static const vencerAbrePorao = 'Ganhem de mim, e eu abro o porão.';

  /// Na mesma tela, num degrau que ainda não abriu. [c] é o mais fundo dos abertos.
  static String degrauFechado(Cellar c) => 'Fechado. Primeiro, ganhem no degrau ${c.index + 1}.';

  /// Depois da regra de um degrau: ela vale junto com as [n] de cima.
  static String somaComAsDeCima(int n) => n == 1 ? 'E mais a de cima' : 'E mais as $n de cima';

  /// Na conta de quem abriu um degrau, e na marca da revanche que leva até ele.
  static const abriuDegrau = 'Abriram um degrau';
  static const descer = 'DESCER';
  static const chegaramAoFundo = 'Chegaram ao fundo';

  /// Na Caderneta, antes do nome do degrau mais fundo em que a dupla venceu.
  static String venceramNo(Cellar c) => 'Venceram no degrau ${c.index + 1}';

  /// Também ali, ao lado da chama azul que fica acesa para quem venceu no último.
  static const chamaDoFundo = 'Esta chama fui eu que dei.';

  // A folhinha: a descida do dia, `Match.day`. As datas por extenso estão em [TextoDoDia].
  /// O nome dela em toda parte: na ponta da folha atrás de [jogar], na escada, no cartão
  /// que abre a descida e na conta.
  static const descidaDoDia = 'Descida do dia';

  /// A regra, com as mesmas palavras na escada e no cartão. Em duas linhas, parte na vírgula.
  static const folhaRegra = 'Da porta ao fundo, com as mesmas velas.';

  /// Embaixo dela, na escada: o que não é como no porão.
  static const folhaSabor = 'Uma por dia. A mesma para todo mundo.';

  /// No lugar das duas, com a folha de hoje já arrancada: até onde foram, e o que resta.
  static String folhaArrancada(DayMark m) => m.dawn ? 'Hoje, vocês viram o sol nascer.' : 'Hoje, vocês pararam no degrau ${m.at.index + 1}.';
  static const amanhaOutra = 'Amanhã tem outra', amanhaTemOutra = '$amanhaOutra.';

  /// No lugar de [amanhaTemOutra], onde o aparelho deixa pendurar a folhinha na tela inicial e ela
  /// ainda não está lá. O mesmo limite.
  static const folhaNaTela = 'Quer na tela do celular? Toque de novo.';

  /// Na conta da Casa, saindo de baixo dela, enquanto a folha de hoje está inteira para a dupla: uma
  /// de cada lado do polegar, em duas linhas. Com um degrau ou uma carta ao lado, só a primeira.
  /// Um toque leva até a folha.
  static const folhinhaNaParede = 'Folhinha na parede', umaPorDia = 'Uma hoje, outra amanhã';

  /// A mesma tira na conta de quem já respondeu à pergunta da Casa e ainda não abriu a carta que
  /// traz a folhinha, à direita da carta que chegou: quantas partidas faltam.
  static String folhinhaEspera(int n) => 'Folhinha: ${n == 0 ? 'na próxima' : n == 1 ? 'falta 1' : 'faltam $n'}';

  /// O mesmo para quem ouve a tela, na conta e no título, onde ela já está pendurada com lacre.
  static String folhinhaLacrada(int n) => 'Folhinha lacrada. ${n == 0 ? abreNaProxima : faltamPartidas(n)}.';

  /// No pé da folha do dia seguinte, a que aparece quando a de hoje já foi arrancada. Uma linha,
  /// até sete letras.
  static const amanha = 'Amanhã';

  /// Para quem ouve a tela: a folha inteira, com o que já houve nela.
  static String folhaFalada(Day d, [DayMark? m]) =>
      '$descidaDoDia, ${d.semana}, ${d.data}. ${m == null ? '$folhaRegra $folhaSabor' : '${folhaArrancada(m)} $amanhaTemOutra'}';

  /// Na conta da folha, o carimbo em três linhas: "PARARAM NO", "DEGRAU 5" e o nome dele.
  /// Quando foram até o fim, "PARA VOCÊS", "AMANHECEU" e a data.
  static const pararamNo = 'PARARAM NO';
  static const paraVoces = 'PARA VOCÊS', amanheceu = 'AMANHECEU';

  /// Quando a noite acaba, na etiqueta presa em cada ponta da corda da persiana, e na placa.
  static const puxem = 'PUXEM', asDuasPontas = 'as duas pontas', puxemCorda = 'Puxem a corda';

  /// Na mesma conta e na Caderneta: dias sem faltar, contando hoje.
  static String diasSeguidos(int n) => n == 1 ? '1 dia' : '$n dias seguidos';

  /// O botão que abre o compartilhar do aparelho com `textoParaContar`, e o aviso de onde
  /// só dá para copiar.
  static const contarParaAlguem = 'Contar para alguém';

  /// Embaixo desse texto: onde quem recebe acha o jogo. Até 34 letras, como as outras linhas.
  static const endereco = 'github.com/robertobarrosx/chumbo';

  /// Na mesma placa, o jogo inteiro numa frase, para quem nunca viu. Até 44 letras.
  static const oJogoNumaFrase = 'Duas pessoas, um celular, uma folha por dia.';
  static const contarCopiado = 'Copiado. Agora é só colar.';

  /// Na Caderneta, em cima do calendário da dupla, e as colunas dele: em toda folhinha a
  /// semana começa no domingo.
  static const folhinha = 'A folhinha';
  static const colunasDaSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  static const hoje = 'Hoje';

  /// As quatro luas que toda folhinha traz, na ordem em que vêm.
  static const luas = ['Lua nova', 'Lua crescente', 'Lua cheia', 'Lua minguante'];

  /// "1 folha", "12 folhas"
  static String folhas(int n) => _conta(n, 'folha', 'folhas');
  static String viramOSol(int n) => n == 1 ? 'Viram o sol uma vez' : 'Viram o sol $n vezes';

  /// Um dia do calendário, para quem ouve a tela: "28 de dezembro, degrau 5".
  static String diaDaFolhinha(DayMark m) => '${m.day.data}, ${m.dawn ? amanheceu.toLowerCase() : degrau(m.at).toLowerCase()}';

  // Por conta da casa: a pergunta da primeira noite, `Match.treat`
  /// O carimbo que cai por cima de [perdeu], quando acertaram.
  static const porContaDaCasa = 'POR CONTA DA CASA';

  /// Ao lado de [perdeu], a lápis, quando erraram. E o mesmo para quem ouve a tela.
  static const maisDez = '+ 10%', maisDezFalado = 'Mais dez por cento';

  /// Sobre a janela fechada, e só do lado de quem soltou antes da hora e ainda pode voltar.
  static const volte = 'VOLTE';

  /// Nos dois lados: alguém soltou antes da hora e não voltou. No plural, porque não se
  /// diz quem: com "soltou", cada pessoa leria que foi ela.
  static const soltaramCedo = ('SOLTARAM', 'CEDO');

  /// Embaixo, na primeira vez da partida.
  static const casaDaOutros = 'A casa dá outros dois';

  /// O que cada pessoa fez, só depois da terceira batida.
  static const entrou = 'ENTROU', ficou = 'FICOU';

  /// Sobre o cartucho que ninguém quis, a caminho da casa.
  static const voltaNaCasa = 'Volta na casa';

  /// "1 chama", "6 chamas"
  static String chamas(int n) => _conta(n, 'chama', 'chamas');
  static const aDuplaVenceu = 'A DUPLA VENCEU';
  static const aCasaVenceu = 'A CASA VENCEU';

  /// Na conta única e na Caderneta: "Sintonia", "7 de 9", e o que duas moedas fariam no
  /// lugar da dupla, `HouseBill.strangers`.
  static const sintonia = 'Sintonia';
  static const sintoniaDetalhe = 'Vezes em que só a pessoa certa entrou';
  static String deTantas(int certas, int total) => '$certas de $total';
  static String naMoeda(int n) => switch (n) {
    0 => 'Na moeda, nenhuma',
    1 => 'Na moeda, seria 1',
    _ => 'Na moeda, seriam $n',
  };
  static const estatEntrou = 'Entrou na frente';
  static const estatTrombadas = 'Entraram as duas';
  static const estatNinguem = 'Não entrou ninguém';

  /// Na folha da dupla: "Contra a casa", "3 a 5".
  static const contraACasa = 'Contra a casa';

  // Com leis: a chave da carta 6, na escolha da mesa
  static const comLeis = 'Com leis';
  static const comLeisDetalhe = 'Cada carga traz uma lei';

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

  /// O mesmo, na primeira partida de um aparelho: diz também o que se ganha.
  static const fazSoltarPrimeira = 'Solte no clarão para sair na frente';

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

  /// Quem tocou de leve no prego da pausa.
  static const fazPausar = 'Segure para pausar';

  /// Com o cartão de um item aberto diante de quem decide.
  static const fazGuardar = 'Toque fora para guardar';
  static const fazEsperar = 'Olhe para a pessoa, não para a tela';

  /// O serviço de quem espera a vez ou o lance do outro lado: uma por espera, nesta
  /// ordem, e depois da última a placa fica só com o nome. Repetida, vira papel de parede.
  ///
  /// Nenhuma manda falar, porque na lei Silêncio isso custa a vez, nem conta com itens,
  /// que Duvido não tem. As três últimas falam de segredo, e antes da segunda carga do
  /// Duelo ninguém tem nenhum. Em A Casa Joga ninguém é rival: ali vale só a primeira.
  static const esperas = [
    fazEsperar,
    'Bata no couro se a mão hesitar',
    'Não ajude. Nem com a sobrancelha',
    'A cara mente. Vigie as mãos',
    'Sorria. Estão lendo a sua cara',
    'Faça cara de quem já sabe',
  ];

  /// Para quem espera, enquanto pode usar [falou].
  static const fazAcusar = 'Ouviu uma palavra? Acuse';

  /// A Casa Joga, quando a pessoa já segura o olho e a outra não.
  static String falta(String nome) => 'Falta $nome';

  /// A Casa Joga: antes é [segureEcubra]; depois, com o cartucho da outra pessoa à vista,
  /// isto. A escolha é na hora da batida, nem antes nem depois. Igual dos dois lados e do
  /// começo ao fim, para não contar quem já soltou.
  static const fazEntrar = 'Na terceira batida, entre ou solte';

  /// Com [tocarParaAtirar] ligado: quem não faz nada entra.
  static const fazEntrarToque = 'Para sair, toque na terceira batida';

  /// Para quem espera, enquanto pode usar [falamos].
  static const fazAssumir = 'Escapou uma palavra? Assuma';

  /// Para quem espera, quando [cobrar] aparece.
  static const fazCobrar = 'Demora? Segure COBRAR';
  static const fazCobrarToque = 'Demora? Toque em COBRAR';

  /// Quem carrega, um passo de cada vez: ver, trocar, dar a palavra.
  static const fazVer = 'Segure o olho para ver';
  static const fazTrocar = 'Toque no olho para trocar o cartucho';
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
  static const fazPerder = 'Espere. Vão levar um item seu';

  // Avisos
  static const naoEhSuaVez = 'Não é a sua vez';
  static const agoraNao = 'Agora não';
  static const bandejaVazia = 'Nada na sua bandeja';
  static const bandejaCheia = 'Bandeja cheia, nada novo coube';
  static const esperePouco = 'Espere a arma parar';

  // Pausa
  static const pausa = 'Pausa';

  /// Só para quem ouve a tela: o cartaz de A Casa Joga antes da carta que o vira. Quem já
  /// respondeu a uma pergunta dela lê o nome, com [faltamPartidas] ou [abreNaProxima].
  static const cartazVirado = 'Cartaz virado para a parede, com um lacre';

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

  /// Nos dois lados, no Relógio: um polegar saiu logo depois do sinal. Só a primeira
  /// vez é perdoada, e ninguém diz de quem foi.
  static const dedoEscapou = 'Um dedo escapou. Segurem de novo';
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

  /// A lâmpada sobre a mesa, `Ledger.light`, de 0 a 3. O detalhe diz onde vocês estão.
  static const luzDaMesa = 'Luz da mesa';
  static String luzDaMesaDetalhe(int n) =>
      const ['De noite, como deve ser', 'Com um abajur por perto', 'Com a luz da sala acesa', 'De dia, com a janela aberta'][n];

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
  static const abrirGaveta = 'Abrir a gaveta';
  static const abrirGavetaDetalhe = 'Libera os presentes. As cartas esperam';

  /// Aviso, depois de ligar [abrirGaveta].
  static const gavetaAberta = 'Os presentes já estão na mesa';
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

  /// No lugar da placa de cima, para quem venceu.
  static const quemPerdeuTroca = 'Quem perdeu troca o modo';

  /// Em cima do placar da conta: sem isto, 1 × 0 parece a contagem de velas.
  static const partidas = 'PARTIDAS';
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

  /// A mesma faixa, depois da carta 2.
  static const fiadoHoje = 'Fiado: amanhã chegou';

  /// No alto da folha de itens de "Como jogar". Com o Colete são dez; com o Relógio,
  /// onze: [osItens].
  static const osNoveItens = 'Os nove itens';
  static String osItens(int n) => 'Os ${const {9: 'nove', 10: 'dez', 11: 'onze'}[n] ?? n} itens';
  static String seguidas(int n) => n == 1 ? '1 vitória' : '$n seguidas';
  static const melhorSequencia = 'Melhor sequência';
  static const saqueMaisRapido = 'Saque mais rápido';
  static const apagarPagina = 'Arrancar esta página';

  /// Só para quem ouve a tela: o que faz o canto dobrado, nos dois lados do papel.
  static const virarFolhinha = 'Virar a folhinha', virarPagina = 'Virar esta página';
}

String _conta(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';

/// Um dia por extenso, como na folhinha da parede. Em maiúsculas, quem imprime é a tela.
extension TextoDoDia on Day {
  /// "segunda-feira", "sábado"
  String get semana =>
      const ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'][weekday - 1];

  /// "seg", "sáb"
  String get semanaCurta => semana.substring(0, 3);

  /// "dezembro"
  String get mes => const [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', //
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ][month - 1];

  /// "dez"
  String get mesCurto => mes.substring(0, 3);

  /// "28 de dezembro", "1º de janeiro"
  String get data => '${day == 1 ? '1º' : day} de $mes';

  /// O que a folhinha imprime em vermelho, além dos domingos: os feriados do país inteiro.
  String? get feriado => switch ((month, day)) {
    (1, 1) => 'Confraternização Universal',
    (4, 21) => 'Tiradentes',
    (5, 1) => 'Dia do Trabalho',
    (9, 7) => 'Independência',
    (10, 12) => 'Nossa Senhora Aparecida',
    (11, 2) => 'Finados',
    (11, 15) => 'Proclamação da República',
    (11, 20) => 'Consciência Negra',
    (12, 25) => 'Natal',
    _ => switch (_pascoa.number - number) {
      0 => 'Páscoa',
      2 => 'Sexta-feira Santa',
      47 => 'Carnaval',
      _ => null,
    },
  };

  /// O que este dia tem de só dele, para a Mesa comentar em `Fala.folhinha`. Null num dia comum:
  /// aí vale o da semana.
  String? get efemeride => switch ((month, day)) {
    (1, 1) => 'anonovo',
    (1, 9) => 'fico',
    (2, 29) => 'bissexto',
    (4, 1) => 'mentira',
    (5, 1) => 'trabalho',
    (6, 12) => 'namorados',
    (6, 24) => 'joao',
    (9, 7) => 'sete',
    (12, 24) => 'vespera',
    (12, 25) => 'natal',
    (12, 31) => 'ultimo',
    _ => switch (_pascoa.number - number) {
      0 => 'pascoa',
      2 => 'santa',
      46 => 'cinzas',
      47 => 'carnaval',
      _ when day == 13 && weekday == 5 => 'treze',
      _ when day == 29 => 'nhoque',
      _ => null,
    },
  };

  /// O domingo de Páscoa deste ano: o primeiro depois da primeira lua cheia do outono.
  Day get _pascoa {
    final a = year % 19, b = year ~/ 100, c = year % 100;
    final h = (19 * a + b - b ~/ 4 - (b - (b + 8) ~/ 25 + 1) ~/ 3 + 15) % 30;
    final l = (32 + 2 * (b % 4) + 2 * (c ~/ 4) - h - c % 4) % 7, m = (a + 11 * h + 22 * l) ~/ 451;
    final n = h + l - 7 * m + 114;
    return Day(year, n ~/ 31, n % 31 + 1);
  }
}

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
    'Vela e pavio',
    'Ficou sem velas, perdeu a rodada. O modo diz quantas rodadas são. Pavio aceso é prazo: acabou, a arma vira para você.',
  ),
];

/// Mais um, depois da carta 5. O silêncio não está no corpo: tem uma faixa só dele no
/// cartão, com o texto de [Dica.casaSilencio]. Vale para quem segura e para quem toca.
const comoJogarNaCasa = Cartao(
  'A Casa Joga',
  'Cada lado vê o cartucho do outro. Na terceira batida, um só entra na frente: leva o próprio, e o do outro volta na casa.',
);

/// Regras da primeira partida, com até oito palavras. Cada uma sai impressa no
/// papel da Mesa uma única vez, no momento do seu comentário, e a piada espera.
/// Guarde as já vistas por [Enum.name].
enum Dica {
  /// Nos dois lados, antes da primeira carga do primeiro Pavio Curto, enquanto um pavio
  /// de mostra queima em volta da roleta e a arma vazia vira sozinha.
  pavio('Fim do pavio, a arma vira para você.'),

  /// Só para quem abre o cartão de um item pela primeira vez com um pavio aceso.
  pavioEspera('O pavio espera só desta vez. Leia.'),

  /// Nos dois lados, no primeiro empate do saque.
  empate('Empatou. Segurem a marca de novo.'),

  /// Primeira carga à mostra: um cheio e dois vazios.
  carga('Contem agora. A arma embaralha.'),

  /// Para quem espera a decisão de rival pela primeira vez: tocar no couro da
  /// roleta bate na mesa, treme as chamas e não muda nada nas regras.
  batida('Bata no couro. Quem decide sente.'),

  /// Primeira vez que alguém soltou antes do disparo.
  soltou('Soltou, cancelou.'),

  /// Estas três valem para as duas pessoas, e saem nos dois lados. A do meio leva o
  /// nome de quem estava na mira.
  vazioEmSi('Vazio em si: a vez continua.'),
  vazioNoRival('Vazio em quem espera: a vez passa.', 'Em {nome}, vazio passa a vez.'),
  cheio('Cheio apaga vela. Sem velas, acabou.'),

  /// Primeiros itens na bandeja.
  tocarItem('Toque num item para ver.'),

  /// Nos dois lados, na segunda carga do primeiro Duelo: só um deles ganhou um item.
  provinha('Quem espera ganha uma Lupa.'),

  /// Primeira lupa: onde pôr o dedo, e o que a outra mão esconde. A venda já traz a ordem
  /// na tela.
  espiada('Segure no olho e cubra a resposta.'),
  espiadaToque('Toque no olho e cubra a resposta.'),
  serra('O corte vale para um tiro só.'),

  /// No lado de quem ficou de mãos presas.
  algemas('Você perde esta vez e se solta.'),
  moeda('Refaçam a conta: este cartucho virou.'),

  /// As duas seguintes vão para os dois lados quando a cena começa: rival não leu
  /// o cartão e precisa saber o que está em jogo.
  palitinho('Deu par, um item troca de lado.'),
  corda('Quem perder leva o tiro.'),

  /// Nos dois lados, na primeira vez em que ninguém põe o dedo numa disputa.
  ninguemVeio('Ninguém segurou. O item volta.'),

  /// No lado de rival, depois que o pano sai: antes disso ele cobre a placa, e as
  /// ordens já estão nele. Quem fechou os olhos fica sabendo o que perdeu, e pelo nome
  /// de quem usou.
  venda('Já viram o que vem no cano.', '{nome} viu o que vem no cano.'),

  /// Nos dois lados, no primeiro colete vestido: quem não usou precisa saber que um
  /// vazio basta.
  colete('Colete leva o tiro. Até vazio desmonta.'),

  /// Nos dois lados, quando o primeiro Relógio começa.
  relogio('Sete segundos. Pior conta perde a vez.'),

  /// Nos dois lados, na primeira vez da casa, sozinha, antes de qualquer ordem: é a regra
  /// que faz o modo. O cartaz, a carta 5, os lugares e "Como jogar" dizem com as mesmas
  /// palavras.
  casaSilencio('Aqui ninguém fala nem faz sinal.'),

  /// Nos dois lados, assim que a janela abre pela primeira vez. Diz as duas metades: o
  /// que você vê, e que o outro lado está vendo o seu.
  casaOlho('Cada lado vê o cartucho do outro.'),

  /// Logo depois, quando há o que escolher. Até aqui as placas mandaram os dois segurarem:
  /// por isso esta não fala em segurar, fala em quem continua.
  casa('Na terceira batida, só um lado continua.'),

  /// E por fim por que pensar antes de continuar: é a última coisa que se lê antes das
  /// batidas. "O próprio", e não "o seu": no papel dos dois, "seu" seria de quem lê.
  casaLeva('Quem continua leva o próprio cartucho.'),

  /// Nos dois lados, na primeira pergunta em que `Match.mirrored`.
  casaEspelho('Desta vez, cada lado vê o seu.'),

  /// Para quem espera, quando [Rotulo.falamos] aparece pela primeira vez.
  casaFalamos('Falou ou fez sinal? Use o FALAMOS.'),

  /// Nos dois lados, na primeira vez em que há item na bandeja da outra pessoa.
  casaItens('Na sua vez, valem as duas bandejas.'),

  /// Nos dois lados, na vez seguinte à primeira vela que alguém entregou com a própria
  /// mão. Atirar em si com metade de chance é bom negócio no Duelo, e aqui quase nunca.
  casaVela('Vazio na casa não custa vela.'),

  /// Nos dois lados, na primeira vez em que a Mesa prega um apelido na arma. Diz onde
  /// ele estava: na conta ninguém chama aquilo de apelido.
  tacha('Apelido da conta vira tacha na arma.');

  const Dica(this.texto, [this._comNome]);

  /// A regra sem dizer de quem se fala. Serve sempre.
  final String texto;
  final String? _comNome;

  /// A mesma regra com o nome de quem ela trata, para as poucas que tratam de alguém.
  String para(String? nome) => nome == null ? texto : (_comNome ?? texto).replaceFirst('{nome}', nome);
}

/// O que a casa sugere para quem perder ficar devendo. Vêm depois de "Quem perder deve"
/// e de "Deve:", então começam por verbo e não têm ponto.
///
/// Tudo da vida real, leve e possível no mesmo dia. Nunca dinheiro, bebida, castigo ou
/// coisa íntima, e nada que dê vergonha de ler em voz alta diante da família.
const apostas = <String>[
  // A casa agradece
  'lavar a louça',
  'passar o café',
  'buscar o pão',
  'fazer a pipoca',
  'levar o lixo',
  'pôr a mesa',
  'dobrar a roupa',
  'regar as plantas',
  'encher as garrafas de água',
  'levantar e apagar a luz',
  // O outro lado agradece
  'dar o último pedaço',
  'ceder o controle remoto',
  'ceder o lado bom do sofá',
  'ver o filme de quem venceu',
  'ouvir música sem reclamar',
  'dar razão por uma hora',
  // Ninguém esquece
  'largar o celular uma hora',
  'contar como foi o dia',
  'fazer um elogio sem rir',
  'rir da próxima piada ruim',
  'cantar um refrão inteiro',
  'deixar um bilhete bonito',
  'dar um oi a quem sumiu',
  'acompanhar até o portão',
];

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
