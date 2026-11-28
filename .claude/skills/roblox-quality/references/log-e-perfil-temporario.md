# Log do Studio e perfil temporário

Texto original, baseado em D-040 e D-046 (`docs/decisoes.md`) e em `docs/problemas-e-aprendizados.md` (P-018). Confirme APIs em create.roblox.com/docs.

## Ler o log: LogService, não `get_console_output`
`get_console_output` não é confiável para este fluxo; use `LogService:GetLogHistory()` via `execute_luau`:
```lua
local LogService = game:GetService("LogService")
local lines = {}
for _, entry in LogService:GetLogHistory() do
	-- entry.message, entry.messageType (Enum.MessageType), entry.timestamp
	if entry.messageType == Enum.MessageType.MessageError or entry.messageType == Enum.MessageType.MessageWarning then
		table.insert(lines, entry.message)
	end
end
return table.concat(lines, "\n")
```
- O histórico é do contexto onde o `execute_luau` roda (edição, servidor ou cliente do Play): confirme em qual está (`get_studio_state`) antes de ler.
- Filtre erros e avisos; busque por `[DataService]`, `Mock`, `FreshProfile`, `infinite yield`, `attempt to` e nomes dos serviços do jogo.
- O log só prova o que foi impresso: ausência de erro não prova que o visual ou o fluxo estão certos.
- Inicie/pare o Play pelas ferramentas do Studio; após mudar scripts, pare e comece de novo (módulos ficam em cache na sessão).

## Perfil temporário `FreshProfile` (D-040, D-046)
Testa a experiência de jogador novo sem tocar em perfil real.
1. Em modo Edit, defina o atributo `FreshProfile = true` (booleano exato) no `Workspace`. Não salve o lugar com ele.
2. Inicie o Play: o `DataService` usa `ProfileStore.Mock` (só memória; não lê nem grava DataStore). A decisão é de `Logic/ProfileSource.UseMock(isStudio, atributo)`.
3. Confirme no log que o Mock foi usado.
4. Ao terminar, remova o atributo (modo Edit). Fora do Studio o atributo é ignorado com aviso: servidor real nunca usa Mock.
- Nunca apague perfis de DataStore para simular jogador novo.
- Para testar migração de perfil antigo, use os testes de `PlayerMigrations`, não perfis reais.
