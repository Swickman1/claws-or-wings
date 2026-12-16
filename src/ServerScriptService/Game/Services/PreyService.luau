--[[
	PreyService - animals eat each other (PreyConfig). Server only: every Tick it pairs each living animal with every
	smaller-tier animal in its reach and bites on a cooldown. A kill pays the eater through GrowService.Give; the
	victim's own death drop is GrowService's. Shielded (EvolveShield) or choosing (ReadyToEvolve) players are skipped,
	both as eater and as prey, and a flyer must be on the ground to bite.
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
local GrowService = require(script.Parent.GrowService)
local DataService = require(script.Parent.DataService)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)

local PreyService = {}

type Actor = { Owner: Instance, Player: Player?, Model: Model, Root: BasePart, Humanoid: Humanoid, Animal: any }

local lastBite: { [Instance]: number } = {} -- eater owner -> time of its last bite
local lastBiter: { [Humanoid]: Player } = {} -- victim -> the player who bit it last

local function animalOf(owner: Instance)
	return AnimalConfig.Animals[owner:GetAttribute("Animal") or AnimalConfig.START]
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

-- MaxHealth follows the animal; a new animal or a fresh character starts full.
local function fitHealth(owner: Instance, model: Model?)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local animal = animalOf(owner)
	if humanoid and animal and humanoid.Health > 0 then
		humanoid.MaxHealth = animal.health * Config.HealthPer
		humanoid.Health = humanoid.MaxHealth
	end
end

local function watch(humanoid: Humanoid)
	humanoid.Died:Once(function()
		local eater = lastBiter[humanoid]
		lastBiter[humanoid] = nil
		local owner = humanoid.Parent and (Players:GetPlayerFromCharacter(humanoid.Parent) or humanoid.Parent)
		local victim = owner and animalOf(owner)
		if eater and eater.Parent and victim then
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

local function tick()
	local now = os.clock()
	local list = actors()
	for _, eater in list do
		if eater.Player and now - (lastBite[eater.Owner] or 0) >= Config.Cooldown and grounded(eater) then
			local range = reach(eater)
			for _, prey in list do
				if prey.Animal.tier < eater.Animal.tier and (prey.Root.Position - eater.Root.Position).Magnitude <= range then
					lastBite[eater.Owner] = now
					lastBiter[prey.Humanoid] = eater.Player
					prey.Humanoid:TakeDamage(eater.Animal.bite * Config.HealthPer)
					break -- one bite per cooldown
				end
			end
		end
	end
end

local function onCharacter(owner: Instance, model: Model)
	local humanoid = model:WaitForChild("Humanoid", 10)
	if humanoid then
		watch(humanoid :: Humanoid)
		task.defer(fitHealth, owner, model)
	end
end

function PreyService.Start()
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
