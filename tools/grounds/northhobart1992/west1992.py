# west1992.py: run by polish.py (after inside.py). The west side against the 1992 aerial: the standing terrace up to the wall in Letitia Street, the Lewis Street stand on it, the
# Gorringe stand's street roofs, the low steps and pale boxes before it.
STONE = np.array((115, 109, 103.)); STEEL = (118, 122, 122); n0 = sum(COUNT.values())
WBN = len(R.WB_LINES); WBY = [WB_Y0 + WB_R * i for i in range(WBN + 1)]
wall_in = LineString(P2X(R.WB_WALL, 8.0)); GORW = shapely.convex_hull(shapely.multipoints(np.array(STAND["gor_walls"].exterior.coords))).buffer(-.05); LEWP = Polygon(np.array(STAND["lewis"].exterior.coords)).buffer(-.02)
def upper(i):
    """the ground above riser i (from 1), as an outline at that step's height"""
    L = R.WB_LINES[i - 1]; y = WBY[i]; a, b = np.array(L[0], float), np.array(L[1], float); low = a + (a - b) / np.linalg.norm(a - b) * 400; e, f = np.array(L[-1], float), np.array(L[-2], float)
    if i <= 11: hi = e + (e - f) / np.linalg.norm(e - f) * 60; P = [low, *L[:-1], L[-1], hi, (5200, hi[1])]
    else: P = [low, *L, (5200, e[1] + 2)]
    return Polygon(P2X([*P, (5200, 3600), (low[0], 3600)], y)).buffer(0)
UPS = [upper(i) for i in range(1, WBN + 1)]
body = STAND["east_bank"].difference(GORW).difference(LEWP); wl = np.array(wall_in.coords); street = Polygon(np.r_[wl, [wl[-1] + (-40, 0)], [wl[0] + (-40, 0)]]).buffer(0)
body = body.difference(street); body = max(shapely.get_parts(body), key=lambda q: q.area) if body.geom_type != "Polygon" else body
TREADS = []
for i in range(WBN + 1):
    q = body if i == 0 else body.intersection(UPS[i - 1])
    for u in UPS[i:]: q = q.difference(u)
    TREADS.append(shapely.multipolygons([g for g in shapely.get_parts(q) if g.geom_type == "Polygon" and g.area > .02]))
print("west terrace", len(TREADS), "levels", np.round(WBY, 2).tolist(), "areas", [round(t.area, 1) for t in TREADS])
r26 = np.random.default_rng(26)
for i, T_ in enumerate(TREADS):
    y = WBY[i]
    for P in shapely.get_parts(T_):
        P = P.simplify(.01); t = shapely.get_coordinates(shapely.get_exterior_ring(shapely.get_parts(shapely.constrained_delaunay_triangles(P)))).reshape(-1, 4, 2)[:, :3]; c = STONE * r26.uniform(.96, 1.05)
        a_ = x2(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); t = np.where((a_ > 0)[:, None, None], t[:, ::-1], t); put("nh_hard", np.stack([t[..., 0], np.full(t.shape[:2], y), t[..., 1]], 2), c, t / 3.0, "nh_west")
        for R_ in [P.exterior, *P.interiors]:
            X = np.array(R_.coords)
            for a, b in zip(X[:-1], X[1:]):
                L = np.linalg.norm(b - a)
                if L < .02: continue
                m = Point((a + b) / 2)
                if i < WBN and any(TREADS[j].distance(m) < .03 for j in range(i + 1, WBN + 1)): continue
                lo = [WBY[j] for j in range(i) if TREADS[j].distance(m) < .03]; y0 = (min(lo) - .03) if lo else min(y - .1, float(np.min(land_h([a[0], b[0]], [a[1], b[1]]))) - .4); sq("nh_hard", a, b, y0, y, STONE * .82, "nh_west")
# the half steps against the wall
for i in range(12, WBN + 1):
    e = R.WB_LINES[i - 1][-1]; q = Polygon(P2X([(e[0] - 1, e[1] - 4.5), (4420, e[1] - 1.5), (4420, e[1] + 2.5), (e[0] - 1, e[1])], WBY[i])).difference(street)
    for P in shapely.get_parts(q):
        if P.geom_type != "Polygon" or P.area < .02: continue
        X = np.array(P.exterior.coords)[:-1]; y = WBY[i] - WB_R / 2; put("nh_hard", poly3([v3(p, y) for p in X]), STONE, node="nh_west"); [sq("nh_hard", X[j], X[(j + 1) % len(X)], y - WB_R / 2 - .02, y, STONE * .85, "nh_west") for j in range(len(X))]
