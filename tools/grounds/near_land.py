"""near_land.py SLUG LAT LON OUT.webp [--half 320] [--px 2048] [--k 18] [--city] [--shift DX,DZ] [--trees DIR] [--look DIR]

The land close round a ground, traced sharp. The painted land map runs 2 to 4 km a side at about 1 m a pixel, so near the stands the paths, lawns, paving
bands and garden beds smear. This lays a second map over the nearest 640 m at 0.3 m a pixel (GroundModels.NEAR_LAND, land_detail.gdshader).

The aerial is looked at, never copied: it is cut into K flat areas by colour, the shadows, tree crowns and cars are taken out and filled from the land beside
them, small specks go to their neighbour, the outlines are smoothed, and each area is painted one flat colour of ours, brought to the tone of the land map
the ground already has (so the two meet without a step). LAT LON is the model's own origin. --shift moves the aerial (metres, east and south) where it and
the model disagree; the tool prints the shift it finds between the two maps. The alpha is 0 over water and fades at the border: there the old map shows.
"""
import argparse, io, json, math, os, sys, glob, urllib.request
from concurrent.futures import ThreadPoolExecutor
import cv2, numpy as np
from PIL import Image
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
ROOT = os.path.dirname(os.path.dirname(HERE))


SRC = {"g": (20, "https://mt1.google.com/vt/lyrs=s&x=%d&y=%d&z=%d"), "e": (19, "https://services.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/%d/%d/%d")}


def aerial(lat, lon, half, px, cache, src="g"):
    """The square round lat, lon, north up. Two sources: they were taken with the sun in different places, so one sees into the other's shadows."""
    z, url = SRC[src]; n = 2 ** z; p = math.radians(lat); mla = 111132.92 - 559.82 * math.cos(2 * p) + 1.175 * math.cos(4 * p); mlo = 111412.84 * math.cos(p) - 93.5 * math.cos(3 * p)
    c = (np.arange(px) + .5) / px * 2 * half - half; X, S = np.meshgrid(c, c); la, lo = lat - S / mla, lon + X / mlo
    tx, ty = (lo + 180) / 360 * n, (1 - np.log(np.tan(np.radians(la)) + 1 / np.cos(np.radians(la))) / np.pi) / 2 * n; x0, y0, x1, y1 = int(tx.min()), int(ty.min()), int(tx.max()), int(ty.max()); os.makedirs(cache, exist_ok=True)

    def get(a):
        f = os.path.join(cache, "%s%d_%d_%d.jpg" % (src, z, *a))
        if not os.path.exists(f):
            d = urllib.request.urlopen(urllib.request.Request(url % ((*a, z) if src == "g" else (z, a[1], a[0])), headers={"User-Agent": "Mozilla/5.0"}), timeout=30).read(); open(f, "wb").write(d)
        return a, cv2.imread(f)
    big = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256, 3), np.uint8)
    with ThreadPoolExecutor(8) as ex:
        for (a, b), im in ex.map(get, [(a, b) for b in range(y0, y1 + 1) for a in range(x0, x1 + 1)]): big[(b - y0) * 256:(b - y0 + 1) * 256, (a - x0) * 256:(a - x0 + 1) * 256] = im
    if src == "g": big = cv2.GaussianBlur(big, (0, 0), .8)      # 0.13 m a pixel comes down to 0.3
    return cv2.remap(big, ((tx - x0) * 256 - .5).astype("f4"), ((ty - y0) * 256 - .5).astype("f4"), cv2.INTER_LINEAR)


def standing(src, r):
    """What is not land in an aerial: (shadow, crowns, how rough), r pixels a metre."""
    lab = cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab); L = lab[..., 0]; soft = cv2.GaussianBlur(L, (0, 0), 1.2 * r); rough = np.sqrt(np.maximum(cv2.GaussianBlur((L - soft) ** 2, (0, 0), 1.0 * r), 0))
    return (L < 27) | ((L < 35) & (lab[..., 2] < -4)), ((soft < 42) & (rough > 5) & (lab[..., 2] > -2)) | ((rough > 9.5) & (L < 45)), rough


def ndimage_rough(lab, r):
    """How much the brightness jumps about within a metre."""
    L = lab[..., 0]; soft = cv2.GaussianBlur(L, (0, 0), 1.2 * r); return np.sqrt(np.maximum(cv2.GaussianBlur((L - soft) ** 2, (0, 0), 1.0 * r), 0))


