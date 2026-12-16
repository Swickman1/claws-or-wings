--!strict
--[[
	LookConfig - the ONE source for how Claws or Wings looks: palette, zone scenes, type, shape and motion numbers.
	Every screen reads it; no colour, font or corner size is written anywhere else.
	The look ("a park poster you can play") and its reasons: docs/ART_BIBLE.md. Mockups: docs/proof/look/.
	PROPOSAL until Preston approves the mockup (2026-12-15).
]]
local rgb = Color3.fromRGB

export type Zone = { sky: Color3, far: Color3, mid: Color3, near: Color3, sun: Color3 }

local LookConfig = {}

LookConfig.Color = {
	Paper = rgb(246, 235, 211), -- every panel, card, pill
	PaperShade = rgb(234, 220, 189), -- empty tracks, dividers
	Bark = rgb(59, 42, 32), -- all text and icons on paper; never pure black
	Leaf = rgb(93, 168, 58), -- progress, XP, Land
	Sky = rgb(79, 168, 216), -- Flying, flight stamina
	Sun = rgb(245, 185, 58), -- the one thing to press or watch
	SunShade = rgb(201, 139, 28), -- the hard shadow under a Sun button
	Berry = rgb(217, 72, 59), -- danger only
}

LookConfig.Kind = { -- chip colour per AnimalConfig kind
	Land = LookConfig.Color.Leaf,
	Flying = LookConfig.Color.Sky,
}

LookConfig.Zones = {
	Meadow = { sky = rgb(248, 217, 139), far = rgb(169, 211, 107), mid = rgb(111, 176, 69), near = rgb(63, 138, 58), sun = rgb(255, 243, 196) },
	Forest = { sky = rgb(191, 227, 214), far = rgb(95, 163, 122), mid = rgb(60, 127, 99), near = rgb(36, 90, 73), sun = rgb(255, 246, 216) },
	Peaks = { sky = rgb(207, 228, 245), far = rgb(157, 185, 214), mid = rgb(109, 143, 184), near = rgb(68, 95, 140), sun = rgb(255, 250, 230) },
	Badlands = { sky = rgb(246, 200, 155), far = rgb(227, 154, 91), mid = rgb(199, 107, 62), near = rgb(142, 70, 48), sun = rgb(255, 236, 200) },
} :: { [string]: Zone }

LookConfig.TierZone = { "Meadow", "Meadow", "Forest", "Forest", "Peaks", "Badlands" } -- plan/game-plan.md zones by tier

LookConfig.Font = {
	Display = Font.new("rbxasset://fonts/families/FredokaOne.json"),
	Small = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold),
	SmallHeavy = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy),
}

LookConfig.Shape = { -- px on the 720-high reference stage
	CardCorner = 26,
	SceneCorner = 17,
	ButtonCorner = 17,
	Border = 12, -- paper around a scene window
	ShadowDrop = { Card = 9, Pill = 6, Button = 6 },
	ShadowTransparency = 0.72, -- Bark at 28 %
	CardTilt = 1.2, -- degrees, alternating sign per card
	BreakOut = 44, -- how far the animal rises above the scene window
	MinText = 15,
}

LookConfig.Motion = {
	Enter = { Frequency = 3.2, Damping = 0.62 }, -- grow up from the bottom edge, one soft overshoot
	DealGap = 0.08,
	Sway = { Degrees = 0.6, Seconds = 4 },
	Hover = { Lift = 8, Frequency = 5, Damping = 0.75 },
	Press = 0.95,
	XpFill = 0.8,
}

return LookConfig
