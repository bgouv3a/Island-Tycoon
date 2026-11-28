--!strict
--[[
	Seção "Abastecer" do painel de máquina (MachineController), para as máquinas que processam
	matéria-prima (Carpintaria). Dois botões: lote pequeno e "Encher". O pedido é
	SupplyProducer(siteId, quantidade); quem decide saldo, espaço e alcance é o servidor.
	SupplyResult é a única fonte de verdade da mensagem. O estado da entrada (Input, InputCapacity,
	Starved...) é mostrado pelo indicador do painel; aqui só ficam as ações.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Audio = require(Shared.Config.Audio)
local Palette = require(Shared.Art.Palette)
local Popup = require(script.Parent.Parent.UI.Popup)
local Theme = require(script.Parent.Parent.UI.Theme)
local Effects = require(script.Parent.Parent.UI.Effects)
local Format = require(script.Parent.Parent.UI.Format)
local ResourceController = require(script.Parent.Parent.Resources.ResourceController)
local MachineSection = require(script.Parent.Parent.Machine.MachineSection)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SupplyProducer = Remotes:WaitForChild("SupplyProducer") :: RemoteEvent
local SupplyResult = Remotes:WaitForChild("SupplyResult") :: RemoteEvent

local SMALL_LOT = 10
local PENDING_TIMEOUT = 3
local ROW_HEIGHT = 38
local WATCHED = { "Input", "InputCapacity", "Stored", "Capacity", "Full", "Starved" }

local PRODUCERS: { [string]: { ResourceId: string, Input: { ResourceId: string, Amount: number }? } } =
	Gameplay.Production.Producers

local MESSAGES: { [string]: string } = {
	InputFull = "A entrada já está cheia.",
	Insufficient = "Você não tem essa quantidade.",
	NoInput = "Esta máquina não recebe matéria-prima.",
	InvalidAmount = "Quantidade inválida.",
	OutOfReach = "Chegue mais perto da máquina.",
	NotLoaded = "Seus dados ainda estão carregando. Tente em instantes.",
}

local SupplyController = {}

local initialized = false
local host: MachineSection.Host? = nil
local smallButton: TextButton? = nil
local fillButton: TextButton? = nil
local currentModel: Model? = nil
local currentSite: string? = nil
local currentPart: BasePart? = nil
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

local function inputId(model: Model): string
	local attribute = model:GetAttribute("InputId")
	if type(attribute) == "string" then
		return attribute
	end
	local producerId = model:GetAttribute("Producer")
	local rule = if type(producerId) == "string" then PRODUCERS[producerId] else nil
	return if rule ~= nil and rule.Input ~= nil then rule.Input.ResourceId else Gameplay.Resources.WoodId
end

local function refresh()
	local model = currentModel
	local small = smallButton
	local fill = fillButton
	if model == nil or small == nil or fill == nil then
		return
	end
	local capacity = numberAttribute(model, "InputCapacity", 0)
	local stored = numberAttribute(model, "Input", 0)
	local space = math.max(capacity - stored, 0)
	local have = math.floor(ResourceController.Get(inputId(model)))

	local lot = math.min(SMALL_LOT, space, have)
	local all = math.min(space, have)
	small.Text = `Abastecer {if lot > 0 then lot else SMALL_LOT}`
	fill.Text = if space <= 0 then "Entrada cheia" else "Encher"
	local canSmall = lot > 0 and not pending
	local canFill = all > 0 and not pending
	small.Active = canSmall
	fill.Active = canFill
	if canSmall then
		Theme.Recolor(small, Palette.UiGood, Palette.UiGoodDark)
	else
		Theme.Recolor(small, Palette.UiNeutral, Palette.UiMuted)
	end
	if canFill then
		Theme.Recolor(fill, Palette.UiAccent, Palette.UiAccentDark)
	else
		Theme.Recolor(fill, Palette.UiNeutral, Palette.UiMuted)
	end
end

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

-- Quanto enviar: o desejado limitado ao espaço da entrada e ao saldo (o servidor revalida).
local function amountFor(wanted: number): number
	local model = currentModel
	if model == nil then
		return 0
	end
	local space = math.max(numberAttribute(model, "InputCapacity", 0) - numberAttribute(model, "Input", 0), 0)
	return math.min(wanted, space, math.floor(ResourceController.Get(inputId(model))))
end

local function supply(wanted: number)
	local site = currentSite
	if site == nil or pending then
		return
	end
	local amount = amountFor(wanted)
	if amount < 1 then
		setStatus("Nada para abastecer.", Palette.UiBad)
		local current = host
		if current ~= nil then
			current.Shake()
		end
		return
	end
	pending = true
	pendingToken += 1
	local token = pendingToken
	setStatus("Abastecendo...")
	refresh()
	SupplyProducer:FireServer(site, amount)
	task.delay(PENDING_TIMEOUT, function()
		if pending and pendingToken == token then
			pending = false
			refresh()
		end
	end)
end

local function onSupplyResult(siteId: any, result: any, moved: any)
	if type(siteId) ~= "string" or type(result) ~= "string" then
		return
	end
	if siteId ~= currentSite then
		return
	end
	pending = false
	pendingToken += 1
	local part = currentPart
	if result == "Ok" and type(moved) == "number" then
		local model = currentModel
		local name = if model ~= nil then Format.Name(inputId(model)) else "matéria-prima"
		setStatus(`Abasteceu {moved} de {name:lower()}.`, Palette.UiGoodDark)
		if part ~= nil and part.Parent ~= nil then
			Popup.Show(part, `+{moved} {name}`, Palette.UiWood)
			Effects.Burst(part.Position + Vector3.new(0, 2, 0), Palette.Plank, 12, "Chips")
			Effects.Sound(Audio.Collect, part)
		end
	else
		setStatus(MESSAGES[result] or "Não foi possível abastecer.", Palette.UiBad)
		local current = host
		if current ~= nil then
			current.Shake()
		end
	end
	refresh()
end

-- Cria a linha de botões dentro de `parent` e devolve a seção para o painel de máquina.
function SupplyController.Attach(parent: Frame, machineHost: MachineSection.Host): MachineSection.Section
	host = machineHost
	local frame = Instance.new("Frame")
	frame.Name = "SupplyRow"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.Visible = false
	frame.Parent = parent

	local small = Theme.Button(frame, "Abastecer 10", Palette.UiGood, Palette.UiGoodDark)
	small.Name = "Small"
	small.Size = UDim2.new(0.5, -3, 1, 0)
	small.Activated:Connect(function()
		supply(SMALL_LOT)
	end)
	smallButton = small

	local fill = Theme.Button(frame, "Encher", Palette.UiAccent, Palette.UiAccentDark)
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(1, 0)
	fill.Position = UDim2.fromScale(1, 0)
	fill.Size = UDim2.new(0.5, -3, 1, 0)
	fill.Activated:Connect(function()
		local model = currentModel
		supply(if model ~= nil then numberAttribute(model, "InputCapacity", 0) else 0)
	end)
	fillButton = fill

	return {
		Show = function(model: Model, siteId: string, part: BasePart)
			disconnectAll()
			currentModel = model
			currentSite = siteId
			currentPart = part
			pending = false
			for _, attribute in WATCHED do
				table.insert(connections, model:GetAttributeChangedSignal(attribute):Connect(refresh))
			end
			table.insert(connections, ResourceController.OnChanged(refresh))
			refresh()
		end,
		Hide = function()
			disconnectAll()
			currentModel = nil
			currentSite = nil
			currentPart = nil
			pending = false
		end,
		Refresh = refresh,
		SetVisible = function(visible: boolean)
			frame.Visible = visible
		end,
	}
end

function SupplyController.Init()
	assert(not initialized, "SupplyController.Init chamado mais de uma vez")
	initialized = true
	SupplyResult.OnClientEvent:Connect(onSupplyResult)
end

return SupplyController