def canopy(lab, rough, r):
    """The tree crowns of an aerial, whole: green, darker than a lawn, and rough; not the shade beside them (bluer) or a lawn (smooth, light). Measured on
    the SCG's figs and lone trees, York Park's oaks, Gold Coast's car park, Optus's young gums (26 Dec 2026)."""
    g = lambda c: cv2.GaussianBlur(c.astype("f4"), (0, 0), .8 * r); L, A, B, R = g(lab[..., 0]), g(lab[..., 1]), g(lab[..., 2]), g(rough)
    m = (L < 46) & (A + .25 * np.minimum(B, 0) < -4.2) & (A < -4.2) & (R > 5.2) & (B > -7); m = ndimage.binary_opening(m, iterations=max(1, int(.6 * r))); w = lambda c: cv2.GaussianBlur(c.astype("f4"), (0, 0), 4 * r)
    dome = ((L < 37) & (A < -10.5) & (B > -2) & (R > 2.6)).astype("u1"); m |= cv2.morphologyEx(dome, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(4 * r) | 1,) * 2)) > 0      # smooth dark domes: Townsville's rain trees, Gold Coast's mangroves
    bush = ((w(lab[..., 0]) < 36) & (w(rough) > 4.3) & (w(lab[..., 1]) < -1.8)).astype("u1"); m |= cv2.morphologyEx(cv2.resize(bush, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(4 * r) | 1,) * 2)).repeat(4, 0).repeat(4, 1)[:m.shape[0], :m.shape[1]] > 0      # grey gum bush in its own shade: dark and rough over 16 m and more (Blacktown)
    h, _ = ndimage.label(~m); s = np.bincount(h.ravel()); return m | ((s < 15 * r * r)[h] & (h > 0))


def uvs(k, p):
    """The texture places of a glb's part, unpacked (whole-number storage, KHR_texture_transform)."""
    i = p.src["attributes"]["TEXCOORD_0"]; t = k.acc(i); c = k.j["accessors"][i]; T = t[p.T.ravel()].astype(float)
    if c.get("normalized"): T /= np.iinfo(t.dtype).max
    x = next(m for m in k.j["materials"] if m["name"] == p.mat)["pbrMetallicRoughness"]["baseColorTexture"].get("extensions", {}).get("KHR_texture_transform", {})
    return T * x.get("scale", [1, 1]) + x.get("offset", [0, 0])


