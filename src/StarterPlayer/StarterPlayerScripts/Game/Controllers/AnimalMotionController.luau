--[[
	AnimalMotionController - animates every player's animal on this client (Motor6D.Transform does not replicate,
	so each client poses everyone). One AnimalPose per character's AnimalBody (AnimalMotionConfig.Body), rebuilt when
	the body is swapped on evolve. Signals, all readable for any player:
	  moving / running  HumanoidRootPart velocity against Humanoid.WalkSpeed
	  grounded          Humanoid.FloorMaterial
	  eat               the player's EvoXp attribute went up (a bite landed; FoodEat itself is client -> server only)
	  hurt              Humanoid.Health went down
	  flying            a bird off the ground (the Flying attribute is local to its owner, so air state comes from
	                    physics: floor, vertical speed and a ray down for the landing flare)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.AnimalMotionConfig)
local AnimalPose = require(ReplicatedStorage.Shared.Modules.AnimalPose)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)

local AnimalMotionController = {}

local riders = {} -- [Player] = { Body, Motion, Eat, Hurt, Xp, Health, Yaw }
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function moment(at: number?, length: number, now: number): number?
	if not at then
		return nil
	end
	local p = (now - at) / length
	return if p < 1 then p else nil
end

local function step(dt: number)
	local now = os.clock()
	for player, r in riders do
		local character = player.Character
		local body = character and character:FindFirstChild(Config.Body)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if not (body and root) then
			r.Body = nil
			continue
		end
		if body ~= r.Body then
			local id = body:GetAttribute("Animal")
			local info = AnimalConfig.Animals[id]
			r.Body, r.Motion = body, AnimalPose.new(body, id, if info then info.kind else "Land")
			r.Health = humanoid.Health
		end

		local xp = player:GetAttribute(Config.Attributes.Xp)
		if typeof(xp) == "number" and r.Xp and xp > r.Xp then
			r.Eat = now
		end
		r.Xp = xp
		if humanoid.Health < r.Health then
			r.Hurt = now
		end
		r.Health = humanoid.Health

		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z).Magnitude
		local _, yaw = root.CFrame:ToEulerAnglesYXZ()
		local turn = if r.Yaw and dt > 0 then ((yaw - r.Yaw + math.pi) % (2 * math.pi) - math.pi) / dt else 0
		r.Yaw = yaw
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		local ground
		if not grounded and r.Motion.Tune.Plan == "Bird" then
			rayParams.FilterDescendantsInstances = { character }
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -Config.Ray, 0), rayParams)
			ground = if hit then hit.Distance - humanoid.HipHeight - root.Size.Y / 2 else nil
		end

		r.Motion:Step({
			Dt = dt,
			Speed = flat,
			Run = math.clamp((flat / math.max(humanoid.WalkSpeed, 1) - Config.Run.From) / (Config.Run.To - Config.Run.From), 0, 1),
			Grounded = grounded,
			Vy = v.Y,
			Turn = turn,
			Ground = ground,
			Eat = moment(r.Eat, Config.Eat.Time, now),
			Hurt = moment(r.Hurt, Config.Hurt.Time, now),
		})
	end
end

local function add(player: Player)
	riders[player] = { Xp = player:GetAttribute(Config.Attributes.Xp) }
end

function AnimalMotionController.Start()
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(player)
		riders[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Scheduler.Bind("AnimalMotion", "Joints", step) -- after the character's Animator, or it overwrites every pose
end

return AnimalMotionController
