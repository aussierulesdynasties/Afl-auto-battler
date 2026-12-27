"""The land round Marrara Oval a kilometre each way: surrounds.webp (1 m a pixel: the land between things traced from the satellite picture into flat colours of
ours, the roads, paths, ovals, courts and the running track drawn from OpenStreetMap), trees.bin and trees_col.bin (a tree on every crown the picture shows, the
bush to the south thinned), buildings.bin and roofs.bin (footprints and heights from Overture and OpenStreetMap, each roof the middle colour of its own).
    python town.py SAT1.png OSM.json OVERTURE.json FARMAP.png MODEL.glb OUTDIR [--look DIR] [--near NEAR_LAND.webp]"""
import json, math, os, sys
import cv2, numpy as np, shapely
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely import wkt
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.dirname(HERE); sys.path[:0] = [HERE, G]
import near_land as N
from glbkit import Kit
LAT, LON, H = -12.3991417, 130.8872844, 1024; p_ = math.radians(LAT); MLA = 111132.92 - 559.82 * math.cos(2 * p_) + 1.175 * math.cos(4 * p_); MLO = 111412.84 * math.cos(p_) - 93.5 * math.cos(3 * p_); xz = lambda lo, la: ((np.asarray(lo) - LON) * MLO, -(np.asarray(la) - LAT) * MLA)
rng = np.random.default_rng(7); T = np.array


def fill(img, g, v, sh=3, r=1.):
    for q in shapely.get_parts(g):
        if q.geom_type == "Polygon" and not q.is_empty: cv2.fillPoly(img, [((np.array(c.coords) + len(img) / 2 / r) * r * (1 << sh)).round().astype("i4") for c in [q.exterior, *q.interiors]], v, cv2.LINE_AA if sh else cv2.LINE_8, sh)


def flat(src, k, out):
    """The land between things: K flat colours of ours, what stands on it filled from beside it (near_land.py's way)."""
    ms = cv2.pyrMeanShiftFiltering(src, 2, 11, maxLevel=1); f = (cv2.cvtColor(ms.astype("f4") / 255, cv2.COLOR_BGR2Lab) * [.75, 1.6, 1.6]).astype("f4"); ok = ~out; S = f[ok]; S = S[rng.choice(len(S), 120000, replace=False)]; cv2.setRNGSeed(3); C = cv2.kmeans(S, k, None, (3, 60, .1), 4, cv2.KMEANS_PP_CENTERS)[2]
    lb = np.concatenate([np.argmin(((f[i:i + 128, :, None] - C) ** 2).sum(-1), -1) for i in range(0, len(f), 128)]); best = np.full(lb.shape, -1., "f4"); res = lb.copy()
    for c in range(k): g = cv2.GaussianBlur(((lb == c) & ok).astype("f4"), (0, 0), .8); t = g > best; best[t] = g[t]; res[t] = c
    lb = res[tuple(ndimage.distance_transform_edt(best < .02, return_distances=False, return_indices=True))]
    for least in (4, 12):
        bad = np.zeros(lb.shape, bool)
        for c in range(k): q, _ = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 1 << 30; bad |= s[q] < least
        lb = lb[tuple(ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True))]
    L = N.lin(src[..., ::-1].astype("f4") / 255); return np.array([np.median(L[(lb == c) & ok], 0) if ((lb == c) & ok).sum() > 50 else np.zeros(3) for c in range(k)])[lb]


