"""build_food.py - food items for "fly or die" (Forge), same kit, paint and JSON format as the scenery props.

Run: blender.exe -b --factory-startup --python-exit-code 1 -P build_food.py
Each food = ONE all-quad mesh, origin = base centre on the ground (may dip a little below 0), Blender +Z up.
Blender X = Roblox X, Blender Y = Roblox -Z, Blender Z = Roblox Y. triUVs are v-up (use 1-v in Roblox).
Matte look: <Name>_Color.png (lightkit painter) + <Name>_Roughness.png (0.90-1.0, no sheen) for a SurfaceAppearance.
Who eats what is in out/food_index.json. Sized so a Mouse (0.6 studs tall) can hold seeds and a Fox (2 studs) a meat chunk.
"""
import bpy, math, os, sys, json
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "props"))
import build_props as B          # Kit, addreg, paint hook helpers, checks, json export (its main() is guarded)
from build_props import T, S, Rx, Ry, Rz, smooth, ramp
L = B.L; R = B.R

OUT = os.path.join(HERE, "out"); REN = os.path.join(HERE, "renders")
os.makedirs(OUT, exist_ok=True); os.makedirs(REN, exist_ok=True)
B.OUT = OUT; B.REN = REN
CU = L.CUSTOM
# ------------------------------------------------------------------ food palette (shadow cool, mid, warm light)
def reg(name, tones, ehl=0.4, edk=0.6): B.addreg(name, tones, CU, ehl, edk)
reg("SEEDS",  [(0.06, 0.05, 0.06), (0.17, 0.14, 0.13), (0.36, 0.30, 0.26)])        # sunflower seed, dark
reg("GRAIN",  [(0.36, 0.25, 0.14), (0.72, 0.56, 0.32), (0.95, 0.84, 0.58)])        # pale grain
reg("BERRY",  [(0.20, 0.02, 0.08), (0.62, 0.07, 0.12), (0.96, 0.38, 0.34)], 0.2)
reg("BLUEB",  [(0.06, 0.05, 0.18), (0.20, 0.20, 0.45), (0.50, 0.55, 0.78)], 0.2)
reg("LEAFF",  [(0.05, 0.13, 0.08), (0.18, 0.40, 0.14), (0.50, 0.68, 0.26)], 0.0, 0.0)
reg("TWIG",   [(0.10, 0.07, 0.07), (0.30, 0.20, 0.13), (0.52, 0.38, 0.24)], 0.2)
reg("CLOVER", [(0.04, 0.14, 0.09), (0.16, 0.42, 0.16), (0.45, 0.70, 0.30)], 0.0, 0.0)
reg("CLOVF",  [(0.42, 0.22, 0.36), (0.86, 0.62, 0.76), (1.00, 0.92, 0.95)], 0.2)
reg("CARROT", [(0.42, 0.10, 0.03), (0.88, 0.38, 0.06), (1.00, 0.66, 0.28)], 0.3)
reg("BEETLE", [(0.05, 0.08, 0.08), (0.10, 0.26, 0.19), (0.32, 0.58, 0.36)], 0.5)
reg("BLEG",   [(0.045, 0.04, 0.055), (0.10, 0.09, 0.10), (0.24, 0.22, 0.24)], 0.3)
reg("WORM",   [(0.34, 0.12, 0.16), (0.76, 0.42, 0.42), (0.98, 0.72, 0.66)], 0.1)
reg("EGG",    [(0.46, 0.50, 0.56), (0.80, 0.87, 0.86), (0.98, 1.00, 0.95)], 0.2)
reg("FISH",   [(0.12, 0.17, 0.26), (0.45, 0.55, 0.62), (0.88, 0.92, 0.90)], 0.2)
reg("FIN",    [(0.10, 0.14, 0.22), (0.34, 0.44, 0.52), (0.66, 0.74, 0.78)], 0.2)
reg("MEAT",   [(0.24, 0.03, 0.05), (0.62, 0.14, 0.13), (0.90, 0.40, 0.34)], 0.3)
reg("BONE",   [(0.46, 0.40, 0.36), (0.84, 0.78, 0.66), (1.00, 0.97, 0.88)], 0.4)
ID = {k: R[k] for k in R}

