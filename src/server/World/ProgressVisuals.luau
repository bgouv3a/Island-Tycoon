--!strict
--[[
	Visual da ilha que muda com o progresso do dono (Gameplay 2.0): píer quebrado → reconstruído,
	mercado improvisado → mercado do porto, caminhos e jardim. Só visual + pontos de interação; as
	regras ficam no ProjectService/Logic/Projects.

	Contrato com o IslandService:
	- Apply(slot, origin, parent, state) reconstrói a pasta "Progresso" da ilha a partir do estado
	  (Projects, Stage) e devolve o balcão do mercado (ou nil, se o mercado ainda não existe) e os
	  pontos de reconstrução disponíveis (ProjectId → peça com o prompt "ProjectPrompt").
	- Clear(slot) volta a ilha ao estado abandonado (quando o dono sai).
	Modelos da biblioteca (NatureLibrary) com reserva nos modelos gerados por código.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Economy = require(Shared.Config.Economy)
local Projects = require(Shared.Logic.Projects)
local Models = require(Shared.Art.Models)
local Palette = require(Shared.Art.Palette)
local NatureLibrary = require(script.Parent.NatureLibrary)
local Environment = require(script.Parent.Environment)

local ProgressVisuals = {}

export type State = { Projects: { [string]: boolean }, Stage: number }
export type Result = { Market: BasePart?, ProjectPoints: { [string]: BasePart } }

local PIER_START = Vector2.new(0, 48) -- relativo ao centro; o píer avança para +Z
local PIER_MODULES = 4 -- módulos de ~6 studs
local PROJECTS: Projects.Catalog = Economy.Projects :: any

local folders: { [number]: Folder } = {}

local function ground(origin: Vector3, offset: Vector2, yaw: number?): CFrame
	local x, z = origin.X + offset.X, origin.Z + offset.Y
	local y = Environment.GroundY(x, z, origin.Y)
	return CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0)
end

-- Píer reconstruído: módulos da biblioteca em sequência; reserva: Models.Dock.
local function buildPier(origin: Vector3, parent: Instance)
	local first = NatureLibrary.Spawn("pier_modulo", CFrame.new())
	if first == nil then
		local base = CFrame.new(origin.X + PIER_START.X, origin.Y - 0.1, origin.Z + PIER_START.Y) * CFrame.Angles(0, math.pi, 0)
		Models.Dock(base, PIER_MODULES * 6).Parent = parent
		return
	end
	first:Destroy()
	for index = 0, PIER_MODULES - 1 do
		local z = origin.Z + PIER_START.Y + 3 + index * 6
		local module = NatureLibrary.Spawn("pier_modulo", CFrame.new(origin.X + PIER_START.X, origin.Y - 0.6, z))
		if module ~= nil then
			module.Parent = parent
		end
	end
end

-- Píer abandonado: o mesmo píer, gasto e cinzento, com tábuas faltando e tortas, trecho final
-- desmoronado, vigas partidas, estacas tortas e sem lanternas. O primeiro trecho (junto à praia)
-- ainda se aguenta, para o jogador chegar ao ponto de reconstrução.
local function buildBrokenPier(origin: Vector3, parent: Instance): BasePart?
	local length = PIER_MODULES * 6
	local base = CFrame.new(origin.X + PIER_START.X, origin.Y - 0.4, origin.Z + PIER_START.Y) * CFrame.Angles(0, math.pi, 0)
	local dock = Models.Dock(base, length)
	local rng = Random.new(7)
	local weathered = Color3.fromRGB(128, 112, 98)
	local anchor: BasePart? = nil
	local plankIndex = 0
	for _, part in dock:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		part.Color = part.Color:Lerp(weathered, 0.55)
		if part.Name == "Plank" then
			plankIndex += 1
			local keep = plankIndex <= 6 or (plankIndex <= 13 and plankIndex % 2 == 0) -- depois: esparso e, no fim, nada
			if plankIndex == 3 then
				keep = true
			end
			if not keep then
				part:Destroy()
			else
				if plankIndex == 3 then
					anchor = part
				end
				if plankIndex > 4 then
					part.CFrame = part.CFrame
						* CFrame.new(rng:NextNumber(-0.1, 0.1), -rng:NextNumber(0, 0.15), 0)
						* CFrame.Angles(rng:NextNumber(-0.22, 0.22), rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.18, 0.18))
				end
			end
		elseif part.Name == "Stringer" then
			-- Viga partida: só o trecho junto à praia e um pedaço torto mais adiante.
			local side = if part.Position.X > base.Position.X then 1 else -1
			local short = length * 0.6
			part.Size = Vector3.new(0.35, 0.5, short)
			part.CFrame = base * CFrame.new(side * 2.5, -0.1, -short / 2 + 0.6) * CFrame.Angles(0, 0, side * 0.03)
		elseif part.Name == "Pile" then
			part.CFrame = part.CFrame * CFrame.Angles(0, 0, rng:NextNumber(-0.22, 0.22)) -- cilindro: eixo X local, tomba pelo giro Z
		elseif part.Name == "LampPost" or part.Name == "Lantern" then
			part:Destroy()
		end
	end
	-- Tábuas caídas na água e na praia, e um poste quebrado na ponta do trecho que resta.
	local function spot(x: number, z: number): Vector3
		return Vector3.new(origin.X + x, Gameplay.Boat.WaterY + 0.08, origin.Z + z)
	end
	for index, p in { Vector2.new(-3.4, 67), Vector2.new(3.2, 71), Vector2.new(-1, 76), Vector2.new(3.6, 60) } do
		local plank = Instance.new("Part")
		plank.Name = "TabuaCaida"
		plank.Size = Vector3.new(1.1, 0.3, 4.2)
		plank.Material = Enum.Material.SmoothPlastic
		plank.Color = if index % 2 == 0 then Palette.PlankDark:Lerp(weathered, 0.5) else weathered
		plank.Anchored = true
		plank.CanCollide = false
		plank.CanQuery = false
		plank.CanTouch = false
		plank.CastShadow = false
		plank.CFrame = CFrame.new(spot(p.X, p.Y)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
		plank.Parent = dock
	end
	dock.Name = "PierQuebrado"
	dock.Parent = parent
	return anchor
end

local function buildMarket(slot: number, origin: Vector3, developed: boolean, parent: Instance): BasePart?
	local offset = Gameplay.Market.Offset
	local x, z = origin.X + offset.X, origin.Z + offset.Y
	local y = Environment.GroundY(x, z, origin.Y)
	local cframe = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(origin.X, y, z))
	local stall: Model? = nil
	local counter: BasePart? = nil
	if developed then
		stall = NatureLibrary.Spawn("mercado", cframe)
		local found = if stall ~= nil then stall:FindFirstChild("Counter") else nil
		if found ~= nil and found:IsA("BasePart") then
			counter = found
		elseif stall ~= nil then
			stall:Destroy()
			stall = nil
		end
	end
	if stall == nil or counter == nil then
		-- Mercado improvisado (ou reserva do mercado do porto).
		local oldStall, oldCounter = Models.MarketStall(cframe)
		stall, counter = oldStall, oldCounter
	end
	assert(stall ~= nil and counter ~= nil)
	counter:SetAttribute("Market", true)
	counter:SetAttribute("IslandSlot", slot)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SellPrompt"
	prompt.ObjectText = if developed then "Mercado do porto" else "Mercado improvisado"
	prompt.ActionText = "Vender recursos"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Economy.Market.ReachStuds
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	stall.Parent = parent
	return counter
