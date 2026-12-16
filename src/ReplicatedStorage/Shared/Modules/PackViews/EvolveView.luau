--[[
	EvolveView - the evolve choice screen: a dim, the title, the timer and one card per animal offered. Look only,
	no game logic (EvolveController feeds it), so a preview can drive it with fake data. Every piece is a GameUI pack
	clone; every move is a spring (Mover); every number is in EvolveConfig.
	  local view = EvolveView.new({ Pick = function(id) end, Sound = function(name, pitch?) end })
	  view:Show(options, current)   options = { AnimalConfig animal }, current = the animal the player is now
	  view:SetTime(seconds, share)  the timer bar + its number (kicks each second when low)
	  view:Pick(id)                 the picked card pops, the others fall away, then the screen closes
	  view:Close()                  closes at once (no pick shown)
	  view.Open                     true while the cards are up
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.EvolveConfig)
local UiPackConfig = require(ReplicatedStorage.Shared.Config.UiPackConfig)
local Mover = require(ReplicatedStorage.Shared.Modules.Mover)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)
local UiPack = require(ReplicatedStorage.Shared.Modules.UiPack)

local S, C, M = Config.Screen, Config.Card, Config.Motion
local CENTRE = Vector2.new(0.5, 0.5)
local BLACK = Color3.new(0, 0, 0)

local EvolveView = {}
EvolveView.__index = EvolveView

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function screenHeight(): number
	return Workspace.CurrentCamera.ViewportSize.Y
end

local function make(className: string, props)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	instance.Parent = props.Parent
	return instance
end

-- a pack 3D label in a centre-anchored box
local function label(parent: Instance, box, text: string, gradient: string?, align: Enum.TextXAlignment?, z: number): TextLabel
	local l = UiPack.Get("StatText")
	l.AnchorPoint, l.Position, l.Size, l.ZIndex = CENTRE, UDim2.fromScale(box.x, box.y), UDim2.fromScale(box.w, box.h), z
	l.Parent = parent
	UiPack.Text(l, text)
	UiPack.TextGradient(l, gradient)
	UiPack.Align(l, align or Enum.TextXAlignment.Center)
	return l
end

local function fillColor(bar: Frame, top: Color3, bottom: Color3)
	bar.Progress.UIGradient.Color = ColorSequence.new(top, bottom)
end

---------------------------------------------------------------------------------------------------- a card
local Card = {}
Card.__index = Card

