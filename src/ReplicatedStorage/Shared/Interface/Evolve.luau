--[[
	Evolve - the evolve choice, methods mixed into Look: a plain dim falls over the live game and a row of camp cards
	(one per animal offered) is dealt up from below, beside a moon clock that wanes with the time. The card the timer
	will choose says "Auto-pick"; number keys pick on a keyboard, a gamepad starts on the first card. Numbers:
	InterfaceConfig.Evolve; the look: HudStyles.
	  look:Evolve(options, current, left, seconds)   options = AnimalConfig entries, current = the animal you are,
	                                                 left = seconds still on the clock, seconds = the whole choice
	  look:Clock(left)                               the host calls it every frame while the choice is open
	  look:Picked(id)                                that card wins: the others sink behind the hills, then the screen closes
	  look:Withdraw()                                the offer is void (died): all cards sink, no winner
]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Kit = require(script.Parent.Kit)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local MID, FULL, CENTRE = V(0.5, 0.5), UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)
local C, S = LookConfig.Color, LookConfig.Shape
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }

local E = {}

-- one stat row on a card: word, bar, number, and how it compares with the animal you are now
local function stat(self, card: Frame, row: number, key: string, animal, current, wait: number)
	local kit, T = self.Kit, Config.Evolve.Stat
	local y = T.Y + (row - 1) * T.Step
	kit:Text(card, Config.Stats[key], "Small", self:Small(T.Word.Size), C.Paper, T.Word.W, T.Step, { pos = px(T.Word.X, y), z = 8, tr = T.Word.Tr })
	local track = kit:Fill(card, T.Bar.W, T.Bar.H, C.Slate, { pos = px(T.Bar.X, y + (T.Step - T.Bar.H) / 2), corner = 0, z = 8, name = key })
	local fill = kit:Fill(track, 0, 0, C.Sun, { size = UDim2.fromScale(0, 1), corner = 0 })
	Kit.Tween(fill, T.Fill.Time, { Size = UDim2.fromScale(animal[key] / AnimalConfig.STAT_MAX, 1) }, "Back", "Out", wait + row * T.Fill.Gap)
	kit:Text(card, tostring(animal[key]), "Display", self:Small(T.Num.Size), C.Paper, T.Num.W, T.Step, { pos = px(T.Num.X, y), z = 8, align = "Right" })
	local change = animal[key] - current[key]
	if change ~= 0 then
		kit:Text(card, string.format("%+d", change), "Display", self:Small(T.Change.Size), if change > 0 then C.LeafLit else C.Berry, T.Change.W, T.Step,
			{ pos = px(T.Change.X, y), z = 8 })
	end
end

