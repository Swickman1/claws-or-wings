--[[
	FlightController - flying animals (FlightConfig): Space / Shift (buttons on touch) go up and down, movement steers,
	stamina drains in the air and refills on the ground. Sets the local attribute Flying so nothing is eaten midair.
	The client owns its character's physics; the server only checks that a flyer eating is on the ground.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.FlightConfig)
local Ground = require(ReplicatedStorage.Shared.Modules.Ground)

local FlightController = {}

local player = Players.LocalPlayer
local stamina = Config.Max
local flying = false
local launchLeft, contact, grounded = 0, 0, 0
local upWas = false
local velocity: LinearVelocity?, facing: AlignOrientation?, attachment: Attachment?
local up: InputAction, down: InputAction
local flightHumanoid: Humanoid? -- the humanoid flight took AutoRotate from
local gui: ScreenGui, track: Frame, fill: Frame, label: TextLabel, buttons: Frame

local jumpless: Humanoid? -- a bird's humanoid: Space is flight, never a jump
local camDist: number?, savedZoom: { number }? = nil, nil

local function setJump(humanoid: Humanoid?)
	if jumpless == humanoid then
		return
	end
	if jumpless and jumpless.Parent then
		jumpless:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	end
	jumpless = humanoid
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end

-- Chase distance while flying (FlightConfig.Camera); nil gives the player's own zoom back.
local function zoom(target: number?, dt: number)
	if not target then
		if savedZoom then
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = savedZoom[2]
			player.CameraMinZoomDistance = savedZoom[1]
			savedZoom, camDist = nil, nil
		end
		return
	end
	local camera = workspace.CurrentCamera
	if not savedZoom then
		savedZoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
		camDist = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	end
	local now = (camDist :: number) + (target - (camDist :: number)) * (1 - 0.5 ^ (dt / Config.Camera.HalfLife))
	camDist = now
	if now >= player.CameraMaxZoomDistance then
		player.CameraMaxZoomDistance = now
		player.CameraMinZoomDistance = now
	else
		player.CameraMinZoomDistance = now
		player.CameraMaxZoomDistance = now
	end
end

local function bird()
	local animal = AnimalConfig.Animals[player:GetAttribute("Animal") or AnimalConfig.START]
	if not animal or animal.kind ~= "Flying" then
		return nil
	end
	return Config.Birds[animal.id] or Config.Birds[Config.Default]
end

local function onGround(_character: Model, root: BasePart, humanoid: Humanoid): boolean
	return Ground.Under(root, humanoid, Config.FootGap) ~= nil
end

local function stop()
	if not flying then
		return
	end
	flying = false
	player:SetAttribute("Flying", false)
	if flightHumanoid then
		flightHumanoid.AutoRotate = true
	end
	if attachment then
		attachment:Destroy() -- takes the two constraints with it
	end
	velocity, facing, attachment, flightHumanoid = nil, nil, nil, nil
	zoom(nil, 0)
end

local function start(root: BasePart, humanoid: Humanoid)
	flying, launchLeft, contact = true, Config.LaunchTime, 0
	player:SetAttribute("Flying", true)
	humanoid.AutoRotate = false
	flightHumanoid = humanoid
	local at = Instance.new("Attachment")
	at.Name = "Flight"
	at.Parent = root
	local move = Instance.new("LinearVelocity")
	move.Attachment0 = at
	move.RelativeTo = Enum.ActuatorRelativeTo.World
	move.MaxForce = math.huge
	move.VectorVelocity = root.AssemblyLinearVelocity
	move.Parent = at
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.RigidityEnabled = true
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = at
	attachment, velocity, facing = at, move, turn
end

local function turnToward(from: Vector3, to: Vector3, limit: number): Vector3
	local angle = math.atan2(from:Cross(to).Y, from:Dot(to))
	return CFrame.Angles(0, math.clamp(angle, -limit, limit), 0):VectorToWorldSpace(from)
end

local heading, speed = Vector3.zAxis, 0

local function step(dt: number)
	local tune = bird()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = root and humanoid and humanoid.Health > 0
	if not tune or not alive then
		stop()
		upWas = up:GetState() == true -- a held Up does not launch the moment you become a bird
		gui.Enabled = false
		setJump(nil)
		if not alive then
			stamina = Config.Max
		end
		return
	end
	gui.Enabled = true
	setJump(humanoid)

	local wantUp, wantDown = up:GetState() == true, down:GetState() == true
	local choosing = player:GetAttribute("ReadyToEvolve") == true
	local floor = onGround(character, root, humanoid)
	if attachment and attachment.Parent ~= root then
		stop()
	end

	if not flying then
		grounded = if floor then grounded + dt else 0
		if not floor then
			stamina = math.max(0, stamina - tune.Drain * dt) -- off a ledge is airborne too
		elseif grounded >= Config.RefillDelay then
			stamina = math.min(Config.Max, stamina + tune.Refill * dt)
		end
		if wantUp and not upWas and floor and not choosing and stamina >= Config.LaunchMin then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			heading = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
			speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			start(root, humanoid)
		end
	else
		grounded = 0
		launchLeft -= dt
		stamina = math.max(0, stamina - tune.Drain * dt)
		local empty = stamina <= 0
		local wish = if choosing then Vector3.zero else humanoid.MoveDirection * Vector3.new(1, 0, 1)
		local amount = math.min(wish.Magnitude, 1)
		if amount > 0.15 then
			heading = turnToward(heading, wish.Unit, math.rad(tune.Turn) * dt)
		end
		local target = if empty then Config.EmptySpeed elseif amount > 0.15 then tune.Speed * amount else Config.GlideSpeed
		speed += math.clamp(target - speed, -Config.Accel * dt, Config.Accel * dt)
		local rise = -Config.Sink
		if empty then
			rise = -Config.EmptySink
		elseif wantDown then
			rise = -Config.Dive
		elseif wantUp or launchLeft > 0 then
			rise = tune.Climb
		end
		velocity.VectorVelocity = heading * speed + Vector3.yAxis * rise
		facing.CFrame = CFrame.lookAlong(Vector3.zero, heading)
		local cam = Config.Camera
		zoom(cam.Near + (cam.Far - cam.Near) * math.clamp(speed / tune.Speed, 0, 1), dt)
		contact = if floor and rise <= 0 then contact + dt else 0
		if contact >= Config.ContactTime then
			stop()
		end
	end
	upWas = wantUp

	fill.Size = UDim2.fromScale(stamina / Config.Max, 1)
	fill.BackgroundColor3 = if stamina <= Config.Low then Color3.fromRGB(230, 160, 60) else Color3.fromRGB(235, 232, 220)
	label.Text = (if stamina <= Config.Low then "▼ " else "") .. (if flying then "Land to eat  " else "") .. `{math.floor(stamina)}%`
	buttons.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Flight"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -110)
	track.Size = UDim2.fromOffset(160, 10)
	track.BackgroundColor3 = Color3.fromRGB(40, 44, 36)
	track.BackgroundTransparency = 0.35
	track.BorderSizePixel = 0
	track.Parent = gui
	fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Parent = track
	local mark = Instance.new("Frame")
	mark.Name = "Relaunch" -- below this a landed bird cannot take off
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(Config.LaunchMin / Config.Max, 0.5)
	mark.Size = UDim2.new(0, 2, 1, 6)
	mark.BackgroundColor3 = Color3.new(1, 1, 1)
	mark.BorderSizePixel = 0
	mark.ZIndex = 2
	mark.Parent = track
	label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 0, -2)
	label.Size = UDim2.fromOffset(200, 18)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 16
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.Parent = track
	buttons = Instance.new("Frame")
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.fromScale(1, 1)
	buttons.Parent = gui

	local context = Instance.new("InputContext")
	context.Name = "Flight"
	context.Priority = 2000
	local function action(name: string, keys: { Enum.KeyCode }, height: number): InputAction
		local made = Instance.new("InputAction")
		made.Name = name
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = made
		end
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = UDim2.new(1, -150, 1, -height)
		button.Size = UDim2.fromOffset(60, 60)
		button.BackgroundColor3 = Color3.fromRGB(40, 44, 36)
		button.BackgroundTransparency = 0.35
		button.Text = name
		button.Font = Enum.Font.GothamMedium
		button.TextSize = 16
		button.TextColor3 = Color3.new(1, 1, 1)
		Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
		button.Parent = buttons
		local touch = Instance.new("InputBinding")
		touch.UIButton = button
		touch.Parent = made
		made.Parent = context
		return made
	end
	up = action("Up", { Enum.KeyCode.Space, Enum.KeyCode.ButtonA }, 148)
	down = action("Down", { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB }, 76)
	context.Parent = player:WaitForChild("PlayerScripts")
	gui.Parent = player:WaitForChild("PlayerGui")
end

function FlightController.Start()
	build()
	RunService.PreSimulation:Connect(step)
end

return FlightController
