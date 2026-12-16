"""Boar (tier 4, new 2026-12-16): same part names / parents / pose set as the Fox rig so quadruped animations transfer.

Run: blender.exe -b --factory-startup --python-exit-code 1 -P build_boar.py   then paint_boar.py
Silhouette: massive shoulders with a thick bristly dorsal crest, wedge head, flat snout disc, curved tusks (inside Head),
small thick triangular ears, short stout legs with dark hooves, short thin tail with a tuft.
Rook's review rules (models/remodel/REVIEW_RULES.md) built in:
 1 tail joints: each segment's visible front blends from the previous segment's radius and starts 0.08 inside it
 2 end caps: visible ends are domes (<=20 deg per band, so no sharp-edge ring at a tip)
 3 crest / ears / jowl tufts / tusks are lathed shells with real thickness, sunk into and hugging the body
 4 leg tops sunk >=0.35 studs inside the body
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "kit"))
from creaturekit import Creature, Y, DOWN
from remodelkit import lathe2, smooth_profile, paw
from mathutils import Vector

K = Creature("Boar", HERE, tri_budget=4800, colours={
    "Fur": (0.30, 0.24, 0.20, 1), "Crest": (0.16, 0.13, 0.11, 1), "Dark": (0.10, 0.08, 0.07, 1),
    "Snout": (0.62, 0.47, 0.45, 1), "Tusk": (0.88, 0.84, 0.74, 1), "Eye": (0.03, 0.03, 0.04, 1)})
N_BODY, N_HEAD, N_LEG, N_TAIL = 16, 16, 14, 12   # >=12 sides: <30 deg per facet = smooth shading


def along_y(keys, steps=2):
    return [(Vector((0, y, z)), Y, r, su, sv) for y, r, z, su, sv in smooth_profile(keys, steps)]


def dome(c, axis, R, su, sv, depth=1.0, angles=(18, 36, 54, 70, 84), frame_axis=None):
    """rule 2: rounded end beyond ring (c, R): bands of <=18 deg so no sharp edge / grey ring at the tip.
    frame_axis = the shell's own ring axis, so the dome rings keep the same winding as the rings they continue"""
    fa = frame_axis or axis
    return [(c + axis * (R * depth * math.sin(math.radians(a))), fa, max(R * math.cos(math.radians(a)), 0.005), su, sv)
            for a in angles]


def top_z(rings, y):
    """top of a torso profile (rings along +Y) at y"""
    pts = sorted((c.y, c.z + r * sv) for c, _, r, su, sv in rings)
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        if y0 <= y <= y1:
            return z0 + (z1 - z0) * (y - y0) / (y1 - y0)
    return pts[0][1] if y < pts[0][0] else pts[-1][1]


def interp(tab, y):
    for (y0, v0), (y1, v1) in zip(tab, tab[1:]):
        if y0 <= y <= y1:
            return v0 + (v1 - v0) * (y - y0) / (y1 - y0)
    return tab[0][1] if y < tab[0][0] else tab[-1][1]


# ---- torso: a wedge. Body1 = tall massive shoulders (highest point over the front legs, deep chest hanging low),
#      Body2 = smaller, lower, rounded rump. Nose to rump 3.79 studs.
B1 = along_y([(-0.30, 0.36, 1.02, 0.84, 0.95), (-0.05, 0.50, 1.08, 0.86, 1.05), (0.30, 0.60, 1.15, 0.88, 1.18),
              (0.60, 0.62, 1.18, 0.86, 1.22), (0.90, 0.56, 1.17, 0.84, 1.16), (1.12, 0.44, 1.15, 0.84, 1.05),
              (1.30, 0.30, 1.15, 0.86, 0.95), (1.40, 0.14, 1.15, 0.90, 0.90)])
B2 = along_y([(-1.20, 0.44, 0.92, 0.88, 1.00), (-0.95, 0.46, 0.94, 0.88, 1.00), (-0.60, 0.48, 0.98, 0.86, 1.02),
              (-0.25, 0.50, 1.03, 0.86, 1.06), (0.05, 0.46, 1.05, 0.86, 1.04), (0.22, 0.30, 1.00, 0.85, 1.00)])
B2 = list(reversed(dome(Vector((0, -1.20, 0.92)), -Y, 0.44, 0.88, 1.00, depth=0.80, frame_axis=Y))) + B2

# ---- mane: ONE ridge profile along the spine, tall and thick over the shoulders, tapering back to the rump.
#      Body1 carries y -0.10..0.97, Body2 carries y -1.12..0.05 and starts INSIDE Body1's ridge (same line, 0.95x the
#      section) so at rest it reads as one mane. Rule 3: lens section 0.6 wide : 1 tall, sunk 35% into the back.
MANE = [(-1.15, 0.03), (-1.00, 0.10), (-0.50, 0.17), (0.00, 0.22), (0.30, 0.27), (0.55, 0.30), (0.78, 0.25),
        (0.92, 0.12), (0.98, 0.03)]