# ------------------------------------------------------------------ builders
def seed_cluster(K):
    rng = np.random.default_rng(3)
    spots = [(0, 0, 0.10, 0, "SEEDS"), (0.30, 0.12, 0.08, 40, "GRAIN"), (-0.28, 0.16, 0.08, 110, "SEEDS"),
             (0.10, -0.30, 0.07, 75, "GRAIN"), (-0.18, -0.24, 0.07, 160, "SEEDS"), (0.05, 0.08, 0.26, 20, "SEEDS"),
             (0.33, -0.22, 0.06, 130, "SEEDS")]
    for i, (x, y, z, rot, r) in enumerate(spots):
        K.blob((x, y, z), 0.15, r, zs=0.62, sx=1.75, N=6, rings=4, rot=rot + 20 * rng.random())


def berry_bunch(K):
    K.tube([(-0.05, 0.0, 0.05), (0.0, 0.02, 0.45), (0.12, 0.05, 0.78)], 0.035, "TWIG", N=4)
    K.bar([(0.10, 0.04, 0.70), (0.32, 0.12, 0.80), (0.52, 0.20, 0.74)], [0.04, 0.22, 0.03], 0.03, "LEAFF")
    berries = [(0.0, 0.0, 0.17, 0.17), (0.25, 0.08, 0.15, 0.15), (-0.20, 0.14, 0.15, 0.15), (0.05, -0.24, 0.15, 0.15),
               (0.12, 0.06, 0.40, 0.16), (-0.10, -0.06, 0.38, 0.15), (0.02, 0.18, 0.55, 0.13)]
    for i, (x, y, z, r) in enumerate(berries):
        K.blob((x, y, z), r, "BERRY" if i % 3 else "BLUEB", zs=0.95, N=6, rings=4, phase=0.3 * i)


def clover(K):
    for k, (a, h) in enumerate(((20, 0.42), (150, 0.34), (260, 0.38))):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        x, y = 0.16 * c, 0.16 * s
        K.bar([(0.02 * c, 0.02 * s, -0.05), (x * 0.7, y * 0.7, h * 0.6), (x, y, h)], 0.03, 0.03, "CLOVER")
        for j in range(3):                                         # three heart leaflets
            b = math.radians(a + 120 * j + 30)
            cb, sb = math.cos(b), math.sin(b)
            K.bar([(x + 0.02 * cb, y + 0.02 * sb, h), (x + 0.13 * cb, y + 0.13 * sb, h + 0.03), (x + 0.24 * cb, y + 0.24 * sb, h + 0.01)],
                  [0.04, 0.20, 0.13], 0.025, "CLOVER")
    K.bar([(0.0, 0.0, -0.05), (-0.02, 0.02, 0.35), (0.0, 0.0, 0.58)], 0.03, 0.03, "CLOVER")
    K.blob((0.0, 0.0, 0.64), 0.11, "CLOVF", zs=1.1, N=6, rings=4)


def carrot(K):
    m = T(0, 0, 0.19) @ Ry(90) @ Rz(10)
    prof = [(-0.55, 0.03), (-0.35, 0.09), (-0.05, 0.15), (0.25, 0.19), (0.42, 0.20), (0.52, 0.16), (0.56, 0.08)]
    K.lathe(prof, 8, "CARROT", m, thr=50, cap0="CARROT", cap1="LEAFF")
    for j, (dy, dz) in enumerate(((0.0, 0.12), (0.10, 0.02), (-0.10, 0.03), (0.04, -0.06))):
        K.bar([(0.52, dy * 0.3, 0.19 + dz * 0.3), (0.80, dy, 0.25 + dz), (1.02, dy * 1.6, 0.20 + dz * 1.4)],
              [0.05, 0.10, 0.04], 0.03, "LEAFF")


