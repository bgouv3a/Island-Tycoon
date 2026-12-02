--!strict
--[[
	Biblioteca de natureza no servidor: carrega os modelos enviados ao Roblox (Shared/Art/NatureAssets),
	prepara um molde de cada e entrega cópias posicionadas.

	- Carregamento: InsertService:LoadAsset de cada asset, em paralelo, uma vez no início do servidor
	  (Preload). Os moldes ficam fora do mundo, em ServerStorage.
	- Preparação: as peças do importador chegam cinza e soltas. Aqui recebem a cor do manifesto,
	  SmoothPlastic, ancoragem e colisão (só os grupos-base e as rochas colidem). O pivô fica no
	  chão, no centro da base (tronco das árvores, base dos veios).
	- Reserva: se um asset não carregar (rede, moderação, Studio sem acesso), Spawn devolve nil e
	  quem chamou usa o modelo antigo gerado por código (Shared/Art/Models). Nada de jogo muda.
	- Contrato com a coleta: Spawn devolve (modelo, base, topo). `base` é a maior peça dos grupos-base
	  (recebe NodeId e prompt); `topo` são as peças que somem durante a recuperação.
]]

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Art = ReplicatedStorage:WaitForChild("Shared").Art
local NatureAssets = require(Art.NatureAssets)
local BuildingAssets = require(Art.BuildingAssets)

-- Natureza e construções/máquinas (Arte 2.0) no mesmo carregador.
local ALL: { [string]: NatureAssets.Asset } = {}
for name, asset in NatureAssets do
	ALL[name] = asset
end
for name, asset in BuildingAssets do
	ALL[name] = asset
end

local NatureLibrary = {}

local LOAD_TIMEOUT_SECONDS = 15
-- Assets cuja peça inteira colide mesmo sem grupo-base (rochas de decoração bloqueiam a passagem).
local SOLID_WITHOUT_BASE: { [string]: boolean } = { rocha_a = true, rocha_b = true, rocha_c = true }
-- Peças funcionais que também colidem (balcão do mercado).
local SOLID_FUNCTIONAL: { [string]: boolean } = { Counter = true }
-- Animação das peças das máquinas no cliente (ProductionController): Blade, Wheel e Log já são
-- animados pelo nome; as demais recebem os atributos genéricos Spin (rad/s no X local) ou Bob.
local SPIN: { [string]: number } = { Saw = 8, Pulley = 3 }
local BOB: { [string]: number } = { Drill = 0.6 }

type Template = { Model: Model }

local templates: { [string]: Template } = {}
local started = false
local finished: { [string]: boolean } = {} -- carregados ou que falharam
local pending = 0
local startedAt = 0

local function inList(list: { string }?, value: string): boolean
	return list ~= nil and table.find(list, value) ~= nil
end

local function prepare(name: string, asset: NatureAssets.Asset, root: Instance): Model?
	local model = Instance.new("Model")
	model.Name = name
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("MeshPart") then
			-- O Blender acrescenta ".001" quando um nome se repete; o contrato usa o nome limpo.
			local clean = string.gsub(descendant.Name, "%.%d+$", "")
			descendant.Name = clean
			local spec = asset.Parts[clean]
			local isBase = spec ~= nil and inList(asset.Base, spec.Group)
			local solid = isBase or SOLID_WITHOUT_BASE[name] == true or SOLID_FUNCTIONAL[clean] == true
			local tier = if asset.Tiers ~= nil then asset.Tiers[clean] else nil
			if tier ~= nil then
				descendant:SetAttribute("MinLevel", tier) -- Models.ApplyLevel mostra/esconde pelo nível
			end
			if SPIN[clean] ~= nil then
				descendant:SetAttribute("Spin", SPIN[clean])
			elseif BOB[clean] ~= nil then
				descendant:SetAttribute("Bob", BOB[clean])
			end
			descendant.Anchored = true
			descendant.Material = Enum.Material.SmoothPlastic
			if spec ~= nil then
				descendant.Color = Color3.fromHex(spec.Color)
				descendant:SetAttribute("Group", spec.Group)
			end
			descendant.CanCollide = solid
			descendant.CanQuery = solid
			descendant.CanTouch = false
			descendant.Parent = model
			count += 1
		end
	end
	if count == 0 then
		model:Destroy()
		return nil
	end
	local primary = model:FindFirstChild("Base")
	if primary ~= nil and primary:IsA("BasePart") then
		model.PrimaryPart = primary
	end

	-- Pivô no chão, no centro dos grupos-base (ou do modelo inteiro).
	local minY, minX, maxX, minZ, maxZ = math.huge, math.huge, -math.huge, math.huge, -math.huge
	local useBase = asset.Base ~= nil
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local group = part:GetAttribute("Group")
			local counts = not useBase or (type(group) == "string" and inList(asset.Base, group))
			local half = part.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = part.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
						minY = math.min(minY, corner.Y)
						if counts then
							minX, maxX = math.min(minX, corner.X), math.max(maxX, corner.X)
							minZ, maxZ = math.min(minZ, corner.Z), math.max(maxZ, corner.Z)
						end
					end
				end
			end
		end
	end
	model.WorldPivot = CFrame.new((minX + maxX) / 2, minY, (minZ + maxZ) / 2)
	return model
