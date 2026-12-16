--[[
	Shop - the coin purse on the HUD and the camp shop it opens, methods mixed into Look. The shop is a plain dim over
	the live game with a row of camp cards, one per ShopConfig item: its picture in a dusk window, name, what it does,
	how much you have of it (a boost's time left, a charm's count) and a Sun price block. Numbers: InterfaceConfig.Shop;
	the look: HudStyles. The host answers:
	  host.Coins()          your coins           host.Have(item)   { Left = seconds } (boost) or { Count = n } (charm)
	  host.Buy(id)          asks the server      host.OpenShop() / host.CloseShop()
	  look:Purse()                     the purse and its Shop button (built once)
	  look:Coins(n)                    the purse (and the open shop's wallet) count to n
	  look:Shop(items)                 opens the shop        look:ShopTick()   the host calls it while the shop is open
	  look:Bought(id, ok, reason)      the server's answer   look:CloseShop()  the shop leaves
]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Kit = require(script.Parent.Kit)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local MID, FULL, CENTRE = V(0.5, 0.5), UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)
local C, S = LookConfig.Color, LookConfig.Shape
local P = Config.Shop

local Shop = {}

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- a coin and a number on a night pill; returns the holder and its number label
local function wallet(kit, parent: Instance, w: number, h: number, o: Kit.Opts): (Frame, TextLabel)
	local W = P.Purse
	local holder = Styles.Panel(kit, parent, w, h, 0, S.Drop.Pill, o)
	Styles.Coin(kit, holder, W.Coin, px(W.CoinX, h / 2), 3)
	local num = kit:Text(holder, "0", "Display", W.Size, C.Paper, w - W.NumX - 14, h, { pos = px(W.NumX, 0), z = 6, fit = true, name = "Coins" })
	return holder, num
end

function Shop:Purse()
	local kit, W = self.Kit, P.Purse
	local holder = kit:Box(self.Layer, W.W + W.Button.Gap + W.Button.W, W.H, { pos = px(W.X, W.Y), z = 5, name = "Purse" })
	local pill, num = wallet(kit, holder, W.W, W.H, { name = "Wallet" })
	local button = kit:Box(holder, W.Button.W, W.H, { pos = px(W.W + W.Button.Gap, 0), name = "Open" })
	local lit = Styles.Button(kit, button, W.Button.W, W.Button.H, px(0, 0), W.Button.Word, W.Button.Size, 1)
	kit:Hit(button, function()
		self.Host.OpenShop()
	end, { onHover = lit })
	self.PurseNum, self.PurseMover = num, kit:Mover(pill)
	self.CoinShown = kit:Springs(num, { N = 0 }, function(now)
		local n = math.round(now.N)
		num.Text = tostring(n)
		if self.Store then
			self.Store.Wallet.Text = tostring(n)
		end
	end, 1 / P.Purse.Count, 1)
	self.CoinCount = 0
end

function Shop:Coins(n: number)
	if n > self.CoinCount then
		self.PurseMover:Kick({ Scale = 2 })
	end
	self.CoinCount = n
	self.CoinShown:To({ N = n })
	if self.Store then
		self:ShopTick()
	end
end

-- one card: the item's window, words, what you have of it and the price block
local function card(self, root: Frame, item, i: number, n: number, scale: number, y: number)
	local kit, K, look = self.Kit, P.Card, P.Items[item.Id]
	local tint = C[look.Tint]
	local tilt = S.Tilt * (if i % 2 == 1 then -1 else 1)
	local slot = kit:Box(root, K.W, K.H, { pos = UDim2.new(0.5, (i - (n + 1) / 2) * (K.W + K.Gap) * scale, 0, y), anchor = MID, z = 3, name = item.Id })
	local fit = Instance.new("UIScale")
	fit.Scale, fit.Parent = scale, slot
	local body = Styles.Panel(kit, slot, K.W, K.H, S.Card, S.Drop.Card, { pos = CENTRE, anchor = MID, name = "Card" })

	local Wn = P.Window
	local _, lantern = Styles.Scene(kit, body, Wn.W, Wn.H, px(Wn.X, Wn.Y), Wn.Scene, 3)
	kit:Img(body, "glow", Wn.Glow, Wn.Glow, { pos = px(K.W / 2, Wn.Y + Wn.H * 0.55), anchor = MID, color = tint, tr = 0.55, z = 4 })
	local icon = kit:Img(body, look.Icon, Wn.Icon, Wn.Icon, { pos = px(K.W / 2, Wn.Y + Wn.H * 0.5), anchor = MID, color = tint:Lerp(C.Paper, 0.25), z = 5, name = "Icon" })
	local iconMover = kit:Mover(icon, 3, 0.5)
	local Kd = P.Kind
	local chip = kit:Fill(body, 0, Kd.H, tint, { pos = px(Kd.X, Kd.Y), corner = 0, z = 6, name = "Kind" })
	chip.AutomaticSize = Enum.AutomaticSize.X
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, Kd.Pad), UDim.new(0, Kd.Pad), chip
	local kind = kit:Text(chip, if item.Kind == "Boost" then string.format(Kd.Boost, item.Seconds // 60) else Kd.Charm, "Display", self:Small(Kd.Size), C.Deep, 0, Kd.H, {})
	kind.AutomaticSize = Enum.AutomaticSize.X

	kit:Text(body, item.Name, "Display", P.Name.Size, C.Paper, P.Name.W, P.Name.High, { pos = px(P.Name.X, P.Name.Y), z = 8, fit = true, name = "Name" })
	local blurb = kit:Text(body, item.Blurb, "Small", self:Small(P.Blurb.Size), C.Paper, P.Blurb.W, P.Blurb.High, { pos = px(P.Blurb.X, P.Blurb.Y), z = 8, tr = P.Blurb.Tr, name = "Blurb" })
	blurb.TextWrapped, blurb.TextYAlignment = true, Enum.TextYAlignment.Top

	local St = P.Status
	local status = kit:Text(body, "", "Display", self:Small(St.Size), C.Paper, P.Blurb.W, St.H, { pos = px(P.Blurb.X, St.Y), z = 8, tr = St.Tr, name = "Status" })
	local fill, pips
	if item.Kind == "Boost" then
		fill = Styles.Meter(kit, body, St.Bar.W, St.Bar.H, px(P.Blurb.X, St.Bar.Y), tint)
	else
		pips = {}
		for k = 1, item.Max do
			local at = px(K.W - P.Blurb.X - (item.Max - k) * (St.Pip.Size + St.Pip.Gap) - St.Pip.Size / 2, St.Y + St.H / 2)
			kit:Fill(body, St.Pip.Size, St.Pip.Size, C.Slate, { pos = at, anchor = MID, corner = 0, z = 8 })
			pips[k] = kit:Fill(body, St.Pip.Size - 6, St.Pip.Size - 6, tint, { pos = at, anchor = MID, corner = 0, z = 9, name = "Pip" })
		end
	end
	local B = P.Button
	local price = Styles.PriceButton(kit, body, K.W - 2 * B.X, B.H, px(B.X, B.Y), B.Coin, self:Small(B.Size), 8)

	local m, button
	m, button = kit:Hit(body, function()
		self:Try(item)
	end, { grow = P.Feel.grow, press = P.Feel.press, lift = P.Feel.lift, onHover = function(on: boolean)
		lantern(on)
		price.Lit(on)
		m:To({ Rot = if on then 0 else tilt })
		iconMover:To({ Scale = if on then 1.12 else 1, Rot = if on then -6 else 0 })
	end })
	local wait = P.Deal.First + i * P.Deal.Gap
	m:Set({ Y = P.Deal.Y, Rot = tilt }):To({ Y = 0, Rot = tilt }, wait)
	iconMover:Set({ Scale = 0.5 }):To({ Scale = 1 }, wait + 0.1)
	return { Item = item, Slot = slot, Mover = m, Icon = iconMover, Button = button, Status = status, Fill = fill, Pips = pips, Price = price, Tint = tint }
end

function Shop:Shop(items)
	local kit = self.Kit
	if self.Store then
		self.Store.Root:Destroy()
	end
	self:Stow(true)
	self.Host.Alone(true)
	local low = self.Host.Height < Config.Height
	local root = kit:Box(self.Layer, 0, 0, { size = FULL, z = 20, name = "Shop" })
	local back = Styles.Dim(kit, root)

	local T, Ph = P.Title, P.Phone
	local head = kit:Box(root, 0, 0, { size = UDim2.new(1, 0, 0, P.Card.Top), z = 6, name = "Head" })
	if low then
		Styles.Title(kit, head, T.Word, Ph.Title.Size, Ph.Title.W, T.H, UDim2.new(0.5, Ph.Title.X, 0, Ph.Title.Y), T.Drop, 1)
	else
		Styles.Title(kit, head, T.Word, T.Size, T.W, T.H, UDim2.new(0.5, 0, 0, T.Y), T.Drop, 1)
	end
	local Wl = P.Wallet
	local _, walletNum = wallet(kit, head, Wl.W, Wl.H, { pos = if low then UDim2.new(0.5, Ph.Wallet.X, 0, Ph.Wallet.Y) else UDim2.new(0.5, 0, 0, Wl.Y), anchor = V(0.5, 0), z = 3, name = "Wallet" })
	walletNum.Text = tostring(self.CoinCount)
	local headMover = kit:Mover(head):Set({ Y = T.Enter }):To({ Y = 0 })

	local X = P.Close
	local close = Styles.CloseButton(kit, root, X.Size, X.Cross, X.Thick, UDim2.new(1, -X.Right, 0, X.Y + X.Size / 2), 8)
	kit:Hit(close, function()
		self.Host.CloseShop()
	end)

	local K, n = P.Card, #items
	local top, foot = if low then Ph.Top else K.Top, if low then Ph.Foot else K.Foot
	local free = self.Host.Height - top - foot
	local scale = math.min(1, (self.Host.Width - 60) / (n * K.W + (n - 1) * K.Gap), free / K.H)
	local y = top + free / 2
	local cards = {}
	for i, item in items do
		cards[item.Id] = card(self, root, item, i, n, scale, y)
	end
	local keys = UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			self.Host.CloseShop()
		end
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cards[items[1].Id].Button
	end
	self.Store = { Root = root, Back = back, Head = headMover, Cards = cards, Wallet = walletNum, Keys = keys }
	self:Play("Open")
	self:ShopTick()
end

-- what each card says now: time left / count, and whether you can buy it
function Shop:ShopTick()
	local store = self.Store
	if not store then
		return
	end
	local St, B = P.Status, P.Button
	for _, c in store.Cards do
		local item, have = c.Item, self.Host.Have(c.Item)
		local full
		if item.Kind == "Boost" then
			local left = have.Left
			c.Status.Text = if left > 0 then string.format(St.On, clock(left)) else St.Off
			c.Status.TextColor3 = if left > 0 then c.Tint:Lerp(C.Paper, 0.35) else C.Paper
			c.Fill.Size = UDim2.fromScale(math.clamp(left / (item.Seconds * item.MaxStack), 0, 1), 1)
			full = left + item.Seconds > item.Seconds * item.MaxStack
		else
			c.Status.Text = string.format(St.Have, have.Count, item.Max)
			for k, pip in c.Pips do
				pip.Visible = k <= have.Count
			end
			full = have.Count >= item.Max
		end
		if os.clock() < (c.Refused or 0) then
			continue -- the refusal ("Need 30 more") stays up for its moment
		elseif full then
			c.Price.Paint("Full", B.Full)
		elseif self.CoinCount < item.Price then
			c.Price.Paint("Poor", tostring(item.Price))
		else
			c.Price.Paint("Buy", tostring(item.Price))
		end
	end
end

-- a press on a card: buy it, or say why not without asking the server
function Shop:Try(item)
	local c = self.Store and self.Store.Cards[item.Id]
	if not c then
		return
	end
	local have = self.Host.Have(item)
	local full = if item.Kind == "Boost" then have.Left + item.Seconds > item.Seconds * item.MaxStack else have.Count >= item.Max
	if full then
		self:Nope(c, P.Button.Full)
	elseif self.CoinCount < item.Price then
		self:Nope(c, string.format(P.Button.Poor, item.Price - self.CoinCount))
	else
		self.Host.Buy(item.Id)
	end
end

function Shop:Nope(c, word: string)
	self:Play("Nope")
	c.Mover:Kick({ X = P.Shake.X })
	c.Price.Paint("Poor", word)
	c.Refused = os.clock() + P.Shake.Hold
end

function Shop:Bought(id: string, ok: boolean, reason: string?)
	local c = self.Store and self.Store.Cards[id]
	if not c then
		return
	end
	if not ok then
		self:Nope(c, if reason == "Max" then P.Button.Full elseif reason == "Coins" then string.format(P.Button.Poor, math.max(0, c.Item.Price - self.CoinCount)) else P.Button.Busy)
		return
	end
	local Bt = P.Bought
	self:Play("Buy")
	c.Icon:Kick(Bt.Kick)
	c.Mover:Kick({ Scale = 1 })
	local at = c.Slot.Position
	self.Kit:Scatter(self.Store.Root, "glow", at, { C.Firefly, c.Tint }, Bt.Flies, 44)
	self:ShopTick()
end

function Shop:CloseShop()
	local store = self.Store
	if not store then
		return
	end
	self.Store = nil
	store.Keys:Disconnect()
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(store.Root) then
		GuiService.SelectedObject = nil
	end
	store.Back.Leave(P.Leave)
	store.Head:To({ Y = P.Title.Enter })
	for _, c in store.Cards do
		c.Button:Destroy()
		Kit.Tween(c.Slot, P.Leave, { Position = c.Slot.Position + px(0, P.Deal.Y) }, "Quart", "In")
	end
	task.delay(P.Leave, function()
		store.Root:Destroy()
	end)
	self:Stow(false)
	self.Host.Alone(false)
end

return Shop
