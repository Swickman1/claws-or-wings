--[[
	AbilityController - uses your animal's ability (AbilityConfig): the Ability action (Q / X on a pad, or the touch
	button the interface binds through AbilityController.Button) moves the character at once (the client owns its
	physics) and tells the server "AbilityUse" {}, which keeps the real cooldown (attribute AbilityReadyAt).
	It draws nothing: the interface reads AbilityController.State each frame for the button.
	  AbilityController.State    { Has, Name, Icon, Share (0 = just used .. 1 = ready), Left (seconds) }
	  AbilityController.Button(button)   binds a GuiButton to the Ability action
	  AbilityController.Use()    uses it now (what the key does)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.AbilityConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)
local FlightController = require(script.Parent.FlightController)
local GrowController = require(script.Parent.GrowController)

local AbilityController = {}

local player = Players.LocalPlayer
local readyAt = 0 -- this client's own guess, so a press shows at once; the server's AbilityReadyAt wins when it lands

AbilityController.State = { Has = false, Name = "", Icon = "paw", Share = 1, Left = 0 }

local context = Instance.new("InputContext")
context.Name = Config.Input.Context
context.Priority = Config.Input.Priority
local action = Instance.new("InputAction")
action.Name = "Ability"
for _, key in Config.Input.Keys do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
action.Parent = context

function AbilityController.Button(button: GuiButton)
	local touch = Instance.new("InputBinding")
	touch.UIButton = button
	touch.Parent = action
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function ability()
	local animal = AnimalConfig.Animals[player:GetAttribute("Animal") or AnimalConfig.START]
	return animal and Config.Animals[animal.id]
end

local function readyTime(): number
	return math.max(readyAt, player:GetAttribute("AbilityReadyAt") or 0)
end

-- a short push along a line (the Rabbit's dash): a LinearVelocity on the root for `seconds`
local function push(root: BasePart, direction: Vector3, speed: number, seconds: number)
	local at = Instance.new("Attachment")
	at.Name = "AbilityPush"
	local move = Instance.new("LinearVelocity")
	move.Attachment0 = at
	move.RelativeTo = Enum.ActuatorRelativeTo.World
	move.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	move.LineDirection = direction
	move.LineVelocity = speed
	move.MaxForce = math.huge
	move.Parent = at
	at.Parent = root
	task.delay(seconds, function()
		at:Destroy()
	end)
end

local function use()
	local a = ability()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (a and root and humanoid and humanoid.Health > 0) or player:GetAttribute("ReadyToEvolve") then
		return
	end
	if readyTime() > now() then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	if a.Kind == "Sprint" then
		humanoid.WalkSpeed *= a.Speed
		task.delay(a.Time, function()
			if humanoid.Parent then
				humanoid.WalkSpeed /= a.Speed
			end
		end)
	elseif a.Kind == "Dash" then
		push(root, look, a.Speed, a.Time)
	elseif a.Kind == "Burst" then
		if not FlightController.Burst(a.Rise, a.Time, a.Refund) then
			return
		end
	elseif a.Kind == "Pounce" then
		root.AssemblyLinearVelocity = look * a.Forward + Vector3.yAxis * a.Up
	elseif a.Kind == "Call" then
		GrowController.Reveal(a.Radius, a.Count, a.Time)
	end
	readyAt = now() + a.Cooldown
	player:SetAttribute("AbilityLocalUse", os.clock()) -- the button pops; a local attribute, never replicated
	Net.Get("AbilityUse"):Fire({})
end

AbilityController.Use = use -- what the key and the button do (tests and tutorials call it too)

local function publish()
	local a = ability()
	local state = AbilityController.State
	state.Has = a ~= nil
	if not a then
		return
	end
	state.Name, state.Icon = a.Name, a.Icon
	local left = math.max(0, readyTime() - now())
	state.Left = left
	state.Share = 1 - math.clamp(left / a.Cooldown, 0, 1)
end

function AbilityController.Start()
	context.Parent = player:WaitForChild("PlayerScripts")
	action.Pressed:Connect(use)
	player:GetAttributeChangedSignal("Animal"):Connect(function()
		readyAt = 0
	end)
	Scheduler.Bind("AbilityState", "Logic", publish)
	publish()
end

return AbilityController
