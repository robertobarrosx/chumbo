# CHUMBO: balanço e uso das regras

Quem programa o palco lê **Como o palco usa**. Quem mexe em número de regra lê o resto: o que foi medido, o que mudou em relação aos documentos e como medir de novo. Vale para a v9: seis mesas, onze itens, doze leis, as sete cartas e o porão do `CARTAS.md`, e a folha do dia do `FOLHINHA.md`.

## Resumo

**Sem carta nenhuma aberta**, a mesa é a da v6, com uma regra a mais: os primeiros itens da partida trazem sempre um Palitinho ou uma Corda.

| Modo | Quem começa vence a partida | Metade acaba em até | 95% em até | A mais longa | Quem vence o round esteve atrás | 2ª pessoa age antes do fim do round |
|---|---|---|---|---|---|---|
| `classic` | 51,6% (51,7%) | 7,0 min (6,8) | 11,3 min | 21 min | 48% das vezes (45%) | 99,8% |
| `quick` | 52,1% (51,6%) | 4,3 min (4,0) | 6,0 min | 9 min | 53% (48%) | 99,5% |
| `chaos` | 51,4% (50,9%) | 5,0 min (5,3) | 7,5 min | 15 min | 76% (71%) | 100% |
| `bluff` | 52,4% (53,0%) | 3,6 min (3,1) | 5,7 min | 11 min | 45% (41%) | sempre |
| `wager` | 51,5% (52,6%) | 3,0 min em média (2,9) | sempre de 3 a 5 cargas | 7 min | 38% (37%) | sempre |

**Com Colete, Relógio e as duas leis novas**, e depois com a chave *Com leis* também ligada:

| Modo | Quem começa vence a partida | Metade acaba em até | 95% em até | A mais longa | Quem vence o round esteve atrás | 2ª pessoa age antes do fim do round |
|---|---|---|---|---|---|---|
| `classic` | 52,3% (52,8%) | 7,5 min (7,3) | 12,8 min | 24 min | 46% (44%) | 99,8% |
| `quick` | 52,1% (51,8%) | 4,8 min (4,5) | 6,8 min | 12 min | 51% (48%) | 99,8% |
| `chaos` | 51,4% (50,8%) | 5,5 min (5,8) | 8,5 min | 15 min | 73% (69%) | 100% |
| `classic` com leis | 51,2% (51,7%) | 8,0 min (8,0) | 14,3 min | 26 min | 53% (50%) | 99,4% |
| `quick` com leis | 50,3% (50,7%) | 5,3 min (5,3) | 8,3 min | 16 min | 58% (53%) | 98,9% |

Fora dos parênteses, duas pessoas igualmente **fortes**: contam tudo e escolhem bem. Dentro, duas pessoas **comuns**: erram a conta em um de cada dez tiros, têm medo de mirar em si, escolhem por impulso e às vezes deixam o pavio acabar. Margem de erro para quem começa: 0,3 ponto sem cartas (0,5 em `classic`, medido de novo com a Lupa abaixo), 0,4 com elas, 0,9 em `classic` com leis. As duas linhas com leis são de antes do Palitinho ou da Corda garantidos. "A mais longa" é a pior de todas as partidas medidas, 12 mil ou mais; em `wager`, o máximo que as regras permitem.

**Um Palitinho ou uma Corda, sempre.** O que o jogo tem de seu são as disputas em que as duas pessoas põem a mão no aparelho, e em quase 4 de cada 10 partidas os primeiros itens não traziam nenhuma. Agora, quando a sorte não traz, um dos dois entra no lugar de um item sorteado, de um lado qualquer. A mudança em quem começa, em pontos, com as mesmas sementes e as mesmas pessoas, com a regra e sem ela:

| | `quick` | `classic` | `chaos` |
|---|---|---|---|
| partidas em que a regra age | 40% | 36% | 36% |
| quem começa, pessoas fortes (e comuns) | +0,0 ±0,3 (−0,2 ±0,3) | −0,2 ±0,2 (+0,0 ±0,2) | −0,1 ±0,3 (−0,1 ±0,3) |
| o mesmo, com todas as cartas | −0,1 ±0,4 (−0,1 ±0,4) | +0,1 ±0,4 (+0,0 ±0,4) | −0,1 ±0,4 (−0,3 ±0,4) |
| partidas com Palitinho ou Corda, com a regra e sem ela | 99% e 97% | 99% e 96% | 99% e 96% |

Quem começa não ganha nem perde com isso, e as partidas duram o mesmo.

**Uma Lupa no primeiro minuto.** No round 1 do Duelo não há itens, e um par novo só conhecia o primeiro segredo da noite perto do quinto minuto. Agora, na segunda carga desse round, quem **não** está na vez ganha uma Lupa (`RoundConfig.taste`, `LoadInfo.tasted`). Medido em 32 mil partidas, quem começa vence 51,6% ±0,5 entre pessoas fortes e 51,7% ±0,5 entre comuns; antes eram 51,9% e 52,7%. A partida dura o mesmo. Dar uma Lupa a cada lado foi testado e não ficou: a de quem está na vez vale mais, e quem começa subia para 53,9%. As linhas com cartas e com leis são de antes dela.

**Com a Corda refeita.** Em 24/12/2026 a Corda mudou, e as cenas do Relógio, da Venda e da Casa foram cronometradas. Todas as mesas com itens foram medidas de novo, e o equilíbrio ficou onde estava: quem começa mudou menos de um ponto em todas as linhas. Com as cartas abertas, a partida ficou de 6 a 11 segundos mais longa. O que mudou de verdade foi o peso da mão: está em *Corda e Relógio*. São de antes, porque a Corda quase não pesa neles: os números entre parênteses em *Quanto vale cada item*, *A última vela*, a conta do Relógio, *Jogar bem compensa* e o treino das pessoas fortes de `classic` com leis.

**Contra a Casa**, um par atento vence de 42% a 59% das partidas, conforme gaste os itens ao acaso ou bem. Um par que só alterna fica 33 pontos abaixo ou mais, e quem entra sempre ou nunca não vence nenhuma. A tabela está em *A Casa Joga*. No porão, o mesmo par, com itens bem usados, desce de 59% no primeiro degrau a 21% no oitavo, e leva de 22 a 34 partidas, em média, para vencer lá embaixo, conforme use os itens: *O porão*.

**Na folha do dia**, metade das descidas desse par acaba até o quinto degrau, e uma em cada dez vê o sol. Quem não se olha nunca passa do quarto. Nenhuma folha é impossível nem de graça, porque cada uma foi jogada antes de impressa: *A descida do dia*.

Metas: de 49% a 53% para quem começa, 2ª pessoa agindo em pelo menos 97% dos rounds, e a duração do `MODOS.md` (Duelo de 4 a 8 minutos, Pavio Curto de 2 a 4, Lei da Casa de 3 a 7). As duas primeiras batem em todas as linhas. A duração típica também, menos no Pavio Curto, que passa dos 4 minutos: 4,3 sem cartas, 4,8 com elas e 5,3 com leis. O Duelo com leis está no limite, em 8,0. As leis são uma escolha do par.

## Como o palco usa

Importe `lib/game/rules.dart`, e `letters.dart` para os presentes. Pessoa é sempre 0 ou 1 e nunca muda de índice. O palco **anima os objetos devolvidos**, nunca compara estados: tudo o que as regras fazem sozinhas está no resultado, na ordem em que deve aparecer.

### Laço comum: `classic`, `quick`, `chaos`

```dart
final m = Match(mode, lesson: primeiraPartidaDoAparelho,
    gifts: caderneta.gifts, lawful: caderneta[Option.lawful]);
var starter = vencedorDoSaque;
while (!m.matchOver) {
  m.startRound(first: m.nextStarter ?? starter);
  while (!m.roundOver) {
    if (m.chamber.isEmpty) {
      final info = m.load();                    // animar LoadInfo
      if (info.draw) m.takeTurn(await saqueCurto());
    }
    // vez de m.turn; pavio de m.fuseSeconds segundos (0 = sem relógio)
    // itens: se m.blocked(item) == null -> m.use(m.turn, slot);
    //        se m.duel ficou true, resolva a disputa antes de qualquer outra coisa
    // tiro:  m.shoot(alvo)   |   pavio acabou: m.timeout()
    //        se r.draw: m.takeTurn(await saqueCurto())
  }
  m.finishRound();                              // devolve quem venceu
}
final fim = m.summary();                        // resultado, caderneta
```

- `lawful` põe uma lei em cada carga de `quick` e `classic`; nas outras mesas não faz nada. `m.lawful` diz se esta partida tem leis.
- `m.thought(tempo)`: chame antes de cada `use`, `shoot`, `raise`, `bluffSay` etc. com o tempo que a pessoa levou. Alimenta "maior hesitação".
- Reinicie o pavio depois de **cada** `use` e **cada** tiro. *Cobrar* (modos sem relógio): `claimAfterSeconds` (25) e `claimFuseSeconds` (10), depois `timeout()`.
- Caixa da espiada: `m.knownBy(p)` lista `(posição a partir de 1, tipo atual)` de tudo o que `p` já viu e ainda está na arma. Já anda com a câmara e já inverte com a moeda.
- "Contagem sempre à vista": `m.liveLeft` (CHEIOS como foram carregados) e `m.chamber.length`; se `m.flipped`, o cartucho da vez foi invertido por moeda e ninguém sabe para que lado a conta foi. `m.untold` diz que ninguém ouviu quantos são CHEIOS (*Apagão*, conta calada do porão): aí só o total pode aparecer.

