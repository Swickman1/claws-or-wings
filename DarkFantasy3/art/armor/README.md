# Dark Fantasy 3 - character armour

Two armour sets on a realistic R15-sized body. Everything is built by script in Blender 5.3; there are no paid generators and no hand edits.

| Set | Pieces | Tris (set, body excluded) | Look |
|---|---|---|---|
| **Voidcrystal Knight** (endgame) | 22 | 230,573 | Dark slate plate with worn edges and engraved violet runes. Horned helm with a magenta T-visor and a diamond chest gem. Crystal spikes fan up and out from the back and shoulders, crystal claws hang off the fauld, plus a double runic halo and floating shards. Matches Chandler's reference (`reference/voidcrystal_reference.png`). |
| **Ironbound** (starter) | 16 | 139,747 | Plain worn iron plate with light rust. Closed bascinet with a mail aventail, over a quilted gambeson, leather and trousers. |

Body base: 19,000 tris, 5.8 studs tall (1 Blender unit = 1 stud).

The R15 armature has 16 bones: HumanoidRootPart, Lower/UpperTorso, Head, and Upper/Lower arm, hand, upper/lower leg and foot on each side.

## Pieces and the bone each rides

Every armour piece is rigid-skinned (weight 1.0) to one R15 bone. `ArmingSuit` and `Body` have smooth weights.

- **Helm, HaloA, HaloB** → Head
- **Chest, BackCrystals, Shards** → UpperTorso
- **Belt** → LowerTorso
- **PauldronL/R** → Left/RightUpperArm
- **VambraceL/R** → Left/RightLowerArm
- **GauntletL/R** → Left/RightHand
- **TassetL/R, CuisseL/R** → Left/RightUpperLeg
- **GreaveL/R** → Left/RightLowerLeg
- **SabatonL/R** → Left/RightFoot

Pieces are prefixed `VC_` and `IB_`. Every mesh is under 19.5k tris, below Roblox's 20k MeshPart cap; `fit_budget` in `sets.py` decimates any piece over that. Full per-piece numbers, materials and bounding boxes are in `export/parts.json`.

## Run

```
blender -b --factory-startup --python-exit-code 1 -P build_armor.py -- build              # -> ArmorSets.blend
blender -b ArmorSets.blend --factory-startup -P build_armor.py -- render [quick] [Set] [view]   # turnaround -> renders/
blender -b ArmorSets.blend --factory-startup -P build_armor.py -- fp                       # first-person gauntlets
blender -b ArmorSets.blend --factory-startup -P build_armor.py -- pose                     # rig deformation test
blender -b ArmorSets.blend --factory-startup -P build_armor.py -- export                   # export/*.fbx, *.glb, parts.json
py make_sheets.py                                                                          # renders/<Set>_turnaround.png
```

Files:
- `armor_lib.py`: the shell primitive (raycast-wrapped plate), ornaments, worn PBR materials and rig helpers.
- `body.py`: the metaball body, R15 rig and skin weights.
- `sets.py`: both sets and the export.
- `studio.py`: the night stage under violet moonlight.

## Studio import

Use `export/Voidcrystal_Knight.glb` (or `.fbx`) and `export/Ironbound.glb`. Each holds the R15 armature, the body, the arming suit and every piece.

- The kit's notes say GLB imports skinned meshes more reliably than FBX in Roblox.
- Import through the 3D Importer as a rig. Bone names already match R15.
- The emissive parts (crystal, glow and rune materials) are separate materials, so they can be set to Neon or given a SurfaceAppearance emissive mask.

## Notes and gotchas (Blender 5.3, learned on this build)

- **Compositor bloom.** Use `scene.compositing_node_group`, and create the group's interface socket *before* the output node, or nothing links. Glare type is now an input: `glare.inputs["Type"].default_value = "Bloom"`.
- **Studio backdrop.** The camera must sit inside the backdrop cylinder (radius 32 here), or the render comes out black.
- **Shell raycasts.** A ray that slips past a thin limb hits a far body part (the sabaton finds the thigh, the pauldron finds the other shoulder), which leaves long stray panels. Reject hits further than `median * 1.8 + 0.1` and fill them from their neighbours (`Shell(outlier=...)`).
- **Rune strip UVs** are in glyph units, so the material scales U by 1/glyphs. Without that, the glyphs squash into white bars.
- **Light calibration.** Calibrate the lights on the skin, not the metal. A dark metal looks fine under twice too much light while every diffuse material washes out. Saturated magenta rims turn cloth pink from behind, so keep the rims violet-white.
- **Leather wear.** Thin leather straps read as all edge to a convexity `wear` attribute, so keep leather edge wear light.
