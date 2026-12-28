# CHUMBO: modos e rituais de dupla

Este documento manda nas regras. Quem implementa `lib/game` segue as seções 1, 3 e 6; quem monta o palco segue 1, 2, 4, 6 e 7; quem escreve os textos usa os nomes e frases daqui como referência. Números com **(b)** são ponto de partida e podem ser ajustados no balanceamento; o resto é decisão fechada.

> **Se você leu a primeira versão, mudou isto:** (1) `bluff`: ficar sem palavra custa 1 vela a quem carrega (`bluffMute()`); quem recebe nunca espia o cartucho. (2) O estado `firme` do ritual agora é `pronto`. (3) Pausa não interrompe pavio aceso. (4) A primeira lei de `chaos` sai entre `dobro`, `garrafa` e `indenizacao`; em *Saque*, o último cartucho não pede saque. (5) `nextStarter` é `int?`. (6) `wager` usa a bandeja para mostrar os cartuchos (6.4).
>
> **Depois do parecer da v1 (24/12/2026), mudou isto:** (7) saem *seringa*, *comprimido* e *carta*; entram *palitinho*, *corda* e *venda*, com regras e cenas em `ITENS_DUO.md`, que manda nos três. (8) `quick` usa os nove itens. (9) A ajuda a quem perdeu o round é um *alicate* (1.8). (10) Em `wager`, a posição espiada nunca fica marcada (3.5). (11) Em `bluff`, a pergunta fica diante de quem recebe até a decisão, e o histórico mostra 3 cartuchos por bandeja (3.3). (12) Quem espera pode ler os próprios itens e bater na mesa (1.6).

> **Depois da v6, mudou isto:** a sexta mesa (`house`), as leis *Chumbo trocado* e *Silêncio*, o *Colete caseiro*, o *Relógio* e o fiado estão em `CARTAS.md`, que manda neles e conta o segredo das cartas. As durações medidas de cada modo estão em `BALANCO.md`.

**Princípio.** Cada modo tem uma mecânica própria, e só uma. O que torna o jogo único são duas pessoas presentes: olhar nos olhos, mentir em voz alta, tapar a tela com a mão, tocar ao mesmo tempo, ver a arma girar até apontar para alguém de verdade.

| id | Nome | Gancho | Formato | Duração | Sensação |
|---|---|---|---|---|---|
| `classic` | Duelo | A sorte carrega. Você escolhe o alvo. | melhor de 3; 2, 4 e 5 velas; 0, 2 e 4 itens | 4 a 8 min | cálculo e pavor |
| `quick` | Pavio Curto | Demorou, a arma vira para você. | melhor de 3; 3 velas; 2 itens | 2 a 4 min | pânico |
| `bluff` | Olho no Olho | Rival carrega. Você acredita? | 1 round; 4 velas; 1 serra | 2 a 4 min | mentira |
| `chaos` | Lei da Casa | Cada carga, uma lei nova. | 1 round; 6 velas; 2 itens | 3 a 7 min | gargalhada e virada |
| `wager` | Duvido | Quantos gatilhos você aguenta? | 1 round; 3 velas; sem itens | 2 a 4 min | bravata |

Mecânicas novas, no total: **espiada** (todos), **pavio** (relógio; todos usam a mesma peça), **carga secreta com palavra** (`bluff`), **leis** (`chaos`), **leilão de coragem** (`wager`).

---

## 1. O que vale em todos os modos

### 1.1 Palavras
- **Carga**: encher a câmara. **CHEIO** fere, **VAZIO** não. **Vez**: direito de agir. **Troca**: uma rodada completa de `bluff`.
- **Pessoa** (0 ou 1) é o índice nas regras. **Lado** (baixo ou cima) é onde a pessoa aparece na tela. Normalmente pessoa 0 = baixo. Só a lei *Vira a mesa* muda isso (seção 3.4).
- Coordenadas são as do CONTRATO, sempre vistas por quem usa; para o lado de cima, giram 180 graus.

### 1.2 A vez (modos `classic`, `quick`, `chaos`)
1. Quem está na vez usa quantos itens quiser e depois dá **um** tiro: em si ou no outro lado.
2. VAZIO em si: joga de novo. Qualquer outro resultado passa a vez.
3. Câmara vazia: nova carga na hora. A vez **não** muda por causa da carga.
4. Alguém chegou a 0 velas: o round acaba naquele instante e o resto da câmara é descartado. Só uma pessoa pode zerar por vez; nenhum efeito apaga a última vela dos dois lados.
5. Primeira carga da partida: 3 ou 4 cartuchos, em qualquer um dos três modos. Nas demais, o total é sorteado na faixa do modo e a proporção de CHEIOS é a que `load()` já usa (metade, às vezes um a mais ou a menos, sempre com pelo menos 1 CHEIO e 1 VAZIO).
6. Dano de um tiro é 1, ou 2 com cano serrado. **Nunca passa de 2**, seja qual for a soma de efeitos.

### 1.3 Segurar para atirar
Um gesto só, usado em todo tiro e em toda decisão sem volta: **segurar 900 ms**.

| Tempo | O que acontece |
|---|---|
| 0 ms | dedo desce no alvo; a arma começa a virar |
| 350 ms | arma apontada |
| 350 a 900 ms | tensão cresce: anel fecha, vibração sobe, som afina |
| 900 ms | dispara, mesmo que o dedo continue |

Soltar antes, escorregar mais de 140 px ou receber `PointerCancel` cancela: a arma volta em 250 ms, sem custo. **Fingir é permitido**: virar a arma para o outro lado e desistir faz parte do jogo.
Os dois alvos ficam na metade de quem joga (y > 1111 para quem joga), nunca no centro: no meio da mesa não dá para saber de quem é o dedo.

### 1.4 Espiada
Única forma de informação privada do jogo.
- **Peça**: disco de raio 85 em (800, 1430) e caixa de informação de 300 x 120 centrada em (500, 1450). Polegar no disco, os outros dedos viram telhado sobre a caixa. A opção "canhota", por lado, espelha disco, caixa e marca pequena.
- **Gesto**: segurar 250 ms revela (surge em 120 ms); soltar esconde em 80 ms. Pode repetir enquanto a informação valer, na vez de qualquer lado, menos com a arma apontada.
- **Discrição**: letra de 56 px, brilho em torno de 35%. CHEIO e VAZIO usam a mesma luminância média, o mesmo som e a mesma vibração. Nada pode vazar por reflexo no rosto, áudio ou toque.
- **O que é público**: o outro lado vê o disco aceso com um olho, e só.
- **No núcleo**: *lupa* e *venda* não mostram nada na mesa; acendem o disco. A caixa lista tudo o que você conhece ("1º VAZIO", "4º CHEIO"). As posições andam conforme a câmara esvazia. A caixa mostra sempre o tipo atual do cartucho: a moeda é usada à vista de todos, então não há vazamento. O *alicate* ejeta à vista de todos.

### 1.5 Pavio
Relógio do jogo: uma faísca corre pelo aro de latão da roleta, da ponta oposta até a ponta de quem decide. Queima **só** enquanto o jogo espera uma decisão; para durante animações e na pausa. Se acabar com o dedo já segurando um disparo, o gesto vale até o fim; soltar aí é estouro imediato. Cartão aberto fecha. *Palitinho*, *corda* e *venda* param o pavio enquanto a cena dura (`ITENS_DUO.md`).