#### Cartas e presentes

O que cada carta abriu entra na partida por `gifts`. Sem presente nenhum, a mesma semente dá a mesma partida da v6, jogada por jogada, menos onde os primeiros itens não traziam Palitinho nem Corda: `test/game/v6_test.dart` confere 600, das quais 457 são idênticas e 143 mudam por isso.

```dart
if (caderneta.due case final carta?) {          // uma por partida, antes do saque
  caderneta.openLetter();                       // quando os dois viram a folha
  final jaVale = m.receive(carta);              // o que o cartão pode prometer
}
```

A primeira carta não espera a partida acabar. Num aparelho onde ninguém terminou partida nenhuma, em mesa de mais de uma rodada (`mode.rounds.length > 1`), ela vem entre a primeira e a segunda: depois de `m.finishRound()` e antes do `m.startRound` seguinte, com o mesmo código e `caderneta.midway` no lugar de `due`. O Colete cai na primeira carga da rodada 2.

| Carta aberta agora | `receive` devolve `true` em | Nesta partida |
|---|---|---|
| Colete caseiro | `quick`, `classic`, `chaos`, `house` | um em cada bandeja já na carga seguinte, mesmo no round sem itens: `LoadInfo.gift` |
| Relógio | `quick`, `classic`, `chaos` | o mesmo |
| Chumbo trocado e Silêncio | `quick`, `classic`, `chaos` | uma em cada uma das duas primeiras cargas, nessa ordem. Depois a mesa volta ao normal: em `chaos`, o primeiro baralho não repete as duas |
| A Casa Joga | `house` | é outra mesa: vale na partida que for jogada nela |
| Com leis | `quick`, `classic` | uma lei por carga |
| Fiado, O bar é de vocês | todas | as regras não mudam |

#### Colete caseiro e Relógio

- **Colete caseiro**: age no `use`. `m.vests[p]` diz quem está de colete. O próximo tiro em `p`, venha de onde vier, traz `vest` no resultado: `held` (era CHEIO, a chapa levou no lugar da vela, `damage` 0) ou `fell` (era VAZIO, desmontou à toa).
- **Relógio**: `use` deixa `m.phase == MatchPhase.watch` e `m.duel` em `true`. O palco mede e chama `final w = m.settleWatch(ms0, ms1)`, em milissegundos desde o sinal, `null` para quem ainda segurava. `w.times` volta arredondado em centésimos: é o que a mesa mostra e o que as regras comparam. `w.loser` já está com as algemas (`m.cuffed`), com a mesma cena delas; `null` é empate. Os números são `watchGoal`, `watchTie` e `watchLimit`.
- Nenhum dos dois passa a vez: a pessoa continua com a arma.

#### Palitinho, Corda e Venda

As cenas estão no `ITENS_DUO.md`. As regras só recebem o placar, sempre por **pessoa** (0 e 1), não por lado.

```dart
final r = m.use(dono, slot);                    // o item se gasta aqui
switch (m.phase) {
  case MatchPhase.sticks:
    final s = m.settleSticks(dedos0, dedos1);   // 1, 2, ou 0 para quem não mostrou
    if (m.phase == MatchPhase.take) {           // só se quem usou venceu; prazo: m.fuseSeconds (8)
      final t = m.take(slotRival);              // acabou o prazo: m.take(null), a casa sorteia
    }
  case MatchPhase.rope:
    final tiro = m.settleRope(quemVenceu);      // null: arrebentou ou ninguém veio
  default:                                      // os outros sete itens já agiram, a Venda inclusive
}
// daqui em diante é o laço comum: m.turn não mudou, e o round pode ter acabado
```

- `m.duel` é `true` do `use` até o fim do `settle` ou do `take`. Nesse meio-tempo `use`, `shoot` e `timeout` são erro, e `m.blocked` responde "A disputa ainda não acabou".
- `SticksResult`: `fingers` (o que cada pessoa mostrou) e `winner`. Se quem usou perdeu, só o palitinho se foi.
- `take` devolve `(item, from, to)`: o item saiu do slot `from` da bandeja rival e está no slot `to` de `m.turn`, pronto para usar ainda nesta vez. Com um item só do outro lado, chame `take` direto, sem escolha.
- `settleRope` devolve o mesmo `ShotResult` de um tiro, com `rope: true`: `shooter` é quem venceu, `target` leva o cartucho, e a vez e as algemas não mudam. Reaproveite a animação de tiro. Com `null` nada dispara: o cartucho e a serra continuam no cano.
- **Venda**: `r.seen` traz `[(1, CHEIO), (2, VAZIO)]`, que já entraram em `m.knownBy(m.turn)`. Quantos ela mostra é `blindfoldShells`: use a constante no texto do cartão.
- Em *Mão trocada*, Corda e Venda saem da bandeja rival (`m.use(rival, slot)`), mas quem usou continua sendo `m.turn`.

#### `LoadInfo`, na ordem de animação

| Campo | O que animar |
|---|---|
| `mended` | o cano serrado sem uso é consertado (a serra se perdeu). `m.sawed` continua `true` até o `load()`, então o cano segue cortado enquanto a câmara está vazia |
| `law` | carta da lei (`null` quando a carga não tem) |
| `turned` | *Vira a mesa*: velas, itens, algemas e coletes trocaram de pessoa. Tudo o que vem depois já está no novo dono |
| `lateStarted` | começa a madrugada: a casa serra o cano até o fim do round (`m.late` continua `true`) |
| `shown` | cartuchos. CHEIOS primeiro, ou a ordem real se `ordered` (*De cor*). Se `hidden` (*Apagão*, ou a conta calada do porão), mostre só `shown.length` |
| `live`, `blank` | contagem (não mostrar se `hidden`) |
| `gift` | o item da carta que acabou de abrir: é o primeiro de `dealt[p]` nos dois lados |
| `dealt[p]` | itens entregues a `p`: `(slot, item)`, extras no fim. Os primeiros itens da partida trazem sempre um Palitinho ou uma Corda, em pelo menos uma das bandejas (`quick`, `classic` e `chaos`) |
| `consoled` | quem perdeu o round anterior e está atrás no placar: ganhou um *Alicate* por conta da casa, o último de `dealt[consoled]`. `null` no round que decide a partida |
| `tasted` | quem esperava quando chegou a segunda carga do round 1 do Duelo: ganhou uma *Lupa* (`RoundConfig.taste`), a única de `dealt[tasted]` se nenhuma carta trouxe a sua. `null` no resto |
| `relit[p]` | velas reacesas (*A casa paga*) |
| `freed` | quem perdeu o primeiro saque para as algemas e se soltou (*Saque*) |
| `draw` | faça o saque curto e chame `takeTurn(p)`. Se ninguém pôs o dedo, não chame: vale a ordem normal |

#### `ShotResult`, na ordem de animação

| Campo | O que animar |
|---|---|
| `forced` | estouro: a arma vira sozinha para `target` |
| `rope` | tiro da Corda: `shooter` venceu a disputa e a vez não passa |
| `skipped` | VAZIOS cuspidos antes do tiro (só no troco de `wager`) |
| `shell`, `shooter`, `target`, `damage` | o tiro. `damage` é 0, 1 ou 2, já limitado às velas que restavam |
| `wasSawed` | o CHEIO valia dois (serra, madrugada ou *Dose dupla*). Depois do tiro use `m.sawed` para o sprite; em madrugada e *Dose dupla* o visual serrado fica (`m.doubled`) |
| `vest` | o que houve com o colete de `target`: `held`, `fell` ou `null` se não havia |
| `back` | *Chumbo trocado*: a arma gira na hora e dispara outro `ShotResult`, de quem levou em quem atirou. Mostre inteiro antes dos campos abaixo |
| `killed` | última vela de `target`: o round acabou e o resto da câmara foi descartado. Se houver `back`, olhe também `back.killed`: a devolução pode ter apagado a última de `shooter` |
| `cuffsBroke` | as algemas de `1 - shooter` quebram e `shooter` segue na vez |
| `turnPassed` | a luz atravessa a mesa até `m.turn` |
| `dealt` | *Indenização*: itens entregues a `target` |
| `draw` | *Saque*: faça o saque curto e chame `takeTurn(p)` |

`ItemResult`: `seen` (lupa e venda: lista de `(posição a partir de 1, tipo)`, só para quem usou), `shell` (alicate: o que saiu, à vista de todos) e `delta` (aspirina: velas reacesas).

#### Leis: o que muda nas chamadas

| Lei | Chamada |
|---|---|
| `garrafa` | `final alvo = m.spin();` gire até `alvo` e chame `m.shoot(alvo)`. Depois de `spin()` todo item fica bloqueado |
| `trocada` | `m.use(rival, slot)`; consulte `m.blocked(item, stolen: true)`. Os itens próprios respondem "Hoje só valem os itens do outro lado" |
| `saque` | veja `draw` acima |
| `firme` | depois do tiro, `m.flinch(p)` para cada pessoa que tremeu; devolve velas perdidas (0 ou 1). Não use após `timeout()` |
| `vira` | alterne `flipped` (só frente a frente) ao ver `info.turned` |
| `troco` | nada a chamar: veja `back` acima |
| `silencio` | se `m.canAccuse(p)`, quem espera pode acusar: `m.accuse(p)` devolve `(by, turnPassed, cuffsBroke)`. A vez é de quem acusou. Se essa pessoa estava nas algemas, elas quebram e a vez não muda. Uma vez por pessoa em cada carga; serra e moeda continuam no cano. Reinicie o pavio |
| demais | nada além dos campos de `LoadInfo` e `ShotResult` |

