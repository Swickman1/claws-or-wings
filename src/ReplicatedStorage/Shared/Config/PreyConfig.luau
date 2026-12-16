--[[
	PreyConfig - animals eating each other (PreyService). A bigger tier bites any smaller-tier animal in reach
	(GrowMath.Reach, the same as food) every Cooldown seconds; a flyer must be on the ground to bite.
	Health   humanoid MaxHealth = AnimalConfig health * HealthPer; a bite does AnimalConfig bite * HealthPer.
	KillXp   the eater gets this share of the victim tier's full bar (GrowConfig.Need).
	NpcTag   models with this tag and an Animal attribute take part too (test dummies, later wild animals).
]]
return {
	HealthPer = 10,
	Cooldown = 0.6,
	KillXp = 0.5,
	Slack = 2, -- studs the server allows for lag
	Tick = 0.1,
	NpcTag = "AnimalNpc",
}