def old_map(slug, half, px):
    """The land map the ground has now, over the same square: from its backdrop's ground mesh, or surrounds.webp."""
    d = os.path.join(ROOT, "assets", "grounds", slug); c = (np.arange(px) + .5) / px * 2 * half - half; X, Z = np.meshgrid(c, c); f = os.path.join(d, "surrounds.webp")
    if os.path.exists(f): im = np.array(Image.open(f).convert("RGB")); s = 2048.0; u, v = X / s + .5, Z / s + .5
    else:
        from glbkit import Kit
        for g in sorted(glob.glob(os.path.join(d, slug + "_backdrop*.glb"))):
            k = Kit(g); P = [p for p in k.prims if p.mat in ("ground", "bg_ground") or p.node.startswith("bg_near_ground")]
            if P: break
        p = max(P, key=lambda p: len(p.V)); V, T = p.V.reshape(-1, 3), uvs(k, p); A = np.c_[V[:, 0], V[:, 2], np.ones(len(V))]; s = np.hypot(V[:, 0], V[:, 2]) < 1.5 * half; M = np.linalg.lstsq(A[s], T[s], rcond=None)[0]
        print("land mesh", p.node, len(p.V), "fit error", np.median(np.abs(A[s] @ M - T[s])).round(6), "its map is %.0f m wide" % (1 / M[0, 0])); m = next(m for m in k.j["materials"] if m["name"] == p.mat); t = k.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
        i = k.j["images"][t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source"))]; b = k.raw(i["bufferView"]) if "bufferView" in i else open(os.path.join(d, i["uri"]), "rb").read()
        im = np.array(Image.open(io.BytesIO(bytes(b))).convert("RGB")); Q = np.stack([X, Z, np.ones_like(X)], -1) @ M; u, v = Q[..., 0], Q[..., 1]
    return cv2.remap(im, (u * im.shape[1] - .5).astype("f4"), (v * im.shape[0] - .5).astype("f4"), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)[..., ::-1]


lin = lambda a: np.where(a <= .04045, a / 12.92, ((np.maximum(a, 0) + .055) / 1.055) ** 2.4)
enc = lambda v: np.where(v <= .0031308, 12.92 * v, 1.055 * np.maximum(v, 1e-9) ** (1 / 2.4) - .055)


def built(slug, half, px):
    """Where something of ours stands: the ground's own model over 2.5 m, and the roofs of its backdrop."""
    from glbkit import Kit
    d = os.path.join(ROOT, "assets", "grounds", slug); r = px / 2 / half; M = np.zeros((px, px), "u1")
    for f in sorted(glob.glob(os.path.join(d, slug + ".glb")) + glob.glob(os.path.join(d, slug + "_part*.glb")) + glob.glob(os.path.join(d, "landmarks*.glb")) + glob.glob(os.path.join(d, slug + "_backdrop*.glb"))):
        for p in Kit(f).prims:
            if "backdrop" in f and "roof" not in (p.node + p.mat).lower(): continue
            V = p.V[(p.V[..., 1].max(1) > 2.5) & (np.abs(p.V.mean(1)[:, [0, 2]]).max(1) < half)]
            if len(V): cv2.fillPoly(M, list(((V[:, :, [0, 2]] + half) * r).astype("i4")), 1) if len(V) < 40000 else M.__setitem__(tuple(np.clip(((V.reshape(-1, 3)[:, [2, 0]] + half) * r).astype(int), 0, px - 1).T), 1)
    q, _ = ndimage.label(ndimage.binary_closing(M, iterations=4)); c = np.bincount(q.ravel()); c[0] = 0; hull = cv2.convexHull(np.argwhere(q == c.argmax())[:, ::-1].astype("i4")); cv2.fillPoly(M, [hull], 1)      # no tree inside the ground
    g = json.load(open(os.path.join(ROOT, "data", "ground_boundaries.json"), encoding="utf-8"))["grounds"].get(slug)
    if g:      # nor on the oval or within 10 m of its fence, where the stands leave gaps
        w = g.get("fence") or g["boundary"]; t = np.linspace(0, 2 * np.pi, 120, endpoint=False); n = (len(w) - 1) // 2; R = w[0] + sum(w[2 * i + 1] * np.cos((i + 1) * t) + w[2 * i + 2] * np.sin((i + 1) * t) for i in range(n)) + 10; e = math.radians(g["frame"][2])
        cv2.fillPoly(M, [((np.c_[g["frame"][0] + R * np.cos(t + e), g["frame"][1] + R * np.sin(t + e)] + half) * r).astype("i4")], 1)
    else:
        near = np.argwhere(M)[:, ::-1]; near = near[np.hypot(*(near - px / 2).T) < 105 * r]; cv2.fillPoly(M, [cv2.convexHull(near.astype("i4"))], 1) if len(near) > 3 else None
    return ndimage.binary_dilation(ndimage.binary_closing(M, iterations=3), iterations=int(1.5 * r))


def floor(slug, x, z):
    """The height of the land at places x, z: the backdrop's land mesh, and over it the streets and plazas (flat, not a roof, none of the ground's own above 2.5 m)."""
    from glbkit import Kit
    from scipy.interpolate import LinearNDInterpolator
    d = os.path.join(ROOT, "assets", "grounds", slug); y = np.full(len(x), np.nan); P = np.c_[x, z]; T, low = [], []
    for f in sorted(glob.glob(os.path.join(d, slug + "*.glb")) + glob.glob(os.path.join(d, "landmarks*.glb"))):
        for p in Kit(f).prims:
            if any(w in (p.node + p.mat).lower() for w in ("water", "tree", "leaf", "far_")): continue
            c = np.abs(p.V.mean(1)[:, [0, 2]]).max(1)
            if p.node.startswith("bg_near_ground") or p.mat in ("ground", "bg_ground"): v = p.V[c < (420 if (c < 420).sum() > 40 else 1e9)].reshape(-1, 3); y = np.where(np.isnan(y), LinearNDInterpolator(v[:, [0, 2]], v[:, 1])(P), y); continue
            if "roof" in (p.node + p.mat).lower(): continue
            n = np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]); i = (np.abs(n[:, 1]) > .97 * np.linalg.norm(n, axis=1)) & (c < 420) & (np.abs(n[:, 1]) > 1.0); T.append(p.V[i]); low.append(np.full(i.sum(), "backdrop" not in f))
    T, low = np.concatenate(T), np.concatenate(low); lo, hi = T[..., [0, 2]].min(1), T[..., [0, 2]].max(1); m = T[..., 1].mean(1); g = np.nan_to_num(y, nan=0.0)
    for j in range(len(P)):
        i = np.flatnonzero((lo <= P[j]).all(1) & (hi >= P[j]).all(1) & (m > g[j] - .5) & (m < g[j] + 3.5) & (~low | (m < g[j] + 2.5)))
        for t in i[np.argsort(-m[i])]:
            a, b, c = T[t][:, [0, 2]]; e = [(b - a)[0] * (P[j] - a)[1] - (b - a)[1] * (P[j] - a)[0], (c - b)[0] * (P[j] - b)[1] - (c - b)[1] * (P[j] - b)[0], (a - c)[0] * (P[j] - c)[1] - (a - c)[1] * (P[j] - c)[0]]
            if min(e) >= 0 or max(e) <= 0: y[j] = m[t]; break
    return y


