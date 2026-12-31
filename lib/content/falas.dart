import 'dart:math';

import '../game/rules.dart';
import 'linhas.dart';

/// Para quem a Mesa olha enquanto fala. O palco gira o texto para essa pessoa.
///
/// Quem vai agir tem os botões no lugar da faixa e não lê nada. Por isso o que
/// é dito a uma pessoa só vai para quem está de mãos livres; o resto vai para as
/// duas, com nome no lugar de "você".
enum Olhar {
  /// As duas pessoas.
  ambos,

  /// Quem está com a vez, ou acabou de agir: `{vez}`.
  vez,

  /// A outra pessoa: `{rival}`.
  rival,

  /// Quem levou (ou quase levou) o tiro: `ShotResult.target`.
  alvo,
}

/// Momentos em que a Mesa pode falar.
///
/// [peso] resolve disputa: se dois momentos caem no mesmo instante, fala o de
/// maior peso. Peso 1 pode ser engolido de vez em quando; silêncio também é fala.
enum Fala {
  /// Abertura do app, sobre a tela de título.
  abertura(Olhar.ambos, 3),

  /// Abertura entre meia-noite e cinco da manhã.
  aberturaMadrugada(Olhar.ambos, 3),

  /// Abertura com revanche em aberto na caderneta. `{perdedor}`.
  revanchePendente(Olhar.ambos, 3),

  /// Abertura com o bar de manhã: a última dupla viu o sol nascer ([amanhece]), e ninguém
  /// jogou outra desde então. Na próxima partida, é noite de novo.
  aberturaManha(Olhar.ambos, 3),

  /// Abertura com a folha de hoje ainda na parede.
  aberturaFolha(Olhar.ambos, 3),

  /// Abertura com a folha de hoje já arrancada pela última dupla: na parede está a de amanhã,
  /// e na tira ao lado dela já se lê que amanhã tem outra.
  aberturaAmanha(Olhar.ambos, 3),

  /// Abertura com a folhinha na parede e o lacre nela: já responderam à pergunta da Casa, e a
  /// carta que a traz ainda não chegou. Toda linha diz que é uma folha por dia.
  aberturaLacre(Olhar.ambos, 3),

  /// Primeira partida do aparelho (`lesson`), no lugar de [inicioPartida].
  primeiraVez(Olhar.ambos, 3),

  /// Partida nova, antes de tudo. Serve a qualquer modo.
  inicioPartida(Olhar.ambos, 3),

  /// Partida nova, com a cara do modo: `{'modo': mode.name}`.
  inicioModo(Olhar.ambos, 3),

  // ------------------------------------------------------ cartas e fiado
  /// Uma carta espera lacrada: na conta final (`{'caso': 'conta'}`), ou em cima da
  /// mesa quando o app abre (`{'caso': 'abertura'}`).
  cartaEspera(Olhar.ambos, 3),

  /// Três batidas vindas de baixo, a gaveta range e o envelope desliza. Divide a tela
  /// com ele. `{'carta': '1'}` a `'7'`.
  cartaChega(Olhar.ambos, 3),

  /// O mesmo, com a carta que a dupla escreveu a si mesma (`CartaDeVoces`): é aqui que as duas
  /// pessoas descobrem de quem ela é. `{'caso': 'setima'}` responde à confissão da sétima carta,
  /// e só vale depois dela: `VozDaMesa.cartaDeVoces`.
  cartaDeVoces(Olhar.ambos, 3),

  /// As duas pessoas leram, e ela volta para a gaveta. A Mesa não sabe o que estava escrito.
  cartaDeVocesLida(Olhar.ambos, 3),

  /// Abertura, três vezes no máximo, quando a dupla já jogou bastante e nunca escreveu: há papel
  /// na gaveta. Quem encosta nela chega à folha, e depois disso ninguém mais a ouve.
  aberturaPapel(Olhar.ambos, 3),

  /// Abertura do app depois que o bar passou a ser da dupla: `{a}` e `{b}`.
  aberturaDonos(Olhar.ambos, 3),

  /// Apelidos novos viram tachas na coronha, a marteladas, no começo da partida seguinte.
  /// Com `{'caso': 'sol'}` e os outros nomes de `desenhos`, um desenho acaba de fechar.
  tacha(Olhar.ambos, 3),

  /// O par escolheu o que quem perder vai dever.
  fiadoAnotado(Olhar.ambos, 2),

  /// Conta final com dívida nova. `{vencedor}`, `{perdedor}`.
  fiadoDeve(Olhar.ambos, 3),

