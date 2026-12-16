"""build_props.py - scenery props for the "fly or die" island (Forge), on Rook's lightkit (Fishlez / Captain Quad method).

Run: blender.exe -b --python-exit-code 1 -P build_props.py
Every prop = ONE all-quad mesh object, closed shells (parts sink into each other, never flush), painted 3-tone map with
AO, moss, bark / end-grain / leaf-clump / petal hooks (same look rules as the animals and the terrain set).
Units: 1 Blender unit = 1 stud. Blender +Z up, origin = base centre on the ground (geometry may go a little below 0 so it
buries on slopes). Blender X = Roblox X, Blender Z = Roblox Y (up), Blender Y = Roblox -Z. Log length runs along X.
Outputs in out/: <Name>_mesh.json (Atlas/Rook animal format, one part), <Name>_Color.png, <Name>.fbx; props.blend;
renders/ per-prop shots + sheet. Exits 1 (and exports nothing it failed) if a check fails.
"""
import bpy, bmesh, math, os, sys, json
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit"))
import lightkit as L

OUT = os.path.join(HERE, "out"); REN = os.path.join(HERE, "renders")
os.makedirs(OUT, exist_ok=True); os.makedirs(REN, exist_ok=True)
REPORT = []; OK = [True]


def log(*a):
    s = " ".join(str(x) for x in a); print(s); REPORT.append(s)


def smooth(e0, e1, x): return L.smooth(e0, e1, x)
def T(x, y, z): return Matrix.Translation((x, y, z))
def S(x, y, z): return Matrix.Diagonal((x, y, z, 1.0))
def Rz(d): return Matrix.Rotation(math.radians(d), 4, "Z")
def Ry(d): return Matrix.Rotation(math.radians(d), 4, "Y")
def Rx(d): return Matrix.Rotation(math.radians(d), 4, "X")


# ------------------------------------------------------------------ palette (appended to lightkit's regions)
R = {}
def addreg(name, tones, kind, ehl=1.0, edk=1.0):
    L.TONES = np.vstack([L.TONES, np.array([tones], np.float64)])
    L.KIND = np.append(L.KIND, kind); L.EDGE_HL = np.append(L.EDGE_HL, ehl); L.EDGE_DK = np.append(L.EDGE_DK, edk)
    R[name] = len(L.TONES) - 1

W, ST, CU = L.WOOD, L.STONE, L.CUSTOM
addreg("BARK",   [(0.11, 0.075, 0.075), (0.29, 0.20, 0.15), (0.52, 0.40, 0.29)], W, 0.5)
addreg("BARKP",  [(0.12, 0.065, 0.06), (0.33, 0.18, 0.12), (0.58, 0.37, 0.25)], W, 0.5)
addreg("BIRCH",  [(0.34, 0.32, 0.37), (0.70, 0.66, 0.60), (0.93, 0.89, 0.79)], CU, 0.3)
addreg("LEAF",   [(0.05, 0.12, 0.12), (0.16, 0.32, 0.15), (0.46, 0.60, 0.24)], CU, 0.0, 0.0)
addreg("PINE",   [(0.03, 0.085, 0.10), (0.10, 0.24, 0.16), (0.30, 0.47, 0.24)], CU, 0.5, 0.6)
addreg("LEAFL",  [(0.09, 0.17, 0.10), (0.30, 0.45, 0.16), (0.66, 0.74, 0.30)], CU, 0.0, 0.0)
addreg("BLOOM",  [(0.05, 0.12, 0.12), (0.17, 0.33, 0.15), (0.47, 0.60, 0.25)], CU, 0.0, 0.0)
addreg("STONE",  [(0.17, 0.15, 0.19), (0.37, 0.31, 0.27), (0.62, 0.54, 0.45)], ST, 0.4)
addreg("STONEC", [(0.15, 0.16, 0.21), (0.33, 0.33, 0.37), (0.58, 0.57, 0.59)], ST, 0.4)
addreg("END",    [(0.30, 0.18, 0.10), (0.62, 0.44, 0.26), (0.86, 0.70, 0.48)], CU)
addreg("DEAD",   [(0.19, 0.16, 0.17), (0.42, 0.38, 0.34), (0.70, 0.65, 0.57)], W, 0.8)
addreg("DEADEND", [(0.30, 0.25, 0.22), (0.55, 0.48, 0.40), (0.78, 0.71, 0.60)], CU)
addreg("STEM",   [(0.06, 0.14, 0.08), (0.18, 0.36, 0.14), (0.42, 0.60, 0.24)], CU, 0.0, 0.0)
addreg("PETY",   [(0.45, 0.25, 0.05), (0.90, 0.64, 0.13), (1.00, 0.90, 0.48)], CU, 0.3)
addreg("PETW",   [(0.48, 0.46, 0.58), (0.85, 0.83, 0.84), (1.00, 0.98, 0.92)], CU, 0.3)
addreg("PETP",   [(0.34, 0.11, 0.30), (0.72, 0.33, 0.58), (0.95, 0.66, 0.82)], CU, 0.3)
addreg("CENTRE", [(0.30, 0.15, 0.04), (0.62, 0.38, 0.08), (0.90, 0.68, 0.24)], CU, 0.0)
addreg("REED",   [(0.11, 0.15, 0.08), (0.35, 0.43, 0.18), (0.70, 0.72, 0.38)], CU, 0.0, 0.0)
addreg("CATT",   [(0.09, 0.045, 0.03), (0.29, 0.15, 0.08), (0.50, 0.32, 0.18)], CU, 0.2)
HID = L.HID; R["HID"] = L.HID
LEAFS = ("LEAF", "PINE", "LEAFL", "BLOOM")
MOSS_T = np.array([(0.08, 0.15, 0.08), (0.23, 0.36, 0.13), (0.50, 0.58, 0.24)])
MOSS = {"STONE": 0.9, "STONEC": 0.9, "BARK": 0.0, "DEAD": 0.0}


