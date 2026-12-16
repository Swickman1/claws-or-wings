--[[
	Flight - the flying animals' part of the Look (mixed into Look like Evolve): the stamina pill over the XP strip and
	the touch Up / Down pad. The host feeds it FlightController.State every frame; it redraws only what changed.
	  look:Stamina(bird, flying, stamina)   the pill: shown while you are a bird, the bar, the relaunch tick, the number,
	                                        Ember with a falling arrow at FlightConfig.Low or less, Berry and a shake at 0
	  look:BuildPad(gui)                    builds the pad into the host's safe-area ScreenGui; returns Up, Down buttons
	  look:ShowPad(bird)                    the pad shows for a bird on touch while nothing owns the screen
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.InterfaceConfig)
local FlightConfig = require(ReplicatedStorage.Shared.Config.FlightConfig)
local LookConfig = require(ReplicatedStorage.Shared.Config.LookConfig)
local Kit = require(script.Parent.Kit)
local Styles = require(script.Parent.HudStyles)

local V, px = Vector2.new, Kit.Px
local C, S = LookConfig.Color, LookConfig.Shape
local F = Config.Flight

local Flight = {}

-- the mood of the pill: "Full" (Sky), "Low" (Ember + falling arrow), "Empty" (Berry)
local function mood(stamina: number): string
	return if stamina <= 0 then "Empty" elseif stamina <= FlightConfig.Low then "Low" else "Full"
end

function Flight:BuildStamina()
	local kit, P = self.Kit, F.Pill
	local above = Config.Hud.Edge + Config.Hud.H + P.Above
	local pill = Styles.Panel(kit, self.Layer, P.W, P.H, 0, S.Drop.Pill, { pos = UDim2.new(0.5, 0, 1, -above), anchor = V(0.5, 1), z = 5, name = "Stamina" })
	local group = Instance.new("CanvasGroup") -- the whole pill fades as one piece
	group.Name, group.BackgroundTransparency, group.Size = "Fade", 1, UDim2.new(1, 0, 1, S.Drop.Pill)
	for _, child in pill:GetChildren() do
		child.Parent = group
	end
	group.Parent = pill

	local mid = P.H / 2
	self.Feather = kit:Img(group, "feather", F.Icon.Size, F.Icon.Size, { pos = px(F.Icon.X, mid), anchor = V(0.5, 0.5), color = C.Sky, rot = -20, z = 6, name = "Feather" })
	local A = F.Arrow
	self.Falling = Styles.Falling(kit, group, A.Size, px(F.Icon.X, mid - A.Bob / 2), C.Ember, A.Bob, A.Seconds, 6)
	self.Falling.Visible = false

	local B = F.Bar
	local fill, paint = Styles.Bar(kit, group, B.W, B.H, px(B.X, mid - B.H / 2), C.Sky, C.Moon)
	self.Paint = paint
	self.StaminaFill = kit:Springs(fill, { Share = 1 }, function(now)
		fill.Size = UDim2.fromScale(math.clamp(now.Share, 0, 1), 1)
	end, B.Freq, B.Damp)
	-- the relaunch tick: below it a landed bird cannot take off again
	local M = F.Mark
	kit:Fill(group, M.W + 2, B.H + M.Over + 2, C.Deep, { pos = px(B.X + B.W * FlightConfig.LaunchMin / FlightConfig.Max, mid), anchor = V(0.5, 0.5), corner = 0, tr = S.DropTr, z = 7, name = "RelaunchShade" })
	kit:Fill(group, M.W, B.H + M.Over, C.Paper, { pos = px(B.X + B.W * FlightConfig.LaunchMin / FlightConfig.Max, mid), anchor = V(0.5, 0.5), corner = 0, z = 8, name = "Relaunch" })

	local N = F.Num
	self.StaminaNum = kit:Text(group, "100%", "Display", self:Small(N.Size), C.Paper, N.W, P.H, { pos = px(P.W - N.Right, 0), anchor = V(1, 0), align = "Right", z = 6, name = "Percent" })

	self.Pill, self.PillFade = pill, group
	self.PillMover = kit:Mover(pill, P.Freq, P.Damp)
	self.PillMover:Set({ Y = P.Hide })
	group.GroupTransparency = 1
	self.PillShown, self.PillMood, self.PillNum = false, "Full", 100
end

function Flight:Stamina(bird: boolean, _flying: boolean, stamina: number)
	if not self.Pill then
		self:BuildStamina()
	end
	local P = F.Pill
	local show = bird and not self.Stowed
	if show ~= self.PillShown then
		self.PillShown = show
		self.PillMover:To({ Y = if show then 0 else P.Hide })
		Kit.Tween(self.PillFade, 0.2, { GroupTransparency = if show then 0 else 1 })
	end
	if not bird then
		return
	end
	self.StaminaFill:To({ Share = stamina / FlightConfig.Max })
	local num = math.floor(stamina + 0.5)
	if num ~= self.PillNum then
		self.PillNum = num
		self.StaminaNum.Text = `{num}%`
	end
	local now = mood(stamina)
	if now == self.PillMood then
		return
	end
	self.PillMood = now
	local low = now ~= "Full"
	self.Feather.Visible, self.Falling.Visible = not low, low
	local color = if now == "Empty" then C.Berry elseif low then C.Ember else C.Sky
	self.Paint(color, if low then color:Lerp(C.Moon, 0.5) else C.Moon)
	for _, bar in self.Falling:GetChildren() do
		bar.BackgroundColor3 = color
	end
	self.StaminaNum.TextColor3 = if low then color else C.Paper
	if now == "Empty" then
		self.PillMover:Kick(F.Empty.Kick)
	end
end

-- Roblox's jump button rule: a screen whose short side is SmallAt or less gets the small button
local function padLayout(up: GuiObject, down: GuiObject, gui: ScreenGui)
	local short = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
	local D = if short <= F.Pad.SmallAt then F.Pad.Small else F.Pad.Large
	up.Size, down.Size = UDim2.fromOffset(D.Size, D.Size), UDim2.fromOffset(D.Size, D.Size)
	up.Position = UDim2.new(1, -D.Right, 1, -(D.Bottom + D.Size + D.Gap))
	down.Position = UDim2.new(1, -D.Right, 1, -D.Bottom)
end

function Flight:BuildPad(gui: ScreenGui): (ImageButton, ImageButton)
	local frame = Instance.new("Frame")
	frame.Name, frame.BackgroundTransparency, frame.Size, frame.Visible = "Pad", 1, UDim2.fromScale(1, 1), false
	frame.Parent = gui
	self.PadFrame = frame
	local up = Styles.PadButton(frame, false, "Up")
	local down = Styles.PadButton(frame, true, "Down")
	padLayout(up, down, gui)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		padLayout(up, down, gui)
	end)
	return up, down
end

function Flight:ShowPad(bird: boolean)
	self.PadFrame.Visible = bird and Kit.Touch() and not self.Stowed
end

return Flight
