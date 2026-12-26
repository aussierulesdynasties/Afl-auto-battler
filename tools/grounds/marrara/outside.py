"""Everything round the stands at Marrara: the grass bank that carries the boards, the walkways and slabs at both ends of the stand, the pink exposed-stone square behind it with its
grey bands, the lawns, tracks and yards. Laid on the very triangles of land the match draws (GroundModels._ring_mesh), from the satellite picture (x east, z south, metres).
shape() also writes the shaped terrain.bin; inner() is the land's inner edge (inner.json)."""
from parts import *
from field import V
from shapely.geometry import LineString, Point, box as rect
from shapely.ops import unary_union
import shapely.affinity
import json
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE))); AS = os.path.join(ROOT, "assets", "grounds", "marrara"); L = Polygon; ls = lambda P, w: LineString(P).buffer(w / 2, cap_style=2, join_style=2)
FENCE = L(E(np.arange(0, 360, .5), 0.0)); OUT = L(E(np.arange(0, 360, .5), .16)); STAND = L(np.r_[[P(t, 118.0) for t in np.arange(-36.6, 36.7, .5)], [P(t, 122.6) for t in np.arange(36.6, -36.7, -.5)]]); SEATS_ = L(np.r_[[P(t, 122.0) for t in np.arange(-36, 36.1, 1)], [P(t, 137.0) for t in np.arange(36, -36.1, -1)]]); EDGE = unary_union([L(E(np.arange(0, 360, .5), 1.7)), STAND]).buffer(1.5).buffer(-1.5)      # its two inner corners at the ends of the stand rounded off: the land, laid by angle, left a hole there
CX, CZ = -.94, 1.71      # the match lays terrain.bin about the centre circle (GroundModels.FIT), not about the model's middle
LIFT = .7      # the survey's own zero lies this much under the real banks (photos 07, 09 and 18: feet of eleven boards) and under the foot of the western steps


# ---------------------------------------------------------------- the land
def shape():
    """The survey's 5 m land with the ground's own levels put in: level at the fence, rising to the boards' bank, flat under the stand and the square."""
    src = os.path.join(AS, "terrain.bin"); raw = os.path.join(HERE, "..", "terrain", "grids", "marrara.npz"); b = open(src, "rb").read(); H = np.frombuffer(b, "f4", 8); n = int(H[2]); g = np.load(raw, allow_pickle=True)["h_cm"] / 100.0; q = (g.shape[0] - n) // 2
    F = g[q:q + n, q:q + n].astype(float); ax = np.arange(n) * H[1] - H[0]; X, N = np.meshgrid(ax + CX, ax - CZ); Zz = -N; r = np.hypot(X, Zz); F = F + LIFT * np.clip((900 - r) / 500, 0, 1); ss = lambda a, b, v: float(np.clip((v - a) / (b - a), 0, 1)) ** 2 * (3 - 2 * float(np.clip((v - a) / (b - a), 0, 1)))
    for j, i in np.argwhere(r < 190):
        x, z = X[j, i], Zz[j, i]; p = Point(x, z); y0 = F[j, i]; d = FENCE.exterior.distance(p)
        if FENCE.contains(p): F[j, i] = 0.0 if d < 5.5 else -.45; continue
        if SEATS_.contains(p): F[j, i] = -.1; continue
        if x < -78 and abs(z) < 72: y0 = -.36 if x > -122 else min(y0, -.36)      # the square behind the stand
        if -62 < x < 40 and -122 < z < -88: y0 = min(y0, .9)      # under the Michael Long Centre and its terrace
        w = ss(4.5, 13, d); F[j, i] = y0 * w
        if d < 16 or SEATS_.distance(p) < 8: F[j, i] = max(F[j, i], -.1)      # the match's own grass lies at -.2 here to 8 m past the fence: it must stay under
    F = np.round(F * 100).astype("<i2"); open(src, "wb").write(b[:32] + F.tobytes() + b[32 + 2 * n * n:]); return F * .01, float(H[0]), float(H[1]), n
