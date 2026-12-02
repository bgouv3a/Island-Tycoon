--!strict
--[[
	ProjectService: reconstruções da ilha do próprio jogador (Gameplay 2.0: píer, caminhos, jardim,
	mercado do porto).

	O cliente só pede "reconstruir o projeto X" junto ao ponto dele. Dono, estágio, alcance, custo e
	conclusão são decididos por Logic/Projects numa única mutação: nada é pago duas vezes. Depois,
	o IslandService refaz o visual da ilha (a mudança aparece para todos).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Economy = require(Shared.Config.Economy)
local Projects = require(Shared.Logic.Projects)
local Validate = require(Shared.Logic.Validate)
local DataService = require(script.Parent.DataService)
local IslandService = require(script.Parent.IslandService)
local NetService = require(script.Parent.NetService)

local CATALOG: Projects.Catalog = Economy.Projects :: any

local ProjectService = {}

local initialized = false
local resultRemote: RemoteEvent? = nil

local function distanceTo(player: Player, part: BasePart?): number
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if part == nil or root == nil or not root:IsA("BasePart") then
		return math.huge
	end
	return ((root :: BasePart).Position - part.Position).Magnitude
end

local function handleProject(player: Player, projectId: string)
	local slot = IslandService.GetSlot(player)
	local config = Gameplay.Projects[projectId]
	local point = if slot ~= nil then IslandService.GetProjectPoint(slot, projectId) else nil
	local request: Projects.Request = {
		OwnerSlot = slot,
		TargetSlot = slot or -1, -- o projeto é sempre da ilha do próprio jogador
		ProjectId = projectId,
		Distance = distanceTo(player, point),
		Reach = if config ~= nil then config.ReachStuds else 0,
	}
	local result: string = "NotLoaded"
	local saved = DataService.Mutate(player, function(data)
		result = Projects.Apply(data :: any, request, CATALOG)
	end)
	if not saved then
		result = "NotLoaded"
	end
	if result == "Ok" then
		IslandService.SendSnapshot(player)
		IslandService.RefreshProgress(player)
	end
	local remote = resultRemote
	if remote ~= nil then
		remote:FireClient(player, projectId, result)
	end
end

function ProjectService.Init()
	assert(not initialized, "ProjectService.Init chamado mais de uma vez")
	initialized = true
	for projectId in CATALOG do
		assert(Gameplay.Projects[projectId] ~= nil, `Projeto sem posição em Config/Gameplay: {projectId}`)
	end

	resultRemote = NetService.CreateOutgoing("ProjectResult")
	NetService.Register("BuildProject", function(projectId: any): boolean
		return Validate.IsString(projectId, 32)
	end, handleProject, {
		Capacity = Gameplay.Remotes.ProjectCapacity,
		RefillPerSecond = Gameplay.Remotes.ProjectRefillPerSecond,
	})
end

return ProjectService