| Onde | Segundos (b) | Se acabar |
|---|---|---|
| `quick`, cada decisão | 7, 6, 5, 4 conforme a carga do round (depois fica em 4) | **estouro**: a arma vira e dispara em você |
| `bluff`, quem carrega | 20 | silêncio: quem carrega perde 1 vela |
| `bluff`, quem recebe | 25 | encara à força |
| `wager`, espiada / lance / cada gatilho | 12 / 20 / 8 | segue sem espiar / lance mínimo ou DUVIDO / dispara |
| *Cobrar* (1.9) | 10 | estouro |

**Estouro**: tiro em si com o cartucho da vez, sem direito a repetir. CHEIO fere; VAZIO **passa a vez**. Por isso é sempre pior do que atirar em si por vontade própria.

### 1.6 Quem pode tocar
1. Só o lado ativo muda o jogo. Toque do outro lado em alvo ou botão é engolido, sem som.
2. Exceções: espiada, pausa, marcas de polegar, as respostas que cada modo pede e o que está no item 7.
3. O primeiro dedo válido trava os botões daquele lado; os outros são ignorados até ele sair. Dedo em marca de polegar não conta.
4. Depois de cada animação, 250 ms surdos antes de aceitar toque.
5. Item: um toque levanta o item e mostra o cartão na zona de ação; o botão USAR do cartão confirma. Tocar fora fecha.
6. Velas e faixa do nome nunca são botões: é onde as mãos descansam.
7. **Quem espera tem o que fazer**, sem efeito nenhum nas regras:
   - *Ler os próprios itens*: um toque abre o cartão na própria metade, sem USAR.
   - *Bater na mesa*: um toque no couro da própria metade, longe de itens, velas e marcas. Som de batida, e as chamas tremem por um instante. No máximo uma batida a cada 600 ms por pessoa **(b)**; toque a mais é engolido. Não vibra: a vibração é de quem decide. Só vale enquanto o jogo espera a decisão do outro lado; nunca no ritual, no saque, em animação ou nas cenas de `ITENS_DUO.md`. Em `bluff`, durante a decisão, a batida só faz som: a chama continua lendo o polegar de quem carregou.

### 1.7 Madrugada
Freio de partida longa. A partir da carga `lateLoad` do round (`classic` e `quick`: 5; `chaos`: 7) **(b)** a casa serra o cano: todo CHEIO apaga 2 velas até o round acabar. A arma fica com o visual serrado e a lâmpada baixa.

### 1.8 Quem começa e quem está atrás
- Round 1: quem vence o saque (seção 2). Nos seguintes: **quem perdeu o round anterior**.
- Em rounds com itens, quem perdeu o anterior recebe **1 *alicate* a mais** na primeira carga **(b)**, por conta da casa. A meta é uma ajuda de 4 a 5 pontos percentuais: dá para sentir, não decide.
- Começar não é vantagem relevante no núcleo (47% a 51% de vitórias em simulação). O saque é cerimônia, não prêmio injusto.

### 1.9 Hesitação
`classic` e `chaos` não têm relógio: gente bebe, ri e provoca. Depois de 25 s sem `use` nem `shoot`, o lado que espera ganha a plaqueta **COBRAR**. Segurar 900 ms acende um pavio de 10 s para quem está na vez; se acabar, é estouro. Fingir tiro não zera a contagem. Na partida de lição (seção 7), *Cobrar* não existe.

### 1.10 Pausa
Um cravo de latão por lado, na borda direita de cada pessoa perto da linha do meio. Segurar 600 ms cobre a mesa com um pano (nada fica visível). Volta quando **os dois** polegares ficam 800 ms nas marcas. Com pavio aceso, o pedido espera a decisão terminar: pausar não serve para ganhar tempo. Ligação ou app em segundo plano pausa na hora, apaga qualquer espiada e, na volta, a decisão recomeça com o pavio cheio.

### 1.11 Fim e revanche
1. Último tiro, 1,5 s de silêncio, a mesa escurece do lado que perdeu.
2. Cada lado vê, virado para si: resultado, uma frase sobre o golpe final e o placar da dupla.
3. Duas marcas acesas: **REVANCHE**. Os dois polegares por 600 ms recomeçam o mesmo modo, direto no saque. Meta: menos de 5 s entre o tiro final e as velas acesas.
4. **Quem perdeu escolhe**: só o lado derrotado vê TROCAR MODO; a lista abre virada para esse lado e os dois polegares confirmam. SAIR existe dos dois lados e pede 900 ms.

---

## 2. Ritual de abertura

Uma vez por partida, cerca de 6 s. As duas pessoas seguram, a luz nasce, e quem **solta** primeiro no clarão começa. Soltar, em vez de agarrar a arma, elimina o truque do dedo adiantado (todo mundo já está com o dedo na tela), evita batida de mãos e é medido no mesmo tipo de evento para os dois lados.

**Marca grande**: disco de raio 130 em (500, 1745), um por lado. Vale um dedo por marca; com dois dedos a marca apaga e avisa "um dedo só".

| Estado | Entra quando | Mostra | Sai para |
|---|---|---|---|
| `espera` | início; dedo saiu cedo; `PointerCancel` | marcas respirando, mesa quase escura | `acende`, com um dedo em cada marca |
| `acende` | dois dedos presentes | velas acendem uma a uma em 1200 ms (600 na revanche) | `pronto`, se ninguém soltar; senão as velas daquele lado apagam e volta a `espera` |
| `pronto` | velas acesas | silêncio; sorteia atraso **D** entre 1500 e 4200 ms | `sinal` em D; `queimada`; `espera`, se soltar nos primeiros 500 ms (carência, sem punição) |
| `sinal` | D cumprido | clarão na mesa toda + estampido + vibração, no mesmo quadro | `resultado`, `queimada`, `empate`; após 2000 ms sem ninguém soltar volta a `pronto` com "Soltem no clarão" |
| `queimada` | alguém soltou depois da carência e antes de sinal + 100 ms | "QUEIMOU" virado para quem soltou | `resultado`: vence o outro lado |
| `empate` | os dois soltaram com 10 ms ou menos de diferença | "NO MESMO SEGUNDO" | `pronto`, quando os dois dedos voltarem por 400 ms; no 3º empate seguido, `sorte` |
| `sorte` | opção ligada, ou 3º empate | a arma gira como garrafa por 2400 ms e para em alguém (50/50) | `resultado` |
| `resultado` | há quem comece | a coronha vira para quem venceu; tempos em ms dos dois lados | primeira carga, após 1200 ms |

**Regras finas**
- Compare as pessoas só por `PointerUpEvent.timeStamp`. Ao chegar o primeiro soltar válido, espere 40 ms pelo segundo antes de decidir: os eventos podem vir em lotes.
- Soltar até 100 ms depois do clarão conta como queimada: ninguém reage tão rápido, foi chute.
- Se os dois queimarem, perde quem soltou antes.
- **Isca**: em 35% dos saques, com D acima de 1800 ms, a lâmpada pisca e um copo tilinta em algum momento entre 600 ms e D − 500 ms. Nunca na primeira partida do aparelho, no máximo uma por saque. O clarão verdadeiro é inconfundível: branco, tela inteira, com estampido.
- O sinal é visual, sonoro e tátil ao mesmo tempo: funciona em bar barulhento e para quem não ouve.
- **Alternativa acessível**: em Ajustes, "Quem começa: reflexo ou sorte". Com *sorte*, `acende` leva direto a `sorte`. Outra opção, "Tocar em vez de segurar": em tiro e decisão, o primeiro toque arma e o segundo, em até 3 s, confirma; na espiada, um toque abre por 2 s; em `bluff`, aparece um botão TROCAR separado, porque o toque no disco passa a revelar.
- Teste no Chrome, sem multitoque: teclas `A` e `L` fazem o papel dos polegares.

