# CHUMBO: os itens de duas pessoas

Palitinho, Corda, Venda e Relógio só fazem sentido com duas pessoas e um celular na mesa. As seções 1 a 9 tratam dos três primeiros, que estão no jogo desde o começo. O **Relógio** chega com a terceira carta (`CARTAS.md`) e está na seção 10; a seção 1 vale também para ele. A seção 11 é da mesa em que as duas pessoas jogam do mesmo lado: o que acontece a cada segundo da pergunta da Casa, do FALAMOS, da descida ao porão e da carta que chega no meio. Nos outros itens, vale o `MODOS.md`. Números com **(b)** podem ser ajustados no balanceamento. O resto é decisão fechada em 24/12/2026.

**Quem usou** é a pessoa na vez. **Rival** é a outra.

| | Palitinho | Corda | Venda |
|---|---|---|---|
| `Item` | `sticks` | `rope` | `blindfold` |
| Entra no lugar de | Seringa | Remédio | Carta |
| Frase do cartão | Um ou dois dedos cada. Deu par, você leva um item do outro lado. | Cabo de guerra no toque. A arma atira em quem perde. | Rival fecha os olhos. Você vê os próximos 2 cartuchos. |
| Se quem usou vence | escolhe 1 item da bandeja rival | rival leva o cartucho da vez | não é disputa: sempre funciona |
| Se quem usou perde | só a caixinha se vai | leva o cartucho da vez | |
| Entre pessoas iguais | 50% a 50% | 52% rival leva, 45% quem usou leva, 3% arrebenta | |
| Duração típica | 5,5 s, mais a escolha | 9 s, com o tiro | 6 s |
| Sensação | ler a cabeça do outro lado | gritaria | entrega |

Depois de qualquer um dos três **a vez continua com quem usou**, que ainda usa outros itens e dá o seu tiro.

---

## 1. O que vale para os três

1. **O item se gasta em USAR.** Nada do que acontece na cena o devolve, com a exceção do ponto 7: ninguém veio.
2. **Campo.** Cada pessoa tem um: x 60 a 940, y 1560 a 1960, visto por ela. Fica por cima da bandeja, que é coberta e não responde. Entre os dois campos sobram 898 unidades (uns 6 cm): não existe dedo em dúvida.
3. **De quem é o dedo.** Do campo onde desceu, até sair do vidro, mesmo que escorregue. Toque que desce fora dos campos é ignorado, então a mão que cobre não atrapalha. Duas exceções: o disco do olho de quem usou a Venda e os itens da bandeja rival na escolha do Palitinho.
4. **Só toque e dedo parado.** Nada de arrastar, nada de três dedos da mesma pessoa: em aparelhos Xiaomi, três dedos descendo tiram foto da tela.
5. **O sistema cancelou o toque** (`PointerCancel`, ligação, app em segundo plano): ninguém é punido, a tentativa é anulada e a disputa recomeça da preparação. Depois de duas recomeçadas na mesma cena, a mesa decide como na opção *sorte*. Sem esse limite, um aparelho teimoso prenderia a partida, e quem está perdendo poderia cancelar para sempre.
6. **Algemas prendem a vez, não a mão.** Rival nas algemas disputa normalmente e continua nas algemas depois.
7. **Tempo para aparecer**: 8 s **(b)**. A seção 5 diz o que acontece com quem não vem. **Na primeira vez** de cada disputa no aparelho são 20 s, e o pavio que avisa só acende depois do oitavo: há uma dica para ler, e uma pessoa que precisa explicar à outra o que é aquilo. Se **as duas** faltam, o item volta para a bandeja como se não tivesse saído (`Match.takeBack`) e a mesa diz por quê: "Ninguém segurou. O item volta." Vale uma vez por partida para cada item; na segunda, ele se gasta. Na Venda, quem usou olha do mesmo jeito.
8. **Pavio e *Cobrar*.** Os dois param em USAR. Quando a mesa volta a responder, o pavio reacende inteiro e a contagem de 25 s que libera *Cobrar* recomeça, como depois de qualquer outro item. Nada de código especial (seção 9).
9. **Pausa** pedida no meio espera a cena acabar. A mais longa possível dura uns 25 s.
10. **Durante a cena nada mais responde**: itens, outras espiadas, alvos, COBRAR, batida na mesa.
11. **Depois da cena**, 600 ms surdos, e a mesa só responde quando os dois campos estiverem sem dedo. Sem isso, quem ainda está batendo na Corda abre cartão de item sem querer.
12. **Texto** sempre virado para quem lê. Ordem principal com 96 unidades ou mais, o resto com 38 ou mais, nada abaixo de 34. Toda ordem funciona sem som.
13. **Segredo** (Palitinho e Venda) só com mão cobrindo. Som, vibração, brilho e duração são iguais para qualquer valor escondido.
14. **Lado a lado**: mesmas regras, sem girar o texto. **Canhota**: espelha só o disco do olho da Venda. **Tocar em vez de segurar**: um toque já segura a corda, e na Venda um toque abre e outro fecha; o Palitinho não muda.
15. **Lado não é pessoa.** Depois de *Vira a mesa* o campo de baixo é da pessoa 1. As regras recebem pessoas: converta com `personAt(lado)`.

