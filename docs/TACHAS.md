# As tachas

Cada apelido que a Mesa dá pela primeira vez neste aparelho vira uma tacha de latão na coronha da arma. A arma que gira no meio da mesa conta, assim, tudo o que já aconteceu em volta dela.

## O que acontece

1. **Na conta final**, um apelido que ninguém tinha ganhado aqui vem com a tacha ao lado.
2. **Na partida seguinte**, antes do primeiro cartucho, a Mesa prega as tachas novas: uma martelada para cada uma, menos de meio segundo por tacha. Na primeira vez, as placas explicam. Depois, é a Mesa que comenta.
3. **Durante a partida**, as tachas ficam na arma, pegam a luz das velas e do tiro e rolam com ela na mira.
4. **Na Caderneta**, o botão com um sol de tachas abre a coronha de perto. O dedo leva uma chama sobre a madeira, e a etiqueta diz o apelido, a razão, quem ganhou e em que dia.

São 87 apelidos: 28 de toda noite, 28 de vez em quando, 21 de uma vez na vida e 10 de uma mesa que vem com as cartas. A tela conta quantos faltam de cada tipo, mas não diz quais.

## Qual apelido sai

Várias razões cabem na mesma partida. `escolheApelido` decide nesta ordem:

1. O que só acontece uma vez na vida, mesmo repetido.
2. O primeiro, na ordem de `fim.dart`, que nunca saiu neste aparelho.
3. Se todos já saíram, o melhor deles.

Os dois lados nunca recebem o mesmo, a não ser quando jogam juntos. Visita também prega tacha, mas não deixa o nome.

## Os lugares

São 87 pontos fixos, preenchidos sempre na mesma ordem, para que o desenho cresça à vista de todos:

| Tachas | O que fecha |
| --- | --- |
| 16 | o sol em volta da medalha |
| 27 | a estrela |
| 36 | o losango |
| 82 | a beirada: a borda e as fileiras |
| 86 | os quatro degraus do porão |
| 87 | o meio do sol: a coronha inteira |

Quando um desenho fecha, a Mesa tem uma frase só para ele.

## Ritmo

`tool/sim/nicknames.dart` põe 40 duplas para jogar 300 partidas cada, em todas as mesas:

| Partidas | Tachas, em média |
| --- | --- |
| 5 | 10 |
| 10 | 19 |
| 22 | 37 |
| 50 | 56 |
| 100 | 68 |
| 300 | 75 |

Entre as partidas 23 e 100, quando já não há carta para abrir, sai uma tacha nova a cada 3 partidas, e a maior espera é de 6 em nove de cada dez duplas.

Dois apelidos nunca saem com robôs: **Devagar com o Andor**, porque robô não pensa por 45 segundos, e **Língua Solta**, porque robô não fala quando a lei manda calar.

## Onde está no código

- `lib/content/apelidos.dart`: a coleção, a raridade e a escolha.
- `lib/game/ledger.dart`: `Tack`, `nail`, `driven` e `drove`, salvos com a Caderneta.
- `lib/stage/tacks.dart`: os lugares, em pixels de `gun.webp`, e como a lateral da coronha some quando a arma rola.
- `lib/stage/stock_view.dart` e `shaders/stock.frag`: a coronha de perto.
- `tool/blender/tacks.py` e `tool/blender/stock.py`: a tacha e a madeira de perto.

Para ver sem jogar: `play-classic+tacks12` começa com 12 tachas, as duas últimas por pregar, e `ledger+tacks40` abre a Caderneta de quem já tem 40.