  /// Pediram revanche valendo dobro ou nada.
  fiadoDobro(Olhar.ambos, 3),

  /// Quem devia venceu a revanche, e a dívida sumiu.
  fiadoSumiu(Olhar.ambos, 3),

  /// Quem tinha a receber riscou a dívida.
  fiadoPago(Olhar.ambos, 2),

  // ---------------------------------------------------------------- saque
  /// As marcas estão na mesa há uns segundos, em qualquer modo, e ninguém encostou: a Mesa
  /// convida enquanto a tela mostra como se faz. Ainda não há vela, nem vez, nem conta.
  ninguemSegura(Olhar.ambos, 2),

  /// Dedos nas marcas, à espera do clarão.
  saquePreparar(Olhar.ambos, 2),

  /// A isca: a lâmpada pisca, o copo tilinta, e não era o clarão.
  saqueIsca(Olhar.ambos, 2),

  /// O clarão veio, passaram uns dois segundos e ninguém soltou. Ele vale até
  /// alguém soltar: a Mesa cobra o dedo e nunca desmente o clarão.
  saqueDemora(Olhar.ambos, 2),

  /// Alguém soltou antes do clarão. `{vez}` = quem queimou.
  largadaQueimada(Olhar.vez, 3),

  /// Soltaram no mesmo instante; repete.
  saqueEmpate(Olhar.ambos, 3),

  /// A arma gira como garrafa e escolhe quem começa.
  saqueSorte(Olhar.ambos, 2),

  /// Dois dedos na mesma marca. `{vez}` = quem pôs.
  saqueDoisDedos(Olhar.vez, 2),

  /// Saque decidido com folga. `{vez}` = quem começa. `{'caso': 'lento'}` se o dedo
  /// levou um segundo ou mais: aí ninguém teve mão rápida.
  saqueGanho(Olhar.ambos, 2),

  /// Saque decidido por um nada. `{vez}` = quem começa, `{n}` = milésimos.
  saquePorUmFio(Olhar.ambos, 3),

  // -------------------------------------------------------------- rodadas
  /// Modos de uma rodada só: no lugar de [rodada1].
  rodadaUnica(Olhar.ambos, 3),
  rodada1(Olhar.ambos, 3),
  rodada2(Olhar.ambos, 3),
  rodada3(Olhar.ambos, 3),

  /// Empate em rodadas: esta decide a partida.
  rodadaDecisiva(Olhar.ambos, 3),

  /// Primeira vez na partida em que os itens chegam às bandejas.
  itensNaMesa(Olhar.ambos, 2),

  /// `{perdedor}` perdeu a rodada anterior, e a casa lhe manda um alicate.
  consolo(Olhar.ambos, 2),

  /// Segunda carga de uma rodada sem itens: a casa dá uma Lupa a quem não está na vez,
  /// `{espera}`.
  provinha(Olhar.ambos, 2),

  /// A casa serrou o cano: todo cheio leva duas velas até a rodada acabar.
  madrugada(Olhar.ambos, 3),

  // --------------------------------------------------------------- cargas
  /// Mais cheios que vazios. As quatro cargas usam `{cheios}` e `{vazios}`.
  cargaCheia(Olhar.ambos, 2),

  /// Mais vazios que cheios, com dois cheios ou mais.
  cargaVazia(Olhar.ambos, 2),

  /// Cheios e vazios em número igual.
  cargaEquilibrada(Olhar.ambos, 2),

  /// Um único cheio no meio de vazios.
  cargaUmCheio(Olhar.ambos, 2),

  /// Sobrou um cartucho: quem contou sabe qual é. A Mesa não entrega. Não use
  /// na lei `apagao`, em que ninguém pôde contar.
  ultimoCartucho(Olhar.ambos, 2),

  // ---------------------------------------------------------------- tiros
  /// A vez mudou de lado. `{vez}` = quem joga agora.
  passaVez(Olhar.ambos, 1),

  /// Mirou e soltou antes de disparar. `{vez}` = quem desistiu.
  desistiu(Olhar.rival, 1),

  /// Atirou no rival e era vazio.
  vazioNoRival(Olhar.vez, 2),

  /// `{vez}` atirou em si e era vazio: a vez continua.
  vazioEmSi(Olhar.ambos, 2),

  /// Dois ou mais vazios em si, seguidos. `{n}` = quantos.
  vazioEmSiSeguido(Olhar.ambos, 2),