# the wall along the street: 1.7 m above the footpath, its coping, its buttresses are the steps' own ends
w = along(wl, 4.0); hs = Hz("out", w[:, 0], w[:, 1])
for a, b, ya, yb in zip(w[:-1], w[1:], hs[:-1], hs[1:]): prism(a, b, .20, ya - 1.6, yb - 1.6, ya + 1.7, yb + 1.7, "nh_hard", (172, 162, 142), "nh_west")
e0 = GORW.exterior.interpolate(GORW.exterior.project(Point(w[0]))); e0 = np.array(e0.coords[0])
if np.linalg.norm(e0 - w[0]) > .15: prism(e0, w[0], .20, hs[0] - 1.6, hs[0] - 1.6, hs[0] + 1.7, hs[0] + 1.7, "nh_hard", (172, 162, 142), "nh_west")
print("street wall", w[0].round(1), w[-1].round(1), "to the Gorringe's end", np.linalg.norm(e0 - w[0]).round(2), "m; to the Lewis stand", round(LEWP.distance(Point(w[-1])), 2), "m; footpath", hs.round(1).tolist())
e1 = np.array(LEWP.exterior.interpolate(LEWP.exterior.project(Point(w[-1]))).coords[0])
if np.linalg.norm(e1 - w[-1]) > .1: prism(w[-1], e1, .20, hs[-1] - 1.6, hs[-1] - 1.6, hs[-1] + 1.7, hs[-1] + 1.7, "nh_hard", (172, 162, 142), "nh_west")
# rails: along the front edge, across the terrace, and the standing crowd's barriers (photos of 2014 and 2023: steel pipe, 1.1 m, two posts to a bay)
rod = lambda P, r=.028, n=5: [put("nh_plain", tube(a, b, r, r, n), STEEL, node="nh_west") for a, b in zip(P[:-1], P[1:])]
def rails(X, ys, h=1.08, step=2.4, mid=(.55,)):
    s = LineString(X); m = max(1, int(round(s.length / step))); Q_ = [s.interpolate(j / m, normalized=True).coords[0] for j in range(m + 1)]; y = np.interp(np.linspace(0, 1, m + 1), np.linspace(0, 1, len(ys)), ys)
    for q, y0 in zip(Q_, y): rod([v3(q, y0 - .05), v3(q, y0 + h)])
    for g in (h, *(h * f for f in mid)): rod([v3(q, y0 + g) for q, y0 in zip(Q_, y)])
fr = np.array(P2X(R.WB_FRONT, WBY[0])); c_ = np.array(body.centroid.coords[0]); d = np.gradient(fr, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); nn = np.c_[-d[:, 1], d[:, 0]]; nn *= np.sign((nn * (c_ - fr)).sum(1))[:, None]; f2 = LineString(fr + nn * .12).intersection(body.buffer(-.02))
f2 = max(shapely.get_parts(f2), key=lambda q: q.length); rails(np.array(f2.coords), [WBY[0]])
hr = P2X(R.WB_RAIL, [WBY[0], *WBY[1:6]]); rails(hr, WBY[0:6], step=1.9, mid=())
def barrier(a, b, y):
    d = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a); P = [v3(a, y), v3(a, y + .90), v3(a + d * .16, y + 1.08), v3(b - d * .16, y + 1.08), v3(b, y + .90), v3(b, y)]; rod(P, .030); rod([v3(a, y + .14), v3(b, y + .14)], .022, 4)
    for t in (1 / 3, 2 / 3): rod([v3(a + d * L * t, y), v3(a + d * L * t, y + 1.08)], .022, 4)
nb = 0
for i in (2, 4, 7, 9, 11, 13, 15):
    L = LineString(P2X(R.WB_LINES[i - 1], WBY[i])).parallel_offset(.22, "left"); L = L if TREADS[i].distance(L.interpolate(.6, normalized=True)) < .05 else LineString(P2X(R.WB_LINES[i - 1], WBY[i])).parallel_offset(.22, "right")
    for g in shapely.get_parts(L.intersection(TREADS[i].buffer(-.06))):
        if g.geom_type != "LineString" or g.length < 3: continue
        s = .8 + (i % 3) * .5
        while s + 3.6 < g.length:
            a, b = (np.array(g.interpolate(q).coords[0]) for q in (s, s + 3.6)); s += 5.4
            if hr is not None and LineString([a, b]).distance(LineString(hr)) < .5: continue
            barrier(a, b, WBY[i]); nb += 1