O ritual inteiro é do palco. As regras só recebem o resultado, em `startRound(first: starter)`.

**O que vence o saque dá**: `classic`, `quick`, `chaos`: joga primeiro. `bluff`: carrega primeiro. `wager`: abre os lances.

---

## 3. Os modos

### 3.1 `classic`: Duelo
**A sorte carrega. Você escolhe o alvo.** O modo canônico e a porta de entrada.

**Regras**
- Melhor de 3. Round 1: 2 velas e nenhum item, menos um: na segunda carga, quem **não** está na vez ganha uma *lupa*. É o primeiro segredo da noite, e chega no primeiro minuto. Round 2: 4 velas, 2 itens por carga. Round 3: 5 velas, 4 itens por carga.
- Cartuchos por carga: 2 a 8 (a primeira da partida, 3 ou 4).
- Turno da seção 1.2. Todos os 9 itens.

**Público**: a contagem de CHEIOS e VAZIOS aparece por 2,4 s e some; os cartuchos gastos ficam na mesa, então contar é habilidade. Em Ajustes, "Contagem sempre à vista" (desligada) serve a quem prefere não depender da memória. Itens dos dois lados. **Privado**: o que *lupa* e *venda* revelam.

**Casos de borda**
- *Alicate* tirou o último cartucho: nova carga, e a mesma pessoa continua na vez. *Serra* já usada se perde na nova carga.
- Resta 1 cartucho: o tipo é dedutível. Isso é proposital e premia quem contou.
- *Algemas*: rival perde a próxima vez e só pode receber outras depois de jogar.
- *Palitinho*, *corda* e *venda*: todos os casos estão em `ITENS_DUO.md`. A *corda* pode apagar a sua última vela: você perde o round.
- Bandeja com 8 itens: o excedente não é entregue.

**Exemplo** (round 2, 4 velas; 2 CHEIOS e 3 VAZIOS; ordem real V C V C V)
1. A usa *lupa*, tapa a tela, espia: VAZIO. Diz "vou arriscar". Atira em si: clique. Joga de novo.
2. Restam 2 e 2. A usa *serra* e atira em B: CHEIO, B 4→2. Passa.
3. B usa *algemas* em A. Chance de CHEIO: 1 em 3. Atira em si: clique, joga de novo.
4. Restam 1 e 1. B atira em A: CHEIO, A 4→3. As algemas quebram e B segue.
5. Resta 1, só pode ser VAZIO. B usa *moeda*, vira CHEIO, atira em A: A 3→2. Câmara vazia, nova carga, vez de A.

**Por que diverte**: decisões claras, combos com nome e um blefe leve em cima da espiada. **Estratégias checadas**: guardar itens tem teto de 8; começar não decide; atirar em si em excesso é punido pela contagem. **Se ficar fraco**: round 3 com 3 itens por carga; não corte rounds.

### 3.2 `quick`: Pavio Curto
**Demorou, a arma vira para você.**

**Regras**
- Melhor de 3 rounds curtos. 3 velas, 2 itens por carga, 3 a 6 cartuchos.
- Todos os 9 itens. *Palitinho*, *corda* e *venda* param o pavio enquanto a cena dura.
- Cada **decisão** tem o seu pavio: 7 s na 1ª carga do round, depois 6, 5 e 4. Usar um item é uma decisão, então o pavio recomeça. Espiar gasta pavio.
- Pavio acabou: estouro (1.5).

**Público e privado**: igual ao Duelo.

**Casos de borda**
- Estouro com *serra* ativa: vale 2 em você. Com rival nas *algemas*: elas quebram e a vez volta para você, como em qualquer passagem de vez.
- Estouro no último cartucho: nova carga; a vez segue a regra normal de passagem.
- Animação nunca queima pavio. Carga nova espera a contagem sumir antes de acender.
- Falar, cantar e provocar é permitido. Encostar na tela, não.

**Exemplo** (carga 1; 2 e 2; ordem C V V C)
1. A hesita com a *lupa* na mão. Estouro: CHEIO, A 3→2. Passa.
2. B atira em si em 2 s: clique, joga de novo, pavio cheio.
3. B usa *serra* e atira em A: VAZIO. Serra perdida. Passa.
4. A contou: o último é CHEIO. Atira em B, 3→2. Carga 2, pavio de 6 s.

**Por que diverte**: tira o tempo de contar e o erro vira risada. **Estratégia checada**: deixar estourar de propósito nunca compensa, porque VAZIO não devolve a vez. **Se ficar fraco**: 1 item por carga; depois, rounds de 2 velas.

### 3.3 `bluff`: Olho no Olho
**Rival carrega. Você acredita?** Sem sorte nenhuma: todo CHEIO foi posto ali por alguém que está olhando para você.

**Regras**
- 1 round, 4 velas. Cada pessoa começa com **uma serra** e nenhum outro item. Não há câmara comum: cada troca usa um cartucho.
- Em cada troca alguém **carrega** e alguém **recebe**. Os papéis se invertem a cada troca, sempre.

| Fase | Quem age | O que faz |
|---|---|---|
| 1. Carregar | quem carrega | O cartucho começa aleatório. **Segurar** o disco mostra qual é; **toque curto** no disco troca CHEIO e VAZIO. Pode tocar quantas vezes quiser, até sem olhar. |
| 2. Dar a palavra | quem carrega | Segura **É CHEIO** ou **É VAZIO** (900 ms) e diz em voz alta. Pode mentir. A palavra trava o cartucho e aparece enorme para quem recebe. A arma vira para quem recebe. |
| 3. Pergunta da mesa | quem recebe | Uma pergunta curta aparece dos dois lados e **fica inteira diante de quem recebe até a decisão**, junto com os botões. Quem recebe lê em voz alta; quem carrega responde olhando nos olhos, com o polegar na marca pequena. |
| 4. Decidir | quem recebe | Segura **ENCARO** (atira em si) ou **DEVOLVO** (a arma gira e atira em quem carregou). |
| 5. Revelar | mesa | O cartucho sai virado para cima, com o carimbo **MENTIU** ou **FALOU A VERDADE**. |

| Cartucho | ENCARO | DEVOLVO |
|---|---|---|
| CHEIO | quem recebe perde 1 vela | quem carregou perde 1 vela |
| VAZIO | nada acontece | **quem recebe perde 1 vela**: o medo soprou |

- **Serra**: uma por pessoa na partida. Quem carrega pode usar antes de dar a palavra; quem recebe, antes de decidir. Aquela troca vale 2 velas, inclusive o medo. Uma serra por troca.
- **Calmaria**: 3 VAZIOS encarados em sequência e a casa serra o cano: as trocas valem 2 até alguém perder vela.
- **Silêncio**: o pavio de quem carrega acabou sem palavra: aparece "SEM PALAVRA", **quem carrega perde 1 vela** (2 com o cano serrado) e os papéis se invertem. O cartucho sai sem ser revelado. Quem cala, paga.

