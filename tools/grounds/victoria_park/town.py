"""The streets, houses and trees of Abbotsford, Collingwood and Clifton Hill round Victoria Park, a kilometre each way: surrounds.webp (1 m a pixel: the land
between things traced from the satellite picture into flat colours of ours, the streets, railway, river and paths drawn from OpenStreetMap), trees.bin and
trees_col.bin and gums.bin, gums_col.bin (a tree on every crown the picture shows), buildings.bin and roofs.bin (footprints and heights from Overture and OpenStreetMap, each roof the
middle colour of its own).    python town.py OSM.json OVERTURE.json FARMAP.png OUTDIR [--look DIR] [--near NEAR_LAND.webp]"""
import json, math, os, sys
import cv2, numpy as np, shapely
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely import wkt
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
import near_land as N
LAT, LON, H = -37.7981, 144.9965, 1024; p_ = math.radians(LAT); MLA = 111132.92 - 559.82 * math.cos(2 * p_) + 1.175 * math.cos(4 * p_); MLO = 111412.84 * math.cos(p_) - 93.5 * math.cos(3 * p_); xz = lambda lo, la: ((np.asarray(lo) - LON) * MLO, -(np.asarray(la) - LAT) * MLA)
BLOCK = Polygon([(-88.5, -90), (-30, -87), (40, -79.2), (92, -75.6), (98, -72), (104, -58), (110, -40), (117, -22), (133, 2), (140, 14), (136, 28), (120.5, 38), (119, 50), (113, 100), (110.3, 124), (107, 127.5), (70, 125.4), (0, 116), (-60, 109.6), (-111, 103), (-107.8, 50), (-104, 20), (-99, -20), (-92, -50)])      # the ground's own block: outside.py draws it
rng = np.random.default_rng(7)


def flat(src, r, k, out, water):
    """The land between things: K flat colours of ours from the picture, its shadows, crowns and cars filled from beside them (near_land.py's way)."""
    ms = cv2.pyrMeanShiftFiltering(src, max(2, int(1.6 * r)), 11, maxLevel=1); f = (cv2.cvtColor(ms.astype("f4") / 255, cv2.COLOR_BGR2Lab) * [.75, 1.6, 1.6]).astype("f4"); ok = ~out & ~water; S = f[ok]; S = S[rng.choice(len(S), min(len(S), 120000), replace=False)]; cv2.setRNGSeed(3); C = cv2.kmeans(S, k, None, (3, 60, .1), 4, cv2.KMEANS_PP_CENTERS)[2]
    lb = np.concatenate([np.argmin(((f[i:i + 128, :, None] - C) ** 2).sum(-1), -1) for i in range(0, len(f), 128)])
    def smooth(lb, known, s):
        best = np.full(lb.shape, -1., "f4"); res = lb.copy()
        for c in range(k): g = cv2.GaussianBlur(((lb == c) & known).astype("f4"), (0, 0), s); t = g > best; best[t] = g[t]; res[t] = c
        return res, best
    lb, best = smooth(lb, ok, .8); i = ndimage.distance_transform_edt(best < .02, return_distances=False, return_indices=True); lb = lb[tuple(i)]
    for least in (4, 12):
        bad = np.zeros(lb.shape, bool)
        for c in range(k): q, m = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 1 << 30; bad |= s[q] < least * r * r
        i = ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True); lb = lb[tuple(i)]
    L = N.lin(src[..., ::-1].astype("f4") / 255); col = np.array([np.median(L[(lb == c) & ok], 0) if ((lb == c) & ok).sum() > 50 else np.median(L[lb == c], 0) if (lb == c).any() else np.zeros(3) for c in range(k)]); return col[lb], lb


