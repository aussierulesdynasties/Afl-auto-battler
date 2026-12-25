"""near.py OUTDIR [--look DIR]: the land within 320 m of the SCG, and its trees, off the aerial (near_land.py's loader; looked at, never copied).

near_land.py cut the land into flat areas by colour alone, so shade, roofs seen leaning and the figs' floors came out as brown and grey blotches from the air.
Here every place is one of the few surfaces that are really there (asphalt, pale paving, dry grass, watered grass, clay, court blue, bark under the figs), each
the colour the photos have it from the air (Sydney Images 016 and "scg", 2012-2016; the plan is today's aerial). Shade, crowns, cars and roofs take the surface
beside them; edges are smoothed; nothing under 25 square metres is kept. The map fades into the wide one at its border.
Trees: a crown for every canopy in the aerial until it is covered, none in the lake, on a roof, on the oval or in our own stands."""
import sys, os, json, numpy as np, cv2
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
import near_land as N
from glbkit import Kit
A = os.path.join(N.ROOT, "assets", "grounds", "scg"); HALF, PX = 320.0, 2048; R = PX / 2 / HALF; LAT, LON = -33.8916, 151.2248
out = sys.argv[1]; look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""; cache = sys.argv[sys.argv.index("--cache") + 1]; base = sys.argv[sys.argv.index("--trees") + 1]
ell = lambda m: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(m * R) | 1,) * 2)
grow = lambda M, m: cv2.dilate(M.astype("u1"), ell(2 * m)) > 0
blur = lambda M, m: cv2.GaussianBlur(M.astype("f4"), (0, 0), m * R)


def poly(P, M=None):
    M = np.zeros((PX, PX), "u1") if M is None else M; cv2.fillPoly(M, [np.round((np.array(P, float) + HALF) * R).astype("i4")], 1); return M > 0