---

## 2. Palitinho

Par ou ímpar de boteco. **Par é sempre de quem usou.** Cada lado esconde um ou dois dedos no próprio campo; na terceira batida o celular conta.

| Tempo | O que acontece | Som e vibração |
|---|---|---|
| 0 a 0,8 s | A caixinha sacode, abre e joga dois palitos para cada lado. | `use_sticks` |
| espera, até 8 s | Quem usou lê **PAR É SEU**; rival lê **ÍMPAR É SEU**. Embaixo, dos dois lados: "Uma mão faz parede. Ponha 1 ou 2 dedos." Quando há 1 ou 2 dedos no campo por 300 ms, acende o selo PRONTO, idêntico para um ou dois. | `sticks_wait`; um tique por PRONTO |
| os dois prontos por 400 ms | Três batidas na mesa, em 0, 0,6 e 1,2 s. Ninguém mais segura o ritmo: ele vai até o fim. | `sticks_show`; um pulso por batida |
| **3ª batida** | **Sinal.** A conta congela. | |
| até 1,1 s depois | De cada dedo risca um palito, da ponta do dedo em direção ao meio da mesa (assim aparece mesmo com a mão no vidro). No centro, nos dois sentidos: "3, ÍMPAR". | |
| resultado | Ímpar: a caixinha queima em 0,6 s e quem usou segue jogando. Par: quem usou escolhe. | par: `sticks_win` |

**Como contar.** Espere 40 ms depois do sinal pelos eventos atrasados, como em `QuickDraw`. Para cada pessoa vale a contagem de dedos que durou mais tempo nos 120 ms antes do sinal; empatou, a mais recente. Três ou mais viram 0.

| Quem usou | Rival | Resultado |
|---|---|---|
| 1 ou 2 | 1 ou 2, soma par | quem usou leva 1 item |
| 1 ou 2 | 1 ou 2, soma ímpar | nada |
| 1 ou 2 | 0 (não mostrou) | quem usou leva 1 item |
| 0 | qualquer | nada |

**A escolha.** 8 s. A bandeja rival acende. Tocar num item dela abre o cartão **na metade de quem ganhou**, com LEVAR no lugar de USAR, como já acontece em *Mão trocada*. LEVAR só responde 300 ms depois que o cartão troca: se rival tocar na própria bandeja para empurrar um item ruim, quem ganhou vê o nome antes de confirmar. Estourou, a casa sorteia. Se só há um item, ele vem direto, sem escolha.

**O item levado** vai para a bandeja de quem ganhou. Não age sozinho, como fazia a Seringa: vira um item comum, que pode ser usado quando a pessoa quiser, inclusive nesta vez.

**Travas**
- *Espiar a mão do outro lado*: a mão que faz parede esconde os dedos e a tela não mostra número nenhum antes do sinal.
- *Mudar na última hora*: pode, e não adianta, porque ninguém viu nada.
- *Não mostrar para não perder*: quem não mostra perde.
- *"Eu pus dois!"* ou dedo intruso no campo do outro lado: cada palito nasce exatamente onde houve um dedo. A prova fica na mesa.
- *Rapidez* não conta. Quem tem hábito perde: contra alguém que põe um dedo em 7 de cada 10 vezes, quem percebe leva 70%.

**Com a opção *sorte***: sem dedos. A caixinha abre, a mesa tira um ou dois palitos para cada lado (meio a meio) e a soma aparece. Cena de 2 s. A escolha é igual.

**Tensão pretendida**: um segundo e meio olhando nos olhos de alguém e pensando "essa pessoa sempre põe um". **Por que é melhor que a Seringa**: ela roubava sem defesa e sem olhar para ninguém. Aqui quem é roubado teve uma chance, e perder dói mais porque foi lido. **Se ficar fraco**: tire a escolha e deixe a casa sortear.

---

## 3. Corda

A corda é amarrada na **coronha**. Quem puxa a coronha para si vira o cano para o outro lado. A fita vermelha no nó mostra de longe quem está ganhando, como no cabo de guerra de verdade.