def spine_top(y):
    return max(top_z(B1, y), top_z(B2, y))


def mane(p, y0, y1, scale=1.0, round_back=False, round_front=False, steps=8):
    rings = []
    for i in range(steps + 1):
        y = y0 + (y1 - y0) * i / steps
        h = max(interp(MANE, y) * scale, 0.012)
        rings.append((Vector((0, y, spine_top(y) - 0.35 * h)), Y, h, 0.60, 1.0))
    def cap(c, h, sgn):   # rule 2: rounded ridge end (bands <= 25 deg)
        return [(c + Y * (sgn * 0.6 * h * math.sin(math.radians(t))), Y, max(h * math.cos(math.radians(t)), 0.012), 0.60, 1.0)
                for t in (25, 50, 70, 85)]
    if round_back:
        c, _, h, _, _ = rings[0]
        rings = list(reversed(cap(c, h, -1))) + rings
    if round_front:
        c, _, h, _, _ = rings[-1]
        rings = rings + cap(c, h, 1)
    lathe2(K, p, rings, 10, "Crest")


p = K.part("Body1", (0, 0.40, 1.08), None)
lathe2(K, p, B1, N_BODY, "Fur")
mane(p, -0.10, 0.97, round_back=True)

p = K.part("Body2", (0, -0.20, 1.02), "Body1")
rs = lathe2(K, p, B2, N_BODY, "Fur")
p.sink = rs[-1]
mane(p, -1.12, 0.05, scale=0.95, round_front=True)

# ---- head: thick neck sunk in the shoulders, high brow, long wedge to a flat snout disc
H = along_y([(0.90, 0.27, 1.13, 1.00, 1.00), (1.05, 0.41, 1.16, 1.00, 1.00), (1.25, 0.42, 1.17, 0.95, 1.00),
             (1.45, 0.38, 1.12, 0.90, 0.95), (1.65, 0.30, 1.02, 0.85, 0.92), (1.85, 0.23, 0.91, 0.86, 0.90),
             (2.02, 0.185, 0.82, 0.95, 0.86), (2.12, 0.165, 0.79, 1.00, 0.85)])
p = K.part("Head", (0, 1.15, 1.15), "Body1")
rs = lathe2(K, p, H, N_HEAD, "Fur")
p.sink = rs[0]
# flat snout disc (the flat front is the look; its rim reads as the disc edge)
c = Vector((0, 2.08, 0.79))
lathe2(K, p, [(c + Y * dy, Y, r, 1.12, 0.84) for dy, r in [(0.0, 0.15), (0.07, 0.172), (0.13, 0.17), (0.155, 0.15)]],
       N_HEAD, "Snout")
for sx in (1, -1):
    # small eyes high on the wedge
    ax = Vector((sx, 0.45, 0.25)).normalized()
    c = Vector((sx * 0.285, 1.48, 1.22))
    lathe2(K, p, [(c + ax * dx, ax, r, 1.0, 0.85) for dx, r in [(-0.03, 0.024), (0.0, 0.034), (0.016, 0.027), (0.026, 0.01)]], 8, "Eye")
    # curved tusk: out of the snout side, up and back (rule 3: a real horn, not a flap)
    path = [Vector((sx * 0.10, 1.97, 0.76)), Vector((sx * 0.21, 2.00, 0.74)), Vector((sx * 0.275, 1.99, 0.80)),
            Vector((sx * 0.30, 1.94, 0.89)), Vector((sx * 0.295, 1.87, 0.96)), Vector((sx * 0.28, 1.82, 0.99))]
    rad = [0.048, 0.046, 0.040, 0.031, 0.019, 0.007]
    rings = []
    for i, (q, r) in enumerate(zip(path, rad)):
        d = (path[min(i + 1, 5)] - path[max(i - 1, 0)]).normalized()
        rings.append((q, d, r, 1.0, 1.0))
    lathe2(K, p, rings, 8, "Tusk")

# ---- ears: small, thick, triangular, facing forward-out
ear_dir = Vector((0.45, -0.25, 1.0)).normalized()
p = K.part("EarL", (0.20, 1.30, 1.45), "Head")
rs = lathe2(K, p, [(p.pivot + ear_dir * t, ear_dir, r, 0.42, 1.0) for t, r in
                   [(-0.06, 0.05), (0.0, 0.09), (0.08, 0.115), (0.18, 0.085), (0.27, 0.045), (0.33, 0.012)]], 12, "Fur")
p.sink = rs[0]
K.mirror("EarL", "EarR", parent="Head")