  /// `{vez}` acertou `{rival}`.
  cheioNoRival(Olhar.ambos, 2),

  /// `{vez}` acertou `{rival}` logo depois de ter levado um cheio de lá.
  troco(Olhar.ambos, 3),

  /// Acertou a si.
  cheioEmSi(Olhar.alvo, 2),

  /// Vazio contra quem só tinha uma vela.
  escapou(Olhar.ambos, 3),

  /// Duas velas de uma vez, seja qual for o motivo.
  serradoAcertou(Olhar.ambos, 3),

  /// Vazio depois de alguém usar a *serra*. Se quem serrou foi a casa
  /// (madrugada, lei `dobro`, calmaria), use as falas comuns de vazio.
  serradoFalhou(Olhar.ambos, 3),

  /// `{alvo}` acabou de ficar com uma vela só.
  ultimaVela(Olhar.ambos, 3),

  /// As duas pessoas com uma vela só, e ainda há rodada pela frente. Na que decide a
  /// partida, é [finale].
  ultimaVelaDosDois(Olhar.ambos, 3),

  /// A última vela da partida ([Match.finale]): o próximo cheio pode fechar a conta. A
  /// lâmpada acabou de morrer, e a Mesa avisa que vai se calar. É uma linha só: depois
  /// dela, nem uma palavra até [finaleFim] ou [finaleAdiado]. `{'caso': 'volta'}` se já
  /// tinha prometido nesta rodada.
  finale(Olhar.ambos, 3),

  /// Uma vela reacendeu, e a lâmpada voltou. A promessa era para o escuro, então a Mesa
  /// volta a falar, como quem foi interrompida. `{vez}` é quem tomou a
  /// aspirina; `{'caso': 'lei'}` quando ninguém tomou nada, e foi a própria casa que pagou.
  finaleAdiado(Olhar.ambos, 3),

  /// As primeiras palavras depois daquele silêncio, ainda no escuro, com luz de um lado
  /// só. `{vez}` é quem venceu. `{'caso': 'calou'}` se quem carregava deixou o pavio
  /// acabar sem dar a palavra: aí não houve tiro, e é preciso dizer o que faltou.
  finaleFim(Olhar.ambos, 3),

  /// Quem estava para perder passou à frente.
  virada(Olhar.ambos, 3),

  // ---------------------------------------------------------------- itens
  /// Cano recém-serrado por `{vez}`.
  serra(Olhar.rival, 2),

  /// `{vez}` prendeu `{rival}`.
  algema(Olhar.rival, 2),

  /// `{vez}` perdeu a vez e se soltou. `{rival}`, que prendeu, joga de novo.
  algemaQuebrada(Olhar.ambos, 2),

  moeda(Olhar.ambos, 2),

  /// `{vez}` viu o cartucho do cano. A Mesa provoca quem não viu.
  lupa(Olhar.rival, 2),
  aspirina(Olhar.ambos, 2),

  /// O alicate tirou um cheio.
  alicateCheio(Olhar.ambos, 2),

  /// O alicate tirou um vazio.
  alicateVazio(Olhar.ambos, 2),

  /// `{vez}` vestiu um colete, que fica à vista ao lado das próprias velas.
  coleteVestido(Olhar.ambos, 2),

  /// Um cheio em `{alvo}`, e quem levou foi o colete: nenhuma vela se apagou.
  coleteSegurou(Olhar.ambos, 3),

  /// Um vazio em `{alvo}` desmontou o colete.
  coleteAToa(Olhar.ambos, 3),

  // ----------------------------------------------- itens de duas pessoas
  // `{vez}` é quem usou o item. A cena já é longa: aqui a Mesa fala em segundo e
  // meio (`Limite.falaCena`).

  /// A caixinha abriu, e os dois lados vão esconder um dedo ou dois.
  palitinhoAbre(Olhar.ambos, 1),

  /// Deu par, e `{vez}` escolhe o que levar. A Mesa cochicha com quem vai perder
  /// o item.
  palitinhoPar(Olhar.rival, 2),

  /// Deu ímpar: a caixinha queimou e `{rival}` não perdeu nada.
  palitinhoImpar(Olhar.ambos, 2),

  /// `{alvo}` não mostrou um dedo nem dois, e por isso perdeu. Se nenhum lado
  /// mostrou, `{'caso': 'ninguem'}`.
  palitinhoFaltou(Olhar.ambos, 2),

  /// `{item}` mudou de bandeja. A Mesa fala com quem ficou sem.
  palitinhoLevou(Olhar.rival, 2),