def ramp(t, sh, md, li):
    c = sh + (md - sh) * smooth(0.08, 0.52, t)[:, None]
    return c + (li - c) * smooth(0.58, 1.05, t)[:, None]


# ------------------------------------------------------------------ builders on top of lightkit.Prop
class Kit:
    def __init__(self, name):
        self.P = L.Prop(name); self.P.begin(name); self.axes = {}; self.moss = {}

    def lathe(self, profile, N, reg, m=None, corner=1.0, cap0=None, cap1=None, thr=32.0, smooth_all=False,
              phase=0.0, label=None, cut_mid=False, bend_cuts=True, cut_all=False):
        """profile [(h, r)] along local +Z; corner = scalar or per-ring list (odd verts scaled -> star rings)"""
        P = self.P; m = m or Matrix.Identity(4); label = label or "p%d" % len(P.part_names)
        reg = R.get(reg, reg); cap0 = reg if cap0 is None else R.get(cap0, cap0); cap1 = reg if cap1 is None else R.get(cap1, cap1)
        part = P.new_part(m.to_3x3() @ Vector((0, 0, 1)), label)
        cs = corner if isinstance(corner, (list, tuple)) else [corner] * len(profile)
        rings = []
        for (h, r), c in zip(profile, cs):
            assert r > 0.004
            rings.append([P.bm.verts.new(m @ Vector((r * (c if i % 2 else 1.0) * math.cos(2 * math.pi * i / N + phase),
                                                     r * (c if i % 2 else 1.0) * math.sin(2 * math.pi * i / N + phase), h)))
                          for i in range(N)])
        for a, b in zip(rings, rings[1:]):
            for i in range(N):
                P.face([a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]], reg, part)
        P.ladder(rings[0], cap0, part); P.ladder(list(reversed(rings[-1])), cap1, part)
        for ring in rings: P.set_thr(ring, 100.0 if smooth_all else thr)
        if smooth_all:
            for a, b in zip(rings, rings[1:]):
                for i in range(N): P.set_thr([a[i], b[i]], 100.0, closed=False)
        P.cut_ring(rings[0]); P.cut_ring(rings[-1])
        if cut_mid: P.cut_ring(rings[len(rings) // 2])
        if cut_all:
            for ring in rings[1:-1]: P.cut_ring(ring)
        if bend_cuts:
            for k in range(1, len(profile) - 1):
                d0 = (profile[k][1] - profile[k - 1][1], profile[k][0] - profile[k - 1][0])
                d1 = (profile[k + 1][1] - profile[k][1], profile[k + 1][0] - profile[k][0])
                if abs(math.degrees(math.atan2(d0[0] * d1[1] - d0[1] * d1[0], d0[0] * d1[0] + d0[1] * d1[1]))) > 18:
                    P.cut_ring(rings[k])
        P.cut_line(rings, P.back_index(rings[0]))
        o = m @ Vector((0, 0, 0)); d = (m.to_3x3() @ Vector((0, 0, 1))); rad = max(r for _, r in profile) * d.length
        self.axes[part] = (list(o), list(d.normalized()), rad, profile[0][0] * d.length, profile[-1][0] * d.length)
        return part

    def blob(self, c, r, reg, zs=1.0, sx=1.0, N=8, rings=6, phase=0.0, rot=0.0):
        phis = np.linspace(0.11 * math.pi, 0.89 * math.pi, rings)
        prof = [(-r * math.cos(p), r * math.sin(p)) for p in phis]
        m = T(*c) @ Rz(rot) @ S(sx, 1.0, zs)
        return self.lathe(prof, N, reg, m, smooth_all=True, phase=phase, cut_mid=True, bend_cuts=False)

    def bar(self, path, w, h, reg):
        return self.P.bar(path, w, h, R.get(reg, reg), label="bar%d" % len(self.P.part_names))

    def tube(self, path, r, reg, N=6):
        return self.P.tube(path, r, R.get(reg, reg), N, label="tube%d" % len(self.P.part_names))

    def rough(self, n0, amount, scale, seed): self.P.roughen(amount, scale, n0, seed)
    def n(self): return self.P.nverts()


# ------------------------------------------------------------------ the props
def trunk(K, top, r0, r1, reg, flare=1.3, N=8, seed=1):
    n0 = K.n()
    prof = [(-0.35, r0 * flare), (0.25, r0 * flare * 0.96), (0.9, r0 * 1.02), (top * 0.35, (r0 + r1) / 2 * 1.05),
            (top * 0.7, r1 * 1.1), (top, r1)]
    K.lathe(prof, N, reg, cap0="HID", corner=[0.86, 0.9, 1, 1, 1, 1], thr=60, cut_all=True)
    K.rough(n0, 0.06, 1.5, seed)


def tree_oak(K):
    trunk(K, 14.0, 0.95, 0.55, "BARK", seed=3)
    for i, (c, r, zs, rot) in enumerate([((0, 0, 12.6), 3.55, 0.74, 0), ((0.95, 0.7, 16.1), 2.75, 0.9, 20),
                                         ((-1.0, -0.65, 15.7), 2.65, 0.9, 50), ((0.15, -0.1, 19.5), 2.25, 0.92, 10)]):
        n0 = K.n(); K.blob(c, r, "LEAF", zs=zs, phase=0.3 * i, rot=rot); K.rough(n0, 0.22, 0.7, 11 + i)


def tree_pine(K):
    trunk(K, 20.5, 0.75, 0.22, "BARKP", seed=4)
    tiers = [(3.6, 3.75, 5.2), (7.3, 3.25, 4.9), (10.8, 2.75, 4.6), (14.2, 2.1, 4.3), (17.4, 1.45, 4.9)]
    for i, (h0, Rr, H) in enumerate(tiers):
        n0 = K.n()
        prof = [(h0 + 0.9, 0.5), (h0, Rr), (h0 + 0.4, Rr * 0.96), (h0 + H * 0.5, Rr * 0.5), (h0 + H, 0.18)]
        K.lathe(prof, 8, "PINE", corner=[1.0, 0.78, 0.8, 0.85, 1.0], phase=0.45 * i, thr=50)
        K.rough(n0, 0.12, 0.8, 21 + i)


def tree_birch(K):
    trunk(K, 16.0, 0.62, 0.32, "BIRCH", flare=1.2, seed=5)
    for i, (c, r, zs, rot) in enumerate([((0, 0, 13.4), 2.95, 1.12, 0), ((0.55, 0.35, 17.4), 2.55, 1.1, 30),
                                         ((-0.35, -0.25, 20.6), 1.85, 1.0, 70)]):
        n0 = K.n(); K.blob(c, r, "LEAFL", zs=zs, phase=0.2 * i, rot=rot); K.rough(n0, 0.2, 0.8, 31 + i)


def bush(K, blobs, reg, seed):
    for i, (c, r, zs) in enumerate(blobs):
        n0 = K.n(); K.blob(c, r, reg, zs=zs, phase=0.4 * i, rot=37 * i); K.rough(n0, 0.12, 1.2, seed + i)


def bush_a(K): bush(K, [((0, 0, 1.55), 1.95, 0.88), ((0.85, 0.55, 2.2), 1.35, 0.95), ((-0.95, 0.3, 1.85), 1.3, 0.9),
                        ((0.2, -0.85, 1.95), 1.3, 0.9)], "LEAF", 41)
def bush_b(K): bush(K, [((0, 0, 1.0), 2.15, 0.55), ((1.15, 0.35, 1.3), 1.2, 0.8), ((-1.15, -0.3, 1.25), 1.2, 0.8),
                        ((0.05, 0.85, 1.5), 1.1, 0.85)], "LEAF", 51)
def bush_c(K): bush(K, [((0, 0, 1.5), 1.9, 0.9), ((0.75, -0.6, 2.25), 1.3, 0.92), ((-0.8, 0.55, 2.1), 1.3, 0.92),
                        ((0.1, 0.15, 2.85), 1.0, 0.95)], "BLOOM", 61)


def stone(K, c, prof, N, sx, sy, rot, seed, reg="STONE", amount=0.28):
    n0 = K.n()
    K.lathe(prof, N, reg, T(*c) @ Rz(rot) @ S(sx, sy, 1.0), cap0="HID", thr=34, phase=0.2)
    K.rough(n0, amount, 0.45, seed)


def rock_a(K):
    stone(K, (0, 0, 0), [(-0.4, 2.9), (0.5, 3.45), (1.9, 3.45), (3.3, 2.85), (4.4, 1.75), (4.85, 0.7)], 10, 1.0, 0.82, 0, 71)


def rock_b(K):
    stone(K, (-0.3, 0, 0), [(-0.4, 1.9), (0.6, 2.2), (2.6, 2.0), (4.4, 1.45), (5.5, 0.6)], 8, 1.15, 0.62, 25, 72, "STONEC", 0.22)
    stone(K, (2.0, 1.1, 0), [(-0.3, 1.05), (0.4, 1.2), (1.2, 0.95), (1.7, 0.4)], 8, 1.0, 0.85, 60, 73, "STONEC", 0.12)


def rock_c(K):
    stone(K, (-1.0, 0.5, 0), [(-0.3, 2.2), (0.6, 2.45), (2.0, 2.2), (3.2, 1.4), (3.75, 0.55)], 8, 1.0, 0.9, 10, 74)
    stone(K, (1.75, -0.55, 0), [(-0.3, 1.55), (0.5, 1.7), (1.6, 1.4), (2.35, 0.75), (2.6, 0.3)], 8, 1.0, 0.85, 40, 75)
    stone(K, (0.3, -2.15, 0), [(-0.25, 0.95), (0.35, 1.05), (1.0, 0.75), (1.35, 0.3)], 8, 1.1, 0.8, 70, 76, amount=0.12)


def log_(K):
    n0 = K.n()
    m = T(0, 0, 1.18) @ Ry(90)
    prof = [(-4.8, 1.08), (-4.68, 1.22), (-2.4, 1.28), (0.5, 1.22), (2.9, 1.3), (4.62, 1.2), (4.78, 1.06)]
    K.lathe(prof, 10, "BARK", m, cap0="END", cap1="END", thr=40)
    K.rough(n0, 0.05, 1.0, 81)
    K.moss[len(K.P.part_names) - 1] = 0.75
    # broken branch stub, root sunk inside the log
    K.lathe([(0.0, 0.28), (0.7, 0.26), (1.15, 0.2)], 6, "BARK", T(1.6, 0.25, 1.6) @ Ry(-35) @ Rx(-20), cap0="HID", cap1="END", thr=40)


def stump(K):
    n0 = K.n()
    K.lathe([(-0.3, 1.2), (0.12, 1.2), (0.5, 1.0), (1.3, 0.93), (2.15, 0.9), (2.32, 0.8)], 10, "BARK",
            cap0="HID", cap1="END", corner=[0.9, 0.9, 0.96, 1, 1, 1], thr=40)
    K.rough(n0, 0.04, 1.5, 91)
    K.moss[len(K.P.part_names) - 1] = 0.6
    for i, a in enumerate((20, 115, 200, 290)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        K.bar([(0.55 * c, 0.55 * s, 0.75), (1.05 * c, 1.05 * s, 0.3), (1.38 * c, 1.38 * s, -0.15)], [0.5, 0.34, 0.16], [0.46, 0.3, 0.14], "BARK")


def perch(K):
    n0 = K.n()
    K.lathe([(-0.3, 0.55), (0.3, 0.5), (2.4, 0.42), (4.5, 0.34), (5.05, 0.28)], 8, "DEAD", cap0="HID", cap1="DEADEND",
            corner=[0.85, 0.88, 0.95, 1, 1], thr=45)
    K.rough(n0, 0.04, 1.5, 101)
    K.tube([(-1.75, 0.0, 4.75), (-0.8, 0.0, 4.45), (0.55, 0.0, 4.5), (1.8, 0.05, 4.9)], 0.2, "DEAD")
    K.tube([(0.0, 0.0, 3.0), (0.15, 0.75, 3.45), (0.3, 1.45, 3.95)], 0.12, "DEAD")


def flowers(K):
    rng = np.random.default_rng(7)
    spots = [(0.0, 0.0), (1.5, 0.6), (-1.3, 1.1), (0.6, -1.6), (-1.7, -0.9), (2.2, -1.2), (-0.4, 2.2)]
    regs = ["PETY", "PETW", "PETP", "PETY", "PETW", "PETP", "PETY"]
    for i, ((x, y), reg) in enumerate(zip(spots, regs)):
        h = 0.62 + 0.25 * rng.random(); dx, dy = (rng.random(2) - 0.5) * 0.25
        K.bar([(x, y, -0.1), (x + dx, y + dy, h + 0.03)], 0.075, 0.075, "STEM")
        tilt = Rx((rng.random() - 0.5) * 30) @ Ry((rng.random() - 0.5) * 30)
        K.lathe([(-0.02, 0.09), (0.04, 0.36 + 0.05 * rng.random()), (0.09, 0.13)], 10, reg, T(x + dx, y + dy, h) @ tilt,
                corner=[1.0, 0.5, 1.0], cap0=reg, cap1="CENTRE", thr=60, phase=rng.random())


def reeds(K):
    rng = np.random.default_rng(9)
    for i in range(10):
        a = 2 * math.pi * i / 10 + rng.random() * 0.5; r0 = 0.25 + 0.55 * rng.random(); H = 3.0 + 1.6 * rng.random()
        c, s = math.cos(a), math.sin(a); lean = 0.25 + 0.45 * rng.random()
        K.bar([(r0 * c, r0 * s, -0.1), ((r0 + lean * 0.4) * c, (r0 + lean * 0.4) * s, H * 0.55), ((r0 + lean) * c, (r0 + lean) * s, H)],
              [0.24, 0.17, 0.04], [0.07, 0.055, 0.03], "REED")
    for i, (x, y, H) in enumerate([(0.2, 0.1, 3.9), (-0.35, 0.3, 3.5), (0.15, -0.4, 4.2)]):
        K.bar([(x * 0.5, y * 0.5, -0.1), (x, y, H)], 0.07, 0.07, "REED")
        K.lathe([(H - 0.05, 0.06), (H + 0.08, 0.14), (H + 0.6, 0.15), (H + 0.72, 0.06)], 6, "CATT", T(x, y, 0), thr=60)


# name, builder, slot (x, y, z_up) in studs, map size, ao dist, noise freq
PROPS = [
    ("Tree_Oak", tree_oak, (8, 8, 24), 512, 3.0, 1.2), ("Tree_Pine", tree_pine, (8, 8, 24), 512, 3.0, 1.2),
    ("Tree_Birch", tree_birch, (8, 8, 24), 512, 3.0, 1.2),
    ("Bush_A", bush_a, (5, 5, 4), 256, 1.2, 0.6), ("Bush_B", bush_b, (5, 5, 4), 256, 1.2, 0.6),
    ("Bush_C", bush_c, (5, 5, 4), 256, 1.2, 0.6),
    ("Rock_A", rock_a, (8, 8, 6), 512, 2.0, 0.9), ("Rock_B", rock_b, (8, 8, 6), 512, 2.0, 0.9),
    ("Rock_C", rock_c, (8, 8, 6), 512, 2.0, 0.9),
    ("Flowers", flowers, (6, 6, 1), 256, 0.4, 0.25), ("Log", log_, (10, 3, 3), 512, 1.2, 0.7),
    ("Stump", stump, (3, 3, 3), 256, 0.9, 0.5), ("Perch", perch, (4, 4, 6), 256, 1.0, 0.5),
    ("Reeds", reeds, (4, 4, 5), 256, 0.8, 0.45),
]
KINDS = {"Tree": ["Tree_Oak", "Tree_Pine", "Tree_Birch"], "Bush": ["Bush_A", "Bush_B", "Bush_C"],
         "Rock": ["Rock_A", "Rock_B", "Rock_C"], "Flowers": ["Flowers"], "Log": ["Log"], "Stump": ["Stump"],
         "Perch": ["Perch"], "Reeds": ["Reeds"]}


# ------------------------------------------------------------------ paint hook
def make_hook(top, axes, moss, grain):
    ids = {k: R[k] for k in R}
    def hook(c):
        col = c["col"].copy(); P = c["P"]; N = c["N"]; reg = c["reg"]; pid = c["pid"]; big = c["big"]; med = c["med"]
        fine = c["fine"]; hgt = c["hgt"]
        H = np.clip(P[:, 2] / top, 0, 1)
        sh, md, li = L.TONES[reg, 0], L.TONES[reg, 1], L.TONES[reg, 2]
        # leaves: clumps lit on top, dark gaps, whole-plant height, small pale flecks
        lv = np.isin(reg, [ids[k] for k in LEAFS])
        if lv.any():
            cl = L.vnoise(P[lv] * 1.15 / max(top, 4) * 8, 41)
            tt = (0.42 + 0.30 * N[lv, 2] + 0.22 * (H[lv] - 0.5) + 0.22 * (big[lv] - 0.5)
                  + 0.34 * (smooth(0.42, 0.72, cl) - 0.5) + 0.08 * (fine[lv] - 0.5))
            nc = ramp(tt, sh[lv], md[lv], li[lv])
            fl = smooth(0.80, 0.90, L.vnoise(P[lv] * 6.5, 43)) * np.clip(N[lv, 2] + 0.3, 0, 1)
            nc = nc + (li[lv] - nc) * (0.35 * fl)[:, None]
            col[lv] = nc
        b = reg == ids["BLOOM"]
        if b.any():
            d = L.vnoise(P[b] * 3.0, 47); dot = smooth(0.70, 0.77, d) * (N[b, 2] > -0.25)
            pk = ramp(0.45 + 0.4 * N[b, 2] + 0.2 * (fine[b] - 0.5), *[np.tile(L.TONES[ids["PETP"], k], (b.sum(), 1)) for k in range(3)])
            col[b] = col[b] + (pk - col[b]) * dot[:, None]
        # birch: dark horizontal dashes, darker foot
        bi = reg == ids["BIRCH"]
        if bi.any():
            Q = P[bi]; d = L.vnoise(np.c_[Q[:, 0] * 2.2, Q[:, 1] * 2.2, Q[:, 2] * 7.0], 49)
            dash = smooth(0.74, 0.80, d); foot = 1 - smooth(0.4, 2.2, Q[:, 2])
            dk = np.array((0.10, 0.09, 0.10))
            col[bi] = col[bi] + (dk - col[bi]) * np.clip(0.85 * dash + 0.65 * foot, 0, 0.9)[:, None]
        # end grain: rings round the lathe axis, dark pith, bark rim
        for name in ("END", "DEADEND"):
            e = reg == ids[name]
            if not e.any(): continue
            for p in np.unique(pid[e]):
                if int(p) not in axes: continue
                o, dvec, rad = (np.array(axes[int(p)][0]), np.array(axes[int(p)][1]), axes[int(p)][2])
                k = e & (pid == p); Q = P[k] - o; rr = np.linalg.norm(Q - (Q @ dvec)[:, None] * dvec, axis=1)
                rr2 = rr + 0.05 * (L.vnoise(P[k] * 2.5, 53) - 0.5)
                ring = 0.5 + 0.5 * np.cos(2 * math.pi * rr2 * (5.0 if rad > 0.6 else 9.0))
                cc = col[k] * (1 - 0.20 * smooth(0.7, 1.0, ring))[:, None]
                cc = cc * (1 - 0.35 * (1 - smooth(0.0, 0.08, rr)))[:, None]
                rim = smooth(rad * 0.80, rad * 0.95, rr)
                cc = cc + (np.array((0.16, 0.10, 0.075)) - cc) * (0.85 * rim)[:, None]
                col[k] = cc
        # stems and reeds: darker at the root, light toward the tip, streaks along the blade
        for name in ("STEM", "REED"):
            s = reg == ids[name]
            if not s.any(): continue
            st = L.stretched(P[s], np.array(grain)[pid[s]], 6.0, 0.06, 55)
            tt = 0.25 + 0.55 * hgt[s] + 0.15 * N[s, 2] + 0.2 * (st - 0.5) + 0.15 * (med[s] - 0.5)
            col[s] = ramp(tt, sh[s], md[s], li[s])
        # petals: light at the tips, darker at the heart
        for name in ("PETY", "PETW", "PETP"):
            pm = reg == ids[name]
            if not pm.any(): continue
            for p in np.unique(pid[pm]):
                o, dvec, rad = (np.array(axes[int(p)][0]), np.array(axes[int(p)][1]), axes[int(p)][2])
                k = pm & (pid == p); Q = P[k] - o; rr = np.linalg.norm(Q - (Q @ dvec)[:, None] * dvec, axis=1)
                tt = 0.30 + 0.62 * np.clip(rr / rad, 0, 1) + 0.12 * N[k, 2] + 0.1 * (fine[k] - 0.5)
                col[k] = ramp(tt, sh[k], md[k], li[k])
        ce = reg == ids["CENTRE"]
        if ce.any():
            col[ce] = col[ce] * (1 - 0.35 * smooth(0.6, 0.8, L.vnoise(P[ce] * 40, 57)))[:, None]
        # moss on top faces of stone (and of parts flagged in moss{})
        for name, strength in MOSS.items():
            ms = reg == ids[name]
            if strength <= 0 or not ms.any(): continue
            m = smooth(0.30, 0.85, N[ms, 2]) * smooth(0.48, 0.64, big[ms] + 0.3 * (med[ms] - 0.5)) * strength
            mt = 0.38 + 0.30 * N[ms, 2] + 0.35 * (med[ms] - 0.5) + 0.12 * (fine[ms] - 0.5)
            mc = ramp(mt, *[np.tile(MOSS_T[k], (ms.sum(), 1)) for k in range(3)])
            col[ms] = col[ms] + (mc - col[ms]) * m[:, None]
        for p, strength in moss.items():
            ms = (pid == p) & np.isin(reg, [ids["BARK"], ids["DEAD"]])
            if not ms.any(): continue
            m = smooth(0.35, 0.85, N[ms, 2]) * smooth(0.50, 0.64, big[ms] + 0.3 * (med[ms] - 0.5)) * strength
            mt = 0.38 + 0.30 * N[ms, 2] + 0.35 * (med[ms] - 0.5)
            mc = ramp(mt, *[np.tile(MOSS_T[k], (ms.sum(), 1)) for k in range(3)])
            col[ms] = col[ms] + (mc - col[ms]) * m[:, None]
        return col
    return hook


# ------------------------------------------------------------------ checks, paint, export
def topo_check(ob):
    bm = bmesh.new(); bm.from_mesh(ob.data)
    q = sum(1 for f in bm.faces if len(f.verts) == 4); t = sum(1 for f in bm.faces if len(f.verts) == 3)
    ng = sum(1 for f in bm.faces if len(f.verts) > 4); bd = sum(1 for e in bm.edges if e.is_boundary)
    nm = sum(1 for e in bm.edges if not e.is_manifold); bm.free()
    return q, t, ng, bd, nm


def export_json(ob, img, slot, path):
    me = ob.data; me.calc_loop_triangles()
    W_, H_ = img.size; px = np.array(img.pixels[:], np.float32).reshape(H_, W_, 4)
    uv = me.uv_layers.active.data
    verts = [round(c, 4) for v in me.vertices for c in v.co]
    tris = [i for t in me.loop_triangles for i in t.vertices]
    tc, ar = [], []
    for t in me.loop_triangles:
        u = sum(uv[l].uv.x for l in t.loops) / 3; v = sum(uv[l].uv.y for l in t.loops) / 3
        tc.append(px[min(H_ - 1, max(0, int(v * H_))), min(W_ - 1, max(0, int(u * W_))), :3]); ar.append(t.area)
    tc = np.array(tc); a = np.array(ar)[:, None]; avg = (tc * a).sum(0) / a.sum()
    to255 = lambda c: [int(round(min(1, max(0, x)) * 255)) for x in c]
    part = {"name": ob.name, "parent": None, "pivot": [0.0, 0.0, 0.0], "color": to255(avg), "verts": verts, "tris": tris,
            "triColors": [x for c in tc for x in to255(c)],
            "triUVs": [round(c, 5) for t in me.loop_triangles for l in t.loops for c in uv[l].uv]}
    with open(path, "w") as fh:
        json.dump({"name": ob.name, "units": "studs",
                   "axes": "+Z up, origin = base centre on the ground (may dip below 0 to bury on slopes); Blender X = Roblox X, "
                           "Blender Y = Roblox -Z; verts in object space; triUVs v-up (use 1-v in Roblox) for " + ob.name + "_Color.png",
                   "slot": list(slot), "parts": [part]}, fh, separators=(",", ":"))
    return len(me.loop_triangles)


def build(name, fn, slot, size, ao, freq):
    K = Kit(name); fn(K); P = K.P
    grain = [list(g) for g in P.grain]
    ob = P.finish()
    q, t, ng, bd, nm = topo_check(ob)
    tris = 2 * q
    good = t == 0 and ng == 0 and bd == 0 and nm == 0 and tris < 500
    ws = [v.co for v in ob.data.vertices]
    lo = Vector((min(w.x for w in ws), min(w.y for w in ws), min(w.z for w in ws)))
    hi = Vector((max(w.x for w in ws), max(w.y for w in ws), max(w.z for w in ws)))
    fit = (max(-lo.x, hi.x) <= slot[0] / 2 + 1e-3 and max(-lo.y, hi.y) <= slot[1] / 2 + 1e-3 and hi.z <= slot[2] + 1e-3
           and -0.8 <= lo.z <= 0.0)
    good &= fit
    log("%-10s quads %3d = %3d tris (<500)  tris %d ngons %d boundary %d non-manifold %d | x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f in slot %s: %s"
        % (name, q, tris, t, ng, bd, nm, lo.x, hi.x, lo.y, hi.y, lo.z, hi.z, "x".join(str(s) for s in slot), "OK" if good else "FAIL"))
    L.unwrap(ob, margin=0.01, hid_scale=0.06)
    png = os.path.join(OUT, name + "_Color.png")
    img, st, ras, cov = L.paint_map(ob, size, png, ao_dist=ao, freq=freq, edge_w=0.05 * max(freq, 0.4), edge_s=0.6, ao_s=0.55,
                                    custom=make_hook(max(hi.z, 0.5), K.axes, K.moss, grain), bleed=12)
    if st["clash"]:
        fp = np.array([v.value for v in ob.data.attributes["part"].data]); cf = sorted(ras["clash_faces"])
        log("    clash faces by part:", {pn: int((fp[cf] == i).sum()) for i, pn in enumerate(K.P.part_names) if (fp[cf] == i).any()})
    pg = (not st["nan"]) and st["lum_min_visible"] > 0.02 and st["clash"] == 0
    good &= pg
    log("    paint %dpx: nan %s, min visible lum %.3f, UV clash %d, islands %d, coverage %.0f%% %s"
        % (size, st["nan"], st["lum_min_visible"], st["clash"], st["islands"], 100 * st["coverage"], "OK" if pg else "FAIL"))
    mat = bpy.data.materials.new(name + "_Mat"); nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); bsdf.inputs["Roughness"].default_value = 0.9
    ob.data.materials.clear(); ob.data.materials.append(mat)
    OK[0] &= good
    if good:
        export_json(ob, img, slot, os.path.join(OUT, name + "_mesh.json"))
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, name + ".fbx"), use_selection=True, object_types={"MESH"},
                                 mesh_smooth_type="FACE", add_leaf_bones=False, apply_scale_options="FBX_SCALE_ALL",
                                 path_mode="COPY", embed_textures=True)
    return ob, (lo, hi), tris


