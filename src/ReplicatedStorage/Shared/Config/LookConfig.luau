--[[
	LookConfig - the ONE source for how Claws or Wings looks: "Dusk Camp". Palette, dusk skies, type, shape and the
	living-sky numbers. Interface/HudStyles draws with it; no colour, font or corner size is written anywhere else.
	The look and its reasons: docs/ART_BIBLE.md. Preston picked mockup C on 2026-12-15 ("we like C but maybe spice it
	up a bit more make it even higher quality").
]]
local rgb = Color3.fromRGB

local LookConfig = {}

LookConfig.Color = {
	Night = rgb(34, 44, 62), -- every panel, card, pill
	NightLow = rgb(26, 34, 50), -- the bottom of a panel (panels darken a little downward)
	Deep = rgb(12, 16, 26), -- hard shadows, words on a bright piece
	Slate = rgb(58, 73, 98), -- empty tracks, quiet lines
	Paper = rgb(246, 235, 211), -- all words on night
	Sun = rgb(245, 185, 58), -- the one thing to press or watch: button, stat fills, clock
	SunLit = rgb(255, 214, 110), -- a Sun piece under the pointer
	SunShade = rgb(196, 132, 26), -- the hard shadow under a Sun piece
	Bark = rgb(59, 42, 32), -- words on Sun
	Leaf = rgb(104, 184, 66), -- XP, Land
	LeafLit = rgb(168, 226, 110), -- the bright edge of the XP bar, a stat that got better
	Sky = rgb(88, 176, 226), -- Flying
	Ember = rgb(255, 146, 72), -- Specialist, campfire light
	Berry = rgb(232, 86, 70), -- danger only: the last seconds, a stat that got worse
	Moon = rgb(255, 244, 214), -- moon, stars
	Firefly = rgb(255, 232, 128),
}

LookConfig.Role = { -- AnimalConfig role -> colour, word, icon (Interface/Art)
	Land = { Color = LookConfig.Color.Leaf, Word = "LAND", Icon = "paw", Throw = "paw" },
	Flying = { Color = LookConfig.Color.Sky, Word = "FLYING", Icon = "wing", Throw = "feather" },
	Specialist = { Color = LookConfig.Color.Ember, Word = "SPECIAL", Icon = "paw", Throw = "paw" },
}

-- Dusk skies, top to horizon, and what stands in them. Backdrop = behind a whole screen; Scenes = a card's window
-- (DiscAt / DiscSize = the sun or moon, as shares of the window; Hills = how high the hills stand in it)
LookConfig.Dusk = {
	Backdrop = { Top = rgb(18, 24, 50), Mid = rgb(64, 58, 108), Low = rgb(206, 120, 92), Far = rgb(36, 46, 78), Trees = rgb(20, 28, 46), Near = rgb(11, 15, 26) },
	Scenes = {
		Land = { Top = rgb(52, 56, 104), Mid = rgb(150, 92, 124), Low = rgb(250, 170, 104), Far = rgb(62, 92, 92), Near = rgb(30, 58, 58), Disc = rgb(255, 226, 150), DiscAt = { 0.22, 0.6 }, DiscSize = 0.5, Hills = 0.66 },
		Flying = { Top = rgb(20, 28, 64), Mid = rgb(48, 78, 136), Low = rgb(132, 164, 208), Far = rgb(44, 66, 110), Near = rgb(26, 42, 78), Disc = rgb(255, 244, 214), DiscAt = { 0.76, 0.3 }, DiscSize = 0.34, Hills = 0.36, Clouds = true },
		Specialist = { Top = rgb(58, 40, 80), Mid = rgb(168, 76, 84), Low = rgb(255, 162, 84), Far = rgb(96, 56, 66), Near = rgb(52, 30, 44), Disc = rgb(255, 214, 140), DiscAt = { 0.72, 0.58 }, DiscSize = 0.46, Hills = 0.6 },
	},
}

LookConfig.Font = { -- Display = names, titles, buttons, numbers; Small = labels and quiet lines
	Display = { Family = "rbxasset://fonts/families/FredokaOne.json", Weight = "Regular", Style = "Normal" },
	Small = { Family = "rbxasset://fonts/families/Nunito.json", Weight = "ExtraBold", Style = "Normal" },
}

LookConfig.Shape = { -- px on the reference stage
	Card = 28, Scene = 18, Button = 16, -- corner sizes
	Drop = { Card = 11, Pill = 6, Button = 6 }, -- how far the hard shadow sits under its piece
	DropTr = 0.5,
	Tilt = 1.3, -- degrees a card rests at, alternating sign
	Sway = { Degrees = 0.7, Seconds = 3.6 },
}

LookConfig.Sky = { -- the living parts
	Twinkle = { Dim = 0.82, Bright = 0.1, Seconds = { 0.9, 2.4 } },
	Firefly = { Size = { 14, 34 }, Roam = 90, Seconds = { 2.4, 5 }, Dim = 0.9, Bright = 0.15, Blink = { 0.7, 1.8 } },
	Cloud = { Seconds = 14, Tr = 0.25 },
}

return LookConfig
