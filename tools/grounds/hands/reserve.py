# run by polish.py: the fence's paint, the reserve's ground, the terraces, the clubrooms, the shed and the tanks
from scipy.interpolate import RegularGridInterpolator
# ---- the fence: steel pipe and chain mesh like the photos, where white pickets stood
fp = k.find("fence", "pickets")[0].V.reshape(-1, 3); fp = fp[fp[:, 1] < .05]; fb, frr = np.degrees(np.arctan2(fp[:, 0], -fp[:, 2])) % 360, np.hypot(fp[:, 0], fp[:, 2]); q_ = np.argsort(fb); fb, frr = fb[q_], frr[q_]
fr = lambda b: np.interp(np.asarray(b) % 360, fb, frr, period=360)
def pol(b, r, y=0.0): t = math.radians(b); return np.array([r * math.sin(t), y, -r * math.cos(t)])
k.drop("fence", ""); im = np.zeros((64, 64, 4), "u1"); yy, xx = np.mgrid[:64, :64]; im[..., :3] = 150; im[..., 3] = 255 * (((xx + yy) % 32 < 5) | ((xx - yy) % 32 < 5)); k.paint("fence_mesh", (255, 255, 255), .6, .3, tex=png(im), cut=True)
s_ = 0; pb = pol(0, fr(0)); NB = 224
ring_ = [pol(360 * i / NB, float(fr(360 * i / NB))) for i in range(NB)]; T_, U_ = [], []
for i in range(NB):
    a, b = ring_[i], ring_[(i + 1) % NB]; w = np.linalg.norm(b - a); T_.append(quad(a + up * .04, b + up * .04, b + up * 1.03, a + up * 1.03)); r0, r1 = s_ / .24, (s_ + w) / .24; U_.append([[(r0, 4), (r1, 4), (r1, 0)], [(r0, 4), (r1, 0), (r0, 0)]]); s_ += w; add("hd_galv", tube(a, a + up * 1.05, .028, n=6), node="fence")
k.add("fence_mesh", np.concatenate(T_), uv=np.concatenate(U_), node="fence"); add("hd_galv", pipe([p + up * 1.05 for p in ring_], .026, 6, closed=True), node="fence")

# ---- heights: the backdrop's own ground where it stands above the field, filled up to the field's level where it lies below
gk = Kit(BACK); GT = gk.find("bg_near_ground", "ground")[0].V; GT = GT[(np.abs(GT[..., 0]).min(1) < 190) & (np.abs(GT[..., 2]).min(1) < 190)]
G = 2.0; gx = np.arange(-172, 134 + G, G); gz = np.arange(-136, 176 + G, G); HG = np.full((len(gx), len(gz)), -1.5)
RT = [GT] + [p.V[(np.abs(p.V[..., 0]).min(1) < 175) & (np.abs(p.V[..., 2]).min(1) < 175)] for n in ("bg_roads", "bg_road_lines") for p in gk.find(n, "")]
for t in np.concatenate(RT):
    x0, z0, x1, z1 = t[:, 0].min(), t[:, 2].min(), t[:, 0].max(), t[:, 2].max(); I = np.flatnonzero((gx >= x0 - .01) & (gx <= x1 + .01)); J = np.flatnonzero((gz >= z0 - .01) & (gz <= z1 + .01))
    if not len(I) or not len(J): continue
    X, Z = np.meshgrid(gx[I], gz[J], indexing="ij"); a, b, c = t; d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
    if abs(d) < 1e-9: continue
    l0 = ((b[2] - c[2]) * (X - c[0]) + (c[0] - b[0]) * (Z - c[2])) / d; l1 = ((c[2] - a[2]) * (X - c[0]) + (a[0] - c[0]) * (Z - c[2])) / d; y = l0 * a[1] + l1 * b[1] + (1 - l0 - l1) * c[1]; o = (l0 >= -1e-6) & (l1 >= -1e-6) & (l0 + l1 <= 1 + 1e-6)
    S = HG[np.ix_(I, J)]; HG[np.ix_(I, J)] = np.where(o, np.maximum(S, y), S)
