--[[
	AbilityConfig - each animal's signature move (AbilityService / AbilityController; the button is the interface's
	Interface/Ability). One key (Q, or X on a pad) or the round touch button uses it; then it waits Cooldown seconds.
	The client moves its own character (it owns the physics); the server keeps the real cooldown and the effects other
	players feel (the Fox's pounce bite, the Sparrow's stamina).
	  Sprint  WalkSpeed x Speed for Time seconds                                  (Mouse: Scurry)
	  Dash    a burst along the look direction at Speed studs/s for Time seconds  (Rabbit)
	  Burst   a bird climbs at Rise studs/s for Time s and gets Refund stamina; launches from the ground (Sparrow)
	  Pounce  a leap (Forward + Up studs/s); for Window seconds your bites skip the wind-up, ignore facing and reach
	          Reach times further (Fox)
	  Call    the Count nearest pieces you can eat within Radius studs get a marker for Time seconds (Crow)
	Animals with no row (tiers 4-6 for now) have no ability and no button.
]]
return {
	Bridges = { "AbilityUse" },

	Input = { Context = "Ability", Priority = 2000, Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonX } },
	Slack = 0.3, -- seconds the server forgives on a cooldown (lag)

	Animals = {
		Mouse = { Name = "Scurry", Kind = "Sprint", Cooldown = 7, Time = 1.6, Speed = 1.8, Icon = "paw" },
		Rabbit = { Name = "Dash", Kind = "Dash", Cooldown = 6, Time = 0.28, Speed = 75, Icon = "paw" },
		Sparrow = { Name = "Burst Climb", Kind = "Burst", Cooldown = 8, Time = 0.7, Rise = 40, Refund = 25, Icon = "wing" },
		Fox = { Name = "Pounce", Kind = "Pounce", Cooldown = 8, Forward = 55, Up = 32, Window = 1.2, Reach = 1.5, Icon = "paw" },
		Crow = { Name = "Food Call", Kind = "Call", Cooldown = 10, Radius = 90, Count = 12, Time = 6, Icon = "feather" },
	},
}
