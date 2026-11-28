---
name: roblox-modeling
description: Use ao criar ou revisar modelos 3D do Island Tycoon (peças por código em Shared/Art/Models, MeshParts, pipeline Blender para Roblox, limites de triângulos e colisão).
---

# Modelagem para Roblox (Island Tycoon)

Direção visual, paleta e fluxo de revisão: skill `island-art-direction`. Composição de ilha: `roblox-world-design`.

## Padrão atual: tudo por código
`src/shared/Art/Models.luau` gera árvores, construções e máquinas com `Part`/`WedgePart`/cilindros, cores de `Palette`.
Vantagens: sem upload, versionado no git, poucas peças, ajustes por diff. Prefira isso por padrão.

Regras de peça:
- `Anchored = true`; detalhe pequeno com `CanCollide=false`, `CastShadow=false`.
- Meta por modelo: poucas dezenas de peças (aproximado); reaproveite helpers como `make`.
- `PrimaryPart` = `Base`.

## Contratos de peças nomeadas (não renomear sem mudar o código que as lê)
- `Base`: PrimaryPart e alvo de melhoria/ancoragem do modelo.
- `Input` / `Output`: pontos de entrega e coleta (prompt e indicador); `Output` fica na frente (-Z local).
- Atributo `MinLevel` (número): peça só aparece com nível >= valor (`Models.ApplyLevel`).
- Atributo `BaseCFrame`: CFrame original; o cliente anima a partir dele.
- Atributos `Spin` (rad/s, eixo X local) e `Bob` (studs): animação discreta feita no cliente, sem script por objeto.
Peças animadas devem registrar `BaseCFrame` (use o helper `animate`).

## Quando usar MeshPart personalizado
Só quando a forma não sai bem de blocos/cunhas/cilindros: casco de barco, rocha orgânica, folhagem esculpida, props únicos de silhueta forte.
Custo: upload, moderação, fluxo manual, o Rojo não versiona o asset. Ver `references/blender-pipeline.md`.

## Princípios de forma
Silhueta primeiro (legível em sombra), proporção contra humanoide ~5 studs, formas orgânicas levemente inclinadas (1-2 graus) em vez de caixas retas, telhado com beiral 1-2 studs, janelas com recuo. Detalhes em `references/forma-e-proporcao.md`.

## Quando ler cada referência
- `references/blender-mcp.md`: fluxo REAL desta máquina (Blender headless, cliente MCP, export, pastas assets/, regra "Blender e Studio nunca abertos juntos").
- `references/blender-pipeline.md`: ao exportar do Blender, escolher limites de triângulos, texturas, colisão ou upload.
- `references/forma-e-proporcao.md`: ao modelar construções/props por código (números de parede, beiral, grades, armadilhas).

Créditos: ver `../CREDITS.md`.
