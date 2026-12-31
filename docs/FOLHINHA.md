# A folhinha: a noite tem fim

**Atenção: este arquivo conta o segredo do jogo.** Quem só quer jogar para aqui.

Três coisas que faltavam depois do porão (`CARTAS.md`, seção 5):

1. **Por conta da casa.** Quem está na primeira noite vê a Casa de relance, muito antes da carta dela.
2. **Amanhece.** Vencer no fundo do porão tem uma cena só sua: a noite acaba.
3. **A descida do dia.** Uma folha por dia, a mesma escada para todo mundo. É o que sobe depois do oitavo degrau.

## 1. Por conta da casa

**Quando.** No fim da segunda partida da vida do aparelho (`Ledger.treats`), depois do último tiro e antes da conta. Uma vez só. Não vem para quem já tem a mesa da Casa, nem com as disputas na sorte. Quem levanta no meio encontra a pergunta no fim da próxima partida.

**O que é.** Duas pessoas acabaram de brigar até a última vela, e a Mesa propõe que, por uma pergunta, fiquem do mesmo lado. A luz morre e volta azul. Uma vela para cada pessoa, uma chama só, e a pergunta da Casa: *quem entra na frente?* Sempre há um cartucho cheio e um vazio, então sempre há uma resposta certa.

| | O que acontece | A conta |
| --- | --- | --- |
| **Acertaram** | o cheio volta na Casa e apaga a chama. As velas dos dois lados acendem: hoje ninguém fica no escuro | na conta de quem perdeu, por cima de PAGA A CONTA, cai o carimbo **POR CONTA DA CASA** |
| **Erraram** | a Casa fica com as velas | na conta de quem perdeu, ao lado do carimbo, **+ 10%** |

- Nada muda no placar, nas tachas, na sequência nem no fiado. A dívida combinada continua: a Casa paga a conta, não a louça.
- As regras vêm nos papéis de sempre, na ordem de sempre, e continuam por ensinar quando a carta da Casa chegar.
- Do último tiro até a conta, com a pergunta no meio: uns 45 segundos, uma vez na vida.

Código: `lib/stage/flow_treat.dart`, `lib/stage/scenes_treat.dart`, `Match(treat: true)`, `Ledger.treat`, `Director.treated`. Entrada de ensaio: `demo-classic+treat~end`.

## 2. Amanhece

Só quando uma dupla apaga a última chama do **fundo**, no porão ou na folha do dia. São nove segundos, sem nada para tocar, e depois o sol fica: a conta só desce com um toque em qualquer lugar da mesa, ou oito segundos depois de ser dia (`Director.sunny`).

| Segundo | O que se vê | O que se ouve |
| --- | --- | --- |
| 0,0 | a última chama azul apaga, e todas as velas junto. Tudo escuro | `dawn_hush`: um fôlego que vem de baixo, e silêncio |
| 1,0 | o couro se abre sobre a escada. Lá no fundo acende uma chama pequena, **dourada** | `well_open` |
| 1,6 a 5,0 | ela sobe os oito degraus, cada vez mais depressa. Em cada um fica uma vela dourada | `dawn_climb`: oito notas, em 1,60 2,30 2,92 3,46 3,92 4,32 4,66 4,94 |
| 5,4 | salta do poço e estoura sobre a mesa. Por um instante só há luz, dourada, com um raio para cada degrau, e ela sai das pontas antes de sair do meio. O couro se fecha embaixo dela | `dawn_burst` |
| 5,4 a 8,4 | a lâmpada apaga com um estalo do cordão. Pela persiana entra o sol: listras de luz atravessam a mesa e sobem devagar pela madeira, com pó dentro | persiana, asas, os primeiros passarinhos |
| 8,4 | as velas, pálidas no sol, viram fumaça uma a uma. A Mesa fala | `dawn_bed`, em laço: passarinhos, a rua longe, um ônibus |

- **A luz é a prova.** Listras de sol com sombra de verdade nos cartuchos, no latão do anel e nas tachas do couro: um passe a mais do mesmo render da mesa. Quem viu os dois finais tem de saber na hora qual é o do fundo.
- Até a próxima partida começar (`Ledger.morning`), o bar da tela de título também está de manhã.
- `Stage.dawn`, de 0 a 1, é quanto do dia já entrou. Volta a 0 quando a mesa é limpa.
- **Entre a última chama e a primeira dourada, nenhum quadro é mais claro que o anterior.** A manhã é desenhada uma vez nesse escuro, para não custar um quadro na hora do sol, e com `Stage.unseen` ela não acende nada. As imagens dela já estão na mesa desde que a dupla chega ao fundo.

