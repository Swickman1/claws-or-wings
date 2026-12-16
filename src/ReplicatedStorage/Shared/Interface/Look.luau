--[[
	Look - draws the game's interface (the "Dusk Camp" look) on the host's stage with the Kit. The host (InterfaceController) feeds it; a
	look never touches a bridge or an attribute.
	  local look = Look.new(host, layer)   host = { Width, Height, Sfx = { Play }, Pick = function(id), Alone = function(on) }
	  look:Animal(animal)                  the XP strip for this animal (AnimalConfig entry): built new, pops in
	  look:Xp(xp, goal, gain)              fills the bar; goal 0 = top tier ("Max"); gain > 0 floats "+N"
	  look:Stow(on)                        the strip leaves / returns (the evolve screen owns the screen)
	  look:Evolve / Clock / Picked         the evolve choice (Interface/Evolve)
	  look:Stamina / BuildPad / ShowPad    the flying animals' stamina pill and touch pad (Interface/Flight)
	  look:Purse / Coins / Shop / ...      the coin purse and the camp shop (Interface/Shop)
	  look:BuildAbility / Ability          the animal's ability button (Interface/Ability)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Art = require(script.Parent.Art)
local Ability = require(script.Parent.Ability)
local Evolve = require(script.Parent.Evolve)
local Flight = require(script.Parent.Flight)
local Kit = require(script.Parent.Kit)
local Shop = require(script.Parent.Shop)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local MID, FULL = V(0.5, 0.5), UDim2.fromScale(1, 1)
local C, S = LookConfig.Color, LookConfig.Shape

local Look = {}
Look.__index = Look
for _, part in { Ability, Evolve, Flight, Shop } do
	for name, method in part do
		Look[name] = method
	end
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
	local kit, H = self.Kit, Config.Hud
	local first = self.Strip == nil
	if self.Strip then
		self.Strip:Destroy()
	end
	local role, dusk = LookConfig.Role[animal.role], LookConfig.Dusk.Scenes[animal.role]
	local strip = Styles.Panel(kit, self.Layer, H.W, H.H, 0, S.Drop.Pill, { pos = UDim2.new(0.5, 0, 1, -H.Edge), anchor = V(0.5, 1), z = 5, name = "Xp" })

	-- the badge: a round window onto the animal's dusk, ringed in night so it reads as part of the strip
	local B = H.Badge
	kit:Fill(strip, B.Size + 2 * B.Ring, B.Size + 2 * B.Ring, C.Deep, { pos = px(B.X, B.Y + S.Drop.Pill), anchor = MID, corner = 0, tr = S.DropTr, z = 1 })
	kit:Fill(strip, B.Size + 2 * B.Ring, B.Size + 2 * B.Ring, C.Night, { pos = px(B.X, B.Y), anchor = MID, corner = 0, z = 3 })
	local window = kit:Fill(strip, B.Size, B.Size, Color3.new(1, 1, 1), { pos = px(B.X, B.Y), anchor = MID, corner = 0, z = 4, name = "Badge" })
	Kit.Fade(window, 90, nil, { dusk.Top, dusk.Mid, dusk.Low })
	kit:Img(window, "glow", B.Size * 1.5, B.Size * 1.5, { pos = UDim2.fromScale(0.5, 0.7), anchor = MID, color = C.Sun, tr = 0.45 })
	local art = kit:Box(strip, H.Art.Size, H.Art.Size, { pos = px(H.Art.X, H.Art.Y), anchor = MID, rot = H.Art.Tilt, z = 6, name = "Animal" })
	if animal.art ~= "" then
		kit:Img(art, animal.art, 0, 0, { size = FULL })
	end
	local tier = kit:Fill(strip, H.Tier.W, H.Tier.H, role.Color, { pos = px(H.Tier.X, H.Tier.Y), anchor = MID, corner = 0, z = 8, name = "Tier" })
	kit:Text(tier, string.format(H.Tier.Word, animal.tier), "Display", H.Tier.Size, C.Deep, H.Tier.W, H.Tier.H, { align = "Center" })

	kit:Text(strip, animal.name, "Display", H.Name.Size, C.Paper, H.Name.W, H.Name.H, { pos = px(H.Name.X, H.Name.Y), z = 8, fit = true, name = "Name" })
	self.Amount = kit:Text(strip, "", "Small", H.Amount.Size, C.Paper, H.Amount.W, H.Amount.H,
		{ pos = px(H.Amount.X, H.Amount.Y), anchor = V(1, 0), align = "Right", z = 8, tr = H.Amount.Tr, name = "Amount" })
	local fill = Styles.Bar(kit, strip, H.Bar.W, H.Bar.H, px(H.Bar.X, H.Bar.Y), C.Leaf, C.LeafLit)
	self.Full = kit:Springs(fill, { Full = 0 }, function(now)
		fill.Size = UDim2.fromScale(math.clamp(now.Full, 0, 1), 1)
	end, H.Bar.Freq, H.Bar.Damp)
	self.Strip, self.Share = strip, 0
	self.ArtMover = kit:Mover(art, Config.Evolve.Art.Freq, Config.Evolve.Art.Damp)
	self.StripMover = kit:Mover(strip)
	if self.Stowed or first then
		self.StripMover:Set({ Y = H.Enter.Y })
	end
	if not self.Stowed then
		self.StripMover:To({ Y = 0 })
		self.ArtMover:Set({ Scale = H.Swap.Scale }):To({ Scale = 1 })
		if not first then
			self.StripMover:Kick({ Scale = H.Swap.Kick })
		end
	end
end

function Look:Xp(xp: number, goal: number, gain: number)
	local kit, H = self.Kit, Config.Hud
	local share = if goal > 0 then math.clamp(xp / goal, 0, 1) else 1
	local full = goal > 0 and share >= 1
	self.Amount.Text = if goal <= 0 then H.Amount.Max elseif full then H.Amount.Full else string.format("%d / %d", xp, goal)
	self.Amount.TextColor3, self.Amount.TextTransparency = if full then C.Sun else C.Paper, if full then 0 else H.Amount.Tr
	self.Amount.FontFace = kit.Fonts[if full then "Display" else "Small"]
	self.Full:To({ Full = share })
	if gain <= 0 then
		self.Share = share
		return
	end
	self.ArtMover:Kick(H.Gain.Kick)
	self:Play("Gain", Config.GainPitch.From + (Config.GainPitch.To - Config.GainPitch.From) * share)
	if full and self.Share < 1 then
		self:Play("Full")
		self.StripMover:Kick({ Y = H.Gain.Hop })
	end
	self.Share = share
	local tip = px(H.Bar.X + H.Bar.W * share, H.Bar.Y + H.Bar.H / 2)
	kit:Scatter(self.Strip, "glow", tip, { C.Firefly, C.LeafLit }, H.Sparks, 9)
	local F = H.Float
	local float = kit:Text(self.Strip, string.format(F.Word, gain), "Display", F.Size, C.Sun, 120, F.Size + 8,
		{ pos = tip - px(0, 18), anchor = MID, align = "Center", z = 9, stroke = C.Deep, strokeW = 3, name = "Gain" })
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