RES = Polygon([(-153, -107), (-93, -112), (-20, -120), (5, -122), (30, -121), (59, -113), (84, -100), (103, -87), (112, -74), (111, -45), (102, -12), (88, 34), (56, 138), (50, 157), (-154, 157), (-145, 100), (-143.5, 55), (-149.5, 0), (-156, -50)])
XX, ZZ = np.meshgrid(gx, gz, indexing="ij"); pt = shapely.points(XX, ZZ); de = np.where(shapely.contains(RES, pt), shapely.distance(RES.exterior, pt), 0); w = np.clip(de / 16, 0, 1); w = w * w * (3 - 2 * w)
M = np.pad(HG, 2, mode="edge"); mx = np.max([M[2 + i:M.shape[0] - 2 + i, 2 + j:M.shape[1] - 2 + j] for i in range(-2, 3) for j in range(-2, 3)], 0)
HH = np.where(HG > 0, HG, HG * (1 - w)); HH = np.maximum(HH, np.where(mx > -.12, np.minimum(np.maximum(HG, -.05) + .16, mx), -9)) + .05; C_ = HH[::2, ::2].copy(); inside = de > 1.0
for _ in range(6):      # nowhere under the backdrop's own ground: lift the corners round any place where it would come through
    hf = RegularGridInterpolator((gx[::2], gz[::2]), C_, bounds_error=False, fill_value=0); up_ = np.where(inside & (HG > -1.4), HG + .05 - hf(np.stack([XX, ZZ], -1)), 0).clip(0)
    if up_.max() < .005: break
    U_ = np.pad(up_, 1); U_ = np.max([U_[1 + i:U_.shape[0] - 1 + i, 1 + j:U_.shape[1] - 1 + j] for i in (-1, 0, 1) for j in (-1, 0, 1)], 0); C_ = C_ + U_[::2, ::2]
hf = RegularGridInterpolator((gx[::2], gz[::2]), C_, bounds_error=False, fill_value=0)
H = lambda x, z: hf(np.stack([np.asarray(x, float), np.asarray(z, float)], -1)).reshape(np.shape(x))

# ---- what lies where: the first named wins
P2 = lambda *L: Polygon(L).buffer(0)
uv2 = lambda *L: Polygon([tuple(W(u, v)[[0, 2]]) for u, v in L]).buffer(0)
FEN = Polygon([tuple(p[[0, 2]]) for p in ring_]); LAY = []; done = []
def lay(m, g): g = g.intersection(RES).difference(FEN); g = g.difference(unary_union(done)) if done else g; LAY.append((m, g)); done.append(g.buffer(.001))
PATH = P2((-15, -87), (-14.5, -91), (-5, -94), (-3, -92.5), (12, -91.3), (27, -88.5), (50, -78), (62, -68), (72, -57), (81, -45), (86, -37.5), (91.5, -37), (92, -27.5), (88.6, -24), (89.3, -5), (88, 4), (83.5, 15), (78, 26), (71.5, 36), (73, 42), (67.5, 49.5), (63, 48), (59, 57), (47, 70), (31, 81.5), (17, 88), (16.5, 95), (3, 98), (0, 94.5), (-23, 93.5), (-42, 88), (-55, 77), (-66, 63), (-72, 52), (0, 0))
NARROW = FEN.buffer(3.4)                                   # past the stand and the terraces the path keeps one width
ASPH = unary_union([P2((-17, -100.5), (15, -99.8), (42, -99), (55, -93), (65, -85), (83, -65), (91, -54), (97, -43), (100, -23), (98.8, 0), (97, 12), (87, 31), (73, 51), (58, 73.5), (42, 90), (23, 103), (1, 106), (-28, 105.5), (-35, 108), (-39, 113), (-39, 131), (-43.5, 131), (-43.5, 107), (-46, 103.5), (-65, 103.5), (-69.5, 107), (-69.5, 131), (-74, 131), (-74, 107), (-78, 102.5), (-117, 101), (-117, 91.2), (-62, 92), (-48, 92.2), (-42, 84), (0, 0), (-10, -80)),
                    P2((-20, -91), (-66, -91), (-77, -86.4), (-84, -87), (-88, -84), (-92, -92), (-84, -99), (-70, -99.8), (-34, -99.6), (-29.5, -103), (-28.5, -121), (-17.5, -122.5), (-17, -108), (-13, -101), (-2, -99), (-2, -92)), uv2((1.5, -44.6), (63.5, -44.6), (70, -48), (66, -62), (52, -79), (1.5, -79))])