### `bluff`

```dart
m.startRound(first: starter);                   // cada bandeja ganha uma serra no slot 0
while (!m.roundOver) {
  final b = m.bluffBegin();                     // b.loader; b.sawedByHouse = calmaria serrou o cano
  // quem carrega (m.turn == b.loader), pavio de m.fuseSeconds = 20:
  //   toque curto: m.bluffToggle()   segurar: mostrar m.secretFor(m.turn)
  //   serra: m.use(m.turn, 0), se m.blocked(Item.saw) == null
  final BluffResult r;
  if (palavra != null) {
    m.bluffSay(palavra);                        // agora m.turn é quem recebe; pavio 25; m.said
    // serra: m.use(m.turn, 0)
    r = m.bluffAnswer(face: encarou);           // pavio acabou: bluffAnswer(face: true, forced: true)
  } else {
    r = m.bluffMute();                          // pavio acabou sem palavra
  }
}
m.finishRound(); m.summary();
```

`BluffResult`: `loader` (quem carregou), `bySilence`, `shot` (reaproveite a animação de tiro; `null` no silêncio), `secret` (**não mostrar** se `bySilence`), `said`, `lied`, `faced`, `byFear` (o tiro foi VAZIO e o medo apagou a vela de quem recebeu), `loser` (`null` se ninguém perdeu), `damage` (0, 1 ou 2), `killed`, `stuck` (a mentira colou). `secretFor(p)` responde só a quem carrega. `m.calm` conta VAZIOS encarados em sequência; `m.bluffLog` guarda todas as trocas do round.

### `wager`

```dart
m.startRound(first: starter);
while (!m.roundOver) {
  final info = m.load();                        // 1 CHEIO; m.turn abre os lances; pavio 12
  // cada pessoa espia m.spotFor(p) -> (posição, tipo)
  m.wagerOpen();                                // pavio 20 por lance
  // m.raise(n), com m.minBid <= n <= m.maxBid, ou m.doubt(); m.turn alterna
  // pavio do lance acabou: m.bid == 0 ? m.raise(1) : m.doubt()
  while (m.phase == MatchPhase.pull) {
    final r = m.pull();                         // pavio 8; acabou: chame pull() do mesmo jeito
  }
  if (m.phase == MatchPhase.payback) m.payback(); // r.skipped VAZIOS e o CHEIO em quem duvidou
}
m.finishRound(); m.summary();
```

Depois de cada carga `m.phase` volta a `idle` e `m.turn` já é quem perdeu a vela, que abre a próxima. `m.bids` guarda `(pessoa, lance)`; `m.pullsLeft` é o contador da cena. Com 1 vela de cada lado: ÚLTIMA VELA.

### `house`

```dart
final m = Match(GameMode.house, gifts: caderneta.gifts, depth: degrau); // Cellar, até caderneta.cellar
m.startRound(first: starter);
while (!m.roundOver) {
  if (m.houseTurn) {
    final proprio = m.mirrored;                 // esta pergunta mostra a cada pessoa o próprio cartucho
    final s = m.houseAsks();                    // s[p] é o cartucho de p: mostre a p só s[1 - p], ou s[p] se proprio
    final r = m.houseFront(entrou0, entrou1);   // pavio de m.fuseSeconds (6)
    final cobradas = m.houseCollects();         // chamas anotadas que agora couberam
  } else {
    // se m.canTell, quem espera pode segurar FALAMOS: final acesas = m.houseHears();
    if (m.chamber.isEmpty) m.load();            // se m.untold, mostre só quantos cartuchos há
    // itens das duas bandejas: m.use(dono, slot), se m.blocked(item, stolen: dono != m.turn) == null
    // m.shoot(Match.house) ou m.shoot(m.turn); pavio acabou: m.timeout()
    final cobradas = m.houseCollects();         // depois de cada tiro também
  }
}
m.finishRound(); m.summary();
```

- Disputas na sorte: no lugar dos polegares, `final [a, b] = m.houseDraws()`, e depois `m.houseFront(a, b)`.
- Alguém soltou cedo demais: `m.houseTakesBack()` recolhe os dois cartuchos, e a Casa pergunta de novo com outros. Só uma vez por partida: depois devolve `false`, e vale o que cada pessoa fez. Da pressa em diante devolve `false` já na primeira, menos com `lesson`.
- `m.flames` são as chamas acesas da fileira `m.row` (0 ou 1); `m.flamesLeft` soma a que ainda vem.
- Depois do tiro de uma pessoa a vez já é da outra. `m.houseTurn` diz se antes disso vem a pergunta: não vem depois de um VAZIO em si, que mantém a vez, nem depois do tiro que apaga a primeira fileira (`m.relit`).
- **FALAMOS**: `m.canTell` vale da pergunta até a vez passar, uma vez só. `m.houseHears()` devolve quantas chamas acendeu: 1, ou 0 quando a fileira está cheia. O que não coube fica em `m.owedFlames`, atravessa para a fileira seguinte e some com o fim da partida. `m.houseCollects()` acende o que couber: chame depois de cada tiro e de cada pergunta, e anime só se vier mais que zero.
- **Porão**: `m.depth` é o degrau e `m.under(Cellar.x)` diz se a regra x vale nele. Velas, itens, contagem, chamas e espelho já saem certos das regras. É do palco o tempo da janela: `blink` a fecha na primeira batida, `hurry` troca o compasso para pensar por uma batida.
- **Folha do dia**: `Match(GameMode.house, gifts: caderneta.gifts, day: Day.today())`, sem `depth`. São oito fileiras curtas (`m.rows`, `m.rowFlames`), uma por degrau: quando `m.relit` acende a seguinte, `m.depth` já é o degrau de baixo, com as regras dele, e no fundo as velas voltam a duas de cada lado (`m.maxLives`). `m.mirrored` recomeça em cada degrau com uma pergunta comum. `m.mark` é até onde foram (`steps`, `flames`, `asked`, `inTune`, `dawn`), a qualquer hora. Cargas, perguntas, itens e a escolha de `houseDraws` saem do dia e do papel de cada pessoa, quem começou e quem não: o `rng` do `Match` não entra em nada disso.
- **Por conta da casa**: `Match(GameMode.house, treat: true)`. Uma vela de cada lado, uma chama, nada na arma nem na bandeja, `m.houseTurn` já na abertura, e sempre um CHEIO e um VAZIO na mesa. Qualquer resposta acaba com ela, e `houseBill.won` diz se foi a certa. Não passa por `record`: quem guarda é `caderneta.treat`.
- `HouseResult`: `stepped` e `shells` por pessoa; `alone` (quem entrou sem companhia, ou `null`); `damage` e `vests` por pessoa; `back` (o cartucho que voltou nas chamas) e `flames` (quantas ele apagou, 0 ou 1); `lit` (chamas que a Casa reacendeu porque não entrou exatamente uma pessoa: até uma, ou até duas da gula em diante); `inTune` (entrou só a pessoa certa); `relit` (acabou a primeira fileira, a segunda está acesa); `killed`.
- `m.summary().house` é a conta única. `won`; `row` e `flames` (onde parou); `asked`, `inTune` e `strangers` (o que duas moedas teriam feito com os mesmos cartuchos); `stepped`, `crashes` e `blanks` (quantas vezes cada pessoa entrou, entraram as duas, ninguém entrou); `tune` (o jeito da dupla); `missed` (quem devia ter entrado na última pergunta); `depth` (o degrau); `talked` (quantas vezes seguraram FALAMOS). `winner` 0 são as duas pessoas, 1 é a Casa.
- `lost[p]` diz onde ficou cada vela de `p`: `self` (tiro em si), `wrong` (pergunta que deu errado) e `fated` (pergunta certa com dois CHEIOS na mesa, em que alguém tinha de pagar). A soma das três é tudo o que a pessoa perdeu, sem descontar as que a Aspirina reacendeu.

### Fim de partida

`m.deciding` diz se quem vencer este round vence a partida. `m.finale` diz se o próximo CHEIO pode ser o último: olhe depois de cada `load`, `use`, tiro e disputa, porque ela entra, sai quando alguém reacende uma vela e pode voltar. É `false` com o round acabado e em `house`. Os números estão em *A última vela*.

`MatchSummary`: `mode`, `winner`, `rounds`, `wins`, `blow` (`self`, `rival`, `fear`, `silence`, `rope`, `timeout`), `lies`, `stuckLies` e `stats`.
`stats[p]`: `shots`, `hits` (CHEIO no outro lado), `selfHits`, `selfBlanks`, `damage` (velas que o outro lado perdeu por sua causa, contando corda, medo e lances duvidados), `duelsWon` (palitinhos, cordas e relógios vencidos, não importa quem usou), `vestsHeld` e `vestsFell` (coletes que seguraram um CHEIO e que desmontaram à toa), `closestCount` (menor erro no Relógio, em milissegundos), `items` (por tipo) e `itemsUsed`, `bestStreak` (tiros seguidos que saíram como a pessoa queria), `comebacks` e `widestComeback` (rounds vencidos depois de estar 2 ou mais velas atrás), `closestCall` (maior risco, de 0 a 1, de perder o round num tiro que saiu VAZIO), `longestThought`, `timeouts`, `lies`, `stuckLies`.
O tiro da Corda e a devolução do Chumbo trocado não entram em `shots`, `hits`, `selfHits` nem `bestStreak`: ninguém escolheu o alvo. As velas que eles tiram contam em `damage`.
`m.log` é o registro completo, só cresce e vira JSON (`GameEvent.toJson`).

