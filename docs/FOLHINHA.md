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

Só quando uma dupla apaga a última chama do **fundo**, no porão ou na folha do dia. São seis segundos e meio sem nada para tocar. Aí cai na mesa a corda da persiana, e **quem abre a janela são as duas pessoas**. Depois o sol fica: a conta só desce com um toque em qualquer lugar da mesa, ou oito segundos depois de ser dia (`Director.sunny`). Quem toca antes de a Mesa acabar de falar não perde o toque: a conta desce assim que a frase termina (`Core.look`).

| Segundo | O que se vê | O que se ouve |
| --- | --- | --- |
| 0,0 | a última chama azul apaga, e todas as velas junto. Tudo escuro | `dawn_hush`: um fôlego que vem de baixo, e silêncio |
| 1,0 | o couro se abre sobre a escada. Lá no fundo acende uma chama pequena, **dourada** | `well_open` |
| 1,6 a 5,0 | ela sobe os oito degraus, cada vez mais depressa. Em cada um fica uma vela dourada | `dawn_climb`: oito notas, em 1,60 2,30 2,92 3,46 3,92 4,32 4,66 4,94 |
| 5,4 | salta do poço e estoura sobre a mesa. Por um instante só há luz, dourada, com um raio para cada degrau, e ela sai das pontas antes de sair do meio. O couro se fecha embaixo dela | `dawn_burst` |
| 6,0 | a lâmpada apaga com um estalo do cordão. Só pelas frestas da persiana entra algum sol: riscos finos atravessam a mesa, com pó dentro | o estalo, e `dawn_bed` baixinho |
| 6,1 | cai do escuro a corda da persiana, uma ponta na frente de cada pessoa, e em cada ponta uma etiqueta: **PUXEM as duas pontas** | `cord_falls`: duas batidas de madeira |
| até abrir | cada polegar puxa a sua ponta para si. As listras de sol se alargam e correm pela madeira embaixo dos dedos | `slat`, uma palheta por vez, e `cord_creak` enquanto a corda está esticada |
| aberta | a corda sobe atrás das palhetas e as pontas escorregam para fora. Alguma coisa passa voando na janela | `blind_up`, e `dawn_bed` inteiro, em laço: passarinhos, a rua longe, um ônibus |
| 1,0 depois | as velas, pálidas no sol, viram fumaça uma a uma. A Mesa fala | |

- **A corda é de quem está ali.** A persiana abre pela **menor** das duas puxadas (`SunCord`): uma pessoa sozinha estica a ponta dela até o fim e não entra mais sol, e a placa da outra diz que só falta o polegar dela. O que já foi puxado fica: soltar não volta. Quem já estava com o polegar na mesa, ou o estende enquanto ela cai, fica com ela na mão: não precisa soltar e pegar de novo. Sem ninguém na corda por quatro segundos, ou cinco depois que só uma pessoa puxou, ela corre sozinha: quem não quiser tocar em nada vê o mesmo amanhecer. Com "Toque em vez de segurar", um toque na ponta vale a puxada inteira.
- **A luz é a prova.** Listras de sol com sombra de verdade nos cartuchos, no latão do anel e nas tachas do couro: um passe a mais do mesmo render da mesa. Quem viu os dois finais tem de saber na hora qual é o do fundo.
- Até a próxima partida começar (`Ledger.morning`), o bar da tela de título também está de manhã.
- `Stage.dawn`, de 0 a 1, é quanto do dia já entrou. Volta a 0 quando a mesa é limpa.
- **Entre a última chama e a primeira dourada, nenhum quadro é mais claro que o anterior.** A manhã é desenhada uma vez nesse escuro, para não custar um quadro na hora do sol, e com `Stage.unseen` ela não acende nada. As imagens dela já estão na mesa desde que a dupla chega ao fundo.

Código: `lib/stage/scenes_dawn.dart` (`dawnBreaks`, a corda, `dayComes`), `lib/stage/sun_cord.dart`, `lib/ui/hud/cord_tag.dart`. Entradas de ensaio: `play-house+step8+dawn` (as mãos são suas), `demo-house+step8+dawn`, `demo-house+step8+dawn~end`.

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

