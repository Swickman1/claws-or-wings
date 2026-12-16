--[[
	FlightService - the server's check on flying (FlightConfig). The client flies its own bird (FlightController);
	the server keeps its own stamina per bird from its own ground checks (Ground, with ServerGap for lag). Once that
	has been empty for ServerGrace seconds the bird may not climb: higher than Rubber studs above its lowest point
	since, and it is put back down. Mirror: player attribute FlightStamina.
	A guard against stamina hacks, not full server authority (that needs the Character Controller Library).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.FlightConfig)
local Ground = require(ReplicatedStorage.Shared.Modules.Ground)

local FlightService = {}

local TICK = 0.1

type State = { Stamina: number, OnGround: number, Empty: number, Cap: number? }
local states: { [Player]: State } = {}

local function bird(player: Player)
	local animal = AnimalConfig.Animals[player:GetAttribute("Animal")]
	if not animal or animal.kind ~= "Flying" then
		return nil
	end
	return Config.Birds[animal.id] or Config.Birds[Config.Default]
end

local function check(player: Player, state: State, dt: number)
	local tune = bird(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and root and humanoid and humanoid.Health > 0) then
		state.Stamina, state.OnGround, state.Empty, state.Cap = Config.Max, 0, 0, nil -- a new life starts full
		return
	end
	if not tune then
		state.OnGround, state.Empty, state.Cap = 0, 0, nil
		return
	end
	local floor = Ground.Under(root, humanoid, Config.FootGap + Config.ServerGap)
	if floor then
		state.OnGround += dt
		state.Empty, state.Cap = 0, nil
		if state.OnGround >= Config.RefillDelay then
			local perch = if Ground.Perched(floor) then Config.Perch else 1
			state.Stamina = math.min(Config.Max, state.Stamina + tune.Refill * perch * dt)
		end
	elseif Ground.Updraft(root.Position) then
		state.OnGround, state.Empty, state.Cap = 0, 0, nil -- an updraft carries a bird for free
	else
		state.OnGround = 0
		-- full drain only while it actually rises; drifting or diving costs Glide of it (the client never spends less)
		local rising = root.AssemblyLinearVelocity.Y > 1
		state.Stamina = math.max(0, state.Stamina - tune.Drain * (if rising then 1 else Config.Glide) * dt)
		state.Empty = if state.Stamina <= 0 then state.Empty + dt else 0
		if state.Empty >= Config.ServerGrace then
			local y = root.Position.Y
			local cap = math.min(state.Cap or y, y)
			state.Cap = cap
			if y > cap + Config.Rubber then
				character:PivotTo(character:GetPivot() - Vector3.yAxis * (y - cap))
			end
		end
	end
	player:SetAttribute("FlightStamina", math.floor(state.Stamina))
end

-- The Sparrow's Burst Climb gives stamina back on the server too (AbilityService), so its climb is never capped.
function FlightService.Refund(player: Player, amount: number)
	local state = states[player]
	if state then
		state.Stamina = math.min(Config.Max, state.Stamina + amount)
		state.Empty, state.Cap = 0, nil
	end
end

function FlightService.Start()
	local function add(player: Player)
		states[player] = { Stamina = Config.Max, OnGround = 0, Empty = 0 }
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited < TICK then
			return
		end
		for player, state in states do
			check(player, state, waited)
		end
		waited = 0
	end)
end

return FlightService
