---
name: roblox-quality
description: Use ao revisar ou entregar qualquer mudança do Island Tycoon (código, UI, arte, economia), para checar regressão de jogabilidade, servidor autoritativo, persistência, desempenho e experiência do jogador, sem declarar visual como aprovado se ninguém viu.
---
# Qualidade do Island Tycoon

Complementa `roblox-dev:roblox-testing`, `roblox-dev:roblox-security` e `roblox-dev:luau-strict-typing` (leia lá o genérico). Aqui: checklists do projeto. Só aponte problemas concretos; sem auditoria repetitiva.

## Regra de ouro da revisão visual
**Nunca valide visual só por números** (posições, tamanhos, contagens, propriedades). Se a imagem ou o movimento não foi visto, escreva "não visto" e peça captura ao dono. Vale para UI, modelos, terreno, iluminação, VFX e áudio ("não ouvido"). Detalhes em `references/revisao-visual.md`.

## Checklist de regressão (resumo; detalhe em `references/checklists.md`)
1. **Jogabilidade:** coleta, construção, produção, abastecimento, venda, pedidos, melhoria, expansão, estágio, barco, regiões e objetivos continuam funcionando em sequência para jogador novo (`FreshProfile`) e para perfil existente.
2. **Servidor autoritativo:** cada remote novo/alterado tem rate limit, validador e handler via `NetService`; o cliente só envia intenção; alcance, recursos e estado revalidados no servidor; custo e recompensa numa única `Mutate`.
3. **Persistência:** só `DataService` toca o ProfileStore; campo novo = `Persistence.SchemaVersion` +1, migração em `Logic/PlayerMigrations`, template do `DataService` e teste; nada de posição/estado volátil salvo.
4. **Desempenho:** sem loop novo por máquina; `Read` nos caminhos frequentes; conexões desfeitas; orçamento de `roblox-performance`.
5. **Experiência do jogador:** próximo passo claro, feedback em toda ação, motivo da recusa, legibilidade em celular, sem texto em inglês, sem prompts sobrepostos.
6. **Código:** `--!strict` em todo arquivo, regra pura em `Shared/Logic` com teste em `tests/Logic/*.spec.luau`, números em `Config`, `stylua --check src tests` e `selene src tests`.

## Como executar
- Testes e lint: comandos em `CLAUDE.md`. Relate o resultado real (passou/falhou, quantos); se não rodou, diga que não rodou.
- Log do Studio e perfil temporário: `references/log-e-perfil-temporario.md` (use `LogService`, não `get_console_output`; `FreshProfile` para jogador novo sem tocar em perfis reais).
- Relatório de revisão: lista curta de problemas concretos (arquivo, causa, impacto), depois "verificado" e "não verificado". Sem elogios nem listas genéricas.

## Referências
- `references/checklists.md`: checklists detalhados por área. Leia ao revisar uma entrega.
- `references/revisao-visual.md`: fluxo de revisão visual e pedido de captura. Leia ao tocar arte, UI ou VFX.
- `references/log-e-perfil-temporario.md`: ler o log e testar jogador novo. Leia ao testar no Studio.
