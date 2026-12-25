# What the 1990 broadcast shows past the Lewis Street stand and over the Gorringe's roof (frame 4185, eye 12.2 m, solved from the stands and the field's lines): the long blue ridge south of the
# town, a white two-storey building at the end of the stand, tall dark trees over the Gorringe's roof. Needs polish.py's names.
EYE4 = np.array([-58.634, -58.321]); DIR4 = math.atan2(9.846, 1.480); F4 = 893 / 2 / math.tan(math.radians(18.391 / 2)); TILT4 = math.atan2(.933, math.hypot(9.846, 1.480))      # DIR4: from x toward z; the frame's right is the smaller x
def seen4(u, d): a = DIR4 + math.atan((u - 595) / F4); return EYE4 + d * np.array([math.cos(a), math.sin(a)])
def y4(v, d): return 12.172 - d * math.tan(TILT4 + math.atan((v - 446.5) / F4))
def u4(q): q = np.asarray(q, float) - EYE4; a = np.arctan2(q[..., 1], q[..., 0]) - DIR4; a = (a + math.pi) % (2 * math.pi) - math.pi; return 595 + F4 * np.tan(np.clip(a, -1.4, 1.4)), np.hypot(q[..., 0], q[..., 1]), a
RIDGE4 = np.array([(110, 16), (340, 17), (420, 20), (500, 24), (540, 26), (620, 23), (740, 24), (780, 29), (820, 26), (860, 23), (940, 21), (1020, 5), (1070, 0), (1190, -14)], float)      # the ridge against the sky, column and row, read off the frame every 40 columns; past column 1070 it leaves the frame and goes on at the same slope
def ridge():
    """the far land's own ridge stood 50 to 100 m under the one in the frame (its heights are averaged over 200 m): raised to it, the rise dying out to both sides"""
    G = [p for p in B1.prims if p.node == "bg_far_terrain"]; col = np.arange(-500, 1500, 25.0)
    for turn_ in range(5):
        V = np.concatenate([p.V.reshape(-1, 3) for p in G]); u, d, a = u4(V[:, [0, 2]]); i = (np.abs(a) < .5) & (d > 4400) & (d < 8200); el = np.arctan2(V[:, 1] - 12.172, d); g = np.ones(len(col))
        for n, c in enumerate(col):
            j = i & (np.abs(u - c) < 45)
            if not j.any(): continue
            m = np.where(j)[0][np.argmax(el[j])]; want = y4(np.interp(c, RIDGE4[:, 0], RIDGE4[:, 1]), d[m]); g[n] = np.clip((want - 90) / max(V[m, 1] - 90, 40), 1, 2.4)
        g = 1 + (g - 1) * ss(np.clip((col + 500) / 560, 0, 1)) * (1 - ss(np.clip((col - 1190) / 280, 0, 1))); g = gaussian_filter(g, 1.0)
        def up(W):
            u, d, a = u4(W[:, [0, 2]]); k_ = np.where(np.abs(a) < .5, np.interp(u, col, g, left=1, right=1), 1) - 1; w = ss(np.clip((d - 4000) / 900, 0, 1)) * (1 - ss(np.clip((d - 8200) / 1500, 0, 1))); W = W.copy(); W[:, 1] = np.where(W[:, 1] > 90, 90 + (W[:, 1] - 90) * (1 + k_ * w), W[:, 1]); return W
        B1.bend("bg_far_terrain", "", up)
    V = np.concatenate([p.V.reshape(-1, 3) for p in G]); u, d, a = u4(V[:, [0, 2]]); i = (np.abs(a) < .5) & (d > 4400); r = 446.5 + F4 * np.tan(np.arctan2(12.172 - V[:, 1], d) - TILT4); print("ridge rows", [(c, int(r[i & (np.abs(u - c) < 50)].min())) for c in range(100, 1200, 100)], "highest", round(float(V[i & (u > 0) & (u < 1190), 1].max())))
