"""Everything round the stands: the path behind the terraces, the red gravel plaza, lawns and their concrete walls, the old stand's bare frames, the striped
ticket booths, the Turner Street gatehouse and its broad steps, the yards and car parks, the east bank. Laid on the very triangles of land the match draws
(GroundModels._ring_mesh), from the satellite picture (x east, z south, metres). land() also writes the shaped terrain.bin and inner.json (the land's inner edge)."""
from parts import *
from field import D, rel, up, P3
from shapely.geometry import LineString, Point, box as rect
from shapely.ops import unary_union
import json
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE))); AS = os.path.join(ROOT, "assets", "grounds", "victoria_park"); L = Polygon; ls = lambda P, w: LineString(P).buffer(w / 2, cap_style=2, join_style=2)
PATH = 2.9                                         # the concrete path behind the terraces
EA = [(304, .0), (308, .06), (313, .33), (332, .30), (342, .12), (373, .12), (379, .5), (382, .72), (396, .74), (403.5, 1.06)]      # the east path's height, by bearing
EI = [(304, .3), (309.9, 1.1), (316.4, 1.6), (326.5, .75), (332.7, .7), (342, .7), (348, .8), (355, 1.6), (361.7, 1.7), (367, 1.7), (373.6, 1.7), (380.3, 2.9), (384.2, 3.3), (390.8, 3.4), (394.8, 5.1), (401, 2.2), (403.5, 1.2)]
EO = [(304, 3.4), (310, 3.8), (316, 4.0), (327, 2.9), (333, 3.2), (341, 3.2), (348.6, 3.5), (355, 3.8), (361.6, 4.0), (366.7, 4.3), (373, 4.6), (380.5, 5.2), (385, 5.9), (392, 6.3), (395.4, 7.5), (402.7, 5.7), (403.5, 5.6)]
f_ = lambda T, t: np.interp(np.where(np.asarray(t, float) < 200, np.asarray(t, float) + 360, t), *zip(*T))
def ypath(t): return np.where((np.asarray(t) > 43.5) & (np.asarray(t) < 303.9), 1.08, f_(EA, t))
YARD = L([(59.5, -42), (63, -42.8), (66.5, -51.5), (69, -54), (72, -77), (57, -76), (57, -72), (61, -66)])      # level beside the Ryder Stand, falling to Abbott Street


# ---------------------------------------------------------------- the land
CX, CZ = 18.4, 17.4      # the centre circle (GroundModels.FIT): the land's heights are measured from it, not from the model's middle


def shape():
    """The survey's 5 m land with the ground's own levels put in: the path behind the terraces, the yards, the forecourts."""
    src = os.path.join(AS, "terrain.bin"); raw = os.path.join(HERE, "..", "terrain", "grids", "victoria_park.npz"); b = open(src, "rb").read(); H = np.frombuffer(b, "f4", 8); n = int(H[2]); g = np.load(raw, allow_pickle=True)["h_cm"] / 100.0; q = (g.shape[0] - n) // 2
    F = g[q:q + n, q:q + n].astype(float); ax = np.arange(n) * H[1] - H[0]; X, N = np.meshgrid(ax, ax); X = X + CX; Zz = CZ - N; near = np.argwhere(np.hypot(X - 18, Zz - 17) < 170)
    for j, i in near:
        x, z = X[j, i], Zz[j, i]; t, k = tk(x, z); y0 = F[j, i]; ss = lambda a, b, v: float(np.clip((v - a) / (b - a), 0, 1)) ** 2 * (3 - 2 * float(np.clip((v - a) / (b - a), 0, 1)))
        if k < -4: F[j, i] = -.4; continue
        if 43.5 <= t <= 169.5: d = D(t); w = ss(d + PATH + 3.5, d + PATH + 13, k); y = 1.0 * (1 - w) + min(y0, 1.3) * w
        elif 169.5 < t < 304: w = ss(9, 15, k); y = min(y0, .75) * (1 - w) + min(y0, .6 if t < 215 else 1.) * w      # under the stands
        else: e = float(f_(EO, t)); w = ss(e + 1.5, e + 9, k); y = (float(ypath(t)) - .06) * (1 - w) + y0 * w
        F[j, i] = y
        if YARD.buffer(3).contains(Point(x, z)): F[j, i] = np.interp(z, [-78, -62, -42], [-.8, -.35, .0])
        if L([(54, 114), (66, 115), (73, 107), (92, 126), (92, 130), (54, 124)]).buffer(1).contains(Point(x, z)): F[j, i] = min(F[j, i], -1.5)
    F = np.round(F * 100).astype("<i2"); open(src, "wb").write(b[:32] + F.tobytes() + b[32 + 2 * n * n:]); return F * .01, float(H[0]), float(H[1]), n


def inner(m=360):
    """Where the match's land starts, by angle about the model's own middle: under the path's outer half, and close behind the terraces' top at the stands."""
    ring = [E(t, D(t) + 1.6) for t in np.arange(44, 169.5, 1.5)] + [E(t, 8.6 if t < 174 else D(t) + .5 if t < 212 else D(t) - .2) for t in np.arange(169.5, 304, 1.5)] + [E(t % 360, (float(f_(EI, t)) + float(f_(EO, t))) / 2) for t in np.arange(304.5, 403.5, 1.5)]
    p = L(ring).buffer(0); o = []
    for a in np.arange(m) * 2 * np.pi / m: s = LineString([(0, 0), (260 * np.cos(a), 260 * np.sin(a))]).intersection(p.exterior); o.append(max(np.hypot(q.x, q.y) for q in ([s] if s.geom_type == "Point" else s.geoms)) + .5)
    return np.array(o)


