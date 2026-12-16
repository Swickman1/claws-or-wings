--[[
	XpBarView - the XP bar at the bottom centre: the animal you are (picture, name, tier) and the bar that fills
	toward the next evolve. Look only (XpBarController feeds it). Pack clones, springs (Mover), numbers in XpBarConfig.
	  local view = XpBarView.new({ Sound = function(name, pitch?) end })
	  view:SetAnimal(animal, first)     picture, name, tier, role colour; pops unless first
	  view:SetXp(xp, goal, gained)      fill + "12 / 30"; gained > 0 floats "+N XP" and knocks the bar
	  view:SetHidden(hidden)            slides away / back (the evolve screen is up)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.XpBarConfig)
local EvolveConfig = require(ReplicatedStorage.Shared.Config.EvolveConfig)
local UiPackConfig = require(ReplicatedStorage.Shared.Config.UiPackConfig)
local Mover = require(ReplicatedStorage.Shared.Modules.Mover)
local UiPack = require(ReplicatedStorage.Shared.Modules.UiPack)

local G, M, F = Config.Group, Config.Motion, Config.Float
local CENTRE = Vector2.new(0.5, 0.5)

local XpBarView = {}
XpBarView.__index = XpBarView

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

local function label(parent: Instance, box, text: string, gradient: string?, align: Enum.TextXAlignment?, z: number): TextLabel
	local l = UiPack.Get("StatText")
	l.AnchorPoint, l.Position, l.Size, l.ZIndex = CENTRE, UDim2.fromScale(box.x, box.y), UDim2.fromScale(box.w, box.h), z
	l.Parent = parent
	UiPack.Text(l, text)
	UiPack.TextGradient(l, gradient)
	UiPack.Align(l, align or Enum.TextXAlignment.Center)
	return l
end

-- every layer of a pack 3D label (two texts, two strokes) fades together
local function fade(l: TextLabel, seconds: number, delay: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delay)
	for _, item in { l, l.Color } do
		TweenService:Create(item, info, { TextTransparency = 1 }):Play()
		TweenService:Create(item.Outer, info, { Transparency = 1 }):Play()
	end
end

function XpBarView.new(actions)
	local self = setmetatable({}, XpBarView)
	self.Actions = actions

	local group = make("Frame", { Name = "XpBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = G.Position,
		Visible = false, Parent = UiPack.Hud() })
	self.Group = group

	local B = Config.Bar
	self.Bar = UiPack.Bar({ AnchorPoint = CENTRE, Position = UDim2.fromScale(B.Box.x, B.Box.y), Size = UDim2.fromScale(B.Box.w, B.Box.h),
		ZIndex = 2, Parent = group })
	self.Fill = Mover.Values(self.Bar, { Fill = 0 }, function(now)
		UiPack.SetBar(self.Bar, now.Fill)
	end, M.Fill.Freq, M.Fill.Damp)

	self.Amount = label(group, Config.Amount.Box, "", nil, nil, 4)
	self.Name = label(group, Config.Name.Box, "", nil, Enum.TextXAlignment.Left, 4)
	self.Tier = label(group, Config.Tier.Box, "", Config.Tier.Gradient, Enum.TextXAlignment.Right, 4)

	local I = Config.Icon
	self.Icon = make("Frame", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = CENTRE, SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Size = UDim2.fromScale(I.Box.w, I.Box.w), Position = UDim2.fromScale(I.Box.x, I.Box.y), ZIndex = 6, Parent = group })
	local well = make("Frame", { Name = "Well", BackgroundColor3 = UiPackConfig.Ink, BackgroundTransparency = I.Well, Size = UDim2.fromScale(0.86, 0.86),
		AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Parent = self.Icon })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = well })
	self.Ring = make("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Parent = well })
	self.Art = make("ImageLabel", { Name = "Art", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, AnchorPoint = CENTRE,
		Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(I.Art, I.Art), ZIndex = 2, Parent = self.Icon })
	self.IconMover = Mover.new(self.Icon, M.Icon.Freq, M.Icon.Damp)

	self:Layout()
	self.Mover = Mover.new(group, M.Group.Freq, M.Group.Damp)
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:Layout()
	end)
	return self
end

-- Height is a share of the screen height (bigger on touch), the width follows, capped at MaxWidth of the screen
function XpBarView:Layout()
	local view = Workspace.CurrentCamera.ViewportSize
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local height = view.Y * (if isTouch then G.TouchHeight else G.Height)
	local width = math.min(height * G.Aspect, view.X * G.MaxWidth)
	height = width / G.Aspect
	self.Group.Size = UDim2.fromOffset(width, height)
	self.Ring.Thickness = math.max(2, height * Config.Icon.Box.w * Config.Icon.Stroke)
	self.Height = height
end

function XpBarView:SetAnimal(animal, first: boolean)
	local role = EvolveConfig.Roles[animal.role]
	UiPack.Text(self.Name, string.upper(animal.name))
	UiPack.Text(self.Tier, string.format(Config.Tier.Text, animal.tier))
	self.Art.Image = animal.art
	self.Ring.Color = role.Flash
	if first then
		self.Group.Visible = true
		self.Mover:Set({ Y = M.Enter.Y }):To({ Y = 0 })
	else
		self.IconMover:Set({ Scale = M.IconSwap.From }):To({ Scale = 1 })
		self.Mover:Kick(M.EvolveKick)
	end
end

function XpBarView:SetXp(xp: number, goal: number, gained: number)
	local B = Config.Bar
	local full = goal > 0 and xp >= goal
	local share = if goal > 0 then xp / goal else 1
	self.Fill:To({ Fill = share })
	UiPack.Text(self.Amount, if goal <= 0 then "MAX" elseif full then Config.Full.Text else string.format("%d / %d", xp, goal))
	self.Bar.Progress.UIGradient.Color = if full then ColorSequence.new(B.FullTop, B.FullBottom) else ColorSequence.new(B.Top, B.Bottom)
	if gained > 0 then
		self.Mover:Kick({ Scale = M.GainKick })
		self.IconMover:Kick(M.IconKick)
		self.Actions.Sound(Config.Sounds.Gain, Config.Sounds.PitchFrom + (Config.Sounds.PitchTo - Config.Sounds.PitchFrom) * math.clamp(share, 0, 1))
		self:Float(gained)
	end
	if full ~= self.Full then
		self.Full = full
		if full then
			self.Actions.Sound(Config.Sounds.Full)
			self:Pulse()
		end
	end
end

function XpBarView:Float(gained: number)
	local l = label(self.Group, F.Box, string.format(F.Text, gained), F.Gradient, nil, 8)
	local rise = TweenInfo.new(F.Time + F.Hold, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(l, rise, { Position = UDim2.fromScale(F.Box.x, F.Box.y - F.Rise) }):Play()
	fade(l, F.Time, F.Hold)
	task.delay(F.Time + F.Hold, function()
		l:Destroy()
	end)
end

-- while the bar is full it beats, until the evolve empties it
function XpBarView:Pulse()
	task.spawn(function()
		while self.Full do
			self.Mover:Kick({ Scale = (Config.Full.Pulse - 1) * 40 })
			task.wait(Config.Full.Period)
		end
	end)
end

function XpBarView:SetHidden(hidden: boolean)
	self.Mover:To({ Y = if hidden then self.Height * 3 else 0 })
end

return XpBarView