def inner(m=360):
    """Where the match's land starts, by angle about the middle: behind the walkway along the fence, under the first rows at the stand."""
    p = EDGE.buffer(-.12); o = []
    for a in np.arange(m) * 2 * np.pi / m: s = LineString([(0, 0), (260 * np.cos(a), 260 * np.sin(a))]).intersection(p.exterior); o.append(max(np.hypot(q.x, q.y) for q in ([s] if s.geom_type == "Point" else s.geoms)) + .5)
    return np.array(o)
class Land:
    def __init__(self, rmax=235.0, N=360):
        self.F, self.h, self.s, self.n = shape(); BY = inner(); self.by = BY; a = 2 * np.pi * np.arange(N + 1) / N; r0 = np.r_[BY, BY[0]] - .5; R = r0[:, None] + np.arange(0, rmax - 60, 5.0); X = np.cos(a)[:, None] * R; Zz = np.sin(a)[:, None] * R
        self.y = self.real(X, Zz).ravel(); self.P = np.c_[X.ravel(), Zz.ravel()]; m = R.shape[1]; I = np.arange((N + 1) * m).reshape(N + 1, m); a0, a1, b0, b1 = I[:-1, :-1].ravel(), I[:-1, 1:].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(); self.T = np.concatenate([np.c_[a0, a1, b0], np.c_[a1, b1, b0]])
        self.tri = shapely.polygons(self.P[self.T][:, [0, 1, 2, 0]]); self.tree = shapely.STRtree(self.tri); self.edge = L(np.c_[np.cos(a) * r0, np.sin(a) * r0][:-1])
    def real(self, x, z):
        F, h, s, n = self.F, self.h, self.s, self.n; px = np.clip((np.asarray(x, float) - CX + h) / s, 0, n - 1.001); py = np.clip((-np.asarray(z, float) + CZ + h) / s, 0, n - 1.001); a = px.astype(int); c = py.astype(int); u = px - a; v = py - c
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
                    y = R[:, :, 0] * c[0] + R[:, :, 1] * c[1] + c[2] + lift; out.append(np.stack([R[:, :, 0], y, R[:, :, 1]], 2))
        return np.concatenate(out) if out else np.zeros((0, 3, 3))


