--[[
	AnimalBodyService - puts the player's animal (ServerStorage.Animals.<Animal>, Motor6D rig, Root at ground level)
	on the character and hides the avatar. The model is the animal's own size at the start of its tier and grows with
	the character (GrowService scales the character, which scales the model with it). No animation yet.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AnimalConfig = require(ReplicatedStorage.Shared.Config.AnimalConfig)
local GrowConfig = require(ReplicatedStorage.Shared.Config.GrowConfig)

local AnimalBodyService = {}

local NAME = "AnimalBody"

local function hide(thing: Instance, body: Instance?)
	if body and thing:IsDescendantOf(body) then
		return
	end
	if thing:IsA("BasePart") or thing:IsA("Decal") then
		thing.Transparency = 1
	end
end

local function dress(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and character:IsDescendantOf(workspace)) then
		return
	end
	local id = player:GetAttribute("Animal") or AnimalConfig.START
	local old = character:FindFirstChild(NAME)
	if old and old:GetAttribute("Animal") == id then
		return
	end
	local animals = ServerStorage:FindFirstChild("Animals")
	local template = animals and animals:FindFirstChild(id)
	if not template then
		return -- no model for this animal yet: the avatar stays visible
	end
	if old then
		old:Destroy()
	end

	local body = template:Clone()
	body.Name = NAME
	body:SetAttribute("Animal", id)
	local tier = AnimalConfig.Animals[id].tier
	body:ScaleTo(character:GetScale() / GrowConfig.Scale[tier][1])

	local base = body.PrimaryPart
	for _, part in body:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.Massless = true
		end
	end
	base.CFrame = root.CFrame * CFrame.new(0, -(root.Size.Y / 2 + humanoid.HipHeight), 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, base
	weld.Parent = base

	for _, thing in character:GetDescendants() do
		hide(thing)
	end
	body.Parent = character
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
end

local function onCharacter(player: Player, character: Model)
	if not character:IsDescendantOf(workspace) then
		character.AncestryChanged:Wait()
	end
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	-- accessories and clothes arrive late
	character.DescendantAdded:Connect(function(thing)
		local body = character:FindFirstChild(NAME)
		if body then
			hide(thing, body)
		end
	end)
	task.defer(dress, player) -- after GrowService has scaled the character
	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait()
		task.defer(dress, player)
	end
end

local function onPlayer(player: Player)
	player:GetAttributeChangedSignal("Animal"):Connect(function()
		task.defer(dress, player)
	end)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

function AnimalBodyService.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return AnimalBodyService