  /// O nó apertou. Depois desta, silêncio até o tiro.
  cordaAbre(Olhar.ambos, 1),

  /// `{vez}` venceu a corda e `{rival}` levou um cheio.
  cordaEmRival(Olhar.ambos, 3),

  /// `{vez}` trouxe a corda, perdeu e levou um cheio.
  cordaEmSi(Olhar.ambos, 3),

  /// Puxaram, a arma parou em `{alvo}` e era vazio.
  cordaVazio(Olhar.ambos, 3),

  /// Empate: a corda arrebentou e o cartucho ficou no cano.
  cordaArrebentou(Olhar.ambos, 3),

  /// Só um lado segurou: a arma foi em quem faltou, `{alvo}`, sem cabo de guerra.
  /// `{'caso': 'cheio'}` ou `'vazio'` conta o que saiu do cano.
  cordaSoUm(Olhar.ambos, 3),

  /// Ninguém segurou: a corda caiu, sem tiro.
  cordaNinguem(Olhar.ambos, 2),

  /// O pano caiu, e `{rival}` vai fechar os olhos. A Mesa cochicha com `{vez}`,
  /// que decide quando acredita.
  vendaCai(Olhar.vez, 2),

  /// O sino tocou e o pano saiu. A Mesa fala com quem ficou no escuro.
  vendaSai(Olhar.rival, 2),

  /// Os dois lados vão contar sete segundos em silêncio.
  relogioAbre(Olhar.ambos, 1),

  /// Enquanto contam, a Mesa conta em voz alta, tudo errado, de propósito: duas ou
  /// três por disputa, sem combinar com a hora certa.
  relogioConta(Olhar.ambos, 1),

  /// `{perdedor}` errou por mais, mas por pouco.
  relogioPerto(Olhar.ambos, 2),

  /// `{perdedor}` errou por muito mais.
  relogioLonge(Olhar.ambos, 2),

  /// Erraram igual: ninguém perde a vez.
  relogioEmpate(Olhar.ambos, 2),

  /// `{alvo}` ainda segurava quando o tempo acabou. `{'caso': 'ambos'}` se os dois.
  relogioSegurou(Olhar.ambos, 2),

  /// Na sorte ninguém conta: a casa sorteou `{alvo}`.
  relogioSorte(Olhar.ambos, 2),

  /// Só um lado segurou: `{alvo}` não veio e perde a próxima vez. Com
  /// `{'caso': 'ambos'}` ninguém segurou, e ninguém perde nada. Nos dois casos a
  /// contagem nem começou.
  relogioFaltou(Olhar.ambos, 2),

  // ---------------------------------------------------------------- tempo
  /// `{vez}` demora demais. A Mesa cochicha com quem espera e lhe dá serviço.
  hesitacao(Olhar.rival, 1),

  /// `{rival}` segurou COBRAR e acendeu um pavio para `{vez}`. A Mesa fala com
  /// quem cobrou.
  cobrar(Olhar.rival, 3),

  /// Os últimos segundos do pavio de `{vez}`, em cochicho para quem espera.
  pavioAcabando(Olhar.rival, 2),

  /// O pavio acabou, a arma virou para `{vez}` e era cheio.
  estouroCheio(Olhar.vez, 3),

  /// O pavio acabou, a arma virou para `{vez}` e era vazio: a vez passa.
  estouroVazio(Olhar.vez, 3),

  /// Quem espera não para de bater no couro enquanto `{vez}` decide. Bater vale, e
  /// uma dica convida: a Mesa reclama, mas não proíbe.
  foraDaVez(Olhar.rival, 1),
  pausa(Olhar.ambos, 2),
  voltaDaPausa(Olhar.ambos, 2),

  // --------------------------------------------------------- Olho no Olho
  /// `{vez}` está carregando em segredo. A Mesa cochicha com quem vai receber.
  carregar(Olhar.rival, 2),

  /// `{vez}` deu a palavra e espera `{rival}` decidir. A Mesa cochicha para
  /// atrapalhar, sem dizer se era verdade. `{'palavra': 'cheio'}` ou `'vazio'`.
  sustente(Olhar.vez, 1),

  /// `{vez}` carregou e nunca olhou o cartucho.
  carregouSemOlhar(Olhar.ambos, 3),

  /// O pavio de `{vez}`, que carregava, acabou sem palavra: custa vela.
  silencio(Olhar.vez, 3),