# ---------------------------------------------------------------- the car park before the southern garden, off the satellite picture
PITCH = 2.5      # one bay
def oval(x, z, w=10.9, h=6.4, t=-3.3): return shapely.affinity.rotate(LineString([(x - (w - h) / 2, z), (x + (w - h) / 2, z)]).buffer(h / 2), -t)
def carpark():
    """Its one even asphalt with the lane beside it, the sandy islands under the trees, and the bay lines."""
    isl = [L([(-141.4, 80.4), (-138.6, 80.4), (-136.4, 82.1), (-136.3, 84.3), (-137.9, 86.1), (-140.4, 86.4), (-141.1, 88.6), (-142.1, 105.7), (-143, 122.1), (-143.6, 133.6), (-140.7, 133.9), (-138.7, 135.7), (-138.7, 138.2), (-140.7, 139.9), (-145, 139.9), (-147.1, 137.1), (-146.6, 124), (-146, 110), (-145.6, 95), (-145.3, 87), (-144.3, 81.4)]).buffer(.6).buffer(-.6), oval(-124.5, 84.1), oval(-107.5, 84.9), oval(-91, 85.6), oval(-127.1, 137.1), oval(-110.1, 138.2), oval(-93.2, 138.8), oval(-114.8, 150.2, 6.2, 2.9, 86)]
    lot = L([(-157.9, 60.6), (-151.4, 64.3), (-147.1, 69.3), (-145, 72.9), (-140, 74.4), (-135, 74.3), (-130.4, 69), (-92.1, 69.8), (-84, 76), (-79.8, 81), (-72.1, 87.1), (-78.2, 91), (-79.1, 94.3), (-77.9, 97.1), (-74.6, 98.2), (-75.4, 100), (-75.4, 119.6), (-75.9, 122), (-75.9, 128.2), (-79.9, 128.4), (-81.4, 130.7), (-80.7, 132.1), (-79.2, 133.9), (-67.5, 135), (-64.2, 137), (-62, 141.5), (-61, 150), (-60.5, 158.6), (-66.4, 159.4), (-66.4, 157), (-64.8, 154.2), (-65, 149.2), (-65.8, 143.3), (-67.5, 139.2), (-70, 138.8), (-74.2, 139.6), (-78.3, 142.5), (-83.3, 146.7), (-86.7, 148.2), (-92.1, 149), (-93.3, 150.4), (-93.3, 153),
             (-116.7, 151.8), (-136.7, 150.9), (-140.7, 150.8), (-140.8, 147.9), (-142.5, 145.7), (-145.8, 145.8), (-149.2, 147.9), (-149.6, 149.6), (-150, 152), (-147, 160.3), (-162.8, 160.3), (-160.5, 158.6), (-158.3, 155.5), (-157.5, 152), (-158, 148.5), (-160, 145.2), (-163.4, 144.3), (-163.3, 139.5), (-156.5, 138), (-155.4, 120), (-154.6, 100), (-153.7, 90), (-153.1, 80), (-153.4, 74.3), (-154.3, 73), (-156.5, 70.2), (-160.5, 69.6)]).buffer(0)
    ln = lambda a, b: LineString([a, b]).buffer(.055, cap_style=2); n = []; k = .058      # the whole of it stands 3.3 degrees off square
    for j in range(18): z = 88.8 + PITCH * j; x = -140.9 - (z - 88.6) * .0556; n.append(ln((x, z), (x + 4.1, z + 4.1 * k)))
    for x, z, a, b, m, e in ((-124.75, 89.6, 87.4, 133.9, 0, 18), (-107.65, 90.5, 88.2, 134.9, 0, 18), (-90.6, 91.4, 88.9, 135.6, 0, 18)):
        f = lambda v: x - (v - z) * .0545
        n.append(ln((f(a), a), (f(b), b))); n += [ln((f(z + PITCH * j) - 5.4, z + PITCH * j - 5.4 * k), (f(z + PITCH * j) + 5.4, z + PITCH * j + 5.4 * k)) for j in range(m, e)]
    n += [ln((-80.2, 100.4 + PITCH * j), (-75.6 if j < 8 else -76.1, 100.6 + PITCH * j)) for j in range(11)] + [ln((-130.4 + PITCH * j, 70.2), (-130.6 + PITCH * j, 75.3)) for j in range(15)] + [ln((-138.3 + PITCH * j, 146.0 + .0925 * j), (-138.5 + PITCH * j, 150.8 + .0925 * j)) for j in range(18)]
    I = unary_union(isl); return lot.difference(I), I, unary_union(n).intersection(lot).difference(I.buffer(.1))