def white_house():
    """right behind the end of the Lewis Street stand: white, two storeys, a grey-green hipped roof, a lower white wing to its right; it stands square to the streets"""
    e = np.array([-.712, .702]); n = np.array([-.702, -.712]); R_ = seen4(823, 253); w = next(w for w in np.arange(4, 14, .05) if u4(R_ - e * w)[0] < 767); L_ = R_ - e * w; dp = 9.0; g = min(lie(L_), lie(R_), lie(R_ - n * dp)) - .4; ye, ys = y4(200, 252), y4(230, 252); WH = (232, 234, 234); fr = (120, 124, 126); at = lambda u: float(min(np.arange(0, w, .05), key=lambda s: abs(u4(L_ + e * s)[0] - u))); sq9 = lambda u, v0, v1, h: (at(u) - h, at(u) + h, y4(v1, 252), y4(v0, 252), "win")
    F_ = Polygon([L_, R_ + e * 3.2, R_ + e * 3.2 - n * dp, L_ - n * dp]).buffer(1.2); out = 0; near = {}
    for p in B1.prims:
        if not p.node.startswith(("bg_bld", "bg_roof")) or not p.keep.any(): continue
        c = p.V.mean(1); k_ = p.keep & (np.hypot(c[:, 0] - R_[0], c[:, 2] - R_[1]) < 40)
        if not k_.any(): continue
        lab = comps(p)
        for i in np.unique(lab[k_]):
            s = lab == i; h = shapely.MultiPoint(p.V[s].reshape(-1, 3)[:, [0, 2]]).convex_hull
            if h.area < 1500 and h.intersection(F_).area > .5: p.keep &= ~s; out += int(s.sum())
    wall(L_, R_, n, g, ys, "nh_plain", WH, [sq9(781, 241, 251, .38), sq9(805, 241, 251, .38), *[(at(u) - .45, at(u) + .45, y4(270, 252), y4(257, 252), "win") for u in (778, 788.5, 799)]], fr); wall(L_, R_, n, ys, ye, "nh_plain", WH, [sq9(780, 207.8, 228.0, .42), sq9(804, 207.8, 228.0, .42)], fr)
    for a, b, m in ((R_, R_ - n * dp, e), (R_ - n * dp, L_ - n * dp, -n), (L_ - n * dp, L_, -e)): wall(a, b, m, g, ye, "nh_plain", WH)
    put("nh_plain", beam(v3(L_ + n * .04, ys), v3(R_ + n * .04, ys), .12, .16), (150, 154, 156)); o = .4; q = [L_ - e * o + n * o, R_ + e * o + n * o, R_ + e * o - n * (dp + o), L_ - e * o - n * (dp + o)]; rise = y4(174, 254) - ye; long_ = dp > w; W9 = Wing([q[0], q[1], q[2], q[3]] if long_ else [q[1], q[2], q[3], q[0]], ye + .1, "h", "h", math.degrees(math.atan(rise / (min(w, dp) / 2 + o)))); W9.build("nh_iron", (150, 170, 160), "nh_plain", WH, (206, 210, 206))
    a, b = R_ - n * 1.4, R_ + e * 3.0 - n * 1.4; yw = y4(223.5, 255); wall(a, b, n, g, yw, "nh_plain", WH); wall(b, b - n * 5, e, g, yw, "nh_plain", WH); wall(b - n * 5, a - n * 5, -n, g, yw, "nh_plain", WH); put("nh_plain", box(v3((a + b) / 2 - n * 2.5, yw + .06), v3(e, 0) * 1.65, UP * .06, v3(n, 0) * 2.65), (150, 170, 160)); print("white building", L_.round(1), R_.round(1), "wide", round(w, 1), "eaves", round(ye - g, 1), "today's houses out", out); return F_
