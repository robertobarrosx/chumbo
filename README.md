# CHUMBO, duelo de mesa

Um duelo de azar e blefe para duas pessoas no mesmo celular. O aparelho fica deitado entre elas e vira a mesa: cada pessoa senta numa ponta, a escopeta gira no centro e aponta para quem está ali de verdade. As vidas são velas, e são elas que iluminam a mesa. Quem narra é a própria Mesa.

![Abertura com uma carta à espera, a última vela, a Corda, o tiro que decide a partida e a conta](docs/img/mesa.jpg)

**Chegou aqui pela foto da mesa de alguém?** A folha daquele dia é a mesma para todo mundo. Para tentar a de hoje, instalem o jogo e joguem quatro partidas: na quinta, a folhinha se abre.

## Instalar no Android

1. No celular, abra as [Releases](https://github.com/robertobarrosx/chumbo/releases/latest) e baixe o arquivo `.apk`.
2. Abra o arquivo. O Android vai pedir para liberar a instalação por fora da loja: aceite para o navegador que você usou.
3. Deitem o celular entre vocês.

Precisa de Android 7 ou mais novo, em aparelho de 64 bits. Não usa internet, não tem anúncio e só pede permissão para vibrar. Tem armas de fogo e sangue desenhados.

## Modos

| Modo | Em uma linha | Duração |
|---|---|---|
| Duelo | A sorte carrega. Você aponta. | 5 a 10 min |
| Pavio Curto | Demorou, a arma vira para você. | 3 a 6 min |
| Olho no Olho | Rival carrega. Você acredita? | 3 a 5 min |
| Lei da Casa | Cada carga, uma lei nova. | 4 a 8 min |
| Duvido | Quantos cliques você aguenta? | 2 a 4 min |

Na parede há ainda um sexto cartaz, lacrado. Ele se abre depois de quatro partidas, e é o mais fundo de todos. Com ele se abre também uma folhinha de arrancar, dessas de parede: uma prova por dia, a mesma para todo mundo. No fim da folha dá para mandar a alguém uma foto da mesa como ela ficou. E a folhinha pode morar na tela inicial do celular, onde vira sozinha à meia-noite:

<img src="docs/img/folhinha.jpg" width="240" alt="A folhinha na tela inicial de um celular: quinta, 31 de dezembro, ainda por arrancar">

Cada modo tem a sua mesa e a sua música. Quando o próximo cheio pode decidir a partida, a luminária se apaga e sobra a luz das velas.

As mesas, na mesma ordem da tabela:

![As cinco mesas: Duelo, Pavio Curto, Olho no Olho, Lei da Casa e Duvido](docs/img/modos.jpg)

Entre um tiro e outro há nove itens, e outros chegam depois. Três dos primeiros só existem porque há duas pessoas ali:

- **Palitinho.** Cada lado esconde um ou dois dedos na tela. Deu par, quem usou leva um item do outro lado.
- **Corda.** Cabo de guerra no toque. A arma atira em quem perder.
- **Venda.** O outro lado tapa os olhos e você vê os próximos dois cartuchos.

Quem não quiser ou não puder disputar no toque troca tudo por sorteio em Opções, em **Disputas**. Ali também dá para tocar em vez de segurar, para deixar a contagem de cartuchos sempre à vista e para acertar a **Luz da mesa**, se vocês jogam de dia. Essa última também está na pausa.

## Cartas

A mesa tem uma gaveta com sete cartas lacradas. Elas chegam uma de cada vez, conforme vocês jogam, a primeira já no meio da primeira partida, e só abrem com os dois polegares ao mesmo tempo. Cada uma traz um presente que muda o jogo, e as abertas ficam guardadas na Caderneta. No fundo da gaveta há também uma folha em branco e um lápis. Essa parte é com vocês.

Quem só tem uma noite pode ligar **Abrir a gaveta** em Opções e usar todos os presentes na hora. As cartas continuam chegando no tempo delas.

## Tachas

No fim de cada partida, a Mesa dá um apelido a cada pessoa, conforme o que ela fez. Um apelido que ninguém ganhou ainda vira uma tacha de latão, pregada na coronha da arma antes da partida seguinte. São 87. Na Caderneta dá para ver a coronha de perto e passar o dedo em cada tacha para lembrar quem ganhou, quando e por quê.

## Na mesa

Alguns celulares, como os da Xiaomi, capturam a tela com três dedos, e esse gesto pode cortar o toque no meio de uma disputa. Se as placas avisarem que o celular cortou o toque, desligue o gesto nas configurações do aparelho.

Enquanto espera, bata no couro com o dedo. Não muda nada nas regras, mas quem está decidindo sente.

## Rodar pelo código

Use o Flutter 3.50.1 ou mais novo. Em versões antigas o OpenGL guarda a imagem de cabeça para baixo, e o efeito do tiro sairia virado.

```sh
flutter run -d chrome          # no navegador (A e L fazem o papel dos dois polegares)
flutter run --release          # no celular
flutter build apk --release --target-platform android-arm64
```

Atalhos de teste, na barra de endereço do navegador (`/#demo-chaos~40`) ou com `--dart-define=ENTRY=demo-chaos~40` no celular:

- `demo-<modo>`: robôs jogam os dois lados. `~40` pula 40 segundos e `~end` vai direto ao resultado.
- `play-<modo>`: senta direto à mesa. Os modos são `classic`, `quick`, `bluff`, `chaos`, `wager` e `house`.
- `play-classic+rope,sticks,blindfold~10`: os dois lados já começam com esses itens.
- `+luck`, `+tap` e `+count`, depois do modo: disputas por sorteio, tocar em vez de segurar e contagem sempre à vista.
- `+light0` a `+light3`: a posição da Luz da mesa, em qualquer tela.
- `play-house+step4`: o sexto modo numa dificuldade mais alta, de 1 a 8.
- `play-classic+midway`: a primeira partida de um aparelho, com a carta no meio dela. `play-classic+treat`: a segunda, com o que vem depois do último tiro.
- `seats-house+day` e `play-house+day24`: a folha de hoje, e a de 24 de dezembro de 2026. `play-house+step8+dawn`: o último tiro do sexto modo.
- `title+gifts+torn4`: a parede de quem já arrancou a folha de hoje e parou no quarto degrau.
- `play-classic+own`: a partida começa com a carta que duas pessoas escreveram uma para a outra. `ledger+gifts+own6+kept2` mostra a gaveta de quem espera uma e já guardou duas.
- `+tacks12`: a arma já tem 12 tachas, e as duas últimas são pregadas na hora. `ledger+tacks40` mostra a Caderneta de quem tem 40.
- `+letter1` a `+letter7`: a partida começa com essa carta. `+gifts` traz os presentes de todas, `+lawful` põe uma lei em cada carga, `+stakes` pergunta o que a partida vale e `+owned` mostra o jogo com as sete já abertas.
- `modes`, `seats`, `howTo`, `options`, `ledger`: abre cada tela. Aceitam as mesmas marcas, como `ledger+owned`.
- `lab-aim`, `lab-sawed`, `lab-cuffs`, `lab-last`: poses fixas da mesa, para conferir a arte.

`--dart-define=PROBE=true` escreve no log os tempos de quadro a cada dois segundos e a hora de cada quadro lento. Junto com `--profile`, também deixa abrir qualquer atalho sem compilar de novo:

```sh
adb shell am start -S -n com.robertobarros.chumbo/.MainActivity --es route demo-chaos~40
```

## Testar

```sh
flutter test --no-test-assets
```

`test/stage` joga partidas inteiras com robôs em todos os modos e confere, a cada quadro, se a mesa desenhada bate com as regras.

Para ver e filmar o jogo sem abrir o navegador, sirva um build web e use as ferramentas de `tool/qa`:

```sh
flutter build web --release --no-tree-shake-icons
node tool/qa/serve.mjs build/web 8091
PORT=8091 node tool/qa/shot.mjs saida 375x834@2 "titulo=" "duelo=demo-classic~30"
PORT=8091 node tool/qa/play.mjs saida 375x834@2 "" "w 2500; t 500 1625; w 2000; s modos"
```

## Onde fica cada coisa

- `lib/game`: regras puras, sem Flutter, e a caderneta que guarda placares.
- `lib/stage`: a mesa. `director.dart` conduz a partida, `choreography.dart` anima, `stage_painter.dart` desenha, `hud.dart` monta o painel de cada pessoa.
- `lib/ui`: materiais (latão, papel, cera), peças e telas.
- `lib/content`: todos os textos e as falas da Mesa.
- `lib/audio`: sons e vibração.
- `shaders`: a luz da mesa, calculada ao vivo sobre camadas renderizadas no Blender.
- `tool/blender`, `tool/audio`: scripts que geram a arte e os sons.
- `tool/sim`: simulador usado para equilibrar os modos.

Documentos: `docs/MODOS.md` (regras de cada modo), `docs/ITENS_DUO.md` (itens de duas pessoas), `docs/CARTAS.md` (as sete cartas; **conta o segredo delas**), `docs/FOLHINHA.md` (a folhinha e o fim da noite; **conta o segredo do jogo**), `docs/TACHAS.md` (os apelidos e a coronha), `docs/BALANCO.md` (números e medições), `docs/ROTEIRO.md` (voz e textos) e `docs/CONTRATO.md` (coordenadas, luz e imagens).

## Créditos

As regras partem da ideia de Buckshot Roulette: cartuchos cheios e vazios, itens, atirar no rival ou em si. O resto é do jogo: arte, textos, sons, os itens de duas pessoas, as cartas e os outros modos. É um projeto independente, sem ligação com Buckshot Roulette nem com quem o criou.

Fontes: New Rocker e Bitter, sob a SIL Open Font License, e Homemade Apple, sob a Apache License 2.0, com os textos em `assets/fonts`.