# ------------------------------------------------------------------ renders
def setup_render(res):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"; sc.display.shading.color_type = "TEXTURE"; sc.display.shading.show_cavity = False
    sc.render.resolution_x, sc.render.resolution_y = res
    w = sc.world or bpy.data.worlds.new("W"); sc.world = w; w.color = (0.55, 0.60, 0.66)
    return sc


def ground(size, loc=(0, 0, 0)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=loc); g = bpy.context.object
    m = bpy.data.materials.new("G")
    img = bpy.data.images.load(os.path.join(HERE, "..", "terrain", "textures", "Grass_Color.png"))
    nt = m.node_tree; bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (size / 10, size / 10, 1)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"]); nt.links.new(mp.outputs["Vector"], tx.inputs["Vector"])
    nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"]); nt.nodes.active = tx
    g.data.materials.append(m); return g


def shoot(sc, cam, path, loc, tgt, lens=50):
    cam.location = Vector(loc); cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens; sc.render.filepath = path; bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    built = {}
    for name, fn, slot, size, ao, freq in PROPS:
        built[name] = build(name, fn, slot, size, ao, freq)
    for f in os.listdir(REN):
        if f.endswith(".png"): os.remove(os.path.join(REN, f))
    sc = setup_render((640, 640))
    cd = bpy.data.cameras.new("Cam"); cam = bpy.data.objects.new("Cam", cd); sc.collection.objects.link(cam); sc.camera = cam
    obs = {n: b[0] for n, b in built.items()}
    for o in obs.values(): o.hide_render = True
    g = ground(60)
    for name, (ob, (lo, hi), tris) in built.items():
        ob.hide_render = False
        c = (lo + hi) / 2; ext = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
        d = Vector((1.0, -1.25, 0.55)).normalized() * ext * 2.3
        shoot(sc, cam, os.path.join(REN, name + ".png"), c + d, c, 50)
        ob.hide_render = True
    # lineup with the Fox for scale
    layout = {"Tree_Oak": (-14, 12), "Tree_Pine": (-4, 13), "Tree_Birch": (6, 12), "Rock_A": (-15, 2), "Rock_B": (-5, 3),
              "Rock_C": (5, 2), "Bush_A": (13, 4), "Bush_B": (14, -3), "Bush_C": (13, 10), "Log": (-12, -6), "Stump": (-4, -6),
              "Perch": (1, -6), "Reeds": (6, -6), "Flowers": (-6, -12)}
    for n, (x, y) in layout.items():
        obs[n].location = (x, y, 0); obs[n].hide_render = False
    g.scale = (1.4, 1.4, 1)
    fox = os.path.join(HERE, "..", "Fox", "Fox.blend")
    try:
        with bpy.data.libraries.load(fox, link=False) as (src, dst):
            dst.objects = [n for n in src.objects]
        for o in dst.objects:
            if o is None: continue
            sc.collection.objects.link(o)
            if o.parent is None: o.location = (10, -11, 0); o.rotation_euler = (0, 0, math.radians(200))
        log("Fox appended for scale")
    except Exception as e:
        log("Fox not appended:", e)
    sc.render.resolution_x, sc.render.resolution_y = 1600, 1000
    shoot(sc, cam, os.path.join(REN, "lineup.png"), (16, -46, 22), (-1, 2, 4.5), 40)
    shoot(sc, cam, os.path.join(REN, "lineup_low.png"), (14, -24, 3.2), (-2, 0, 3.0), 30)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "props.blend"))
    tot = {n: b[2] for n, b in built.items()}
    with open(os.path.join(HERE, "report.txt"), "w") as fh:
        fh.write("\n".join(REPORT) + "\nTRIS " + json.dumps(tot) + "\nALL " + ("OK" if OK[0] else "FAIL") + "\n")
    with open(os.path.join(OUT, "props_index.json"), "w") as fh:
        json.dump({"kinds": KINDS, "slots": {n: list(s) for n, _, s, *_ in PROPS}, "tris": tot}, fh, indent=1)
    print("ALL", "OK" if OK[0] else "FAIL")
    sys.exit(0 if OK[0] else 1)


if __name__ == "__main__":      # build_food.py imports the Kit / paint / export helpers from here
    main()
