--!strict
--[[
	Seção "Melhoria" do painel de máquina (MachineController) para as construções produtivas.
	Mostra o nível, a produção POR MINUTO atual e a do próximo nível (Amount * 60 / IntervalSeconds),
	a capacidade, o custo (tenho/preciso) e o botão. No nível máximo não há botão: só "Nível máximo".
	A compra é o pedido UpgradeProducer(siteId); custo, saldo, nível e alcance são decididos pelo
	servidor: aqui só se mostra o que a máquina publica (atributos) e a configuração.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Audio = require(Shared.Config.Audio)
local Palette = require(Shared.Art.Palette)
local Popup = require(script.Parent.Parent.UI.Popup)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Effects = require(script.Parent.Parent.UI.Effects)
local Format = require(script.Parent.Parent.UI.Format)
local World = require(script.Parent.Parent.UI.World)
local ResourceController = require(script.Parent.Parent.Resources.ResourceController)
local MachineSection = require(script.Parent.Parent.Machine.MachineSection)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local UpgradeProducer = Remotes:WaitForChild("UpgradeProducer") :: RemoteEvent
local UpgradeResult = Remotes:WaitForChild("UpgradeResult") :: RemoteEvent

local PENDING_TIMEOUT = 3
local WATCHED = { "Level", "MaxLevel", "Amount", "IntervalSeconds", "Capacity" }

type LevelRule = { Amount: number, IntervalSeconds: number, Capacity: number, Cost: { [string]: number }? }
type ProducerRule = { ResourceId: string, Levels: { LevelRule } }

local PRODUCERS: { [string]: ProducerRule } = Gameplay.Production.Producers
local STRUCTURES: { [string]: { Name: string } } = Gameplay.Build.Structures

local MESSAGES: { [string]: string } = {
	MaxLevel = "Esta construção já está no nível máximo.",
	OutOfReach = "Chegue mais perto da máquina para melhorar.",
	NotUpgradable = "Esta construção não pode ser melhorada.",
	NotLoaded = "Seus dados ainda estão carregando. Tente em instantes.",
}

local UpgradeController = {}

local initialized = false
local host: MachineSection.Host? = nil
local block: Frame? = nil
local titleLabel: TextLabel? = nil
local production: TextLabel? = nil
local capacity: TextLabel? = nil
local costRow: Frame? = nil
local action: TextButton? = nil
local currentModel: Model? = nil
local currentSite: string? = nil
local connections: { RBXScriptConnection } = {}
local pending = false
local pendingToken = 0

local function setStatus(text: string, color: Color3?)
	local current = host
	if current ~= nil then
		current.SetStatus(text, color)
	end
end

local function numberAttribute(model: Model, name: string, fallback: number): number
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else fallback
end

-- Produção por minuto: Amount * 60 / IntervalSeconds ("12", "7,5").
local function perMinute(amount: number, intervalSeconds: number): string
	local value = if intervalSeconds > 0 then amount * 60 / intervalSeconds else 0
	local rounded = math.floor(value * 10 + 0.5) / 10
	if rounded == math.floor(rounded) then
		return tostring(math.floor(rounded))
	end
	local text = string.gsub(string.format("%.1f", rounded), "%.", ",")
	return text
end

local function clearCosts()
	local row = costRow
	if row == nil then
		return
	end
	for _, child in row:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

-- Uma pastilha por recurso do custo: ícone e "tenho/preciso", verde se cobre, vermelha se não.
local function addCostChip(row: Frame, resourceId: string, need: number, order: number)
	local chip = Components.ResourceChip(row, resourceId, order, 108, 28)
	chip.Set(math.floor(ResourceController.Get(resourceId)), need)
end

local function refresh()
	local model = currentModel
	local frame = block
	local title = titleLabel
	local productionLabel = production
	local capacityLabel = capacity
	local row = costRow
	local button = action
	if
		model == nil
		or frame == nil
		or title == nil
		or productionLabel == nil
		or capacityLabel == nil
		or row == nil
		or button == nil
	then
		return
	end
	local producerId = model:GetAttribute("Producer")
	local rule = if type(producerId) == "string" then PRODUCERS[producerId] else nil
	if rule == nil then
		return
	end
	local maxLevel = numberAttribute(model, "MaxLevel", #rule.Levels)
	local level = math.clamp(numberAttribute(model, "Level", 1), 1, maxLevel)
	local now = rule.Levels[level]
	local nextRule = if level < maxLevel then rule.Levels[level + 1] else nil

	local nowAmount = numberAttribute(model, "Amount", now.Amount)
	local nowInterval = numberAttribute(model, "IntervalSeconds", now.IntervalSeconds)
	local nowCapacity = numberAttribute(model, "Capacity", now.Capacity)
	local nowText = `{perMinute(nowAmount, nowInterval)}/min`
	if nextRule ~= nil then
		title.Text = `Melhoria: nível {level} → {level + 1}`
		productionLabel.Text = `Produção: {nowText} → {perMinute(nextRule.Amount, nextRule.IntervalSeconds)}/min`
		capacityLabel.Text = `Capacidade: {nowCapacity} → {nextRule.Capacity}`
	else
		title.Text = `Nível máximo ({level}/{maxLevel})`
		productionLabel.Text = `Produção: {nowText}`
		capacityLabel.Text = `Capacidade: {nowCapacity}`
	end

	clearCosts()
	if nextRule == nil then
		-- Nível máximo: sem custo e sem botão.
		row.Visible = false
		button.Visible = false
		title.TextColor3 = Palette.UiGoodDark
		return
	end
	title.TextColor3 = Palette.UiText
	row.Visible = true
	button.Visible = true
	local cost = nextRule.Cost or {}
	local order = 0
	local missing = false
	for _, id in Format.OrderedIds() do
		local need = cost[id]
		if need ~= nil and need > 0 then
			order += 1
			addCostChip(row, id, need, order)
			if ResourceController.Get(id) < need then
				missing = true
			end
		end
	end
	if pending then
		button.Text = "Melhorando..."
		button.Active = false
		Theme.Recolor(button, Palette.UiNeutral, Palette.UiMuted)
	elseif missing then
		button.Text = "Faltam recursos"
		button.Active = true
		Theme.Recolor(button, Palette.UiNeutral, Palette.UiMuted)
	else
		button.Text = `Melhorar para o nível {level + 1}`
		button.Active = true
		Theme.Recolor(button, Palette.UiGood, Palette.UiGoodDark)
	end
end

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function shake()
	local current = host
	if current ~= nil then
		current.Shake()
	end
end

local function press()
	local model = currentModel
	local site = currentSite
	if model == nil or site == nil or pending then
		return
	end
	local producerId = model:GetAttribute("Producer")
	local rule = if type(producerId) == "string" then PRODUCERS[producerId] else nil
	if rule == nil then
		return
	end
	local maxLevel = numberAttribute(model, "MaxLevel", #rule.Levels)
	local level = numberAttribute(model, "Level", 1)
	if level >= maxLevel then
		setStatus(MESSAGES.MaxLevel, Palette.UiBad)
		shake()
		return
	end
	local cost = rule.Levels[level + 1].Cost or {}
	local balances: { [string]: number } = {}
	for _, id in Format.OrderedIds() do
		balances[id] = ResourceController.Get(id)
	end
	local lack = Format.Missing(cost, balances)
	if lack ~= "" then
		setStatus(`Faltam {lack} para melhorar.`, Palette.UiBad)
		shake()
		return
	end
	pending = true
	pendingToken += 1
	local token = pendingToken
	setStatus("Melhorando...")
	refresh()
	UpgradeProducer:FireServer(site)
	task.delay(PENDING_TIMEOUT, function()
		if pending and pendingToken == token then
			pending = false
			refresh()
		end
	end)
end

local function findModelBySite(siteId: string): Model?
	local island = World.FindOwnIsland()
	local builds = if island ~= nil then island:FindFirstChild("Builds") else nil
	if builds == nil then
		return nil
	end
	for _, child in builds:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("SiteId") == siteId then
			return child
		end
	end
	return nil
end

local function onUpgradeResult(siteId: any, result: any, level: any)
	if type(siteId) ~= "string" or type(result) ~= "string" then
		return
	end
	pending = false
	pendingToken += 1
	local model = if currentSite == siteId then currentModel else findModelBySite(siteId)

	if result == "Ok" then
		local newLevel = if type(level) == "number" then level else 0
		local producerId = if model ~= nil then model:GetAttribute("Producer") else nil
		local structure = if type(producerId) == "string" then STRUCTURES[producerId] else nil
		local name = if structure ~= nil then structure.Name else "Máquina"
		setStatus(`{name} nível {newLevel}!`, Palette.UiGoodDark)
		if model ~= nil then
			local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
			if part ~= nil then
				local pivot = model:GetPivot().Position
				Effects.Burst(pivot + Vector3.new(0, 3, 0), Palette.UiAccent, 28, "Sparkle")
				Effects.Burst(pivot + Vector3.new(0, 1, 0), Palette.Sand, 14, "Dust")
				Effects.Sound(Audio.Build, part)
				Popup.Show(part, `{name} nível {newLevel}!`, Palette.UiAccent)
			end
		end
	else
		local text = MESSAGES[result]
		if result == "Insufficient" and model ~= nil then
			local producerId = model:GetAttribute("Producer")
			local rule = if type(producerId) == "string" then PRODUCERS[producerId] else nil
			local nextRule = if rule ~= nil then rule.Levels[numberAttribute(model, "Level", 1) + 1] else nil
			local balances: { [string]: number } = {}
			for _, id in Format.OrderedIds() do
				balances[id] = ResourceController.Get(id)
			end
			local lack = if nextRule ~= nil then Format.Missing(nextRule.Cost or {}, balances) else ""
			text = if lack ~= "" then `Faltam {lack} para melhorar.` else "Recursos insuficientes."
		end
		setStatus(text or "Não foi possível melhorar.", Palette.UiBad)
		shake()
	end
	refresh()
end

-- Cria o bloco de melhoria dentro de `parent` (que o ocupa por inteiro) e devolve a seção.
function UpgradeController.Attach(parent: Frame, machineHost: MachineSection.Host): MachineSection.Section
	host = machineHost
	local frame = Instance.new("Frame")
	frame.Name = "UpgradeBlock"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = parent
	block = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local function line(name: string, order: number, font: Enum.Font, color: Color3, height: number, maxSize: number): TextLabel
		local label = Components.Text(frame, "", font, color, maxSize)
		label.Name = name
		label.LayoutOrder = order
		label.Size = UDim2.new(1, 0, 0, height)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end

	titleLabel = line("Title", 1, Theme.TitleFont, Palette.UiText, 24, 19)
	production = line("Production", 2, Theme.BodyFont, Palette.UiText, 20, 15)
	capacity = line("Capacity", 3, Theme.BodyFont, Palette.UiText, 20, 15)

	local row = Instance.new("Frame")
	row.Name = "Cost"
	row.LayoutOrder = 4
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 28)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Parent = frame
	local costLayout = Instance.new("UIListLayout")
	costLayout.FillDirection = Enum.FillDirection.Horizontal
	costLayout.Wraps = true
	costLayout.Padding = UDim.new(0, 6)
	costLayout.SortOrder = Enum.SortOrder.LayoutOrder
	costLayout.Parent = row
	costRow = row

	local button = Theme.Button(frame, "Melhorar", Palette.UiGood, Palette.UiGoodDark)
	button.Name = "Action"
	button.LayoutOrder = 5
	button.Size = UDim2.new(1, 0, 0, 38)
	button.Activated:Connect(press)
	action = button

	return {
		Show = function(model: Model, siteId: string, _part: BasePart)
			disconnectAll()
			currentModel = model
			currentSite = siteId
			pending = false
			for _, name in WATCHED do
				table.insert(connections, model:GetAttributeChangedSignal(name):Connect(refresh))
			end
			table.insert(connections, ResourceController.OnChanged(refresh))
			refresh()
		end,
		Hide = function()
			disconnectAll()
			currentModel = nil
			currentSite = nil
			pending = false
		end,
		Refresh = refresh,
		SetVisible = function(visible: boolean)
			frame.Visible = visible
		end,
	}
end

function UpgradeController.Init()
	assert(not initialized, "UpgradeController.Init chamado mais de uma vez")
	initialized = true
	UpgradeResult.OnClientEvent:Connect(onUpgradeResult)
end

return UpgradeController
