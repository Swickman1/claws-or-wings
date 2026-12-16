--[[
	Look - draws the game's interface on the host's stage with the Kit. The host (InterfaceController) feeds it; a
	look never touches a bridge or an attribute.
	  local look = Look.new(host, layer)   host = { Width, Height, Sfx = { Play }, Pick = function(id), Alone = function(on) }
	  look:Animal(animal)                  the XP strip for this animal (AnimalConfig entry): built new, pops in
	  look:Xp(xp, goal, gain)              fills the bar; goal 0 = top tier ("Max"); gain > 0 floats "+N"
	  look:Stow(on)                        the strip leaves / returns (the evolve screen owns the screen)
	  look:Evolve / Clock / Picked         the evolve choice (Interface/Evolve)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Art = require(script.Parent.Art)
local Evolve = require(script.Parent.Evolve)
local Kit = require(script.Parent.Kit)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local MID, FULL = V(0.5, 0.5), UDim2.fromScale(1, 1)
local INK, WHITE, GOLD = Config.Ink, Config.White, Config.Gold

local Look = {}
Look.__index = Look
for name, method in Evolve do
	Look[name] = method
end

function Look.new(host, layer: Frame)
	local self = setmetatable({}, Look)
	self.Host, self.Layer = host, layer
	self.Kit = Kit.new(Art, host.Sfx)
	self.Stowed = false
	return self
end

function Look:Play(name: string, pitch: number?)
	self.Host.Sfx.Play(name, pitch)
end

-- small words stay readable on a phone
function Look:Small(size: number): number
	return if self.Host.Height < Config.Height then math.floor(size * Config.SmallWords) else size
end

function Look:Animal(animal)
	local kit, C = self.Kit, Config.Hud
	local first = self.Strip == nil
	if self.Strip then
		self.Strip:Destroy()
	end
	local color = Config.Roles[animal.role].Color
	local strip = kit:Box(self.Layer, C.W, C.H, { pos = UDim2.new(0.5, 0, 1, -C.Edge), anchor = V(0.5, 1), z = 5, name = "Xp" })
	Styles.Strip(kit, strip, color, "Mid")
	kit:Img(strip, "glow", C.Art.Glow, C.Art.Glow, { pos = px(C.Art.X, C.Art.Y), anchor = MID, color = color, tr = C.Art.GlowTr, z = 4 })
	local art = kit:Box(strip, C.Art.Size, C.Art.Size, { pos = px(C.Art.X, C.Art.Y), anchor = MID, rot = C.Art.Tilt, z = 6, name = "Animal" })
	if animal.art ~= "" then
		kit:Img(art, animal.art, 0, 0, { size = FULL })
	end
	kit:Text(strip, animal.name, "Ink", C.Name.Size, WHITE, C.Name.W, C.Name.H, { pos = px(C.Name.X, C.Name.Y), z = 8, fit = true, name = "Name" })
	kit:Text(strip, string.format(C.Tier.Word, animal.tier), "Ink", C.Tier.Size, color:Lerp(WHITE, 0.45), C.Art.Size, C.Tier.Size + 6,
		{ pos = px(C.Tier.X, C.Tier.Y), anchor = MID, align = "Center", z = 8, stroke = INK, strokeW = 3, name = "Tier" })
	self.Amount = kit:Text(strip, "", "Ink", C.Amount.Size, WHITE, C.Amount.W, C.Amount.H,
		{ pos = px(C.Amount.X, C.Amount.Y), anchor = V(1, 0), align = "Right", z = 8, tr = C.Amount.Tr, name = "Amount" })
	local fill = Styles.Bar(kit, strip, C.Bar.W, C.Bar.H, px(C.Bar.X, C.Bar.Y), color, color:Lerp(WHITE, 0.35))
	self.Full = kit:Springs(fill, { Full = 0 }, function(now)
		fill.Size = UDim2.fromScale(math.clamp(now.Full, 0, 1), 1)
	end, C.Bar.Freq, C.Bar.Damp)
	self.Strip, self.Share = strip, 0
	self.ArtMover = kit:Mover(art, Config.Evolve.Art.Freq, Config.Evolve.Art.Damp)
	self.StripMover = kit:Mover(strip)
	if self.Stowed or first then
		self.StripMover:Set({ Y = C.Enter.Y })
	end
	if not self.Stowed then
		self.StripMover:To({ Y = 0 })
		self.ArtMover:Set({ Scale = C.Swap.Scale }):To({ Scale = 1 })
		if not first then
			self.StripMover:Kick({ Scale = C.Swap.Kick })
		end
	end
end

function Look:Xp(xp: number, goal: number, gain: number)
	local kit, C = self.Kit, Config.Hud
	local share = if goal > 0 then math.clamp(xp / goal, 0, 1) else 1
	self.Amount.Text = if goal > 0 then string.format("%d / %d", xp, goal) else C.Amount.Max
	self.Full:To({ Full = share })
	if gain <= 0 then
		self.Share = share
		return
	end
	self.ArtMover:Kick(C.Gain.Kick)
	self:Play("Gain", Config.GainPitch.From + (Config.GainPitch.To - Config.GainPitch.From) * share)
	if share >= 1 and self.Share < 1 and goal > 0 then
		self:Play("Full")
	end
	self.Share = share
	local F = C.Float
	local float = kit:Text(self.Strip, string.format(F.Word, gain), "Ink", F.Size, GOLD, 120, F.Size + 8,
		{ pos = px(C.Bar.X + C.Bar.W * share, C.Bar.Y - 10), anchor = MID, align = "Center", z = 9, stroke = INK, strokeW = 3, name = "Gain" })
	kit:Mover(float):Set({ Scale = 0.4 }):To({ Scale = 1, Y = -F.Rise })
	Kit.Tween(float, F.Time, { TextTransparency = 1 }, "Quad", "In", F.Hold)
	Kit.Tween(float:FindFirstChildOfClass("UIStroke"), F.Time, { Transparency = 1 }, "Quad", "In", F.Hold).Completed:Once(function()
		float:Destroy()
	end)
end

function Look:Stow(on: boolean)
	self.Stowed = on
	if self.StripMover then
		self.StripMover:To({ Y = if on then Config.Hud.Enter.Y else 0 })
	end
end

return Look
