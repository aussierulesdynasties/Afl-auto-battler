"""Norwood Oval: the ground round the oval laid with hard edges (drives, car parks, footpaths, kerbs, lawns, the gardens' brick paths), the yard's iron
fence, and the oval's east, north and Western Stand corner as the photos show them. python polish.py BASE_DIR START_DIR OUT_DIR

Plan off the Esri aerial (its metres are 2.3 west and 0.5 south of the model's), Google Street View of August 2024 (Osmond Terrace) and the photos on
Wikimedia Commons: AFLW round 11 2025 number 24 (the whole east and north side, solved to about 3 m), 01, 02, 23, 40; January 2026 numbers 02, 11, 16, 17.
"""
import io, os, re, shutil, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import LineString, Point, Polygon, box as rect
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, quad, box, beam, tube
BASE, START, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
k = Kit(BASE + "/norwood.glb"); g = Kit(BASE + "/norwood.glb"); Y = np.array([0, 1., 0])
for p in g.prims: p.keep[:] = False
for x in ("materials", "textures", "images", "samplers"): g.j[x] = []

# ---------------------------------------------------------------- the land the match draws (GroundModels._ring_mesh), triangle for triangle
s = open(ROOT + "/scripts/ui/match/GroundModels.gd", encoding="utf8").read(); i = s.index('"norwood": {"y"'); q = s.index('"inner_by_angle": [', i) + 19
BY = np.array([float(v) for v in s[q:s.index("]", q)].replace("\n", " ").split(",") if v.strip()])
b = open(BASE + "/terrain.bin", "rb").read(); H = np.frombuffer(b, "f4", 8); nf, nc = int(H[2]), int(H[5]); FINE = np.frombuffer(b, "<i2", nf * nf, 32).reshape(nf, nf)
def real(x, z):
    px = np.clip((np.asarray(x, float) - 2.4 + H[0]) / H[1], 0, nf - 1.001); py = np.clip((-(np.asarray(z, float) - .2) + H[0]) / H[1], 0, nf - 1.001); a = px.astype(int); c = py.astype(int); u = px - a; v = py - c
    return .01 * (FINE[c, a] * (1 - u) * (1 - v) + FINE[c, a + 1] * u * (1 - v) + FINE[c + 1, a] * (1 - u) * v + FINE[c + 1, a + 1] * u * v) - .03
def polys(w): return [] if w.is_empty else [w] if w.geom_type == "Polygon" else [r for x in getattr(w, "geoms", []) for r in polys(x)]
class Land:
    """The ring's triangles; up: heights raised to the surveyed land where the match draws it lower (its first 20 m slope up from the oval)."""
    def __init__(self, rmax=240.0, N=360):
        a = 2 * np.pi * np.arange(N + 1) / N; t = np.arange(N + 1) * len(BY) / N; j = t.astype(int); r0 = BY[j % len(BY)] * (1 - (t - j)) + BY[(j + 1) % len(BY)] * (t - j) - .5
        R = r0[:, None] + np.arange(0, rmax - 60, 5.0); X = np.cos(a)[:, None] * R; Z = np.sin(a)[:, None] * R; h = real(X, Z); w = np.clip((R - 60) / 20, 0, 1); w = w * w * (3 - 2 * w)
        self.r0 = r0; self.a = a; self.y0 = (np.minimum(h, -.04) * (1 - w) + h * w).ravel(); self.P = np.c_[X.ravel(), Z.ravel()]; m = R.shape[1]; I = np.arange((N + 1) * m).reshape(N + 1, m)
        a0, a1, b0, b1 = I[:-1, :-1].ravel(), I[:-1, 1:].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(); self.T = np.concatenate([np.c_[a0, a1, b0], np.c_[a1, b1, b0]])
        self.tri = shapely.polygons(self.P[self.T][:, [0, 1, 2, 0]]); self.tree = shapely.STRtree(self.tri); self.y1 = np.maximum(self.y0, h.ravel())
    def plane(self, t, y): return np.linalg.solve(np.c_[self.P[self.T[t]], np.ones(3)], y[self.T[t]])
    def at(self, x, z, up=False):
        p = shapely.points(np.atleast_1d(x), np.atleast_1d(z)); i, t = self.tree.query_nearest(p, all_matches=False); o = np.zeros(len(p))
        for a, b in zip(i, t): c = self.plane(b, self.y1 if up else self.y0); o[a] = c[0] * p[a].x + c[1] * p[a].y + c[2]
        return o
    def lay(self, w, lift, up=False):
        y = self.y1 if up else self.y0; out = []
        for q in polys(w):
            for t in self.tree.query(q, predicate="intersects"):
                for v in polys(self.tri[t].intersection(q)):
                    if v.area < 1e-4: continue
                    c = self.plane(t, y); r = np.array(v.exterior.coords)[:-1]
                    if not v.interiors and v.convex_hull.area - v.area < 1e-6: R = np.stack([np.repeat(r[:1], len(r) - 2, 0), r[1:-1], r[2:]], 1)
                    else: R = np.array([np.array(e.exterior.coords)[:3] for e in polys(shapely.constrained_delaunay_triangles(v))])
                    u, w = R[:, 1] - R[:, 0], R[:, 2] - R[:, 0]; o = u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0]; R = np.where((o > 0)[:, None, None], R[:, ::-1], R)
                    out.append(np.stack([R[:, :, 0], R[:, :, 0] * c[0] + R[:, :, 1] * c[1] + c[2] + lift, R[:, :, 1]], 2))
        return np.concatenate(out) if out else np.zeros((0, 3, 3))
L = Land(); AREA = Polygon([(np.cos(t) * r, np.sin(t) * r) for t, r in zip(L.a[:-1], np.full(360, 232.0))]).difference(Polygon(np.c_[np.cos(L.a) * L.r0, np.sin(L.a) * L.r0][:-1]).buffer(.02))
E = lambda pts: Polygon([(x - 2.3, z + .5) for x, z in pts]).buffer(0)      # a shape read off the aerial

# ---------------------------------------------------------------- paints
def png(a): f = io.BytesIO(); (a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype("u1"))).save(f, "PNG"); return f.getvalue()
def noise(n, m, seed):
    r = np.random.default_rng(seed).random((m, m)); s = np.arange(n) * m / n; i = s.astype(int); t = s - i; t = t * t * (3 - 2 * t); a = lambda p, q: r[np.ix_(p % m, q % m)]
    return (a(i, i) * (1 - t) + a(i, i + 1) * t) * (1 - t)[:, None] + (a(i + 1, i) * (1 - t) + a(i + 1, i + 1) * t) * t[:, None]
def grain(col, amp, sizes, n=512, seed=1, spread=(1, 1, 1)):
    a = sum((noise(n, m, seed + j) - .5) * w for j, (m, w) in enumerate(sizes)); return np.asarray(col, float) * (1 + amp * (a / a.std())[:, :, None] * np.asarray(spread))
def bricks(col, n=512, across=8, seed=3, joint=(.72, .68, .62)):
    """Pavers 230 x 115 mm, running bond: a tile of 1.84 m, 8 long and 16 deep."""
    r = np.random.default_rng(seed); a = np.zeros((n, n, 3)); h = n // (2 * across); w = n // across
    for i in range(2 * across):
        for j in range(across):
            x = j * w + (i % 2) * w // 2; c = np.asarray(col, float) * (1 + .07 * r.normal()) * (1 + .03 * r.normal(size=3)); xs = np.arange(x, x + w) % n; a[i * h:(i + 1) * h, xs] = c; a[i * h:i * h + 2, xs] = c * joint; a[i * h:(i + 1) * h, xs[:2]] = c * joint
    return a * (1 + .05 * (noise(n, 200, seed) - .5)[:, :, None] * 2)
FINE_ = [(5, .5), (30, .6), (256, .9)]
g.paint("nw_gravel", tex=png(grain((178, 160, 132), .08, [(6, .7), (40, .6), (220, 1.), (256, .8)], seed=11, spread=(1, 1.03, 1.1))), rough=1.); g.paint("nw_asphalt", tex=png(grain((98, 96, 94), .05, FINE_, seed=21)), rough=1.)
g.paint("nw_road", tex=png(grain((84, 84, 86), .05, FINE_, seed=23)), rough=1.); g.paint("nw_brick", tex=png(bricks((133, 110, 104))), rough=1.); g.paint("nw_brick_red", tex=png(bricks((139, 103, 94), seed=5)), rough=1.); g.paint("nw_brick_grey", tex=png(bricks((126, 120, 110), seed=6)), rough=1.)      # dull pink-brown and grey, as January 2026 numbers 05, 11 and 17 show them in the sun
g.paint("nw_lawn", tex=png(grain((92, 116, 56), .13, [(5, .6), (24, .7), (90, .9), (256, 1.2)], seed=31, spread=(1.15, .95, 1.1))), rough=1.); g.paint("nw_park", tex=png(grain((132, 126, 74), .13, [(5, .7), (24, .7), (90, .9), (256, 1.2)], seed=35, spread=(1, .95, 1.1))), rough=1.)
g.paint("nw_earth", tex=png(grain((160, 124, 90), .10, [(7, .8), (40, .7), (160, .8), (256, 1.)], seed=41, spread=(1, 1.05, 1.15))), rough=1.); g.paint("nw_bed", tex=png(grain((94, 78, 58), .15, [(20, .5), (60, .8), (220, 1.)], seed=43)), rough=1.)
g.paint("nw_conc", tex=png(grain((172, 168, 158), .035, [(6, 1), (40, .5), (220, .6)], 256, 47)), rough=1.); g.paint("nw_kerb", (164, 160, 150), 1.); g.paint("nw_line", (214, 214, 208), .95); g.paint("nw_terra", tex=png(bricks((147, 115, 97), seed=9)), rough=1.)
SIZE = dict(nw_gravel=4.0, nw_asphalt=4.0, nw_road=4.0, nw_brick=1.84, nw_brick_red=1.84, nw_brick_grey=1.84, nw_terra=1.84, nw_lawn=5.0, nw_park=5.0, nw_earth=5.0, nw_bed=3.0, nw_conc=3.0, nw_line=1.0)