def beetle(K):
    K.blob((0, 0, 0.16), 0.20, "BEETLE", zs=0.62, sx=1.35, N=8, rings=5)
    K.blob((0.30, 0, 0.13), 0.09, "BLEG", zs=0.8, N=6, rings=4)
    for side in (1, -1):
        for j, x in enumerate((0.14, 0.0, -0.14)):
            fx = 0.10 * (1 - j)                                     # front legs reach forward, back legs back
            K.bar([(x, 0.10 * side, 0.09), (x + fx, 0.24 * side, 0.12), (x + fx * 1.6, 0.32 * side, -0.02)],
                  0.03, 0.03, "BLEG")
        K.bar([(0.36, 0.03 * side, 0.16), (0.46, 0.09 * side, 0.24), (0.56, 0.15 * side, 0.26)], 0.018, 0.018, "BLEG")


def worm(K):
    pts = [(-0.55 + 1.1 * t, 0.16 * math.sin(t * 2 * math.pi * 1.1), 0.075 + 0.05 * max(0, math.sin(t * math.pi * 3)) * (t > 0.3))
           for t in np.linspace(0, 1, 11)]
    K.tube(pts, 0.075, "WORM", N=6)


def egg(K):
    prof = [(-0.04, 0.05), (0.02, 0.15), (0.12, 0.22), (0.26, 0.245), (0.40, 0.22), (0.52, 0.16), (0.60, 0.08)]
    K.lathe(prof, 10, "EGG", Ry(8), thr=60, smooth_all=True, bend_cuts=False)


def fish(K):
    m = T(0, 0, 0.13) @ Ry(90) @ S(1.0, 0.42, 1.0)                 # lying on its side, flat face up
    prof = [(-0.42, 0.04), (-0.34, 0.08), (-0.12, 0.17), (0.12, 0.22), (0.30, 0.19), (0.44, 0.11), (0.52, 0.04)]
    K.lathe(prof, 8, "FISH", m, thr=60, cap0="FIN", cap1="FISH")
    # forked tail fin and a back fin, flat in the ground plane
    K.bar([(-0.40, 0.0, 0.13), (-0.56, 0.10, 0.12), (-0.66, 0.20, 0.11)], [0.06, 0.12, 0.08], 0.025, "FIN")
    K.bar([(-0.40, 0.0, 0.13), (-0.56, -0.10, 0.12), (-0.66, -0.20, 0.11)], [0.06, 0.12, 0.08], 0.025, "FIN")
    K.bar([(-0.16, 0.18, 0.13), (0.02, 0.27, 0.13), (0.18, 0.20, 0.13)], [0.05, 0.10, 0.04], 0.022, "FIN")


def meat(K):
    m = T(0, 0, 0.30) @ Ry(90) @ Rz(15)
    K.lathe([(-0.30, 0.20), (-0.15, 0.30), (0.08, 0.32), (0.24, 0.24), (0.34, 0.12)], 8, "MEAT", m, thr=45,
            cap0="MEAT", cap1="BONE")
    B_ = T(0, 0, 0.22)
    K.tube([(0.30, 0.0, 0.22), (0.48, 0.0, 0.18), (0.62, 0.0, 0.15)], 0.06, "BONE", N=6)
    K.blob((0.66, 0.05, 0.15), 0.07, "BONE", zs=0.9, N=6, rings=4)
    K.blob((0.66, -0.05, 0.15), 0.07, "BONE", zs=0.9, N=6, rings=4)


