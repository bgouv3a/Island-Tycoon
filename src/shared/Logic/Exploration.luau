--!strict
--[[
	Marcos de exploração do arquipélago (chegar à Ilha comercial, descobrir a Ilha selvagem,
	voltar para casa). Lógica pura, sem serviços do Roblox.

	O servidor mede a posição do personagem; esta lógica decide quais marcos novos foram
	alcançados. Cada marco é uma estatística que vai de 0 a 1 uma única vez.
]]

local Stats = require(script.Parent.Stats)

local Exploration = {}

export type Position = {
	InCommerce: boolean,
	InWild: boolean,
	AtHome: boolean,
}

-- Marcos que este ponto alcança agora e que ainda não estão no perfil.
function Exploration.NewMarks(data: { [string]: any }, position: Position): { string }
	local marks: { string } = {}
	if position.InCommerce and Stats.Get(data, "VisitedCommerce") < 1 then
		table.insert(marks, "VisitedCommerce")
	end
	if position.InWild and Stats.Get(data, "VisitedWild") < 1 then
		table.insert(marks, "VisitedWild")
	end
	-- Só conta voltar para casa depois de ter descoberto a Ilha selvagem.
	if position.AtHome and Stats.Get(data, "VisitedWild") >= 1 and Stats.Get(data, "ReturnedHome") < 1 then
		table.insert(marks, "ReturnedHome")
	end
	return marks
end

-- Registra os marcos (dentro de DataService.Mutate). Marco já registrado não muda.
function Exploration.Apply(data: { [string]: any }, marks: { string })
	for _, mark in marks do
		if Stats.Get(data, mark) < 1 then
			Stats.Add(data, mark, 1)
		end
	end
end

return Exploration
