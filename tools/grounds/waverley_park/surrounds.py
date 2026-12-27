"""Waverley Park's surroundings as they stood in the 1990s, not today's housing estate: the grass car park with its ring road, spokes and rows, the dark pine rows,
the lake, the factory to the west. Everything inside the old boundary comes from two old aerials (site.json: traced in metres through both cameras, see README of the
trace in its keys); past the boundary, the suburb from today's map, whose streets were already there. Outputs, all beside waverley_park.glb: terrain.bin (the survey's
heights, met with the bowl's own ring at 8.4 m), surrounds.webp (1 m a pixel), near_land.webp (640 m sharp), trees.bin, trees_col.bin, gums.bin, gums_col.bin,
buildings.bin, roofs.bin, waverley_park_land.glb (parked cars, marquee, sheds, spurs over the ring), inner.json (where the match's land starts, a value a degree).
    python surrounds.py SAT1.png OSM.json OVERTURE.json OUTDIR [--far FARMAP.png] [--look DIR]"""
import io, json, math, os, struct, sys
import cv2, numpy as np, shapely
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely import wkt
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.dirname(HERE) if os.path.basename(os.path.dirname(HERE)) == "grounds" else "D:/Temp/claude/wt_two/tools/grounds"; sys.path[:0] = [HERE, G, os.path.join(G, "terrain")]
import near_land as N, terrain
from glbkit import Kit
LAT, LON, H = -37.9256, 145.1887, 1024; p_ = math.radians(LAT); MLA = 111132.92 - 559.82 * math.cos(2 * p_) + 1.175 * math.cos(4 * p_); MLO = 111412.84 * math.cos(p_) - 93.5 * math.cos(3 * p_); xz = lambda lo, la: ((np.asarray(lo) - LON) * MLO, -(np.asarray(la) - LAT) * MLA)
rng = np.random.default_rng(7); T = np.array; S = json.load(open(os.path.join(HERE, "site.json"))); A = {k: T(v, float) for k, v in S.items()}; CX, CZ = -1.08, 5.64      # the match reads the heights from the field's own middle (GroundModels.FIT)
RING, EDGE_Y = A["ring"][:, :2], A["ring"][:, 2]; RP = Polygon(RING); RT = cKDTree(RING); uu = unary_union; line = lambda P, w, cap="flat": LineString(P).buffer(w / 2, cap_style=cap, join_style="round"); up = lambda v, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))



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


# ------------------------------------------------------------------------------------------------ the site as it was
SITE = uu([Polygon(A["estate"]), Polygon(A["corner"])]).buffer(3).buffer(-3); YARD = Polygon([(-383, -262), (-296, -262), (-304, -160), (-312, -60), (-308, 36), (-383, 36)]).difference(SITE); OLD = uu([SITE, YARD]).buffer(.5)
ROAD_IN = np.r_[A["ring_mem"], A["ring_N"][1:3], T([(31, -171), (52, -168), (74, -163.5), (92, -157), (104, -148.5), (118, -137), (133, -122.5), (146, -104)]), A["ring_NE"][10:], A["ring_S"][:], A["ring_W"][1:], A["ring_W1"][4:]]      # the ring road's middle, once round
RR = Polygon(ROAD_IN).buffer(0); RING_ROAD = RR.exterior.buffer(4.8)
WG = [(-317, -4), (-287.8, 4), (-277.4, 6.5), (-229.5, 15.4), (-181.7, 23.7)]      # the west gate's road (1996)
APW = Polygon([(-150, -20), (-156.5, -15.8), (-150, 3), (-144.5, 22), (-151.1, 28.3), (-164.5, 27.9), (-176, 23), (-177, 39), (-166.8, 37.6), (-155.2, 36.5), (-147.6, 44.9), (-147.8, 60), (-150.4, 74.9), (-161.2, 92.8), (-181, 98), (-181, 108), (-161.1, 104.5), (-136.8, 86.3), (-128.3, 89.1), (-120, 80), (-127, 60), (-134, 40), (-136, 20), (-135, 0), (-139, -14)]).buffer(1.5).buffer(-3).buffer(1.5)      # the asphalt between the two grass wedges and the stand (1996)
ROADS = {"asph": [RING_ROAD, line(WG, 9), line(A["bound1"], 9), line(A["bound2"], 7), line(np.r_[[(-300, -214.5)], A["nw_rad"]], 9), line(A["nw_rad2"], 8), line(np.r_[A["nw_rad"][-1:], A["nw_rad2"][::-1][:1]], 8), line(np.r_[[(-301, -217)], A["ncross"]], 9), line(np.r_[A["ngate_L"], [(-72, -152)]], 13), Polygon(np.r_[A["ngate_big"][:2], [(-34, -178), (-29, -160), (-52, -152)], A["ngate_big"][4:]]), line(A["nexit1"], 13), line(A["nexit2"], 9),
                  line(np.r_[[(77, -163)], A["nne"], [(86, -306)]], 8), line(A["erad"], 9), line(A["erad_in"], 6), line(np.r_[[(172, 21)], A["se_rad"]], 7.5), line(A["outer_SE"], 7.5), line(np.r_[A["outer_SE"][:1], [(214, 135), (186, 172)], A["erad"][-1:], [(138, 214)], A["outer_E"][::-1], A["outer_S"]], 7.5), line(np.r_[A["srad"]], 8), line(A["srad_e"], 6),
                  APW, line(A["service"], 7), Polygon(A["apronN"])],
         "dirt": [line(A["dirt_S"], 3.4), line(A["path_S"], 2.6), Polygon(A["bankdirt"])]}
