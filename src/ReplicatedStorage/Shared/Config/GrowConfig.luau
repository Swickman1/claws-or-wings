--[[
	GrowConfig - eating, XP, growing and death (GrowService / GrowController / GrowMath). Animals and their tier are in
	AnimalConfig; the evolve choice belongs to EvolveService; the XP bar is XpBarController. Here: XP, size and food.

	Need    indexed by animal tier: XP that fills the bar and opens the evolve choice.
	Scale   indexed by animal tier: character scale { at 0 XP, at a full bar }.
	Food    Kinds: Xp per bite, Stage = the first tier that can eat it, Weight = spawn share. Kinds above the max
	        tier never spawn. Food is shared by the whole server (first to reach it gets it). Parts tagged ZoneTag
	        are the feeding grounds: PerZone pieces float Height over each one's top face and come back Respawn
	        seconds after being eaten.
	Reach   studs at scale 1; multiplied by the character's scale. Slack = extra studs the server allows for lag.
	Death   drop one tier, back to the animal you were, with Bar of its bar filled. Tier 1 keeps its XP.
]]
return {
	Bridges = { "FoodSync", "FoodAsk", "FoodEat" },

	Need = { 30, 80, 200, 450, 1000, 2000 },

	Scale = {
		{ 0.5, 0.7 },
		{ 0.7, 0.95 },
		{ 0.95, 1.3 },
		{ 1.3, 1.8 },
		{ 1.8, 2.4 },
		{ 2.4, 3 },
	},

	Food = {
		ZoneTag = "FoodZone",
		PerZone = 80,
		Height = 1.5,
		Respawn = 6,
		Kinds = {
			{ Id = "Seed", Xp = 4, Stage = 1, Weight = 50, Size = 1, Color = Color3.fromRGB(240, 210, 120) },
			{ Id = "Berry", Xp = 10, Stage = 2, Weight = 28, Size = 1.4, Color = Color3.fromRGB(220, 60, 90) },
			{ Id = "Apple", Xp = 25, Stage = 3, Weight = 15, Size = 1.9, Color = Color3.fromRGB(120, 200, 70) },
			{ Id = "Melon", Xp = 60, Stage = 4, Weight = 7, Size = 2.6, Color = Color3.fromRGB(60, 150, 90) },
		},
		LockedTransparency = 0.65, -- food the current animal is too small to eat
	},

	Reach = 5,
	Slack = 8,
	ScaleStep = 0.01, -- the server rescales the character only when its scale moved this much

	Death = { Bar = 0.5 },

}
