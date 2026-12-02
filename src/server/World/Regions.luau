--!strict
--[[
	Regiões compartilhadas do arquipélago (Ilha comercial e Ilha selvagem): relevo em Terrain e
	montagem do cenário. Só visual e posições; as regras ficam no RegionService.

	Contrato com o RegionService (não mudar sem ajustar o serviço):
	- Build devolve a peça-âncora do destino (atributo Destination) e, para a Ilha comercial,
	  o quadro de pedidos (BasePart, recebe o prompt OrdersPrompt).
	- COPPER_SPOTS: posições dos veios de cobre (X, Z relativos ao centro da Ilha selvagem).

	Identidade visual:
	- Comercial: porto com píer amplo, praça calçada em pedra clara, armazém, loja, farol e capitania;
	  toldos turquesa/creme, placas douradas, telhados turquesa.
	- Selvagem: samambaias, baobás e acácias de copa larga, pilares e arco de pedra, ruínas com musgo.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = require(Shared.Art.Models)
local Palette = require(Shared.Art.Palette)
local Environment = require(script.Parent.Environment)
local NatureLibrary = require(script.Parent.NatureLibrary)

local Regions = {}

-- Veios de cobre (X, Z relativos ao centro da Ilha selvagem): terreno plano, a pé, longe dos pilares.
Regions.COPPER_SPOTS = {
	Vector2.new(-22, -6),
	Vector2.new(18, -8),
	Vector2.new(-14, 14),
	Vector2.new(14, 20),
	Vector2.new(30, -8),
}

local Make = Models.Make
local BALL = Enum.PartType.Ball
local CYL = Enum.PartType.Cylinder
local CYL_UP = CFrame.Angles(0, 0, math.pi / 2) -- cilindro do Roblox tem o eixo em X
local DECO = { CanCollide = false, Shadow = false }
local DECO_SH = { CanCollide = false }

local function anchorPart(name: string, cframe: CFrame, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- Relevo de uma ilha redonda com borda irregular, gramado no nível `center.Y` e praia ao redor.
local function shapeLand(center: Vector3, radius: number, rng: Random, grass: Enum.Material)
	local terrain = Workspace.Terrain
	local function cylinder(offset: Vector3, height: number, r: number, material: Enum.Material)
		terrain:FillCylinder(CFrame.new(center + offset), height, r, material)
	end
	cylinder(Vector3.new(0, -12, 0), 12, radius + 16, Enum.Material.Sand)
	cylinder(Vector3.new(0, -8, 0), 14, radius + 8, Enum.Material.Sand)
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local distance = radius * rng:NextNumber(0.75, 0.95)
		cylinder(Vector3.new(math.cos(angle) * distance, -8, math.sin(angle) * distance), 14, rng:NextNumber(8, 14), Enum.Material.Sand)
	end
	cylinder(Vector3.new(0, -3, 0), 6, radius * 0.86, grass)
end

-- Pinta o topo da região: gramado dominante (areia só na borda, areia úmida junto à água).
local function paintTop(center: Vector3, radius: number, grass: Enum.Material)
	Environment.PaintIsland(center, radius + 24, center.Y, grass, nil)
end

-- A superfície gravada sobre o gramado nem sempre vence na célula do topo: troca o material célula a
-- célula (4 studs), sem mudar a altura. `half` é meia largura (retângulo) ou raio (círculo).
local function retexture(origin: Vector3, center: Vector2, half: Vector2, round: boolean, from: Enum.Material, to: Enum.Material)
	local terrain = Workspace.Terrain
	local cell = 4
	local cx, cz = origin.X + center.X, origin.Z + center.Y
	for x = math.floor((cx - half.X) / cell) * cell, math.ceil((cx + half.X) / cell) * cell - cell, cell do
		for z = math.floor((cz - half.Y) / cell) * cell, math.ceil((cz + half.Y) / cell) * cell - cell, cell do
			local dx, dz = x + cell / 2 - cx, z + cell / 2 - cz
			local inside = if round then dx * dx + dz * dz <= half.X * half.X else math.abs(dx) <= half.X and math.abs(dz) <= half.Y
			if inside then
				local region = Region3.new(Vector3.new(x, origin.Y - 4, z), Vector3.new(x + cell, origin.Y + 4, z + cell))
				terrain:ReplaceMaterial(region, cell, from, to)
			end
		end
	end
end

-- Ponto no chão (x, z relativos ao centro), com giro opcional.
local function groundAt(center: Vector3, x: number, z: number, yaw: number?): CFrame
	local wx, wz = center.X + x, center.Z + z
	return CFrame.new(wx, Environment.GroundY(wx, wz, center.Y), wz) * CFrame.Angles(0, yaw or 0, 0)
end

-- Giro para que a frente (-Z local) de algo em (fx, fz) aponte para (tx, tz).
local function faceYaw(fx: number, fz: number, tx: number, tz: number): number
	return math.atan2(-(tx - fx), -(tz - fz))
end

-- Vegetação da biblioteca de natureza (sem colisão, exceto rochas grandes); `fallback` cria o modelo
-- antigo se o asset não carregou. `tree` mantém a sombra; o resto é pequeno e sem sombra.
local function nature(parent: Instance, names: { string }, cf: CFrame, scale: number, tree: boolean?, solid: boolean?, fallback: (() -> ())?)
	local model = NatureLibrary.Spawn(names[(math.floor(math.abs(cf.X * 7 + cf.Z * 13)) % #names) + 1], cf, scale)
	if model == nil then
		if fallback ~= nil then
			fallback()
		end
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = solid == true
			part.CanQuery = solid == true
			part.CanTouch = false
			part.CastShadow = tree == true
		end
	end
	model.Parent = parent
end

local BUSHES_LIB = { "arbusto_a", "arbusto_b", "arbusto_c" }
local ROCKS_LIB = { "rocha_a", "rocha_b", "rocha_c" }
local FLOWERS_LIB = { "flores_a", "flores_b" }
local GROUNDCOVER_LIB = { "vegetacao_rasteira_a", "vegetacao_rasteira_b" }
local TREES_LIB = { "arvore_tropical_a", "arvore_tropical_b" }

-- ---------------------------------------------------------------------------------------------
-- Peças reutilizáveis (todas com a frente em -Z)
-- ---------------------------------------------------------------------------------------------

local function lampPost(parent: Instance, cf: CFrame)
	Make(parent, "LampPole", Vector3.new(0.25, 4.4, 0.25), cf * CFrame.new(0, 2.2, 0), Palette.TealDark, DECO_SH)
	Make(parent, "LampCap", Vector3.new(0.9, 0.2, 0.9), cf * CFrame.new(0, 4.85, 0), Palette.GoldDark, DECO)
	Make(parent, "Lantern", Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0, 4.5, 0), Palette.Marker, { Shape = BALL, CanCollide = false, Shadow = false, Material = Enum.Material.Neon })
end

local function bench(parent: Instance, cf: CFrame)
	Make(parent, "BenchSeat", Vector3.new(3.2, 0.25, 1.1), cf * CFrame.new(0, 1, 0), Palette.Plank, DECO_SH)
	Make(parent, "BenchBack", Vector3.new(3.2, 0.8, 0.18), cf * CFrame.new(0, 1.55, 0.5) * CFrame.Angles(-0.12, 0, 0), Palette.PlankDark, DECO_SH)
	for _, x in { -1.4, 1.4 } do
		Make(parent, "BenchLeg", Vector3.new(0.25, 1, 1), cf * CFrame.new(x, 0.5, 0), Palette.TealDark, DECO)
	end
end

-- Barraca compacta de feira: balcão, quatro postes, toldo turquesa/creme inclinado, placa dourada.
local function stall(parent: Instance, cf: CFrame, goods: Color3)
	Make(parent, "Counter", Vector3.new(4.2, 1.7, 1.3), cf * CFrame.new(0, 0.85, -0.9), Palette.Plank)
	Make(parent, "CounterTop", Vector3.new(4.6, 0.2, 1.6), cf * CFrame.new(0, 1.8, -0.9), Palette.PlankDark, DECO_SH)
	for _, x in { -2, 2 } do
		Make(parent, "Post", Vector3.new(0.25, 3.8, 0.25), cf * CFrame.new(x, 1.9, 0.9), Palette.PlankDark, DECO)
		Make(parent, "Post", Vector3.new(0.25, 3.2, 0.25), cf * CFrame.new(x, 1.6, -1.6), Palette.PlankDark, DECO)
	end
	for index = 0, 3 do
		Make(parent, "Awning", Vector3.new(1.15, 0.15, 3.8), cf * CFrame.new(-1.725 + index * 1.15, 3.55, -0.35) * CFrame.Angles(-0.235, 0, 0), if index % 2 == 0 then Palette.Awning else Palette.Cream, DECO_SH)
	end
	Make(parent, "SignBoard", Vector3.new(2.6, 0.7, 0.15), cf * CFrame.new(0, 4.35, -1.4) * CFrame.Angles(-0.235, 0, 0), Palette.Gold, DECO)
	for index = 1, 3 do
		Make(parent, "Goods", Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(-1 + (index - 1) * 1, 2.2, -0.9), goods, { Shape = BALL, CanCollide = false, Shadow = false })
	end
end

-- Árvore ornamental de praça: tronco curto, copa em três esferas achatadas e canteiro de pedra.
local function ornamentalTree(parent: Instance, cf: CFrame, scale: number, bed: boolean)
	Make(parent, "Trunk", Vector3.new(4.2 * scale, 0.8 * scale, 0.8 * scale), cf * CFrame.new(0, 2.1 * scale, 0) * CYL_UP, Palette.Trunk, { Shape = CYL })
	Make(parent, "Crown", Vector3.new(4.4, 3.4, 4.4) * scale, cf * CFrame.new(0, 5.2 * scale, 0), Palette.Leaf, { Shape = BALL, CanCollide = false })
	Make(parent, "Crown", Vector3.new(3, 2.6, 3) * scale, cf * CFrame.new(1.3 * scale, 4.5 * scale, 0.4 * scale), Palette.LeafLight, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "Crown", Vector3.new(2.8, 2.4, 2.8) * scale, cf * CFrame.new(-1.1 * scale, 4.7 * scale, -0.6 * scale), Palette.LeafDark, { Shape = BALL, CanCollide = false, Shadow = false })
	if bed then
		Make(parent, "TreeBed", Vector3.new(0.3, 3.2, 3.2), cf * CFrame.new(0, 0.12, 0) * CYL_UP, Palette.StoneEdge, { Shape = CYL, CanCollide = false, Shadow = false })
	end
end

-- Pilar de rocha alto: quatro blocos empilhados, girados e afunilados, com musgo no topo.
local function rockPillar(parent: Instance, cf: CFrame, scale: number)
	local layers = {
		{ Vector3.new(5.6, 4.2, 5), 2.1, Palette.RockDark },
		{ Vector3.new(4.6, 4, 4.4), 6.2, Palette.Rock },
		{ Vector3.new(3.8, 3.6, 3.8), 10, Palette.RockLight },
		{ Vector3.new(3.1, 3, 3.1), 13.3, Palette.Rock },
	}
	for index, layer in layers do
		Make(parent, "Pillar", (layer[1] :: Vector3) * scale, cf * CFrame.new(0, (layer[2] :: number) * scale, 0) * CFrame.Angles(0, index * 0.5, 0), layer[3] :: Color3, { CanCollide = index == 1 or index == 2, Shadow = index <= 2 })
	end
	Make(parent, "Moss", Vector3.new(3.3, 0.8, 3.3) * scale, cf * CFrame.new(0, 14.9 * scale, 0), Palette.Moss, { Shape = BALL, CanCollide = false, Shadow = false })
end

-- Cipó pendurado (fio fino verde com uma folha na ponta).
local function vine(parent: Instance, from: CFrame, length: number)
	Make(parent, "Vine", Vector3.new(0.18, length, 0.18), from * CFrame.new(0, -length / 2, 0), Palette.Vine, DECO)
	Make(parent, "VineLeaf", Vector3.new(0.7, 0.45, 0.7), from * CFrame.new(0, -length, 0), Palette.Fern, { Shape = BALL, CanCollide = false, Shadow = false })
end

-- Samambaia: roseta de cinco folhas arqueadas em dois tons de verde.
local function fern(parent: Instance, cf: CFrame, scale: number, seed: number)
	local rng = Random.new(seed)
	for index = 1, 5 do
		local yaw = index / 5 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local len = rng:NextNumber(2.4, 3.2) * scale
		Make(parent, "Frond", Vector3.new(0.7 * scale, 0.1, len), cf * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0.8 * scale, -len * 0.38) * CFrame.Angles(0.7, 0, 0), if index % 2 == 0 then Palette.Fern else Palette.FernDark, DECO)
	end
end

-- Baobá estilizado: tronco em garrafa (três cilindros), dois galhos e copa larga e achatada.
local function baobab(parent: Instance, cf: CFrame, scale: number)
	Make(parent, "Trunk", Vector3.new(3.4 * scale, 5 * scale, 5 * scale), cf * CFrame.new(0, 1.7 * scale, 0) * CYL_UP, Palette.Baobab, { Shape = CYL })
	Make(parent, "Trunk", Vector3.new(3.4 * scale, 3.9 * scale, 3.9 * scale), cf * CFrame.new(0, 5 * scale, 0) * CYL_UP, Palette.BaobabDark, { Shape = CYL, Shadow = false })
	Make(parent, "Trunk", Vector3.new(2 * scale, 4.4 * scale, 4.4 * scale), cf * CFrame.new(0, 7.6 * scale, 0) * CYL_UP, Palette.Baobab, { Shape = CYL, Shadow = false })
	for _, side in { -1, 1 } do
		Make(parent, "Branch", Vector3.new(0.9 * scale, 0.9 * scale, 4 * scale), cf * CFrame.new(side * 1.9 * scale, 9.4 * scale, 0) * CFrame.Angles(0, side * 1.1, 0) * CFrame.Angles(-0.5, 0, 0), Palette.BaobabDark, DECO)
	end
	Make(parent, "Canopy", Vector3.new(11, 3.2, 11) * scale, cf * CFrame.new(0, 10.6 * scale, 0), Palette.Leaf, { Shape = BALL, CanCollide = false })
	Make(parent, "Canopy", Vector3.new(7.5, 2.6, 7.5) * scale, cf * CFrame.new(1.5 * scale, 12 * scale, -1 * scale), Palette.LeafLight, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "Canopy", Vector3.new(6.5, 2.4, 6.5) * scale, cf * CFrame.new(-2.2 * scale, 11.3 * scale, 1.6 * scale), Palette.LeafDark, { Shape = BALL, CanCollide = false, Shadow = false })
end

-- Acácia de copa larga em guarda-chuva: tronco torto de dois segmentos e duas copas achatadas.
local function acacia(parent: Instance, cf: CFrame, scale: number)
	Make(parent, "Trunk", Vector3.new(3.4 * scale, 0.9 * scale, 0.9 * scale), cf * CFrame.new(0, 1.7 * scale, 0) * CFrame.Angles(0, 0, 0.12) * CYL_UP, Palette.TrunkDark, { Shape = CYL })
	Make(parent, "Trunk", Vector3.new(3 * scale, 0.7 * scale, 0.7 * scale), cf * CFrame.new(0.5 * scale, 4.7 * scale, 0) * CFrame.Angles(0, 0, -0.25) * CYL_UP, Palette.Trunk, { Shape = CYL, Shadow = false })
	Make(parent, "Canopy", Vector3.new(9, 1.8, 8) * scale, cf * CFrame.new(0.8 * scale, 6.5 * scale, 0), Palette.LeafDark, { Shape = BALL, CanCollide = false })
	Make(parent, "Canopy", Vector3.new(6, 1.6, 5.6) * scale, cf * CFrame.new(0.4 * scale, 7.3 * scale, 0.3 * scale), Palette.Leaf, { Shape = BALL, CanCollide = false, Shadow = false })
end

-- ---------------------------------------------------------------------------------------------
-- Ilha comercial
-- ---------------------------------------------------------------------------------------------

-- Armazém (madeira clara, telhado turquesa, portão largo com placa dourada, carga na frente).
-- Prédio da biblioteca Arte 2.0 no lugar do modelo por código. Falso se o asset não carregou.
local function libraryBuilding(parent: Instance, name: string, cf: CFrame): boolean
	local model = NatureLibrary.Spawn(name, cf)
	if model == nil then
		return false
	end
	model.Parent = parent
	return true
end

local function warehouse(parent: Instance, cf: CFrame)
	if libraryBuilding(parent, "armazem", cf) then
		return -- modelo da biblioteca Arte 2.0; o código abaixo é a reserva
	end
	Make(parent, "Foundation", Vector3.new(10.4, 0.7, 8.4), cf * CFrame.new(0, 0.35, 0), Palette.StoneEdge)
	Make(parent, "Walls", Vector3.new(9.4, 4.6, 7.4), cf * CFrame.new(0, 3, 0), Palette.PlankLight)
	for _, x in { -4.7, 4.7 } do
		for _, z in { -3.7, 3.7 } do
			Make(parent, "Corner", Vector3.new(0.6, 4.8, 0.6), cf * CFrame.new(x, 3.1, z), Palette.PlankDark, DECO_SH)
		end
	end
	Make(parent, "RoofFront", Vector3.new(10.2, 2.6, 4.1), cf * CFrame.new(0, 6.6, -2), Palette.Awning, { Wedge = true })
	Make(parent, "RoofBack", Vector3.new(10.2, 2.6, 4.1), cf * CFrame.new(0, 6.6, 2) * CFrame.Angles(0, math.pi, 0), Palette.TealDark, { Wedge = true })
	Make(parent, "Ridge", Vector3.new(10.4, 0.3, 0.5), cf * CFrame.new(0, 7.95, 0), Palette.GoldDark, DECO)
	-- Portão de correr com moldura.
	Make(parent, "GateHeader", Vector3.new(4.6, 0.4, 0.4), cf * CFrame.new(0, 4.3, -3.85), Palette.PlankDark, DECO_SH)
	for _, x in { -2.1, 2.1 } do
		Make(parent, "GateJamb", Vector3.new(0.4, 3.6, 0.4), cf * CFrame.new(x, 2.5, -3.85), Palette.PlankDark, DECO_SH)
	end
	for _, x in { -1, 1 } do
		Make(parent, "GateDoor", Vector3.new(1.9, 3.4, 0.2), cf * CFrame.new(x, 2.5, -3.75), Palette.Awning, DECO_SH)
	end
	-- Placa dourada com moeda.
	Make(parent, "Sign", Vector3.new(4.4, 0.8, 0.2), cf * CFrame.new(0, 4.95, -3.9), Palette.Gold, DECO_SH)
	Make(parent, "CoinRim", Vector3.new(0.12, 0.8, 0.8), cf * CFrame.new(0, 4.95, -4.02) * CFrame.Angles(0, math.pi / 2, 0), Palette.GoldDark, { Shape = CYL, CanCollide = false, Shadow = false })
	Make(parent, "Coin", Vector3.new(0.12, 0.55, 0.55), cf * CFrame.new(0, 4.95, -4.08) * CFrame.Angles(0, math.pi / 2, 0), Palette.Ore, { Shape = CYL, CanCollide = false, Shadow = false, Material = Enum.Material.Neon })
	-- Janelas altas.
	for _, x in { -3.2, 3.2 } do
		Make(parent, "WindowFrame", Vector3.new(1.3, 1, 0.15), cf * CFrame.new(x, 3.9, -3.72), Palette.PlankDark, DECO)
		Make(parent, "Window", Vector3.new(1, 0.7, 0.17), cf * CFrame.new(x, 3.9, -3.76), Palette.Window, DECO)
	end
	Make(parent, "Step", Vector3.new(5, 0.4, 1.2), cf * CFrame.new(0, 0.2, -4.6), Palette.StoneEdge, DECO_SH)
	-- Carga: caixotes à esquerda, barris à direita.
	Make(parent, "Crate", Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(-3.8, 0.65, -5.1), Palette.PlankLight, DECO_SH)
	Make(parent, "Crate", Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(-2.4, 0.65, -5.2) * CFrame.Angles(0, 0.25, 0), Palette.Plank, DECO_SH)
	Make(parent, "Crate", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(-3.2, 1.9, -5.1) * CFrame.Angles(0, -0.2, 0), Palette.Plank, DECO)
	for index, x in { 3.1, 4.3, 3.7 } do
		Make(parent, "Barrel", Vector3.new(1.3, 1.1, 1.1), cf * CFrame.new(x, if index == 3 then 1.85 else 0.65, -5.1 + (index % 2) * 0.1) * CYL_UP, Palette.TrunkDark, { Shape = CYL, CanCollide = false })
	end
end

-- Loja (paredes creme, telhado turquesa, vitrine, toldo listrado, placa dourada suspensa).
local function shop(parent: Instance, cf: CFrame)
	if libraryBuilding(parent, "loja", cf) then
		return -- modelo da biblioteca Arte 2.0; o código abaixo é a reserva
	end
	Make(parent, "Foundation", Vector3.new(8.2, 0.6, 6.8), cf * CFrame.new(0, 0.3, 0), Palette.StoneEdge)
	Make(parent, "Walls", Vector3.new(7.2, 4, 6), cf * CFrame.new(0, 2.6, 0), Palette.Wall)
	for _, x in { -3.6, 3.6 } do
		for _, z in { -3, 3 } do
			Make(parent, "Corner", Vector3.new(0.5, 4.2, 0.5), cf * CFrame.new(x, 2.7, z), Palette.TealDark, DECO_SH)
		end
	end
	Make(parent, "RoofFront", Vector3.new(8.2, 2.2, 3.4), cf * CFrame.new(0, 5.7, -1.7), Palette.Awning, { Wedge = true })
	Make(parent, "RoofBack", Vector3.new(8.2, 2.2, 3.4), cf * CFrame.new(0, 5.7, 1.7) * CFrame.Angles(0, math.pi, 0), Palette.TealDark, { Wedge = true })
	Make(parent, "Ridge", Vector3.new(8.4, 0.3, 0.45), cf * CFrame.new(0, 6.9, 0), Palette.GoldDark, DECO)
	-- Porta e vitrine.
	Make(parent, "Door", Vector3.new(1.5, 2.6, 0.2), cf * CFrame.new(2.1, 1.9, -3.05), Palette.Door, DECO_SH)
	Make(parent, "Knob", Vector3.new(0.22, 0.22, 0.22), cf * CFrame.new(1.6, 1.9, -3.18), Palette.Gold, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "ShowFrame", Vector3.new(3.4, 2, 0.2), cf * CFrame.new(-1.5, 2.6, -3.05), Palette.PlankDark, DECO_SH)
	Make(parent, "ShowGlass", Vector3.new(3, 1.6, 0.22), cf * CFrame.new(-1.5, 2.6, -3.08), Palette.Window, DECO)
	Make(parent, "Sill", Vector3.new(3.6, 0.2, 0.6), cf * CFrame.new(-1.5, 1.5, -3.3), Palette.Plank, DECO_SH)
	-- Toldo listrado turquesa/creme e postes.
	for index = 0, 5 do
		Make(parent, "Awning", Vector3.new(1.27, 0.15, 2.2), cf * CFrame.new(-3.17 + index * 1.267, 3.95, -4.15) * CFrame.Angles(-0.25, 0, 0), if index % 2 == 0 then Palette.Awning else Palette.Cream, DECO_SH)
	end
	for _, x in { -3.7, 3.7 } do
		Make(parent, "AwningPost", Vector3.new(0.2, 3.5, 0.2), cf * CFrame.new(x, 1.85, -5.1), Palette.PlankDark, DECO)
	end
	-- Placa dourada suspensa em braço de madeira, com moeda.
	Make(parent, "SignArm", Vector3.new(1.6, 0.15, 0.15), cf * CFrame.new(4.4, 4.3, -2.5), Palette.PlankDark, DECO)
	Make(parent, "SignBlade", Vector3.new(0.15, 1.1, 1.3), cf * CFrame.new(5.1, 3.65, -2.5), Palette.Gold, DECO_SH)
	Make(parent, "Coin", Vector3.new(0.12, 0.6, 0.6), cf * CFrame.new(5.25, 3.65, -2.5), Palette.Ore, { Shape = CYL, CanCollide = false, Shadow = false, Material = Enum.Material.Neon })
	-- Mercadorias e vasos na frente.
	Make(parent, "Crate", Vector3.new(1.2, 0.9, 1), cf * CFrame.new(-3, 0.45, -4.3), Palette.PlankLight, DECO_SH)
	for index = 1, 3 do
		Make(parent, "Fruit", Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(-3.4 + index * 0.35, 1.1, -4.3), if index == 2 then Palette.FlowerYellow else Palette.BuoyRed, { Shape = BALL, CanCollide = false, Shadow = false })
	end
	for _, x in { 0.9, 3.3 } do
		Make(parent, "Pot", Vector3.new(0.7, 0.8, 0.8), cf * CFrame.new(x, 0.4, -3.6) * CYL_UP, Palette.Terracotta, { Shape = CYL, CanCollide = false, Shadow = false })
		Make(parent, "PotPlant", Vector3.new(0.9, 0.7, 0.9), cf * CFrame.new(x, 1, -3.6), Palette.Bush, { Shape = BALL, CanCollide = false, Shadow = false })
	end
end

-- Farol/torre do porto: torre listrada turquesa/creme, galeria, sala da luz e cúpula.
local function lighthouse(parent: Instance, cf: CFrame)
	if libraryBuilding(parent, "farol", cf) then
		return -- modelo da biblioteca Arte 2.0; o código abaixo é a reserva
	end
	Make(parent, "Foundation", Vector3.new(1, 8, 8) , cf * CFrame.new(0, 0.5, 0) * CYL_UP, Palette.StoneEdge, { Shape = CYL })
	local dia = { 6.4, 5.8, 5.2, 4.6 }
	for index = 1, 4 do
		Make(parent, "Tower", Vector3.new(4, dia[index], dia[index]), cf * CFrame.new(0, 1 + (index - 0.5) * 4, 0) * CYL_UP, if index % 2 == 1 then Palette.Cream else Palette.Awning, { Shape = CYL, Shadow = index <= 2 })
	end
	Make(parent, "Gallery", Vector3.new(0.5, 7, 7), cf * CFrame.new(0, 17.2, 0) * CYL_UP, Palette.TealDark, { Shape = CYL, CanCollide = false })
	Make(parent, "LampRoom", Vector3.new(2.4, 3.4, 3.4), cf * CFrame.new(0, 18.7, 0) * CYL_UP, Palette.Window, { Shape = CYL, CanCollide = false, Shadow = false, Transparency = 0.35 })
	Make(parent, "Light", Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(0, 18.7, 0), Palette.Marker, { Shape = BALL, CanCollide = false, Shadow = false, Material = Enum.Material.Neon })
	Make(parent, "Dome", Vector3.new(1.2, 4.2, 4.2), cf * CFrame.new(0, 20.6, 0) * CYL_UP, Palette.Terracotta, { Shape = CYL, CanCollide = false })
	Make(parent, "DomeTop", Vector3.new(2.6, 2.6, 2.6), cf * CFrame.new(0, 21.4, 0), Palette.TerracottaDark, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "Door", Vector3.new(1.5, 2.4, 0.3), cf * CFrame.new(0, 2.2, -3.1), Palette.Door, DECO_SH)
	for _, y in { 8, 13 } do
		Make(parent, "Slit", Vector3.new(0.5, 1.3, 0.3), cf * CFrame.new(0, y, -2.7), Palette.Window, DECO)
	end
	for index, spot in { Vector3.new(-4.3, 0.5, -2.2), Vector3.new(4, 0.5, -3), Vector3.new(3.2, 0.5, 3.6) } do
		Make(parent, "Rubble", Vector3.new(1.6, 1.1, 1.4), cf * CFrame.new(spot) * CFrame.Angles(0, index, 0), Palette.Rock, DECO_SH)
	end
end

-- Capitania do porto: casa de pedra clara com telhado turquesa, bandeira e roda de leme na fachada.
local function harborOffice(parent: Instance, cf: CFrame)
	if libraryBuilding(parent, "capitania", cf) then
		return -- modelo da biblioteca Arte 2.0; o código abaixo é a reserva
	end
	Make(parent, "Foundation", Vector3.new(7, 0.5, 6), cf * CFrame.new(0, 0.25, 0), Palette.StoneEdge)
	Make(parent, "Walls", Vector3.new(6, 3.6, 5), cf * CFrame.new(0, 2.3, 0), Palette.StonePlaza)
	Make(parent, "RoofFront", Vector3.new(6.8, 2, 3), cf * CFrame.new(0, 5.1, -1.5), Palette.Awning, { Wedge = true })
	Make(parent, "RoofBack", Vector3.new(6.8, 2, 3), cf * CFrame.new(0, 5.1, 1.5) * CFrame.Angles(0, math.pi, 0), Palette.TealDark, { Wedge = true })
	Make(parent, "Ridge", Vector3.new(7, 0.3, 0.45), cf * CFrame.new(0, 6.2, 0), Palette.GoldDark, DECO)
	Make(parent, "Door", Vector3.new(1.3, 2.4, 0.2), cf * CFrame.new(0, 1.7, -2.55), Palette.Door, DECO_SH)
	for _, x in { -2.1, 2.1 } do
		Make(parent, "WindowFrame", Vector3.new(1.3, 1.1, 0.12), cf * CFrame.new(x, 2.5, -2.53), Palette.PlankDark, DECO)
		Make(parent, "Window", Vector3.new(1, 0.8, 0.14), cf * CFrame.new(x, 2.5, -2.56), Palette.Window, DECO)
	end
	Make(parent, "Step", Vector3.new(2.2, 0.3, 0.9), cf * CFrame.new(0, 0.15, -3.1), Palette.StoneEdge, DECO_SH)
	-- Roda de leme e boia na fachada.
	Make(parent, "WheelRing", Vector3.new(0.15, 1.5, 1.5), cf * CFrame.new(0, 3.9, -2.6) * CFrame.Angles(0, math.pi / 2, 0), Palette.Plank, { Shape = CYL, CanCollide = false, Shadow = false })
	Make(parent, "WheelHub", Vector3.new(0.2, 0.5, 0.5), cf * CFrame.new(0, 3.9, -2.7) * CFrame.Angles(0, math.pi / 2, 0), Palette.GoldDark, { Shape = CYL, CanCollide = false, Shadow = false })
	Make(parent, "Lifebuoy", Vector3.new(0.2, 1, 1), cf * CFrame.new(-2.2, 1.6, -2.62) * CFrame.Angles(0, math.pi / 2, 0), Palette.BuoyRed, { Shape = CYL, CanCollide = false, Shadow = false })
	-- Mastro com bandeira.
	Make(parent, "FlagPole", Vector3.new(0.2, 7.5, 0.2), cf * CFrame.new(3.9, 3.75, -2.2), Palette.PlankDark, DECO_SH)
	Make(parent, "Flag", Vector3.new(0.06, 1.2, 2), cf * CFrame.new(3.9, 6.9, -3.2), Palette.Terracotta, DECO)
	Make(parent, "Crate", Vector3.new(1.1, 1.1, 1.1), cf * CFrame.new(3.2, 0.55, -3.1), Palette.PlankLight, DECO_SH)
end

local function buildCommerce(center: Vector3, radius: number, parent: Instance): (BasePart, BasePart?)
	NatureLibrary.Await({ "armazem", "loja", "farol", "capitania" })
	local terrain = Workspace.Terrain
	shapeLand(center, radius, Random.new(7001), Enum.Material.LeafyGrass)
	-- Praça e caminhos em pedra clara (Pavement).
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -2, 0)), 4, 17, Enum.Material.Pavement)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -2, 26)), Vector3.new(8, 4, 28), Enum.Material.Pavement) -- ao porto
	terrain:FillBlock(CFrame.new(center + Vector3.new(-24, -2, -4)), Vector3.new(16, 4, 8), Enum.Material.Pavement) -- ao armazém
	terrain:FillBlock(CFrame.new(center + Vector3.new(24, -2, -4)), Vector3.new(16, 4, 8), Enum.Material.Pavement) -- à loja
	paintTop(center, radius, Enum.Material.LeafyGrass)
	Environment.WaitForGround(center, 3)
	retexture(center, Vector2.zero, Vector2.new(17, 17), true, Enum.Material.LeafyGrass, Enum.Material.Pavement)
	retexture(center, Vector2.new(0, 26), Vector2.new(4, 14), false, Enum.Material.LeafyGrass, Enum.Material.Pavement)
	retexture(center, Vector2.new(-24, -4), Vector2.new(8, 4), false, Enum.Material.LeafyGrass, Enum.Material.Pavement)
	retexture(center, Vector2.new(24, -4), Vector2.new(8, 4), false, Enum.Material.LeafyGrass, Enum.Material.Pavement)
	local y = Environment.GroundY(center.X, center.Z, center.Y)

	local function at(x: number, z: number, yaw: number?): CFrame
		return groundAt(center, x, z, yaw)
	end

	-- Porto: píer amplo para o sul, portal, bolardos e carga. Os barcos chegam pela ponta.
	local dock = CFrame.new(center.X, y - 0.1, center.Z + 34) * CFrame.Angles(0, math.pi, 0)
	Models.Dock(dock, 28, 6.4).Parent = parent
	local harbor = Instance.new("Model")
	harbor.Name = "Porto"
	for _, x in { -4.2, 4.2 } do
		Make(harbor, "GatePost", Vector3.new(0.6, 5.2, 0.6), at(x, 32.5) * CFrame.new(0, 2.6, 0), Palette.PlankDark, DECO_SH)
	end
	Make(harbor, "GateBeam", Vector3.new(9.4, 0.5, 0.6), at(0, 32.5) * CFrame.new(0, 5.4, 0), Palette.PlankDark, DECO_SH)
	Make(harbor, "GateSign", Vector3.new(3.6, 0.9, 0.25), at(0, 32.5) * CFrame.new(0, 4.5, -0.1), Palette.Gold, DECO_SH)
	Make(harbor, "GateFlag", Vector3.new(0.06, 0.9, 1.4), at(0, 32.5) * CFrame.new(-4.2, 5.9, -0.8), Palette.Awning, DECO)
	for _, z in { 40, 49, 58 } do
		for _, x in { -3.6, 3.6 } do
			Make(harbor, "Bollard", Vector3.new(0.9, 0.7, 0.7), CFrame.new(center.X + x, y + 0.5, center.Z + z) * CYL_UP, Palette.MetalDark, { Shape = CYL, CanCollide = false, Shadow = false })
		end
	end
	Make(harbor, "DockCrate", Vector3.new(1.3, 1.3, 1.3), CFrame.new(center.X - 2.2, y + 0.8, center.Z + 38.5), Palette.PlankLight, DECO_SH)
	Make(harbor, "DockCrate", Vector3.new(1.1, 1.1, 1.1), CFrame.new(center.X - 2.4, y + 2, center.Z + 38.4) * CFrame.Angles(0, 0.3, 0), Palette.Plank, DECO)
	Make(harbor, "DockBarrel", Vector3.new(1.2, 1, 1), CFrame.new(center.X + 2.1, y + 0.75, center.Z + 38.8) * CYL_UP, Palette.TrunkDark, { Shape = CYL, CanCollide = false })
	Make(harbor, "RopeCoil", Vector3.new(0.3, 1.3, 1.3), CFrame.new(center.X + 2.4, y + 0.25, center.Z + 41.5) * CYL_UP, Palette.RopeFiber, { Shape = CYL, CanCollide = false, Shadow = false })
	harbor.Parent = parent

	-- Praça: marcação central achatada (sem bloquear), deixando o espaço livre.
	local plaza = Instance.new("Model")
	plaza.Name = "Praca"
	Make(plaza, "PlazaRing", Vector3.new(0.1, 12, 12), at(0, 0) * CFrame.new(0, 0.08, 0) * CYL_UP, Palette.StoneEdge, { Shape = CYL, CanCollide = false, Shadow = false })
	Make(plaza, "PlazaInlay", Vector3.new(0.12, 10.4, 10.4), at(0, 0) * CFrame.new(0, 0.1, 0) * CYL_UP, Palette.Cream, { Shape = CYL, CanCollide = false, Shadow = false })
	Make(plaza, "PlazaSeal", Vector3.new(0.14, 3.2, 3.2), at(0, 0) * CFrame.new(0, 0.12, 0) * CYL_UP, Palette.Awning, { Shape = CYL, CanCollide = false, Shadow = false })
	-- Quadro de pedidos (na borda da praia, de frente para o porto).
	local boardCFrame = CFrame.lookAt(Vector3.new(center.X + 10, y, center.Z + 12), Vector3.new(center.X + 10, y, center.Z + 30))
	local board = Models.OrderBoard(boardCFrame)
	board.Parent = parent

	-- Construções comerciais, voltadas para a praça.
	local buildings = Instance.new("Model")
	buildings.Name = "Construcoes"
	warehouse(buildings, at(-33, -4, -math.pi / 2))
	shop(buildings, at(33, -4, math.pi / 2))
	lighthouse(buildings, at(26, 24))
	harborOffice(buildings, at(-24, 23, faceYaw(-24, 23, 0, 0)))
	buildings.Parent = parent

	-- Barracas, bancos, postes e árvores ornamentais.
	local props = Instance.new("Model")
	props.Name = "Mobiliario"
	stall(props, at(-10, -10, faceYaw(-10, -10, 0, 0)), Palette.FlowerYellow)
	stall(props, at(10, -10, faceYaw(10, -10, 0, 0)), Palette.BuoyRed)
	stall(props, at(0, -14.5, faceYaw(0, -14.5, 0, 0)), Palette.Leaf)
	for _, spot in { Vector2.new(-9.5, 2), Vector2.new(9.5, 2), Vector2.new(-6, 9), Vector2.new(6, 9) } do
		bench(props, at(spot.X, spot.Y, faceYaw(spot.X, spot.Y, 0, 0)))
	end
	for _, z in { 17, 25, 33 } do
		for _, x in { -5.4, 5.4 } do
			lampPost(props, at(x, z))
		end
	end
	local trees = {
		Vector3.new(-17, 12, 1), Vector3.new(17, 14, 1.1), Vector3.new(-15, -17, 1.2),
		Vector3.new(15, -18, 1), Vector3.new(-30, -16, 1.15), Vector3.new(30, -16, 1.1),
	}
	for index, tree in trees do
		ornamentalTree(props, at(tree.X, tree.Y, index), tree.Z, index <= 4)
	end
	-- Pedras de caminho (diagonais) para o farol e a capitania.
	for index = 1, 5 do
		local t = index / 6
		local a = Models.SteppingStone(props, at(12 + t * 8, 12 + t * 8), 2.4)
		a.Color = Palette.StonePlaza
		local b = Models.SteppingStone(props, at(-12 - t * 8, 12 + t * 7), 2.4)
		b.Color = Palette.StonePlaza
	end
	-- Verde e pedras na borda da ilha.
	for index, spot in { Vector2.new(-36, 12), Vector2.new(36, 12), Vector2.new(0, -34), Vector2.new(22, -30) } do
		nature(props, BUSHES_LIB, at(spot.X, spot.Y, index * 1.9), 1 + (index % 3) * 0.1, false, false, function()
			Models.Bush(at(spot.X, spot.Y, index), 1.1, 7100 + index).Parent = props
		end)
	end
	for index, spot in { Vector3.new(-36, 24, 1.3), Vector3.new(38, 20, 1.5), Vector3.new(6, -36, 1.2) } do
		nature(props, ROCKS_LIB, at(spot.X, spot.Y, index * 2.3), spot.Z * 0.8, false, true, function()
			Models.Rock(at(spot.X, spot.Y), spot.Z, 7200 + index).Parent = props
		end)
	end
	for index, spot in { Vector2.new(-14, 5), Vector2.new(14, 5) } do
		nature(props, FLOWERS_LIB, at(spot.X, spot.Y, index * 1.3), 1.1, false, false, function()
			Models.Flowers(at(spot.X, spot.Y), 7300 + index).Parent = props
		end)
	end
	-- Rasteira e flores nas bordas da praça (fora dos caminhos de pedra).
	for index, spot in { Vector2.new(-27, 8), Vector2.new(27, 6), Vector2.new(-20, -26), Vector2.new(20, -27), Vector2.new(-4, -31), Vector2.new(34, -8) } do
		nature(props, GROUNDCOVER_LIB, at(spot.X, spot.Y, index * 1.1), 1 + (index % 3) * 0.12)
	end
	for index, spot in { Vector2.new(-21, 14), Vector2.new(21, 14), Vector2.new(-12, -22), Vector2.new(12, -23) } do
		nature(props, FLOWERS_LIB, at(spot.X, spot.Y, index * 2.1), 1.05)
	end
	props.Parent = parent
	plaza.Parent = parent

	local destination = anchorPart("Destination", CFrame.new(center.X, y + 8, center.Z), parent)
	destination:SetAttribute("Destination", "Commerce")
	return destination, board.PrimaryPart
