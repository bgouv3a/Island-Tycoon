# Áudio: achar, verificar, registrar

Adaptado de SyphoDev Roblox Skills (roblox-sfx: só verificação e uso; github.com/SyphoDev-yt/roblox-ai-skills, canal SyphoDev) e de zriptic/roclicks-skills (roblox-game-score, MIT, Copyright (c) zriptic; ver CREDITS.md). Reescrito; o pipeline de scripts deles foi descartado. Fatos de plataforma: create.roblox.com/docs.

## Fato central
Áudio gratuito do Creator Store toca por asset id em lugar não publicado, sem upload e sem cota de Open Cloud. Mas o jogo publicado só toca o que a experiência tem permissão de usar: som sem permissão toca em silêncio, sem erro. Sempre confirme no jogo.

## Uma listagem é uma afirmação; `Sound.TimeLength` é uma medição
A duração da listagem pode estar errada (um som de 0,5 s listado como 0). Nunca decida por ela.

## Verificação (fazer antes de registrar)
Use `execute_luau` em duas chamadas (o `Sound` não resolve o comprimento no mesmo quadro em que recebe o `SoundId`; e `execute_luau` perde a saída se o script esperar):
1. Criar os `Sound` (em `SoundService`) com os ids candidatos; retornar logo.
2. Depois de um instante, ler `IsLoaded` e `TimeLength` de cada um e retornar texto. Se algum vier `IsLoaded = false`, rode a leitura mais uma vez antes de acreditar; só a segunda falha é real (id removido, não permitido).
Três portões, nesta ordem: `IsLoaded == true`; `TimeLength > 0`; dentro da faixa do papel. Limpe os `Sound` de teste ao final.

## Faixas por papel (sugestão)
| Papel | Duração | Volume típico |
|---|---|---|
| Coleta / impacto curto | 0,2 a 1,5 s | 0,5 a 0,7 |
| Construção / confirmação | 0,3 a 2 s | 0,6 a 0,7 |
| Clique / UI | 0,05 a 0,4 s | 0,3 a 0,5 |
| Recusa | 0,1 a 0,6 s | 0,3 |
| Estágio / conquista | 1 a 4 s | 0,6 |
| Máquina (loop) | 2 s ou mais, com emenda limpa | 0,15 a 0,3 |
| Ambiente / música | 30 s ou mais, em loop | 0,1 a 0,25 |
O audível só se confirma ouvindo: peça ao dono para ouvir e diga "não ouvido" se não houve teste.

## Registro
`Shared/Config/Audio`: `Nome = { Id = "rbxassetid://...", Volume = n }` + comentário com o nome do som e a fonte. Tocar via `Effects.Sound(config, at?)` (3D com `at`, 2D sem). Atualize `docs/skills-e-ferramentas.md` com a origem (ProSoundEffects, gratuito). Não use áudio de autoria desconhecida ou protegido.

## Para não cansar
- Variar `PlaybackSpeed` em 0,95 a 1,05 em sons repetidos; limitar a um som por tipo a cada ~0,1 s.
- Coleta em sequência: um som por golpe, mas o som de ganho de lote só uma vez.
- Máquinas: som só perto (`RollOffMaxDistance` ~ 60 a 90), parado quando a máquina para.
- Sem som em recusa repetida do mesmo botão; nada alto sem ação do jogador.

## Música (se houver)
Instrumental, baixa, em loop com emenda limpa e fade de 1 a 2 s por `Tween` de `Volume` (nunca parar e começar a frio). Música e efeitos em `SoundGroup` separados para um controle de volume futuro; configuração do jogador seria dado persistido (schema + migração). Música é de apresentação: toca no cliente; o servidor só diz o que aconteceu. Carregar faixa nova exige aprovação do dono (quota de upload/moderação quando for própria).