rnd = lambda g, r: g.buffer(r).buffer(-2 * r).buffer(r)      # drives and paths turn in curves
ASPH = rnd(ASPH, 1.9)
ISL = P2((-61, 105.3), (-45.8, 105.3), (-44.2, 108.5), (-44.2, 111), (-61.5, 111))
WALK = unary_union([P2((-15, -87), (-14, -91.3), (-60, -91.2), (-73, -87), (-84, -85.3), (-86, -84), (-78, -82), (-68.5, -84.3), (-57.5, -87.6), (-42, -88.6), (-17, -88)), uv2((64.5, -42), (64.5, -44.5), (-1, -44.5), (-1, -42)),
                    P2((-63.5, 103), (-61, 105), (-61.5, 111), (-44.2, 111), (-43.5, 107), (-46, 103.2)), P2((-36.5, 108), (-35, 109.6), (-28, 107.4), (1, 107.8), (12, 107), (12, 105), (1, 106), (-28, 105.5)), P2((-69.5, 131), (-67.5, 131), (-67.5, 107), (-70, 104.5)), P2((-44, 111), (-43.5, 111), (-43.5, 131), (-45.5, 131), (-45.5, 111))])
WALK = rnd(WALK, .9); PATH = rnd(PATH, 1.2)
BEDS = [uv2((62.4, -32.6), (30.9, -32.6), (30.9, -42), (62.4, -42)), uv2((25.6, -32.6), (13.7, -32.6), (13.7, -42), (25.9, -42)), uv2((10.7, -32.5), (3.6, -32.5), (3.0, -41.4), (10.6, -41.9))]
FORE = uv2((71.8, -23), (73.5, -27.7), (63.8, -42.2), (-1, -42.2), (-7.5, -40), (-11.5, -28.6), (2.6, -16), (-5, -11), (-7, -2), (-6, 4.9), (76, 4.9), (73, -10), (73, -23))
TB0, TB1 = 214.0, 277.0; TERR = Polygon([(0, 0)] + [tuple(pol(b, 125)[[0, 2]]) for b in np.arange(217, 253.1, 2)])
CLUB = P2((-115.7, -12.5), (-88.6, -11.5), (-88.6, 9), (-97, 9), (-97.4, 31), (-118.1, 29))
[lay("mulch", b) for b in BEDS]
STANDF = uv2((2, 0), (72, 0), (72, -24.5), (2, -24.5))
lay("path", PATH.difference(STANDF.buffer(6)).difference(TERR).difference(P2((-60, -30), (-60, 100), (-120, 100), (-120, -30)).difference(P2((-60, 62), (-60, 100), (-120, 100))))); lay("path", NARROW.difference(FORE).difference(P2((-60, 9.4), (-60, -30), (-120, -30), (-120, 9.4)))); lay("earth", ISL); lay("path", WALK)
lay("earth", ISL); lay("asphalt", ASPH.difference(TERR.buffer(0)).difference(FORE))
lay("forecourt", FORE)
LAWNN = P2((-17, -88), (-36.5, -70), (-44, -64), (-68, -84.2), (-57.5, -87.6), (-42, -88.7)); lay("lawn", LAWNN)
tri_ = P2((-68, 92), (-48, 92.4), (-40, 84), (-60, 66), (-75, 75)); lay("lawn", tri_)
lay("forecourt", CLUB.buffer(2.2)); lay("lawn", P2((-98, 32), (-98, -10), (-70, -10), (-70, 32)))
lay("verge", RES.difference(RES.buffer(-9))); lay("earth", RES)
open(OUT + "/keep.wkb", "wb").write(shapely.to_wkb(unary_union([g for m, g in LAY if m not in ("earth", "verge")] + [FEN.buffer(2), STANDF.buffer(3), uv2((0, 1), (72, 1), (72, -34), (0, -34))]).buffer(.5)))      # nothing grows here: trees.py
tb = [sbox(x, z, x + 4, z + 4) for x in np.arange(-160, 120, 4.0) for z in np.arange(-128, 160, 4.0)]
# the oval's mown grass runs right to the fence (the photo from the east, 2023): the match's field is the largest ellipse
# inside this egg-shaped fence, and the strip left between them, 0 to 5 m wide, lay 0.3 m down and near black
el_ = lambda o, a=math.radians(-58.6): Polygon([(-1.04 + (92.68 + o) * math.cos(t) * math.cos(a) - (71.45 + o) * math.sin(t) * math.sin(a), .76 + (92.68 + o) * math.cos(t) * math.sin(a) + (71.45 + o) * math.sin(t) * math.cos(a)) for t in np.linspace(0, 2 * math.pi, 361)[:-1]])
k.paint("land_oval", (74, 142, 28), rough=.96, tex=LAND["lawn"][1]); sg = FEN.buffer(.15).difference(el_(.3)); T = []
for g_ in getattr(sg, "geoms", [sg]):
    if g_.area > .01: T += [np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(g_).geoms]
