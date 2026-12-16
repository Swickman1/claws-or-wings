--[[
	HudStyles - the interface's look, "Dusk Camp": night-blue panels on hard shadows, windows onto a dusk sky, one
	Sun-yellow thing to press, and a sky that is alive (stars twinkle, fireflies drift, the moon wanes with the clock).
	EVERY look decision is here, its colours / fonts / shapes in LookConfig and its sizes in InterfaceConfig:
	restyling the game means rewriting this file and the art, not the screens.
	  H.Panel(kit, parent, w, h, corner, drop, opts)   a night panel on its shadow; returns holder, body
	  H.Scene(kit, parent, w, h, at, role, z)          a card's window onto its dusk; returns the window, lit(on)
	  H.Chip(kit, parent, role, at, C, z)              the LAND / FLYING pill, right-anchored
	  H.Button(kit, parent, w, h, at, word, size, z)   the Sun block; returns lit(on)
	  H.Bar(kit, parent, w, h, at, color, lit)         a progress bar; returns its fill: its X scale is how full it is
	  H.Clock(kit, parent, at)                         the moon clock; returns { Holder, Num, Set(share), Late() }
	  H.Backdrop(kit, root, host)                      dusk over a whole screen; returns { Shade, Flare, Comet, Leave }
	  H.Title(kit, parent, s, size, w, h, at, drop, z) words on the open sky
	  H.Sway(gui, index)                               a card rocking on its pin; returns the tween
	  H.Twinkles / H.Fireflies                         the living sky
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Kit = require(script.Parent.Kit)

local V, px = Vector2.new, Kit.Px
local C, S, SKY = LookConfig.Color, LookConfig.Shape, LookConfig.Sky
local WHITE = Color3.new(1, 1, 1)
local FULL, CENTRE, MID = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V(0.5, 0.5)
local rand = Random.new()

local H = {}

-- there and back, for ever
local function loop(inst: Instance, seconds: number, props: { [string]: any }, wait: number?)
	TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, wait or 0), props):Play()
end

function H.Panel(kit, parent: Instance, w: number, h: number, corner: number, drop: number, o: Kit.Opts?): (Frame, Frame)
	local holder = kit:Box(parent, w, h, o)
	kit:Fill(holder, w, h, C.Deep, { pos = px(0, drop), corner = corner, tr = S.DropTr, name = "Drop" })
	local body = kit:Fill(holder, w, h, WHITE, { corner = corner, z = 2, name = "Body" })
	Kit.Fade(body, 90, nil, { C.Night, C.NightLow })
	return holder, body
end

-- a dusk sky: three colours, top to horizon
local function sky(kit, parent: Instance, colors, o: Kit.Opts): Frame
	local f = kit:Fill(parent, 0, 0, WHITE, o)
	Kit.Fade(f, 90, nil, { colors.Top, colors.Mid, colors.Low })
	return f
end

function H.Twinkles(kit, parent: Instance, count: number, sizes: { number }, low: number, z: number, into: { Instance }?)
	local T = SKY.Twinkle
	for _ = 1, count do
		local s = rand:NextNumber(sizes[1], sizes[2])
		local star = kit:Img(parent, "fx_star", s, s, { pos = UDim2.fromScale(rand:NextNumber(0.03, 0.97), rand:NextNumber(0.05, low)), anchor = MID,
			color = C.Moon, tr = T.Dim, z = z, name = "Star" })
		loop(star, rand:NextNumber(T.Seconds[1], T.Seconds[2]), { ImageTransparency = T.Bright }, rand:NextNumber(0, 2))
		if into then
			table.insert(into, star)
		end
	end
end

-- fireflies: each blinks on its own beat and roams around the spot it was born at, below `top` of the height
function H.Fireflies(kit, parent: Instance, count: number, top: number, z: number, into: { Instance }?)
	local F = SKY.Firefly
	for _ = 1, count do
		local s = rand:NextNumber(F.Size[1], F.Size[2])
		local x, y = rand:NextNumber(0.03, 0.97), rand:NextNumber(top, 0.94)
		local fly = kit:Img(parent, "glow", s, s, { pos = UDim2.fromScale(x, y), anchor = MID, color = C.Firefly, tr = F.Dim, z = z, name = "Firefly" })
		loop(fly, rand:NextNumber(F.Blink[1], F.Blink[2]), { ImageTransparency = F.Bright }, rand:NextNumber(0, 1.5))
		local function roam()
			if not fly.Parent then
				return
			end
			local to = UDim2.new(x, rand:NextNumber(-F.Roam, F.Roam), y, rand:NextNumber(-F.Roam, F.Roam) * 0.6)
			Kit.Tween(fly, rand:NextNumber(F.Seconds[1], F.Seconds[2]), { Position = to }, "Sine", "InOut").Completed:Once(roam)
		end
		roam()
		if into then
			table.insert(into, fly)
		end
	end
