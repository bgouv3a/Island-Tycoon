--!strict
--[[
	Reconstruções: projetos únicos que transformam a ilha (píer, caminhos, jardim, mercado).
	Lógica pura, sem serviços do Roblox.

	- O perfil guarda os projetos concluídos (Projects: id → true). O visual vem desse estado.
	- Apply verifica e aplica na mesma chamada: custo e conclusão juntos, ou nada muda.
	  Ordem: ilha → dono → projeto → já concluído → estágio → alcance → saldo.
]]

local Cost = require(script.Parent.Cost)

local Projects = {}

export type Definition = { Name: string, Stage: number, Cost: Cost.Cost }
export type Catalog = { [string]: Definition }

export type Request = {
	OwnerSlot: number?,
	TargetSlot: number,
	ProjectId: string,
	Distance: number,
	Reach: number,
}

export type Result = "Ok" | "NoIsland" | "NotOwner" | "UnknownProject" | "AlreadyDone" | "StageLocked" | "OutOfReach" | "Insufficient" | "Invalid"

function Projects.IsDone(data: { [string]: any }, projectId: string): boolean
	local done = data.Projects
	return type(done) == "table" and done[projectId] == true
end

local function stageOf(data: { [string]: any }): number
	local stage = data.Stage
	return if type(stage) == "number" and stage == stage then stage else 1
end

-- Verdadeiro se o projeto pode ser feito agora (estágio alcançado e ainda não concluído).
function Projects.IsAvailable(data: { [string]: any }, projectId: string, catalog: Catalog): boolean
	local definition = catalog[projectId]
	return definition ~= nil and not Projects.IsDone(data, projectId) and stageOf(data) >= definition.Stage
end

function Projects.Apply(data: { [string]: any }, request: Request, catalog: Catalog): Result
	if request.OwnerSlot == nil then
		return "NoIsland"
	end
	if request.OwnerSlot ~= request.TargetSlot then
		return "NotOwner"
	end
	local definition = catalog[request.ProjectId]
	if definition == nil then
		return "UnknownProject"
	end
	if Projects.IsDone(data, request.ProjectId) then
		return "AlreadyDone"
	end
	if stageOf(data) < definition.Stage then
		return "StageLocked"
	end
	if not (request.Distance <= request.Reach) then
		return "OutOfReach"
	end
	if type(data.Resources) ~= "table" then
		return "Invalid"
	end
	if not Cost.Spend(data.Resources, definition.Cost) then
		return "Insufficient"
	end
	if type(data.Projects) ~= "table" then
		data.Projects = {}
	end
	data.Projects[request.ProjectId] = true
	return "Ok"
end

return Projects
