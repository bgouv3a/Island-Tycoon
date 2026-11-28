--!strict
--[[
	Pilotagem do barco do próprio jogador. Quando o jogador local está no leme (VehicleSeat "Helm") do
	barco com o seu OwnerUserId, o servidor entrega a física do casco ao cliente; aqui, num único
	Heartbeat, a intenção do ControlModule (teclado, toque ou gamepad) vira velocidade e curva:
	aceleração suave até MaxSpeed, desaceleração natural, ré mais lenta e curva proporcional à velocidade.
	O resultado é escrito em Drive (LinearVelocity) e Turn (AngularVelocity) do casco.
	Também cuida da esteira e da espuma (partículas locais) e do HUD: velocidade, "Sair" e dica de controles.
	Nada aqui concede ou valida nada: o servidor só confia a física, e vigia o barco.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Palette = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Art.Palette)
local Theme = require(script.Parent.Parent.UI.Theme)
local Components = require(script.Parent.Parent.UI.Components)
local PanelState = require(script.Parent.Parent.UI.PanelState)
local InputModeController = require(script.Parent.Parent.Input.InputModeController)

local PILOT_KEY = "BoatPilot"
local REVERSE_FACTOR = 0.4 -- ré: fração da velocidade máxima
local COAST_FACTOR = 0.55 -- desaceleração natural (fração da aceleração)
local BRAKE_FACTOR = 1.6 -- inverter o sentido freia mais forte
local STEER_SMOOTH = 6 -- suavização da curva (1/s)
local LEVEL_GAIN = 3 -- correção de adernamento (só reequilibra, não balança)
local WATER_PULL = 4 -- ganho vertical para manter o casco na linha da água
local SYNC_SLACK = 8 -- quanto a velocidade pedida pode passar da real (colisões não acumulam)
local TIP_SECONDS = 10
local WAKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local WAKE_MAX_RATE = 16
local FOAM_MAX_RATE = 9

type Fx = { Model: Model, Wake: ParticleEmitter, FoamLeft: ParticleEmitter, FoamRight: ParticleEmitter }

local BoatController = {}

local initialized = false
local controls: any = nil
local controlsMissing = false
local boat: Model? = nil
local hull: BasePart? = nil
local drive: LinearVelocity? = nil
local turn: AngularVelocity? = nil
local fx: Fx? = nil
local speed = 0
local yawRate = 0
local pilotStart = 0

local hud: Frame? = nil
local speedBar: Components.Bar? = nil
local tipLabel: TextLabel? = nil

local function numberAttribute(instance: Instance, name: string, fallback: number): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else fallback
end

local function tipText(): string
	local mode = InputModeController.GetCurrent()
	if mode == "Touch" then
		return "Use o direcional: para frente acelera, para os lados vira"
	elseif mode == "Gamepad" then
		return "Analógico esquerdo: acelerar, ré e virar"
	end
	return "W acelera, S ré, A e D viram"
end

local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BoatHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -14)
	holder.Size = UDim2.fromOffset(300, 70)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = holder

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 38)
	row.Parent = holder

	local panel = Instance.new("Frame")
	panel.Name = "Speed"
	panel.Size = UDim2.new(1, -96, 1, 0)
	panel.BackgroundColor3 = Palette.UiPanel
	panel.Parent = row
	Theme.Corner(panel, UDim.new(0.5, 0))
	Theme.Stroke(panel, Palette.UiAccentDark, 2.5)
	Theme.Padding(panel, 6)
	local bar = Components.ProgressBar(panel)
	bar.Track.Size = UDim2.fromScale(1, 1)
	speedBar = bar

	local exit = Theme.Button(row, "Sair", Palette.UiBad, Color3.fromRGB(176, 60, 54))
	exit.Name = "Exit"
	exit.AnchorPoint = Vector2.new(1, 0)
	exit.Position = UDim2.fromScale(1, 0)
	exit.Size = UDim2.fromOffset(88, 38)
	exit.Activated:Connect(function()
		local character = Players.LocalPlayer.Character
		local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid ~= nil then
			humanoid.Sit = false
			humanoid.Jump = true
		end
	end)

	local tip = Instance.new("TextLabel")
	tip.Name = "Tip"
	tip.BackgroundTransparency = 1
	tip.Position = UDim2.fromOffset(0, 42)
	tip.Size = UDim2.new(1, 0, 0, 22)
	tip.Font = Theme.BodyFont
	tip.TextSize = 14
	tip.TextColor3 = Palette.UiTextLight
	tip.TextStrokeColor3 = Palette.UiPanelDark
	tip.TextStrokeTransparency = 0.2
	tip.Text = tipText()
	tip.Parent = holder
	tipLabel = tip

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	hud = holder
end