T = np.array(T); d1, d2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; n = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; T[n > 0] = T[n > 0][:, ::-1]; k.add("land_oval", np.stack([T[..., 0], np.full(T.shape[:2], -.12), T[..., 1]], -1), uv=T / 12.0, node="land")
for m, g in LAY:
    if g.is_empty: continue
    shapely.prepare(g); T = []
    for c in tb:
        if not shapely.intersects(g, c): continue
        r = c if shapely.contains(g, c) else g.intersection(c)
        for q in getattr(r, "geoms", [r]):
            if q.geom_type != "Polygon" or q.area < 1e-3: continue
            T += [np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(q).geoms]
    if not T: continue
    T = np.array(T); yy_ = H(T[..., 0], T[..., 1]) + (.012 if m != "earth" and m != "verge" else 0); d1, d2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; n = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; T3 = np.stack([T[..., 0], yy_, T[..., 1]], -1); T3[n > 0] = T3[n > 0][:, ::-1]; tt = T3[..., [0, 2]] / (12.0 if LAND[m][1] is soft else 6.0); k.add("land_" + m, T3, uv=tt, node="land")
# kerbs: a pale edge along the asphalt's outside
def line(m, a, b, w, o=.08):
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.array([-d[1], d[0]]) * w / 2; n = max(1, int(np.ceil(np.linalg.norm(b - a) / 2)))
    for i in range(n): p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; c = [p - s, q - s, q + s, p + s]; add(m, quad(*[np.array([x, float(H(x, z)) + o, z]) for x, z in c]), node="land")
for m, g in LAY:
    if m == "asphalt":
        for r in getattr(g, "geoms", [g]):
            q = np.array(r.exterior.simplify(.08).coords)
            for a, b in zip(q[:-1], q[1:]):
                if np.linalg.norm(b - a) > .05 and FEN.distance(Point((a + b) / 2)) > 9: line("hd_white", a, b, .22, .12)
# bays: along the ring's inner side all the way round, the south strip and the car park behind the stand (photo from the east)
pe = LineString([(12, -91.3), (27, -88.5), (50, -78), (62, -68), (72, -57), (81, -45), (85.5, -38.5)]), LineString([(88.7, -20), (89.3, -5), (88, 4), (83.5, 15), (78, 26), (72, 35)]), LineString([(66, 50), (59, 57), (47, 70), (31, 81.5), (18, 87.5)]), LineString([(-4, 94.3), (-23, 93.5), (-41, 88.5)])
for L in pe:
    for s in np.arange(2 if L is not pe[0] else 27, L.length, 2.6):
        a, b = np.array(L.interpolate(s - .5).coords[0]), np.array(L.interpolate(s + .5).coords[0]); d = (b - a) / np.linalg.norm(b - a); c = (a + b) / 2; o = np.array([-d[1], d[0]]); line("line_white", c - o * .25, c - o * 5.2, .11, .08)
for x in np.arange(-115.5, -83, 2.6): line("line_white", (x, 92.0), (x, 97.0), .11)
for u in np.arange(3, 63, 2.6): line("line_white", W(u, -44.8)[[0, 2]], W(u, -49.8)[[0, 2]], .11)
for u in np.arange(3, 52, 2.6): line("line_white", W(u, -73.8)[[0, 2]], W(u, -78.8)[[0, 2]], .11)
for z in np.arange(93.2, 102.6, 1.15): line("line_white", (-63.4, z), (-60.8, z), .55)
for z in np.arange(95.6, 105.4, 1.15): line("line_white", (-2.3, z + 1), (.2, z + 1), .55)
for i in range(6): line("line_yellow", (-4.8, 94.9 + i * .75), (-2.6, 95.6 + i * .75), .3); line("line_yellow", (89.4, -26.8 + i * .75), (93.2, -26.2 + i * .75), .3)

