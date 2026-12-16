"""UI art for the Dusk Camp look, drawn by code (what must be exact is never AI-drawn). All white, tinted in Studio.
hill_a / hill_b = rolling hill silhouettes, pines = a tree line that tiles sideways, moon = a disc with soft craters,
glow = round soft light (fireflies, lantern), fx_star = four-point twinkle, paw / wing = the Land / Flying icons,
feather = thrown when a flyer is picked.
Run:  python -I art/ui/make.py art/ui/out   then  UPLOAD_USER=<uploader> node tools/upload_images.js art/ui/out
      node art/ui/write.js src/ReplicatedStorage/Shared/Interface/Art.luau"""
import math, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
OUT = sys.argv[1]
S = 4  # supersample


def save(mask, name, size):
    a = mask.resize(size, Image.LANCZOS)
    out = Image.new("RGBA", size, (255, 255, 255, 0))
    out.putalpha(a)
    out.save(f"{OUT}/{name}.png")


def white(a):
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(out)


# hills: everything under a sum of slow waves. The ends meet, so a hill can also tile
def hill(name, waves, base):
    W, H = 1024 * S, 256 * S
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    pts = []
    for x in range(0, W + 1, 8):
        t = x / W * 2 * math.pi
        y = base + sum(amp * math.sin(k * t + ph) for k, amp, ph in waves)
        pts.append((x, H * (1 - y)))
    d.polygon(pts + [(W, H), (0, H)], fill=255)
    save(im, name, (1024, 256))


hill("hill_a", [(1, 0.26, -0.6), (2, 0.07, 1.9), (3, 0.03, 0.4)], 0.56)
hill("hill_b", [(1, 0.20, 2.3), (2, 0.11, -0.4), (5, 0.015, 1.0)], 0.52)

# pines: a ground line with trees of three stacked tiers; trees wrap around the edge so the strip tiles
random.seed(7)
W, H = 1024 * S, 256 * S
im = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(im)
ground = H * 0.80
d.rectangle([0, ground, W, H], fill=255)
x = 0.0
while x < W:
    tall = H * random.uniform(0.34, 0.74)
    wide = tall * random.uniform(0.30, 0.40)
    for shift in (-W, 0, W):
        cx = x + shift
        for tier in range(3):
            top = ground - tall + tier * tall * 0.24
            low = ground - tall + (tier + 1) * tall * 0.36 + (tall * 0.0 if tier < 2 else tall * 0.02)
            half = wide * (0.42 + tier * 0.29)
            d.polygon([(cx, top), (cx - half, low), (cx + half, low)], fill=255)
        d.rectangle([cx - wide * 0.07, ground - tall * 0.2, cx + wide * 0.07, ground + 4], fill=255)
    x += wide * random.uniform(0.9, 2.1)
save(im, "pines", (1024, 256))

# moon: a disc; craters are a little thinner, so the sky tints them
Q = 512 * S
im = Image.new("L", (Q, Q), 0)
d = ImageDraw.Draw(im)
d.ellipse([Q * 0.02, Q * 0.02, Q * 0.98, Q * 0.98], fill=255)
for cx, cy, r in [(0.34, 0.33, 0.11), (0.63, 0.27, 0.06), (0.60, 0.60, 0.14), (0.30, 0.66, 0.07), (0.76, 0.44, 0.04), (0.45, 0.82, 0.05)]:
    d.ellipse([Q * (cx - r), Q * (cy - r), Q * (cx + r), Q * (cy + r)], fill=206)
save(im, "moon", (512, 512))

# glow: round soft light
y, x = np.mgrid[0:512, 0:512].astype(np.float32)
r = np.hypot(x - 255.5, y - 255.5) / 256
white(np.clip(1 - r, 0, 1) ** 2.2).save(f"{OUT}/glow.png")

# twinkle: a four-point star with pinched sides
Q = 96 * S
im = Image.new("L", (Q, Q), 0)
d = ImageDraw.Draw(im)
c = Q / 2
pts = []
for k in range(8):
    a = k * math.pi / 4 - math.pi / 2
    rr = c * (0.96 if k % 2 == 0 else 0.2)
    pts.append((c + math.cos(a) * rr, c + math.sin(a) * rr))
d.polygon(pts, fill=255)
save(im, "fx_star", (96, 96))


def blob(Q, cx, cy, rx, ry, deg):
    layer = Image.new("L", (Q, Q), 0)
    ImageDraw.Draw(layer).ellipse([Q / 2 - rx * Q, Q / 2 - ry * Q, Q / 2 + rx * Q, Q / 2 + ry * Q], fill=255)
    layer = layer.rotate(deg, resample=Image.BICUBIC)
    return ImageChops.offset(layer, int((cx - 0.5) * Q), int((cy - 0.5) * Q))


def union(Q, blobs):
    im = Image.new("L", (Q, Q), 0)
    for b in blobs:
        im = ImageChops.lighter(im, blob(Q, *b))
    return im


# paw: a wide pad under four toes
Q = 128 * S
save(union(Q, [(0.50, 0.66, 0.25, 0.19, 0), (0.33, 0.60, 0.11, 0.13, 30), (0.67, 0.60, 0.11, 0.13, -30),
               (0.17, 0.41, 0.085, 0.115, 20), (0.37, 0.24, 0.09, 0.125, 6), (0.63, 0.24, 0.09, 0.125, -6), (0.83, 0.41, 0.085, 0.115, -20)]), "paw", (128, 128))

# wing: a shoulder and four feathers fanning down and back
save(union(Q, [(0.34, 0.36, 0.26, 0.17, 18), (0.60, 0.33, 0.33, 0.10, 12), (0.60, 0.47, 0.30, 0.09, -8),
               (0.53, 0.59, 0.25, 0.085, -26), (0.42, 0.68, 0.19, 0.08, -44)]), "wing", (128, 128))

# feather: a pointed leaf shape with a thinner quill line
im = Image.new("L", (Q, Q), 0)
d = ImageDraw.Draw(im)
pts = []
for i in range(41):
    t = i / 40
    pts.append((Q * (0.5 + 0.17 * math.sin(math.pi * t) ** 0.8), Q * (0.06 + 0.82 * t)))
for i in range(41):
    t = 1 - i / 40
    pts.append((Q * (0.5 - 0.17 * math.sin(math.pi * t) ** 0.8), Q * (0.06 + 0.82 * t)))
d.polygon(pts, fill=255)
d.line([(Q * 0.5, Q * 0.14), (Q * 0.5, Q * 0.97)], fill=150, width=int(Q * 0.03))
d.line([(Q * 0.5, Q * 0.86), (Q * 0.5, Q * 0.97)], fill=255, width=int(Q * 0.035))
save(im.filter(ImageFilter.GaussianBlur(S * 0.4)), "feather", (128, 128))