| Tempo | O que acontece | Som e vibração |
|---|---|---|
| 0 a 0,85 s | A corda cai, dá uma volta na coronha e o nó aperta. A arma vira até apontar para rival e, sem ninguém puxar, descansa um pouco para esse lado. É a vantagem de quem usou, à vista das duas pessoas. | `use_rope` |
| segurar, até 8 s | Dos dois lados: **SEGURE A CORDA**, na marca grande (500, 1745). A ponta da corda chega até ela. Cada lado acende ao segurar. | `rope_creak` baixo |
| os dois segurando por 400 ms | **JÁ!** dos dois lados, com clarão no mesmo quadro. | batida seca e pulso forte |
| 0 a T | Batam o dedo no próprio campo. A arma balança ao vivo. | `rope_creak` sobe com a força; `rope_tug_1` a `3` por puxão; um tique quando a arma cruza o meio |
| perto de 1,2 s, 2,0 s e 2,7 s, cada um até 0,12 s antes ou depois | **Um fio arrebenta e o nó pula** para outro ponto da coronha. A arma vai atrás num tranco de uns 40° e balança uma vez de volta. A metade da corda de quem ficou sob a mira estica, a outra afrouxa. Voam fiapos e poeira, e mais um fio solto fica pendurado no nó. | estalo do fio e `rope_slip`, com uma batida curta na mão das duas pessoas |
| **T**: sorteado, de 0,3 a 0,9 s depois do terceiro fio, sem aviso (entre 2,9 e 3,7 s) | A corda solta. A arma chicoteia para o lado em que já estava e trava em 200 ms. | `rope_snap`; pulso forte |
| meio segundo | Nada. As duas pessoas olham para quem ela aponta. | silêncio |
| depois | Dispara o cartucho da vez. Se ele pode decidir a partida, com a mesma respiração presa dos outros tiros. | tiro ou clique de sempre |

**O tiro.** Tira o dano normal daquele cartucho: 1, ou 2 com cano serrado, madrugada ou *Dose dupla*. Gasta a *serra*, mesmo com VAZIO. Pode apagar a última vela de **qualquer** lado, inclusive a de quem usou. A vez não passa, as algemas não quebram, e VAZIO não muda nada além de sair da câmara.

**Empate.** Arma deitada no instante em que a corda solta (até 1,6° para cada lado): **a corda arrebenta**. Ninguém leva, o cartucho continua no cano, a *serra* continua no cano, a corda se gasta.

### A conta

`x` vai de −1 (arma em quem usou) a +1 (arma em rival). É a soma de duas coisas: **onde o nó deixa a arma** e **a dianteira** que as mãos puxaram. Passo fixo de 1/60 s, com acumulador, para aparelhos de 60 e 120 Hz jogarem igual.

```dart
// começo: lugar = no = .03, dianteira = .97 (x = 1), velocidades 0, fichas = [2, 2]
// fios = [1.2, 2.0, 2.7], cada um ± .12; fim = terceiro fio + .3 + rng.nextDouble() * .6

// puxão = dedo que desce no campo depois do JÁ e encontra ficha.
// cada pessoa ganha 6.5 fichas por segundo e guarda no máximo 2.
puxao(quemUsou): vDianteira += 2;
puxao(rival):    vDianteira -= 2;

// fio que arrebenta: o nó pula para um lugar sorteado, a pelo menos .2 de onde estava,
// e um quarto da dianteira vai embora com o tranco
do { novo = .03 + .52 * (rng.nextDouble() * 2 - 1); } while ((novo - lugar).abs() < .2);
lugar = novo;
no += dianteira * .25;
dianteira *= .75;

// todo passo: a arma corre atrás do nó como um peso numa mola;
// a dianteira se desfaz em cerca de 1 s se ninguém a sustenta
vNo += (200 * (lugar - no) - 12.7 * vNo) * dt;
no += vNo * dt;
vDianteira += (-6.5 * dianteira - 7 * vDianteira) * dt;
dianteira += vDianteira * dt;
x = (no + dianteira).clamp(-1, 1);

// no fim: x.abs() <= .018 arrebenta; x > 0, quem usou venceu; x < 0, rival venceu
arma.angle = restAngle(ladoDeQuemUsou) - x * pi / 2;
```

### Por que não é vitória certa de quem bate mais

1. **Puxões têm teto**: 6,5 por segundo. Um dedo em bom ritmo já chega perto; martelar com dois dedos não passa disso.
2. **O nó pula**, e todo mundo vê. É a única sorte da Corda. Entre mãos iguais, 3 de cada 4 pulos vão contra quem está na frente e a arma troca de lado. Contra uma mão bem mais rápida, o pulo assusta e raramente decide: em 6 x 4, o último muda quem leva em 13% das disputas.
3. **Ninguém sabe quando ela solta**, mas depois do último pulo há sempre 0,3 s para responder.

**O nó não olha quem está na frente**, e isso é de propósito. Fazê-lo ajudar quem está perdendo parecia melhor e foi testado: ensinava a perder de propósito. Parar de puxar 0,3 s antes do último fio passava a vencer 75% das vezes entre mãos iguais. Do jeito que está, parar antes de cada fio vence 35%, e esperar para martelar só no fim também custa caro.