### Caderneta e ajustes

```dart
final caderneta = await Ledger.open(PrefsStore());   // lib/game/ledger.dart e ledger_prefs.dart
caderneta.page('Ana', 'José');                       // em qualquer ordem, sem ligar para acento ou caixa
caderneta.record(m, nomes, bestReaction: [231, null], stake: 'lavar a louça'); // uma vez, no fim
caderneta[Option.music] = false;                     // já grava
```

- `record` devolve a `Page`, ou `null` para visita (nome em branco, "Visita" ou o mesmo nome dos dois lados). `page.holder` e `page.streak`: quem está com a cápsula e quantas seguidas; `page.broken`: tamanho da sequência que acabou agora (3 ou mais é jejum quebrado); `page.pending`: quem tem revanche a cobrar, até `clearPending(page)`.
- **Cartas**: `due` é a carta que espera, `midway` a que vem no meio da primeira partida do aparelho, `matchesToNext` diz quantas partidas faltam (`null` depois da sétima), `matchesTo(presente)` quantas faltam até a carta de um deles, abrindo cada uma assim que chega, e `openLetter()` abre a da vez. `opened` conta as abertas, `night` é a data da sétima e `owners` são os nomes do anel. `gifts` é o que passar a `Match`; com `Option.openDrawer`, tudo.
- **Fiado**: `stake` é o que quem perder vai dever. `page.debts` são as dívidas abertas (`what`, `times`, `at`), com `page.debtor(d)` e `page.creditor(d)`; `settle(page, d)` risca uma vez. A mesma aposta entre as mesmas duas pessoas é dobro ou nada: quem deve perdeu, conta mais uma; ganhou, some inteira. Outra aposta abre outra linha e não mexe na antiga; partida sem aposta não mexe em nada.
- `caderneta.owed` (`who`, `what`, `times`) é o que a última partida fez com a aposta, para a conta final: `times` 0 é dívida que acabou de sumir. Vale também para visitas, que não têm página: ponha `null` quando elas levantarem.
- **Contra a Casa** ninguém ganha de ninguém: não há aposta, e cápsula, sequência e revanche ficam como estavam. A página soma `houseWon`, `houseLost`, `asked` e `inTune`, e `houseBest` é o degrau mais fundo em que aquele par venceu (`null` se nenhum).
- **Porão**: `cellar` é o degrau mais fundo aberto no aparelho, visitas incluídas. `record` abre o seguinte quando a partida foi vencida no mais fundo, e aí `descended` é o que abriu, até a próxima gravação. No último não há o que abrir: `bottomed` passa a `true` e fica.
- **Folhinha**: `daily` diz se há uma na parede, o que começa com a carta da Casa. `tear(nomes, DayMark(dia))` arranca a folha quando a dupla senta, e `tear(nomes, m.mark!)` a cada degrau apagado escreve até onde já foi; `torn(nomes, dia)` devolve isso, ou `null` se ela ainda está lá. No fim, `record` como sempre: a folha soma perguntas e sintonia, mas não vitória nem derrota contra a Casa, e não abre degrau nenhum. Na página, `days` são as folhas da dupla, da mais nova para a mais velha e 400 no máximo, `on(dia)` é uma delas e `run(hoje)` quantos dias seguidos. Visitas só têm a última que arrancaram. Quem arrancou uma folha e foi embora tem página sem partida nenhuma: `last` é `null`.
- **Relógio do aparelho para trás**: nada se apaga e nenhuma folha volta à parede. Os dias que ainda não chegaram ficam escritos e não entram em `run`.
- `treats` é a hora da pergunta por conta da casa, e `treat = certa` a gasta para sempre. `morning` fica de pé desde a última chama do fundo até `dusk()`, no começo da partida seguinte.
- `light` é a luz da mesa, de 0 a `Ledger.brightest`; mudar já grava.
- **Quem vem da v7** não perde nada. O calendário das cartas encurtou, então as que faltam chegam mais cedo, uma por partida, na mesma ordem. Par que já tinha vencido a Casa entra com o segundo degrau aberto. `test/game/letters_test.dart` abre um arquivo gravado pela v7 e confere campo por campo. Um arquivo da v8 abre e é gravado igual, até alguém arrancar a primeira folha: quem confere é `ledger_test.dart`.
- `record`, `openLetter`, `settle`, `owners`, `clearPending`, `erase` e as opções gravam sozinhos. Depois de mexer em `hints`, `names` ou `lastMode`, chame `save()`.
- Dado corrompido nunca derruba o jogo: campo ilegível some sozinho, página ilegível some sem levar as outras.

## O que mudou em relação aos documentos

`MODOS.md`, `ITENS_DUO.md` e `CARTAS.md` estão fechados: onde um deles discordar daqui, vale esta lista. Cada mudança é a menor que resolve o que a medição mostrou. Nenhuma engana quem joga: a contagem mostrada é sempre a verdadeira e ninguém tem sorte melhor em segredo.

| Regra | No documento | Nas regras | Por quê |
|---|---|---|---|
| Alicate da casa (`MODOS.md` 1.8) | para quem perdeu o round anterior | só se essa pessoa também está atrás no placar. Com 1 a 1, ninguém ganha | No round que decide a partida, abrir e ainda levar um item dava 62,5% em `quick` e 57,1% no Duelo. Sem o Alicate, 55,1% e 52,4% |
| Madrugada (1.7) | carga 5 em `quick` e `classic`, 7 em `chaos` | 3 em `quick`, 5 em `classic` e `chaos` | Corta as partidas compridas demais. Em `quick`, paga o tempo das três cenas novas |
| Serra na madrugada | sem regra | a casa não entrega Serra de madrugada | Todo CHEIO já vale dois: ela só ocuparia lugar na bandeja |
| Tamanho da carga (1.2) | sorteado por igual | metade das cargas ímpares ganha um cartucho (ou perde, se já for o máximo) | Sem itens, estar na vez quando chega uma carga ímpar vale 59% a 61%; numa par, 50% a 59%. Na conta exata, quem abre o round 1 do Duelo caiu de 56,0% para 54,6% |
| *Dose dupla* (3.4) | saía a qualquer hora | não sai na madrugada | Ali não mudaria nada |
| Fim do baralho (3.4) | não repete lei até acabar | se nenhuma carta que sobrou pode sair, entra um baralho novo | Em `chaos`, só acontece da 8ª carga em diante |
| *Saque* com as duas pessoas algemadas (3.4) | sem regra | as duas se soltam e o saque vale | `LoadInfo.freed` traz as duas |
| Limites da bandeja (`ITENS_DUO.md` 6) | 1 de cada item para dois; em `quick`, 1 dos três | iguais, valem só para a entrega e incluem o Relógio | Item ganho no Palitinho pode repetir um que a pessoa já tem |
| Colete em *Vira a mesa* (`CARTAS.md` 3) | sem regra | troca de pessoa junto com as velas | Está encostado nelas, e é a mesa que gira |
| *Chumbo trocado* e Colete | sem regra | quem levou devolve mesmo que o colete tenha segurado | "Quem leva cheio devolve": o tiro foi dado |
| *Chumbo trocado* fora do tiro escolhido | "depois de um cheio no rival" | Corda, pavio estourado e tiro em si não têm devolução | Ninguém mirou em ninguém |
| *Silêncio* com algemas | "a vez passa" | se quem acusa está nas algemas, elas quebram e a vez não muda | É a regra de toda passagem de vez |
| Palitinho ou Corda nos primeiros itens (`ITENS_DUO.md` 6) | "trazem sempre", sem dizer como | sorteia-se como sempre; só se não veio nenhum dos dois, um deles entra no lugar de um item sorteado, de um lado qualquer. Em `quick`, se aquela bandeja já tem uma Venda ou um Relógio, é essa peça que sai; se o Relógio acabou de chegar por carta, ele fica, e não há garantia | Assim 6 de cada 10 partidas não mudam em nada, e ninguém perde item nem lugar na bandeja |
| *Com leis*: que leis entram (`CARTAS.md` 3) | "leis que matariam de cara ficam de fora" | a lista está em *Leis em Duelo e Pavio Curto* | Em placar curto, quatro delas decidiam o round para quem estava na vez |

As regras completas do Relógio estão no `ITENS_DUO.md`, seção 10.

Antes e depois das primeiras oito linhas, com pessoas fortes e sem cartas, medido na v6:

| | Quem abre vence: partida | round 2 | round 3 | Metade / 95% acaba em até |
|---|---|---|---|---|
| `quick` como nos documentos | 52,1% | 60,4% | 60,4% | 4,8 / 7,0 min |
| `quick` agora | 52,0% | 61,8% | 55,1% | 4,3 / 6,0 min |
| `classic` como nos documentos | 53,4% | 58,9% | 55,7% | 7,3 / 11,5 min |
| `classic` agora | 51,4% | 58,8% | 52,4% | 7,0 / 11,0 min |
| `chaos` como nos documentos | 50,8% | | | 5,5 / 8,5 min |
| `chaos` agora | 51,0% | | | 5,0 / 7,5 min |

Medido e deixado como está:

