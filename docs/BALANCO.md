# CHUMBO: balanço e uso das regras

Quem programa o palco lê **Como o palco usa**. Quem mexe em número de regra lê o resto: o que foi medido, o que mudou em relação aos documentos e como medir de novo. Vale para a v7: seis mesas, onze itens, doze leis e as sete cartas do `CARTAS.md`.

## Resumo

| Modo | Quem começa vence a partida | Metade acaba em até | 95% em até | A mais longa | Quem vence o round esteve atrás | 2ª pessoa age antes do fim do round |
|---|---|---|---|---|---|---|
| `classic` | 51,4% (52,7%) | 7,0 min (6,5) | 11,0 min | 18 min | 49% das vezes (46%) | 99,7% |
| `quick` | 52,0% (51,8%) | 4,3 min (4,0) | 6,0 min | 9,5 min | 53% (48%) | 99,5% |
| `chaos` | 51,0% (50,9%) | 5,0 min (5,3) | 7,5 min | 14 min | 76% (71%) | 100% |
| `bluff` | 52,4% (53,0%) | 3,6 min (3,1) | 5,7 min | 11 min | 45% (41%) | sempre |
| `wager` | 51,5% (52,6%) | 3,0 min em média (2,9) | sempre de 3 a 5 cargas | 7 min | 38% (37%) | sempre |

Fora dos parênteses, duas pessoas igualmente **fortes**: contam tudo e escolhem bem. Dentro, duas pessoas **comuns**: erram a conta em um de cada dez tiros, têm medo de mirar em si, escolhem por impulso e às vezes deixam o pavio acabar. Margem de erro para quem começa: 0,6 ponto em `classic` e `chaos`, 0,4 em `quick`, 0,3 em `bluff` e `wager`. "A mais longa" é a pior de 48 mil partidas ou mais; em `wager`, o máximo que as regras permitem.

Metas: de 49% a 53% para quem começa, 2ª pessoa agindo em pelo menos 97% dos rounds, e a duração do `MODOS.md` (Duelo de 4 a 8 minutos, Pavio Curto de 2 a 4, Lei da Casa de 3 a 7). Na partida típica todas batem, com o Pavio Curto no limite: cerca de metade passa dos 4 minutos.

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
- "Contagem sempre à vista": `m.liveLeft` (CHEIOS como foram carregados) e `m.chamber.length`; se `m.flipped`, o cartucho da vez foi invertido por moeda e ninguém sabe para que lado a conta foi. Não mostre em *Apagão*.

#### Cartas e presentes

O que cada carta abriu entra na partida por `gifts`. Sem presente nenhum, a mesma semente dá a mesma partida da v6, jogada por jogada: `test/game/v6_test.dart` confere 600.

```dart
if (caderneta.due case final carta?) {          // uma por partida, antes do saque
  caderneta.openLetter();                       // quando os dois viram a folha
  final jaVale = m.receive(carta);              // o que o cartão pode prometer
}
```

| Carta aberta agora | `receive` devolve `true` em | Nesta partida |
|---|---|---|
| Santinho | `quick`, `classic`, `chaos`, `house` | um em cada bandeja já na primeira carga, mesmo no round sem itens: `LoadInfo.gift` |
| Relógio | `quick`, `classic`, `chaos` | o mesmo |
| Chumbo trocado e Silêncio | `quick`, `classic`, `chaos` | uma em cada uma das duas primeiras cargas, nessa ordem. Depois a mesa volta ao normal: em `chaos`, o primeiro baralho não repete as duas |
| A Casa Joga | `house` | é outra mesa: vale na partida que for jogada nela |
| Com leis | `quick`, `classic` | uma lei por carga |
| Fiado, O bar é de vocês | todas | as regras não mudam |

#### Santinho e Relógio

