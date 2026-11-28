---
name: roblox-world-design
description: Use ao compor ilhas e regiões do Island Tycoon - layout de pontos de interesse, caminhos, transições areia/vegetação/água com Terrain, iluminação e orçamentos para celular.
---

# Design de mundo (ilhas e regiões)

Estética e fluxo de revisão visual: `island-art-direction`. Modelos individuais: `roblox-modeling`.

## Ordem de trabalho
1. Blockout dos pontos de interesse (POIs) e da silhueta da ilha.
2. Bordas de bioma (areia, grama, selva, rocha).
3. Caminhos principais, depois secundários.
4. Esferas de interesse: onde dois círculos de POIs se sobrepõem entra conteúdo menor (poço, banco, flores).
5. Playtest de distância e leitura; só então decoração.

## Regras rápidas
- Todo POI conecta aos outros em triângulos: sempre há mais de uma rota.
- Caminhos largos e claros, com entrada ampla; entrada estreita lê como "não vá por aqui".
- Fuja da grade de 90 graus: curve caminhos, varie yaw de peças repetidas.
- Borda nua do mapa = obra inacabada: vegetação, pedras e flores nas bordas.
- Cada região tem um ponto focal alto (verticalidade) visível de longe.
- Áreas livres: reserve espaço para expansão do jogador e para o fluxo de Input/Output das máquinas; não bloqueie com decoração.
- Distância entre POIs: a pé (16 studs/s), 120-250 studs entre pontos é razoável (aproximado); 640 studs (40 s) é teto, não meta.

## Terrain
- Voxel de 4 studs: preenchimentos sobrepostos brigam e a rocha vence voxels inteiros. A bacia deve TERMINAR onde a água COMEÇA.
- Água é Terrain Water, não peça transparente. Peça de chão sólida por cima esconde a água: faça buraco real.
- Transição: areia úmida (`SandWet`) -> areia (`Sand`) -> grama; água rasa clara -> `SeaDeep`.

## Iluminação
Luz quente de fim de tarde, Atmosphere de densidade baixa (0,10-0,14, Haze 0,2-0,3: valores medidos por terceiros, aproximado), ColorCorrection quase branco. `Lighting.Technology` não é alterável por plugin; confirme à mão. Poucas luzes dinâmicas, só em pontos de destaque.

## Quando ler a referência
- `references/orcamento-e-composicao.md`: ao definir orçamento de instâncias por região, checar celular ou planejar verticalidade/ocultação.

Créditos: `../CREDITS.md`.