class Land:
    def __init__(self, rmax=235.0, N=360):
        self.F, self.h, self.s, self.n = shape(); BY = inner(); self.by = BY; a = 2 * np.pi * np.arange(N + 1) / N; r0 = np.r_[BY, BY[0]] - .5; R = r0[:, None] + np.arange(0, rmax - 60, 5.0); X = np.cos(a)[:, None] * R; Zz = np.sin(a)[:, None] * R
        self.y = self.real(X, Zz).ravel(); self.P = np.c_[X.ravel(), Zz.ravel()]; m = R.shape[1]; I = np.arange((N + 1) * m).reshape(N + 1, m); a0, a1, b0, b1 = I[:-1, :-1].ravel(), I[:-1, 1:].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(); self.T = np.concatenate([np.c_[a0, a1, b0], np.c_[a1, b1, b0]])
        self.tri = shapely.polygons(self.P[self.T][:, [0, 1, 2, 0]]); self.tree = shapely.STRtree(self.tri); self.edge = L(np.c_[np.cos(a) * r0, np.sin(a) * r0][:-1]); self.top = {}
    def real(self, x, z):
        F, h, s, n = self.F, self.h, self.s, self.n; px = np.clip((np.asarray(x, float) - CX + h) / s, 0, n - 1.001); py = np.clip((CZ - np.asarray(z, float) + h) / s, 0, n - 1.001); a = px.astype(int); c = py.astype(int); u = px - a; v = py - c
        return F[c, a] * (1 - u) * (1 - v) + F[c, a + 1] * u * (1 - v) + F[c + 1, a] * (1 - u) * v + F[c + 1, a + 1] * u * v - .03
    def plane(self, t): return np.linalg.solve(np.c_[self.P[self.T[t]], np.ones(3)], self.y[self.T[t]])
    def at(self, x, z):
        p = shapely.points(np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float))); i, t = self.tree.query_nearest(p, all_matches=False); o = np.zeros(len(p))
        for a, b in zip(i, t): c = self.plane(b); o[a] = c[0] * p[a].x + c[1] * p[a].y + c[2]
        return o
    def lay(self, w, lift):
        out = []
        for q in polys(w):
            for t in self.tree.query(q, predicate="intersects"):
                for v in polys(self.tri[t].intersection(q)):
                    if v.area < 1e-3: continue
                    c = self.plane(t); r = np.array(v.exterior.coords)[:-1]
                    if not v.interiors and v.convex_hull.area - v.area < 1e-6: R = np.stack([np.repeat(r[:1], len(r) - 2, 0), r[1:-1], r[2:]], 1)
                    else: R = np.array([np.array(e.exterior.coords)[:3] for e in polys(shapely.constrained_delaunay_triangles(v))])
                    a, b = R[:, 1] - R[:, 0], R[:, 2] - R[:, 0]; o = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; R = np.where((o > 0)[:, None, None], R[:, ::-1], R)
                    y = R[:, :, 0] * c[0] + R[:, :, 1] * c[1] + c[2]; y = y + (lift(R[:, :, 0], R[:, :, 1]) if callable(lift) else lift); out.append(np.stack([R[:, :, 0], y, R[:, :, 1]], 2))
        return np.concatenate(out) if out else np.zeros((0, 3, 3))


