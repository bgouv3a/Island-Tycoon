# Como medir no Studio

Texto original. Skills `rbx-perf-profiling` e `rbx-scene-analysis` (do Studio) e `roblox-dev:roblox-performance` detalham as ferramentas; aqui só o roteiro do projeto. Confirme nomes e valores em create.roblox.com/docs.

## Roteiro
1. **Contagem de instâncias por região/ilha** (`execute_luau` em modo Edit ou Play): percorra `Workspace` com `GetDescendants()` e conte `BasePart`, `MeshPart`, `ParticleEmitter`, `Light`, `Beam`, `Trail`, `Sound`, por Model de ilha/região. Registre os números na entrega.
2. **MicroProfiler** (Ctrl+F6 no cliente em Play): procure picos > ~16 ms (60 fps) ou > ~33 ms; veja se o custo é `Heartbeat` de script, física, renderização ou rede. Use labels no seu código com `debug.profilebegin/profileend` em laços novos.
3. **Estatísticas do Studio** (Stats, Ctrl+Shift+F3): memória, instâncias, rede (dados enviados/recebidos), tempo de quadro. Compare antes e depois da mudança, com os mesmos passos.
4. **Servidor:** teste com várias ilhas ocupadas (o jogo suporta até 8 por servidor); use o modo de teste com vários jogadores do Studio. Observe o tempo do relógio de produção e quantas `Mutate` por passo.
5. **Dispositivo:** simulador de dispositivo (skill `rbx-device-simulator-lua`) para resolução; desempenho real só em celular. Se não foi medido, diga "não medido".
6. **Log:** leia avisos de "script exhausted" ou "infinite yield" pelo `LogService` (ver `roblox-quality/references/log-e-perfil-temporario.md`).

## O que registrar
`antes -> depois` de: instâncias por região, emissores ativos, memória, picos do MicroProfiler, mutações por passo. Uma linha no changelog basta.

## Sinais de problema no projeto
- Mais de uma `DataService.Mutate` por jogador por passo do relógio.
- `Read` chamado em loop por máquina em vez de uma vez por jogador por passo.
- Heartbeat do cliente continua ativo com o painel fechado.
- Emissor ou Sound criado a cada ciclo sem `Debris`.