# lamp posts along the drive and the forecourt (photo from the north-west)
for u, v in ((48.4, -41.4), (33.9, -42.4), (14.3, -41.2), (7.9, -42.4), (64.9, -36.7), (81.3, -23.5), (99.8, 6.1)):
    p = W(u, v); p[1] = float(H(p[0], p[2])); d = -f if v < -40 else e * .7 + f * .7; add("hd_steel", tube(p, p + up * 4.4, .06, n=8), box(p + up * 4.42 + d * .3, d * .38, up * .04, np.cross(up, d) * .14))

# ---- the terraces: four pale kerbs round the south-west end, the lawn between them, the outer path along the top, a bank down behind it
hs = lambda b: float(np.interp(b, [217, 220, 224, 230, 236, 243, 249, 253], [.12, .2, .5, .88, 1, 1, .72, .5]))
po = lambda b: float(np.interp(b, [217, 219, 221.3, 223.8, 229.5, 233, 237, 243, 253], [18.6, 17.2, 15.1, 13.4, 11.9, 12.0, 12.4, 12.4, 12.2]))
KB = [(3.4, .06, .30), (5.1, .30, .67), (6.8, .67, 1.03), (8.55, 1.03, 1.40)]
def tprof(b, kerbs):
    s, o = hs(b), po(b); r = [(-.05, .055, None), (3.35, .055, "path")]; y = .055
    for x, a, t in KB:
        if kerbs: r += [(x, max(.055, a * s), "lawn"), (x, t * s, "kerb"), (x + .28, t * s, "kerb")]
        else: r += [(x, max(.055, a * s), "lawn"), (x + .14, max(.055, (a + t) / 2 * s), "lawn"), (x + .28, max(.055, (a + t) / 2 * s), "lawn")]
    return r + [(o - 2.0, 2.45 * s, "lawn"), (o, 2.45 * s, "path"), (o + 1.2, 2.3 * s, "verge"), (o + 8.5, None, "earth")]
bs = np.arange(217, 253.01, 1.5); S = []
for b in bs:
    kb = b >= 226; R = float(fr(b)); L = []
    for x, y, m in tprof(b, kb):
        p = pol(b, R + x); p[1] = (float(H(p[0], p[2])) + .02) if y is None else y; L.append((p, m))
    S.append((L, kb))
MATS = dict(path="land_path", lawn="land_lawn", verge="land_verge", earth="land_earth", kerb="hd_kerb"); k.paint("hd_kerb", (196, 186, 160), .9); TT = {}
for (A, ka), (C, kc) in zip(S[:-1], S[1:]):
    for i in range(1, len(A)):
        m = A[i][1] if ka and kc or A[i][1] != "kerb" else "lawn"; q = quad(A[i - 1][0], C[i - 1][0], C[i][0], A[i][0]); q = q[:, ::-1] if np.cross(q[0, 1] - q[0, 0], q[0, 2] - q[0, 0])[1] < 0 else q; TT.setdefault(MATS[m], []).append(q)
for m, T in TT.items(): T = np.concatenate(T); k.add(m, T, uv=T[..., [0, 2]] / (12.0 if "path" not in m else 6.0), node="land")
for L, _ in (S[0], S[-1]):      # the cut ends, closed with turf
    for (p, _), (q, _) in zip(L[:-1], L[1:]): add("hd_turf", quad(p * [1, 0, 1], q * [1, 0, 1], q, p), node="land")
k.paint("hd_turf", (100, 116, 58), .96)
# two of the kerbs run on in front of the clubrooms, on the lawn rising to them
def clubx(z): return -97.5 if z > 8.4 else -89.4
Lc = []
for b in np.arange(253, 279.1, 1.3):
    R = float(fr(b)); t = math.radians(b); z = -(R + 6) * math.cos(t); lim = abs(clubx(z)) / abs(math.sin(t)) - R; ks = z > 9.4; rr = [(3.35, .055), (3.4, .06), (3.4, .28), (3.68, .28), (5.1, .34), (5.1, .62), (5.38, .62), (max(5.6, lim), 1.15)] if ks else [(.1, .06)] * 4 + [(1.6, .3)] * 3 + [(max(3.7, lim), 1.75)]
    Lc.append(([pol(b, R + x, y) for x, y in rr], ks))
for (A, ka), (C, kc) in zip(Lc[:-1], Lc[1:]):
    for i in range(7):
        q = quad(A[i], C[i], C[i + 1], A[i + 1]); m = "hd_kerb" if ka and kc and i in (1, 2, 4, 5) else "land_lawn"; q = q[:, ::-1] if np.cross(q[0, 1] - q[0, 0], q[0, 2] - q[0, 0])[1] < -1e-9 else q; k.add(m, q, uv=q[..., [0, 2]] / 12.0, node="land")

