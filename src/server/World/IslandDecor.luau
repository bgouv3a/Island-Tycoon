--!strict
--[[
	Decoração de uma ilha (Gameplay 2.0: ilha abandonada, mas bonita): poucas rochas e arbustos da
	biblioteca de natureza em pequenos grupos nas bordas e no fundo (meta <= 12 por ilha, <= 10 por
	expansão), placa com o nome da ilha perto da chegada e passadiço da Enseada Leste.
	Só visual: nada aqui tem regra de jogo. Posições fixas, escolhidas a mais de 8 studs dos pontos
	de construção, das palmeiras, da chegada, do píer, do mercado e dos pontos de reconstrução, e
	deixando corredores livres de 8-12 studs (ver Config/Gameplay e IslandService).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = require(Shared.Art.Models)
local Environment = require(script.Parent.Environment)
local NatureLibrary = require(script.Parent.NatureLibrary)

local IslandDecor = {}

type Spot = { Name: string, Pos: Vector2, Scale: number }

-- Posições relativas ao centro da ilha (X, Z). A frente da ilha é +Z.
local MAIN_SPOTS: { Spot } = {
	-- Fundo à esquerda (junto à colina).
	{ Name = "rocha_a", Pos = Vector2.new(-40, -22), Scale = 1.2 },
	{ Name = "rocha_b", Pos = Vector2.new(-37, -26), Scale = 0.9 },
	{ Name = "arbusto_a", Pos = Vector2.new(-38, -19), Scale = 1.1 },
	-- Fundo à direita.
	{ Name = "rocha_c", Pos = Vector2.new(40, -28), Scale = 1.1 },
	{ Name = "arbusto_b", Pos = Vector2.new(37, -33), Scale = 1.0 },
	-- Laterais.
	{ Name = "arbusto_b", Pos = Vector2.new(44, 6), Scale = 1.15 },
	{ Name = "arbusto_c", Pos = Vector2.new(-44, 8), Scale = 1.0 },
	{ Name = "rocha_a", Pos = Vector2.new(-42, 12), Scale = 0.95 },
	-- Fundo central.
	{ Name = "arbusto_c", Pos = Vector2.new(-22, -38), Scale = 1.2 },
	-- Frente, longe do píer.
	{ Name = "rocha_b", Pos = Vector2.new(-32, 34), Scale = 1.0 },
	{ Name = "arbusto_a", Pos = Vector2.new(30, 38), Scale = 1.0 },
}

-- Enseada Leste (E1), relativo ao centro da ilha principal: bosque a oeste, colina ao norte,
-- enseada de pedras a sudeste.
local EXPANSION_SPOTS: { Spot } = {
	{ Name = "arvore_tropical_a", Pos = Vector2.new(67, -14), Scale = 0.95 },
	{ Name = "arvore_tropical_b", Pos = Vector2.new(70, -18), Scale = 0.9 },
	{ Name = "arbusto_a", Pos = Vector2.new(88, -22), Scale = 1.1 },
	{ Name = "arbusto_c", Pos = Vector2.new(88, -28), Scale = 1.0 },
	{ Name = "arbusto_b", Pos = Vector2.new(80, 17), Scale = 1.0 },
	{ Name = "rocha_b", Pos = Vector2.new(108, 12), Scale = 1.2 },
	{ Name = "rocha_a", Pos = Vector2.new(105, 18), Scale = 1.0 },
	{ Name = "rocha_c", Pos = Vector2.new(111, 9), Scale = 0.9 },
}

-- Cria um item da biblioteca (ou o modelo antigo, se o asset não carregou) no chão de `spot`.
local function place(parent: Instance, origin: Vector3, rng: Random, seed: number, index: number, spot: Spot): boolean
	local x, z = origin.X + spot.Pos.X, origin.Z + spot.Pos.Y
	local y, material = Environment.GroundInfo(x, z, origin.Y)
	if y < origin.Y - 1.2 or material == Enum.Material.Water then
		return false -- fora da terra firme: não coloca
	end
	local cf = CFrame.new(x, y - 0.05, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local isRock = string.find(spot.Name, "rocha", 1, true) ~= nil
	local isTree = string.find(spot.Name, "arvore", 1, true) ~= nil
	local model: Model? = NatureLibrary.Spawn(spot.Name, cf, spot.Scale)
	if model == nil then
		local itemSeed = seed * 53 + index
		if isRock then
			model = Models.Rock(cf, spot.Scale, itemSeed)
		elseif not isTree then
			model = Models.Bush(cf, spot.Scale, itemSeed)
		end
	end
	if model == nil then
		return false
	end
	local collide = isRock and spot.Scale >= 1.15
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = collide
			descendant.CanQuery = collide
			descendant.CanTouch = false
			descendant.CastShadow = isTree
		end
	end
	model.Parent = parent
	return true
end

local SIGN_OFFSET = Vector2.new(8, 30)

-- Monta a decoração dentro de `model`. Devolve a peça usada como âncora do nome da ilha.
function IslandDecor.Build(model: Model, origin: Vector3, seed: number): BasePart
	local rng = Random.new(seed * 977 + 13)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = model

	for index, spot in MAIN_SPOTS do
		place(decor, origin, rng, seed, index, spot)
	end

	-- Placa de boas-vindas ao lado da trilha, virada para a chegada (frente da placa para +Z).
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

	-- O píer (quebrado ou reconstruído) é montado por World/ProgressVisuals.
	return anchor
end

-- Passadiço da Enseada Leste: trechos de 4 studs de x = 54 a 66 ao longo de z = -4 (faixa de areia
-- de 12 de largura) e plantas de praia nas bordas da faixa, fora do piso do passadiço.
local BOARDWALK_X = { 54, 58, 62, 66 }
local BOARDWALK_Z = -4
local BEACH_PLANTS: { Vector2 } = {
	Vector2.new(59, -9.4),
	Vector2.new(63, 1.4),
}

-- Monta a decoração de uma área de expansão dentro de `parent`.
function IslandDecor.BuildExpansion(parent: Instance, origin: Vector3, area: string, seed: number)
	if area ~= "E1" then
		return
	end
	local rng = Random.new(seed * 977 + 29)
	for index, spot in EXPANSION_SPOTS do
		place(parent, origin, rng, seed, 100 + index, spot)
	end

	-- Passadiço de madeira e corda sobre a faixa de areia, ligando a ilha à área (centro livre).
	local segments = #BOARDWALK_X - 1
	for index = 1, segments do
		local x = origin.X + BOARDWALK_X[index]
		local z = origin.Z + BOARDWALK_Z
		local y = Environment.GroundY(x + 2, z, origin.Y)
		local segment = Models.BoardwalkSegment(CFrame.new(x, y, z), index % 2 == 1, index == segments)
		segment.Parent = parent
	end
	for index, spot in BEACH_PLANTS do
		local x, z = origin.X + spot.X, origin.Z + spot.Y
		local cf = CFrame.new(x, Environment.GroundY(x, z, origin.Y), z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		Models.BeachPlant(cf, seed * 29 + index).Parent = parent
	end
end

return IslandDecor
