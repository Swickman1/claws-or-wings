"""UI art drawn by code (the Deadly Hide and Seek method: what must be exact is never AI-drawn). White, tinted in Studio.
an_burst = hard uneven speed-line burst, an_lines_1..3 = thin focus lines in three drawings (swapped = the line boils),
an_tone = comic dots growing downward, glow = round soft light, shine = light streak, fx_star = four-point spark.
Run:  python -I art/ui/make.py <out folder>   then  UPLOAD_USER=<place owner> node tools/upload_images.js art/ui/out"""
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]
N, S = 1024, 3
C = N * S / 2
def blank(): return Image.new("L", (N * S, N * S), 0)
def save(im, name, size=None):
    a = im.resize(size or (N, N), Image.LANCZOS); out = Image.new("RGBA", a.size, (255, 255, 255, 0)); out.putalpha(a); out.save(f"{OUT}/{name}.png")
def at(a, r): return (C + math.cos(a) * r * C, C + math.sin(a) * r * C)
def spike(d, a, wide, tip, fill, bend=0.0):
    mid = tip + (1.5 - tip) * 0.45
    d.polygon([at(a + bend, tip), at(a - wide * 0.22, mid), at(a - wide / 2, 1.5), at(a + wide / 2, 1.5), at(a + wide * 0.16, mid)], fill=fill)
random.seed(11); im = blank(); d = ImageDraw.Draw(im); n = 16
for i in range(n):
    step = 2 * math.pi / n; m = i * step + random.uniform(-0.2, 0.2) * step; w = step * random.choice([0.34, 0.5, 0.62, 0.74])
    spike(d, m, w, random.uniform(0.05, 0.17), 255 if i % 3 else 165)
    if i % 2 == 0: spike(d, m + w * random.uniform(-0.2, 0.2), w * 0.12, random.uniform(0.35, 0.6), 0)
    if random.random() < 0.7: spike(d, m + step * 0.5, step * 0.07, random.uniform(0.3, 0.55), 255)
save(im, "an_burst")
for f in range(3):
    random.seed(40 + f); im = blank(); d = ImageDraw.Draw(im)
    for b in range(26):
        m = b / 26 * 2 * math.pi + random.uniform(-0.08, 0.08)
        for _ in range(random.randint(2, 5)): spike(d, m + random.gauss(0, 0.035), random.uniform(0.004, 0.02), random.uniform(0.42, 0.8), 255)
    save(im, f"an_lines_{f + 1}")
im = blank(); d = ImageDraw.Draw(im); p = 32 * S; y, row = 0, 0
while y < N * S + p:
    r = p * 0.40 * max(0, (y / (N * S)) - 0.08) ** 0.8; x = (row % 2) * p / 2
    while x < N * S + p:
        if r > 1.5: d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        x += p
    y += p / 2; row += 1
save(im, "an_tone")
def white(a):
    out = np.zeros(a.shape + (4,), np.uint8); out[..., :3] = 255; out[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8); return Image.fromarray(out)
y, x = np.mgrid[0:512, 0:512].astype(np.float32)
r = np.hypot(x - 255.5, y - 255.5) / 256
white(np.clip(1 - r, 0, 1) ** 2.2).save(f"{OUT}/glow.png")
y, x = np.mgrid[0:64, 0:256].astype(np.float32)
white(np.sin(np.pi * x / 255) ** 3).save(f"{OUT}/shine.png")
# spark: a four-point star with pinched sides
Q = 96 * 4; im = Image.new("L", (Q, Q), 0); d = ImageDraw.Draw(im); c = Q / 2; pts = []
for k in range(8):
    a = k * math.pi / 4 - math.pi / 2; rr = c * (0.96 if k % 2 == 0 else 0.2); pts.append((c + math.cos(a) * rr, c + math.sin(a) * rr))
d.polygon(pts, fill=255); save(im, "fx_star", (96, 96))