def trees(slug, half, r, crown, lab, water, out, sun=None):
    """The near trees set right by the aerial: each crown as wide as the real one, those with no real crown (on a road, a roof, a path) taken out, and a tree
    put on every real crown that has none. trees.bin (x, z, height, radius, shade) or backdrop_trees.bin (x, y, z, height, radius, shade)."""
    d = os.path.join(ROOT, "assets", "grounds", slug); own = not os.path.exists(os.path.join(d, "backdrop_trees.bin")); f = "trees.bin" if own else "backdrop_trees.bin"; n = 5 if own else 6; t = np.fromfile(os.path.join(d, f), "<f4").reshape(-1, n).astype(float); zi, hi, ri = (1, 2, 3) if own else (2, 3, 4); g = os.path.join(d, f[:-4] + "_col.bin"); col = np.fromfile(g, "<f4").reshape(-1, 3) if os.path.exists(g) else None
    ours = built(slug, half, crown.shape[0]); leaf = (cv2.boxFilter(lab[..., 1], -1, (int(2 * r) | 1,) * 2) < -1.0) & (cv2.boxFilter(lab[..., 2], -1, (int(2 * r) | 1,) * 2) > .5); mask = canopy(lab, ndimage_rough(lab, r), r) & ~water & ~ours
    mask = cv2.morphologyEx(mask.astype("u1"), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(1.8 * r) | 1,) * 2)) > 0; D = ndimage.distance_transform_edt(mask) / r; near = ndimage.maximum_filter(D, int(3 * r) | 1); W = mask.shape[0]
    inn = (np.abs(t[:, 0]) < half - 2) & (np.abs(t[:, zi]) < half - 2); px = lambda v: np.clip(((v + half) * r).astype(int), 0, W - 1); real = near[px(t[:, zi]), px(t[:, 0])]; L0 = lab[..., 0]; o_ = (~mask).astype("f4"); wide = (int(14 * r) | 1,) * 2; ring = cv2.blur(L0 * o_, wide) / np.maximum(cv2.blur(o_, wide), 1e-3); stand = (ring - cv2.GaussianBlur(L0, (0, 0), .8 * r) > 7) | (D > 2.2) | (cv2.blur(o_, wide) < .35)      # a crown is darker than the ground round it; a mown stripe hardly is
    turf = cv2.blur(((lab[..., 1] < -7) & (L0 > 37)).astype("f4"), (int(44 * r) | 1,) * 2) > .93; stand &= ~turf | (D > 2.4)      # a pitch or a worn patch out on a playing field is no shrub
    keep = ~inn | ((real > .55) & (real * 1.3 + .5 > .6 * t[:, ri]) & ndimage.maximum_filter(stand, int(2 * r) | 1)[px(t[:, zi]), px(t[:, 0])]); rad = np.where(inn, np.minimum(t[:, ri], real * 1.3 + .5), t[:, ri]); k = rad / t[:, ri]
    t[:, hi] *= np.where(inn, np.maximum(k, .25) ** .8, 1); t[:, ri] = rad; went = int((~keep).sum()); t = t[keep]; col = None if col is None else col[keep]; cover = np.zeros(mask.shape, "u1")
    for q in t[(np.abs(t[:, 0]) < half) & (np.abs(t[:, zi]) < half)]: cv2.circle(cover, (int((q[0] + half) * r), int((q[zi] + half) * r)), max(1, int(q[ri] * r * 1.05)), 1, -1)
    left = mask & (cover == 0); DL = ndimage.distance_transform_edt(left) / r; peak = (DL == ndimage.maximum_filter(DL, int(2.5 * r) | 1)) & (DL > 1.0); y, x = np.nonzero(peak); o = np.argsort(-DL[y, x]); y, x = y[o], x[o]; new = []; rng = np.random.default_rng(5); taken = np.zeros(mask.shape, "u1")
    for yy, xx in zip(y, x):
        if taken[yy, xx] or not stand[yy, xx]: continue
        q = min(DL[yy, xx] * 1.25 + .3, 8.5); cv2.circle(taken, (int(xx), int(yy)), max(1, int(q * r * .9)), 1, -1); new.append((xx / r - half, yy / r - half, q))
    new = np.array(new).reshape(-1, 3); print("trees: %d taken out, %d made smaller, %d added, %d now" % (went, int((k[inn] < .95).sum()), len(new), len(t) + len(new)))
    if len(new):
        h = np.where(new[:, 2] > 2, np.minimum(2.35 * new[:, 2], 7.6 + .95 * new[:, 2]) * rng.uniform(.85, 1.15, len(new)), 1.5 * new[:, 2]); s = rng.choice(t[:, -1], len(new))
        from scipy.spatial import cKDTree
        by = cKDTree(t[:, [0, zi]]).query(new[:, :2])[1]; col = None if col is None else np.r_[col, col[by] * rng.uniform(.88, 1.12, (len(new), 1))]
        if own: add = np.c_[new[:, 0], new[:, 1], h, new[:, 2], s]
        else: fy = floor(slug, new[:, 0], new[:, 1]); print("their feet at", np.nanpercentile(fy, [0, 25, 50, 75, 100]).round(1), "unknown", int(np.isnan(fy).sum())); add = np.c_[new[:, 0], np.where(np.isnan(fy), t[by, 1], fy), new[:, 1], h, new[:, 2], s]
        t = np.r_[t, add]
    if sun is not None: by_shadow(t, half, r, lab[..., 0], sun, zi, hi, ri)
    if not own and os.path.exists(os.path.join(d, "trees.bin")):      # the ground's other list has some of them already
        o = np.fromfile(os.path.join(d, "trees.bin"), "<f4").reshape(-1, 5); from scipy.spatial import cKDTree
        dd, ii = cKDTree(o[:, :2]).query(t[:, [0, zi]]); two = dd < np.maximum(2.5, .9 * o[ii, 3]); print("in both lists, taken out", int(two.sum())); t = t[~two]; col = None if col is None else col[~two]
    os.makedirs(out, exist_ok=True); t.astype("<f4").tofile(os.path.join(out, f)); None if col is None else col.astype("<f4").tofile(os.path.join(out, f[:-4] + "_col.bin"))


