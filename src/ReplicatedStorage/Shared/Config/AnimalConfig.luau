--!strict
--[[
	AnimalConfig - the ONE list of animals. The eat / grow loop, the evolve cards, the XP bar and the Animal Index
	all read it; no animal value lives anywhere else. Roster and rules: plan/game-plan.md. First written by Forge
	(place prototype), moved here by Rook 2026-12-15 with card art added.

	Stats are 1-20. Balance rule (AnimalConfig.Validate, warned at server start):
	  power = health + bite + speed, plus FLIGHT_VALUE for flyers.
	  * Inside a tier a flyer's power may not be higher than the tier's land animal.
	  * A flyer's health and bite are lower than every non-flyer in its tier (fast but fragile).
	  * No option in a tier may out-score another by more than MAX_POWER_GAP.
	XP needed per tier is GrowConfig.Tiers (the eat / grow loop owns XP), not here.
	art = card / bar picture (art/out, uploaded under the place owner). "" = not drawn yet.
]]
export type Kind = "Land" | "Flying"
export type Role = "Land" | "Flying" | "Specialist"
export type Animal = {
	id: string,
	name: string,
	tier: number,
	kind: Kind,
	role: Role,
	health: number,
	bite: number,
	speed: number,
	flightTime: number?, -- seconds of stamina in the air (flyers only)
	ability: string, -- short: it is one line on a phone card
	eats: string,
	diet: { string }?, -- GrowConfig food Diet groups this animal eats (set from DIET below)
	color: Color3,
	art: string,
}

local AnimalConfig = {}

AnimalConfig.START = "Mouse"
AnimalConfig.MAX_TIER_DEFAULT = 3 -- first build ships tiers 1-3; ReplicatedStorage attribute EvolveMaxTier overrides
AnimalConfig.FLIGHT_VALUE = 4
AnimalConfig.MAX_POWER_GAP = 2
AnimalConfig.STAT_MAX = 20
AnimalConfig.STATS = { "health", "bite", "speed" } -- card bar order

local ROLE_ORDER = { Land = 1, Flying = 2, Specialist = 3 }
local rgb = Color3.fromRGB
local ART = "rbxassetid://"

local list: { Animal } = {
	{ id = "Mouse", name = "Mouse", tier = 1, kind = "Land", role = "Land", health = 3, bite = 2, speed = 5,
		ability = "Hides in burrows", eats = "Berries, seeds, bugs", color = rgb(170, 160, 150), art = ART .. "137517196797952" },

	{ id = "Rabbit", name = "Rabbit", tier = 2, kind = "Land", role = "Land", health = 6, bite = 4, speed = 6,
		ability = "Sprint burst", eats = "Carrots, clover", color = rgb(225, 215, 200), art = ART .. "73722661589730" },
	{ id = "Sparrow", name = "Sparrow", tier = 2, kind = "Flying", role = "Flying", health = 3, bite = 2, speed = 7, flightTime = 4,
		ability = "Short flight", eats = "Bugs, tree seeds", color = rgb(160, 110, 70), art = ART .. "76471033450619" },

	{ id = "Fox", name = "Fox", tier = 3, kind = "Land", role = "Land", health = 8, bite = 7, speed = 6,
		ability = "Pounce on flyers", eats = "Mice, eggs, fish", color = rgb(220, 120, 50), art = ART .. "118528422007899" },
	{ id = "Crow", name = "Crow", tier = 3, kind = "Flying", role = "Flying", health = 5, bite = 4, speed = 8, flightTime = 7,
		ability = "Steals dropped food", eats = "Nest eggs, scraps", color = rgb(50, 50, 60), art = ART .. "133545925642983" },

	{ id = "Wolf", name = "Wolf", tier = 4, kind = "Land", role = "Land", health = 10, bite = 9, speed = 7,
		ability = "Howl shows prey", eats = "Rabbits, foxes", color = rgb(120, 125, 135), art = ART .. "96959256997556" },
	{ id = "Owl", name = "Owl", tier = 4, kind = "Flying", role = "Flying", health = 6, bite = 7, speed = 9, flightTime = 9,
		ability = "Silent dive", eats = "Mice, rabbits", color = rgb(140, 115, 90), art = "" },
	{ id = "Boar", name = "Boar", tier = 4, kind = "Land", role = "Specialist", health = 12, bite = 8, speed = 5,
		ability = "Knock-back charge", eats = "Roots, foxes", color = rgb(105, 75, 55), art = "" },

	{ id = "Bear", name = "Bear", tier = 5, kind = "Land", role = "Land", health = 14, bite = 12, speed = 5,
		ability = "Swipe hits many", eats = "Fish, honey, wolves", color = rgb(95, 65, 40), art = "" },
	{ id = "Eagle", name = "Eagle", tier = 5, kind = "Flying", role = "Flying", health = 8, bite = 9, speed = 10, flightTime = 12,
		ability = "Grab and carry", eats = "Fish, foxes, crows", color = rgb(150, 100, 55), art = "" },
	{ id = "Crocodile", name = "Crocodile", tier = 5, kind = "Land", role = "Specialist", health = 12, bite = 13, speed = 5,
		ability = "Ambush from water", eats = "Fish, drinkers", color = rgb(80, 110, 60), art = "" },

	{ id = "Elephant", name = "Elephant", tier = 6, kind = "Land", role = "Land", health = 18, bite = 12, speed = 5,
		ability = "Stomp shockwave", eats = "Trees, melons", color = rgb(150, 150, 155), art = "" },
	{ id = "Dragon", name = "Dragon", tier = 6, kind = "Flying", role = "Flying", health = 10, bite = 11, speed = 10, flightTime = 15,
		ability = "Fire breath", eats = "Tier 4-5 animals", color = rgb(180, 40, 40), art = "" },
	{ id = "TRex", name = "T-Rex", tier = 6, kind = "Land", role = "Specialist", health = 14, bite = 16, speed = 5,
		ability = "Slowing roar", eats = "Tier 4-5 animals", color = rgb(90, 120, 80), art = "" },
}