# ---- front legs: thick forearm, short cannon, dark hoof (rules 4+6: top rings 0.5-0.7 deep in the chest, so a 30 deg
#      swing back opens no notch at the belly)
p = K.part("LegFL", (0.28, 0.55, 0.62), "Body1")   # under the shoulder mass
x, y = 0.28, 0.55
rs = lathe2(K, p, [(Vector((x, y, z)), DOWN, r, su, sv) for z, r, su, sv in
                   [(1.16, 0.12, 1.0, 1.1), (1.00, 0.16, 0.95, 1.15), (0.84, 0.17, 0.95, 1.15), (0.68, 0.17, 0.95, 1.15), (0.52, 0.14, 0.95, 1.1),
                    (0.38, 0.105, 1.0, 1.0), (0.26, 0.085, 1.0, 1.0), (0.16, 0.08, 1.0, 1.0), (0.10, 0.08, 1.0, 1.0)]], N_LEG, "Fur")
paw(K, p, Vector((x, y + 0.03, 0.065)), 0.21, 0.17, 0.13, "Dark")
p.sink = rs[0]
K.mirror("LegFL", "LegFR", parent="Body1")

# ---- hind legs: big ham, hock, dark hoof (rule 7: top rings inside the rump, the widest ring just at the body surface)
p = K.part("LegBL", (0.28, -0.90, 0.64), "Body2")   # near the rump end
d1, d2, d3 = Vector((0.1, 0.1, -1)).normalized(), Vector((0, -0.1, -1)).normalized(), Vector((0, -0.25, -1)).normalized()
rs = lathe2(K, p, [(Vector((0.22, -0.94, 1.06)), d1, 0.14, 1.0, 1.0), (Vector((0.24, -0.93, 0.94)), d1, 0.18, 0.85, 1.1),
                   (Vector((0.25, -0.92, 0.80)), d1, 0.20, 0.80, 1.1), (Vector((0.27, -0.90, 0.62)), d1, 0.18, 0.84, 1.08),
                   (Vector((0.28, -0.88, 0.46)), d2, 0.135, 0.9, 1.0), (Vector((0.28, -0.92, 0.33)), d3, 0.095, 1.0, 1.0),
                   (Vector((0.28, -0.95, 0.21)), d3, 0.082, 1.0, 1.0), (Vector((0.28, -0.97, 0.12)), d3, 0.078, 1.0, 1.0)], N_LEG, "Fur")
paw(K, p, Vector((0.28, -0.94, 0.065)), 0.21, 0.17, 0.13, "Dark")
p.sink = rs[0]
K.mirror("LegBL", "LegBR", parent="Body2")

# ---- tail: short thin chain with a tuft (rule 1: overlapped, tapered joints; rule 2: domed tip)
# root deep in the rump (Tail1 is mostly a hidden rod, exits at s~0.80) so the three joints have enough lever to
# lift the tip in tailUp even though Body2 tips the rump down 12 deg
P0 = Vector((0, -0.83, 1.10))
D = Vector((0, -1, -0.42)).normalized()
R = [(0.0, 0.07), (0.80, 0.07), (0.95, 0.058), (1.10, 0.05), (1.20, 0.065), (1.30, 0.08), (1.38, 0.07)]
TAIL_END = 1.38


def rad(s):
    for (s0, r0), (s1, r1) in zip(R, R[1:]):
        if s0 <= s <= s1:
            return r0 + (r1 - r0) * (s - s0) / (s1 - s0)
    return R[-1][1]


SEG = [("Tail1", "Body2", 0.0, 0.85), ("Tail2", "Tail1", 0.85, 1.08), ("Tail3", "Tail2", 1.08, TAIL_END)]
for i, (name, parent, s0, s1) in enumerate(SEG):
    p = K.part(name, P0 + D * s0, parent)
    if i == 0:
        ss = [(-0.08, 0.45 * rad(0)), (-0.03, rad(0)), (0.05, rad(0.05)), (0.70, rad(0.70))]
    else:
        # ball joint (same as the fixed Fox tail): starts inside the previous segment's end ball
        ss = [(s0 - 0.03, 0.55 * rad(s0)), (s0 + 0.01, 0.96 * rad(s0)), (s0 + 0.05, rad(s0 + 0.05))]
    ss += [(s, rad(s)) for s in (s0 + 0.12, s0 + 0.22) if ss[-1][0] + 0.03 < s < s1 - 0.02]
    rings = [(P0 + D * s, D, r, 1.0, 1.0) for s, r in ss]
    # every segment ends in a round ball (rule 1 + 2): rings at s1 + r0 sin a, r0 cos a; the tip rounds off to r 0.01
    # rule 5: a joint ball is ~0.85x the child's front radius (0.96 rad(s1)) so the child's wall flows over it
    last = s1 >= TAIL_END
    r0 = (0.97 if last else 0.85 * 0.96) * rad(s1)
    angs = (0, 30, 55, 75, 86) if last else (0, 35, 62, 82)
    rings += [(P0 + D * (s1 + r0 * math.sin(math.radians(a))), D, max(r0 * math.cos(math.radians(a)), 0.01), 1.0, 1.0)
              for a in angs]
    rs = lathe2(K, p, rings, N_TAIL, "Fur")
    p.sink = rs[0]