def neutral(c):
    """No blue land: the sky's light on asphalt and in the shade taken off a colour (linear), its lightness kept."""
    l = cv2.cvtColor(enc(np.asarray(c, "f4")).astype("f4").reshape(1, 1, 3), cv2.COLOR_RGB2Lab); l[..., 2] = np.maximum(l[..., 2], np.where((l[..., 0] < 40) & (l[..., 1] < -3), 7.0, -1.0)); return lin(cv2.cvtColor(l, cv2.COLOR_Lab2RGB).reshape(3))


def settle(c):
    """Colours as the ground's own photos have them from the path, not from a satellite: asphalt a true mid grey (from the air the sky's glare pales it), and all
    but the greens a little less yellow, as the match's sun is warm; brick red paving less raw. c is linear, h x w x 3."""
    l = cv2.cvtColor(enc(c).astype("f4"), cv2.COLOR_RGB2Lab); L, A, B = l[..., 0], l[..., 1], l[..., 2]; up = lambda v, lo, hi: np.clip((v - lo) / (hi - lo), 0, 1)
    road = up(-np.abs(A), -6, -4) * up(-B, -8, -6) * up(L, 33, 36) * up(-L, -60, -57); dry = up(A, -6, -3) * up(L, 26, 32); red = up(A, 12, 20)
    l[..., 0] = L * (1 - .15 * road); l[..., 1] = A * (1 - road) * (1 - .15 * red); l[..., 2] = (B - 4 * dry * (1 - road)) * (1 - .22 * red) * (1 - road) - 2.5 * road
    return np.clip(lin(cv2.cvtColor(l, cv2.COLOR_Lab2RGB)), 0, 1)