end

local function buildTrail(origin: Vector3, parent: Instance)
	-- Pedras de caminho: chegada → praça → lotes (B2/B3) e píer.
	local routes = {
		{ Vector2.new(0, 34), Vector2.new(0, -1) }, -- chegada -> praça (B1)
		{ Vector2.new(0, 6), Vector2.new(-14, 5) }, -- lote B2
		{ Vector2.new(0, 6), Vector2.new(14, 5) }, -- lote B3
		{ Vector2.new(0, -1), Vector2.new(-13, -14) }, -- lote B4
		{ Vector2.new(0, -1), Vector2.new(13, -14) }, -- lote B5
		{ Vector2.new(0, 34), Vector2.new(0, 46) }, -- píer
	}
	for _, route in routes do
		local from, to = route[1], route[2]
		local steps = math.max(2, math.floor((to - from).Magnitude / 3.2))
		for index = 0, steps do
			local p = from:Lerp(to, index / steps)
			Models.SteppingStone(parent, ground(origin, p + Vector2.new(math.sin(index * 1.7) * 0.5, 0), index * 0.6), 2.6)
		end
	end
end

local function buildGarden(origin: Vector3, parent: Instance)
	local spots = {
		{ "flores_a", Vector2.new(-6, 14) },
		{ "flores_b", Vector2.new(6, 14) },
		{ "arbusto_b", Vector2.new(-9, 19) },
		{ "arbusto_a", Vector2.new(9, 17) },
		{ "flores_a", Vector2.new(-8, -1) },
		{ "flores_b", Vector2.new(8, -1) },
		{ "flores_a", Vector2.new(-7, -14) },
		{ "flores_b", Vector2.new(7, -14) },
	}
	for index, spot in spots do
		local model = NatureLibrary.Spawn(spot[1], ground(origin, spot[2], index), 1)
		if model ~= nil then
			model.Parent = parent
		else
			Models.Flowers(ground(origin, spot[2]), index).Parent = parent
		end
	end
