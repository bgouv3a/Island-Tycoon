# Profundidade, zonas da tela e entrada

Adaptado de SyphoDev Roblox Skills (github.com/SyphoDev-yt/roblox-ai-skills, canal SyphoDev; roblox-ui e ui-recipes), reescrito para este projeto. A ideia da pilha de profundidade e das zonas livres para toque vem de lá; nomes e valores abaixo são do Island Tycoon.

## Pilha de profundidade (de baixo para cima)
| Camada | Exemplo | Onde |
|---|---|---|
| Mundo | BillboardGui de prompts, `UI/World` | no mundo |
| HUD fixo | chips de recurso, objetivo, botões de estágio | `ScreenGui` padrão |
| Painel contextual | Mercado, Melhoria, Máquina, Barco | `Panel.Create` (um por vez) |
| Popup/confirmação | `Popup` | acima do painel |
| Toast | `Toast.Show` | `DisplayOrder = 20` (o mais alto; não bloqueia toque) |

Regras: dentro de um `ScreenGui`, `ZIndex` só ordena filhos (fundo 1, ícone 2, texto 3, como no `PromptController`); entre telas use `DisplayOrder`. Toast nunca captura clique (`Active = false`). Se criar uma camada nova, registre aqui o `DisplayOrder` escolhido. Dois painéis abertos juntos é bug.

## Zonas da tela
- Topo esquerdo: chat e menu nativos. Não ocupar.
- Embaixo esquerdo: polegar (mover). Embaixo direito: pulo/ações. Manter livres no celular.
- Topo centro/direita: HUD de recursos e objetivo.
- Embaixo centro: painéis contextuais (`Holder` ancorado em (0.5, 1), 12 px de margem).

## Por modo de entrada
| Modo | Prompt | Painel | Cuidados |
|---|---|---|---|
| Teclado/mouse | pílula com a tecla | clique; Esc fecha | hover em botões (`Theme.Button`) |
| Toque | pílula é o botão (40 px) | botões >= 44 px; X grande | sem hover; sem depender de segurar tecla |
| Gamepad | pílula com A/B/X/Y | ButtonB fecha; foco por seleção | todo controle alcançável; sem cursor |
Detecção: `InputModeController.GetCurrent/OnChanged`. Não use `TouchEnabled` para decidir layout.

## Higiene de layout (conceitos do SyphoDev)
- Irmãos nunca se encostam: espaço mínimo de uns 8 px de referência; sobreposição só quando intencional.
- "Centralizado" exige `AnchorPoint` 0.5 junto com Position 0.5; posição 0.5 sem âncora desloca meio tamanho.
- Frame que só posiciona deve ser transparente; sem caixa opaca em volta de um único controle.
- Espessura de contorno igual em toda a tela (o projeto usa 2 a 3 px).
- Células de grade com `UIAspectRatioConstraint`.
