--[[
	GrowService - the server side of eating, XP, growing and death (GrowConfig): owns the shared food and each
	player's XP (attributes EvoXp / EvoNeed), confirms every bite, scales the character and drops a tier on death.
	A full bar sets ReadyToEvolve; EvolveService then offers the choice and fires Evolved with the pick.
	  GrowService.Give(player, xp)     adds XP the same way a bite does (admin command givexp)
	  "FoodAsk"  {}                      client -> server: send me all the food (once its bridge is connected)
	  "FoodSync" { Reset?, Spawn?, Remove? }   Spawn = { { Id, Kind, Position } }, Remove = { Id }
	  "FoodEat"  { Id }                  client -> server: I ate this (the client already hid it)
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.GrowConfig)
local GrowMath = require(ReplicatedStorage.Shared.Modules.GrowMath)
local Ground = require(ReplicatedStorage.Shared.Modules.Ground)
local Flight = require(ReplicatedStorage.Shared.Config.FlightConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local EvolveService = require(script.Parent.EvolveService)
local DataService = require(script.Parent.DataService)
local ShopService = require(script.Parent.ShopService)

local GrowService = {}

local F = Config.Food
-- Spare = XP past a full bar, carried into the next animal; Path[tier] = the animal played at that tier.
-- Streak / LastBite = the bite streak (GrowConfig.Streak), mirrored to the Streak attribute.
local states: { [Player]: { Xp: number, Spare: number, Scale: number, Path: { [number]: string }, Streak: number, LastBite: number } } = {}
local food: { [number]: { Kind: number, Position: Vector3, Zone: BasePart } } = {}
local nextId = 0
local random = Random.new()

local function biomeOf(zone: BasePart)
	return Config.Biomes[zone.Name]
end

-- The zone's biome list decides; a zone without one grows every land kind (Water kinds only in Water zones).
local function fits(kind, zone: BasePart): boolean
	if kind.Stage > AnimalConfig.MaxTier() then
		return false
	end
	local biome = biomeOf(zone)
	if biome then
		return biome.Foods[kind.Id] ~= nil
	end
	return (kind.Water == true) == (zone:GetAttribute("Water") == true)
end

local function weight(kind, zone: BasePart): number
	local biome = biomeOf(zone)
	return if biome then biome.Foods[kind.Id] else kind.Weight
end

-- A fixed quota per kind (by weight), largest remainders first, so a zone always holds the same mix.
local function quota(zone: BasePart): { number }
	local total, kinds = 0, {}
	for index, kind in F.Kinds do
		if fits(kind, zone) then
			total += weight(kind, zone)
			table.insert(kinds, index)
		end
	end
	local list, rest = {}, {}
	for _, index in kinds do
		local exact = F.PerZone * weight(F.Kinds[index], zone) / total
		for _ = 1, math.floor(exact) do
			table.insert(list, index)
		end
		table.insert(rest, { Index = index, Left = exact - math.floor(exact) })
	end
	table.sort(rest, function(a, b)
		return a.Left > b.Left
	end)
	local i = 1
	while #list < F.PerZone and #rest > 0 do
		table.insert(list, rest[i].Index)
		i = i % #rest + 1
	end
	return list
end

local function entry(id: number)
	local item = food[id]
	return { Id = id, Kind = item.Kind, Position = item.Position }
end

local function spawnFood(zone: BasePart, kind: number): number
	local half = zone.Size / 2
	local position = zone.CFrame:PointToWorldSpace(Vector3.new(
		random:NextNumber(-half.X, half.X), half.Y + F.Height, random:NextNumber(-half.Z, half.Z)))
	nextId += 1
	food[nextId] = { Kind = kind, Position = position, Zone = zone }
	return nextId
end

local function fillZone(zone: BasePart)
	local spawned = {}
	for _, kind in quota(zone) do
		table.insert(spawned, entry(spawnFood(zone, kind)))
	end
	Net.Get("FoodSync"):Fire(Net.All(), { Spawn = spawned })
end

local function animalOf(player: Player)
	-- an unknown id (an admin typo) reads as the start animal instead of erroring on every bite
	return AnimalConfig.Animals[player:GetAttribute("Animal")] or AnimalConfig.Animals[AnimalConfig.START]
end

local function need(player: Player): number
	return Config.Need[animalOf(player).tier]
end

local function mirror(player: Player)
	player:SetAttribute("EvoNeed", need(player))
	player:SetAttribute("EvoXp", states[player].Xp)
end

-- Scales the character to its tier + XP. `force` after a respawn or a new animal; a bite rescales past ScaleStep.
local function applyScale(player: Player, force: boolean?)
	local state = states[player]
	local character = player.Character
	if not (state and character and character:IsDescendantOf(workspace)) then
		return
	end
	local scale = GrowMath.Scale(animalOf(player).tier, state.Xp, need(player))
	if force or math.abs(scale - state.Scale) >= Config.ScaleStep then
		state.Scale = scale
		character:ScaleTo(scale)
	end
end

function GrowService.Give(player: Player, xp: number)
	local state = states[player]
	if not state or player:GetAttribute("ReadyToEvolve") then
		return
	end
	xp = math.floor(xp * ShopService.Multiplier(player, "XpBoost") + 0.5)
	local goal, total = need(player), state.Xp + xp
	local canEvolve = animalOf(player).tier < AnimalConfig.MaxTier()
	state.Xp = math.min(total, goal)
	state.Spare = if canEvolve then math.max(total - goal, 0) else 0
	mirror(player)
	applyScale(player)
	if canEvolve and state.Xp >= goal then
		player:SetAttribute("ReadyToEvolve", true) -- EvolveService takes it from here
	end
end

local function onEvolved(player: Player)
	local state = states[player]
	if not state then
		return
	end
	state.Xp, state.Spare = math.min(state.Spare, need(player) - 1), 0
	mirror(player)
	applyScale(player, true)
end

local function onDeath(player: Player)
	local state = states[player]
	-- while choosing the player is shielded; a reset then must not change what is on offer
	if not state or player:GetAttribute("ReadyToEvolve") then
		return
	end
	local tier = animalOf(player).tier
	if tier == 1 then
		return
	end
	if ShopService.UseCharm(player, "Survivor") then
		return -- the charm keeps the animal and its XP
	end
	local previous = state.Path[tier - 1] or AnimalConfig.ByTier[tier - 1][1].id
	state.Xp = math.floor(Config.Need[tier - 1] * Config.Death.Bar)
	EvolveService.SetAnimal(player, previous)
	mirror(player)
end

-- A flying animal only eats with something solid close under it.
local function airborne(player: Player, root: BasePart, humanoid: Humanoid): boolean
	if animalOf(player).kind ~= "Flying" then
		return false
	end
	return Ground.Under(root, humanoid, Flight.FootGap + Flight.ServerGap) == nil
end

local function onEat(player: Player, payload)
	local id = type(payload) == "table" and payload.Id
	local item = type(id) == "number" and food[id]
	local state = states[player]
	if not (item and state) then
		return -- already eaten by someone else: every client was told to remove it
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local animal = animalOf(player)
	local reach = GrowMath.Reach(animal.tier, state.Xp, need(player)) * ShopService.Multiplier(player, "ReachBoost")
		+ Config.Slack
	if not (root and humanoid and humanoid.Health > 0 and not player:GetAttribute("ReadyToEvolve")
		and GrowMath.CanEat(animal, item.Kind) and not airborne(player, root, humanoid)
		and (root.Position - item.Position).Magnitude <= reach) then
		Net.Get("FoodSync"):Fire(player, { Spawn = { entry(id) } }) -- put the piece the client hid back
		return
	end
	food[id] = nil
	Net.Get("FoodSync"):Fire(Net.All(), { Remove = { id } })
	-- a bite within Streak.Window of the last one keeps the streak going; from Streak.Count on it pays Bonus
	local now, S = os.clock(), Config.Streak
	state.Streak = if now - state.LastBite <= S.Window then state.Streak + 1 else 1
	state.LastBite = now
	player:SetAttribute("Streak", state.Streak)
	local biome = biomeOf(item.Zone)
	local xp = F.Kinds[item.Kind].Xp * (if biome then biome.Xp else 1) * (if state.Streak >= S.Count then S.Bonus else 1)
	GrowService.Give(player, xp)
	DataService.AddCash(player, F.Kinds[item.Kind].Coins or 0)
	task.delay(F.Respawn, function()
		if item.Zone:IsDescendantOf(workspace) then
			Net.Get("FoodSync"):Fire(Net.All(), { Spawn = { entry(spawnFood(item.Zone, item.Kind)) } })
		end
	end)
end

local function onCharacter(player: Player, character: Model)
	if not character:IsDescendantOf(workspace) then
		character.AncestryChanged:Wait()
	end
	applyScale(player, true)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		onDeath(player)
	end)
end

local function onPlayer(player: Player)
	states[player] = { Xp = 0, Spare = 0, Scale = 0, Path = {}, Streak = 0, LastBite = 0 }
	local function changed()
		local animal = animalOf(player)
		states[player].Path[animal.tier] = animal.id
		mirror(player)
		applyScale(player, true)
	end
	player:GetAttributeChangedSignal("Animal"):Connect(changed)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player.CharacterAppearanceLoaded:Connect(function()
		applyScale(player, true)
	end)
	changed()
	if player.Character then
		onCharacter(player, player.Character)
	end
end

function GrowService.Start()
	EvolveService.Evolved.Event:Connect(onEvolved)

	Net.Get("FoodAsk"):Connect(function(player)
		local all = {}
		for id in food do
			table.insert(all, entry(id))
		end
		Net.Get("FoodSync"):Fire(player, { Reset = true, Spawn = all })
	end)
	Net.Get("FoodEat"):Connect(onEat)

	CollectionService:GetInstanceAddedSignal(F.ZoneTag):Connect(fillZone)
	local zones = CollectionService:GetTagged(F.ZoneTag)
	for _, zone in zones do
		fillZone(zone)
	end
	if #zones == 0 then
		warn(`[Grow] no part is tagged {F.ZoneTag}: no food will spawn until one is`)
	end

	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return GrowService
