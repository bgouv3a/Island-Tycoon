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

local NatureAssets = require(ReplicatedStorage:WaitForChild("Shared").Art.NatureAssets)

local NatureLibrary = {}

local LOAD_TIMEOUT_SECONDS = 15
-- Assets cuja peça inteira colide mesmo sem grupo-base (rochas de decoração bloqueiam a passagem).
local SOLID_WITHOUT_BASE: { [string]: boolean } = { rocha_a = true, rocha_b = true, rocha_c = true }

type Template = { Model: Model }

local templates: { [string]: Template } = {}
local preloaded = false

local function inList(list: { string }?, value: string): boolean
	return list ~= nil and table.find(list, value) ~= nil
end

local function prepare(name: string, asset: NatureAssets.Asset, root: Instance): Model?
	local model = Instance.new("Model")
	model.Name = name
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("MeshPart") then
			local spec = asset.Parts[descendant.Name]
			local isBase = spec ~= nil and inList(asset.Base, spec.Group)
			local solid = isBase or SOLID_WITHOUT_BASE[name] == true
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

-- Carrega todos os assets (em paralelo) e espera até LOAD_TIMEOUT_SECONDS. Pode esperar (yield).
function NatureLibrary.Preload()
	if preloaded then
		return
	end
	preloaded = true
	local storage = Instance.new("Folder")
	storage.Name = "NatureTemplates"
	storage.Parent = ServerStorage

	local pending = 0
	for name, asset in NatureAssets do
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
			pending -= 1
		end)
	end
	local deadline = os.clock() + LOAD_TIMEOUT_SECONDS
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
	if pending > 0 then
		warn(`[NatureLibrary] {pending} asset(s) não carregaram a tempo; usando os modelos antigos para eles`)
	end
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

	local asset = NatureAssets[name]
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
