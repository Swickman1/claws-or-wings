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

-- Is what you stand on (a Ground.Under hit) a perch (FlightConfig.PerchTag on the part or a model above it)?
function Ground.Perched(hit: RaycastResult?): boolean
	local at: Instance? = hit and hit.Instance
	while at and at ~= workspace do
		if CollectionService:HasTag(at, Flight.PerchTag) then
			return true
		end
		at = at.Parent
	end
	return false
end

-- Is this point inside an updraft (a part tagged FlightConfig.UpdraftTag)?
function Ground.Updraft(position: Vector3): BasePart?
	for _, part in CollectionService:GetTagged(Flight.UpdraftTag) do
		if part:IsA("BasePart") then
			local local_ = part.CFrame:PointToObjectSpace(position)
			local half = part.Size / 2
			if math.abs(local_.X) <= half.X and math.abs(local_.Y) <= half.Y and math.abs(local_.Z) <= half.Z then
				return part
			end
		end
	end
	return nil
end

return Ground
