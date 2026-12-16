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
VOXEL = 0.022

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


def loft(name, pts, ring=28, cap=True, prof=None):
    """pts: list of (Vector centre, half-width, half-height). Rings swept along the polyline: ellipses, or the
    cross-section prof(theta) -> (x, z) in unit space (boxy skull / jaw sections)."""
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
            cx, cz = prof(th) if prof else (math.cos(th), math.sin(th))
            verts.append(bm.verts.new(p + side * (w * cx) + nrm * (h * cz)))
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

# ------------------------------------------------------------------ anatomy (y forward, z up) - semi-realistic pass v2
# Proportions from Tyrannosaurus skeletal reconstructions: a deep, broad-backed skull (~1/8 of body length, eyes facing
# forward), a thick S-curved neck, a deep barrel chest, very heavy drumstick thighs and a long tail held level.
SPINE = [  # y, z, half-width, half-height: tail tip -> neck
    (-7.25, 2.05, 0.05, 0.05), (-6.7, 2.2, 0.1, 0.11), (-5.9, 2.45, 0.18, 0.21), (-5.0, 2.78, 0.27, 0.32),
    (-4.1, 3.05, 0.39, 0.45), (-3.2, 3.3, 0.53, 0.6), (-2.3, 3.5, 0.69, 0.78), (-1.4, 3.62, 0.83, 0.92),
    (-0.5, 3.64, 0.88, 0.97), (0.4, 3.53, 0.98, 1.12), (1.2, 3.44, 0.93, 1.1), (1.9, 3.42, 0.8, 0.95),
    (2.5, 3.56, 0.66, 0.8), (3.0, 3.8, 0.58, 0.68), (3.45, 4.05, 0.53, 0.62),
]
SKULL = [
    (3.35, 4.16, 0.52, 0.56), (3.72, 4.15, 0.66, 0.58), (4.1, 4.06, 0.54, 0.51), (4.5, 3.99, 0.41, 0.46),
    (4.85, 3.93, 0.33, 0.42), (5.15, 3.87, 0.28, 0.36), (5.36, 3.81, 0.21, 0.28), (5.47, 3.78, 0.09, 0.13),
]
JAW = [
    (3.5, 3.46, 0.4, 0.23), (3.85, 3.44, 0.4, 0.25), (4.2, 3.45, 0.33, 0.22), (4.6, 3.48, 0.26, 0.19),
    (4.95, 3.51, 0.21, 0.16), (5.24, 3.53, 0.16, 0.12), (5.39, 3.55, 0.08, 0.07),
]
HINGE = V(0, 3.62, 3.56)


def skull_prof(th):
    """a tall rounded trapezoid: flat cheeks, narrower top (the skull's nasal ridge), boxier than an ellipse"""
    c, sn = math.cos(th), math.sin(th)
    x = math.copysign(abs(c) ** 0.75, c) * (1 - 0.32 * max(sn, 0.0) ** 1.6)
    return x, math.copysign(abs(sn) ** 0.9, sn)


def jaw_prof(th):
    """flat-sided lower jaw, narrowing to a keel underneath"""
    c, sn = math.cos(th), math.sin(th)
    x = math.copysign(abs(c) ** 0.8, c) * (1 - 0.25 * max(-sn, 0.0) ** 1.5)
    return x, math.copysign(abs(sn) ** 0.9, sn)


def skull_x(y, z):
    """half-width of the skull loft surface at (y, z)"""
    zc, w, h = interp(SKULL, y)
    u = min(abs(z - zc) / h, 0.999)
    sn = u ** (1 / 0.9)
    x = (1 - sn * sn) ** 0.5
    return w * x ** 0.75 * (1 - 0.32 * sn ** 1.6 if z > zc else 1.0)


_EY, _EZ = 3.99, 4.3
EYE = lambda s: V(s * (skull_x(_EY, _EZ) - 0.03), _EY, _EZ)
EYE_R = 0.088
EYE_OUT = 55  # degrees the gaze turns out from straight ahead, so the iris reads from the side  # the eyeball bulges out of the skull side, under the brow


