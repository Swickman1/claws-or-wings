"""
build_trex.py - the T-Rex final transformation for Claws or Wings, built from nothing by script.

    blender.exe -b --factory-startup --python-exit-code 1 -P build_trex.py

Writes TRex.blend next to this file: the body (lofted cross-sections + muscle masses, voxel-remeshed into one
smooth skin), a separate lower jaw, teeth, claws and eyes, a 30-bone Armature "Rig" with leg IK, and one Action per
clip (Idle, Walk, Run, Roar, Bite). Render the clips with render_trex.py.

Units: metres (about 12.6 m nose to tail, hips 3.5 m). Front = +Y, up = +Z, the animal's right = +X (bones ...R).
"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Matrix, Quaternion, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "TRex.blend")
FPS = 30
VOXEL = 0.03

# ------------------------------------------------------------------ scene reset
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
coll = scene.collection


def link(ob):
    coll.objects.link(ob)
    return ob


def activate(ob):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)


# ------------------------------------------------------------------ geometry helpers
def frame(t):
    up = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((0, 1, 0))
    side = up.cross(t).normalized()
    nrm = t.cross(side).normalized()
    return side, nrm


def loft(name, pts, ring=28, cap=True):
    """pts: list of (Vector centre, half-width, half-height). Elliptic rings swept along the polyline."""
    bm = bmesh.new()
    rings = []
    n = len(pts)
    side = None
    for i, (p, w, h) in enumerate(pts):
        a = pts[max(i - 1, 0)][0]
        b = pts[min(i + 1, n - 1)][0]
        t = (b - a).normalized()
        if side is None:
            side, nrm = frame(t)
        else:  # parallel transport: no ring-to-ring twist where the path turns vertical
            side = (side - t * side.dot(t)).normalized()
            nrm = t.cross(side).normalized()
        verts = []
        for k in range(ring):
            th = 2 * math.pi * k / ring
            verts.append(bm.verts.new(p + side * (w * math.cos(th)) + nrm * (h * math.sin(th))))
        rings.append(verts)
    for i in range(n - 1):
        for k in range(ring):
            k2 = (k + 1) % ring
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    if cap:
        for r, rev in ((rings[0], True), (rings[-1], False)):
            c = bm.verts.new(sum((v.co for v in r), Vector()) / len(r))
            for k in range(ring):
                f = (r[k], r[(k + 1) % ring], c)
                bm.faces.new(f[::-1] if rev else f)
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = link(bpy.data.objects.new(name, me))
    return ob


def blob(name, centre, size, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = link(bpy.data.objects.new(name, me))
    ob.location = centre
    ob.scale = size
    ob.rotation_euler = rot
    return ob


def cone(name, base, tip, r, segs=10, bend=0.0, bend_dir=None):
    """A curved tooth / claw: rings shrinking from base radius r to a point, the centre line bowed by `bend`."""
    bm = bmesh.new()
    steps = 6
    axis = (tip - base)
    side, nrm = frame(axis.normalized())
    bd = bend_dir if bend_dir is not None else nrm
    rings = []
    for i in range(steps):
        u = i / steps
        c = base + axis * u + bd * (bend * math.sin(math.pi * u))
        rr = r * (1 - u) ** 0.8
        rings.append([bm.verts.new(c + side * rr * math.cos(2 * math.pi * k / segs) + nrm * rr * math.sin(2 * math.pi * k / segs))
                      for k in range(segs)])
    tipv = bm.verts.new(tip)
    for i in range(steps - 1):
        for k in range(segs):
            k2 = (k + 1) % segs
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    for k in range(segs):
        bm.faces.new((rings[-1][k], rings[-1][(k + 1) % segs], tipv))
    c0 = bm.verts.new(base)
    for k in range(segs):
        bm.faces.new((rings[0][(k + 1) % segs], rings[0][k], c0))
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    return link(bpy.data.objects.new(name, me))


def join(obs, name):
    activate(obs[0])
    for o in obs:
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def remesh(ob, voxel, smooth_iters=6):
    m = ob.modifiers.new("Remesh", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.adaptivity = 0.0
    s = ob.modifiers.new("Smooth", "LAPLACIANSMOOTH")
    s.iterations = smooth_iters
    s.lambda_factor = 0.5
    s.use_volume_preserve = True
    activate(ob)
    bpy.ops.object.modifier_apply(modifier="Remesh")
    bpy.ops.object.modifier_apply(modifier="Smooth")
    fillet(ob)
    for p in ob.data.polygons:
        p.use_smooth = True


def fillet(ob, iters=60, concave=0.6, convex=0.04):
    """Concave-first smoothing: creases where two shapes meet fill in like a sculpted fillet, convex forms keep their volume."""
    me = ob.data
    n = len(me.vertices)
    e = np.zeros(len(me.edges) * 2, dtype=np.int64)
    me.edges.foreach_get("vertices", e)
    e = e.reshape(-1, 2)
    deg = np.bincount(e.ravel(), minlength=n).astype(float)
    co = np.zeros(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    nor = np.zeros(n * 3)
    for it in range(iters):
        if it % 4 == 0:
            me.vertices.foreach_set("co", co.ravel())
            me.update()
            me.vertices.foreach_get("normal", nor)
            nv = nor.reshape(n, 3)
        acc = np.zeros((n, 3))
        np.add.at(acc, e[:, 0], co[e[:, 1]])
        np.add.at(acc, e[:, 1], co[e[:, 0]])
        d = acc / np.maximum(deg, 1)[:, None] - co
        inward = (d * nv).sum(1)
        lam = np.where(inward > 0, concave, convex)
        co += d * lam[:, None]
    me.vertices.foreach_set("co", co.ravel())
    me.update()


V = lambda x, y, z: Vector((x, y, z))

# ------------------------------------------------------------------ anatomy (y forward, z up)
SPINE = [  # y, z, half-width, half-height: tail tip -> neck
    (-7.25, 2.05, 0.05, 0.05), (-6.7, 2.2, 0.11, 0.12), (-5.9, 2.45, 0.2, 0.22), (-5.0, 2.75, 0.3, 0.34),
    (-4.1, 3.0, 0.44, 0.5), (-3.2, 3.25, 0.58, 0.66), (-2.3, 3.45, 0.72, 0.82), (-1.4, 3.6, 0.84, 0.93),
    (-0.5, 3.64, 0.88, 0.96), (0.4, 3.56, 0.96, 1.06), (1.2, 3.46, 0.9, 1.05), (1.9, 3.4, 0.76, 0.92),
    (2.5, 3.52, 0.58, 0.72), (3.0, 3.78, 0.5, 0.6), (3.45, 4.04, 0.48, 0.56),
]
SKULL = [
    (3.35, 4.14, 0.48, 0.55), (3.72, 4.14, 0.6, 0.57), (4.1, 4.06, 0.5, 0.5), (4.5, 3.99, 0.39, 0.45),
    (4.85, 3.93, 0.32, 0.41), (5.15, 3.87, 0.27, 0.35), (5.36, 3.81, 0.2, 0.27), (5.47, 3.78, 0.08, 0.12),
]
JAW = [
    (3.5, 3.44, 0.5, 0.24), (3.85, 3.41, 0.52, 0.27), (4.2, 3.42, 0.45, 0.24), (4.6, 3.45, 0.36, 0.2),
    (4.95, 3.49, 0.29, 0.16), (5.24, 3.52, 0.2, 0.12), (5.39, 3.54, 0.09, 0.07),
]
HINGE = V(0, 3.62, 3.56)


def skull_at(y):
    """Interpolated (zc, half-width, half-height) of the skull loft at y."""
    ys = [s[0] for s in SKULL]
    i = max(0, min(len(ys) - 2, int(np.searchsorted(ys, y)) - 1))
    a, b = SKULL[i], SKULL[i + 1]
    u = (y - a[0]) / (b[0] - a[0])
    return tuple(a[k] + (b[k] - a[k]) * u for k in (1, 2, 3))


def jaw_at(y):
    ys = [s[0] for s in JAW]
    i = max(0, min(len(ys) - 2, int(np.searchsorted(ys, y)) - 1))
    a, b = JAW[i], JAW[i + 1]
    u = (y - a[0]) / (b[0] - a[0])
    return tuple(a[k] + (b[k] - a[k]) * u for k in (1, 2, 3))


XL = 0.9  # leg line (half the stance width)


def leg_pts(s):
    return [
        (V(s * 0.25, -0.5, 3.65), 0.3, 0.4), (V(s * 0.55, -0.45, 3.5), 0.5, 0.68),
        (V(s * (XL - 0.06), -0.22, 3.0), 0.56, 0.7), (V(s * XL, 0.02, 2.5), 0.52, 0.6),
        (V(s * XL, 0.2, 2.12), 0.4, 0.44), (V(s * XL, 0.3, 1.9), 0.33, 0.34), (V(s * XL, 0.12, 1.55), 0.3, 0.31),
        (V(s * XL, -0.12, 1.25), 0.25, 0.26), (V(s * XL, -0.33, 0.98), 0.2, 0.21),
        (V(s * XL, -0.56, 0.72), 0.16, 0.17), (V(s * XL, -0.43, 0.45), 0.135, 0.14), (V(s * XL, -0.28, 0.17), 0.14, 0.115),
    ]


BALL = lambda s: V(s * XL, -0.28, 0.16)


def toes(s):
    b = BALL(s)
    return [  # (points, claw tip)
        ([(b, 0.13, 0.1), (V(s * XL, 0.15, 0.1), 0.095, 0.08), (V(s * XL, 0.52, 0.07), 0.065, 0.055)], V(s * XL, 0.72, 0.02)),
        ([(b + V(-s * 0.05, 0, 0), 0.11, 0.09), (V(s * (XL - 0.12), 0.1, 0.09), 0.08, 0.07), (V(s * (XL - 0.18), 0.36, 0.065), 0.055, 0.05)], V(s * (XL - 0.2), 0.53, 0.02)),
        ([(b + V(s * 0.05, 0, 0), 0.11, 0.09), (V(s * (XL + 0.13), 0.1, 0.09), 0.08, 0.07), (V(s * (XL + 0.19), 0.34, 0.065), 0.055, 0.05)], V(s * (XL + 0.22), 0.5, 0.02)),
    ]


def arm_pts(s):
    return [(V(s * 0.58, 1.72, 2.85), 0.14, 0.15), (V(s * 0.66, 1.9, 2.6), 0.11, 0.12), (V(s * 0.72, 2.07, 2.35), 0.085, 0.09),
            (V(s * 0.7, 2.3, 2.4), 0.07, 0.07), (V(s * 0.67, 2.48, 2.44), 0.06, 0.055)]


def fingers(s):
    w = V(s * 0.67, 2.48, 2.44)
    return [([(w, 0.045, 0.04), (V(s * 0.63, 2.62, 2.4), 0.032, 0.03)], V(s * 0.62, 2.72, 2.33)),
            ([(w, 0.045, 0.04), (V(s * 0.72, 2.61, 2.39), 0.03, 0.028)], V(s * 0.73, 2.7, 2.32))]


# ------------------------------------------------------------------ body
parts = [loft("Spine", [(V(0, y, z), w, h) for y, z, w, h in SPINE]),
         loft("Skull", [(V(0, y, z), w, h) for y, z, w, h in SKULL])]
claw_tips = []
for s in (1, -1):
    parts.append(loft("Leg", leg_pts(s)))
    for pts, tip in toes(s):
        parts.append(loft("Toe", pts, ring=16))
        claw_tips.append((pts[-1][0], tip, pts[-1][1] * 0.95))
    parts.append(loft("Arm", arm_pts(s), ring=16))
    for pts, tip in fingers(s):
        parts.append(loft("Finger", pts, ring=12))
        claw_tips.append((pts[-1][0], tip, pts[-1][1] * 0.95))
    # muscle masses
    parts += [
        blob("Jowl", V(s * 0.42, 3.62, 4.0), (0.12, 0.3, 0.28)),
        blob("Brow", V(s * 0.38, 3.99, 4.45), (0.15, 0.27, 0.1), (0.15, 0, 0)),
        blob("Horn", V(s * 0.42, 3.84, 4.5), (0.11, 0.12, 0.11)),
        blob("Cheek", V(s * 0.5, 3.75, 3.85), (0.14, 0.34, 0.2)),
        blob("Nasal1", V(s * 0.1, 4.55, 4.33), (0.09, 0.16, 0.06)),
        blob("Nasal2", V(s * 0.08, 4.95, 4.15), (0.07, 0.14, 0.05)),
        blob("Nostril", V(s * 0.14, 5.28, 3.98), (0.07, 0.09, 0.05)),
        blob("Shoulder", V(s * 0.45, 1.6, 3.4), (0.45, 0.6, 0.5)),
    ]
body = join(parts, "TRexBody")
remesh(body, VOXEL, 8)

jaw = join([loft("Jaw", [(V(0, y, z), w, h) for y, z, w, h in JAW])], "TRexJaw")
remesh(jaw, VOXEL * 0.8, 6)

# ------------------------------------------------------------------ teeth, claws, eyes
teeth_up, teeth_lo = [], []
for s in (1, -1):
    y = 3.98
    i = 0
    while y < 5.3:
        zc, w, h = skull_at(y)
        ln = 0.08 + 0.09 * math.sin(math.pi * min((y - 3.98) / 1.1, 1.0)) * (0.7 + 0.3 * ((i * 5 + (s > 0)) % 3) / 2)
        base = V(s * w * 0.84, y, zc - h * 0.8)
        teeth_up.append(cone("ToothU", base, base + V(s * 0.01, -0.03, -ln), 0.038 + 0.012 * (ln > 0.14), bend=0.02,
                             bend_dir=V(0, 1, 0)))
        y += 0.115 + 0.015 * ((i * 3) % 2)
        i += 1
    y = 4.02
    i = 0
    while y < 5.25:
        zc, w, h = jaw_at(y)
        ln = 0.08 + 0.06 * math.sin(math.pi * (y - 4.02) / 1.25)
        base = V(s * w * 0.7, y, zc + h * 0.72)
        teeth_lo.append(cone("ToothL", base, base + V(-s * 0.005, -0.025, ln), 0.034, bend=0.015, bend_dir=V(0, 1, 0)))
        y += 0.12
        i += 1
claws_obs = [cone("Claw", a + (b - a).normalized() * -0.04, b, r, bend=0.03, bend_dir=V(0, 0, 1)) for a, b, r in claw_tips]
teethU = join(teeth_up, "TeethUpper")
teethL = join(teeth_lo, "TeethLower")
claws = join(claws_obs, "Claws")

eyes = []
for s in (1, -1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=0.085)
    me = bpy.data.meshes.new("Eye")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    e = link(bpy.data.objects.new("Eye" + ("R" if s > 0 else "L"), me))
    e.location = V(s * 0.43, 3.98, 4.31)
    # local +Y = gaze: forward, 35 degrees outward, a little down
    e.rotation_euler = (math.radians(-6), 0, math.radians(-35 * s))
    eyes.append(e)

# ------------------------------------------------------------------ colour (vertex colours, rest-pose stable)
def hexc(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.2


def paint(ob, fn):
    me = ob.data
    n = len(me.vertices)
    co = np.zeros(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    no = np.zeros(n * 3)
    me.vertices.foreach_get("normal", no)
    no = no.reshape(n, 3)
    col = fn(co, no)
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    rgba = np.ones((n, 4))
    rgba[:, :3] = col
    attr.data.foreach_set("color", rgba.ravel())


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def vnoise(p, f, seed):
    rng = np.random.default_rng(seed)
    acc = np.zeros(len(p))
    for k in range(4):
        d = rng.normal(size=3)
        d /= np.linalg.norm(d)
        ph = rng.uniform(0, 6.28)
        acc += np.sin(p @ d * f * (1.9 ** k) + ph) / (1.6 ** k)
    return acc / 2.2


BACK, SIDE, BELLY, HEAD, DARK = hexc("2c281f"), hexc("5a4a33"), hexc("b8a27c"), hexc("5c3322"), hexc("17130f")


def trex_colour(co, no):
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    # countershade: up-facing back dark, down-facing belly pale (rest normals)
    up = smooth(-0.45, 0.45, no[:, 2])
    col = BELLY[None] * (1 - up[:, None]) + SIDE[None] * up[:, None]
    top = smooth(0.35, 0.9, no[:, 2])
    col = col * (1 - top[:, None]) + BACK[None] * top[:, None]
    # tiger-ish stripes over the back and tail, fading down the flanks
    stripe = smooth(0.25, 0.75, np.sin(y * 2.6 + 0.6 * np.sin(z * 1.7) + 0.4 * vnoise(co, 1.4, 3)) * 0.5 + 0.5)
    band = smooth(-0.1, 0.55, no[:, 2]) * (y < 3.4) * (y > -6.8)
    s = (stripe * band * 0.85)[:, None]
    col = col * (1 - s) + DARK[None] * s
    # warm red-brown head
    hd = smooth(3.1, 3.7, y)[:, None] * up[:, None]
    col = col * (1 - 0.65 * hd) + HEAD[None] * 0.65 * hd
    # darker shins and feet
    lg = smooth(1.4, 0.3, z)[:, None] * (np.abs(x) > 0.45)[:, None]
    col = col * (1 - 0.7 * lg) + DARK[None] * 0.7 * lg
    # mottling
    m = vnoise(co, 2.3, 7)[:, None]
    col = col * (1 + 0.18 * m)
    return np.clip(col, 0, 1)


paint(body, trex_colour)
paint(jaw, lambda co, no: trex_colour(co, no) * 0.95)

# ------------------------------------------------------------------ materials
def node_mat(name):
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    if nt is None:
        m.use_nodes = True
        nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    return m, nt, bsdf


def skin_material(name, dims):
    m, nt, bsdf = node_mat(name)
    L = nt.links.new
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "Col"
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sc = nt.nodes.new("ShaderNodeVectorMath")
    sc.operation = "MULTIPLY"
    sc.inputs[1].default_value = dims  # Generated (rest pose, 0..1) -> metres: the texture never swims when the rig moves
    L(tc.outputs["Generated"], sc.inputs[0])
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "F1"
    vor.inputs["Scale"].default_value = 26.0
    vor.inputs["Randomness"].default_value = 0.9
    L(sc.outputs[0], vor.inputs["Vector"])
    big = nt.nodes.new("ShaderNodeTexVoronoi")
    big.feature = "DISTANCE_TO_EDGE"
    big.inputs["Scale"].default_value = 7.0
    L(sc.outputs[0], big.inputs["Vector"])
    noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 2.2
    noi.inputs["Detail"].default_value = 6.0
    L(sc.outputs[0], noi.inputs["Vector"])
    # scales: a crevice between every scale, bigger plates on top
    cre = nt.nodes.new("ShaderNodeMapRange")
    cre.interpolation_type = "SMOOTHSTEP"
    cre.inputs["From Min"].default_value = 0.0
    cre.inputs["From Max"].default_value = 0.62
    cre.inputs["To Min"].default_value = 1.0
    cre.inputs["To Max"].default_value = 0.0  # a dome per scale
    L(vor.outputs["Distance"], cre.inputs["Value"])
    cre2 = nt.nodes.new("ShaderNodeMapRange")
    cre2.inputs["From Min"].default_value = 0.0
    cre2.inputs["From Max"].default_value = 0.08
    cre2.inputs["To Min"].default_value = 0.55
    L(big.outputs["Distance"], cre2.inputs["Value"])
    h = nt.nodes.new("ShaderNodeMath")
    h.operation = "MULTIPLY"
    L(cre.outputs[0], h.inputs[0])
    L(cre2.outputs[0], h.inputs[1])
    b1 = nt.nodes.new("ShaderNodeBump")
    b1.inputs["Strength"].default_value = 0.4
    b1.inputs["Distance"].default_value = 0.02
    L(h.outputs[0], b1.inputs["Height"])
    b2 = nt.nodes.new("ShaderNodeBump")
    b2.inputs["Strength"].default_value = 0.35
    b2.inputs["Distance"].default_value = 0.05
    L(noi.outputs["Fac"], b2.inputs["Height"])
    L(b1.outputs[0], b2.inputs["Normal"])
    L(b2.outputs[0], bsdf.inputs["Normal"])
    # colour: darken the crevices
    dk = nt.nodes.new("ShaderNodeMix")
    dk.data_type = "RGBA"
    dk.blend_type = "MULTIPLY"
    L(h.outputs[0], dk.inputs["Factor"])
    dk.inputs["Factor"].default_value = 1.0
    cav = nt.nodes.new("ShaderNodeMapRange")
    cav.inputs["To Min"].default_value = 0.8
    cav.inputs["To Max"].default_value = 1.0
    L(h.outputs[0], cav.inputs["Value"])
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "SCALE"
    L(attr.outputs["Color"], mul.inputs[0])
    L(cav.outputs[0], mul.inputs["Scale"])
    L(mul.outputs[0], bsdf.inputs["Base Color"])
    nt.nodes.remove(dk)
    rr = nt.nodes.new("ShaderNodeMapRange")
    rr.inputs["To Min"].default_value = 0.92
    rr.inputs["To Max"].default_value = 0.74
    L(h.outputs[0], rr.inputs["Value"])
    L(rr.outputs[0], bsdf.inputs["Roughness"])
    bsdf.inputs["Specular IOR Level"].default_value = 0.35
    bsdf.inputs["Subsurface Weight"].default_value = 0.04
    bsdf.inputs["Subsurface Radius"].default_value = (0.3, 0.12, 0.08)
    return m


def flat_material(name, rgb, rough, coat=0.0, spec=0.5):
    m, nt, bsdf = node_mat(name)
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Specular IOR Level"].default_value = spec
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.03
    return m


def eye_material():
    m, nt, bsdf = node_mat("TRexEye")
    L = nt.links.new
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    L(tc.outputs["Object"], sep.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -0.085
    mr.inputs["From Max"].default_value = 0.085
    L(sep.outputs["Y"], mr.inputs["Value"])
    L(mr.outputs[0], ramp.inputs["Fac"])
    els = ramp.color_ramp.elements
    els[0].position = 0.0
    els[0].color = (0.02, 0.015, 0.01, 1)
    els[1].position = 0.86
    els[1].color = (0.55, 0.3, 0.05, 1)
    e = els.new(0.955)
    e.color = (0.85, 0.55, 0.12, 1)
    e2 = els.new(0.965)
    e2.color = (0.01, 0.01, 0.01, 1)
    els[-1].position = 1.0
    els[-1].color = (0.0, 0.0, 0.0, 1)
    L(ramp.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.25
    bsdf.inputs["Coat Weight"].default_value = 1.0
    bsdf.inputs["Coat Roughness"].default_value = 0.02
    return m


def bbox_dims(ob):
    co = np.array([v.co[:] for v in ob.data.vertices])
    return tuple((co.max(0) - co.min(0)).tolist())


body.data.materials.append(skin_material("TRexSkin", bbox_dims(body)))
mouth = flat_material("TRexMouth", (0.32, 0.07, 0.07), 0.45)
body.data.materials.append(mouth)
jaw.data.materials.append(skin_material("TRexSkinJaw", bbox_dims(jaw)))
jaw.data.materials.append(mouth)
# mouth lining: the skull's underside inside the lips, the jaw's top inside the lips
for ob, sign in ((body, -1), (jaw, 1)):
    me = ob.data
    for p in me.polygons:
        c = p.center
        if c.y < 3.55 or c.y > 5.42:
            continue
        zc, w, h = (skull_at if sign < 0 else jaw_at)(min(max(c.y, 3.4), 5.4))
        if p.normal.z * sign > 0.55 and abs(c.x) < w * 0.62 and (c.z < zc if sign < 0 else c.z > zc):
            p.material_index = 1
teethU.data.materials.append(flat_material("Tooth", (0.78, 0.72, 0.58), 0.38))
teethL.data.materials.append(teethU.data.materials[0])
claws.data.materials.append(flat_material("Claw", (0.06, 0.05, 0.045), 0.42))
for e in eyes:
    e.data.materials.append(eye_material())
for ob in (teethU, teethL, claws):
    for p in ob.data.polygons:
        p.use_smooth = True

# ------------------------------------------------------------------ armature
arm_data = bpy.data.armatures.new("Rig")
rig = link(bpy.data.objects.new("Rig", arm_data))
activate(rig)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None, connect=False, deform=True):
    b = eb.new(name)
    b.head, b.tail = head, tail
    b.roll = 0
    if parent:
        b.parent = eb[parent]
        b.use_connect = connect
    b.use_deform = deform
    return b


bone("Root", V(0, -0.4, 0), V(0, 0.6, 0), deform=False)
bone("Hips", V(0, -0.5, 3.5), V(0, 0.4, 3.45), "Root")
bone("Spine1", V(0, 0.4, 3.45), V(0, 1.4, 3.36), "Hips", True)
bone("Spine2", V(0, 1.4, 3.36), V(0, 2.3, 3.4), "Spine1", True)
bone("Neck1", V(0, 2.3, 3.4), V(0, 2.95, 3.72), "Spine2", True)
bone("Neck2", V(0, 2.95, 3.72), V(0, 3.5, 4.05), "Neck1", True)
bone("Head", V(0, 3.5, 4.05), V(0, 5.3, 3.85), "Neck2", True)
bone("Jaw", HINGE, V(0, 5.3, 3.52), "Head")
tail = [V(0, -0.5, 3.5), V(0, -1.6, 3.55), V(0, -2.7, 3.42), V(0, -3.8, 3.12), V(0, -4.9, 2.8), V(0, -6.0, 2.43), V(0, -7.2, 2.06)]
for i in range(6):
    bone(f"Tail{i + 1}", tail[i], tail[i + 1], "Hips" if i == 0 else f"Tail{i}", i > 0)
for s, sx in ((1, "R"), (-1, "L")):
    bone("Thigh" + sx, V(s * 0.75, -0.35, 3.25), V(s * XL, 0.3, 1.92), "Hips")
    bone("Shin" + sx, V(s * XL, 0.3, 1.92), V(s * XL, -0.56, 0.72), "Thigh" + sx, True)
    bone("Meta" + sx, V(s * XL, -0.56, 0.72), BALL(s), "Shin" + sx, True)
    bone("Toe" + sx, BALL(s), BALL(s) + V(0, 0.75, 0), "Meta" + sx, True)
    bone("Arm" + sx, V(s * 0.6, 1.78, 2.8), V(s * 0.72, 2.07, 2.35), "Spine2")
    bone("Forearm" + sx, V(s * 0.72, 2.07, 2.35), V(s * 0.67, 2.48, 2.44), "Arm" + sx, True)
    bone("Hand" + sx, V(s * 0.67, 2.48, 2.44), V(s * 0.67, 2.7, 2.35), "Forearm" + sx, True)
    bone("FootIK" + sx, BALL(s), BALL(s) + V(0, 0.75, 0), deform=False)
    bone("Pole" + sx, V(s * XL, 3.2, 1.92), V(s * XL, 3.6, 1.92), "Root", deform=False)
bpy.ops.object.mode_set(mode="OBJECT")

# ------------------------------------------------------------------ skinning
def parent_rig(ob, auto=True):
    activate(ob)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO" if auto else "ARMATURE_NAME")


arm_data.bones["Jaw"].use_deform = False  # the skull belongs to Head; the lower jaw is its own mesh on the Jaw bone
parent_rig(body, True)
arm_data.bones["Jaw"].use_deform = True
# the jaw rides the Jaw bone alone, rigid
for ob, bn in ((jaw, "Jaw"), (teethL, "Jaw"), (teethU, "Head"), (eyes[0], "Head"), (eyes[1], "Head")):
    m = ob.matrix_world.copy()
    ob.parent = rig
    ob.parent_type = "BONE"
    ob.parent_bone = bn
    ob.matrix_world = m
# claws: rigid per nearest toe / hand bone
cv = claws.data
grp = {}
for p in cv.polygons:
    pass
activate(claws)
names = ["Toe", "Hand"]
co = np.array([v.co[:] for v in cv.vertices])
for sx in ("R", "L"):
    for n in names:
        grp[n + sx] = claws.vertex_groups.new(name=n + sx)
for i, c in enumerate(co):
    sx = "R" if c[0] > 0 else "L"
    n = "Hand" if c[2] > 1.5 else "Toe"
    grp[n + sx].add([i], 1.0, "REPLACE")
claws.parent = rig
mod = claws.modifiers.new("Armature", "ARMATURE")
mod.object = rig

# body sanity: every vertex must have weight; jaw-area verts of the body must not follow Jaw (it has no mesh there)
vg_jaw = body.vertex_groups.get("Jaw")
if vg_jaw:
    body.vertex_groups.remove(vg_jaw)

# ------------------------------------------------------------------ IK
activate(rig)
bpy.ops.object.mode_set(mode="POSE")
pbs = rig.pose.bones
for sx in ("R", "L"):
    ik = pbs["Meta" + sx].constraints.new("IK")
    ik.target = rig
    ik.subtarget = "FootIK" + sx
    ik.pole_target = rig
    ik.pole_subtarget = "Pole" + sx
    ik.chain_count = 3
    ik.pole_angle = math.radians(-90)
    cr = pbs["Toe" + sx].constraints.new("COPY_ROTATION")
    cr.target = rig
    cr.subtarget = "FootIK" + sx
for pb in pbs:
    pb.rotation_mode = "QUATERNION"
bpy.ops.object.mode_set(mode="OBJECT")

print("BUILD OK", len(body.data.vertices), "body verts", len(jaw.data.vertices), "jaw verts")
sys.path.insert(0, HERE)
import trex_anim  # noqa: E402  (the clips; kept apart so they can be re-keyed without rebuilding the mesh)

trex_anim.make_all(rig)
bpy.ops.wm.save_as_mainfile(filepath=OUT)
print("SAVED", OUT)
