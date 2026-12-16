"""Paint the remodelled Crow: 1024 colour map + matte roughness map, Rook's lightkit painter + the shared feather hook.
Run after build_crow.py:  blender -b --factory-startup --python-exit-code 1 -P paint_crow.py
Near-black all over (no pale belly, per Rook); blue-purple sheen on the upper surfaces, feather edges along wings and
tail running across every segment seam and tip cap (marks are positional, not per-shell), coverts on the flanks so the
folded wing still reads.
"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "kit"))
from furpaint import run, L

TONES = {
    "BLK": [(0.036, 0.035, 0.046), (0.068, 0.066, 0.085), (0.17, 0.165, 0.21)],
    "SHN": [(0.038, 0.037, 0.052), (0.074, 0.072, 0.098), (0.19, 0.18, 0.25)],
    "BEK": [(0.040, 0.040, 0.045), (0.11, 0.11, 0.12), (0.32, 0.32, 0.34)],
    "EYE": [(0.05, 0.035, 0.03), (0.16, 0.10, 0.05), (0.40, 0.28, 0.12)],
}
EDGE_HL = {"BLK": 0.0, "SHN": 0.0, "BEK": 0.4, "EYE": 0.0}
EDGE_DK = {"BLK": 0.5, "SHN": 0.5, "BEK": 0.5, "EYE": 0.0}
SHEEN = np.array((0.14, 0.13, 0.25))     # blue-purple gloss colour
WINGS = ("WingL1", "WingL2", "WingL3", "WingR1", "WingR2", "WingR3")


def region_of(part, mat, centre):
    return {"Black": "BLK", "Sheen": "SHN", "Beak": "BEK", "Eye": "EYE"}[mat.split("_")[-1]]


def marks(x):
    P, N, nz, col = x["P"], x["N"], x["nz"], x["col"]
    feather = x["masks"]["BLK"] | x["masks"]["SHN"]
    # gloss: upper surfaces pick up the blue-purple sheen, broken up by the big noise
    sheen = 0.26 * L.smooth(0.25, 0.95, nz) * (0.55 + 0.9 * x["c"]["big"])
    col = np.where(feather[:, None], col + (SHEEN - col) * np.clip(sheen, 0, 0.6)[:, None], col)
    wing = np.zeros(len(P), bool)
    for n in WINGS: wing |= x["part"](n)
    ax = np.abs(P[:, 0])
    # wing feather rows: bands across the span (secondaries/primaries), stronger toward the trailing edge
    rows = np.sin(ax * 26.0 + P[:, 1] * 4.0) * 0.5 + 0.5
    trail = L.smooth(0.0, -0.18, P[:, 1] - (0.12 - 0.21 * (ax / 1.5 - 0.14)))
    wcol = col * (1 - (0.10 + 0.18 * trail) * L.smooth(0.55, 0.95, rows))[:, None]
    col = np.where((wing & feather)[:, None], wcol, col)
    # tail: feather shafts fanning from the root
    tail = x["part"]("Tail1") & feather
    ang = np.arctan2(P[:, 0], -(P[:, 1] + 0.55))
    shafts = 1 - 0.20 * L.smooth(0.75, 0.97, np.cos(ang * 34) * 0.5 + 0.5) * L.smooth(-0.75, -1.0, P[:, 1])
    col = np.where(tail[:, None], col * shafts[:, None], col)
    # flank coverts on the body (reads as the folded wing when perched): a touch more sheen
    body = x["part"]("Body1") & feather
    flank = L.smooth(0.18, 0.30, ax) * L.smooth(0.62, 0.80, P[:, 2]) * L.smooth(-0.85, -0.55, P[:, 1]) * L.smooth(0.45, 0.20, P[:, 1])
    fc = col + (SHEEN - col) * 0.12 * (0.5 + x["c"]["med"])[:, None]
    return np.where(body[:, None], col + (fc - col) * flank[:, None], col)


CFG = dict(fur=["BLK", "SHN"], ztop=1.45, legs=[], cream=None, back=0.0, strokes=(26.0, 54.0, 0.30, 0.10, 0.06),
           ramps=["BEK"], eyes={"EYE": [(0.1875, 0.675, 1.2)]}, marks=marks, roughness=0.95)
SHOTS = [("rest_three_quarter.png", "rest", (5.0, 4.4, 3.3), (0, -0.15, 0.9), 50),
         ("fold_three_quarter.png", "fold", (4.2, 3.6, 2.6), (0, -0.15, 0.85), 50),
         ("fold_side.png", "fold", (7.5, -0.15, 1.1), (0, -0.15, 0.9), 40),
         ("closeup_head.png", "fold", (1.8, 2.3, 1.7), (0, 0.6, 1.17), 50),
         ("closeup_back.png", "fold", (-2.0, -3.0, 2.4), (0, -0.5, 0.9), 50),
         ("upstroke_closeup_back.png", "upstroke", (-2.6, -4.0, 2.8), (0.3, -0.6, 1.1), 40),
         ("downstroke_front.png", "downstroke", (0.0, 9.0, 1.2), (0, 0.0, 1.0), 35),
         ("rest_closeup_wingtip.png", "rest", (2.2, -1.0, 3.0), (1.75, -0.1, 1.0), 50),
         ("player_distance.png", "fold", (15.0, 13.0, 9.0), (0, -0.15, 0.9), 50),
         ("rest_side.png", "rest", (7.5, -0.15, 1.1), (0, -0.15, 0.9), 40)]
KW = dict(ao_dist=0.45, freq=0.3, edge_w=0.03, edge_s=0.6, ao_s=0.4, seed=19, ss=2, bleed=14)
run(HERE, "Crow", 1024, TONES, EDGE_HL, EDGE_DK, region_of, CFG, SHOTS, KW)