end

-- Começa a carregar todos os assets em paralelo, sem esperar. Chame cedo (antes do terreno) para
-- o download correr junto com a geração do mundo.
function NatureLibrary.Start()
	if started then
		return
	end
	started = true
	startedAt = os.clock()
	local storage = Instance.new("Folder")
	storage.Name = "NatureTemplates"
	storage.Parent = ServerStorage

	for name, asset in ALL do
		pending += 1
		task.spawn(function()
			local ok, result = pcall(InsertService.LoadAsset, InsertService, asset.AssetId)
			if ok and result ~= nil then
				local model = prepare(name, asset, result)
				result:Destroy()
				if model ~= nil then
					model.Parent = storage
					templates[name] = { Model = model }
				end
			else
				warn(`[NatureLibrary] Asset {name} ({asset.AssetId}) não carregou; usando o modelo antigo: {tostring(result)}`)
			end
			finished[name] = true
			pending -= 1
		end)
	end
end

-- Garante o carregamento (inicia se preciso) e espera até LOAD_TIMEOUT_SECONDS desde o início.
-- Pode esperar (yield).
function NatureLibrary.Preload()
	NatureLibrary.Start()
	local deadline = startedAt + LOAD_TIMEOUT_SECONDS
	while pending > 0 and os.clock() < deadline do
		task.wait(0.05)
	end
	if pending > 0 then
		warn(`[NatureLibrary] {pending} asset(s) não carregaram a tempo; usando os modelos antigos para eles`)
	end
	local count = 0
	for _ in templates do
		count += 1
	end
	print(`[NatureLibrary] {count} modelos prontos {string.format("%.2f", os.clock() - startedAt)} s após o início do carregamento`)
end

-- Espera só os assets pedidos (carregados ou com falha), até LOAD_TIMEOUT_SECONDS desde o início.
-- Cada parte do mundo espera apenas o que usa, em vez de todos os modelos. Pode esperar (yield).
function NatureLibrary.Await(names: { string })
	NatureLibrary.Start()
	local deadline = startedAt + LOAD_TIMEOUT_SECONDS
	while os.clock() < deadline do
		local ready = true
		for _, name in names do
			if ALL[name] ~= nil and not finished[name] then
				ready = false
				break
			end
		end
		if ready then
			return
		end
		task.wait(0.05)
	end
end

-- Nomes dos assets de natureza (usados pelas ilhas e nós de coleta).
function NatureLibrary.NatureNames(): { string }
	local names = {}
	for name in NatureAssets do
		table.insert(names, name)
	end
	return names
end

function NatureLibrary.Has(name: string): boolean
	return templates[name] ~= nil
end

-- Cópia posicionada de um asset (pivô no chão em `cframe`), com escala opcional.
-- Devolve (modelo, base, topo), ou nil se o asset não estiver carregado.
function NatureLibrary.Spawn(name: string, cframe: CFrame, scale: number?): (Model?, BasePart?, { BasePart })
	local template = templates[name]
	if template == nil then
		return nil, nil, {}
	end
	local model = template.Model:Clone()
	if scale ~= nil and scale ~= 1 then
		model:ScaleTo(scale)
	end
	model:PivotTo(cframe)

	local asset = ALL[name]
	local base: BasePart? = nil
	local baseVolume = -1
	local top: { BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local group = part:GetAttribute("Group")
			if type(group) == "string" and inList(asset.Top, group) then
				table.insert(top, part)
			elseif type(group) == "string" and inList(asset.Base, group) then
				local volume = part.Size.X * part.Size.Y * part.Size.Z
				if volume > baseVolume then
					base, baseVolume = part, volume
				end
			end
		end
	end
	return model, base, top
end

return NatureLibrary
