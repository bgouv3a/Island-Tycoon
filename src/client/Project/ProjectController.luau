--!strict
--[[
	Reconstruções da ilha. O prompt "ProjectPrompt" (ponto em Progresso) só abre um painel compacto
	com o nome, o custo (tenho/preciso) e o botão "Reconstruir" -> BuildProject(projectId).
	ProjectResult é a única fonte de verdade: em Ok há comemoração curta (partículas, som, aviso);
	nos demais, mensagem clara. Quem decide custo, estágio e alcance é o servidor.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Audio = require(Shared.Config.Audio)
local Economy = require(Shared.Config.Economy)
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Effects = require(script.Parent.Parent.UI.Effects)
local Format = require(script.Parent.Parent.UI.Format)
local Panel = require(script.Parent.Parent.UI.Panel)
local Toast = require(script.Parent.Parent.UI.Toast)
local World = require(script.Parent.Parent.UI.World)
local ResourceController = require(script.Parent.Parent.Resources.ResourceController)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BuildProject = Remotes:WaitForChild("BuildProject") :: RemoteEvent
local ProjectResult = Remotes:WaitForChild("ProjectResult") :: RemoteEvent

local WIDTH = 340
local HEIGHT = 230
local PENDING_TIMEOUT = 3
local CLOSE_DISTANCE = 24

type ProjectDefinition = { Name: string, Stage: number, Cost: { [string]: number } }
local PROJECTS: { [string]: ProjectDefinition } = Economy.Projects :: any

local DONE_TEXT: { [string]: string } = {
	pier = "Píer reconstruído!",
	trail = "Caminhos abertos!",
	garden = "Jardim florido!",
	market = "Mercado do porto aberto!",
}

local MESSAGES: { [string]: string } = {
	AlreadyDone = "Isso já foi reconstruído.",
	StageLocked = "Ainda não liberado. Avance de estágio!",
	OutOfReach = "Chegue mais perto do ponto.",
	NotOwner = "Esta ilha não é sua.",
	UnknownProject = "Reconstrução inválida.",
	NotLoaded = "Seus dados ainda estão carregando.",
}

local ProjectController = {}

local initialized = false
local panel: Panel.Panel? = nil
local statusLabel: TextLabel? = nil
local button: TextButton? = nil
local chipRow: Frame? = nil
local chips: { { Id: string, Need: number, Chip: Components.Chip } } = {}
local currentId: string? = nil
local currentPoint: Vector3? = nil
local pending = false
local pendingToken = 0

local function setStatus(text: string, color: Color3?)
	local label = statusLabel
	if label ~= nil then
		label.Text = text
		label.TextColor3 = color or Palette.UiMuted
	end
end

local function balances(): { [string]: number }
	local result: { [string]: number } = {}
	for _, id in Format.OrderedIds() do
		result[id] = ResourceController.Get(id)
	end
	return result
end

local function canPay(definition: ProjectDefinition): boolean
	return Format.Missing(definition.Cost, balances()) == ""
end

local function refresh()
	local current = panel
	local action = button
	local id = currentId
	if current == nil or action == nil or id == nil or not current.IsOpen() then
		return
	end
	local definition = PROJECTS[id]
	if definition == nil then
		return
	end
	for _, item in chips do
		item.Chip.Set(ResourceController.Get(item.Id), item.Need)
	end
	if pending then
		action.Text = "Reconstruindo..."
		action.Active = false
		Theme.Recolor(action, Palette.UiNeutral, Palette.UiMuted)
	elseif canPay(definition) then
		action.Text = "Reconstruir"
		action.Active = true
		Theme.Recolor(action, Palette.UiGood, Palette.UiGoodDark)
	else
		action.Text = "Faltam recursos"
		action.Active = false
		Theme.Recolor(action, Palette.UiNeutral, Palette.UiMuted)
	end
end

local function rebuildChips(definition: ProjectDefinition)
	local row = chipRow
	if row == nil then
		return
	end
	for _, child in row:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	table.clear(chips)
	local order = 0
	for _, id in Format.OrderedIds() do
		local need = definition.Cost[id]
		if need ~= nil and need > 0 then
			order += 1
			table.insert(chips, { Id = id, Need = need, Chip = Components.ResourceChip(row, id, order, 120, 34) })
		end
	end
end

local function press()
	local current = panel
	local id = currentId
	if current == nil or id == nil or pending then
		return
	end
	local definition = PROJECTS[id]
	if definition == nil then
		return
	end
	if not canPay(definition) then
		setStatus(`Faltam {Format.Missing(definition.Cost, balances())}`, Palette.UiBad)
		current.Shake()
		return
	end
	pending = true
	pendingToken += 1
	local token = pendingToken
	setStatus("")
	refresh()
	BuildProject:FireServer(id)
	task.delay(PENDING_TIMEOUT, function()
		if pending and pendingToken == token then
			pending = false
			refresh()
		end
	end)
end

local function celebrate(projectId: string, point: Vector3?)
	local at = point
	if at == nil then
		local root = World.Root()
		at = if root ~= nil then root.Position else nil
	end
	if at ~= nil then
		local base: Vector3 = at
		Effects.Burst(base + Vector3.new(0, 3, 0), Palette.UiAccent, 30, "Sparkle")
		Effects.Burst(base + Vector3.new(0, 1, 0), Palette.UiWood, 14, "Chips")
		task.delay(0.2, function()
			Effects.Burst(base + Vector3.new(0, 6, 0), Palette.Gold, 20, "Sparkle")
		end)
	end
	Effects.Sound(Audio.Build, nil)
	Toast.Show(DONE_TEXT[projectId] or "Reconstruído!", Palette.UiGood, 3.5)
end

local function onResult(projectId: any, result: any)
	if type(projectId) ~= "string" or type(result) ~= "string" then
		return
	end
	pending = false
	pendingToken += 1
	local current = panel
	if result == "Ok" then
		celebrate(projectId, currentPoint)
		if current ~= nil then
			current.Close()
		end
		return
	end
	local text = MESSAGES[result]
	if result == "Insufficient" then
		local definition = PROJECTS[projectId]
		local lack = if definition ~= nil then Format.Missing(definition.Cost, balances()) else ""
		text = if lack ~= "" then `Faltam {lack}` else "Recursos insuficientes."
	end
	local message = text or "Não foi possível reconstruir."
	setStatus(message, Palette.UiBad)
	if current ~= nil and current.IsOpen() then
		current.Shake()
	else
		Toast.Show(message, Palette.UiBad)
	end
	refresh()
end

local function buildPanel()
	local built = Panel.Create({
		Name = "ProjectPanel",
		Title = "Reconstruir",
		Width = WIDTH,
		Height = HEIGHT,
		CloseDistance = CLOSE_DISTANCE,
		OnClosed = function()
			pending = false
		end,
	})
	local body = built.Body

	local row = Components.ChipRow(body, 76)
	row.Position = UDim2.fromOffset(0, 4)
	chipRow = row

	local status = Components.Text(body, "", Theme.BodyFont, Palette.UiMuted, 14)
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.new(0, 0, 1, -56)
	status.Size = UDim2.new(1, 0, 0, 20)
	statusLabel = status

	local action = Theme.Button(body, "Reconstruir", Palette.UiGood, Palette.UiGoodDark)
	action.Name = "Rebuild"
	action.AnchorPoint = Vector2.new(0.5, 1)
	action.Position = UDim2.fromScale(0.5, 1)
	action.Size = UDim2.new(1, -8, 0, 50)
	action.Activated:Connect(press)
	button = action
	panel = built
end

local function onPromptTriggered(prompt: ProximityPrompt, player: Player)
	if player ~= Players.LocalPlayer or prompt.Name ~= "ProjectPrompt" then
		return
	end
	local part = prompt.Parent
	local current = panel
	local id = prompt:GetAttribute("ProjectId")
	if part == nil or not part:IsA("BasePart") or current == nil or type(id) ~= "string" then
		return
	end
	local definition = PROJECTS[id]
	if definition == nil or not World.IsOwn(part) then
		return
	end
	currentId = id
	currentPoint = part.Position
	pending = false
	current.Title.Text = definition.Name
	rebuildChips(definition)
	setStatus("")
	current.Open(part)
	refresh()
end

function ProjectController.Init()
	assert(not initialized, "ProjectController.Init chamado mais de uma vez")
	initialized = true
	buildPanel()
	ResourceController.OnChanged(refresh)
	ProjectResult.OnClientEvent:Connect(onResult)
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)
end

return ProjectController