def dark_trees(TB, TK):
    """columns, top rows and half widths off the frame; their feet are behind the roof"""
    T_, K_ = [], []
    for n, (u, v, r, d, c) in enumerate(((1034, 70, 27, 238, (44, 56, 40)), (1064, 60, 34, 246, (62, 50, 42)), (1099, 43, 38, 250, (46, 54, 40)), (1135, 21, 44, 254, (36, 50, 38)), (1178, 4, 48, 258, (34, 48, 36)), (1215, -4, 48, 262, (38, 50, 38)), (1048, 96, 30, 234, (38, 54, 40)), (1088, 88, 38, 240, (36, 50, 38)), (1130, 78, 44, 244, (38, 48, 36)), (1176, 66, 48, 246, (44, 50, 36)))):
        q = seen4(u, d); y = lie(q); T_.append((q[0], y - .2, q[1], y4(v, d) - y, r * d / F4, .37 * n % .98)); K_.append(tolin(np.array(c)))
    T_ = np.array(T_, "<f4"); q = TB[:, [0, 2]]; u, d, _ = u4(q); i = shapely.contains_xy(WHITE4.buffer(2.5), q[:, 0], q[:, 1]) | ((u > 768) & (u < 846) & (d > 200) & (d < 262)); print("dark trees over the Gorringe's roof", len(T_), "tall", T_[:, 3].round(0).tolist(), "out of the white building's way", int(i.sum())); j = np.random.default_rng(41).integers(0, 4, len(SLOPE9)); S9_ = np.array([tolin(np.array(c)) for c in ((44, 56, 40), (52, 60, 44), (38, 50, 40), (60, 62, 46))])[j]; print("trees on the slope", len(SLOPE9)); return np.r_[TB[~i], T_, SLOPE9], np.r_[TK[~i], np.array(K_, "<f4"), S9_.astype("<f4")]
TOWN4 = np.array([(-900, 190), (-500, 150), (-150, 108), (0, 100), (100, 95), (300, 90), (500, 73), (700, 60), (900, 55), (1010, 50), (1190, 44), (1400, 40)], float)      # how high the houses climb in the frame, column and row
def slope_houses(n=2600):
    """small houses up the slope behind the near rise, as high as the frame has them; only the walls that face the oval"""
    from scipy.interpolate import LinearNDInterpolator
    V = np.concatenate([p.V.reshape(-1, 3) for p in B1.prims if p.node == "bg_far_terrain"]); V = V[np.hypot(V[:, 0], V[:, 2]) < 7000]; V = np.unique(V.round(2), axis=0); L = LinearNDInterpolator(V[:, [0, 2]], V[:, 1]); HF = lambda x, z: np.where(np.abs(M2T(np.c_[x, z])).max(1) < 1480, np.asarray(G0.height(x, -z), float), L(x, z))
    r = np.random.default_rng(4185); a9 = math.radians(-43.8); U = np.array([math.cos(a9), -math.sin(a9)]); W = np.array([-U[1], U[0]]); g1, g2 = np.meshgrid(np.arange(-6200, 6200, 15.0), np.arange(-6200, 6200, 32.0)); q = g1.ravel()[:, None] * U + g2.ravel()[:, None] * W + r.uniform(-5, 5, (g1.size, 2)); u, d, a = u4(q)
    ok = (np.abs(a) < .5) & (u > -900) & (u < 1400) & (d > 1700) & (d < 6000) & (np.abs(M2T(q)).max(1) > 1500); q, u, d = q[ok], u[ok], d[ok]; Y = L(q[:, 0], q[:, 1]); row = 446.5 + F4 * np.tan(np.arctan2(12.172 - Y - 6, d) - TILT4); nz = gaussian_filter(r.normal(0, 1, (160, 160)), 1.6); nz /= nz.std(); w = nz[((q[:, 0] + 8000) / 100).astype(int) % 160, ((q[:, 1] + 8000) / 100).astype(int) % 160]
    top = np.interp(u, TOWN4[:, 0], TOWN4[:, 1]); ok = np.isfinite(Y) & (row > top + r.exponential(5, len(q))) & (r.random(len(q)) < np.clip(.66 + .28 * w, .12, .95) * np.clip((u + 900) / 800, 0, 1)); q, d, Y = q[ok], d[ok], Y[ok]; ok = cKDTree(FARQ).query(q)[0] > 15; q, d, Y = q[ok], d[ok], Y[ok]; ok = visible(q[:, 0], Y, q[:, 1], HF, 5.0); q, d, Y = q[ok], d[ok], Y[ok]; i = r.permutation(len(q))[:n]; O, K_ = [], []
    for (x, z), y in zip(q[i], Y[i]):
        w_, l_, h_ = r.uniform(4.4, 6.0), r.uniform(5.5, 8.5), r.uniform(3.4, 6.2); f = r.integers(2); s, v = (U, W) if f else (W, U); c = np.array([x, z]); P = lambda a, b_, h: v3(c + s * a * l_ + v * b_ * w_, y + h); wc, rc = PALE[r.integers(len(PALE))], RF[r.integers(len(RF))]
        e = [P(1, 1, h_), P(-1, 1, h_), P(-1, -1, h_), P(1, -1, h_)]; g = [P(1, 1, -2), P(-1, 1, -2), P(-1, -1, -2), P(1, -1, -2)]; r0, r1 = P(-.5, 0, h_ + 2.6), P(.5, 0, h_ + 2.6); wl = np.concatenate([quad(g[j], g[(j + 1) % 4], e[(j + 1) % 4], e[j]) for j in range(4)]); wl = wl[((wl.mean(1)[:, [0, 2]] - c) @ c) < 0]
        rf = np.concatenate([quad(e[0], e[1], r0, r1), quad(e[2], e[3], r1, r0), np.array([[e[1], e[2], r0], [e[3], e[0], r1]])]); O += [wl, rf]; K_ += [np.repeat(wc[None], len(wl), 0), np.repeat(rc[None], len(rf), 0)]
    global SLOPEQ; SLOPEQ = q[i]
    global SLOPE9; m = min(1800, len(q)); t = q[r.permutation(len(q))[:m]] + r.uniform(-1, 1, (m, 2)) * 17; y = L(t[:, 0], t[:, 1]); o = np.isfinite(y); t, y = t[o], y[o]; h = r.uniform(8, 13, len(t)); SLOPE9 = np.c_[t[:, 0], y - .3, t[:, 1], h, np.minimum(r.uniform(4.0, 6.6, len(t)), h * .5), r.random(len(t)) * .98].astype("<f4")      # gardens' trees among them: the frame shows as much green as roof
    B1.add("bg_bld_tower_slabs", np.concatenate(O), node="bg_far_houses", col=np.repeat(np.concatenate(K_)[:, None], 3, 1)); print("houses up the slope", len(i), "of", len(q), "in sight, triangles", sum(map(len, O)), "from", int(d.min()), "to", int(d.max()), "m")
