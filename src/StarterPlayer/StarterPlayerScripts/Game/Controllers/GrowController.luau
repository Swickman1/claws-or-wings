--[[
	GrowController - the client side of eating (GrowConfig): draws the shared food and eats whatever the animal can
	reach (predicted: the piece vanishes the same frame, the server confirms and pays the XP). Tier and XP come from
	the player attributes Animal / EvoXp / EvoNeed. The XP bar is XpBarController's.
	Each piece is ReplicatedStorage.FoodModels.<Id> (Forge's Blender food) when it exists, otherwise a coloured ball.
	Food the current animal can't eat (wrong diet, or too big for its tier) is drawn faded.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.GrowConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local GrowMath = require(ReplicatedStorage.Shared.Modules.GrowMath)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)

local GrowController = {}

local F = Config.Food
local player = Players.LocalPlayer
local pieces: { [number]: { Kind: number, Position: Vector3, Part: Instance } } = {}
local folder: Folder

local function animal()
	return AnimalConfig.Animals[player:GetAttribute("Animal")] or AnimalConfig.Animals[AnimalConfig.START]
end

-- the Long Snout boost (ShopConfig ReachBoost) while it runs
local function reachBoost(): number
	local untilTime = player:GetAttribute("ReachBoostUntil")
	if typeof(untilTime) == "number" and untilTime > workspace:GetServerTimeNow() then
		for _, item in ShopConfig.Items do
			if item.Id == "ReachBoost" then
				return item.Multiplier
			end
		end
	end
	return 1
end

local function bar(): (number, number)
	return player:GetAttribute("EvoXp") or 0, player:GetAttribute("EvoNeed") or 0
end

local function look(piece)
	local fade = if GrowMath.CanEat(animal(), piece.Kind) then 0 else F.LockedTransparency
	for _, part in if piece.Part:IsA("BasePart") then { piece.Part } else piece.Part:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = fade
		end
	end
end

local function model(K): Instance?
	local models = ReplicatedStorage:FindFirstChild("FoodModels")
	local source = models and models:FindFirstChild(K.Id)
	if not source then
		return nil
	end
	local made = source:Clone()
	for _, part in if made:IsA("BasePart") then { made } else made:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		end
	end
	return made
end

-- Forge's food sits ON the ground (pivot = base centre): drop the piece's point onto terrain / the map below it.
-- The server keeps the floating point for reach, which is only Height above the zone.
local function ground(at: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { folder }
	local map = workspace:FindFirstChild("Map")
	local props = map and map:FindFirstChild("Props") -- canopies and bushes are not the ground
	if props then
		table.insert(skip, props)
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = false -- fish float on the pond
	local hit = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), params)
	return if hit then hit.Position else at - Vector3.new(0, F.Height, 0)
end

local function add(item)
	if pieces[item.Id] then
		return
	end
	local K = F.Kinds[item.Kind]
	if not K then
		return
	end
	local made = model(K)
	if made then
		made:PivotTo(CFrame.new(ground(item.Position)) * CFrame.Angles(0, (item.Id * 2.39996) % (2 * math.pi), 0))
		local piece = { Kind = item.Kind, Position = item.Position, Part = made }
		pieces[item.Id] = piece
		look(piece)
		made.Parent = folder
		return
	end
	-- taste-ok: blender-not-parts placeholder food balls so the loop can be played; the Blender food pack replaces them
	local part = Instance.new("Part")
	part.Name = K.Id
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.SmoothPlastic
	part.Color = K.Color
	part.Size = Vector3.one * K.Size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Position = item.Position
	local piece = { Kind = item.Kind, Position = item.Position, Part = part }
	pieces[item.Id] = piece
	look(piece)
	part.Parent = folder
end

local function remove(id: number)
	local piece = pieces[id]
	if piece then
		pieces[id] = nil
		piece.Part:Destroy()
	end
end

local function onSync(payload)
	if payload.Reset then
		for id in pieces do
			remove(id)
		end
	end
	for _, id in payload.Remove or {} do
		remove(id)
	end
	for _, item in payload.Spawn or {} do
		add(item)
	end
end

local function eat()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and humanoid.Health > 0) or player:GetAttribute("ReadyToEvolve") or player:GetAttribute("Flying") then
		return
	end
	local at, now = root.Position, animal()
	local reach = GrowMath.Reach(now.tier, bar()) * reachBoost()
	for id, piece in pieces do
		if GrowMath.CanEat(now, piece.Kind) and (piece.Position - at).Magnitude <= reach then
			remove(id)
			Net.Get("FoodEat"):Fire({ Id = id })
		end
	end
end

-- The Crow's Food Call (AbilityController): the `count` nearest pieces you can eat within `radius` studs get a gold
-- marker for `seconds` (it goes with the piece when someone eats it). Returns how many were marked.
function GrowController.Reveal(radius: number, count: number, seconds: number): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return 0
	end
	local now, found = animal(), {}
	for _, piece in pieces do
		local gap = (piece.Position - root.Position).Magnitude
		if gap <= radius and GrowMath.CanEat(now, piece.Kind) then
			table.insert(found, { Piece = piece, Gap = gap })
		end
	end
	table.sort(found, function(a, b)
		return a.Gap < b.Gap
	end)
	for i = 1, math.min(count, #found) do
		local holder = found[i].Piece.Part
		local adornee = if holder:IsA("BasePart") then holder else holder:FindFirstChildWhichIsA("BasePart", true)
		local gui = Instance.new("BillboardGui")
		gui.Name = "FoodCall"
		gui.Size = UDim2.fromOffset(40, 40)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.Adornee = adornee
		local mark = Instance.new("TextLabel")
		mark.BackgroundTransparency = 1
		mark.Size = UDim2.fromScale(1, 1)
		mark.Text = "✦"
		mark.TextScaled = true
		mark.TextColor3 = Color3.fromRGB(255, 220, 110)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(60, 40, 20)
		stroke.Parent = mark
		mark.Parent = gui
		gui.Parent = holder
		task.delay(seconds, function()
			gui:Destroy()
		end)
	end
	return math.min(count, #found)
end

function GrowController.Start()
	folder = Instance.new("Folder")
	folder.Name = "Food"
	folder.Parent = workspace

	Net.Get("FoodSync"):Connect(onSync)
	Net.Get("FoodAsk"):Fire({})
	Scheduler.Bind("GrowEat", "Logic", eat)
	player:GetAttributeChangedSignal("Animal"):Connect(function()
		for _, piece in pieces do
			look(piece)
		end
	end)
end

return GrowController