ORDER = ["Body1", "Body2", "Head", "EarL", "EarR", "LegFL", "LegFR", "LegBL", "LegBR", "Tail1", "Tail2", "Tail3"]
POSES = {
    "rest": {},
    "poseA": {"LegFL": (30, 0, 0), "LegFR": (-30, 0, 0), "LegBL": (-30, 0, 0), "LegBR": (30, 0, 0),
              "Head": (-15, 0, 25), "Body2": (0, 0, -10), "EarL": (20, 0, 0), "EarR": (-20, 0, 15),
              "Tail1": (0, 0, 25), "Tail2": (0, 0, 25), "Tail3": (0, 0, 25)},
    "poseB": {"LegFL": (-30, 0, 0), "LegFR": (30, 0, 0), "LegBL": (30, 0, 0), "LegBR": (-30, 0, 0),
              "Head": (20, 0, -25), "Body2": (12, 0, 0), "EarL": (-20, 15, 0), "EarR": (25, -15, 0),
              "Tail1": (25, 0, -15), "Tail2": (25, 0, -15), "Tail3": (25, 0, -15)},
    "eat": {"Head": (-40, 0, 0), "EarL": (-20, 0, 0), "EarR": (-20, 0, 0), "Tail1": (10, 0, 0), "Tail2": (10, 0, 0)},
    "eatTurn": {"Head": (-40, 0, 20), "Body2": (6, 0, 0)},
    "tailUp": {"Tail1": (-15, 0, 0), "Tail2": (-15, 0, 0), "Tail3": (-15, 0, 0), "Body2": (12, 0, 0),
               "LegFL": (30, 0, 0), "LegFR": (-30, 0, 0), "LegBL": (-30, 0, 0), "LegBR": (30, 0, 0)},
    "tailUpSwish": {"Tail1": (-15, 0, 20), "Tail2": (-15, 0, 20), "Tail3": (-15, 0, 20)},
}


def nose_reach(k):
    k._apply(ORDER, POSES["eat"])
    z = min(v.z for v in k.world_verts("Head"))
    k._apply(ORDER, {})
    return -0.02 <= z <= 0.30, "eat pose: lowest point of the head %.2f studs above ground (want 0..0.30)" % z


def tail_up(k):
    k._apply(ORDER, POSES["tailUp"])
    tip = max(k.world_verts("Tail3"), key=lambda v: -v.y)
    k._apply(ORDER, {})
    rest = max(k.world_verts("Tail3"), key=lambda v: -v.y)
    return tip.z > rest.z, "tailUp: tail tip z %.2f (rest %.2f)" % (tip.z, rest.z)


def same_rig(k):
    """names, parents, order and pose set identical to the Fox rig (pivots differ: different animal)"""
    import json
    src = os.path.join(HERE, "..", "Fox", "fox_rig.json")
    fox = json.load(open(src))
    fp = [(q["name"], q["parent"].replace("FoxRig", "BoarRig")) for q in fox["parts"]]
    bp = [(n, k.parts[n].parent or "BoarRig") for n in ORDER]
    good = fp == bp and set(fox["posesTested"]) == set(POSES)
    return good, "same part names / parents / order / pose set as the Fox rig" + ("" if good else ": %s vs %s" % (bp, fp))


def leg_sink(k):
    """rule 4: every leg's top ring sits well inside the body"""
    worst = 9.0
    for n in ("LegFL", "LegBL"):
        P = k.parts[n]
        top = max(v.z for v in k.world_verts(n))
        worst = min(worst, top - 0.62)
    return worst > 0.3, "leg tops %.2f studs above the belly line (sunk)" % worst


VIEWS = {"side": ((11.0, -0.1, 1.1), (0, 0.1, 1.0), 5.6),
         "front": ((0, 11.0, 1.0), (0, 0, 1.0), 3.4),
         "three_quarter": ((6.8, 6.0, 4.0), (0, 0.0, 0.9), None)}
CLOSEUPS = [("tailUpSwish_closeup_tail.png", "tailUpSwish", (3.6, -2.8, 1.8), (0, -2.1, 0.95)),
            ("poseA_closeup_head.png", "poseA", (2.4, 3.6, 2.0), (0, 1.6, 1.1))]
K.finish(ORDER, POSES, VIEWS, CLOSEUPS, ref_block_at=(-3.0, 2.6, 0.5),
         checks=[("same rig", same_rig), ("nose reach", nose_reach), ("tail up", tail_up), ("leg sink", leg_sink)])