Código: `lib/stage/scenes_dawn.dart` (`dawnBreaks`). Entrada de ensaio: `demo-house+step8+dawn~end`.

## 3. A descida do dia

Uma folhinha de parede, dessas de arrancar, pendurada ao lado da escada. **Uma folha por dia para cada dupla. A escada é a mesma para todo mundo**: as mesmas perguntas, as mesmas cargas e os mesmos itens em qualquer aparelho, naquele dia.

### Regras

- Começa sempre na porta e vai descendo, com **as mesmas velas**, três para cada pessoa.
- Cada degrau tem **uma fileira só**, curta: três chamas, e quatro no fundo (`dayFlames`). Apagou, o couro abre, a chama desce um degrau, e a regra de lá passa a valer com as de cima.
- Valem as regras impressas nos cartões do porão, ao pé da letra: na mesa magra vem um item a menos, no fundo as duas pessoas ficam com duas velas e os itens voltam. Aqui eles são poucos, porque quem desce a escada é quem se lê: um para cada pessoa na porta, um na piscada, nenhum da mesa magra à gula, um no fundo.
- Cada degrau traz a sua carga. O que sobrou na bandeja desce junto.
- A gaveta da Casa é a mais cheia do começo ao fim, dois cheios em cada três. No porão, só a segunda fileira é assim.
- Todo degrau começa com uma pergunta comum. Do espelho em diante, a que mostra a cada pessoa o próprio cartucho é a segunda, a quarta, e assim por diante.
- Acaba quando alguém fica no escuro, ou no fundo, vencido, e aí amanhece.
- FALAMOS vale como sempre.
- A folha é arrancada quando a dupla senta (`Ledger.tear`), e o que ela já desceu fica escrito a cada degrau. Fechar o jogo no meio não devolve o dia.
- A folhinha aparece com a carta da Casa, na primeira noite (`Ledger.daily`). Não pede que ninguém tenha vencido: ela começa na porta, e cada degrau traz o cartão que o explica. Descer por ela não abre degrau nenhum do porão, nem conta como partida ganha ou perdida contra a Casa.
- Depois da folha do dia, a revanche é uma partida comum da Casa, no degrau da dupla. Quem parou no meio da folha desce até ele com o cartão que diz a regra; quem viu o sol volta direto para a noite.

### A mesma sorte

`Day.dice(o quê, degrau, número)` dá uma sorte própria para cada carga, cada pergunta e os itens de cada degrau.

- **Nada do que a dupla faz muda o que vem.** A terceira pergunta do espelho é a mesma para todo mundo, por mais cargas que cada dupla tenha gastado até lá. A pergunta que a Casa recolhe, porque alguém soltou cedo, volta com uma sorte só dela e não empurra as seguintes.
- **Nem a cadeira.** Tudo vem para quem começou e para a outra pessoa, nessa ordem: não importa quem senta onde, nem quem venceu o saque.
- **Os itens** têm uma ordem do dia, por pessoa e por degrau: vem o primeiro que tiver lugar na bandeja. O Colete entra para todo mundo, porque quem tem a folhinha já abriu a carta dele.
- **Com as disputas na sorte**, é o dia que diz para quem a arma aponta em cada pergunta.
- **Folhas provadas.** O dia escolhe uma de 372 folhas (`Day.leaf`, `lib/game/leaves.dart`), e cada uma foi jogada pelo simulador antes de impressa: em todas quem acerta tudo vê o sol, e em nenhuma quem não se olha passa do quarto degrau. Sorteada, uma folha não serve: em seis de cada dez, nem quem acerta tudo chega ao fim. As contas estão no `BALANCO.md`, *A descida do dia*.
- **De um ano para o outro.** As 372 duram um ano e uma semana, e depois voltam na mesma ordem. A mesma data nunca repete a folha do ano anterior: cai a que estava na parede uma semana antes, ou seis dias antes, se no meio houve um 29 de fevereiro. A folha de 10 de janeiro de 2027 volta em 17 de janeiro de 2028.
- **Em qualquer aparelho e no navegador.** A conta é do jogo (`Dice`), e não do `Random` da linguagem, que não promete dar o mesmo nos dois nem na versão seguinte. O dia é a data do aparelho, onde ele estiver: o fuso e a hora de verão só mudam a que horas a folha troca, à meia-noite de cada lugar.
- **Nenhuma versão muda um dia sem querer.** Os valores estão escritos em `test/game/day_test.dart`, e mudar uma regra da Casa pede folhas novas: o `BALANCO.md` diz como, em *Como medir de novo*.