end

-- a pinned card never hangs quite still: it rocks around its rest, each card on its own beat. Returns the tween
function H.Sway(gui: GuiObject, index: number): Tween
	local W = S.Sway
	gui.Rotation = -W.Degrees
	local tween = TweenService:Create(gui, TweenInfo.new(W.Seconds + index * 0.37, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = W.Degrees })
	tween:Play()
	return tween
end

-- words on the open sky: paper on one hard shadow
function H.Title(kit, parent: Instance, s: string, size: number, w: number, h: number, at: UDim2, drop: number, z: number)
	kit:Text(parent, s, "Display", size, C.Deep, w, h, { pos = at + px(0, drop), anchor = V(0.5, 0), align = "Center", z = z, fit = true, tr = S.DropTr, name = "TitleDrop" })
	kit:Text(parent, s, "Display", size, C.Paper, w, h, { pos = at, anchor = V(0.5, 0), align = "Center", z = z + 1, fit = true, name = "Title" })
end

-- a card's window: its role's dusk sky, stars, the sun or moon, hills, clouds for flyers, and the lantern light the
-- animal stands in. Returns the window and lit(on): the lantern warms up under the pointer
function H.Scene(kit, parent: Instance, w: number, h: number, at: UDim2, role: string, z: number): (CanvasGroup, (boolean) -> ())
	local dusk, N = LookConfig.Dusk.Scenes[role], Config.Evolve.Scene.Lantern
	local g = Instance.new("CanvasGroup") -- the only frame that cuts its children to round corners
	g.Name, g.BackgroundTransparency, g.BorderSizePixel = "Scene", 1, 0
	g.Size, g.Position, g.ZIndex = UDim2.fromOffset(w, h), at, z
	Kit.Round(g, S.Scene)
	g.Parent = parent
	sky(kit, g, dusk, { size = FULL })
	H.Twinkles(kit, g, 7, { 7, 14 }, 0.5, 2)

	local d = h * dusk.DiscSize
	local discAt = UDim2.fromScale(dusk.DiscAt[1], dusk.DiscAt[2])
	kit:Img(g, "glow", d * 3, d * 3, { pos = discAt, anchor = MID, color = dusk.Disc, tr = 0.5, z = 2 })
	local disc = if dusk.Clouds then kit:Img(g, "moon", d, d, { pos = discAt, anchor = MID, color = dusk.Disc, z = 3, name = "Moon" })
		else kit:Fill(g, d, d, dusk.Disc, { pos = discAt, anchor = MID, corner = 0, z = 3, name = "Sun" })
	loop(disc, 5, { Position = discAt + px(0, 5) })

	if dusk.Clouds then
		for i, c in { { 0.2, 0.34, 92 }, { 0.72, 0.62, 120 } } do
			local cloud = kit:Fill(g, c[3], c[3] * 0.2, dusk.Low:Lerp(WHITE, 0.45), { pos = UDim2.fromScale(c[1], c[2]), anchor = MID, corner = 0, tr = SKY.Cloud.Tr, z = 4, name = "Cloud" })
			kit:Fill(cloud, c[3] * 0.5, c[3] * 0.2, cloud.BackgroundColor3, { pos = UDim2.fromScale(0.3, -0.55), corner = 0, tr = SKY.Cloud.Tr })
			loop(cloud, SKY.Cloud.Seconds + i * 3, { Position = cloud.Position + px(if i == 1 then 46 else -52, 0) })
		end
	end
	kit:Img(g, "hill_b", 0, 0, { size = UDim2.new(1.3, 0, dusk.Hills, 0), pos = UDim2.fromScale(0.5, 1), anchor = V(0.5, 1), color = dusk.Far, z = 5 })
	kit:Img(g, "hill_a", 0, 0, { size = UDim2.new(1.25, 0, dusk.Hills * 0.66, 0), pos = UDim2.fromScale(0.42, 1), anchor = V(0.5, 1), color = dusk.Near, z = 6 })
	local lantern = kit:Img(g, "glow", N.Size, N.Size, { pos = UDim2.fromScale(0.5, N.Y), anchor = MID, color = C.Sun, tr = N.Tr, z = 7, name = "Lantern" })
	H.Fireflies(kit, g, 3, 0.45, 8)
	return g, function(on: boolean)
		Kit.Tween(lantern, 0.25, { ImageTransparency = if on then N.Lit else N.Tr })
	end
end

