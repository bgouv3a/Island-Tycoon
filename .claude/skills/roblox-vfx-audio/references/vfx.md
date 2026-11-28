# Receitas de VFX

Adaptado de SyphoDev Roblox Skills (roblox-vfx: DESIGN, styles/stylised_game, property-surface; github.com/SyphoDev-yt/roblox-ai-skills, canal SyphoDev) e de zriptic/roclicks-skills (roblox-vfx, MIT, Copyright (c) zriptic; ver CREDITS.md). Reescrito; o pipeline de scripts/Python deles foi descartado.

## Propriedades do ParticleEmitter que importam
- Padrões ruins: `Lifetime` 5-10 s e `Rate` 20: sempre defina. `Speed`, `Size` (NumberSequence terminando em 0), `Transparency` (termina em 1), `Color`, `Acceleration`, `Drag`, `SpreadAngle`.
- `LightEmission` 0,4 a 0,7; `LightInfluence` 0 em efeito que deve manter a cor.
- `Shape`/`ShapeStyle` definem o volume; não há propriedade de tamanho do emissor: o volume é ~1 stud sob um Attachment; para cobrir mais, pai numa Part maior.
- Em personagem, partículas nascem dentro do torso e somem: use tamanho grande ou velocidade.
- `Orientation` FacingCamera (padrão) para brilho; VelocityParallel para fagulhas alongadas.

## Linguagem de tempo (estilo "game")
- Pop de utilidade: pico em < 0,2 s, queda a ~20% em 0,15 s, platô curto, fim em 0,5 a 1,5 s. Repetições se empilham em linha (várias moedas).
- Anéis nascem grandes (~40% do raio final) e assentam rápido (Quint Out, ~0,2 s).
- Telegrafar antes do evento importante (construção pronta, estágio liberado): um breve brilho antes do estouro.
- Sem tremor de câmera nem flash de tela em ação comum. Sem estroboscopia.
- Dissolva, não corte: transparência e tamanho vão a zero ao longo da vida.

## Receitas do projeto
| Evento | Efeito | Observação |
|---|---|---|
| Coleta (árvore/pedra/cobre) | `Burst` Chips na cor do recurso (8 a 12) + som `Collect` | no ponto do nó, não no jogador |
| Construção | `Effects.BuildIn` (peças descem com quique) + `Burst` Dust na base + som `Build` | só cópia local; servidor dono da posição |
| Ganho de recurso | `Theme.Pop` no chip + `Toast` curto | um toast por lote, não um por unidade |
| Melhoria / estágio | `Burst` Sparkle (LightEmission 0,6) sobre a máquina; sobe o nível no painel com Pop | evento raro: pode ser maior, mas < 1,5 s |
| Recusa | `Theme.Shake` + som curto discreto | sem partícula |
| Máquina trabalhando | fumaça/fagulha leve e contínua (Rate 2 a 6/s) só enquanto produz E o jogador está perto; pequeno balanço ou roda girando por Tween em loop | desligar ao se afastar (~60 studs) e quando parada sem matéria-prima |
| Água / esteira | textura rolando por `Tween` de `Offset`/`Texture` em Beam ou parte plana; espuma = Part fina com transparência pulsando devagar | movimento lento (ciclo 3 a 6 s), nunca partículas por onda |
| Ambiente (folhas, pássaros, brilho) | no máximo 1 emissor lento por região, Rate baixo | conta no orçamento de `roblox-performance` |

## Regras de implementação
- Um holder `Part` ancorado, `CanCollide/CanQuery/CanTouch = false`, `Transparency = 1`; `Debris:AddItem(holder, 2)`.
- Tween: crie, `:Play()`, e não guarde: o motor limpa quando o instância some. Em loop, guarde o `Tween` para `:Cancel()` ao desligar.
- Reaproveite emissores de máquina (um por máquina, criado no spawn do modelo; ligar/desligar `Enabled`), não recrie a cada ciclo.
- Valores (contagens, durações, cores) em constantes no topo do módulo; valores de balanço visual podem ir para `Config/Gameplay` se forem compartilhados.
- Efeito de máquina vem do estado do servidor (produzindo/parada) já replicado; não invente estado no cliente.