# ---------------------------------------------------------------- the shapes, first to last: what comes later lies on top
def shapes():
    A = []; add = lambda m, *P: A.append((m, unary_union([p if hasattr(p, "area") else L(p).buffer(0) for p in P]).buffer(0)))
    # the four streets round the block: asphalt kerb to kerb, the pale kerbs, the parking bays square to them, the dashes down the middle (satellite picture)
    N_ = [(-91, -91.5), (-64, -91), (-45, -89), (-30, -87.4), (0, -83.4), (20, -81.2), (40, -79.6), (60, -78), (76, -77), (92, -76)]; N2 = [(93, -93), (60, -96), (40, -97.6), (0, -101), (-40, -103), (-90, -105.5)]
    S_ = [(-112, 103.6), (-97, 105.6), (-60, 110), (-30, 113.4), (0, 116.4), (40, 121.2), (60, 123), (70, 125.8), (90, 127), (107, 127.9), (111, 124.4)]; S2 = [(168, 151), (130, 147), (80, 141.5), (40, 137.5), (0, 133), (-40, 128), (-80, 122), (-119, 117)]
    E_ = [(120.4, 33), (120, 48), (117, 65), (115, 80), (113.4, 100), (111.9, 115), (111, 124.4)]; E2 = [(128.2, 126), (128.6, 115), (130.8, 90), (132.8, 70), (134.4, 45), (135, 33)]
    W_ = [(-91, -91.5), (-94.5, -70), (-97.5, -48), (-101, -30), (-104.4, 0), (-104.6, 20), (-106.4, 35), (-108.2, 50), (-109.6, 70), (-110.8, 80), (-112.6, 95), (-112, 103.6)]; W2 = [(-119, 117), (-119.4, 80), (-117.6, 55), (-115.4, 38), (-112.4, 10), (-110, -12), (-106.6, -40), (-103.6, -62), (-99.6, -92), (-98.6, -106)]
    add("vp_foot", N_ + [(98, -72), (104, -58), (110, -40), (117, -22), (121, -14)] + E_ + S_[::-1] + W_[::-1])
    add("vp_road", N_ + N2, S_ + [(128.2, 126), (140, 131), (168, 134)] + S2, E_ + E2, W_ + W2, [(-98.6, -106), (-90, -105.5), (-91, -91.5), (-99.6, -92)], Point(102.5, -83.5).buffer(11.5)); add("vp_foot", Point(102.5, -81.5).buffer(3.8)); add("vp_kerb", ls(Point(102.5, -81.5).buffer(3.8).exterior.coords, .3))
    for q in (N_, N2, S_, S2, E_, E2, W_, W2, [(128.2, 126), (140, 131), (168, 134)]): add("vp_kerb", ls(q, .32))
    def bays(K, a, b, out, d, w=2.55):
        g = LineString(K); o = []
        for t in np.arange(a, b, w): p, q = np.array(g.interpolate(t).coords[0]), np.array(g.interpolate(t + .5).coords[0]); n = np.array([-(q - p)[1], (q - p)[0]]) / .5 * out; o.append(ls([p, p + n * d], .1))
        return o
    dash = lambda K, a=2.0, b=9.0: [ls([LineString(K).interpolate(t), LineString(K).interpolate(t + a)], .12) for t in np.arange(3, LineString(K).length - 3, b)]
    mid = lambda P, Q, f, n=24: [tuple(np.array(LineString(P).interpolate(u, True).coords[0]) * (1 - f) + np.array(LineString(Q[::-1]).interpolate(u, True).coords[0]) * f) for u in np.linspace(.03, .97, n)]
    A.append(("vp_line_w", unary_union(bays(N_, 66, 158, -1, 5.0) + bays(S_, 16, 48, 1, 5.2) + bays(S_, 54, 90, 1, 5.2) + bays(S_, 96, 132, 1, 5.2) + bays(S_, 142, 178, 1, 5.2) + bays(S_, 190, 212, 1, 5.2) + bays(E_, 12, 26, -1, 4.9) + bays(E_, 30, 84, -1, 4.9) + dash(mid(N_, N2, .62)) + dash(mid(S_[:-1], S2[1:], .62)) + dash(mid(E_, E2, .6)) + dash(mid(W_, W2, .55)))))
    # the block out to its kerbs
    add("vp_foot", [(-88.5, -90), (-64, -90.5), (-45, -88.5), (-30, -87), (0, -83), (20, -80.8), (40, -79.2), (60, -77.6), (76, -76.6), (92, -75.6), (98, -72), (104, -58), (110, -40), (117, -22), (121, -14), (119.5, 28), (119.5, 48), (116.5, 65), (114.5, 80), (113, 100), (111.5, 115), (110.3, 124), (107, 127.5), (90, 126.6), (70, 125.4), (60, 122.6), (40, 120.8), (0, 116), (-30, 113), (-60, 109.6), (-97, 105.2), (-105, 103.8), (-111, 103), (-112.2, 95), (-110.4, 80), (-109.2, 70), (-107.8, 50), (-106, 35), (-104, 20), (-101.5, 0), (-99, -20), (-95, -36), (-92, -50), (-90.5, -62), (-89, -75)])
    # south-west: asphalt forecourt, bed along Lulie Street, the red gravel plaza
    add("vp_pave", [(-104, 40), (-98, 38), (-78, 34), (-72, 37), (-60, 60), (-52, 74), (-56, 82), (-60, 88), (-63, 94), (-81, 96), (-97, 99.8), (-97.5, 103), (-105, 103.5), (-110.7, 102.5), (-111.7, 95), (-109.9, 80), (-108.7, 70), (-107.3, 50), (-105.5, 37)])
    add("vp_bed", [(-104.3, 43.5), (-99.8, 46), (-101, 66), (-102.6, 77), (-107.3, 77), (-107.3, 73), (-105.6, 60)])
    add("vp_gravel", [(-91.5, 38.2), (-78.5, 35.6), (-76.4, 40.5), (-74, 41), (-65.5, 60.5), (-72.5, 65.8), (-79, 68), (-85, 67.5), (-91, 65), (-95, 61), (-96.5, 55), (-96.5, 47), (-94.5, 41.5)])
    add("vp_lawn", [(-79, 80), (-76, 74.5), (-70, 68.5), (-61, 79.5), (-59.5, 81.5), (-64.5, 90), (-70, 91.8), (-80, 92.2)], [(-68.9, 67.3), (-64, 63.8), (-55, 72.5), (-58.5, 79.3)])
    # the nine white stripes from the round lawn to the booths
    for a, b in (((-97, 78), (-109.3, 82.7)), ((-96.6, 80.2), (-109.9, 86.2)), ((-95.6, 82.2), (-110.5, 90)), ((-94.4, 84.2), (-111, 94.2)), ((-93, 86.1), (-111, 98.6)), ((-91.2, 87.7), (-109.6, 101.6)), ((-89.4, 89.1), (-106, 103)), ((-87.4, 90.1), (-101.4, 103)), ((-85.4, 91), (-97.6, 102))): add("vp_line_w", ls([a, b], .62))
    # south: the upper garden behind the path, two planted steps down to Turner Street
    add("vp_mulch", [(-97, 100), (-81, 95.8), (-63, 94), (-60, 88.5), (-56, 82.5), (-46, 93), (-35, 97.5), (-28, 99.5), (-15, 103.8), (7, 107.3), (30, 107.6), (52, 102.5), (54, 109), (52, 119), (40, 117.5), (20, 114.5), (0, 112.7), (-22, 110.6), (-40, 108.4), (-60, 105.8), (-97, 103.4)])
    add("vp_path", [(-55.5, 82), (-49.5, 79), (-20, 91), (0, 96), (20, 97), (45, 93.5), (63, 86), (75, 78), (83, 77), (90, 88), (73.5, 106), (56, 109), (52.5, 109), (51.8, 102.5), (30, 107.5), (7, 107.2), (-15, 103.7), (-29, 99.4), (-38, 96.5), (-48, 90.5)])
    add("vp_gravel", [(-54, 83.4), (-50.3, 80.4), (-44, 84), (-35.6, 89.8), (-38.6, 95.6), (-48, 90)], [(-12.5, 95.8), (7, 98.2), (7, 107), (-12.5, 104.1)], [(33, 97.4), (50.8, 93.7), (51.8, 102.4), (40, 105.4), (33.2, 107)], [(62.5, 101.3), (76.5, 93), (75.6, 90.6), (81, 88.2), (82, 82), (87, 82.6), (89.6, 88), (74.8, 104.6), (70.5, 101), (62.8, 103.4)])
    add("vp_lawn", [(-29.4, 98.4), (-26, 90.4), (-17.6, 94.3), (-15.6, 103.2)], [(10.3, 98.4), (29.6, 98.4), (29.6, 107), (10.3, 107.3)], [(53.5, 93.4), (69.3, 85.6), (72.6, 92.6), (55.6, 101)])
    # south-east: the park, its diagonal path, the round native garden, the forecourt and its white stripes
    add("vp_lawn", [(80.8, 75.4), (89.5, 68.2), (99.5, 55.2), (103, 49), (107, 38), (108.6, 32.3), (119, 33), (118.6, 50), (113, 63.6), (115.5, 66), (113.8, 80), (112.3, 100), (110.6, 122), (106.5, 126.4), (92, 125.6), (76, 110), (92.8, 88), (85, 78.6)])
    add("vp_bed", [(93, 80.6), (100.6, 73.2), (104, 81), (98.5, 83.8)], [(110.6, 40), (118.8, 38), (118.4, 50), (112.8, 58.5), (109, 52)])
    add("vp_asphalt", [(74, 111), (79, 108.8), (103.5, 81.6), (107.5, 81.6), (104, 89.5), (93, 99), (81.5, 111.5), (79, 114)])
    add("vp_gravel", [(78.6, 113.3), (86.6, 104.7), (87.6, 109), (87.8, 114), (89, 122.6)]); add("vp_bed", Point(99.6, 118.6).buffer(10.2))
    add("vp_pave", [(56, 119.6), (70, 114.6), (66.5, 114.8), (73.6, 107), (91.5, 126.4), (70, 125), (57, 122)])
    for a, b in (((73, 108.4), (91.6, 126.6)), ((71.4, 109.8), (82.4, 126)), ((69.6, 111.6), (74.6, 125.6)), ((68, 113.6), (69.6, 125.2)), ((64.4, 119.6), (64.8, 123.8)), ((60.2, 119.8), (60.4, 122.6))): add("vp_line_w", ls([a, b], .55))
    add("vp_path", [(84.6, 79.6), (87, 79.4), (92.4, 87.8), (76.8, 107), (74.4, 105.2), (89.8, 88)])
    # east: gravel along the fence, the grassed bank, bark under the great trees, the way in to the plaza at the end of Bath Street
    add("vp_gravel", [E(t % 360, .2) for t in np.arange(336, 391, 2.)] + [E(t % 360, float(f_(EI, t)) + .1) for t in np.arange(390, 335, -2.)])
    add("vp_lawn", [E(t % 360, float(f_(EO, t))) for t in np.arange(310, 375, 2.)] + [(117.6, 28.2), (116, 14), (115.6, 0), (113.5, -14), (108, -26), (103.5, -34), (93.8, -43), (67.3, -51), (64.2, -43.5)])
    add("vp_bed", [(117.6, 28.2), (116, 14), (115.6, 0), (113.5, -14), (110, -22), (116.4, -21.6), (120.6, -13.6), (119.4, 28)], [(94.6, -42.8), (101.5, -48), (105.6, -50), (109, -40), (113, -28), (116.4, -21.6), (110, -22), (105.6, -33), (106.6, -39)])
    add("vp_path", [(108.3, 28.2), (120.6, 29.6), (120.4, 32.4), (108.4, 31.6)])
    # north-east: the yard beside the Ryder Stand, its drive, the garden of the house on the corner
    add("vp_foot", [(56.5, -76.4), (68.6, -75), (68.6, -70), (57, -70)]); add("vp_oldpave", [(59.6, -41.6), (63.6, -43), (66.8, -51.6), (68.6, -53), (70.5, -62), (72.4, -67.6), (80, -67.8), (80, -72), (74, -72.6), (73.6, -76.6), (69.4, -76.4), (68.6, -69.6), (63.4, -70), (58.6, -52)])
    add("vp_bed", [(69.2, -53.4), (71, -62), (73, -67.4), (80.4, -67.6), (82, -72.4), (92, -74), (97, -71), (103, -56), (105.4, -50.2), (101.5, -48.2), (94.4, -43.4), (67.6, -51.6)])
    # north-west: car parks, drives, planting along Lulie Street
    add("vp_asphalt", [(-87.6, -89), (-64.6, -89), (-64.6, -84), (-70, -78), (-79, -71.4), (-88, -69.6)], [(-88.4, -64), (-80, -61.4), (-73, -58), (-66, -45), (-60, -36), (-84, -34), (-93.6, -34), (-92.6, -46.4), (-89.6, -47.6)], [(-50, -87.4), (-36.4, -86.8), (-36.6, -74.6), (-38.8, -70), (-46, -75)])
    add("vp_drive", [(-63.6, -90.6), (-57.6, -90.6), (-58, -88), (-79, -70.6), (-77.6, -66), (-79.6, -60.6), (-84, -63.4), (-88.6, -64.6), (-88.8, -69.8), (-79.6, -71.2), (-69.8, -78.2), (-64.2, -84)], [(-35.6, -88), (-30.6, -87.6), (-31.4, -76), (-29.2, -62), (-33.6, -66), (-38.4, -70), (-36.4, -74.8)])
    add("vp_bed", [(-86.8, -90), (-64.4, -89.6), (-64.6, -88.4), (-84.6, -89), (-85.4, -78), (-86.4, -70), (-88.4, -70), (-87.8, -80)], [(-90, -63), (-88.6, -63), (-89.4, -48), (-91.6, -48)])
    bay = []
    for i in range(8): x = -83.8 + 2.62 * i; bay.append(ls([(x, -88.6 + .02 * i), (x - .2, -83.6 + .12 * i)], .11))
    bay.append(ls([(-84, -84.8), (-65.6, -82.6)], .11)); bay += [ls([(-84.6, -78.6), (-74, -77.6)], .11), ls([(-85.2, -73.8), (-74.6, -72.8)], .11)]
    for i in range(5): x = -84.6 + 2.62 * i; bay.append(ls([(x, -78.5), (x - .6, -73.4)], .11))
    for i in range(6): z = -62.6 + 2.6 * i; bay.append(ls([(-87.6 - .1 * i, z), (-82.8 - .1 * i, z + .5)], .11))
    for i in range(5): z = -57.6 + 2.7 * i; bay.append(ls([(-77.4 - .1 * i, z), (-72.6 - .1 * i, z + .5)], .11))
    for x in (-41.9, -39.2, -36.9): bay.append(ls([(x, -85.6), (x - .3, -80.4)], .11))
    bay += [ls([(-42, -85.6), (-37, -85.4)], .11), ls([(-42.3, -80.5), (-37.2, -80.2)], .11), ls([(-48.2, -86.6), (-41.4, -78)], .11), ls([(-49.8, -85.2), (-43.2, -77)], .11), ls([(-48.2, -86.6), (-49.8, -85.2)], .11), ls([(-41.4, -78), (-43.2, -77)], .11)]
    A.append(("vp_line_w", unary_union(bay))); return A


