---
name: roblox-vfx-audio
description: Use ao criar ou revisar partículas, tweens, efeitos de máquina/água/recompensa e sons do Island Tycoon, para dar game feel claro e leve no celular, com áudio do Creator Store verificado por asset id.
---
# VFX e áudio do Island Tycoon

Complementa `roblox-dev:roblox-ui` (partículas/juice genérico) e `roblox-dev:roblox-performance`. Cor e estilo: `island-art-direction`. Orçamento de emissores: `roblox-performance`.

## Princípios
- **Legibilidade antes de espetáculo.** Estilo "stylised game": cor saturada da paleta, núcleo claro, efeito do tamanho do objeto. Sem flash de tela cheia.
- **Tudo é cliente e só visual.** O servidor decide; o cliente reage ao resultado confirmado. Nada de efeito antes da confirmação (exceto o `Pop` do botão apertado).
- **Reaproveite o que existe:** `UI/Effects` (`Burst` Chips/Dust/Sparkle, `Sound`, `BuildIn`), `Theme.Pop/Shake`, `Toast`. Novos tipos entram em `Effects`, não em cada controller.
- **Curto e que acaba:** tudo que se repete dura < 1,5 s; `Debris:AddItem` em todo holder; emissor com `Enabled = false` + `:Emit(n)` em vez de `Rate` contínuo, salvo ambiente (água, fumaça de máquina) que fica ligado só perto do jogador.
- Texturas internas (`rbxasset://textures/particles/...`): sem assets externos de partícula sem aprovação.

## Resumo de números (detalhes em `references/vfx.md`)
- Pop de recompensa: sobe ao máximo em < 0,2 s, cai a ~20% em 0,15 s, some em 0,5 a 1,5 s; `Theme.Pop` usa Back/Out 0,35 s.
- `LightEmission` 0,4 a 0,7 (nunca 1): preserva a cor em fundo claro.
- Botão hover/press: 0,12 s Quad Out.
- Limites: poucas dezenas de partículas por burst; poucos emissores contínuos por região (orçamento em `roblox-performance`).

## Áudio (detalhes em `references/audio.md`)
- Sons vêm do Creator Store por asset id (ProSoundEffects, gratuitos), registrados em `Shared/Config/Audio` com `Id` e `Volume`; comentário com o nome do som.
- **Antes de registrar**: `IsLoaded == true`, `TimeLength > 0` e dentro da faixa do papel. Listagem não é medição.
- Volume baixo e variação (leve `PlaybackSpeed` aleatório) para não cansar; sem som em loop de ação repetida; música ambiente baixa e opcional.
- Som de ação confirmada, não de intenção. Som de recusa curto e discreto.

## Referências
- `references/vfx.md`: receitas (pop, coleta, construção, máquina trabalhando, água/esteira, ambiente), tempos e limites. Leia ao criar efeito.
- `references/audio.md`: como achar, verificar e registrar sons; papéis do jogo; música. Leia ao mexer em som.
- Efeito visual só se valida olhando: peça captura/vídeo ao dono e escreva "não visto" se não houver (ver `roblox-quality`).