# ================================================================================================ the clubrooms (heights off the photo from the field, plan off the aerial)
def poly_wall(m, a, b, y0, y1): a, b = np.array([a[0], 0, a[1]], float), np.array([b[0], 0, b[1]], float); add(m, quad(a + up * y0, b + up * y0, b + up * y1, a + up * y1))
A_, B_, C_, D_ = (-115.7, -12.5), (-101.2, -11.8), (-102.8, 30.5), (-118.1, 28.9); RY = 6.5; Q3 = lambda x, y, z: np.array([x, y, z], float)
for a, b in ((A_, B_), (B_, C_), (C_, D_), (D_, A_)): poly_wall("hd_brick", a, b, -.6, 5.5); poly_wall("hd_white", a, b, 5.5, RY + .3)
add("hd_white", quad(*[Q3(x, RY, z) for x, z in (A_, B_, C_, D_)]))
xe = lambda z, o=0: -101.2 - (z + 11.8) * 1.6 / 42.3 + o      # its field side
# the name sign along the field side, on posts above the verandas
z0, z1 = -11.6, 30.9; a, b = Q3(xe(z1, .5), 5.95, z1), Q3(xe(z0, .5), 5.95, z0); SH = 2.45
k.paint("hd_club", (255, 255, 255), .7, tex=letters("c", [("SOUTH BUNBURY", .015, .40, .52, .92), ("FOOTBALL CLUB", .43, .80, .52, .92), ("INC", .885, .965, .52, .92)], 1024, 64, (150, 30, 40), bg=(236, 236, 232, 255), font="georgiab.ttf" if os.path.exists("C:/Windows/Fonts/georgiab.ttf") else "timesbd.ttf"))
k.add("hd_club", quad(a, b, b + up * SH, a + up * SH), uv=UVQ, node="polish"); add("hd_white", quad(a - Q3(.12, 0, 0), b - Q3(.12, 0, 0), b + up * SH - Q3(.12, 0, 0), a + up * SH - Q3(.12, 0, 0)))
for t in np.linspace(.01, .99, 16): p = a + (b - a) * t; add("hd_galv", beam(p * [1, 0, 1] + up * RY - Q3(.2, 0, 0), p + up * (SH - .05) - Q3(.2, 0, 0), .07, .07), beam(p * [1, 0, 1] + up * RY - Q3(1.7, 0, 0), p + up * (SH - .4) - Q3(.2, 0, 0), .05, .05))
# south veranda: brick to sill height, dark glass over it, a white roof
vx, zs0, zs1, YS, YE = -97.7, 8.4, 30.3, 3.45, 5.9; F_ = lambda z, y, o=0: Q3(vx - (z - 8.4) * .03 + o, y, z)
add("hd_roof", quad(Q3(xe(zs0), YE + .15, zs0), Q3(xe(zs1), YE + .15, zs1), F_(zs1, YE, .5), F_(zs0, YE, .5))); add("hd_white", quad(F_(zs0, YE - .26, .5), F_(zs1, YE - .26, .5), F_(zs1, YE + .03, .5), F_(zs0, YE + .03, .5)))
add("hd_brick", quad(F_(zs0, 0), F_(zs1, 0), F_(zs1, YS), F_(zs0, YS))); add("hd_white", quad(F_(zs0, YS, .08), F_(zs1, YS, .08), F_(zs1, YS, -.2), F_(zs0, YS, -.2))); add("hd_glass", quad(F_(zs0, YS, -.15), F_(zs1, YS, -.15), F_(zs1, YE, -.15), F_(zs0, YE, -.15)))
for z in np.linspace(zs0, zs1, 10): add("hd_white", beam(F_(z, YS), F_(z, YE), .09, .09))
q = Q3(xe(zs1), 0, zs1); add("hd_brick", quad(F_(zs1, 0), q, q + up * YE, F_(zs1, YE)))
# its two rows of seats in front, on white steps
SX, SYY, sz0, sz1 = (-92.6, -93.5, -94.45, -97.9), (1.35, 1.7, 2.05), 8.75, 20.2
for i in range(3): x0_, x1_, y = SX[i], SX[i + 1], SYY[i]; add("hd_white", quad(Q3(x0_, 0, sz0), Q3(x0_, 0, sz1), Q3(x0_, y, sz1), Q3(x0_, y, sz0)), *[quad(Q3(x0_, 0, z), Q3(x1_, 0, z), Q3(x1_, y, z), Q3(x0_, y, z)) for z in (sz0, sz1)]); add("hd_step", quad(Q3(x0_, y, sz0), Q3(x0_, y, sz1), Q3(x1_, y, sz1), Q3(x1_, y, sz0)))
bars([Q3(SX[0] - .05, SYY[0], sz0 + .05), Q3(SX[0] - .05, SYY[0], sz1 - .05)], .95); bars([Q3(SX[0] - .05, SYY[0], sz1 - .05), Q3(-94.4, SYY[2], sz1 - .05), Q3(-97.6, SYY[2], sz1 - .05)], .95)
# north terrace: a raised floor under a grey roof on white posts, two rows of seats, brick-walled steps down to the field at its north end
tx0, tx1, tz0, tz1, ty = -89.4, xe(-1), -9.8, 8.5, 2.0
add("hd_step", quad(*[Q3(x, ty, z) for x, z in ((tx0, tz0), (tx0, tz1), (tx1 + .35, tz1), (tx1, tz0))])); add("hd_white", quad(Q3(tx0, ty - .28, tz0), Q3(tx0, ty - .28, tz1), Q3(tx0, ty, tz1), Q3(tx0, ty, tz0))); add("hd_brick", quad(Q3(tx0 - .03, 0, tz0), Q3(tx0 - .03, 0, tz1), Q3(tx0 - .03, ty - .2, tz1), Q3(tx0 - .03, ty - .2, tz0))); [add("hd_brick", quad(Q3(tx0, -.4, z), Q3(tx1, -.4, z), Q3(tx1, ty, z), Q3(tx0, ty, z))) for z in (tz0, tz1)]
RF_, RB_ = 5.75, 6.0; k.paint("hd_oldroof", (176, 178, 174), .7); add("hd_oldroof", quad(Q3(tx0 + .4, RF_, tz0 - .3), Q3(tx0 + .4, RF_, tz1 + .3), Q3(tx1, RB_, tz1 + .3), Q3(tx1, RB_, tz0 - .3))); add("hd_white", quad(Q3(tx0 + .4, RF_ - .28, tz0 - .3), Q3(tx0 + .4, RF_ - .28, tz1 + .3), Q3(tx0 + .4, RF_ + .03, tz1 + .3), Q3(tx0 + .4, RF_ + .03, tz0 - .3)))
for z in np.linspace(tz0 + .15, tz1 - .15, 7): add("hd_white", beam(Q3(tx0 - .1, ty, z), Q3(tx0 - .1, RF_, z), .1, .1), beam(Q3(tx0 + .3, RF_ - .12, z), Q3(tx1, RB_ - .12, z), .07, .14))
x_ = tx1 + .4; add("hd_glass", quad(Q3(x_, 2.9, tz0 + .8), Q3(x_, 2.9, tz1 - .8), Q3(x_, 5.2, tz1 - .8), Q3(x_, 5.2, tz0 + .8))); [add("hd_white", beam(Q3(x_ + .03, 2.85, z), Q3(x_ + .03, 5.25, z), .08, .08)) for z in np.linspace(tz0 + .8, tz1 - .8, 9)]
s0 = tz0 + 2.4; r1 = (-91.9, -93.0); add("hd_step", quad(*[Q3(x, ty + .36, z) for x, z in ((r1[0], s0), (r1[0], tz1), (r1[1], tz1), (r1[1], s0))]), *[quad(*[Q3(x, y, z) for y, z in ((ty, s0), (ty, tz1), (ty + .36, tz1), (ty + .36, s0))]) for x in r1], quad(Q3(r1[0], ty, s0), Q3(r1[1], ty, s0), Q3(r1[1], ty + .36, s0), Q3(r1[0], ty + .36, s0)))
bars([Q3(tx0 - .02, ty, tz0 + .1), Q3(tx0 - .02, ty, tz1)], 1.0); bars([Q3(tx0, ty, tz0 + .05), Q3(-93.4, ty, tz0 + .05)], 1.0); bars([Q3(-95.0, ty, tz0 + .05), Q3(-100.9, ty, tz0 + .05)], 1.0); bars([Q3(tx0, ty, tz1 - .02), Q3(-92.6, ty, tz1 - .02)], 1.0)
sx, zA, zB, NQ = -93.4, tz0, tz0 - 1.4, 12; add("hd_step", quad(Q3(sx, ty, zA), Q3(sx - 1.6, ty, zA), Q3(sx - 1.6, ty, zB), Q3(sx, ty, zB)))
for j in range(1, NQ): y = ty * (1 - j / NQ); x = sx + .29 * (j - 1); add("hd_conc", box(Q3(x + .145, y / 2, (zA + zB) / 2), (.145, 0, 0), up * (y / 2), (0, 0, .7)))
xf = sx + .29 * (NQ - 1)
for z in (zB, zA - .12): add("hd_brick", *[quad(Q3(sx - 1.6, 0, z + d), Q3(sx, 0, z + d), Q3(sx, ty + 1.0, z + d), Q3(sx - 1.6, ty + 1.0, z + d)) for d in (0, .12) if z == zB], *[quad(Q3(sx, 0, z + d), Q3(xf + .3, 0, z + d), Q3(xf + .3, 1.0, z + d), Q3(sx, ty + 1.0, z + d)) for d in (0, .12)], quad(Q3(sx, ty + 1, z), Q3(xf + .3, 1, z), Q3(xf + .3, 1, z + .12), Q3(sx, ty + 1, z + .12)), quad(Q3(xf + .3, 0, z), Q3(xf + .3, 0, z + .12), Q3(xf + .3, 1, z + .12), Q3(xf + .3, 1, z)))
add("hd_brick", quad(Q3(sx - 1.6, 0, zA), Q3(sx - 1.6, 0, zB), Q3(sx - 1.6, ty + 1, zB), Q3(sx - 1.6, ty + 1, zA)))
# annex, doors and windows on the road side and the north end, solar panels
add("hd_white", box((-113.9, 1.3, 33.3), (3.4, 0, .15), up * 1.9, (-.12, 0, 3.0)))
for t0, t1, y0, y1, m in ((.06, .16, .1, 2.3, "hd_white"), (.24, .34, 1.1, 2.2, "hd_glass"), (.42, .52, 1.1, 2.2, "hd_glass"), (.60, .70, 1.1, 2.2, "hd_glass"), (.80, .86, .1, 2.2, "hd_white")):
    p, q = [np.array([A_[0] + (D_[0] - A_[0]) * t - .04, 0, A_[1] + (D_[1] - A_[1]) * t]) for t in (t0 * .5, t1 * .5)]; add(m, quad(p + up * y0, q + up * y0, q + up * y1, p + up * y1))