| Toques por segundo (quem usou x rival) | Rival leva | Quem usou leva | Arrebenta |
|---|---|---|---|
| 5,5 x 5,5 (igual com 4 x 4 e 7 x 7) | 52% | 45% | 3% |
| 5,5 x 4,5 | 69% | 27% | 3% |
| 4,5 x 5,5 | 34% | 63% | 3% |
| 6 x 4 | 89% | 8% | 3% |
| 4 x 6 | 15% | 82% | 4% |
| 6 x 3, o dobro da velocidade | 99% | 1% | 1% |
| 3 x 6 | 2% | 97% | 1% |
| 6,5 x 5,5, um dedo no teto | 68% | 29% | 3% |
| 13 x 5,5, dois dedos martelando | 69% | 28% | 3% |
| 5,5 x 6,5 desde o começo | 36% | 61% | 3% |
| 5,5 x 6,5 que só começa aos 2,2 s | 49% | 49% | 3% |

Medido com 10 mil disputas simuladas por linha na própria `RopeTug`; ninguém de carne e osso jogou ainda, e a mão simulada erra o ritmo em até 25% para cada lado. Entre mãos iguais a arma cruza o meio em 96% das disputas, quase 3 vezes em média, e em 7 de cada 10 a última virada acontece nos 0,8 s finais.

**Quem mexer nos números deve manter esta forma**, que `test/stage/duels_test.dart` cobra: iguais com 47% a 56% para quem usou; 6 x 4 entre 78% e 92% para a mão mais rápida, dos dois lados; o dobro da velocidade acima de 93%; dois dedos valem um; e nem parar antes do fio nem esperar pode render.

**Travas**: puxar no campo rival conta **para rival**. Toque antes do JÁ não conta. Força não conta: a ordem diz "Ponta do dedo. Ritmo, não força.", o que também poupa o vidro.

**Com a opção *sorte***: ninguém bate. A arma gira como garrafa por 1,6 a 2,4 s e para em rival 55% das vezes, em quem usou 45%. Nunca arrebenta. O cartão diz "A arma gira e dispara. Pende um pouco para o outro lado."

**Tensão pretendida**: grito, risada e meio segundo de silêncio com a arma escolhida. **Por que é melhor que o Remédio**: ele era uma moeda ao alto que só uma pessoa jogava. A Corda põe as duas mãos na mesma arma, e a culpa é de alguém. Também tem hora certa: rival na última vela e você com folga, ou você sem nada a perder. **Se ficar fraco**: aumente o pulo do nó (`reach`) e o puxão (`kick`) juntos; não aumente a vantagem.

---

## 4. Venda

Rival fecha os olhos de verdade. **Quem usou decide a hora**: só abre a caixa quando acredita nos olhos fechados.

| Tempo | Metade rival | Metade de quem usou | Som e vibração |
|---|---|---|---|
| 0 a 0,86 s | Pano preto cai do meio da mesa até a ponta e cobre tudo. | | `use_blindfold` |
| até 8 s | **FECHE OS OLHOS**, em duas linhas enormes. Na marca grande: "Dedo aqui até o sino." | "Espere rival fechar os olhos." | `blind_hush` |
| dedo na marca por 500 ms | A ordem vira **OLHOS FECHADOS**. | O disco do olho acende: "Segure o olho e cubra." | um tique |
| olhar, até **5 s somados** | nada muda | Segurar 250 ms abre a caixa da espiada com os próximos cartuchos em ordem: "1º CHEIO", "2º VAZIO". Soltar fecha. Pode segurar de novo em até 0,8 s. | nenhum |
| fim | O sino toca, o dedo sente, o pano sai: **PODE OLHAR**. | A caixa fecha. | `blind_open`; dois pulsos |

- **Quantos**: 2 **(b)**, no máximo 3. Com menos cartuchos na câmara, mostra os que há.
- **O que foi visto continua visto**: fica na caixa da espiada, como na *lupa*, anda com a câmara e acompanha a *moeda*. Reler depois é com a mão cobrindo e rival de olho aberto.
- **O fim** chega por 5 s de caixa aberta, por 0,8 s sem segurar de novo, ou por 8 s sem começar a olhar.
- **O dedo rival serve para sentir o fim.** Em bar barulhento o sino some; a vibração no dedo, não. Também mantém uma mão longe da tela.

**Travas**
- *Rival abre os olhos*: a mão de quem usou cobre a caixa, como em toda espiada. O pano preto também apaga o reflexo daquele lado.
- *Rival tira o dedo*: a caixa fecha na hora e o relógio de 5 s para. Voltou, continua. Na terceira vez a cena segue sem o dedo.
- *Rival se recusa*: depois de 8 s quem usou olha do mesmo jeito. Teimosia não anula o item.
- *Quem usou mexe em outra coisa no escuro*: impossível, só o disco responde.
- *Quem usou deixa rival no escuro*: a cena acaba sozinha, no máximo 15 s depois do dedo na marca (ou do fim da espera por ele).