function E:Evolve(options, current, left: number, seconds: number)
	local kit, G = self.Kit, Config.Evolve
	if self.Choice then
		self.Choice.Root:Destroy()
		if self.Choice.Keys then
			self.Choice.Keys:Disconnect()
		end
	end
	self:Stow(true)
	self.Host.Alone(true)
	local low = self.Host.Height < Config.Height -- a phone: the title and the clock share one row
	local root = kit:Box(self.Layer, 0, 0, { size = FULL, z = 20, name = "Evolve" })
	local opened = os.clock()
	local back = Styles.Dim(kit, root)
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse

	local T, P = G.Title, G.Phone
	local head = kit:Box(root, 0, 0, { size = UDim2.new(1, 0, 0, G.Card.Top), z = 6, name = "Head" })
	if low then
		Styles.Title(kit, head, T.Word, P.Title.Size, P.Title.W, T.H, UDim2.new(0.5, P.Title.X, 0, P.Title.Y), T.Drop, 1)
	else
		Styles.Title(kit, head, T.Word, T.Size, T.W, T.H, UDim2.new(0.5, 0, 0, T.Y), T.Drop, 1)
	end
	local clock = Styles.Clock(kit, head, if low then UDim2.new(0.5, P.Clock.X, 0, P.Clock.Y) else UDim2.new(0.5, 0, 0, G.Clock.Y))
	local headMover = kit:Mover(head):Set({ Y = T.Enter }):To({ Y = 0 })

	local K, n = G.Card, #options
	local top, foot = if low then P.Top else K.Top, if low then P.Foot else K.Foot
	local free = self.Host.Height - top - foot -- the row sits in the middle of what the head and the hills leave
	local scale = math.min(1, (self.Host.Width - 60) / (n * K.W + (n - 1) * K.Gap), free / (K.H + K.Over))
	local y = top + (free - (K.H + K.Over) * scale) / 2 + (K.Over + K.H / 2) * scale
	local cards = {}
	for i, animal in options do
		local role = LookConfig.Role[animal.role]
		local side = if i <= n / 2 then -1 else 1
		local tilt = S.Tilt * (if i % 2 == 1 then -1 else 1)
		local slot = kit:Box(root, K.W, K.H, { pos = UDim2.new(0.5, (i - (n + 1) / 2) * (K.W + K.Gap) * scale, 0, y), anchor = MID, z = 3, name = animal.id })
		local fit = Instance.new("UIScale")
		fit.Scale, fit.Parent = scale, slot
		local card = Styles.Panel(kit, slot, K.W, K.H, S.Card, S.Drop.Card, { pos = CENTRE, anchor = MID, name = "Card" })
		local wait = G.Deal.First + i * G.Deal.Gap

		local _, lantern = Styles.Scene(kit, card, G.Scene.W, G.Scene.H, px(G.Scene.X, G.Scene.Y), animal.role, 3)
		local art = kit:Box(card, G.Art.Size, G.Art.Size, { pos = px(K.W / 2, G.Art.Y), anchor = MID, z = 5, name = "Animal" })
		if animal.art ~= "" then
			kit:Img(art, animal.art, 0, 0, { size = FULL })
		end
		local artMover = kit:Mover(art, G.Art.Freq, G.Art.Damp):Set({ Scale = G.Art.From }):To({ Scale = 1 }, wait + 0.12)
		kit:Text(card, animal.name, "Display", G.Name.Size, C.Paper, G.Name.W, G.Name.High, { pos = px(G.Name.X, G.Name.Y), z = 8, fit = true, name = "Name" })
		Styles.Chip(kit, card, animal.role, px(K.W - G.Role.Right, G.Role.Y), { H = G.Role.H, Size = self:Small(G.Role.Size), Icon = G.Role.Icon, Pad = G.Role.Pad }, 8)
		for row, key in AnimalConfig.STATS do
			stat(self, card, row, key, animal, current, wait + G.Stat.Fill.Wait)
		end
		kit:Text(card, animal.ability, "Display", self:Small(G.Ability.Size), C.Paper, K.W - 2 * G.Ability.X, G.Ability.High, { pos = px(G.Ability.X, G.Ability.Y), z = 8, fit = true, name = "Ability" })
		kit:Text(card, string.format(G.Eats.Word, string.lower(animal.eats)), "Small", self:Small(G.Eats.Size), C.Paper, K.W - 2 * G.Eats.X, G.Eats.High,
			{ pos = px(G.Eats.X, G.Eats.Y), z = 8, fit = true, tr = G.Eats.Tr, name = "Eats" })
		local lit = Styles.Button(kit, card, K.W - 2 * G.Button.X, G.Button.H, px(G.Button.X, G.Button.Y), string.format(G.Button.Word, animal.name), self:Small(G.Button.Size), 8,
			if keyboard and KEYS[i] then tostring(i) else nil)
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.Transparency, edge.Parent = C.Sun, G.Edge.Thick, 1, kit:Box(card, 0, 0, { size = FULL, corner = S.Card, z = 10, name = "Edge" })

		local m, button
		m, button = kit:Hit(card, function()
			self.Host.Pick(animal.id)
		end, { grow = G.Feel.grow, press = G.Feel.press, lift = G.Feel.lift, onHover = function(on: boolean)
			lantern(on)
			lit(on)
			Kit.Tween(edge, 0.15, { Transparency = if on then G.Edge.Hover else 1 })
			m:To({ Rot = if on then 0 else tilt }) -- a card straightens up when you look at it
			artMover:To({ Scale = if on then G.Art.Hover.Scale else 1, Rot = if on then G.Art.Hover.Rot else 0 })
		end })
		button.Interactable = false -- a press already down when the screen opened cannot pick
		task.delay(G.Guard, function()
			button.Interactable = true
		end)
		m:Set({ Y = G.Deal.Y, Rot = tilt + G.Deal.Tilt * side }):To({ Y = 0, Rot = tilt }, wait)
		task.delay(wait, function()
			if card.Parent then
				self:Play("Deal", 0.9 + 0.15 * i)
			end
		end)
		cards[animal.id] = { Slot = slot, Fit = fit, Mover = m, Button = button, Lantern = lantern, Lit = lit, Edge = edge, Sway = Styles.Sway(slot, i),
			Role = role, Side = side }
	end
	-- the card the timer will choose (the server takes the left one) says so
	local auto
	if n > 1 then
		local A = G.Auto
		local pill = kit:Fill(cards[options[1].id].Slot:FindFirstChild("Card"), 0, A.H, C.Deep, { pos = px(A.X, A.Y), corner = 0, tr = 0.25, z = 9, name = "Auto" })
		pill.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, A.Pad), UDim.new(0, A.Pad), pill
		local word = kit:Text(pill, A.Word, "Display", self:Small(A.Size), C.Paper, 0, A.H, {})
		word.AutomaticSize = Enum.AutomaticSize.X
		auto = { Pill = pill, Word = word, Mover = kit:Mover(pill) }
	end
	local keys
	if keyboard then
		keys = UserInputService.InputBegan:Connect(function(input, used)
			local i = table.find(KEYS, input.KeyCode)
			if not used and i and options[i] and os.clock() - opened >= G.Guard then
				self.Host.Pick(options[i].id)
			end
		end)
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cards[options[1].id].Button
	end
	self.Choice = { Root = root, Back = back, Clock = clock, ClockMover = kit:Mover(clock.Holder), HeadMover = headMover,
		Cards = cards, Seconds = seconds, Shown = -1, Done = false, Auto = auto, Keys = keys }
	self:Play("Open")
	self:Clock(left)
