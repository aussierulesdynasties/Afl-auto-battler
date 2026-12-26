"""trees.py AERIAL.jpg BASE_DIR OUT_DIR [LOOK.jpg]: the gum trees round Accor Stadium where today's aerial has them (26 Dec 2026).
AERIAL: the 640 m square near_land.py --look leaves (north up, its middle the model's origin). BASE_DIR: backdrop_trees.bin and backdrop_trees_col.bin as the
backdrop had them. All trees within 316 m are set anew: the shared tool looks for dark green crowns and found 60 of the hundreds of thin grey-green gums
round the concourse, and the backdrop's own stood on roads, roofs and the plaza.
trees.py --hand BASE_DIR OUT_DIR: only puts the six gums of HAND after the trees BASE_DIR has (the last step; run once)."""
import sys, os
import numpy as np, cv2
from scipy import ndimage
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
import near_land as nl
# the gums in the stand's shade left of the boulevard's portal (backs_065): feet and crowns from roof_above_008 and _006 through their solved cameras, the outer two from today's aerial; a yellower olive than the rest in all three photos. x, z, height, crown, turn
HAND = np.array([(145., 101.5, 14., 4.5, .31), (148.4, 92.7, 13.8, 4.4, 2.17), (151.4, 85.5, 13.7, 5.1, .74), (152.7, 79.9, 11.5, 3.2, 2.62), (167., 82.2, 12.5, 4.0, .12), (162.8, 71.4, 11., 3.5, 2.41)])
if sys.argv[1] == '--hand':
    B, O = sys.argv[2:4]; t = np.fromfile(os.path.join(B, 'backdrop_trees.bin'), '<f4').reshape(-1, 6); col = np.fromfile(os.path.join(B, 'backdrop_trees_col.bin'), '<f4').reshape(-1, 3); assert np.hypot(t[:, 0] - HAND[0, 0], t[:, 2] - HAND[0, 1]).min() > .5, 'they stand there already'
    y = nl.floor('accor', HAND[:, 0], HAND[:, 1]); os.makedirs(O, exist_ok=True); print('feet', y.round(2))
    np.r_[t, np.c_[HAND[:, 0], y, HAND[:, 1:]]].astype('<f4').tofile(os.path.join(O, 'backdrop_trees.bin')); np.r_[col, np.tile([.080, .058, .020], (len(HAND), 1))].astype('<f4').tofile(os.path.join(O, 'backdrop_trees_col.bin')); sys.exit()
A, B, O = sys.argv[1:4]; half = 320.; im = cv2.imread(A); W = im.shape[0]; r = W / (2 * half); lab = cv2.cvtColor(im.astype('f4') / 255, cv2.COLOR_BGR2Lab)
g = lambda c, s: cv2.GaussianBlur(c.astype('f4'), (0, 0), s * r); L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]; rough = np.sqrt(np.maximum(g((L - g(L, 1.2)) ** 2, 1.), 0)); ls, as_, bs = g(L, .7), g(a, .7), g(b, .7)
a2, b2, l2, ro = g(a, 2.), g(b, 2.), g(L, 2.), g(rough, 1.5)
m = (ls < 52) & (as_ < .6) & (bs > -3.5) & (as_ + .3 * np.maximum(bs, 0) < 2.4) & (g(rough, .8) > 5.) & ~((ls > 40) & (as_ > -1.5) & (bs < 2))      # the lit side of a crown: olive and grey-green, under the red paving and the brown sand
m |= (l2 > 33) & (l2 < 48.5) & (a2 < 1.0) & (b2 > -12) & (ro > 6.2) & (ro < 11.)      # a crown with its own shade in it: dark, broken up, no red
def line(w, *P): k = np.zeros(m.shape, 'u1'); cv2.polylines(k, [np.array([((x + half) * r, (z + half) * r) for x, z in P], 'i4')], False, 1, int(w * r)); return k > 0
def area(*P): k = np.zeros(m.shape, 'u1'); cv2.fillPoly(k, [np.array([((x + half) * r, (z + half) * r) for x, z in P], 'i4')], 1); return k > 0
m &= ~(line(15, (-120, 272), (60, 208), (190, 158), (322, 92)) | line(17, (-250, 20), (-222, 90), (-160, 230), (-118, 285)) | line(9, (-322, -262), (-280, -240), (-262, -90), (-244, 10)) | area((-322, 70), (-268, 62), (-236, 110), (-150, 260), (-60, 322), (-322, 322)) | line(9, (178, -210), (322, -262)))      # the streets with their parked cars, the flats
m &= ~(area((50, 272), (75, 250), (110, 240), (150, 262), (165, 322), (15, 322), (30, 290)) | area((60, 215), (118, 186), (146, 240), (128, 244)) | area((0, -330), (100, -330), (240, 40), (330, 60), (330, 95), (170, 145), (140, 60), (120, -110), (20, -165)) & ~area((50, -330), (320, -330), (320, 40), (290, 30), (150, -160)))      # the running track, the hall on the corner, the plaza with its light masts
bl = nl.built('accor', half, W); m &= ~bl
X, Z = np.meshgrid((np.arange(W) + .5) / r - half, (np.arange(W) + .5) / r - half); u = (X + .4) * .1736 - (Z - 1.85) * .9848; v = (X + .4) * .9848 + (Z - 1.85) * .1736
m &= np.hypot(v, u) > 143
lawn = cv2.blur(((a < -7) & (L > 37)).astype('f4'), (int(20 * r) | 1,) * 2) > .8; m &= ~lawn
m = ndimage.binary_opening(ndimage.binary_closing(m, iterations=int(.5 * r)), iterations=int(.7 * r)); h, n = ndimage.label(m); s = np.bincount(h.ravel()); m &= (s > 9 * r * r)[h]
D = ndimage.distance_transform_edt(m) / r; rng = np.random.default_rng(3); P = []; free = np.ones(m.shape, bool)
Dn = D + rng.random(D.shape) * .15
ys, xs = np.nonzero((Dn == ndimage.maximum_filter(Dn, int(1.2 * r) | 1)) & (D > .9))
for i in np.argsort(-Dn[ys, xs]):
    y, x = ys[i], xs[i]
    if not free[y, x]: continue
    R = float(np.clip(D[y, x] * .75 + 1.7, 2.2, 4.8) * rng.uniform(.9, 1.15)); P.append((x / r - half, y / r - half, R)); cv2_ = np.zeros(m.shape, 'u1'); y0, y1, x0, x1 = max(0, int(y - 9 * r)), int(y + 9 * r), max(0, int(x - 9 * r)), int(x + 9 * r)
    q = free[y0:y1, x0:x1]; yy, xx = np.ogrid[y0:y0 + q.shape[0], x0:x0 + q.shape[1]]; q &= (yy - y) ** 2 + (xx - x) ** 2 > (R * 1.45 * r) ** 2