seg = lambda a, b: np.arange(a, b, 2)
MEMB = Polygon(RING).exterior      # behind the members' stand the apron runs from the ring's edge to the road
GARDEN = Polygon([(-96, -82), (-111, -64), (-125, -40), (-150, -10), (-182, -16.4), (-172.8, -34.2), (-167.9, -49.6), (-156.2, -69), (-141.1, -77), (-123.5, -88.4), (-107.7, -103.1), (-100.3, -106.4), (-85.3, -119.5), (-69, -128.9), (-48.2, -131.8), (-42, -119), (-62, -109.5), (-80, -97)])      # its ground: grass between the stand and the road
MEMB_AP = RR.buffer(-3).difference(RP.buffer(-.5)).intersection(Polygon([(-20, -140), (-20, -230), (-230, -230), (-230, -20), (-150, -20)])).difference(GARDEN)
ROADS["asph"].append(MEMB_AP); ASPH = uu(ROADS["asph"]); DIRT = uu(ROADS["dirt"])
LAKE = Polygon(np.r_[A["lake"], [(-92, 424), (-97, 446), (-88, 466), (-62, 476), (-30, 470), (-6, 450), (0, 420)]]).buffer(4).buffer(-4)      # north of z 406 as the aerial has it; its far shore no photo shows
LAWN = Polygon([(-183, 92), (-140, 78), (-126, 108), (-118, 150), (-160, 160), (-196, 164)])      # the open lawn with the marquee
D_ = shapely.distance; ringd = lambda q: D_(RR.exterior, q) * np.where(shapely.contains(RR, q), -1, 1); FIRST, PITCH = 13.2, 15.5      # the rows: two cars deep, this far from the road's middle and from each other
W_, G_ = [], []      # trees, dark conifers and eucalypts: x, z, radius, height
def row(L, P, n, r, h, j=.6): P = LineString(P); [L.append((*(T(P.interpolate((i + .5) / n, normalized=True).coords[0]) + rng.normal(0, j, 2)), r * rng.uniform(.88, 1.12), h * rng.uniform(.9, 1.1))) for i in range(n)]
W_ += [(-260, -66, 6, 18), (-263, -52, 6.5, 19), (-266, -38, 6, 18.5), (-259, -30, 7, 19), (-262, -20, 6, 17), (-271, 13, 7.6, 19), (-244, -176, 6.5, 18), (-241, -164, 6.5, 19), (-247, -150, 6.5, 19), (-243, -138, 6, 18), (-249, -126, 6.5, 19), (-256, -116, 6, 17), (-250, -108, 6.5, 19), (-257, -100, 6.5, 18), (-251, -92, 6, 18)]      # still standing today
row(W_, [(-268, -74), (-270, -12)], 10, 5.4, 17.5); W_ += [(-263, -79.5, 5.6, 17.5)]; row(W_, [(-255, -186), (-262, -84)], 16, 5.4, 17.5); row(W_, [(25, -187), (31.5, -303)], 18, 5.4, 18); row(W_, A["pinesNW"], 9, 5.4, 18); row(W_, A["pinesNW2"], 8, 5.2, 17); W_ += [(-181, -255, 5.5, 18), (-181, -247, 5, 16), (42, -328, 5, 17), (61, -326, 5.4, 18)]
row(W_, A["ngate_hedge"], 44, 1.15, 2.1, .1)
for k, n in (("shrubs1", 14), ("shrubs2", 9), ("shrubs3", 18)): row(W_, A[k] if k != "shrubs3" else [(94, -163.7), (124, -146), (149, -119.5)], n, .75, 1.7, .15)
row(G_, A["fence_trees"], 25, 4.2, 12, 1.6); G_ += [(x, z, 4.4, 13) for x, z in np.r_[A["gums"], A["gumsS"]]] + [(88, -262, 4, 12), (92, -229, 3.6, 11), (101, -300, 4, 12), (-104, -322, 4, 11), (-68, -336, 4.4, 12), (-106, -338, 4, 11), (-84, -352, 4, 11)]
GA = [(-92.5, -101.5, 6.2, 15.5), (-83, -108, 5.4, 13), (-52, -123, 6.4, 16.5), (-66, -124, 6.2, 15), (-37, -140, 1.8, 3), (-160, -28, 6, 14), (-152.5, -51, 7, 15.5), (-156, -39.5, 6.2, 15), (-128, -72, 6.4, 15), (-140.5, -73, 6, 13.5)]      # the big dark trees close behind the members' stand (the match-day aerial)
G_ += [(-146, -60, 3.6, 11.5), (-164, -20, 3.6, 12)]      # and the thin gums along it
CLUB = [(-112.7, -78.4), (-121.5, -86.4), (-105.7, -101.1), (-98.1, -88)]      # the flat-roofed rooms with the blue edge
YARDN = [([(6, -128), (5, -121), (-15.5, -116.5), (-16.5, -123.5)], 3.2), ([(-9.5, -124), (-16.5, -123.5), (-19, -138.7), (-10.5, -141)], 3.2), ([(-17.8, -139.4), (-36, -134.7), (-36.6, -141.5), (-20, -145.8)], 3.8)]      # the low sheds round the yard at the stand's north end
GRAVEL = Polygon([(9, -119.5), (32, -117), (44, -143), (14, -147), (-10, -147.5), (-10.5, -141), (-9.5, -124), (6, -128)])      # the bare yard north of the sheds, cars parked on it
FORE = Polygon([(-29.1, -120), (-36, -121), (-42, -119), (-39.5, -133), (-21.9, -138), (-19, -120)])      # its concrete