print("barriers", nb)

# the Lewis Street stand: open ends over a raked wall, brown-red posts (2023 photo), the pale strip on the roof's street slope, its gutter
for p in k.find("lewis", "cladding_grey"):
    if p.node == "lewis":
        c = p.V[:, :, [0, 2]]; e = np.ptp(p.V[..., 0], axis=1) > 6; p.keep &= ~e; print("stand's end walls out", int(e.sum()))
LE = np.array([[-100.8, 37.2], [-113.2, 37.75], [-113.35, -2.0], [-102.45, -3.15]])
for f, b in ((LE[0], LE[1]), (LE[3], LE[2])):
    d = v3((b - f) / np.linalg.norm(b - f), 0); n_ = np.array([-d[2], 0, d[0]]) * .09
    for s in (1, -1): pane("nh_hard", [v3(f, 2.0) + n_ * s, v3(b, 2.0) + n_ * s, v3(b, 11.3) + n_ * s, v3(f, 6.35) + n_ * s], (160, 150, 130), d, UP, node="nh_west")
    put("nh_plain", quad(v3(f, 6.35) + n_, v3(b, 11.3) + n_, v3(b, 11.3) - n_, v3(f, 6.35) - n_), (170, 160, 140), node="nh_west"); put("nh_plain", quad(v3(f, 2) + n_, v3(f, 6.35) + n_, v3(f, 6.35) - n_, v3(f, 2) - n_), (150, 140, 122), node="nh_west")
k.drop("lewis", "steel_dark", lambda c: c[:, 1] > 5)
FL = np.array([[-100.55, 36.9], [-102.2, -2.95]])
for t in np.linspace(0, 1, 5): q = FL[0] + (FL[1] - FL[0]) * t; put("nh_plain", beam(v3(q, 5.0), v3(q, 12.95), .20), (96, 50, 46), node="nh_west")
for t in (0, 1): q = LE[1] + (LE[2] - LE[1]) * t; put("nh_plain", beam(v3(q, 10.8), v3(q, 12.95), .20), (96, 50, 46), node="nh_west")
rp_ = np.concatenate([p.V[p.keep] for p in k.find("lewis_roof", "roof_iron")]); g = np.cross(rp_[:, 1] - rp_[:, 0], rp_[:, 2] - rp_[:, 0]); g /= np.linalg.norm(g, axis=1, keepdims=True); g *= np.sign(g[:, 1:2]); j = np.argmin(g[:, 0]); PN, PO = g[j], rp_[j, 0]
def onplane(uv, up):
    h = np.full(len(uv), 14.5)
    for _ in range(8): X = P2X(uv, h); h = PO[1] - ((X[:, 0] - PO[0]) * PN[0] + (X[:, 1] - PO[2]) * PN[2]) / PN[1] + up
    return np.c_[X[:, 0], h, X[:, 1]]
k.drop("lewis_roof", "roof_clear"); s4 = onplane(R.WB_SKY, .05); pane("nh_iron", s4, (196, 206, 184), (s4[3] - s4[0]) / np.linalg.norm(s4[3] - s4[0]), (s4[1] - s4[0]) / np.linalg.norm(s4[1] - s4[0]), node="nh_west"); print("pale strip at", s4.round(1).tolist())
er = np.array([[-113.6, 37.8], [-113.75, -2.35]]); put("nh_plain", beam(v3(er[0] + (-.28, 0), 12.86), v3(er[1] + (-.28, 0), 12.86), .56, .16), (214, 208, 194), node="nh_west")
# the flat-roofed building behind it
yb = float(np.min(land_h(*P2X(R.WB_BLOCK, 11).T))); yt = yb + 3.0; c = P2X(R.WB_BLOCK, yt); print("building behind the stand: land", round(yb, 2), "from the stand", round(LEWP.distance(Polygon(c)), 2))
for i in range(len(c)): a, b = c[i], c[(i + 1) % len(c)]; sq("nh_board", a, b, float(np.min(land_h([a[0], b[0]], [a[1], b[1]]))) - .4, yt + .12, (184, 174, 152), "nh_west")
put("nh_hard", np.array([[v3(p, yt) for p in t] for t in shapely.get_coordinates(shapely.get_exterior_ring(shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(c))))).reshape(-1, 4, 2)[:, :3]]), (122, 113, 98), node="nh_west")
for q in P2X(R.WB_LIGHTS, yt + .2): put("nh_plain", box(v3(q, yt + .12), (.42, 0, .28), (0, .14, 0), (-.28, 0, .42)), (186, 182, 168), node="nh_west")