def slope_land():
    """the land between those houses: streets, yards and gardens, not dark bush (frame 4185 is as pale between the houses as on them). After hill.py's colours."""
    for p in [p for p in B1.prims if p.node == "bg_far_terrain"]:
        a_ = p.src["attributes"]["COLOR_0"]; a = B1.j["accessors"][a_]; v = B1.j["bufferViews"][a["bufferView"]]; b_ = v.get("byteOffset", 0) + a.get("byteOffset", 0); C = B1.acc(a_).copy(); W = np.zeros((len(C), 3)); W[p.T.ravel()] = p.V.reshape(-1, 3)
        n = np.array([len(x) for x in cKDTree(SLOPEQ).query_ball_point(W[:, [0, 2]], 130.0)]); u, d, a9 = u4(W[:, [0, 2]]); row = 446.5 + F4 * np.tan(np.arctan2(12.172 - W[:, 1], d) - TILT4); w = (ss(np.clip(n / 10.0, 0, 1)) * ss(np.clip((row - np.interp(u, TOWN4[:, 0], TOWN4[:, 1]) - 2) / 12, 0, 1)))[:, None] * .7; t = tolin(np.array((84, 92, 74)))[None] * np.random.default_rng(8).uniform(.85, 1.12, (len(C), 1)); c = C[:, :3] / 65535.0 * (1 - w) + t * w
        C[:, :3] = np.clip(c * 65535, 0, 65535).astype(C.dtype); B1.b[b_:b_ + C.nbytes] = C.tobytes(); print("corners of the far land among the slope's houses", int((w > .4).sum()))
ridge(); WHITE4 = white_house()
