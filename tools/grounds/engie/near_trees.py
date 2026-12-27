"""near_trees.py AERIAL.jpg IN_DIR OUT_DIR : the trees within 262 m of Engie Stadium, crown by crown from today's aerial (640 m a side, 2048 px, north up).
The mapped trees stood up to 10 m off and as one size; here each crown sits where it is and as wide as it is. Past 262 m the mapped trees stay.
trees.bin is x, z, height, radius, shade; trees_col.bin red, green, blue."""
import os, sys
import cv2, numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from near_land import built

src, A, B = sys.argv[1:4]; im = cv2.imread(src); r = im.shape[0] / 640.; X = 262.
t = np.fromfile(A + "/trees.bin", "<f4").reshape(-1, 5).astype(float); c = np.fromfile(A + "/trees_col.bin", "<f4").reshape(-1, 3).astype(float)
f = im.astype("f4"); soft = lambda c, m: cv2.GaussianBlur(c, (0, 0), m * r); green = soft(f[..., 1] - (f[..., 0] + f[..., 2]) / 2, .8); L = f.mean(-1); lum = soft(L, .8); rough = np.sqrt(np.maximum(soft((L - soft(L, 1.4)) ** 2, 1.2), 0))
# this aerial is hazy, the shade in it blue: a crown is greener than its shade, darker than a lawn, and rough
mask = (lum < 136) & (green > 1.8) & (rough > 8.5) & ~built("engie", 320, len(im)); disc = lambda m: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(m * r) | 1,) * 2); mask = cv2.morphologyEx(cv2.morphologyEx(mask.astype("u1"), cv2.MORPH_CLOSE, disc(2.2)), cv2.MORPH_OPEN, disc(2.6)) > 0
yy, xx = np.mgrid[:len(im), :len(im)]; gx, gz = (xx + .5) / r - 320, (yy + .5) / r - 320
mask &= ~((np.hypot(gx + 2, gz + 6) < 112) & (np.arctan2(gz + 6, gx + 2) < 5)) | (np.hypot(gx + 2, gz + 6) > 112)      # nothing grows inside the ground's own ring
D = ndimage.distance_transform_edt(mask) / r; pk = (D == ndimage.maximum_filter(D, int(2.6 * r) | 1)) & (D > 1.1); y, x = np.nonzero(pk); o = np.argsort(-D[y, x]); taken = np.zeros(mask.shape, "u1"); new = []; rng = np.random.default_rng(5)
for i in o:
    if taken[y[i], x[i]]: continue
    q = min(D[y[i], x[i]] * 1.2 + .4, 7.5); cv2.circle(taken, (int(x[i]), int(y[i])), max(1, int(q * r * .82)), 1, -1); new.append((gx[y[i], x[i]], gz[y[i], x[i]], q))
left = mask & (taken == 0); D = ndimage.distance_transform_edt(left) / r; pk = (D == ndimage.maximum_filter(D, int(2.2 * r) | 1)) & (D > .9); y, x = np.nonzero(pk)
for i in np.argsort(-D[y, x]):
    if not taken[y[i], x[i]]: q = D[y[i], x[i]] * 1.3 + .6; cv2.circle(taken, (int(x[i]), int(y[i])), max(1, int(q * r)), 1, -1); new.append((gx[y[i], x[i]], gz[y[i], x[i]], q))
new = np.array(new); gate = np.min([np.hypot(new[:, 0] - a, new[:, 1] - b) for a, b in ((-118.25, 105.5), (-111.45, 111.25))], 0) < 5.5 + .8 * new[:, 2]; ring = (np.hypot(new[:, 0] + 2, new[:, 1] + 6) < 126) & (new[:, 1] < -98) & (new[:, 0] < -30); new = new[~(gate | ring)]      # clear of the entrance's sails; the parked green trucks behind the north stand
new = new[(np.abs(new[:, :2]) < X).all(1)]; h = np.where(new[:, 2] > 2, np.minimum(2.5 * new[:, 2], 7. + 1.0 * new[:, 2]) * rng.uniform(.88, 1.12, len(new)), 1.9 * new[:, 2])
k = ~((np.abs(t[:, 0]) < X) & (np.abs(t[:, 1]) < X)); by = cKDTree(t[:, :2]).query(new[:, :2])[1]
T = np.r_[t[k], np.c_[new[:, :2], h, new[:, 2], t[by, 4]]]; C = np.r_[c[k], c[by] * rng.uniform(.9, 1.12, (len(new), 1))]
os.makedirs(B, exist_ok=True); T.astype("<f4").tofile(B + "/trees.bin"); C.astype("<f4").tofile(B + "/trees_col.bin"); print("mapped trees out", int((~k).sum()), "crowns in", len(new), "now", len(T), "heights", np.percentile(h, [5, 50, 95]).round(1), "radii", np.percentile(new[:, 2], [5, 50, 95]).round(1))