local function newEmitter(parent: Attachment, name: string, rate: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = WAKE_TEXTURE
	emitter.Color = ColorSequence.new(Color3.fromRGB(240, 252, 255))
	emitter.LightEmission = 0.25
	emitter.LightInfluence = 0.6
	emitter.Lifetime = NumberRange.new(0.8, 1.2)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.EmissionDirection = Enum.NormalId.Back
	emitter.Drag = 1.5
	emitter.Rate = rate -- ajustado a cada quadro
	emitter.Enabled = true
	emitter.Parent = parent
	return emitter
end

-- Esteira na popa e espuma nas laterais: criadas uma vez por barco (nunca acumulam).
local function ensureFx(model: Model, body: BasePart): Fx?
	local current = fx
	if current ~= nil and current.Model == model and current.Wake.Parent ~= nil then
		return current
	end
	local stern = model:FindFirstChild("Stern")
	local sternPart = if stern ~= nil and stern:IsA("BasePart") then stern else body

	local wakeAttachment = Instance.new("Attachment")
	wakeAttachment.Name = "WakeAttachment"
	wakeAttachment.Position = Vector3.new(0, -0.7, 0.6)
	wakeAttachment.Parent = sternPart
	local wake = newEmitter(wakeAttachment, "Wake", 0)
	wake.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.4) })
	wake.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	wake.Speed = NumberRange.new(2, 4)
	wake.SpreadAngle = Vector2.new(18, 4)

	local function foam(name: string, x: number): ParticleEmitter
		local attachment = Instance.new("Attachment")
		attachment.Name = name .. "Attachment"
		attachment.Position = Vector3.new(x, -0.5, -1.5)
		attachment.Parent = body
		local emitter = newEmitter(attachment, name, 0)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1.8) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(0.6, 0.9)
		emitter.Speed = NumberRange.new(1, 2)
		emitter.SpreadAngle = Vector2.new(35, 5)
		return emitter
	end

	local created: Fx = {
		Model = model,
		Wake = wake,
		FoamLeft = foam("FoamLeft", -2.6),
		FoamRight = foam("FoamRight", 2.6),
	}
	fx = created
	return created
end

local function setFxRate(ratio: number)
	local current = fx
	if current == nil then
		return
	end
	local clamped = math.clamp(ratio, 0, 1)
	local active = clamped > 0.08
	current.Wake.Rate = if active then clamped * WAKE_MAX_RATE else 0
	current.FoamLeft.Rate = if active then clamped * FOAM_MAX_RATE else 0
	current.FoamRight.Rate = if active then clamped * FOAM_MAX_RATE else 0
end

local function moveToward(value: number, target: number, maxDelta: number): number
	if math.abs(target - value) <= maxDelta then
		return target
	end
	return value + math.sign(target - value) * maxDelta
end

-- Barco próprio em que o jogador local está sentado no leme (ou nil).
local function seatedBoat(): Model?
	local character = Players.LocalPlayer.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local seat = if humanoid ~= nil then humanoid.SeatPart else nil
	if seat == nil or seat.Name ~= "Helm" then
		return nil
	end
	local model = seat.Parent
	if model ~= nil and model:IsA("Model") and model:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId then
		return model
	end
	return nil
end

-- Intenção de movimento no espaço da câmera (frente = -Z, direita = +X), por qualquer entrada.
-- Primeiro o ControlModule do PlayerModule clássico; sem ele, a MoveDirection do Humanoid
-- (que teclado, toque e gamepad já alimentam) convertida para o espaço da câmera.
local function readMove(): Vector3
	if controls == nil and not controlsMissing then
		local ok, result = pcall(function()
			local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
			local module = if scripts ~= nil then scripts:FindFirstChild("PlayerModule") else nil
			if module == nil then
				return nil
			end
			local loaded = require(module :: ModuleScript) :: any
			return if type(loaded.GetControls) == "function" then loaded:GetControls() else nil
		end)
		if ok and result ~= nil then
			controls = result
		else
			controlsMissing = true
		end
	end
	if controls ~= nil then
		local ok, move = pcall(function()
			return controls:GetMoveVector()
		end)
		if ok and typeof(move) == "Vector3" then
			return move
		end
	end
	local character = Players.LocalPlayer.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local camera = Workspace.CurrentCamera
	if humanoid == nil or camera == nil then
		return Vector3.zero
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return Vector3.zero
	end
	local space = CFrame.lookAt(Vector3.zero, flat.Unit)
	return space:VectorToObjectSpace(humanoid.MoveDirection)
end

local function zeroDrive()
	local linear = drive
	if linear ~= nil and linear.Parent ~= nil then
		linear.VectorVelocity = Vector3.zero
	end
	local angular = turn
	if angular ~= nil and angular.Parent ~= nil then
		angular.AngularVelocity = Vector3.zero
	end
end