end

-- ---------------------------------------------------------------------------------------------
-- Ilha selvagem
-- ---------------------------------------------------------------------------------------------

-- Ruínas antigas: terraço, escadaria quebrada, colunas, altar com musgo e relíquia, muro caído.
-- O altar fica ao norte (-Z); a chegada é pelo sul.
local function ruins(parent: Instance, cf: CFrame)
	local stone, dark = Palette.RuinStone, Palette.RuinStoneDark
	Make(parent, "Terrace", Vector3.new(17, 1.2, 15), cf * CFrame.new(0, 0.1, -1), dark)
	Make(parent, "Platform", Vector3.new(11, 2, 6.4), cf * CFrame.new(0, 1.5, -5.4), stone)
	for step = 1, 3 do
		local height = step * 0.5
		local z = -1.4 + (3 - step) * 1.2
		if step == 2 then
			Make(parent, "Step", Vector3.new(3.4, height, 1.2), cf * CFrame.new(-1.7, 0.7 + height / 2, z), stone)
			Make(parent, "Step", Vector3.new(2.2, height * 0.8, 1.2), cf * CFrame.new(2.6, 0.7 + height * 0.4, z) * CFrame.Angles(0, 0.1, 0.05), dark)
		else
			Make(parent, "Step", Vector3.new(7, height, 1.2), cf * CFrame.new(0, 0.7 + height / 2, z), if step == 1 then dark else stone)
		end
	end
	-- Colunas: duas inteiras, duas quebradas, uma caída na frente.
	local columns = { { -4.2, -3.2, 5.6 }, { 4.2, -3.2, 3.4 }, { -4.2, -7, 2.2 }, { 4.2, -7, 5.2 } }
	for index, column in columns do
		local height = column[3] :: number
		local cx, cz = column[1] :: number, column[2] :: number
		Make(parent, "Column", Vector3.new(height, 1.5, 1.5), cf * CFrame.new(cx, 2.5 + height / 2, cz) * CYL_UP, if index % 2 == 0 then dark else stone, { Shape = CYL, Shadow = index == 1 })
		if height > 5 then
			Make(parent, "Capital", Vector3.new(2.2, 0.5, 2.2), cf * CFrame.new(cx, 2.5 + height + 0.25, cz), stone, DECO_SH)
		end
	end
	Make(parent, "Moss", Vector3.new(1.8, 0.4, 1.8), cf * CFrame.new(4.2, 5.95, -3.2), Palette.Moss, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "FallenColumn", Vector3.new(4.6, 1.3, 1.3), cf * CFrame.new(-5.4, 1.35, 3) * CFrame.Angles(0, 0.55, 0), stone, { Shape = CYL, Shadow = false })
	-- Altar, relíquia luminosa e musgo.
	Make(parent, "Altar", Vector3.new(3, 1.3, 2), cf * CFrame.new(0, 3.15, -6), stone)
	Make(parent, "AltarTop", Vector3.new(3.5, 0.3, 2.5), cf * CFrame.new(0, 3.95, -6), dark, DECO_SH)
	Make(parent, "AltarMoss", Vector3.new(2.4, 0.4, 1.6), cf * CFrame.new(-0.3, 4.15, -5.8), Palette.Moss, { Shape = BALL, CanCollide = false, Shadow = false })
	Make(parent, "RelicBase", Vector3.new(0.8, 0.5, 0.8), cf * CFrame.new(0.4, 4.35, -6.1), Palette.GoldDark, DECO)
	Make(parent, "Relic", Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0.4, 5.05, -6.1) * CFrame.Angles(0.7, 0.7, 0), Palette.Patina, { CanCollide = false, Shadow = false, Material = Enum.Material.Neon })
	-- Muro de fundo caído e cipós.
	Make(parent, "BackWall", Vector3.new(11, 4, 0.9), cf * CFrame.new(0, 4.5, -8.4), dark)
	Make(parent, "WallBreak", Vector3.new(3.6, 1.6, 0.9), cf * CFrame.new(-2.9, 7.3, -8.4) * CFrame.Angles(0, 0, 0.1), stone, DECO_SH)
	Make(parent, "WallMoss", Vector3.new(4, 0.6, 1.2), cf * CFrame.new(2.2, 6.6, -8.4), Palette.Moss, { Shape = BALL, CanCollide = false, Shadow = false })
	for _, x in { -3.4, 0.8, 3.8 } do
		vine(parent, cf * CFrame.new(x, 6.5, -7.8), 3)
	end
	-- Entulho espalhado.
	local rubble = { { -7, 1, 1.1 }, { 6.5, -1.5, 0.9 }, { 7.2, 3.2, 1.2 }, { -6.5, -8, 1 }, { 1.5, 5.8, 0.8 } }
	for index, item in rubble do
		local size = item[3] :: number
		Make(parent, "Rubble", Vector3.new(size * 1.4, size, size * 1.2), cf * CFrame.new(item[1] :: number, 0.6 + size * 0.4, item[2] :: number) * CFrame.Angles(0.1, index * 1.3, 0.1), if index % 2 == 0 then stone else dark, DECO_SH)
	end
