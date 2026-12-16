"""
export_trex.py - the game copy of TRex.blend: one skinned mesh (~20k tris) on the same 30-bone Rig, plus all clips.

    blender.exe -b TRex.blend --python-exit-code 1 -P export_trex.py

Writes export/TRex_game.fbx (Roblox 3D importer: rig + skinned mesh + animations). The body is decimated with its
weights kept; the jaw, teeth, claws and eyes are joined in with rigid weights (Jaw / Head / Toe* / Hand*).
"""
import bpy, os

HERE = os.path.dirname(os.path.abspath(bpy.data.filepath))
OUT = os.path.join(HERE, "export")
os.makedirs(OUT, exist_ok=True)
rig = bpy.data.objects["Rig"]
TARGET = 19000


def activate(ob):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def rigid_copy(name, bone):
    src = bpy.data.objects[name]
    ob = src.copy()
    ob.data = src.data.copy()
    bpy.context.scene.collection.objects.link(ob)
    mw = src.matrix_world.copy()
    ob.parent = None
    ob.matrix_world = mw
    activate(ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for m in list(ob.modifiers):
        ob.modifiers.remove(m)
    if bone:
        ob.vertex_groups.clear()
        g = ob.vertex_groups.new(name=bone)
        g.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
    return ob


# rest pose while we bake the copies
rig.data.pose_position = "REST"
bpy.context.view_layer.update()

body = rigid_copy("TRexBody", None)
dec = body.modifiers.new("Dec", "DECIMATE")
dec.ratio = min(1.0, (TARGET - 4500) / max(tris(body), 1))
activate(body)
bpy.ops.object.modifier_apply(modifier="Dec")
parts = [body]
for name, bone in (("TRexJaw", "Jaw"), ("TeethUpper", "Head"), ("TeethLower", "Jaw"), ("EyeR", "Head"), ("EyeL", "Head")):
    ob = rigid_copy(name, bone)
    d = ob.modifiers.new("Dec", "DECIMATE")
    d.ratio = min(1.0, 1500 / max(tris(ob), 1)) if name == "TRexJaw" else 0.35
    activate(ob)
    bpy.ops.object.modifier_apply(modifier="Dec")
    parts.append(ob)
parts.append(rigid_copy("Claws", None))  # keeps its Toe / Hand groups
d = parts[-1].modifiers.new("Dec", "DECIMATE")
d.ratio = 0.5
activate(parts[-1])
bpy.ops.object.modifier_apply(modifier="Dec")
activate(parts[0])
for p in parts:
    p.select_set(True)
bpy.ops.object.join()
game = bpy.context.view_layer.objects.active
game.name = "TRexGame"
game.parent = rig
for m in list(game.modifiers):
    game.modifiers.remove(m)
arm = game.modifiers.new("Armature", "ARMATURE")
arm.object = rig
# Roblox skinning: at most 4 influences per vertex
activate(game)
bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
bpy.ops.object.mode_set(mode="OBJECT")
rig.data.pose_position = "POSE"
print("GAME TRIS", tris(game), "VERTS", len(game.data.vertices), "BONES", len(rig.data.bones))

for o in bpy.context.view_layer.objects:
    o.select_set(o in (game, rig))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "TRex_game.fbx"), use_selection=True, object_types={"ARMATURE", "MESH"},
                         add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=True, bake_anim_use_nla_strips=False,
                         bake_anim_force_startend_keying=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="Y", axis_up="Z",
                         mesh_smooth_type="FACE")
print("FBX", os.path.join(OUT, "TRex_game.fbx"))
