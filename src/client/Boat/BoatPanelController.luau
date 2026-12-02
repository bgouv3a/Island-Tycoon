--!strict
--[[
	Painel do barco (prompt "BoatPrompt" no fim do píer) e botão compacto "Barco" no HUD.
	Sem barco: mostra preço (tenho/preciso), estágio exigido e "Comprar" (BuyBoat). Com barco:
	"Chamar / Trazer barco" (CallBoat). O botão do HUD chama o barco de qualquer lugar.
	Quem decide compra, estágio, alcance e tempo de espera é o servidor; BoatResult é a única fonte
	de verdade das mensagens. O cliente só sabe que tem barco pela presença dele em workspace.Boats
	(ou por AlreadyOwned/Ok do servidor).
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Gameplay = require(Shared.Config.Gameplay)
local Audio = require(Shared.Config.Audio)
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Effects = require(script.Parent.Parent.UI.Effects)
local Format = require(script.Parent.Parent.UI.Format)
local Panel = require(script.Parent.Parent.UI.Panel)
local Toast = require(script.Parent.Parent.UI.Toast)
local World = require(script.Parent.Parent.UI.World)
local ResourceController = require(script.Parent.Parent.Resources.ResourceController)
local ClientState = require(script.Parent.Parent.State.ClientState)
local BoatController = require(script.Parent.BoatController)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BuyBoat = Remotes:WaitForChild("BuyBoat") :: RemoteEvent
local CallBoat = Remotes:WaitForChild("CallBoat") :: RemoteEvent
local BoatResult = Remotes:WaitForChild("BoatResult") :: RemoteEvent

local BOAT_ID = "Skiff"
local DEFINITION = Economy.Boats[BOAT_ID]
local WIDTH = 380
local HEIGHT = 250
local PENDING_TIMEOUT = 3

local BUY_MESSAGES: { [string]: string } = {
	AlreadyOwned = "Você já tem um barco.",
	StageLocked = "Libere o estágio exigido primeiro.",
	OutOfReach = "Chegue mais perto do fim do píer.",
	Insufficient = "Faltam recursos para o barco.",
	NotOwner = "Este píer não é da sua ilha.",
	NotLoaded = "Seus dados ainda estão carregando. Tente em instantes.",
}

local CALL_MESSAGES: { [string]: string } = {
	NotOwned = "Você ainda não tem um barco.",
	NotLoaded = "Seus dados ainda estão carregando. Tente em instantes.",
	Recovered = "O vigia trouxe seu barco de volta ao píer.",
	Ok = "Barco no píer.",
}

local BoatPanelController = {}

local initialized = false
local panel: Panel.Panel? = nil
local buyBlock: Frame? = nil
local ownedBlock: Frame? = nil
local chips: { { Id: string, Need: number, Chip: Components.Chip } } = {}
local stageLabel: TextLabel? = nil
local buyButton: TextButton? = nil
local callButton: TextButton? = nil
local statusLabel: TextLabel? = nil
local hudButton: TextButton? = nil
local owned = false
local pending = false
local pendingToken = 0
local lastCallAt = -math.huge

local function setStatus(text: string, color: Color3?)
	local label = statusLabel
	if label ~= nil then
		label.Text = text
		label.TextColor3 = color or Palette.UiMuted
	end
end

local function hasBoat(): boolean
	return owned or World.FindOwnBoat() ~= nil
end

local function stageOk(): boolean
	return ClientState.StageIndex() >= DEFINITION.RequiredStage
end

local function canAfford(): boolean
	for _, item in chips do
		if ResourceController.Get(item.Id) < item.Need then
			return false
		end
	end
	return true
end

local function refresh()
	local current = panel
	local buyFrame = buyBlock
	local own = ownedBlock
	local button = buyButton
	local call = callButton
	local stage = stageLabel
	local hud = hudButton
	if current == nil or buyFrame == nil or own == nil or button == nil or call == nil or stage == nil then
		return
	end
	local has = hasBoat()
	if hud ~= nil then
		hud.Visible = has and not BoatController.IsPiloting()
	end
	buyFrame.Visible = not has
	own.Visible = has
	if has then
		call.Text = if World.FindOwnBoat() ~= nil then "Trazer barco" else "Chamar barco"
		call.Active = not pending
		Theme.Recolor(call, if pending then Palette.UiNeutral else Palette.UiGood, if pending then Palette.UiMuted else Palette.UiGoodDark)
		return
	end
	for _, item in chips do
		item.Chip.Set(math.floor(ResourceController.Get(item.Id)), item.Need)
	end
	local ok = stageOk()
	local stageName = Economy.Stages[DEFINITION.RequiredStage].Name
	stage.Text = if ok then `Estágio: {stageName} (liberado)` else `Exige o estágio: {stageName}`
	stage.TextColor3 = if ok then Palette.UiGoodDark else Palette.UiBad
	local ready = ok and canAfford() and not pending
	button.Text = if pending then "Construindo..." else "Comprar"
	button.Active = not pending
	Theme.Recolor(button, if ready then Palette.UiGood else Palette.UiNeutral, if ready then Palette.UiGoodDark else Palette.UiMuted)
end

local function release(token: number)
	task.delay(PENDING_TIMEOUT, function()
		if pending and pendingToken == token then
			pending = false
			refresh()
		end
	end)
end

local function buy()
	if pending then
		return
	end
	local balances: { [string]: number } = {}
	for _, id in Format.OrderedIds() do
		balances[id] = ResourceController.Get(id)
	end
	local lack = Format.Missing(DEFINITION.Price :: { [string]: number }, balances)
	local current = panel
	if not stageOk() then
		setStatus("Libere o estágio exigido primeiro.", Palette.UiBad)
		if current ~= nil then
			current.Shake()
		end
		return
	end
	if lack ~= "" then
		setStatus(`Faltam {lack}.`, Palette.UiBad)
		if current ~= nil then
			current.Shake()
		end
		return
	end
	pending = true
	pendingToken += 1
	setStatus("Construindo...")
	refresh()
	BuyBoat:FireServer(BOAT_ID)
	release(pendingToken)
end

local function call()
	if pending then
		return
	end
	pending = true
	pendingToken += 1
	setStatus("Chamando o barco...")
	refresh()
	CallBoat:FireServer()
	release(pendingToken)
end

local function cooldownText(): string
	local left = math.ceil(DEFINITION.RecoverCooldownSeconds - (os.clock() - lastCallAt))
	return if left > 0 then `Aguarde {left} s para chamar de novo.` else "Aguarde um instante para chamar de novo."
end

local function onBoatResult(action: any, result: any)
	if type(action) ~= "string" or type(result) ~= "string" then
		return
	end
	pending = false
	pendingToken += 1
	local current = panel
	local text: string
	local good = false
	if action == "Buy" then
		if result == "Ok" then
			owned = true
			good = true
			text = "Barco construído! Ele espera no píer."
			Effects.Sound(Audio.Build, nil)
			Toast.Show(text, Palette.UiGood, 4)
		else
			if result == "AlreadyOwned" then
				owned = true
			end
			text = BUY_MESSAGES[result] or "Não foi possível construir o barco."
		end
	else
		if result == "Ok" or result == "Recovered" then
			lastCallAt = os.clock()
			good = true
		elseif result == "NotOwned" then
			owned = false
		end
		text = if result == "Cooldown" then cooldownText() else (CALL_MESSAGES[result] or "Não foi possível chamar o barco.")
		if result == "Cooldown" or result == "Recovered" or (current == nil or not current.IsOpen()) then
			Toast.Show(text, if good then Palette.UiGood else Palette.UiAccentDark, 3)
		end
	end
	setStatus(text, if good then Palette.UiGoodDark else Palette.UiBad)
	if not good and current ~= nil and current.IsOpen() then
		current.Shake()
	end
	refresh()
end

local function buildPanel()
	local built = Panel.Create({
		Name = "BoatPanel",
		Title = DEFINITION.Name,
		Width = WIDTH,
		Height = HEIGHT,
		CloseDistance = Gameplay.Boat.BuyReachStuds + 6,
	})
	local body = built.Body

	-- Sem barco: preço, estágio e comprar.
	local buyFrame = Instance.new("Frame")
	buyFrame.Name = "Buy"
	buyFrame.BackgroundTransparency = 1
	buyFrame.Size = UDim2.new(1, 0, 1, -24)
	buyFrame.Parent = body
	local caption = Components.Text(buyFrame, "Preço", Theme.BodyFont, Palette.UiMuted, 15)
	caption.Size = UDim2.new(1, 0, 0, 20)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	local row = Components.ChipRow(buyFrame, 34)
	row.Position = UDim2.fromOffset(0, 24)
	local order = 0
	for _, id in Format.OrderedIds() do
		local need = (DEFINITION.Price :: { [string]: number })[id]
		if need ~= nil and need > 0 then
			order += 1
			local chip = Components.ResourceChip(row, id, order, 112, 34)
			table.insert(chips, { Id = id, Need = need, Chip = chip })
		end
	end
	local stage = Components.Text(buyFrame, "", Theme.TitleFont, Palette.UiGoodDark, 17)
	stage.Position = UDim2.fromOffset(0, 66)
	stage.Size = UDim2.new(1, 0, 0, 24)
	stage.TextXAlignment = Enum.TextXAlignment.Left
	stageLabel = stage
	local buyAction = Theme.Button(buyFrame, "Comprar", Palette.UiGood, Palette.UiGoodDark)
	buyAction.Name = "Buy"
	buyAction.Position = UDim2.fromOffset(0, 98)
	buyAction.Size = UDim2.new(1, 0, 0, 48)
	buyAction.Activated:Connect(buy)
	buyButton = buyAction
	buyBlock = buyFrame

	-- Com barco: chamar / trazer.
	local ownFrame = Instance.new("Frame")
	ownFrame.Name = "Owned"
	ownFrame.BackgroundTransparency = 1
	ownFrame.Size = UDim2.new(1, 0, 1, -24)
	ownFrame.Visible = false
	ownFrame.Parent = body
	local info = Components.Text(ownFrame, "Seu barco espera no píer. Sente no leme para navegar.", Theme.BodyFont, Palette.UiText, 16)
	info.Size = UDim2.new(1, 0, 0, 44)
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextYAlignment = Enum.TextYAlignment.Top
	local callAction = Theme.Button(ownFrame, "Chamar barco", Palette.UiGood, Palette.UiGoodDark)
	callAction.Name = "Call"
	callAction.Position = UDim2.fromOffset(0, 56)
	callAction.Size = UDim2.new(1, 0, 0, 48)
	callAction.Activated:Connect(call)
	callButton = callAction
	ownedBlock = ownFrame

	local status = Components.Text(body, "", Theme.BodyFont, Palette.UiMuted, 14)
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.fromScale(0, 1)
	status.Size = UDim2.new(1, 0, 0, 22)
	statusLabel = status
	panel = built
end

local function buildHudButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BoatHudButton"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	-- Lateral direita, abaixo do cartão de objetivos, à esquerda do botão "Ilhas".
	local button = Theme.Button(gui, "Barco", Palette.UiAccent, Palette.UiAccentDark)
	button.Name = "Boat"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -112, 0.36, 82)
	button.Size = UDim2.fromOffset(92, 36)
	button.Visible = false
	button.Activated:Connect(call)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	hudButton = button
end

local function onPromptTriggered(prompt: ProximityPrompt, player: Player)
	if player ~= Players.LocalPlayer or prompt.Name ~= "BoatPrompt" then
		return
	end
	local part = prompt.Parent
	local current = panel
	if part == nil or not part:IsA("BasePart") or current == nil then
		return
	end
	if not World.IsOwn(part) then
		Toast.Show("Este píer é de outro jogador.", Palette.UiAccentDark, 2.5)
		return
	end
	pending = false
	setStatus("")
	current.Open(part)
	refresh()
end

function BoatPanelController.Init()
	assert(not initialized, "BoatPanelController.Init chamado mais de uma vez")
	initialized = true

	buildPanel()
	buildHudButton()
	ResourceController.OnChanged(refresh)
	ClientState.OnChanged(refresh)
	BoatResult.OnClientEvent:Connect(onBoatResult)
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

	-- O botão do HUD aparece quando o barco existe e some enquanto se pilota.
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= 0.5 then
			elapsed = 0
			local hud = hudButton
			if hud ~= nil then
				hud.Visible = hasBoat() and not BoatController.IsPiloting()
			end
		end
	end)
end

return BoatPanelController
