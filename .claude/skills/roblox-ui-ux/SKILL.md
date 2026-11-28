---
name: roblox-ui-ux
description: Use ao criar ou revisar qualquer interface do Island Tycoon (HUD, painéis, botões, prompts, toasts), para reaproveitar os componentes existentes e garantir layout responsivo, legível e jogável em PC, celular e console.
---
# UI e UX do Island Tycoon

Complementa `roblox-dev:roblox-ui` (escala, tween, CanvasGroup: leia lá o genérico). Aqui ficam só as regras do projeto. Arte e paleta: `island-art-direction`.

## Antes de criar, reutilize (`src/client/UI`)
- `Theme`: `Corner`, `Stroke`, `Padding`, `Label` (TextScaled + limites), `Button` (sombra, hover/press), `Pop`, `Shake`, `Scale`. Cores só de `Shared/Art/Palette` (`UiPanel`, `UiText`, `UiAccentDark`...). Nunca RGB solto.
- `Components`: `Text`, `IconBadge`, `ResourceChip`, `ChipRow`, `ProgressBar`, `Tabs`, `ScrollList`, `Card`.
- `Panel.Create{Name,Title,Width,Height,CloseDistance,OnClosed}`: painel inferior com X, Esc/ButtonB e fechamento ao se afastar. `Toast.Show`, `Popup`, `Format` (números/tempo), `World` (UI no mundo).
- Precisa de algo novo e genérico? Acrescente em `Components`/`Theme`; não crie um segundo estilo dentro de um controller.

## Regras fixas
1. **Escala:** tamanhos em Scale com `UISizeConstraint` (máx. e mín.); o `Panel` usa Offset + `UIScale "Fit"` para caber em tela pequena. Texto: `TextScaled` + `UITextSizeConstraint` (via `Theme.Label`). Alvo de toque >= 44 px efetivos.
2. **Área segura:** `ScreenGui.ScreenInsets = CoreUISafeInsets`. Preserve o chat nativo (canto superior esquerdo), o botão de menu e os controles de toque (polegar embaixo à esquerda, pulo embaixo à direita): HUD fixo no topo centro/direita, painéis embaixo ao centro.
3. **Profundidade** (ver `references/profundidade-e-entrada.md`): HUD base < painéis < popups < toasts (`DisplayOrder` 20). Um painel por vez; abrir um fecha o outro.
4. **Um prompt por objeto.** Recolher/abastecer/melhorar vão para painel contextual aberto pelo único prompt (D-052). Prompts usam o estilo único do `PromptController`.
5. **Painel aberto = prompts desligados:** `PanelState.Set(chave, true/false)` ao abrir/fechar (inclui pilotar o barco). Nunca mexa em `ProximityPromptService.Enabled` direto.
6. **Feedback de toda ação:** sucesso = `Theme.Pop` + som + (se ganhou recurso) toast curto; recusa do servidor = `Theme.Shake` + motivo curto em pt-BR. Botão desabilitado explica o porquê (falta X de Y).
7. **Modo de entrada, não dispositivo:** reaja a `InputModeController` (toque/teclado/gamepad). Dica de tecla muda com o modo; no toque a própria pílula/botão é o alvo; no gamepad todo botão é alcançável por seleção.
8. **Texto:** `TitleFont` (Fredoka) em títulos e botões, `BodyFont` em corpo; frases curtas, verbo no imperativo, números com `Format`. Não encolha texto para caber: alargue a caixa ou encurte a frase.
9. **UI só mostra:** nada decide economia. Estado vem de `ClientState`; o cliente envia intenção.
10. Heartbeat por controller só se necessário; desconecte ao fechar (o `Panel` já faz).

## Referências
- `references/profundidade-e-entrada.md`: pilha de profundidade, zonas da tela, tabela PC/celular/console. Leia ao criar painel ou HUD novo.
- `references/revisao-ui.md`: checklist de revisão de UI e tamanhos de referência (640x360 a 1920x1080). Leia ao revisar. Layout só se valida olhando: se não foi visto, escreva "não visto" (ver `roblox-quality`).