def main():
    sat, osm, ovf, farmap, glb, out = sys.argv[1:7]; opt = lambda n: sys.argv[sys.argv.index(n) + 1] if n in sys.argv else None; src2 = cv2.imread(sat); src = cv2.resize(src2, (2 * H, 2 * H), interpolation=cv2.INTER_AREA)
    E = json.load(open(osm, encoding="utf-8"))["elements"]; ways = [(e.get("tags", {}), np.c_[xz([g["lon"] for g in e["geometry"]], [g["lat"] for g in e["geometry"]])]) for e in E if e["type"] == "way" and e.get("geometry")]
    poly = lambda f: [(t, Polygon(P).buffer(0)) for t, P in ways if len(P) > 3 and f(t)]; W = unary_union([q for t, q in poly(lambda t: t.get("natural") == "water" and t.get("water") != "stream") if q.area > 200]); L2 = N.lin(cv2.GaussianBlur(src2, (0, 0), 1.5)[..., ::-1].astype("f4") / 255); L1 = N.lin(src[..., ::-1].astype("f4") / 255)
    lab2 = cv2.cvtColor(src2.astype("f4") / 255, cv2.COLOR_BGR2Lab); rough2 = N.ndimage_rough(lab2, 2.); q = lambda c: cv2.GaussianBlur(c.astype("f4"), (0, 0), 1.6); L_, A_, B_, R_ = q(lab2[..., 0]), q(lab2[..., 1]), q(lab2[..., 2]), q(rough2); crown2 = ndimage.binary_opening((L_ < 44) & (A_ < -3) & (B_ > 2) & ((R_ > 3.6) | (L_ < 33)) & ~((L_ < 24) & (B_ < 4)), iterations=2) | (N.canopy(lab2, rough2 * 1.12, 2.) & (B_ > .5) & (A_ < -1)); shade, cr, _ = N.standing(src, 1.); crown = cv2.resize(crown2.astype("f4"), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA) > .4
    # what our own model already has: its roofs, on the plan
    mine = np.zeros((1200, 1200), "u1"); K = Kit(glb)
    for p in K.prims:
        n = np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]); V = p.V[(np.abs(n[:, 1]) > .5 * np.linalg.norm(n, axis=1)) & (p.V[..., 1].min(1) > 1.8)][:, :, [0, 2]]
        for t in V: cv2.fillPoly(mine, [((t + 150) * 4).round().astype("i4")], 1)
    # buildings
    B, lev = [], {}
    for t, P in ways:
        if "building" in t and len(P) > 3 and ("height" in t or "building:levels" in t):
            try: lev[tuple(np.round(P.mean(0)))] = float(str(t["height"]).split()[0]) if "height" in t else float(t["building:levels"]) * 3.3 + 1.
            except ValueError: pass
    lk = cKDTree(np.array(list(lev))); lv = np.array(list(lev.values())); gone = []
    for o in json.load(open(ovf)):
        g = wkt.loads(o["wkt"]); g = max(g.geoms, key=lambda q: q.area) if g.geom_type == "MultiPolygon" else g; P = np.c_[xz(*np.array(g.exterior.coords)[:-1].T)]; q = Polygon(P).buffer(0)
        if q.geom_type != "Polygon" or q.area < 12 or np.hypot(*P.mean(0)) > H - 4: continue
        if np.abs(P).max() < 148:
            k = np.zeros_like(mine); cv2.fillPoly(k, [((P + 150) * 4).round().astype("i4")], 1); part = mine[k > 0].mean()
            if part > .22: gone.append([round(v) for v in q.centroid.coords[0]] + [round(float(part), 2)]); continue
        if np.hypot(*P.mean(0)) < 88: gone.append([round(v) for v in q.centroid.coords[0]] + [0]); continue
        d, i = lk.query(P.mean(0)); B.append([q.simplify(.35), o["height"] or (o["num_floors"] * 3.3 + 1 if o["num_floors"] else None) or (lv[i] if d < 4 else None)])
    A = T([b[0].area for b in B]); print("buildings", len(B), "height known", sum(b[1] is not None for b in B), "ours already", gone)
    roofs = np.zeros((2 * H, 2 * H), "u1"); [fill(roofs, b[0].buffer(.8), 255) for b in B]; land = flat(src, 26, ndimage.binary_dilation(shade | cr | crown | (roofs > 100), iterations=1))
    f = cv2.imread(farmap)[..., ::-1].astype("f4") / 255; n = len(f); c = (np.arange(2 * H) + .5) - H; X, Z = np.meshgrid(c, c); R = np.hypot(X, Z); fm = cv2.remap(f, ((X / 12000 + .5) * n).astype("f4"), ((Z / 12000 + .5) * n).astype("f4"), cv2.INTER_LINEAR)
    img = land.copy(); drawn = []
    def paint(g, col, a=1.):
        if g.is_empty: return
        drawn.append((g, col, a)); m = np.zeros((2 * H, 2 * H), "u1"); fill(m, g, 255); w = (m / 255. * a)[..., None]; img[:] = img * (1 - w) + (N.lin(T(col) / 255.) if a != 2. else col) * w
    def med(q): m = np.zeros((2 * H, 2 * H), "u1"); fill(m, q, 255); v = L1[(m > 128) & ~crown & ~shade]; return N.enc(np.median(v, 0)) * 255 if len(v) > 20 else None
    # sport: every oval, pitch and court in its own colour of the picture, lines on those that have them
    for t, q in poly(lambda t: t.get("leisure") == "pitch"):
        if q.area < 150 or q.centroid.distance(Point(0, 0)) < 60 or q.bounds[2] > H or np.abs(T(q.bounds)).max() > H: continue
        c_ = med(q)
        if c_ is None or t.get("sport") in ("shooting", "cycling"): continue
        s = t.get("sport", ""); paint(q.buffer(4.2, join_style=2), (52, 62, 140)) if "hockey" in s else None; paint(q, c_, 1. if "hockey" in s else .8); hard = any(w in s for w in ("tennis", "netball", "basketball", "hockey", "soccer", "rugby")); print("  pitch", s, [round(v) for v in q.centroid.coords[0]], round(q.area), c_.round())
        if hard and q.area > 180:
            r = T(q.minimum_rotated_rectangle.exterior.coords)[:4]; r = r if math.dist(r[0], r[1]) > math.dist(r[1], r[2]) else np.roll(r, 1, 0); paint(unary_union([q.exterior.buffer(.12), LineString([(r[0] + r[1]) / 2, (r[2] + r[3]) / 2]).buffer(.12)]), (222, 224, 218), .75)
    for t, P in ways:
        if t.get("leisure") == "track" and len(P) > 8 and "running" in t.get("sport", "athletics") + "running" and P[:, 0].min() > -520 and np.abs(P).max() < 600: print("  track", P.min(0).round(), P.max(0).round(), t)
    WID = dict(motorway=14., trunk=15., primary=13., secondary=9., tertiary=8.5, residential=7.0, unclassified=7.0, living_street=5.5, motorway_link=7., trunk_link=7., primary_link=7., secondary_link=6., tertiary_link=6., service=4.4); g_ = lambda *k: [P for t, P in ways if t.get("highway") in k and not t.get("tunnel") and t.get("area") != "yes" and len(P) > 1]
    road = lambda extra, *k: unary_union([LineString(P).buffer(WID[q] / 2 + extra, cap_style=2 if q == "service" else 1) for q in k for P in g_(q)]); main_ = [q for q in WID if q != "service"]; inside = Point(0, 0).buffer(125)      # inside it outside.py lays the paths
    paint(unary_union([LineString(P).buffer(.9) for P in g_("footway", "path", "cycleway", "pedestrian", "steps")]).difference(inside), (166, 158, 146), .8); paint(road(0, "service").difference(inside), (112, 108, 106), .8); paint(road(.3, *main_), (150, 146, 138)); paint(road(0, *main_), (92, 90, 91)); paint(unary_union([LineString(P).buffer(.09) for P in g_("secondary", "tertiary")]), (196, 194, 188), .6)
    # the bays of the car parks beside the ground, off the satellite picture: lines across the rows, one each 2.7 m
    bay = [LineString([(x, z0), (x, z1)]).buffer(.07) for z0, z1, a, b in ((-139.6, -134.4, -146, -76), (-128, -122.6, -132, -72), (-120.6, -115.4, -132, -72), (-106.4, -101.4, -132, -56), (36.5, 41.5, 92, 120), (51.5, 56.5, 94, 116)) for x in np.arange(a, b, 2.7)] + [LineString([(x0, z), (x1, z)]).buffer(.07) for x0, x1, a, b in ((-143, -138, 90, 134), (-132, -122, 90, 134), (-113, -103, 90, 109), (-113, -103, 118, 134), (-97, -86, 97, 134), (97, 101.5, -33, -10), (117, 121.5, -33, -10)) for z in np.arange(a, b, 2.7)] + [LineString([(x, 90), (x, 134)]).buffer(.08) for x in (-127, -108, -91.5)]
    paint(unary_union(bay), (206, 206, 204), .8)
    if not W.is_empty: paint(W, (52, 60, 50))
    # its hue a quarter of the way to the far map's, and a little darker than a satellite's glare
    ring = (R > 700) & (R < 1010); gain = N.lin(fm[ring]).mean(0) / N.settle(img[ring].astype("f4")[None])[0].mean(0); g = float(gain @ [.2126, .7152, .0722]); print("the far land over ours", gain.round(3), "luminance", round(g, 3)); gain = np.clip(.25 * gain / g + .75, .9, 1.1) * .77; img = N.settle(np.clip(img * gain, 0, 1).astype("f4")); o8 = (np.clip(N.enc(img), 0, 1) * 255 + .5).astype("u1"); Image.fromarray(o8).save(os.path.join(out, "surrounds.webp"), quality=90, method=6)
    if opt("--near"):      # the same drawn sharp on the near land (near_land.py), which has them ragged under the trees
        f = opt("--near"); q = np.asarray(Image.open(f)).copy(); n = len(q); v = N.lin(q[..., :3].astype("f4") / 255); box = shapely.box(-322, -322, 322, 322)
        for g_, c_, a_ in drawn:
            m = np.zeros((n, n), "u1"); fill(m, shapely.intersection(g_, box), 255, r=n / 640.); c_ = N.settle(np.clip(N.lin(T(c_) / 255.) * gain, 0, 1).astype("f4")[None, None])[0, 0]; m = (m / 255. * a_)[..., None]; v = v * (1 - m) + c_ * m
        q[..., :3] = (np.clip(N.enc(v), 0, 1) * 255 + .5).astype("u1"); Image.fromarray(q).save(f.replace(".webp", "_drawn.webp"), quality=90, method=6); Image.fromarray(q[..., :3]).save(f.replace(".webp", "_drawn.jpg"), quality=88); return
    # trees: one on every crown, as wide as it is; past 350 m only the wider ones, and the bush thinned
    no = np.zeros((4 * H, 4 * H), "u1"); [fill(no, b[0].buffer(-1.0), 1, 0, 2.) for b in B if b[0].area > 40]; fill(no, W, 1, 0, 2.); i = cv2.resize(mine, (600, 600), interpolation=cv2.INTER_NEAREST); no[2 * H - 300:2 * H + 300, 2 * H - 300:2 * H + 300] |= cv2.dilate(i, np.ones((3, 3), "u1")); [fill(no, q.buffer(-7), 1, 0, 2.) for _, q in poly(lambda t: t.get("leisure") == "pitch") if q.area > 4000 and np.abs(T(q.bounds)).max() < H]; m = cv2.morphologyEx((crown2 & (no == 0)).astype("u1"), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))) > 0
    left = m.copy(); rows = []
    for turn in range(2):
        D = ndimage.distance_transform_edt(left) / 2.; pk = (D == ndimage.maximum_filter(D, 7)) & (D > (1.1 if turn == 0 else 1.4)); y, x = np.nonzero(pk); o = np.argsort(-D[y, x]); used = np.zeros(m.shape, "u1")
        for yy, xx in zip(y[o], x[o]):
            if used[yy, xx]: continue
            a, b = xx / 2. - H + .25, yy / 2. - H + .25; far = math.hypot(a, b); q = min(D[yy, xx] * 1.25 + .4, 8.5)
            if far > 350 and q < 2.2 or far > 700 and q < 2.5 or b > 330 and q < 2.9: continue
            cv2.circle(used, (int(xx), int(yy)), int(q * (1.8 if far < 350 else 2.1 if far < 600 else 2.6)), 1, -1); rows.append((a, b, q * (1 if far < 600 else 1.12)))
        left &= used == 0
    t = T(rows); t = t[np.hypot(t[:, 0], t[:, 1]) < H - 6]; t = t[np.abs(t[:, :2]).max(1) > 150]; near = T(json.load(open(os.path.join(HERE, "near_trees.json")))["trees"]); t = np.r_[near[:, :3], t]      # close in, the measured list
    c = L2[np.clip(((t[:, 1] + H) * 2).astype(int), 0, 4 * H - 1), np.clip(((t[:, 0] + H) * 2).astype(int), 0, 4 * H - 1)]; ref = np.fromfile(os.path.join(G, "../../assets/grounds/cazalys/trees_col.bin"), "<f4").reshape(-1, 3)      # the other tropical ground's greens
    rel_ = (c + .004) / np.median(c + .004, 0); lum = rel_ @ [.25, .65, .1]; rel_ = .6 * rel_ + .4 * lum[:, None]; col = np.clip(np.median(ref, 0) * 1.12 * np.clip(rel_, .5, 2.2) ** .8, np.percentile(ref, 2, 0) * .8, np.percentile(ref, 98, 0) * 1.35) * rng.uniform(.92, 1.08, (len(t), 1))
    h = np.where(t[:, 2] > 2, np.minimum(2.35 * t[:, 2], 7.6 + .95 * t[:, 2]) * rng.uniform(.85, 1.15, len(t)), 1.9 * t[:, 2]); h[:len(near)] = near[:, 3]; np.c_[t[:, :2], h, t[:, 2], rng.uniform(0, 1, len(t))].astype("<f4").tofile(os.path.join(out, "trees.bin")); col.astype("<f4").tofile(os.path.join(out, "trees_col.bin")); far = np.hypot(t[:, 0], t[:, 1]); print("trees", len(t), "within 350 m", (far < 350).sum(), "350-700", ((far > 350) & (far < 700)).sum(), "heights", np.percentile(h, [5, 50, 95]).round(1), "colours", np.percentile(col, [10, 50, 90], 0).round(3).tolist())
    F, RC, hip = [], [], 0
    for (q, hh), a in zip(B, A):
        if any(q.contains(Point(p)) for p in ((88, 87), (-15.5, 129), (61, 105))): continue      # the golf club, its small hall and the low shed behind the goals: open and dark under their roofs, built in field.py
        bb = q.minimum_rotated_rectangle; e = np.sort([LineString(list(bb.exterior.coords)[i:i + 2]).length for i in (0, 1)]); solid = a / max(bb.area, 1); P = T(q.exterior.coords)[:-1]; house = 55 < a < 420 and e[0] < 15 and solid > .72 and len(P) <= 9 and (hh is None or hh < 9.5)
        if hh is None: hh = 2.7 if a < 45 else (3.6 if a < 200 else 4.4) if house else 5.0 if a < 300 else 7.0 if a < 1200 else 9.0
        elif house: hh = max(3.0, hh - .28 * min(e[0], 11) * .8)
        P = P if q.exterior.is_ccw else P[::-1]; F += [len(P), -hh if house else hh, *P.ravel()]; hip += house; x0, z0, x1, z1 = q.bounds; i0, j0 = max(int(x0 + H), 0), max(int(z0 + H), 0); i1, j1 = min(int(x1 + H) + 2, 2 * H), min(int(z1 + H) + 2, 2 * H); k = np.zeros((j1 - j0, i1 - i0), "u1"); cv2.fillPoly(k, [((P + H - [i0, j0]) * 8).round().astype("i4")], 1, cv2.LINE_8, 3); k2 = cv2.erode(k, np.ones((3, 3), "u1")); k = k2 if k2.sum() > 8 else k; v = L1[j0:j1, i0:i1][k > 0]; RC.append(np.median(v, 0) if len(v) else [.3, .3, .3])
    RC = np.clip(T(RC) * .82, .02, .62); T(F, "<f4").tofile(os.path.join(out, "buildings.bin")); RC.astype("<f4").tofile(os.path.join(out, "roofs.bin")); print("houses with pitched roofs", hip, "of", len(B), "roofs, middle colour", np.median(RC, 0).round(3))
    if opt("--look"):
        v = o8[..., ::-1].copy()
        for q, c_ in zip(t, col): cv2.circle(v, (int(q[0] + H), int(q[1] + H)), int(q[2]), [float(z) for z in (N.enc(c_) * 255)[::-1]], -1)
        for (q, _), c_ in zip(B, RC): fill(v, q, [float(z) for z in (N.enc(c_) * 255)[::-1]])
        cv2.imwrite(os.path.join(opt("--look"), "town_ours.jpg"), v)


if __name__ == "__main__": main()
