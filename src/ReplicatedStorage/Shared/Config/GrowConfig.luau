--[[
	GrowConfig - eating, XP, growing and death (GrowService / GrowController / GrowMath). Animals and their tier are in
	AnimalConfig; the evolve choice belongs to EvolveService; the XP bar is XpBarController. Here: XP, size and food.

	Need    indexed by animal tier: XP that fills the bar and opens the evolve choice.
	Scale   indexed by animal tier: character scale { at 0 XP, at a full bar }.
	Food    Kinds: Xp + Coins per bite, Diet (who eats it), Stage = the first tier big enough, Weight = spawn share.
	        Kinds above the max tier never spawn. Food is shared by the whole server (first to reach it gets it). Parts tagged ZoneTag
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
		-- Diet = which animals eat it (AnimalConfig diet lists). Stage = smallest tier that can manage it.
		-- Water = only spawns in zones with the Water attribute (the pond); land zones never get it.
		-- Coins = Cash paid per piece (the shop's currency). Model = ReplicatedStorage.FoodModels.<Id> if present.
		Kinds = {
			{ Id = "Seeds", Diet = "Plant", Xp = 4, Coins = 1, Stage = 1, Weight = 30, Size = 1, Color = Color3.fromRGB(230, 200, 120) },
			{ Id = "Berries", Diet = "Plant", Xp = 8, Coins = 1, Stage = 1, Weight = 22, Size = 1.3, Color = Color3.fromRGB(200, 50, 80) },
			{ Id = "Beetle", Diet = "Bug", Xp = 7, Coins = 1, Stage = 1, Weight = 18, Size = 0.9, Color = Color3.fromRGB(40, 70, 60) },
			{ Id = "Worm", Diet = "Bug", Xp = 6, Coins = 1, Stage = 1, Weight = 14, Size = 1, Color = Color3.fromRGB(200, 120, 120) },
			{ Id = "Clover", Diet = "Plant", Xp = 12, Coins = 2, Stage = 2, Weight = 16, Size = 1.5, Color = Color3.fromRGB(80, 170, 70) },
			{ Id = "Carrot", Diet = "Plant", Xp = 20, Coins = 3, Stage = 2, Weight = 10, Size = 1.8, Color = Color3.fromRGB(240, 130, 40) },
			{ Id = "Egg", Diet = "Egg", Xp = 22, Coins = 3, Stage = 2, Weight = 9, Size = 1.4, Color = Color3.fromRGB(235, 225, 200) },
			{ Id = "Meat", Diet = "Meat", Xp = 30, Coins = 4, Stage = 3, Weight = 8, Size = 1.8, Color = Color3.fromRGB(170, 60, 55) },
			{ Id = "Fish", Diet = "Fish", Xp = 35, Coins = 5, Stage = 3, Weight = 30, Size = 2, Color = Color3.fromRGB(120, 150, 170), Water = true },
		},
		LockedTransparency = 0.65, -- food the current animal is too small to eat
	},

	Reach = 5,
	Slack = 8,
	ScaleStep = 0.01, -- the server rescales the character only when its scale moved this much

	Death = { Bar = 0.5 },

}
