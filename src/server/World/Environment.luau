--!strict
--[[
	Ambiente do mundo, gerado por código a cada início de servidor (reproduzível pelo Rojo):
	- iluminação, atmosfera e pós-processamento;
	- oceano e fundo de areia em Terrain;
	- relevo natural de cada ilha (praia, grama, colina, clareira de construção e caminho).

	Peças do template do lugar (Baseplate, SpawnLocation) não são apagadas: só ficam invisíveis
	e sem colisão durante o jogo, porque o terreno passa a ser o chão.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Palette = require(ReplicatedStorage:WaitForChild("Shared").Art.Palette)
local Gameplay = require(ReplicatedStorage:WaitForChild("Shared").Config.Gameplay)

local Environment = {}

-- Observação: o Terrain trabalha em células de 4 studs e arredonda a superfície. A altura final
-- do chão não é exatamente a do preenchimento; por isso as ilhas medem o chão real (GroundY)
-- depois de moldadas, em vez de supor uma altura.

local GRASS = Enum.Material.LeafyGrass -- material do gramado das ilhas
local WATER_TOP = -2
local WATER_DEPTH = 14
local SEABED_DEPTH = 6

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }
groundParams.IgnoreWater = true

function Environment.ConfigureLighting()
	-- Fim de tarde suave: sol baixo e quente, sombras definidas, névoa leve para profundidade.
	Lighting.ClockTime = 16.9 -- sol mais baixo: sombras longas e definidas
	Lighting.Brightness = 2.9
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.12
	Lighting.Ambient = Color3.fromRGB(84, 82, 98) -- sombras levemente frias contra o sol quente
	Lighting.OutdoorAmbient = Color3.fromRGB(118, 114, 130)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.ColorShift_Top = Color3.fromRGB(255, 214, 160)

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(196, 212, 232)
	atmosphere.Decay = Color3.fromRGB(255, 170, 112)
	atmosphere.Glare = 0.35
	atmosphere.Haze = 1.1
	atmosphere.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 20
	bloom.Threshold = 2.0
	bloom.Parent = Lighting

	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.8
	sunRays.Parent = Lighting

	-- Desfoque de profundidade atrapalha a leitura e custa no celular.
	local depthOfField = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if depthOfField ~= nil then
		depthOfField.Enabled = false
	end

	local grading = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	grading.Saturation = 0.1
	grading.Contrast = 0.1
	grading.Brightness = -0.01
	grading.TintColor = Color3.fromRGB(255, 238, 216)
	grading.Parent = Lighting
end

-- Esconde as peças do template sem apagá-las do lugar.
function Environment.HideTemplateParts()
	for _, name in { "Baseplate", "SpawnLocation" } do
		local part = Workspace:FindFirstChild(name)
		if part ~= nil and part:IsA("BasePart") then
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			for _, child in part:GetChildren() do
				if child:IsA("Decal") or child:IsA("Texture") then
					child.Transparency = 1
				end
			end
		end
	end
end

-- Oceano entre os dois cantos (X, Z), com fundo de areia.
function Environment.FillOcean(minCorner: Vector2, maxCorner: Vector2)
	local terrain = Workspace.Terrain
	terrain.WaterColor = Palette.WaterSoft -- azul-esverdeado; o turquesa vem do fundo claro no raso
	terrain.WaterTransparency = 0.6 -- vê a areia clara perto das praias; longe o fundo escuro domina
	terrain.WaterReflectance = 0.14
	terrain.WaterWaveSize = 0.3
	terrain.WaterWaveSpeed = 9
	-- A ilha usa LeafyGrass: textura baixa e sem a grama decorativa alta do material Grass
	-- (Terrain.GrassLength só pode ser alterado por plugin, então não é reproduzível por código).
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Palette.Grass)
	terrain:SetMaterialColor(Enum.Material.Ground, Palette.DirtPath) -- terra batida: caminhos e clareiras
	terrain:SetMaterialColor(Enum.Material.Sandstone, Palette.SandWet) -- areia úmida junto à água
	terrain:SetMaterialColor(Enum.Material.Sand, Palette.Sand) -- praia e areia submersa clara
	terrain:SetMaterialColor(Enum.Material.Mud, Palette.SeabedFar) -- fundo do mar afastado
	terrain:SetMaterialColor(Enum.Material.Pavement, Palette.StonePlaza)
	terrain:SetMaterialColor(Enum.Material.Cobblestone, Palette.StoneEdge)
	terrain:SetMaterialColor(Enum.Material.Grass, Palette.Moss)
	terrain:SetMaterialColor(Enum.Material.Rock, Palette.Rock)

	local center = (minCorner + maxCorner) / 2
	local span = maxCorner - minCorner
	terrain:FillBlock(
		CFrame.new(center.X, WATER_TOP - WATER_DEPTH / 2, center.Y),
		Vector3.new(span.X, WATER_DEPTH, span.Y),
		Enum.Material.Water
	)
	terrain:FillBlock(
		CFrame.new(center.X, WATER_TOP - WATER_DEPTH - SEABED_DEPTH / 2, center.Y),
		Vector3.new(span.X, SEABED_DEPTH, span.Y),
		Enum.Material.Mud
	)