**Público**: a palavra, as serras e o histórico das trocas (os últimos 3 cartuchos de cada pessoa, em fila na própria bandeja, com o carimbo de mentira ou verdade). **Privado**: só o cartucho da troca atual.

**A chama entrega?** Enquanto quem recebe decide, a chama das velas de quem carregou treme conforme o tremor real do polegar na marca pequena, de raio 90 em (160, 1430). Soltar o dedo faz a chama saltar, sem punição. **É proibido ligar a chama ao segredo**: ela lê o dedo, nunca o cartucho. Há sempre um tremor mínimo, para ninguém ter certeza de nada. Conta sugerida: média móvel de 300 ms do deslocamento do dedo, saturando em 6 px, mais um piso de 0,2 numa escala de 0 a 1 **(b)**.

**Casos de borda**
- Dano 2 em quem tem 1 vela: apaga 1 e acaba. Só um lado perde velas por troca, então não existe empate.
- Pavio de quem recebe acabou: ENCARO à força.
- Se quem carregou nunca segurou o disco, quem recebe vê o aviso "CARREGOU SEM OLHAR". É jogada legítima. O aviso aparece junto com a pergunta, nunca no lugar dela.
- Toques no disco são visíveis, mas o ponto de partida é aleatório: contar toques não revela nada.
- *Algemas* e demais itens não existem aqui.

**Exemplo** (4 velas cada; A carrega primeiro)
1. A deixa VAZIO e jura "é CHEIO". B lê: "Você encararia esta?". A sorri. B: ENCARO. Clique. MENTIU. Ninguém perde nada.
2. B põe CHEIO e diz "é CHEIO". A pensa "ninguém diria isso": ENCARO. A 4→3. FALOU A VERDADE.
3. A põe CHEIO e diz "é VAZIO". B usa a *serra* e DEVOLVE. A 3→1. MENTIU.
4. B deixa VAZIO e diz "é VAZIO". A, com 1 vela, DEVOLVE. Clique. O medo apaga a última vela.

**E se o melhor for ficar em silêncio?** Conferido, com três travas:
- *A palavra é obrigatória.* Calar custa uma vela, sempre: não existe passar a vez em paz.
- *O segredo é uma escolha, não um sorteio.* Se o cartucho viesse da câmara, bastaria contar e ignorar a conversa. Aqui não há o que contar: só a pessoa.
- *As quatro casas da tabela se equilibram.* Resolvido como jogo de soma zero, o melhor é carregar CHEIO perto de 1 em 3 (28% a 38%, conforme as velas) e encarar perto de 2 em 3 (62% a 72%). Sempre VAZIO não fere ninguém que encare; sempre CHEIO é devolvido; sempre ENCARO apanha; sempre DEVOLVO apaga as próprias velas. Qualquer hábito é punido, e o histórico na mesa mostra os hábitos.

Pela matemática pura, a palavra sozinha não muda nada, e por isso o modo não depende dela para ficar de pé. Entre duas pessoas que se conhecem, ela é o jogo inteiro. Não tente "corrigir" isso dando prêmio à verdade ou à mentira: em conta feita, um dos dois anúncios passa a ser sempre melhor e o outro some.

**Por que diverte**: a vitória é sobre a pessoa, não sobre os dados; a mentira revelada rende conversa depois da partida. **Se ficar fraco**: corte primeiro a chama, depois a calmaria. A pergunta da mesa fica: ela obriga a falar.

### 3.4 `chaos`: Lei da Casa
**Cada carga, uma lei nova.**

**Regras**
- 1 round longo: 6 velas, 2 itens por carga, 3 a 6 cartuchos, todos os 9 itens. Turno da seção 1.2.
- A cada carga a casa vira uma carta de lei. Ela vale até a câmara esvaziar. A carta tem as duas metades escritas, uma para cada lado, e fica 2,6 s; depois vira um selo pequeno que qualquer lado pode tocar para reler.

| Lei | Nome | Frase | Regra exata |
|---|---|---|---|
| `dobro` | Dose dupla | Todo CHEIO apaga duas velas. | Dano 2. *Serra* bloqueada. |
| `fartura` | A casa paga | Uma vela e dois itens para cada lado. | Na entrada: +1 vela por pessoa (até 6) e +2 itens além dos 2 normais. |
| `garrafa` | Garrafa | A arma gira e escolhe quem leva. | Sem escolha de alvo: segurar GIRAR, a arma roda 1200 a 2000 ms, para em alguém (50/50) e dispara 400 ms depois. Itens só antes de girar. 3 ou 4 cartuchos. |
| `apagao` | Apagão | Ninguém sabe o que entrou. | Só o total é mostrado. A lâmpada apaga; restam as velas. |
| `decor` | De cor | A ordem é esta. Decore. | 6 a 8 cartuchos, com 2 ou 4 CHEIOS (meio a meio; número par, para não favorecer quem começa), mostrados **na ordem real**, 550 ms cada, uma vez só. |
| `indenizacao` | Indenização | Perdeu vela, ganhou dois itens. | Quem perde vela por tiro e continua no jogo recebe 2 itens, se houver espaço. |
| `trocada` | Mão trocada | Só valem os itens do outro lado. | Quem está na vez só usa itens da bandeja rival, com efeito para si. *Palitinho* bloqueado. USAR aparece no lado de quem joga. |
| `saque` | Saque | A vez é de quem soltar primeiro. | 3 a 5 cartuchos. Um saque curto abre a carga e se repete **sempre que a vez passaria**. VAZIO em si continua valendo jogar de novo, sem saque. *Algemas* bloqueadas; quem já estava nas algemas perde o primeiro saque e se solta. |
| `firme` | Mão firme | Polegar na marca. Tremeu, apagou. | O tiro só sai com um polegar de **cada** pessoa na marca pequena. Quem soltar entre o disparo e 700 ms depois perde 1 vela, **nunca a última**. |
| `vira` | Vira a mesa | Girem o celular. Tudo muda de mãos. | As pessoas trocam velas, itens e algemas antes da entrega dos itens da carga. A vez continua com a mesma pessoa. |

**Baralho**: as 10 leis embaralhadas, sem repetir até acabarem. A primeira carga sai entre `dobro`, `garrafa` e `indenizacao`, que se entendem na hora. `vira` só da 3ª carga em diante e só se as velas estiverem diferentes; se sair antes, volta para o fim do baralho. `saque` e `firme` nunca em cargas seguidas.

**Vira a mesa, passo a passo (frente a frente)**
1. A carta manda girar o celular meia-volta. A imagem **não se mexe**: quem mudou de lugar foram as pessoas. Só os nomes trocam de ponta.
2. Os dois polegares nas marcas por 800 ms confirmam. Sem isso a carga não continua.
3. A partir daí a pessoa 0 está do lado de cima. Isso vale até o fim da partida e também na revanche, porque ninguém vai girar de volta.

**Saque curto**: mesma máquina da seção 2, com marca pequena, sem velas e sem isca, D entre 800 e 2500 ms, empate vai direto para sorteio. Se um lado não puser o dedo em 5 s, perde o saque. Se nenhum puser, vale a ordem normal. No último cartucho da carga não há saque: a vez passa como de costume.

