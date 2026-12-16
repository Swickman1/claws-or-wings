--[[
	GrowMath - the size and eating rules, read by the server (the truth) and the client (prediction).
	tier = the animal's tier; xp / need = the player's EvoXp and EvoNeed attributes.
]]
local Config = require(script.Parent.Parent.Config.GrowConfig)

local GrowMath = {}

function GrowMath.Scale(tier: number, xp: number, need: number): number
	local range = Config.Scale[tier]
	local share = if need > 0 then math.clamp(xp / need, 0, 1) else 0
	return range[1] + (range[2] - range[1]) * share
end

function GrowMath.Reach(tier: number, xp: number, need: number): number
	return Config.Reach * GrowMath.Scale(tier, xp, need)
end

-- `animal` is an AnimalConfig entry. It can eat a food kind that is in its diet and not too big for its tier.
function GrowMath.CanEat(animal, kind: number): boolean
	local food = Config.Food.Kinds[kind]
	return food ~= nil and animal.tier >= food.Stage and table.find(animal.diet or {}, food.Diet) ~= nil
end

return GrowMath