# ---------------------------------------------------------------- 1. the ground: every surface a shape with its own edge; a later one cuts the ones before it
def foot(z): x = np.interp(z, [-150, 0, 130], [119.5, 127.0, 134.5]); return x      # Osmond Terrace's kerb, in the model's metres
zz = np.arange(-150, 131, 10.0); OSM = Polygon([(foot(z) - 4.6 - .0, z) for z in zz] + [(foot(z), z) for z in zz[::-1]])
xx = np.arange(-108, 128, 12.0); PAR = Polygon([(x, 162 - .037 * x) for x in xx] + [(x, 166 - .037 * x) for x in xx[::-1]])      # The Parade's footpath
car = E([(-58, 101), (14, 101), (14, 130.5), (-58, 130.5)])
plan = [  # paint, shape, raised to the surveyed land
    ("nw_earth", E([(10.5, -106.5), (30, -106.5), (46, -98), (57, -87), (66, -73), (68.5, -60), (70, -38), (60, -38), (52, -60), (36, -80), (20, -90), (8, -96)]), True),
    ("nw_asphalt", E([(64, -40), (71.9, -40), (71.9, -13.7), (73.3, 10), (73, 57), (62, 60), (60, 40)]), True),
    ("nw_asphalt", E([(13, 99), (20, 103), (56, 103), (56, 97), (63, 88), (66, 75), (66, 57), (60, 57)]), True),
    ("nw_bed", E([(73.4, 10.8), (93, 10.8), (93, 57), (73.4, 57)]), True), ("nw_lawn", E([(74, 12), (78.5, 12), (78.5, 55), (74, 55)]), True),
    ("nw_gravel", E([(71.97, -12.5), (91, -12.5), (91, -15.5), (98, -15.5), (98, -7), (99.5, -7), (99.5, 5.5), (113, 5.5), (113, 10.8), (73.35, 10.8)]), True),
    ("nw_asphalt", E([(113, 5), (125.5, 5), (125.5, 10.8), (113, 10.8)]), False), ("nw_brick", E([(91, 10.8), (96, 10.8), (96, 49), (126, 49.5), (126, 55.5), (97, 55.5), (91, 57.5), (87, 60.5), (84, 60.5), (84, 57), (89, 55), (91, 50)]), False),
    ("nw_terra", E([(103, 10.8), (121, 10.8), (121, 13.5), (103, 13.5)]), False), ("nw_bed", E([(120.5, 11), (124.5, 11), (124.5, 49), (120.5, 49)]), False), ("nw_lawn", E([(114.4, -36), (121, -36), (121.5, 4.8), (114.4, 4.8)]), False), ("nw_park", E([(101, -66), (117, -66), (117, -38), (99, -38)]), False),
    ("nw_asphalt", E([(69, -36), (75, -36), (75, -11), (69, -11)]), True),
    ("nw_asphalt", E([(80, -128), (112, -128), (112, -92), (86, -92), (86, -108), (80, -108)]), False), ("nw_lawn", E([(36, 112), (51, 118), (51, 128), (40, 128)]), False),
    ("nw_road", car, False), ("nw_bed", E([(-58, 130.5), (13, 130.5), (13, 132.6), (-58, 132.6)]), False),
    ("nw_road", E([(17, 118), (38, 118), (38, 158), (17, 158)]), False), ("nw_road", E([(82, 104), (127, 104), (127, 118.5), (112, 118.5), (112, 137), (85, 137), (85, 128), (82, 128)]), False),
    ("nw_lawn", E([(-57, 133.2), (-4, 133.2), (-4, 162.5), (-57, 164.5)]), False), ("nw_brick_red", E([(-4, 133.2), (13, 133.2), (13, 162), (-4, 162.5)]), False),
    ("nw_brick", PAR, False), ("nw_brick", OSM, False)]
# the Memorial Gardens' crossing brick paths and the round of paving at the rotunda (January 2026 numbers 16 and 17)
# traced off number 17's own camera, and the same lines on the aerial: the paving reaches the rotunda's steps, a course of grey pavers along its edges
X4 = [[(-59.4, 133.9), (-8.0, 162.3)], [(-52.2, 163.9), (-4.0, 137.7)]]; RING = (-28.8, 150.8); PLAZA = Polygon([(-32.4, 152.5), (-32.3, 149.6), (-31.2, 148.8), (-29.6, 146.7), (-28.6, 144.3), (-24.9, 144.3), (-26.4, 147.4), (-25.5, 149.1), (-26.0, 151.2), (-25.5, 153.6), (-31.4, 153.8)])
def paths(o): return unary_union([LineString([(a[0] - (b[0] - a[0]) * o, a[1] - (b[1] - a[1]) * o), (b[0] + (b[0] - a[0]) * o, b[1] + (b[1] - a[1]) * o)]).buffer(.85, cap_style=2) for a, b in X4] + [PLAZA])
PINES = [(-45.0, 149.7, 12.5), (-15.7, 149.3, 12.5)]; plan += [("nw_bed", unary_union([Point(x, z).buffer(1.75) for x, z, _ in PINES]), False)]      # a flat round of bare earth at each pencil pine's foot (number 16)
W4 = paths(0).intersection(rect(-70, 120, -6.3, 170)); LONG = paths(.05); plan += [("nw_brick_red", W4, False), ("nw_brick_grey", W4.intersection(LONG.difference(LONG.buffer(-.23, join_style=2))), False)]
houses = unary_union([rect(*(p.V[p.keep][:, :, [0, 2]].reshape(-1, 2).min(0)), *(p.V[p.keep][:, :, [0, 2]].reshape(-1, 2).max(0))) for p in k.find("town_shed", "corr_bluegrey")])
done = Polygon(); laid = []
for m, w, up in reversed(plan): w = w.intersection(AREA).difference(done); done = done.union(w.buffer(.004)); laid.append((m, w, up))
n = 0
def put(m, V, node="land"): g.add(m, V, V[:, :, [0, 2]] / SIZE.get(m, 1.0), node)
for m, w, up in laid:
    V = L.lay(w, .045, up)
    if len(V): put(m, V); n += len(V)
    if up:      # where the surface stands above the match's own land its edge is closed down to it
        for q in polys(w):
            for ring in [q.exterior, *q.interiors]:
                P = np.array(ring.segmentize(1.0).coords); h1 = L.at(P[:, 0], P[:, 1], True) + .045; h0 = L.at(P[:, 0], P[:, 1]) - .02; a, c = P[:-1], P[1:]
                Q = np.concatenate([quad((a[i, 0], h0[i], a[i, 1]), (c[i, 0], h0[i + 1], c[i, 1]), (c[i, 0], h1[i + 1], c[i, 1]), (a[i, 0], h1[i], a[i, 1])) for i in range(len(a)) if max(h1[i] - h0[i], h1[i + 1] - h0[i + 1]) > .07] or [np.zeros((0, 3, 3))])
                if len(Q): g.add(m, Q, np.stack([Q[:, :, 0] + Q[:, :, 2], Q[:, :, 1]], 2) / SIZE[m], "land"); n += len(Q)
