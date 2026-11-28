---
name: roblox-performance
description: Use ao adicionar máquinas, efeitos, regiões, laços de servidor/cliente ou leituras de perfil no Island Tycoon, para respeitar os orçamentos de celular e medir no Studio antes de dizer que está leve.
---
# Desempenho do Island Tycoon

O genérico (vazamento de conexões, alocação por quadro, StreamingEnabled, tráfego de rede) está em `roblox-dev:roblox-performance`: leia lá. Aqui ficam os orçamentos e as regras do projeto. Orçamento de peças/arte por região: `roblox-world-design` e `roblox-modeling`.

## Regras do projeto
1. **Um relógio por sistema, no servidor.** Produção (`TickSeconds = 1`), objetivos e exploração usam um loop único que percorre todos os jogadores; nunca um `while` por máquina ou por jogador (D-039, D-050).
2. **Cópia de perfil custa.** Caminhos frequentes usam `DataService.Read` (sem cópia, sem yield, tabela congelada); `Mutate` só quando muda algo, no máximo uma mutação por jogador por passo. `DataService.OnChanged` já agrupa por quadro: não crie outro agrupador (D-039, D-046).
3. **Um `Heartbeat` por controller no cliente**, desconectado quando o painel fecha; nada de `RenderStepped` sem necessidade. Hoje: Boat, BoatPanel, Destination, Production, WorldGui, Panel (enquanto aberto).
4. **Efeitos reaproveitados e com fim:** `Debris`, emissor por máquina ligado/desligado por proximidade e estado, nunca criado por ciclo.
5. **Replicação enxuta:** o servidor envia estado agregado e eventos (não por quadro); posição do barco e terreno são exceções já aprovadas.
6. **Orçamentos em `Config`.** `docs/ARCHITECTURE.md` prevê orçamento de máquinas ativas por ilha e de instâncias por ilha (máquinas, itens, partículas): os números ainda não existem. Ao propor, fale em termos de `Gameplay`/`Economy` e peça aprovação.

## Orçamentos de partida para celular (PROPOSTOS, a validar no Studio e com o dono)
| Item | Meta |
|---|---|
| Peças visíveis por região/ilha | poucas centenas; detalhes repetidos sem sombra e sem colisão |
| Emissores contínuos ativos perto do jogador | até ~10; burst de ação < 30 partículas |
| Luzes dinâmicas | mínimo; preferir iluminação do `Lighting` |
| Sons simultâneos | até ~8; 3D só com `RollOffMaxDistance` curto |
| Conexões por controller | contadas e desfeitas ao fechar |
Nenhum desses números foi medido neste projeto: trate como hipótese e meça (ver referência).

## Referência
- `references/medicao.md`: como medir no Studio (MicroProfiler, Stats, contagem de instâncias, LogService) e o que registrar. Leia antes de afirmar que algo está leve ou ao investigar lag.
- Desempenho percebido só se confirma jogando num celular real ou no simulador; sem teste, escreva "não medido" (ver `roblox-quality`).