- **`quick` no limite dos 4 minutos.** Dois jeitos de encurtar, e o que cada um custa. Madrugada já na 2ª carga: metade acaba em até 3,8 min (3,5 entre pessoas comuns), mas 9 de cada 10 rounds acabam de madrugada e a Serra só viria na 1ª carga. Um item por carga em vez de dois: o mesmo tempo, mas as decisões apertadas caem de 47% para 36% e os rounds virados de 2 velas atrás, de 12% para 6%.
- **Colete na madrugada.** Sem ele ali, 95% das partidas do Duelo acabariam só uns 15 segundos mais cedo, com a mesma duração típica. Não vale mais uma exceção para explicar.
- **O Relógio é o item que menos rende.** Quem usa pode perder a própria vez: é uma aposta, que compensa para quem conta melhor ou quando a vez do outro lado assusta mais que a própria. Trocar o castigo para pesar só em rival mudaria a graça da disputa, e dar o empate a quem usou renderia só 0,4 ponto no Duelo: não vale uma regra a mais.
- **Venda com 2 cartuchos.** Com 3 ela passaria de 12 para 14 pontos em `quick` e de 11 para 14 no round 2 do Duelo, entre os itens mais fortes, sem mudar quem vence nem a duração.
- **Limites da bandeja.** Sem eles, `quick` teria uma cena para dois a mais por partida (5,5 em vez de 4,5), com o mesmo equilíbrio.
- **O Alicate da casa pesa mais para quem joga bem.** Com ele, a pessoa forte que abre vai de 54,3% para 61,4% em `quick` e de 54,7% para 58,7% no round 2 do Duelo; entre pessoas comuns, em `quick`, são uns 2 pontos. É um dos itens mais fracos: um sorteado daria 12 e 11 pontos, em vez de 7 e 4.
- **Primeira carga de 3 ou 4 cartuchos.** Sempre com 4, quem começa o Duelo cairia de 52,7% para 51,4% entre pessoas comuns e quase nada entre as fortes. Não foi preciso.
- ***De cor* favorece quem está na vez**: 59% a 60% nas cargas de 7 e 8 cartuchos, que em `chaos` só existem nessa lei. Cai para um lado ou para o outro por acaso, e a vez não mudar na carga é decisão fechada.
- **`bluff` com 1 vela de cada lado**: quem carrega vence 62%. É o ponto mais desigual do modo e dura uma ou duas trocas.
- **As contas do documento conferem**: em `bluff`, sem serras e sem calmaria, CHEIO de 28% a 38% e encarar de 62% a 72%; em `wager`, abrir vence 54%, 53% e 53% das cargas de 6, 7 e 8.

## Quanto vale cada item

Pontos percentuais a mais de chance de vencer o round, por ter o item na primeira carga em vez de um espaço vazio. Fora dos parênteses, com todas as cartas abertas; dentro, sem nenhuma.

| Item | `quick` | Duelo, round 2 | Duelo, round 3 | `chaos` |
|---|---|---|---|---|
| Aspirina | 15,8 (15,3) | 16,0 (16,9) | 11,3 (11,6) | 6,8 (5,5) |
| Algemas | 15,0 (16,6) | 12,1 (12,6) | 6,9 (7,8) | 5,2 (4,0) |
| Serra | 13,5 (14,2) | 14,1 (15,2) | 9,7 (9,7) | 4,2 (4,3) |
| **Venda** | 13,3 (12,5) | 10,9 (11,4) | 7,9 (8,1) | 4,9 (3,8) |
| **Palitinho** | 12,6 (13,3) | 9,5 (12,5) | 8,8 (9,0) | 3,9 (4,3) |
| **Colete** | 12,0 | 8,7 | 7,4 | 5,1 |
| **Corda** | 9,1 (9,2) | 7,0 (7,6) | 3,7 (5,5) | 2,6 (3,9) |
| Lupa | 8,7 (8,6) | 8,1 (7,1) | 4,7 (5,6) | 3,9 (3,4) |
| Moeda | 7,5 (8,9) | 6,6 (6,0) | 3,9 (5,6) | 2,3 (3,5) |
| Alicate | 6,5 (7,4) | 4,4 (4,1) | 2,4 (4,5) | 1,8 (2,8) |
| **Relógio** | 4,0 | 3,0 | 1,5 | 2,2 |
| *sorteado* | 10,5 (12,0) | 9,2 (11,0) | 6,0 (8,2) | 4,4 (4,3) |
| *margem* | ±0,6 | ±1,4 | ±1,4 | ±1,5 |

Nenhum decide sozinho: o melhor vale de uma vez e meia a duas vezes o sorteado. Quanto mais velas e itens no round, menos pesa cada um. Fora dos parênteses já é a Corda nova, que rende até um ponto a menos que a antiga; dentro, ainda é a antiga.

**Colete e Relógio, em partidas inteiras.** Quem pode receber o item contra quem recebe qualquer outro no lugar dele, as duas pessoas sabendo usar tudo. A meta é ficar entre 45% e 55%:

| Quem recebe vence | `quick` | `classic` | `chaos` |
|---|---|---|---|
| Colete | 50,3% ±0,5 | 48,5% ±0,4 | 49,6% ±0,9 |
| Relógio | 47,2% ±0,5 | 45,0% ±0,2 | 48,5% ±0,9 |

O Colete está no meio dos outros. O Relógio fica abaixo porque ocupa o lugar de algo mais forte: quem usa pode perder a própria vez. No Duelo ele está bem no limite da meta: 45,0% em 240 mil partidas, com dois treinos (44,9% e 45,2%).

**É uma escolha usar?** De cada 100 cartuchos encarados com o item à mão, em quantos ele foi usado, por pessoas fortes (e comuns), com todas as cartas:

| Item | `quick` | `classic` | `chaos` | Usos por partida |
|---|---|---|---|---|
| Aspirina | 100 (63) | 100 (55) | 96 (52) | 2,3 / 2,5 / 2,0 |
| Palitinho | 78 (65) | 65 (61) | 63 (58) | 1,4 / 2,1 / 1,6 |
| Serra | 50 (50) | 39 (43) | 32 (43) | 1,5 / 1,9 / 1,2 |
| Venda | 42 (47) | 63 (55) | 42 (55) | 1,3 / 2,2 / 1,6 |
| Lupa | 42 (46) | 39 (47) | 27 (47) | 2,1 / 2,2 / 1,6 |
| Algemas | 38 (42) | 33 (39) | 34 (40) | 1,6 / 1,6 / 1,4 |
| Relógio | 37 (41) | 41 (47) | 17 (39) | 1,0 / 1,6 / 0,8 |
| Moeda | 34 (39) | 28 (37) | 27 (40) | 1,8 / 1,9 / 1,6 |
| Corda | 26 (30) | 23 (36) | 28 (42) | 1,0 / 1,5 / 1,3 |
| Alicate | 24 (31) | 29 (40) | 30 (42) | 2,1 / 2,7 / 1,6 |
| Colete | 24 (36) | 18 (39) | 39 (50) | 1,6 / 1,6 / 1,7 |

Oito dos onze são escolha de verdade em todas as mesas: entre pessoas fortes, ficam na bandeja cerca de metade das vezes ou mais, à espera da hora certa. No Duelo, o Colete é o que mais se guarda, para o tiro que mais assusta. O Palitinho sai cedo em todas as mesas, e a Venda no Duelo, porque não têm custo. Estas taxas mudam de um treino para outro (em `chaos`, o Palitinho das pessoas fortes já deu 44 e 63): mostram o que fica na bandeja, não servem para comparar itens próximos. A **Aspirina é automática**: com vela apagada, tomar já nunca é pior do que tomar depois. É assim também no jogo que inspirou este; se um dia incomodar, precisa de um custo, não de outro número.

## Leis em Duelo e Pavio Curto

Com a chave *Com leis*, cada carga traz uma. São as mesmas da Lei da Casa, com estes limites, porque aqui há poucas velas:

- **Primeira carga da partida**: Garrafa, Indenização ou Apagão, que se entendem na hora.
- **A casa paga**: só com vela para reacender, então nunca na primeira carga de um round. Com todas acesas, ela só armava quem estava na vez: no Duelo, respondia por dois de cada três rounds em que a 2ª pessoa não chegava a agir.
- **Dose dupla**: só com 4 velas ou mais de cada lado, então nunca no Pavio Curto. Na primeira carga, ela sozinha acabava ali com 1 em cada 90 rounds antes de a 2ª pessoa agir.
- **De cor**: só se um CHEIO não acabar o round, e com 4 CHEIOS só se dois não acabarem. Com a ordem à vista, as duas pessoas apenas passam os CHEIOS uma para a outra.
- **Vira a mesa**: da 3ª carga em diante, com velas diferentes, e só se um CHEIO não acabar o round. Também não sai no Pavio Curto: ali terminava o round na mesma carga em 82% das vezes, e quem estava na vez vencia 79%.
- **Mão trocada**: só em round com itens. O primeiro do Duelo não tem.

| Lei | `quick`: rounds em que sai | quem está na vez vence | `classic`: rounds em que sai | quem está na vez vence |
|---|---|---|---|---|
| Garrafa | 34% | 49,1% | 35% | 47,5% |
| Indenização | 34% | 53,3% | 34% | 52,8% |
| Chumbo trocado | 26% | 57,1% | 27% | 53,7% |
| Silêncio | 26% | 57,1% | 27% | 53,3% |
| Apagão | 34% | 57,3% | 35% | 54,9% |
| Mão firme | 25% | 59,0% | 26% | 55,0% |
| Mão trocada | 27% | 59,2% | 25% | 56,3% |
| A casa paga | 18% | 61,4% | 21% | 56,4% |
| De cor | 15% | 65,7% | 19% | 61,7% |
| Saque | 25% | 66,5% | 26% | 61,8% |
| Dose dupla | não sai |  | 9% | 58,6% |
| Vira a mesa | não sai |  | 5% | 62,8% |

