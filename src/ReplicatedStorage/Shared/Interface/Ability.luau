--[[
	Ability - the animal's ability button, part of the Look (mixed in like Flight). The host feeds it
	AbilityController.State every frame; it lives in the pad's safe-area ScreenGui in real px.
	  look:BuildAbility(gui)    builds the round button; returns the GuiButton the host binds to the Ability action
	  look:Ability(state)       shown while the animal has one and nothing owns the screen; the Night disc fills back
	                            up from the bottom during the cooldown with the seconds in the middle, Sun when ready
	  look:AbilityPop()         the press squash
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Kit = require(script.Parent.Kit)

local V = Vector2.new
local C = LookConfig.Color
local A = Config.Ability

local Ability = {}

local function layout(self)
	local gui: ScreenGui = self.AbilityGui
	local D
	if Kit.Touch() then
		local short = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
		D = if short <= Config.Flight.Pad.SmallAt then A.Small else A.Large
	else
		D = A.Desktop
	end
	local holder: Frame = self.AbilityHolder
	holder.Size = UDim2.fromOffset(D.Size, D.Size)
	holder.Position = UDim2.new(1, -D.Right, 1, -D.Bottom)
	self.AbilityKey.Visible = not Kit.Touch()
end

function Ability:BuildAbility(gui: ScreenGui): TextButton
	local kit = self.Kit
	self.AbilityGui = gui
	local holder = kit:Box(gui, 0, 0, { anchor = V(0.5, 0.5), name = "Ability" })
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	self.AbilityScale = scale

	-- the disc: a Deep shadow ring, the Night face, and the Sun face that rises from the bottom as the cooldown runs
	local face = kit:Fill(holder, 0, 0, C.Night, { size = UDim2.fromScale(1, 1), corner = 0, z = 2, name = "Face", clip = true })
	local ring = Instance.new("UIStroke")
	ring.Color, ring.Thickness = C.Deep, 4
	ring.Parent = face
	local charge = kit:Fill(face, 0, 0, C.Sun, { size = UDim2.fromScale(1, 1), pos = UDim2.fromScale(0, 1), anchor = V(0, 1), z = 3, name = "Charge" })
	self.AbilityCharge = charge
	local icon = kit:Img(holder, "paw", 0, 0, { size = UDim2.fromScale(A.Icon, A.Icon), pos = UDim2.fromScale(0.5, 0.5), anchor = V(0.5, 0.5), color = C.Bark, z = 4, name = "Icon" })
	self.AbilityIcon = icon
	local num = kit:Text(holder, "", "Display", 30, C.Paper, 0, 0, { pos = UDim2.fromScale(0.5, 0.5), anchor = V(0.5, 0.5), align = "Center", z = 5, name = "Left", stroke = C.Deep, strokeW = 3 })
	num.Size = UDim2.fromScale(A.Num * 2, A.Num * 2)
	num.TextScaled = true
	self.AbilityNum = num
	local name = kit:Text(holder, "", "Display", A.Name.Size, C.Paper, 160, A.Name.H, { pos = UDim2.new(0.5, 0, 1, A.Name.Gap), anchor = V(0.5, 0), align = "Center", z = 5, name = "Name", stroke = C.Deep, strokeW = 2 })
	self.AbilityName = name
	local chip = kit:Fill(holder, A.Key.W, A.Key.H, C.Paper, { pos = UDim2.new(1, 2, 0, -2), anchor = V(1, 0), corner = 6, z = 6, name = "Key" })
	kit:Text(chip, "Q", "Display", A.Key.Size, C.Bark, A.Key.W, A.Key.H, { align = "Center", z = 7 })
	self.AbilityKey = chip

	local button = Instance.new("TextButton")
	button.Name, button.Text, button.BackgroundTransparency, button.Size, button.ZIndex = "Press", "", 1, UDim2.fromScale(1, 1), 10
	button.AutoButtonColor = false
	button.Parent = holder

	self.AbilityHolder = holder
	self.AbilityShown, self.AbilityReady, self.AbilityIconName = false, nil, nil
	layout(self)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layout(self)
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		layout(self)
	end)
	return button
end

function Ability:Ability(state)
	local show = state.Has and not self.Stowed
	if show ~= self.AbilityShown then
		self.AbilityShown = show
		self.AbilityHolder.Visible = show
	end
	if not show then
		return
	end
	if state.Icon ~= self.AbilityIconName then
		self.AbilityIconName = state.Icon
		local art = self.Kit.Art[state.Icon]
		self.AbilityIcon.Image = if art then art[1] else ""
	end
	if self.AbilityName.Text ~= state.Name then
		self.AbilityName.Text = state.Name
	end
	self.AbilityCharge.Size = UDim2.fromScale(1, state.Share)
	local ready = state.Left <= 0
	self.AbilityNum.Text = if ready then "" else tostring(math.ceil(state.Left))
	if ready ~= self.AbilityReady then
		self.AbilityReady = ready
		self.AbilityIcon.ImageColor3 = if ready then C.Bark else C.Paper
		self.AbilityIcon.ImageTransparency = if ready then 0 else 0.55
		if ready then
			self:AbilityPop()
			self:Play("Hover")
		end
	end
end

function Ability:AbilityPop()
	self.AbilityScale.Scale = A.Pop.From
	Kit.Tween(self.AbilityScale, A.Pop.Time, { Scale = 1 }, "Back")
end

return Ability
