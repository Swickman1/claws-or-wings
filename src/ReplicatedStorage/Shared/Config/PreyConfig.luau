--[[
	PreyConfig - animals eating each other (PreyService, PreyController). A bigger tier bites a smaller-tier animal
	in reach (GrowMath.Reach, the same as food); a flyer must be on the ground to bite.
	Health   humanoid MaxHealth = AnimalConfig health * HealthPer; a bite does AnimalConfig bite * HealthPer.
	KillXp   the eater gets this share of the victim tier's full bar (GrowConfig.Need).
	NpcTag   models with this tag and an Animal attribute take part too (test dummies, later wild animals).

	A bite is not instant: the eater locks on, both sides get "PreyWarn", and Warn seconds later the bite lands
	only if the prey is still in reach AND in front of the eater (Front = minimum dot of the eater's look and the
	direction to the prey). Then the eater waits Cooldown, and the bitten prey can't be bitten for Escape seconds.
	Spawn    a fresh character can't be bitten for Shield seconds (ends early when it starts a bite) and appears on
	         the spawn furthest from anything that can eat it.
	RepeatKill  killing the same player again within this many seconds pays nothing.
	Sense    PreyController: markers on animals within Radius (green = you can eat it, red = it can eat you,
	         grey = same tier); Hunted = a predator this close and closing in shows the warning arrow.
]]
return {
	Bridges = { "PreyWarn" },

	HealthPer = 10,
	Cooldown = 1,
	Warn = 0.35,
	Front = 0.2,
	Escape = 0.75,
	KillXp = 0.5,
	Slack = 2, -- studs the server allows for lag
	Tick = 0.1,
	NpcTag = "AnimalNpc",

	Spawn = { Shield = 8 },
	RepeatKill = 60,

	Sense = {
		Radius = 45,
		Hunted = 30,
		Hold = 1.5, -- seconds the HUNTED warning stays after the predator last closed in
		Colors = {
			Prey = Color3.fromRGB(110, 220, 110),
			Predator = Color3.fromRGB(235, 70, 60),
			Equal = Color3.fromRGB(175, 175, 175),
		},
	},
}
