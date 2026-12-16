--[[
	HudStyles - the interface's look, "Dusk Camp": night-blue panels on hard shadows, windows onto a dusk sky, one
	Sun-yellow thing to press, and a sky that is alive (stars twinkle, fireflies drift, the moon wanes with the clock).
	EVERY look decision is here, its colours / fonts / shapes in LookConfig and its sizes in InterfaceConfig:
	restyling the game means rewriting this file and the art, not the screens.
	  H.Panel(kit, parent, w, h, corner, drop, opts)   a night panel on its shadow; returns holder, body
	  H.Scene(kit, parent, w, h, at, role, z)          a card's window onto its dusk; returns the window, lit(on)
	  H.Chip(kit, parent, role, at, C, z)              the LAND / FLYING pill, right-anchored
	  H.Button(kit, parent, w, h, at, word, size, z, key?)  the Sun block (key = its keyboard chip); returns lit(on)
	  H.Coin(kit, parent, size, at, z)                 a coin (Sun disc, ring, glint)
	  H.PriceButton(kit, parent, w, h, at, coin, size, z)  the Sun price block; returns { Holder, Lit, Paint(state, word) }
	  H.CloseButton(kit, parent, size, cross, thick, at, z)  a round night button with a cross
	  H.Meter(kit, parent, w, h, at, color)            a thin meter safe inside rotated cards; returns its fill
	  H.Bar(kit, parent, w, h, at, color, lit)         a progress bar; returns its fill (X scale = how full) and paint(c, lit)
	  H.Falling(kit, parent, size, at, color, ...)     a down chevron bobbing downward (stamina running low)
	  H.PadButton(parent, turned, name)                a touch action button in Roblox's jump button art
	  H.Clock(kit, parent, at)                         the moon clock; returns { Holder, Num, Set(share), Late() }
	  H.Dim(kit, root)                                 a plain dim over the live game; returns { Flare, Leave }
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

function H.Button(kit, parent: Instance, w: number, h: number, at: UDim2, word: string, size: number, z: number, key: string?): (boolean) -> ()
	local b = kit:Box(parent, w, h, { pos = at, z = z, name = "Button" })
	kit:Fill(b, w, h, C.SunShade, { pos = px(0, S.Drop.Button), corner = S.Button })
	local face = kit:Fill(b, w, h, C.Sun, { corner = S.Button, z = 2 })
	local inset = 14
	if key then -- the keyboard chip sits in the button's left end, the word centres in what is left
		local K = Config.Evolve.Key
		local chip = kit:Fill(b, K.W, K.W, C.Bark, { pos = px(K.Pad, h / 2), anchor = V(0, 0.5), corner = 8, z = 3, name = "Key" })
		kit:Text(chip, key, "Display", K.Size, C.Sun, K.W, K.W, { align = "Center" })
		inset = K.Pad + K.W + 4
	end
	kit:Text(b, word, "Display", size, C.Bark, w - 2 * inset, h, { pos = px(inset, 0), align = "Center", z = 3, fit = true })
	return function(on: boolean)
		Kit.Tween(face, 0.15, { BackgroundColor3 = if on then C.SunLit else C.Sun })
	end
end

-- a coin: a Sun disc on its rim, with a stamped ring and a glint. Returns its holder
function H.Coin(kit, parent: Instance, size: number, at: UDim2, z: number): Frame
	local coin = kit:Box(parent, size, size, { pos = at, anchor = MID, z = z, name = "Coin" })
	kit:Fill(coin, size, size, C.SunShade, { pos = px(0, size * 0.1), corner = 0, z = z })
	kit:Fill(coin, size, size, C.Sun, { corner = 0, z = z + 1 })
	local ring = kit:Box(coin, size * 0.62, size * 0.62, { pos = CENTRE, anchor = MID, corner = 0, z = z + 2 })
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness, line.Transparency, line.Parent = C.SunShade, math.max(2, size * 0.08), 0.2, ring
	kit:Fill(coin, size * 0.22, size * 0.22, C.SunLit, { pos = UDim2.fromScale(0.3, 0.28), anchor = MID, corner = 0, z = z + 3 })
	return coin
end

-- the Sun price block: a coin and the price; paint(state, word) turns it "Buy" (Sun), "Poor" or "Full" (slate, quiet).
-- Returns { Holder, Lit(on), Paint(state, word) }
function H.PriceButton(kit, parent: Instance, w: number, h: number, at: UDim2, coinSize: number, size: number, z: number)
	local b = kit:Box(parent, w, h, { pos = at, z = z, name = "Buy" })
	local shade = kit:Fill(b, w, h, C.SunShade, { pos = px(0, S.Drop.Button), corner = S.Button })
	local face = kit:Fill(b, w, h, C.Sun, { corner = S.Button, z = 2 })
	local row = kit:Box(b, 0, h, { pos = px(w / 2, 0), anchor = V(0.5, 0), z = 3, name = "Row" })
	row.AutomaticSize = Enum.AutomaticSize.X
	local list = Instance.new("UIListLayout")
	list.FillDirection, list.VerticalAlignment, list.Padding, list.SortOrder = Enum.FillDirection.Horizontal, Enum.VerticalAlignment.Center, UDim.new(0, 8), Enum.SortOrder.LayoutOrder
	list.Parent = row
	local coinHolder = kit:Box(row, coinSize, coinSize, {})
	coinHolder.LayoutOrder = 1
	H.Coin(kit, coinHolder, coinSize, CENTRE, 4)
	local word = kit:Text(row, "", "Display", size, C.Bark, 0, h, { z = 4 })
	word.AutomaticSize, word.LayoutOrder = Enum.AutomaticSize.X, 2
	local state = "Buy"
	return {
		Holder = b,
		Lit = function(on: boolean)
			if state == "Buy" then
				Kit.Tween(face, 0.15, { BackgroundColor3 = if on then C.SunLit else C.Sun })
			end
		end,
		Paint = function(s: string, text: string)
			state, word.Text = s, text
			local live = s == "Buy"
			face.BackgroundColor3, shade.BackgroundColor3 = if live then C.Sun else C.Slate, if live then C.SunShade else C.Deep
			word.TextColor3 = if live then C.Bark else C.Paper
			coinHolder.Visible = s ~= "Full"
		end,
	}
end

-- a thin pill meter that sizes its fill instead of clipping it (clipping fails inside a rotated card). Returns the fill:
-- its X scale is how full it is
function H.Meter(kit, parent: Instance, w: number, h: number, at: UDim2, color: Color3): Frame
	local track = kit:Fill(parent, w, h, C.Slate, { pos = at, corner = 0, z = 8, name = "Meter" })
	return kit:Fill(track, 0, 0, color, { size = UDim2.fromScale(0, 1), corner = 0, z = 9, name = "Fill" })
end

-- a round night button with a paper cross (close). Returns its holder
function H.CloseButton(kit, parent: Instance, size: number, cross: number, thick: number, at: UDim2, z: number): Frame
	local holder = H.Panel(kit, parent, size, size, 0, S.Drop.Pill, { pos = at, anchor = MID, z = z, name = "Close" })
	for _, turn in { 45, -45 } do
		kit:Fill(holder, cross, thick, C.Paper, { pos = UDim2.fromScale(0.5, 0.5), anchor = MID, rot = turn, corner = 0, z = 3 })
	end
	return holder
end

-- a pill track; the fill is a window sliding open over a full pill, with a bright line and a light at its tip.
-- Returns its fill (its X scale is how full it is) and paint(color, lit), which recolours it
function H.Bar(kit, parent: Instance, w: number, h: number, at: UDim2, color: Color3, lit: Color3): (Frame, (Color3, Color3) -> ())
	local track = kit:Fill(parent, w, h, C.Slate, { pos = at, corner = 0, z = 5, name = "Bar" })
	local fill = kit:Box(track, 0, 0, { size = UDim2.fromScale(0, 1), clip = true, z = 2, name = "Fill" })
	local face = kit:Fill(fill, w, h, color, { corner = 0 })
	local shine = kit:Fill(face, w - h, math.max(2, h * 0.22), lit, { pos = px(h / 2, h * 0.2), corner = 0, tr = 0.3 })
	local tip = kit:Img(fill, "glow", h * 3, h * 3, { pos = UDim2.fromScale(1, 0.5), anchor = MID, color = lit, tr = 0.1, z = 3, name = "Tip" })
	loop(tip, 0.9, { ImageTransparency = 0.55 })
	return fill, function(c: Color3, l: Color3)
		face.BackgroundColor3, shine.BackgroundColor3, tip.ImageColor3 = c, l, l
	end
end

-- a falling arrow: a chevron pointing down, bobbing downward for ever. Returns its holder
function H.Falling(kit, parent: Instance, size: number, at: UDim2, color: Color3, bob: number, seconds: number, z: number): Frame
	local holder = kit:Box(parent, size, size, { pos = at, anchor = MID, z = z, name = "Falling" })
	local thick = math.max(3, size * 0.24)
	for _, side in { -1, 1 } do
		kit:Fill(holder, size * 0.62, thick, color, { pos = UDim2.new(0.5, side * size * 0.19, 0.5, 0), anchor = MID, rot = side * -42, corner = 0, z = z })
	end
	loop(holder, seconds, { Position = at + px(0, bob) })
	return holder
end

-- a touch action button: Roblox's own jump button art (Preston's taste), turned over for Down. The caller sizes and
-- places it (real px). Returns the button
function H.PadButton(parent: Instance, turned: boolean, name: string): ImageButton
	local P = Config.Flight.Pad
	local b = Instance.new("ImageButton")
	b.Name, b.BackgroundTransparency, b.Image, b.AutoButtonColor = name, 1, P.Art, false
	b.ImageRectOffset, b.ImageRectSize = P.Rest, P.Cell
	b.AnchorPoint, b.Rotation = MID, if turned then 180 else 0
	b:SetAttribute("Feel", true) -- SoundController's button audit leaves it alone: it is a control, not a menu button
	local function held(on: boolean)
		b.ImageRectOffset = if on then P.Held else P.Rest
	end
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			held(true)
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			held(false)
		end
	end)
	b.Parent = parent
	return b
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

-- a plain dim over the live game: the world stays readable behind the pieces. Returns { Flare, Leave }
function H.Dim(kit, root: Frame)
	local D = Config.Dim
	local shade = kit:Fill(root, 0, 0, C.Deep, { size = UDim2.new(1, 2 * Config.Bleed, 1.25, 0), pos = CENTRE, anchor = MID, tr = 1, name = "Dim" })
	shade.Active = true -- a click beside the pieces does nothing in the world
	Kit.Fade(shade, 90, D.Shade)
	Kit.Tween(shade, D.Time, { BackgroundTransparency = 0 })
	return {
		-- soft light blooming behind the picked card
		Flare = function(at: UDim2, color: Color3)
			local F = D.Flare
			local light = kit:Img(root, "glow", F.Size, F.Size, { pos = at, anchor = MID, color = color, tr = F.Tr, z = 2, name = "Flare" })
			kit:Mover(light, 2, 1):Set({ Scale = F.From }):To({ Scale = 1 })
			Kit.Tween(light, F.Time, { ImageTransparency = 1 }, "Quad", "In", F.Time * 0.6)
		end,
		Leave = function(seconds: number)
			Kit.Tween(shade, seconds, { BackgroundTransparency = 1 })
		end,
	}
end

return H