**Com a opção *sorte***: ninguém fecha os olhos. O pano diz "Olhe para o lado." e quem usou espia, com a mesma caixa e os mesmos 5 s. Com "Tocar em vez de segurar", rival só toca na marca uma vez.

**Tensão pretendida**: rival fica no escuro ouvindo respiração, e abre os olhos diante de alguém que agora sabe demais. **Por que é melhor que a Carta**: ela era uma segunda *lupa*, com o mesmo gesto. A Venda usa o corpo de quem não está jogando e vira história para contar. **Se ficar fraco**: passe para 3 cartuchos antes de mexer na cena.

---

## 5. Casos de borda

| Caso | Palitinho | Corda | Venda |
|---|---|---|---|
| Bandeja rival vazia | bloqueado: "Nada para ganhar do outro lado" | tanto faz | tanto faz |
| Própria bandeja cheia | cabe: a caixinha deixou o espaço | tanto faz | tanto faz |
| Rival nas algemas | disputa e continua nas algemas | disputa; o tiro não quebra as algemas | fecha os olhos |
| Último cartucho | tanto faz | dispara; nova carga, mesma pessoa na vez | mostra só 1 |
| Última vela | tanto faz | pode acabar o round para qualquer lado (`FinalBlow.rope`) | tanto faz |
| Cano serrado | continua serrado | vale 2 e gasta a *serra*; se arrebentar, ela fica | continua serrado |
| Cartucho já conhecido | tanto faz | vale: usar sabendo o que vem é jogada | mostra de novo |
| Um dedo escorrega | antes do sinal, volta e conta | nada: soltar e bater é o gesto. Ao segurar, os 400 ms recomeçam | a caixa fecha; segurar abre de novo |
| Só um lado aparece | as três batidas vêm mesmo assim; quem não mostrou perde | quem segurou vence, sem cabo de guerra | seção 4, travas |
| Ninguém aparece | a caixinha fecha e volta para a bandeja, uma vez por partida; depois, só se vai | a corda cai, sem tiro; o cartucho fica, e a corda volta para a bandeja, uma vez por partida | o pano sai; dá para ler depois, na espiada |
| Dedos demais | três no campo apagam o PRONTO ("Só 1 ou 2 dedos"); no sinal, contam como não mostrar | cada toque é um puxão, até o teto | vale o primeiro dedo |
| Pausa no meio | espera, inclusive a escolha | espera, inclusive o tiro | espera o pano sair |
| Ligação ou app em segundo plano | recomeça da caixinha aberta; na escolha, recomeçam os 8 s | recomeça de "Segure a corda"; se a arma já travou em alguém, está decidido | o pano volta com o tempo que sobrou, no mínimo 1,5 s |
| Pavio aceso | apaga em USAR e reacende inteiro quando a mesa volta a responder | idem, já com um cartucho a menos | idem |

**Leis da Casa**

| Lei | Palitinho | Corda | Venda |
|---|---|---|---|
| Mão trocada | bloqueado: "As bandejas já estão trocadas" | usa-se a da bandeja rival; "quem usou" é quem está na vez | idem |
| Apagão | normal | o cartucho aparece ao sair, como em todo tiro | o melhor momento para ela |
| De cor | normal | as duas pessoas podem saber o que vem: vira blefe | serve de cola, já com a *moeda* |
| Dose dupla | normal | vale 2 | normal |
| Garrafa | só antes de girar | só antes de girar; dispara sem girar, e o tiro seguinte volta a pedir GIRAR | só antes de girar |
| Mão firme | normal | sem polegar na marca, ninguém treme | normal |
| Saque | normal | a vez não passa, então não há saque | normal |
| Indenização | normal | quem perde vela recebe 2 itens, inclusive quem usou | normal |

*A casa paga* e *Vira a mesa* agem na carga, antes de qualquer item: nada muda.

---

## 6. Onde entram

- **Duelo, Pavio Curto e Lei da Casa**: os três. Os três modos passam a ter os mesmos nove itens, e `quick` deixa de ter `banned`.
- **Olho no Olho e Duvido**: nenhum. Lá a disputa já é o modo.
- **Entrega**: no máximo 1 de cada por bandeja **(b)**. Em `quick`, no máximo 1 dos três por bandeja **(b)**: cada cena dura de 6 a 9 s, e a partida foi feita para 2 a 4 minutos.
- **Ajuda da casa** a quem perdeu o round: era Remédio, agora é **Alicate**.
- **Os primeiros itens da partida** trazem sempre um Palitinho ou uma Corda, em pelo menos uma das bandejas. Quem joga uma partida só já põe a mão na mesa junto com a outra pessoa.

---

## 7. Contrato com as regras

A disputa é do palco. As regras só recebem o placar.

