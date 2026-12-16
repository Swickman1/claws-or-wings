--[[
	HudStyles - the interface's backgrounds, all in one look ("Fade 3"): a dark shade that dissolves, between a
	white and a coloured thin rail. EVERY look decision is here (and its numbers in InterfaceConfig): restyling the
	game means rewriting this file and the art, not the screens.
	  H.Poster(kit, frame, color)          the card form; returns live(on)
	  H.Backdrop(kit, root, color)         shade + light behind a full screen; returns { Shade, Tint, Leave }
	  H.Strip(kit, box, tint, side)        ink + rails that dissolve; side = "Left" | "Right" | "Mid". Returns the low rail
	  H.Timer(kit, box, tint)              a strip whose low rail is a short bar the host shrinks with the time
	  H.Flow(kit, f, colors, seconds, tr, z)   colours that run to the right for ever inside f
	  H.Shine(kit, f, width, wait, strength, z)   a band of light that crosses f, waits, crosses again
	  H.Bar(kit, parent, w, h, at, a, b)   a bar that is never still. Returns its fill: its X scale is how full it is
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Kit = require(script.Parent.Kit)

local V = Vector2.new
local INK, WHITE = Config.Ink, Config.White
local FULL = UDim2.fromScale(1, 1)
local MID = V(0.5, 0.5)

local H = {}

-- how a strip dissolves sideways
local ENDS = {
	Left = { { 0, 0.08 }, { 0.5, 0.28 }, { 1, 1 } },
	Right = { { 0, 1 }, { 0.5, 0.28 }, { 1, 0.08 } },
	Mid = { { 0, 1 }, { 0.28, 0.2 }, { 0.5, 0.08 }, { 0.72, 0.2 }, { 1, 1 } },
}
local RAIL = { White = 2, Tint = 3 }

function H.Strip(kit, box: Frame, tint: Color3, side: string): Frame
	Kit.Fade(kit:Fill(box, 0, 0, INK, { size = FULL, name = "Shade" }), 0, ENDS[side])
	Kit.Fade(kit:Fill(box, 0, 0, WHITE, { size = UDim2.new(1, 0, 0, RAIL.White), z = 3, name = "Rail" }), 0, ENDS[side])
	local low = kit:Fill(box, 0, 0, tint, { size = UDim2.new(1, 0, 0, RAIL.Tint), pos = UDim2.fromScale(0, 1), anchor = V(0, 1), z = 3, name = "Low" })
	Kit.Fade(low, 0, ENDS[side])
	return low
end

function H.Timer(kit, box: Frame, tint: Color3, share: number, high: number): Frame
	local low = H.Strip(kit, box, tint, "Mid")
	low:ClearAllChildren()
	low.AnchorPoint, low.Position, low.Size = V(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.new(share, 0, 0, high)
	return low
end

-- the colours repeat twice over a sheet twice as wide, so the loop has no seam
function H.Flow(kit, f: Instance, colors: { Color3 }, seconds: number, tr: number, z: number): Frame
	local clip = kit:Box(f, 0, 0, { size = FULL, clip = true, z = z, name = "Flow" })
	local sheet = kit:Fill(clip, 0, 0, WHITE, { size = UDim2.fromScale(2, 1), pos = UDim2.fromScale(-1, 0), tr = tr })
	local two = {}
	for _ = 1, 2 do
		table.move(colors, 1, #colors, #two + 1, two)
	end
	table.insert(two, colors[1])
	Kit.Fade(sheet, 0, nil, two)
	TweenService:Create(sheet, TweenInfo.new(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Position = UDim2.new() }):Play()
	return clip
end

function H.Shine(kit, f: Instance, width: number, wait: number, strength: number, z: number)
	local clip = kit:Box(f, 0, 0, { size = FULL, clip = true, z = z, name = "Shine" })
	local band = kit:Fill(clip, 0, 0, WHITE, { size = UDim2.new(0, width, 3, 0), pos = UDim2.new(0, -width, 0.5, 0), anchor = V(0, 0.5), rot = 18 })
	Kit.Fade(band, 0, { { 0, 1 }, { 0.5, 1 - strength }, { 1, 1 } })
	TweenService:Create(band, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, wait), { Position = UDim2.new(1, width, 0.5, 0) }):Play()
end

local BAR = { Track = 0.35, Line = 0.6, Flow = 1.8, Shine = { 40, 1.2, 0.9 }, Tip = 3 }

function H.Bar(kit, parent: Instance, w: number, h: number, at: UDim2, a: Color3, b: Color3): Frame
	local track = kit:Fill(parent, w, h, INK, { pos = at, z = 5, tr = BAR.Track, name = "Bar" })
	kit:Fill(track, 0, 0, WHITE, { size = UDim2.new(1, 0, 0, 1), z = 1, tr = BAR.Line })
	local fill = kit:Box(track, 0, 0, { size = UDim2.fromScale(0, 1), clip = true, z = 2, name = "Fill" })
	H.Flow(kit, fill, { a, a:Lerp(WHITE, 0.55), a, b }, BAR.Flow, 0, 1)
	H.Shine(kit, fill, BAR.Shine[1], BAR.Shine[2], BAR.Shine[3], 2)
	kit:Fill(fill, 0, 0, WHITE, { size = UDim2.new(0, BAR.Tip, 1, 0), pos = UDim2.fromScale(1, 0), anchor = V(1, 0), z = 3 })
	return fill
end

-- anime light: a hard, uneven burst of speed lines that stands still, and over it thin lines in three drawings.
-- Returns live(on) and the holder: on = the drawings take turns (Config.Boil), so the light looks drawn by hand
function H.Burst(kit, parent: Instance, size: number, at: UDim2, color: Color3, tr: number, z: number): ((boolean) -> (), Frame)
	local b = kit:Box(parent, size, size, { pos = at, anchor = MID, z = z, name = "Burst" })
	kit:Img(b, "an_burst", 0, 0, { size = FULL, color = color, tr = tr })
	local drawn = {}
	for i = 1, 3 do
		drawn[i] = kit:Img(b, "an_lines_" .. i, 0, 0, { size = FULL, color = color:Lerp(WHITE, 0.4), tr = if i == 1 then tr else 1, z = 2 })
	end
	local run = 0
	return function(on: boolean)
		run += 1
		local mine, i = run, 1
		if not on then
			for k, g in drawn do
				g.ImageTransparency = if k == 1 then tr else 1
			end
			return
		end
		task.spawn(function()
			while mine == run and b.Parent do
				for k, g in drawn do
					g.ImageTransparency = if k == i then math.max(tr - 0.3, 0) else 1
				end
				i = i % 3 + 1
				task.wait(Config.Boil)
			end
		end)
	end, b
end

-- comic shading: dots that grow downward and melt into the ink under them
function H.Tone(kit, parent: Instance, at: UDim2, size: UDim2, cell: number, color: Color3, tr: number, z: number): ImageLabel
	local t = kit:Img(parent, "an_tone", 0, 0, { size = size, pos = at, color = color, tr = tr, z = z, name = "Tone" })
	t.ScaleType, t.TileSize = Enum.ScaleType.Tile, UDim2.new(0, cell, 1, 0)
	Kit.Fade(t, 90, { { 0, 1 }, { 0.04, 1 }, { 0.07, 0 }, { 1, 0 } }) -- a tiled picture's last row bleeds into its first
	return t
end

-- the card form: the colour falling into ink through the light and the dots, a rail above and below.
-- Returns live(on): a hover turns the low rail white and wakes the light
function H.Poster(kit, f: Frame, color: Color3): (boolean) -> ()
	local P = Config.Poster
	local clip = kit:Box(f, 0, 0, { size = FULL, clip = true, name = "Poster" })
	local keys = {}
	for i, stop in P.Stops do
		keys[i] = ColorSequenceKeypoint.new(stop[1], color:Lerp(Config[stop[3]], stop[2]))
	end
	Kit.Fade(kit:Fill(clip, 0, 0, WHITE, { size = FULL }), 90).Color = ColorSequence.new(keys)
	local boil = H.Burst(kit, clip, P.Burst.Size, UDim2.fromScale(0.5, P.Burst.At), color:Lerp(WHITE, P.Burst.White), P.Burst.Tr, 2)
	H.Tone(kit, clip, UDim2.fromScale(0, P.Tone.From), UDim2.fromScale(1, 1 - P.Tone.From), f.Size.Y.Offset * (1 - P.Tone.From), INK, P.Tone.Tr, 2)
	kit:Fill(f, 0, 0, WHITE, { size = UDim2.new(1, 0, 0, P.Rail.Top), z = 3, tr = P.Rail.TopTr })
	local low = kit:Fill(f, 0, 0, color, { size = UDim2.new(1, 0, 0, P.Rail.Low), pos = UDim2.fromScale(0, 1), anchor = V(0, 1), z = 6 })
	return function(on: boolean)
		low.BackgroundColor3 = if on then WHITE else color
		boil(on)
	end
end

-- what stands behind a screen that owns the whole screen: a shade over the game and the light. Returns
-- { Shade, Tint(color), Leave(seconds) }
function H.Backdrop(kit, root: Frame, color: Color3)
	local B = Config.Backdrop
	local shade = kit:Fill(root, 0, 0, INK, { size = UDim2.new(1, 2 * Config.Bleed, 1.2, 0), pos = UDim2.fromScale(0.5, 0.5), anchor = V(0.5, 0.5), tr = 1, name = "Shade" })
	shade.Active = true -- a click beside the pieces does nothing in the world
	Kit.Tween(shade, B.Time, { BackgroundTransparency = B.Shade })
	local boil, rays = H.Burst(kit, root, B.Light.Size, UDim2.fromScale(0.5, 0.5), color, B.Light.Tr, 1)
	boil(true)
	return {
		Shade = shade,
		Tint = function(to: Color3)
			for _, ray in rays:GetChildren() do
				Kit.Tween(ray, 0.3, { ImageColor3 = to:Lerp(WHITE, 0.1) })
			end
		end,
		Leave = function(seconds: number)
			Kit.Tween(shade, seconds, { BackgroundTransparency = 1 })
			for _, ray in rays:GetChildren() do
				Kit.Tween(ray, seconds, { ImageTransparency = 1 })
			end
		end,
	}
end

return H
