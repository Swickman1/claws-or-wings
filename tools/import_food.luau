--[[
	Imports Forge's food (art/food/out: one-part mesh dumps with triUVs + <Name>_Color.png + <Name>_Roughness.png) into
	ReplicatedStorage.FoodModels.<Name>: one MeshPart per food with a matte SurfaceAppearance, its pivot at the food's
	base centre (the dump's origin), so GrowController can PivotTo the ground under a piece. Re-running replaces it.
	Run in Studio EDIT mode. Upload both maps first (Studio's upload_image), serve the dumps on localhost, then:
		local import = loadstring(source)()
		import("Seeds", "http://127.0.0.1:35699/Seeds_mesh.json", "rbxassetid://<colour>", "rbxassetid://<roughness>")

	Dump space: +Z up, Blender X = Roblox X, Blender Y = Roblox -Z, so (x, y, z) -> (x, z, -y). UVs are v-up: 1 - v.
	Food never collides and is never queried: the server decides who reached it.
]]
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PLACE_ID = 134644699150330
local ATTEMPTS = 6
local SMOOTH_COS = math.cos(math.rad(50)) -- faces closer than this share a smoothed normal

local function convert(t, i)
	return Vector3.new(t[i], t[i + 2], -t[i + 1])
end

local function buildMesh(part)
	local points = {}
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for i = 1, #part.verts, 3 do
		local p = convert(part.verts, i)
		table.insert(points, p)
		lo, hi = lo:Min(p), hi:Max(p)
	end
	local center = (lo + hi) / 2
	local faces, volume = {}, 0
	for i = 1, #part.tris, 3 do
		local f = { part.tris[i] + 1, part.tris[i + 1] + 1, part.tris[i + 2] + 1, tri = (i + 2) / 3, corner = { 1, 2, 3 } }
		local a, b, c = points[f[1]] - center, points[f[2]] - center, points[f[3]] - center
		volume += a:Dot(b:Cross(c))
		table.insert(faces, f)
	end
	local atVertex = {}
	for _, f in faces do
		if volume < 0 then
			f[2], f[3] = f[3], f[2]
			f.corner = { 1, 3, 2 } -- the UVs follow their corners
		end
		f.area = (points[f[2]] - points[f[1]]):Cross(points[f[3]] - points[f[1]])
		if f.area.Magnitude > 1e-9 then
			for k = 1, 3 do
				atVertex[f[k]] = atVertex[f[k]] or {}
				table.insert(atVertex[f[k]], f)
			end
		end
	end
	local em = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in points do
		ids[i] = em:AddVertex(p - center)
	end
	for _, f in faces do
		if f.area.Magnitude > 1e-9 then
			local face = em:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
			local normals, uvs = {}, {}
			for k = 1, 3 do
				local sum = Vector3.zero
				for _, g in atVertex[f[k]] do
					if g.area.Unit:Dot(f.area.Unit) > SMOOTH_COS then
						sum += g.area
					end
				end
				normals[k] = em:AddNormal(sum.Unit)
				local j = (f.tri - 1) * 6 + (f.corner[k] - 1) * 2
				uvs[k] = em:AddUV(Vector2.new(part.triUVs[j + 1], 1 - part.triUVs[j + 2]))
			end
			em:SetFaceNormals(face, normals)
			em:SetFaceUVs(face, uvs)
		end
	end
	return em, center, hi - lo
end

local function upload(em, name)
	local result
	for attempt = 1, ATTEMPTS do
		local ok, r, id = pcall(AssetService.CreateAssetAsync, AssetService, em, Enum.AssetType.Mesh, {
			Name = name,
			Description = "Claws or Wings food",
		})
		if ok and r == Enum.CreateAssetResult.Success then
			return id
		end
		result = `{r} {id}`
		task.wait(4 * attempt)
	end
	error(`upload {name}: {result}`)
end

return function(name: string, url: string, colorMap: string, roughnessMap: string)
	assert(game.PlaceId == PLACE_ID, "WRONG PLACE")
	local data = HttpService:JSONDecode(HttpService:GetAsync(url))
	assert(data.name == name and #data.parts == 1, `dump is {data.name} with {#data.parts} parts, expected one-part {name}`)

	local em, center, size = buildMesh(data.parts[1])
	local id = upload(em, `Food_{name}`)
	em:Destroy()
	local mesh = AssetService:CreateMeshPartAsync(Content.fromAssetId(id), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	assert((mesh.Size - size).Magnitude < 0.02, `{name}: size {mesh.Size} expected {size}`)
	mesh.Name = name
	mesh.Color = Color3.new(1, 1, 1)
	mesh.Material = Enum.Material.SmoothPlastic
	mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch = true, false, false, false
	mesh.CastShadow = true
	mesh.CFrame = CFrame.new(center) -- the dump's origin (base centre) sits at the world origin
	mesh.PivotOffset = CFrame.new(-center) -- so PivotTo(ground) puts the base centre on the ground
	mesh:SetAttribute("MeshAssetId", id)

	local look = Instance.new("SurfaceAppearance")
	look.ColorMap = colorMap
	look.RoughnessMap = roughnessMap
	look.Parent = mesh

	local folder = ReplicatedStorage:FindFirstChild("FoodModels") or Instance.new("Folder")
	folder.Name, folder.Parent = "FoodModels", ReplicatedStorage
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	mesh.Parent = folder
	return mesh
end
