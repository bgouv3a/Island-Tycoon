--!strict
--[[
	Estilo único e compacto para TODOS os ProximityPrompts do jogo. Cada prompt do Workspace passa a
	Style = Custom (só no cliente) e, ao aparecer (PromptShown), ganha uma pílula pequena com a
	tecla/botão do modo de entrada atual e o texto curto da ação. Toque: a própria pílula é o botão.
	Prompts de segurar mostram o preenchimento na pílula. Os painéis desligam todos os prompts
	via UI/PanelState (ProximityPromptService.Enabled).
	Só interface: quem decide é o servidor.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Palette = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local PanelState = require(script.Parent.Parent.UI.PanelState)

local PILL_HEIGHT = 32
local TOUCH_HEIGHT = 40
local KEY_SIZE = 22
local LIFT_STUDS = 2.5

local GAMEPAD_NAMES: { [string]: string } = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonL1 = "LB",
	ButtonR1 = "RB",
	ButtonL2 = "LT",
	ButtonR2 = "RT",
}

type Shown = {
	Gui: BillboardGui,
	Connections: { RBXScriptConnection },
}

local PromptController = {}

local initialized = false
local shown: { [ProximityPrompt]: Shown } = {}

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string?
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		return GAMEPAD_NAMES[prompt.GamepadKeyCode.Name] or prompt.GamepadKeyCode.Name
	elseif inputType == Enum.ProximityPromptInputType.Keyboard then
		local text = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
		return if text ~= "" then text else prompt.KeyboardKeyCode.Name
	end
	return nil -- toque: sem tecla, a pílula é o botão
end

local function labelText(prompt: ProximityPrompt): string
	return if prompt.ActionText ~= "" then prompt.ActionText else prompt.ObjectText
end

-- O prompt está numa ilha de outro jogador? (regiões compartilhadas não têm dono e continuam visíveis)
local function isForeignIsland(prompt: ProximityPrompt): boolean
	local islands = Workspace:FindFirstChild("Islands")
	if islands == nil then
		return false
	end
	local node: Instance? = prompt
	while node ~= nil and node.Parent ~= islands do
		node = node.Parent
	end
	if node == nil then
		return false
	end
	return node:GetAttribute("OwnerUserId") ~= Players.LocalPlayer.UserId
end

local function hide(prompt: ProximityPrompt)
	local entry = shown[prompt]
	if entry == nil then
		return
	end
	shown[prompt] = nil
	for _, connection in entry.Connections do
		connection:Disconnect()
	end
	entry.Gui:Destroy()
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	hide(prompt)
	if PanelState.AnyOpen() or isForeignIsland(prompt) then
		return
	end
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local height = if touch then TOUCH_HEIGHT else PILL_HEIGHT
	local connections: { RBXScriptConnection } = {}

	local gui = Instance.new("BillboardGui")
	gui.Name = "PromptPill"
	gui.Size = UDim2.fromOffset(260, TOUCH_HEIGHT + 4)
	gui.StudsOffset = Vector3.new(0, LIFT_STUDS, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local parent = prompt.Parent
	if parent ~= nil and (parent:IsA("BasePart") or parent:IsA("Attachment")) then
		gui.Adornee = parent
	end

	local pill = Instance.new("TextButton")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromOffset(0, height)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.AutoButtonColor = false
	pill.Text = ""
	pill.ClipsDescendants = true
	pill.BackgroundColor3 = Palette.UiPanel
	pill.BackgroundTransparency = 0.04
	pill.Parent = gui
	Theme.Corner(pill, UDim.new(0.5, 0))
	Theme.Stroke(pill, Palette.UiAccentDark, 2)

	-- Preenchimento do "segurar".
	local fill = Instance.new("Frame")
	fill.Name = "Hold"
	fill.BackgroundColor3 = Palette.UiAccent
	fill.BackgroundTransparency = 0.45
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 1
	fill.Parent = pill

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = pill
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, if touch then 14 else 5)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = pill

	local key = keyText(prompt, inputType)
	if key ~= nil then
		local badge = Instance.new("Frame")
		badge.Name = "Key"
		badge.LayoutOrder = 1
		badge.ZIndex = 2
		badge.Size = UDim2.fromOffset(math.max(KEY_SIZE, 8 + #key * 8), KEY_SIZE)
		badge.BackgroundColor3 = Palette.UiAccent
		badge.Parent = pill
		Theme.Corner(badge, UDim.new(0.3, 0))
		local keyLabel = Instance.new("TextLabel")
		keyLabel.BackgroundTransparency = 1
		keyLabel.ZIndex = 3
		keyLabel.Size = UDim2.fromScale(1, 1)
		keyLabel.Font = Theme.TitleFont
		keyLabel.TextSize = 15
		keyLabel.TextColor3 = Palette.UiTextLight
		keyLabel.Text = key
		keyLabel.Parent = badge
	end

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.LayoutOrder = 2
	text.ZIndex = 2
	text.BackgroundTransparency = 1
	text.AutomaticSize = Enum.AutomaticSize.X
	text.Size = UDim2.fromOffset(0, height)
	text.Font = Theme.BodyFont
	text.TextSize = 14
	text.TextColor3 = Palette.UiText
	text.TextWrapped = false
	text.Text = labelText(prompt)
	text.Parent = pill

	table.insert(
		connections,
		prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
			text.Text = labelText(prompt)
		end)
	)
	table.insert(
		connections,
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(function()
			text.Text = labelText(prompt)
		end)
	)

	-- Clique/toque na pílula age como o botão do prompt.
	table.insert(
		connections,
		pill.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldBegin()
			end
		end)
	)
	table.insert(
		connections,
		pill.InputEnded:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldEnd()
			end
		end)
	)
	if prompt.HoldDuration > 0 then
		table.insert(
			connections,
			prompt.PromptButtonHoldBegan:Connect(function()
				TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
					:Play()
			end)
		)
		table.insert(
			connections,
			prompt.PromptButtonHoldEnded:Connect(function()
				TweenService:Create(fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(0, 1) }):Play()
			end)
		)
	end

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	shown[prompt] = { Gui = gui, Connections = connections }
end

local function adopt(instance: Instance)
	if instance:IsA("ProximityPrompt") and instance.Style ~= Enum.ProximityPromptStyle.Custom then
		instance.Style = Enum.ProximityPromptStyle.Custom
	end
end

function PromptController.Init()
	assert(not initialized, "PromptController.Init chamado mais de uma vez")
	initialized = true

	for _, descendant in Workspace:GetDescendants() do
		adopt(descendant)
	end
	Workspace.DescendantAdded:Connect(adopt)

	ProximityPromptService.PromptShown:Connect(show)
	ProximityPromptService.PromptHidden:Connect(hide)
	PanelState.OnChanged(function(anyOpen: boolean)
		if anyOpen then
			for prompt in shown do
				hide(prompt)
			end
		end
	end)
end

return PromptController