# the Gorringe stand's street side: five cross roofs, ridges level with the end gables' feet
_rp = np.concatenate([p.V[p.keep] for p in k.find("gor_roof", "roof_gor")]).reshape(-1, 3); _rp = _rp[_rp[:, 1] > 12.38][:, [0, 2]]; _m = _rp.mean(0); dr = np.linalg.svd(_rp - _m)[2][0]; dr = dr * np.sign(dr @ (P2X(R.GR_RIDGE, 12.4) @ np.array([[1, 0], [0, 1]]) * [[-1], [1]]).sum(0)); a = _m; RG = [a - dr * 28, a + dr * 3]      # the roof's own ridge, north-west along dr
nr = np.array([dr[1], -dr[0]]); KI = P2X([r[0] for r in R.GR_R], 10.7); _sh = [-30.62 - (KI[0] - a) @ dr, 0, 0, 0, 2.92 - (KI[4] - a) @ dr]; KI = KI + np.outer(_sh, dr);      # the end ridges in the end gables' own planes
nr *= np.sign((KI[2] - a) @ nr); sK = float(np.mean((KI - a) @ nr)); tN, tS = sorted([(KI[0] - a) @ dr, (KI[4] - a) @ dr])
def behind(c, over=0.0): q = c[:, [0, 2]] - a; s, t = q @ nr, q @ dr; mid = (t > tN + .05) & (t < tS - .05); return np.where(mid, s > .02 + over, s > sK + over)
print("street roofs out:", k.drop("gor_roof", "roof_gor", behind), "ceiling", k.drop("gor_ceiling", "ceiling", behind), "fascia", k.drop("gor_fascia", "fascia", lambda c: behind(c, .3)), "gables", k.drop("gor_roof", "pediment", lambda c: behind(c, .3)))
RE = P2X([r[1] for r in R.GR_R], 10.7) + np.outer(_sh, dr); VI, VE = P2X([v[0] for v in R.GR_V], 9.45), P2X([v[1] for v in R.GR_V], 9.45); EE = P2X(R.GR_E, 9.2); up3 = lambda P, y: [v3(p, q) for p, q in zip(P, y)]; F_ = []
RB = [a + dr * ((K_ - a) @ dr) for K_ in KI]                                   # the main ridge abreast of each cross ridge
F_ = [up3([RB[i], KI[i], KI[i + 1], RB[i + 1]], [12.34, 10.7, 10.7, 12.34]) for i in range(4)] + [up3([KI[i], VI[i], KI[i + 1]], [10.7, 9.45, 10.7]) for i in range(4)]
for i in range(4): F_ += [up3([KI[i], RE[i], VE[i], VI[i]], [10.7, 10.7, 9.45, 9.45]), up3([KI[i + 1], VI[i], VE[i], RE[i + 1]], [10.7, 9.45, 9.45, 10.7])]
HZ = lambda X, x0: 10.7 - .348 * abs(X - x0); EE = np.array(EE); XB = [float(GL(EE[1:2])[0, 0]), float(GL(EE[2:3])[0, 0])]; EE[1] = GW(0.0, float(GL(EE[1:2])[0, 1])); EE[2] = GW(41.0, float(GL(EE[2:3])[0, 1])); print("street corners were at x", np.round(XB, 2), "now 0 and 41"); z0_, z1_ = HZ(0, 4.2), HZ(41, 37.6)
F_ += [up3([GW(4.2, 4.31), GW(0, (z0_ - 9.2) / .348), EE[1], RE[0], KI[0]], [10.7, z0_, z0_, 10.7, 10.7]), up3([EE[2], GW(41, (z1_ - 9.2) / .348), GW(37.6, 4.31), KI[4], RE[4]], [z1_, z1_, 10.7, 10.7, 10.7])]
for x_, z_, e_ in ((0.0, z0_, EE[1]), (41.0, z1_, EE[2])): sq("nh_plain", GW(x_ + (.012 if x_ > 1 else -.012), 13.0), e_, z_ - .24, z_ + .02, (96, 34, 38), "nh_gor")
_q = next(p for p in k.find("gor_roof", "roof_gor")); _at = k.acc(_q.src["attributes"]["TEXCOORD_0"])[_q.T]; _e = _q.V[:, 1] - _q.V[:, 0]; _u = _at[:, 1] - _at[:, 0]; dens = float(np.median(np.linalg.norm(_u, axis=1) / np.maximum(np.linalg.norm(_e, axis=1), 1e-6))); print("roof texture", round(dens, 3), "a metre")
_hc = "COLOR_0" in _q.src["attributes"]
_c0, _c1 = a + dr * -30.6, a + dr * 2.95; CAP = [up3([_c0 - nr * .32, _c1 - nr * .32, _c1, _c0], [12.31, 12.31, 12.45, 12.45]), up3([_c0, _c1, _c1 + nr * .32, _c0 + nr * .32], [12.45, 12.45, 12.29, 12.29])]      # the ridge's capping
for P_ in F_ + CAP:
    P = np.array(P_) + UP * .02; n_ = np.cross(P[1] - P[0], P[2] - P[0]); n_ *= np.sign(n_[1]) / np.linalg.norm(n_); su = np.cross(UP, n_); su /= np.linalg.norm(su); sv = np.cross(n_, su); t = poly3(P)
    if np.cross(t[0, 1] - t[0, 0], t[0, 2] - t[0, 0])[1] < 0: t = t[:, ::-1]
    U_ = np.stack([t @ su, t @ sv], 2) * dens
    for m_, dy_, T_ in ((("roof_gor", 0, t), ("ceiling", -.12, t[:, ::-1] + 0)) if not any(P_ is c for c in CAP) else (("roof_gor", 0, t),)): k.new.setdefault(("nh_gor", m_, _hc), []).append((T_ + UP * dy_, np.tile(n_ * (1 if m_ == "roof_gor" else -1), (len(t), 3, 1)), U_ if m_ == "roof_gor" else U_[:, ::-1], np.ones((len(t), 3, 3)) if _hc else None)); COUNT["nh_gor"] = COUNT.get("nh_gor", 0) + len(t)