def by_shadow(t, half, r, L, az, zi, hi, ri):
    """No tree taller than its shadow says: the way the shadows fall (degrees from east toward south) and a 45 degree sun. A tree whose shadow falls on its
    neighbour takes the greatest height measured within 9 m."""
    from scipy.spatial import cKDTree
    sh = cv2.GaussianBlur(L, (0, 0), 1) < 33; d = np.array([np.cos(np.radians(az)), np.sin(np.radians(az))]); near = np.flatnonzero((np.abs(t[:, 0]) < half - 12) & (np.abs(t[:, zi]) < half - 12)); P = t[near]; xz = P[:, [0, zi]]; st = np.arange(0, 22, .25)
    p = ((xz[:, None] + d * (P[:, ri, None] * .8 + st)[..., None] + half) * r).astype(int).clip(0, len(L) - 1); v = sh[p[..., 1], p[..., 0]]; D = P[:, ri] * .8
    for i, row in enumerate(v):
        far = gap = 0
        for k, b in enumerate(row):
            if b: far, gap = k, 0
            elif gap == 6: break
            else: gap += 1
        D[i] += st[far]
    h = np.maximum(D - .3 * P[:, ri], 1.1 * P[:, ri]); kd = cKDTree(xz); h2 = h.copy()
    for i in range(len(P)):
        for j in kd.query_ball_point(xz[i], 12):
            w = xz[j] - xz[i]; on = w @ d
            if j != i and on > 0 and abs(w @ [-d[1], d[0]]) < P[j, ri] * .8 and on - P[j, ri] < P[i, hi] * .9: h2[i] = max(h[kd.query_ball_point(xz[i], 9)]); break
    new = np.minimum(P[:, hi], 1.1 * h2 + .4); print("by their shadows: %d of %d trees lower, the middle one %.1f m, was %.1f" % ((P[:, hi] - new > 1).sum(), len(P), np.median(new), np.median(P[:, hi]))); t[near, hi] = new


