# Cuts gen/animals/animals.png (3x2 sheet on magenta) into out/<Name>.png, 512 px square, transparent.
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

NAMES = ["Mouse", "Rabbit", "Sparrow", "Fox", "Crow", "Wolf"]
src, out = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
bg = np.median(im[:6].reshape(-1, 3), axis=0)
dist = np.sqrt(((im - bg) ** 2).sum(axis=2))
alpha = np.clip((dist - 40) / 110, 0, 1)
solid = ndimage.binary_opening(alpha > 0.5, iterations=2)
labels, n = ndimage.label(solid)
sizes = ndimage.sum(solid, labels, range(1, n + 1))
keep = [i + 1 for i in np.argsort(sizes)[::-1][:6]]
boxes = ndimage.find_objects(labels)
pieces = []
for lab in keep:
    ys, xs = boxes[lab - 1]
    pieces.append((ys, xs, lab))
pieces.sort(key=lambda p: (p[0].start + p[0].stop) // 2 // (im.shape[0] // 2) * 10 + (p[1].start + p[1].stop) / im.shape[1])
for name, (ys, xs, lab) in zip(NAMES, pieces):
    pad = 6
    y0, y1 = max(ys.start - pad, 0), min(ys.stop + pad, im.shape[0])
    x0, x1 = max(xs.start - pad, 0), min(xs.stop + pad, im.shape[1])
    mask = ndimage.binary_dilation(labels[y0:y1, x0:x1] == lab, iterations=4)
    a = alpha[y0:y1, x0:x1] * mask
    rgb = im[y0:y1, x0:x1].copy()
    # magenta spill on soft edges becomes the outline ink
    edge = (a < 0.98)
    rgb[edge] = (22, 24, 52)
    piece = np.dstack([rgb, a * 255]).astype(np.uint8)
    h, w = piece.shape[:2]
    side = max(h, w)
    canvas = np.zeros((side, side, 4), np.uint8)
    canvas[(side - h) // 2:(side - h) // 2 + h, (side - w) // 2:(side - w) // 2 + w] = piece
    Image.fromarray(canvas).resize((512, 512), Image.LANCZOS).save(f"{out}/{name}.png")
    print(name, w, h)
