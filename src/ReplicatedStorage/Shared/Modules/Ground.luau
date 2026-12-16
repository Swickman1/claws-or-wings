--[[
	Ground - what an animal stands on, for flight, land-to-eat and bites. A ray straight down from the root, as long
	as the legs (HipHeight) plus `gap`. Characters and AnimalNpc models never count (standing on another animal is not
	landing), and the surface must be walkable (FlightConfig.MinNormalY).
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flight = require(ReplicatedStorage.Shared.Config.FlightConfig)
local Prey = require(ReplicatedStorage.Shared.Config.PreyConfig)

local Ground = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

function Ground.Under(root: BasePart, humanoid: Humanoid, gap: number): RaycastResult?
	local skip: { Instance } = CollectionService:GetTagged(Prey.NpcTag)
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	if root.Parent then
		table.insert(skip, root.Parent)
	end
	params.FilterDescendantsInstances = skip
	local reach = root.Size.Y / 2 + humanoid.HipHeight + gap
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params)
	if hit and hit.Normal.Y >= Flight.MinNormalY then
		return hit
	end
	return nil
end

return Ground