Pessoas fortes, com todas as cartas. Sem lei nenhuma, quem está na vez quando chega uma carga vence de 56% a 58% dos rounds em `quick`. No *Saque*, "quem está na vez" é quem soltou primeiro. *De cor* premia a memória: em `quick`, entre pessoas comuns são 59%.

## A Casa Joga

Quantas partidas vence cada par, em 4 mil partidas de cada (±1,5). Sem itens, a mesa foi resolvida por inteiro.

| Par | Sem itens, na conta exata | Itens bem usados | Itens ao acaso |
|---|---|---|---|
| entram sempre, ou nunca | 0% | 0% | 0% |
| cada pessoa joga uma moeda | 0% | 0,1% | 0% |
| alternam | 2,8% | 22,1% | 9,2% |
| entra quem tem mais velas | 4,9% | 31,4% | 15,9% |
| "entro se o seu é CHEIO", as duas | 4,5% | 8,0% | 5,4% |
| o melhor combinado possível, sem se olhar | 13,0% | 41,4% | 23,2% |
| atento, acerta 70% | 8,9% | 27,8% | 15,8% |
| atento, acerta 80% | 18,9% | 47,5% | 31,6% |
| **atento, acerta 85%** | 26,8% | **59,0%** | **42,3%** |
| atento, acerta 90% | 37,2% | 72,5% | 54,9% |
| atento, acerta tudo | 66,2% | 93,3% | 83,7% |
| disputas na sorte | 29,1% | 70,7% | 48,8% |

- **Acertar** é a pessoa certa entrar, sozinha, quando os dois cartuchos são diferentes. Um par de verdade usa os itens melhor que o acaso e pior que o simulador, então fica entre as duas colunas.
- **Ninguém de carne e osso foi medido.** Os 85% são suposição: na primeira noite de teste, é o número a conferir. Se os pares acertarem 80%, a Casa vence mais do que devia, e o jeito de ajustar é `houseDrawer`, a parte de CHEIOS na gaveta de cada fileira.
- Metade das partidas acaba em até 5,7 minutos e 95% em até 7,3. São umas 11 perguntas e 5 itens.
- **Quem traz o costume do Duelo perde.** Ali é bom atirar em si no meio a meio; na Casa, não. O par que acerta 85% e gasta os itens ao acaso vence 42% se atira sempre na Casa, 50% se atira em si só com VAZIO certo, 29% se arrisca com VAZIO mais provável, e 6% se arrisca também no meio a meio. A mesa avisa na vez seguinte à primeira vela que alguém entrega assim: "Vazio na casa não custa vela." (`Dica.casaVela`).
- Um item a mais na primeira carga, para esse par: Aspirina 13 pontos, Colete e Serra 6, Lupa e Moeda 3, Alicate 1.
- **Dá para acertar quase tudo e perder.** Em 45 de cada 100 partidas o par atento acerta 9 perguntas em cada 10, e ainda perde uma em cada sete dessas. São 15 de cada 100 derrotas. Com dois CHEIOS na mesa alguém paga, mesmo com a resposta certa: é aí que ficam 2,8 das velas dele por partida, contra 1,7 em perguntas erradas e nenhuma em tiro em si. A conta final mostra as três coisas (`HouseBill.lost`).

## O porão

Quantas partidas vence cada dupla em cada degrau, com itens bem usados, em 4 mil partidas de cada (±1,5). As regras estão no `CARTAS.md`, seção 5, e se somam da esquerda para a direita.

| Dupla | 1 porta | 2 piscada | 3 mesa magra | 4 espelho | 5 conta calada | 6 pressa | 7 gula | 8 fundo |
|---|---|---|---|---|---|---|---|---|
| cada pessoa joga uma moeda | 0,1% | 0,1% | 0% | 0% | 0% | 0% | 0% | 0% |
| alternam | 22,3% | 22,3% | 13,2% | 13,2% | 8,9% | 8,9% | 8,9% | 7,4% |
| entra quem tem mais velas | 31,9% | 31,9% | 19,7% | 19,7% | 15,3% | 15,3% | 15,3% | 10,7% |
| o melhor combinado possível, sem se olhar (±2) | 40% | 40% | 28% | 28% | 24% | 24% | 21% | 14% |
| atenta, acerta 80% | 48,4% | 44,7% | 35,5% | 32,1% | 26,8% | 22,1% | 16,4% | 12,0% |
| **atenta, acerta 85%** | **58,9%** | **56,6%** | **46,9%** | **44,5%** | **38,5%** | **32,1%** | **26,6%** | **20,5%** |
| atenta, acerta 90% | 71,0% | 70,7% | 59,3% | 56,0% | 51,4% | 46,5% | 42,9% | 32,3% |
| atenta, acerta tudo | 93,3% | 93,3% | 87,5% | 87,5% | 84,4% | 84,4% | 84,4% | 70,9% |
| disputas na sorte | 69,7% | 69,7% | 56,9% | 56,9% | 50,5% | 50,5% | 50,5% | 36,4% |
| *85%, itens ao acaso (±1,1)* | 42,5% | 41,6% | 34,2% | 31,5% | 31,5% | 26,7% | 22,0% | 8,6% |
| *85%, sem perder nada na leitura* | 58,9% | 58,9% | 48,6% | 48,6% | 42,0% | 42,0% | 36,9% | 30,3% |
| *85%, perdendo o dobro* | 58,9% | 57,5% | 44,8% | 37,8% | 32,2% | 21,1% | 16,6% | 12,5% |
| *metade acaba em até* | 5,7 min | 5,7 min | 5,5 min | 5,5 min | 5,4 min | 5,0 min | 5,0 min | 4,5 min |
| *95% em até* | 7,3 min | 7,4 min | 7,2 min | 7,2 min | 7,1 min | 6,6 min | 7,1 min | 6,7 min |

- **Nenhum degrau é mais fácil que o de cima**, para dupla nenhuma. A meta era perto de 60% no primeiro e de 20% a 25% no último para a atenta, e duas moedas nunca acima de 15% do terceiro em diante: batem as duas. Quem combina "entra quem tem mais velas" e nunca olha ainda leva 20% no terceiro, e 11% no fundo. Quem acerta tudo perde 3 em cada 10 no fundo.
- **O que é suposição.** A piscada, o espelho e a pressa não mexem na conta, só em quem lê: por isso os pares que não se olham ficam iguais ali. A tabela supõe que a dupla erra 5% mais vezes na piscada, 20% mais nas perguntas do espelho e 15% mais na pressa, e que isso se multiplica: quem acertava 85% passa a acertar, no fundo, 82% das perguntas comuns e 78% das do espelho. As duas linhas da leitura mostram o que muda se for nada ou o dobro. O número a trocar é `misread`, em `tool/sim/house.dart`.
- **Quantas partidas leva.** Vencer uma vez em cada degrau, em média: 33 partidas para quem acerta 80%, 22 para quem acerta 85%, 16 para quem acerta 90%. Metade das duplas consegue em até 31, 21 e 15; nove em cada dez, em até 48, 31 e 21. O último degrau se abre na 25ª, na 17ª e na 13ª. Tudo isso com itens bem usados: quem os gasta ao acaso leva 54, 34 e 22 partidas. Uma dupla de verdade fica entre uma conta e outra, e é no fundo que saber usar mais pesa: 20,5% contra 8,6%.
- **Quanto dura.** Uma vitória leva de 5,4 a 5,8 minutos em qualquer degrau, e 95% das partidas acabam em até 7,4 minutos em todos eles. Passar de 10 acontece em menos de uma em cada mil, e a mais longa de 64 mil teve 10,9. No fundo, metade acaba em até 4,5, abaixo dos 5 da meta: quatro em cada cinco são derrotas, e derrota acaba antes.
- **Disputas na sorte** descem o porão como quem acerta 90%: a arma não perde nada com a pressa nem com o espelho. É a escolha de quem não pode ou não quer segurar o polegar, e não ganhou desconto nem castigo por isso.

**A força de duas regras saiu da medição.** Uma dupla que acerta 85%:

| | Como estava no plano | Como ficou |
|---|---|---|
| mesa magra | nenhum item na segunda fileira: 35% no terceiro degrau, 22 pontos de uma vez | um em cada fileira: 46,9% |
| fundo | só as duas velas: 2,6%, e 4,8% com a mesa magra nova | duas velas e dois itens em cada fileira: 20,5% |

Para o fundo também foram testados um item sorteado e um Colete certo por fileira: 24,7%, mas ali quem não se olha vencia mais do que na gula. E três itens numa das fileiras: ficava tão fácil quanto a gula.

**FALAMOS.** Quanto custa segurar uma vez, nas mesmas 24 mil partidas com e sem (±0,6):

| Degrau | Em qualquer hora | Na primeira fileira | Na segunda |
|---|---|---|---|
| 1 porta | 6,9 pontos | 5,6 | 8,8 |
| 5 conta calada | 6,4 | 4,6 | 9,8 |
| 8 fundo | 5,3 | 3,8 | 9,3 |