### Onde aparece

- **Tela de título**: enquanto a folha de hoje não foi arrancada pela última dupla, a folhinha aparece atrás da placa JOGAR, sozinha ou ao lado da carta que espera. Tocar nela leva direto à escada.
- **Antes da carta da Casa**, para quem já respondeu à pergunta dela: a folhinha já está no título, com o dia de hoje e o lacre das cartas (`TitleScreen.leafIn`). A Mesa diz que é uma folha por dia (`Fala.aberturaLacre`), um toque leva ao cartaz da Casa, que conta quantas partidas faltam, e as contas das outras mesas dizem o mesmo numa tira ao lado da carta (`LeafTag.wait`). É assim que a primeira noite acaba sabendo que há uma segunda.
- **Escada** (tela das cadeiras da Casa): a folha do dia pendurada na boca do poço. Tocar escolhe a descida do dia; tocar num degrau volta ao porão. Já arrancada, mostra até onde a dupla foi e que amanhã tem outra. A luz só começa a cair depois que o papel se solta. Quem nunca sentou contra a Casa encontra as regras no tapete em vez da escada, a não ser que venha com a folha na mão.
- **Conta de uma partida comum da Casa**: enquanto a folha de hoje está inteira para a dupla, uma tira da folhinha sai de baixo da conta, com o dia, e diz que há uma hoje e outra amanhã (`LeafTag`). Um toque leva até a escada com ela escolhida.
- **Conta da folha**: até que degrau, oito chamas em fila, sintonia, quantos dias seguidos, e **Contar para alguém**, que abre o compartilhar do aparelho com um texto curto e o endereço do jogo.
- **Caderneta**: na página de cada dupla, a folhinha: um dia, uma chama, na altura do degrau. Dourada quando amanheceu. O que ela empurrou para fora da página (placar por modo, saque mais rápido, melhor sequência, a conta contra a Casa) fica no verso: um canto levantado, com uma seta, diz que há outro lado, e um toque vira. Vira a folhinha, ou a página inteira onde a folhinha é pequena demais para os números (`Overleaf`, `CalendarCard`).

Código: `lib/game/day.dart`, `Match(day:)`, `Match.mark`, `Page.days`, `Ledger.torn`. Entradas de ensaio: `seats-house+day`, `play-house+day`, `demo-house+day24~60`.

## 4. Quem faz o quê

| Área | Arquivos |
| --- | --- |
| Regras, saldo, Caderneta | `lib/game/**`, `test/game/**`, `tool/sim/**`, `docs/BALANCO.md` |
| Arte | `tool/blender/**`, `assets/img/**` |
| Luz e cena | `shaders/**`, `lib/stage/scenes_dawn.dart`, `lib/stage/stage.dart`, `lib/stage/stage_painter.dart`, `lib/stage/backdrop.dart`, `lib/stage/assets.dart`, `lib/stage/lens.dart` |
| Telas | `lib/ui/**`, `test/ui/**`, `lib/stage/hud.dart` |
| Som | `tool/audio/**`, `assets/audio/**`, `lib/audio/**` |
| Texto | `lib/content/**`, `test/content/**`, `docs/ROTEIRO.md` |
| Costura, fluxo na mesa, provas, publicação | coordenação: `lib/app/**`, `lib/stage/director.dart`, `lib/stage/flow_*.dart`, `lib/stage/game_screen.dart`, `lib/stage/prebake.dart`, `lib/stage/scenes_treat.dart`, `test/stage/**`, `android/**` |

## 5. Pronto quando

- Todo par que joga com as disputas na mão responde uma pergunta da Casa antes da terceira partida, e quem abre a carta dela depois ainda aprende tudo de novo.
- Antes da primeira batida dessa pergunta, quem nunca viu a Casa já leu que quem continua leva o próprio cartucho.
- Quem joga uma noite só, e nela só duas partidas, guarda o celular sabendo que vai haver uma folha por dia, e quantas partidas faltam para a primeira.
- O final do fundo não se confunde com nenhum outro, nem visto de longe, nem ouvido de costas.
- Dois aparelhos no mesmo dia dão as mesmas perguntas, as mesmas cargas e os mesmos itens.
- Uma dupla atenta, que acerta 85%, chega na metade dos dias ao quarto ou quinto degrau, e vê o sol em cerca de um dia em cada dez.
- Quase nenhuma folha dura mais de dez minutos: só as que descem até o sol, com uma dupla que pensa muito.
- Nada do que se lê passa das medidas de sempre (`ROTEIRO.md`), e tudo se lê dos dois lados.