# each end's sloping face, whole, from the front hip to the street corner: one plane, eave level all along
for nm_, mt_ in (("gor_roof", "roof_gor"), ("gor_ceiling", "ceiling")):
    for p_ in k.find(nm_, mt_):
        n_ = np.cross(p_.V[:, 1] - p_.V[:, 0], p_.V[:, 2] - p_.V[:, 0]); n_ /= np.linalg.norm(n_, axis=1, keepdims=True) + 1e-12; q_ = GL(p_.V.mean(1)[:, [0, 2]]); ax_ = GL(p_.V.mean(1)[:, [0, 2]] + n_[:, [0, 2]]) - q_
        g_ = p_.keep & (np.abs(ax_[:, 0]) > .2) & ((q_[:, 0] < 4.2) | (q_[:, 0] > 37.6)); p_.keep[g_] = False; print("end face out", nm_, int(g_.sum()))
_ed = lambda c: (lambda q: ((q[:, 0] < 4.6) | (q[:, 0] > 37.3)) & (q[:, 1] > 3.5))(GL(c[:, [0, 2]])); print("end gables: half gables out", k.drop("gor_roof", "pediment", _ed))      # one whole gable at each end, cream boards up both slopes to the ridge (the 1992 aerial)
for i, xg, sx in ((0, 4.2, -1), (4, 37.6, 1)):
    ft = GW(xg, 4.31); o_ = v3(np.array(GW(xg + sx, 4.31)) - np.array(ft), 0); q_ = [v3(ft, 10.68), v3(RB[i], 12.33 + .06 * (i == 4) - .1 * (i == 0)), v3(KI[i], 10.68)]; t = poly3(np.array(q_) + o_ * .03)
    if np.cross(t[0, 1] - t[0, 0], t[0, 2] - t[0, 0]) @ o_ < 0: t = t[:, ::-1]
    put("nh_board", t, (206, 188, 138), node="nh_gor")
    for p in (0, 2): put("nh_plain", beam(q_[p] + o_ * .10 + UP * .04, q_[1] + o_ * .10 + UP * .10, .22, .24), (218, 200, 148), node="nh_gor")
