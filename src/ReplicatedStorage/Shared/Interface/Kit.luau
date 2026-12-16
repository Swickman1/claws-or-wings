--[[
	Kit - builds and moves every piece of the interface (the Deadly Hide and Seek METHOD, this game's own look). Pieces are
	plain GuiObjects drawn in reference px; anything that moves gets a Mover (Shared/Modules/Mover: a spring on
	offset, rotation and scale), so a hover, a press and an entrance can interrupt each other without snapping.
	  local kit = Kit.new(art, sfx)        art = Interface/Art, sfx = { Play = function(name, pitch?) }
	  kit:Box / Fill / Img / Text          builders; the last argument is Opts
	  kit:Mover(gui, freq?, damp?)         a spring; kit:Springs(gui, values, draw, freq?, damp?) springs any numbers
	  kit:Hit(holder, onClick, feel?)      makes a holder clickable with hover lift, press squash, sounds
	  kit:Scatter                          pictures thrown out of a point
	Nothing here decides the LOOK (panels, skies, light, card form): that is Interface/HudStyles + LookConfig.
	Kit.Scale = real px per reference px (the host sets it).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Mover = require(ReplicatedStorage.Shared.Modules.Mover)

local Kit = {}
Kit.__index = Kit
Kit.Scale = 1

local WHITE = Color3.new(1, 1, 1)
local MID = Vector2.new(0.5, 0.5)
local FULL = UDim2.fromScale(1, 1)

export type Opts = {
	pos: UDim2?, size: UDim2?, anchor: Vector2?, z: number?, color: Color3?, tr: number?, rot: number?, name: string?,
	clip: boolean?, corner: number?, align: string?, fit: boolean?, stroke: Color3?, strokeW: number?,
}
export type Feel = { lift: number?, grow: number?, press: number?, onHover: ((boolean) -> ())? }

function Kit.new(art: { [string]: { any } }, sfx: { Play: (string, number?) -> () })
	local self = setmetatable({}, Kit)
	self.Art, self.Sfx, self.Fonts = art, sfx, {}
	for name, f in LookConfig.Font do
		self.Fonts[name] = Font.new(f.Family, Enum.FontWeight[f.Weight], Enum.FontStyle[f.Style])
	end
	return self
end

function Kit.Touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Kit.Px(x: number, y: number): UDim2
	return UDim2.fromOffset(x, y)
end

function Kit.Tween(inst: Instance, seconds: number, props: { [string]: any }, style: string?, dir: string?, delay: number?): Tween
	local info = TweenInfo.new(seconds, Enum.EasingStyle[style or "Quad"], Enum.EasingDirection[dir or "Out"], 0, false, delay or 0)
	local tween = TweenService:Create(inst, info, props)
	tween:Play()
	return tween
end

-- a fade (and colours) over a piece: tr = { { at, transparency } }
function Kit.Fade(g: Instance, rot: number, tr: { { number } }?, colors: { Color3 }?): UIGradient
	local u = Instance.new("UIGradient")
	u.Rotation = rot
	if tr then
		local keys = {}
		for i, k in tr do
			keys[i] = NumberSequenceKeypoint.new(k[1], k[2])
		end
		u.Transparency = NumberSequence.new(keys)
	end
	if colors then
		local keys = {}
		for i, c in colors do
			keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c)
		end
		u.Color = ColorSequence.new(keys)
	end
	u.Parent = g
	return u
end

-- round corners: r px, or 0 = as round as the piece allows (a pill, a disc)
function Kit.Round(g: Instance, r: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = if r > 0 then UDim.new(0, r) else UDim.new(1, 0)
	c.Parent = g
	return c
end

local function place(g: GuiObject, parent: Instance, o: Opts)
	g.BorderSizePixel = 0
	g.Position = o.pos or UDim2.new()
	g.AnchorPoint = o.anchor or Vector2.zero
	g.Rotation = o.rot or 0
	g.ZIndex = o.z or 1
	if o.corner then
		Kit.Round(g, o.corner)
	end
	if o.name then
		g.Name = o.name
	end
	g.Parent = parent
end

function Kit:Mover(gui: GuiObject, freq: number?, damp: number?)
	return Mover.new(gui, freq or Config.Motion.Freq, damp or Config.Motion.Damp)
end

function Kit:Springs(gui: GuiObject, values: { [string]: number }, draw: ({ [string]: number }) -> (), freq: number?, damp: number?)
	return Mover.Values(gui, values, draw, freq or Config.Motion.Freq, damp or Config.Motion.Damp)
end

-- an empty holder. Pass 0, 0 and opts.size to size it by scale
function Kit:Box(parent: Instance, w: number, h: number, o: Opts?): Frame
	local opts: Opts = o or {}
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = opts.size or UDim2.fromOffset(w, h)
	f.ClipsDescendants = opts.clip == true
	place(f, parent, opts)
	return f
end

function Kit:Fill(parent: Instance, w: number, h: number, color: Color3, o: Opts?): Frame
	local opts: Opts = o or {}
	local f = self:Box(parent, w, h, opts)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = opts.tr or 0
	return f
end

-- a picture from Art by name; a raw rbxassetid passes straight through (animal art)
function Kit:Img(parent: Instance, name: string, w: number, h: number, o: Opts?): ImageLabel
	local opts: Opts = o or {}
	local art = self.Art[name]
	local i = Instance.new("ImageLabel")
	i.Image = if art then art[1] else name
	i.BackgroundTransparency = 1
	i.Size = opts.size or UDim2.fromOffset(w, h)
	i.ImageColor3 = opts.color or WHITE
	i.ImageTransparency = opts.tr or 0
	place(i, parent, opts)
	i.Name = opts.name or (if art then name else "Picture")
	return i
end

-- fit = shrinks to stay inside its box, never grows past px. Only for words whose length varies (names, lines): a fixed word uses a plain size. stroke = an ink outline, only for words on busy art
function Kit:Text(parent: Instance, s: string, font: string, px: number, color: Color3, w: number, h: number, o: Opts?): TextLabel
	local opts: Opts = o or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text, t.FontFace, t.TextSize, t.TextColor3 = s, self.Fonts[font], px, color
	t.TextTransparency = opts.tr or 0
	t.TextXAlignment = Enum.TextXAlignment[opts.align or "Left"]
	t.Size = UDim2.fromOffset(w, h)
	if opts.fit then
		t.TextScaled = true
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = px -- real px: a UIScale does not shrink the cap, so fitted words draw bigger on a phone, on purpose
		c.Parent = t
	end
	if opts.stroke then
		local k = Instance.new("UIStroke")
		k.Color, k.Thickness, k.LineJoinMode = opts.stroke, opts.strokeW or 2, Enum.LineJoinMode.Round
		k.Parent = t
	end
	place(t, parent, opts)
	t.Name = opts.name or "Text"
	return t
end

-- pictures (Art name) thrown out of a point
function Kit:Scatter(parent: Instance, name: string, at: UDim2, colors: { Color3 }, o: { Count: number, Size: number, Reach: number, Time: number }, z: number)
	for i = 1, o.Count do
		local a = (i + math.random()) / o.Count * 2 * math.pi
		local r = o.Reach * (0.45 + math.random() * 0.55)
		local s = o.Size * (0.5 + math.random() * 0.7)
		local im = self:Img(parent, name, s, s, { pos = at, anchor = MID, color = colors[math.random(#colors)], rot = math.random(0, 360), z = z })
		Kit.Tween(im, o.Time, { Position = at + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r), Rotation = im.Rotation + 180 }, "Quint")
		Kit.Tween(im, o.Time * 0.45, { ImageTransparency = 1, Size = UDim2.new() }, "Quad", "In", o.Time * 0.55).Completed:Once(function()
			im:Destroy()
		end)
	end
end

-- what a controller has selected: a bright frame a little outside the piece
function Kit:Focus(): Frame
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Size, f.Position = "Focus", 1, UDim2.new(1, 12, 1, 12), UDim2.fromOffset(-6, -6)
	Kit.Round(f, LookConfig.Shape.Card)
	for _, s in { { LookConfig.Color.Deep, 7 }, { LookConfig.Color.Paper, 4 } } do
		local e = Instance.new("UIStroke")
		e.Color, e.Thickness, e.Parent = s[1], s[2], f
	end
	return f
end

-- makes a holder clickable. Its Mover takes the hover lift, the press squash and the spring back. A controller's
-- selection does what a hover does. Returns the mover and the button
function Kit:Hit(holder: GuiObject, onClick: () -> (), f: Feel?)
	local feel: Feel = f or {}
	local m = self:Mover(holder)
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.BackgroundTransparency, b.Size, b.ZIndex, b.AutoButtonColor = "Hit", "", 1, FULL, 60, false
	b:SetAttribute("Feel", true) -- SoundController's button audit leaves it alone: the kit plays its own press and sound
	if Kit.Touch() then -- a thumb is bigger than some buttons: they feel it a little way around them
		b.AnchorPoint, b.Position = MID, UDim2.fromScale(0.5, 0.5)
		local least = Instance.new("UISizeConstraint")
		least.MinSize, least.Parent = Vector2.new(Config.Touch, Config.Touch) / Kit.Scale, b
	end
	b.SelectionImageObject = self:Focus()
	b.Parent = holder
	local over = false
	local function rest()
		m:To({ Scale = if over then feel.grow or 1.05 else 1, Y = if over then -(feel.lift or 0) else 0 })
	end
	local function hover(on: boolean)
		if over == on then
			return
		end
		over = on
		if on and not Kit.Touch() then
			self.Sfx.Play("Hover")
		end
		rest()
		if feel.onHover then
			feel.onHover(on)
		end
	end
	b.MouseEnter:Connect(function()
		hover(true)
	end)
	b.MouseLeave:Connect(function()
		hover(false)
	end)
	b.SelectionGained:Connect(function()
		hover(true)
	end)
	b.SelectionLost:Connect(function()
		hover(false)
	end)
	b.MouseButton1Down:Connect(function()
		m:To({ Scale = feel.press or 0.93 })
	end)
	b.MouseButton1Up:Connect(rest)
	b.Activated:Connect(function()
		-- taste-ok: no-manual-click the Hit button carries the Feel attribute, so the button audit skips it and this is its only click
		self.Sfx.Play("Click")
		rest()
		onClick()
	end)
	return m, b
end

return Kit