P = np.array(P); P = P[(np.abs(P[:, 0]) < 316) & (np.abs(P[:, 1]) < 316)]
P = P[~np.any([np.hypot(P[:, 0] - x, P[:, 1] - z) < q for x, z, q in ((6, -259, 7), (255, 27, 5), (281, 43, 5), (216, -57, 4), (170, -267, 5), (162, 223, 5), (-169, -45, 9))], 0)]      # light masts, tents
e = -211.9 - (P[:, 1] + 66.3) * .187; k = (P[:, 1] > -72) & (P[:, 1] < -15) & (P[:, 0] > e - 3) & (P[:, 0] < -170); P[k & (P[:, 0] > e + 14), 0] = 1e3; k &= P[:, 0] < 900; P[k, 0] = e[k] - 1.1 * P[k, 2] - 2.5; P = P[P[:, 0] < 900]; P = P[[not (np.hypot(*(P[:i, :2] - P[i, :2]).T) < 2.4).any() for i in range(len(P))]]      # the crowns that hang over the training pitch: their trunks stand west of its side line (backs_064 was taken from there)
t = np.fromfile(os.path.join(B, 'backdrop_trees.bin'), '<f4').reshape(-1, 6).astype(float); col = np.fromfile(os.path.join(B, 'backdrop_trees_col.bin'), '<f4').reshape(len(t), -1).astype(float); far = (np.abs(t[:, 0]) > 316) | (np.abs(t[:, 2]) > 316)
fy = nl.floor('accor', P[:, 0], P[:, 1]); kt = cKDTree(t[:, [0, 2]]); by = kt.query(P[:, :2])[1]; fy = np.where(np.isnan(fy), np.where(np.abs(t[by, 1]) < 40, t[by, 1], 0), fy)
hh = np.clip(P[:, 2] * 1.75 + 3.2, 5.5, 13.) * rng.uniform(.85, 1.15, len(P)); add = np.c_[P[:, 0], fy, P[:, 1], hh, P[:, 2], rng.choice(t[:, 5], len(P))]
olive = col[by] * rng.uniform(.9, 1.12, (len(P), 1)); T_ = np.r_[t[far], add]; C_ = np.r_[col[far], olive]; os.makedirs(O, exist_ok=True); T_.astype('<f4').tofile(os.path.join(O, 'backdrop_trees.bin')); C_.astype('<f4').tofile(os.path.join(O, 'backdrop_trees_col.bin'))
print('near trees %d (were %d), far %d; feet %s; radius %s; colour %s' % (len(P), (~far).sum(), far.sum(), np.percentile(fy, [0, 50, 100]).round(2), np.percentile(P[:, 2], [5, 50, 95]).round(1), C_[-len(P):].mean(0).round(3)))
if len(sys.argv) > 4:
    k = im.copy()
    for x, z, R in P: cv2.circle(k, (int((x + half) * r), int((z + half) * r)), int(R * r), (0, 255, 255), 2)
    cv2.imwrite(sys.argv[4], k)