**Mão firme, detalhes**: com quem atira já segurando o alvo, o outro lado tem 5 s para pôr o polegar; se não puser, conta como tremida e o tiro sai. `PointerCancel` nunca pune. Se os dois tremerem, os dois perdem 1, respeitando a última vela. O tiro resolve primeiro; a tremida só conta se o round não tiver acabado.

**Público e privado**: igual ao Duelo, menos a contagem no Apagão.

**Casos de borda**
- `dobro`, madrugada e *serra* juntos: dano 2.
- `garrafa`: a regra de passar a vez olha para quem levou. VAZIO em si repete, o resto passa. Sabendo que é CHEIO, você ainda pode usar *alicate* ou *moeda*; sem itens, é obrigatório girar.
- `trocada` com a bandeja rival vazia: resta atirar. Tocar num item só abre o cartão, então ninguém gasta nada no seu lugar.
- `fartura` com bandeja cheia: entrega o que couber.
- Estouro por *Cobrar*: em `garrafa` a arma não gira, vai em você; em `firme` não pede polegares e ninguém treme; em `saque`, se a vez passaria, há saque como sempre.
- Round acabou no meio da lei: a lei acaba junto.

**Exemplo** (6 velas cada, A começa)
1. *Garrafa*, 1 CHEIO e 2 VAZIOS. A gira: para em B, clique, passa. B usa *alicate*: sai VAZIO. Resta o CHEIO e B precisa girar: para em B. B 6→5. Câmara vazia, vez de A.
2. *Mão trocada*, 2 e 2. A usa a *lupa* de B: CHEIO. Atira em B, 5→4. B estica o braço, usa a *serra* de A e atira em A: CHEIO, 6→4. A atira em si duas vezes sabendo que só há VAZIO: clique, clique. A segue na vez.
3. *Indenização*, 1 e 2. A atira em B: CHEIO, 4→3, e B ganha 2 itens. Sobram dois VAZIOS: B atira em si duas vezes e segue na vez.
4. *Vira a mesa*, A com 4 e B com 3. Giram o celular. Agora A tem 3 velas e B tem 4, e quem guardou item bom acabou de dar de presente.

**Por que diverte**: a história muda a cada minuto e o corpo entra no jogo: girar o telefone, segurar o dedo no estampido, invadir a bandeja do outro lado. **Estratégia checada**: `vira` não paga quem perde velas de propósito, porque aparece no máximo uma vez por baralho de 10 leis e a partida média tem 4 a 5 cargas. **Se ficar fraco**, corte leis nesta ordem: `decor`, `firme`, `saque`. Nunca corte `vira` nem `garrafa`.

### 3.5 `wager`: Duvido
**Quantos gatilhos você aguenta?** Leilão de coragem. Mínimo de peças, máximo de bravata.

**Regras**
- 1 round, 3 velas, sem itens. Cada carga custa **exatamente uma vela** a alguém.
- Cartuchos por carga: 6, depois 7, depois 8 em todas as seguintes **(b)**. Sempre **1 CHEIO**, posição sorteada.

| Fase | O que acontece |
|---|---|
| 1. Espiar | Cada pessoa recebe **uma posição diferente**, sorteada, e espia: "4º VAZIO". Ao mesmo tempo, cada uma com a mão em concha; as duas placas dizem "Segure o olho e cubra". A fase acaba quando as duas tiverem olhado por 400 ms e soltado, ou em 12 s. Dá para reespiar durante os lances. |
| 2. Lances | Quem abre diz quantos gatilhos seguidos aguenta em si: de 1 até o total menos 1. Depois, alternando, cada pessoa **sobe** para qualquer número maior ou segura **DUVIDO**. Quem abre não pode duvidar. |
| 3. Aguentar | Quem deu o último lance atira em si aquele número de vezes, um gatilho de cada vez, segurando 900 ms em cada. CHEIO: perde 1 vela e a carga acaba. |
| 4. Troco | Aguentou tudo: a arma vira para quem duvidou, cospe os VAZIOS que faltam e dispara o CHEIO. Quem duvidou perde 1 vela. |

- Lance no máximo (total menos 1): só resta duvidar.
- Quem perdeu a vela abre a carga seguinte. Abrir vale um pouco mais que esperar (54% com 6 cartuchos, 53% com 7 e com 8): é a única ajuda para quem está atrás.
- Com 1 vela de cada lado a mesa anuncia **ÚLTIMA VELA**: só as duas chamas acesas. Mesmas regras.

**Público**: total de cartuchos, "1 CHEIO", todos os lances, que cada pessoa viu uma posição. **Privado**: qual posição e o que havia nela. A posição espiada **nunca fica marcada**: nem na bandeja, nem por selo, brilho, som ou vibração. Só aparece dentro da caixa, com o olho seguro e coberto. Podem dizer o que quiserem.

**Interface do lance**: cada lado vê os cartuchos numerados na própria bandeja, todos iguais. Tocar num deles marca até onde você vai; segurar **AGUENTO 3** confirma. O lance aparece enorme e virado para o outro lado, então funciona sem ouvir nada.

**Casos de borda**
- Pavio do lance acabou: quem abre dá lance 1; quem responde, DUVIDO.
- Pavio do gatilho acabou: dispara sozinho. Não há como desistir no meio.
- Quem viu o CHEIO na posição 1 e precisa abrir está em apuros: qualquer lance perde se for duvidado. É hora de mentir com calma.
- Não existe vez extra, algema nem câmara que sobra: a carga sempre termina no CHEIO.

**Exemplo**
1. 6 cartuchos, CHEIO na 5ª. A vê "2º VAZIO"; B vê "5º CHEIO". A abre com 2. B sabe que até 4 é seguro: "quatro". A: DUVIDO. Clique, clique, clique, clique. A arma vira. A 3→2.
2. 7 cartuchos, CHEIO na 3ª. A abre (perdeu a vela). A viu "6º VAZIO", B viu "1º VAZIO". A: 3. B: 4. A: DUVIDO. Clique, clique, estampido. B 3→2.
3. 8 cartuchos. B abre com 1 e diz "vi o CHEIO bem no começo". Verdade ou isca?

**Estratégias checadas**: resolvido por computador, não existe abertura única: com 6 cartuchos, 1, 2 e 3 aparecem todas. Duvidar sempre perde para quem abre baixo; subir sempre se enforca. Quem está aprendendo e joga honesto (só lance com metade da chance ou mais) fica a 3 ou 4 pontos do ideal: não é atropelado, e mentir bem é o que dá a vantagem. Quem viu o CHEIO tem mão forte em segredo, como no pôquer. **Por que diverte**: a contagem de cliques em si é o momento mais teatral do jogo. **Se ficar fraco**: 2 velas para encurtar; ou fixe 6 cartuchos. Não acrescente itens.

---

## 4. O celular na mesa

**Frente a frente** (padrão): celular deitado entre as pessoas, cada lado virado para o seu. **Lado a lado**: ninguém é girado; quem segura o celular fica com a metade de baixo e quem está junto, com a de cima. A arma continua apontando para a metade de quem vai levar.

**Antes de deitar o celular**: nomes, modo e ajustes são escolhidos com ele na mão, em pé, porque o teclado só abre para um lado. Depois, um cartão único: "Deitem o celular entre vocês. Um guardanapo embaixo segura." Nada de texto digitado durante a partida.