end

-- Relevo de uma ilha centrada em `origin` (topo da grama em y = origin.Y).
-- A frente da ilha (píer e chegada) fica em +Z. Construção em clareira de areia no centro.
function Environment.ShapeIsland(origin: Vector3, rng: Random)
	local terrain = Workspace.Terrain
	local function cylinder(offset: Vector3, height: number, radius: number, material: Enum.Material)
		terrain:FillCylinder(CFrame.new(origin + offset), height, radius, material)
	end

	-- Encosta submersa e praia (contorno irregular com bolhas ao redor).
	cylinder(Vector3.new(0, -12, 0), 12, 46, Enum.Material.Sand)
	cylinder(Vector3.new(0, -8, 0), 14, 37, Enum.Material.Sand)
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local distance = rng:NextNumber(30, 33)
		cylinder(
			Vector3.new(math.cos(angle) * distance, -8, math.sin(angle) * distance),
			14,
			rng:NextNumber(7, 10),
			Enum.Material.Sand
		)
	end

	-- Grama dominante, também com borda irregular. A praia de borda fica só nos últimos studs.
	cylinder(Vector3.new(0, -3, 0), 6, 31, GRASS)
	for index = 1, 5 do
		local angle = math.pi + index / 6 * math.pi + rng:NextNumber(-0.2, 0.2) -- metade de trás (-Z)
		local distance = rng:NextNumber(20, 24)
		cylinder(
			Vector3.new(math.cos(angle) * distance, -3, math.sin(angle) * distance),
			6,
			rng:NextNumber(7, 10),
			GRASS
		)
	end

	-- Colina no fundo à esquerda, rochas no fundo à direita e elevações suaves de grama nas
	-- laterais e no fundo, longe dos pontos (só passam do gramado a menos de ~6 studs do centro).
	terrain:FillBall(origin + Vector3.new(-17, -6, -19), 11, GRASS)
	terrain:FillBall(origin + Vector3.new(24, -3, -20), 5, Enum.Material.Rock)
	for _, bump in { Vector3.new(-24, -8, 18), Vector3.new(24, -8, 20), Vector3.new(10, -8, -29) } do
		terrain:FillBall(origin + bump, 10, GRASS)
	end

	-- Topo: grama, terra batida nos caminhos e clareiras (ClearingMaterial), areia só na borda e
	-- areia úmida junto à água. A altura não muda: só o material da célula do topo.
	Environment.PaintIsland(origin, 52, origin.Y, GRASS, function(x: number, z: number): Enum.Material?
		return Environment.ClearingMaterial(x - origin.X, z - origin.Z)
	end)
end

-- Caminhos naturais (X, Z relativos ao centro da ilha): chegada -> praça -> máquinas -> píer.
local PATHS: { { Vector2 } } = {
	{ Vector2.new(0, 27), Vector2.new(1.5, 23), Vector2.new(-1, 18), Vector2.new(0.5, 13), Vector2.new(0, 8), Vector2.new(0, 2), Vector2.new(0, -3) },
	{ Vector2.new(0, -1), Vector2.new(-7, -3), Vector2.new(-13, -1), Vector2.new(-18, -5), Vector2.new(-23, -3) },
	{ Vector2.new(0, -1), Vector2.new(7, -3), Vector2.new(13, -1), Vector2.new(18, -5), Vector2.new(23, -3) },
	{ Vector2.new(0, 13), Vector2.new(-7, 14), Vector2.new(-13, 12) },
	{ Vector2.new(0, 13), Vector2.new(7, 14), Vector2.new(13, 12) },
}

