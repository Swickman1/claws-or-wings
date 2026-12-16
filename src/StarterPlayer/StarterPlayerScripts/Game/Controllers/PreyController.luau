--[[
	PreyController - reading danger and opportunity (PreyConfig.Sense). Every other animal within Sense.Radius gets a
	marker over its head: green = smaller, you can eat it; red = bigger, it can eat you; grey = same tier.
	A red animal within Sense.Hunted that is closing in turns on the HUNTED warning: a pulsing banner plus an
	arrow on the screen edge pointing at it. "PreyWarn" (PreyService) flashes the screen edge red when a bite is
	coming at you (Time seconds to dodge: get out of reach or behind it) and flashes your target's marker when you
	are the one biting. Your own spawn shield shows as a small "PROTECTED" tag under the banner.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.PreyConfig)
local UIConfig = require(ReplicatedStorage.Shared.Config.UIConfig)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)

local PreyController = {}

local S = Config.Sense
local player = Players.LocalPlayer
local markers: { [Model]: { Gui: BillboardGui, Label: TextLabel, Stroke: UIStroke, Last: number? } } = {}
local lastGap: { [Model]: { Gap: number, At: number } } = {} -- a predator's distance, sampled every 0.25 s
local holdUntil: { [Model]: number } = {} -- the HUNTED warning stays up until then
local screen: ScreenGui
local banner: TextLabel
local shieldTag: TextLabel
local arrow: TextLabel
local edge: Frame
local flashUntil = 0

local function animalOf(owner: Instance)
	return AnimalConfig.Animals[owner:GetAttribute("Animal") or AnimalConfig.START]
end

local function label(parent: Instance, text: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = UIConfig.Fonts.Title
	l.Text = text
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(20, 20, 25)
	stroke.Parent = l
	l.Parent = parent
	return l
end

local function makeMarker(model: Model)
	local gui = Instance.new("BillboardGui")
	gui.Name = "PreyMarker"
	gui.Size = UDim2.fromOffset(46, 46)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local text = label(gui, "▼", 34)
	text.Size = UDim2.fromScale(1, 1)
	local entry = { Gui = gui, Label = text, Stroke = text:FindFirstChildOfClass("UIStroke") :: UIStroke }
	markers[model] = entry
	gui.Parent = screen
	return entry
end

local function dropMarker(model: Model)
	local entry = markers[model]
	if entry then
		markers[model] = nil
		entry.Gui:Destroy()
	end
	lastGap[model] = nil
	holdUntil[model] = nil
end

-- every other animal: players' characters and tagged NPCs, with the instance that carries its Animal attribute
local function others(): { { Model: Model, Owner: Instance } }
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			table.insert(list, { Model = other.Character, Owner = other })
		end
	end
	for _, model in CollectionService:GetTagged(Config.NpcTag) do
		if model:IsA("Model") then
			table.insert(list, { Model = model, Owner = model })
		end
	end
	return list
end

local function update()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local me = animalOf(player)
	local seen, hunter, hunterGap = {}, nil, math.huge
	if root and me then
		for _, other in others() do
			local theirRoot = other.Model:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = other.Model:FindFirstChildOfClass("Humanoid")
			local them = animalOf(other.Owner)
			if theirRoot and humanoid and humanoid.Health > 0 and them then
				local gap = (theirRoot.Position - root.Position).Magnitude
				if gap <= S.Radius then
					seen[other.Model] = true
					local entry = markers[other.Model] or makeMarker(other.Model)
					entry.Gui.Adornee = theirRoot
					local color = if them.tier < me.tier then S.Colors.Prey
						elseif them.tier > me.tier then S.Colors.Predator
						else S.Colors.Equal
					-- your bite is winding up on it: white, popped big and easing back over the wind-up
					local since = if entry.Last then os.clock() - entry.Last else math.huge
					if since < Config.Warn then
						color = Color3.new(1, 1, 1)
					end
					local pop = math.max(0, 1 - since / Config.Warn)
					entry.Gui.Size = UDim2.fromOffset(46 + 18 * pop, 46 + 18 * pop)
					entry.Label.TextColor3 = color
					if them.tier > me.tier then
						-- within Hunted / 2 it warns at once; within Hunted it warns when nearer than a quarter second
						-- ago; the warning then holds Hold seconds even if the predator drops back past Hunted
						local now = os.clock()
						if gap <= S.Hunted / 2 then
							holdUntil[other.Model] = now + S.Hold
						elseif gap <= S.Hunted then
							local sample = lastGap[other.Model]
							if not sample or now - sample.At >= 0.25 then
								if sample and gap < sample.Gap - 0.3 then
									holdUntil[other.Model] = now + S.Hold
								end
								lastGap[other.Model] = { Gap = gap, At = now }
							end
						else
							lastGap[other.Model] = nil
						end
						if (holdUntil[other.Model] or 0) > now and gap < hunterGap then
							hunter, hunterGap = theirRoot, gap
						end
					end
				end
			end
		end
	end
	for model in markers do
		if not seen[model] then
			dropMarker(model)
		end
	end

	local t = os.clock()
	banner.Visible = hunter ~= nil
	arrow.Visible = hunter ~= nil
	if hunter and root then
		banner.TextTransparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 10))
		local camera = workspace.CurrentCamera
		local to = camera.CFrame:VectorToObjectSpace(hunter.Position - root.Position)
		local angle = math.atan2(to.X, -to.Z) -- 0 = straight ahead, clockwise positive
		local radius = 0.38
		arrow.Position = UDim2.fromScale(0.5 + math.sin(angle) * radius, 0.5 - math.cos(angle) * radius)
		arrow.Rotation = math.deg(angle) - 90 -- the glyph points right at 0 degrees
	end
	shieldTag.Visible = (player:GetAttribute("SpawnShieldUntil") or 0) > workspace:GetServerTimeNow()
	edge.Visible = t < flashUntil
	if edge.Visible then
		edge.BackgroundTransparency = 0.55 + 0.4 * (1 - (flashUntil - t) / Config.Warn)
	end
