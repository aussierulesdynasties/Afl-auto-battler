"""yard_trees.py: Bellerive's town trees at the size the aerial shows, so the houses on the hill show between them as in the photo from the stand (Bellerive_Oval_Hill), and the old pines by the big screen.

    python yard_trees.py AERIAL_900m.jpg TREES.bin TREES_col.bin OUT_DIR [--proof out.jpg]

AERIAL: 1800 m square round the pitch, north up. Trees are x, z, height, crown RADIUS, shade; five floats each. Beyond 100 m of the fence a tree stays only where the aerial has leaves under its middle,
its crown reaches no further than the leaves do, one crown a crown (no heaps), and a shrub is no taller than its width allows. The pines: 20 to 22 m from the photo's own camera (tops 7.8 degrees up at 132 m)."""
import sys, os
import numpy as np, cv2
im = cv2.imread(sys.argv[1]); t = np.fromfile(sys.argv[2], "<f4").reshape(-1, 5); c = np.fromfile(sys.argv[3], "<f4").reshape(-1, 3); out = sys.argv[4]; S = im.shape[0] / 1800.0
b, g, r = (cv2.GaussianBlur(im, (0, 0), .8 * S / 1.33)[..., i].astype(float) for i in range(3)); L = .3 * r + .59 * g + .11 * b
tex = np.sqrt(np.maximum(cv2.GaussianBlur(cv2.cvtColor(im, 6).astype(float) ** 2, (0, 0), 2 * S) - cv2.GaussianBlur(cv2.cvtColor(im, 6).astype(float), (0, 0), 2 * S) ** 2, 0))
leaf = (L < 104) & (g > b + 6) & (g > r - 4) & ((tex > 7) | (L < 72)); leaf |= (L < 62) & (g >= b + 1) & (g > r - 2)          # the darkest crowns: green in shade; a house's shade is blue
lawn = cv2.morphologyEx(((g > r + 6) & (g > b + 8) & (tex < 9)).astype("u1"), cv2.MORPH_OPEN, cv2.getStructuringElement(2, (int(9 * S),) * 2)); lawn = cv2.dilate(lawn, cv2.getStructuringElement(2, (int(7 * S),) * 2)); leaf &= ~((lawn > 0) & (L > 58)); leaf = cv2.morphologyEx(leaf.astype("u1"), cv2.MORPH_OPEN, np.ones((2, 2), "u1")); D = cv2.distanceTransform(leaf, cv2.DIST_L2, 5) / S
def at(A, x, z): return A[np.clip(((z + 900) * S).astype(int), 0, A.shape[0] - 1), np.clip(((x + 900) * S).astype(int), 0, A.shape[1] - 1)]
x, z = t[:, 0], t[:, 1]; R = np.hypot(x, z); inside = (np.abs(x) < 895) & (np.abs(z) < 895); near = R < 190; big = cv2.dilate(D.astype("f4"), np.ones((int(3 * S) | 1,) * 2)); d = at(big, x, z)
keep = near | ~inside | (d > .5); n = t.copy(); far = inside & ~near; n[far, 3] = np.clip(np.minimum(t[far, 3], d[far] * 1.5 + .4), 1.1, None)
out_ = ~inside; n[out_, 3] = t[out_, 3] * .8; n[:, 2] = np.where(near, t[:, 2], np.minimum(t[:, 2], 2.4 * n[:, 3] + 1.6))
# one crown a crown: the widest first, a later one only where most of it is still open
M = np.zeros((1800 * 2, 1800 * 2), "u1"); q = np.argsort(-n[:, 3], kind="stable"); yes = np.zeros(len(n), bool)
for i in q:
    if not keep[i]: continue
    if near[i] or not inside[i]: yes[i] = True; continue
    X, Z, rr = int((n[i, 0] + 900) * 2), int((n[i, 1] + 900) * 2), max(1, int(round(n[i, 3] * 2))); w = M[max(0, Z - rr):Z + rr + 1, max(0, X - rr):X + rr + 1]
    if w.mean() > .5: continue
    yes[i] = True; cv2.circle(M, (X, Z), rr, 1, -1)
# the pines: the small crowns drawn in their place go
PINE = [(61.5, -58.5, 20.0, 5.2), (67.0, -52.5, 19.0, 4.8), (71.5, -64.0, 22.0, 6.4), (78.5, -58.0, 22.5, 6.8), (75.0, -49.5, 20.5, 5.6), (84.5, -53.0, 19.5, 5.2), (50.8, -69.8, 14.0, 5.6), (56.0, -65.0, 11.0, 3.6), (132.5, -33.5, 20.0, 7.4)]
for px, pz, ph, pr in PINE: yes &= ~(np.hypot(x - px, z - pz) < pr + 1.0)
P = np.array([(a, b_, h, r_, .35 + .07 * i) for i, (a, b_, h, r_) in enumerate(PINE)], "f4"); pc = np.tile(np.array([.0265, .036, .0195], "f4"), (len(P), 1)) * np.linspace(.9, 1.15, len(P))[:, None]
c2 = c.copy(); lift = np.clip((R - 190) / 200, 0, 1)[:, None]; c2 *= 1 + .55 * lift          # the hill's crowns stand in the sun, olive in the photo
o = np.r_[n[yes], P].astype("<f4"); oc = np.r_[c2[yes], pc].astype("<f4"); os.makedirs(out, exist_ok=True); o.tofile(out + "/trees.bin"); oc.tofile(out + "/trees_col.bin")
box = (x > 0) & (x < 800) & (z < -200) & (z > -890)
def cover(a): m = np.zeros((1800, 1800), "u1"); [cv2.circle(m, (int(p[0] + 900), int(p[1] + 900)), max(1, int(round(p[3]))), 1, -1) for p in a]; return m[10:700, 900:1700].mean()
print("trees", len(t), "->", len(o), "| hill cover", round(float(cover(t[box])), 3), "->", round(float(cover(o[(o[:, 0] > 0) & (o[:, 0] < 800) & (o[:, 1] < -200)])), 3), "aerial's leaves", round(float(leaf[int(10 * S):int(700 * S), int(900 * S):int(1700 * S)].mean()), 3), "| height p50 p95", np.percentile(o[:, 2], [50, 95]).round(1))
if "--proof" in sys.argv:
    v = im.copy(); v[leaf > 0] = (0, 0, 255); w = im.copy(); [cv2.circle(w, (int((p[0] + 900) * S), int((p[1] + 900) * S)), max(1, int(p[3] * S)), (0, 255, 255), 1) for p in o if abs(p[0]) < 895 and abs(p[1]) < 895]; a = (slice(int(250 * S), int(700 * S)), slice(int(950 * S), int(1450 * S))); cv2.imwrite(sys.argv[sys.argv.index("--proof") + 1], np.hstack([v[a], w[a]]))
