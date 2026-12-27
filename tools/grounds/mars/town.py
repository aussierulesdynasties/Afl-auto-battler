"""town.py AERIAL.png MASK.npy PART2_IN.glb PART2_OUT.glb TREES_DIR : the town round Mars Stadium, 26 Dec 2026.

AERIAL is the straight-down aerial, 3,800 m square, 0.5 m a pixel, centred on the model (looked at and measured, never copied). MASK is where it shows tree crowns (canopy18.py's rule: darker and
greener than a lawn, the lake left out). TREES_DIR holds trees.bin and trees_col.bin as polish.py wrote them; both are written again there with the town's trees in.
 * trees: crowns fill the aerial's canopy from the biggest that fits down, finest near the ground, coarser further out (a far crown is about 100 triangles); a measured height where the canopy model has
   one, else from the crown's size; the colour leans to the aerial's own. Round the stadium itself polish.py's trees stay.
 * roofs: every building takes the aerial's own roof colour, one of 40 flat ones; big sheds bay by bay. The film showed what the game's sun makes of a colour (62 -> 133, 98 -> 172, 139 -> 205, 171 -> 227,
   213 -> 246), so each is set darker by that and no white burns out. Same triangles as before.
"""
import sys, os, json, struct, io, numpy as np, cv2
from scipy import ndimage as ni; from scipy.spatial import cKDTree; from scipy.cluster.vq import kmeans2
from PIL import Image
AER, MASK, PIN, POUT, TD = sys.argv[1:6]; HERE = os.path.dirname(os.path.abspath(__file__)); a = cv2.imread(AER)[..., ::-1].astype("f4"); HALF = 1900.0
px = lambda v: ((np.asarray(v, float) + HALF) * 2).astype(int).clip(0, 7599)

# ---- roofs
b = bytearray(open(PIN, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n].decode()); bin_ = bytearray(b[28 + n:]); pr = j["meshes"][1]["primitives"][0]
def acc(i, dt, c): q = j["accessors"][i]; return np.frombuffer(bin_, dt, q["count"] * c, j["bufferViews"][q["bufferView"]].get("byteOffset", 0)).reshape(-1, c).copy()
V, N, U, T = acc(pr["attributes"]["POSITION"], "<f4", 3), acc(pr["attributes"]["NORMAL"], "<f4", 3), acc(pr["attributes"]["TEXCOORD_0"], "<f4", 2).copy(), acc(pr["indices"], "<u4", 1).reshape(-1, 3).astype(int)
B = json.load(open(os.path.join(HERE, "surrounds", "buildings.json")))["buildings"]; idx = np.zeros((7600, 7600), "i4")
for i, q in enumerate(B): cv2.fillPoly(idx, [np.array([(int((x + HALF) * 2), int((HALF - y) * 2)) for x, y in q["p"]], "i4")], i + 1)
cell = (np.floor(U[:, 1] * 8) * 8 + np.floor(U[:, 0] * 8)).astype(int)[T[:, 0]]; roof = (cell < 10) & (N[T[:, 0], 1] > .3); C = V[T].mean(1); who = idx[px(C[:, 2]), px(C[:, 0])]
miss = roof & (who == 0); have = np.flatnonzero(roof & (who > 0)); who[miss] = who[have[cKDTree(C[have][:, [0, 2]]).query(C[miss][:, [0, 2]])[1]]]
core = ni.minimum_filter(idx, 3) == ni.maximum_filter(idx, 3); ids = np.arange(1, len(B) + 1); lum = a.mean(2)
order = np.argsort(np.where(core, idx, 0).ravel(), kind="stable"); s_ = np.where(core, idx, 0).ravel()[order]; F = a.reshape(-1, 3)[order]; lo, hi = np.searchsorted(s_, ids, "left"), np.searchsorted(s_, ids, "right")
def mid(c): # the sunny side of a hipped roof: the brighter half, its middle
    l = c.mean(1); return np.median(c[l >= np.median(l)], 0)
col = np.array([mid(F[p:q]) if q - p > 6 else (150, 150, 150) for p, q in zip(lo, hi)])
face = {}      # a big shed's slopes each their own
big = np.array([q["kind"] in ("industrial", "commercial") for q in B]); tcol = col[who - 1].copy(); f0 = T.min(1)
ar = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1) / 2; sel = np.flatnonzero(roof & big[np.maximum(who, 1) - 1] & (np.array([q["kind"] == "industrial" for q in B])[np.maximum(who, 1) - 1])); vid = {}
for t in sel: vid.setdefault(f0[t], []).append(t)
lap = {}      # wings that cross: their bays run through each other, so such a shed keeps one colour
for t in vid.values(): lap.setdefault(who[t[0]], []).append(t)
def crossed(gs):
    al = np.concatenate([V[T[q]][:, [0, 2]] for t in gs for q in t]); o = al.min(0) - 1; w_, h_ = np.ceil(al.max(0) - o).astype(int) + 2; n_ = np.zeros((h_, w_), "u1")
    for t in gs:
        m = np.zeros((h_, w_), "u1"); [cv2.fillPoly(m, [np.round(V[T[q]][:, [0, 2]] - o).astype("i4")], 1) for q in t]; n_ += cv2.erode(m, np.ones((3, 3), "u1"))
    return (n_ > 1).sum() > .02 * (n_ > 0).sum()