local function segmentDistance(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- Material do topo para um ponto (X, Z) relativo ao centro de uma ilha, dentro do gramado:
-- Ground (terra batida) nos caminhos, praça e clareiras dos pontos de construção; Sand na praia do
-- píer; nil = gramado. Só muda o material (a área continua plana).
function Environment.ClearingMaterial(dx: number, dz: number): Enum.Material?
	local p = Vector2.new(dx, dz)
	if dz >= 27.5 and dx >= -16 and dx <= 10 then
		return Enum.Material.Sand -- praia do píer e do mercado
	end
	if (p - Vector2.new(0, -3)).Magnitude <= 5.5 then
		return Enum.Material.Ground -- praça central
	end
	for _, site in Gameplay.Build.Sites do
		if (p - site).Magnitude <= 5 then
			return Enum.Material.Ground -- clareira de construção
		end
	end
	for _, path in PATHS do
		for index = 1, #path - 1 do
			if segmentDistance(p, path[index], path[index + 1]) <= 2.3 then
				return Enum.Material.Ground
			end
		end
	end
	return nil
end

-- Pinta o topo do terreno em torno de `center` (metade do lado `half`), sem mudar alturas, lendo e
-- gravando os voxels de uma vez (barato). Regras, por coluna de 4 studs:
-- - dentro do gramado (camada logo abaixo do topo = `grassMat`): topo de areia vira `classify(x, z)` ou grama;
-- - fora do gramado, na praia: células junto à água (vizinho mais baixo) viram Sandstone (areia úmida).
-- `baseY` é a altura do gramado. As células do topo ficam em [baseY - 4, baseY).
function Environment.PaintIsland(
	center: Vector3,
	half: number,
	baseY: number,
	grassMat: Enum.Material,
	classify: ((number, number) -> Enum.Material?)?
)
	local terrain = Workspace.Terrain
	local cell = 4
	local x0 = math.floor((center.X - half) / cell) * cell
	local z0 = math.floor((center.Z - half) / cell) * cell
	local x1 = math.ceil((center.X + half) / cell) * cell
	local z1 = math.ceil((center.Z + half) / cell) * cell
	local layer0 = math.floor(baseY / cell) * cell
	local y0 = layer0 - 20
	local region = Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x1, layer0 + 8, z1))
	local mats, occ = terrain:ReadVoxels(region, cell)
	local nx, ny, nz = mats.Size.X, mats.Size.Y, mats.Size.Z
	local topLayer = (layer0 - cell - y0) / cell + 1
	local grassLayer = topLayer - 1

	-- Camada sólida mais alta de cada coluna (ignora ar e água).
	local tops = table.create(nx)
	for ix = 1, nx do
		local column = table.create(nz, 0)
		for iz = 1, nz do
			for iy = ny, 1, -1 do
				local m = mats[ix][iy][iz]
				if m ~= Enum.Material.Air and m ~= Enum.Material.Water and occ[ix][iy][iz] > 0.5 then
					column[iz] = iy
					break
				end
			end
		end
		tops[ix] = column
	end

	local function lowerNeighbor(ix: number, iz: number, top: number): boolean
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local jx, jz = ix + step[1], iz + step[2]
			if jx >= 1 and jx <= nx and jz >= 1 and jz <= nz and tops[jx][jz] < top then
				return true
			end
		end
		return false
	end

	for ix = 1, nx do
		for iz = 1, nz do
			local top = tops[ix][iz]
			local current = if top ~= 0 then mats[ix][top][iz] else Enum.Material.Air
			if current == Enum.Material.Sand or current == grassMat then
				if top >= topLayer and mats[ix][grassLayer][iz] == grassMat then
					local wx, wz = x0 + (ix - 0.5) * cell, z0 + (iz - 0.5) * cell
					mats[ix][top][iz] = (if classify ~= nil then classify(wx, wz) else nil) or grassMat
				elseif current == Enum.Material.Sand and top == topLayer and lowerNeighbor(ix, iz, top) then
					mats[ix][top][iz] = Enum.Material.Sandstone
				end
			end
		end
	end
	terrain:WriteVoxels(region, cell, mats, occ)
end

export type ExpansionShape = {
	Center: Vector2,
	Radius: number,
	BridgeFrom: number,
}