**O app garante**: tela sempre acesa, orientação travada em retrato, tela cheia, pausa automática ao sair. Com o celular inclinado mais de 30 graus por 1,5 s em frente a frente, qualquer espiada aberta apaga.

**Etiqueta, em três frases**: Fale à vontade. Toque só no seu lado. Quem espia usa a mão, quem espera olha para a pessoa.

| Modo | Frente a frente | Lado a lado |
|---|---|---|
| `classic` | ideal | funciona; na espiada aparece "Rival, olhe para o lado" |
| `quick` | ideal | funciona igual |
| `bluff` | é o motivo do modo | funciona, com selo "melhor frente a frente"; quem carrega ergue o celular para si ao espiar |
| `chaos` | ideal | em `vira` ninguém gira nada: velas e itens deslizam de uma metade para a outra |
| `wager` | ideal | as espiadas são uma de cada vez, com "Rival, olhe para o lado" |

---

## 5. Rivalidade

Pequena, guardada no aparelho, sem níveis, moedas ou desbloqueios. Duas peças:

**Caderneta.** Uma página por dupla, como conta de boteco. Guarda nomes (até 10 letras), riscos de vitória de cada lado, vitórias por modo, sequência atual, melhor sequência, data e golpe final da última partida, saque mais rápido de cada pessoa e, em `bluff`, mentiras contadas e mentiras que colaram. Sem nomes, a partida é de **visita** e não grava.

**Cápsula.** Um cartucho gasto que fica na borda da mesa, do lado de quem venceu a última partida da dupla. Cada vitória seguida entalha um risco nele. Perdeu, a cápsula atravessa a mesa e os riscos somem. É o único troféu do jogo e fica à vista durante toda a partida seguinte.

**Revanche pendente.** Se a dupla fecha o app sem revanche, a próxima abertura diz "*Nome* tem uma revanche a cobrar" e quem perdeu escolhe o primeiro modo. Vale uma vez e não expira.

**Limites**: nada disso altera regras, velas ou itens. Sem ranking entre duplas, sem notificações. Apagar uma página pede 900 ms segurando.

---

## 6. Ganchos para implementação

### 6.1 Configuração
`GameMode` ganha parâmetros nomeados com padrão. `bluff` e `wager` entram **no fim** do enum.

```dart
quick  ([RoundConfig(3, 2)], 2, lateLoad: 5, shells: (3, 6), fuse: [7, 6, 5, 4])
classic([RoundConfig(2, 0), RoundConfig(4, 2), RoundConfig(5, 4)], 2, lateLoad: 5)
chaos  ([RoundConfig(6, 2)], 1, lateLoad: 7, shells: (3, 6), laws: true)
bluff  ([RoundConfig(4, 0)], 1)
wager  ([RoundConfig(3, 0)], 1)
// padrões: lateLoad 0 (nunca), shells (2, 8), fuse [] (sem pavio), banned {}, laws false
```

### 6.2 Comum a todos (`Match`)

| Membro novo | Contrato |
|---|---|
| `Match(mode, {rng, lesson = false})` | `lesson`: a primeira carga é sempre 1 CHEIO e 2 VAZIOS (seção 7) |
| `int loads` | cargas feitas no round; `startRound` zera, `load` soma 1 |
| `bool get late` | `mode.lateLoad > 0 && loads >= mode.lateLoad` |
| `bool get doubled` | `sawed`, `late` ou lei `dobro`; dano 2, nunca mais. `ShotResult.wasSawed` passa a refletir isto e `blocked(saw)` recusa a *serra* enquanto for verdade |
| `int? get nextStarter` | quem perdeu o último round, `null` antes disso; essa pessoa recebe +1 *alicate* na primeira carga do round, se ele tiver itens |
| `int get fuseSeconds` | pavio da decisão atual: `fuse[min(loads, fuse.length) - 1]`; 0 = sem pavio |
| `ShotResult timeout()` | estouro: atira em quem está na vez; VAZIO passa a vez. `ShotResult.forced = true` |
| `List<(int, Shell)> knownBy(int p)` | posições (base 1) e tipo atual do que `p` já viu |
| `MatchSummary summary()` | modo, quem venceu, rounds, golpe final (`self, rival, fear, silence, rope, timeout`), mentiras por pessoa |

**Sequência comum** (`classic`, `quick`, `chaos`)
```
ritual -> starter
repetir: startRound(first: round == 0 ? starter : nextStarter)
  enquanto !roundOver:
    se chamber vazia: info = load()
    vez: blocked/use (0 ou mais) -> shoot(alvo) | timeout()
  finishRound()
até matchOver -> summary()
```

### 6.3 Por modo

**`classic`**: nada além de 6.2.

**`quick`**: o palco conta o tempo e chama `timeout()`. As regras só informam `fuseSeconds`. Reiniciar o pavio após cada `use` e cada `shoot`.

**`bluff`**: `startRound` dá uma *serra* a cada pessoa e põe `loader = first`. `load()` não é usado.

| Ordem | Chamada | Efeito |
|---|---|---|
| 1 | `bluffBegin()` | sorteia o cartucho; `phase = load`; `turn = loader`; com `calm >= 3`, já começa com `sawed = true` |
| 2 | `bluffToggle()` | troca CHEIO e VAZIO (só em `load`) |
| 2 | `secretFor(p)` → `Shell?` | tipo, se `p` puder ver; senão `null` |
| 2 ou 4 | `use(turn, slot)` | *serra* de quem está na vez: antes de `bluffSay` ou antes de `bluffAnswer` |
| 3 | `bluffSay(Shell word)` | trava o cartucho; `phase = answer`; `turn = receiver` |
| 3 | ou `bluffMute()` → `BluffResult` | pavio acabou sem palavra: `loader` perde a vela, `bySilence = true`, papéis invertidos, `calm` zera; não há fase `answer` |
| 5 | `bluffAnswer({required bool face, bool forced = false})` → `BluffResult` | aplica a tabela da 3.3, zera `sawed` e inverte `loader`. VAZIO encarado soma 1 em `calm`; perder vela zera `calm` |

`BluffResult`: `shot` (um `ShotResult`, para reaproveitar a animação), `secret`, `said`, `lied`, `faced`, `loser` (`null` se ninguém), `damage`, `byFear`, `bySilence`, `killed`. No silêncio, `shot`, `said`, `lied` e `faced` vêm `null`. Estado extra: `calm`, `bluffLog`.

**`chaos`**: `load()` sorteia a lei antes de tudo e devolve `LoadInfo.law`. Ordem interna: lei → troca de lados (`vira`) → cartuchos → entrega → bônus (`fartura`).

