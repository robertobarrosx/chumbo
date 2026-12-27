# CHUMBO: contrato da mesa

O que a arte, a luz, a interface e as regras combinaram entre si. Quem gera imagem, escreve shader ou põe algo na mesa segue o que está aqui.

**O celular é a mesa.** Fica deitado entre duas pessoas, uma em cada ponta. A escopeta fica na roleta central e gira até apontar para quem está ali de verdade. Clima: quartinho dos fundos de um boteco, velas, latão, couro cor de sangue, madeira gasta. As vidas são velas: perder uma vida apaga uma vela, e a mesa escurece de fato.

**Texto do jogo:** português do Brasil, com acentos, neutro em gênero para quem joga ("você", "rival", nunca "ele", "ela" ou "o jogador").

## Coordenadas

O núcleo da mesa mede 10 x 22,22 unidades. No app são **1000 x 2222 px lógicos**, com origem no canto superior esquerdo e 100 px por unidade. A arte da mesa cobre 14 x 26 unidades: a sobra serve a telas de outras proporções e ao tremor.

A pessoa 0 fica embaixo. A pessoa 1 fica em cima, com tudo o que é dela girado 180 graus. Visto pela pessoa 0:

- Roleta: centro (500, 1111), raio externo 441, couro até cerca de 388.
- **Zona de ação** (cartão do item, espiada): x 40..960, y 1240..1545.
- Bandeja: centro y 1745, 4 colunas x 2 linhas, células de 234 x 180, x 32..968, y 1559..1931.
- **Campo das disputas** (Palitinho e Corda): x 60..940, y 1560..1960.
- Velas: até 6, y 2011, passo 122, centradas em x = 500.
- Placa do nome: x 60..940, y 2080..2215.

`lib/stage/layout.dart` guarda esses números.

## Luz e cor

Tudo é recombinado em espaço linear, por shader. A mesa é `albedo x soma(cor_i x passe_i)`.

- `table_a.jpg`: albedo sRGB, 14 x 26 unidades a 122 px por unidade (1708 x 3172), JPEG 4:4:4.
- `table_l1.jpg` (R = lâmpada, G = preenchimento, B = clarão do tiro) e `table_l2.jpg` (R = velas de baixo, G = velas de cima, B = vermelho). Cada canal vale `sqrt(min(L, Lmax) / Lmax)`, com `L = lum(beleza) / max(lum(albedo), 0,004)`. O `Lmax` de cada passe está em `assets/img/passes.json`.
- Sprites `X.webp`: RGBA com alfa reto, RGB = sRGB(linear x k), sem curva de filme e sem sombra projetada. A luz principal, neutra e quente, vem do **topo da imagem**, porque a lâmpada fica além do objeto para quem o usa. O preenchimento frio e fraco vem de baixo.
- `X_n.webp`, sem perdas: R = normal x, G = normal y, B = rugosidade, alfa 1, bordas dilatadas. Espaço da câmera, x para a direita e y para cima.
- `X_sh.webp`: sombra de contato já desfocada (preto e alfa), a 1/4 da resolução e no mesmo enquadramento.

## Imagens

**Cenário**

- `table_a`, `table_l1`, `table_l2`.
- `gun`, `gun_sawed` e `pump`, com `_n` e `_sh`: quadro de 8,4 x 2,4 unidades a 180 px por unidade, cano para a direita.
- `gun_aim` e `gun_sawed_aim`: folhas 8 x 2, com 16 quadros de 440 x 990 px. O cano aponta para baixo na imagem. O quadro 0 é a arma deitada, idêntica ao sprite `gun` girado; o quadro 15 é a arma em pé, com o cano erguido cerca de 35 graus na direção da câmera e a boca à vista. O app gira a folha no plano, então a luz dela é simétrica em torno do eixo vertical.
- `gun_aim_flash` e `gun_sawed_aim_flash`: um quadro cada.
- `menu_lamp`, `menu_can_near`, `menu_can_far` e `menu_red`: a sala da abertura, uma luz por imagem, com `menu_depth` para a profundidade.
- `logo`.

**Objetos**

- `item_*`: 512 x 512, quadro de 2,3 unidades, câmera inclinada 28 graus para o lado de quem usa. São onze: `magnifier`, `aspirin`, `pliers`, `saw`, `cuffs`, `coin`, `sticks`, `rope`, `blindfold`, `vest` e `watch`.
- `shell_live`, `shell_blank` e as versões `_spent`: vistos de topo, deitados, latão à esquerda, quadro de 1,8 x 0,8 unidade a 200 px por unidade. `shell_*_tumble` é a volta completa em 3D, folha 8 x 2 de 256 px, em laço.
- `coin_spin` e `coin_spin_back`: a moeda no ar. `coin_lead` e `coin_skull`: as duas faces.
- `candle_a`, `candle_b` e `candle_c`: 1,2 x 2,0 unidades a 220 px por unidade, câmera a 38 graus, apagadas. `candle_*_glow` traz só a cera acesa por dentro e soma à luz. `props.json` guarda o ponto do pavio.
- `pill`: o comprimido da Aspirina, que salta do frasco para o pavio.
- `vest_up`, `vest_shot` e `vest_limp`: o colete ao lado das velas, com a chapa amassada e com as correias soltas, os três no mesmo quadro. `vest_shot_glow` traz só a brasa dos furos e soma à luz. `vest_lid`: a chapa de ferro que sai rolando.
- `rope_end_a`, `rope_end_b`, `rope_knot` e `rope_strand`: a corda, que o app dobra e estica.
- `stick` e `stick_burnt`: os palitos. `blind_cloth`: o pano da Venda.
- `card_back`, `card_live` e `card_blank`: 400 x 640, vistas de topo.
- `decal_hole_1..4` (256), `decal_crack_1..2` (1024) e `decal_blood_1..3` (512).

Cheio é o cartucho vermelho; vazio é o cor de osso, com duas faixas. Os dois precisam ser distinguíveis também sem cor.

## Regras

O palco fala com `lib/game/rules.dart` pela classe `Match`: `startRound`, `load`, `shoot`, `blocked`, `use`, `settleSticks`, `take`, `settleRope` e `finishRound`, além dos campos públicos de `Match`, `LoadInfo`, `ShotResult` e `ItemResult`. A API pode crescer; não pode quebrar. O ciclo completo está em `docs/BALANCO.md`.