function Card.new(view, animal, current, index: number, count: number, total: number)
	local self = setmetatable({}, Card)
	local role = Config.Roles[animal.role]
	self.Animal, self.Role, self.Index = animal, role, index

	local holder = make("Frame", { Name = animal.id, BackgroundTransparency = 1, AnchorPoint = CENTRE,
		Size = UDim2.fromScale(C.Aspect / total, 1),
		Position = UDim2.fromScale(((index - 1) * (C.Aspect + S.Row.Gap) + C.Aspect / 2) / total, 0.5),
		ZIndex = 10 + index, Parent = view.Row })
	self.Holder = holder

	local body = make("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = holder })
	make("UICorner", { CornerRadius = UDim.new(C.Corner, 0), Parent = body })
	UiPack.Skin(body, role.Palette)

	local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 3, Parent = body })
	make("UICorner", { CornerRadius = UDim.new(C.Corner, 0), Parent = shade })
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(C.Shade.From, 1), NumberSequenceKeypoint.new(1, C.Shade.Dark) }), Parent = shade })

	local clip = make("Frame", { Name = "RayClip", BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = CENTRE,
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.97, 0.98), ZIndex = 4, Parent = body })
	self.Rays = make("ImageLabel", { Name = "Rays", Image = UiPackConfig.Icons.Rays, BackgroundTransparency = 1, AnchorPoint = CENTRE,
		ImageTransparency = C.Rays.Transparency, SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Size = UDim2.fromScale(C.Rays.Box.w, C.Rays.Box.w), Position = UDim2.fromScale(C.Rays.Box.x, C.Rays.Box.y), ZIndex = 1, Parent = clip })

	-- art: bigger than the card, breaking its top edge. Bob moves the holder; the spring moves the picture inside.
	self.ArtBob = make("Frame", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = CENTRE, SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Size = UDim2.fromScale(C.Art.Box.w, C.Art.Box.w), Position = UDim2.fromScale(C.Art.Box.x, C.Art.Box.y), ZIndex = 10, Parent = holder })
	local art = make("ImageLabel", { Name = "Image", Image = animal.art, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = self.ArtBob })
	self.ArtMover = Mover.new(art, M.Art.Freq, M.Art.Damp)

	local tag = UiPack.Pill("Dark", role.Tag, nil, { Name = "Tag", AnchorPoint = CENTRE, Position = UDim2.fromScale(C.Tag.Box.x, C.Tag.Box.y),
		Size = UDim2.fromScale(C.Tag.Box.w, C.Tag.Box.h), Rotation = C.Tag.Rot, ZIndex = 20, Parent = holder })
	tag.Active = false

	label(holder, C.Name.Box, string.upper(animal.name), nil, nil, 12)

	local well = UiPack.Get("Cell")
	well.Icon:Destroy()
	well.Effect:Destroy()
	well:FindFirstChild("Name"):Destroy()
	well.Name = "Stats"
	well.AnchorPoint, well.Position, well.Size = CENTRE, UDim2.fromScale(C.Well.Box.x, C.Well.Box.y), UDim2.fromScale(C.Well.Box.w, C.Well.Box.h)
	well.BackgroundTransparency, well.ZIndex = C.Well.Transparency, 12
	well.Parent = holder

	self.Fills = {}
	local R = C.Row
	for i, key in AnimalConfig.STATS do
		local stat = Config.Stats[key]
		local y = R.Top + (i - 1) * (R.Height + R.Gap) + R.Height / 2
		label(well, { x = R.Label.x + R.Label.w / 2, y = y, w = R.Label.w, h = R.Height }, stat.Label, nil, Enum.TextXAlignment.Left, 2)
		local bar = UiPack.Bar({ AnchorPoint = CENTRE, Position = UDim2.fromScale(R.Bar.x + R.Bar.w / 2, y),
			Size = UDim2.fromScale(R.Bar.w, R.Height * R.Bar.h), ZIndex = 2, Parent = well })
		fillColor(bar, stat.Top, stat.Bottom)
		local value, was = animal[key], current[key]
		local gradient = if value > was then Config.Better elseif value < was then Config.Worse else nil
		label(well, { x = R.Value.x + R.Value.w / 2, y = y, w = R.Value.w, h = R.Height }, tostring(value), gradient, nil, 2)
		local fill = Mover.Values(bar, { Fill = 0 }, function(now)
			UiPack.SetBar(bar, now.Fill)
		end, M.Card.Freq, 1)
		table.insert(self.Fills, { Mover = fill, Share = value / view.StatMax[key] })
	end

	label(holder, C.Ability.Box, animal.ability, C.Ability.Gradient, nil, 12)
	label(holder, C.Eats.Box, C.Eats.Prefix .. animal.eats, nil, nil, 12)

	self.Flash = make("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = role.Flash, BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 40, Parent = holder })
	make("UICorner", { CornerRadius = UDim.new(C.Corner, 0), Parent = self.Flash })

	self.Mover = Mover.new(holder, M.Card.Freq, M.Card.Damp)
	self.Phase = index / count -- the bob and ray spin are out of step card to card

	local hit = make("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = holder })
	hit:SetAttribute("Feel", true) -- SoundController's button audit leaves it alone: this view gives it its own feel
	local over, down = false, false
	local function settle()
		if view.Locked then
			return
		end
		local h = screenHeight()
		if down then
			self.Mover:To({ Scale = M.Press.Scale, Y = 0 })
		elseif over then
			self.Mover:To({ Scale = M.Hover.Scale, Y = M.Hover.Lift * h })
		else
			self.Mover:To({ Scale = 1, Y = 0 })
		end
		self.ArtMover:To({ Scale = if over then C.Art.Hover else 1, Rot = if over then C.Art.HoverRot else 0 })
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			over = true
			if not view.Locked then
				view.Actions.Sound(Config.Sounds.Hover)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			down = true
		end
		settle()
	end)
	hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			over, down = false, false
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			down = false
		end
		settle()
	end)
	hit.Activated:Connect(function()
		if not view.Locked then
			view.Actions.Pick(animal.id)
		end
	end)
	return self