# ------------------------------------------------------------------------------------------------ the land
def heights(out):
    """terrain.bin about the field's middle, the survey's land smoothed where the estate has since been cut into it and led up to the bowl's own ring."""
    terrain.export_godot("waverley_park", out); f = os.path.join(out, "terrain.bin"); b = open(f, "rb").read(); h = struct.unpack("<8f", b[:32]); n, m = int(h[2]), int(h[5]); raw = np.load(os.path.join(G, "terrain", "grids", "waverley_park.npz"))["h_cm"] / 100.; R = (len(raw) - 1) * 5 / 2; C = np.frombuffer(b, "<i2", m * m, 32 + 2 * n * n).reshape(m, m) / 100.
    ax = (np.arange(len(raw)) * 5 - R); X, Z = np.meshgrid(ax, -ax); ins = shapely.contains_xy(OLD.buffer(15), X.ravel(), Z.ravel()).reshape(X.shape).astype(float); w = ndimage.gaussian_filter(ins, 3); raw = raw * (1 - w) + ndimage.gaussian_filter(raw, 4) * w
    ax = np.arange(n) * h[1] - h[0]; E, Nn = np.meshgrid(ax, ax); x, z = E + CX, -Nn + CZ; y = ndimage.map_coordinates(raw, [(-z + R) / 5, (x + R) / 5], order=1, mode="nearest"); d, i = RT.query(np.c_[x.ravel(), z.ravel()]); d = np.where(shapely.contains_xy(RP, x.ravel(), z.ravel()), 0, d).reshape(x.shape); t = up(d, 0, 75); F = EDGE_Y[i].reshape(x.shape) * (1 - t) + y * t
    md = D_(Polygon(A["marquee"]), shapely.points(x.ravel(), z.ravel())).reshape(x.shape); t = up(md, 5, 22); F = F * t + (1 - t) * F[md < 2].mean()      # the marquee's lawn is level (match-day aerial), the bank falls round it
    ax = np.arange(m) * h[4] - h[3]; E, Nn = np.meshgrid(ax, ax); C = ndimage.map_coordinates(C, [(Nn - CZ + h[3]) / h[4], (E + CX + h[3]) / h[4]], order=1, mode="nearest"); q = int((h[3] - h[0]) / h[4]); k = int(h[4] / h[1]); C[q:q + (n - 1) // k + 1, q:q + (n - 1) // k + 1] = F[::k, ::k]
    open(f, "wb").write(b[:32] + np.round(F * 100).astype("<i2").tobytes() + np.round(C * 100).astype("<i2").tobytes()); at = lambda x, z: ndimage.map_coordinates(F, [(-(np.asarray(z, float) - CZ) + h[0]) / h[1], (np.asarray(x, float) - CX + h[0]) / h[1]], order=1, mode="nearest"); return at
def inner():
    o = []
    for a in np.arange(360) * np.pi / 180: s = LineString([(0, 0), (260 * np.cos(a), 260 * np.sin(a))]).intersection(RP.exterior); o.append(round(max(np.hypot(q.x, q.y) for q in getattr(s, "geoms", [s])), 1))
    return o


# ------------------------------------------------------------------------------------------------ the parked cars and what stands on the land
CARS = [(202, 202, 200), (202, 202, 200), (190, 192, 192), (38, 48, 84), (44, 56, 104), (70, 84, 118), (168, 34, 34), (150, 150, 152), (112, 116, 120), (38, 40, 44), (196, 176, 130), (112, 30, 40), (24, 28, 34), (16, 17, 19)]      # the last two: windows, tyres
SITEC = dict(asph=(104, 98, 100), dirt=(84, 66, 58), green=(52, 70, 34), pale=(150, 140, 122), white=(214, 212, 208), slab=(140, 132, 126), roof=(150, 150, 152), wall=(126, 118, 108), trim=(44, 112, 68), dark=(40, 42, 44), lawn=(80, 92, 48), blue=(52, 76, 128), gravel=(124, 108, 98))
def rows():
    """Every parked car: x, z, heading. Double rows along the ring road, outside it and in, as the match-day aerial has them; the near rings only."""
    o = []; free = SITE.difference(uu([ASPH.buffer(1.2), DIRT.buffer(1), LAWN.buffer(1), GARDEN.buffer(1.5), LAKE.buffer(4), *[Point(x, z).buffer(2.2) for x, z, r, h in W_ + G_ if r > 1], *[Point(x, z).buffer(2.9) for x, z, r, h in W_ if r <= 1.2], RP.buffer(2.6), Polygon(A["marquee"]).buffer(3), Polygon([(-55, 270), (0, 280), (20, 420), (-140, 420), (-140, 312)])]))
    full = lambda x, z, k: (.93 if k < 2 else .86 if k < 3 else .7) * (1 if z > -40 or x < -150 else .82)
    for k in (-3, -2, -1, 0, 1, 2, 3):
        c = FIRST + PITCH * k if k >= 0 else -(FIRST + PITCH * (-k - 1)); g = RR.buffer(c, join_style="round")
        for L in [q.exterior for q in getattr(g, "geoms", [g])]:
            n = int(L.length / 2.68); s = (np.arange(n) + .5) * L.length / n; P = shapely.get_coordinates(shapely.line_interpolate_point(L, s)); Q = shapely.get_coordinates(shapely.line_interpolate_point(L, (s + .5) % L.length)); t = Q - P; t /= np.linalg.norm(t, axis=1)[:, None]; v = np.c_[-t[:, 1], t[:, 0]]; gap = rng.random(n) < .012
            gap = ndimage.binary_dilation(gap, iterations=2)
            for i in range(n):
                if gap[i]: continue
                for sd in (-1, 1):
                    q = P[i] + v[i] * sd * (2.45 + rng.normal(0, .14)) + t[i] * rng.normal(0, .1)
                    if rng.random() < full(*q, abs(k)): o.append((*q, math.atan2(v[i, 1], v[i, 0]) + rng.normal(0, .03) + (math.pi if sd > 0 else 0)))
    for (x0, z0, x1, z1) in ((-4, -145.5, 13, -142.5), (1, -132.5, 27, -127), (16, -141, 58, -133.5), (14, -158, 60, -151)):      # on the asphalt north of the stand
        n = int(math.dist((x0, z0), (x1, z1)) / 2.6); a = math.atan2(z1 - z0, x1 - x0) + math.pi / 2; o += [(x0 + (x1 - x0) * i / n + math.cos(a) * sd * 2.4, z0 + (z1 - z0) * i / n + math.sin(a) * sd * 2.4, a + (math.pi if sd > 0 else 0)) for i in range(n) for sd in (-1, 1) if rng.random() < .9]
    BY = []      # the two single rows on the ring itself, north-east of the stand (match-day aerial)
    for L in ([(101, -97), (86.4, -107.9), (69.9, -117), (54.5, -120.6)], [(107.9, -104), (97.2, -115.7), (85.1, -123.6), (71.5, -128.6), (53.5, -134.9)]):
        L = LineString(L); n = int(L.length / 2.95)
        for i in range(n):
            if rng.random() < .9: p, q = (T(L.interpolate((i + .5) / n + e, normalized=True).coords[0]) for e in (0, .01)); a = math.atan2(*(q - p)[::-1]) + math.pi / 2; BY.append((*p, a + rng.normal(0, .04) + math.pi * (rng.random() < .3)))
    o = T(o); k = shapely.contains_xy(free.buffer(-.6), o[:-1, 0], o[:-1, 1]) if False else shapely.contains_xy(free, o[:, 0], o[:, 1]); a = shapely.contains_xy(Polygon([(12, -164), (62, -158), (62, -124), (12, -132)]), o[:, 0], o[:, 1]) & (np.arange(len(o)) > len(o) - 90); o = np.r_[o[k | a], T(BY)]; i = cKDTree(o[:, :2]).query_pairs(2.1, output_type="ndarray"); keep = np.ones(len(o), bool); keep[i[:, 1]] = False; return o[keep]
def cars(P, at):
    """Each a body, a cabin with its windows and a dark strip for the wheels, standing on the slope it is parked on."""
    q = lambda w, y, a, b: T([[a, y, -w], [b, y, -w], [b, y, w], [a, y, w]]); V, U = [], []
    for x, z, a in P:
        L = rng.uniform(2.05, 2.35); wag = rng.random() < .3; c = rng.choice(12, p=[.17, .17, .12, .1, .08, .06, .11, .06, .03, .04, .03, .03]); lo, mi, hi, ba, ty = q(.86, .32, -L, L), q(.86, .86, -L, L), q(.67, 1.36, -L * (.86 if wag else .5), L * .22), q(.83, .86, -L * (.97 if wag else .72), L * .5), q(.83, .02, -L * .86, L * .86); F, K = [], []
        for A_, B_, k in ((lo, mi, c), (ty, ty + [0, .34, 0], 13), (ba, hi, 12)):
            for i in range(4): j = (i + 1) % 4; F += [[A_[i], B_[j], A_[j]], [A_[i], B_[i], B_[j]]]; K += [k] * 2
        for w in (mi, hi): F += [[w[0], w[2], w[1]], [w[0], w[3], w[2]]]; K += [c] * 2
        F = T(F); ca, sa = math.cos(a), math.sin(a); X = F[..., 0] * ca - F[..., 2] * sa; Zz = F[..., 0] * sa + F[..., 2] * ca; e = 1.6; gx, gz = (at([x + e, x], [z, z + e]) - at([x - e, x], [z, z - e])) / 2 / e; V.append(np.stack([X + x, F[..., 1] + float(at([x], [z])[0]) - .02 + gx * X + gz * Zz, Zz + z], -1)); U += K
    return np.concatenate(V), T(U)


def png(a): f = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
def empty(path):
    s = b'{"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[]}],"nodes":[],"meshes":[],"materials":[],"accessors":[],"bufferViews":[],"buffers":[{"byteLength":4}]}'; s += b" " * (-len(s) % 4); open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 32 + len(s)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", 4, 0x004E4942) + b"\0" * 4); return path
class Site:
    """The land's own small model: one palette paint for everything standing on it, one for the cars."""
    def __init__(self, tmp, at):
        self.k = Kit(empty(tmp)); os.remove(tmp); self.at = at; self.names = list(SITEC); one = lambda C: png(np.repeat(np.repeat(T(C, "f4")[None], 8, 0), 8, 1)); self.k.paint("wv_site", (255, 255, 255), .95, tex=one(list(SITEC.values()))); self.k.paint("wv_cars", (255, 255, 255), .85, tex=one(CARS))
    def put(self, V, c, mat="wv_site", node="site", n=None):
        V = T(V, float).reshape(-1, 3, 3); u = np.full(len(V), self.names.index(c)) if isinstance(c, str) else c; self.k.add(mat, V, np.repeat(np.stack([(u + .5) / (n or len(self.names)), np.full(len(u), .5)], 1)[:, None], 3, 1), node=node)
    def tri(self, g, y, c, up_=True):
        for q in shapely.get_parts(g):
            if q.geom_type != "Polygon" or q.area < .2: continue
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(q)): P = T(t.exterior.coords)[:3]; V = np.c_[P[:, 0], y(P), P[:, 1]]; V = V if (np.cross(V[1] - V[0], V[2] - V[0])[1] > 0) == up_ else V[::-1]; self.put(V[None], c)
    def drape(self, g, c, over=.03):
        g = g.intersection(RP.buffer(.3)); cells = [shapely.box(x, z, x + 6, z + 6) for x in range(-180, 180, 6) for z in range(-180, 186, 6)]; [self.tri(q, lambda P: self.at(P[:, 0], P[:, 1]) + over, c) for q in shapely.intersection(g, T(cells)) if not q.is_empty]
    def prism(self, P, h, wall, roof, y0=None, apex=None):
        q = Polygon(P); P = T(q.exterior.coords)[:-1]; P = P if q.exterior.is_ccw else P[::-1]; g = self.at(P[:, 0], P[:, 1]); y0 = float(g.min()) - .3 if y0 is None else y0; top = float(g.mean()) + h if apex is None or True else 0
        for a, b in zip(P, np.roll(P, -1, 0)): V = T([[[a[0], y0, a[1]], [b[0], top, b[1]], [b[0], y0, b[1]]], [[a[0], y0, a[1]], [a[0], top, a[1]], [b[0], top, b[1]]]]); self.put(V, wall)
        if apex is None: self.tri(q, lambda C: np.full(len(C), top), roof)
        else:
            m = T(q.centroid.coords[0]); [self.put(T([[[m[0], top + apex, m[1]], [b[0], top, b[1]], [a[0], top, a[1]]]]), roof) for a, b in zip(P, np.roll(P, -1, 0))]
    def outward(self):
        """Walls and roofs looking out (the kit's paints are two-sided; the game's are not everywhere)."""