- Contar o que se viu numa pergunta rende cerca de 3 pontos: quem conta em todas vence 93% em vez de 59%, em onze perguntas. Falar e assumir sai no prejuízo.
- Falar em todas e assumir todas: 2,1% de vitórias no primeiro degrau, 1% no terceiro e 0,1% no fundo.
- **Só compensa com a última chama.** Com uma única acesa na segunda fileira, a resposta certa pode acabar com a partida, e aí não sobra vez para assumir nem para a Casa cobrar: contar o que se viu rende ali de 5 pontos, na porta, a 9, no fundo. Na primeira fileira custa sempre, e no resto da segunda, quase sempre. Uma dupla que soubesse sempre a hora ganharia uns 2 pontos (de 0 a 4, conforme o degrau), falando uma vez a cada duas partidas na porta e uma a cada dez no fundo. É pouco, e fechar esse canto pediria mais uma regra para explicar: ficou assim.
- Falar e não segurar rende tudo e não custa nada. As regras não têm como saber, e não fingem que sabem.

## A descida do dia

Até onde vai cada dupla na folha do dia (`FOLHINHA.md`, seção 3), com itens bem usados: 60 descidas em cada uma das 372 folhas da parede (±0,7).

| Dupla | Metade acaba até o | Vence o 1º | 2º | 3º | 4º | 5º | 6º | 7º | Vê o sol |
|---|---|---|---|---|---|---|---|---|---|
| cada pessoa joga uma moeda | 2º degrau | 57% | 20% | 3% | 0,2% | 0% | 0% | 0% | 0% |
| sempre a mesma pessoa | 3º | 94% | 70% | 26% | 0% | 0% | 0% | 0% | 0% |
| alternam | 3º | 100% | 91% | 49% | 0% | 0% | 0% | 0% | 0% |
| entra quem tem mais velas | 4º | 100% | 97% | 60% | 0% | 0% | 0% | 0% | 0% |
| "entro se o seu é CHEIO", as duas | 2º | 80% | 47% | 16% | 0% | 0% | 0% | 0% | 0% |
| o melhor combinado possível, sem se olhar | 3º | 94% | 77% | 41% | 0% | 0% | 0% | 0% | 0% |
| atenta, acerta 80% | 4º | 98% | 91% | 72% | 40% | 20% | 11% | 6% | 3,8% |
| **atenta, acerta 85%** | **5º** | **99%** | **95%** | **81%** | **55%** | **34%** | **21%** | **13%** | **9,9%** |
| atenta, acerta 90% | 6º | 100% | 98% | 90% | 71% | 51% | 38% | 27% | 23,2% |
| atenta, acerta 95% | 8º | 100% | 99% | 97% | 87% | 74% | 64% | 55% | 50,7% |
| atenta, acerta tudo | vê o sol | 100% | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| disputas na sorte | 5º | 100% | 100% | 95% | 72% | 46% | 32% | 23% | 22,3% |
| *85%, itens ao acaso* | 4º | 98% | 90% | 72% | 47% | 28% | 17% | 10% | 7,0% |

- **As metas batem todas.** Eram: a dupla de 85% parando no quarto ou no quinto degrau em metade dos dias, com sol em 8% a 12% deles; a de 90%, com sol em 20% a 30%; quem não se olha, quase nunca depois do quarto; metade das folhas em até 6 minutos e 99 em cada 100 em até 10. A do tempo bate no relógio da mesa, com mãos rápidas: está mais abaixo.
- **Nenhuma regra nova.** Valem os cartões do porão ao pé da letra, e a medição só escolheu números: três chamas em cada degrau e quatro no fundo (`dayFlames`); a gaveta mais cheia, dois CHEIOS em três, do começo ao fim; e um item por pessoa a menos do que o porão dá em cada degrau, ou seja, um na porta, um na piscada, nenhum da mesa magra à gula e um no fundo.
- **O que pesava eram os itens.** Com os 22 que o porão daria numa descida inteira, a dupla de 85% veria o sol em 63% das folhas sorteadas, em vez de 8%, e a descida levaria 7,1 minutos em vez de 4,8. Os seis que ficaram ainda contam: na parede, sem nenhum, ela veria o sol em 2,2% das vezes.
- **O fundo tem uma chama a mais** porque é o último: quem chega lá ainda perde uma vez em cada quatro. Com três chamas perderia uma em cada oito, e com cinco, uma em cada três.

**Folhas provadas.** Uma folha sorteada não serve. O que decide um dia são as perguntas com dois CHEIOS na mesa, em que alguém paga mesmo com a resposta certa: cada uma a mais nos quatro primeiros degraus custa mais de meio degrau à dupla, e cargas e itens, quase nada. Por isso a parede só tem folhas que o simulador jogou antes (`lib/game/leaves.dart`):

| | Sorteadas | Na parede |
|---|---|---|
| a dupla de 85% vê o sol, em média (600 descidas em cada folha) | 8,3% | 9,6% |
| na folha mais difícil e na mais fácil | 0% e 79% | 3% e 20% |
| folhas em que ela não viu o sol nem uma vez em 600 | 61% | nenhuma |
| folhas em que o viu em mais de 30% das vezes | 10% | nenhuma |
| quem acerta tudo vê o sol | em 39% delas | em todas |
| o melhor combinado, sem se olhar, passa do quarto degrau | em 38% delas | em nenhuma |

Para entrar na parede, uma folha tem de passar em tudo isto (`Press`, em `tool/sim/leaf.dart`):

1. Quem acerta tudo vê o sol, seja quem tem mais velas ou quem acabou de jogar que entre quando os dois cartuchos são iguais.
2. Nenhum dos sete combinados sem se olhar passa do quarto degrau, nem o melhor que existe.
3. Quem deixa a escolha com a arma chega pelo menos ao terceiro.
4. A dupla de 85% passa do terceiro degrau em metade das vezes ou mais, e do quinto em metade ou menos.
5. Em 900 descidas de cada uma, o sol vem de 5% a 16% das vezes para a dupla de 85%, de 14% a 36% para a de 90% e de 33% a 75% para a de 95%. Para a de 85% que gasta os itens ao acaso, ou em que entra quem acabou de jogar quando os cartuchos são iguais, de 2% a 18%.

Passam 27 em cada dez mil. `test/game/sim_test.dart` confere as três primeiras em todas as folhas a cada rodada, e se a dupla de 85% continua dentro das metas na parede inteira.

- **Sessenta dias seguidos**, de 1º de janeiro de 2027 em diante, 600 descidas em cada: conforme o dia, a dupla de 85% vê o sol de 3% a 17% das vezes. Metade das descidas acaba no terceiro degrau em 1 dia, no quarto em 27, no quinto em 29 e no sexto em 3.
- **Com as disputas na sorte**, a arma também já escolheu, e no mesmo dia escolhe igual para todo mundo: quem gasta os itens do mesmo jeito para no mesmo degrau. Ela leva até o sol em 22% das folhas e nunca deixa ninguém antes do terceiro degrau.
- **Quanto dura.** Metade das descidas da dupla de 85% acaba em até 4,7 minutos e 99% em até 8,4, no relógio da mesa, com mãos rápidas; ir da porta até o sol leva 7,3. Parando para pensar 4,8 segundos por jogada, como nas outras tabelas daqui, são 5,8 e 10,3, e 8,9 até o sol. No fluxo de verdade, com todas as cenas e robôs nas cadeiras (`test/stage/leaf_flow_test.dart`), 200 folhas levaram de 2,6 a 9,1 minutos, e as 90 primeiras da parede, de 2,7 a 8,8.
- **Escolher não deixou vício que se aprenda.** Quem soubesse de cor com quem o VAZIO costuma estar em cada pergunta acertaria 53% das que têm resposta, o mesmo que em folhas sorteadas. Só o primeiro cartucho dos quatro primeiros degraus sai VAZIO mais vezes: 63 em cada 100, contra 51.
- **O que é suposição.** O mesmo do porão: os 85%, quanto a piscada, o espelho e a pressa atrapalham a leitura, e o tempo de pensar. Se as duplas de verdade acertarem 80%, o sol cai para um dia em cada 26; se acertarem 90%, sobe para um em cada quatro. O número a trocar é `dayFlames`, no fundo, ou a gaveta, e qualquer dos dois pede folhas novas: *Como medir de novo*.

## A última vela

`m.finale` diz quando o próximo CHEIO pode ser o último da partida: no round que decide, as duas pessoas só têm as velas que um CHEIO leva (uma; de madrugada, até duas). No Duelo basta uma das duas: aquele round começa com 5 velas de cada lado, e exigir as duas daria 6 ou 7 em cada 100 partidas.

| Modo | Partidas em que acontece | A partida acaba dentro dela | Decisões até acabar: metade, 90% | Segundos: metade, 90% |
|---|---|---|---|---|
| `classic` | 40% (41%) | 38% (39%) | 3, 9 (4, 11) | 25, 77 (35, 91) |
| `quick` | 29% (22%) | 24% (19%) | 3, 5 (3, 6) | 15, 30 (15, 33) |
| `chaos`, com todas as cartas | 28% (27%) | 25% (24%) | 3, 6 (3, 7) | 23, 60 (26, 63) |
| `bluff` | 10% (24%) | sempre | 2, 6 (2, 6) | 26, 77 (26, 77) |
| `wager` | 39% (41%) | sempre | 6, 8 (6, 7) | 43, 48 (41, 46) |

Pessoas fortes, e comuns entre parênteses: 16 mil partidas em `classic` e `quick`, 12 mil em `chaos`, 40 mil nas outras. Com todas as cartas, `classic` vai a 46% (44%).

