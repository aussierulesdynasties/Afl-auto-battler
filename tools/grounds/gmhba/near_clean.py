"""near_clean.py IN.webp gmhba.glb OUT.webp : takes the stadium out of GMHBA's traced near land (tools/grounds/near_land.py gmhba -38.1579976 144.3546774 IN.webp).

The trace paints what the aerial shows, so the stands' own roofs and the shade along them lay flat on the land under and beside our stands. They are filled
with the ground beside them (paving, road or grass), plain paving further in. The red machines and the truck parked in the yards south of it go, the clay yard is half as orange.
Everything else stays as traced.
"""
import os, sys
import cv2, numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from glbkit import Kit
im = np.array(Image.open(sys.argv[1]).convert("RGBA")); n = len(im); H = 320.; s = n / 2 / H; B = np.zeros((n, n), "u1")
for p in Kit(sys.argv[2]).prims:
    V = p.V[p.keep]; V = V[(V[..., 1].max(1) > 2.5) & (V[..., 1].min(1) < 24)]
    if p.mat in ("pave",) or p.node == "towers": continue
    for t in ((V[:, :, [0, 2]] + H) * s * 8).astype("i4"): cv2.fillConvexPoly(B, t, 255, shift=3)
B = nd.binary_fill_holes(cv2.morphologyEx(B, cv2.MORPH_CLOSE, np.ones((int(9 * s) | 1,) * 2, "u1")) > 0); d = nd.distance_transform_edt(~B) / s
c = im[..., :3].astype(int); pale = (c.min(-1) > 118) & (c[..., 1] - c[..., 0] > -4); shade = c.max(-1) < 84; bad = B | (d < 1.0) | (pale & (d < 3.5)) | (shade & (d < 9)); bad |= nd.binary_dilation(bad, iterations=2) & (d < 10)
zz, xx = (np.mgrid[0:n, 0:n] + .5) / s - H; red = (c[..., 0] - np.maximum(c[..., 1], c[..., 2]) > 45) & ((np.abs(xx + 50) < 11) & (np.abs(zz - 150) < 11) | (np.abs(xx - 48) < 10) & (np.abs(zz - 208) < 14)); bad |= nd.binary_dilation(red, iterations=5)      # red machines and a red truck
i = nd.distance_transform_edt(bad, return_distances=False, return_indices=True); o = im[..., :3][i[0], i[1]]; o = np.where(bad[..., None], cv2.medianBlur(o.astype("u1"), 31), im[..., :3]); o[B & (nd.distance_transform_edt(B) > 5 * s)] = (112, 110, 104)
w = cv2.GaussianBlur(bad.astype("f4"), (0, 0), 1.2)[..., None]; o = (o * (1 - w) + cv2.GaussianBlur(o.astype("f4"), (0, 0), 1.5) * w).astype("u1")
clay = cv2.GaussianBlur(((c[..., 0] - c[..., 2] > 34) & (np.abs(xx + 28) < 36) & (np.abs(zz - 178) < 26)).astype("f4"), (0, 0), 4)[..., None] * .5; o = (o * (1 - clay) + np.array((132, 120, 104)) * clay).astype("u1")      # the bare clay yard, toned down
Image.fromarray(np.dstack([o, im[..., 3]])).save(sys.argv[3], quality=88, method=6); print("filled %.1f%% of the square" % (100 * bad.mean()), os.path.getsize(sys.argv[3]) // 1024, "KB")