| Lei | Regras | Palco |
|---|---|---|
| `dobro` | `doubled`; `blocked(saw)` | arma com visual serrado |
| `fartura` | `LoadInfo.relit`, itens extras em `dealt` | acende velas, entrega em dobro |
| `garrafa` | `int spin()` sorteia o alvo; depois `shoot(alvo)` | botão GIRAR no lugar dos alvos |
| `apagao` | `LoadInfo.hidden = true` | contagem "?" e lâmpada apagada |
| `decor` | `LoadInfo.ordered = true`; `shown` é a ordem real | desfile dos cartuchos |
| `indenizacao` | `ShotResult.dealt`: itens entregues a quem foi ferido | entrega fora de hora |
| `trocada` | `use(other(turn), slot)`; itens próprios bloqueados | bandeja rival acesa, USAR no seu lado |
| `saque` | `takeTurn(p)` no início da carga e após tiro com `turnPassed`, se ainda houver cartucho | saque curto |
| `firme` | `int flinch(p)` depois do tiro; devolve 0 ou 1 | marca pequena, janela de 700 ms |
| `vira` | `turnTables()` interno; `LoadInfo.turned = true` | alterna `flipped`, troca nomes, espera os dois polegares |

Nas regras o índice é sempre a **pessoa**. O palco guarda `flipped` e desenha a pessoa `p` no lado `flipped ? 1 - p : p`. Em *Vira a mesa*, `flipped` só alterna em frente a frente; lado a lado, fica como está e as velas e itens deslizam.

**`wager`**

| Ordem | Chamada | Efeito |
|---|---|---|
| 1 | `load()` | 6, 7 ou 8 cartuchos com 1 CHEIO; sorteia duas posições distintas; `phase = peek`; `turn` = quem abre |
| 2 | `spotFor(p)` → `(int, Shell)` | a espiada de `p` |
| 3 | `wagerOpen()` | as duas pessoas espiaram ou o pavio acabou; `phase = bid` |
| 4 | `raise(n)` | exige `minBid <= n <= maxBid`; passa a vez |
| 4 | `doubt()` | exige um lance; `phase = pull`; `turn` = quem deu o lance |
| 5 | `pull()` → `ShotResult` | um gatilho em si; `pullsLeft` diminui; CHEIO encerra a carga e descarta o resto; zerou sem CHEIO: `phase = payback` |
| 6 | `payback()` → `ShotResult` | descarta os VAZIOS que faltam (`ShotResult.skipped`, padrão 0) e dispara o CHEIO em quem duvidou |

Estado extra: `bid`, `bidder`, `bids`, `minBid`, `maxBid`, `pullsLeft`, `phase`. Carga encerrada sem fim de round: chamar `load()` de novo; abre quem perdeu a vela.

**Os dois laços, por extenso**
```
bluff: startRound(first: starter)
  enquanto !roundOver:
    bluffBegin() -> (bluffToggle | use serra)* -> bluffSay(CHEIO | VAZIO)
    -> (use serra)? -> bluffAnswer(face)          // ou bluffMute() se o pavio acabar antes da palavra
wager: startRound(first: starter)
  enquanto !roundOver:
    load() -> espiadas -> wagerOpen() -> raise(n) (1 ou mais, alternando) -> doubt()
    -> pull() até sair CHEIO ou acabar o lance -> payback(), se aguentou tudo
os dois: finishRound() -> summary()
```
`LoadInfo` ganha, com padrão: `Law? law`, `bool hidden`, `bool ordered`, `bool turned` e `List<int> relit` (velas reacesas por pessoa).

### 6.4 Onde fica cada coisa
Sem itens, a bandeja vira mesa de decisão e aproveita a mesma grade de 4 x 2 células.

| Modo | Bandeja (y 1559 a 1931) | Zona de ação (y 1240 a 1545) |
|---|---|---|
| `classic`, `quick`, `chaos` | itens | cartão do item, ou disco e caixa da espiada |
| `bluff` | coluna 1: *serra*. Colunas 2 a 4: duas plaquetas, uma por linha (É CHEIO e É VAZIO; depois ENCARO e DEVOLVO) | quem carrega: disco à direita, caixa no centro, marca pequena à esquerda. Quem recebe: a pergunta no centro, até a decisão. Os 3 últimos cartuchos de cada pessoa ficam na borda da bandeja dela |
| `wager` | os cartuchos da carga, 1 a 8, um por célula, na ordem de leitura de cada lado e sem marca na posição espiada; tocar numa célula acende todos até ela | faixa y 1240 a 1335: AGUENTO *n* e DUVIDO; abaixo, disco e caixa |

A marca grande (ritual, pausa, revanche, confirmação de *Vira a mesa*) aparece por cima da bandeja, que fica coberta enquanto isso.

### 6.5 O que testar
- Nunca há dois lados com 0 velas. Dano sempre 0, 1 ou 2.
- `timeout()` com VAZIO passa a vez; `shoot(turn)` com VAZIO não passa.
- `bluff`: por troca, só um lado perde velas; os papéis sempre se invertem; `secretFor(p)` só responde a quem carrega; silêncio sempre custa vela.
- `wager`: cada carga custa exatamente 1 vela; as posições espiadas são diferentes; ao fim da carga a câmara é sempre esvaziada.
- `chaos`: `vira` conserva a soma de velas e itens; `flinch` nunca apaga a última; sem lei repetida antes de acabar o baralho.
- 5000 partidas aleatórias por modo terminam.

### 6.6 Batidas de palco

| Momento | Imagem e luz | Som | Vibração |
|---|---|---|---|
| Passagem de vez | a luz atravessa a mesa em 300 ms; "SUA VEZ" virado para o lado certo | couro rangendo | toque curto |
| Arma mirando | gira e encara a pessoa; o resto escurece | tom subindo até 900 ms | crescente |
| Batida de quem espera | as chamas tremem por 300 ms | madeira, mais baixa que a fala da Mesa | nenhuma |
| CHEIO | clarão, furo, vela apagada, mesa mais escura para sempre naquele round | estampido e zumbido | forte |
| VAZIO | meio segundo de nada | clique seco e um copo ao longe | um tique |
| `quick`: pavio | faísca no aro; nos 2 s finais a borda pulsa | chiado e batimento | pulsos nos 2 s finais |
| `quick`: estouro | a arma vira **sozinha**, rápido demais | chicote de metal | forte |
| `bluff`: palavra | plaqueta enorme desliza para o lado oposto | madeira batendo | igual para CHEIO e VAZIO |
| `bluff`: interrogatório | só a chama de quem carregou e a arma apontada | sala quase muda | nenhuma |
| `bluff`: medo | clique, pausa de 600 ms, a vela apaga por sopro | sopro | leve |
| `bluff`: carimbo | MENTIU ou FALOU A VERDADE nos dois sentidos | carimbo | curta |
| `chaos`: lei | carta vira no centro, legível dos dois lados | carta e sino | curta |
| `chaos`: Vira a mesa | a mesa range e espera; nomes trocam de ponta | madeira pesada | longa |
| `chaos`: Garrafa | a arma gira solta e desacelera, quase para em alguém, passa | rolamento diminuindo | tiques ao cruzar cada lado |
| `wager`: lance | número gigante virado para o outro lado; cartuchos acesos até o lance | fichas empilhadas | cresce com o número |
| `wager`: aguentar | a cada clique a cena fecha mais; contador só com o que falta | tom mais agudo a cada clique | tique por clique |
| `wager`: troco | a arma vira devagar, cospe os VAZIOS em série, dispara | série rápida e estampido | forte |
| Fim | luz morre do lado que perdeu; a cápsula atravessa ou ganha risco | sala volta aos poucos | nenhuma |

**Orçamento de tempo do palco** (as durações deste documento dependem dele): tiro até 3,0 s depois do gatilho; item até 1,6 s; carga até 4,5 s; carta de lei 2,6 s; passagem de vez 0,3 s. *Palitinho*, *corda* e *venda* têm orçamento próprio em `ITENS_DUO.md`.

