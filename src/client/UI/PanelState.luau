--!strict
--[[
	Controle central de "interface ocupando a tela": enquanto qualquer painel (ou a pilotagem do barco)
	está ativo, os ProximityPrompts do jogo ficam desligados (ProximityPromptService.Enabled = false)
	e voltam ao fechar o último. Cada chave conta uma vez, mesmo que Set(chave, true) se repita.
	Só interface local: nada aqui decide estado de jogo.
]]

local ProximityPromptService = game:GetService("ProximityPromptService")

local PanelState = {}

local active: { [string]: boolean } = {}
local count = 0
local changed = Instance.new("BindableEvent")

-- Marca a chave como aberta/fechada e atualiza os prompts.
function PanelState.Set(key: string, open: boolean)
	if (active[key] == true) == open then
		return
	end
	if open then
		active[key] = true
		count += 1
	else
		active[key] = nil
		count -= 1
	end
	ProximityPromptService.Enabled = count == 0
	changed:Fire(count > 0)
end

function PanelState.AnyOpen(): boolean
	return count > 0
end

function PanelState.OnChanged(callback: (anyOpen: boolean) -> ()): RBXScriptConnection
	return changed.Event:Connect(callback)
end

return PanelState