  /// Pergunta da mesa: quem recebe lê em voz alta, quem carregou responde.
  pergunta(Olhar.ambos, 3),

  /// Fim de troca: aqui `{vez}` é quem recebeu e decidiu, `{rival}` é quem
  /// carregou. [falaDaTroca] escolhe a certa.
  ///
  /// Disseram vazio, era cheio, `{vez}` encarou.
  mentiraColou(Olhar.vez, 3),

  /// Disseram vazio, era cheio, `{vez}` devolveu.
  mentiraPega(Olhar.rival, 3),

  /// Disseram cheio, era vazio, `{vez}` encarou: ninguém perde vela.
  mentiraEncarada(Olhar.rival, 3),

  /// Disseram cheio, era vazio, `{vez}` devolveu: o medo soprou.
  medoApagou(Olhar.vez, 3),

  /// Disseram vazio, era vazio, `{vez}` devolveu: o medo soprou à toa.
  verdadeDesacreditada(Olhar.vez, 3),

  /// Disseram cheio, era cheio, `{vez}` encarou.
  avisoIgnorado(Olhar.vez, 3),

  /// Disseram cheio, era cheio, `{vez}` devolveu.
  verdadePaga(Olhar.rival, 3),

  /// Disseram vazio, era vazio, `{vez}` encarou: ninguém perde vela.
  confianca(Olhar.ambos, 2),

  /// Três vazios encarados em sequência: a casa serra o cano.
  calmaria(Olhar.ambos, 3),

  // --------------------------------------------------------- Lei da Casa
  /// Lei nova na mesa: `{'lei': 'dobro'}`, com o id da lei. Queima junto com a
  /// carta, antes de qualquer efeito: nada apagou, girou nem passou ainda.
  lei(Olhar.ambos, 3),

  /// A arma parou em `{alvo}` sem ninguém mirar nem puxar, e era cheio: a lei
  /// `garrafa`, ou uma Corda sem cabo de guerra.
  garrafaCheio(Olhar.ambos, 3),

  /// Parou em `{alvo}` do mesmo jeito, e era vazio.
  garrafaVazio(Olhar.ambos, 2),

  /// Lei `firme`: `{vez}` tirou o dedo no susto e perdeu uma vela.
  tremeu(Olhar.ambos, 3),

  /// Lei `troco`: `{vez}` acertou `{rival}`, a arma girou sozinha e devolveu um cheio.
  devolveuCheio(Olhar.ambos, 3),

  /// O mesmo, mas a devolução saiu vazia.
  devolveuVazio(Olhar.ambos, 3),

  /// Lei `silencio`: a Mesa puxa conversa com quem não pode falar.
  puxaConversa(Olhar.ambos, 2),

  /// Lei `silencio`: `{vez}` segurou FALOU, e `{alvo}` perdeu a vez. A Mesa não ouviu
  /// nada: acreditou. `{'caso': 'algema'}` se em vez disso `{vez}` se soltou.
  falou(Olhar.ambos, 3),

  // -------------------------------------------------------------- Duvido
  /// Cada pessoa vai espiar um cartucho; depois vêm os lances.
  espiaDupla(Olhar.ambos, 2),

  /// `{vez}` deu um lance de `{n}`. [falaDoLance] escolhe entre baixo, alto e
  /// máximo.
  lanceBaixo(Olhar.ambos, 2),
  lanceAlto(Olhar.ambos, 2),
  lanceMaximo(Olhar.ambos, 3),

  /// O pavio acabou sem resposta de `{vez}`, e a casa decidiu: `{'caso': 'lance'}`
  /// se disse um, `{'caso': 'duvido'}` se duvidou.
  pavioFalou(Olhar.ambos, 3),

  /// `{vez}` duvidou; `{rival}` vai ter de aguentar `{n}`.
  duvido(Olhar.ambos, 3),

  /// Mais um clique, e a Mesa conta junto. `{n}` = quantos já foram.
  clique(Olhar.ambos, 2),

  /// Falta um clique para `{vez}` cumprir o lance; `{rival}` duvidou.
  quaseNoFim(Olhar.ambos, 3),

  /// `{vez}` achou o cheio antes de cumprir o lance.
  caiuNoLance(Olhar.vez, 3),

  /// `{vez}` aguentou tudo; a arma vira para `{rival}`, que duvidou.
  aguentou(Olhar.rival, 3),

  /// O troco: o cheio saiu em quem duvidou.
  contaDaDuvida(Olhar.alvo, 3),

