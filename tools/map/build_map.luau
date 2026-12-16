--[[
	build_map.luau - builds the "fly or die" island in Studio EDIT mode (run through execute_luau; rerunning rebuilds it).
	Terrain only plus invisible markers: every visible prop is Forge's Blender work and goes into the PropSlots.

	Layout (studs, +X east, -Z north, sea level 0):
	  Meadow      flat start area at the centre (spawns, food), y 6
	  Forest      ring 130-330 from the centre (LeafyGrass), tree / bush / log slots
	  West Glade  and South Glade: flat clearings in the forest with food
	  Ridge       rocky hills across the north, cliffs to the sea, Lookout plateau (y 58) with food and perches
	  Pond        east of the meadow, water at y 4, reed slots on its bank
	  Shore/sea   sand beach, then water to the invisible walls at +-470

	Workspace.Map: Spawns (SpawnLocations), Bounds (walls), PropSlots (invisible parts, attribute Kind; FlightPerch
	tagged on perches). FoodZones (tag FoodZone) are moved/added in Workspace.FoodZones. The old Baseplate goes to
	ServerStorage._Retired.
]]
assert(game.PlaceId == 134644699150330, "WRONG PLACE")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

local terrain = workspace.Terrain
local SEED = 7
local R = 400 -- island radius
local POND = { x = 210, z = 70, r = 60, floor = -6, water = 4 }
local FLATS = {
	{ name = "Meadow", x = 0, z = 0, r = 80, h = 6 },
	{ name = "WestGlade", x = -230, z = 30, r = 40, h = 10 },
	{ name = "SouthGlade", x = 20, z = 240, r = 40, h = 8 },
	{ name = "Lookout", x = -20, z = -290, r = 30, h = 58 },
}

local function smooth(e0, e1, x)
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
local function lerp(a, b, t)
	return a + (b - a) * t
end
local function dist(x, z, p)
	return math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	local h = 8 + (math.noise(x / 140, z / 140, SEED) * 16 + math.noise(x / 45, z / 45, SEED + 1) * 5) * smooth(70, 200, d)
	h += smooth(-120, -300, z) * (45 + math.noise(x / 60, z / 60, SEED + 2) * 15) -- the northern ridge
	h = lerp(h, -24, smooth(R - 90, R + 10, d)) -- down to the sea floor
	h = lerp(POND.floor, h, smooth(POND.r * 0.5, POND.r + 25, dist(x, z, POND)))
	for _, f in FLATS do
		h = lerp(f.h, h, smooth(f.r, f.r + 35, dist(x, z, f)))
	end
	return h
end

local function slope(x, z)
	return math.max(math.abs(height(x + 4, z) - height(x - 4, z)), math.abs(height(x, z + 4) - height(x, z - 4))) / 8
end

local function material(x, z, h)
	local d = math.sqrt(x * x + z * z)
	local s = slope(x, z)
	if s > 0.9 then
		return Enum.Material.Rock
	elseif h < 3 and d > R - 150 then
		return Enum.Material.Sand
	elseif dist(x, z, POND) < POND.r + 8 and h < POND.water + 3 then
		return Enum.Material.Mud
	elseif h > 36 and dist(x, z, FLATS[4]) > FLATS[4].r then
		return if s > 0.45 then Enum.Material.Rock else Enum.Material.Ground
	elseif d > 130 and d < 330 then
		return Enum.Material.LeafyGrass
	end
	return Enum.Material.Grass
end