lap = {b_: crossed(gs) for b_, gs in lap.items()}
for t in vid.values():
    if ar[t].sum() < 60 or lap[who[t[0]]]: continue
    m = np.zeros((1, 1), "u1"); P = [np.stack([(V[T[q]][:, 0] + HALF) * 2, (V[T[q]][:, 2] + HALF) * 2], 1) for q in t]; al = np.concatenate(P); x0, y0 = np.floor(al.min(0)).astype(int); x1, y1 = np.ceil(al.max(0)).astype(int) + 1
    if x0 < 0 or y0 < 0 or x1 > 7600 or y1 > 7600: continue
    m = np.zeros((y1 - y0, x1 - x0), "u1"); [cv2.fillPoly(m, [(p - (x0, y0)).astype("i4")], 1) for p in P]; c = a[y0:y1, x0:x1][m > 0]
    if len(c) > 20: tcol[t] = np.median(c, 0)
WB = np.array([1.045, 1.0, .945]); tg = np.minimum(tcol * WB, 255); L = tg.mean(1, keepdims=True); tg = L + (tg - L) * 1.0; tg *= np.minimum(1, 214 / np.maximum(L, 1))
X, Y = [0, 133, 172, 205, 227, 246], [0, 62, 98, 139, 171, 213]; L = tg.mean(1, keepdims=True); al = np.interp(L, X, Y); alb = np.clip(al + (tg - L) * (al / np.maximum(L, 1)) * 1.25, 12, 200)
K = 40; rng = np.random.default_rng(4); w = np.flatnonzero(roof); np.random.seed(4); cen, lab = kmeans2(alb[w], K, minit="++", iter=30); lab = np.array(lab); cen = np.nan_to_num(cen, nan=90).clip(0, 255)
for t, l in zip(w, lab): c = 20 + l; U[T[t]] = ((c % 8 + .5) / 8, (c // 8 + .5) / 8)
im = np.array(Image.open(io.BytesIO(bytes(bin_[j["bufferViews"][9]["byteOffset"]:j["bufferViews"][9]["byteOffset"] + j["bufferViews"][9]["byteLength"]]))).convert("RGB")); assert im.shape[0] == 64
def put(i, c): im[i // 8 * 8:i // 8 * 8 + 8, i % 8 * 8:i % 8 * 8 + 8] = np.round(c)
for i, c in enumerate(cen): put(20 + i, c)
for i, c in {10: (166, 164, 157), 11: (158, 148, 126), 12: (136, 70, 52), 13: (150, 134, 102), 14: (136, 136, 133), 15: (140, 150, 154), 18: (134, 136, 136), 19: (132, 130, 124)}.items(): put(i, c)      # walls the same way: they stood pure white in the sun
o = j["bufferViews"][j["accessors"][pr["attributes"]["TEXCOORD_0"]]["bufferView"]].get("byteOffset", 0); u = U.astype("<f4").tobytes(); bin_[o:o + len(u)] = u
q = io.BytesIO(); Image.fromarray(im).save(q, "PNG"); q = q.getvalue(); bin_ += b"\0" * (-len(bin_) % 4); j["bufferViews"][9].update(byteOffset=len(bin_), byteLength=len(q)); bin_ += q; bin_ += b"\0" * (-len(bin_) % 4); j["buffers"][0]["byteLength"] = len(bin_)
J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4); open(POUT, "wb").write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(J) + 8 + len(bin_)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(bin_), b"BIN\0") + bytes(bin_))
print("buildings", len(B), "roof triangles", len(w), "colours", K, "brightest", cen.mean(1).max().round(), "share by brightness", np.histogram(alb[w].mean(1), [0, 50, 80, 110, 140, 200])[0])

