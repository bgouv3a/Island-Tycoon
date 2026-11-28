--!strict
--[[
	Painel contextual de máquina. O prompt único "MachinePrompt" (na base da máquina, ActionText
	"Gerenciar") abre um painel compacto com o indicador da máquina (entrada e saída, barras, estado)
	e as ações possíveis agora:
	  - Recolher (N): HarvestProduction, via ProductionController.Harvest;
	  - Abastecer: só nas que processam matéria-prima (seção do SupplyController);
	  - Melhorar: custo, produção por minuto atual -> próxima e capacidade (seção do UpgradeController);
	    no nível máximo mostra "Nível máximo" e nenhum botão.
	Quem decide tudo é o servidor; o painel só lê os atributos publicados pela máquina e mostra
	HarvestResult/SupplyResult/UpgradeResult.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Format = require(script.Parent.Parent.UI.Format)
local Panel = require(script.Parent.Parent.UI.Panel)
local World = require(script.Parent.Parent.UI.World)
local ResourceController = require(script.Parent.Parent.Resources.ResourceController)
local ProductionController = require(script.Parent.Parent.Production.ProductionController)
local SupplyController = require(script.Parent.Parent.Supply.SupplyController)
local UpgradeController = require(script.Parent.Parent.Upgrade.UpgradeController)
local MachineSection = require(script.Parent.MachineSection)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local HarvestResult = Remotes:WaitForChild("HarvestResult") :: RemoteEvent

local PROMPT_NAME = "MachinePrompt"
local WIDTH = 480
local HEIGHT = 280
local LEFT_WIDTH = 206
local COLUMN_GAP = 16
local ROW_HEIGHT = 28
local HARVEST_TIMEOUT = 1
local WATCHED = { "Stored", "Capacity", "Full", "Input", "InputCapacity", "Starved", "Level", "MaxLevel", "OutputId", "InputId" }

type ProducerRule = { ResourceId: string, Input: { ResourceId: string, Amount: number }? }
local PRODUCERS: { [string]: ProducerRule } = Gameplay.Production.Producers
local STRUCTURES: { [string]: { Name: string } } = Gameplay.Build.Structures

type StockRow = { Frame: Frame, Slot: Frame, Bar: Components.Bar, ShownId: string? }

local HARVEST_MESSAGES: { [string]: string } = {
	Empty = "Ainda vazio.",
	OutOfReach = "Chegue mais perto da máquina.",
	NotLoaded = "Seus dados ainda estão carregando. Tente em instantes.",
}

local MachineController = {}

local initialized = false
local panel: Panel.Panel? = nil
local statusLabel: TextLabel? = nil
local stateLabel: TextLabel? = nil
local inputRow: StockRow? = nil
local outputRow: StockRow? = nil
local harvestButton: TextButton? = nil
local supplySection: MachineSection.Section? = nil
local upgradeSection: MachineSection.Section? = nil
local currentModel: Model? = nil
local currentSite: string? = nil
local connections: { RBXScriptConnection } = {}
local harvesting = false
local harvestToken = 0

local function setStatus(text: string, color: Color3?)
	local label = statusLabel
	if label ~= nil then
		label.Text = text
		label.TextColor3 = color or Palette.UiMuted
	end
end

local function numberAttribute(model: Model, name: string, fallback: number): number
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else fallback
end

-- Linha de estoque: ícone do recurso e barra com "guardado/capacidade".
local function buildStockRow(parent: Frame, name: string, order: number): StockRow
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.Parent = parent

	local slot = Instance.new("Frame")
	slot.Name = "Slot"
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.fromOffset(ROW_HEIGHT, ROW_HEIGHT)
	slot.Parent = frame

	local bar = Components.ProgressBar(frame)
	bar.Track.AnchorPoint = Vector2.new(0, 0.5)
	bar.Track.Position = UDim2.new(0, ROW_HEIGHT + 6, 0.5, 0)
	bar.Track.Size = UDim2.new(1, -(ROW_HEIGHT + 6), 0, 22)
	Theme.Stroke(bar.Track, Palette.UiPanelDark, 1.5)
	return { Frame = frame, Slot = slot, Bar = bar, ShownId = nil }
end

local function setStockRow(row: StockRow, resourceId: string, value: number, capacity: number, color: Color3)
	if row.ShownId ~= resourceId then
		row.ShownId = resourceId
		for _, child in row.Slot:GetChildren() do
			child:Destroy()
		end
		Components.IconBadge(row.Slot, resourceId, ROW_HEIGHT)
	end
	row.Bar.Set(if capacity > 0 then value / capacity else 0, `{value}/{capacity}`, color)
end

local function refresh()
	local current = panel
	local model = currentModel
	local out = outputRow
	local input = inputRow
	local state = stateLabel
	local harvest = harvestButton
	if current == nil or model == nil or out == nil or input == nil or state == nil or harvest == nil then
		return
	end
	local producerId = model:GetAttribute("Producer")
	local rule = if type(producerId) == "string" then PRODUCERS[producerId] else nil
	if rule == nil then
		return
	end
	local structure = STRUCTURES[producerId :: string]
	local processes = rule.Input ~= nil
	local stored = numberAttribute(model, "Stored", 0)
	local capacity = numberAttribute(model, "Capacity", 0)
	local full = model:GetAttribute("Full") == true
	local starved = model:GetAttribute("Starved") == true

	local maxLevel = numberAttribute(model, "MaxLevel", 1)
	local level = math.clamp(numberAttribute(model, "Level", 1), 1, maxLevel)
	current.Title.Text = `{if structure ~= nil then structure.Name else "Máquina"} · Nível {level}/{maxLevel}`

	local outputId = model:GetAttribute("OutputId")
	setStockRow(
		out,
		if type(outputId) == "string" then outputId else rule.ResourceId,
		stored,
		capacity,
		if full then Palette.UiBad else Palette.UiGood
	)

	input.Frame.Visible = processes
	local inputName = "matéria-prima"
	if processes and rule.Input ~= nil then
		local attribute = model:GetAttribute("InputId")
		local inputId = if type(attribute) == "string" then attribute else rule.Input.ResourceId
		inputName = Format.Name(inputId):lower()
		setStockRow(
			input,
			inputId,
			numberAttribute(model, "Input", 0),
			numberAttribute(model, "InputCapacity", 0),
			if starved then Palette.UiBad else Palette.UiWood
		)
	end

	if full then
		state.Text = `Saída cheia: recolha {Format.Name(rule.ResourceId):lower()}`
		state.TextColor3 = Palette.UiBad
	elseif starved then
		state.Text = `Sem {inputName}: abasteça`
		state.TextColor3 = Palette.UiBad
	else
		state.Text = "Trabalhando"
		state.TextColor3 = Palette.UiGoodDark
	end

	local can = stored > 0 and not harvesting
	harvest.Text = if stored > 0 then `Recolher {stored}` else "Nada a recolher"
	harvest.Active = can
	if can then
		Theme.Recolor(harvest, Palette.UiGood, Palette.UiGoodDark)
	else
		Theme.Recolor(harvest, Palette.UiNeutral, Palette.UiMuted)
	end

	local supply = supplySection
	if supply ~= nil then
		supply.SetVisible(processes)
	end
end

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function onClosed()
	disconnectAll()
	local supply = supplySection
	if supply ~= nil then
		supply.Hide()
	end
	local upgrade = upgradeSection
	if upgrade ~= nil then
		upgrade.Hide()
	end
	currentModel = nil
	currentSite = nil
	harvesting = false
end

local function harvest()
	local site = currentSite
	if site == nil or harvesting then
		return
	end
	harvesting = true
	harvestToken += 1
	local token = harvestToken
	ProductionController.Harvest(site)
	refresh()
	task.delay(HARVEST_TIMEOUT, function()
		if harvesting and harvestToken == token then
			harvesting = false
			refresh()
		end
	end)
end

local function onHarvestResult(siteId: any, result: any, amount: any)
	if siteId ~= currentSite or type(result) ~= "string" then
		return
	end
	harvesting = false
	harvestToken += 1
	if result == "Ok" and type(amount) == "number" then
		setStatus(`Recolheu {amount}.`, Palette.UiGoodDark)
	else
		setStatus(HARVEST_MESSAGES[result] or "Não foi possível recolher.", Palette.UiBad)
		local current = panel
		if current ~= nil then
			current.Shake()
		end
	end
	refresh()
end

local function findProducerModel(part: Instance): Model?
	local node: Instance? = part.Parent
	while node ~= nil do
		if node:IsA("Model") and node:GetAttribute("Producer") ~= nil then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function onPromptTriggered(prompt: ProximityPrompt, player: Player)
	if player ~= Players.LocalPlayer or prompt.Name ~= PROMPT_NAME then
		return
	end
	local part = prompt.Parent
	local current = panel
	local siteId = prompt:GetAttribute("SiteId")
	if part == nil or not part:IsA("BasePart") or current == nil or type(siteId) ~= "string" then
		return
	end
	if not World.IsOwn(part) then
		return
	end
	local model = findProducerModel(part)
	if model == nil then
		return
	end
	disconnectAll()
	currentModel = model
	currentSite = siteId
	harvesting = false
	for _, attribute in WATCHED do
		table.insert(connections, model:GetAttributeChangedSignal(attribute):Connect(refresh))
	end
	setStatus("")
	local supply = supplySection
	if supply ~= nil then
		supply.Show(model, siteId, part)
	end
	local upgrade = upgradeSection
	if upgrade ~= nil then
		upgrade.Show(model, siteId, part)
	end
	current.Open(part)
	refresh()
end

local function buildPanel()
	local built = Panel.Create({
		Name = "MachinePanel",
		Title = "Máquina",
		Width = WIDTH,
		Height = HEIGHT,
		CloseDistance = Gameplay.Production.ReachStuds + 6,
		OnClosed = onClosed,
	})
	local body = built.Body

	local left = Instance.new("Frame")
	left.Name = "Left"
	left.BackgroundTransparency = 1
	left.Size = UDim2.new(0, LEFT_WIDTH, 1, -26)
	left.Parent = body
	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 6)
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Parent = left

	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.Position = UDim2.fromOffset(LEFT_WIDTH + COLUMN_GAP, 0)
	right.Size = UDim2.new(1, -(LEFT_WIDTH + COLUMN_GAP), 1, -26)
	right.Parent = body

	inputRow = buildStockRow(left, "Input", 1)
	outputRow = buildStockRow(left, "Output", 2)

	local state = Components.Text(left, "", Theme.TitleFont, Palette.UiGoodDark, 16)
	state.Name = "State"
	state.LayoutOrder = 3
	state.Size = UDim2.new(1, 0, 0, 20)
	state.TextXAlignment = Enum.TextXAlignment.Left
	stateLabel = state

	local harvestAction = Theme.Button(left, "Recolher", Palette.UiGood, Palette.UiGoodDark)
	harvestAction.Name = "Harvest"
	harvestAction.LayoutOrder = 4
	harvestAction.Size = UDim2.new(1, 0, 0, 38)
	harvestAction.Activated:Connect(harvest)
	harvestButton = harvestAction

	local status = Components.Text(body, "", Theme.BodyFont, Palette.UiMuted, 14)
	status.Name = "Status"
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.fromScale(0, 1)
	status.Size = UDim2.new(1, 0, 0, 22)
	statusLabel = status

	local machineHost: MachineSection.Host = {
		SetStatus = setStatus,
		Shake = function()
			built.Shake()
		end,
	}
	local supply = SupplyController.Attach(left, machineHost)
	local supplyFrame = left:FindFirstChild("SupplyRow")
	if supplyFrame ~= nil and supplyFrame:IsA("GuiObject") then
		supplyFrame.LayoutOrder = 5
	end
	supplySection = supply
	upgradeSection = UpgradeController.Attach(right, machineHost)
	panel = built
end

function MachineController.Init()
	assert(not initialized, "MachineController.Init chamado mais de uma vez")
	initialized = true

	buildPanel()
	ResourceController.OnChanged(function()
		local current = panel
		if current ~= nil and current.IsOpen() then
			refresh()
		end
	end)
	HarvestResult.OnClientEvent:Connect(onHarvestResult)
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)
end

return MachineController
