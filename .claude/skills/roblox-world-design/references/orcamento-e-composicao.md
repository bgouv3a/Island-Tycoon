# Orçamento e composição por região

Adaptado de SyphoDev Roblox Skills (https://github.com/SyphoDev-yt/roblox-ai-skills), canal SyphoDev no YouTube; texto reescrito.

## Orçamento (celular)
- Fonte de verdade dos limites de instâncias: `src/shared/Config` (não invente números aqui).
- Conte por região: Parts, MeshParts, luzes, partículas, Beams/Trails. Registre no relatório de cada entrega.
- Peças repetidas (árvores, pedras, flores): detalhes sem sombra e sem colisão; reaproveite o modelo e varie rotação/escala.
- Ilhas em `Model` agrupados; evite milhares de peças soltas no Workspace (amigável a StreamingEnabled).
- Prefira pouca peça bem proporcionada a muito detalhe (regra do projeto).

## Composição
- Verticalidade traz pontos de vista, referência, ocultação e focos: uma colina, torre ou palmeira alta por região.
- Esferas de interesse transformam "onde coloco o pequeno" em construção.
- Ocultação revela informação aos poucos sem criar buracos de navegação.
- Teste do quadro branco: posições, rotações e curvas irregulares; mapa em incrementos de 90 graus parece blockout.
- Ilha de tycoon/fazenda: a parcela cercada é a unidade de layout; água com borda de pedra, nunca retângulo azul nu; fundo elevado com escada como âncora vertical.

## Números de movimento (aproximado, confirmar nos docs)
- WalkSpeed 16; gravidade padrão 196,2; salto padrão com apex ~6,4 studs segundo SyphoDev.
- Auto-degrau ~2 studs: acima disso é parede; escadas com degraus de até 1,5.
- 40 s a 16 studs/s = 640 studs (teto de desorientação).

## Água (Terrain)
Padrões do motor são de oceano profundo. Para lagoa: transparência mais alta, reflexo e ondas menores (valores medidos por terceiros: transparência ~0,6, reflectância ~0,3, onda ~0,06; aproximado, ajuste a olho).
