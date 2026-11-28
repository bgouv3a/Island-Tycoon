--!strict
--[[
	RegionService: regiões compartilhadas do arquipélago (Ilha comercial e Ilha selvagem).

	- Monta as regiões uma vez no início do servidor (World/Regions).
	- Veios de cobre da Ilha selvagem são nós compartilhados do IslandService: a coleta usa o
	  mesmo pedido (CollectResource) e as mesmas validações, com recuperação por jogador.
	- Quadro de pedidos da Ilha comercial: o MarketService aceita entregas perto dele
	  (GetCommerceBoard). As regras dos pedidos continuam no MarketService.
	- Marcos de exploração (Logic/Exploration): um relógio único lê a posição dos personagens a
	  cada segundo e registra chegada às regiões e volta para casa, com no máximo uma mutação por
	  jogador e só quando há marco novo.
	- Nada nas regiões pertence a um jogador: não há o que limpar por jogador além das tabelas
	  de recuperação dos nós (limpas pelo IslandService).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Exploration = require(Shared.Logic.Exploration)
local DataService = require(script.Parent.DataService)
local IslandService = require(script.Parent.IslandService)
local Regions = require(script.Parent.Parent.World.Regions)

local REGIONS = Gameplay.Regions

local RegionService = {}

local initialized = false
local commerceBoard: BasePart? = nil

local function horizontalDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Verdadeiro se a posição está dentro da região (pela distância horizontal ao centro).
function RegionService.IsIn(kind: string, position: Vector3): boolean
	local region = (REGIONS :: any)[kind]
	return region ~= nil and horizontalDistance(position, region.Center) <= region.Radius + 8
end

-- Quadro de pedidos da Ilha comercial (mede o alcance das entregas feitas lá).
function RegionService.GetCommerceBoard(): BasePart?
	return commerceBoard
end

local function checkPlayer(player: Player)
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local position = (root :: BasePart).Position
	local slot = IslandService.GetSlot(player)
	local origin = if slot ~= nil then IslandService.GetOrigin(slot) else nil
	local where: Exploration.Position = {
		InCommerce = RegionService.IsIn("Commerce", position),
		InWild = RegionService.IsIn("Wild", position),
		AtHome = origin ~= nil and horizontalDistance(position, origin) <= REGIONS.HomeRadius,
	}
	local marks = DataService.Read(player, function(data)
		return Exploration.NewMarks(data, where)
	end)
	if marks ~= nil and #marks > 0 then
		DataService.Mutate(player, function(data)
			Exploration.Apply(data, marks)
		end)
	end
end

local function runVisitClock()
	while true do
		task.wait(REGIONS.VisitTickSeconds)
		for _, player in Players:GetPlayers() do
			if DataService.IsLoaded(player) then
				local ok, err = pcall(checkPlayer, player)
				if not ok then
					warn(`[RegionService] Falha ao verificar a posição do jogador {player.UserId}: {tostring(err)}`)
				end
			end
		end
	end
end

function RegionService.Init()
	assert(not initialized, "RegionService.Init chamado mais de uma vez")
	initialized = true

	local folder = Instance.new("Folder")
	folder.Name = "Regions"

	local commerce = Instance.new("Model")
	commerce.Name = "IlhaComercial"
	local _, board = Regions.Build("Commerce", REGIONS.Commerce.Center, REGIONS.Commerce.Radius, commerce)
	if board ~= nil then
		board:SetAttribute("CommerceBoard", true)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "OrdersPrompt"
		prompt.ObjectText = "Quadro de pedidos"
		prompt.ActionText = "Ver pedidos"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = board
		commerceBoard = board
	end
	commerce.Parent = folder

	local wild = Instance.new("Model")
	wild.Name = "IlhaSelvagem"
	local center = REGIONS.Wild.Center
	Regions.Build("Wild", center, REGIONS.Wild.Radius, wild)
	local groundCenter = Vector3.new(center.X, center.Y, center.Z)
	for index, offset in Regions.COPPER_SPOTS do
		IslandService.CreateSharedNode("Copper", `WC{index}`, groundCenter, offset, wild, 9000 + index)
	end
	wild.Parent = folder

	folder.Parent = Workspace
	task.spawn(runVisitClock)
end

return RegionService