-- the LAND / FLYING pill: icon + word in the role's colour. `at` is its top right corner
function H.Chip(kit, parent: Instance, role: string, at: UDim2, R: { H: number, Size: number, Icon: number, Pad: number }, z: number): Frame
	local look = LookConfig.Role[role]
	local chip = kit:Fill(parent, 0, R.H, look.Color, { pos = at, anchor = V(1, 0), corner = 0, z = z, name = "Role" })
	chip.AutomaticSize = Enum.AutomaticSize.X
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, R.Pad), UDim.new(0, R.Pad + 2), chip
	local row = Instance.new("UIListLayout")
	row.FillDirection, row.VerticalAlignment, row.Padding, row.SortOrder = Enum.FillDirection.Horizontal, Enum.VerticalAlignment.Center, UDim.new(0, 6), Enum.SortOrder.LayoutOrder
	row.Parent = chip
	kit:Img(chip, look.Icon, R.Icon, R.Icon, { color = C.Deep }).LayoutOrder = 1
	local word = kit:Text(chip, look.Word, "Display", R.Size, C.Deep, 0, R.H, {})
	word.AutomaticSize, word.LayoutOrder = Enum.AutomaticSize.X, 2
	return chip
end

function H.Button(kit, parent: Instance, w: number, h: number, at: UDim2, word: string, size: number, z: number): (boolean) -> ()
	local b = kit:Box(parent, w, h, { pos = at, z = z, name = "Button" })
	kit:Fill(b, w, h, C.SunShade, { pos = px(0, S.Drop.Button), corner = S.Button })
	local face = kit:Fill(b, w, h, C.Sun, { corner = S.Button, z = 2 })
	kit:Text(b, word, "Display", size, C.Bark, w - 28, h, { pos = px(14, 0), align = "Center", z = 3, fit = true })
	return function(on: boolean)
		Kit.Tween(face, 0.15, { BackgroundColor3 = if on then C.SunLit else C.Sun })
	end
end

-- a pill track; the fill is a window sliding open over a full pill, with a bright line and a light at its tip
function H.Bar(kit, parent: Instance, w: number, h: number, at: UDim2, color: Color3, lit: Color3): Frame
	local track = kit:Fill(parent, w, h, C.Slate, { pos = at, corner = 0, z = 5, name = "Bar" })
	local fill = kit:Box(track, 0, 0, { size = UDim2.fromScale(0, 1), clip = true, z = 2, name = "Fill" })
	local paint = kit:Fill(fill, w, h, color, { corner = 0 })
	kit:Fill(paint, w - h, math.max(2, h * 0.22), lit, { pos = px(h / 2, h * 0.2), corner = 0, tr = 0.3 })
	local tip = kit:Img(fill, "glow", h * 3, h * 3, { pos = UDim2.fromScale(1, 0.5), anchor = MID, color = lit, tr = 0.1, z = 3, name = "Tip" })
	loop(tip, 0.9, { ImageTransparency = 0.55 })
	return fill
end

-- the moon clock: a pill with a Sun moon that the night eats as the time runs out
function H.Clock(kit, parent: Instance, at: UDim2)
	local K = Config.Evolve.Clock
	local holder = H.Panel(kit, parent, K.W, K.H, 0, S.Drop.Pill, { pos = at, anchor = V(0.5, 0), z = 6, name = "Clock" })
	local moon = kit:Fill(holder, K.Moon, K.Moon, C.Sun, { pos = px(K.MoonX, K.H / 2), anchor = MID, corner = 0, z = 3, name = "Moon" })
	local night = kit:Fill(holder, K.Moon + 2, K.Moon + 2, C.Night:Lerp(C.NightLow, 0.5), { pos = px(K.MoonX + K.Moon, K.H / 2), anchor = MID, corner = 0, z = 4, name = "Night" })
	local num = kit:Text(holder, "", "Display", K.Size, C.Paper, 64, K.H, { pos = px(K.NumX, 0), anchor = V(0.5, 0), align = "Center", z = 5, name = "Left" })
	return {
		Holder = holder,
		Num = num,
		Set = function(share: number)
			night.Position = px(K.MoonX + K.Moon * share, K.H / 2)
		end,
		Late = function()
			moon.BackgroundColor3, num.TextColor3 = C.Berry, C.Berry
		end,
	}
end