```dart
enum Item { magnifier, aspirin, pliers, saw, cuffs, coin, sticks, rope, blindfold }

// MatchPhase ganha: sticks(0), rope(0), take(8)

m.use(dono, slot);                              // gasta; phase = sticks ou rope
m.settleSticks(dedos0, dedos1);                 // 0 = não mostrou
if (m.phase == MatchPhase.take) m.take(slot);   // null: a casa sorteia
final r = m.settleRope(quemVenceu);             // null: arrebentou
final v = m.use(dono, slotDaVenda);             // v.seen: [(1, CHEIO), (2, VAZIO)]
```

- **`settleSticks`**: com `u = turn`, quem usou ganha se `d[u] > 0 && (d[1 - u] == 0 || (d[0] + d[1]).isEven)`. Aí `phase = take`; senão, `idle`.
- **`settleRope(quemVenceu)`: quem venceu NÃO leva o tiro.** O alvo é `1 - quemVenceu`. Devolve um `ShotResult` com `turnPassed: false` e `cuffsBroke: false`, ou `null` quando arrebenta. `turn`, `cuffed`, `immune` e `drawPending` não mudam; `sawed` só zera se houve tiro.
- **Venda**: marca as `min(quantidade, chamber.length)` primeiras posições como vistas por `turn`. Não muda `phase`.
- Com `phase` em `sticks`, `rope` ou `take`, chamar `use`, `shoot` ou `timeout` é erro.
- `blocked`: só o Palitinho tem motivos próprios (bandeja rival vazia, *Mão trocada*). O "A arma já girou" vale para os três.
- `FinalBlow.pill` sai, `FinalBlow.rope` entra. A ajuda da casa usa `Item.pliers`.
- Caderneta: as velas da Corda contam em `damage` de quem venceu, mas o tiro não entra em `shots`, `hits`, `selfHits` nem `bestStreak`: ninguém escolheu o alvo.

**O que testar nas regras**: as quatro linhas da tabela do Palitinho; soma de itens cai exatamente 1 por uso; Corda com e sem *serra*, na última vela de cada lado, no último cartucho e com `null`; vez e algemas iguais antes e depois; Venda com 1, 2 e 8 cartuchos e com *moeda* depois; 5000 partidas aleatórias por modo terminam.

---

## 8. Pedidos por área

**Dados.** Para as contas entre pessoas iguais: Palitinho 50/50; Corda 52/45/3. Meçam a Venda com 2 e com 3, o limite por bandeja, a duração de `quick` e a ajuda com Alicate. Tempos de cena: Palitinho 5,5 s, mais 2,5 s quando há escolha; Corda 9 s; Venda 6 s.

**Palco.** Duas classes de lógica pura, no molde de `quick_draw.dart`: uma para o Palitinho, uma para a Corda. Testes sem tela: dedo que some 40 ms antes do sinal ainda conta, e 100 ms antes não conta; três dedos viram 0; dois cancelamentos levam à sorte; na Corda, dois dedos valem um em bom ritmo e nenhum truque de esperar rende; tudo igual a 60 e 120 Hz. No Chrome: Palitinho com `A` (um dedo) e `S` (dois) contra `L` e `K`; Corda e Venda com `A` e `L`. Robô: 1 ou 2 dedos ao acaso, 4,5 a 6 toques por segundo, disco do olho seguro por 1,8 s.

**Arte.** `item_sticks` e o palito solto (inteiro e queimado) já estão em andamento. Faltam: `item_rope` (rolo com nó e fita vermelha); a corda em faixa que se repita ao longo de uma curva; o nó com a fita, para a ponta da coronha; duas pontas desfiadas; `item_blindfold` (pano dobrado); o pano aberto de 1000 x 1111, quase sem brilho, para receber letra enorme.

**Áudio.** Os 13 sons prontos cobrem as cenas. Faltam dois detalhes: o **JÁ!** (sugestão: reaproveitar `word_slam`) e o empate da Corda (o `rope_snap` sem a trava final, com a arma caindo deitada).

**Roteiro.** Ordens desta página, com até 8 palavras. Falas da Mesa: Palitinho par, ímpar e não mostrou; Corda em rival, em quem usou, VAZIO e arrebentou; Venda ao cair e ao sair o pano. Uma família de golpe final para `rope`. Motivos novos: "Nada para ganhar do outro lado" e "As bandejas já estão trocadas". Em Ajustes, a opção *sorte* agora vale para saque, Palitinho e Corda: o nome precisa dizer isso (sugestão: "Disputas: na mão ou na sorte").

**Primeira vez**, uma dica por cena: "Par é de quem usou." / "Ponta do dedo. Ritmo, não força." / "Olhos fechados até o sino."

---

## 9. Por que o pavio reacende inteiro