sa = EE[1]; sd = (EE[2] - sa) / np.linalg.norm(EE[2] - sa); sn = np.array([sd[1], -sd[0]]); st = [(p - sa) @ sd for p in (EE[1], RE[0], VE[0], RE[1], VE[1], RE[2], VE[2], RE[3], VE[3], RE[4], EE[2])]; sy = [z0_, 10.7, 9.45, 10.7, 9.45, 10.7, 9.45, 10.7, 9.45, 10.7, z1_]
def top(V): q = V[:, [0, 2]] - sa; g = (np.abs(q @ sn) < .6) & (V[:, 1] > 9.05); W = V.copy(); W[g, 1] = np.interp(q[g] @ sd, st, sy) - .06; return W
k.bend("gor_walls", "brick", top)
for i in range(len(st) - 1):                                                  # the pale boards along the eaves
    p, q = sa + sd * st[i], sa + sd * st[i + 1]; o_ = v3(sn * (1 if (sn @ (sa - RG[0])) > 0 else -1), 0) * .10; put("nh_plain", beam(v3(p, sy[i] - .06) + o_, v3(q, sy[i + 1] - .06) + o_, .05, .20), (206, 198, 180), node="nh_gor")
for q, s in zip(R.GR_VENT, (10.45, 10.3)): c = v3(P2X([q], s + .5)[0], s - .3); put("nh_plain", tube(c, c + UP * .85, .20, .20, 8), (206, 204, 194), node="nh_gor"); put("nh_plain", tube(c + UP * .85, c + UP * 1.12, .32, .06, 8), (216, 214, 206), node="nh_gor")

# the low concrete steps before the stand (three, 1.25 m) and by the yard (two): each step's height shared out between the land at its two sides
def steps(I, O, n):
    yI, yO = (Hz("gnd", *q.T) for q in (I, O)); Y = [yI + (yO - yI) * s / n for s in range(n + 1)]; F = [I + (O - I) * s / n for s in range(n + 1)]
    for s in range(n):
        for i in range(len(I) - 1):
            put("nh_hard", quad(v3(F[s][i], Y[s + 1][i]), v3(F[s][i + 1], Y[s + 1][i + 1]), v3(F[s + 1][i + 1], Y[s + 1][i + 1]), v3(F[s + 1][i], Y[s + 1][i])), (104, 98, 94), node="nh_west"); put("nh_hard", quad(v3(F[s][i], Y[s][i] - (.35 if s == 0 else 0)), v3(F[s][i + 1], Y[s][i + 1] - (.35 if s == 0 else 0)), v3(F[s][i + 1], Y[s + 1][i + 1]), v3(F[s][i], Y[s + 1][i])), (92, 87, 82), node="nh_west")
        for i in (0, -1): p, q, lo = F[s][i], F[s + 1][i], min(yI[i], yO[i]) - .5; put("nh_hard", quad(v3(p, lo), v3(q, lo), v3(q, Y[s + 1][i]), v3(p, Y[s + 1][i])), (95, 90, 85), node="nh_west")
    for i in range(len(O) - 1): put("nh_hard", quad(v3(O[i], Y[n][i] - .3), v3(O[i + 1], Y[n][i + 1] - .3), v3(O[i + 1], Y[n][i + 1]), v3(O[i], Y[n][i])), (95, 90, 85), node="nh_west")      # the top step's back goes down into the yard: the land's edge runs a few cm under it
