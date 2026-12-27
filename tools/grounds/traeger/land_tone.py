"""land_tone.py OUTDIR [--cache DIR] [--only i|m|o]   Traeger Park's three land pictures, painted again (director's photos, 26 Dec 2026).

The pictures of the backdrop's ground (ground_inner 500 m, ground_mid 1,300 m, ground_outer 2,600 m a side, north up, round geo.LAT0/LON0) filmed burnt out:
blue-white roads, near-white yards and splinters where the roofs had been. The aerial is looked at, never copied: roofs (the model's own footprints), crowns,
shade and cars are taken out and filled from the land beside them, what is left is cut into a few dozen flat areas, specks go to their neighbour, edges are
smoothed, and each area gets one colour of ours. That colour is what the ground photos show for its kind (Wikimedia, October 2025: asphalt 122,116,109, tan
dirt 192,163,129, red dirt, lawn 142,147,82, oval turf 110,128,62), taken back through the match film's own brightening (measured on the r1 air films), so
the sun brings it to the photo and not past it. Under the gums a soft shade."""
import argparse, json, math, os, sys
import cv2, numpy as np
from scipy import ndimage
from scipy.interpolate import RBFInterpolator
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
import near_land as N
from glbkit import Kit
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..")); LAT, LON = -23.7097309, 133.8759053
ap = argparse.ArgumentParser(); ap.add_argument("out"); ap.add_argument("--cache", default="D:/Temp/claude/gtiles18"); ap.add_argument("--only", default="imo"); ap.add_argument("--glb", default=ROOT + "/assets/grounds/traeger/traeger_backdrop_part1.glb"); A = ap.parse_args()
al = json.load(open(HERE + "/align.json"))["s"]; PX = 2048
# the aerial's Lab -> what the photos show, Lab: asphalt, pale road, red dirt (3), tan dirt, lawn (2), dry lawn, turf (2), straw, hockey, courts, sand, concrete
LAWN = [[(434, 676), (497, 690), (489, 770), (507, 868), (496, 896), (398, 905), (330, 800), (393, 770)], [(940, 640), (1000, 600), (990, 680), (930, 850), (880, 905), (868, 880), (930, 760)], [(600, 372), (835, 442), (880, 500), (905, 540), (830, 480), (720, 452), (640, 462), (590, 440)]]      # the grass round the oval, 1400ths of the near picture
# the courts, 1400ths of the near picture: the hockey pitch and its blue run-off, the netball courts, the two blue tennis courts; paints that film as the aerial has them
COURT = [([(487, 62), (648, 128), (533, 388), (377, 316)], (26, 60, 112)), ([(498, 80), (629, 139), (528, 369), (393, 308)], (42, 86, 72)), ([(908, 262), (1168, 370), (1128, 466), (890, 355)], (33, 62, 44)), ([(960, 398), (1038, 432), (1008, 512), (935, 478)], (33, 62, 44)), ([(1018, 490), (1100, 527), (1058, 618), (982, 580)], (30, 66, 122))]
ANCH = [((53, -1, -7), (49, 1.5, 4.5)), ((56, -2, -14), (50, 1, 3)), ((63, -4, -7), (58, 1.5, 5.5)), ((69, 21, 24), (61, 23, 31)), ((61, 18.6, 16.5), (54, 21, 26)), ((64, 14.8, 18), (59, 17, 26)), ((58, 12, 17), (54, 15, 25)), ((66, -.5, 14), (66, 6, 22)), ((53.6, -17.5, 12.8), (57, -10, 34)), ((59, -13, 12), (60, -8, 31)),
        ((65, -8, 19), (65, -3, 29)), ((46, -22, 12), (50, -17, 33)), ((43, -24, 14), (47, -18, 33)), ((47, -6.4, 4.7), (48, -1, 17)), ((52.9, -11.9, 6.1), (53, -7, 21)), ((65, -24, 2), (62, -27, 10)), ((51.6, -27, 10), (50, -27, 17)), ((58, -2.4, -35), (53, 0, -38)), ((42, -15, -3), (42, -17, 8)), ((66, 8, 17), (67, 10, 24)), ((82, -4.5, 3), (74, .5, 7)), ((30, -5, 0), (32, -1, 9))]