def interp(table, y):
    ys = [r[0] for r in table]
    i = max(0, min(len(ys) - 2, int(np.searchsorted(ys, y)) - 1))
    a, b = table[i], table[i + 1]
    u = min(max((y - a[0]) / (b[0] - a[0]), 0.0), 1.0)
    return tuple(a[k] + (b[k] - a[k]) * u for k in (1, 2, 3))


skull_at = lambda y: interp(SKULL, y)
jaw_at = lambda y: interp(JAW, y)
spine_at = lambda y: interp(SPINE, y)

XL = 0.9  # leg line (half the stance width)


def leg_pts(s):
    return [
        (V(s * 0.25, -0.5, 3.65), 0.3, 0.4), (V(s * 0.55, -0.45, 3.5), 0.52, 0.7),
        (V(s * (XL - 0.06), -0.22, 3.0), 0.6, 0.74), (V(s * XL, 0.02, 2.5), 0.55, 0.62),
        (V(s * XL, 0.2, 2.12), 0.41, 0.45), (V(s * XL, 0.3, 1.9), 0.33, 0.34), (V(s * XL, 0.12, 1.55), 0.31, 0.32),
        (V(s * XL, -0.12, 1.25), 0.25, 0.26), (V(s * XL, -0.33, 0.98), 0.19, 0.2),
        (V(s * XL, -0.56, 0.72), 0.15, 0.16), (V(s * XL, -0.43, 0.45), 0.13, 0.135), (V(s * XL, -0.28, 0.17), 0.14, 0.115),
    ]


BALL = lambda s: V(s * XL, -0.28, 0.16)


def toes(s):
    b = BALL(s)
    return [  # (points, claw tip)
        ([(b, 0.13, 0.1), (V(s * XL, 0.15, 0.1), 0.1, 0.085), (V(s * XL, 0.52, 0.075), 0.07, 0.06)], V(s * XL, 0.72, 0.02)),
        ([(b + V(-s * 0.05, 0, 0), 0.11, 0.09), (V(s * (XL - 0.12), 0.1, 0.09), 0.085, 0.075), (V(s * (XL - 0.18), 0.36, 0.07), 0.06, 0.055)], V(s * (XL - 0.2), 0.53, 0.02)),
        ([(b + V(s * 0.05, 0, 0), 0.11, 0.09), (V(s * (XL + 0.13), 0.1, 0.09), 0.085, 0.075), (V(s * (XL + 0.19), 0.34, 0.07), 0.06, 0.055)], V(s * (XL + 0.22), 0.5, 0.02)),
    ]


def arm_pts(s):
    return [(V(s * 0.58, 1.72, 2.85), 0.15, 0.16), (V(s * 0.66, 1.9, 2.6), 0.12, 0.13), (V(s * 0.72, 2.07, 2.35), 0.085, 0.09),
            (V(s * 0.7, 2.3, 2.4), 0.08, 0.075), (V(s * 0.67, 2.48, 2.44), 0.07, 0.065)]


def fingers(s):
    w = V(s * 0.67, 2.48, 2.44)
    # thick enough to survive the 5 cm voxel cage, or the claws float off the hand
    return [([(w, 0.06, 0.055), (V(s * 0.63, 2.62, 2.4), 0.05, 0.046)], V(s * 0.62, 2.74, 2.33)),
            ([(w, 0.06, 0.055), (V(s * 0.73, 2.61, 2.39), 0.048, 0.045)], V(s * 0.74, 2.72, 2.32))]


def on_back(y, x_off, sink=0.03):
    """a point on the top of the body / neck at y, x_off to the side"""
    zc, w, h = spine_at(y) if y < 3.3 else skull_at(y)
    u = min(abs(x_off) / max(w, 1e-3), 0.95)
    return V(x_off, y, zc + h * math.sqrt(1 - u * u) - sink)