# ---------------------------------------------------------------- the shapes, first to last: what comes later lies on top
def shapes():
    A = []; add = lambda m, *P: A.append((m, unary_union([p if hasattr(p, "area") else L(p).buffer(0) for p in P]).buffer(0)))
    ring = lambda a, b, k0, k1: L(np.r_[E(np.arange(a, b + .1, 1.5), k0), E(np.arange(a, b + .1, 1.5), k1)[::-1]])
    # the grass bank all the way round the south, the east and the north-east, worn earth under the trees and behind the boards
    add("mr_bank", ring(-84, 119, 0, 17), [(-33, 84), (-20, 92), (-14, 118), (-33, 114), (-38, 100)], [(-62, 82), (-50, 92), (-46, 100), (-52, 104), (-60, 94)], [(60, -58), (76, -68), (86, -55), (92, -36), (96, -8), (96, 30), (80, 60), (60, 60)])
    add("mr_earth", [(-14, 101.5), (4, 100), (20, 101), (36, 97), (48, 88), (60, 77), (68, 66), (73, 70), (66, 84), (54, 98), (40, 108), (20, 118), (-14, 119)], [(76, -69), (80, -71.5), (90, -55), (96.4, -36), (98.6, -6), (95, -6), (92.4, -35), (85, -55)], [(-73, 91), (-66, 91), (-52, 108), (-34, 116.5), (-22, 119), (-22, 136), (-73, 136)], [(-49.6, 74.6), (-46.4, 73.4), (-41.5, 78.6), (-46.8, 84.6), (-50.6, 81.6)])
    add("mr_terr2", ring(-120.5, -101, 0, 4.4)); add("mr_earth", ring(-101.5, -84, 0, 4.4), ls([(57.5, -54.5), (66, -63), (78, -74), (90, -86)], 3.6))
    # the north-west corner: slab before the Centre, dry grass by the tower, the bitumen patch and the pale strips
    add("mr_drybank", [(-68, -84), (-60, -90), (-48, -80), (-45.5, -75), (-50, -70), (-62, -78)], [(-112, -100), (-90, -100), (-76, -98), (-93, -72), (-112, -72)])
    add("mr_path", [(-58, -96), (-44, -96), (-36.5, -86.5), (-41, -80.5), (-47, -75.5), (-53, -84)], ring(-131, -119, 0, 2.6), [(-66.5, -66.4), (-52.3, -62.4), (-54.6, -60.6), (-60, -61)])
    add("mr_brownpave", L([(-68, -78.6), (-61, -77.6), (-49.4, -68.2), (-54.6, -63.2), (-64.6, -65)]).difference(ring(-131, -119, 0, 2.6)))
    # the south-west corner: the walkway to the car park, the slab before the shade roof, the bitumen path, the sandy yard's own slab
    add("mr_path", [(-60, 64), (-54, 64), (-49.4, 71.2), (-52, 74), (-60.5, 80.8), (-70, 89), (-79.5, 84.5), (-66, 76)], [(-52, 73), (-49, 70.6), (-31.6, 84.2), (-36.6, 91), (-47.4, 84.6), (-41.8, 78.4)], [(-51.4, 91), (-47.4, 84.6), (-36, 91), (-42.8, 96.6)], [(-72, 122), (-44, 122.4), (-44, 131), (-72, 131.6)])
    add("mr_asphalt", ls([(-68, 86), (-60, 95), (-52, 106), (-42, 112.6), (-30, 116), (-18, 118)], 2.8))
    # the square behind the stand: pink exposed stone, pale concrete by the stand and before the southern garden, grey bands curving through it
    add("mr_lawn", [(-152, -60), (-125.25, -60), (-125.25, 28.1), (-126, 29.3), (-128, 30.4), (-131, 31), (-136, 31.35), (-152, 31.6)], [(-152, 34.7), (-136, 34.6), (-134, 35), (-132.9, 36), (-133.3, 36.6), (-140, 40.5), (-143.2, 42), (-152, 42)])
    add("mr_path", [(-104, -58.6), (-88, -66), (-76, -76), (-66, -78), (-70, -60), (-86, -30), (-90, 0), (-86, 30), (-72, 62), (-60, 80), (-79, 84), (-92, 68), (-122, 65), (-130, 59), (-118, 53.6), (-108, 49.8), (-101, 49), (-104, 27), (-103, -26), (-101.6, -40)], ls([(-152, -17), (-125, -16)], 1.8), [(-118, -101), (-111.6, -101), (-111.6, -63), (-118, -63)])
    add("mr_pink", [(-125.3, -57), (-103.6, -57), (-101.6, -40), (-103, -26), (-104, 27), (-101, 49), (-108, 49.8), (-118, 53.6), (-130, 59), (-138.6, 48.4), (-143.2, 42), (-140, 40.5), (-133.3, 36.6), (-132.9, 36), (-134, 35), (-136, 34.6), (-152, 34.7), (-152, 31.6), (-136, 31.35), (-131, 31), (-128, 30.4), (-126, 29.3), (-125.3, 28.1)])
    # the bands and the dark driveway: photos 04 and 14 laid flat over the satellite picture; the driveway bows out before the steps and runs right up to their foot
    add("mr_band", ls([(-110.4, -57), (-110.75, -50), (-111.75, -46), (-114.2, -42), (-117.5, -38), (-120, -34), (-121.4, -30), (-122, -27.5), (-121.95, -25.8), (-121.5, -23.6), (-121.1, -22.2)], 1.3), ls([(-121.6, 24.6), (-122.6, 27), (-123.2, 30), (-124.3, 34), (-124.6, 38), (-125.3, 42), (-126.8, 46), (-128.6, 49)], 1.3), ls([(-125.5, 30), (-124, 31.6), (-119.9, 34.4), (-116.1, 36.3), (-113, 38.6)], 1.5))
    add("mr_drive", [(-118.5, -24.5), (-121.7, -22.8), (-121.6, -22), (-120.9, -20), (-120.4, -18), (-119.95, -16), (-119.5, -14), (-119.1, -12), (-118.95, -10), (-118.8, -8), (-118.6, -4), (-118.5, -2), (-118.5, 12), (-118.7, 14), (-119.1, 16), (-119.85, 20), (-121.4, 24), (-122.2, 25.4), (-118.55, 26.4), (-112, 26.4), (-112, -24.5)])
    add("mr_lid", [(-125.05, -28.95), (-125.45, -28.4), (-125.95, -28.65), (-125.55, -29.2)], [(-125.6, 30.7), (-124.7, 30.7), (-124.7, 31.5), (-125.6, 31.5)])      # the two pit lids (04, 14)
    add("mr_mulch", [(-130, 63.4), (-122, 66), (-96, 67.6), (-88, 72), (-79, 83), (-79, 88), (-88, 80), (-98, 71.5), (-128, 70)])
    return A


