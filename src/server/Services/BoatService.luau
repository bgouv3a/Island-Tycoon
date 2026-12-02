--!strict
--[[
	BoatService: compra, surgimento, recuperação e limpeza dos barcos.

	- Compra (BuyBoat) no fim do píer da própria ilha: estágio, preço e posse são decididos por
	  Logic/Boats numa única mutação. O perfil guarda só que o barco foi comprado.
	- Chamar (CallBoat): cria o barco no píer do dono, ou o traz de volta se já existir (recupera
	  um barco preso ou perdido). Um barco por jogador; tempo mínimo entre chamadas.
	- Física simples: casco único (as outras peças soldadas), com LinearVelocity e AngularVelocity.
	  Parado e sem piloto, o barco fica ancorado na linha da água. Quando o dono senta no leme, o
	  servidor passa a posse da física ao cliente dele, que dirige (BoatController). Só o dono
	  pode ocupar o leme.
	- Vigia a cada 2 s: barco fora do oceano, afundado, alto demais ou rápido demais volta ao píer.
	- Ao sair, o barco do jogador é destruído.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Economy = require(Shared.Config.Economy)
local Boats = require(Shared.Logic.Boats)
local Validate = require(Shared.Logic.Validate)
local Models = require(Shared.Art.Models)
local DataService = require(script.Parent.DataService)
local IslandService = require(script.Parent.IslandService)
local NetService = require(script.Parent.NetService)

local BOAT_ID = "Skiff"
local DEFINITION = Economy.Boats[BOAT_ID]
local CATALOG: Boats.Catalog = Economy.Boats :: any
local CONFIG = Gameplay.Boat
local HULL_FLOAT = 0.9 -- altura do centro do casco acima da linha da água
local WATCH_SECONDS = 2

type BoatState = { Model: Model, Hull: BasePart, Seat: VehicleSeat, Connections: { RBXScriptConnection } }

local BoatService = {}

local initialized = false
local resultRemote: RemoteEvent? = nil
local folder: Folder? = nil
local boats: { [Player]: BoatState } = {}
local lastCall: { [Player]: number } = {}
local lastPosition: { [Player]: Vector3 } = {} -- posição do casco no último ciclo do vigia

-- Ponto de compra no fim do píer e ponto de surgimento na água, da ilha do jogador.
local function dockPoints(slot: number): (Vector3?, CFrame?)
	local origin = IslandService.GetOrigin(slot)
	if origin == nil then
		return nil, nil
	end
	local buy = origin + Vector3.new(0, 1, 68) -- fim do píer (Gameplay 2.0)
	local spawnAt = Vector3.new(origin.X + CONFIG.DockOffset.X, CONFIG.WaterY + HULL_FLOAT, origin.Z + CONFIG.DockOffset.Z)
	-- Proa (frente = -Z do modelo) apontando para o mar aberto (+Z).
	return buy, CFrame.lookAt(spawnAt, spawnAt + Vector3.new(0, 0, 1))
end

local function distanceTo(player: Player, point: Vector3?): number
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if point == nil or root == nil or not root:IsA("BasePart") then
		return math.huge
	end
	return ((root :: BasePart).Position - point).Magnitude
end

local function notify(player: Player, action: string, result: string)
	local remote = resultRemote
	if remote ~= nil and player.Parent ~= nil then
		remote:FireClient(player, action, result)
	end
end

local function destroyBoat(player: Player)
	local state = boats[player]
	boats[player] = nil
	if state == nil then
		return
	end
	for _, connection in state.Connections do
		connection:Disconnect()
	end
	state.Model:Destroy()
end

local function ejectDriver(seat: VehicleSeat)
	local weld = seat:FindFirstChild("SeatWeld")
	if weld ~= nil then
		weld:Destroy()
	end
end

-- Parado e sem piloto: ancorado na linha da água, sem velocidade.
local function park(state: BoatState)
	local hull = state.Hull
	local linear = hull:FindFirstChild("Drive")
	local angular = hull:FindFirstChild("Turn")
	if linear ~= nil and linear:IsA("LinearVelocity") then
		linear.VectorVelocity = Vector3.zero
	end
	if angular ~= nil and angular:IsA("AngularVelocity") then
		angular.AngularVelocity = Vector3.zero
	end
	if not hull.Anchored then
		local position = hull.Position
		local look = hull.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local target = Vector3.new(position.X, CONFIG.WaterY + HULL_FLOAT, position.Z)
		hull.Anchored = true
		hull.CFrame = CFrame.lookAt(target, target + (if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis))
	end
end

local function onOccupantChanged(player: Player, state: BoatState)
	local humanoid = state.Seat.Occupant
	if humanoid == nil then
		park(state)
		return
	end
	local character = humanoid.Parent
	local occupant = if character ~= nil then Players:GetPlayerFromCharacter(character) else nil
	if occupant ~= player then
		ejectDriver(state.Seat) -- só o dono pilota
		return
	end
	state.Hull.Anchored = false
	state.Hull:SetNetworkOwner(player)
end

local function spawnBoat(player: Player, cframe: CFrame)
	destroyBoat(player)
	lastPosition[player] = nil -- o surgimento no píer não conta como salto
	local model = Models.Boat(cframe)
	local hull = model.PrimaryPart
	local seat = model:FindFirstChild("Helm")
	assert(hull ~= nil and seat ~= nil and seat:IsA("VehicleSeat"), "Modelo de barco sem Hull ou Helm")

	-- Casco é a única peça física: as demais são soldadas e sem massa.
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= hull then
			part.Anchored = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hull
			weld.Part1 = part
			weld.Parent = part
		end
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "DriveAttachment"
	attachment.Parent = hull
	local linear = Instance.new("LinearVelocity")
	linear.Name = "Drive"
	linear.Attachment0 = attachment
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.MaxForce = 1e6
	linear.VectorVelocity = Vector3.zero
	linear.Parent = hull
	local angular = Instance.new("AngularVelocity")
	angular.Name = "Turn"
	angular.Attachment0 = attachment
	angular.RelativeTo = Enum.ActuatorRelativeTo.World
	angular.MaxTorque = 1e6
	angular.AngularVelocity = Vector3.zero
	angular.Parent = hull

	model.Name = `Barco_{player.UserId}`
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("MaxSpeed", DEFINITION.MaxSpeed)
	model:SetAttribute("Acceleration", DEFINITION.Acceleration)
	model:SetAttribute("TurnSpeed", DEFINITION.TurnSpeed)
	model:SetAttribute("WaterY", CONFIG.WaterY + HULL_FLOAT)
	hull.Anchored = true
	model.Parent = folder

	local state: BoatState = { Model = model, Hull = hull, Seat = seat :: VehicleSeat, Connections = {} }
	table.insert(state.Connections, (seat :: VehicleSeat):GetPropertyChangedSignal("Occupant"):Connect(function()
		onOccupantChanged(player, state)
	end))
	boats[player] = state
end

local function handleBuy(player: Player, boatId: string)
	local slot = IslandService.GetSlot(player)
	local buyPoint = if slot ~= nil then (dockPoints(slot)) else nil
	local request: Boats.Request = {
		OwnerSlot = slot,
		TargetSlot = slot or -1,
		BoatId = boatId,
		Distance = distanceTo(player, buyPoint),
		Reach = CONFIG.BuyReachStuds,
	}
	local result: string = "NotLoaded"
	local saved = DataService.Mutate(player, function(data)
		result = Boats.Buy(data :: any, request, CATALOG)
	end)
	if not saved then
		result = "NotLoaded"
	end
	if result == "Ok" then
		IslandService.SendSnapshot(player)
		local _, spawnCFrame = dockPoints(slot :: number)
		if spawnCFrame ~= nil then
			spawnBoat(player, spawnCFrame)
		end
	end
	notify(player, "Buy", result)
end

local function handleCall(player: Player)
	local slot = IslandService.GetSlot(player)
	local owns = DataService.Read(player, function(data)
		return Boats.Owns(data, BOAT_ID)
	end)
	if slot == nil or owns == nil then
		notify(player, "Call", "NotLoaded")
		return
	end
	if not owns then
		notify(player, "Call", "NotOwned")
		return
	end
	local now = os.clock()
	if now - (lastCall[player] or -math.huge) < DEFINITION.RecoverCooldownSeconds then
		notify(player, "Call", "Cooldown")
		return
	end
	lastCall[player] = now
	local _, spawnCFrame = dockPoints(slot)
	if spawnCFrame == nil then
		notify(player, "Call", "NotLoaded")
		return
	end
	local state = boats[player]
	if state ~= nil then
		ejectDriver(state.Seat)
	end
	spawnBoat(player, spawnCFrame)
	notify(player, "Call", "Ok")
end

-- Barco fora dos limites, afundado, alto demais ou rápido demais volta ao píer.
local function watch()
	while true do
		task.wait(WATCH_SECONDS)
		for player, state in boats do
			local position = state.Hull.Position
			local speed = state.Hull.AssemblyLinearVelocity.Magnitude
			local outside = position.X < CONFIG.MinCorner.X
				or position.X > CONFIG.MaxCorner.X
				or position.Z < CONFIG.MinCorner.Y
				or position.Z > CONFIG.MaxCorner.Y
			local wrongHeight = position.Y < CONFIG.WaterY - 6 or position.Y > CONFIG.WaterY + 10
			-- O cliente do piloto controla a física: um salto maior que o possível entre dois ciclos
			-- (teletransporte) também devolve o barco ao píer.
			local previous = lastPosition[player]
			local jumped = previous ~= nil and (position - previous).Magnitude > DEFINITION.MaxSpeed * WATCH_SECONDS * 1.6
			lastPosition[player] = position
			if outside or wrongHeight or jumped or speed > DEFINITION.MaxSpeed * 2 then
				lastPosition[player] = nil
				local slot = IslandService.GetSlot(player)
				local spawnCFrame: CFrame? = nil
				if slot ~= nil then
					local _, found = dockPoints(slot)
					spawnCFrame = found
				end
				ejectDriver(state.Seat)
				if spawnCFrame ~= nil then
					spawnBoat(player, spawnCFrame)
					notify(player, "Call", "Recovered")
				else
					destroyBoat(player)
				end
			end
		end
	end
end

local function onLoaded(player: Player)
	local slot = IslandService.GetSlot(player)
	local owns = DataService.Read(player, function(data)
		return Boats.Owns(data, BOAT_ID)
	end)
	if owns and slot ~= nil and player.Parent == Players then
		local _, spawnCFrame = dockPoints(slot)
		if spawnCFrame ~= nil then
			spawnBoat(player, spawnCFrame)
		end
	end
end

function BoatService.Init()
	assert(not initialized, "BoatService.Init chamado mais de uma vez")
	initialized = true
	assert(DEFINITION ~= nil, "Barco sem definição em Config/Economy")

	local boatFolder = Instance.new("Folder")
	boatFolder.Name = "Boats"
	boatFolder.Parent = Workspace
	folder = boatFolder

	-- Ponto do barco no fim do píer de cada ilha: o prompt abre o painel do barco no cliente
	-- (comprar ou chamar); o pedido é BuyBoat/CallBoat.
	for slot = 1, Gameplay.Islands.MaxPerServer do
		local island = IslandService.GetIsland(slot)
		local buyPoint = dockPoints(slot)
		if island ~= nil and buyPoint ~= nil then
			local post = Instance.new("Part")
			post.Name = "BoatDock"
			post.Anchored = true
			post.CanCollide = false
			post.CanQuery = false
			post.CanTouch = false
			post.Transparency = 1
			post.Size = Vector3.new(1, 1, 1)
			post.CFrame = CFrame.new(buyPoint)
			post:SetAttribute("IslandSlot", slot)
			post:SetAttribute("BoatDock", true)
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "BoatPrompt"
			prompt.ObjectText = DEFINITION.Name
			prompt.ActionText = "Barco"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = CONFIG.BuyReachStuds - 2
			prompt.RequiresLineOfSight = false
			prompt.Parent = post
			post.Parent = island
		end
	end

	resultRemote = NetService.CreateOutgoing("BoatResult")
	NetService.Register("BuyBoat", function(boatId: any): boolean
		return Validate.IsString(boatId, 32)
	end, handleBuy, {
		Capacity = Gameplay.Remotes.BoatCapacity,
		RefillPerSecond = Gameplay.Remotes.BoatRefillPerSecond,
	})
	NetService.Register("CallBoat", function(): boolean
		return true
	end, handleCall, {
		Capacity = Gameplay.Remotes.BoatCapacity,
		RefillPerSecond = Gameplay.Remotes.BoatRefillPerSecond,
	})

	DataService.OnLoaded(onLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		destroyBoat(player)
		lastCall[player] = nil
		lastPosition[player] = nil
	end)
	task.spawn(watch)
end

return BoatService
