--[[
	InterfaceConfig - every knob of the game's own interface (Shared/Interface, host: InterfaceController).
	Built from scratch with the Deadly Hide and Seek method: no UI pack pieces. The look ("Fade 3"): near-black ink
	shades that dissolve between one thin white rail and one thin coloured rail, Kanit Heavy Italic, colour only
	from the animal's role, posters for cards, anime light behind what matters, every moving piece on a spring.
	Sizes are reference px on a stage Height px high (phones draw it Small high, so everything is bigger there).
	The interface sends nothing itself: the host uses EvolveConfig.Bridges.
]]
local rgb = Color3.fromRGB

return {
	NewUI = true, -- false = the old pack screens (XpBarController / EvolveController) run instead

	Order = 5, -- ScreenGui DisplayOrder
	Height = 790, Small = 560, Narrow = 1190, -- stage: reference height, a phone's height, the least reference width
	Touch = 48, -- least real px a thumb target gets
	SmallWords = 1.22, -- small words grow by this on a stage lower than Height (phones)
	Bleed = 300, -- px a full-screen shade runs past the stage, under a phone's notch

	Ink = rgb(10, 10, 16), White = rgb(255, 255, 255), Gold = rgb(255, 194, 51),
	Good = rgb(120, 235, 150), Bad = rgb(255, 120, 110), Late = rgb(240, 66, 62),

	Fonts = { -- Ink = everything that sits on the game; Body = the rare plain line
		Ink = { Family = "rbxassetid://12187373592", Weight = "Heavy", Style = "Italic" }, -- Kanit
		Body = { Family = "rbxasset://fonts/families/BuilderSans.json", Weight = "Medium", Style = "Normal" },
	},
	Motion = { Freq = 4.2, Damp = 0.72 }, -- the default spring
	Boil = 0.11, -- seconds per drawing of the anime light's lines

	Roles = { -- AnimalConfig role -> its colour and word
		Land = { Color = rgb(62, 204, 120), Word = "Land" },
		Flying = { Color = rgb(66, 138, 255), Word = "Flying" },
		Specialist = { Color = rgb(255, 194, 51), Word = "Special" },
	},
	Stats = { health = "Health", bite = "Bite", speed = "Speed" }, -- words for AnimalConfig.STATS

	Attributes = { Animal = "Animal", Xp = "EvoXp", Goal = "EvoNeed" }, -- player attributes (EvolveService / GrowService write them)

	-- The card form: the role's colour falling into ink through anime light and comic dots, a rail above and below
	Poster = {
		Stops = { { 0, 0.06, "White" }, { 0.45, 0.42, "Ink" }, { 0.78, 0.86, "Ink" }, { 1, 1, "Ink" } }, -- { at, mix, toward }
		Burst = { Size = 560, At = 0.38, White = 0.55, Tr = 0.72 },
		Tone = { From = 0.34, Tr = 0.45 },
		Rail = { Top = 2, TopTr = 0.25, Low = 4 },
	},

	Backdrop = { Shade = 0.22, Time = 0.25, Light = { Size = 2000, Tr = 0.84 } }, -- behind a screen that owns the whole screen

	-- The XP strip: hangs on the bottom edge, centred (between a phone's thumbstick and jump button)
	Hud = {
		W = 520, H = 66, Edge = 18, -- Edge = px above the bottom
		Art = { Size = 132, X = 70, Y = 12, Tilt = -4, Glow = 190, GlowTr = 0.45 }, -- the animal breaks out above the strip
		Name = { X = 142, Y = 5, W = 236, H = 34, Size = 30 },
		Amount = { X = 494, Y = 9, W = 110, H = 26, Size = 20, Tr = 0.1, Max = "Max" },
		Tier = { X = 70, Y = 54, Size = 17, Word = "Tier %d" },
		Bar = { X = 142, Y = 44, W = 352, H = 12, Freq = 2.6, Damp = 0.8 },
		Enter = { Y = 150 }, -- rises in from below; also where it goes while the evolve screen is up
		Swap = { Scale = 0.3, Kick = 6 }, -- a new animal pops in
		Gain = { Kick = { Rot = -220, Scale = 2.4 }, Bar = 1.2 }, -- every XP gain
		Float = { Word = "+%d", Size = 26, Rise = 34, Time = 0.3, Hold = 0.8 },
	},

	-- The evolve choice: a row of posters under a draining clock
	Evolve = {
		Hang = { W = 560, H = 84, Y = 22, Word = "Evolve", WordAt = { 205, 40, 40 }, NumAt = { 440, 39, 64 }, Rail = 0.8, RailHigh = 6, Enter = -150 },
		Late = 5, -- seconds left when the clock turns red and ticks
		Card = { W = 340, H = 452, Gap = 26, Top = 128, Over = 46, Foot = 24 }, -- Top = stage px above the row, Over = art above its card
		Art = { Size = 330, Y = 122, Hover = { Scale = 1.09, Rot = -3 }, Freq = 3, Damp = 0.5, From = 0.7 },
		Role = { X = 16, Y = 10, Size = 22 },
		Name = { X = 18, Y = 254, Size = 50, High = 56 },
		Stat = { Y = 318, Step = 26, Word = { X = 18, W = 74, Size = 17, Tr = 0.15 }, Bar = { X = 96, W = 148, H = 8 },
			Num = { X = 250, W = 34, Size = 20 }, Change = { X = 291, W = 40, Size = 18 }, Fill = { Time = 0.45, Wait = 0.3, Gap = 0.06 } },
		Ability = { X = 18, Y = 400, Size = 21, High = 26 },
		Eats = { X = 18, Y = 426, Size = 15, High = 20, Tr = 0.2, Word = "Eats %s" },
		Feel = { grow = 1.04, press = 0.96, lift = 8 },
		Deal = { Y = 620, First = 0.04, Gap = 0.07 },
		Pick = { Scale = 1.16, Y = -12, Kick = 5, Hold = 0.75, Fall = 760, Tilt = 14, Flash = 0.22, FlashTr = 0.3, Edge = 5,
			Stars = { Count = 14, Size = 34, Reach = 300, Time = 0.7 } },
		Close = 0.25,
	},

	Sounds = { -- interface moment -> SoundConfig name
		Hover = "Hover", Click = "Click", Open = "EvolveOpen", Deal = "EvolveDeal", Pick = "EvolvePick", Sting = "EvolveSting",
		Tick = "Tick", Gain = "Gain", Full = "XpFull",
	},
	GainPitch = { From = 1.3, To = 2 }, -- the gain tick climbs as the bar fills
}