# name, builder, slot (x, y, z_up), map size, ao dist, noise freq, eaten by
FOODS = [
    ("Seeds", seed_cluster, (1.2, 1.2, 0.6), 256, 0.25, 0.12, ["Mouse", "Sparrow"]),
    ("Berries", berry_bunch, (1.2, 1.2, 1.0), 256, 0.3, 0.15, ["Mouse", "Sparrow", "Crow", "Boar"]),
    ("Clover", clover, (1.4, 1.4, 0.9), 256, 0.25, 0.15, ["Rabbit"]),
    ("Carrot", carrot, (2.2, 1.2, 0.8), 256, 0.3, 0.2, ["Rabbit", "Boar"]),
    ("Beetle", beetle, (1.4, 1.2, 0.6), 256, 0.25, 0.12, ["Sparrow", "Crow", "Mouse", "Owl"]),
    ("Worm", worm, (1.4, 0.8, 0.4), 256, 0.2, 0.12, ["Sparrow", "Crow"]),
    ("Egg", egg, (0.8, 0.8, 0.8), 256, 0.3, 0.15, ["Crow", "Fox"]),
    ("Fish", fish, (1.6, 0.9, 0.5), 256, 0.3, 0.15, ["Fox", "Crow", "Owl", "Wolf"]),
    ("Meat", meat, (1.8, 1.0, 0.8), 256, 0.35, 0.2, ["Fox", "Wolf", "Owl", "Crow"]),
]


