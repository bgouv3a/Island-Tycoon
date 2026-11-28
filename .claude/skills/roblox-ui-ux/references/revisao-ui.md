# Revisão de UI

Conceitos de verificação adaptados de SyphoDev Roblox Skills (roblox-ui) e zriptic/roclicks-skills (roblox-ui-maker, MIT, Copyright (c) zriptic; ver CREDITS.md), reescritos. Do roclicks vem a ideia de revisar todos os estados de cada tela, não só o estado feliz.

## Checklist
- [ ] Reutiliza `Theme`/`Components`/`Panel`; nenhuma cor fora de `Palette`.
- [ ] Cabe em 640x360, 896x414, 1024x768 e 1920x1080 sem sair da tela nem cobrir chat/controles.
- [ ] Alvos de toque >= 44 px; texto >= 10 pt após escala; contraste claro sobre `UiPanel`.
- [ ] Hierarquia: um foco por painel (título, informação principal, ação principal em destaque; as demais discretas).
- [ ] Custos mostram o que falta ("faltam 12 madeira"), não só "sem recursos".
- [ ] Todos os estados existem e são claros: vazio, carregando, recusado, sucesso, nível máximo, bloqueado.
- [ ] Abrir/fechar: prompts somem e voltam (`PanelState`); Esc/B/X e afastar fecham.
- [ ] Nenhum Heartbeat nem conexão vaza após fechar.
- [ ] Nenhum texto em inglês voltado ao jogador; números com `Format`.
- [ ] Revisão visual por captura (ver `roblox-quality/references/revisao-visual.md`).

## Como olhar
Celular pequeno 640x360, celular 896x414, tablet 1024x768, PC 1920x1080. Use o simulador de dispositivo do Studio (skill `rbx-device-simulator-lua`) e peça captura ao dono: números de layout não provam legibilidade.

## Armadilhas já vistas
- Prompts sobrepostos no mesmo objeto (resolvido em D-052: um prompt + painel).
- Painel aberto ao se afastar: o `Panel` cuida via `CloseDistance`; não duplique.
- Mensagem de recusa genérica: mapeie o motivo do servidor para texto específico.