- **Santinho**: age no `use`. `m.saints[p]` diz quem tem um em pé. O próximo tiro em `p`, venha de onde vier, traz `saint` no resultado: `held` (era CHEIO, queimou no lugar da vela, `damage` 0) ou `fell` (era VAZIO, caiu à toa).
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
| `turned` | *Vira a mesa*: velas, itens, algemas e santinhos trocaram de pessoa. Tudo o que vem depois já está no novo dono |
| `lateStarted` | começa a madrugada: a casa serra o cano até o fim do round (`m.late` continua `true`) |
| `shown` | cartuchos. CHEIOS primeiro, ou a ordem real se `ordered` (*De cor*). Se `hidden` (*Apagão*), mostre só `shown.length` |
| `live`, `blank` | contagem (não mostrar se `hidden`) |
| `gift` | o item da carta que acabou de abrir: é o primeiro de `dealt[p]` nos dois lados |
| `dealt[p]` | itens entregues a `p`: `(slot, item)`, extras no fim |
| `consoled` | quem perdeu o round anterior e está atrás no placar: ganhou um *Alicate* por conta da casa, o último de `dealt[consoled]`. `null` no round que decide a partida |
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
| `saint` | o que houve com o santinho de `target`: `held`, `fell` ou `null` se não havia |
| `back` | *Chumbo trocado*: a arma gira na hora e dispara outro `ShotResult`, de quem levou em quem atirou. Mostre inteiro antes dos campos abaixo |
| `killed` | última vela de `target`: o round acabou e o resto da câmara foi descartado. Se houver `back`, olhe também `back.killed`: a devolução pode ter apagado a última de `shooter` |
| `cuffsBroke` | as algemas de `1 - shooter` quebram e `shooter` segue na vez |
| `turnPassed` | a luz atravessa a mesa até `m.turn` |
| `dealt` | *Indenização*: itens entregues a `target` |
| `draw` | *Saque*: faça o saque curto e chame `takeTurn(p)` |

