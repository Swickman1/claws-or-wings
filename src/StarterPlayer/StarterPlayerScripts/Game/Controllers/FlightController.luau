--[[
	FlightController - flying animals (FlightConfig): Space / Shift (the interface's Up / Down pad on touch) go up and
	down, movement steers, stamina drains in the air and refills on the ground. Sets the local attribute Flying so
	nothing is eaten midair. The client owns its character's physics; the server only checks that a flyer eating is on
	the ground.
	It draws nothing: the game's interface (InterfaceController) reads FlightController.State for the stamina pill and
	hands its touch buttons to FlightController.Pad.
	  FlightController.State   { Bird, Flying, Stamina } this frame (Stamina 0..FlightConfig.Max)
	  FlightController.Pad(up, down)   binds two GuiButtons to the Up / Down actions
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
local flightHumanoid: Humanoid? -- the humanoid flight took AutoRotate from

local jumpless: Humanoid? -- a bird's humanoid: Space is flight, never a jump (this also hides the touch jump button)
local camDist: number?, savedZoom: { number }? = nil, nil

FlightController.State = { Bird = false, Flying = false, Stamina = Config.Max, Perched = false, Updraft = false }

-- the Up / Down actions exist from the moment this module is required, so the interface can bind its pad in any order
local context = Instance.new("InputContext")
context.Name = Config.Input.Context
context.Priority = Config.Input.Priority
local function action(name: string, keys: { Enum.KeyCode }): InputAction
	local made = Instance.new("InputAction")
	made.Name = name
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = made
	end
	made.Parent = context
	return made
end
local up = action("Up", Config.Input.Up)
local down = action("Down", Config.Input.Down)

function FlightController.Pad(upButton: GuiButton, downButton: GuiButton)
	for made, button in { [up] = upButton, [down] = downButton } do
		local touch = Instance.new("InputBinding")
		touch.UIButton = button
		touch.Parent = made
	end
end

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

local function onGround(_character: Model, root: BasePart, humanoid: Humanoid): RaycastResult?
	return Ground.Under(root, humanoid, Config.FootGap)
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
local burstLeft, burstRise = 0, 0

-- The Sparrow's Burst Climb (AbilityController): launches from the ground or kicks harder in the air for `seconds`,
-- climbing at `rise` studs/s, and gives back `refund` stamina. Returns false when you are not a bird.
function FlightController.Burst(rise: number, seconds: number, refund: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (bird() and root and humanoid and humanoid.Health > 0) or player:GetAttribute("ReadyToEvolve") then
		return false
	end
	stamina = math.min(Config.Max, stamina + refund)
	burstLeft, burstRise = seconds, rise
	if not flying then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		heading = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
		speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		start(root, humanoid)
	end
	return true
end

local function publish(isBird: boolean)
	local state = FlightController.State
	state.Bird, state.Flying, state.Stamina = isBird, flying, stamina
end

local function step(dt: number)
	local tune = bird()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = root and humanoid and humanoid.Health > 0
	if not tune or not alive then
		stop()
		upWas = up:GetState() == true -- a held Up does not launch the moment you become a bird
		setJump(nil)
		if not alive then
			stamina = Config.Max
		end
		publish(false)
		return
	end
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
			stamina = math.max(0, stamina - tune.Drain * Config.Glide * dt) -- off a ledge is airborne too (a glide)
		elseif grounded >= Config.RefillDelay then
			local perch = if Ground.Perched(floor) then Config.Perch else 1
			stamina = math.min(Config.Max, stamina + tune.Refill * perch * dt)
		end
		FlightController.State.Perched = floor ~= nil and Ground.Perched(floor)
		if wantUp and not upWas and floor and not choosing and stamina >= Config.LaunchMin then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			heading = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
			speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			start(root, humanoid)
		end
	else
		grounded = 0
		launchLeft -= dt
		burstLeft = math.max(0, burstLeft - dt)
		local draft = Ground.Updraft(root.Position)
		local climbing = (wantUp or launchLeft > 0) and not wantDown
		-- an updraft carries you for free; climbing costs full stamina; drifting and diving only Glide of it
		local drain = if draft or burstLeft > 0 then 0 elseif climbing then 1 else Config.Glide
		stamina = math.max(0, stamina - tune.Drain * drain * dt)
		local empty = stamina <= 0 and not draft
		local wish = if choosing then Vector3.zero else humanoid.MoveDirection * Vector3.new(1, 0, 1)
		local amount = math.min(wish.Magnitude, 1)
		if amount > 0.15 then
			heading = turnToward(heading, wish.Unit, math.rad(tune.Turn) * dt)
		end
		local glide = tune.GlideSpeed or Config.GlideSpeed
		local target = if empty then Config.EmptySpeed elseif amount > 0.15 then tune.Speed * amount else glide
		speed += math.clamp(target - speed, -Config.Accel * dt, Config.Accel * dt)
		local rise = -(tune.Sink or Config.Sink)
		if empty then
			rise = -Config.EmptySink
		elseif wantDown then
			rise = -Config.Dive
		elseif climbing then
			rise = tune.Climb
		end
		if draft and not wantDown then
			rise += Config.Lift
		end
		if burstLeft > 0 then
			rise = math.max(rise, burstRise)
		end
		FlightController.State.Updraft = draft ~= nil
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
	publish(true)
end

function FlightController.Start()
	context.Parent = player:WaitForChild("PlayerScripts")
	RunService.PreSimulation:Connect(step)
end

return FlightController
