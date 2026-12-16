--[[
	XpBarConfig - the XP bar at the bottom centre (XpBarView / XpBarController). It reads the player attributes
	Animal, EvoXp and EvoNeed (GrowService writes them) and the animal's name / art / role from AnimalConfig.
	Bottom centre sits between the phone thumbstick and the jump button; the middle of the screen stays empty.
	Boxes are { x, y, w, h } shares of the bar group (x, y = the piece's centre).
]]
local rgb = Color3.fromRGB

return {
	Order = 2,
	-- the group: Height = share of the screen height, width = Height x Aspect, never wider than MaxWidth of the screen
	Group = { Height = 0.07, TouchHeight = 0.13, Aspect = 7.2, MaxWidth = 0.42, Position = UDim2.fromScale(0.5, 0.972) },
	Bar = { Box = { x = 0.575, y = 0.7, w = 0.83, h = 0.5 }, Top = rgb(255, 255, 0), Bottom = rgb(21, 255, 0),
		FullTop = rgb(255, 249, 165), FullBottom = rgb(255, 151, 2) },
	Amount = { Box = { x = 0.575, y = 0.7, w = 0.6, h = 0.42 } }, -- "12 / 30" on the bar
	Name = { Box = { x = 0.43, y = 0.2, w = 0.44, h = 0.44 } }, -- left-aligned over the bar
	Tier = { Box = { x = 0.84, y = 0.22, w = 0.3, h = 0.38 }, Gradient = "Gold", Text = "TIER %d" },
	Icon = { Box = { x = 0.075, y = 0.5, w = 1.5 }, Well = 0.4, Stroke = 0.07, Art = 1.2 }, -- w = share of the group HEIGHT (a circle)
	Full = { Text = "EVOLVE!", Pulse = 1.06, Period = 0.5 },

	Motion = {
		Group = { Freq = 4.2, Damp = 0.55 }, Icon = { Freq = 3.2, Damp = 0.45 },
		Fill = { Freq = 2.6, Damp = 0.8 },
		GainKick = 1.4, IconKick = { Rot = 220, Scale = 2.4 }, -- every XP gain
		EvolveKick = { Scale = 7 }, IconSwap = { From = 0.3 }, -- a new animal
		Enter = { Y = 140 }, -- the bar rises in when the player's animal first loads
	},
	Float = { Text = "+%d XP", Gradient = "Green", Box = { x = 0.575, y = 0.1, w = 0.4, h = 0.42 }, Rise = 0.9, Time = 0.7, Hold = 0.25 },
	Sounds = { Gain = "Gain", PitchFrom = 1.3, PitchTo = 2, Full = "XpFull" },
	Attributes = { Animal = "Animal", Xp = "EvoXp", Goal = "EvoNeed" }, -- player attributes (GrowService / EvolveService)
	Events = { Hidden = "XpBarHidden" }, -- ClientState event: true hides the bar (the evolve screen is up)
}