`ItemResult`: `seen` (lupa e venda: lista de `(posição a partir de 1, tipo)`, só para quem usou), `shell` (alicate: o que saiu, à vista de todos) e `delta` (cachaça: velas reacesas).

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
m.startRound(first: starter);
while (!m.roundOver) {
  if (m.houseTurn) {
    final s = m.houseAsks();                    // s[p] é o cartucho de p: mostre a p só s[1 - p]
    final r = m.houseFront(entrou0, entrou1);   // pavio de m.fuseSeconds (6)
  } else {
    if (m.chamber.isEmpty) m.load();
    // itens das duas bandejas: m.use(dono, slot), se m.blocked(item, stolen: dono != m.turn) == null
    // m.shoot(Match.house) ou m.shoot(m.turn); pavio acabou: m.timeout()
  }
}
m.finishRound(); m.summary();
```

- Disputas na sorte: no lugar dos polegares, `final [a, b] = m.houseDraws()`, e depois `m.houseFront(a, b)`.
- Alguém soltou cedo demais: `m.houseTakesBack()` recolhe os dois cartuchos, e a Casa pergunta de novo com outros. Só uma vez por partida: depois devolve `false`, e vale o que cada pessoa fez.
- `m.flames` são as chamas acesas da fileira `m.row` (0 ou 1); `m.flamesLeft` soma a que ainda vem.
- Depois do tiro de uma pessoa a vez já é da outra. `m.houseTurn` diz se antes disso vem a pergunta: não vem depois de um VAZIO em si, que mantém a vez, nem depois do tiro que apaga a primeira fileira (`m.relit`).
- `HouseResult`: `stepped` e `shells` por pessoa; `alone` (quem entrou sem companhia, ou `null`); `damage` e `saints` por pessoa; `back` (o cartucho que voltou nas chamas) e `flames` (quantas ele apagou, 0 ou 1); `lit` (chama que a Casa reacendeu porque não entrou exatamente uma pessoa); `inTune` (entrou só a pessoa certa); `relit` (acabou a primeira fileira, a segunda está acesa); `killed`.
- `m.summary().house` é a conta única. `won`; `row` e `flames` (onde parou); `asked`, `inTune` e `strangers` (o que duas moedas teriam feito com os mesmos cartuchos); `stepped`, `crashes` e `blanks` (quantas vezes cada pessoa entrou, entraram as duas, ninguém entrou); `tune` (o jeito da dupla); `missed` (quem devia ter entrado na última pergunta). `winner` 0 são as duas pessoas, 1 é a Casa.

### Fim de partida

`MatchSummary`: `mode`, `winner`, `rounds`, `wins`, `blow` (`self`, `rival`, `fear`, `silence`, `rope`, `timeout`), `lies`, `stuckLies` e `stats`.
`stats[p]`: `shots`, `hits` (CHEIO no outro lado), `selfHits`, `selfBlanks`, `damage` (velas que o outro lado perdeu por sua causa, contando corda, medo e lances duvidados), `duelsWon` (palitinhos, cordas e relógios vencidos, não importa quem usou), `saintsHeld` e `saintsFell` (santinhos que seguraram um CHEIO e que caíram à toa), `closestCount` (menor erro no Relógio, em milissegundos), `items` (por tipo) e `itemsUsed`, `bestStreak` (tiros seguidos que saíram como a pessoa queria), `comebacks` e `widestComeback` (rounds vencidos depois de estar 2 ou mais velas atrás), `closestCall` (maior risco, de 0 a 1, de perder o round num tiro que saiu VAZIO), `longestThought`, `timeouts`, `lies`, `stuckLies`.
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
- **Cartas**: `due` é a carta que espera, `matchesToNext` diz quantas partidas faltam (`null` depois da sétima) e `openLetter()` abre a da vez. `opened` conta as abertas, `night` é a data da sétima e `owners` são os nomes do anel. `gifts` é o que passar a `Match`; com `Option.openDrawer`, tudo.
- **Fiado**: `stake` é o que quem perder vai dever. `page.debts` são as dívidas abertas (`what`, `times`, `at`), com `page.debtor(d)` e `page.creditor(d)`; `settle(page, d)` risca uma vez. A mesma aposta entre as mesmas duas pessoas é dobro ou nada: quem deve perdeu, conta mais uma; ganhou, some inteira. Outra aposta abre outra linha e não mexe na antiga; partida sem aposta não mexe em nada.
- `caderneta.owed` (`who`, `what`, `times`) é o que a última partida fez com a aposta, para a conta final: `times` 0 é dívida que acabou de sumir. Vale também para visitas, que não têm página: ponha `null` quando elas levantarem.
- **Contra a Casa** ninguém ganha de ninguém: não há aposta, e cápsula, sequência e revanche ficam como estavam. A página soma `houseWon`, `houseLost`, `asked` e `inTune`.
- `record`, `openLetter`, `settle`, `owners`, `clearPending`, `erase` e as opções gravam sozinhos. Depois de mexer em `hints`, `names` ou `lastMode`, chame `save()`.
- Dado corrompido nunca derruba o jogo: campo ilegível some sozinho, página ilegível some sem levar as outras.

## O que mudou em relação aos documentos

`MODOS.md` e `ITENS_DUO.md` estão fechados: onde um deles discordar daqui, vale esta lista. Cada mudança é a menor que resolve o que a medição mostrou. Nenhuma engana quem joga: a contagem mostrada é sempre a verdadeira e ninguém tem sorte melhor em segredo.

| Regra | No documento | Nas regras | Por quê |
|---|---|---|---|
| Alicate da casa (`MODOS.md` 1.8) | para quem perdeu o round anterior | só se essa pessoa também está atrás no placar. Com 1 a 1, ninguém ganha | No round que decide a partida, abrir e ainda levar um item dava 62,5% em `quick` e 57,1% no Duelo. Sem o Alicate, 55,1% e 52,4% |
| Madrugada (1.7) | carga 5 em `quick` e `classic`, 7 em `chaos` | 3 em `quick`, 5 em `classic` e `chaos` | Corta as partidas compridas demais. Em `quick`, paga o tempo das três cenas novas |
| Serra na madrugada | sem regra | a casa não entrega Serra de madrugada | Todo CHEIO já vale dois: ela só ocuparia lugar na bandeja |
| Tamanho da carga (1.2) | sorteado por igual | metade das cargas ímpares ganha um cartucho (ou perde, se já for o máximo) | Sem itens, estar na vez quando chega uma carga ímpar vale 59% a 61%; numa par, 50% a 59%. Na conta exata, quem abre o round 1 do Duelo caiu de 56,0% para 54,6% |
| *Dose dupla* (3.4) | saía a qualquer hora | não sai na madrugada | Ali não mudaria nada |
| Fim do baralho (3.4) | não repete lei até acabar | se nenhuma carta que sobrou pode sair, entra um baralho novo | Só acontece da 8ª carga em diante |
| *Saque* com as duas pessoas algemadas (3.4) | sem regra | as duas se soltam e o saque vale | `LoadInfo.freed` traz as duas |
| Limites da bandeja (`ITENS_DUO.md` 6) | 1 de cada item para dois; em `quick`, 1 dos três | iguais, e valem só para a entrega | Item ganho no Palitinho pode repetir um que a pessoa já tem |

Antes e depois, com pessoas fortes:

| | Quem abre vence: partida | round 2 | round 3 | Metade / 95% acaba em até |
|---|---|---|---|---|
| `quick` como nos documentos | 52,1% | 60,4% | 60,4% | 4,8 / 7,0 min |
| `quick` agora | 52,0% | 61,8% | 55,1% | 4,3 / 6,0 min |
| `classic` como nos documentos | 53,4% | 58,9% | 55,7% | 7,3 / 11,5 min |
| `classic` agora | 51,4% | 58,8% | 52,4% | 7,0 / 11,0 min |
| `chaos` como nos documentos | 50,8% | | | 5,5 / 8,5 min |
| `chaos` agora | 51,0% | | | 5,0 / 7,5 min |

A v1, com Seringa, Remédio e Carta, tinha 52,5% e 4,0 min em `quick`, 51,9% e 6,8 min em `classic`, 51,7% e 5,0 min em `chaos`. Os itens novos tomam mais tempo de cena, mas a partida continua do mesmo tamanho.

Medido e deixado como está:

- **`quick` no limite dos 4 minutos.** Dois jeitos de encurtar, e o que cada um custa. Madrugada já na 2ª carga: metade acaba em até 3,8 min (3,5 entre pessoas comuns), mas 9 de cada 10 rounds acabam de madrugada e a Serra só viria na 1ª carga. Um item por carga em vez de dois: o mesmo tempo, mas as decisões apertadas caem de 47% para 36% e os rounds virados de 2 velas atrás, de 12% para 6%.
- **Venda com 2 cartuchos.** Com 3 ela passaria de 12 para 14 pontos em `quick` e de 11 para 14 no round 2 do Duelo, entre os itens mais fortes, sem mudar quem vence nem a duração.
- **Limites da bandeja.** Sem eles, `quick` teria uma cena para dois a mais por partida (5,5 em vez de 4,5), com o mesmo equilíbrio.
- **O Alicate da casa pesa mais para quem joga bem.** Com ele, a pessoa forte que abre vai de 54,3% para 61,4% em `quick` e de 54,7% para 58,7% no round 2 do Duelo; entre pessoas comuns, em `quick`, são uns 2 pontos. É o item mais fraco dos nove: um sorteado daria 12 e 11 pontos, em vez de 7 e 4.
- **Primeira carga de 3 ou 4 cartuchos.** Sempre com 4, quem começa o Duelo cairia de 52,7% para 51,4% entre pessoas comuns e quase nada entre as fortes. Não foi preciso.
- ***De cor* favorece quem está na vez**: 59% a 62% nas cargas de 7 e 8 cartuchos, que em `chaos` só existem nessa lei. Cai para um lado ou para o outro por acaso, e a vez não mudar na carga é decisão fechada.
- **`bluff` com 1 vela de cada lado**: quem carrega vence 62%. É o ponto mais desigual do modo e dura uma ou duas trocas.
- **As contas do documento conferem**: em `bluff`, sem serras e sem calmaria, CHEIO de 28% a 38% e encarar de 62% a 72%; em `wager`, abrir vence 54%, 53% e 53% das cargas de 6, 7 e 8.

## Quanto vale cada item

Pontos percentuais a mais de chance de vencer o round, por ter o item na primeira carga em vez de um espaço vazio.

| Item | `quick` | Duelo, round 2 | Duelo, round 3 | `chaos` |
|---|---|---|---|---|
| Cachaça | 15,3 | 16,9 | 11,6 | 5,5 |
| Algemas | 16,6 | 12,6 | 7,8 | 4,0 |
| Serra | 14,2 | 15,2 | 9,7 | 4,3 |
| **Palitinho** | 13,3 | 12,5 | 9,0 | 4,3 |
| **Venda** | 12,5 | 11,4 | 8,1 | 3,8 |
| **Corda** | 9,2 | 7,6 | 5,5 | 3,9 |
| Moeda | 8,9 | 6,0 | 5,6 | 3,5 |
| Lupa | 8,6 | 7,1 | 5,6 | 3,4 |
| Alicate | 7,4 | 4,1 | 4,5 | 2,8 |
| *sorteado* | 12,0 | 11,0 | 8,2 | 4,3 |
| *margem* | ±0,6 | ±0,9 | ±1,1 | ±1,1 |

Todos ajudam, acima da margem, e nenhum decide sozinho: o melhor vale cerca de uma vez e meia o sorteado. Quanto mais velas e itens no round, menos pesa cada um.

**É uma escolha usar?** De cada 100 cartuchos encarados com o item à mão, em quantos ele foi usado, por pessoas fortes (e comuns):

| Item | `quick` | `classic` | `chaos` | Usos por partida |
|---|---|---|---|---|
| Cachaça | 100 (65) | 100 (58) | 94 (54) | 2,4 / 2,8 / 2,3 |
| Palitinho | 78 (67) | 74 (63) | 59 (56) | 1,7 / 2,4 / 1,8 |
| Venda | 49 (50) | 46 (48) | 29 (48) | 1,5 / 2,2 / 1,5 |
| Serra | 43 (46) | 36 (41) | 36 (44) | 1,7 / 2,2 / 1,5 |
| Lupa | 38 (45) | 36 (45) | 25 (47) | 2,1 / 2,4 / 1,7 |
| Algemas | 34 (37) | 25 (31) | 24 (35) | 1,8 / 1,8 / 1,4 |
| Corda | 34 (36) | 23 (35) | 26 (40) | 1,3 / 1,6 / 1,5 |
| Moeda | 27 (32) | 24 (34) | 25 (38) | 1,6 / 2,0 / 1,7 |
| Alicate | 24 (31) | 26 (38) | 28 (43) | 2,2 / 2,7 / 1,7 |

Sete dos nove são escolha de verdade: entre pessoas fortes, ficam na bandeja mais da metade das vezes, à espera da hora certa. O Palitinho sai cedo, porque não tem custo: a única dúvida é esperar a bandeja rival encher. A **Cachaça é automática**: com vela apagada, beber já nunca é pior do que beber depois. É assim também no jogo que inspirou este; se um dia incomodar, precisa de um custo, não de outro número.

## Corda: quanto vale bater mais rápido

Quantas partidas vence a pessoa mais rápida, entre duas que no resto jogam igual e sabem quem é a mais rápida. As chances de cada disputa são as da tabela do `ITENS_DUO.md`.

| Toques por segundo | Cordas que ela vence | `quick` | `classic` | `chaos` |
|---|---|---|---|---|
| no mesmo ritmo | 48% (4% arrebentam) | 50% | 50% | 50% |
| 6,5 contra 4,5 | 62% | 52% | 54% | 53% |
| 6 contra 3 | 70% | 53% | 56% | 56% |

São 1 a 2 cordas por partida. Dois toques a mais por segundo, uma diferença que se nota na mesa, rendem de 2 a 4 pontos por partida; o dobro da velocidade, de 3 a 6. A mão ajuda, mas não decide.

## Jogar bem compensa

Quanto a pessoa forte vence de cada adversário, revezando lugar e abertura (margem de 1,5 ponto):

| Adversário | `quick` | `classic` | `chaos` |
|---|---|---|---|
| toca em qualquer coisa | 99% | 99% | 93% |
| só conta cartuchos, sem planejar | 72% | 72% | 63% |
| pessoa comum | 74% | 71% | 66% |

Contar e planejar rende, e quem joga pior ainda leva uma partida em cada três ou quatro: há sempre motivo para a revanche.

## Como foi medido

- **As regras são as do jogo.** O simulador (`tool/sim`) joga com o próprio `Match`, sem copiar regra nenhuma.
- **Pessoa forte**: examina toda sequência de itens da vez e todo cartucho possível, e avalia a mesa com o que aprendeu jogando contra si mesma. Mudou uma regra, ela treina de novo.
- **Sem trapaça**: cada lado só recebe o que alguém sentado ali veria. `test/game/sim_test.dart` embaralha o que está escondido e confere que nenhuma decisão muda.
- **As disputas entram pela chance**: Palitinho 50 a 50; Corda 55% rival leva, 41% quem usou leva, 4% arrebenta. Ninguém simulado lê a mão do outro lado.
- **Não depende de quão longe a pessoa pensa**: entre pessoas que olham 2 cartuchos à frente, quem começa vence 52,3% ±0,3 em `quick`, 51,4% ±1,3 em `classic` e 51,7% ±1,3 em `chaos`, com a mesma duração. Em `quick`, elas vencem a pessoa forte em 51% das partidas: pensar mais fundo quase não rende.
- **Conferido com conta exata**: no round sem itens, o melhor jogo possível dá 54,6% a quem abre; os robôs, 54,7% ±0,5. `bluff` e `wager` são resolvidos por inteiro (equilíbrio de soma zero) e o resultado bate com milhares de partidas nas regras reais.
- **Tempo** (`tool/sim/pace.dart`): as cenas da v1 foram cronometradas no palco de verdade. As três novas usam o previsto no `ITENS_DUO.md`: 5,5 s mais 2,5 s de escolha, 9 s com o tiro e 6 s. O tempo de pensar é suposição: 4,8 s por jogada, 2,5 s em `quick`, 18 s de conversa e decisão por troca em `bluff`, 5 s por lance em `wager`.

**O que isto não diz.** Ninguém de carne e osso foi medido. "Gente comum" é um modelo, a duração depende do tempo de pensar suposto e das cenas novas saírem como previsto, e a conversa não entra na conta: em `bluff`, em `wager` e no Palitinho é justamente ela que deve desequilibrar a mesa entre duas pessoas que se conhecem.

## Como medir de novo

```
dart tool/sim/sim.dart                        # os cinco modos, em menos de um minuto
dart tool/sim/sim.dart base classic --n=32000 --train=60000
dart tool/sim/sim.dart itens quick --n=60000
dart tool/sim/sim.dart abertura classic --round=2 --n=24000 --train=60000
dart tool/sim/sim.dart corda classic --n=24000 --train=60000
dart tool/sim/sim.dart bots chaos
dart tool/sim/sim.dart ajuda                  # todas as opções
```

Use `dart` puro, não `dart run`. Os números deste documento usaram `--train=60000` (`chaos`: 40000), que deixa as pessoas mais fortes. Usa 4 núcleos.