  // --------------------------------------------------------- A Casa Joga
  // Aqui a Mesa não narra: joga contra a dupla. Não existe `{rival}`. `{vez}` é quem
  // agiu, `{outro}` é a outra pessoa. O começo é [inicioModo].

  /// `{vez}` acertou a casa e apagou uma chama azul. `{'humor': 'calma'}` na primeira
  /// metade das fileiras, `'aflita'` na segunda. `{'caso': 'duas'}` se foram duas de uma vez.
  casaChama(Olhar.ambos, 3),

  /// A primeira fileira apagou: a casa acende a segunda, e dali em diante a gaveta dela
  /// tem mais cheios. É aqui que isso se conta.
  ///
  /// Com `{'caso': 'folha'}`, na descida do dia, é um degrau que apagou, e a próxima fileira
  /// está no de baixo: a frase leva a dupla até a escada, e lá quem fala é [degrau].
  casaFileira(Olhar.ambos, 3),

  /// Sobrou uma chama azul, e não vem outra fileira.
  casaUltimaChama(Olhar.ambos, 3),

  /// `{vez}` atirou na casa e era vazio.
  casaVazio(Olhar.ambos, 2),

  /// `{vez}` atirou em si e era vazio: a vez continua.
  casaSorte(Olhar.ambos, 2),

  /// `{vez}` atirou em si e era cheio. A Mesa agradece, com toda a educação: é vela que
  /// ela não vai precisar apagar.
  casaAgradece(Olhar.ambos, 3),

  /// `{vez}` usou um item: `{'item': 'saw'}`.
  casaItem(Olhar.ambos, 2),

  /// Enquanto cada pessoa vê o cartucho da outra e resolve se entra na frente. A Mesa
  /// cochicha uma coisa diferente a cada lado, sobre o que `{outro}` não sabe.
  /// `{'caso': 'espelho'}` quando cada pessoa vê o próprio, `Match.mirrored`.
  ///
  /// Nunca diz nem deixa entender se é cheio ou vazio: o papel se lê dos dois lados.
  casaCochicho(Olhar.vez, 2),

  /// Só `{vez}` entrou na frente, e o cartucho era cheio. O de `{outro}` voltou na casa:
  /// `{'caso': 'troca'}` se também era cheio, `'errada'` se era vazio, e aí quem devia
  /// ter ido era `{outro}`.
  casaPagou(Olhar.ambos, 3),

  /// Só `{vez}` entrou na frente, de um vazio, e o cartucho de `{outro}` voltou na casa:
  /// `{'caso': 'cheio'}` ou `'vazio'`.
  casaDevolvido(Olhar.ambos, 3),

  /// As duas pessoas entraram na frente, e cada uma levou o seu cartucho.
  /// `{'caso': 'cheio'}` se algum era.
  casaTrombada(Olhar.ambos, 3),

  /// Ninguém entrou, e deu no mesmo. `{'caso': 'cheio'}` ou `'vazio'`.
  casaNinguem(Olhar.ambos, 3),

  /// Por causa de qualquer um dos dois desencontros, a casa acendeu uma chama de volta.
  /// `{'caso': 'gula'}` de `Cellar.greed` para baixo, onde ela acende duas, se couberem.
  casaAcendeu(Olhar.ambos, 3),

  /// A dupla segurou FALAMOS: alguém falou ou fez sinal na pergunta. `{'caso': 'acende'}`
  /// se já coube uma chama, `'anota'` se a fileira estava cheia.
  casaFalou(Olhar.ambos, 3),

  /// Abriu lugar na fileira, e a casa acende o que tinha anotado: uma chama ou mais.
  casaCobra(Olhar.ambos, 3),

  /// Três perguntas certas seguidas, ou mais, e ninguém segurou FALAMOS. A Mesa provoca,
  /// sem acusar.
  casaDesconfia(Olhar.ambos, 2),

  /// A dupla senta em um degrau do porão, do segundo em diante: `{'degrau': 'mirror'}`.
  degrau(Olhar.ambos, 3),

  /// A dupla venceu no degrau mais fundo que havia, e abriu o seguinte:
  /// `{'degrau': 'mute'}`.
  degrauAbriu(Olhar.ambos, 3),

  /// A folha de hoje acabou de ser arrancada, antes da primeira carga: o que estaria no verso
  /// dela. `{'caso': 'seg'}` a `'dom'`, ou a data que o dia tiver, em `efemeride`. A frase é a
  /// mesma em todo aparelho, como a escada: quem escolhe é [Narrador.doDia].
  folhinha(Olhar.ambos, 3),