import shapely.ops
for q in STRIPS: steps(*q)
# the land's edge inside the fence goes down behind the turf: from a low eye a hair of the world's underside showed between the two
_e = FENCE.buffer(-.55).exterior; _e = np.array([_e.interpolate(t).coords[0] for t in np.linspace(0, _e.length, int(_e.length / 1.5) + 1)[:-1]]); _o = np.array([FENCE.buffer(-.53).exterior.interpolate(FENCE.buffer(-.53).exterior.project(Point(p))).coords[0] for p in _e]); _y = ground_y(*_o.T); _y = np.where(np.isfinite(_y), _y, 0); _r = np.roll(np.arange(len(_e)), -1)
for i in range(len(_e)): j = _r[i]; put("nh_soft", quad(v3(_e[i], -.5), v3(_e[j], -.5), v3(_e[j], _y[j] + .004), v3(_e[i], _y[i] + .004)), (112, 94, 68), node="nh_west")
print("lip inside the fence", len(_e), _y.min().round(2), _y.max().round(2))
for B in R.BOXES:
    c = P2X(B, 2.62); fb = FENCE.buffer(.14); g = Polygon(c)
    for _ in range(40):
        if g.intersection(fb).area < 1e-4: break
        o_ = np.array(g.centroid.coords[0]) - np.array(FENCE.centroid.coords[0]); g = shapely.affinity.translate(g, *(o_ / np.linalg.norm(o_) * .05))
    c = np.array(g.exterior.coords)[:-1]; lo = float(np.min(ground_y(*c.T))) - .3
    H9, T9 = 2.62, .10; c = c[::-1] if np.cross(np.r_[c[1] - c[0], 0], np.r_[c[2] - c[1], 0])[2] * np.cross(np.r_[np.diff(P2X(B, 2.62), axis=0)[0], 0], np.r_[np.diff(P2X(B, 2.62), axis=0)[1], 0])[2] < 0 else c; w0 = P2X(B, 2.62); c = np.array([c[np.argmin(np.linalg.norm(c - (w + c.mean(0) - w0.mean(0)), axis=1))] for w in w0]); m = c.mean(0)      # field edge c0 c1, path edge c2 c3
    for a_, b_ in ((c[1], c[2]), (c[3], c[0])):                                # the two long sides, boarded both ways
        d = (b_ - a_) / np.linalg.norm(b_ - a_); o = np.array([d[1], -d[0]]); o = o if o @ (m - a_) > 0 else -o; sq("nh_board", a_, b_, lo, H9, (188, 190, 182), "nh_west"); sq("nh_board", b_ + o * T9, a_ + o * T9, lo, H9, (172, 174, 166), "nh_west"); [put("nh_plain", quad(v3(p_, lo), v3(p_ + o * T9, lo), v3(p_ + o * T9, H9), v3(p_, H9)), (188, 190, 182), node="nh_west") for p_ in (a_, b_)]
    for a_, b_ in ((c[0], c[1]),):                                             # the board over the opening on the field side
        d = (b_ - a_) / np.linalg.norm(b_ - a_); o = np.array([d[1], -d[0]]); o = o if o @ (m - a_) < 0 else -o; put("nh_plain", box(v3((a_ + b_) / 2 + o * .05, H9 - .08), v3(d, 0) * (np.linalg.norm(b_ - a_) / 2 + .05), UP * .36, v3(o, 0) * .035), (196, 197, 188), node="nh_west")
    O_ = [v3(m + (p - m) * 1.05, H9) for p in c]; put("nh_plain", quad(*[p + UP * .10 for p in O_]), (180, 180, 172), node="nh_west"); put("nh_plain", quad(*O_), (140, 138, 128), node="nh_west"); [put("nh_plain", quad(O_[i], O_[(i + 1) % 4], O_[(i + 1) % 4] + UP * .10, O_[i] + UP * .10), (188, 189, 181), node="nh_west") for i in range(4)]
# where a stand's foot (level with the field) is above the street its walls go on down to the ground
for n in ("se", "letitia", "gor_walls"):
    P = shapely.convex_hull(STAND[n]).simplify(.05); X = along(np.array(P.exterior.coords), 4.0); c = np.array(P.centroid.coords[0]); m_ = 0
    for a_, b_ in zip(X[:-1], X[1:]):
        if np.linalg.norm(b_ - a_) < .05: continue
        d = (b_ - a_) / np.linalg.norm(b_ - a_); o = np.array([d[1], -d[0]]); o = o if o @ ((a_ + b_) / 2 - c) > 0 else -o; y = land_h(*np.array([a_ + o * .8, b_ + o * .8]).T)
        if y.min() > -.12: continue
        a2, b2 = a_ + o * .06, b_ + o * .06; pane("nh_hard", [v3(a2, y[0] - .5), v3(b2, y[1] - .5), v3(b2, .06), v3(a2, .06)], (158, 150, 134), v3(d, 0), UP, node="nh_west"); put("nh_hard", quad(v3(a2, .06), v3(b2, .06), v3(b_ - o * .3, .06), v3(a_ - o * .3, .06)), (150, 142, 126), node="nh_west"); m_ += np.linalg.norm(b_ - a_)
    print("foundations", n, round(m_, 1), "m")
print("west side", sum(COUNT.values()) - n0, "triangles")