end

function E:Clock(left: number)
	local c = self.Choice
	if not c or c.Done then
		return
	end
	c.Clock.Set(math.clamp(left / c.Seconds, 0, 1))
	local whole = math.max(0, math.ceil(left))
	if whole == c.Shown then
		return
	end
	local started = c.Shown >= 0
	c.Shown, c.Clock.Num.Text = whole, tostring(whole)
	if whole <= Config.Evolve.Late and started then
		c.Clock.Late()
		c.ClockMover:Kick({ Scale = 3 })
		self:Play("Tick")
		if c.Auto then
			c.Auto.Word.Text = string.format(Config.Evolve.Auto.Late, whole)
			c.Auto.Pill.BackgroundColor3 = C.Berry
			c.Auto.Mover:Kick({ Scale = Config.Evolve.Auto.Kick })
		end
	end
end

function E:Picked(id: string)
	local kit, c, P = self.Kit, self.Choice, Config.Evolve.Pick
	if not c or c.Done then
		return
	end
	c.Done = true
	if c.Keys then
		c.Keys:Disconnect()
	end
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(c.Root) then
		GuiService.SelectedObject = nil
	end
	if c.Auto then
		c.Auto.Pill.Visible = false
	end
	local won = c.Cards[id]
	for key, card in c.Cards do
		card.Button:Destroy()
		card.Sway:Cancel()
		if key == id then
			card.Lantern(true)
			card.Lit(true)
			card.Slot.ZIndex = 6
			Kit.Tween(card.Edge, 0.12, { Transparency = 0 })
			card.Mover:To({ Scale = P.Scale, Y = P.Y, Rot = 0 }):Kick({ Scale = P.Kick })
		else -- the others drop away
			Kit.Tween(card.Slot, P.Sink, { Position = card.Slot.Position + px(0, P.Fall), Rotation = P.Tilt * card.Side }, "Quart", "In")
		end
	end
	c.Back.Flare(won.Slot.Position, C.Sun)
	kit:Scatter(c.Root, "glow", won.Slot.Position, { C.Firefly, C.Sun }, P.Flies, 44)
	kit:Scatter(c.Root, won.Role.Throw, won.Slot.Position, { C.Paper, won.Role.Color:Lerp(C.Paper, 0.35) }, P.Throw, 45)
	self:Play("Pick")
	self:Play("Sting")

	local close = Config.Evolve.Close
	task.delay(P.Hold, function()
		if self.Choice ~= c then
			return
		end
		self.Choice = nil
		c.Back.Leave(close)
		c.HeadMover:To({ Y = Config.Evolve.Title.Enter })
		Kit.Tween(won.Fit, close, { Scale = 0 }, "Back", "In").Completed:Once(function()
			c.Root:Destroy()
		end)
		self:Stow(false)
		self.Host.Alone(false)
	end)
end

-- the offer is void (died while choosing): every card drops away and the screen closes, no winner
function E:Withdraw()
	local c, P = self.Choice, Config.Evolve.Pick
	if not c or c.Done then
		return
	end
	c.Done = true
	self.Choice = nil
	if c.Keys then
		c.Keys:Disconnect()
	end
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(c.Root) then
		GuiService.SelectedObject = nil
	end
	for _, card in c.Cards do
		card.Button:Destroy()
		card.Sway:Cancel()
		Kit.Tween(card.Slot, P.Sink, { Position = card.Slot.Position + px(0, P.Fall), Rotation = P.Tilt * card.Side }, "Quart", "In")
	end
	c.Back.Leave(Config.Evolve.Close)
	c.HeadMover:To({ Y = Config.Evolve.Title.Enter })
	task.delay(P.Sink, function()
		c.Root:Destroy()
	end)
	self:Stow(false)
	self.Host.Alone(false)
end

return E