end

-- Arco de pedra: dois pilares altos e uma verga larga coberta de musgo e cipós.
local function rockArch(parent: Instance, cf: CFrame)
	rockPillar(parent, cf * CFrame.new(-5.8, 0, 0), 1)
	rockPillar(parent, cf * CFrame.new(5.8, 0, 0) * CFrame.Angles(0, 1.1, 0), 1)
	Make(parent, "Lintel", Vector3.new(15, 2.4, 3.6), cf * CFrame.new(0, 15.6, 0) * CFrame.Angles(0, 0, 0.02), Palette.RockLight, { CanCollide = false })
	for _, side in { -1, 1 } do
		Make(parent, "Corbel", Vector3.new(3.2, 2, 3.4), cf * CFrame.new(side * 4.3, 13.9, 0) * CFrame.Angles(0, if side < 0 then math.pi else 0, 0), Palette.Rock, { Wedge = true, CanCollide = false, Shadow = false })
	end
	Make(parent, "LintelMoss", Vector3.new(9, 0.8, 3), cf * CFrame.new(-1, 17, 0), Palette.Moss, { Shape = BALL, CanCollide = false, Shadow = false })
	for _, x in { -4.5, -1.5, 2.5, 5 } do
		vine(parent, cf * CFrame.new(x, 14.4, -1.9), 3 + (x % 2))
	end
