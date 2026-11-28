# Checklists por área

Texto original, baseado nas regras de `CLAUDE.md` e em `docs/decisoes.md`. Genérico de segurança/testes: `roblox-dev:roblox-security`, `roblox-dev:roblox-testing`.

## Regressão de jogabilidade (roteiro de jogador novo, com `FreshProfile`)
- [ ] Spawn na própria ilha; coletar madeira e pedra; recuperação do nó.
- [ ] Construir Serraria; coletar o estoque; abastecer e produzir em Pedreira e Carpintaria (para sem matéria-prima/espaço).
- [ ] Vender no mercado; entregar pedidos (e no quadro da Ilha comercial).
- [ ] Melhorar até o nível máximo; prompt/painel de nível máximo coerente.
- [ ] Expandir (Enseada Leste); sair e voltar: ilha volta ao original quando liberada.
- [ ] Objetivos avançam uma vez só; estágio 2 exige requisitos e paga uma vez.
- [ ] Barco: comprar, chamar, pilotar (teclado, toque, gamepad), recuperar; regiões e cobre.
- [ ] Reentrar com perfil existente: estado, níveis, estoque e objetivos preservados.

## Servidor autoritativo
- [ ] Remote só via `NetService` (rate limit + validador + handler); tipos e limites checados.
- [ ] Cliente envia intenção (id, vaga, número de pedido), nunca valor, preço ou resultado.
- [ ] Servidor revalida alcance, posse, estado e saldo; recusa com motivo.
- [ ] Custo e recompensa na mesma `Mutate`; sem possibilidade de duplicar (repetição de pedido -> `Stale`).
- [ ] Nada que o exploit possa chamar fora de ordem quebra o ciclo (construir sem ponto, vender sem estoque, pular estágio).

## Persistência e migração
- [ ] Só `DataService` usa ProfileStore; leitores usam `Read`/`GetData`, escritas `Mutate`.
- [ ] Campo novo: `Persistence.SchemaVersion` +1, `Logic/PlayerMigrations`, template do `DataService`, tipo em `Types/PlayerData`, teste.
- [ ] Migração não reinicia progresso nem dá recompensa em cascata.
- [ ] Estado volátil (posição do barco, efeitos) não é salvo.

## Desempenho
- [ ] Veja `roblox-performance`: relógio único, `Read` em caminho frequente, Heartbeat desfeito, emissores reaproveitados.

## Experiência do jogador
- [ ] Sabe o que fazer a seguir (objetivo) e o que falta para pagar.
- [ ] Toda ação confirma (efeito + som + texto); toda recusa explica.
- [ ] Texto em pt-BR, curto; sem prompts sobrepostos; painel fecha como esperado.
- [ ] Legível e tocável em celular; gamepad alcança tudo.

## Código
- [ ] `--!strict`; regra pura em `Shared/Logic` com teste; números em `Config`.
- [ ] `stylua --check src tests`, `selene src tests`, testes (TestEZ): resultado real no relatório.
- [ ] Nenhuma dependência nova; nada fora do escopo da tarefa alterado.
- [ ] `docs/` atualizado (changelog sempre; decisões/arquitetura/roadmap se mudou).