want = RBFInterpolator(np.array([a for a, b in ANCH], float), np.array([b for a, b in ANCH], float), kernel="linear", smoothing=1.5)
FILM = {"r": ([0, 60, 92, 116, 137, 156, 176, 194, 208, 222, 236, 255], [0, 30, 52, 67, 82, 97, 112, 127, 142, 157, 172, 190]), "g": ([0, 58, 88, 116, 136, 154, 171, 187, 203, 217, 231, 255], [0, 30, 50, 67, 82, 97, 112, 127, 142, 157, 172, 190]), "b": ([0, 60, 91, 106, 119, 134, 152, 169, 187, 202, 216, 255], [0, 26, 52, 67, 82, 97, 112, 127, 142, 157, 172, 200])}


def paint_of(lab):
    """An aerial colour (Lab) -> the paint (sRGB 0..255) that films as the photos show that kind of land."""
    q = np.atleast_2d(np.asarray(lab, float)); w = want(q); grey = np.clip((7 - np.abs(q[:, 1])) / 3, 0, 1) * np.clip((1 - q[:, 2]) / 3, 0, 1) * np.clip((q[:, 2] + 19) / 3, 0, 1); w[:, 1] += grey * (1.5 - w[:, 1]); w[:, 2] += grey * (4.5 - w[:, 2]); rgb = cv2.cvtColor(w[None].astype("f4"), cv2.COLOR_Lab2RGB)[0] * 255; return np.stack([np.interp(rgb[:, i], *FILM[c]) for i, c in enumerate("rgb")], 1)


def north(V):
    """Model x, z -> metres east, north of the pictures' middle."""
    x, y = V[..., 0], -V[..., 2]; c, s = math.cos(al[0]), math.sin(al[0]); return c * x - s * y + al[1], s * x + c * y + al[2]


def mask(T, half, r):
    m = np.zeros((PX, PX), "u1"); e, n = north(T); P = np.stack([(e + half) * r, (half - n) * r], -1); i = (np.abs(e) < half * 1.1).all(1) & (np.abs(n) < half * 1.1).all(1)
    for q in np.round(P[i] * 16).astype("i4"): cv2.fillConvexPoly(m, q, 1, cv2.LINE_8, 4)
    return m > 0