-- 1. terrain
terrain:Clear()
local V, Y0, Y1, HALF = 4, -32, 112, 448
local ny = (Y1 - Y0) // V
local CH = 32 -- voxel columns per chunk side
for cx = -HALF, HALF - 1, CH * V do
	for cz = -HALF, HALF - 1, CH * V do
		local mats, occ = {}, {}
		for i = 1, CH do
			mats[i], occ[i] = {}, {}
			for j = 1, ny do
				mats[i][j], occ[i][j] = {}, {}
			end
			for k = 1, CH do
				local x, z = cx + (i - 0.5) * V, cz + (k - 0.5) * V
				local h = height(x, z)
				local m = material(x, z, h)
				local wet = if dist(x, z, POND) < POND.r + 30 then POND.water else 0
				for j = 1, ny do
					local y = Y0 + (j - 1) * V
					local o = math.clamp((h - y) / V, 0, 1)
					if o > 0 then
						mats[i][j][k], occ[i][j][k] = m, o
					elseif y + V / 2 < wet then
						mats[i][j][k], occ[i][j][k] = Enum.Material.Water, 1
					else
						mats[i][j][k], occ[i][j][k] = Enum.Material.Air, 0
					end
				end
			end
		end
		terrain:WriteVoxels(Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(cx + CH * V, Y1, cz + CH * V)), V, mats, occ)
		task.wait()
	end
end

-- 2. map folder
local old = workspace:FindFirstChild("Map")
if old then
	old:Destroy()
end
local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = map
	return f
