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

	-- Behind a screen that owns the whole screen: a plain dim over the live game, so you still see what is going on
	-- (Preston 2026-12-15: "just have a normal background ... where you can see whats going on"). Shade = transparency
	-- top -> middle -> bottom: a little darker under the title and the buttons, lightest in the middle
	Dim = {
		Shade = { { 0, 0.3 }, { 0.5, 0.55 }, { 1, 0.35 } }, Time = 0.3,
		Flare = { Size = 900, From = 0.2, Time = 0.55, Tr = 0.45 }, -- the soft light behind the picked card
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

	-- The animal's ability button (AbilityController.State, AbilityConfig), in the pad's safe-area ScreenGui, real px.
	-- Right / Bottom = px from the safe edge to the button's centre: on touch it sits left of the jump / Up-Down pad.
	Ability = {
		Small = { Size = 62, Right = 145, Bottom = 70 },
		Large = { Size = 96, Right = 250, Bottom = 180 },
		Desktop = { Size = 78, Right = 70, Bottom = 120 },
		Icon = 0.5, -- share of the button
		Name = { Size = 15, H = 20, Gap = 4 }, -- the ability's name under the button
		Num = 0.36, -- the seconds left, as a share of the button
		Key = { Size = 15, W = 26, H = 24 }, -- the key chip (Q) on keyboard / pad
		Pop = { From = 0.82, Time = 0.25 },
	},

	-- Flying animals (FlightController.State, FlightConfig): the stamina pill over the XP strip and the touch Up / Down pad
	Flight = {
		-- the pill: centred, Above px over the XP strip's top; Hide = how far it drops (and fades) while you walk
		Pill = { W = 268, H = 38, Above = 14, Hide = 60, Freq = 3.6, Damp = 0.7 },
		Icon = { X = 25, Size = 26 }, -- the feather; at Low or less it turns into the falling arrow
		Bar = { X = 48, W = 160, H = 12, Freq = 6, Damp = 1 }, -- Codex's flight spec: a 160 x 12 bar
		Mark = { W = 4, Over = 10 }, -- the relaunch tick at FlightConfig.LaunchMin: Over = px taller than the bar
		Num = { Right = 14, W = 50, Size = 16 }, -- "64%", right-aligned in the pill (16 px by the spec)
		Arrow = { Size = 22, Bob = 5, Seconds = 0.4 },
		Empty = { Kick = { X = 9 } }, -- the pill shakes once when it runs dry
		-- the pad, in REAL px on the device safe area: Roblox's own jump button art and size (Preston's taste: touch
		-- action buttons are the real jump button with their own glyph). Down sits where the jump button sits (birds
		-- cannot jump, so Roblox hides its button), Up stacks above it. Small = a screen whose short side <= SmallAt
		Pad = {
			SmallAt = 500,
			Small = { Size = 70, Right = 60, Bottom = 55, Gap = 10 }, -- Right / Bottom = px from the safe edge to Down's centre
			Large = { Size = 120, Right = 110, Bottom = 150, Gap = 14 },
			-- taste-ok: no-builtin-textures touch action buttons ARE Roblox's real jump button art (taste.md, RM 2026-10-31)
			Art = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png",
			Rest = Vector2.new(1, 146), Held = Vector2.new(146, 146), Cell = Vector2.new(144, 144), -- the jump cell; Down = it turned over
		},
	},

	-- The evolve choice: a row of camp cards under a moon that wanes with the time
	Evolve = {
		Title = { Word = "Pick your next animal", Y = 26, W = 700, H = 52, Size = 42, Drop = 4, Enter = -170 },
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
		Guard = 0.45, -- seconds the cards ignore presses after the screen opens: a tap already down cannot pick for you
		-- the card the timer will choose (EvolveService: the left one) says so; in the last seconds it counts down
		Auto = { Word = "Auto-pick", Late = "Auto-pick in %d", X = 24, Y = 24, H = 30, Size = 15, Pad = 12, Kick = 3 },
		Key = { Size = 18, W = 30, Pad = 12 }, -- the number key chip on each button (keyboard players: 1, 2, 3)
		Deal = { Y = 720, Tilt = 9, First = 0.1, Gap = 0.09 },
		Pick = { Scale = 1.12, Y = -16, Kick = 4, Hold = 0.95, Fall = 760, Tilt = 12, Sink = 0.5,
			Throw = { Count = 12, Size = 40, Reach = 330, Time = 0.8 }, Flies = { Count = 14, Size = 30, Reach = 420, Time = 0.9 } },
		Close = 0.3,
	},

	-- The coin purse on the HUD (top left, under Roblox's buttons) and the camp shop it opens (ShopConfig items; the
	-- server is ShopService). Purse.Key opens it on a keyboard; Esc / the cross closes it.
	Shop = {
		Coin = "Cash", -- the player attribute holding your coins (DataConfig.Currency, mirrored by DataService)
		Charm = "Charm", -- a charm count is the player attribute Charm<Id> (ShopService)
		Purse = { X = 24, Y = 66, W = 150, H = 48, Coin = 30, CoinX = 28, NumX = 52, Size = 26, Count = 0.5,
			Button = { W = 92, H = 48, Gap = 10, Word = "Shop", Size = 24 }, Key = Enum.KeyCode.B },
		Title = { Word = "Camp Shop", Y = 26, W = 600, H = 52, Size = 42, Drop = 4, Enter = -170 },
		Wallet = { Y = 92, W = 170, H = 48 }, -- your coins, under the title
		Phone = { Title = { X = -60, Y = 12, Size = 32, W = 360 }, Wallet = { X = 230, Y = 14 }, Top = 72, Foot = 40 },
		Close = { Size = 56, Right = 40, Y = 30, Cross = 26, Thick = 6 },
		Card = { W = 300, H = 420, Gap = 26, Top = 160, Foot = 60 },
		Window = { X = 14, Y = 14, W = 272, H = 150, Icon = 104, Glow = 240, Scene = "Land" }, -- Scene = a LookConfig.Dusk scene
		Kind = { X = 24, Y = 128, H = 26, Size = 14, Pad = 10, Boost = "%d MIN BOOST", Charm = "CHARM" },
		Name = { X = 18, Y = 174, W = 264, Size = 34, High = 40 },
		Blurb = { X = 18, Y = 216, W = 264, High = 60, Size = 18, Tr = 0.12 },
		Status = { Y = 290, H = 30, Size = 17, Tr = 0.15, Bar = { W = 264, H = 10, Y = 322 }, Pip = { Size = 18, Gap = 8 },
			Off = "Not running", On = "%s left", Have = "You have %d / %d" },
		Button = { X = 14, Y = 346, H = 56, Size = 28, Coin = 26, Full = "Full", Poor = "Need %d more", Busy = "Try again" },
		Feel = { grow = 1.03, press = 0.97, lift = 8 },
		Deal = { Y = 640, First = 0.08, Gap = 0.08 },
		Bought = { Kick = { Scale = 3, Rot = -20 }, Flies = { Count = 12, Size = 30, Reach = 260, Time = 0.8 } },
		Shake = { X = 520, Hold = 1.4 }, -- a refused buy: px/s knocked sideways, seconds its reason stays on the button
		Leave = 0.3, -- seconds the screen takes to leave
		-- each item's picture (an Art name) and colour (a LookConfig.Color name)
		Items = { XpBoost = { Icon = "fx_star", Tint = "Leaf" }, ReachBoost = { Icon = "paw", Tint = "Ember" }, Survivor = { Icon = "moon", Tint = "Sky" } },
	},

	Sounds = { -- interface moment -> SoundConfig name
		Hover = "Hover", Click = "Click", Open = "EvolveOpen", Deal = "EvolveDeal", Pick = "EvolvePick", Sting = "EvolveSting",
		Tick = "Tick", Gain = "Gain", Full = "XpFull", Buy = "Purchase", Nope = "Error",
	},
	GainPitch = { From = 1.3, To = 2 }, -- the gain tick climbs as the bar fills
}