def build(k, S):
    ag = [(9, .5), (60, .8), (128, 1.2)]
    k.P("mr_bank", tex=grain((82, 98, 54), .06, [(5, .6), (24, .7), (64, .9), (128, 1.1)], 256, 159, (1.15, .95, 1.1)), size=5.0, rough=1.); k.P("mr_earth", tex=grain((132, 112, 86), .06, [(5, .8), (24, .8), (128, 1.1)], 256, 161, (1, 1.05, 1.1)), size=5.0, rough=1.); k.P("mr_drybank", tex=grain((112, 104, 72), .07, [(5, .9), (24, .8), (128, 1.1)], 256, 163, (1.1, 1, 1.1)), size=5.0, rough=1.)
    k.P("mr_brownpave", tex=grain((112, 100, 94), .05, ag, 256, 165), size=4.0, rough=1.); k.P("mr_mulch", tex=grain((104, 82, 60), .14, [(9, .8), (60, 1.), (128, 1.2)], 256, 167), size=3.0, rough=1.)
    G = Land(); json.dump([round(float(v), 2) for v in G.by], open(os.path.join(HERE, "inner.json"), "w"))
    if os.environ.get("MR_RING"): T = np.c_[G.P[:, 0], G.y, G.P[:, 1]][G.T]; k.P("mr_ring", (128, 120, 96), 1.); k.put("mr_ring", T, node="zz_ring"); k.P("mr_turf", (92, 122, 58), 1.); k.floor("mr_turf", FENCE.buffer(-.55), -.05, "zz_ring")      # for looking only: the match draws this land and turf itself
    lot, isl, bays = carpark(); rim = isl.difference(isl.buffer(-.18)); A = [("mr_lot", lot), ("mr_earth", isl.buffer(-.18)), ("mr_kerb", rim)] + shapes(); done = L(); top = unary_union([w for _, w in A[3:]])
    k.P("mr_lot", tex=grain((98, 95, 95), .03, [(40, .5), (128, 1.)], 256, 173), size=6.0, rough=1.); k.P("mr_bayline", (168, 168, 164), 1.); T = G.lay(bays.difference(top), .075); k.put("mr_bayline", T, node="outside_land"); print("car park", round(lot.area), "m2, lines", len(T), "triangles")
    # the gaps the shapes leave between them (the match's own land showed there as odd grey patches): each goes to the shape that borders it most
    U = unary_union([EDGE, *[w for _, w in A]]).buffer(.02).buffer(-.02); gaps = [Polygon(h) for g in polys(U) for h in g.interiors if Polygon(h).area < 60]
    for h in gaps: i = max(range(len(A)), key=lambda j: A[j][1].buffer(.05).intersection(h.exterior).length); print("gap", [round(c, 1) for c in h.centroid.coords[0]], round(h.area, 2), "to", A[i][0]); A[i] = (A[i][0], A[i][1].union(h.buffer(.05)))
    for m, w in A[::-1]:
        r = w.difference(EDGE.buffer(-.1)).difference(done); done = unary_union([done, w])
        if r.area > .01: T = G.lay(r, .05); len(T) and k.put(m, T, node="outside_land")
    # the strip along the fence itself, level: concrete before the stand and at its ends, grass, worn earth and slab elsewhere as each shape reaches it
    rest = EDGE.union(G.edge.buffer(.03)).difference(OUT)      # and out to where the land starts
    for m, w in [("mr_walk", unary_union([STAND, L([tuple(FC), *[tuple(E(t, 40)) for t in np.arange(124.4, 235.7, 2)]])]))] + A[::-1] + [("mr_bank", EDGE.buffer(3))]:
        for q in polys(rest.intersection(w)):
            if q.area > .005: k.floor(m, q.simplify(.002), .012, "outside_path")
        rest = rest.difference(w)
    # the wheelie bins on the walkway before the stand, their backs to the fence (photos 10, 16 and 21)
    for t, R in ((-3.2, 119.50), (8.4, 119.51), (-15.1, 119.45), (21.0, 119.44), (-25.35, 118.99)): p = P(t, R); d = P(t, 121) - p; wbin(k, p, .012, d)
    # the slim lamp posts of the square (photo 05) and the light rail of steel bollards along the driveway
    for z in np.arange(-54, -28, 3.4): p = np.array([-101.4 - .06 * (z + 54), z]); g = float(G.at(*p)[0]); k.add("mr_grey", tube(V(p, g - .3), V(p, g + .95), .06, n=8), node="benches")
    palms(k, G); poles(k, G)