end
local function marker(parent, name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local base = workspace:FindFirstChild("Baseplate")
if base then
	local retired = ServerStorage:FindFirstChild("_Retired") or Instance.new("Folder")
	retired.Name, retired.Parent = "_Retired", ServerStorage
	base.Parent = retired
end

-- 3. spawns around the meadow
local spawns = folder("Spawns")
local template = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
for i = 1, 4 do
	local a = math.rad(45 + 90 * i)
	local x, z = math.cos(a) * 35, math.sin(a) * 35
	local s = if i == 1 then template else template:Clone()
	s.Name = "Spawn" .. i
	s.Anchored, s.Neutral, s.Duration = true, true, 3
	s.Transparency, s.CanCollide, s.CanQuery = 1, false, false
	s.Size = Vector3.new(8, 1, 8)
	for _, d in s:GetChildren() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	s.CFrame = CFrame.new(x, FLATS[1].h + 0.5, z)
	s.Parent = spawns
end

-- 4. food zones on the flats
local food = workspace:FindFirstChild("FoodZones") or Instance.new("Folder")
food.Name, food.Parent = "FoodZones", workspace
for _, f in FLATS do
	local zone = food:FindFirstChild(f.name) or Instance.new("Part")
	zone.Name = f.name
	zone.Anchored, zone.CanCollide, zone.CanQuery, zone.CanTouch = true, false, false, false
	zone.Transparency = 1
	local side = math.floor(f.r * 1.4)
	zone.Size = Vector3.new(side, 1, side)
	zone.CFrame = CFrame.new(f.x, f.h - 0.5, f.z)
	zone.Parent = food
	CollectionService:AddTag(zone, "FoodZone")
end
-- the pond: fish only (zone attribute Water; GrowService spawns Water kinds there and nowhere else)
local pond = food:FindFirstChild("Pond") or Instance.new("Part")
pond.Name = "Pond"
pond.Anchored, pond.CanCollide, pond.CanQuery, pond.CanTouch = true, false, false, false
pond.Transparency = 1
pond.Size = Vector3.new(60, 1, 60)
pond.CFrame = CFrame.new(POND.x, POND.water - 0.5, POND.z)
pond:SetAttribute("Water", true)
pond.Parent = food
CollectionService:AddTag(pond, "FoodZone")

-- 5. invisible walls at the edge of the sea
local bounds = folder("Bounds")
for i, v in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
	local wall = marker(bounds, "Wall" .. i, Vector3.new(4, 400, 960), CFrame.lookAlong(v * 470 + Vector3.yAxis * 150, v:Cross(Vector3.yAxis)))
	wall.CanCollide = true
end

-- 6. prop slots (invisible; Forge's Blender props go here)
local slots = folder("PropSlots")
local SIZE = {
	Tree = Vector3.new(8, 24, 8), Bush = Vector3.new(5, 4, 5), Log = Vector3.new(10, 3, 3), Stump = Vector3.new(3, 3, 3),
	Rock = Vector3.new(8, 6, 8), Perch = Vector3.new(4, 6, 4), Reeds = Vector3.new(4, 5, 4), Flowers = Vector3.new(6, 1, 6),
}
local rng = Random.new(SEED)
local placed = {}
local function free(x, z, gap)
	for _, f in FLATS do
		if dist(x, z, f) < f.r + 6 then
			return false
		end
	end
	for _, p in placed do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < gap * gap then
			return false
		end
	end
	return true
end
local function kindAt(x, z, h, roll)
	local d = math.sqrt(x * x + z * z)
	local pd = dist(x, z, POND)
	if pd > POND.r - 5 and pd < POND.r + 18 and h > POND.water then
		return "Reeds"
	elseif h > 36 then
		return if roll < 0.25 then "Perch" else "Rock"
	elseif d > 130 and d < 330 then
		return if roll < 0.68 then "Tree" elseif roll < 0.86 then "Bush" elseif roll < 0.94 then "Log" else "Stump"
	elseif d < 130 then
		return if roll < 0.6 then "Flowers" else "Bush"
	end
	return nil
end
local tries = 0
while #placed < 170 and tries < 6000 do
	tries += 1
	local a, d = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * (R - 60)
	local x, z = math.cos(a) * d, math.sin(a) * d
	local h = height(x, z)
	local kind = h > 3 and slope(x, z) < 0.7 and kindAt(x, z, h, rng:NextNumber())
	if kind and free(x, z, if kind == "Tree" then 16 else 10) then
		local size = SIZE[kind]
		local slot = marker(slots, kind, size, CFrame.new(x, h + size.Y / 2, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
		slot:SetAttribute("Kind", kind)
		if kind == "Perch" then
			CollectionService:AddTag(slot, "FlightPerch")
		end
		table.insert(placed, slot.Position)
	end
end

-- 7. sky and air (no texture assets: Atmosphere + procedural clouds; Preston's taste drops DoF and global shadows)
Lighting.ClockTime = 16.4
Lighting.GlobalShadows = false
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then
	dof.Enabled = false
end
local air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
air.Density, air.Offset, air.Glare, air.Haze = 0.32, 0.2, 0.25, 1.4
air.Color, air.Decay = Color3.fromRGB(214, 190, 156), Color3.fromRGB(120, 112, 128)
local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", terrain)
clouds.Cover, clouds.Density, clouds.Color = 0.55, 0.55, Color3.fromRGB(255, 244, 230)
terrain.WaterColor, terrain.WaterTransparency, terrain.WaterWaveSize = Color3.fromRGB(52, 108, 118), 0.4, 0.12

-- 8. snap markers onto the rendered terrain surface (smooth voxels sit ~2 studs above the height function)
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { terrain }
local function ground(v)
	local hit = workspace:Raycast(Vector3.new(v.X, 200, v.Z), Vector3.new(0, -300, 0), ray)
	return if hit then hit.Position.Y else v.Y
end
for _, zone in food:GetChildren() do
	if zone:GetAttribute("Water") then
		continue
	end
	local top = -math.huge
	for _, o in { Vector3.zero, Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		top = math.max(top, ground(zone.Position + o * zone.Size / 2))
	end
	zone.Position = Vector3.new(zone.Position.X, top - 0.5, zone.Position.Z)
end
for _, s in spawns:GetChildren() do
	s.Position = Vector3.new(s.Position.X, ground(s.Position) + 0.5, s.Position.Z)
end
for _, s in slots:GetChildren() do
	s.Position = Vector3.new(s.Position.X, ground(s.Position) + s.Size.Y / 2, s.Position.Z)
end

local count = {}
for _, s in slots:GetChildren() do
	count[s.Name] = (count[s.Name] or 0) + 1
end
local parts = {}
for k, n in count do
	table.insert(parts, `{k} {n}`)
end
return `map built: {#placed} prop slots ({table.concat(parts, ", ")}), {#spawns:GetChildren()} spawns`
