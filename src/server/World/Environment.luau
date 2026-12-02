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
-- Gameplay 2.0: gramado de raio ~46 e praia até ~56 (≈ 112 de largura). A frente da ilha (píer e
-- chegada) fica em +Z, com praia natural. Relevo só no fundo e nas laterais, longe dos pontos de
-- construção (área plana de ~8 studs em volta de cada ponto, da chegada e do píer).
function Environment.ShapeIsland(origin: Vector3, rng: Random)
	local terrain = Workspace.Terrain
	local function cylinder(offset: Vector3, height: number, radius: number, material: Enum.Material)
		terrain:FillCylinder(CFrame.new(origin + offset), height, radius, material)
	end

	-- Encosta submersa e praia (contorno irregular com bolhas ao redor).
	cylinder(Vector3.new(0, -12, 0), 12, 66, Enum.Material.Sand)
	cylinder(Vector3.new(0, -8, 0), 14, 56, Enum.Material.Sand)
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local distance = rng:NextNumber(48, 51)
		cylinder(
			Vector3.new(math.cos(angle) * distance, -8, math.sin(angle) * distance),
			14,
			rng:NextNumber(7, 10),
			Enum.Material.Sand
		)
	end

	-- Grama dominante, com borda irregular. Sem lóbulos na frente (cone de ±45° em +Z): ali fica a
	-- praia natural do píer e do mercado.
	cylinder(Vector3.new(0, -3, 0), 6, 48, GRASS)
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local distance = rng:NextNumber(44, 48)
		local radius = rng:NextNumber(5, 8)
		if not (math.sin(angle) > 0.7 and math.abs(math.cos(angle)) < 0.7) then
			cylinder(Vector3.new(math.cos(angle) * distance, -3, math.sin(angle) * distance), 6, radius, GRASS)
		end
	end

	-- Relevo: colina no fundo à esquerda, rochas no fundo à direita e elevações suaves de grama nas
	-- laterais e no fundo. Todos a mais de ~15 studs dos pontos B1-B8 e das palmeiras.
	terrain:FillBall(origin + Vector3.new(-28, -6, -34), 9, GRASS)
	terrain:FillBall(origin + Vector3.new(30, -3, -36), 5, Enum.Material.Rock)
	for _, bump in { Vector3.new(-40, -5, 16), Vector3.new(40, -5, 20), Vector3.new(14, -5, -40) } do
		terrain:FillBall(origin + bump, 8, GRASS)
	end

	-- Topo: grama; areia na frente (praia do píer) e uma trilha de terra discreta da chegada à praça;
	-- areia úmida junto à água. A altura não muda: só o material da célula do topo.
	Environment.PaintIsland(origin, 68, origin.Y, GRASS, function(x: number, z: number): Enum.Material?
		return Environment.ClearingMaterial(x - origin.X, z - origin.Z)
	end)
end

-- Trilha discreta (X, Z relativos ao centro da ilha): chegada -> praça. Só ela é pintada no início;
-- os caminhos de pedra vêm do projeto "trail" (ProgressVisuals).
local TRAIL: { Vector2 } = {
	Vector2.new(0, 30), Vector2.new(1.5, 23), Vector2.new(-1, 16), Vector2.new(0.5, 9), Vector2.new(0, 2),
}

local function segmentDistance(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- Material do topo para um ponto (X, Z) relativo ao centro de uma ilha, dentro do gramado:
-- Sand na praia da frente (píer e mercado), Ground na trilha; nil = gramado. Só muda o material.
function Environment.ClearingMaterial(dx: number, dz: number): Enum.Material?
	local p = Vector2.new(dx, dz)
	if dz >= 41 and dx >= -22 and dx <= 22 then
		return Enum.Material.Sand -- praia do píer e do mercado
	end
	for index = 1, #TRAIL - 1 do
		if segmentDistance(p, TRAIL[index], TRAIL[index + 1]) <= 1.8 then
			return Enum.Material.Ground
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
		Vector3.new(bridgeEnd - bridgeStart, 5, 12),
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
			shape.Radius * (0.88 + 0.12 * index / stages) + (if index == stages then 4 else 0), -- sem encolher: o topo precisa de grama por baixo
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
	-- Personalidade da Enseada Leste: bosque com uma pequena colina ao norte e uma enseada de pedras
	-- na praia sudeste. Longe de X1-X3 e dos nós de coleta (área plana de ~8 studs).
	terrain:FillBall(center + Vector3.new(0, -4.5, -21), 7, GRASS)
	terrain:FillBall(center + Vector3.new(22, -2, 18), 4, Enum.Material.Rock)
	terrain:FillBall(center + Vector3.new(16, -2, 23), 4, Enum.Material.Rock)
	-- Topo: gramado dominante, trilha de terra estreita da faixa de areia até o centro.
	Environment.PaintIsland(center, shape.Radius + 18, origin.Y, GRASS, function(x: number, z: number): Enum.Material?
		if math.abs(z - center.Z) <= 1.8 and x >= bridgeEnd - 2 and x <= center.X then
			return Enum.Material.Ground
		end
		return nil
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
	-- Esvazia do fundo do mar até acima do gramado: a água só preenche o que está vazio, então a encosta
	-- submersa de areia também precisa sair para o oceano voltar igual ao original.
	local bottom = WATER_TOP - WATER_DEPTH - SEABED_DEPTH - 2
	local top = origin.Y + 16
	terrain:FillBlock(CFrame.new(midX, (bottom + top) / 2, center.Z), Vector3.new(sizeX, top - bottom, half * 2), Enum.Material.Air)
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