end

local function onWarn(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.Prey == player.Character then
		flashUntil = os.clock() + (payload.Time or Config.Warn)
	elseif payload.Eater == player.Character and typeof(payload.Prey) == "Instance" then
		local entry = markers[payload.Prey]
		if entry then
			entry.Last = os.clock()
		end
	end
end

local function build()
	screen = Instance.new("ScreenGui")
	screen.Name = "PreySense"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 5
	screen.Parent = player:WaitForChild("PlayerGui")

	edge = Instance.new("Frame")
	edge.Name = "BiteFlash"
	edge.Size = UDim2.fromScale(1, 1)
	edge.BackgroundColor3 = Color3.fromRGB(200, 20, 20)
	edge.BackgroundTransparency = 1
	edge.Visible = false
	local gradient = Instance.new("UIGradient") -- red at the edges, clear in the middle
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.18, 0.85),
		NumberSequenceKeypoint.new(0.82, 0.85),
		NumberSequenceKeypoint.new(1, 0),
	})
	gradient.Parent = edge
	edge.Parent = screen

	banner = label(screen, "HUNTED!", 34)
	banner.Name = "Hunted"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.13)
	banner.Size = UDim2.fromOffset(300, 44)
	banner.TextColor3 = S.Colors.Predator
	banner.Visible = false

	shieldTag = label(screen, "PROTECTED", 20)
	shieldTag.Name = "Protected"
	shieldTag.AnchorPoint = Vector2.new(0.5, 0)
	shieldTag.Position = UDim2.fromScale(0.5, 0.19)
	shieldTag.Size = UDim2.fromOffset(200, 26)
	shieldTag.TextColor3 = Color3.fromRGB(120, 200, 255)
	shieldTag.Visible = false

	arrow = label(screen, "➤", 54)
	arrow.Name = "HunterArrow"
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(60, 60)
	arrow.TextColor3 = S.Colors.Predator
	arrow.Visible = false
end

function PreyController.Start()
	Net.Get("PreyWarn"):Connect(onWarn)
	build()
	Scheduler.Bind("PreySense", "Frame", update)
end

return PreyController
