"""calm_land.py IN.webp OUT.webp "x,z x,z ..." [--col R,G,B] [--keep .15] [--half 320] : one even ground inside an area of a traced near-land map (near_land.py).

The tracing paints every patch the aerial shows: old gravel, puddles, parked cars and tree shade. Where the real ground is one sheet of asphalt, or the site is
drawn finished though the aerial shows it before the building started (Macquarie Point), the patches read as camouflage. Inside the outline (metres, x east, z south,
from the model's middle) everything goes to one tone, keeping --keep of the lightness it had; the edge fades over a metre."""
import argparse
import cv2, numpy as np
from PIL import Image
q = argparse.ArgumentParser(); q.add_argument("src"); q.add_argument("out"); q.add_argument("area"); q.add_argument("--col", default=""); q.add_argument("--keep", type=float, default=.15); q.add_argument("--half", type=float, default=320); a = q.parse_args()
im = Image.open(a.src); m = np.asarray(im).astype("f4"); n = m.shape[0]; s = n / 2 / a.half; P = np.array([[float(v) for v in p.split(",")] for p in a.area.split()]); f = np.zeros((n, n), "u1"); cv2.fillPoly(f, [((P + a.half) * s).round().astype(int)], 255)
f = cv2.GaussianBlur(f.astype("f4") / 255, (0, 0), s)[..., None]; r = m[..., :3][f[..., 0] > .9]; c = np.array([float(v) for v in a.col.split(",")]) if a.col else np.median(r, 0)
y = m[..., :3].mean(-1, keepdims=True); y = cv2.GaussianBlur(y, (0, 0), 1.5 * s)[..., None]; new = c * (1 + a.keep * (y / np.median(y[f[..., 0] > .9]) - 1)).clip(.85, 1.15); m[..., :3] = m[..., :3] * (1 - f) + new * f
Image.fromarray(m.round().clip(0, 255).astype("u1"), im.mode).save(a.out, quality=92, method=6); print("area", int((f > .5).sum() / s / s), "m2, tone", c.round())