def vote(lab, known, K, r, scales, near=(), low=()):
    """Every pixel's kind by its neighbours' vote, from the nearest that have one."""
    out = np.where(known, lab, -1)
    for s in scales:
        need = out < 0
        if not need.any(): break
        f = max(1, int(s * r / 4)); sz = (PX // f, PX // f); best = np.full(sz, 1e-3 if s < scales[-1] else 0, "f4"); arg = np.full(sz, -1, "i4")
        for k in range(K):
            if near and s > near[k]: continue
            b = cv2.GaussianBlur(cv2.resize((known & (lab == k)).astype("f4"), sz, interpolation=cv2.INTER_AREA), (0, 0), s * r / f); b = b * (.5 if s > 5 and k in low else 1); u = b > best; best[u] = b[u]; arg[u] = k
        enough = best > .04 if s < scales[-1] else best >= 0; a = cv2.resize(np.where(enough, arg, -1).astype("f4"), (PX, PX), interpolation=cv2.INTER_NEAREST).astype(int); out[need] = a[need]
    return out


def noise(rng, step):
    n = max(4, int(PX / step)); return cv2.resize(rng.standard_normal((n, n)).astype("f4"), (PX, PX), interpolation=cv2.INTER_CUBIC)


k = Kit(A.glb); T = lambda *n: np.concatenate([p.V for p in k.prims if p.mat in n or p.node in n]) if any(p.mat in n or p.node in n for p in k.prims) else np.zeros((0, 3, 3))
own = Kit(os.path.join(os.path.dirname(A.glb), "traeger.glb")); own = np.concatenate([p.V for p in own.prims]); own = own[(own[..., 1].min(1) > 2.4) & (np.ptp(own[..., 0], axis=1) + np.ptp(own[..., 2], axis=1) > 1.5)]
roofs, leaves = np.concatenate([T("roof_corr", "facade_brick", "facade_render"), own]), np.concatenate([T("gum_leaf"), T("gum_far")])
for name, half, z in (("i", 250, 20), ("m", 650, 18), ("o", 1300, 18)):
    if name not in A.only: continue
    r = PX / 2 / half; N.SRC["g"] = (z, N.SRC["g"][1]); src = N.aerial(LAT, LON, half, PX, A.cache); lab = cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab); shade, crown, rough = N.standing(src, r)
    blue = (lab[..., 2] < -18) & (lab[..., 0] > 38); crown = (crown | N.canopy(lab, rough, r)) & ~blue; crown = ndimage.binary_dilation(crown, iterations=max(1, int(.5 * r))); roof = ndimage.binary_dilation(mask(roofs, half, r), iterations=max(1, int(1.0 * r)))
    shade = ndimage.binary_dilation(lab[..., 0] < 31 + 3 * (lab[..., 2] < -4), iterations=1); known = ~(shade | crown | roof | (lab[..., 0] > 77))
    soft = cv2.bilateralFilter(lab, 0, 5, max(1.0, .5 * r)); rng = np.random.default_rng(7); y, x = np.nonzero(known); s = rng.choice(len(y), 120000); K = 30
    _, _, C = cv2.kmeans(soft[y[s], x[s]] * np.float32([.8, 1.3, 1.3]), K, None, (3, 60, .1), 3, cv2.KMEANS_PP_CENTERS); C = C / np.float32([.8, 1.3, 1.3])
    from scipy.spatial import cKDTree
    L = cKDTree(C * [.8, 1.3, 1.3]).query(soft.reshape(-1, 3) * [.8, 1.3, 1.3])[1].reshape(PX, PX)
    a_, b_ = C[:, 1], C[:, 2]; sport = (b_ < -17) | ((a_ < -13) & (b_ < 5) & (C[:, 0] > 38)); near = [1.6 if sport[i] else 7 if a_[i] < -16 else 1e9 for i in range(K)]
    q, n = ndimage.label(ndimage.binary_opening(known & sport[L], iterations=2)); c = np.bincount(q.ravel()); known &= ~sport[L] | ((c > 330 * r * r)[q] & (q > 0))      # blue and sea green: courts, pools and the hockey pitch, not a roof or a car
    for kk in range(K):      # cars, posts and specks: no land of their own
        q, n = ndimage.label(known & (L == kk)); c = np.bincount(q.ravel()); known &= ~((c < max(6, 5 * r * r))[q] & (q > 0))
    all_ = np.ones_like(known); L = vote(L, known, K, r, [.7, 1.5, 3, 7, 16, 40, 120], near, {i for i in range(K) if abs(a_[i]) < 6 and b_[i] < 0}); wide = vote(np.maximum(L, 0), all_, K, r, [max(2.6, 2 / r)]); L = np.where(ndimage.binary_erosion(~known, iterations=max(1, int(.6 * r))), wide, L); L = vote(np.maximum(L, 0), all_, K, r, [.45]) if name == "i" else L
    P = paint_of(C); im = P[np.maximum(L, 0)].astype("f4"); 
    if name == "i":      # the lawns and the bank round the oval: green, as the photos of October 2025 have them; the worn red patches stay
        m = np.zeros((PX, PX), "u1"); [cv2.fillPoly(m, [np.round(np.array(p) * PX / 1400).astype("i4")], 1) for p in LAWN]; road = (np.abs(C[:, 1]) < 5.5) & (C[:, 2] < -1); m = (m > 0) & ~road[L] & ~((lab[..., 1] > 4) & known)
        edge = np.array(json.load(open(HERE + "/measure/outline_model.json"))["turf_edge"]); e_, n_ = north(np.stack([edge[:, 0], edge[:, 0] * 0, edge[:, 1]], 1)); ov = np.zeros((PX, PX), "u1"); cv2.fillPoly(ov, [np.round(np.stack([(e_ + half) * r, (half - n_) * r], 1)).astype("i4")], 1); off = cv2.distanceTransform(1 - ov, cv2.DIST_L2, 5) / r
        m |= (off > .4) & (off < 30) & ~known & (C[:, 1] < -14)[L]      # the oval's turf does not run out under the fence round the stand
        c_ = np.zeros((PX, PX), "u1"); q_ = np.array([(-86, 9.5), (-73.5, 7.5), (-68.5, 8), (-68.5, 14), (-76, 19), (-86, 17)], float); e_, n_ = north(np.stack([q_[:, 0], q_[:, 0] * 0, q_[:, 1]], 1)); cv2.fillPoly(c_, [np.round(np.stack([(e_ + half) * r, (half - n_) * r], 1)).astype("i4")], 1); m |= (c_ > 0) & (ov == 0)
        bare = cv2.GaussianBlur((c_ > 0).astype("f4"), (0, 0), 1.5 * r) * np.clip(.62 + .5 * noise(rng, 2.2 * r) + .25 * noise(rng, .8 * r), 0, 1)      # photo 07: red-brown earth through the grass at the stand's south foot
        m = cv2.GaussianBlur(cv2.morphologyEx(m.astype("u1"), cv2.MORPH_CLOSE, np.ones((9, 9), "u1")).astype("f4"), (0, 0), 1.6)[..., None]
        w = np.clip(.5 + .33 * noise(rng, 9 * r) + .2 * noise(rng, 2.5 * r), 0, 1)[..., None]; im = im * (1 - m) + m * (w * np.float32([90, 95, 48]) + (1 - w) * np.float32([74, 84, 36]))
        im = im * (1 - bare[..., None]) + bare[..., None] * np.float32([112, 84, 58])
    for p, col in COURT:
        m = np.zeros((PX, PX), "u1"); q = np.array(p) / 1400 * 500 - 250; cv2.fillPoly(m, [np.round((q + half) * r * 16).astype("i4")], 1, cv2.LINE_8, 4); im[m > 0] = col
        if name == "i":      # their white lines: outline and the courts side by side (the hockey pitch: halfway and quarters)
            if col[2] == 140 or col[2] == 112: continue
            a, b, c, d_ = [(np.array(v) / 1400 * 500 - 250 + half) * r for v in p]; nc = {72: 1, 44: 5 if np.hypot(*(b - a)) > 300 else 2, 122: 2}[col[2]]; g_ = lambda u, v: tuple(int(t) for t in np.round(((a * (1 - u) + b * u) * (1 - v) + (d_ * (1 - u) + c * u) * v) * 16)); W_ = (118, 120, 116)
            for q_ in range(nc):
                u0, u1 = (q_ + .1) / nc, (q_ + .9) / nc; L_ = [(u0, .08, u1, .08), (u1, .08, u1, .92), (u1, .92, u0, .92), (u0, .92, u0, .08), (u0, .5, u1, .5)] + ([(u0, .29, u1, .29), (u0, .71, u1, .71)] if nc == 1 else [])
                for u_, v_, x_, y_ in ([(.02, .01, .98, .01), (.98, .01, .98, .99), (.98, .99, .02, .99), (.02, .99, .02, .01), (.02, .5, .98, .5), (.02, .25, .98, .25), (.02, .75, .98, .75)] if nc == 1 else L_): cv2.line(im, g_(u_, v_), g_(x_, y_), W_, 1, cv2.LINE_AA, 4)
    im = cv2.GaussianBlur(im, (0, 0), .7)
    g = 1 + .035 * noise(rng, 1.0) + .03 * noise(rng, 2.5 * r) + .035 * noise(rng, 14 * r); im *= g[..., None]
    d = cv2.GaussianBlur(mask(leaves, half, r).astype("f4"), (0, 0), 1.7 * r); im *= 1 - np.float32([.33, .30, .36]) * np.clip(d, 0, 1)[..., None]
    out = np.clip(im, 0, 255).astype("u1"); cv2.imwrite(A.out + "/land_%s.png" % name, out[..., ::-1]); print(name, "known", known.mean().round(2), "mean", out.reshape(-1, 3).mean(0).round(), "p95", np.percentile(out.max(2), 95))
    np.save(A.out + "/pal_%s.npy" % name, np.c_[C, P])