# ---------------------------------------------------------------- what stands beyond: the palms of the southern garden, the light poles of the neighbours' fields
def palms(k, G):
    """The feathery palms of the garden between the square and the car park (satellite picture; photo 04 has them over its southern end)."""
    k.P("mr_trunk", tex=grain((150, 138, 120), .10, [(4, 1), (30, .6)], 128, 171), size=1.5, rough=.95); k.P("mr_frond", (74, 98, 40), .8); k.P("mr_frond2", (98, 116, 48), .8); rng = np.random.default_rng(29)
    N_ = json.load(open(os.path.join(HERE, "near_trees.json"))); far = N_["golf_palms"]      # those of the golf course beyond, from the satellite picture and photos 07 and 08
    for x, z, h in N_["palms"] + far:
        g = float(G.at(x, z)[0] if h < 12 else G.real(x, z)) - .2; b = np.array([x, g, z]); lean = np.array([*rng.uniform(-.5, .5, 2)]); m = b + [lean[0] * .3, h * .5, lean[1] * .3]; c = b + [lean[0], h - 1.5, lean[1]]; k.add("mr_trunk", np.concatenate([tube(b, m, .17, n=7), tube(m, c + UP * .3, .13, n=7)]), node="palms"); a0 = rng.uniform(0, 6.28); F = ([], [])
        for i in range(17):
            a = a0 + i * 2.4 + rng.uniform(-.2, .2); up = [1.15, .72, .28, -.12][i % 4] + rng.uniform(-.1, .1); L_ = rng.uniform(2.5, 3.1); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); q = [c]; e = up
            for j in range(4): q.append(q[-1] + (d * np.cos(e) + UP * np.sin(e)) * L_ / 4); e -= .48
            w = (.10, .46, .52, .36, .04); T = [t for j in range(4) for t in (quad(q[j] - s * w[j] - UP * w[j] * .5, q[j], q[j + 1], q[j + 1] - s * w[j + 1] - UP * w[j + 1] * .5), quad(q[j], q[j] + s * w[j] - UP * w[j] * .5, q[j + 1] + s * w[j + 1] - UP * w[j + 1] * .5, q[j + 1]))]; T = np.concatenate(T); F[i % 3 == 0].extend([T, T[:, ::-1]])
        k.add("mr_frond", np.concatenate(F[0]), node="palms"); k.add("mr_frond2", np.concatenate(F[1]), node="palms")
