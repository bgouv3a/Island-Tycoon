--!strict
--[[
	Marcadores discretos dos destinos marítimos (Ilha comercial, Ilha selvagem, Sua ilha): uma placa
	BillboardGui em pixels, por cima de tudo, com nome e distância. Aparece enquanto o jogador pilota
	o barco, ou sempre que o objetivo atual guiar para Commerce, Wild ou Home; o destino do objetivo
	atual fica destacado. Some quando o jogador já está no destino. Só visual e local.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gameplay = require(Shared.Config.Gameplay)
local Palette = require(Shared.Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local World = require(script.Parent.Parent.UI.World)
local ClientState = require(script.Parent.Parent.State.ClientState)
local BoatController = require(script.Parent.BoatController)

local CHECK_SECONDS = 0.2
local MARKER_SIZE = Vector2.new(150, 42)
local HOME_LIFT = 14 -- altura do marcador da própria ilha sobre o centro (studs)
local ARRIVED_PADDING = 10

type Marker = {
	Key: string,
	Gui: BillboardGui,
	Pill: Frame,
	Stroke: UIStroke,
	Name: TextLabel,
	Distance: TextLabel,
	Anchor: BasePart?,
}

local DestinationController = {}

local initialized = false
local markers: { [string]: Marker } = {}
local homeAnchor: Part? = nil

local NAMES: { [string]: string } = {
	Commerce = Gameplay.Regions.Commerce.Name,
	Wild = Gameplay.Regions.Wild.Name,
	Home = "Sua ilha",
}
local ORDER = { "Commerce", "Wild", "Home" }

local function createMarker(key: string): Marker
	local gui = Instance.new("BillboardGui")
	gui.Name = `Destination_{key}`
	gui.Size = UDim2.fromOffset(MARKER_SIZE.X, MARKER_SIZE.Y)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Palette.UiPanel
	pill.BackgroundTransparency = 0.12
	pill.Parent = gui
	Theme.Corner(pill, UDim.new(0.3, 0))
	local stroke = Theme.Stroke(pill, Palette.UiNeutral, 2)

	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(6, 3)
	name.Size = UDim2.new(1, -12, 0, 20)
	name.Font = Theme.TitleFont
	name.TextSize = 16
	name.TextColor3 = Palette.UiText
	name.Text = NAMES[key] or key
	name.Parent = pill

	local distance = Instance.new("TextLabel")
	distance.Name = "Distance"
	distance.BackgroundTransparency = 1
	distance.Position = UDim2.fromOffset(6, 22)
	distance.Size = UDim2.new(1, -12, 0, 16)
	distance.Font = Theme.BodyFont
	distance.TextSize = 13
	distance.TextColor3 = Palette.UiMuted
	distance.Text = ""
	distance.Parent = pill

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return { Key = key, Gui = gui, Pill = pill, Stroke = stroke, Name = name, Distance = distance, Anchor = nil }
end

local function findDestinationPart(kind: string): BasePart?
	local regions = Workspace:FindFirstChild("Regions")
	if regions == nil then
		return nil
	end
	for _, descendant in regions:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:GetAttribute("Destination") == kind then
			return descendant
		end
	end
	return nil
end

-- Âncora (peça local invisível) sobre o centro da ilha própria.
local function ensureHomeAnchor(): BasePart?
	local island = World.FindOwnIsland()
	if island == nil then
		return nil
	end
	local anchor = homeAnchor
	if anchor == nil or anchor.Parent == nil then
		local created = Instance.new("Part")
		created.Name = "HomeMarkerAnchor"
		created.Anchored = true
		created.CanCollide = false
		created.CanQuery = false
		created.CanTouch = false
		created.Transparency = 1
		created.Size = Vector3.one
		created.Parent = Workspace
		homeAnchor = created
		anchor = created
	end
	anchor.Position = island:GetPivot().Position + Vector3.new(0, HOME_LIFT, 0)
	return anchor
end

local function resolveAnchor(key: string): BasePart?
	if key == "Home" then
		return ensureHomeAnchor()
	end
	local marker = markers[key]
	local cached = if marker ~= nil then marker.Anchor else nil
	if cached ~= nil and cached.Parent ~= nil then
		return cached
	end
	return findDestinationPart(key)
end

local function horizontal(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function update()
	local guide = ClientState.Guide()
	local targetKey = if guide == "Commerce" or guide == "Wild" or guide == "Home" then guide else nil
	local visible = BoatController.IsPiloting() or targetKey ~= nil
	local root = World.Root()
	for _, key in ORDER do
		local marker = markers[key]
		if marker == nil then
			continue
		end
		if not visible or root == nil then
			marker.Gui.Enabled = false
			continue
		end
		local anchor = resolveAnchor(key)
		marker.Anchor = anchor
		if anchor == nil then
			marker.Gui.Enabled = false
			continue
		end
		marker.Gui.Adornee = anchor
		local distance = horizontal(root.Position, anchor.Position)
		local arrivedRadius = if key == "Home" then Gameplay.Regions.HomeRadius else (Gameplay.Regions :: any)[key].Radius
		local arrived = distance <= arrivedRadius + ARRIVED_PADDING
		marker.Gui.Enabled = not arrived
		marker.Distance.Text = `{math.floor(distance + 0.5)} m`
		local highlighted = key == targetKey
		marker.Stroke.Color = if highlighted then Palette.UiAccent else Palette.UiNeutral
		marker.Stroke.Thickness = if highlighted then 3 else 2
		marker.Pill.BackgroundTransparency = if highlighted then 0.02 else 0.2
	end
end

function DestinationController.Init()
	assert(not initialized, "DestinationController.Init chamado mais de uma vez")
	initialized = true

	for _, key in ORDER do
		markers[key] = createMarker(key)
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= CHECK_SECONDS then
			elapsed = 0
			update()
		end
	end)
end

return DestinationController
