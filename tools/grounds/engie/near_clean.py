"""near_clean.py IN.webp TOWN.glb OUT.webp : takes the shadows and the roofs' edges out of Engie's traced near land (tools/grounds/near_land.py).

The aerial was taken with long shadows: the trace keeps them as near-black shapes beside every building, and pale slivers where a roof leans past our
building. Both are filled with the ground beside them (the nearest paving, road or grass), so the land carries no light of its own.
"""
import os, sys
import cv2, numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from glbkit import Kit
im = np.array(Image.open(sys.argv[1]).convert("RGBA")); n = len(im); H = 320.; s = n / 2 / H; B = np.zeros((n, n), "u1")
for p in Kit(sys.argv[2]).prims:
    if p.mat[:2] not in ("pv", "hl", "bl", "dm", "wc", "gs", "rf", "rw", "qd"): continue
    m = p.V.mean(1); V = p.V[(np.abs(m[:, 0]) < H) & (np.abs(m[:, 2]) < H)]
    for t in ((V[:, :, [0, 2]] + H) * s * 8).astype("i4"): cv2.fillConvexPoly(B, t, 255, shift=3)
B = B > 0; c = im[..., :3].astype(int); dark = c.max(-1) < 80; pale = c.min(-1) > 118; yy, xx = np.mgrid[:n, :n]; near = nd.distance_transform_edt(~B) < np.where(np.hypot(xx - n / 2, yy - n / 2) > 165 * s, 26, 9) * s
bad = dark | (pale & near) | B; bad = nd.binary_dilation(bad, iterations=2); i = nd.distance_transform_edt(bad, return_distances=False, return_indices=True)
f = im[..., :3][i[0], i[1]]; o = np.where(bad[..., None], f, im[..., :3]).astype("u1"); o = cv2.medianBlur(o, 13)
# plain surfaces with clean edges: every patch smaller than a parked bus's yard joins what lies round it (a tree's shade, a car, a roof's glare are not ground)
z = cv2.resize(o, (1024, 1024), interpolation=cv2.INTER_AREA); L = cv2.cvtColor(z, cv2.COLOR_RGB2LAB).reshape(-1, 3).astype("f4"); _, g, m = cv2.setRNGSeed(26) or cv2.kmeans(L, 7, None, (3, 60, .2), 4, cv2.KMEANS_PP_CENTERS); g = g.reshape(1024, 1024); q = 1024 / 640.
def vote(g, r): return np.stack([cv2.GaussianBlur((g == j).astype("f4"), (0, 0), r * q) for j in range(7)]).argmax(0)
g = vote(g, 1.6)
for least in (60, 140, 260):
    keep = np.zeros(g.shape, bool)
    for j in range(7): l, _ = nd.label(g == j); a = np.bincount(l.ravel()); a[0] = 0; keep |= a[l] > least * q * q
    i = nd.distance_transform_edt(~keep, return_distances=False, return_indices=True); g = vote(g[i[0], i[1]], 1.8)
m = cv2.cvtColor(np.clip(m, 0, 255).astype("u1")[None], cv2.COLOR_LAB2RGB)[0].astype(float); big = np.stack([cv2.resize((g == j).astype("f4"), (n, n), interpolation=cv2.INTER_CUBIC) for j in range(7)]).argmax(0); print(np.bincount(g.ravel()) / g.size, m.round().tolist())
soft = np.zeros((n, n, 3))
for j in range(7): w = (big == j).astype("f4"); d = cv2.GaussianBlur(w, (0, 0), 12 * s) + 1e-4; soft += w[..., None] * (cv2.GaussianBlur(o * w[..., None], (0, 0), 12 * s) / d[..., None])
o = np.clip(m[big] * .6 + soft * .4, 0, 255).astype("u1"); o = cv2.GaussianBlur(o, (0, 0), .8)
Image.fromarray(np.dstack([o, im[..., 3]])).save(sys.argv[3], quality=84, method=6); print("shadow %.1f%%, roof edges %.1f%%" % (100 * dark.mean(), 100 * (pale & near & ~B).mean()), os.path.getsize(sys.argv[3]) // 1024, "KB")