Decisão da coordenação em 24/12/2026: depois de Palitinho, Corda ou Venda o pavio reacende inteiro, igual aos outros seis itens. A primeira versão desta página o fazia voltar de onde estava.

- Os outros seis itens já funcionam assim (`BALANCO.md`, "Reinicie o pavio depois de cada `use`"). Uma exceção só para estes três pediria código próprio no palco.
- Em `quick`, da 4ª carga em diante o pavio tem 4 s. Quem levasse 2,5 s para ler o cartão e tocar em USAR voltaria com 1,5 s para entender a mesa nova e já estar segurando um alvo. A Venda entregaria uma informação que não dá tempo de usar, e a Corda viraria convite a um estouro logo depois.

---

## 10. Relógio

**Sete segundos de cabeça. Quem errar por mais perde a próxima vez.** É o único momento em que ninguém fala, ninguém olha para a tela e ninguém pode ajudar.

| Tempo | O que se vê | Som e vibração |
|---|---|---|
| 0 a 0,85 s | O relógio vai para o meio e abre no próprio mostrador, **sem ponteiros**. A arma encosta de lado. A música some: ela daria o compasso. | `use_watch`, uma batida seca |
| até 8 s | Cada pessoa segura a marca grande. Meio segundo com os dois dedos, e a mesa espera de 0,5 a 1,1 s. | nenhum |
| **sinal** | A luz cai de uma vez, só o latão brilha: **JÁ!** Aqui começam os sete segundos. | `watch_go`, um golpe |
| contagem | Cada pessoa solta quando achar que deu. **Soltar não muda nada na mesa.** O tique-taque corre ou se arrasta, diferente a cada vez, e a Mesa conta em voz alta, tudo errado. | `watch_tick` |
| fim | Quando os dois soltaram, ou aos 14 s, a luz volta e dois ponteiros correm até o tempo de cada pessoa: **6,49, errou por 0,51**. | `watch_run`, `watch_stop` |
| pagamento | O relógio vai até quem errou por mais e as algemas se fecham ali. Se for quem usou, elas esperam abertas até a vez acabar. | como nas *Algemas* |

- **Por que soltar não aparece.** Quem solta depois só precisaria esperar um pouco mais que a outra pessoa. Som, luz, vibração e textos seguem iguais até os dois soltarem.
- **Por que o tique para.** O último vem entre 2,4 e 6 s, e a voz entre 0,7 e 3,9 s: ninguém aprende a contar por eles, e o final fica em silêncio.
- **Quem perde** fica como quem foi algemado: a mesma regra, a mesma peça na mesa. Se for quem usou, joga a vez de agora e perde a seguinte.
- **Empate**: diferença de até 0,05 s entre os dois erros. Ninguém perde a vez.
- **Conta o que a mesa mostra**, em centésimos: quem lê os dois números chega ao mesmo resultado que as regras.
- **Bloqueado** com alguém já algemado, com rival que acabou de se soltar, na lei *Saque* e depois de girar a arma.

| Caso | O que acontece |
|---|---|
| Soltou antes de 1,5 s | foi sem querer: recomeça, uma vez por disputa. A segunda vale |
| Soltou antes do sinal | volta a esperar os dois dedos |
| Só uma pessoa aparece em 8 s | quem não veio perde a vez, sem contagem |
| Ninguém aparece | nada; o relógio fecha e volta para a bandeja, uma vez por partida |
| Ainda segurando aos 14 s | perde. Se forem as duas pessoas, ninguém perde |
| Dois dedos na marca | não conta como pronto: ninguém saberia qual deles soltou |
| O sistema cancelou o toque ou o app saiu da tela | recomeça; na segunda vez, a mesa sorteia |
| Disputas na sorte | ninguém conta: os ponteiros correm e a arma escolhe |
| Tocar em vez de segurar | o primeiro toque segura, o segundo solta |

```dart
m.use(dono, slot);                  // gasta; phase = watch
final r = m.settleWatch(ms0, ms1);  // tempo de cada pessoa em ms; null: ainda segurava
r.times; r.loser;                   // o que mostrar; quem fica nas algemas, ou null
```

A lógica está em `lib/stage/clock_duel.dart`, sem tela, com os testes em `test/stage/clock_duel_test.dart`; a cena, em `scenes_clock.dart`.

---

## 11. A Casa, segundo a segundo

O que cada regra faz e quanto custa está em `CARTAS.md` (*A Casa Joga* e *O porão*). Aqui está a ordem em que as coisas chegam às duas pessoas. A regra que manda em todas: **a mesa nunca pede duas coisas ao mesmo tempo**, e o que se lê tem tempo de ser lido (um segundo, mais um para cada 18 letras).

### A pergunta

**Quem entra na frente?** Os tempos contam de quando a Casa acorda.