# ------------------------------------------------------------------ body (high-res sculpt)
parts = [loft("Spine", [(V(0, y, z), w, h) for y, z, w, h in SPINE]),
         loft("Skull", [(V(0, y, z), w, h) for y, z, w, h in SKULL], ring=40, prof=skull_prof)]
claw_tips = []
rng = np.random.default_rng(11)
for s in (1, -1):
    parts.append(loft("Leg", leg_pts(s)))
    for pts, tip in toes(s):
        parts.append(loft("Toe", pts, ring=16))
        claw_tips.append((pts[-1][0], tip, pts[-1][1] * 0.95))
    parts.append(loft("Arm", arm_pts(s), ring=16))
    for pts, tip in fingers(s):
        parts.append(loft("Finger", pts, ring=12))
        claw_tips.append((pts[-1][0], tip, pts[-1][1] * 0.95))
    e = EYE(s)
    parts += [
        # skull: jaw muscles behind the eye, brow + postorbital boss over it, lacrimal ridge in front, cheek (jugal)
        blob("Jowl", V(s * 0.46, 3.6, 4.02), (0.14, 0.32, 0.3)),
        blob("Brow", e + V(-s * 0.01, -0.02, 0.115), (0.11, 0.24, 0.065), (0.12, 0, 0)),
        blob("Postorbital", e + V(-s * 0.05, -0.17, 0.13), (0.09, 0.1, 0.09)),
        blob("Lacrimal", V(s * 0.29, 4.24, 4.44), (0.09, 0.2, 0.07), (0.1, 0, 0)),
        blob("Cheek", V(s * 0.52, 3.75, 3.86), (0.13, 0.36, 0.19)),
        # upper lip: a slim lip line over the tooth row
        *[blob("Lip", V(s * skull_at(y)[1] * 0.7, y, skull_at(y)[0] - skull_at(y)[2] * 0.82), (0.05, 0.12, 0.06))
          for y in np.arange(3.9, 5.36, 0.1)],
        # body muscles: shoulder, quadriceps + hamstring on the thigh, calf, the tail-pulling caudofemoralis
        blob("Shoulder", V(s * 0.47, 1.62, 3.4), (0.45, 0.6, 0.5)),
        blob("Quad", V(s * (XL + 0.1), 0.12, 2.75), (0.22, 0.34, 0.62), (0.4, 0, 0)),
        blob("Hamstring", V(s * (XL + 0.05), -0.48, 2.95), (0.24, 0.34, 0.6), (0.2, 0, 0)),
        blob("Calf", V(s * (XL + 0.02), -0.02, 1.42), (0.2, 0.28, 0.42), (-0.6, 0, 0)),
        blob("Caudofemoralis", V(s * 0.4, -1.4, 3.2), (0.32, 1.05, 0.5), (0.05, 0, 0)),
        blob("Throat", V(s * 0.15, 3.05, 3.28), (0.3, 0.55, 0.24), (-0.35, 0, 0)),
    ]
    # eyelid rim: a ring of small blobs round the socket
    for k in range(12):
        a = 2 * math.pi * k / 12
        # a rim round the visible front of the eyeball: ring perpendicular to the gaze (eye local +Y)
        off = V(math.cos(a) * (EYE_R + 0.012), EYE_R * 0.45, math.sin(a) * (EYE_R + 0.012))
        off.rotate(Euler((0, 0, -math.radians(EYE_OUT) * s)))
        parts.append(blob("Lid", e + off, (0.03, 0.03, 0.026)))
    # rugose bumps along the snout top and over the eye
    for k in range(26):
        y = rng.uniform(4.05, 5.2)
        x = s * rng.uniform(0.04, 0.22)
        parts.append(blob("Rugose", on_back(y, x, 0.02), (0.035 + rng.uniform(0, 0.03),) * 2 + (0.025,)))