end

-- Ilha selvagem: colinas suaves, formações rochosas, ruínas e vegetação densa.
local function buildWild(center: Vector3, radius: number, parent: Instance): BasePart
	local terrain = Workspace.Terrain
	local rng = Random.new(7002)
	shapeLand(center, radius, rng, Enum.Material.Grass)
	-- Colinas baixas ao norte (as formações rochosas ficam sobre elas) e afloramentos de rocha.
	terrain:FillBall(center + Vector3.new(-28, -9, -24), 12, Enum.Material.Grass)
	terrain:FillBall(center + Vector3.new(26, -9, -22), 12, Enum.Material.Grass)
	terrain:FillBall(center + Vector3.new(-36, -5, -22), 7, Enum.Material.Rock)
	terrain:FillBall(center + Vector3.new(36, -5, 8), 6, Enum.Material.Rock)
	paintTop(center, radius, Enum.Material.Grass)
	-- Praia de chegada ao sul (+Z) e trilha de terra até as ruínas.
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -2, radius * 0.6)), Vector3.new(16, 4, 18), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -2, 6)), Vector3.new(8, 4, 52), Enum.Material.Ground)
	Environment.WaitForGround(center, 3)
	retexture(center, Vector2.new(0, 6), Vector2.new(4, 26), false, Enum.Material.Grass, Enum.Material.Ground)
	local y = Environment.GroundY(center.X, center.Z, center.Y)

	local function at(x: number, z: number, yaw: number?): CFrame
		return groundAt(center, x, z, yaw)
	end

	local scenery = Instance.new("Model")
	scenery.Name = "Cenario"
	ruins(scenery, at(0, -20))
	rockArch(scenery, at(-30, -28, 0.3))
	rockPillar(scenery, at(28, -29, 1), 1.1)
	rockPillar(scenery, at(34, -22, 2), 0.8)
	rockPillar(scenery, at(38, 8, 0.5), 1)
	rockPillar(scenery, at(-37, 12, 1.4), 0.9)
	-- Árvores: baobás e acácias de copa larga.
	baobab(scenery, at(10, -2), 1)
	baobab(scenery, at(-26, 24, 1), 1.1)
	for index, spot in { Vector3.new(26, 14, 1), Vector3.new(-6, -36, 1.1), Vector3.new(14, -35, 0.95), Vector3.new(-34, 2, 1) } do
		acacia(scenery, at(spot.X, spot.Y, index * 1.7), spot.Z)
	end
	-- Samambaias, arbustos, pedras e cipós soltos.
	for index, spot in { Vector2.new(-6, -10), Vector2.new(7, -13), Vector2.new(-10, -26), Vector2.new(10, -27), Vector2.new(-17, 6), Vector2.new(22, 2), Vector2.new(-7, 24), Vector2.new(8, 28) } do
		nature(scenery, GROUNDCOVER_LIB, at(spot.X, spot.Y, index * 1.7), 1.1 + (index % 3) * 0.2, false, false, function()
			fern(scenery, at(spot.X, spot.Y), 1 + (index % 3) * 0.15, 7400 + index)
		end)
	end
	for index, spot in { Vector2.new(-18, 22), Vector2.new(24, 24), Vector2.new(-36, -8), Vector2.new(0, -36), Vector2.new(34, 0) } do
		nature(scenery, BUSHES_LIB, at(spot.X, spot.Y, index * 1.9), 1.1 + (index % 2) * 0.2, false, false, function()
			Models.Bush(at(spot.X, spot.Y, index), 1.2, 7500 + index).Parent = scenery
		end)
	end
	for index, spot in { Vector3.new(-24, 28, 1.3), Vector3.new(30, 24, 1.1), Vector3.new(-8, -8, 1), Vector3.new(16, -18, 1.2) } do
		nature(scenery, ROCKS_LIB, at(spot.X, spot.Y, index * 2.3), spot.Z * 0.85, false, true, function()
			Models.Rock(at(spot.X, spot.Y), spot.Z, 7600 + index).Parent = scenery
		end)
	end
	-- Árvores tropicais e flores nas bordas (fora das ruínas, pilares e veios de cobre).
	for index, spot in { Vector2.new(-30, 18), Vector2.new(33, 18), Vector2.new(-21, -34) } do
		nature(scenery, TREES_LIB, at(spot.X, spot.Y, index * 2.4), 1, true)
	end
	for index, spot in { Vector2.new(-12, 24), Vector2.new(15, 27), Vector2.new(-28, -12), Vector2.new(30, -16) } do
		nature(scenery, FLOWERS_LIB, at(spot.X, spot.Y, index * 1.3), 1.1)
	end
	-- Trilha de pedras antigas da praia às ruínas.
	for index = 0, 7 do
		local stone = Models.SteppingStone(scenery, at(math.sin(index) * 0.8, 26 - index * 4.4), 2.4)
		stone.Color = Palette.RuinStoneDark
	end
	scenery.Parent = parent

	local destination = anchorPart("Destination", CFrame.new(center.X, y + 10, center.Z), parent)
	destination:SetAttribute("Destination", "Wild")
	return destination
end

-- Monta a região dentro de `parent`. Devolve a âncora do destino e o quadro de pedidos (se houver).
function Regions.Build(kind: string, center: Vector3, radius: number, parent: Instance): (BasePart, BasePart?)
	if kind == "Commerce" then
		return buildCommerce(center, radius, parent)
	end
	return buildWild(center, radius, parent), nil
end

return Regions
