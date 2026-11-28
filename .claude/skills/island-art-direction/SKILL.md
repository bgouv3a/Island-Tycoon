---
name: island-art-direction
description: Use SEMPRE antes de entregar ou revisar qualquer arte visual do Island Tycoon - guia de direção artística (paleta, silhuetas, proporções, materiais) e fluxo obrigatório com revisão visual pelo dono.
---

# Direção de arte do Island Tycoon

Visual: **low-poly tropical estilizado e aconchegante**, luz quente de fim de tarde, formas orgânicas simples. Fonte única das cores: `src/shared/Art/Palette.luau` (use os nomes reais, não RGB solto).

## Fluxo obrigatório
1. **Referência visual**: imagem/descrição aprovada pelo dono (silhueta, cores, escala).
2. **Protótipo (blockout)**: massas e proporções com peças simples, no Studio.
3. **Implementação**: detalhes, paleta, animação discreta, orçamento de peças.
4. **Revisão VISUAL pelo dono**: capturas de tela (ângulo de jogo, aproximado, celular) enviadas para aprovação.

**Nunca considerar uma entrega visual validada só por medições numéricas quando o resultado não foi visto; o relatório deve dizer "não visto" nesse caso.**

## Papéis de cor (nomes de Palette)
- Base/chão: `Grass`, `GrassDark`, `Sand`, `SandWet`, `SandShallow`, `Rock`, `Dirt`.
- Água: `Water`, `SeaDeep`.
- Residencial (destaque): `Wall`/`Cream` + `Roof`/`Terracotta` + `FlowerPink`/`FlowerYellow`.
- Comercial: `Awning`/`TealDark` + `Gold` + `StonePlaza`.
- Produtivo: `Dirt`/`WorkshopYard` + `Industrial` + `Metal`; Carpintaria `WorkshopWall`; Pedreira `QuarryYard`.
- Natureza: `Leaf`, `LeafLight`, `Fern`, `Moss`, `Trunk`; selvagem: `RuinStone`, `Vine`, `Patina`.
- UI: família `Ui*` (`UiPanel`, `UiAccent`, `UiGood`...).
Regra: cada edifício usa uma cor dominante do seu papel + um acento; neutros não competem com o destaque. Cor nova só se nenhuma existente servir, e registrada em Palette.

## Silhueta e proporção
- Reconhecível em contraluz: casa = telhado de duas águas; loja = toldo; produção = chaminé, roda ou serra.
- Humanoide ~5 studs; porta ~7x4; bancada ~3; telhado alto e beiral 1-2 studs (detalhes em `roblox-modeling`).
- Formas arredondadas e levemente inclinadas; evitar cubos retos e simetria perfeita.

## Materiais
`SmoothPlastic` por padrão (paredes, telhados, formas). `Wood` só em madeira grande vista de perto; `Slate` raramente, em pedras. `Neon` somente luzes, veios e moedas. `Metal` pouco. Sem texturas; a cor faz o trabalho.

## Efeitos e animação
Discretos: giros lentos, flutuação pequena, brilho em itens importantes. Poucos emissores de partículas, sem luzes dinâmicas por objeto, sem balançar troncos. Animação via atributos Spin/Bob no cliente.

## Celular
Legível em tela pequena: contraste entre papéis, nada mais fino que ~0,3 stud, poucos detalhes miúdos, UI sem cobrir o ponto focal.

## Quando ler a referência
- `references/checklist-revisao.md`: ao preparar capturas e relatório de revisão visual.
- Composição de ilha: `roblox-world-design`. Modelagem: `roblox-modeling`.