src = N.aerial(LAT, LON, HALF, PX, cache); old = N.old_map("scg", HALF, PX); lab = cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab); ol = cv2.cvtColor(old.astype("f4") / 255, cv2.COLOR_BGR2Lab)
rough = N.ndimage_rough(lab, R); shade, crown, _ = N.standing(src, R); crown = N.canopy(lab, rough, R)
# the gums and olives of the Entertainment Quarter are paler than the figs: by hand where they stand
gums = poly([(-95, 134), (-45, 134), (-36, 150), (-36, 168), (-46, 188), (-46, 216), (-95, 216)]) | poly([(-20, 220), (2, 220), (4, 320), (-18, 320)]) | poly([(272, 62), (300, 70), (320, 100), (312, 112), (286, 92)]) | poly([(300, 160), (320, 160), (320, 188), (300, 188)]) | poly([(-122, -180), (-60, -188), (-55, -178), (-122, -168)])
g_ = lambda c, m=.8: blur(c, m); loose = gums & (g_(lab[..., 0]) < 52) & (g_(rough) > 4.5) & (g_(lab[..., 1]) < 1.5) & (g_(lab[..., 2]) > -4) & (g_(lab[..., 1]) + .3 * g_(lab[..., 2]) > -30); crown |= ndimage.binary_closing(ndimage.binary_opening(loose, iterations=3), iterations=4)
# traced on the aerial, model metres (x east, z south)
lake = poly([(-262, -272), (-247, -281), (-226, -276), (-206, -264), (-196, -242), (-193, -215), (-195, -188), (-203, -162), (-213, -144), (-224, -150), (-233, -166), (-245, -184), (-257, -204), (-265, -230), (-267, -254)])
ring = poly([(203 + 72 * np.cos(t), 203 + 99 * np.sin(t)) for t in np.linspace(0, 6.28, 60)])      # the Showring: a sideshow stands on it in the aerial; grass, as in photo 016
# the ball courts by the clock-tower house and the pool are modelled (land.courts): here only the paving they lie in
courts = poly([(101, 163.5), (127, 163.5), (127, 219.5), (101, 219.5)]); pool = poly([(-124, -176), (-59, -183), (-58, -159), (-123, -157)])
tennis = poly([(240, 18), (253, 14), (277, 50), (264, 58)])
streets = poly([(86, 60), (86, -70), (118, -128), (152, -178), (182, -250), (322, -250), (322, 90), (150, 78)]) | poly([(-92, 126), (96, 126), (96, 322), (-108, 322)])      # Fox Studios and the Entertainment Quarter: asphalt between the sheds, whatever roofs lean over it
house = ndimage.binary_opening((np.abs(ol[..., 0] - 58) < 6) & (ol[..., 2] < -1.5) & (ol[..., 1] < 1), iterations=5); house = grow(house, 1.5)
# our own stands (over 2.5 m) and their hollows: no land seen there
own = np.zeros((PX, PX), "u1")
for f in ("scg_part1.glb", "scg_part2.glb", "allianz.glb"):
    for p in Kit(os.path.join(A, f)).prims:
        V = p.V[(p.V[..., 1].max(1) > 2.5) & (np.abs(p.V.mean(1)[:, [0, 2]]).max(1) < HALF - 1)]
        for t in np.array_split(((V[:, :, [0, 2]] + HALF) * R).astype("i4"), max(1, len(V) // 4000)): [cv2.fillConvexPoly(own, k, 1) for k in t]
own = own > 0
# --- the surfaces: Lab as the aerial has them (what is matched), and sRGB as they are painted
S = {"asphalt": ([(28, -2, -10), (40, -1, -4), (47, 0, -2), (52, 0, 2), (58, 1, 4)], (94, 94, 96)), "apron": ([(61, 1, 7), (66, 3, 9)], (126, 123, 118)), "paving": ([(74, 4, 11), (80, 2, 10), (80, 7, 16)], (166, 156, 143)),
     "dry": ([(58, 4, 20), (61, 3, 23), (62, 6, 22), (52, 3, 20), (57, 0, 20)], (132, 124, 86)), "grass": ([(51, -5, 20), (47, -8, 17), (55, -8, 22), (45, -5, 14)], (112, 118, 66)), "lush": ([(47, -16, 20), (54, -18, 23), (42, -12, 12), (47, -14, 12)], (88, 118, 54)),
     "clay": ([(52, 24, 18), (58, 20, 16)], (158, 92, 66)), "blue": ([(52, 3, -20), (45, 5, -28), (60, -2, -18)], (72, 100, 134)), "bark": ([], (84, 74, 58)), "water": ([], (44, 58, 48))}
K = list(S); proto = np.float32([[L * .55, a * 1.7, b * 1.35] for k in K for (L, a, b) in S[k][0]]); own_k = np.array([K.index(k) for k in K for _ in S[k][0]])
ms = cv2.pyrMeanShiftFiltering(src, int(1.6 * R), 12, maxLevel=1); f = cv2.cvtColor(ms.astype("f4") / 255, cv2.COLOR_BGR2Lab) * np.float32([.55, 1.7, 1.35])
lb = np.concatenate([own_k[np.argmin(((f[i:i + 128, :, None] - proto) ** 2).sum(-1), -1)] for i in range(0, PX, 128)])
lb[streets & np.isin(lb, [K.index("apron"), K.index("paving")])] = K.index("asphalt"); lb[lb == K.index("clay")] = K.index("asphalt"); lb[lb == K.index("blue")] = K.index("asphalt"); lb[tennis] = K.index("clay"); lb[courts] = K.index("apron"); lb[pool] = K.index("paving"); lb[ring & (lb != K.index("lush")) & (lb != K.index("grass"))] = K.index("lush")
ok = ~(grow(shade, .8) | grow(crown, 1.0) | grow(house, 1.5) | grow(own, 1.0) | lake | (lab[..., 0] > 84))
# what stands beside the ground and is no land: roofs the wide map does not have, great pale areas
pale, _ = ndimage.label(ndimage.binary_opening((lab[..., 0] > 74) & (np.abs(lab[..., 1]) < 4), iterations=5)); s = np.bincount(pale.ravel()); s[0] = 0; ok &= ~grow((s > 260 * R * R)[pale], 1.5)
TRAM = [(-232 + 71 * np.cos(t) + 4 * np.sin(t), 5 + 86 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 72, endpoint=False)]
# traced on the aerial: Driver Avenue between its kerbs, the roundabout at Moore Park Road's bend, the road past Kippax Lake
ROADS = [[(-134, -118), (-111, -118), (-110, -40), (-108, 20), (-104, 90), (-100, 150), (-95, 230), (-91, 320), (-113, 320), (-117, 230), (-122, 150), (-127, 90), (-131, 20), (-133, -40)]]


def settle(lb, ok, m):
    best = np.full(lb.shape, -1.0, "f4"); res = lb.copy()
    for c in range(len(K)): g = blur((lb == c) & ok, m); t = g > best; best[t] = g[t]; res[t] = c
    far = best < 1e-3; i = ndimage.distance_transform_edt(far, return_distances=False, return_indices=True); return res[tuple(i)]


lb = settle(lb, ok, 1.6)
for P in ROADS: lb[poly(P)] = K.index("asphalt")
lb[courts] = K.index("apron"); lb[pool] = K.index("paving")
here = own.copy(); here |= poly([(5.2 + 104 * np.cos(a), -19.7 + 104 * np.sin(a)) for a in np.linspace(0, 6.28, 60)]); lb[grow(here, 2)] = K.index("asphalt"); lb[grow(lake, 9) & (lb != K.index("dry"))] = K.index("grass"); lb[lake] = K.index("water")
for least in (8, 25, 60):
    bad = np.zeros(lb.shape, bool)
    for c in range(len(K)): q, _ = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 1 << 30; bad |= s[q] < least * R * R
    i = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True); lb = lb[tuple(i)]
lb = settle(lb, np.ones(lb.shape, bool), 1.0)
# bark and leaf litter under a thick stand of figs, where the land beside is not road
wood = ndimage.binary_opening(blur(crown, 3) > .62, iterations=int(2 * R)) & ~np.isin(lb, [K.index("asphalt"), K.index("apron"), K.index("paving"), K.index("water")]); lb[wood] = K.index("bark"); lb = settle(lb, np.ones(lb.shape, bool), .8)
big = cv2.resize(lb.astype("u1"), None, fx=2, fy=2, interpolation=cv2.INTER_NEAREST); m2 = np.zeros((PX * 2, PX * 2, 3), "f4"); best = np.full(big.shape, -1.0, "f4")
for c, k in enumerate(K): g = cv2.GaussianBlur((big == c).astype("f4"), (0, 0), 1.6); t = g > best; best[t] = g[t]; m2[t] = N.lin(np.array(S[k][1]) / 255.0)
m = cv2.resize(m2, (PX, PX), interpolation=cv2.INTER_AREA)
# the aerial's own soft light and dark inside a surface (worn patches, patched asphalt), a quarter of it, 2 m and wider: no surface is one flat colour
L = cv2.GaussianBlur(np.where(ok, lab[..., 0], 0).astype("f4"), (0, 0), 1.2 * R) / np.maximum(blur(ok, 1.2), 1e-3); mean = np.zeros_like(L)
for c in range(len(K)): t = (lb == c) & ok; mean[lb == c] = np.median(L[t]) if t.any() else 50
d = np.clip(np.where(blur(ok, 1.2) > .35, L - mean, 0), -14, 14); m *= np.exp(cv2.GaussianBlur(d.astype("f4"), (0, 0), .5 * R) * .016)[..., None]
c = (np.arange(PX) + .5) / R - HALF; X, Z = np.meshgrid(c, c); e = np.minimum(HALF - np.abs(X), HALF - np.abs(Z)); al = np.clip(e / 40, 0, 1); al = al * al * (3 - 2 * al)
os.makedirs(out, exist_ok=True); rgba = np.dstack([(N.enc(np.clip(m, 0, 1)) * 255 + .5).astype("u1"), (al * 255 + .5).astype("u1")]); Image.fromarray(rgba, "RGBA").save(os.path.join(out, "near_land.webp"), "WEBP", quality=88, alpha_quality=90, method=6, exact=True)
# --- the trees
t = np.fromfile(os.path.join(base, "trees.bin"), "<f4").reshape(-1, 5).astype(float); col = np.fromfile(os.path.join(base, "trees_col.bin"), "<f4").reshape(-1, 3); inn = (np.abs(t[:, 0]) < HALF - 2) & (np.abs(t[:, 1]) < HALF - 2)
near = t[inn]; far = t[~inn]; ncol = col[inn]; no = lake | grow(own, .6) | house | ndimage.binary_fill_holes(ndimage.binary_closing(own, iterations=12)) | poly([(5.2 + 104 * np.cos(a), -19.7 + 104 * np.sin(a)) for a in np.linspace(0, 6.28, 60)]) | poly([(203 + 62 * np.cos(t), 203 + 88 * np.sin(t)) for t in np.linspace(0, 6.28, 60)])
want = ((cv2.morphologyEx(crown.astype("u1"), cv2.MORPH_OPEN, ell(1.6)) > 0) & ~no).astype("u1"); left = want.copy(); D0 = cv2.distanceTransform(want, cv2.DIST_L2, 5) / R; new = []; rng = np.random.default_rng(5); r_ = lambda v: int((v + HALF) * R)
for turn in range(30):      # the widest crown that fits what is still bare, again and again
    D = cv2.distanceTransform(left, cv2.DIST_L2, 5) / R; P = np.argwhere((D == ndimage.maximum_filter(D, int(3.5 * R) | 1)) & (D > 1.15)); P = P[np.argsort(-D[P[:, 0], P[:, 1]])]; n = len(new)
    for y, x in P:
        if not left[y, x]: continue
        q = min(max(D[y, x] * 1.2 + .3, min(D0[y, x], 5.0)), 8.0); cv2.circle(left, (int(x), int(y)), max(2, int(q * R * .9)), 0, -1); new.append((x / R - HALF, y / R - HALF, q))
    if len(new) == n: break
# in the yard between the wall on Driver Avenue and the two pavilions, and by the nets (their crowns touch our own walls' outline, so by hand off the aerial)
yard = [(-97, -89, 5), (-91, -84, 4.6), (-97, -77, 5.6), (-104.5, -76, 2.2), (-86, -86.5, 3), (-80.5, -90.5, 3.1), (-75, -94, 3.1), (-69.5, -97, 3.4), (-64, -98.5, 2.6), (-70, -112, 5.6), (-62, -115, 4), (-75, -106, 2.4), (-116, -118, 3.4), (-113, -110, 2.4)]
new = [n for n in new if min(np.hypot(n[0] - a, n[1] - b) - c for a, b, c in yard) > 0] + yard
new = np.array(new); kd = cKDTree(near[:, :2]); by = kd.query(new[:, :2])[1]; h = np.where(new[:, 2] > 2, np.minimum(2.35 * new[:, 2], 8.2 + .95 * new[:, 2]) * rng.uniform(.88, 1.14, len(new)), 1.7 * new[:, 2])
# the pines south of Tramway Oval stand taller than they are wide
pine = (new[:, 0] > -290) & (new[:, 0] < -132) & (new[:, 1] > 95) & (new[:, 1] < 215) & (new[:, 2] < 5.2); h[pine] = np.clip(new[pine, 2] * 3.6, 8, 17)
T = np.r_[far, np.c_[new[:, :2], h, new[:, 2], np.where(pine, 2 + near[by, 4] % 1, near[by, 4])]]; C = np.r_[col[~inn], ncol[by] * rng.uniform(.88, 1.12, (len(new), 1))]; T.astype("<f4").tofile(os.path.join(out, "trees.bin")); C.astype("<f4").tofile(os.path.join(out, "trees_col.bin"))
print("surfaces", {k: round(float((lb == i).mean() * 100), 1) for i, k in enumerate(K)}, "trees near: %d, were %d; canopy uncovered %.1f%%" % (len(new), len(near), 100 * left.sum() / want.sum()))
if look:
    b = (rgba[..., 2::-1] * al[..., None] + old * (1 - al[..., None])).astype("u1").copy()
    for x, z, h_, q in np.c_[new[:, :2], h, new[:, 2]]: cv2.circle(b, (r_(x), r_(z)), int(q * R), (30, 60, 30), -1); cv2.circle(b, (r_(x), r_(z)), int(q * R), (60, 100, 60), 1)
    k = lambda i: cv2.resize(i, (1100, 1100), interpolation=cv2.INTER_AREA); cv2.imwrite(look, np.hstack([k(src), k(b)])); cv2.imwrite(look[:-4] + "_n.jpg", k(rgba[..., 2::-1].copy()))
