--[[
	PreyService - animals eat each other (PreyConfig). Server only. Every Tick each living player animal that is
	off cooldown looks for a smaller-tier animal in its reach and locks on: both get "PreyWarn"
	{ Eater, Prey, Time }, and Warn seconds later the bite lands only if the prey is still in reach and in front
	of the eater. A bitten animal gets Escape seconds in which nothing can bite it (attribute EscapeUntil).
	A kill pays the eater through GrowService.Give (nothing for the same player again within RepeatKill); the
	victim's own death drop is GrowService's.
	Shielded (EvolveShield, SpawnShieldUntil) or choosing (ReadyToEvolve) animals are skipped as prey; a fresh
	character spawns on the spawn furthest from its predators with Spawn.Shield seconds of SpawnShieldUntil,
	which ends the moment it starts a bite itself. A flyer must be on the ground to bite.
	A pouncing Fox (PounceUntil, AbilityService) bites the first thing in AbilityConfig Reach x its reach at once: no
	wind-up, no facing check, ground or not; the pounce ends with that bite.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.PreyConfig)
local GrowConfig = require(ReplicatedStorage.Shared.Config.GrowConfig)
local GrowMath = require(ReplicatedStorage.Shared.Modules.GrowMath)
local Ground = require(ReplicatedStorage.Shared.Modules.Ground)
local Flight = require(ReplicatedStorage.Shared.Config.FlightConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local GrowService = require(script.Parent.GrowService)
local DataService = require(script.Parent.DataService)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local AbilityConfig = require(ReplicatedStorage.Shared.Config.AbilityConfig)

local PreyService = {}

type Actor = { Owner: Instance, Player: Player?, Model: Model, Root: BasePart, Humanoid: Humanoid, Animal: any }

local lastBite: { [Instance]: number } = {} -- eater owner -> when its last bite landed or missed
local pending: { [Instance]: { Prey: Instance, At: number } } = {} -- eater owner -> the bite it is winding up
local lastBiter: { [Humanoid]: Player } = {} -- victim -> the player who bit it last
local kills: { [Player]: { [number]: number } } = {} -- eater -> victim UserId -> when it last paid

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function animalOf(owner: Instance)
	return AnimalConfig.Animals[owner:GetAttribute("Animal") or AnimalConfig.START]
end

local function shielded(owner: Instance): boolean
	local now = serverNow()
	return owner:GetAttribute("EvolveShield") == true or owner:GetAttribute("ReadyToEvolve") == true
		or (owner:GetAttribute("SpawnShieldUntil") or 0) > now
end

local function actor(owner: Instance, model: Model?, player: Player?): Actor?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and humanoid.Health > 0 and model:IsDescendantOf(workspace)) then
		return nil
	end
	if owner:GetAttribute("EvolveShield") or owner:GetAttribute("ReadyToEvolve") then
		return nil
	end
	local animal = animalOf(owner)
	if not animal then
		return nil
	end
	return { Owner = owner, Player = player, Model = model, Root = root, Humanoid = humanoid, Animal = animal }
end

local function grounded(a: Actor): boolean
	if a.Animal.kind ~= "Flying" then
		return true
	end
	return Ground.Under(a.Root, a.Humanoid, Flight.FootGap + Flight.ServerGap) ~= nil
end

local function reach(a: Actor): number
	local xp = a.Owner:GetAttribute("EvoXp") or 0
	local need = a.Owner:GetAttribute("EvoNeed") or GrowConfig.Need[a.Animal.tier]
	return GrowMath.Reach(a.Animal.tier, xp, need) + Config.Slack
end

local function biteable(prey: Actor): boolean
	return not shielded(prey.Owner) and (prey.Owner:GetAttribute("EscapeUntil") or 0) <= serverNow()
end

local function inReach(eater: Actor, prey: Actor, scale: number?): boolean
	return prey.Animal.tier < eater.Animal.tier
		and (prey.Root.Position - eater.Root.Position).Magnitude <= reach(eater) * (scale or 1)
end

-- the Fox's pounce (AbilityService sets PounceUntil): its next bite skips the wind-up and the facing check
local function pounceReach(eater: Actor): number?
	if (eater.Owner:GetAttribute("PounceUntil") or 0) <= workspace:GetServerTimeNow() then
		return nil
	end
	local ability = AbilityConfig.Animals[eater.Animal.id]
	return if ability and ability.Reach then ability.Reach else 1
end

local function inFront(eater: Actor, prey: Actor): boolean
	local to = (prey.Root.Position - eater.Root.Position) * Vector3.new(1, 0, 1)
	if to.Magnitude < 1 then
		return true -- on top of each other
	end
	local look = eater.Root.CFrame.LookVector * Vector3.new(1, 0, 1)
	return look.Magnitude > 0 and look.Unit:Dot(to.Unit) >= Config.Front
end

-- MaxHealth follows the animal; a new animal or a fresh character starts full.
local function fitHealth(owner: Instance, model: Model?)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local animal = animalOf(owner)
	if humanoid and animal and humanoid.Health > 0 then
		humanoid.MaxHealth = animal.health * Config.HealthPer
		humanoid.Health = humanoid.MaxHealth
	end
end

local function pays(eater: Player, victim: Player?): boolean
	if not victim then
		return true
	end
	local list = kills[eater] or {}
	kills[eater] = list
	local last = list[victim.UserId]
	if last and os.clock() - last < Config.RepeatKill then
		return false
	end
	list[victim.UserId] = os.clock()
	return true
end

local function watch(humanoid: Humanoid)
	humanoid.Died:Once(function()
		local eater = lastBiter[humanoid]
		lastBiter[humanoid] = nil
		local model = humanoid.Parent
		local victimPlayer = model and Players:GetPlayerFromCharacter(model)
		local owner = victimPlayer or model
		local victim = owner and animalOf(owner)
		if eater and eater.Parent and victim and pays(eater, victimPlayer) then
			GrowService.Give(eater, math.floor(GrowConfig.Need[victim.tier] * Config.KillXp))
			DataService.AddCash(eater, ShopConfig.KillCoins * victim.tier)
		end
	end)
	humanoid.AncestryChanged:Connect(function()
		if not humanoid:IsDescendantOf(game) then
			lastBiter[humanoid] = nil
		end
	end)
end

local function actors(): { Actor }
	local list = {}
	for _, player in Players:GetPlayers() do
		local a = actor(player, player.Character, player)
		if a then
			table.insert(list, a)
		end
	end
	for _, model in CollectionService:GetTagged(Config.NpcTag) do
		local a = model:IsA("Model") and actor(model, model, nil)
		if a then
			table.insert(list, a)
		end
	end
	return list
end

local function warnBoth(eater: Actor, prey: Actor)
	local payload = { Eater = eater.Model, Prey = prey.Model, Time = Config.Warn }
	local targets = { eater.Player }
	if prey.Player then
		table.insert(targets, prey.Player)
	end
	for _, player in targets do
		Net.Get("PreyWarn"):Fire(player, payload)
	end
end

-- The wound-up bite lands, or misses if the prey got out of reach, behind the eater, or under protection.
local function land(eater: Actor, byOwner: { [Instance]: Actor })
	local bite = pending[eater.Owner]
	pending[eater.Owner] = nil
	lastBite[eater.Owner] = os.clock()
	local prey = byOwner[bite.Prey]
	if not (prey and grounded(eater) and inReach(eater, prey) and inFront(eater, prey) and biteable(prey)) then
		return
	end
	lastBiter[prey.Humanoid] = eater.Player
	prey.Owner:SetAttribute("EscapeUntil", serverNow() + Config.Escape)
	prey.Humanoid:TakeDamage(eater.Animal.bite * Config.HealthPer)
end

local function tick()
	local now = os.clock()
	local list = actors()
	local byOwner = {}
	for _, a in list do
		byOwner[a.Owner] = a
	end
	for owner, bite in pending do
		local eater = byOwner[owner]
		if not eater then
			pending[owner] = nil
		elseif now >= bite.At then
			land(eater, byOwner)
		end
	end
	for _, eater in list do
		local pounce = eater.Player and pounceReach(eater)
		if pounce and not pending[eater.Owner] then
			-- mid-pounce the Fox need not be on the ground: the bite lands the moment something is in reach
			for _, prey in list do
				if inReach(eater, prey, pounce) and biteable(prey) then
					eater.Owner:SetAttribute("PounceUntil", nil)
					eater.Owner:SetAttribute("SpawnShieldUntil", nil)
					lastBite[eater.Owner] = now
					lastBiter[prey.Humanoid] = eater.Player
					prey.Owner:SetAttribute("EscapeUntil", serverNow() + Config.Escape)
					prey.Humanoid:TakeDamage(eater.Animal.bite * Config.HealthPer)
					break
				end
			end
		elseif eater.Player and not pending[eater.Owner] and now - (lastBite[eater.Owner] or 0) >= Config.Cooldown
			and grounded(eater) then
			for _, prey in list do
				if inReach(eater, prey) and inFront(eater, prey) and biteable(prey) then
					pending[eater.Owner] = { Prey = prey.Owner, At = now + Config.Warn }
					eater.Owner:SetAttribute("SpawnShieldUntil", nil) -- attacking ends your own spawn shield
					warnBoth(eater, prey)
					break -- one bite at a time
				end
			end
		end
	end
end

local spawns: { SpawnLocation } = {}

-- The spawn whose nearest predator is furthest away (any spawn when nothing can eat this animal).
local function safestSpawn(player: Player): SpawnLocation?
	local mine = animalOf(player)
	if #spawns == 0 or not mine then
		return nil
	end
	local hunters = {}
	for _, a in actors() do
		if a.Owner ~= player and a.Animal.tier > mine.tier then
			table.insert(hunters, a.Root.Position)
		end
	end
	if #hunters == 0 then
		return nil
	end
	local best, bestGap = nil, -1
	for _, spawn in spawns do
		local gap = math.huge
		for _, at in hunters do
			gap = math.min(gap, (at - spawn.Position).Magnitude)
		end
		if gap > bestGap then
			best, bestGap = spawn, gap
		end
	end
	return best
end

local function onCharacter(owner: Instance, model: Model)
	local humanoid = model:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	watch(humanoid :: Humanoid)
	task.defer(fitHealth, owner, model)
	if owner:IsA("Player") then
		owner:SetAttribute("SpawnShieldUntil", serverNow() + Config.Spawn.Shield)
		owner:SetAttribute("EscapeUntil", nil)
		task.defer(function()
			local spawn = safestSpawn(owner)
			if spawn and model.Parent then
				model:PivotTo(spawn.CFrame + Vector3.new(0, spawn.Size.Y / 2 + 3, 0))
			end
		end)
	end
end

function PreyService.Start()
	for _, d in workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			table.insert(spawns, d)
		end
	end

	local function onPlayer(player: Player)
		player:GetAttributeChangedSignal("Animal"):Connect(function()
			fitHealth(player, player.Character)
		end)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastBite[player] = nil
		pending[player] = nil
		kills[player] = nil
	end)
	local function onNpc(model: Instance)
		if model:IsA("Model") then
			onCharacter(model, model)
		end
	end
	CollectionService:GetInstanceAddedSignal(Config.NpcTag):Connect(onNpc)
	for _, model in CollectionService:GetTagged(Config.NpcTag) do
		task.spawn(onNpc, model)
	end

	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		wait += dt
		if wait >= Config.Tick then
			wait = 0
			tick()
		end
	end)
end

return PreyService
