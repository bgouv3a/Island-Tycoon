# Forma e proporção em Roblox

Parte adaptada de SyphoDev Roblox Skills (https://github.com/SyphoDev-yt/roblox-ai-skills), canal SyphoDev no YouTube, e de zriptic/roclicks-skills `studify` (MIT; Copyright (c) zriptic). O restante é redação própria.

## Escala em studs
- Humanoide ~5 studs de altura, 3-4 de largura (R15 um pouco mais alto). Dimensione contra uma figura imaginária.
- Porta ~7 de altura e 4 de largura; bancada/balcão ~3; janela com peitoril na altura do umbigo (~3).
- Pé-direito por andar ~10-12 studs. Ferramentas e itens de mão 1-3 studs.
- Degrau acima de ~2 studs não é escalável por andar; escadas com degraus de até 1,5.
- Incrementos úteis: 1, 0,5, 0,25. Massa grande em studs inteiros, detalhe em frações.

## Casas e construções
- Parede ~0,7 stud de espessura.
- Telhado com beiral de 1-2 studs além da parede; telhado alto (45-55 graus) lê como casa, telhado raso lê como galpão.
- Empena virada para a frente: o jogador vê um triângulo, não uma parede lisa.
- Janelas com recuo real; trim (rodapé, quina, beiral, peitoril) onde duas massas se encontram.
- Quebre a caixa: L, avanços, anexos. Nada perfeitamente quadrado: 1-2 graus de inclinação.
- Repetições (telhas, tábuas) com tamanhos/rotações levemente variados para não parecer copiar-colar.
- Encontro com o chão: terreno/plantas na base; o monte pertence ao MAPA, não ao modelo.
- Módulos: grade de 7,5 studs facilita encaixe (aproximado; kit oficial do Roblox).

## Formas
- Esferas achatadas, cunhas e cilindros dão silhueta orgânica; evite só caixas.
- Uniões (Union) servem para forma (arcos, cortes), nunca para desempenho; uma Part simples é o mais barato.
- Profundidade em vez de padrão: relevo físico de 0,1-0,2 em vez de listras pintadas.

## Armadilhas
- TweenService não anima Model inteiro: anime a PrimaryPart soldada ou use CFrameValue + PivotTo. No projeto, animação é feita no cliente por atributos Spin/Bob.
- Mover/escalar peças sem atualizar `BaseCFrame` quebra a animação.
- Balançar o tronco inteiro de uma árvore parece terremoto: balance só a copa.

---
Trecho studify: MIT License, Copyright (c) zriptic. Texto da licença em https://github.com/zriptic/roclicks-skills.