| | Primeira de todas no aparelho | As outras |
|---|---|---|
| antes | *Psiu*, a música cala, e só um papel na mesa: *Aqui ninguém fala nem faz sinal.* Uns 4 s, sem ordem nenhuma | nada |
| os cartuchos | 1,7 s | 1,7 s |
| a ordem | a mesma nas duas placas: **Segure o olho e cubra** | igual |
| a janela abre | depois que as duas pessoas seguram por 0,3 s, na batida seguinte da música | igual |
| o que se lê | *Cada lado vê o cartucho do outro.* Depois, *Na terceira batida, só um lado continua.* E então, *Quem continua leva o próprio cartucho.* | um cochicho para cada pessoa |
| primeira batida | 12 s depois da janela: um compasso para cada papel, e um para pensar | 3 s |
| a escolha | na terceira batida, 2 s depois da primeira, com 0,3 s de folga antes e 0,35 s depois | igual |
| errar | não custa a vez | uma vez por partida a Casa refaz |

- **Quem vem da versão anterior** já viu a lição, com outras palavras, e não vê de novo. O papel do silêncio aparece uma vez para todo mundo.
- **Quem solta antes da hora** e volta não perde nada. Quem sai da tela no meio começa de novo, com os mesmos cartuchos e com os papéis desde o primeiro.
- **No porão.** A primeira pergunta do espelho ganha um compasso a mais, com *Desta vez, cada lado vê o seu.* Na piscada a janela fecha na primeira batida. Na pressa a primeira batida vem 1 s depois da janela, sem cochicho e sem a Casa tomar fôlego, menos quando há papel para ler; e ali nada se refaz.
- Uma pergunta comum dura 15,6 s: 1,7 s de cartuchos, 5,4 s de janela, 6 a 6,4 s até a arma contar o que era cada um, e o resto para a mesa voltar.

### FALAMOS

O celular não escuta ninguém, então quem conta é o par.

1. Vale na vez logo depois da pergunta, uma vez por pergunta. Quem joga tem os dois alvos de sempre, e **quem espera** tem **FALAMOS** no lugar deles.
2. Segura-se por 0,9 s, como o FALOU. Não tira a vez de ninguém, não fecha o cartão que a outra pessoa lê e não atrasa o tiro.
3. A Casa acende uma chama na hora. Com a fileira cheia, a placa diz **A casa anotou uma chama**, e ela cobra no primeiro tiro ou na primeira pergunta que abrir espaço. Se a arma já estava girando a Mesa não pode falar, e é a placa que diz **A casa acendeu uma chama**.
4. Se a outra pessoa atira enquanto o dedo já estava lá havia 0,3 s, vale: ninguém perde a chance por meio segundo.
5. Três perguntas certas seguidas sem FALAMOS, e a Mesa desconfia em voz alta. No máximo duas vezes por partida, e nunca com as disputas na sorte.

Na primeira vez um papel explica, só para quem espera: *Falou ou fez sinal? Use o FALAMOS.*

### A descida

Do degrau 2 em diante, a partida começa pelo poço: o couro abre, a chama desce até o degrau, e um cartão para cada lado diz o nome e a regra. São 4,4 s, e o cartão fica 3,1 s. Nenhuma ordem aparece enquanto ele está lá.

- Uma vez por sentada. Na revanche, só se a partida anterior abriu um degrau, e aí a chama desce de um para o outro.
- Quem quer reler toca na moeda do degrau, no anel: a lista traz todas as regras que valem, e fica 6 s, mais 1,4 s por degrau. Um toque nela a dobra, e a pergunta da Casa também.
- Se antes da descida vier uma tacha ou uma carta, a mesa espera dar tempo de ler o papel e só então abre o couro. Ninguém lê por cima do poço.
- Quem levanta com o poço aberto não deixa nada para trás: nem som, nem luz, nem a imagem na memória.

### A carta no meio

Na primeira partida de um aparelho, entre a primeira rodada e a segunda (`CARTAS.md`, seção 1). A mesa limpa os cartuchos, as placas passam de quem venceu para o placar, a música volta ao normal, três batidas vêm de baixo e a gaveta abre. O Colete cai nas duas bandejas com a carga seguinte. Com robôs, no Duelo, ela chega aos 43 s em metade das partidas e antes de 1 min em nove de cada dez.

- **Pausa ou aplicativo em segundo plano**: a carta para onde está, com a pena em silêncio, e continua dali.
- **Quem levanta antes de virar a folha** acha a carta lacrada outra vez, no meio da próxima partida. Folha virada é carta aberta, e ela não volta.
- **Ninguém no polegar**: depois de 6 s a mesa mostra como se faz. Quem está lendo tem 30 s antes disso, e quem olha o presente, 15.

A lógica da pergunta está em `lib/stage/step_in.dart`, sem tela; o resto, em `flow_house.dart` e `flow_letter.dart`. Os testes são `step_in_test`, `house_flow_test`, `cellar_test` e `letter_test`, em `test/stage`.