-- dusk falls over the game: the sky, stars, the moon and a far hill BEHIND the pieces, a tree line and a near hill
-- IN FRONT of them, fireflies over everything. host = { Width, Height } (the stage, reference px)
function H.Backdrop(kit, root: Frame, host)
	local B, dusk = Config.Backdrop, LookConfig.Dusk.Backdrop
	local k = host.Height / Config.Height -- hills keep their share of a lower (phone) stage
	local wide = UDim.new(1, 2 * Config.Bleed)
	local pictures: { Instance } = {}

	local shade = sky(kit, root, dusk, { size = UDim2.new(wide, UDim.new(1.25, 0)), pos = CENTRE, anchor = MID, tr = 1, name = "Shade" })
	shade.Active = true -- a click beside the pieces does nothing in the world
	Kit.Tween(shade, B.Time, { BackgroundTransparency = B.Shade })
	H.Twinkles(kit, root, B.Stars.Count, B.Stars.Size, B.Stars.Low, 1, pictures)

	local M = B.Moon
	local moon = kit:Box(root, M.Size, M.Size, { pos = UDim2.new(M.X, 0, 0, M.Y * k), anchor = MID, z = 2, name = "Moon" })
	table.insert(pictures, kit:Img(moon, "glow", M.Glow, M.Glow, { pos = CENTRE, anchor = MID, color = C.Moon, tr = M.GlowTr }))
	table.insert(pictures, kit:Img(moon, "moon", 0, 0, { size = FULL, color = C.Moon, z = 2 }))
	local moonMover = kit:Mover(moon, 1.4, 0.9):Set({ Y = M.Rise }):To({ Y = 0 })

	local low = UDim2.fromScale(0.5, 1)
	local far = kit:Img(root, "hill_b", 0, 0, { size = UDim2.new(wide, UDim.new(0, B.Far.High * k)), pos = low, anchor = V(0.5, 1), color = dusk.Far, z = 2, name = "Far" })
	local farMover = kit:Mover(far, 2.2, 0.8):Set({ Y = B.Far.Rise }):To({ Y = 0 })

	local front = kit:Box(root, 0, 0, { size = UDim2.new(wide, UDim.new(0, (B.Trees.High + B.Trees.Lift) * k)), pos = low, anchor = V(0.5, 1), z = 7, name = "Front" })
	local trees = kit:Img(front, "pines", 0, 0, { size = UDim2.new(1, 0, 0, B.Trees.High * k), color = dusk.Trees, name = "Trees" })
	trees.ScaleType = Enum.ScaleType.Tile
	trees.TileSize = UDim2.fromScale(B.Trees.Tile * k / (host.Width + 2 * Config.Bleed), 1)
	local near = kit:Img(front, "hill_a", 0, 0, { size = UDim2.new(1, 0, 0, B.Near.High * k), pos = UDim2.fromScale(0, 1), anchor = V(0, 1), color = dusk.Near, z = 2, name = "Near" })
	local frontMover = kit:Mover(front, 2.6, 0.8):Set({ Y = B.Trees.Rise }):To({ Y = 0 })
	table.insert(pictures, far)
	table.insert(pictures, trees)
	table.insert(pictures, near)

	local flies = kit:Box(root, 0, 0, { size = FULL, z = 9, name = "Fireflies" })
	H.Fireflies(kit, flies, B.Fireflies, 0.3, 1, pictures)

	return {
		Shade = shade,
		-- lantern light blooming behind the picked card
		Flare = function(at: UDim2, color: Color3)
			local F = B.Flare
			local light = kit:Img(root, "glow", F.Size, F.Size, { pos = at, anchor = MID, color = color, tr = F.Tr, z = 2, name = "Flare" })
			kit:Mover(light, 2, 1):Set({ Scale = F.From }):To({ Scale = 1 })
			Kit.Tween(light, F.Time, { ImageTransparency = 1 }, "Quad", "In", F.Time * 0.6)
		end,
		-- a shooting star
		Comet = function()
			local K = B.Comet
			local star = kit:Fill(root, K.Long, K.Thick, C.Moon, { pos = UDim2.new(K.From[1], 0, 0, K.From[2] * k), anchor = V(1, 0.5), rot = math.deg(math.atan2(K.Move[2], K.Move[1])), corner = 0, z = 2, name = "Comet" })
			Kit.Fade(star, 0, { { 0, 1 }, { 1, 0 } })
			Kit.Tween(star, K.Time, { Position = star.Position + px(K.Move[1], K.Move[2] * k) }, "Quad", "Out", K.Wait)
			Kit.Tween(star, K.Time * 0.4, { BackgroundTransparency = 1 }, "Quad", "In", K.Wait + K.Time * 0.6)
		end,
		Leave = function(seconds: number)
			Kit.Tween(shade, seconds, { BackgroundTransparency = 1 })
			for _, picture in pictures do
				Kit.Tween(picture, seconds, { ImageTransparency = 1 })
			end
			moonMover:To({ Y = M.Rise })
			farMover:To({ Y = B.Far.Rise })
			frontMover:To({ Y = B.Trees.Rise })
		end,
	}
end

return H
