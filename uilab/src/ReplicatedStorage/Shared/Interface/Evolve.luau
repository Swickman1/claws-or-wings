--[[
	Evolve - the evolve choice, methods mixed into Look: a row of posters (one per animal offered) under a clock
	whose rail drains with the time. Numbers: InterfaceConfig.Evolve.
	  look:Evolve(options, current, left, seconds)   options = AnimalConfig entries, current = the animal you are,
	                                                 left = seconds still on the clock, seconds = the whole choice
	  look:Clock(left)                               the host calls it every frame while the choice is open
	  look:Picked(id)                                that card wins: the others fall away, then the screen closes
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local Kit = require(script.Parent.Kit)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local MID, FULL, CENTRE = V(0.5, 0.5), UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)
local INK, WHITE, GOLD = Config.Ink, Config.White, Config.Gold

local E = {}

-- one stat row on a card: word, bar, number, and how it compares with the animal you are now
local function stat(self, card: Frame, row: number, key: string, animal, current, color: Color3, wait: number)
	local kit, S = self.Kit, Config.Evolve.Stat
	local y = S.Y + (row - 1) * S.Step
	kit:Text(card, Config.Stats[key], "Ink", self:Small(S.Word.Size), WHITE, S.Word.W, S.Step, { pos = px(S.Word.X, y), z = 8, tr = S.Word.Tr })
	local track = kit:Fill(card, S.Bar.W, S.Bar.H, WHITE, { pos = px(S.Bar.X, y + (S.Step - S.Bar.H) / 2), z = 8, tr = 0.82, name = key })
	local fill = kit:Fill(track, 0, 0, color:Lerp(WHITE, 0.25), { size = UDim2.fromScale(0, 1) })
	Kit.Tween(fill, S.Fill.Time, { Size = UDim2.fromScale(animal[key] / AnimalConfig.STAT_MAX, 1) }, "Quart", "Out", wait + row * S.Fill.Gap)
	kit:Text(card, tostring(animal[key]), "Ink", self:Small(S.Num.Size), WHITE, S.Num.W, S.Step, { pos = px(S.Num.X, y), z = 8, align = "Right" })
	local change = animal[key] - current[key]
	if change ~= 0 then
		kit:Text(card, string.format("%+d", change), "Ink", self:Small(S.Change.Size), if change > 0 then Config.Good else Config.Bad, S.Change.W, S.Step,
			{ pos = px(S.Change.X, y), z = 8 })
	end
end

function E:Evolve(options, current, left: number, seconds: number)
	local kit, C = self.Kit, Config.Evolve
	if self.Choice then
		self.Choice.Root:Destroy()
	end
	self:Stow(true)
	self.Host.Alone(true)
	local root = kit:Box(self.Layer, 0, 0, { size = FULL, z = 20, name = "Evolve" })
	local back = Styles.Backdrop(kit, root, GOLD)

	local G = C.Hang
	local hang = kit:Box(root, G.W, G.H, { pos = UDim2.new(0.5, 0, 0, G.Y), anchor = V(0.5, 0), z = 5, name = "Clock" })
	local low = Styles.Timer(kit, hang, GOLD, G.Rail, G.RailHigh)
	kit:Text(hang, G.Word, "Ink", G.WordAt[3], WHITE, 330, 50, { pos = px(G.WordAt[1], G.WordAt[2]), anchor = MID, align = "Center", z = 5 })
	local clock = kit:Text(hang, "", "Ink", G.NumAt[3], GOLD, 120, 80, { pos = px(G.NumAt[1], G.NumAt[2]), anchor = MID, align = "Center", z = 5 })
	local hangMover = kit:Mover(hang):Set({ Y = G.Enter }):To({ Y = 0 })

	local K, n = C.Card, #options
	local scale = math.min(1, (self.Host.Width - 60) / (n * K.W + (n - 1) * K.Gap), (self.Host.Height - K.Top - K.Foot) / (K.H + K.Over))
	local free = self.Host.Height - K.Top - K.Foot -- the row sits in the middle of what the clock leaves
	local y = K.Top + (free - (K.H + K.Over) * scale) / 2 + (K.Over + K.H / 2) * scale
	local cards = {}
	for i, animal in options do
		local color = Config.Roles[animal.role].Color
		local slot = kit:Box(root, K.W, K.H, { pos = UDim2.new(0.5, (i - (n + 1) / 2) * (K.W + K.Gap) * scale, 0, y), anchor = MID, z = 3, name = animal.id })
		local fit = Instance.new("UIScale")
		fit.Scale, fit.Parent = scale, slot
		local card = kit:Box(slot, K.W, K.H, { pos = CENTRE, anchor = MID, name = "Card" })
		local live = Styles.Poster(kit, card, color)
		local wait = C.Deal.First + i * C.Deal.Gap

		local art = kit:Box(card, C.Art.Size, C.Art.Size, { pos = px(K.W / 2, C.Art.Y), anchor = MID, z = 5, name = "Animal" })
		if animal.art ~= "" then
			kit:Img(art, animal.art, 0, 0, { size = FULL })
		end
		local artMover = kit:Mover(art, C.Art.Freq, C.Art.Damp):Set({ Scale = C.Art.From }):To({ Scale = 1 }, wait)
		kit:Text(card, Config.Roles[animal.role].Word, "Ink", self:Small(C.Role.Size), color:Lerp(WHITE, 0.45), 160, self:Small(C.Role.Size) + 6,
			{ pos = px(C.Role.X, C.Role.Y), z = 8, stroke = INK, strokeW = 2, name = "Role" })
		kit:Text(card, animal.name, "Ink", C.Name.Size, WHITE, K.W - 2 * C.Name.X, C.Name.High,
			{ pos = px(C.Name.X, C.Name.Y), z = 8, fit = true, stroke = INK, strokeW = 3, name = "Name" })
		for row, key in AnimalConfig.STATS do
			stat(self, card, row, key, animal, current, color, wait + C.Stat.Fill.Wait)
		end
		kit:Text(card, animal.ability, "Ink", self:Small(C.Ability.Size), GOLD, K.W - 2 * C.Ability.X, C.Ability.High, { pos = px(C.Ability.X, C.Ability.Y), z = 8, fit = true, name = "Ability" })
		kit:Text(card, string.format(C.Eats.Word, string.lower(animal.eats)), "Body", self:Small(C.Eats.Size), WHITE, K.W - 2 * C.Eats.X, C.Eats.High,
			{ pos = px(C.Eats.X, C.Eats.Y), z = 8, fit = true, tr = C.Eats.Tr, name = "Eats" })
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.Transparency, edge.Parent = WHITE, C.Pick.Edge, 1, kit:Box(card, 0, 0, { size = FULL, z = 10, name = "Edge" })

		local m, button = kit:Hit(card, function()
			self.Host.Pick(animal.id)
		end, { grow = C.Feel.grow, press = C.Feel.press, lift = C.Feel.lift, onHover = function(on: boolean)
			live(on)
			artMover:To({ Scale = if on then C.Art.Hover.Scale else 1, Rot = if on then C.Art.Hover.Rot else 0 })
		end })
		m:Set({ Y = C.Deal.Y }):To({ Y = 0 }, wait)
		task.delay(wait, function()
			if card.Parent then
				self:Play("Deal", 0.9 + 0.15 * i)
			end
		end)
		cards[animal.id] = { Slot = slot, Fit = fit, Mover = m, Button = button, Live = live, Edge = edge, Color = color, Side = if i <= n / 2 then -1 else 1 }
	end
	self.Choice = { Root = root, Back = back, Low = low, Clock = clock, ClockMover = kit:Mover(clock), HangMover = hangMover,
		Cards = cards, Seconds = seconds, Shown = -1, Done = false }
	self:Play("Open")
	self:Clock(left)
end

function E:Clock(left: number)
	local c, G = self.Choice, Config.Evolve.Hang
	if not c or c.Done then
		return
	end
	c.Low.Size = UDim2.new(G.Rail * math.clamp(left / c.Seconds, 0, 1), 0, 0, G.RailHigh)
	local whole = math.max(0, math.ceil(left))
	if whole == c.Shown then
		return
	end
	local started = c.Shown >= 0
	c.Shown, c.Clock.Text = whole, tostring(whole)
	if whole <= Config.Evolve.Late and started then
		c.Clock.TextColor3, c.Low.BackgroundColor3 = Config.Late, Config.Late
		c.ClockMover:Kick({ Scale = 3 })
		self:Play("Tick")
	end
end

function E:Picked(id: string)
	local kit, c, P = self.Kit, self.Choice, Config.Evolve.Pick
	if not c or c.Done then
		return
	end
	c.Done = true
	local won = c.Cards[id]
	for key, card in c.Cards do
		card.Button:Destroy()
		if key == id then
			card.Live(true)
			card.Slot.ZIndex = 6
			Kit.Tween(card.Edge, 0.12, { Transparency = 0 })
			card.Mover:To({ Scale = P.Scale, Y = P.Y }):Kick({ Scale = P.Kick })
		else
			Kit.Tween(card.Slot, 0.45, { Position = card.Slot.Position + px(0, P.Fall), Rotation = P.Tilt * card.Side }, "Quart", "In")
		end
	end
	c.Back.Tint(won.Color)
	local flash = kit:Fill(c.Root, 0, 0, WHITE, { size = FULL, z = 40, tr = P.FlashTr, name = "Flash" })
	Kit.Tween(flash, P.Flash, { BackgroundTransparency = 1 })
	kit:Scatter(c.Root, won.Slot.Position, { WHITE, GOLD, won.Color:Lerp(WHITE, 0.3) }, P.Stars, 45)
	self:Play("Pick")
	self:Play("Sting")

	local close = Config.Evolve.Close
	task.delay(P.Hold, function()
		if self.Choice ~= c then
			return
		end
		self.Choice = nil
		c.Back.Leave(close)
		c.HangMover:To({ Y = Config.Evolve.Hang.Enter })
		Kit.Tween(won.Fit, close, { Scale = 0 }, "Back", "In").Completed:Once(function()
			c.Root:Destroy()
		end)
		self:Stow(false)
		self.Host.Alone(false)
	end)
end

return E