- **Tela de título**: a folhinha aparece atrás da placa JOGAR, sozinha ou ao lado da carta que espera. Tocar nela leva direto à escada. DESCIDA DO DIA só aparece em cima da frase da Mesa quando a frase é sobre a folhinha. Depois que a última dupla arrancou a folha de hoje, o que está lá é a de amanhã, embaixo do canhoto com as chamas dos degraus vencidos, e na primeira vez que se passa por ele na tira se lê **Amanhã tem outra**, e nas seguintes metade das vezes (`TitleScreen.torn`, `Fala.aberturaAmanha`): a parede nunca fica vazia para quem tem folhinha.
- **Antes da carta da Casa**, para quem já respondeu à pergunta dela: a folhinha já está no título, com o dia de hoje e o lacre das cartas (`TitleScreen.leafIn`). A Mesa diz que é uma folha por dia (`Fala.aberturaLacre`), um toque leva ao cartaz da Casa, que conta quantas partidas faltam, e as contas das outras mesas dizem o mesmo numa tira ao lado da carta (`LeafTag.wait`). É assim que a primeira noite acaba sabendo que há uma segunda.
- **Escada** (tela das cadeiras da Casa): a folha do dia pendurada na boca do poço. Tocar escolhe a descida do dia; tocar num degrau volta ao porão. Já arrancada, mostra até onde a dupla foi e que amanhã tem outra. A luz só começa a cair depois que o papel se solta. Quem nunca sentou contra a Casa encontra as regras no tapete em vez da escada, a não ser que venha com a folha na mão.
- **Conta de uma partida comum da Casa**: enquanto a folha de hoje está inteira para a dupla, uma tira da folhinha sai de baixo da conta, com o dia, e diz que há uma hoje e outra amanhã (`LeafTag`). Um toque leva até a escada com ela escolhida.
- **Conta da folha**: até que degrau, oito chamas em fila, sintonia, quantos dias seguidos, e **Contar para alguém**, que abre o compartilhar do aparelho com uma foto da mesa e um texto curto, com o endereço do jogo. No navegador vai só o texto, para a área de transferência.
- **Caderneta**: na página de cada dupla, a folhinha: um dia, uma chama, na altura do degrau. Dourada quando amanheceu. O que ela empurrou para fora da página (placar por modo, saque mais rápido, melhor sequência, a conta contra a Casa) fica no verso: um canto levantado, com uma seta, diz que há outro lado, e um toque vira. Vira a folhinha, ou a página inteira onde a folhinha é pequena demais para os números (`Overleaf`, `CalendarCard`).

### A foto

O que chega a quem não estava lá: a mesa como ficou depois que a dupla se levantou (`lib/stage/postcard.dart`). A folha arrancada em cima do couro, a arma por cima dela para não voar, e em volta uma chama para cada degrau vencido. O pires em que pararam acabou de apagar: o pavio ainda está em brasa. Com o sol, tudo dourado.

- **Em pé, 1080 por 1350**, para se ler na miniatura de uma conversa: o nome do jogo, o dia e as chamas têm de sobreviver a 300 pixels de largura.
- **Fala quem jogou**: PARAMOS NO DEGRAU 5, VIMOS AMANHECER (`placaDaFoto`). Nome de gente não vai, como no texto.
- Embaixo, o jogo numa frase e o endereço, para quem nunca viu.
- Quem pinta é o mesmo pintor da mesa, com a mesma luz, na hora do toque. Ela não aparece dentro do jogo: só na lista de aplicativos do aparelho, antes de mandar.
- Se a foto falhar, por falta de espaço ou de memória, o texto vai do mesmo jeito.
- Ela é lida em tiras de 135 linhas (`Postcard.dots`). Lida de uma vez, são 5,8 MB, e num Android virtual tudo o que se desenha depois fica quatro vezes mais lento até o jogo fechar.

### Na parede do celular

A mesma folhinha, na tela inicial do Android, para quem quiser. Não chama ninguém, não conta sequência, não pisca: fica pendurada, como a do bar.

- **Vira à meia-noite com o jogo fechado.** Com a folha de hoje arrancada pela última dupla que se sentou, mostra o que mostra na capa: o canhoto com uma chama para cada degrau vencido, por cima da de amanhã.
- **Um toque abre o jogo**, na capa.
- **O jogo só oferece a quem já arrancou uma folha**, e na hora em que essa pessoa procura outra: um toque no canhoto, na boca da escada, diz até onde foram, e a placa pergunta "Quer na tela do celular? Toque de novo.". Quem não tocar de novo não ouve falar disso outra vez. Dois toques seguidos valem por um. Depois do segundo, quem pergunta é o próprio Android.
- Com ela já pendurada, ou onde o aparelho não deixa, a placa diz "Amanhã tem outra." e mais nada.
- Usa o papel e a letra do jogo, e é impressa pelo próprio Android (`Leaf.kt`, que acompanha `lib/ui/leaf.dart`): não acorda o jogo para isso. Gasta um despertador por dia, que não tira o aparelho do sono.
- Cada uma sai na medida do lugar que ganhou, e de novo quando alguém a estica: a letra não borra.

Código: `lib/game/day.dart`, `Match(day:)`, `Match.mark`, `Page.days`, `Ledger.torn`, `android/…/LeafWidget.kt`. Entradas de ensaio: `seats-house+day`, `play-house+day`, `demo-house+day24~60`, `title+gifts+torn4`.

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