def even(s):
    """The satellite picture is two flights, the western one bluer: each quarter-kilometre brought to the other's yellow, greener places left as they are."""
    l = cv2.cvtColor(s.astype("f4") / 255, cv2.COLOR_BGR2Lab); k = len(s) // 16; m = T([[np.median(l[j:j + k, i:i + k, 2][::4, ::4]) for i in range(0, len(s), k)] for j in range(0, len(s), k)], "f4"); m = np.clip(7.0 - ndimage.median_filter(m, 3), 0, 8); l[..., 2] += cv2.resize(m, (len(s),) * 2, interpolation=cv2.INTER_LINEAR); return (np.clip(cv2.cvtColor(l, cv2.COLOR_Lab2BGR), 0, 1) * 255 + .5).astype("u1")


def main():
    sat, osm, ovf, out = sys.argv[1:5]; opt = lambda n: sys.argv[sys.argv.index(n) + 1] if n in sys.argv else None; src2 = even(cv2.imread(sat)); src = cv2.resize(src2, (2 * H, 2 * H), interpolation=cv2.INTER_AREA); at = heights(out); json.dump(inner(), open(os.path.join(out, "inner.json"), "w"))
    E = json.load(open(osm, encoding="utf-8"))["elements"]; ways = [(e.get("tags", {}), np.c_[xz([g["lon"] for g in e["geometry"]], [g["lat"] for g in e["geometry"]])]) for e in E if e["type"] == "way" and e.get("geometry")]
    poly = lambda f: [(t, Polygon(P).buffer(0)) for t, P in ways if len(P) > 3 and f(t)]; W = uu([q for t, q in poly(lambda t: t.get("natural") == "water") if q.area > 200]).difference(OLD); L2 = N.lin(cv2.GaussianBlur(src2, (0, 0), 1.5)[..., ::-1].astype("f4") / 255); L1 = N.lin(src[..., ::-1].astype("f4") / 255)
    lab2 = cv2.cvtColor(src2.astype("f4") / 255, cv2.COLOR_BGR2Lab); rough2 = N.ndimage_rough(lab2, 2.); q = lambda c: cv2.GaussianBlur(c.astype("f4"), (0, 0), 1.6); L_, A_, B_, R_ = q(lab2[..., 0]), q(lab2[..., 1]), q(lab2[..., 2]), q(rough2)
    crown2 = ndimage.binary_opening((L_ < 44) & (A_ < -3) & (B_ > 2) & ((R_ > 3.6) | (L_ < 33)) & ~((L_ < 24) & (B_ < 4)), iterations=2) | (N.canopy(lab2, rough2 * 1.12, 2.) & (B_ > .5) & (A_ < -1)); shade, cr, _ = N.standing(src, 1.); crown = cv2.resize(crown2.astype("f4"), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA) > .4
    old1 = np.zeros((2 * H, 2 * H), "u1"); fill(old1, OLD, 255); old = old1 > 127
    # buildings: today's outside the old boundary, the factory as short as it was, and the few the aerials show
    B = []; gone = 0; FACT = []
    for o in json.load(open(ovf)):
        g = wkt.loads(o["wkt"]); g = max(g.geoms, key=lambda q: q.area) if g.geom_type == "MultiPolygon" else g; P = np.c_[xz(*np.array(g.exterior.coords)[:-1].T)]; q = Polygon(P).buffer(0)
        if q.geom_type != "Polygon" or q.area < 12 or np.hypot(*P.mean(0)) > H - 4: continue
        if q.area > 40000: q = q.intersection(shapely.box(-2000, -2000, -384, 2000)); q = max(shapely.get_parts(q), key=lambda v: v.area); q = q.simplify(.35); FACT.append(q); B.append([q, 8.0, (110, 110, 112)]); continue
        if q.intersection(OLD).area > .25 * q.area: gone += 1; continue
        B.append([q.simplify(.35), o["height"] or (o["num_floors"] * 3.3 + 1 if o["num_floors"] else None), None])
    B += [[Polygon(A["house"]).buffer(-1.5, join_style=2), 3.2, (150, 88, 66)], [Polygon(A["shedsW"]).buffer(-2, join_style=2), 4.0, (168, 166, 162)]]; Ar = T([b[0].area for b in B]); print("buildings", len(B), "height known", sum(b[1] is not None for b in B), "of the estate, left out", gone)
    roofs = np.zeros((2 * H, 2 * H), "u1"); [fill(roofs, b[0].buffer(.8), 255) for b in B]; land = flat(src, 26, ndimage.binary_dilation(shade | cr | crown | (roofs > 100) | old, iterations=1))
    img = land.copy(); drawn = []
    def lay(im, r, g, col, a):
        n = len(im); m = np.zeros((n, n), "u1"); fill(m, g, 255, r=r); w = (m / 255. * a)[..., None]; im[:] = im * (1 - w) + N.lin(T(col, "f4") / 255.) * w
    paint = lambda g, col, a=1.: None if g.is_empty else lay(img, 1., g, col, a)
    WID = dict(motorway=14., trunk=15., primary=13., secondary=9., tertiary=8.5, residential=7.0, unclassified=7.0, living_street=5.5, motorway_link=7., trunk_link=7., primary_link=7., secondary_link=6., tertiary_link=6., service=4.4); g_ = lambda *k: [P for t, P in ways if t.get("highway") in k and len(P) > 1 and t.get("tunnel") != "yes"]
    road = lambda extra, *k: uu([LineString(P).buffer(WID[q] / 2 + extra, cap_style=2 if q == "service" else 1) for q in k for P in g_(q)]).difference(OLD); main_ = [q for q in WID if q != "service"]
    paint(uu([LineString(P).buffer(.8) for P in g_("footway", "path", "cycleway", "pedestrian", "steps")]).difference(OLD), (160, 154, 144), .7); paint(road(0, "service"), (114, 110, 108), .8); paint(road(.35, *main_), (150, 146, 138), .8); paint(road(0, *main_), (98, 96, 96), .95)
    if not W.is_empty: paint(W, (52, 60, 56))
    if opt("--far"):      # the suburb's hue a quarter of the way to the far map's, and a little darker than a satellite's glare
        f = cv2.imread(opt("--far"))[..., ::-1].astype("f4") / 255; n = len(f); c = (np.arange(2 * H) + .5) - H; X, Z = np.meshgrid(c, c); R = np.hypot(X, Z); fm = cv2.remap(f, ((X / 12000 + .5) * n).astype("f4"), ((Z / 12000 + .5) * n).astype("f4"), cv2.INTER_LINEAR); ring = (R > 700) & (R < 1010) & ~old
        gain = N.lin(fm[ring]).mean(0) / N.settle(img[ring].astype("f4")[None])[0].mean(0); g = float(gain @ [.2126, .7152, .0722]); print("the far land over ours", gain.round(3), "luminance", round(g, 3)); gain = np.clip(.25 * gain / g + .75, .9, 1.1) * .77
    else: gain = .77
    img = N.settle(np.clip(img * gain, 0, 1).astype("f4"))

    # the site: grass worn along its rows, roads, dirt, the lake, in the bowl's own paints
    P_ = rows(); lowf = {s: (lambda v: v / v.std())(ndimage.gaussian_filter(np.random.default_rng(s).normal(size=(2 * H, 2 * H)).astype("f4"), s)) for s in (38, 10, 3)}
    def site(n, half):
        c = (np.arange(n) + .5) * 2 * half / n - half; X, Z = np.meshgrid(c, c); px = lambda v: cv2.remap(v, (X + H - .5).astype("f4"), (Z + H - .5).astype("f4"), cv2.INTER_LINEAR); r = n / 2 / half; a, b, d = (px(lowf[s]) for s in (38, 10, 3)); g = np.random.default_rng(5).normal(size=(n, n)).astype("f4"); g = ndimage.gaussian_filter(g, .9); g /= g.std()
        pts = shapely.points(X.ravel(), Z.ravel()); near = np.abs(X.ravel()) + np.abs(Z.ravel()) < 900; D = np.full(X.size, 999.); D[near] = ringd(pts[near]); D = D.reshape(X.shape); mix = np.clip(.40 + .13 * a + .10 * b + .06 * d + (.045 * g if r > 2 else 0), 0, 1)[..., None]; L = lambda *v: N.lin(T(v, "f4") / 255.)
        v = L(72, 87, 42) * (1 - mix) + L(108, 110, 64) * mix; k = np.where(D > 0, D - FIRST, -D - FIRST); e = np.abs((k + PITCH / 2) % PITCH - PITCH / 2); on = (k > -6) & (k < PITCH * np.where(D > 0, 7.4, 2.4)); lawn = np.zeros((n, n), "u1"); fill(lawn, uu([LAWN, Polygon([(-55, 270), (0, 280), (20, 480), (-140, 480), (-140, 312)])]), 1, 0, r); on = on & (lawn == 0); patch = np.clip(.55 + .3 * b + .2 * d, 0, 1)
        w = (np.exp(-(e / 1.0) ** 2) * .34 * patch * on)[..., None]; v = v * (1 - w) + L(104, 84, 62) * w; tr = np.abs(np.abs(e - PITCH / 2) - .85); w = (np.exp(-(tr / max(.42, .6 / r)) ** 2) * .30 * patch * on)[..., None]; v = v * (1 - w) + L(122, 108, 78) * w
        for g_, c_, a_ in ((uu([line(LineString(q.exterior), 1.0) for q in shapely.get_parts(ASPH)]).difference(ASPH.buffer(-.3)), (110, 94, 72), .5), (DIRT.buffer(.5), (112, 92, 68), .45), (DIRT, (118, 96, 76), .85), (YARD, (92, 97, 52), .85), (YARD.intersection(Polygon([(-384, -10), (-384, -112), (-353, -107), (-343, -93), (-347, -55), (-336, -12), (-328, 30), (-384, 37)])), (140, 128, 122), .95), (ASPH, (104, 98, 100), 1.), (RP.exterior.buffer(1.2).difference(ASPH), (92, 88, 56), .35), (LAKE.buffer(1.6), (96, 88, 62), .7), (LAKE, (47, 52, 64), 1.)): lay(v, r, g_, c_, a_)
        v *= (1 + .05 * d + (.04 * g if r > 2 else 0))[..., None]; s = np.ones((n, n), "f4")      # shade under each crown and each car, soft
        for x, z, q, h in W_ + G_ + GA: cv2.circle(s, (int((x + half) * r * 8), int((z + half) * r * 8)), int(q * 1.12 * r * 8), .5, -1, cv2.LINE_AA, 3)
        s = cv2.GaussianBlur(s, (0, 0), max(.5, 1.1 * r)); m = np.ones((n, n), "f4")
        for x, z, t in P_: u = T([math.cos(t), math.sin(t)]); w = T([-u[1], u[0]]); q = T([x, z]); cv2.fillPoly(m, [((T([q + u * 2.35 + w, q - u * 2.35 + w, q - u * 2.35 - w, q + u * 2.35 - w]) + half) * r * 8).round().astype("i4")], .42, cv2.LINE_AA, 3)
        m = cv2.GaussianBlur(m, (0, 0), max(.4, .28 * r)); return np.clip(v * (s * m)[..., None], 0, 1), D
    v, _ = site(2 * H, H); w = (old1 / 255.)[..., None]; img = img * (1 - w) + v * w; o8 = (np.clip(N.enc(img), 0, 1) * 255 + .5).astype("u1"); Image.fromarray(o8).save(os.path.join(out, "surrounds.webp"), quality=90, method=6)
    n = 2048; v, _ = site(n, 320.); m = np.zeros((n, n), "u1"); fill(m, OLD, 255, r=n / 640.); c = np.abs((np.arange(n) + .5) * 640 / n - 320); X, Z = np.meshgrid(c, c); a = m * (1 - up(np.maximum(X, Z), 286, 318)); near = np.dstack([(np.clip(N.enc(v), 0, 1) * 255 + .5).astype("u1"), (a + .5).astype("u1")]); Image.fromarray(near).save(os.path.join(out, "near_land.webp"), quality=90, method=6)

    # trees: today's, one on every crown, outside the old boundary; inside it only those the aerials show
    no = np.zeros((4 * H, 4 * H), "u1"); [fill(no, b[0].buffer(-1.0), 1, 0, 2.) for b in B if b[0].area > 40]; fill(no, W, 1, 0, 2.); fill(no, OLD.buffer(1), 1, 0, 2.); m = cv2.morphologyEx((crown2 & (no == 0)).astype("u1"), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))) > 0; left = m.copy(); rows_ = []
    for turn in range(2):
        D = ndimage.distance_transform_edt(left) / 2.; pk = (D == ndimage.maximum_filter(D, 7)) & (D > (1.1 if turn == 0 else 1.4)); y, x = np.nonzero(pk); o = np.argsort(-D[y, x]); used = np.zeros(m.shape, "u1")
        for yy, xx in zip(y[o], x[o]):
            if used[yy, xx]: continue
            a, b = xx / 2. - H + .25, yy / 2. - H + .25; far = math.hypot(a, b); q = min(D[yy, xx] * 1.25 + .4, 7.5)
            if far > 450 and q < 2.0 or far > 700 and q < 2.5: continue
            cv2.circle(used, (int(xx), int(yy)), int(q * (1.8 if far < 450 else 2.1 if far < 700 else 2.6)), 1, -1); rows_.append((a, b, q * (1 if far < 600 else 1.12)))
        left &= used == 0
    t = T(rows_); t = t[np.hypot(t[:, 0], t[:, 1]) < H - 6]; c = L2[np.clip(((t[:, 1] + H) * 2).astype(int), 0, 4 * H - 1), np.clip(((t[:, 0] + H) * 2).astype(int), 0, 4 * H - 1)]; rel = (c + .004) / np.median(c + .004, 0); lum = rel @ [.25, .65, .1]; rel = .6 * rel + .4 * lum[:, None]; h = np.where(t[:, 2] > 2, np.minimum(2.3 * t[:, 2], 7.4 + .95 * t[:, 2]) * rng.uniform(.85, 1.15, len(t)), 1.9 * t[:, 2]); lab = cv2.cvtColor(N.enc(np.clip(c, 0, 1)).astype("f4")[None], cv2.COLOR_RGB2Lab)[0]; grey = (np.hypot(lab[:, 1], lab[:, 2]) < np.percentile(np.hypot(lab[:, 1], lab[:, 2]), 34)) & (t[:, 2] > 2.4)
    ref = lambda f: np.fromfile(os.path.join(G, "../../assets/grounds/victoria_park", f), "<f4").reshape(-1, 3); tone = lambda R_, rel: np.clip(np.median(R_, 0) * 1.1 * np.clip(rel, .5, 2.2) ** .8, np.percentile(R_, 2, 0) * .8, np.percentile(R_, 98, 0) * 1.35) * rng.uniform(.92, 1.08, (len(rel), 1)); tc, gc = ref("trees_col.bin"), ref("gums_col.bin")
    w = T(W_); g = T(G_); ga = T(GA); dark = lambda n, c: T(c) * rng.uniform(.85, 1.15, (n, 1)); mk = lambda P, h, r: np.c_[P, h, r, rng.uniform(0, 1, len(P))].astype("<f4"); shr = w[:, 2] < 1.3
    mk(np.r_[t[~grey, :2], w[:, :2], ga[:, :2]], np.r_[h[~grey], w[:, 3], ga[:, 3]], np.r_[t[~grey, 2], w[:, 2], ga[:, 2]]).tofile(os.path.join(out, "trees.bin")); np.r_[tone(tc, rel[~grey]), np.where(shr[:, None], dark(len(w), (.03, .044, .018)), dark(len(w), (.017, .027, .013))), dark(len(ga), (.034, .047, .02))].astype("<f4").tofile(os.path.join(out, "trees_col.bin"))
    mk(np.r_[t[grey, :2], g[:, :2]], np.r_[h[grey] * 1.12, g[:, 3]], np.r_[t[grey, 2], g[:, 2]]).tofile(os.path.join(out, "gums.bin")); np.r_[tone(gc, rel[grey]), dark(len(g), np.median(gc, 0) * 1.05)].astype("<f4").tofile(os.path.join(out, "gums_col.bin")); print("trees", (~grey).sum() + len(w) + len(ga), "gums", grey.sum() + len(g), "on the site", len(w) + len(g) + len(ga), "cars", len(P_))
    F, RC, hip = [], [], 0
    for (q, hh, own), a in zip(B, Ar):
        bb = q.minimum_rotated_rectangle; e = np.sort([LineString(list(bb.exterior.coords)[i:i + 2]).length for i in (0, 1)]); solid = a / max(bb.area, 1); P = T(q.exterior.coords)[:-1]; house = 55 < a < 420 and e[0] < 17 and solid > .66 and len(P) <= 10 and (hh is None or hh < 9.5)
        if hh is None: hh = 2.7 if a < 45 else (3.6 if a < 200 else 4.4) if house else 5.0 if a < 300 else 7.0 if a < 1200 else 9.0
        elif house: hh = max(3.0, hh - .28 * min(e[0], 11) * .8)
        P = P if q.exterior.is_ccw else P[::-1]; F += [len(P), -hh if house else hh, *P.ravel()]; hip += house; x0, z0, x1, z1 = q.bounds; i0, j0 = max(int(x0 + H), 0), max(int(z0 + H), 0); i1, j1 = min(int(x1 + H) + 2, 2 * H), min(int(z1 + H) + 2, 2 * H); k = np.zeros((j1 - j0, i1 - i0), "u1"); cv2.fillPoly(k, [((P + H - [i0, j0]) * 8).round().astype("i4")], 1, cv2.LINE_8, 3); k2 = cv2.erode(k, np.ones((3, 3), "u1")); k = k2 if k2.sum() > 8 else k; v = L1[j0:j1, i0:i1][k > 0]; RC.append(N.lin(T(own) / 255.) / .82 if own else np.median(v, 0) if len(v) else [.3, .3, .3])
    RC = np.clip(T(RC) * .82, .02, .62); T(F, "<f4").tofile(os.path.join(out, "buildings.bin")); RC.astype("<f4").tofile(os.path.join(out, "roofs.bin")); print("houses with pitched roofs", hip, "of", len(B), "roofs, middle colour", np.median(RC, 0).round(3))

    # what stands on the land
    M = Site(os.path.join(out, "_empty.glb"), at); V, U = cars(P_, at); nn = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); cen = V.reshape(len(P_), -1, 3).mean(1).repeat(len(V) // len(P_), 0); f = ((V.mean(1) - cen) * nn).sum(1) < 0; V[f] = V[f][:, ::-1]; half = V[..., 2].mean(1) > 0
    for nme, k in (("cars_n", ~half), ("cars_s", half)): M.put(V[k], U[k], "wv_cars", nme, len(CARS))
    M.drape(APW, "asph", .035); M.drape(Polygon([(49, -147), (69.8, -146.9), (87, -125), (104.3, -102.6), (122, -84), (137, -67.4), (131, -62), (112, -84), (92, -104.5), (70, -118), (36, -123), (30, -121), (44, -143)]).difference(GRAVEL), "gravel", .03); M.drape(line(A["erad_in"], 6), "dirt", .04); M.drape(Polygon(A["oval2"]), "green", .03); o2 = A["oval2"]; M.drape(uu([line([o2[0], o2[2]], 1.6), line([o2[1], o2[4]], 1.6)]).intersection(Polygon(o2)), "pale", .05); M.drape(GARDEN, "lawn", .03); M.drape(FORE, "slab", .04); M.drape(GRAVEL, "gravel", .03)
    [M.prism(q, h_, "wall", "roof") for q, h_ in YARDN]; yc = float(at(*T(CLUB).T).mean()) + 2.5; M.prism(CLUB, 3.4, "wall", "roof"); M.prism(LineString([CLUB[1], CLUB[2]]).buffer(.25, cap_style=2).exterior.coords, 3.75, "blue", "white", y0=yc); M.prism(LineString([CLUB[0], CLUB[1]]).buffer(.2, cap_style=2).exterior.coords, 3.75, "blue", "white", y0=yc); M.prism(A["marquee"], 2.7, "white", "white", apex=2.6); a, b = A["tent2"]; d = T([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a)) * 3.2; M.prism([a - d, b - d, b + d, a + d], 2.6, "white", "white", apex=1.7)
    for q in FACT:      # the factory: pale walls (1996), a green band over its loading side, flat pale strips across the roof
        P = T(q.buffer(.12, join_style=2).exterior.coords); P = P if q.exterior.is_ccw else P[::-1]; g = at(q.exterior.coords.xy[0], q.exterior.coords.xy[1]); y0, y1 = float(g.min()) - .3, float(g.min()) + 8.06
        for a, b in zip(P[:-1], P[1:]):
            if max(a[0], b[0]) > -640: M.put([[[a[0], y0, a[1]], [b[0], y1, b[1]], [b[0], y0, b[1]]], [[a[0], y0, a[1]], [a[0], y1, a[1]], [b[0], y1, b[1]]]], "wall")
        x0, z0, x1, z1 = q.bounds; M.tri(uu([shapely.box(max(x0, -640), z, x1, z + 1.3) for z in np.arange(z0 + 5, z1 - 3, 9.)]).intersection(q.buffer(-3)), lambda C: np.full(len(C), y1 + .06), "roof")
    aw = T([(-384, -111), (-373, -109.5), (-371.5, -126), (-383, -128)]); y = float(at(aw[:, 0], aw[:, 1]).mean()); M.tri(Polygon(aw), lambda C: np.full(len(C), y + 4.6), "roof"); [M.put([[[p[0], y + 3.9, p[1]], [q[0], y + 4.7, q[1]], [q[0], y + 3.9, q[1]]], [[p[0], y + 3.9, p[1]], [p[0], y + 4.7, p[1]], [q[0], y + 4.7, q[1]]]], "trim") for p, q in ((aw[0], aw[1]), (aw[1], aw[2]), (aw[2], aw[3]))]      # the factory's canopy with its green edge
    M.k.save(os.path.join(out, "waverley_park_land.glb")); print("land glb", sum(len(q.V) for q in Kit(os.path.join(out, "waverley_park_land.glb")).prims), "triangles")
    if opt("--look"):
        v = o8[..., ::-1].copy()
        for f_, c_ in (("trees.bin", "trees_col.bin"), ("gums.bin", "gums_col.bin")):
            for q, k in zip(np.fromfile(os.path.join(out, f_), "<f4").reshape(-1, 5), np.fromfile(os.path.join(out, c_), "<f4").reshape(-1, 3)): cv2.circle(v, (int(q[0] + H), int(q[1] + H)), max(int(q[3]), 1), [float(z) for z in (N.enc(k) * 255)[::-1]], -1)
        for (q, *_), c_ in zip(B, RC): fill(v, q, [float(z) for z in (N.enc(c_) * 255)[::-1]])
        for x, z, t in P_: v[int(z + H), int(x + H)] = (225, 225, 225)
        cv2.imwrite(os.path.join(opt("--look"), "town_ours.jpg"), v); cv2.imwrite(os.path.join(opt("--look"), "near_ours.jpg"), near[..., 2::-1])


if __name__ == "__main__": main()
