---
name: tycoon-game-design
description: Use ao propor ou ajustar mecânicas, custos, recompensas, produção, pedidos, estágios ou progressão do Island Tycoon, para manter o ciclo e o balanceamento do projeto e registrar números provisórios corretamente.
---
# Design de tycoon do Island Tycoon

Fonte de verdade: `docs/GDD.md` (não inventar fora dele; dúvida vira "Perguntas em aberto"), `docs/decisoes.md` (D-034 em diante trazem a economia atual) e `src/shared/Config/Economy.luau`.

## Ciclo central
coletar -> construir -> automatizar -> vender -> melhorar -> expandir -> explorar. Toda mecânica nova precisa se encaixar num elo e alimentar o seguinte; se não alimenta nada, não entra.

## Regras de balanceamento
1. **Início:** a coleta manual rende mais que a automação nível 1 (D-034: ~0,6 madeira/s manual contra 0,2/s da Serraria nv1). O jogador sente ação, não espera.
2. **Automação compensa depois:** cruza a coleta manual por volta do nv3 e a supera no nv5. Isso é o motivo de melhorar.
3. **Custos crescentes** por nível e por estágio; limite por ilha para impedir trocar melhoria por cópias baratas.
4. **Processar vale mais que vender cru** (tábua 5 contra 2 madeira gastas), mas exige abastecer: o ganho tem custo de atenção, não é grátis.
5. **Sem recompensa infinita:** toda recompensa consome recurso real ou é de uso único marcado no perfil (objetivo, estágio). Sem loop que gera mais do que gasta.
6. **Sem pressão diária, sem aleatoriedade paga, sem produção offline** sem aprovação explícita do dono. Pedidos são sequência fixa (D-043), sem sorteio nem prazo.
7. **Um recurso só em `Resources`** (D-035); custos com vários recursos via `Logic/Cost`, tudo ou nada, numa única `DataService.Mutate`.
8. **Clareza:** o jogador deve saber o próximo passo (objetivos, D-037) e o que falta para pagar algo.
9. **Jogo gratuito e sem pay-to-win:** nada de compra que vulnere o ciclo sem aprovação.

## Como propor números
- Todo número em `Config/Economy` (ou `Gameplay` para limites), nunca solto no código. Marque no comentário "provisório".
- Mostre a conta: taxa por segundo, tempo para pagar o próximo item, tempo de sessão estimado por marco. Use `references/balanceamento.md`.
- Mude poucos números por vez; registre antes e depois.
- Valor novo ou alterado = linha nova em `docs/decisoes.md` (D-xxx, data, "Aceita (provisória)", motivo, como medir). Não renumere as existentes.
- Regra pura nova em `Shared/Logic` com teste em `tests/Logic`. Mudança de perfil: schema, migração e teste (ver `roblox-quality`).
- Sempre proponha; o dono aprova o design de progressão. Ajuste fino só após teste com jogadores.

## Referências
- `references/balanceamento.md`: fórmulas, planilha mínima de curva, checklist antes de propor números e modelo de linha para D-xxx. Leia ao propor números ou conteúdo novo.
- `references/pontos-de-atencao.md`: armadilhas de tycoon (inflação, gargalos, sistemas redundantes) e como o projeto as evita. Leia ao propor um sistema novo.