end

-- Ponto de reconstrução: placa pequena + prompt único "Reconstruir".
local function projectPoint(projectId: string, origin: Vector3, parent: Instance, onPart: BasePart?): BasePart
	local definition = PROJECTS[projectId]
	local config = Gameplay.Projects[projectId]
	local part = onPart
	if part == nil then
		local cframe = ground(origin, config.Position, math.pi)
		local sign = NatureLibrary.Spawn("placa_madeira", cframe)
		if sign ~= nil then
			sign.Parent = parent
			part = sign.PrimaryPart or sign:FindFirstChildWhichIsA("BasePart")
		end
		if part == nil then
			local marker = Models.Sign(cframe)
			marker.Parent = parent
			part = marker:FindFirstChildWhichIsA("BasePart", true)
		end
	end
	assert(part ~= nil)
	part:SetAttribute("ProjectId", projectId)
	local parts: { string } = {}
	for _, resourceId in { "Coins", "Wood", "Stone", "Planks" } do
		local amount = definition.Cost[resourceId]
		if amount ~= nil then
			table.insert(parts, `{amount} {Economy.Resources[resourceId].Name}`)
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ProjectPrompt"
	prompt.ObjectText = `{definition.Name}: {table.concat(parts, ", ")}`
	prompt.ActionText = "Reconstruir"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = config.ReachStuds
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("ProjectId", projectId)
	prompt.Parent = part
	return part
end

function ProgressVisuals.Clear(slot: number)
	local folder = folders[slot]
	if folder ~= nil then
		folder:Destroy()
		folders[slot] = nil
	end
end

-- Reconstrói o visual de progresso da ilha. Sem `state` (ilha sem dono): ilha abandonada.
function ProgressVisuals.Apply(slot: number, origin: Vector3, parent: Instance, state: State?): Result
	ProgressVisuals.Clear(slot)
	local folder = Instance.new("Folder")
	folder.Name = "Progresso"
	local result: Result = { Market = nil, ProjectPoints = {} }
	local data: { [string]: any } = { Projects = if state ~= nil then state.Projects else {}, Stage = if state ~= nil then state.Stage else 1 }

	if Projects.IsDone(data, "pier") then
		buildPier(origin, folder)
		result.Market = buildMarket(slot, origin, Projects.IsDone(data, "market"), folder)
	else
		local anchor = buildBrokenPier(origin, folder)
		if state ~= nil and Projects.IsAvailable(data, "pier", PROJECTS) then
			result.ProjectPoints.pier = projectPoint("pier", origin, folder, anchor)
		end
	end
	if Projects.IsDone(data, "trail") then
		buildTrail(origin, folder)
	end
	if Projects.IsDone(data, "garden") then
		buildGarden(origin, folder)
	end
	if state ~= nil then
		for _, projectId in { "trail", "garden", "market" } do
			if Projects.IsAvailable(data, projectId, PROJECTS) then
				result.ProjectPoints[projectId] = projectPoint(projectId, origin, folder, nil)
			end
		end
	end

	folder.Parent = parent
	folders[slot] = folder
	return result
end

return ProgressVisuals