# two rows of osteoderm scutes down the neck, back and tail
for side in (-1, 1):
    y = 3.2
    while y > -5.6:
        x = side * (0.1 + 0.04 * math.sin(y * 3.1))
        sz = 0.05 + 0.03 * min(1.0, max(0.0, (y + 5.6) / 4.0))
        parts.append(blob("Scute", on_back(y, x, 0.01), (sz * 0.9, sz * 1.3, sz * 0.7)))
        y -= 0.17 + 0.02 * math.sin(y * 7.0)
parts.append(blob("NeckTop", V(0, 2.8, 4.05), (0.42, 0.6, 0.32), (-0.45, 0, 0)))
hi = join(parts, "TRexBodyHi")
remesh(hi, VOXEL, 8)

jaw_hi = join([loft("Jaw", [(V(0, y, z), w, h) for y, z, w, h in JAW], ring=36, prof=jaw_prof)] +
              [blob("LipL", V(s * jaw_at(y)[1] * 0.6, y, jaw_at(y)[0] + jaw_at(y)[2] * 0.8), (0.035, 0.12, 0.04))
               for s in (1, -1) for y in np.arange(3.9, 5.3, 0.1)] +
              [blob("Chin", V(0, 4.15, 3.3), (0.2, 0.5, 0.07))], "TRexJawHi")
remesh(jaw_hi, VOXEL * 0.8, 6)


