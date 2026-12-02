--!strict
--[[
	Visitas entre ilhas. Botão "Ilhas" no HUD abre um painel com os outros jogadores que têm ilha
	(nome + "Visitar") e o botão "Voltar para casa". VisitIsland(userId) / ReturnHome() são só
	intenções: VisitResult é a única fonte de verdade das mensagens. Quando o jogador está numa ilha
	alheia, uma etiqueta discreta mostra "Visitando a ilha de X" com o botão "Voltar".
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local Panel = require(script.Parent.Parent.UI.Panel)
local Toast = require(script.Parent.Parent.UI.Toast)
local World = require(script.Parent.Parent.UI.World)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VisitIsland = Remotes:WaitForChild("VisitIsland") :: RemoteEvent
local ReturnHome = Remotes:WaitForChild("ReturnHome") :: RemoteEvent
local VisitResult = Remotes:WaitForChild("VisitResult") :: RemoteEvent

local WIDTH = 360
local HEIGHT = 330
local ROW_HEIGHT = 52
local POLL_SECONDS = 0.6
local ISLAND_RADIUS = 135 -- distância horizontal ao centro para considerar "na ilha"
local PENDING_TIMEOUT = 3

local MESSAGES: { [string]: string } = {
	NotAvailable = "Essa ilha não está disponível.",
	Cooldown = "Espere um instante para viajar de novo.",
	Failed = "Não deu certo. Tente de novo.",
}

local VisitController = {}

local initialized = false
local panel: Panel.Panel? = nil
local scroll: ScrollingFrame? = nil
local statusLabel: TextLabel? = nil
local visitTag: Frame? = nil
local visitText: TextLabel? = nil
local lastKey = ""
local pending = false
local pendingToken = 0

local refreshToken = 0 -- identifica o laço de atualização do painel aberto agora
local function setStatus(text: string, color: Color3?)
	local label = statusLabel
	if label ~= nil then
		label.Text = text
		label.TextColor3 = color or Palette.UiMuted
	end
end

-- Jogadores (exceto o local) que já têm ilha no mundo.
local function visitablePlayers(): { Player }
	local owners: { [number]: boolean } = {}
	local islands = Workspace:FindFirstChild("Islands")
	if islands ~= nil then
		for _, island in islands:GetChildren() do
			local owner = island:GetAttribute("OwnerUserId")
			if type(owner) == "number" then
				owners[owner] = true
			end
		end
	end
	local result: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and owners[player.UserId] == true then
			table.insert(result, player)
		end
	end
	table.sort(result, function(a: Player, b: Player): boolean
		return a.DisplayName < b.DisplayName
	end)
	return result
end

local function release()
	pendingToken += 1
	local token = pendingToken
	task.delay(PENDING_TIMEOUT, function()
		if pending and pendingToken == token then
			pending = false
		end
	end)
end

local function visit(userId: number)
	if pending then
		return
	end
	pending = true
	setStatus("Viajando...")
	VisitIsland:FireServer(userId)
	release()
end

local function goHome()
	if pending then
		return
	end
	pending = true
	setStatus("Voltando...")
	ReturnHome:FireServer()
	release()
end

local function rebuildList(force: boolean)
	local list = scroll
	if list == nil then
		return
	end
	local players = visitablePlayers()
	local ids: { string } = {}
	for _, player in players do
		table.insert(ids, tostring(player.UserId))
	end
	local key = table.concat(ids, ",")
	if key == lastKey and not force then
		return
	end
	lastKey = key
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if #players == 0 then
		local empty = Components.Text(list, "Nenhum amigo com ilha por aqui ainda.", Theme.BodyFont, Palette.UiMuted, 16)
		empty.Size = UDim2.new(1, -8, 0, 40)
		return
	end
	for index, player in players do
		local card = Components.Card(list, ROW_HEIGHT, index)
		local name = Components.Text(card, player.DisplayName, Theme.TitleFont, Palette.UiText, 20)
		name.Position = UDim2.fromOffset(12, 4)
		name.Size = UDim2.new(1, -140, 1, -8)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local go = Theme.Button(card, "Visitar", Palette.UiGood, Palette.UiGoodDark)
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -8, 0.5, 0)
		go.Size = UDim2.fromOffset(112, 40)
		local userId = player.UserId
		go.Activated:Connect(function()
			visit(userId)
		end)
	end
end

-- Dono da ilha em que o jogador está (nil se estiver no mar ou na própria ilha).
local function visitedOwner(): number?
	local root = World.Root()
	local islands = Workspace:FindFirstChild("Islands")
	if root == nil or islands == nil then
		return nil
	end
	local best: Model? = nil
	local bestDistance = ISLAND_RADIUS
	local flat = Vector3.new(1, 0, 1)
	for _, island in islands:GetChildren() do
		if island:IsA("Model") then
			local distance = ((island:GetPivot().Position - root.Position) * flat).Magnitude
			if distance < bestDistance then
				best = island
				bestDistance = distance
			end
		end
	end
	if best == nil then
		return nil
	end
	local owner = best:GetAttribute("OwnerUserId")
	if type(owner) == "number" and owner ~= Players.LocalPlayer.UserId then
		return owner
	end
	return nil
end

local function updateTag()
	local tag = visitTag
	local text = visitText
	if tag == nil or text == nil then
		return
	end
	local owner = visitedOwner()
	if owner == nil then
		tag.Visible = false
		return
	end
	local player = Players:GetPlayerByUserId(owner)
	text.Text = `Visitando a ilha de {if player ~= nil then player.DisplayName else "um amigo"}`
	if not tag.Visible then
		tag.Visible = true
		Theme.Pop(tag, 0.1)
	end
end

local function onVisitResult(result: any, userId: any)
	if type(result) ~= "string" then
		return
	end
	pending = false
	pendingToken += 1
	local current = panel
	if result == "Ok" then
		local player = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
		Toast.Show(
			if player ~= nil then `Visitando a ilha de {player.DisplayName}` else "Boa visita!",
			Palette.UiAccent,
			3
		)
		if current ~= nil then
			current.Close()
		end
	elseif result == "Home" then
		Toast.Show("Bem-vindo de volta!", Palette.UiGood, 3)
		if current ~= nil then
			current.Close()
		end
	else
		local message = MESSAGES[result] or "Não foi possível viajar."
		if current ~= nil and current.IsOpen() then
			setStatus(message, Palette.UiBad)
			current.Shake()
		else
			Toast.Show(message, Palette.UiBad)
		end
	end
end

local function buildPanel()
	local built = Panel.Create({
		Name = "VisitPanel",
		Title = "Ilhas",
		Width = WIDTH,
		Height = HEIGHT,
		CloseDistance = math.huge,
	})
	local body = built.Body

	local holder = Instance.new("Frame")
	holder.Name = "ListHolder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 1, -50 - 26)
	holder.Parent = body
	scroll = Components.ScrollList(holder, 6)

	local status = Components.Text(body, "", Theme.BodyFont, Palette.UiMuted, 14)
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.new(0, 0, 1, -48)
	status.Size = UDim2.new(1, 0, 0, 20)
	statusLabel = status

	local home = Theme.Button(body, "Voltar para casa", Palette.UiAccent, Palette.UiAccentDark)
	home.Name = "Home"
	home.AnchorPoint = Vector2.new(0.5, 1)
	home.Position = UDim2.fromScale(0.5, 1)
	home.Size = UDim2.new(1, -8, 0, 44)
	home.Activated:Connect(goHome)
	panel = built
end

local function open()
	local current = panel
	if current == nil then
		return
	end
	if current.IsOpen() then
		current.Close()
		return
	end
	setStatus("")
	rebuildList(true)
	current.Open(nil)
	-- Um único laço de atualização por abertura: reabrir o painel encerra o laço anterior.
	refreshToken += 1
	local token = refreshToken
	task.spawn(function()
		while current.IsOpen() and token == refreshToken do
			rebuildList(false)
			task.wait(1)
		end
	end)
end

local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "VisitHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	-- Lateral direita, abaixo do cartão de objetivos (o botão do barco fica à esquerda deste).
	local button = Theme.Button(gui, "Ilhas", Palette.UiAccent, Palette.UiAccentDark)
	button.Name = "Islands"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -12, 0.36, 82)
	button.Size = UDim2.fromOffset(92, 36)
	button.Activated:Connect(open)

	-- Etiqueta discreta de visita, logo abaixo dos botões.
	local tag = Instance.new("Frame")
	tag.Name = "VisitTag"
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -12, 0.36, 124)
	tag.Size = UDim2.fromOffset(204, 56)
	tag.BackgroundColor3 = Palette.UiPanel
	tag.BackgroundTransparency = 0.1
	tag.Visible = false
	tag.Parent = gui
	Theme.Corner(tag, UDim.new(0, 12))
	Theme.Stroke(tag, Palette.UiWood, 2)
	local text = Components.Text(tag, "", Theme.BodyFont, Palette.UiText, 14)
	text.Position = UDim2.fromOffset(8, 4)
	text.Size = UDim2.new(1, -16, 0, 22)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local back = Theme.Button(tag, "Voltar", Palette.UiGood, Palette.UiGoodDark)
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -4)
	back.Size = UDim2.new(1, -16, 0, 26)
	back.Activated:Connect(goHome)
	visitTag = tag
	visitText = text

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function VisitController.Init()
	assert(not initialized, "VisitController.Init chamado mais de uma vez")
	initialized = true
	buildPanel()
	buildHud()
	VisitResult.OnClientEvent:Connect(onVisitResult)
	task.spawn(function()
		while true do
			updateTag()
			task.wait(POLL_SECONDS)
		end
	end)
end

return VisitController