- **Pode sair e voltar.** Em `classic` e `quick`, uma em cada quatro ou cinco se desfaz porque alguém toma uma *Aspirina*; em `chaos`, uma em sete. O Alicate não reacende nada: só apressa a carga seguinte.
- **Um CHEIO pode não acabar com ela**: em 6 a 10 de cada 100, um colete segura o tiro.
- **Em `bluff`, uma em cada três partidas acaba sem tiro**: 41% (34%) terminam no medo, com um VAZIO devolvido, e a maioria fora da última vela, com 2 a 4 velas acesas do outro lado.

## Corda e Relógio: quanto pesa a habilidade

**Corda.** Quantas partidas vence a pessoa mais rápida, entre duas que no resto jogam igual, com todas as cartas, e sabem quem é a mais rápida. Medido com a Corda refeita em 24/12/2026.

| Toques por segundo | Cordas que ela vence, se usou e se não usou | `quick` | `classic` | `chaos` |
|---|---|---|---|---|
| no mesmo ritmo | 52%, 45% | 50% | 50% | 50% |
| 5,5 contra 4,5 | 69%, 62% | 52% | 53% | 54% |
| 6,5 contra 4,5 | 87%, 80% | 55% | 57% | 57% |
| 6 contra 3 | 99%, 97% | 57% | 61% | 61% |
| *margem* | | ±0,5 | ±1,1 | ±1,1 |

É cerca de uma corda por partida em `quick` e uma e meia nas outras. A mão agora decide a corda, e pesa na partida: um toque a mais por segundo rende de 2 a 4 pontos, dois rendem de 5 a 7 (eram de 2 a 4), e o dobro da velocidade, de 7 a 11. Mesmo assim a pessoa lenta ainda leva 4 partidas em cada 10, e contar bem os cartuchos rende muito mais: de 16 a 26 pontos contra uma pessoa comum.

**Relógio.** O mesmo, para quem vence 65% das disputas: é quem erra 0,6 segundo contra quem erra 1 segundo.

| | `quick` | `classic` | `chaos` |
|---|---|---|---|
| contam igual | 50,0% ±0,5 | 50,2% ±0,8 | 49,8% ±0,8 |
| uma conta melhor | 51,7% ±0,5 | 51,5% ±0,8 | 52,0% ±0,8 |

Contar bem rende menos que bater rápido: cerca de um relógio por partida, e ele tira uma vez, não uma vela.

## Jogar bem compensa

Quanto a pessoa forte vence de cada adversário, revezando lugar e abertura, sem cartas (margem de 1,5 ponto):

| Adversário | `quick` | `classic` | `chaos` |
|---|---|---|---|
| toca em qualquer coisa | 99% | 99% | 93% |
| só conta cartuchos, sem planejar | 72% | 72% | 63% |
| pessoa comum | 74% | 71% | 66% |

Com todas as cartas abertas, nenhuma dessas mudou mais que 2 pontos. Contar e planejar rende, e quem joga pior ainda leva uma partida em cada três ou quatro: há sempre motivo para a revanche.

## Como foi medido

- **As regras são as do jogo.** O simulador (`tool/sim`) joga com o próprio `Match`, sem copiar regra nenhuma.
- **Pessoa forte**: examina toda sequência de itens da vez e todo cartucho possível, e avalia a mesa com o que aprendeu jogando contra si mesma. Mudou uma regra, ela treina de novo.
- **Sem trapaça**: cada lado só recebe o que alguém sentado ali veria. `test/game/sim_test.dart` embaralha o que está escondido e confere que nenhuma decisão muda.
- **As disputas entram pela chance**: Palitinho 50 a 50; Relógio 50 a 50, sem contar o empate, que pela conta do `CARTAS.md` sai em um de cada dez; na Corda, quem usou vence 52%, rival vence 45% e 3% arrebentam, medido em 10 mil disputas da própria `RopeTug`. Ninguém simulado lê a mão do outro lado. Em *Silêncio*, quem espera acusa quando a vez lhe interessa, porque a Mesa acredita.
- **Sem cartas é a v6, com uma diferença.** `test/game/v6_test.dart` joga 600 partidas com as sementes da v6 e compara cada uma: 457 são idênticas, e nas outras 143 mudou o primeiro Palitinho ou a primeira Corda.
- **Não depende de quão longe a pessoa pensa**: entre pessoas que olham 2 cartuchos à frente, quem começa vence 52,3% ±0,3 em `quick`, 51,4% ±1,3 em `classic` e 51,7% ±1,3 em `chaos`, com a mesma duração. Em `quick`, elas vencem a pessoa forte em 51% das partidas: pensar mais fundo quase não rende.
- **Conferido com conta exata**: no round sem itens, o melhor jogo possível dá 54,6% a quem abre; os robôs, 54,7% ±0,5. `bluff` e `wager` são resolvidos por inteiro (equilíbrio de soma zero) e o resultado bate com milhares de partidas nas regras reais. Na Casa sem itens, a conta exata e as partidas jogadas diferem em 1 ponto no máximo, em todos os degraus, falando ou não, e na folha do dia também, em 8 mil folhas que ninguém escolheu: `test/game/sim_test.dart` confere a cada vez.
- **A Casa com itens**: as duas pessoas contam em voz alta, dividem as bandejas e, antes de cada tiro, comparam todas as formas de gastar o que têm.
- **Tempo** (`tool/sim/pace.dart`): as cenas foram cronometradas no palco de verdade, em relógio acelerado e com dedos rápidos: Palitinho 8 s com a escolha, Corda 9 s com o tiro, Venda 7,4 s, Relógio 17,3 s e uma pergunta da Casa 15,6 s. O tempo de pensar é suposição: 4,8 s por jogada, 2,5 s em `quick`, 18 s de conversa e decisão por troca em `bluff`, 5 s por lance em `wager`. Na folha do dia, cada descida leva 6,5 s, o que vem em volta dela 17 s, e o sol 8 s. O *relógio da mesa* conta 0,9 s por jogada em vez de 4,8: as mãos de quem já decidiu, como as dos robôs do palco.

**O que isto não diz.** Ninguém de carne e osso foi medido. "Gente comum" é um modelo, a duração depende do tempo de pensar suposto, e a conversa não entra na conta: em `bluff`, em `wager`, no Palitinho e diante da Casa é justamente ela que deve desequilibrar a mesa entre duas pessoas que se conhecem.

## Como medir de novo

```
dart tool/sim/sim.dart                        # as seis mesas, sem cartas
dart tool/sim/sim.dart base classic --n=32000 --train=60000
dart tool/sim/sim.dart base quick --cartas=todas --leis --n=32000 --train=60000
dart tool/sim/sim.dart itens quick --cartas=todas --n=60000 --train=60000
dart tool/sim/sim.dart presente classic --n=48000 --train=60000   # Colete e Relógio
dart tool/sim/sim.dart relogio quick --cartas=todas --n=40000 --train=60000
dart tool/sim/sim.dart abertura classic --round=2 --n=24000 --train=60000
dart tool/sim/sim.dart corda classic --n=24000 --train=60000
dart tool/sim/sim.dart base house --n=4000
dart tool/sim/sim.dart itens house --n=12000 --degrau=door
dart tool/sim/sim.dart porao --n=4000           # os oito degraus, o tempo e o FALAMOS
dart tool/sim/sim.dart porao greed bottom --n=4000
dart tool/sim/sim.dart folha --n=60             # a descida do dia, na parede inteira
dart tool/sim/sim.dart folha --soltas --n=60    # o mesmo, em folhas que ninguém provou
dart tool/sim/sim.dart imprime --de=0 --ate=140000   # folhas novas: uns cinco minutos
dart tool/sim/day.dart                          # tudo o que duas folhas trazem, e os dados
dart tool/sim/sim.dart bots chaos
dart tool/sim/sim.dart ajuda                  # todas as opções
```

Use `dart` puro, não `dart run`. `--cartas` diz que presentes já foram abertos (`todas`, ou nomes de `Gift` separados por vírgula) e `--leis` liga a chave. Os números deste documento usaram `--train=60000` (`chaos`: 40000; `classic` com leis: 20000), que deixa as pessoas mais fortes. Usa 4 núcleos. O treino leva segundos em `quick`, um minuto em `classic`, três em `chaos` e bem mais em `classic` com leis.

**Quando imprimir folhas novas.** Mudou uma regra da Casa, do porão ou de um item, a gaveta, `dayFlames` ou `Dice`: as folhas da parede não foram provadas com isso, e o teste *a parede* avisa. Aí:

1. `imprime` diz os números, que vão para `lib/game/leaves.dart`. Com as mesmas regras, diz sempre os mesmos. Pode ser em pedaços, desde que comecem em múltiplos de 2500.
2. São precisas mais de 366. Com 365 ou 366, a mesma data traria a mesma folha de um ano para o outro.
3. `dart tool/sim/day.dart` diz os valores que `test/game/day_test.dart` guarda.
4. `folha` de novo, e a seção *A descida do dia* daqui.

Isso troca os dias de todo mundo, os de ontem também: um aparelho com a versão velha arranca outra folha. A Caderneta não perde nada, porque só guarda até onde cada dupla foi.

**O navegador diz o mesmo?** `dart compile js -O4 -o <pasta temporária>/dia.js tool/sim/day.dart` e `node <pasta temporária>/dia.js` têm de responder o que `dart tool/sim/day.dart` responde, linha por linha: os dados, duas folhas inteiras e uma conta que passa por 40 cargas e 40 perguntas de cada degrau de todas as folhas. Conferido em 28/12/2026 em oito fusos, de Pago Pago a Kiritimati, com e sem hora de verão.