# ------------------------------------------------------------------ paint detail for food regions
def food_hook(base_hook, axes, top):
    def hook(c):
        col = base_hook(c)
        P = c["P"]; N = c["N"]; reg = c["reg"]; pid = c["pid"]; fine = c["fine"]; med = c["med"]
        sh, md, li = L.TONES[reg, 0], L.TONES[reg, 1], L.TONES[reg, 2]
        def center_of(k):
            o = np.array(axes[int(k)][0]); return o
        # round things: lit from above, darker underneath, a soft pale painted highlight (not a specular sheen)
        for name in ("BERRY", "BLUEB", "EGG", "CLOVF", "GRAIN", "SEEDS"):
            m = reg == ID[name]
            if not m.any(): continue
            t = 0.42 + 0.42 * N[m, 2] + 0.10 * (fine[m] - 0.5) + 0.10 * (med[m] - 0.5)
            col[m] = ramp(t, sh[m], md[m], li[m])
            if name in ("BERRY", "BLUEB"):
                hl = smooth(0.80, 0.95, N[m, 2] * 0.8 + N[m, 0] * 0.3)
                col[m] = col[m] + (li[m] - col[m]) * (0.55 * hl)[:, None]
            if name == "EGG":
                sp = smooth(0.78, 0.84, L.vnoise(P[m] * 22.0, 61)) * 0.55
                col[m] = col[m] * (1 - sp[:, None]) + np.array((0.30, 0.22, 0.18)) * sp[:, None]
            if name == "SEEDS":                                     # pale stripes along the seed
                for k in np.unique(pid[m]):
                    kk = m & (pid == k); d = np.array(axes[int(k)][1]) if int(k) in axes else np.array((0, 0, 1.0))
                    Q = P[kk] - np.array(axes[int(k)][0])
                    ang = np.arctan2(Q[:, 1], Q[:, 0])
                    stripe = smooth(0.55, 0.75, 0.5 + 0.5 * np.cos(ang * 6.0 + 0.6 * L.vnoise(P[kk] * 9, 63)))
                    col[kk] = col[kk] + (np.array((0.78, 0.74, 0.66)) - col[kk]) * (0.6 * stripe)[:, None]
        # beetle shell: dark underside, split line down the back, a painted green-bronze glint band
        m = reg == ID["BEETLE"]
        if m.any():
            Q = P[m]; t = 0.30 + 0.55 * N[m, 2] + 0.10 * (fine[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            line = (1 - smooth(0.0, 0.018, np.abs(Q[:, 1]))) * (N[m, 2] > 0.2)
            cc = cc * (1 - 0.75 * line)[:, None]
            band = smooth(0.55, 0.75, N[m, 2]) * (1 - smooth(0.85, 1.0, N[m, 2]))
            cc = cc + (np.array((0.62, 0.66, 0.34)) - cc) * (0.35 * band)[:, None]
            col[m] = cc
        # worm: segment rings along its length, a pale saddle band, lighter on top
        m = reg == ID["WORM"]
        if m.any():
            Q = P[m]; t = 0.38 + 0.40 * N[m, 2] + 0.1 * (fine[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            ring = 0.5 + 0.5 * np.cos(Q[:, 0] * 2 * math.pi * 16)
            cc = cc * (1 - 0.18 * smooth(0.6, 1.0, ring))[:, None]
            sad = np.exp(-((Q[:, 0] - 0.18) / 0.07) ** 2)
            cc = cc + (np.array((0.90, 0.58, 0.52)) - cc) * (0.6 * sad)[:, None]
            col[m] = cc
        # carrot: fine dark rings across it, lighter on top
        m = reg == ID["CARROT"]
        if m.any():
            Q = P[m]; t = 0.36 + 0.45 * N[m, 2] + 0.12 * (med[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            ring = smooth(0.88, 0.97, L.vnoise(np.c_[Q[:, 0] * 26, Q[:, 1] * 2.5, Q[:, 2] * 2.5], 65))
            col[m] = cc * (1 - 0.35 * ring)[:, None]
        # fish: dark blue back (+y side), silver belly, scale dapples, dark eye on both sides near the nose
        m = reg == ID["FISH"]
        if m.any():
            Q = P[m]
            back = smooth(-0.02, 0.16, Q[:, 1]); belly = smooth(0.02, -0.16, Q[:, 1])
            t = 0.55 + 0.25 * N[m, 2] - 0.35 * back + 0.25 * belly + 0.08 * (fine[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            sc = 0.5 + 0.5 * np.cos(Q[:, 0] * 60) * np.cos(Q[:, 1] * 60)
            cc = cc * (1 - 0.08 * smooth(0.6, 1.0, sc))[:, None]
            eye = np.hypot(Q[:, 0] - 0.36, Q[:, 1] - 0.03) < 0.045
            rim = np.hypot(Q[:, 0] - 0.36, Q[:, 1] - 0.03) < 0.062
            cc[rim] = cc[rim] * 0.0 + np.array((0.85, 0.82, 0.62))
            cc[eye] = np.array((0.03, 0.03, 0.04))
            col[m] = cc
        # meat: fibres along the chunk, pale fat streaks, darker seared ends
        m = reg == ID["MEAT"]
        if m.any():
            Q = P[m]; t = 0.40 + 0.35 * N[m, 2] + 0.15 * (med[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            fib = L.vnoise(np.c_[Q[:, 0] * 3, Q[:, 1] * 30, Q[:, 2] * 30], 67)
            cc = cc * (1 - 0.18 * smooth(0.55, 0.8, fib))[:, None]
            fat = smooth(0.74, 0.82, L.vnoise(np.c_[Q[:, 0] * 4, Q[:, 1] * 14, Q[:, 2] * 14], 69))
            cc = cc + (np.array((0.95, 0.85, 0.74)) - cc) * (0.7 * fat)[:, None]
            col[m] = cc
        for name in ("BONE", "LEAFF", "CLOVER", "TWIG", "FIN", "BLEG"):
            m = reg == ID[name]
            if not m.any(): continue
            t = 0.40 + 0.40 * N[m, 2] + 0.12 * (fine[m] - 0.5) + 0.08 * (med[m] - 0.5)
            cc = ramp(t, sh[m], md[m], li[m])
            if name == "CLOVER":                                      # pale chevron on each leaflet top
                v = smooth(0.65, 0.75, L.vnoise(P[m] * 18.0, 71)) * (N[m, 2] > 0.5)
                cc = cc + (np.array((0.75, 0.85, 0.62)) - cc) * (0.45 * v)[:, None]
            col[m] = cc
        return col
    return hook


def rough_map(name, size, base, seed):
    rng = np.random.default_rng(seed)
    n = rng.random((size // 16, size // 16))
    x = np.linspace(0, n.shape[0] - 1, size); i0 = np.floor(x).astype(int); i1 = np.minimum(i0 + 1, n.shape[0] - 1); f = x - i0
    n = n[i0] * (1 - f)[:, None] + n[i1] * f[:, None]                      # smooth upsample (no scipy in Blender)
    n = n[:, i0] * (1 - f)[None, :] + n[:, i1] * f[None, :]
    r = np.clip(base + 0.08 * (n - 0.5), 0.85, 1.0)
    img = bpy.data.images.new(name + "_Roughness", size, size, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    px = np.dstack([r, r, r, np.ones_like(r)]).astype(np.float32)
    img.pixels.foreach_set(px.ravel()); img.filepath_raw = os.path.join(OUT, name + "_Roughness.png"); img.file_format = "PNG"
    img.save(); return img, float(r.min()), float(r.mean())


def build(name, fn, slot, size, ao, freq):
    K = B.Kit(name); fn(K); P = K.P
    grain = [list(g) for g in P.grain]
    ob = P.finish()
    q, t, ng, bd, nm = B.topo_check(ob)
    tris = 2 * q
    good = t == 0 and ng == 0 and bd == 0 and nm == 0 and tris <= 400
    ws = [v.co for v in ob.data.vertices]
    lo = Vector((min(w.x for w in ws), min(w.y for w in ws), min(w.z for w in ws)))
    hi = Vector((max(w.x for w in ws), max(w.y for w in ws), max(w.z for w in ws)))
    fit = (max(-lo.x, hi.x) <= slot[0] / 2 + 1e-3 and max(-lo.y, hi.y) <= slot[1] / 2 + 1e-3 and hi.z <= slot[2] + 1e-3
           and -0.12 <= lo.z <= 0.02)
    good &= fit
    B.log("%-8s quads %3d = %3d tris (<=400) tris %d ngons %d boundary %d non-manifold %d | x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f in %s: %s"
          % (name, q, tris, t, ng, bd, nm, lo.x, hi.x, lo.y, hi.y, lo.z, hi.z, "x".join(str(s) for s in slot), "OK" if good else "FAIL"))
    L.unwrap(ob, margin=0.01, hid_scale=0.06)
    png = os.path.join(OUT, name + "_Color.png")
    base = B.make_hook(max(hi.z, 0.3), K.axes, K.moss, grain)
    img, st, ras, cov = L.paint_map(ob, size, png, ao_dist=ao, freq=freq, edge_w=0.05 * max(freq, 0.4), edge_s=0.45, ao_s=0.45,
                                    custom=food_hook(base, K.axes, max(hi.z, 0.3)), bleed=12)
    pg = (not st["nan"]) and st["lum_min_visible"] > 0.02 and st["clash"] == 0
    good &= pg
    rimg, rmin, rmean = rough_map(name, size, 0.95, hash(name) % 1000)
    B.log("    paint %dpx: nan %s, min visible lum %.3f, UV clash %d, islands %d | roughness min %.2f mean %.2f %s"
          % (size, st["nan"], st["lum_min_visible"], st["clash"], st["islands"], rmin, rmean, "OK" if pg else "FAIL"))
    mat = bpy.data.materials.new(name + "_Mat"); nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    rt = nt.nodes.new("ShaderNodeTexImage"); rt.image = rimg
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); nt.links.new(rt.outputs["Color"], bsdf.inputs["Roughness"])
    nt.nodes.active = tex
    ob.data.materials.clear(); ob.data.materials.append(mat)
    B.OK[0] &= good
    if good:
        B.export_json(ob, img, slot, os.path.join(OUT, name + "_mesh.json"))
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, name + ".fbx"), use_selection=True, object_types={"MESH"},
                                 mesh_smooth_type="FACE", add_leaf_bones=False, apply_scale_options="FBX_SCALE_ALL",
                                 path_mode="COPY", embed_textures=True)
    return ob, (lo, hi), tris


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    built = {}
    for name, fn, slot, size, ao, freq, _ in FOODS:
        built[name] = build(name, fn, slot, size, ao, freq)
    for f in os.listdir(REN):
        if f.endswith(".png"): os.remove(os.path.join(REN, f))
    sc = B.setup_render((640, 640))
    cd = bpy.data.cameras.new("Cam"); cam = bpy.data.objects.new("Cam", cd); sc.collection.objects.link(cam); sc.camera = cam
    obs = {n: b[0] for n, b in built.items()}
    for o in obs.values(): o.hide_render = True
    g = B.ground(20)
    for name, (ob, (lo, hi), tris) in built.items():
        ob.hide_render = False
        c = (lo + hi) / 2; ext = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
        d = Vector((1.0, -1.25, 0.75)).normalized() * ext * 2.1
        B.shoot(sc, cam, os.path.join(REN, name + ".png"), c + d, c, 50)
        ob.hide_render = True
    layout = {"Seeds": (-3.2, 1.2), "Berries": (-1.6, 1.3), "Clover": (0.0, 1.3), "Carrot": (1.8, 1.2),
              "Beetle": (-3.0, -0.6), "Worm": (-1.4, -0.6), "Egg": (0.1, -0.5), "Fish": (1.6, -0.6), "Meat": (3.3, -0.5)}
    for n, (x, y) in layout.items():
        obs[n].location = (x, y, 0); obs[n].hide_render = False
    for an, loc, yaw in (("Mouse", (-4.6, -2.3, 0), 200), ("Fox", (4.4, 2.4, 0), 210)):
        try:
            with bpy.data.libraries.load(os.path.join(HERE, "..", an, an + ".blend"), link=False) as (src, dst):
                dst.objects = [n for n in src.objects]
            for o in dst.objects:
                if o is None: continue
                if o.name.lower().startswith(("ref", "ground", "floor", "plane")): continue
                sc.collection.objects.link(o)
                if o.parent is None: o.location = loc; o.rotation_euler = (0, 0, math.radians(yaw))
            B.log(an + " appended for scale")
        except Exception as e:
            B.log(an + " not appended:", e)
    sc.render.resolution_x, sc.render.resolution_y = 1600, 1000
    B.shoot(sc, cam, os.path.join(REN, "lineup.png"), (2.5, -9.5, 5.2), (0, 0.4, 0.3), 40)
    B.shoot(sc, cam, os.path.join(REN, "lineup_low.png"), (1.5, -6.8, 1.3), (0, 0.4, 0.35), 35)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "food.blend"))
    tot = {n: b[2] for n, b in built.items()}
    with open(os.path.join(HERE, "report.txt"), "w") as fh:
        fh.write("\n".join(B.REPORT) + "\nTRIS " + json.dumps(tot) + "\nALL " + ("OK" if B.OK[0] else "FAIL") + "\n")
    with open(os.path.join(OUT, "food_index.json"), "w") as fh:
        json.dump({"foods": {n: {"slot": list(s), "tris": tot[n], "eatenBy": who} for n, _, s, _, _, _, who in FOODS},
                   "maps": "<Name>_Color.png (sRGB) + <Name>_Roughness.png (linear, 0.85-1.0): SurfaceAppearance ColorMap + RoughnessMap, no MetalnessMap",
                   "axes": "Blender +Z up = Roblox +Y, Blender Y = Roblox -Z, origin = base centre on the ground, triUVs v-up (1-v)"},
                  fh, indent=1)
    print("ALL", "OK" if B.OK[0] else "FAIL")
    sys.exit(0 if B.OK[0] else 1)


main()
