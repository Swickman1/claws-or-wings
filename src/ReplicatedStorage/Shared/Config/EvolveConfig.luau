--[[
	EvolveConfig - the evolve choice: rules, bridges, and every knob of the choice screen (EvolveView).
	  EvolveService     owns the choice (server). The eat / grow loop (GrowService) owns XP: when the bar is full it sets
	                    the player attribute ReadyToEvolve = true. EvolveService then offers the cards, and after the
	                    pick sets Animal, sets ReadyToEvolve = false and fires EvolveService.Evolved (player, from, to).
	  EvolveController  shows the cards when the server offers, sends the pick.
	Player attributes EvolveService writes: Animal (id), ReadyToEvolve (back to false), EvolveShield (true while
	choosing and ShieldAfter seconds after: damage code skips shielded players), AnimalIndex (comma list of every
	animal been).
	Boxes are { x, y, w, h } shares of their parent, measured from its top-left.
]]
local rgb = Color3.fromRGB

return {
	Bridges = {
		"EvolveOffer", -- server -> client { Id = offer number, Options = { id }, Deadline = server time }
		"EvolveChoose", -- client -> server { OfferId = that offer's Id, Animal = id }; a stale OfferId is dropped
		"EvolveDone", -- server -> client { From = id, To = id }
		"EvolveReady", -- client -> server {}: resend my open offer (the screen loaded after it was sent)
		"EvolveCancel", -- server -> client {}: the open offer is void (died while choosing), close the cards
	},

	ChoiceSeconds = 20, -- at zero the LEFT card is taken
	ShieldAfter = 5, -- seconds of shield after the pick

	-- One palette per kind of animal (UiPackConfig.Colors names) + the tag on the card
	Roles = {
		Land = { Palette = "Green", Tag = "LAND", Text = "Green", Flash = rgb(120, 255, 90) },
		Flying = { Palette = "Blue", Tag = "FLYING", Text = "Blue", Flash = rgb(120, 220, 255) },
		Specialist = { Palette = "Orange", Tag = "SPECIAL", Text = "Gold", Flash = rgb(255, 210, 90) },
	},
	Stats = { -- card rows, in AnimalConfig.STATS order
		health = { Label = "HP", Top = rgb(160, 255, 120), Bottom = rgb(30, 200, 60) },
		bite = { Label = "BITE", Top = rgb(255, 150, 130), Bottom = rgb(235, 40, 50) },
		speed = { Label = "SPEED", Top = rgb(150, 235, 255), Bottom = rgb(20, 140, 255) },
	},
	Better = "Green", Worse = "Red", -- a stat number's gradient against the animal you are now (same = white)

	Screen = {
		Order = 20,
		Dim = 0.42, DimTime = 0.25, -- black overlay transparency / fade seconds
		Title = { Text = "EVOLVE!", Gradient = "Gold", Box = { x = 0.5, y = 0.075, w = 0.5, h = 0.105 }, TouchBox = { x = 0.5, y = 0.058, w = 0.5, h = 0.09 } }, -- centre-anchored; Touch* = touch screens
		Timer = { Box = { x = 0.5, y = 0.158, w = 0.26, h = 0.034 }, Seconds = { x = 0.665, y = 0.158, w = 0.06, h = 0.06 },
			TouchBox = { x = 0.5, y = 0.132, w = 0.26, h = 0.034 }, TouchSeconds = { x = 0.665, y = 0.132, w = 0.06, h = 0.06 }, LowSeconds = 5,
			Top = rgb(255, 255, 255), Bottom = rgb(190, 220, 255), LowTop = rgb(255, 150, 130), LowBottom = rgb(235, 40, 50) },
		-- the row of cards: Height = share of the screen height (Touch on touch screens), centred at Y
		Row = { Height = 0.62, TouchHeight = 0.72, Y = 0.62, TouchY = 0.625, MaxWidth = 0.94, Gap = 0.09 }, -- Gap = share of a card's height
	},

	Card = {
		Aspect = 0.7, -- width / height
		Corner = 0.07,
		Shade = { From = 0.36, Dark = 0.38 }, -- a dark fall under the art so the text reads: starts at From, ends at Dark transparency
		Rays = { Box = { x = 0.5, y = 0.24, w = 1.5 }, Transparency = 0.62, Speed = 14 }, -- w = share of the card WIDTH, degrees / s
		Art = { Box = { x = 0.5, y = 0.21, w = 1.05 }, Bob = 0.012, BobPeriod = 2.4, Hover = 1.1, HoverRot = -4 }, -- bigger than the card on purpose
		Tag = { Box = { x = 0.2, y = 0.045, w = 0.46, h = 0.085 }, Rot = -7 },
		Name = { Box = { x = 0.5, y = 0.53, w = 0.9, h = 0.1 } },
		Well = { Box = { x = 0.5, y = 0.705, w = 0.9, h = 0.25 }, Transparency = 0.45, Corner = 0.14 },
		Row = { Label = { x = 0.04, w = 0.31 }, Bar = { x = 0.37, w = 0.43, h = 0.5 }, Value = { x = 0.82, w = 0.16 }, Height = 0.29, Top = 0.045, Gap = 0.02 },
		Ability = { Box = { x = 0.5, y = 0.876, w = 0.92, h = 0.075 }, Gradient = "Gold" },
		Eats = { Box = { x = 0.5, y = 0.95, w = 0.92, h = 0.066 }, Prefix = "Eats: " },
	},

	-- Springs (Mover): Freq = speed, Damp = bounce (lower = bouncier). Y / Lift values are shares of the screen HEIGHT.
	Motion = {
		Card = { Freq = 3.2, Damp = 0.62 },
		Art = { Freq = 3, Damp = 0.5 },
		Title = { Freq = 3.4, Damp = 0.5 },
		Deal = { From = { Y = 0.9, Scale = 0.6, Rot = 9 }, First = 0.08, Gap = 0.07 }, -- cards rise in one after another
		ArtPop = { From = 0.6, Delay = 0.1 }, -- after its card starts
		TitleDrop = { Y = -0.25, Scale = 0.7 },
		BarFill = { Delay = 0.28, Gap = 0.06, Time = 0.45 }, -- stat bars fill once the card has landed
		Hover = { Scale = 1.05, Lift = -0.014 }, Press = { Scale = 0.94 },
		Pick = { Scale = 1.12, Lift = -0.02, Kick = 4, Hold = 0.6 }, -- the picked card, then the screen closes after Hold
		Drop = { Y = 1.1, Scale = 0.8, Rot = 10 }, -- the cards not picked fall away
		Flash = { Time = 0.22, Transparency = 0.25 },
		Close = { Scale = 0, Time = 0.28 },
		TimerKick = 2.2, -- the seconds number pops each second when low
	},

	Sounds = { -- SoundConfig names
		Open = "EvolveOpen", Deal = "EvolveDeal", DealPitch = { 0.9, 1.05, 1.2 }, Hover = "Hover", Pick = "EvolvePick",
		Sting = "EvolveSting", Tick = "Tick",
	},
}