  /// A descida do dia acabou antes do sol. `{'caso': 'porta'}` se não passaram do primeiro
  /// degrau, `'raso'` no segundo e no terceiro, `'meio'` até o sexto, `'quase'` nos dois últimos.
  folhinhaFim(Olhar.ambos, 3),

  /// A dupla venceu no fundo, no lugar de [casaPerdeu]: a noite acabou, entrou o sol, e só
  /// então ela fala. É a única hora em que não faz pose. `{'caso': 'primeira'}` quando
  /// ninguém tinha visto o dia nascer neste aparelho: nem ela.
  amanhece(Olhar.ambos, 3),

  /// No fim da segunda partida da vida do aparelho, antes da conta. Quem ouve acabou de
  /// brigar e não sabe que a casa joga: a linha diz que é uma pergunta só, para as duas
  /// pessoas juntas, e que, se acertarem, a Mesa paga.
  cortesia(Olhar.ambos, 3),

  /// Acertaram: a conta é por conta da casa. Com `{'caso': 'fiado'}`, a partida valia
  /// `{aposta}`, que `{perdedor}` continua devendo: a casa paga a conta, não a louça.
  cortesiaPaga(Olhar.ambos, 3),

  /// Erraram: a conta vem com os dez por cento. `{'caso': 'fiado'}` como em [cortesiaPaga].
  cortesiaCobra(Olhar.ambos, 3),

  /// As chamas acabaram: a dupla venceu. `{'caso': 'pergunta'}`, às vezes, quando foi uma
  /// pergunta que apagou a última: depois dela ninguém mais tem como segurar FALAMOS.
  casaPerdeu(Olhar.ambos, 3),

  /// `{alvo}` ficou no escuro, e as duas pessoas perderam.
  casaVenceu(Olhar.ambos, 3),

  // ------------------------------------------------------------------ fim
  /// `{vencedor}`, `{perdedor}`.
  fimRodada(Olhar.ambos, 3),

  /// `{vencedor}`, `{perdedor}`.
  fimPartida(Olhar.ambos, 3),

  /// `{vencedor}` levou `{n}` partidas seguidas da dupla, três ou mais.
  sequencia(Olhar.ambos, 3),

  /// `{vencedor}` venceu depois de três derrotas seguidas ou mais.
  jejum(Olhar.ambos, 3),

  /// Pediram outra. `{vencedor}` e `{perdedor}` da partida anterior. Com `{'caso': 'manha'}`,
  /// ela tinha acabado com o sol na mesa ([amanhece]), e anoiteceu de novo.
  revanche(Olhar.ambos, 3),

  /// Saíram no meio da partida.
  abandono(Olhar.ambos, 2);

  const Fala(this.olhar, this.peso);
  final Olhar olhar;
  final int peso;
}

/// A voz da Mesa. Cada momento é um baralho: nenhuma linha volta antes de as
/// outras saírem. Com um [Random] semeado, a ordem é sempre a mesma.
class Narrador {
  Narrador([Random? rng]) : _rng = rng ?? Random();

  /// A memória da noite: vale do título à última revanche, para a Mesa não se
  /// repetir de uma partida para a outra.
  static final daNoite = Narrador();

  final Random _rng;
  final _ditas = <Fala, List<String>>{};

  /// Voz baixa: enquanto alguém está na última vela, os comentários de até
  /// [curta] caracteres saem primeiro. As falas de peso 3 são o próprio momento
  /// e não encolhem.
  bool baixo = false;
  static const curta = 32;

  /// Uma linha para [f], com as variáveis de [vars] no lugar.
  ///
  /// Linhas que pedem uma variável ausente ficam de fora, então a tela nunca
  /// mostra chaves. `{N}` é `{n}` com inicial maiúscula, e números até vinte
  /// saem por extenso: `{'cheios': '3'}` vira "três cheios".
  String falar(Fala f, {Map<String, String> vars = const {}}) {
    final cabem = _cabem(f, vars), ditas = _ditas[f] ??= [];
    if (cabem.every(ditas.contains)) {
      // Baralho no fim: embaralha de novo, segurando as últimas.
      final velhas = [for (final l in ditas) if (cabem.contains(l)) l];
      if (cabem.length > 1) velhas.length -= max(1, cabem.length ~/ 3);
      ditas.removeWhere(velhas.contains);
    }
    var novas = [for (final l in cabem) if (!ditas.contains(l)) l];
    if (baixo && f.peso < 3) {
      final curtas = [for (final l in novas) if (_nua(l).length <= curta) l];
      if (curtas.isNotEmpty) novas = curtas;
    }
    final linha = novas[_rng.nextInt(novas.length)];
    ditas.add(linha);
    return _pronta(linha, vars);
  }