def wrinkle(ob):
    """sculpted skin folds: rings across the throat, folds behind the arm and over the knees + a soft organic wobble"""
    me = ob.data
    n = len(me.vertices)
    co = np.zeros(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    no = np.zeros(n * 3)
    me.vertices.foreach_get("normal", no)
    no = no.reshape(n, 3)
    x, y, z = co.T
    warp = vnoise(co, 3.0, 21) * 0.4
    throat = smooth(2.0, 2.4, y) * smooth(3.7, 3.3, y) * smooth(0.0, -0.5, no[:, 2])
    folds = smooth(0.55, 1.0, np.sin(y * 2 * math.pi / 0.16 + warp * 6) * 0.5 + 0.5) * throat
    flank = smooth(1.2, 1.5, y) * smooth(2.3, 1.9, y) * smooth(2.4, 2.9, z) * smooth(3.6, 3.2, z) * (np.abs(x) > 0.5)
    folds += 0.6 * smooth(0.6, 1.0, np.sin((y + 0.3 * z) * 2 * math.pi / 0.22 + warp * 5) * 0.5 + 0.5) * flank
    knee = np.exp(-((y - 0.25) ** 2 + (z - 1.95) ** 2) / 0.09) * (np.abs(x) > 0.6)
    folds += 0.7 * smooth(0.5, 1.0, np.sin(z * 2 * math.pi / 0.12 + warp * 4) * 0.5 + 0.5) * knee
    d = -0.022 * folds + 0.012 * vnoise(co, 1.6, 23) + 0.006 * vnoise(co, 6.5, 24)
    if ob.name.startswith("TRexBody"):
        side = np.abs(x)
        g = lambda yc, zc, ry, rz: np.exp(-(((y - yc) / ry) ** 2 + ((z - zc) / rz) ** 2))
        d -= 0.055 * g(5.27, 3.97, 0.075, 0.045) * (side > 0.08) * (no[:, 0] * np.sign(x) > 0.2)   # nostrils
        d -= 0.03 * g(4.58, 4.06, 0.28, 0.12) * (side > 0.2) * (no[:, 0] * np.sign(x) > 0.3)       # antorbital hollow
        d -= 0.02 * g(3.72, 4.2, 0.14, 0.12) * (side > 0.3) * (no[:, 0] * np.sign(x) > 0.3)        # behind the eye
    co += no * d[:, None]
    me.vertices.foreach_set("co", co.ravel())
    me.update()


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def vnoise(p, f, seed):
    rng_ = np.random.default_rng(seed)
    acc = np.zeros(len(p))
    for k in range(4):
        d = rng_.normal(size=3)
        d /= np.linalg.norm(d)
        ph = rng_.uniform(0, 6.28)
        acc += np.sin(p @ d * f * (1.9 ** k) + ph) / (1.6 ** k)
    return acc / 2.2


wrinkle(hi)
wrinkle(jaw_hi)


# ------------------------------------------------------------------ clean all-quad skin over the sculpt (Rook's all-quad rule)
def retopo(src, name, voxel):
    """all-quad cage: a coarse voxel remesh of the sculpt (QuadriFlow collapsed the mid-tail into a few long faces)"""
    ob = src.copy()
    ob.data = src.data.copy()
    ob.name = name
    ob.data.name = name
    link(ob)
    activate(ob)
    m = ob.modifiers.new("Cage", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.adaptivity = 0.0
    bpy.ops.object.modifier_apply(modifier="Cage")
    assert all(len(p.vertices) == 4 for p in ob.data.polygons), "cage must be all quads"
    for p in ob.data.polygons:
        p.use_smooth = True
    # UVs: angle-limited islands, seams from the islands (the lightkit painter reads seams)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.004, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.seams_from_islands()
    bpy.ops.uv.pack_islands(rotate=True, margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    # the render copy follows the sculpt: subdivide, then snap onto the high-res surface
    sd = ob.modifiers.new("Subsurf", "SUBSURF")
    sd.levels, sd.render_levels = 1, 2
    sw = ob.modifiers.new("Sculpt", "SHRINKWRAP")
    sw.target = src
    sw.wrap_method = "NEAREST_SURFACEPOINT"
    src.hide_render = True
    src.hide_set(True)
    return ob


body = retopo(hi, "TRexBody", 0.05)
jaw = retopo(jaw_hi, "TRexJaw", 0.035)

# ------------------------------------------------------------------ teeth (hidden behind the lips when shut), claws, eyes
teeth_up, teeth_lo = [], []
for s in (1, -1):
    y, i = 3.98, 0
    while y < 5.3:
        zc, w, h = skull_at(y)
        ln = 0.1 + 0.08 * math.sin(math.pi * min((y - 3.98) / 1.1, 1.0)) * (0.7 + 0.3 * ((i * 5 + (s > 0)) % 3) / 2)
        base = V(s * w * 0.66, y, zc - h * 0.68)
        teeth_up.append(cone("ToothU", base, base + V(s * 0.012, -0.03, -ln), 0.04 + 0.01 * (ln > 0.15), bend=0.02,
                             bend_dir=V(0, 1, 0)))
        y += 0.115 + 0.015 * ((i * 3) % 2)
        i += 1
    y = 4.02
    while y < 5.25:
        zc, w, h = jaw_at(y)
        ln = 0.08 + 0.05 * math.sin(math.pi * (y - 4.02) / 1.25)
        base = V(s * w * 0.66, y, zc + h * 0.55)
        teeth_lo.append(cone("ToothL", base, base + V(-s * 0.005, -0.025, ln), 0.034, bend=0.015, bend_dir=V(0, 1, 0)))
        y += 0.12
claws_obs = [cone("Claw", a + (b - a).normalized() * -0.04, b, r, bend=0.03, bend_dir=V(0, 0, 1)) for a, b, r in claw_tips]
teethU = join(teeth_up, "TeethUpper")
teethL = join(teeth_lo, "TeethLower")
claws = join(claws_obs, "Claws")

eyes = []
for s in (1, -1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=EYE_R)
    me = bpy.data.meshes.new("Eye")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    e = link(bpy.data.objects.new("Eye" + ("R" if s > 0 else "L"), me))
    e.location = EYE(s)
    e.rotation_euler = (math.radians(-6), 0, math.radians(-EYE_OUT * s))  # local +Y = gaze
    eyes.append(e)

# ------------------------------------------------------------------ paint: Rook's lightkit painter (AO + tonal ramp) + dino markings
sys.path.insert(0, os.path.normpath(os.path.join(HERE, "..", "..", "kit")))
import lightkit as LK  # noqa: E402


def cells(P, freq, seed):
    """3D cellular noise (F1, F2) for scale patterns, chunked numpy"""
    rng_ = np.random.default_rng(seed)
    jit = rng_.random((64, 64, 64, 3))
    q = P * freq
    f1 = np.full(len(q), 9.0)
    f2 = np.full(len(q), 9.0)
    base = np.floor(q).astype(np.int64)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = base + np.array((dx, dy, dz))
                j = jit[c[:, 0] % 64, c[:, 1] % 64, c[:, 2] % 64]
                d = np.linalg.norm(c + j - q, axis=1)
                f2 = np.where(d < f1, f1, np.minimum(f2, d))
                f1 = np.minimum(f1, d)
    return f1, f2


def scale_relief(P, N):
    """height 0..1: small pebbly scales everywhere, bigger plates on the back and snout, keratin plates on the feet"""
    f1, f2 = cells(P, (26.0 + 28.0 * smooth(3.3, 3.8, P[:, 1]))[:, None], 31)
    small = smooth(0.0, 0.35, f2 - f1)                       # 1 inside a scale, 0 in the crevice
    small = small * (0.85 + 0.15 * smooth(0.5, 0.0, f1))
    g1, g2 = cells(P, 9.0, 32)
    big = smooth(0.0, 0.25, g2 - g1)
    top = smooth(0.2, 0.8, N[:, 2])
    head = smooth(3.4, 3.8, P[:, 1]) * top
    feet = smooth(0.9, 0.5, P[:, 2]) * (np.abs(P[:, 0]) > 0.4)
    h = small * (1 - 0.6 * np.maximum(top * 0.5, head)) + big * np.maximum(top * 0.5, head) * 0.9
    k1, k2 = cells(P * np.array((1.0, 0.5, 1.0)), 12.0, 33)
    h = h * (1 - feet) + smooth(0.0, 0.2, k2 - k1) * feet
    return np.clip(h, 0, 1)


def dino_colour(ctx):
    P, N, ao = ctx["P"], ctx["N"], ctx["ao"]
    x, y, z = P.T
    C = lambda *c: np.array(c)
    belly, flank, back, saddle = C(0.56, 0.47, 0.34), C(0.33, 0.27, 0.17), C(0.18, 0.15, 0.1), C(0.09, 0.075, 0.055)
    up = smooth(-0.55, 0.35, N[:, 2] + 0.25 * (vnoise(P, 0.8, 41)))
    col = belly * (1 - up[:, None]) + flank * up[:, None]
    top = smooth(0.25, 0.85, N[:, 2] + 0.2 * vnoise(P, 1.1, 42))
    col = col * (1 - top[:, None]) + back * top[:, None]
    # broken dorsal saddles across the back and tail
    band = np.sin(y * 2.3 + 0.9 * vnoise(P, 0.9, 43) + 0.5 * np.sin(z * 1.3)) * 0.5 + 0.5
    br = smooth(0.55, 0.8, band) * smooth(-0.05, 0.5, N[:, 2]) * (y < 3.2) * smooth(-6.9, -6.0, y)
    br = br * smooth(0.25, 0.55, vnoise(P, 3.2, 44) * 0.5 + 0.5 + 0.3)
    col = col * (1 - 0.8 * br[:, None]) + saddle * 0.8 * br[:, None]
    # head: warm rust on top, dark mask round the eyes, pale lip line and throat
    hd = smooth(3.25, 3.7, y)
    col = col * (1 - 0.55 * (hd * top)[:, None]) + C(0.42, 0.24, 0.15) * 0.55 * (hd * top)[:, None]
    for s in (1, -1):
        e = np.array(EYE(s))
        m = np.exp(-np.sum((P - e) ** 2 * np.array((4, 1.2, 4)), 1) / 0.03)
        col = col * (1 - 0.6 * m[:, None]) + C(0.1, 0.08, 0.06) * 0.6 * m[:, None]
    lip = hd * np.exp(-((z - (np.interp(y, [r[0] for r in SKULL], [r[1] - r[3] * 0.82 for r in SKULL]))) ** 2) / 0.004)
    col = col * (1 - 0.5 * lip[:, None]) + C(0.6, 0.53, 0.42) * 0.5 * lip[:, None]
    # dark weathered shins and feet, dusty at the bottom
    lg = smooth(1.5, 0.6, z) * (np.abs(x) > 0.45)
    col = col * (1 - 0.75 * lg[:, None]) + C(0.17, 0.15, 0.12) * 0.75 * lg[:, None]
    dust = smooth(0.35, 0.05, z)
    col = col * (1 - 0.45 * dust[:, None]) + C(0.5, 0.44, 0.35) * 0.45 * dust[:, None]
    # scales: crevices darker, scale tops a touch lighter; mottling
    h = scale_relief(P, N)
    col = col * (0.8 + 0.24 * h)[:, None]
    # nostrils: dark
    for s in (1, -1):
        m = np.exp(-np.sum((P - np.array((s * 0.19, 5.27, 3.97))) ** 2 * np.array((3, 1, 2.5)), 1) / 0.004)
        col = col * (1 - 0.8 * m[:, None]) + C(0.04, 0.03, 0.025) * 0.8 * m[:, None]
    col = col * (1 + 0.16 * vnoise(P, 2.4, 45))[:, None] * (1 + 0.06 * vnoise(P, 9.0, 46))[:, None]
    return np.clip(col, 0.02, 1)


def height_paint(ctx):
    return np.repeat(scale_relief(ctx["P"], ctx["N"])[:, None], 3, 1)


def paint(ob, size, png, custom, glow=False):
    me = ob.data
    R = me.attributes.new("region", "INT", "FACE")
    Pt = me.attributes.new("part", "INT", "FACE")
    reg_id = LK.REGION_NAMES.index("BS")  # any CUSTOM-kind region: the custom hook paints everything
    R.data.foreach_set("value", [reg_id] * len(me.polygons))
    Pt.data.foreach_set("value", [0] * len(me.polygons))
    ob["grain"] = [[0.0, 1.0, 0.0]]
    img, stats, _, _ = LK.paint_map(ob, size, png, ao_dist=0.9, ao_s=0.0 if glow else 0.55, edge_s=0.0, glow=glow,
                                    custom=custom, ss=1, bleed=10)
    print("PAINT", os.path.basename(png), {k: stats[k] for k in ("coverage", "islands", "lum_min")})
    return img


TEX = os.path.join(HERE, "tex")
os.makedirs(TEX, exist_ok=True)
col_body = paint(body, 2048, os.path.join(TEX, "TRex_Color.png"), dino_colour)
hgt_body = paint(body, 2048, os.path.join(TEX, "TRex_Height.png"), height_paint, glow=True)
col_jaw = paint(jaw, 1024, os.path.join(TEX, "TRexJaw_Color.png"), dino_colour)
hgt_jaw = paint(jaw, 1024, os.path.join(TEX, "TRexJaw_Height.png"), height_paint, glow=True)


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


def skin_material(name, col_img, hgt_img):
    m, nt, bsdf = node_mat(name)
    L = nt.links.new
    ci = nt.nodes.new("ShaderNodeTexImage")
    ci.image = col_img
    hi_ = nt.nodes.new("ShaderNodeTexImage")
    hi_.image = hgt_img
    hi_.image.colorspace_settings.name = "Non-Color"
    L(ci.outputs["Color"], bsdf.inputs["Base Color"])
    b1 = nt.nodes.new("ShaderNodeBump")
    b1.inputs["Strength"].default_value = 0.55
    b1.inputs["Distance"].default_value = 0.012
    L(hi_.outputs["Color"], b1.inputs["Height"])
    noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 60.0
    noi.inputs["Detail"].default_value = 8.0
    b2 = nt.nodes.new("ShaderNodeBump")
    b2.inputs["Strength"].default_value = 0.15
    b2.inputs["Distance"].default_value = 0.004
    L(noi.outputs["Fac"], b2.inputs["Height"])
    L(b1.outputs["Normal"], b2.inputs["Normal"])
    L(b2.outputs["Normal"], bsdf.inputs["Normal"])
    # scale tops a little glossier than the crevices: dry skin, not plastic
    rr = nt.nodes.new("ShaderNodeMapRange")
    rr.inputs["To Min"].default_value = 0.86
    rr.inputs["To Max"].default_value = 0.62
    L(hi_.outputs["Color"], rr.inputs["Value"])
    L(rr.outputs[0], bsdf.inputs["Roughness"])
    bsdf.inputs["Specular IOR Level"].default_value = 0.4
    bsdf.inputs["Subsurface Weight"].default_value = 0.05
    bsdf.inputs["Subsurface Radius"].default_value = (0.25, 0.1, 0.06)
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
    mr.inputs["From Min"].default_value = -EYE_R
    mr.inputs["From Max"].default_value = EYE_R
    L(sep.outputs["Y"], mr.inputs["Value"])
    L(mr.outputs[0], ramp.inputs["Fac"])
    els = ramp.color_ramp.elements
    els[0].position = 0.0
    els[0].color = (0.02, 0.015, 0.01, 1)
    els[1].position = 0.55
    els[1].color = (0.05, 0.03, 0.01, 1)
    e = els.new(0.72)
    e.color = (0.3, 0.14, 0.02, 1)
    e3 = els.new(0.86)
    e3.color = (0.5, 0.28, 0.05, 1)
    e2 = els.new(0.9)
    e2.color = (0.01, 0.01, 0.01, 1)
    els[-1].position = 1.0
    els[-1].color = (0.0, 0.0, 0.0, 1)
    L(ramp.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.3
    bsdf.inputs["Coat Weight"].default_value = 1.0
    bsdf.inputs["Coat Roughness"].default_value = 0.02
    return m


body.data.materials.append(skin_material("TRexSkin", col_body, hgt_body))
mouth = flat_material("TRexMouth", (0.3, 0.08, 0.08), 0.4)
body.data.materials.append(mouth)
jaw.data.materials.append(skin_material("TRexSkinJaw", col_jaw, hgt_jaw))
jaw.data.materials.append(mouth)
# mouth lining: the skull's underside inside the lips, the jaw's top inside the lips
for ob, sign in ((body, -1), (jaw, 1)):
    me = ob.data
    for p in me.polygons:
        c = p.center
        if c.y < 3.55 or c.y > 5.2:
            continue
        zc, w, h = (skull_at if sign < 0 else jaw_at)(min(max(c.y, 3.4), 5.4))
        if p.normal.z * sign > 0.5 and abs(c.x) < w * 0.66 and (c.z < zc if sign < 0 else c.z > zc):
            p.material_index = 1
teethU.data.materials.append(flat_material("Tooth", (0.72, 0.65, 0.5), 0.45))
teethL.data.materials.append(teethU.data.materials[0])
claws.data.materials.append(flat_material("Claw", (0.07, 0.06, 0.05), 0.5))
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
for m in body.modifiers:
    m.show_viewport = False  # weights from the base quad cage
parent_rig(body, True)
for m in body.modifiers:
    m.show_viewport = True
arm_data.bones["Jaw"].use_deform = True
# the jaw (and the sculpt its shrinkwrap reads) rides the Jaw bone alone, rigid
for ob, bn in ((jaw, "Jaw"), (jaw_hi, "Jaw"), (teethL, "Jaw"), (teethU, "Head"), (eyes[0], "Head"), (eyes[1], "Head")):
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