def main():
    osm, ovf, farmap, out = sys.argv[1:5]; look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else None; cache = "D:/Temp/claude/gtiles18"; N.SRC["g"] = (19, N.SRC["g"][1]); src2 = N.aerial(LAT, LON, H, 4 * H, cache); src = cv2.resize(src2, (2 * H, 2 * H), interpolation=cv2.INTER_AREA); print("picture", src.shape)
    E = json.load(open(osm, encoding="utf-8")); E = E["elements"] if isinstance(E, dict) else E; ways = [(e.get("tags", {}), np.c_[xz([g["lon"] for g in e["geometry"]], [g["lat"] for g in e["geometry"]])]) for e in E if e["type"] == "way" and e.get("geometry")]; line = lambda P: LineString(P) if len(P) > 1 else None
    rel = [(e.get("tags", {}), [np.c_[xz([g["lon"] for g in m["geometry"]], [g["lat"] for g in m["geometry"]])] for m in e["members"] if m.get("geometry")]) for e in E if e["type"] == "relation"]
    M = np.zeros((2 * H, 2 * H), "u1")
    def fill(img, g, v, sh=3):
        for q in ([g] if g.geom_type == "Polygon" else getattr(g, "geoms", [])):
            if q.geom_type == "Polygon" and not q.is_empty: cv2.fillPoly(img, [((np.array(r.coords) + H) * (1 << sh)).round().astype("i4") for r in [q.exterior, *q.interiors]], v, cv2.LINE_AA, sh)
    W = [Polygon(P) for t, P in ways if (t.get("natural") == "water" or t.get("waterway") == "riverbank") and len(P) > 3] + [q for t, R in rel if t.get("natural") == "water" for q in shapely.get_parts(shapely.polygonize([LineString(r) for r in R]))]; W = unary_union([w.buffer(0) for w in W if w.area > 60]); fill(M, W, 255); water = M > 127; print("water ha", round(W.area / 1e4, 1), "on the map", water.mean().round(3))
    # what stands on the land in the picture
    lab2 = cv2.cvtColor(src2.astype("f4") / 255, cv2.COLOR_BGR2Lab); rough2 = N.ndimage_rough(lab2, 2.) if hasattr(N, "ndimage_rough") else N.standing(src2, 2.)[2]; crown2 = N.canopy(lab2, rough2 * 1.12, 2.); shade, cr, _ = N.standing(src, 1.); crown = cv2.resize(crown2.astype("f4"), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA) > .4
    # buildings
    B = []
    lev = {}
    for t, P in ways:
        if "building" in t and len(P) > 3 and ("height" in t or "building:levels" in t):
            try: lev[tuple(np.round(P.mean(0)))] = float(str(t["height"]).split()[0]) if "height" in t else float(t["building:levels"]) * 3.3 + 1.
            except ValueError: pass
    lk = cKDTree(np.array(list(lev))); lv = np.array(list(lev.values()))
    for o in json.load(open(ovf)):
        g = wkt.loads(o["wkt"]); g = max(g.geoms, key=lambda q: q.area) if g.geom_type == "MultiPolygon" else g; P = np.c_[xz(*np.array(g.exterior.coords)[:-1].T)]; q = Polygon(P).buffer(0)
        if q.geom_type != "Polygon" or q.area < 12 or np.hypot(*P.mean(0)) > H - 4: continue
        if BLOCK.buffer(1).contains(q.centroid) and not Point(90, -58.5).distance(q) < 6: continue
        q = q.simplify(.35); d, i = lk.query(P.mean(0)); h = o["height"] or (o["num_floors"] * 3.3 + 1 if o["num_floors"] else None) or (lv[i] if d < 4 else None); B.append([q, h])
    A = np.array([b[0].area for b in B]); known = np.array([b[1] is not None for b in B]); print("buildings", len(B), "height known", known.sum(), "their heights", np.percentile([b[1] for b in B if b[1]], [10, 50, 90]).round(1)); C = np.array([b[0].centroid.coords[0] for b in B]); kt = cKDTree(C[known]); hk = np.array([b[1] for b in B if b[1] is not None])
    base = src.copy(); roofs = np.zeros((2 * H, 2 * H), "u1"); [fill(roofs, b[0].buffer(.8), 255) for b in B]
    out_ = ndimage.binary_dilation(shade | cr | crown | (roofs > 100), iterations=1) & ~water; land, lb = flat(base, 1., 18, out_, water)
    # colour: as light as the far land's satellite colours where the two meet; then as the ground's own photos have them
    f = cv2.imread(farmap)[..., ::-1].astype("f4") / 255; n = len(f); c = (np.arange(2 * H) + .5) - H; X, Z = np.meshgrid(c, c); R = np.hypot(X, Z); fm = cv2.remap(f, ((X / 12000 + .5) * n).astype("f4"), ((Z / 12000 + .5) * n).astype("f4"), cv2.INTER_LINEAR)
    img = land.copy(); T = np.array; drawn = []
    def paint(g, col, a=1.):
        drawn.append((g, col, a))
        m = np.zeros((2 * H, 2 * H), "u1"); fill(m, g, 255); w = (m / 255. * a)[..., None]; img[:] = img * (1 - w) + (N.lin(T(col) / 255.) if np.ndim(col) == 1 else col) * w
    parks = unary_union([Polygon(P).buffer(0) for t, P in ways if len(P) > 3 and (t.get("leisure") in ("park", "garden", "pitch") or t.get("landuse") in ("grass", "forest", "meadow") or t.get("natural") in ("wood", "scrub"))]); g_ = lambda *k: [P for t, P in ways if t.get("highway") in k and not t.get("tunnel") and t.get("area") != "yes" and len(P) > 1]
    WID = dict(motorway=14., trunk=15., primary=13., secondary=12., tertiary=10.5, residential=7.6, unclassified=7.6, living_street=5.5, motorway_link=7., trunk_link=7., primary_link=7., secondary_link=7., tertiary_link=7., service=4.0)
    road = lambda extra, *k: unary_union([LineString(P).buffer(WID[q] / 2 + extra, cap_style=2 if q == "service" else 1) for q in (k or WID) for P in g_(q)])
    main_ = [q for q in WID if q != "service"]; paint(road(2.6, *main_).difference(parks.buffer(-1)), (150, 147, 140), .85); rail = unary_union([LineString(P).buffer(2.4) for t, P in ways if t.get("railway") == "rail" and not t.get("tunnel") and len(P) > 1]); paint(rail.buffer(1.2), (112, 100, 86), .9); paint(rail, (92, 84, 76))
    paint(unary_union([LineString(P).buffer(1.0) for P in g_("footway", "path", "cycleway", "pedestrian", "steps")]), (158, 152, 140), .85); paint(road(0, "service"), (104, 103, 101), .8); paint(road(.25, *main_), (142, 140, 134)); paint(road(0, *main_), (84, 84, 86)); [paint(unary_union([LineString(P).buffer(.1) for t, P in ways if t.get("railway") == "rail" and len(P) > 1 for s in (0,)]), (150, 142, 134), .7)]
    paint(Polygon(BLOCK).buffer(-3), (118, 116, 110)); paint(W, (62, 68, 52))
    ring = (R > 700) & (R < 1010) & ~water; gain = N.lin(fm[ring]).mean(0) / img[ring].mean(0); g = float(gain @ [.2126, .7152, .0722]); print("the far land over ours", gain.round(3), "luminance", round(g, 3)); gain = .5 * gain + .5 * g; gain = gain * min(1., .95 / 1) ; img = np.clip(img * np.clip(gain, .55, 1.2), 0, 1); img = N.settle(img.astype("f4")); o8 = (np.clip(N.enc(img), 0, 1) * 255 + .5).astype("u1")
    from PIL import Image
    Image.fromarray(o8).save(os.path.join(out, "surrounds.webp"), quality=90, method=6)
    if "--near" in sys.argv:      # the same streets, railway and paths drawn sharp on the near land (near_land.py), which has them ragged under the street trees
        f = sys.argv[sys.argv.index("--near") + 1]; q = np.asarray(Image.open(f)).copy(); n = len(q); v = N.lin(q[..., :3].astype("f4") / 255); box = shapely.box(-322, -322, 322, 322)
        for g_, c_, a_ in drawn:
            m = np.zeros((n, n), "u1"); g_ = shapely.intersection(g_, box); c_ = N.settle(np.clip(N.lin(T(c_) / 255.) * np.clip(gain, .55, 1.2), 0, 1).astype("f4")[None, None])[0, 0]
            for r_ in shapely.get_parts(g_):
                if r_.geom_type == "Polygon" and not r_.is_empty: cv2.fillPoly(m, [((np.array(k_.coords) + 320) * n / 640 * 8).round().astype("i4") for k_ in [r_.exterior, *r_.interiors]], 255, cv2.LINE_AA, 3)
            m = (m / 255. * a_)[..., None]; v = v * (1 - m) + c_ * m
        q[..., :3] = (np.clip(N.enc(v), 0, 1) * 255 + .5).astype("u1"); Image.fromarray(q).save(f.replace(".webp", "_drawn.webp"), quality=90, method=6); Image.fromarray(q[..., :3]).save(f.replace(".webp", "_drawn.jpg"), quality=88)
    # trees: one on every crown, as wide as it is
    no = np.zeros((4 * H, 4 * H), "u1")
    def fill2(g):
        for q in ([g] if g.geom_type == "Polygon" else getattr(g, "geoms", [])): cv2.fillPoly(no, [((np.array(q.exterior.coords) + H) * 2).round().astype("i4")], 1)
    [fill2(b[0].buffer(-1.0)) for b in B if b[0].area > 40]; fill2(W); leaf = (cv2.boxFilter(lab2[..., 1], -1, (5, 5)) < -1.) & (cv2.boxFilter(lab2[..., 2], -1, (5, 5)) > .5); m = crown2 & leaf & (no == 0); m = cv2.morphologyEx(m.astype("u1"), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))) > 0
    left = m.copy(); rows = []
    for turn in range(2):
        D = ndimage.distance_transform_edt(left) / 2.; pk = (D == ndimage.maximum_filter(D, 7)) & (D > (1.2 if turn == 0 else 1.4)); y, x = np.nonzero(pk); o = np.argsort(-D[y, x]); used = np.zeros(m.shape, "u1"); 
        for yy, xx in zip(y[o], x[o]):
            if used[yy, xx]: continue
            q = min(D[yy, xx] * 1.25 + .4, 8.0); cv2.circle(used, (int(xx), int(yy)), int(q * 1.8), 1, -1); rows.append((xx / 2. - H + .25, yy / 2. - H + .25, q))
        left &= used == 0
    t = np.array(rows); t = t[(np.hypot(t[:, 0], t[:, 1]) < H - 6)]
    fence = Polygon([(18.4 + 92 * np.cos(a) * np.cos(.131) - 76 * np.sin(a) * np.sin(.131), 17.4 + 92 * np.cos(a) * np.sin(.131) + 76 * np.sin(a) * np.cos(.131)) for a in np.linspace(0, 6.2832, 90)]); t = t[~shapely.contains(fence, shapely.points(t[:, :2]))]; L2 = N.lin(cv2.GaussianBlur(src2, (0, 0), 1.5)[..., ::-1].astype("f4") / 255); c = L2[np.clip(((t[:, 1] + H) * 2).astype(int), 0, 4 * H - 1), np.clip(((t[:, 0] + H) * 2).astype(int), 0, 4 * H - 1)]
    ref = np.fromfile(os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(HERE))), "assets/grounds/norwood/trees_col.bin"), "<f4").reshape(-1, 3); print("a neighbour ground's tree colours", np.percentile(ref, [10, 50, 90], 0).round(3).tolist()); rel_ = (c + .004) / np.median(c + .004, 0); lum = rel_ @ [.25, .65, .1]; rel_ = .55 * rel_ + .45 * lum[:, None]; col = np.clip(np.median(ref, 0) * np.clip(rel_, .5, 1.8) ** .75, np.percentile(ref, 2, 0) * .8, np.percentile(ref, 98, 0) * 1.1) * rng.uniform(.92, 1.08, (len(t), 1))
    h = np.where(t[:, 2] > 2, np.minimum(2.35 * t[:, 2], 7.6 + .95 * t[:, 2]) * rng.uniform(.85, 1.15, len(t)), 1.9 * t[:, 2]); s = rng.uniform(0, 1, len(t)); p = shapely.points(t[:, :2]); gum = (shapely.distance(p, W) < 110) | shapely.contains(BLOCK.buffer(16), p) | (shapely.contains(parks, p) & (t[:, 0] > 150)); row = np.c_[t[:, :2], h, t[:, 2], s].astype("<f4"); col = col.astype("<f4")      # river red gums along the Yarra and round the ground, planes and elms in the streets
    row[~gum].tofile(os.path.join(out, "trees.bin")); col[~gum].tofile(os.path.join(out, "trees_col.bin")); row[gum].tofile(os.path.join(out, "gums.bin")); col[gum].tofile(os.path.join(out, "gums_col.bin")); print("trees", len(t), "gums", int(gum.sum()), "heights", np.percentile(h, [5, 50, 95]).round(1))
    # buildings.bin: a house has a hipped roof (its height below nothing), the rest a flat one
    F, RC = [], []; L1 = N.lin(src[..., ::-1].astype("f4") / 255); hip = 0
    for (q, hh), a in zip(B, A):
        bb = q.minimum_rotated_rectangle; e = np.sort([LineString(list(bb.exterior.coords)[i:i + 2]).length for i in (0, 1)]); solid = a / max(bb.area, 1); P = np.array(q.exterior.coords)[:-1]; house = 55 < a < 330 and e[0] < 14 and solid > .74 and len(P) <= 8 and (hh is None or hh < 9.5)
        if hh is None: hh = 2.7 if a < 45 else (4.0 if a < 200 else 5.2) if house else 5.0 if a < 300 else 7.0 if a < 1200 else 8.5
        elif house: hh = max(3.2, hh - .28 * min(e[0], 11) * .8)
        P = P if q.exterior.is_ccw else P[::-1]; F += [len(P), -hh if house else hh, *P.ravel()]; hip += house; m = np.zeros((2 * H, 2 * H), "u1") if 0 else None
        x0, z0, x1, z1 = q.bounds; i0, j0 = max(int(x0 + H), 0), max(int(z0 + H), 0); i1, j1 = min(int(x1 + H) + 2, 2 * H), min(int(z1 + H) + 2, 2 * H); k = np.zeros((j1 - j0, i1 - i0), "u1"); cv2.fillPoly(k, [((P + H - [i0, j0]) * 8).round().astype("i4")], 1, cv2.LINE_8, 3); k2 = cv2.erode(k, np.ones((3, 3), "u1")); k = k2 if k2.sum() > 8 else k; v = L1[j0:j1, i0:i1][k > 0]; RC.append(np.median(v, 0) if len(v) else [.3, .3, .3])
    RC = np.array(RC); g = RC @ [.2126, .7152, .0722]; RC = np.clip(RC * .82, .02, .62); np.array(F, "<f4").tofile(os.path.join(out, "buildings.bin")); RC.astype("<f4").tofile(os.path.join(out, "roofs.bin")); print("houses with pitched roofs", hip, "of", len(B), "roofs, middle colour", np.median(RC, 0).round(3))
    if look:
        os.makedirs(look, exist_ok=True); v = o8[..., ::-1].copy()
        for q in t: cv2.circle(v, (int(q[0] + H), int(q[1] + H)), int(q[2]), (30, 60, 40), -1)
        i = 0
        for (q, _), c_ in zip(B, RC): fill(v, q, [float(z) for z in (N.enc(c_) * 255)[::-1]])
        cv2.imwrite(os.path.join(look, "town_ours.jpg"), v); cv2.imwrite(os.path.join(look, "town_real.jpg"), src); cv2.imwrite(os.path.join(look, "town_land.jpg"), o8[..., ::-1])


if __name__ == "__main__": main()
