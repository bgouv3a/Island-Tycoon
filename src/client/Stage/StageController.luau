--!strict
--[[
	Painel INFORMATIVO do estágio da ilha: requisitos do próximo estágio (barras) e o que ele libera;
	estágios planejados aparecem como "Em breve". O estágio avança sozinho no servidor (não há botão):
	StageResult("Ok", novoEstágio) só dispara a comemoração, uma vez por estágio.
	Abre pelo selo do cartão de objetivos (StageController.Open).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Audio = require(Shared.Config.Audio)
local Economy = require(Shared.Config.Economy)
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Effects = require(script.Parent.Parent.UI.Effects)
local Panel = require(script.Parent.Parent.UI.Panel)
local Toast = require(script.Parent.Parent.UI.Toast)
local World = require(script.Parent.Parent.UI.World)
local ClientState = require(script.Parent.Parent.State.ClientState)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StageResult = Remotes:WaitForChild("StageResult") :: RemoteEvent

local WIDTH = 400
local HEIGHT = 340

local StageController = {}

local initialized = false
local panel: Panel.Panel? = nil
local subtitle: TextLabel? = nil
local list: ScrollingFrame? = nil
local lastStage = 0

local function clearList()
	local scroll = list
	if scroll == nil then
		return
	end
	for _, child in scroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addLine(scroll: ScrollingFrame, text: string, order: number, color: Color3, font: Enum.Font, size: number)
	local label = Components.Text(scroll, text, font, color, size)
	label.LayoutOrder = order
	label.Size = UDim2.new(1, -8, 0, size + 8)
	label.TextXAlignment = Enum.TextXAlignment.Left
end

local function refresh()
	local current = panel
	local scroll = list
	local sub = subtitle
	local stage = ClientState.GetStage()
	if current == nil or scroll == nil or sub == nil or not current.IsOpen() then
		return
	end
	clearList()
	if stage == nil then
		sub.Text = "Carregando..."
		return
	end
	local nextName = stage.NextName
	local nextDefinition: any = (Economy.Stages :: any)[stage.Current + 1]
	local planned = nextDefinition ~= nil and nextDefinition.Planned == true
	sub.Text = `Agora: {stage.Name}`

	local order = 0
	if nextName ~= nil and planned then
		addLine(scroll, `Próximo: {nextName}`, 1, Palette.UiAccentDark, Theme.TitleFont, 22)
		addLine(scroll, "Em breve!", 2, Palette.UiText, Theme.BodyFont, 18)
	elseif nextName ~= nil then
		order += 1
		addLine(scroll, `Próximo: {nextName}`, order, Palette.UiAccentDark, Theme.TitleFont, 22)
		for _, requirement in stage.Requirements do
			order += 1
			local card = Components.Card(scroll, 50, order)
			local text = Components.Text(card, requirement.Text, Theme.BodyFont, Palette.UiText, 16)
			text.Position = UDim2.fromOffset(10, 3)
			text.Size = UDim2.new(1, -20, 0, 22)
			text.TextXAlignment = Enum.TextXAlignment.Left
			local bar = Components.ProgressBar(card)
			bar.Track.Position = UDim2.new(0, 10, 0, 28)
			bar.Track.Size = UDim2.new(1, -20, 0, 16)
			local done = requirement.Current >= requirement.Target
			bar.Set(
				requirement.Current / math.max(requirement.Target, 1),
				`{math.min(requirement.Current, requirement.Target)}/{requirement.Target}`,
				if done then Palette.UiGood else Palette.UiAccent
			)
		end
		if #stage.Benefits > 0 then
			order += 1
			addLine(scroll, "Libera:", order, Palette.UiWood, Theme.TitleFont, 18)
			for _, benefit in stage.Benefits do
				order += 1
				addLine(scroll, `• {benefit}`, order, Palette.UiText, Theme.BodyFont, 16)
			end
		end
	else
		addLine(scroll, "Sua ilha está no estágio mais alto por enquanto.", 1, Palette.UiText, Theme.BodyFont, 16)
	end
end

local function celebrate(stageNumber: number)
	if stageNumber <= lastStage then
		return
	end
	lastStage = stageNumber
	local definition: any = (Economy.Stages :: any)[stageNumber]
	local name: string = if definition ~= nil then definition.Name else "Nova ilha"
	Toast.Show(`Novo estágio: {name}!`, Palette.UiAccent, 5, true)
	Effects.Sound(Audio.Build, nil)
	local root = World.Root()
	if root ~= nil then
		Effects.Burst(root.Position + Vector3.new(0, 3, 0), Palette.UiAccent, 40, "Sparkle")
		task.delay(0.25, function()
			Effects.Burst(root.Position + Vector3.new(0, 6, 0), Palette.Gold, 30, "Sparkle")
		end)
	end
end

local function onStageResult(result: any, stageNumber: any)
	if result == "Ok" and type(stageNumber) == "number" then
		celebrate(stageNumber)
	end
	refresh()
end

local function buildPanel()
	local built = Panel.Create({
		Name = "StagePanel",
		Title = "Estágio da ilha",
		Width = WIDTH,
		Height = HEIGHT,
		CloseDistance = math.huge,
	})
	local body = built.Body

	local sub = Components.Text(body, "", Theme.TitleFont, Palette.UiWood, 22)
	sub.Size = UDim2.new(1, 0, 0, 28)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	subtitle = sub

	local holder = Instance.new("Frame")
	holder.Name = "ListHolder"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(0, 34)
	holder.Size = UDim2.new(1, 0, 1, -34)
	holder.Parent = body
	list = Components.ScrollList(holder, 6)
	panel = built
end

-- Abre o painel (sem peça de referência: fecha por X ou Esc).
function StageController.Open()
	local current = panel
	if current == nil then
		return
	end
	current.Open(nil)
	refresh()
end

function StageController.Init()
	assert(not initialized, "StageController.Init chamado mais de uma vez")
	initialized = true
	buildPanel()
	ClientState.OnChanged(refresh)
	StageResult.OnClientEvent:Connect(onStageResult)
end

return StageController