-- What each animal eats from the ground (GrowConfig.Food Diet groups). Meat also comes from biting smaller animals.
local DIET: { [string]: { string } } = {
	Mouse = { "Plant", "Bug" },
	Rabbit = { "Plant" },
	Sparrow = { "Bug", "Plant" },
	Fox = { "Meat", "Egg", "Bug", "Fish" }, -- fish: the pond (2x XP) needs a tier-3 eater (Codex review)
	Crow = { "Egg", "Bug", "Meat", "Plant" },
	Wolf = { "Meat", "Egg" },
	Owl = { "Meat", "Bug" },
	Boar = { "Plant", "Bug", "Meat" },
	Bear = { "Fish", "Plant", "Meat" },
	Eagle = { "Fish", "Meat" },
	Crocodile = { "Fish", "Meat" },
	Elephant = { "Plant" },
	Dragon = { "Meat", "Fish" },
	TRex = { "Meat" },
}

AnimalConfig.Animals = {} :: { [string]: Animal }
AnimalConfig.ByTier = {} :: { [number]: { Animal } }
for _, a in list do
	a.diet = DIET[a.id] or { "Plant" }
	AnimalConfig.Animals[a.id] = a
	local t = AnimalConfig.ByTier[a.tier] or {}
	table.insert(t, a)
	AnimalConfig.ByTier[a.tier] = t
end
for _, t in AnimalConfig.ByTier do
	table.sort(t, function(x, y)
		return ROLE_ORDER[x.role] < ROLE_ORDER[y.role]
	end)
end

function AnimalConfig.Power(a: Animal): number
	return a.health + a.bite + a.speed + (if a.kind == "Flying" then AnimalConfig.FLIGHT_VALUE else 0)
end

function AnimalConfig.MaxTier(): number
	local override = game:GetService("ReplicatedStorage"):GetAttribute("EvolveMaxTier")
	return if typeof(override) == "number" then override else AnimalConfig.MAX_TIER_DEFAULT
end

-- Animals offered when evolving out of currentId: every animal of the next tier, land first, then flying, then
-- specialist. Empty at the top tier.
function AnimalConfig.GetOptions(currentId: string): { string }
	local cur = AnimalConfig.Animals[currentId]
	if cur.tier >= AnimalConfig.MaxTier() then
		return {}
	end
	local ids = {}
	for _, a in AnimalConfig.ByTier[cur.tier + 1] do
		table.insert(ids, a.id)
	end
	return ids
end

-- Returns a list of rule breaks; empty means the roster is balanced.
function AnimalConfig.Validate(): { string }
	local problems = {}
	for tier, animals in AnimalConfig.ByTier do
		if tier == 1 then
			continue
		end
		local land, fly
		local lo, hi = math.huge, -math.huge
		for _, a in animals do
			if a.role == "Land" then
				land = a
			end
			if a.kind == "Flying" then
				fly = a
			end
			local p = AnimalConfig.Power(a)
			lo, hi = math.min(lo, p), math.max(hi, p)
		end
		if not land or not fly then
			table.insert(problems, ("tier %d needs a land and a flying option"):format(tier))
			continue
		end
		local want = if tier <= 3 then 2 else 3
		if #animals ~= want then
			table.insert(problems, ("tier %d offers %d animals, plan says %d"):format(tier, #animals, want))
		end
		if AnimalConfig.Power(fly) > AnimalConfig.Power(land) then
			table.insert(problems, ("tier %d: %s out-scores %s"):format(tier, fly.id, land.id))
		end
		for _, a in animals do
			if a.kind ~= "Flying" and (fly.health >= a.health or fly.bite >= a.bite) then
				table.insert(problems, ("tier %d: %s health/bite not below %s"):format(tier, fly.id, a.id))
			end
		end
		if hi - lo > AnimalConfig.MAX_POWER_GAP then
			table.insert(problems, ("tier %d power gap %d > %d"):format(tier, hi - lo, AnimalConfig.MAX_POWER_GAP))
		end
	end
	return problems
end

return AnimalConfig
