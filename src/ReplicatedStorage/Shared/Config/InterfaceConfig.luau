--[[
	InterfaceConfig - every LAYOUT and timing knob of the game's own interface (Shared/Interface, host:
	InterfaceController). Built from scratch with the Deadly Hide and Seek method (own builder kit, springs, a scaled
	stage, sounds), in this game's own look, "Dusk Camp": colours, fonts and shapes are in LookConfig, never here.
	Sizes are reference px on a stage Height px high (phones draw it Small high, so everything is bigger there).
	The interface sends nothing itself: the host uses EvolveConfig.Bridges.
]]
return {
	NewUI = true, -- false = the old pack screens (XpBarController / EvolveController) run instead

	Order = 5, -- ScreenGui DisplayOrder
	Height = 790, Small = 560, Narrow = 1190, -- stage: reference height, a phone's height, the least reference width
	Touch = 48, -- least real px a thumb target gets
	SmallWords = 1.22, -- small words grow by this on a stage lower than Height (phones)
	Bleed = 300, -- px a full-screen shade runs past the stage, under a phone's notch

	Motion = { Freq = 3.6, Damp = 0.68 }, -- the default spring: soft, one small overshoot

	Stats = { health = "Health", bite = "Bite", speed = "Speed" }, -- words for AnimalConfig.STATS

	Attributes = { Animal = "Animal", Xp = "EvoXp", Goal = "EvoNeed" }, -- player attributes (EvolveService / GrowService write them)

	-- Behind a screen that owns the whole screen: dusk falls over the game, the moon and hills rise, fireflies drift
	Backdrop = {
		Shade = 0.06, Time = 0.35,
		Stars = { Count = 22, Size = { 8, 20 }, Low = 0.52 }, -- Low = the share of the height stars stay above
		Moon = { X = 0.84, Y = 150, Size = 150, Glow = 460, GlowTr = 0.62, Rise = 120 },
		Far = { High = 250, Rise = 200 }, -- the hill behind the cards
		Trees = { High = 96, Tile = 384, Lift = 12, Rise = 260 }, -- the tree line and the near hill stand IN FRONT of the cards
		Near = { High = 60 },
		Fireflies = 18,
		Flare = { Size = 900, From = 0.2, Time = 0.55, Tr = 0.35 }, -- the lantern light when a card is picked
		Comet = { Long = 190, Thick = 4, From = { 0.2, 90 }, Move = { 420, 150 }, Time = 0.7, Wait = 0 }, -- a shooting star crosses the sky
	},

	-- The XP strip: hangs on the bottom edge, centred (between a phone's thumbstick and jump button)
	Hud = {
		W = 540, H = 62, Edge = 30, -- Edge = px above the bottom
		Badge = { Size = 96, X = 44, Y = 24, Ring = 6 }, -- the round window the animal looks out of
		Art = { Size = 124, X = 44, Y = 14, Tilt = -4 }, -- the animal breaks out above it
		Tier = { X = 44, Y = 66, W = 74, H = 24, Size = 15, Word = "Tier %d" },
		Name = { X = 106, Y = 5, W = 230, H = 30, Size = 26 },
		Amount = { X = 518, Y = 9, W = 170, H = 24, Size = 17, Tr = 0.15, Max = "Top animal", Full = "Evolve!" },
		Bar = { X = 106, Y = 38, W = 412, H = 14, Freq = 2.4, Damp = 0.85 },
		Enter = { Y = 170 }, -- rises in from below; also where it goes while the evolve screen is up
		Swap = { Scale = 0.3, Kick = 5 }, -- a new animal pops in
		Gain = { Kick = { Rot = -160, Scale = 2 }, Hop = -260 }, -- every XP gain nudges the animal; a full bar hops the strip
		Float = { Word = "+%d", Size = 26, Rise = 38, Time = 0.3, Hold = 0.8 },
		Sparks = { Count = 3, Size = 22, Reach = 46, Time = 0.6 }, -- fireflies thrown from the bar's tip on a gain
	},

	-- The evolve choice: a row of camp cards under a moon that wanes with the time
	Evolve = {
		Title = { Word = "Pick your next animal", Y = 26, W = 700, H = 56, Size = 46, Drop = 4, Enter = -170 },
		Clock = { Y = 92, W = 118, H = 48, Moon = 30, MoonX = 30, NumX = 78, Size = 30 },
		Phone = { Title = { X = -40, Y = 12, Size = 32, W = 420 }, Clock = { X = 266, Y = 14 }, Top = 72, Foot = 60 }, -- one row on a low stage
		Late = 5, -- seconds left when the clock turns red and ticks
		Card = { W = 340, H = 486, Gap = 26, Top = 150, Over = 46, Foot = 82 }, -- Top = stage px above the row, Over = art above its card
		Scene = { X = 14, Y = 14, W = 312, H = 190, Lantern = { Size = 330, Y = 0.62, Tr = 0.8, Lit = 0.56 } },
		Art = { Size = 264, Y = 90, Hover = { Scale = 1.08, Rot = -3 }, Freq = 3, Damp = 0.5, From = 0.6 },
		Name = { X = 18, Y = 212, W = 196, Size = 44, High = 50 },
		Role = { Right = 16, Y = 222, H = 30, Size = 15, Icon = 18, Pad = 11 },
		Stat = { Y = 272, Step = 26, Word = { X = 18, W = 74, Size = 18, Tr = 0.15 }, Bar = { X = 98, W = 150, H = 10 },
			Num = { X = 254, W = 30, Size = 19 }, Change = { X = 290, W = 38, Size = 17 }, Fill = { Time = 0.5, Wait = 0.3, Gap = 0.07 } },
		Ability = { X = 18, Y = 354, Size = 21, High = 26 },
		Eats = { X = 18, Y = 380, Size = 16, High = 20, Tr = 0.32, Word = "Eats %s" },
		Button = { X = 14, Y = 412, H = 54, Size = 27, Word = "Become %s" },
		Edge = { Thick = 4, Hover = 0.45 }, -- the Sun outline: faint under the pointer, solid on the card you picked
		Feel = { grow = 1.04, press = 0.96, lift = 10 },
		Deal = { Y = 720, Tilt = 9, First = 0.1, Gap = 0.09 },
		Pick = { Scale = 1.12, Y = -16, Kick = 4, Hold = 0.95, Fall = 760, Tilt = 12, Sink = 0.5,
			Throw = { Count = 12, Size = 40, Reach = 330, Time = 0.8 }, Flies = { Count = 14, Size = 30, Reach = 420, Time = 0.9 } },
		Close = 0.3,
	},

	Sounds = { -- interface moment -> SoundConfig name
		Hover = "Hover", Click = "Click", Open = "EvolveOpen", Deal = "EvolveDeal", Pick = "EvolvePick", Sting = "EvolveSting",
		Tick = "Tick", Gain = "Gain", Full = "XpFull",
	},
	GainPitch = { From = 1.3, To = 2 }, -- the gain tick climbs as the bar fills
}