for x0_, x1_, y0, y1, m in ((-114.2, -112.9, .1, 2.2, "hd_white"), (-110.8, -108.2, 1.1, 2.2, "hd_glass"), (-106, -103.4, 1.1, 2.2, "hd_glass")): zz = lambda x: A_[1] + (B_[1] - A_[1]) * (x - A_[0]) / (B_[0] - A_[0]) - .04; add(m, quad(np.array([x0_, y0, zz(x0_)]), np.array([x1_, y0, zz(x1_)]), np.array([x1_, y1, zz(x1_)]), np.array([x0_, y1, zz(x0_)])))
k.paint("hd_solar", (28, 34, 50), .2, .2)
for x, z in ((-110.5, 1.5), (-107.0, 2.5), (-111.0, 6.5), (-107.6, 7.5), (-111.6, 11.5), (-108.0, 12.5), (-112.4, 17), (-108.8, 18), (-113.2, 24)): add("hd_solar", quad(*[np.array([x + a, RY + .15 + (.45 if b < 0 else 0), z + b]) for a, b in ((-1.5, 1.4), (1.5, 1.4), (1.5, -1.4), (-1.5, -1.4))]))
# the red shed north-east, two water tanks south-west of the stand
k.paint("hd_rust", (120, 52, 42), .7); c = np.array([92.5, float(H(92.5, -83)), -83]); a = np.array([.62, 0, .78]) * 3.9; b = np.array([.78, 0, -.62]) * 1.7; add("hd_rust", box(c + up * 1.3, a, up * 1.4, b))
for x, z in ((-127.0, -25.6), (-129.5, -30.2)): y = float(H(x, z)); add("hd_galv", tube((x, y - .2, z), (x, y + 3.2, z), 2.0, n=20), tube((x, y + 3.2, z), (x, y + 3.6, z), 2.0, .05, n=20))
