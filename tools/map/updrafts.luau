--[[
	Ridge updrafts (FlightConfig.UpdraftTag): invisible columns of rising air on the northern ridge's south face and
	the Lookout cliff, where a bird climbs for free (FlightController / FlightService). Each column stands on the
	terrain under its spot and shows drifting feathers rising through it. Re-running rebuilds Workspace.Map.Updrafts.
	Run in Studio EDIT mode (the robloxstudio MCP's execute_luau: loadstring(source)()).
]]
local CollectionService = game:GetService("CollectionService")

local PLACE_ID = 134644699150330
local TAG = "Updraft"
local FEATHER = "rbxassetid://109553073574764" -- Interface/Art feather, the game's own upload
local SIZE = Vector3.new(60, 140, 60) -- wide enough to circle in: at glide speed a 34-stud column was crossed in 1.7 s

-- x, z on the ridge face (build_map: the ridge rises from z -120 to -300); the last one is the Lookout's south cliff
local SPOTS = {
	{ -240, -200 }, { -150, -195 }, { -70, -205 }, { 50, -200 }, { 140, -195 }, { 230, -205 },
	{ -20, -245 },
}

assert(game.PlaceId == PLACE_ID, "WRONG PLACE")
local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
map.Name, map.Parent = "Map", workspace
local old = map:FindFirstChild("Updrafts")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Updrafts"

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }

local placed = {}
for i, spot in SPOTS do
	local hit = workspace:Raycast(Vector3.new(spot[1], 300, spot[2]), Vector3.new(0, -400, 0), params)
	local ground = if hit then hit.Position.Y else 0
	local column = Instance.new("Part")
	column.Name = "Updraft" .. i
	column.Anchored, column.CanCollide, column.CanQuery, column.CanTouch = true, false, false, false
	column.Transparency = 1
	column.Size = SIZE
	column.CFrame = CFrame.new(spot[1], ground - 2 + SIZE.Y / 2, spot[2])
	CollectionService:AddTag(column, TAG)

	-- feathers appear anywhere in the column (a part's emitter fills its volume) and drift up through it
	local feathers = Instance.new("ParticleEmitter")
	feathers.Texture = FEATHER
	feathers.Shape = Enum.ParticleEmitterShape.Box
	feathers.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	feathers.Rate = 10
	feathers.Lifetime = NumberRange.new(5, 7)
	feathers.Speed = NumberRange.new(14, 20)
	feathers.EmissionDirection = Enum.NormalId.Top
	feathers.SpreadAngle = Vector2.new(12, 12)
	feathers.Rotation = NumberRange.new(0, 360)
	feathers.RotSpeed = NumberRange.new(-90, 90)
	feathers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 1.1), NumberSequenceKeypoint.new(1, 0.8) })
	feathers.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) })
	feathers.Color = ColorSequence.new(Color3.fromRGB(240, 236, 226))
	feathers.LightInfluence = 0.6
	feathers.Parent = column
	column.Parent = folder
	table.insert(placed, string.format("%s at %.0f, %.0f ground %.1f", column.Name, spot[1], spot[2], ground))
end
folder.Parent = map
return table.concat(placed, "\n")
