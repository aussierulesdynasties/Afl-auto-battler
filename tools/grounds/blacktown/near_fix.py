"""Blacktown's traced near land set right after near_land.py: python tools/grounds/blacktown/near_fix.py [MAP.webp TREES.bin COLOURS.bin]  (from the repo's root)
 1 trees that are not there: the second oval's dark turf square and the shadow of the bank by the path were read as crowns (near aerial, 26 Dec 2026).
 2 the bush: under its closed crowns the aerial and photo au4 show dark green scrub, not the bare brown earth of an open eucalypt stand; its crowns touch.
 3 mown grass: a plain green (photo au4), not a blue green."""
import sys
import numpy as np
from PIL import Image
D = "assets/grounds/blacktown/"; M, T, C = (sys.argv[1:4] + [D + "near_land.webp", D + "backdrop_trees.bin", D + "backdrop_trees_col.bin"])[-3:] if len(sys.argv) < 4 else sys.argv[1:4]
t = np.fromfile(T, "<f4").reshape(-1, 6); c = np.fromfile(C, "<f4").reshape(-1, 3); px = np.asarray(Image.open(M).convert("RGB")).astype("f4"); S = px.shape[0] / 640.
u = lambda t: (np.clip(((t[:, 2] + 320) * S).astype(int), 0, px.shape[0] - 1), np.clip(((t[:, 0] + 320) * S).astype(int), 0, px.shape[1] - 1)); near = (abs(t[:, 0]) < 319) & (abs(t[:, 2]) < 319)
floor = np.median(px[(abs(px - (93, 84, 72)) < 5).all(2)], 0); bush = (abs(px - floor) < 5).all(2); print("bush floor", floor, "share", bush.mean().round(2))
# 1 (marked on the aerial, blacktown/r1/trees_on_aerial.jpg: 1500 px over 640 m)
P = np.c_[(t[:, 0] + 320), (t[:, 2] + 320)] * 1500 / 640.
turf = (P[:, 0] > 45) & (P[:, 0] < 130) & (P[:, 1] > 575) & (P[:, 1] < 660); bank = np.zeros(len(t), bool)
for x0, z0, x1, z1 in ((680, 985, 830, 1015), (780, 960, 880, 1000), (820, 940, 880, 985), (885, 905, 955, 960)): bank |= (P[:, 0] > x0) & (P[:, 0] < x1) & (P[:, 1] > z0) & (P[:, 1] < z1)
inb = np.zeros(len(t), bool); y, x = u(t); inb[near] = bush[y, x][near]; out = near & (turf | bank) & ~inb
r = t[:, 4].copy(); t[inb, 4] *= 1.2; print("trees out", int(out.sum()), "of the oval", int((near & turf).sum()), "bush crowns wider", int(inb.sum()), "radius", r[inb].mean().round(2), "->", t[inb, 4].mean().round(2))
t[~out].tofile(T); c[~out].tofile(C)
# 2, 3
w = np.asarray(Image.fromarray((bush * 255).astype("u1")).resize((256, 256), 2).resize(px.shape[1::-1], 2)).astype("f4") / 255; n = np.random.default_rng(3).random((64, 64)).astype("f4")
n = np.asarray(Image.fromarray(n).resize(px.shape[1::-1], 3)); dark = np.stack([58 + 12 * n, 65 + 13 * n, 44 + 8 * n], 2); k = (w * bush)[..., None]; px = px * (1 - k) + dark * k
g = (px[..., 1] > px[..., 0] * 1.04) & (px[..., 1] > px[..., 2] * 1.04) & ~bush; px[..., 2] = np.where(g, np.minimum(px[..., 2], .7 * px[..., 1]), px[..., 2]); px[..., 0] = np.where(g, np.maximum(px[..., 0], .8 * px[..., 1]), px[..., 0])
Image.fromarray(np.clip(px, 0, 255).astype("u1")).save(M, "WEBP", quality=90, method=6)