def poles(k, G):
    """The light poles of the rugby league fields and the rugby park to the north: their feet off the satellite picture, 30 m high by photo 09."""
    for x, z, sx, sz, big in ((-123, -380, .3, 1, 1), (-33, -382, -.3, 1, 1), (50, -379, -.4, 1, 0), (61, -379, .4, 1, 0), (131, -380, -.4, 1, 0), (-123, -243, .3, -1, 1), (-32, -245, -.3, -1, 1), (53, -248, -.4, -1, 0), (60, -249, .4, -1, 0), (133, -249, -.4, -1, 0), (-189, -327, -1, .2, 0), (-189, -255, -1, -.2, 0)):
        g = float(G.real(x, z)); p = np.array([x, z], float); f = np.array([sx, sz]) / np.hypot(sx, sz); s = np.array([-f[1], f[0]]); k.add("mr_grey", np.concatenate([tube(V(p, g - .3), V(p, g + 15), .26, n=8), tube(V(p, g + 15), V(p, g + 29.6), .17, n=8)]), node="neighbours")
        for y in ((29.6, 28.2) if big else (29.6,)):
            k.add("mr_grey", beam(V(p - s * 2.4, g + y), V(p + s * 2.4, g + y), .14), node="neighbours"); k.add("mr_flash", np.concatenate([box(V(p + s * t + f * .35, g + y + .12), V(s, 0) * .30, UP * .20 + V(f, 0) * .10, V(f, 0) * .16 - UP * .06) for t in np.linspace(-2.1, 2.1, 6)]), node="neighbours")
    # the phone mast (photos 08 and 18): a pale pole with two tiers of panels; the small water tank on its stand (photos 08 and 09)
    k.P("mr_tank", (124, 142, 122), .7); x, z = 248, -85; g = float(G.real(x, z)); k.add("mr_galv", np.concatenate([tube((x, g - .3, z), (x, 20, z), .42, n=8), tube((x, 20, z), (x, 37.4, z), .30, n=8), tube((x + .7, g, z), (x + .7, 31, z), .12, n=6)]), node="neighbours")
    for y in (32.6, 36.4):
        for a in (.4, 2.5, 4.6): d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); k.add("mr_galv", beam((x, y, z), np.array([x, y, z]) + d * 1.15, .12), node="neighbours"); k.add("mr_flash", np.concatenate([box(np.array([x, y, z]) + d * 1.25 + s * t, s * .22, UP * 1.25, d * .10) for t in (-.6, 0, .6)]), node="neighbours")
    x, z = 161.4, -102.6; g = float(G.real(x, z)); a = np.linspace(0, 2 * np.pi, 21); r = 2.6; q = [np.array([x + r * np.cos(t), 0, z + r * np.sin(t)]) for t in a]; k.add("mr_tank", np.concatenate([quad(u + UP * 13.0, v + UP * 13.0, v + UP * 17.0, u + UP * 17.0) for u, v in zip(q[:-1], q[1:])]), node="neighbours"); k.add("mr_flash", np.array([[u + UP * 17.0, v + UP * 17.0, [x, 17.6, z]] for u, v in zip(q[:-1], q[1:])]), node="neighbours"); k.add("mr_grey", np.array([[v + UP * 13.0, u + UP * 13.0, [x, 13.0, z]] for u, v in zip(q[:-1], q[1:])]), node="neighbours")
    L_ = [np.array([x + sx * 1.8, 0, z + sz * 1.8]) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for u, v in zip(L_, L_[1:] + L_[:1]):
        k.add("mr_galv", beam(u + UP * (g - .3), u + UP * 13, .22), node="neighbours")
        for y0, y1 in zip(np.linspace(g, 13, 4)[:-1], np.linspace(g, 13, 4)[1:]): k.add("mr_galv", np.concatenate([beam(u + UP * y0, v + UP * y1, .09), beam(u + UP * y1, v + UP * y1, .11)]), node="neighbours")
    k.add("mr_galv", np.concatenate([beam((x + 3.0, g, z + t), (x + 3.0, 18.2, z + t), .07) for t in (-.25, .25)] + [beam((x + 3.0, y, z - .25), (x + 3.0, y, z + .25), .04) for y in np.arange(g + .4, 18, .6)]), node="neighbours")