-- Área nova de uma expansão (gramado, praia e faixa de areia até a ilha principal), na mesma
-- altura do gramado da ilha. `step`, se informado, é chamado entre as etapas (o gramado sobe do
-- mar aos poucos) e pode cancelar a moldagem devolvendo false.
function Environment.ShapeExpansion(origin: Vector3, shape: ExpansionShape, rng: Random, step: (() -> boolean)?): boolean
	local terrain = Workspace.Terrain
	local center = origin + Vector3.new(shape.Center.X, 0, shape.Center.Y)
	local function proceed(): boolean
		return step == nil or step()
	end

	-- Encosta submersa e praia.
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -10, 0)), 12, shape.Radius + 9, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -8, 0)), 14, shape.Radius + 6, Enum.Material.Sand)
	-- Faixa de areia entre a praia da ilha principal e a área nova.
	local bridgeStart = origin.X + shape.BridgeFrom
	local bridgeEnd = center.X - shape.Radius + 2
	terrain:FillBlock(
		CFrame.new((bridgeStart + bridgeEnd) / 2, origin.Y - 2.5, center.Z),
		Vector3.new(bridgeEnd - bridgeStart, 5, 9),
		Enum.Material.Sand
	)
	if not proceed() then
		return false
	end

	-- O gramado sobe em etapas até o nível da ilha.
	local stages = 4
	for index = 1, stages do
		local top = -stages + index -- de -3 até 0, relativo ao gramado
		terrain:FillCylinder(
			CFrame.new(center + Vector3.new(0, top - 3, 0)),
			6,
			shape.Radius * (0.6 + 0.4 * index / stages),
			GRASS
		)
		if not proceed() then
			return false
		end
	end
	-- Borda irregular do gramado.
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local distance = shape.Radius * rng:NextNumber(0.55, 0.75)
		terrain:FillCylinder(
			CFrame.new(center + Vector3.new(math.cos(angle) * distance, -3, math.sin(angle) * distance)),
			6,
			rng:NextNumber(5, 7),
			GRASS
		)
	end
	-- Topo: gramado dominante, terra batida no caminho e nas clareiras, praia só na borda.
	Environment.PaintIsland(center, shape.Radius + 18, origin.Y, GRASS, function(x: number, z: number): Enum.Material?
		if math.abs(z - center.Z) <= 3.2 and x >= bridgeEnd - 2 and x <= center.X then
			return Enum.Material.Ground
		end
		return Environment.ClearingMaterial(x - origin.X, z - origin.Z)
	end)
	return true
end

-- Devolve ao mar a área de uma expansão (quando a ilha é liberada para outro jogador), incluindo
-- a faixa de areia. O corte pode alcançar a praia da ilha principal: quem chama deve moldar a
-- ilha principal de novo (ShapeIsland com a mesma semente), que a recria exatamente igual.
function Environment.ClearExpansion(origin: Vector3, shape: ExpansionShape)
	local terrain = Workspace.Terrain
	local center = origin + Vector3.new(shape.Center.X, 0, shape.Center.Y)
	local minX = origin.X + shape.BridgeFrom - 4 -- desde o começo da faixa de areia
	local maxX = center.X + shape.Radius + 12
	local half = shape.Radius + 12
	local sizeX = maxX - minX
	local midX = (minX + maxX) / 2
	terrain:FillBlock(CFrame.new(midX, origin.Y + 4, center.Z), Vector3.new(sizeX, 24, half * 2), Enum.Material.Air)
	terrain:FillBlock(
		CFrame.new(midX, WATER_TOP - WATER_DEPTH / 2, center.Z),
		Vector3.new(sizeX, WATER_DEPTH, half * 2),
		Enum.Material.Water
	)
	terrain:FillBlock(
		CFrame.new(midX, WATER_TOP - WATER_DEPTH - SEABED_DEPTH / 2, center.Z),
		Vector3.new(sizeX, SEABED_DEPTH, half * 2),
		Enum.Material.Mud
	)
end

-- Espera o terreno recém-preenchido responder a raycasts: as escritas no Terrain não são
-- consultáveis no mesmo instante, e sem isso as alturas dos objetos cairiam no valor padrão.
function Environment.WaitForGround(position: Vector3, timeout: number): boolean
	local deadline = os.clock() + timeout
	repeat
		local hit = Workspace:Raycast(position + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), groundParams)
		if hit ~= nil then
			return true
		end
		task.wait()
	until os.clock() > deadline
	return false
end

-- Altura e material do chão de terreno em (x, z). Material nil se não achar terreno.
function Environment.GroundInfo(x: number, z: number, fallback: number): (number, Enum.Material?)
	local hit = Workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), groundParams)
	if hit == nil then
		return fallback, nil
	end
	return hit.Position.Y, hit.Material
end

-- Altura do chão de terreno em (x, z). Usa a altura padrão se não encontrar terreno.
function Environment.GroundY(x: number, z: number, fallback: number): number
	local hit = Workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), groundParams)
	if hit == nil then
		return fallback
	end
	return hit.Position.Y
end

return Environment