# the land's inner edge closed down to the back of the terraces: it stood open where the land is the higher of the two
R0 = np.c_[np.cos(L.a) * (L.r0 + .03), np.sin(L.a) * (L.r0 + .03)]; UP = unary_union([w for _, w, u in laid if u]).buffer(.3); c_ = shapely.contains_xy(UP, R0[:, 0], R0[:, 1]); top = np.where(c_, L.at(R0[:, 0], R0[:, 1], True) + .045, L.at(R0[:, 0], R0[:, 1]) + .005)
Q = np.concatenate([quad((R0[i, 0], -.35, R0[i, 1]), (R0[i + 1, 0], -.35, R0[i + 1, 1]), (R0[i + 1, 0], top[i + 1], R0[i + 1, 1]), (R0[i, 0], top[i], R0[i, 1])) for i in range(360)]); g.add("nw_conc", Q, np.stack([(np.arange(len(Q)) // 2)[:, None] * 1.5 + np.hypot(*(Q[:, :, [0, 2]] - Q[:, :1, [0, 2]]).transpose(2, 0, 1)), Q[:, :, 1]], 2) / 3.0, "land")
print("land", n)
def kerb(line, up=False, w=.15, h=.13, m="nw_kerb"):
    for l in [line] if line.geom_type == "LineString" else list(line.geoms):
        if l.length < .4: continue
        P = np.array(l.segmentize(2.0).coords); y = L.at(P[:, 0], P[:, 1], up)
        for a, c, ya, yc in zip(P[:-1], P[1:], y[:-1], y[1:]): g.add(m, beam((a[0], ya + h / 2 - .02, a[1]), (c[0], yc + h / 2 - .02, c[1]), w, h + .06), node="land")
drives = unary_union([E([(112, 4.6), (130, 4.6), (130, 11.2), (112, 11.2)]), E([(112, 49.2), (130, 49.2), (130, 55.8), (112, 55.8)]), E([(112, 104), (134, 104), (134, 110), (112, 110)])])      # the drives cross the kerb
kerb(LineString([(foot(z), z) for z in zz]).difference(drives)); kerb(LineString([(x, 166 - .037 * x) for x in xx]))
kerb(LineString([(-60.3, 131.0), (10.7, 131.0)])); kerb(LineString([(-60.3, 133.6), (-59.3, 165.0)])); kerb(LineString([(99.2 - 2.3, -6.5), (97.2, 6.0), (110.7, 6.0)]).intersection(AREA), True)
kerb(LineString([(112.2, -35), (112.2, 5.0)])); kerb(LineString([(119.2, 11.5), (119.2, 49.4)])); kerb(LineString([(88.7, 11.3), (88.7, 50.5), (86.7, 55.5)]))
for x in np.arange(-57, -11.9, 2.6): V = L.lay(rect(x - 2.35, 124.5, x - 2.25, 130.2), .055); put("nw_line", V)      # the car park's bays behind the grandstand
for x in np.arange(-57, -32.9, 2.6): V = L.lay(rect(x - 2.35, 113.5, x - 2.25, 118.4), .055); put("nw_line", V)
print("pillar at the crossing out (January 2026 number 17 has only paving there)", k.drop("town_front_gardens", "sandstone", lambda c: (c[:, 0] > -34) & (c[:, 0] < -22)))
print("grey garden paths out", k.drop("town_front_gardens", "concrete", lambda c: ~((c[:, 0] > -29.6) & (c[:, 0] < -22.5) & (c[:, 2] > 138.8) & (c[:, 2] < 145.9))))

# ---------------------------------------------------------------- 2. the oval's own fences, boards and sheds
for n_, c, r in (("nf_iron", (150, 153, 152), .6), ("nf_green", (44, 62, 48), .7), ("nf_post", (58, 60, 62), .6), ("nf_galv", (150, 153, 156), .5), ("nf_white", (226, 226, 222), .7), ("nf_dark", (34, 35, 38), .8), ("nf_black", (22, 22, 24), .6), ("nf_steel", (72, 76, 80), .6), ("nf_grey", (150, 152, 150), .85),
                 ("nf_red", (190, 42, 44), .7), ("nf_cream", (208, 204, 186), .85), ("nf_roof", (128, 130, 128), .8), ("nf_plant", (190, 192, 190), .6), ("nf_glassd", (30, 40, 37), .15), ("nf_slat", (52, 46, 42), .8), ("nf_buff", (190, 146, 96), .7), ("nf_letter", (232, 232, 230), .5), ("nf_edge", (52, 54, 58), .6)): k.paint(n_, c, r)
k.paint("scoreboard_n", (24, 25, 27), .5)
def iron(line, h, m, up=True, node="yard_fence", pitch=.152, step=.018):
    """Corrugated iron on posts: a zigzag sheet following the land's top, both sides seen."""
    ls = LineString(line); L0 = ls.length; t = np.arange(0, L0 + pitch / 4, pitch / 2); P = np.array([ls.interpolate(v).coords[0] for v in t]); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); N = np.c_[-d[:, 1], d[:, 0]]
    y = L.at(P[:, 0], P[:, 1], up); y = np.convolve(np.pad(y, 20, "edge"), np.ones(41) / 41, "valid"); Q = P + N * np.where(np.arange(len(P)) % 2, step, -step)[:, None]
    A, B = np.c_[Q[:, 0], y - .25, Q[:, 1]], np.c_[Q[:, 0], y + h, Q[:, 1]]; k.add(m, np.concatenate([np.stack([A[:-1], A[1:], B[1:]], 1), np.stack([A[:-1], B[1:], B[:-1]], 1)]), node=node)
    I = np.linspace(0, len(P) - 1, max(2, int(L0 / 2.4) + 1)).astype(int)
    for i in I: k.add("nf_post", beam((P[i, 0] + N[i, 0] * .06, y[i] - .2, P[i, 1] + N[i, 1] * .06), (P[i, 0] + N[i, 0] * .06, y[i] + h - .02, P[i, 1] + N[i, 1] * .06), .07), node=node)
    for a, c in zip(I[:-1], I[1:]): k.add(m, beam((P[a, 0], y[a] + h, P[a, 1]), (P[c, 0], y[c] + h, P[c, 1]), .07, .035), node=node)
iron([(71.0, 10.0), (69.6, -13.7)], 2.4, "nf_iron"); iron([(56.6, -83.5), (61.5, -76.0), (66.5, -68.2), (68.9, -61.5)], 2.1, "nf_iron"); iron([(-.7, -106.4), (8.4, -106.6)], 2.6, "nf_green", False)
def mesh_fence(line, h=2.0):
    ls = LineString(line).segmentize(3.0); P = np.array(ls.coords); y = L.at(P[:, 0], P[:, 1], True)
    for p, a in zip(P, y): k.add("nf_galv", tube((p[0], a - .2, p[1]), (p[0], a + h, p[1]), .03, n=6), node="yard_fence")
    for i in range(len(P) - 1):
        for f, r in ((1., .022), (.52, .008), (.04, .008)): k.add("nf_galv", tube((P[i, 0], y[i] + h * f, P[i, 1]), (P[i + 1, 0], y[i + 1] + h * f, P[i + 1, 1]), r, n=6 if r > .01 else 4), node="yard_fence")
mesh_fence([(8.4, -106.6), (28, -106.4), (43.7, -98.0), (55.0, -87.8)])

# signs: the words and colours the photos show, set here in one picture
AT = Image.new("RGB", (1024, 1024), (20, 20, 22)); D = ImageDraw.Draw(AT); FN = "C:/Windows/Fonts/"
def fit(text, b_, font, fill):
    x0, y0, x1, y1 = b_; f = ImageFont.truetype(FN + font, 200); b = f.getbbox(text); im = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(im).text((-b[0], -b[1]), text, 255, f); s_ = (int(x1 - x0), int(y1 - y0)); AT.paste(Image.new("RGB", s_, fill), (int(x0), int(y0)), im.resize(s_, Image.LANCZOS))
def cell(x0, y0, x1, y1, c): D.rectangle([x0, y0, x1 - 1, y1 - 1], fill=c); return (x0 / 1024 + .0007, y0 / 1024 + .0007, x1 / 1024 - .0007, y1 / 1024 - .0007)
W_, NV, BL, RD = (238, 238, 236), (26, 36, 84), (0, 128, 180), (196, 40, 48)
def horse(x, y, w, c):      # the club's red horse, small on every board it is on: body, neck and head, tail
    D.polygon([(x, y + .5 * w), (x + .25 * w, y + .12 * w), (x + .62 * w, y + .2 * w), (x + .8 * w, y), (x + w, y + .1 * w), (x + .82 * w, y + .3 * w), (x + .72 * w, y + .55 * w), (x + .5 * w, y + .4 * w), (x + .25 * w, y + .55 * w), (x + .3 * w, y + .32 * w)], fill=c)
def ring_(cx, cy, r, w, c): D.arc([cx - r * .72, cy - r, cx + r * .72, cy + r], 95, 265, c, w); D.arc([cx - r * .5, cy - r, cx + r * .94, cy + r], -85, 85, c, w)
S_CAN = cell(0, 0, 420, 256, (236, 236, 230)); fit("ALWAYS", (32, 128, 96, 142), "arialbd.ttf", (90, 150, 90)); fit("ROLL YOUR", (32, 148, 118, 162), "arialbd.ttf", (90, 150, 90)); fit("OWN WAY", (32, 168, 102, 182), "arialbd.ttf", (90, 150, 90))
for x, y, c in ((112, 78, (70, 150, 84)), (170, 18, (72, 150, 196)), (246, 6, (196, 52, 60)), (222, 148, (120, 74, 148)), (352, 70, (226, 128, 48))): D.rounded_rectangle([x, y, x + 46, y + 104], 9, fill=c); D.rectangle([x + 4, y - 3, x + 42, y + 3], fill=(196, 198, 200)); D.ellipse([x + 9, y + 34, x + 37, y + 62], fill=W_); D.ellipse([x + 13, y + 38, x + 33, y + 58], fill=c)
S_IWS = cell(420, 0, 1024, 256, BL); ring_(490, 104, 62, 16, W_); fit("IWS", (560, 72, 676, 134), "ariali.ttf", W_); fit("South Australia's", (720, 26, 960, 60), "arialbd.ttf", W_); fit("leaders in sustainable", (720, 68, 1000, 100), "arialbd.ttf", W_); fit("resource management", (720, 110, 990, 144), "arialbd.ttf", W_); fit("Wingfield | Dublin", (720, 186, 900, 206), "arial.ttf", W_)
S_HEAD = cell(0, 256, 820, 336, (44, 42, 46)); fit("COOPERS STADIUM", (300, 280, 560, 312), "arialbd.ttf", W_); [horse(x, 278, 56, RD) for x in (170, 610)]; fit("Coopers", (40, 276, 120, 316), "segoescb.ttf", RD); fit("Coopers", (710, 276, 790, 316), "segoescb.ttf", RD)
S_COV = cell(820, 256, 1024, 336, W_); D.ellipse([836, 270, 888, 322], fill=(228, 104, 48)); D.ellipse([856, 278, 892, 314], fill=W_); fit("COVINO", (902, 282, 1010, 312), "arial.ttf", (120, 124, 128))
S_IWS2 = cell(0, 336, 200, 456, W_); ring_(52, 396, 34, 10, BL); fit("IWS", (100, 372, 182, 420), "ariali.ttf", BL)
S_BANK = cell(200, 336, 1024, 456, (38, 44, 92)); fit("Banking on the Redlegs", (430, 368, 990, 428), "arialbd.ttf", (180, 208, 244)); D.rectangle([226, 370, 262, 424], outline=(180, 208, 244), width=8); fit("People First", (276, 366, 400, 392), "arialbd.ttf", W_); fit("Bank", (276, 400, 330, 424), "arialbd.ttf", W_)
S_SAL = cell(0, 456, 440, 580, (18, 18, 20)); fit("sa", (46, 500, 94, 540), "arial.ttf", W_); fit("lounge", (98, 490, 252, 552), "arialbd.ttf", W_); fit("suites", (256, 490, 380, 542), "arial.ttf", W_); D.rectangle([0, 456, 439, 579], outline=(120, 170, 210), width=4)
S_ROB = cell(440, 456, 860, 600, (240, 240, 236)); fit("Robin Hood", (456, 470, 846, 556), "segoesc.ttf", (86, 104, 96)); fit("HOTEL", (700, 562, 836, 588), "arialbd.ttf", (40, 44, 44)); D.polygon([(580, 484), (612, 466), (600, 492)], fill=(206, 56, 44))
S_COOP = cell(0, 600, 640, 660, (38, 62, 110)); D.polygon([(150, 600), (300, 600), (240, 660), (90, 660)], fill=(66, 100, 156)); D.polygon([(430, 600), (560, 600), (500, 660), (370, 660)], fill=(66, 100, 156)); fit("COOPERS STADIUM", (200, 616, 450, 642), "arialbd.ttf", W_); horse(80, 610, 60, RD); horse(520, 610, 60, RD)
S_WOOD = cell(640, 600, 1024, 660, (70, 26, 34)); fit("ROGER WOODCOCK END", (656, 614, 960, 646), "arialbd.ttf", W_); fit("10", (976, 614, 1010, 646), "arialbd.ttf", W_)
S_KNI = cell(0, 660, 200, 780, W_); fit("SIGNS", (20, 676, 180, 714), "ariblk.ttf", (24, 24, 26)); fit("KNIGHT", (20, 722, 180, 762), "ariblk.ttf", (24, 24, 26))
S_NWS = cell(200, 660, 460, 780, W_); D.polygon([(200, 660), (276, 660), (330, 779), (200, 779)], fill=(60, 140, 180)); D.polygon([(330, 660), (346, 660), (300, 779), (284, 779)], fill=RD); fit("FOUNTAIN", (340, 690, 450, 716), "arialbd.ttf", (40, 60, 90)); fit("COOLING", (340, 726, 450, 752), "arialbd.ttf", (40, 60, 90))
S_BAN2 = cell(460, 660, 680, 780, (38, 44, 92)); fit("Banking on", (476, 676, 664, 714), "arialbd.ttf", (180, 208, 244)); fit("the Redlegs", (476, 722, 664, 762), "arialbd.ttf", (180, 208, 244))
S_COOK = cell(680, 660, 900, 720, RD); D.rectangle([684, 664, 726, 716], fill=NV); D.rectangle([854, 664, 896, 716], fill=NV); fit("Coopers", (742, 668, 838, 712), "segoescb.ttf", W_)
S_LAB1 = cell(680, 720, 860, 750, (24, 25, 27)); fit("ADELAIDE CROWS", (690, 727, 850, 743), "arialbd.ttf", W_); S_LAB2 = cell(680, 750, 860, 780, (16, 84, 88)); fit("PORT ADELAIDE", (690, 757, 850, 773), "arialbd.ttf", W_)
S_OZ = cell(900, 660, 960, 1024, (0, 132, 128)); im = Image.new("L", (364, 60)); f = ImageFont.truetype(FN + "arialbd.ttf", 48); ImageDraw.Draw(im).text((90, 2), "OZORA", 255, f); ImageDraw.Draw(im).ellipse([24, 14, 58, 48], outline=255, width=8); AT.paste(Image.new("RGB", (60, 364), W_), (900, 660), im.rotate(90, expand=True))
S_MUR = cell(0, 780, 620, 1024, (74, 96, 172)); n_ = noise(256, 9, 3) * .6 + noise(256, 26, 4) * .4; sh = Image.fromarray(np.clip(np.array([74, 96, 172]) + (n_[:, :, None] - .5) * np.array([210, 200, 150]), 0, 255).astype("u1")).resize((620, 190), Image.LANCZOS); AT.paste(sh, (0, 834))
D.rectangle([0, 780, 619, 834], fill=(198, 52, 46)); fit("NORWOOD FOOTBALL CLUB", (14, 794, 330, 820), "impact.ttf", (30, 34, 72)); fit("Est. 1878", (344, 798, 420, 820), "arialbd.ttf", (30, 34, 72)); fit("NORWOOD", (210, 890, 340, 930), "impact.ttf", (226, 230, 240))
D.ellipse([384, 784, 560, 960], fill=(30, 36, 84)); D.arc([384, 784, 560, 960], 90, 300, (212, 58, 44), 14); horse(404, 800, 150, (212, 58, 44)); D.polygon([(330, 1010), (380, 944), (619, 900), (619, 1000), (420, 1023), (330, 1023)], fill=(226, 228, 236)); D.polygon([(340, 1006), (384, 952), (619, 908), (619, 960)], fill=(30, 36, 84))
im = Image.new("L", (260, 60)); f = ImageFont.truetype(FN + "impact.ttf", 58); b = f.getbbox("REDLEGS"); im = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(im).text((-b[0], -b[1]), "REDLEGS", 255, f); im = im.resize((216, 46), Image.LANCZOS).rotate(10.5, expand=True); AT.paste(Image.new("RGB", im.size, (222, 62, 46)), (394, 906), im)
D.polygon([(0, 1006), (330, 1006), (330, 1023), (0, 1023)], fill=(198, 52, 46)); D.polygon([(420, 1004), (619, 968), (619, 1023), (420, 1023)], fill=(30, 36, 84)); fit("FORTIS IN PROCELLA", (434, 1002, 606, 1018), "arialbd.ttf", W_)
S_FOR = cell(620, 780, 800, 1024, (198, 52, 46)); fit("FORTIS", (634, 830, 786, 890), "impact.ttf", (30, 34, 72)); fit("IN PROCELLA", (640, 902, 780, 930), "impact.ttf", (30, 34, 72)); D.rectangle([620, 960, 799, 1023], fill=(30, 36, 84))
k.paint("nf_signs", tex=png(AT), rough=.75)
def face(c, a, b_, y0, y1, node="yard_boards", m="nf_signs"):
    """A picture cell on the upright face from plan point a (its left end as seen) to b_."""
    V = quad((a[0], y0, a[1]), (b_[0], y0, b_[1]), (b_[0], y1, b_[1]), (a[0], y1, a[1])); k.add(m, V, quad((c[0], c[3]), (c[2], c[3]), (c[2], c[1]), (c[0], c[1])), node)
def board(a, b_, y0, y1, node="yard_boards", c=None, m="nf_dark", t=.12, facem=None):
    """A board t thick whose front runs from a to b_ (left to right as the oval sees it), with its picture just clear of the front."""
    a, b_ = np.asarray(a, float), np.asarray(b_, float); d = (b_ - a) / np.linalg.norm(b_ - a); n_ = np.array([-d[1], d[0]]); n_ = n_ if n_ @ (a + b_) < 0 else -n_; mid = (a + b_) / 2 - n_ * t / 2
    k.add(m, box((mid[0], (y0 + y1) / 2, mid[1]), (d[0] * np.linalg.norm(b_ - a) / 2, 0, d[1] * np.linalg.norm(b_ - a) / 2), (0, (y1 - y0) / 2, 0), (n_[0] * t / 2, 0, n_[1] * t / 2)), node=node)
    if c is not None: face(c, a + n_ * .012, b_ + n_ * .012, y0, y1, node)
    if facem: face((0, 0, 1, 1), a + n_ * .012, b_ + n_ * .012, y0, y1, node, facem)
    return n_
def posts(a, b_, n, y1, m, r=.09, back=.2, node="yard_boards", foot=None):
    a, b_ = np.asarray(a, float), np.asarray(b_, float); d = (b_ - a) / np.linalg.norm(b_ - a); n_ = np.array([-d[1], d[0]]); n_ = n_ if n_ @ (a + b_) < 0 else -n_
    for f in np.linspace(.03, .97, n): p = a + (b_ - a) * f - n_ * back; y = (L.at(p[0], p[1], True)[0] if foot is None else foot) - .25; k.add(m, beam((p[0], y, p[1]), (p[0], y1, p[1]), r * 2), node=node)
lerp = lambda a, b_, f: tuple(np.asarray(a) + (np.asarray(b_) - np.asarray(a)) * f)

# north: salounge suites with the plain black board beside it, the Robin Hood Hotel's, the match's hired screen, the fence banners, the hut's name board
A, B = (4.0, -106.0), (21.4, -106.0); m_ = lerp(A, B, .46); board(A, m_, 2.8, 5.35, c=S_SAL); board(m_, B, 2.8, 5.35, m="nf_black"); posts(A, B, 4, 5.2, "nf_white", .10)
A, B = (26.0, -105.6), (34.4, -105.6); board(A, B, 3.5, 6.15, c=S_ROB, m="nf_white"); posts(A, B, 2, 6.0, "nf_white", .11)
A, B = (36.9, -94.8), (45.3, -91.9); board(A, B, 3.9, 8.9, "led_wall", t=.35, facem="scoreboard_n"); posts(A, B, 4, 8.6, "nf_dark", .07, .5, "led_wall"); d = np.array([B[0] - A[0], B[1] - A[1]]); d /= np.linalg.norm(d)
for f in (.03, .34, .66, .97): p = np.asarray(lerp(A, B, f)); q = p + np.array([d[1], -d[0]]) * 2.2; y = L.at(q[0], q[1], True)[0]; k.add("nf_dark", beam((p[0], 7.4, p[1]), (q[0], y, q[1]), .09), node="led_wall")
def along(a, b_, y0, h, c):
    y0 = max(y0, max(L.at(*lerp(a, b_, f), True)[0] for f in (0, .5, 1)) + .12); board(a, b_, y0, y0 + h, c=c, m="nf_white", t=.03); posts(a, b_, 4, y0 + h, "nf_galv", .03, .06)
along((35.6, -100.9), (44.6, -96.2), 1.6, 1.2, S_COOP); along((47.6, -93.6), (52.6, -89.2), 1.85, 1.25, S_COV)
board((-9.35, -97.32), (-1.05, -97.32), 2.05, 2.58, "north_hut_sign", S_WOOD, t=.06)

# the scoreboard: steel legs, the lower board, the dark figures' panels between a left column and the header
A, B = np.array([55.7, -73.6]), np.array([64.3, -64.4]); P_ = lambda f: tuple(A + (B - A) * f)
board(P_(0), P_(1), 2.7, 7.32, "scoreboard_frame", m="nf_steel", t=.7); n_ = np.array([-1, 1]) / 2 ** .5; o = n_ * .03; q = lambda f: tuple(np.asarray(P_(f)) + o); node = "scoreboard_frame"
face(S_COV, q(0), q(.185), 6.62, 7.28, node); face(S_HEAD, q(.19), q(1), 6.62, 7.28, node); board(q(0), q(.185), 5.72, 6.56, node, m="nf_white", t=.03); o = n_ * .09; board(q(.02), q(.165), 5.86, 6.42, node, m="nf_black", t=.05); o = n_ * .03; face(S_IWS2, tuple(np.asarray(q(0))), q(.185), 4.62, 5.68, node)
face((0, 0, 1, 1), q(.36), q(.985), 4.12, 6.56, node, "scoreboard_n"); board(q(.19), q(.355), 4.12, 6.56, node, m="nf_black", t=.03); board(q(0), q(.185), 4.12, 4.56, node, m="nf_dark", t=.03); o = n_ * .06; face(S_LAB1, q(.195), q(.35), 5.62, 5.92, node); face(S_LAB2, q(.195), q(.35), 4.92, 5.22, node)
o = n_ * .12; board(q(.0), q(.245), 2.72, 4.02, node, m="nf_dark", t=.1); board(q(.25), q(1.03), 2.72, 4.02, node, S_BANK, t=.1)
for f in np.linspace(.04, .96, 6):
    for bk in (.05, .62): p = np.asarray(P_(f)) - n_ * bk; y = L.at(p[0], p[1], True)[0]; k.add("nf_steel", beam((p[0], y - .2, p[1]), (p[0], 2.75, p[1]), .14), node=node)
    p = np.asarray(P_(f)) - n_ * .7; r_ = p - n_ * 1.9; y = L.at(r_[0], r_[1], True)[0]; k.add("nf_steel", beam((p[0], 5.6, p[1]), (r_[0], y, r_[1]), .1), node=node)

def shed(a, b_, depth, y1, m, node, roof=None, y0=None):
    """A plain walled box whose front runs a to b_."""
    a, b_ = np.asarray(a, float), np.asarray(b_, float); d = b_ - a; l = np.linalg.norm(d); d /= l; n_ = np.array([-d[1], d[0]]); n_ = n_ if n_ @ (a + b_) < 0 else -n_; c = (a + b_) / 2 - n_ * depth / 2; y0 = L.at(c[0], c[1])[0] - .3 if y0 is None else y0
    k.add(m, box((c[0], (y0 + y1) / 2, c[1]), (d[0] * l / 2, 0, d[1] * l / 2), (0, (y1 - y0) / 2, 0), (n_[0] * depth / 2, 0, n_[1] * depth / 2)), node=node)
    if roof: k.add(roof, box((c[0], y1 + .04, c[1]), (d[0] * (l / 2 + .08), 0, d[1] * (l / 2 + .08)), (0, .04, 0), (n_[0] * (depth / 2 + .08), 0, n_[1] * (depth / 2 + .08))), node=node)
    return n_, d
# the green bar with its red Coopers board, the green container beside it, the long green wall with the black strip and the club's signs
a, b_ = np.array([65.4, -61.6]), np.array([67.6, -57.6]); n_, d = shed(a, b_, 2.4, 3.55, "nf_green", "east_bar", "nf_green"); o = lambda f, e=.02: tuple(a + (b_ - a) * f + n_ * e); face((0, 0, 1, 1), o(.08), o(.62), 1.75, 2.85, "east_bar", "nf_black"); board(o(-.03, .16), o(1.03, .16), 3.5, 4.2, "east_bar", S_COOK, t=.14)
for f in (.08, .62): k.add("nf_galv", beam((*o(f, .02)[:1], 2.85, o(f, .02)[1]), (o(f, 1.0)[0], 2.75, o(f, 1.0)[1]), .04), node="east_bar")
V = quad((o(.06)[0], 2.88, o(.06)[1]), (o(.64)[0], 2.88, o(.64)[1]), (o(.64, 1.1)[0], 2.78, o(.64, 1.1)[1]), (o(.06, 1.1)[0], 2.78, o(.06, 1.1)[1])); k.add("nf_green", V, node="east_bar"); k.add("nf_galv", beam((o(.06, .16)[0], 1.75, o(.06, .16)[1]), (o(.64, .16)[0], 1.75, o(.64, .16)[1]), .3, .05), node="east_bar")
a, b_ = np.array([67.3, -57.2]), np.array([67.6, -54.4]); shed(a, b_, 2.4, 3.15, "nf_green", "east_container", "nf_green")
a, b_ = np.array([67.3, -54.2]), np.array([68.75, -37.5]); n_, d = shed(a, b_, 1.6, 3.2, "nf_green", "east_wall", "nf_roof"); o = lambda f, e=.02: tuple(a + (b_ - a) * f + n_ * e)
for i in range(1, 7): k.add("nf_dark", beam((o(i / 7)[0], .6, o(i / 7)[1]), (o(i / 7)[0], 3.18, o(i / 7)[1]), .05, .03), node="east_wall")
board(o(.004, .16), o(.615, .16), 3.28, 4.05, "east_strip", m="nf_white", t=.12); board(o(.012, .19), o(.607, .19), 3.35, 3.98, "east_strip", m="nf_black", t=.05); board(o(.625, .16), o(.99, .16), 3.28, 4.05, "east_strip", m="nf_white", t=.12); board(o(.633, .19), o(.982, .19), 3.35, 3.98, "east_strip", m="nf_black", t=.05)
for f0, f1, c in ((.245, .39, S_NWS), (.405, .545, S_KNI), (.565, .73, S_BAN2)): board(o(f0, .06), o(f1, .06), 1.6, 3.02, "east_wall", c, m="nf_white", t=.04)

# the hall's west front: a flat wall 6.4 m high carrying the two big pictures, a roof behind it with the air plant standing on it, the hall's gable set back
print("hall doors out", k.drop("town_shed", "panel_black"), k.drop("town_shed", "steel_dark"), k.drop("town_shed", "alu")); back = 72.6
for m in ("corr_bluegrey", "fascia_cream", "roof_zinc"): k.bend("town_shed", m, lambda W: np.c_[np.where((W[:, 0] < 72.4) & (W[:, 2] < -13), W[:, 0] + (back - 69.0), W[:, 0]), W[:, 1:]])
xw, z0, z1 = 68.6, -37.4, -13.7
k.add("nf_grey", box((xw + .13, 3.05, (z0 + z1) / 2), (.13, 0, 0), (0, 3.35, 0), (0, 0, (z1 - z0) / 2)), node="hall_front")
for z in (z0 + .1, z1 - .1): k.add("nf_grey", box(((xw + back + .3) / 2, 2.85, z), ((back + .3 - xw) / 2, 0, 0), (0, 3.15, 0), (0, 0, .1)), node="hall_front")
k.add("nf_roof", box(((xw + back + .3) / 2, 5.75, (z0 + z1) / 2), ((back + .1 - xw) / 2, 0, 0), (0, .08, 0), (0, 0, (z1 - z0) / 2 - .1)), node="hall_front"); zs = z0 + 9.75
face(S_CAN, (xw - .015, z0), (xw - .015, zs), .95, 6.36, "hall_front"); face(S_IWS, (xw - .015, zs), (xw - .015, z1), .95, 6.36, "hall_front")
for z, w, h in ((-26.6, .8, 1.35), (-24.4, .8, 1.35), (-21.6, 1.0, 1.7), (-18.4, .75, 1.3), (-16.2, .9, 1.1)): k.add("nf_plant", box((70.6, 5.83 + h / 2 + .15, z), (.75, 0, 0), (0, h / 2, 0), (0, 0, w)), node="hall_plant"); k.add("nf_dark", box((70.6, 5.9, z), (.6, 0, 0), (0, .08, 0), (0, 0, w * .8)), node="hall_plant"); k.add("nf_dark", tube((70.6, 5.99 + h, z), (70.6, 6.04 + h, z), .42, n=14), node="hall_plant")

# ---------------------------------------------------------------- 3. the Wolf Blass Community Centre's corner beside the Western Stand
k.move("wbcc_roof", "render_white", None, "nf_edge"); F0, F1 = np.array([-42.84, 71.08]), np.array([-50.35, 45.4]); d = (F1 - F0) / np.linalg.norm(F1 - F0); n_ = np.array([-d[1], d[0]]); n_ = n_ if n_[0] > 0 else -n_
FONT = ImageFont.truetype(FN + "times.ttf", 400)
def letters(text, h, start, width, y, m, node, t=.06):
    """Letters cut out of a sheet t thick, h high, standing on the line F0..F1 from `start` metres on (seen from the oval they run left to right)."""
    from PIL import ImageFilter; import cv2
    b = FONT.getbbox(text); im = Image.new("L", (b[2] - b[0] + 20, b[3] - b[1] + 20)); ImageDraw.Draw(im).text((10 - b[0], 10 - b[1]), text, 255, FONT, stroke_width=6); a = np.asarray(im); s_ = h / a.shape[0]; sx = width / a.shape[1]
    cs, hi = cv2.findContours((a > 127).astype("u1"), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); sh = []; P3 = lambda p, e: np.array([F0[0] + d[0] * (start + p[0] * sx) + n_[0] * e, y + h - p[1] * s_, F0[1] + d[1] * (start + p[0] * sx) + n_[1] * e])
    for i, c in enumerate(cs):
        if hi[0][i][3] >= 0: continue
        c = cv2.approxPolyDP(c, 3.0, True)[:, 0]; hs = []; j = hi[0][i][2]
        while j >= 0:
            q = cv2.approxPolyDP(cs[j], 3.0, True)[:, 0]
            if len(q) > 2: hs.append(q)
            j = hi[0][j][0]
        if len(c) < 3: continue
        w = Polygon(c, hs).buffer(0)
        for r in polys(shapely.constrained_delaunay_triangles(w)): sh.append([P3(p, .05 + t) for p in np.array(r.exterior.coords)[:3]])
        for ring in [c] + hs:
            for p, q_ in zip(ring, np.roll(ring, -1, 0)): sh.extend(quad(P3(p, .05), P3(q_, .05), P3(q_, .05 + t), P3(p, .05 + t)))
    k.add(m, np.array(sh), node=node); print("letters", len(sh))
letters("WOLF BLASS COMMUNITY CENTRE", .56, 8.2, 16.4, 9.30, "nf_letter", "wbcc_name")
# the side toward the grandstand is dark glass between dark bars, as the front (photo 23), not a black wall
S0, S1, S2 = np.array([-45.3, 70.5]), np.array([-48.0, 73.4]), np.array([-57.6, 84.0])
for a, b_, m in ((S0, S1, 1), (S1, S2, 5)):
    e = (b_ - a) / np.linalg.norm(b_ - a); u = np.array([-e[1], e[0]]); u = u if u @ np.array([1, 1]) > 0 else -u; a2, b2 = a + u * .03, b_ + u * .03
    k.add("nf_glassd", quad((a2[0], 4.75, a2[1]), (b2[0], 4.75, b2[1]), (b2[0], 9.25, b2[1]), (a2[0], 9.25, a2[1])), node="wbcc_side"); k.add("nf_red", box(((a2 + b2)[0] / 2, 4.5, (a2 + b2)[1] / 2), ((b2 - a2)[0] / 2, 0, (b2 - a2)[1] / 2), (0, .22, 0), (u[0] * .05, 0, u[1] * .05)), node="wbcc_side")
    for i in range(m + 1): p = a2 + (b2 - a2) * i / m; k.add("nf_edge", beam((p[0], 4.7, p[1]), (p[0], 9.28, p[1]), .08, .1), node="wbcc_side")
    for y in (4.78, 7.0, 9.2): k.add("nf_edge", beam((a2[0], y, a2[1]), (b2[0], y, b2[1]), .08, .1), node="wbcc_side")
# the Western Stand runs on to the glass (photo 23 and the aerial: no gap), its last bay with seats, its roof's edge dark
for n in ("ws_body", "ws_rake", "ws_roof", "ws_ends", "ws_back", "ws_boxes", "ws_cols", "ws_rail"): k.bend(n, "", lambda W: W + np.array([.2, 0, 3.6]) * (W[:, 2:] > (42.6 if n in ("ws_cols",) else 43.2)))
k.move("ws_roof", "fascia_cream", None, "nf_edge"); k.move("ses_posts", "timber_cream", None, "nf_buff")
f = "/seats_seat_nw_teal.bin"; S = np.fromfile(BASE + f, "<f4").reshape(-1, 12); new = []
for y in np.unique(S[:, 7].round(2)):
    r = S[(np.abs(S[:, 7] - y) < .02) & (S[:, 3] < -55) & (S[:, 11] > 30) & (S[:, 11] < 44.5)]; r = r[np.argsort(-r[:, 11])]
    if len(r) > 1: st = r[0, [3, 11]] - r[1, [3, 11]]; new += [np.r_[r[0, :3], r[0, 3] + st[0] * j, r[0, 4:11], r[0, 11] + st[1] * j] for j in range(1, 8)]
np.concatenate([S, np.array(new, "<f4")]).astype("<f4").tofile(OUT + f); print("seats added", len(new))
# the club's mural across the north half of the ground floor, and its short return
G0, G1 = np.array([-45.3, 70.5]), np.array([-52.0, 47.6]); e = (G1 - G0) / np.linalg.norm(G1 - G0); u = np.array([-e[1], e[0]]); u = u if u[0] > 0 else -u; a, b_ = G0 + (G1 - G0) * .53 + u * .16, G1 + u * .16
board(a, b_, .02, 4.28, "wbcc_mural", S_MUR, t=.1); board(b_ + e * .02, b_ + e * .02 + np.array([-1.9, .55]), 1.6, 4.1, "wbcc_mural", S_FOR, t=.08)

# the south-west tower stood through the centre's roof; photos 01, 02, 03 and 23 and the aerial put it out on the apron in front of the grandstand, facing the middle
TW = np.array([-40.5, 75.3]); th = np.arctan2(*TW[::-1]) - np.arctan2(64.5, -47.0); ct, st = np.cos(th), np.sin(th)
k.bend("arena_tower_sw", "", lambda W: np.c_[(W[:, 0] + 47) * ct - (W[:, 2] - 64.5) * st + TW[0], W[:, 1], (W[:, 0] + 47) * st + (W[:, 2] - 64.5) * ct + TW[1]])
# Ozora's strip on the grandstand's, the north-east and the north-west tower (photos 23, 24, 02 and 40)
for (x, z) in ((54.0, -59.3), (-57.0, -54.5), tuple(TW)):
    t = np.array([-x, -z]) / np.hypot(x, z); e = np.array([-t[1], t[0]]); c = np.array([x, z]) + t * .56
    a, b_ = c - e * .32, c + e * .32; b_, a = (a, b_) if np.cross(np.r_[b_ - a, 0], np.r_[t, 0])[2] < 0 else (b_, a); face(S_OZ, a, b_, 1.6, 5.5, "tower_strip"); 
# trees standing in the boards, the fence and the hall moved clear; the spreading tree by the Covino board and scoreboard (photo 24, January 02, the aerial)
def moved(name, table):
    t = np.fromfile(BASE + "/" + name, "<f4").reshape(-1, 5)
    t0 = t.copy()
    for (x, z), new in table: i = np.flatnonzero(np.hypot(t0[:, 0] - x, t0[:, 1] - z) < .1); assert len(i) == 1, (x, z); t[i[0], :len(new)] = new
    t.tofile(OUT + "/" + name)
# the row along the car park: each trunk where number 17's camera sees it, its height off the same photo (old place, new place with height and crown); the eighth had no tree
ROW = [((-50.7, 131.9), (-53.0, 132.0, 8.8, 3.1)), ((-44.7, 131.7), (-47.1, 132.1, 8.9, 3.1)), ((-38.7, 131.4), (-41.4, 132.2, 8.9, 3.15)), ((-32.9, 131.2), (-35.7, 132.4, 7.9, 3.15)), ((-27.0, 131.0), (-29.7, 132.2, 8.4, 3.1)), ((-20.5, 130.5), (-23.9, 132.1, 8.1, 3.1)), ((-14.8, 130.4), (-18.3, 132.0, 7.8, 3.0)), ((-8.5, 137.5), (-8.6, 136.7, 6.9, 2.7)), (None, (-13.1, 133.0, 7.9, 2.9))]
moved("trees.bin", [((41.5, -85.5), (51.7, -86.0, 11.5, 7.2)), ((44.5, -80.5), (57.4, -80.2, 8.5, 3.4)), ((14.5, -106.5), (14.5, -109.8)), ((2.5, -107.5), (2.5, -110.2)), ((69.5, -4.5), (68.4, 3.0)), ((73.5, -35.5), (73.5, -40.2)),
    ((82.5, -6.5), (74.6, 14.0)), ((92.5, -21.5), (95.4, -22.4)),      # the yard: none stands on its bare ground or its sheds
    # the Memorial Gardens: a row of seven along the car park, nine metres tall (photo January 17), open lawn round the rotunda, the two broad trees east of it, the canopies along Edward Street and The Parade
    *[(o_, n_) for o_, n_ in ROW if o_],
    ((-42.5, 139.5), (-9.2, 143.5, 13.0, 5.0)), ((-12.5, 153.5), (-7.2, 154.2, 9.5, 4.1)), ((-39.5, 150.5), (3.5, 127.0, 10.0, 4.5)), ((-34.5, 158.5), (-4.5, 128.0, 10.0, 4.4)), ((-25.5, 155.5), (9.5, 137.0, 9.0, 3.6)), ((-34.5, 137.5), (-57.0, 136.5, 8.5, 3.3)), ((-34.5, 143.5), (-57.5, 141.0, 9.0, 3.6)), ((-18.5, 136.5), (-1.5, 134.5, 9.0, 3.9)),
    ((-48.5, 145.5), (-54.5, 149.5)), ((-49.5, 151.5), (-46.0, 157.5, 9.5, 3.9)), ((-24.1, 161.1), (-21.5, 166.8, 11.0, 4.6)), ((-18.0, 160.3), (-12.5, 163.5, 10.0, 3.8)), ((-38.6, 165.0), (-44.0, 167.5, 13.0, 5.2)), ((-20.5, 120.5), (3.2, 133.5, 8.0, 3.4)), ((-33.5, 118.5), (10.5, 129.0, 9.0, 3.6))])
# their leaves yellow-green (number 17: 111, 103, 57), and under each crown a second, lower one, so the leaves start at 2.6 m and all but meet the next tree's
t = np.fromfile(OUT + "/trees.bin", "<f4").reshape(-1, 5); c = np.fromfile(BASE + "/trees_col.bin", "<f4").reshape(-1, 3); assert len(t) == len(c); rr_ = np.random.default_rng(17); more, tint = [], []
for o_, n_ in ROW:
    q = np.array([.180, .172, .048]) * rr_.uniform(.9, 1.1) * rr_.uniform(.96, 1.04, 3)
    if o_: m_ = np.hypot(t[:, 0] - n_[0], t[:, 1] - n_[1]) < .1; assert m_.sum() == 1; c[m_] = q
    else: more.append([*n_, .4]); tint.append(q)
    more.append([n_[0], n_[1], min(6.4, n_[2] - .9), n_[3] - .35, rr_.uniform(0, .95)]); tint.append(q * .94)
np.concatenate([t, np.array(more, "<f4")]).astype("<f4").tofile(OUT + "/trees.bin"); np.concatenate([c, np.array(tint, "<f4")]).astype("<f4").tofile(OUT + "/trees_col.bin")
moved("gums.bin", [((81.5, -34.5), (82.5, -40.0)), ((89.5, -30.5), (91.5, -40.5))])
# the Norfolk Island pine by the north-west tower, the tallest thing on the skyline of photos 02, 24 and 40: its place is where the three lines of sight
# cross (within half a metre), its height the same off 02 and 40; branches in whorls, the crown's outline and its two gaps read off 02 and 24
k.paint("nf_pine", (60, 72, 45), .95); k.paint("nf_pine_tip", (78, 90, 56), .95); k.paint("nf_trunk", (86, 74, 62), .95)
R_ = np.random.default_rng(7); PX, PZ, PH = -63.8, -52.0, 32.7; py = float(L.at(PX, PZ, True)[0]); hs = [4.2, 6, 10, 15, 19.6, 20.6, 22, 24, 25, 27, 29.5, 31.2, 32.3]; rs_ = [4.4, 5.6, 5.5, 5.0, 4.3, 3.2, 3.8, 4.3, 3.0, 3.4, 2.3, 1.7, .7]
k.add("nf_trunk", tube((PX, py - .3, PZ), (PX, py + PH - .6, PZ), .48, .05, 9), node="pine")
T1, T2 = [], []; y = 4.2; w = 0
while y < PH - .3:
    r0 = np.interp(y, hs, rs_); n = 7 if y < 28 else 6
    for i in range(n):
        a = 2 * np.pi * (i + .5 * (w % 2)) / n + R_.normal(0, .12); r1 = r0 * R_.uniform(.78, 1.08); d = np.array([np.cos(a), 0, np.sin(a)]); e = np.array([-d[2], 0, d[0]]); y0 = py + y + R_.uniform(-.18, .18); lean = .34 if y > 29 else .02
        if y < 10.6 and d[2] > 0: r1 = min(r1, 2.0 / d[2])      # cut back clear of the stand's end wall and roof, and of the heads on its stair
        if (y < 6.4 and d[2] > .1) or r1 < .5: continue
        P_ = lambda t: np.array([PX, y0, PZ]) + d * r1 * t + np.array([0, r1 * (lean * t - .30 * t + .34 * t ** 3), 0])      # it leaves the trunk level, sags, and turns up at the tip
        m = 9 if r1 > 2.5 else 5; ts = np.linspace(.12, 1, m + 1); wd = lambda t: r1 * .19 * np.sin(np.pi * min(1, t * .8 + .12)) ** .7 + .04
        for j in range(m):
            p, q = P_(ts[j]), P_(ts[j + 1]); c = (p + q) / 2; wj = wd((ts[j] + ts[j + 1]) / 2)
            for sgn in (-1, 1): (T2 if j > m - 3 else T1).append([p, q, q + e * sgn * wj * R_.uniform(.8, 1.2) + d * .16 * r1 / 4 + [0, .10, 0]]); T1.append([p, q, c + e * sgn * wj * .55 + [0, .22, 0]])      # the leafy sprays either side, their tips forward and up
            T1.append([p - [0, .05, 0], q - [0, .05, 0], c + [0, .26, 0]])
    y += R_.uniform(.52, .74) * (1.0 if y < 29 else .75); w += 1
k.add("nf_pine", np.array(T1), node="pine"); k.add("nf_pine_tip", np.array(T2), node="pine"); print("pine", len(T1) + len(T2))

# ---------------------------------------------------------------- 6. the Wolf Blass front and the back of the Western Stand (photo 23; its camera solved off the front's four corners and the stand's eight columns to 4 px)
def tint(rows, n=64): return np.repeat(np.array([[np.interp(i / (n - 1), [r[0] for r in rows], [r[1][c] for r in rows]) for c in range(3)] for i in range(n)])[:, None, :], 8, 1)
k.paint("nf_glassf", tex=png(tint([(0, (112, 134, 136)), (.10, (140, 160, 164)), (.2, (186, 204, 210)), (.7, (192, 209, 213)), (1, (182, 198, 200))])), rough=.12); k.paint("nf_soffit", (172, 168, 148), .8)
k.paint("nf_paneg", (150, 148, 138), .85); k.paint("nf_head", (206, 198, 170), .85); k.paint("nf_beam", (142, 138, 126), .7)
up_ = lambda a, b_, y0, y1, m, node: k.add(m, quad((a[0], y0, a[1]), (b_[0], y0, b_[1]), (b_[0], y1, b_[1]), (a[0], y1, a[1])), quad((0, 1), (1, 1), (1, 0), (0, 0)), node)
MUL = (0.0, 0.075, 0.168, 0.262, 0.353, 0.448, 0.542, 0.636, 0.725, 0.815, 0.91, 1.0)      # the uprights, as shares of the front from its south end
F0, F1, F2 = np.array([-45.3, 70.5]), np.array([-52.0, 47.6]), np.array([-57.5, 47.6]); fl = np.linalg.norm(F1 - F0); fe_ = (F1 - F0) / fl
print("front", k.drop("wbcc", "curtain_glass"), k.drop("wbcc", "steel_charcoal")); k.move("wbcc_roof", "underside_dark", None, "nf_soffit")
up_(F0, F1, 4.3, 9.3, "nf_glassf", "wbcc_front"); up_(F1, F2, 4.3, 9.3, "nf_glassf", "wbcc_front")
for f in MUL: p = F0 + fe_ * fl * f; k.add("nf_edge", beam((p[0], 4.3, p[1]), (p[0], 9.3, p[1]), .07, .12), node="wbcc_front")
for y in (4.34, 6.75, 9.26): k.add("nf_edge", beam((F0[0], y, F0[1]), (F1[0], y, F1[1]), .07, .12), node="wbcc_front"); k.add("nf_edge", beam((F1[0], y, F1[1]), (F2[0], y, F2[1]), .07, .12), node="wbcc_front")
for f in np.linspace(.25, 1, 4): p = F1 + (F2 - F1) * f; k.add("nf_edge", beam((p[0], 4.3, p[1]), (p[0], 9.3, p[1]), .07, .12), node="wbcc_front")
p0, p1 = np.array([-45.76, 70.01]), np.array([-52.12, 48.26]); up_(p0, p1, 0, 3.75, "nf_glassd", "wbcc_front")      # under the red band it is dark
# the stand: columns at the back of the seats, a pale beam along their heads, an open walk behind the last row, a brick wall, and rooms with grey fronts and clear glass standing out of it
print("stand's old glass and columns", k.drop("ws_boxes", ""), k.drop("ws_cols", "")); ZS = np.array([-49.04, -2.53, 47.57]); XS = np.array([-68.79, -66.29, -63.49]); LN = lambda d, z: np.array([np.interp(z, ZS, XS) - (d - 8.5), z]); roof_ = lambda d: 8.45 - .0439 * (d + .5); Y0 = 4.48; Z0_, Z1_ = -49.0, 47.5
runs_ = lambda a, b_: [q for q in ((b_, max(a, -2.53)), (min(b_, -2.53), a)) if q[0] > q[1]]
for u, w in runs_(Z0_, Z1_):
    a0, a1, b0, b1 = LN(8.42, u), LN(8.42, w), LN(10.42, u), LN(10.42, w); k.add("concrete", quad((a0[0], Y0, u), (a1[0], Y0, w), (b1[0], Y0, w), (b0[0], Y0, u)), node="ws_boxes")
    V = quad((b0[0], Y0, u), (b1[0], Y0, w), (b1[0], roof_(10.4), w), (b0[0], roof_(10.4), u)); k.add("brick_red", V, quad((0, Y0), (u - w, Y0), (u - w, 8), (0, 8)) / 2.0, "ws_boxes")
    c0, c1 = LN(8.32, u), LN(8.32, w); k.add("nf_beam", beam((c0[0], roof_(8.3) - .17, u), (c1[0], roof_(8.3) - .17, w), .3, .1), node="ws_cols")
def room(z1, z0, pane, dado, glass, head, bars, sides=True):
    """A room from z1 (its south end) to z0: a wall to 5.42, glass to 7.28, a header to the roof."""
    f1, f0, b1, b0 = LN(8.6, z1), LN(8.6, z0), LN(10.4, z1), LN(10.4, z0)
    for a, b_, n in [(f1, f0, bars)] + ([(b1, f1, 1), (f0, b0, 1)] if sides else []):
        up_(a, b_, Y0, 5.42, dado, "ws_boxes"); up_(a, b_, 5.42, 7.28, glass, "ws_boxes"); top = [roof_(8.6 if abs(q[0] - LN(8.6, q[1])[0]) < .2 else 10.4) for q in (a, b_)]
        k.add(head, quad((a[0], 7.28, a[1]), (b_[0], 7.28, b_[1]), (b_[0], top[1], b_[1]), (a[0], top[0], a[1])), node="ws_boxes")
        for f in np.linspace(0, 1, n + 1): p = a + (b_ - a) * f; k.add("nf_edge", beam((p[0], 5.42, p[1]), (p[0], 7.28, p[1]), .05, .07), node="ws_boxes")
        for y in (5.44, 7.26): k.add("nf_edge", beam((a[0], y, a[1]), (b_[0], y, b_[1]), .05, .07), node="ws_boxes")
k.paint("nf_glassr", tex=png(tint([(0, (128, 140, 138)), (1, (150, 160, 156))])), rough=.12)
for z1, z0 in ((19.3, 14.0), (-3.8, -9.3), (-40.9, -46.5)): room(z1, z0, None, "nf_paneg", "nf_glassr", "nf_head", 3)
room(-9.3, -21.3, None, "nf_dark", "nf_glassd", "nf_dark", 6)
for z in 22.35 - 10.21 * np.arange(-2, 7):
    c = LN(8.32, z); k.add("nf_edge", beam((c[0], Y0, z), (c[0], roof_(8.3), z), .16), node="ws_cols")
    for zz in (z, z - 5.1):
        if zz > Z0_ + .3: f, b_ = LN(-.2, zz), LN(10.3, zz); k.add("nf_edge", beam((f[0], roof_(-.2) - .1, zz), (b_[0], roof_(10.3) - .1, zz), .2, .12), node="ws_cols")

# ---------------------------------------------------------------- 7. the gardens' rotunda at its real size (photo January 17, solved with the two cupolas behind it: roof 5.8 m across, steps 8 m) and the two cypresses (January 16, the aerial)
rg = lambda c: (c[:, 0] > -30) & (c[:, 0] < -22) & (c[:, 2] > 138.4) & (c[:, 2] < 146.3)
print("old rotunda", [k.drop("town_front_gardens", m, rg) for m in ("brick_red", "concrete", "timber_white", "roof_red", "underside", "steel_dark")]); GX, GZ = -26.1, 141.1; gy = float(L.at(GX, GZ, True)[0])
def ring_(r, y, n=8, o=np.pi / 8): a = o + 2 * np.pi * np.arange(n) / n; return np.c_[GX + r * np.cos(a), np.full(n, gy + y), GZ + r * np.sin(a)]
def skin(R0, R1, m, tile=None):
    for i in range(len(R0)):
        j = (i + 1) % len(R0); V = quad(R0[j], R0[i], R1[i], R1[j]); w = np.linalg.norm(R0[j] - R0[i]); h = np.linalg.norm(R1[i] - R0[i]); k.add(m, V, quad((0, h), (w, h), (w, 0), (0, 0)) / (tile or 1.0), "gardens_rotunda")
def lid(R, y, m): c = np.array([GX, gy + y, GZ]); k.add(m, np.array([[R[i], c, R[(i + 1) % len(R)]] for i in range(len(R))]), R[:, [0, 2]][np.array([[i, i, (i + 1) % len(R)] for i in range(len(R))])] / 1.84, "gardens_rotunda")
for r, y0, y1 in ((4.3, -.2, .16), (3.9, .16, .32)): skin(ring_(r, y0), ring_(r, y1), "brick_red", 1.84); lid(ring_(r, y1), y1, "brick_red")
post = ring_(2.72, 0)
for i in range(8):
    p, q = post[i], post[(i + 1) % 8]; k.add("nf_cream", beam(p + [0, .3, 0], p + [0, 2.95, 0], .11), node="gardens_rotunda"); k.add("nf_cream", beam(p + [0, 2.82, 0], q + [0, 2.82, 0], .24, .06), node="gardens_rotunda")
    for f0, f1 in ((0, .16), (1, .84)): k.add("nf_cream", beam(p + (q - p) * f0 + [0, 2.2, 0], p + (q - p) * f1 + [0, 2.72, 0], .06), node="gardens_rotunda")
    if i not in (0, 5): k.add("nf_cream", beam(p + [0, 1.25, 0], q + [0, 1.25, 0], .07), node="gardens_rotunda"); [k.add("nf_cream", beam(p + (q - p) * a_ + [0, .42, 0], p + (q - p) * b_ + [0, 1.2, 0], .04), node="gardens_rotunda") for a_, b_ in ((.02, .5), (.5, .02), (.5, .98), (.98, .5))]
skin(ring_(3.12, 2.95), ring_(.5, 4.69), "roof_red"); lid(ring_(3.1, 2.93), 2.93, "nf_cream"); skin(ring_(.52, 4.62), ring_(.34, 4.98), "nf_cream"); skin(ring_(.34, 4.98), ring_(.34, 5.4), "nf_slat"); skin(ring_(.5, 5.38), ring_(.16, 5.8), "roof_red"); skin(ring_(.16, 5.8), ring_(.02, 6.2), "roof_red")
# a pencil pine: a straight narrow column of upright sprays from knee height, widest low down, drawn in to a point (January 2026 number 16's own outline, width by height)
def leaves(n, seed, card, tone=(84, 102, 62)):
    r = np.random.default_rng(seed); W_ = 2 * n; im = Image.new("RGBA", (W_, W_), (0, 0, 0, 0) if card else (24, 32, 20, 255)); d = ImageDraw.Draw(im); m = 90 if card else 5200
    for q in np.linspace(0, 1, m):
        lt = r.uniform(.35, 1.0) * (.55 + .45 * q); col = tuple(int(v) for v in np.array(tone) * lt) + (255,)
        if card: f = r.normal(0, .3); y0_ = r.uniform(.30, 1.0) * W_; x0_ = W_ / 2 + f * y0_ * .12 + (W_ - y0_) * f * .55; a_ = f * 1.1 + r.normal(0, .22); l = W_ * r.uniform(.14, .27)
        else: x0_, y0_ = r.random(2) * W_; a_ = r.normal(0, .3); l = W_ * r.uniform(.035, .085)
        w_ = l * r.uniform(.15, .24); t_ = np.array([np.sin(a_), -np.cos(a_)]); b__ = np.array([t_[1], -t_[0]])
        for ox in ((0,) if card else (-W_, 0, W_)):
            for oy in ((0,) if card else (-W_, 0, W_)):
                p_ = np.array([x0_ + ox, y0_ + oy])
                if card or (-l < p_[0] < W_ + l and -l < p_[1] < W_ + l): d.polygon([tuple(p_ + v) for v in (0 * t_, t_ * l * .4 + b__ * w_, t_ * l, t_ * l * .4 - b__ * w_)], fill=col)
    a = np.asarray(im.resize((n, n), Image.LANCZOS)).copy()
    if card: v = a[..., 3] > 0; a[..., :3][~v] = (40, 50, 30); a[:3, :, 3] = 0; a[:, :3, 3] = 0; a[:, -3:, 3] = 0
    return png(Image.fromarray(a if card else a[..., :3]))
k.paint("nw_cypress", rough=1., tex=leaves(512, 3, False)); k.paint("nw_cypress_tip", rough=1., tex=leaves(256, 4, True), cut=True); k.paint("nw_rose", rough=1., tex=leaves(256, 8, True, (128, 146, 98)), cut=True)
PH_, PR_ = [.035, .055, .13, .22, .32, .42, .52, .62, .72, .80, .88, .95, 1.0], [.012, .040, .052, .058, .058, .055, .052, .048, .042, .031, .017, .009, .001]
print("raised beds out", [k.drop("town_front_gardens", m, lambda c: np.minimum(*[np.hypot(c[:, 0] - x, c[:, 2] - z) for x, z, _ in PINES]) < 2.2) for m in ("sandstone", "timber_dark")])
for x, z, h in PINES:
    y0 = float(L.at(x, z, True)[0]); n = 16; ts = np.r_[.035, .045, np.linspace(.06, .97, 44), 1.0]; aa = 2 * np.pi * np.arange(n) / n; rad = lambda t: h * np.interp(t, PH_, PR_)
    R = np.array([np.c_[np.cos(aa + .5 * (i % 2) * 2 * np.pi / n) * (q := rad(t) * .93 * R_.uniform(.86, 1.1, n)) + x, np.full(n, y0 + t * h) + (R_.normal(0, .05, n) if 1 < i < 45 else 0), np.sin(aa + .5 * (i % 2) * 2 * np.pi / n) * q + z] for i, t in enumerate(ts)]); T, UV_ = [], []
    for i in range(len(ts) - 1):
        o = i % 2; uvp = lambda i_, j_: ((j_ + .5 * (i_ % 2)) * 3 / n, -ts[i_] * h / 1.5)
        for j in range(n):
            j1 = j + 1; a, b_, c_, d_ = (i, j), (i, j1), (i + 1, j), (i + 1, j1)      # two rings half a step apart: the seam between them slants the other way each time
            for tri in (((a, b_, c_), (b_, d_, c_)) if not o else ((a, d_, c_), (a, b_, d_))): V = np.array([R[p][q % n] for p, q in tri]); w_ = np.cross(V[1] - V[0], V[2] - V[0]); u_ = np.array([uvp(*q) for q in tri]); f_ = w_ @ (V.mean(0) - [x, V[:, 1].mean(), z]) < 0; T.append(V[::-1] if f_ else V); UV_.append(u_[::-1] if f_ else u_)
    k.add("nw_cypress", np.array(T), np.array(UV_), "pine"); T, UV_ = [], []
    for t in np.sort(1 - R_.random(620) ** .85)[None][0]:      # loose sprays standing off the column, so its edge is leaves and not a line
        t = .05 + .93 * t; a = R_.uniform(0, 2 * np.pi); d_ = np.array([np.cos(a), 0, np.sin(a)]); e_ = np.array([-d_[2], 0, d_[0]]); r_ = rad(t); sz = R_.uniform(.34, .55) * np.clip(r_ / .5, .35, 1); b0 = np.array([x, y0 + t * h - .3 * sz, z]) + d_ * (r_ * .90); up = Y * sz + d_ * sz * R_.uniform(.06, .3); e_ = (e_ * np.cos(tw := R_.uniform(-.9, .9)) + d_ * np.sin(tw)) * sz * .36
        V = quad(b0 + e_, b0 - e_, b0 - e_ + up, b0 + e_ + up); T.append(V); UV_.append(quad((0, 1), (1, 1), (1, 0), (0, 0)))
    k.add("nw_cypress_tip", np.concatenate(T), np.concatenate(UV_), "pine"); k.add("nf_trunk", tube((x, y0 - .2, z), (x, y0 + .8, z), .17, n=7), node="pine"); T, UV_ = [], []
    for q in range(5):      # the low rose bushes round its foot
        a = 2 * np.pi * (q + .3) / 5 + R_.normal(0, .15); c_ = np.array([x + 1.18 * np.cos(a), y0 + .03, z + 1.18 * np.sin(a)]); hb = R_.uniform(.55, .8)
        for _ in range(26): t = R_.uniform(0, 2 * np.pi); d_ = np.array([np.cos(t), 0, np.sin(t)]); e_ = np.array([-d_[2], 0, d_[0]]); ln = R_.uniform(.05, .75); sz = hb * R_.uniform(.7, 1.05); up = (Y * np.cos(ln) + d_ * np.sin(ln)) * sz; b0 = c_ + d_ * .05; T.append(quad(b0 + e_ * sz * .3, b0 - e_ * sz * .3, b0 - e_ * sz * .3 + up, b0 + e_ * sz * .3 + up)); UV_.append(quad((0, 1), (1, 1), (1, 0), (0, 0)))
    k.add("nw_rose", np.concatenate(T), np.concatenate(UV_), "pine")
g.paint("nw_ring", (206, 196, 140), .9); g.paint("nw_plaque", (74, 72, 70), .7)      # the round plaque in its pale ring, in the middle of the paving (January 2026 number 17, the aerial)
RX, RZ = RING; ry = float(L.at(RX, RZ)[0]) + .052; aa = 2 * np.pi * np.arange(33) / 32; o_ = lambda r: np.c_[RX + r * np.cos(aa), np.full(33, ry), RZ + r * np.sin(aa)]
for i in range(32): g.add("nw_ring", quad(o_(.32)[i], o_(.32)[i + 1], o_(.63)[i + 1], o_(.63)[i]), node="land"); g.add("nw_plaque", np.array([[RX, ry, RZ], o_(.32)[i + 1], o_(.32)[i]]), node="land")
k.save(OUT + "/norwood.glb"); g.save(OUT + "/norwood_land.glb"); shutil.copy(START + "/norwood_backdrop.glb", OUT); shutil.copy(START + "/seats_seat_nw_green.bin", OUT)