def main():
    a = argparse.ArgumentParser(); a.add_argument("slug"); a.add_argument("lat", type=float); a.add_argument("lon", type=float); a.add_argument("out"); a.add_argument("--half", type=float, default=320); a.add_argument("--px", type=int, default=2048)
    a.add_argument("--k", type=int, default=28); a.add_argument("--shift", default="0,0"); a.add_argument("--city", action="store_true", help="trees stand in paving: no bare earth under them"); a.add_argument("--sun", type=float, default=None, help="the way shadows fall, degrees from east toward south, when they fall at about 45 degrees: near trees no taller than their shadows"); a.add_argument("--trees", default="", help="also set the near trees right, written to this folder"); a.add_argument("--wet", default="", help="json file of polygons, metres east and south: open water there whatever the maps say"); a.add_argument("--look", default=""); a.add_argument("--cache", default="D:/Temp/claude/gtiles20"); a = a.parse_args(); r = a.px / 2 / a.half      # r = pixels a metre
    sx, sz = map(float, a.shift.split(",")); p = math.radians(a.lat); src = aerial(a.lat + sz / 110950, a.lon - sx / (111412.84 * math.cos(p)), a.half, a.px, a.cache); old = old_map(a.slug, a.half, a.px); w = cv2.createHanningWindow((a.px, a.px), cv2.CV_32F)
    shade, crown, rough = standing(src, r); crown = crown | canopy(cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab), rough, r); out = shade | crown
    try:      # the other aerial, brought to this one's colours, where this one is in shadow
        e = aerial(a.lat + sz / 110950, a.lon - sx / (111412.84 * math.cos(p)), a.half, a.px, a.cache, "e"); no = (np.abs(e.astype(int) - 204).max(-1) < 3).mean()
        if no > .3: raise ValueError("no picture there at this size")
        q = cv2.phaseCorrelate(*[cv2.Laplacian(cv2.GaussianBlur(cv2.cvtColor(i, cv2.COLOR_BGR2GRAY), (0, 0), 1.5), cv2.CV_32F) for i in (src, e)], w)
        (qx, qy) = q[0] if np.hypot(*q[0]) < 8 * r else (0, 0); e = cv2.warpAffine(e, np.float32([[1, 0, -qx], [0, 1, -qy]]), (a.px, a.px), borderMode=cv2.BORDER_REPLICATE); es, ec, _ = standing(e, r); both = ndimage.binary_erosion(~out & ~es & ~ec, iterations=3)
        A = np.c_[lin(e[both] / 255.0), np.ones(both.sum())]; M = np.linalg.lstsq(A[::37], lin(src[both] / 255.0)[::37], rcond=None)[0]; e2 = enc(np.clip(np.dstack([lin(e / 255.0), np.ones(e.shape[:2])]) @ M, 0, 1)) * 255
        use = ndimage.binary_dilation(shade, iterations=int(.8 * r)) & ~es & ~ec; big = ndimage.uniform_filter(shade.astype("f4"), int(9 * r)) > .5; use &= big; src2 = src.copy(); src2[use] = e2[use].astype("u1"); out &= ~use; shade &= ~use
        print("second aerial: off by %.1f,%.1f m, fills %.1f%% of the square" % (qx / r, qy / r, use.mean() * 100))
    except Exception as x: print("no second aerial:", x); src2 = src
    o = cv2.cvtColor(old.astype("f4") / 255, cv2.COLOR_BGR2Lab); lab = cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab)
    water = ndimage.binary_closing((o[..., 1] < -5) & (o[..., 2] < 0) & (cv2.GaussianBlur(lab[..., 0], (0, 0), r) < 38) & (rough < 5), iterations=int(2 * r)); q, m = ndimage.label(water); s = np.bincount(q.ravel()); s[0] = 0; water = (s > 2500 * r * r)[q]      # both say water
    dark = ndimage.binary_opening((cv2.GaussianBlur(lab[..., 0], (0, 0), r) < 33) & (cv2.boxFilter(rough, -1, (int(4 * r) | 1,) * 2) < 2.6), iterations=int(2 * r)); q, m = ndimage.label(dark); s = np.bincount(q.ravel()); s[0] = 0; dark = (s > 5000 * r * r)[q]      # a river the old map has in another colour: smooth, dark, wide
    if dark.any(): water |= ndimage.binary_dilation(dark, iterations=int(4 * r)) & (cv2.GaussianBlur(lab[..., 0], (0, 0), .6 * r) < 36) & (rough < 6)
    if a.wet:
        wet = np.zeros(water.shape, "u1"); [cv2.fillPoly(wet, [np.round((np.array(g, float) + a.half) * r).astype(np.int32)], 1) for g in json.load(open(a.wet))]; water |= wet > 0
    out = ndimage.binary_dilation(ndimage.binary_opening(out, iterations=1), iterations=int(round(.7 * r))) & ~water
    ms = cv2.pyrMeanShiftFiltering(src2, int(1.6 * r), 11, maxLevel=1); f = cv2.cvtColor(ms.astype("f4") / 255, cv2.COLOR_BGR2Lab) * [.75, 1.6, 1.6]
    ok = ~out & ~water; S = f[ok]; rng = np.random.default_rng(3); S = S[rng.choice(len(S), min(len(S), 120000), replace=False)].astype("f4"); cv2.setRNGSeed(3); _, _, C = cv2.kmeans(S, a.k, None, (3, 60, .1), 4, cv2.KMEANS_PP_CENTERS)
    lb = np.argmin(((f[:, :, None].astype("f4") - C) ** 2).sum(-1), -1) if a.px <= 1024 else np.concatenate([np.argmin(((f[i:i + 128, :, None].astype("f4") - C) ** 2).sum(-1), -1) for i in range(0, a.px, 128)])
    n = len(C)

    def smooth(lb, known, s):      # each area's outline, smoothed: the area with the most weight near a pixel takes it
        best = np.full(lb.shape, -1.0, "f4"); res = lb.copy()
        for c in range(n): g = cv2.GaussianBlur(((lb == c) & known).astype("f4"), (0, 0), s); t = g > best; best[t] = g[t]; res[t] = c
        return res, best
    lb0 = lb; T = C / np.array([.75, 1.6, 1.6]); bx = lambda m: cv2.boxFilter((m & ~water).astype("f4"), -1, (int(9 * r) | 1,) * 2); wood = (bx(crown) > (2 if a.city else .42)) | ((bx(crown) > (2 if a.city else .15)) & (bx(crown | shade | ((lab[..., 0] < 40) & (rough > 2.5) & (lab[..., 1] < 0))) > .55)); q, m = ndimage.label(wood); z = np.bincount(q.ravel()); z[0] = 0; wood = (z > 1500 * r * r)[q]      # under a wood: bare earth and leaf litter, a colour of its own
    C = np.vstack([C, C[:1]]); n = len(C); earth = n - 1; T = np.vstack([T, [[0, 0, 0]]]); white = T[:, 0] > 80; pale = int(np.argmin(((T - [68, 2, 9]) ** 2).sum(1) + 1e4 * white)); ok &= ~wood; lb[wood] = earth; ok |= wood
    lb, best = smooth(lb, ok, .5 * r); far = best < .02; i = ndimage.distance_transform_edt(far, return_distances=False, return_indices=True); lb = lb[tuple(i)]
    for least in (3, 9, 16):      # specks (cars, bins, people, lines) go to the land beside them
        bad = np.zeros(lb.shape, bool)
        for c in range(n): q, m = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 1 << 30; bad |= s[q] < least * r * r * (9 if white[c] else 1)
        i = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True); lb = lb[tuple(i)]
    for c in np.flatnonzero(white):      # a great white roof (the stand itself): plain paving under it
        q, m = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 0; lb[(s > 1200 * r * r)[q]] = pale
    lb, _ = smooth(lb, np.ones(lb.shape, bool), .75 * r)
    big = cv2.resize(lb.astype("u1"), None, fx=2, fy=2, interpolation=cv2.INTER_NEAREST); m2 = np.zeros((a.px * 2, a.px * 2, 3), "f4"); best = np.full(big.shape, -1.0, "f4"); sl = lin(src2[..., ::-1].astype("f4") / 255); cols = []
    core = ndimage.binary_erosion(ok, iterations=2)
    for c in range(n):
        t = (lb == c) & core; cols.append(np.median(sl[t], 0) if t.sum() > 50 else np.median(sl[lb == c], 0) if (lb == c).any() else np.zeros(3)); cols[-1] = lin(cv2.cvtColor(np.float32([[[44, 4, 13]]]), cv2.COLOR_Lab2RGB).reshape(3)) if c == earth else cols[-1]; g = cv2.GaussianBlur((big == c).astype("f4"), (0, 0), 1.6); t = g > best; best[t] = g[t]; m2[t] = neutral(cols[-1])
    m = cv2.resize(m2, (a.px, a.px), interpolation=cv2.INTER_AREA)
    c = (np.arange(a.px) + .5) / r - a.half; X, Z = np.meshgrid(c, c); R = np.hypot(X, Z); ring = (R > 150) & (R < a.half) & ok; ol = lin(old[..., ::-1].astype("f4") / 255)
    gain = ol[ring].mean(0) / m[ring].mean(0); g = float(gain @ [.2126, .7152, .0722]); gain = .5 * gain + .5 * g; print("tone: ours over the aerial", gain.round(3)); m = settle(np.clip(m * gain, 0, 1))      # half its cast, all its lightness
    edge = np.minimum(a.half - np.abs(X), a.half - np.abs(Z)); al = np.clip(edge / 40, 0, 1) * (1 - cv2.GaussianBlur(water.astype("f4"), (0, 0), 1.0)); al = al * al * (3 - 2 * al)
    rgba = np.dstack([(enc(m) * 255 + .5).astype("u1"), (al * 255 + .5).astype("u1")]); Image.fromarray(rgba, "RGBA").save(a.out, "WEBP", quality=88, alpha_quality=90, method=6, exact=True); print(a.out, os.path.getsize(a.out) >> 10, "KB, areas", n)
    if a.trees: trees(a.slug, a.half, r, crown, lab, water, a.trees, a.sun)
    if a.look:
        os.makedirs(a.look, exist_ok=True); cv2.imwrite(os.path.join(a.look, a.slug + "_aerial.jpg"), src); cv2.imwrite(os.path.join(a.look, a.slug + "_old.jpg"), old); cv2.imwrite(os.path.join(a.look, a.slug + "_near.jpg"), (rgba[..., 2::-1] * al[..., None] + old * (1 - al[..., None])).astype("u1"))


if __name__ == "__main__":
    main()