def steps(k, G, top, bot, n, m="vp_step", node="outside_steps", nose=None, lo=None):
    """Broad steps from the plan line `top` to the plan line `bot` (same number of points), n risers, their treads level, on the land at each end."""
    top, bot = np.asarray(top, float), np.asarray(bot, float); y1 = float(np.max(G.at(*top.T))) + .06; y0 = (float(np.min(G.at(*bot.T))) + .02) if lo is None else lo; at = lambda f: top + (bot - top) * f
    for j in range(n):
        a, b, y = at(j / n), at((j + 1) / n), y1 - (y1 - y0) * j / n; h = (y1 - y0) / n
        for p, q, r, s in zip(a[:-1], a[1:], b[1:], b[:-1]): k.put(m, quad(up(p, y), up(q, y), up(r, y), up(s, y)), node=node); k.wall("vp_conc_old", s, r, y - h, y, node); nose and k.put(nose, quad(up(s + (p - s) * .22, y + .006), up(r + (q - r) * .22, y + .006), up(r, y + .006), up(s, y + .006)), node="lines")
    for i in (0, -1):
        for j in range(n): k.wall("vp_conc_old", at(j / n)[i], at((j + 1) / n)[i], y0 - .4, y1 - (y1 - y0) * j / n, node)
    return y1, y0


def lowwall(k, G, P, h, w=.4, m="vp_oldwall", node="outside_walls", base=None):
    for a, b in zip(P[:-1], P[1:]):
        a, b = np.asarray(a, float), np.asarray(b, float); n = max(1, int(np.hypot(*(b - a)) / 5)); Q = [a + (b - a) * i / n for i in range(n + 1)]; y = [float(G.at(*q)[0]) for q in Q]
        for p, q, u, v in zip(Q[:-1], Q[1:], y[:-1], y[1:]): d = (q - p) / np.hypot(*(q - p)) * w * .5; k.block(m, p - d * (p is Q[0]), q + d * (q is Q[-1]), w, min(u, v) - .4, u + h, node, y1b=v + h)


