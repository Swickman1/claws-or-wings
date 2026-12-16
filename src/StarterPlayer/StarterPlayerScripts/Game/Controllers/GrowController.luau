--[[
	GrowController - the client side of eating (GrowConfig): draws the shared food and eats whatever the animal can
	reach (predicted: the piece vanishes the same frame, the server confirms and pays the XP). Tier and XP come from
	the player attributes Animal / EvoXp / EvoNeed. The XP bar is XpBarController's.
	The food pieces are plain balls (the one allowed non-Blender visual); the animal bodies are not in yet.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local Config = require(ReplicatedStorage.Shared.Config.GrowConfig)
local GrowMath = require(ReplicatedStorage.Shared.Modules.GrowMath)
local Net = require(ReplicatedStorage.Shared.Modules.Net)
local Scheduler = require(ReplicatedStorage.Shared.Modules.Scheduler)

local GrowController = {}

local F = Config.Food
local player = Players.LocalPlayer
local pieces: { [number]: { Kind: number, Position: Vector3, Part: BasePart } } = {}
local folder: Folder

local function tier(): number
	return (AnimalConfig.Animals[player:GetAttribute("Animal")] or AnimalConfig.Animals[AnimalConfig.START]).tier
end

local function bar(): (number, number)
	return player:GetAttribute("EvoXp") or 0, player:GetAttribute("EvoNeed") or 0
end

local function look(piece)
	piece.Part.Transparency = if GrowMath.CanEat(tier(), piece.Kind) then 0 else F.LockedTransparency
end

local function add(item)
	if pieces[item.Id] then
		return
	end
	local K = F.Kinds[item.Kind]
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
	local at, now = root.Position, tier()
	local reach = GrowMath.Reach(now, bar())
	for id, piece in pieces do
		if GrowMath.CanEat(now, piece.Kind) and (piece.Position - at).Magnitude <= reach then
			remove(id)
			Net.Get("FoodEat"):Fire({ Id = id })
		end
	end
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
