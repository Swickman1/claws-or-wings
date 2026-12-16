--[[
	Mover - springs instead of tweens (the approved Deadly Hide and Seek method: every moving UI piece is a spring,
	interruptible, never snaps). A mover owns ONE UIScale on its gui and springs X, Y (offset px from the resting
	Position), Rot (degrees) and Scale. Feel numbers (Freq, Damp) come from the caller's config.
	  local m = Mover.new(gui, freq, damp)
	  m:Set({ Y = 60, Scale = 0.6 })      jump there now
	  m:To({ Y = 0, Scale = 1 }, delay?)  spring there (after delay seconds)
	  m:Kick({ Scale = 3 })               a knock: adds speed, the spring brings it home
	  Mover.Values(gui, { Fill = 0 }, draw, freq, damp)   springs ANY numbers; draw(now) paints them
	Client only (runs on the Scheduler's render tier).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)

local Mover = {}
Mover.__index = Mover

local MAX_DT = 1 / 20 -- a hitch never blows the spring up
local SUBSTEP = 1 / 240
local REST = { Scale = 0.0008, Other = 0.05 } -- closer than this (and slow) = arrived

local live: { [any]: boolean } = {}

local function step(x: number, v: number, goal: number, freq: number, damp: number, dt: number): (number, number)
	local w = freq * 2 * math.pi
	local steps = math.ceil(dt / SUBSTEP)
	local h = dt / steps
	for _ = 1, steps do
		v += (w * w * (goal - x) - 2 * damp * w * v) * h
		x += v * h
	end
	return x, v
end

function Mover.new(gui: GuiObject, freq: number, damp: number)
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	local self = setmetatable({}, Mover)
	self.Gui, self.Scale, self.Base, self.BaseRot = gui, scale, gui.Position, gui.Rotation
	self.Freq, self.Damp = freq, damp
	self.Now = { X = 0, Y = 0, Rot = 0, Scale = 1 }
	self.Goal = { X = 0, Y = 0, Rot = 0, Scale = 1 }
	self.Vel = { X = 0, Y = 0, Rot = 0, Scale = 0 }
	return self
end

function Mover.Values(gui: GuiObject, values: { [string]: number }, draw: ({ [string]: number }) -> (), freq: number, damp: number)
	local self = setmetatable({}, Mover)
	self.Gui, self.Freq, self.Damp, self.Paint = gui, freq, damp, draw
	self.Now, self.Goal, self.Vel = table.clone(values), table.clone(values), {}
	for key in values do
		self.Vel[key] = 0
	end
	draw(self.Now)
	return self
end

function Mover:Draw()
	if self.Paint then
		self.Paint(self.Now)
		return
	end
	local n = self.Now
	self.Gui.Position = self.Base + UDim2.fromOffset(n.X, n.Y)
	self.Gui.Rotation = self.BaseRot + n.Rot
	self.Scale.Scale = math.max(n.Scale, 0)
end

-- the resting Position changed (a re-layout): keep springing around the new one
function Mover:Rebase(position: UDim2)
	self.Base = position
	self:Draw()
end

function Mover:Set(props: { [string]: number })
	self.Token = (self.Token or 0) + 1 -- a delayed To from before this Set gives up
	for key, value in props do
		self.Now[key], self.Goal[key], self.Vel[key] = value, value, 0
	end
	self:Draw()
	return self
end

function Mover:To(props: { [string]: number }, delay: number?)
	if delay and delay > 0 then
		local token = self.Token
		task.delay(delay, function()
			if self.Token == token then
				self:To(props)
			end
		end)
		return self
	end
	for key, value in props do
		self.Goal[key] = value
	end
	live[self] = true
	return self
end

function Mover:Kick(props: { [string]: number })
	for key, value in props do
		self.Vel[key] += value
	end
	live[self] = true
	return self
end

Scheduler.Bind("Mover", "Frame", function(dt: number)
	dt = math.min(dt, MAX_DT)
	for mover in live do
		if not mover.Gui:IsDescendantOf(game) then
			live[mover] = nil
			continue
		end
		local still = true
		for key, goal in mover.Goal do
			local x, v = step(mover.Now[key], mover.Vel[key], goal, mover.Freq, mover.Damp, dt)
			local tiny = if key == "Scale" then REST.Scale else REST.Other
			if math.abs(goal - x) < tiny and math.abs(v) < tiny * 12 then
				x, v = goal, 0
			else
				still = false
			end
			mover.Now[key], mover.Vel[key] = x, v
		end
		mover:Draw()
		if still then
			live[mover] = nil
		end
	end
end)

return Mover