### 6.7 Textos pedidos ao roteiro
- Nome e gancho dos 5 modos; 3 linhas de primeira vez por modo (seção 7).
- 10 leis: nome e frase de até 8 palavras, legível em 2 s.
- 40 **perguntas da mesa** para `bluff`, até 8 palavras, para ler em voz alta. Metade sobre a jogada ("Você encararia esta?"), metade sobre a pessoa ("Quem percebe quando você mente?"). Nada íntimo demais para um bar.
- Uma família de frases de golpe final para cada valor: `self`, `rival`, `fear`, `silence`, `rope`, `timeout`.
- Motivos de `blocked` sem gênero: "Rival já está nas algemas", "Rival acabou de se soltar", "Já vale por dois", "Hoje só valem os itens do outro lado", "Nada para ganhar do outro lado", "As bandejas já estão trocadas".
- Avisos: QUEIMOU, NO MESMO SEGUNDO, SEM PALAVRA, CARREGOU SEM OLHAR, MENTIU, FALOU A VERDADE, ÚLTIMA VELA, COBRAR.

---

## 7. Primeira vez

Sem tutorial separado: a primeira partida do aparelho é `classic` com `lesson: true`, e o round 1 ensina tudo. Regras das dicas: no máximo 8 palavras, uma de cada vez, nos dois lados, só no momento em que servem, uma vez por aparelho, e somem com a ação. Uma dica só conta como vista depois de dar tempo de ler: quem levanta da mesa ou fecha o jogo antes disso a encontra de novo.

| Tempo | O que acontece | Dica |
|---|---|---|
| 0 a 5 s | mesa escura, duas marcas | Um polegar de cada lado. |
| 5 a 12 s | velas acendem, clarão | Soltem no clarão. |
| 12 a 18 s | 3 cartuchos caem na mesa | 1 CHEIO, 2 VAZIOS. Fora de ordem. |
| 18 a 25 s | primeira jogada | Segure para atirar: VOCÊ ou RIVAL. |
| primeira soltura cedo | arma volta | Soltou, cancelou. |
| primeiro VAZIO em si | | VAZIO em você: jogue de novo. |
| primeiro VAZIO no outro lado | | VAZIO no outro lado: a vez passa. |
| primeiro CHEIO | vela apaga | CHEIO: uma vela a menos. |
| perto de 60 s | fim do round 1 | (nenhuma: já sabem jogar) |
| round 2, itens caem | | Toque num item para ver. |
| primeira espiada | disco aceso | Cubra com a mão. Segure. |

O cartão de cada item tem nome e uma linha. No primeiro `quick`, `bluff`, `chaos` ou `wager`, três linhas aparecem dos dois lados enquanto as velas acendem:
- `quick`: Cada decisão tem um pavio. / Acabou, a arma vira para você. / Fale. Distraia. Não encoste.
- `bluff`: Carregue em segredo. Dê a palavra. / Quem ouviu encara ou devolve. / Devolver VAZIO custa uma vela.
- `chaos`: Cada carga traz uma lei. / A lei vale até a câmara esvaziar. / Leiam juntos.
- `wager`: Um CHEIO entre seis. Espie um. / Diga quantos gatilhos aguenta. / Duvidou e errou? A vela é sua.

---

## 8. Contas feitas

Simulações rápidas (política simples no núcleo, equilíbrio resolvido em `bluff` e `wager`), para o balanceamento conferir.

| Modo | Resultado |
|---|---|
| `classic` | tiros por round: 5, 13 e 16; cargas: 2, 3 a 4 e 4. Quem começa vence 47% a 51%. +1 item para quem está atrás: 51% → 56% (round 2) e 50% → 54% (round 3) |
| `quick` | 9 tiros, 4 itens e 2 a 3 cargas por round: pouco mais de 1 minuto |
| `bluff` | equilíbrio em todos os placares: CHEIO 28% a 38%, encarar 62% a 72%. Quem carrega primeiro vence 52%. Média de 8 trocas, em geral de 6 a 10 |
| `chaos` | 18 tiros, 4 a 5 leis; média de 4 min, 95% abaixo de 7 min |
| `wager` | quem abre vence a carga em 54%, 53% e 53% das vezes (6, 7 e 8 cartuchos); quem abre a partida vence 52%; lance final médio de 3 a 4; 4 cargas em média. Contra a melhor resposta, com 6 cartuchos, duvidar sempre entrega 69% a 83% das cargas e subir sempre, 86%; jogo honesto entrega 49% abrindo e 58% respondendo, 3 a 4 pontos acima do equilíbrio |

---

## 9. Ordem de construção

1. `classic` + ritual + revanche + espiada. Sozinho já é o jogo.
2. `quick`: reaproveita tudo e só acrescenta o pavio.
3. `bluff`: a assinatura do produto. Merece o maior capricho.
4. `wager`: poucas telas, muito teatro.
5. `chaos`, em duas levas. Primeiro `dobro`, `fartura`, `garrafa`, `apagao`, `indenizacao`, `trocada`, `vira`. Depois `saque`, `firme`, `decor`.
6. Caderneta e cápsula.

Se faltar tempo, corte de baixo para cima dentro de cada item, e nesta ordem geral: isca do saque, chama que treme, segunda leva de leis.

---

## 10. Ideias rejeitadas

- **Cada pessoa conhece metade da câmara e conversa sobre isso.** Em jogo de soma zero, a fala de graça não vale nada: o melhor é calar e ignorar.
- **Blefar sobre o cartucho sorteado da câmara.** Contar os cartuchos vence qualquer conversa.
- **"Acredito ou duvido" punido pelo próprio cartucho.** Com VAZIO a resposta não importa, e com CHEIO ela fica óbvia.
- **Aumentar a aposta sem limite no `bluff`.** Dobrar vira sempre certo para quem está na frente da leitura. Uma serra por pessoa resolve.
- **Saque agarrando a arma no centro.** Mãos batem, o celular voa e não dá para saber de quem é o dedo.
- **Microfone** (silêncio obrigatório, quem grita mais). Bar é barulhento, pede permissão e gera discussão.
- **Câmera para pegar piscada ou sorriso.** Escuro, permissão e privacidade.
- **Tapa na mesa como comando.** A mesa vizinha também treme. Serve só como enfeite: as chamas podem balançar.
- **Rival soprando o pavio com toques.** Vira martelar a tela durante a decisão do outro lado. Bater na mesa (1.6) provoca sem mexer no relógio.
- **Trocar de cadeira.** Girar o celular dá o mesmo efeito em dois segundos.
- **Dano fiado, cobrado no fim da carga.** Cria morte dupla e regra de desempate.
- **CHEIO e VAZIO invertidos.** Só troca os nomes; confunde sem criar decisão.
- **Carregar, defender e atirar ao mesmo tempo**, como na brincadeira de rua. Boa ideia, outro jogo.
- **Modo cooperativo contra a casa.** Pede outro conteúdo e enfraquece o duelo.
- **Relógio obrigatório no Duelo.** As pessoas conversam; só quem espera decide quando cobrar.
- **Aposta em dinheiro, moedas, níveis e desbloqueios.** Nada de jogo de azar real, e ninguém deve vencer por ter jogado mais.
