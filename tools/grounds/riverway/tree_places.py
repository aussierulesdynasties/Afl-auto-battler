"""tree_places.py MASK.npy TREES_IN.bin COL_IN.bin OUTDIR [--half 318] [--span 640] [--keep-out x,z,r;..] [--ell cx,cz,ax,az] : the trees of a ground's near land put where the
aerial has them. MASK is the canopy seen from straight above (square, --span m wide, north up, centred on the model). Each patch is filled with round crowns
from the biggest that fits down; the trees already in TREES_IN stay outside the square and give the colours and the land's height inside it."""
import argparse, os, numpy as np, cv2
from scipy import ndimage as ni
from scipy.spatial import cKDTree
p = argparse.ArgumentParser(); [p.add_argument(x) for x in ("mask", "trees", "col", "out")]; p.add_argument("--half", type=float, default=318); p.add_argument("--span", type=float, default=640); p.add_argument("--rmax", type=float, default=6.6)
p.add_argument("--keep-out", default=""); p.add_argument("--ell", default=""); p.add_argument("--hmax", type=float, default=16); p.add_argument("--hk", type=float, default=1.75); p.add_argument("--rmin", type=float, default=1.8); a = p.parse_args()
M = np.load(a.mask); N = 1280; m = cv2.resize(M.astype("u1"), (N, N), interpolation=cv2.INTER_AREA) > 0; K = N / a.span; rng = np.random.default_rng(3)
yy, xx = np.mgrid[:N, :N]; X, Z = (xx + .5) / K - a.span / 2, (yy + .5) / K - a.span / 2
if a.ell: cx, cz, ax, az = map(float, a.ell.split(",")); m &= ((X - cx) / ax) ** 2 + ((Z - cz) / az) ** 2 > 1
for q in a.keep_out.split(";"):
    if q:
        v = list(map(float, q.split(",")))
        if len(v) == 3: m &= np.hypot(X - v[0], Z - v[1]) > v[2]
        else: m &= ~((X > v[0]) & (X < v[2]) & (Z > v[1]) & (Z < v[3]))
m &= (np.abs(X) < a.half) & (np.abs(Z) < a.half); left = m.copy(); T = []; D = ni.distance_transform_edt(m) / K; big = D.copy()
while True:      # the biggest round crown that fits, again and again
    d = ni.distance_transform_edt(left) / K; k = 0
    d2 = d + rng.random(d.shape) * .02; pk = np.argwhere((d2 == ni.maximum_filter(d2, size=9)) & (d > a.rmin)); pk = pk[np.argsort(-d[pk[:, 0], pk[:, 1]])]; done = np.zeros((0, 3))
    for i, j in pk:
        r = min(d[i, j], a.rmax); x, z = X[i, j], Z[i, j]
        if len(done) and (np.hypot(done[:, 0] - x, done[:, 1] - z) < done[:, 2] + r).any(): continue
        done = np.vstack([done, (x, z, r)]); y0, y1, x0, x1 = [int(max(0, v)) for v in (i - r * K - 2, i + r * K + 3, j - r * K - 2, j + r * K + 3)]; left[y0:y1, x0:x1] &= np.hypot(X[y0:y1, x0:x1] - x, Z[y0:y1, x0:x1] - z) > r * (1 if r < a.rmax else .86); T.append((x, z, r, big[i, j])); k += 1
    if not k: break
T = np.array(T); O = np.fromfile(a.trees, "<f4").reshape(-1, 6); C = np.fromfile(a.col, "<f4").reshape(-1, 3); far = (np.abs(O[:, 0]) > a.half) | (np.abs(O[:, 2]) > a.half); near = cKDTree(O[:, [0, 2]]); I = near.query(T[:, :2], k=3)[1]
r = T[:, 2] * 1.16 + .25; h = np.clip(3.2 + r * a.hk * rng.uniform(.85, 1.15, len(r)), 3.5, a.hmax * rng.uniform(.9, 1.06, len(r))); h = np.maximum(h, r / .59 + 2)
for i in np.argsort(-r):      # the small crowns that fill the edge of a big tree are its branches: near its height, not shrubs under it
    q = np.hypot(T[:, 0] - T[i, 0], T[:, 1] - T[i, 1]) < r[i] + r; h[q] = np.maximum(h[q], .8 * h[i] * (r[q] > .22 * r[i]))
n = np.stack([T[:, 0], np.median(O[I, 1], 1), T[:, 1], h, r, np.where(rng.random(len(r)) < .5, .35, .6)], 1).astype("<f4"); sh = O[far][:, 5]; sh = sh[sh < 2]; n[:, 5] = rng.choice(sh, len(n)) if len(sh) else .5
c = C[I[:, 0]] if len(C) else np.tile([.03, .05, .02], (len(n), 1)); np.concatenate([O[far], n]).astype("<f4").tofile(os.path.join(a.out, "backdrop_trees.bin")); np.concatenate([C[far], c]).astype("<f4").tofile(os.path.join(a.out, "backdrop_trees_col.bin"))
print("trees in the square: were %d, now %d; all %d, were %d; heights %.1f-%.1f, crowns %.1f-%.1f" % ((~far).sum(), len(n), len(n) + far.sum(), len(O), h.min(), h.max(), r.min(), r.max())); np.save(os.path.join(a.out, "trees_new.npy"), n)