def booths(k, G):
    """The 1909 ticket booths: cream weatherboards, a hipped iron roof striped black and white with iron cresting, a striped dome and a pole at each end."""
    C = np.array([-103.9, 94.4]); u = np.array([.585, .811]); v = np.array([.811, -.585]); Q = lambda a, b: C + u * a + v * b; g = float(np.max(G.at(*np.array([Q(a, b) for a in (-7, 7) for b in (-2, 3.6)]).T))) + .03; H = 2.75; nd = "booths"
    def face(a, b, holes, out):      # a wall between plan points with doorways [(s0, s1)] 2.15 high
        a, b = np.asarray(a, float), np.asarray(b, float); W = np.hypot(*(b - a)); f = lambda s: a + (b - a) * s / W; s = 0
        for p, q in [*holes, (W, W)]:
            if p > s + .01: k.wall("vp_weather", f(s), f(p), g - .5, g + H, nd)
            if q > p: k.wall("vp_weather", f(p), f(q), g + 2.15, g + H, nd); i = np.asarray(out, float) * -.5; k.wall("vp_boothdark", f(p), f(p) + i, g - .3, g + 2.15, nd); k.wall("vp_boothdark", f(q), f(q) + i, g - .3, g + 2.15, nd); k.wall("vp_dark", f(p) + i, f(q) + i, g - .3, g + 2.15, nd)
            s = q
    face(Q(-4.9, -1.5), Q(4.9, -1.5), [(.5, 1.6), (3.0, 4.2), (5.4, 6.8), (8.0, 9.2)], -v); face(Q(5.3, 3.4), Q(-5.3, 3.4), [(.8, 1.6), (3.6, 4.35), (6.5, 7.25), (9.2, 9.95)], v); face(Q(-5.3, 3.4), Q(-5.3, -.9), [(1.2, 2.0)], -u); face(Q(5.3, -.9), Q(5.3, 3.4), [], u)
    y0, y1 = g + H, g + 4.45; e = .35; A, B, Cc, Dd = Q(-5.3 - e, -1.5 - e), Q(5.3 + e, -1.5 - e), Q(5.3 + e, 3.4 + e), Q(-5.3 - e, 3.4 + e); R0, R1 = Q(-3.2, .95), Q(3.2, .95)
    n = 16
    for (p, q), (r, s) in (((A, B), (R0, R1)), ((Cc, Dd), (R1, R0))):      # stripes run up the slope
        for i in range(n):
            a, b = i / n, (i + 1) / n; P_ = lambda f: up(p + (q - p) * f, y0); T_ = lambda f: up(r + (s - r) * np.clip((f - .19) / .62, 0, 1), y0 + (y1 - y0) * np.clip(min(f, 1 - f) / .19, 0, 1)); k.put("vp_roof_" + "bw"[i % 2], np.concatenate([quad(P_(a), P_(b), T_(b), T_(a))]), node=nd)
    for p, q, r in ((B, Cc, R1), (Dd, A, R0)):
        for i in range(6):
            a, b = i / 6, (i + 1) / 6; P_ = lambda f: up(p + (q - p) * f, y0)
            k.put("vp_roof_" + "bw"[i % 2], np.array([[P_(a), P_(b), up(r, y1)]]), node=nd)
    for a, b in ((A, B), (B, Cc), (Cc, Dd), (Dd, A)): k.block("vp_boothtrim", a, b, .12, y0 - .16, y0 + .02, nd)
    c = pipe([up(R0, y1 + .04), up(R1, y1 + .04)], .05, n=6); k.add("vp_black", c, node=nd)
    for i in range(27): p = up(R0 + (R1 - R0) * i / 26, y1); k.add("vp_black", tube(p, p + UP * (.34 if i % 2 else .22), .022, .008, n=5), node=nd)
    for y, s, h, x in ((g + 2.50, "VICTORIA PARK", .27, -.5), (g + 2.24, "COLLINGWOOD v", .20, -1.5)): im = words(s, (46, 48, 52), font="arialbd.ttf"); k.sign("vp_b_" + s[:4].lower(), im, up(Q(x, -1.52), y), up(u, 0), h, node="signs")
    for s in (-1, 1):      # the domed ends
        c = Q(s * 6.1, -1.2); a = 1.35; W = [c + u * a * i + v * a * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            p, q = W[i], W[(i + 1) % 4]; o = (p + q) / 2 - c; o = o / np.hypot(*o); face(p, q, [(.85, 1.75)] if (i == 0 or (i == 3 and s < 0) or (i == 1 and s > 0)) else [], o); k.block("vp_boothtrim", p + o * .1, q + o * .1, .16, y0 - .14, y0 + .04, nd)
        N = 16; ang = np.arange(N + 1) * 2 * np.pi / N; prof = [(1.52, 0), (1.47, .35), (1.34, .78), (1.10, 1.22), (.76, 1.58), (.38, 1.82), (.08, 1.94)]
        for i in range(N):
            for (r0, h0), (r1, h1) in zip(prof[:-1], prof[1:]): f = lambda t, r, h: np.array([c[0] + r * np.cos(t), y0 + h, c[1] + r * np.sin(t)]); k.put("vp_roof_" + "bw"[i % 2], quad(f(ang[i], r0, h0), f(ang[i + 1], r0, h0), f(ang[i + 1], r1, h1), f(ang[i], r1, h1)), node=nd)
        k.add("vp_white", tube(up(c, y0 + 1.9), up(c, y0 + 6.3), .055, .03, n=8), node=nd); k.add("vp_white", box(up(c, y0 + 2.0), np.array([.13, 0, 0]), UP * .12, np.array([0, 0, .13])), node=nd)


def gatehouse(k, G):
    """The Turner Street gate: a long low red hipped roof over a dark timber front, and the dark fence each side of it."""
    P = np.array([(56.0, 115.6), (66.2, 116.6), (67.8, 118.2), (66.2, 119.4), (55.9, 118.6)]); A, B, C, Dd = np.array([55.7, 115.2]), np.array([66.9, 116.6]), np.array([66.5, 119.6]), np.array([55.4, 118.8]); g = float(np.min(G.at(*np.array([A, B, C, Dd]).T))); y = g + 2.7; nd = "gatehouse"
    i = lambda p: p + ((A + C) / 2 - p) * .06
    for p, q in ((A, B), (B, C), (C, Dd), (Dd, A)): k.wall("vp_fencedark", i(p), i(q), g - .4, y, nd)
    r0, r1 = (A + Dd) / 2 + (B - A) * .13, (B + C) / 2 - (B - A) * .13; R0, R1 = up(r0, y + 1.0), up(r1, y + 1.0); a, b, c, d = (up(p + (p - (A + C) / 2) * .03, y - .05) for p in (A, B, C, Dd)); k.put("vp_redroof", np.concatenate([quad(a, b, R1, R0), quad(c, d, R0, R1), np.array([[b, c, R1], [d, a, R0]])]), node=nd)
    for L_ in ([(22.2, 114.6), (32, 115.8), (43, 117.4), (55.4, 118.9)], [(66.6, 119.6), (70.2, 117.2), (70.2, 114.6)]):
        for p, q in zip(L_[:-1], L_[1:]): u, v = G.at(*p)[0], G.at(*q)[0]; k.block("vp_fencedark", p, q, .14, min(u, v) - .4, u + 2.1, nd, y1b=v + 2.1)


def frames(k, G):
    """What is left of the R. T. Rush Stand: four steel frames on their own lawn, each a deep beam falling to the north-east on two posts, a post standing on its high end."""
    F = [((-77.9, 72.6), (-71.2, 68.2)), ((-74.1, 77.2), (-67.4, 72.8)), ((-69.9, 81.6), (-63.4, 77.1)), ((-65.6, 86.2), (-59.5, 81.0))]; ys = []; nd = "old_frames"
    for n, (a, b) in enumerate(F):
        a, b = np.array(a), np.array(b); g = float(G.at(*((a + b) / 2))[0]); d = (b - a) / np.hypot(*(b - a)); w = np.array([-d[1], d[0]]); hi, lo = up(a, g + 4.15), up(b, g + 2.95); k.add("vp_steel", beam(hi, lo, .2, .46), node=nd); s = up(w, 0)
        for t, h in ((.52, None), (.985, None)): p = a + (b - a) * t; top = g + 4.15 - 1.2 * t; k.add("vp_steel", beam(up(p, g - .3), up(p, top), .26, .30, s), node=nd)
        k.add("vp_steel", beam(hi + UP * .1, hi + UP * 1.85, .2, .22, s), node=nd); ys.append(up(a + (b - a) * .52, g + 4.15 - 1.2 * .52 + .2))
        if n == 0: im = words("RESERVED SEATS", (206, 208, 210), bg=(34, 36, 40), font="arialbd.ttf"); r = (lo - hi) / np.linalg.norm(lo - hi); c = hi + (lo - hi) * .74; f = np.cross(UP, r); f = -s if np.dot(-s, np.array([1, 0, 1])) > 0 else s; r = r if np.cross(r, UP) @ f > 0 else -r; k.sign("vp_reserved", im, c + f * .105, r, .34, up=np.cross(f, r), node="signs")
    k.add("vp_steel", np.concatenate([beam(p, q, .10, .16) for p, q in zip(ys[:-1], ys[1:])]), node=nd)


def build(k, S):
    k.P("vp_foot", tex=grain((112, 109, 106), .05, [(5, .5), (30, .6), (128, .9)], 256, 81), size=4.0, rough=1.); k.P("vp_bed", tex=grain((134, 112, 88), .14, [(7, .6), (40, .8), (128, 1.)], 256, 83), size=3.0, rough=1.); k.P("vp_mulch", tex=grain((158, 132, 102), .13, [(7, .6), (40, .8), (128, 1.)], 256, 85), size=3.0, rough=1.)
    k.P("vp_oldpave", tex=grain((158, 148, 132), .07, [(4, .8), (30, .8), (128, .8)], 256, 87), size=4.0, rough=1.); k.P("vp_drive", tex=bricks((172, 150, 128), seed=9), size=1.84, rough=1.); k.P("vp_line_w", (216, 214, 206), .95); k.P("vp_boothdark", (70, 74, 80), .8); k.P("vp_boothtrim", (226, 214, 184), .8); k.P("vp_fencedark", tex=boards((40, 40, 42), 128, 6, 89), size=.9, rough=.9)
    k.P("vp_roof_b", tex=ribs((36, 37, 40)), size=.9, rough=.5); k.P("vp_roof_w", tex=ribs((226, 228, 228)), size=.9, rough=.5); k.P("vp_shed", tex=ribs((214, 216, 216)), size=1.52, rough=.7)
    G = Land(); json.dump([round(float(v), 2) for v in G.by], open(os.path.join(HERE, "inner.json"), "w"))
    if os.environ.get("VP_RING"): V = np.c_[G.P[:, 0], G.y, G.P[:, 1]][G.T]; k.P("vp_ring", (150, 150, 150), 1.); k.put("vp_ring", V, node="zz_ring")      # for looking only: the match draws this land itself
    # the path behind the terraces and along the east fence, each with its edge down to the land
    W = np.linspace(43.5, 169.5, 84); k.sweep("vp_path", lambda t, f: E(t, D(t) + .06 + f), W, [(0, 1.10), (PATH, 1.08)], "outside_path"); k.sweep("vp_conc_old", lambda t, f: E(t, D(t) + .06 + PATH), W, [(0, 1.08), (0, .2)], "outside_path")
    W = np.arange(304.4, 403.6, 1.5); ea = lambda t: float(f_(EA, t))
    for t0, t1 in zip(W[:-1], W[1:]):
        a, b, c, d = E(t0, float(f_(EI, t0))), E(t1, float(f_(EI, t1))), E(t1, float(f_(EO, t1))), E(t0, float(f_(EO, t0))); y0, y1 = ea(t0) + .05, ea(t1) + .05
        k.put("vp_path", quad(up(a, y0), up(b, y1), up(c, y1), up(d, y0)), node="outside_path"); k.wall("vp_conc_old", a, b, -.3, y0, "outside_path", y1b=y1); k.wall("vp_conc_old", d, c, y0 - .8, y0, "outside_path", y0b=y1 - .8, y1b=y1)
    # everything laid on the land, each shape cut out of those under it
    A = shapes(); done = L(); out = []
    nopath = unary_union([L([*[E(t, 0) for t in np.arange(43.5, 169.6, 2)], *[E(t, D(t) + PATH) for t in np.arange(169.5, 43.4, -2)]]).buffer(.05), L([E(t % 360, 0) for t in np.arange(0, 360, 2)])]); done = nopath
    for m, w in A[::-1]:
        r = w.difference(done); done = done.union(w.buffer(.004)); r = r.difference(G.edge.buffer(.02))
        if m == "vp_gravel" or r.is_empty: pass
        V = G.lay(r, .05); len(V) and k.put(m, V, node="outside_land")
    # the strip of gravel between the east fence and its path lies on the fence's own kerb level, inside the match's land
    W = np.arange(336, 391, 1.5)
    for t0, t1 in zip(W[:-1], W[1:]): a, b, c, d = E(t0, .1), E(t1, .1), E(t1, float(f_(EI, t1)) + .02), E(t0, float(f_(EI, t0)) + .02); k.put("vp_gravel", quad(up(a, .11), up(b, .11), up(c, .11), up(d, .11)), node="outside_path")
    W = np.arange(304.4, 337.6, 1.5)
    for t0, t1 in zip(W[:-1], W[1:]): a, b, c, d = E(t0, .1), E(t1, .1), E(t1, float(f_(EI, t1)) + .02), E(t0, float(f_(EI, t0)) + .02); k.put("vp_conc", quad(up(a, .06), up(b, .06), up(c, .06), up(d, .06)), node="outside_path")
    W = np.arange(390, 403.6, 1.5)
    for t0, t1 in zip(W[:-1], W[1:]): a, b, c, d = E(t0, .1), E(t1, .1), E(t1, float(f_(EI, t1)) + .02), E(t0, float(f_(EI, t0)) + .02); k.put("vp_lawn", quad(up(a, .1), up(b, .1), up(c, ea(t1) - .1), up(d, ea(t0) - .1)), node="outside_path")
    # lawns that stand up: the round lawn within its wall
    R = [(-97.3, 68), (-93, 69.5), (-85, 71.5), (-80.5, 77), (-80.5, 92), (-86, 90), (-91, 86), (-95, 81), (-96.8, 76)]; q = L(R); cx = q.centroid; V = G.lay(q.buffer(-.1), lambda x, z: .40 + .45 * np.clip(1 - np.hypot((x - cx.x) / 8.5, (z - cx.y) / 11), 0, 1)); k.put("vp_lawn", V, node="outside_land"); lowwall(k, G, [*R, R[0]], .47, .38)
    lowwall(k, G, [(-69.4, 67.6), (-58.6, 79.9)], .60, .42); lowwall(k, G, [(-58.4, 80.0), (-54.2, 75.6)], .55, .42); lowwall(k, G, [(-91.4, 38.0), (-89.2, 47.2)], .5); lowwall(k, G, [(-86.0, 37.2), (-80.4, 53.0), (-73.4, 50.0)], .5); k.rail([up(p, float(G.at(*p)[0]) + .05) for p in ((-91.4, 37.6), (-84, 35.9), (-77.6, 34.4))], 1.0, gap=1.8, bars=.13)
    # garden walls behind the south path and between the planted steps
    lowwall(k, G, [(-55.6, 82.6), (-46.5, 92.4), (-35.4, 97.4), (-28.6, 99.6), (-15.2, 103.9), (7, 107.4), (30, 107.7), (40, 105.7), (52, 102.7)], .32, .35); lowwall(k, G, [(-38, 101), (-25, 106.6), (-10, 109.2), (15, 111.2), (24, 113.5)], .4, .35); lowwall(k, G, [(-97, 103.5), (-60, 106), (-40, 108.6), (-22, 110.8), (0, 112.9), (20, 114.7)], .25, .3)
    for P in ([(10.2, 98.2), (10.2, 107.4)], [(29.8, 98.2), (29.8, 107.4)], [(53.3, 93.2), (55.4, 101.2), (72.9, 92.8), (69.4, 85.2)]): lowwall(k, G, P, .18, .22)
    lowwall(k, G, [(84.4, 79.4), (89.6, 88.0), (74.0, 105.4)], .75, .35); lowwall(k, G, [(86.8, 78.6), (92.8, 88.0), (76.6, 108)], .75, .4); lowwall(k, G, [(93, 80.8), (100.6, 73.0)], .35, .3); lowwall(k, G, [(93, 80.8), (98.6, 84)], .35, .3)
    for i in range(7): p = np.array([98.0, 89.4]) + (np.array([73.4, 112.4]) - np.array([98.0, 89.4])) * i / 6; g = float(G.at(*p)[0]); k.add("vp_plinth", box(up(p, g + .3), np.array([.36, 0, .32]), UP * .55, np.array([-.32, 0, .36])), node="outside_walls")
    q = [np.array([98.0, 89.4]) + (np.array([73.4, 112.4]) - np.array([98.0, 89.4])) * i / 6 for i in range(7)]; k.rail([up(p, float(G.at(*p)[0]) + .05) for p in q], 1.0, gap=2.4, mids=(.5,))
    # LADIES: the wall kept from the old conveniences
    a, b = np.array([118.7, 50.4]), np.array([112.5, 63.9]); u, v = float(G.at(*a)[0]), float(G.at(*b)[0]); g = max(u, v); k.block("vp_oldwall", a, b, .35, min(u, v) - .6, g + 1.95, "outside_walls"); d = (b - a) / np.hypot(*(b - a)); o = np.array([-d[1], d[0]]); o = o if o[0] < 0 else -o; c = b - d * 2.6 + o * .19; im = words("LADIES", (26, 27, 30), bg=(222, 222, 216), font="arialbd.ttf"); r = d if np.cross(up(d, 0), UP) @ up(o, 0) > 0 else -d; k.sign("vp_ladies", im, up(c, g + 1.55), up(r, 0), .62, node="signs")
    # steps: down to Turner Street, up the bank from Trenerry Crescent, in from Bath Street
    y1, y0 = steps(k, G, [(56, 108.8), (63.6, 108.8), (71.4, 102.6)], [(56, 114.8), (66.6, 115.0), (74.0, 106.6)], 14); k.wall("vp_plinth", (52.6, 109), (56, 108.8), y0 - .4, y1 + .5, "outside_walls")
    for i in range(1, 3): f = i / 3; k.rail([(56 + 7.6 * f, y1, 108.8), (56 + 10.6 * f, y0 + .1, 114.9)], .95, gap=1.6)
    steps(k, G, [(92.6, -34.2), (98.6, -41.2)], [(100.2, -31.0), (105.4, -37.0)], 7, m="vp_conc", nose="vp_yellow") if float(G.at(96, -38)[0]) > float(G.at(103, -34)[0]) + .3 else None
    steps(k, G, [(109, 28.6), (109, 31.4)], [(119.6, 29.8), (119.6, 32.2)], 11, m="vp_path", nose="vp_line_w"); [lowwall(k, G, P, .35, .28) for P in ([(108.4, 28.2), (119.8, 29.5)], [(108.4, 31.8), (119.6, 32.6)])]
    # the platform at the Ryder Stand's east end, its yellow steps and its ramp down to the yard
    T = 1.2; k.floor("vp_conc_old", L([(58.2, -50.2), (61.9, -51.2), (61.0, -53.0), (57.6, -52.4)]), T, "outside_steps"); P, Q_ = [np.array([59.6, -52.7]), np.array([61.9, -51.4])], [np.array([61.6, -55.6]), np.array([63.6, -54.4])]; y = float(G.at(62.6, -55.4)[0])
    for i in range(7):
        f0, f1, h = i / 7, (i + 1) / 7, T - (T - y) * (i + 1) / 7; a, b, c, d = (P[0] + (Q_[0] - P[0]) * f0, P[1] + (Q_[1] - P[1]) * f0, P[1] + (Q_[1] - P[1]) * f1, P[0] + (Q_[0] - P[0]) * f1); k.put("vp_oldpave", quad(up(a, h), up(b, h), up(c, h), up(d, h)), node="outside_steps"); k.wall("vp_conc_old", a, b, h, h + (T - y) / 7, "outside_steps"); k.wall("vp_conc_old", b, c, y - .3, h, "outside_steps"); k.put("vp_yellow", quad(up(a, h + (T - y) / 7 + .004), up(b, h + (T - y) / 7 + .004), up(b + (a - b) * 0 - (c - b) * .25, h + (T - y) / 7 + .004), up(a - (d - a) * .25, h + (T - y) / 7 + .004)), node="lines")
    a, b, c, d = np.array([58.6, -53.6]), np.array([59.8, -52.4]), np.array([66.3, -60.7]), np.array([64.7, -62.0]); e = float(G.at(65.5, -61.4)[0]) + .06; k.put("vp_oldpave", quad(up(a, T), up(b, T), up(c, e), up(d, e)), node="outside_steps")
    for p, q in ((a, d), (b, c)): k.block("vp_plinth", p, q, .18, e - .5, T + .14, "outside_steps", y1b=e + .16); k.rail([up(p, T + .1), up(q, e + .12)], .95, gap=2.2, bars=.13)
    k.rail([(60.0, .04, -42.6), (60.6, .5, -45.6), (61.2, .95, -48.6), (61.9, T, -51.3)], 1.0, gap=1.8)
    # fences: chain mesh to the streets at the yards, bars along the east bank, the low walls beside the path in the north-east
    def fence(P, h=1.8, bars=None):
        q = [up(p, float(G.at(*p)[0])) for p in P]; k.rail(q, h, gap=2.6, bars=bars, mids=()); None if bars else k.mesh(q, .05, h - .03)
    fence([(68.6, -74.4), (73.8, -73.8)], 2.0); fence([(66.8, -51.8), (80, -48), (93.8, -43.4)], 1.2, bars=.13); fence([(73.8, -73.2), (80.4, -72.4)], 1.8); lowwall(k, G, [(63.8, -43.0), (66.9, -51.4)], .45, .3); lowwall(k, G, [E(t, float(f_(EO, t)) + .15) for t in np.arange(308.5, 326, 2.5)], .42, .28)
    fence([(-35.4, -87.6), (-30.8, -87.2)], 2.0); fence([(-50.4, -87.6), (-36.2, -86.9)], 1.8)
    # the huts by Lulie Street, white sawtooth roofs
    for i in range(3):
        c0 = np.array([-92.0 - .45 * i, -44.9 + 4.0 * i]); p = [c0 + np.array(q) for q in ((-3.2, -1.9), (3.0, -1.3), (2.6, 2.2), (-3.5, 1.8))]; g = float(np.min(G.at(*np.array(p).T))); y = g + 2.7
        for a, b in zip(p, p[1:] + p[:1]): k.wall("vp_shed", a, b, g - .3, y, "huts")
        k.put("vp_shed", quad(up(p[0], y), up(p[1], y), up(p[2], y + .5), up(p[3], y + .5)), node="huts"); k.wall("vp_shed", p[3], p[2], y, y + .5, "huts")
    # scoreboards on the fence
    for t0, n in ((311.0, 0), (122.0, 1)):
        for i, s in enumerate(("HOME", "VISITORS")):
            L_ = 4.45; dt = np.degrees(L_ / np.hypot(*(E(t0, -.12) - np.array(EC)))); a, b = E(t0 + i * (dt + .12), -.12), E(t0 + i * (dt + .12) + dt, -.12); c = (a + b) / 2; r = b - a; f = np.array(EC) - c; r = r if np.cross(up(r, 0), UP) @ up(f, 0) > 0 else -r; q = c if r @ (b - a) > 0 else c
            if r @ (b - a) < 0: j = 1 - i; a, b = E(t0 + j * (dt + .12), -.12), E(t0 + j * (dt + .12) + dt, -.12); q = (a + b) / 2
            im = Image.new("RGB", (1068, 132), (20, 22, 26)); d = ImageDraw.Draw(im); fo = lambda z: ImageFont.truetype("arialbd.ttf", z); d.text((40, 34), s, (236, 238, 240), font=fo(62))
            for x, w, z in ((560, 120, "GOALS"), (735, 130, "BEHINDS"), (930, 120, "TOTAL")): d.rectangle([x, 4, x + w, 40], fill=(232, 233, 232)); d.text((x + 8, 8), z, (30, 30, 32), font=fo(24)); d.line([x, 116, x + w, 116], (200, 202, 204), 4)
            k.sign("vp_score_" + s.lower(), im, up(q, .92), up(r, 0), .52, L_); k.add("vp_black", box(up(q + (q - np.array(EC)) / np.hypot(*(q - np.array(EC))) * .03, .92), up(r, 0) / np.hypot(*r) * L_ / 2, UP * .26, up(q - np.array(EC), 0) / np.hypot(*(q - np.array(EC))) * .02), node="signs")
    booths(k, G); gatehouse(k, G); frames(k, G)
    # benches on the plaza: iron frames, timber slats
    for (x, z), a in (((-77, 43.5), 72), ((-75, 48), 72), ((-72.5, 76), 40)):
        g = float(G.at(x, z)[0]) + .05; r = np.array([np.cos(np.radians(a)), 0, np.sin(np.radians(a))]); o = np.array([-r[2], 0, r[0]]); c = np.array([x, g, z])
        for i in range(5): k.add("vp_slat", box(c + UP * .44 + o * (-.2 + .1 * i), r * .9, UP * .015, o * .04), node="benches")
        for i in range(4): k.add("vp_slat", box(c + UP * (.54 + .1 * i) + o * (.24 + .03 * i), r * .9, UP * .04, o * .015), node="benches")
        for s in (-.8, .8): k.add("vp_bench", np.concatenate([beam(c + r * s - o * .2, c + r * s - o * .2 + UP * .62, .05, .05), beam(c + r * s + o * .2, c + r * s + o * .33 + UP * .88, .05, .05), beam(c + r * s - o * .2 + UP * .62, c + r * s + o * .26 + UP * .62, .05, .04)]), node="benches")
    # the park's sign posts
    for x, z in ((-97.9, 74.5), (76.6, 80.6)): g = float(G.at(x, z)[0]); k.add("vp_steeldark", box(up((x, z), g + 1.0), np.array([.3, 0, .1]), UP * 1.0, np.array([-.03, 0, .08])), node="notices")
