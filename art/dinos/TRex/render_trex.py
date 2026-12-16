"""
render_trex.py - studio renders of TRex.blend (Eevee, 1280x720, 30 fps).

    blender.exe -b TRex.blend --python-exit-code 1 -P render_trex.py -- sheet
    blender.exe -b TRex.blend --python-exit-code 1 -P render_trex.py -- stills Walk 1,13,25,37
    blender.exe -b TRex.blend --python-exit-code 1 -P render_trex.py -- video Idle Walk Run Roar Bite

Outputs: video/<Clip>.mp4, TRex_sheet.png, qa/<Clip>_<frame>.png
Studio: soft grey floor with a faint 1 m grid (so travel reads), key + fill + rim suns, grey sky. The camera rides the
Root bone's forward travel, so Walk and Run stay framed while the feet stay planted in the world.
"""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(bpy.data.filepath))
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["sheet"]
scene = bpy.context.scene
rig = bpy.data.objects["Rig"]


def setup():
    r = scene.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y = 1280, 720
    r.fps = 30
    ee = scene.eevee
    ee.taa_render_samples = 48
    for attr, val in (("use_shadows", True), ("use_raytracing", True), ("shadow_ray_count", 2), ("shadow_step_count", 8)):
        if hasattr(ee, attr):
            setattr(ee, attr, val)
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Base Contrast"
    # world: photographed sky (Poly Haven CC0, art/dinos/env) for real ambient light and reflections
    env = os.path.join(HERE, "..", "env")
    w = bpy.data.worlds.new("Sky")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    et = nt.nodes.new("ShaderNodeTexEnvironment")
    et.image = bpy.data.images.load(os.path.join(env, "kloofendal_48d_partly_cloudy_puresky_2k.hdr"))
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value[2] = math.radians(-60)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], et.inputs["Vector"])
    nt.links.new(et.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.9
    # ground: scanned forest floor, 4 m tiles
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 60, 0))
    fl = bpy.context.active_object
    fl.name = "Floor"
    m = bpy.data.materials.new("Ground")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (100, 100, 1)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
    def tex(fn, non_color):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(env, fn))
        if non_color:
            t.image.colorspace_settings.name = "Non-Color"
        nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
        return t
    nt.links.new(tex("forest_ground_04_diff_2k.jpg", False).outputs["Color"], b.inputs["Base Color"])
    nt.links.new(tex("forest_ground_04_rough_2k.jpg", True).outputs["Color"], b.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("forest_ground_04_nor_gl_2k.jpg", True).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    fl.data.materials.append(m)
    # one warm low sun across the body (side light shows the scales), the sky does the fill
    def sun(name, rot, energy, col, angle):
        d = bpy.data.lights.new(name, "SUN")
        d.energy = energy
        d.color = col
        d.angle = math.radians(angle)
        o = bpy.data.objects.new(name, d)
        scene.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
        return o
    sun("Sun", (58, 0, 140), 4.2, (1.0, 0.92, 0.8), 1.5)
    if os.environ.get("TREX_CYCLES"):
        r.engine = "CYCLES"
        scene.cycles.device = "GPU"
        scene.cycles.samples = 160
        scene.cycles.use_denoising = True
        try:
            pr = bpy.context.preferences.addons["cycles"].preferences
            pr.compute_device_type = "OPTIX"
            pr.get_devices()
            for d in pr.devices:
                d.use = True
        except Exception as e:
            print("GPU setup", e)
    # camera, riding the Root bone's travel
    cd = bpy.data.cameras.new("Cam")
    cd.lens = 50
    cam = bpy.data.objects.new("Cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    piv = bpy.data.objects.new("CamPivot", None)
    scene.collection.objects.link(piv)
    c = piv.constraints.new("COPY_LOCATION")
    c.target = rig
    c.subtarget = "Root"
    c.use_x = c.use_z = False
    cam.parent = piv
    return cam, piv


def aim(cam, pos, target, lens=50):
    cam.location = pos
    cam.data.lens = lens
    d = Vector(target) - Vector(pos)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def use(clip):
    rig.animation_data.action = bpy.data.actions[clip]
    if hasattr(rig.animation_data, "action_slot") and rig.animation_data.action_slot is None:
        slots = bpy.data.actions[clip].slots
        if len(slots):
            rig.animation_data.action_slot = slots[0]
    a, b = bpy.data.actions[clip].frame_range
    scene.frame_start, scene.frame_end = int(a), int(b) - 1  # last key = first key of the next loop


HERO = ((13.5, 10.5, 2.3), (0, 0.4, 2.7))


def still(path):
    scene.render.image_settings.media_type = "IMAGE"
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


cam, piv = setup()
os.makedirs(os.path.join(HERE, "qa"), exist_ok=True)
mode = args[0]
if mode == "sheet":
    use("Idle")
    scene.frame_set(1)
    views = [("front", (0.0, 20, 3.4), (0, 0, 2.7), 35), ("side", (24, 0.0, 3.2), (0, -0.8, 2.6), 35),
             ("threequarter", HERO[0], HERO[1], 35), ("top", (0.0, -0.8, 30), (0, -0.8, 0), 35)]
    imgs = []
    for nm, p, t, lens in views:
        aim(cam, p, t, lens)
        if nm == "top":
            cam.rotation_euler = (0, 0, 0)
            cam.location = (0, -0.8, 26)
        fp = os.path.join(HERE, "qa", f"sheet_{nm}.png")
        still(fp)
        imgs.append(fp)
    # 2x2 sheet
    px = []
    for fp in imgs:
        im = bpy.data.images.load(fp)
        a = np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)
        px.append(a)
    top = np.concatenate([px[2], px[3]], axis=1)  # bottom row in Blender's bottom-up pixel order
    bot = np.concatenate([px[0], px[1]], axis=1)
    sheet = np.concatenate([top, bot], axis=0)
    out = bpy.data.images.new("Sheet", sheet.shape[1], sheet.shape[0], alpha=True)
    out.pixels = sheet.ravel()
    out.filepath_raw = os.path.join(HERE, "TRex_sheet.png")
    out.file_format = "PNG"
    out.save()
    print("SHEET", out.filepath_raw)
elif mode == "stills":
    clip = args[1]
    use(clip)
    aim(cam, *HERO)
    if len(args) > 3:
        aim(cam, eval(args[3]), eval(args[4]), float(args[5]) if len(args) > 5 else 50)
    for f in [int(x) for x in args[2].split(",")]:
        scene.frame_set(f)
        still(os.path.join(HERE, "qa", f"{clip}_{f:03d}.png"))
    print("STILLS done")
elif mode == "video":
    os.makedirs(os.path.join(HERE, "video"), exist_ok=True)
    for clip in args[1:]:
        use(clip)
        aim(cam, *HERO)
        s = scene.render.image_settings
        s.media_type = "VIDEO"
        s.file_format = "FFMPEG"
        ff = scene.render.ffmpeg
        ff.format = "MPEG4"
        ff.codec = "H264"
        ff.constant_rate_factor = "HIGH"
        ff.ffmpeg_preset = "GOOD"
        loops = 2 if clip in ("Idle", "Roar", "Bite") else 1
        n = scene.frame_end - scene.frame_start + 1
        # play the clip `loops` times by stretching the scene range over repeated action cycles
        if loops > 1:
            act = rig.animation_data.action
            act.use_frame_range = True
            act.frame_range = (scene.frame_start, scene.frame_end + 0.999)
            rig.animation_data.action = None
            tr = rig.animation_data.nla_tracks.new()
            st = tr.strips.new(clip, 1, act)
            st.repeat = loops
            scene.frame_end = scene.frame_start + n * loops - 1
        scene.render.filepath = os.path.join(HERE, "video", f"TRex_{clip}.mp4")
        bpy.ops.render.render(animation=True)
        if loops > 1:
            rig.animation_data.nla_tracks.remove(tr)
        print("VIDEO", clip)
