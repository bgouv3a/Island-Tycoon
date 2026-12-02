--!strict
--[[
	Migrações dos dados do jogador, por versão de destino. Lógica pura (testável sem o Roblox).
	O DataService registra esta tabela em MIGRATIONS e a aplica sobre uma cópia dos dados.

	- v2: adiciona o saldo de recursos (Resources). Dados antigos recebem um saldo vazio.
	- v3: adiciona as construções (Buildings). Dados antigos recebem nenhuma construção.
	- v4: adiciona o estoque das construções produtivas (Storage). Dados antigos recebem estoque vazio.
	- v5: adiciona níveis de melhoria (Levels), expansões (Expansions), estatísticas (Stats) e
	  objetivos concluídos (Objective). Quem já construiu algo já coletou madeira: a estatística
	  WoodCollected começa no alvo do primeiro objetivo, para não pedir de novo o que já foi feito.
	- v6: adiciona o estoque de entrada das máquinas que processam (Inputs), os pedidos comerciais
	  (Orders, preenchidos pelo MarketService na primeira carga) e o estágio da ilha (Stage = 1).
	- v7: adiciona os barcos comprados (Boats). Dados antigos recebem nenhum barco.
	- v8 (Gameplay 2.0): adiciona as reconstruções (Projects). Quem já construiu algo já tinha o píer
	  e o mercado improvisado (pier); quem tinha a Enseada Leste ou o antigo estágio 2 já tinha também
	  caminhos, jardim e mercado (trail, garden, market). O antigo estágio 2 vira o novo estágio 3.
	  Objective volta a 0: a lista mudou e o servidor recalcula em silêncio (sem recompensas).
]]

-- Alvo do primeiro objetivo (Config/Economy.Objectives[1]); repetido aqui para a migração não
-- depender da configuração atual, que pode mudar depois.
local V5_WOOD_COLLECTED_FOR_BUILDERS = 6

local SchemaMigrator = require(script.Parent.SchemaMigrator)

export type Migration = SchemaMigrator.Migration

local MIGRATIONS: { [number]: Migration } = {
	[2] = function(data: { [string]: any })
		if type(data.Resources) ~= "table" then
			data.Resources = {}
		end
	end,
	[3] = function(data: { [string]: any })
		if type(data.Buildings) ~= "table" then
			data.Buildings = {}
		end
	end,
	[4] = function(data: { [string]: any })
		if type(data.Storage) ~= "table" then
			data.Storage = {}
		end
	end,
	[5] = function(data: { [string]: any })
		for _, field in { "Levels", "Expansions", "Stats" } do
			if type(data[field]) ~= "table" then
				data[field] = {}
			end
		end
		if type(data.Objective) ~= "number" then
			data.Objective = 0
		end
		local built = type(data.Buildings) == "table" and next(data.Buildings) ~= nil
		local collected = data.Stats.WoodCollected
		if built and (type(collected) ~= "number" or collected < V5_WOOD_COLLECTED_FOR_BUILDERS) then
			data.Stats.WoodCollected = V5_WOOD_COLLECTED_FOR_BUILDERS
		end
	end,
	[6] = function(data: { [string]: any })
		for _, field in { "Inputs", "Orders" } do
			if type(data[field]) ~= "table" then
				data[field] = {}
			end
		end
		if type(data.Stage) ~= "number" then
			data.Stage = 1
		end
	end,
	[7] = function(data: { [string]: any })
		if type(data.Boats) ~= "table" then
			data.Boats = {}
		end
	end,
	[8] = function(data: { [string]: any })
		if type(data.Projects) ~= "table" then
			data.Projects = {}
		end
		local built = type(data.Buildings) == "table" and next(data.Buildings) ~= nil
		local expanded = type(data.Expansions) == "table" and data.Expansions.E1 == true
		local oldStage = if type(data.Stage) == "number" then data.Stage else 1
		if built or expanded or oldStage >= 2 then
			data.Projects.pier = true
		end
		if expanded or oldStage >= 2 then
			data.Projects.trail = true
			data.Projects.garden = true
			data.Projects.market = true
		end
		if oldStage >= 2 then
			data.Stage = 3
		end
		data.Objective = 0
	end,
}

return MIGRATIONS