end

function Card:Deal(delay: number)
	local h = screenHeight()
	local D = M.Deal
	local side = if self.Index % 2 == 0 then 1 else -1
	self.Mover:Set({ Y = D.From.Y * h, Scale = D.From.Scale, Rot = D.From.Rot * side }):To({ Y = 0, Scale = 1, Rot = 0 }, delay)
	self.ArtMover:Set({ Scale = M.ArtPop.From }):To({ Scale = 1 }, delay + M.ArtPop.Delay)
	for i, fill in self.Fills do
		fill.Mover:Set({ Fill = 0 }):To({ Fill = fill.Share }, delay + M.BarFill.Delay + (i - 1) * M.BarFill.Gap)
	end
end

------------------------------------------------------------------------------------------------ the screen
function EvolveView.new(actions)
	local self = setmetatable({}, EvolveView)
	self.Actions, self.Open, self.Locked, self.Cards = actions, false, false, {}

	self.Gui = UiPack.Screen("Evolve", S.Order)
	self.Gui.Enabled = false
	self.Dim = make("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = self.Gui })

	self.Title = label(self.Gui, S.Title.Box, S.Title.Text, S.Title.Gradient, nil, 5)
	self.TitleMover = Mover.new(self.Title, M.Title.Freq, M.Title.Damp)

	local T = S.Timer
	self.Timer = UiPack.Bar({ Name = "Timer", AnchorPoint = CENTRE, Position = UDim2.fromScale(T.Box.x, T.Box.y),
		Size = UDim2.fromScale(T.Box.w, T.Box.h), ZIndex = 5, Parent = self.Gui })
	self.Seconds = label(self.Gui, T.Seconds, "", nil, nil, 5)
	self.SecondsMover = Mover.new(self.Seconds, M.Title.Freq, M.Title.Damp)

	self.Row = make("Frame", { Name = "Cards", BackgroundTransparency = 1, AnchorPoint = CENTRE, ZIndex = 4, Parent = self.Gui })
	self.RowAspect = make("UIAspectRatioConstraint", { Parent = self.Row })
	return self
end

function EvolveView:Clear()
	for _, card in self.Cards do
		card.Holder:Destroy()
	end
	table.clear(self.Cards)
	if self.Job then
		self.Job:Stop()
		self.Job = nil
	end
end

function EvolveView:Show(options, current)
	self:Clear()
	self.Token = (self.Token or 0) + 1
	self.Open, self.Locked, self.LastSecond = true, false, nil

	-- a stat bar is full at the best value on the table (the offers and the animal you are), so a tier never reads weak
	self.StatMax = {}
	for _, key in AnimalConfig.STATS do
		local best = current[key]
		for _, animal in options do
			best = math.max(best, animal[key])
		end
		self.StatMax[key] = best
	end

	local R = S.Row
	local isTouch = touch()
	local total = #options * C.Aspect + (#options - 1) * R.Gap
	self.Row.Size = UDim2.fromScale(R.MaxWidth, if isTouch then R.TouchHeight else R.Height)
	self.Row.Position = UDim2.fromScale(0.5, if isTouch then R.TouchY else R.Y)
	self.RowAspect.AspectRatio = total
	local T = S.Timer
	for gui, box in { [self.Title] = if isTouch then S.Title.TouchBox else S.Title.Box, [self.Timer] = if isTouch then T.TouchBox else T.Box,
		[self.Seconds] = if isTouch then T.TouchSeconds else T.Seconds } do
		gui.Position, gui.Size = UDim2.fromScale(box.x, box.y), UDim2.fromScale(box.w, box.h)
	end
	self.TitleMover:Rebase(self.Title.Position)
	self.SecondsMover:Rebase(self.Seconds.Position)

	for i, animal in options do
		table.insert(self.Cards, Card.new(self, animal, current, i, #options, total))
	end

	self.Gui.Enabled = true
	TweenService:Create(self.Dim, TweenInfo.new(S.DimTime), { BackgroundTransparency = S.Dim }):Play()
	local h = screenHeight()
	self.TitleMover:Set({ Y = M.TitleDrop.Y * h, Scale = M.TitleDrop.Scale }):To({ Y = 0, Scale = 1 })
	self.Timer.Visible, self.Seconds.Visible = true, true
	self.Actions.Sound(Config.Sounds.Open)
	for i, card in self.Cards do
		local delay = M.Deal.First + (i - 1) * M.Deal.Gap
		card:Deal(delay)
		task.delay(delay, function()
			if self.Open then
				self.Actions.Sound(Config.Sounds.Deal, Config.Sounds.DealPitch[i])
			end
		end)
	end

	local clock = 0
	self.Job = Scheduler.Bind("EvolveView", "Frame", function(dt: number)
		clock += dt
		for _, card in self.Cards do
			card.Rays.Rotation = (clock * C.Rays.Speed + card.Phase * 360) % 360
			local bob = math.sin((clock / C.Art.BobPeriod + card.Phase) * 2 * math.pi) * C.Art.Bob
			card.ArtBob.Position = UDim2.fromScale(C.Art.Box.x, C.Art.Box.y + bob)
		end
	end)
end

function EvolveView:SetTime(seconds: number, share: number)
	local T = S.Timer
	UiPack.SetBar(self.Timer, share)
	local whole = math.max(math.ceil(seconds), 0)
	if whole == self.LastSecond then
		return
	end
	self.LastSecond = whole
	UiPack.Text(self.Seconds, tostring(whole))
	local low = whole <= T.LowSeconds
	fillColor(self.Timer, if low then T.LowTop else T.Top, if low then T.LowBottom else T.Bottom)
	UiPack.TextGradient(self.Seconds, if low then Config.Worse else nil)
	if low and not self.Locked then
		self.SecondsMover:Kick({ Scale = M.TimerKick })
		self.Actions.Sound(Config.Sounds.Tick)
	end
end

function EvolveView:Finish(token: number)
	if self.Token ~= token then
		return
	end
	TweenService:Create(self.Dim, TweenInfo.new(M.Close.Time), { BackgroundTransparency = 1 }):Play()
	for _, card in self.Cards do
		card.Mover:To({ Scale = M.Close.Scale })
	end
	self.TitleMover:To({ Scale = 0 })
	task.delay(M.Close.Time, function()
		if self.Token == token then
			self.Open = false
			self.Gui.Enabled = false
			self:Clear()
		end
	end)
end

function EvolveView:Pick(id: string)
	if self.Locked then
		return
	end
	self.Locked = true
	local token = self.Token
	local h = screenHeight()
	self.Timer.Visible, self.Seconds.Visible = false, false
	for _, card in self.Cards do
		if card.Animal.id == id then
			card.Holder.ZIndex = 30
			card.Mover:To({ Scale = M.Pick.Scale, Y = M.Pick.Lift * h, Rot = 0 }):Kick({ Scale = M.Pick.Kick })
			card.ArtMover:To({ Scale = C.Art.Hover, Rot = 0 }):Kick({ Rot = 160 })
			card.Flash.BackgroundTransparency = M.Flash.Transparency
			TweenService:Create(card.Flash, TweenInfo.new(M.Flash.Time), { BackgroundTransparency = 1 }):Play()
		else
			local side = if card.Index % 2 == 0 then 1 else -1
			card.Mover:To({ Y = M.Drop.Y * h, Scale = M.Drop.Scale, Rot = M.Drop.Rot * side })
		end
	end
	self.Actions.Sound(Config.Sounds.Pick)
	self.Actions.Sound(Config.Sounds.Sting)
	task.delay(M.Pick.Hold, function()
		self:Finish(token)
	end)
end

function EvolveView:Close()
	self.Locked = true
	self:Finish(self.Token)
end

return EvolveView
