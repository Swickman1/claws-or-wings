--[[
	place_props.luau - fills Workspace.Map.PropSlots with scenery props (run in Studio EDIT mode via execute_luau;
	rerunning replaces Workspace.Map.Props).

	Needs ServerStorage.Props: one Model or MeshPart per prop variant, pivot at the base centre (Forge's props:
	Tree_Oak, Tree_Pine, Tree_Birch, Bush_A..C, Rock_A..C, Flowers, Log, Stump, Perch, Reeds). A slot's Kind picks
	every prop whose name is the Kind or starts with "<Kind>_".
	Each prop goes on its slot's base (slot centre - half its height) with a random yaw, except the Log, which keeps
	the slot's own yaw (its long side is the slot's 10-stud X side). Perch clones keep the FlightPerch tag.
]]
assert(game.PlaceId == 134644699150330, "WRONG PLACE")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local SEED = 11
local CHUNK = 25

local source = ServerStorage:FindFirstChild("Props")
assert(source, "ServerStorage.Props is missing: import the props first")
local slots = workspace.Map.PropSlots

local variants: { [string]: { Instance } } = {}
for _, prop in source:GetChildren() do
	local kind = string.match(prop.Name, "^([^_]+)")
	variants[kind] = variants[kind] or {}
	table.insert(variants[kind], prop)
end

local old = workspace.Map:FindFirstChild("Props")
if old then
	old:Destroy()
end
local out = Instance.new("Folder")
out.Name = "Props"
out.Parent = workspace.Map

local rng = Random.new(SEED)
local placed, missing, batch = {}, {}, Instance.new("Folder")
for i, slot in slots:GetChildren() do
	local kind = slot:GetAttribute("Kind")
	local list = variants[kind]
	if not list then
		missing[kind] = (missing[kind] or 0) + 1
		continue
	end
	local clone = list[rng:NextInteger(1, #list)]:Clone()
	local base = slot.CFrame * CFrame.new(0, -slot.Size.Y / 2, 0)
	local yaw = if kind == "Log" then CFrame.identity else CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	clone:PivotTo(base * yaw)
	for _, part in if clone:IsA("BasePart") then { clone } else clone:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	if kind == "Perch" then
		CollectionService:AddTag(clone, "FlightPerch")
	end
	clone.Parent = batch
	placed[kind] = (placed[kind] or 0) + 1
	if i % CHUNK == 0 then
		for _, c in batch:GetChildren() do
			c.Parent = out
		end
		task.wait()
	end
end
for _, c in batch:GetChildren() do
	c.Parent = out
end
batch:Destroy()

local function list(t)
	local parts = {}
	for k, n in t do
		table.insert(parts, `{k} {n}`)
	end
	return table.concat(parts, ", ")
end
return `placed: {list(placed)}; slots with no prop: {list(missing)}`