  /// A [n]ésima linha de [f], em roda. Não é sorteio nem lembra o que já saiu: com o número do
  /// dia, todo aparelho ouve a mesma, e amanhã ouve outra.
  static String doDia(Fala f, int n, {Map<String, String> vars = const {}}) {
    final cabem = _cabem(f, vars);
    return _pronta(cabem[n % cabem.length], vars);
  }

  /// As que cabem em [vars]. Se alguma foi escrita para o caso, só elas.
  static List<String> _cabem(Fala f, Map<String, String> vars) {
    final cabem = [for (final l in falas[f]!) if (_cabe(l, vars)) l], certas = [for (final l in cabem) if (_condicao.hasMatch(l)) l];
    return certas.isEmpty ? cabem : certas;
  }

  static String _pronta(String linha, Map<String, String> vars) => _nua(linha).replaceAllMapped(_variavel, (v) {
    final nome = v[1]!.toLowerCase(), valor = _dizer(nome, vars[nome]!);
    return v[1] == nome ? valor : valor[0].toUpperCase() + valor.substring(1);
  });

  static bool _cabe(String linha, Map<String, String> vars) {
    final so = _condicao.firstMatch(linha);
    return (so == null || vars[so[1]] == so[2]) &&
        _variavel.allMatches(linha).every((v) => vars[v[1]!.toLowerCase()]?.isNotEmpty ?? false);
  }

  static String _nua(String linha) => linha.replaceFirst(_condicao, '');

  /// Só o que se conta sai por extenso: quem assinou "7" na placa continua "7" na boca da Mesa.
  static String _dizer(String nome, String valor) => switch ((nome, int.tryParse(valor))) {
    ('n', final n?) => porExtenso(n),
    ('cheios', final n?) => '${porExtenso(n)} ${n == 1 ? 'cheio' : 'cheios'}',
    ('vazios', final n?) => '${porExtenso(n)} ${n == 1 ? 'vazio' : 'vazios'}',
    _ => valor,
  };

  static final _condicao = RegExp(r'^(\w+)=(\w+)\|');
  static final _variavel = RegExp(r'\{(\w+)\}');
}

/// `3` vira "três". Acima de vinte, ou negativo, fica em algarismos.
String porExtenso(int n) {
  const nomes = [
    'zero', 'um', 'dois', 'três', 'quatro', 'cinco', 'seis', 'sete', 'oito', 'nove', 'dez', //
    'onze', 'doze', 'treze', 'catorze', 'quinze', 'dezesseis', 'dezessete', 'dezoito', 'dezenove', 'vinte',
  ];
  return n >= 0 && n < nomes.length ? nomes[n] : '$n';
}

/// A fala certa para a carga que acabou de aparecer. Null na lei `apagao`: a
/// contagem é segredo, e qualquer comentário entregaria.
Fala? falaDaCarga(LoadInfo c) {
  if (c.hidden) return null;
  if (c.live == c.blank) return Fala.cargaEquilibrada;
  if (c.live == 1) return Fala.cargaUmCheio;
  return c.live > c.blank ? Fala.cargaCheia : Fala.cargaVazia;
}

/// A fala certa para o fim de uma troca de `bluff`. Nela, `{vez}` é quem
/// respondeu; só em [Fala.silencio] é quem carregou.
Fala falaDaTroca(BluffResult r) {
  if (r.bySilence) return Fala.silencio;
  final mentiu = r.lied!;
  return switch ((r.secret, r.faced!)) {
    (Shell.live, true) => mentiu ? Fala.mentiraColou : Fala.avisoIgnorado,
    (Shell.live, false) => mentiu ? Fala.mentiraPega : Fala.verdadePaga,
    (Shell.blank, true) => mentiu ? Fala.mentiraEncarada : Fala.confianca,
    (Shell.blank, false) => mentiu ? Fala.medoApagou : Fala.verdadeDesacreditada,
  };
}

/// A fala certa para um lance de `wager`: [n] cliques, com [total] cartuchos.
Fala falaDoLance(int n, int total) {
  if (n >= total - 1) return Fala.lanceMaximo;
  return n * 2 > total ? Fala.lanceAlto : Fala.lanceBaixo;
}