local function beginPilot(model: Model)
	local body = model.PrimaryPart
	local linear = if body ~= nil then body:FindFirstChild("Drive") else nil
	local angular = if body ~= nil then body:FindFirstChild("Turn") else nil
	if body == nil or linear == nil or not linear:IsA("LinearVelocity") or angular == nil or not angular:IsA("AngularVelocity") then
		return -- ainda replicando: tenta no próximo quadro
	end
	boat = model
	hull = body
	drive = linear
	turn = angular
	speed = 0
	yawRate = 0
	pilotStart = os.clock()
	ensureFx(model, body)
	PanelState.Set(PILOT_KEY, true)
	local holder = hud
	if holder ~= nil then
		holder.Visible = true
	end
	local tip = tipLabel
	if tip ~= nil then
		tip.Text = tipText()
		tip.TextTransparency = 0
		tip.TextStrokeTransparency = 0.2
	end
end

local function endPilot()
	zeroDrive()
	setFxRate(0)
	boat = nil
	hull = nil
	drive = nil
	turn = nil
	speed = 0
	yawRate = 0
	PanelState.Set(PILOT_KEY, false)
	local holder = hud
	if holder ~= nil then
		holder.Visible = false
	end
end

local function drivePhysics(model: Model, body: BasePart, linear: LinearVelocity, angular: AngularVelocity, dt: number)
	local maxSpeed = numberAttribute(model, "MaxSpeed", 30)
	local acceleration = numberAttribute(model, "Acceleration", 12)
	local turnSpeed = numberAttribute(model, "TurnSpeed", 1.5)
	local waterY = numberAttribute(model, "WaterY", body.Position.Y)

	local move = readMove()
	local thrust = math.clamp(-move.Z, -1, 1)
	local steer = math.clamp(move.X, -1, 1)

	local target = 0
	if thrust > 0.05 then
		target = maxSpeed * thrust
	elseif thrust < -0.05 then
		target = maxSpeed * REVERSE_FACTOR * thrust
	end
	local rate = acceleration
	if target == 0 or (math.abs(target) < math.abs(speed) and speed * target >= 0) then
		rate = acceleration * COAST_FACTOR
	elseif speed * target < 0 then
		rate = acceleration * BRAKE_FACTOR
	end
	speed = moveToward(speed, target, rate * dt)

	local look = body.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zero

	-- Colisão ou encalhe: a velocidade pedida não se afasta demais da real.
	local actual = body.AssemblyLinearVelocity:Dot(flat)
	speed = math.clamp(speed, actual - SYNC_SLACK, actual + SYNC_SLACK)

	-- Curva proporcional à velocidade (inverte na ré, como um leme de verdade).
	local ratio = math.clamp(speed / maxSpeed, -1, 1)
	local desiredYaw = -steer * turnSpeed * ratio
	yawRate += (desiredYaw - yawRate) * math.clamp(dt * STEER_SMOOTH, 0, 1)

	local lift = (waterY - body.Position.Y) * WATER_PULL
	linear.VectorVelocity = flat * speed + Vector3.new(0, lift, 0)
	local level = body.CFrame.UpVector:Cross(Vector3.yAxis) * LEVEL_GAIN
	angular.AngularVelocity = Vector3.new(level.X, yawRate, level.Z)

	local planar = Vector3.new(body.AssemblyLinearVelocity.X, 0, body.AssemblyLinearVelocity.Z).Magnitude
	setFxRate(planar / maxSpeed)
	local bar = speedBar
	if bar ~= nil then
		bar.Set(planar / maxSpeed, `Velocidade {math.floor(planar + 0.5)}`, Palette.UiGood)
	end
end

local function onStep(dt: number)
	local seated = seatedBoat()
	if seated == nil then
		if boat ~= nil then
			endPilot()
		end
		return
	end
	if boat ~= seated then
		if boat ~= nil then
			endPilot()
		end
		beginPilot(seated)
	end
	local model, body, linear, angular = boat, hull, drive, turn
	if model == nil or body == nil or linear == nil or angular == nil or linear.Parent == nil then
		return
	end
	drivePhysics(model, body, linear, angular, math.min(dt, 0.1))

	local tip = tipLabel
	if tip ~= nil and tip.TextTransparency == 0 and os.clock() - pilotStart > TIP_SECONDS then
		TweenService:Create(tip, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end

-- Está pilotando o próprio barco agora?
function BoatController.IsPiloting(): boolean
	return boat ~= nil
end

function BoatController.Init()
	assert(not initialized, "BoatController.Init chamado mais de uma vez")
	initialized = true

	buildHud()
	InputModeController.OnChanged(function()
		local tip = tipLabel
		if tip ~= nil then
			tip.Text = tipText()
		end
	end)
	RunService.Heartbeat:Connect(onStep)
end

return BoatController
