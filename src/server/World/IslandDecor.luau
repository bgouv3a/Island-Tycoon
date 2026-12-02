--!strict
--[[
	Decoração de uma ilha: caminho, vegetação da biblioteca de natureza em agrupamentos, placa e píer.
	Só visual: nada aqui tem regra de jogo. Posições escolhidas para não cobrir árvores,
	pontos de construção nem a chegada do jogador (ver IslandService e Config/Gameplay).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = require(Shared.Art.Models)
local Gameplay = require(Shared.Config.Gameplay)
local Environment = require(script.Parent.Environment)
local NatureLibrary = require(script.Parent.NatureLibrary)

local IslandDecor = {}

-- Posições relativas ao centro da ilha (X, Z). A frente da ilha é +Z.
-- Zonas livres (X, Z relativos ao centro da ilha; raio em studs): nada de decoração dentro delas.
-- Pontos de construção (6,5), nós de coleta (4,5), mercado, placas e chegada.
type Zone = { Pos: Vector2, R: number }
type Rect = { MinX: number, MaxX: number, MinZ: number, MaxZ: number }
local KEEP_CLEAR: { Zone } = {}
for _, site in Gameplay.Build.Sites do
	table.insert(KEEP_CLEAR, { Pos = site, R = 6.5 })
end
-- Nós de coleta (copiados de IslandService: TREE_OFFSETS, ROCK_OFFSETS, EXPANSION_NODES).
for _, node in {
	Vector2.new(-22, -14), Vector2.new(-11, -23), Vector2.new(3, -25), Vector2.new(17, -21),
	Vector2.new(25, -13), Vector2.new(-27, 8), Vector2.new(-3, -19), Vector2.new(29, 6),
	Vector2.new(-31, -6), Vector2.new(51, 4), Vector2.new(73, 2), Vector2.new(60, -18),
	Vector2.new(75, -6),
} do
	table.insert(KEEP_CLEAR, { Pos = node, R = 4.5 })
end
table.insert(KEEP_CLEAR, { Pos = Vector2.new(-8, 29), R = 6 }) -- mercado
table.insert(KEEP_CLEAR, { Pos = Vector2.new(5.5, 21), R = 4 }) -- placa de boas-vindas
table.insert(KEEP_CLEAR, { Pos = Vector2.new(33, -12), R = 6 }) -- placa de expansão
table.insert(KEEP_CLEAR, { Pos = Vector2.new(0, 16), R = 6 }) -- chegada
local KEEP_CLEAR_RECTS: { Rect } = {
	{ MinX = -5.5, MaxX = 5.5, MinZ = 3, MaxZ = 50 }, -- caminho central e píer
	{ MinX = 30, MaxX = 63, MinZ = -10.5, MaxZ = 0.5 }, -- faixa de areia da expansão
}

type Job = {
	Names: { string },
	Count: number,
	Cluster: number, -- itens por agrupamento
	Spread: number, -- raio do agrupamento
	ScaleMin: number,
	ScaleMax: number,
	Spacing: number, -- distância mínima entre itens
	Pad: number, -- folga extra em torno das zonas livres
	GrassOnly: boolean,
	Kind: string, -- tree | rock | small
	Sample: (Random) -> Vector2,
	Accept: ((Vector2) -> boolean)?,
}

local function ring(center: Vector2, rmin: number, rmax: number): (Random) -> Vector2
	return function(rng: Random)
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(rmin, rmax)
		return center + Vector2.new(math.cos(angle), math.sin(angle)) * r
	end
end

local function rectDistance(point: Vector2, rect: Rect): number
	local dx = math.max(rect.MinX - point.X, 0, point.X - rect.MaxX)
	local dz = math.max(rect.MinZ - point.Y, 0, point.Y - rect.MaxZ)
	return math.sqrt(dx * dx + dz * dz)
end

-- Espalha os trabalhos de decoração com agrupamentos naturais e rejeição por zonas livres.
-- Usa a biblioteca de natureza; se o asset não carregou, usa o modelo antigo (Models.*).
-- Devolve a quantidade de objetos criados.
local function populate(parent: Instance, origin: Vector3, rng: Random, seed: number, center: Vector2, maxR: number, jobs: { Job }): number
	local placed: { { Pos: Vector2, R: number } } = {}
	local total = 0
	for jobIndex, job in jobs do
		local made, attempts = 0, 0
		local clusterCenter: Vector2? = nil
		local left = 0
		while made < job.Count and attempts < 500 do
			attempts += 1
			local point: Vector2
			if left <= 0 or clusterCenter == nil then
				clusterCenter = job.Sample(rng)
				left = job.Cluster
				point = clusterCenter :: Vector2
			else
				point = (clusterCenter :: Vector2) + Vector2.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * job.Spread
			end
			left -= 1
			local ok = (point - center).Magnitude <= maxR and (job.Accept == nil or job.Accept(point))
			if ok then
				for _, zone in KEEP_CLEAR do
					if (point - zone.Pos).Magnitude < zone.R + job.Pad then
						ok = false
						break
					end
				end
			end
			if ok then
				for _, rect in KEEP_CLEAR_RECTS do
					if rectDistance(point, rect) < job.Pad + 1 then
						ok = false
						break
					end
				end
			end
			if ok then
				for _, other in placed do
					if (point - other.Pos).Magnitude < job.Spacing + other.R then
						ok = false
						break
					end
				end
			end
			local x, z = origin.X + point.X, origin.Z + point.Y
			local y, material = Environment.GroundInfo(x, z, origin.Y)
			if ok and (y < origin.Y - 1.2 or material == Enum.Material.Water) then
				ok = false
			end
			if ok and job.GrassOnly and material ~= nil and material ~= Enum.Material.LeafyGrass then
				ok = false
			end
			if ok then
				local scale = rng:NextNumber(job.ScaleMin, job.ScaleMax)
				local cf = CFrame.new(x, y - 0.05, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				local name = job.Names[rng:NextInteger(1, #job.Names)]
				local model: Model? = NatureLibrary.Spawn(name, cf, scale)
				if model == nil then
					local itemSeed = seed * 53 + jobIndex * 7 + made
					if job.Kind == "rock" then
						model = Models.Rock(cf, scale, itemSeed)
					elseif job.Kind == "tree" then
						model = nil -- sem reserva: as palmeiras já vêm dos nós de coleta
					elseif string.find(name, "flores", 1, true) then
						model = Models.Flowers(cf, itemSeed)
					elseif string.find(name, "rasteira", 1, true) then
						model = Models.BeachPlant(cf, itemSeed)
					else
						model = Models.Bush(cf, scale, itemSeed)
					end
				end
				if model ~= nil then
					local collide = job.Kind == "rock" and scale >= 1.15
					for _, descendant in model:GetDescendants() do
						if descendant:IsA("BasePart") then
							descendant.CanCollide = collide
							descendant.CanQuery = collide
							descendant.CanTouch = false
							descendant.CastShadow = job.Kind == "tree"
						end
					end
					model.Parent = parent
					table.insert(placed, { Pos = point, R = job.Spacing * 0.5 })
					made += 1
					total += 1
				end
			end
		end
	end
	return total
end

local ORIGIN2 = Vector2.zero
-- Árvores grandes só nas bordas e no fundo, nunca na frente da câmera padrão (lado +Z).
local function backOrSide(point: Vector2): boolean
	return point.Y < 4 or math.abs(point.X) > 22
end
-- Flancos do caminho central: faixas de grama ao lado da areia (z de 13 a 27).
local function pathFlank(rng: Random): Vector2
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	return Vector2.new(side * rng:NextNumber(6.2, 9), rng:NextNumber(13, 27))
end

-- Elevações suaves de grama (ver Environment.ShapeIsland): vegetação sobe nelas.
local BUMPS: { Vector2 } = { Vector2.new(-24, 18), Vector2.new(24, 20), Vector2.new(10, -29) }
local function onBump(rng: Random): Vector2
	return ring(BUMPS[rng:NextInteger(1, #BUMPS)], 0, 5)(rng)
end
-- Bordas das clareiras laterais de terra batida: flores no limite com o gramado.
local RIMS: { Vector2 } = { Vector2.new(-23, -3), Vector2.new(23, -3), Vector2.new(-13, 12), Vector2.new(13, 12) }
local function clearingRim(rng: Random): Vector2
	return ring(RIMS[rng:NextInteger(1, #RIMS)], 7.5, 10)(rng)
end

local MAIN_JOBS: { Job } = {
	{ Names = { "arvore_tropical_a", "arvore_tropical_b" }, Count = 4, Cluster = 3, Spread = 5, ScaleMin = 0.85, ScaleMax = 1.1, Spacing = 6, Pad = 2.5, GrassOnly = true, Kind = "tree", Sample = ring(ORIGIN2, 24, 29), Accept = backOrSide },
	{ Names = { "arvore_tropical_a", "arvore_tropical_b" }, Count = 2, Cluster = 1, Spread = 1, ScaleMin = 0.9, ScaleMax = 1.1, Spacing = 6, Pad = 2, GrassOnly = true, Kind = "tree", Sample = onBump },
	{ Names = { "rocha_a", "rocha_b", "rocha_c" }, Count = 3, Cluster = 2, Spread = 3, ScaleMin = 0.8, ScaleMax = 1.3, Spacing = 3, Pad = 0, GrassOnly = true, Kind = "rock", Sample = ring(ORIGIN2, 22, 30) },
	{ Names = { "arbusto_a", "arbusto_b", "arbusto_c" }, Count = 7, Cluster = 3, Spread = 3, ScaleMin = 0.8, ScaleMax = 1.25, Spacing = 2.4, Pad = 0, GrassOnly = true, Kind = "small", Sample = ring(ORIGIN2, 19, 29) },
	{ Names = { "arbusto_a", "arbusto_b", "arbusto_c" }, Count = 4, Cluster = 2, Spread = 3, ScaleMin = 0.9, ScaleMax = 1.3, Spacing = 2.4, Pad = 0, GrassOnly = true, Kind = "small", Sample = onBump },
	{ Names = { "flores_a", "flores_b" }, Count = 7, Cluster = 4, Spread = 2, ScaleMin = 0.9, ScaleMax = 1.25, Spacing = 1.6, Pad = 0, GrassOnly = true, Kind = "small", Sample = pathFlank },
	{ Names = { "flores_a", "flores_b" }, Count = 4, Cluster = 2, Spread = 1.6, ScaleMin = 0.9, ScaleMax = 1.2, Spacing = 1.6, Pad = 0, GrassOnly = true, Kind = "small", Sample = clearingRim },
	{ Names = { "vegetacao_rasteira_a", "vegetacao_rasteira_b" }, Count = 5, Cluster = 3, Spread = 3, ScaleMin = 0.85, ScaleMax = 1.25, Spacing = 1.8, Pad = 0, GrassOnly = false, Kind = "small", Sample = ring(ORIGIN2, 29, 33) },
}

local EXPANSION_CENTER = Vector2.new(61, -5)
local EXPANSION_JOBS: { Job } = {
	{ Names = { "arvore_tropical_a", "arvore_tropical_b" }, Count = 1, Cluster = 1, Spread = 1, ScaleMin = 0.85, ScaleMax = 1, Spacing = 6, Pad = 1.5, GrassOnly = true, Kind = "tree", Sample = ring(EXPANSION_CENTER, 8, 12) },
	{ Names = { "rocha_a", "rocha_b", "rocha_c" }, Count = 1, Cluster = 1, Spread = 1, ScaleMin = 0.8, ScaleMax = 1.1, Spacing = 3, Pad = 0, GrassOnly = true, Kind = "rock", Sample = ring(EXPANSION_CENTER, 9, 12) },
	{ Names = { "arbusto_a", "arbusto_b", "arbusto_c" }, Count = 3, Cluster = 3, Spread = 2.5, ScaleMin = 0.8, ScaleMax = 1.2, Spacing = 2.4, Pad = 0, GrassOnly = true, Kind = "small", Sample = ring(EXPANSION_CENTER, 8, 12) },
	{ Names = { "flores_a", "flores_b" }, Count = 3, Cluster = 3, Spread = 1.8, ScaleMin = 0.9, ScaleMax = 1.2, Spacing = 1.6, Pad = 0, GrassOnly = true, Kind = "small", Sample = ring(EXPANSION_CENTER, 6, 11) },
	{ Names = { "vegetacao_rasteira_a", "vegetacao_rasteira_b" }, Count = 2, Cluster = 2, Spread = 2, ScaleMin = 0.9, ScaleMax = 1.2, Spacing = 1.8, Pad = 0, GrassOnly = false, Kind = "small", Sample = ring(EXPANSION_CENTER, 12, 14.5) },
}

local PATH_Z = { 6, 9.5, 13, 16.5, 20, 23.5, 27 }
local SIGN_OFFSET = Vector2.new(5.5, 21)
local DOCK_START = Vector2.new(0, 31)
local DOCK_LENGTH = 15

-- Monta a decoração dentro de `model`. Devolve a peça usada como âncora do nome da ilha.
function IslandDecor.Build(model: Model, origin: Vector3, seed: number): BasePart
	local rng = Random.new(seed)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = model

	local function ground(offset: Vector2): CFrame
		local x, z = origin.X + offset.X, origin.Z + offset.Y
		local y = Environment.GroundY(x, z, origin.Y)
		return CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	end

	for index, z in PATH_Z do
		local spot = ground(Vector2.new(rng:NextNumber(-0.6, 0.6), z))
		Models.SteppingStone(decor, spot, rng:NextNumber(2.4, 3) + (if index == 1 then 0.4 else 0))
	end
	populate(decor, origin, Random.new(seed * 977 + 13), seed, ORIGIN2, 33, MAIN_JOBS)

	-- Placa de boas-vindas virada para a chegada (frente da placa para +Z).
	local signX, signZ = origin.X + SIGN_OFFSET.X, origin.Z + SIGN_OFFSET.Y
	local signY = Environment.GroundY(signX, signZ, origin.Y)
	local signBase = CFrame.new(signX, signY, signZ) * CFrame.Angles(0, math.pi, 0)
	Models.Sign(signBase).Parent = decor

	local anchor = Instance.new("Part")
	anchor.Name = "LabelAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = signBase * CFrame.new(0, 5.4, 0)
	anchor.Parent = model

	-- Píer avançando para o mar a partir da praia da frente (+Z).
	local dockBase = CFrame.new(origin.X + DOCK_START.X, origin.Y - 0.1, origin.Z + DOCK_START.Y)
		* CFrame.Angles(0, math.pi, 0)
	Models.Dock(dockBase, DOCK_LENGTH).Parent = decor

	return anchor
end

-- Passadiço da Enseada Leste: trechos de 4 studs de x = 33 a 49 ao longo de z = -5 (faixa de areia
-- de 9 de largura) e plantas de praia nas bordas da faixa, fora do piso do passadiço.
local BOARDWALK_X = { 33, 37, 41, 45, 49 }
local BOARDWALK_Z = -5
local BEACH_PLANTS: { Vector2 } = {
	Vector2.new(35, -8.4),
	Vector2.new(39, -1.7),
	Vector2.new(43, -8.3),
	Vector2.new(46.5, -1.8),
	Vector2.new(48.5, -8.2),
}

-- Monta a decoração de uma área de expansão dentro de `parent`.
function IslandDecor.BuildExpansion(parent: Instance, origin: Vector3, area: string, seed: number)
	if area ~= "E1" then
		return
	end
	local rng = Random.new(seed * 41)
	local function ground(offset: Vector2): CFrame
		local x, z = origin.X + offset.X, origin.Z + offset.Y
		local y = Environment.GroundY(x, z, origin.Y)
		return CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	end
	populate(parent, origin, Random.new(seed * 977 + 29), seed, EXPANSION_CENTER, 15, EXPANSION_JOBS)

	-- Passadiço de madeira e corda sobre a faixa de areia, ligando a ilha à área (centro livre).
	if area == "E1" then
		local segments = #BOARDWALK_X - 1
		for index = 1, segments do
			local x = origin.X + BOARDWALK_X[index]
			local z = origin.Z + BOARDWALK_Z
			local y = Environment.GroundY(x + 2, z, origin.Y)
			local segment = Models.BoardwalkSegment(CFrame.new(x, y, z), index % 2 == 1, index == segments)
			segment.Parent = parent
		end
		for index, spot in BEACH_PLANTS do
			Models.BeachPlant(ground(spot), seed * 29 + index).Parent = parent
		end
	end
end

return IslandDecor
