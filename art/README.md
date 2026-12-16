# art/ - Forge's Blender models for Claws or Wings

Built by script in Blender 5.2 on Rook's lightkit painter (`kit/lightkit.py`):

    blender -b --factory-startup --python-exit-code 1 -P food/build_food.py

- `food/out/<Name>_mesh.json`: same format as the animal and prop JSONs: one part, pivot [0,0,0] at the base centre, verts in studs, `triUVs` v-up (use 1-v in Roblox).
- `food/out/<Name>_Color.png` + `<Name>_Roughness.png`: SurfaceAppearance ColorMap + RoughnessMap (0.85-1.0, matte, no metalness).
- `food/out/food_index.json`: slot size, tri count and which animals eat each food.
- Axes: Blender +Z up = Roblox +Y, Blender X = Roblox X, Blender Y = Roblox -Z.
