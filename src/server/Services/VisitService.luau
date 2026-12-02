--!strict
--[[
	VisitService: visitas simples entre as ilhas do servidor (Gameplay 2.0).

	- VisitIsland(userId): leva o personagem à chegada da ilha de outro jogador presente.
	- ReturnHome(): volta à chegada da própria ilha.
	O servidor valida o destino (jogador presente, com ilha, diferente de si) e um intervalo mínimo.
	Visitar não dá nenhum poder: coleta, construção, produção, venda e reconstrução já são recusadas
	fora da própria ilha pelas regras de cada serviço (dono = ilha do jogador).
	A lista de ilhas é pública (atributo OwnerUserId nos modelos das ilhas).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local IslandService = require(script.Parent.IslandService)
local NetService = require(script.Parent.NetService)

local VisitService = {}

local initialized = false
local resultRemote: RemoteEvent? = nil
local lastTrip: { [Player]: number } = {}

local function notify(player: Player, result: string, userId: number?)
	local remote = resultRemote
	if remote ~= nil and player.Parent ~= nil then
		remote:FireClient(player, result, userId)
	end
end

-- Leva o personagem até a chegada da ilha `slot`, olhando para o centro.
local function travel(player: Player, slot: number): boolean
	local origin = IslandService.GetOrigin(slot)
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	if origin == nil or root == nil or not root:IsA("BasePart") then
		return false
	end
	if humanoid ~= nil and humanoid.Sit then
		humanoid.Sit = false -- sai do barco/assento antes de viajar
	end
	local spawn = origin + Gameplay.Islands.SpawnOffset
	character:PivotTo(CFrame.lookAt(spawn, Vector3.new(origin.X, spawn.Y, origin.Z)))
	return true
end

-- O intervalo conta a partir da última viagem feita (pedidos recusados não o consomem).
local function allowed(player: Player): boolean
	return os.clock() - (lastTrip[player] or -math.huge) >= Gameplay.Visits.CooldownSeconds
end

local function handleVisit(player: Player, userId: number)
	if not allowed(player) then
		notify(player, "Cooldown", userId)
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if target == nil or target == player then
		notify(player, "NotAvailable", userId)
		return
	end
	local slot = IslandService.GetSlot(target)
	if slot == nil then
		notify(player, "NotAvailable", userId)
		return
	end
	local moved = travel(player, slot)
	if moved then
		lastTrip[player] = os.clock()
	end
	notify(player, if moved then "Ok" else "Failed", userId)
end

local function handleHome(player: Player)
	if not allowed(player) then
		notify(player, "Cooldown", nil)
		return
	end
	local slot = IslandService.GetSlot(player)
	local moved = slot ~= nil and travel(player, slot)
	if moved then
		lastTrip[player] = os.clock()
	end
	notify(player, if moved then "Home" else "Failed", nil)
end

function VisitService.Init()
	assert(not initialized, "VisitService.Init chamado mais de uma vez")
	initialized = true

	resultRemote = NetService.CreateOutgoing("VisitResult")
	NetService.Register("VisitIsland", function(userId: any): boolean
		return type(userId) == "number" and userId == userId and userId % 1 == 0 and userId > 0
	end, handleVisit, {
		Capacity = Gameplay.Remotes.VisitCapacity,
		RefillPerSecond = Gameplay.Remotes.VisitRefillPerSecond,
	})
	NetService.Register("ReturnHome", function(): boolean
		return true
	end, handleHome, {
		Capacity = Gameplay.Remotes.VisitCapacity,
		RefillPerSecond = Gameplay.Remotes.VisitRefillPerSecond,
	})
	Players.PlayerRemoving:Connect(function(player: Player)
		lastTrip[player] = nil
	end)
end

return VisitService