# ---- trees
M = np.load(MASK).copy(); z, x = np.mgrid[:7600, :7600].astype("f4") / 2 - HALF + .25
for cx, cz, rx, rz in [(0, 0, 100, 115), (-463, -236, 80, 82), (-139, -218, 74, 82), (-300, -205, 70, 70), (-1531, -301, 62, 62), (-1767, -124, 60, 60), (32, -714, 42, 46), (-198, 378, 30, 34)]: M &= ((x - cx) / rx) ** 2 + ((z - cz) / rz) ** 2 > 1      # ovals and mown fields
for x0, z0, x1, z1 in [(-1900, 640, -1190, 1220), (-1590, -700, -1440, -560), (1150, -850, 1285, -730), (-118, -175, 114, 312)]: M &= ~((x > x0) & (x < x1) & (z > z0) & (z < z1))      # the lake's weed bed, a playing field, the cemetery's lawns; the stadium's own land, done by polish.py
M &= idx == 0; m = cv2.resize(M.astype("f4"), (3800, 3800), interpolation=cv2.INTER_AREA) > .5; yy, xx = np.mgrid[:3800, :3800]; X_, Z_ = xx + .5 - HALF, yy + .5 - HALF; Rr = np.hypot(X_, Z_).astype("f4")
m |= ni.binary_dilation(ni.binary_closing(m, iterations=2)) & (Rr > 850)      # past 850 m neighbouring crowns run together
rmin = np.interp(Rr, [150, 400, 700, 1000, 1400, 1900], [1.7, 1.8, 2.1, 2.9, 3.4, 4.0]).astype("f4"); rmax = np.interp(Rr, [300, 700, 1900], [6.0, 6.6, 7.2]).astype("f4"); left = m & (Rr < 1880); G = []; rg = np.random.default_rng(3)
left0 = left.copy()
for it in range(14):
    d = ni.distance_transform_edt(left).astype("f4") + rg.random(left.shape).astype("f4") * .02; pk = np.argwhere((d == ni.maximum_filter(d, size=7)) & (d > rmin)); 
    if not len(pk): break
    dv = d[pk[:, 0], pk[:, 1]]; pk = pk[np.argsort(-dv)]; k = 0; taken = np.zeros(left.shape, bool)
    for i, q in pk:
        r = min(d[i, q], rmax[i, q]); R = int(r) + 1; sl = np.s_[max(0, i - R):i + R + 1, max(0, q - R):q + R + 1]; disc = np.hypot(yy[sl] - i, xx[sl] - q) <= r
        if (taken[sl] & disc).any(): continue
        taken[sl] |= disc; left[sl] &= ~(np.hypot(yy[sl] - i, xx[sl] - q) <= r * (1.0 if r < 5 else .9)); G.append((X_[i, q], Z_[i, q], r)); k += 1
G = np.array(G); O = np.fromfile(TD + "/trees.bin", "<f4").reshape(-1, 5); OC = np.fromfile(TD + "/trees_col.bin", "<f4").reshape(-1, 3); own = (O[:, 0] > -118) & (O[:, 0] < 114) & (O[:, 1] > -175) & (O[:, 1] < 312) | (np.arange(len(O)) >= len(O) - int(os.environ.get("ADDED", 0)))
kt = cKDTree(O[own][:, :2]); G = G[kt.query(G[:, :2])[0] > 5]; r = np.minimum(G[:, 2] * 1.12 + .55, 7.6); T0 = cKDTree(O[~own][:, :2]); dd, ii = T0.query(G[:, :2]); h = (2.4 + 1.55 * r) * rg.uniform(.86, 1.16, len(r)); mh = O[~own][ii, 2]; s = (dd < r + 1.5) & (mh > 3); h[s] = np.clip(mh[s], r[s] * 1.3, 26); h = np.maximum(h, r * 1.55 + .6)
sm = cv2.GaussianBlur(a, (0, 0), 3); c = sm[px(G[:, 1]), px(G[:, 0])] / 255; c = np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92) * np.array([1.1, 1, .8]); med = np.median(OC, 0); lu = c.sum(1) / np.median(c.sum(1)); hue = c / c.sum(1, keepdims=True); hue = .45 * hue + .55 * med / med.sum(); C_ = hue * med.sum() * 1.12 * np.clip(lu, .6, 1.75)[:, None] * rg.uniform(.88, 1.12, len(r))[:, None]
t = np.c_[G[:, 0], G[:, 1], h, r, rg.random(len(r))].astype("<f4"); np.r_[O[own], t].astype("<f4").tofile(TD + "/trees.bin"); np.r_[OC[own], C_].astype("<f4").tofile(TD + "/trees_col.bin")
A = np.r_[O[own], t]; D = np.hypot(A[:, 0], A[:, 1]); print("trees: were", len(O), "kept round the ground", int(own.sum()), "town", len(t), "all", len(A), "by distance", np.histogram(D, [0, 200, 320, 500, 800, 1200, 1900])[0], "canopy filled %.2f" % ((np.pi * G[:, 2] ** 2).sum() / left0.sum()))
