# hill.py: run by polish.py after town1990.py. The hill behind the Gorringe Stand, from the two photos that show it (Football Practice and Three Grandstands, both 2023, both cameras solved
# against the stand, the goals and Mount Wellington): the old house with the slate roof, the cream hall and its neighbour, the red brick building; the bush on Knocklofty; the mountain's own dark forest.
EYEP, AZP, ELP, FP = np.array([66.58, 1.60, -17.27]), 236.09, 5.27, 2831.0           # the practice photo's camera; columns and rows of its 960 x 720 picture
def colp(u, d): a = math.radians(AZP + math.degrees(math.atan((u - 480) / FP))); return EYEP[[0, 2]] + d * np.array([math.sin(a), -math.cos(a)])
def rowp(v, d): return EYEP[1] + d * math.tan(math.radians(ELP + math.degrees(math.atan((360 - v) / FP))))
HE, HD = np.array([-.697, -.717]), np.array([-.717, .697])                                 # along Letitia Street's fronts (to the right as seen from the ground) and away from it, as the street map's buildings stand
def ucol(p): q = p - EYEP[[0, 2]]; return 480 + FP * math.tan(math.atan2(q[0], -q[1]) - math.radians(AZP) + (2 * math.pi if math.atan2(q[0], -q[1]) < 0 else 0))
def span(p, u): s = np.linspace(0, 60, 1201); w = np.array([ucol(p + HE * t) for t in s]); return float(np.interp(u, w, s))
HILLB, _n = [], 0
for p in B1.prims:          # today's flat-roofed boxes that stand where the photos show other buildings
    if not p.node.startswith(("bg_bld_block", "bg_roof_block", "bg_roof_plant", "bg_flash", "bg_clad")): continue
    mid = p.V[:, :, [0, 2]].mean(1); nr = np.hypot(*(mid - np.array([-212.0, 150.0])).T) < 90
    if not nr.any(): continue
    lab = comps(p)
    for c in np.unique(lab[nr]):
        i = lab == c; m = p.V[i].reshape(-1, 3)[:, [0, 2]].mean(0)
        if min(np.linalg.norm(m - np.array(q)) for q in ((-199, 175), (-221, 155), (-237, 127), (-200, 176))) < (9 if "plant" not in p.node else 24): p.keep &= ~i; _n += int(i.sum())
print("boxes on the hill out", _n)
CRH, SLA, WHH = (226, 214, 186), (112, 122, 136), (232, 228, 216)
def shell(o, w, dp, y0, y1, mat, col, front=(), left=(), right=(), nd="nh_hill", frame=WHH):
    """four walls from the front left corner o"""
    a, b, c, d = o, o + HE * w, o + HE * w + HD * dp, o + HD * dp; HILLB.append(Polygon([a, b, c, d]))
    wall(a, b, -HD, y0, y1, mat, col, front, frame, node=nd); wall(b, c, HE, y0, y1, mat, col, right, frame, node=nd); wall(c, d, HD, y0, y1, mat, col, (), frame, node=nd); wall(d, a, -HE, y0, y1, mat, col, left, frame, node=nd)
def hip(o, w, dp, ye, rise, col, ea="h", eb="h", over=.5, wc=CRH): a, b = o - HE * over - HD * over, o + HE * (w + over) - HD * over; Wing([a + HD * (dp + 2 * over), a, b, b + HD * (dp + 2 * over)], ye, ea, eb, math.degrees(math.atan(rise / (dp / 2 + over)))).build("nh_iron", col, "nh_plain", wc, WHH, "nh_hill")
def low(o, w, dp): return min(lie(o + HE * w * i + HD * dp * j) for i in (0, .5, 1) for j in (0, 1)) - .6
# the old house: slate hipped roof, two pale chimneys, its upper floor a glazed balcony over an open one; a wing with an arched window
o = colp(283, 300); w = span(o, 398); g0 = low(o, w + 5, 12.5); y1, ye, yr = rowp(413, 300), rowp(382, 300), rowp(350, 306); s3 = lambda x: span(o, 240 + x / 3)
wall(o, o + HE * w, -HD, y1, ye, "nh_plain", CRH, [(s3(a), s3(b), rowp(398.5, 300), rowp(387, 300), "win") for a, b in ((172, 235), (248, 322), (328, 393), (402, 470))], WHH, node="nh_hill")
bk = o + HD * 2.4; shell(bk, w, 10.1, g0, y1, "nh_plain", CRH, [(w * f - .55, w * f + .55, y1 - 2.4, y1 - .7, "win") for f in (.2, .5, .8)]); HILLB.append(Polygon([o, o + HE * w, bk + HE * w, bk]))
for a, b, n in ((o, o + HD * 12.5, -HE), (o + HE * w, o + HE * w + HD * 12.5, HE), (o + HD * 12.5, o + HE * w + HD * 12.5, HD)): wall(a, b, n, y1, ye, "nh_plain", CRH, (), WHH, node="nh_hill")
m = o + HE * w / 2 + HD * 1.2; put("nh_plain", box(v3(m, y1 - .12), v3(HE, 0) * w / 2, UP * .12, v3(HD, 0) * 1.2), (214, 204, 180), node="nh_hill"); put("nh_plain", box(v3(m, (g0 + max(lie(o), lie(o + HE * w)) + .3) / 2), v3(HE, 0) * w / 2, UP * (max(lie(o), lie(o + HE * w)) + .3 - g0) / 2, v3(HD, 0) * 1.2), (172, 160, 140), node="nh_hill")
for f in np.linspace(.015, .985, 6): put("nh_plain", tube(v3(o + HE * w * f + HD * .12, g0), v3(o + HE * w * f + HD * .12, y1), .09, .09, 6), WHH, node="nh_hill")
hip(o, w, 12.5, ye, yr - ye, SLA); o2 = o + HE * w + HD * 2.2; w2 = span(o2, 441); shell(o2, w2, 9, g0, ye - .5, "nh_plain", CRH, [(w2 * .33, w2 * .33 + 1.0, rowp(397, 303), rowp(388.5, 303), "win")]); hip(o2 - HE * 1.5, w2 + 1.5, 9, ye - .5, 2.6, SLA)
for u, v, d in ((332, 349, 303.5), (357, 344, 306.5)): c = colp(u, d); t = rowp(v, d); put("nh_plain", box(v3(c, (t + ye) / 2), v3(HE, 0) * .5, UP * (t - ye) / 2, v3(HD, 0) * .42), (222, 214, 198), node="nh_hill"); put("nh_plain", box(v3(c, t - .28), v3(HE, 0) * .62, UP * .1, v3(HD, 0) * .54), (232, 226, 212), node="nh_hill")
# its neighbour: cream, three tall windows, a hipped roof of green-grey iron
o = colp(452, 318); w = span(o, 548); g0 = low(o, w, 10); s3 = lambda x: span(o, 240 + x / 3); ye = rowp(362, 318); shell(o, w, 10, g0, ye, "nh_plain", (222, 212, 188), [(s3(a), s3(b), rowp(387, 318), rowp(369.5, 318), "win") for a, b in ((709, 740), (757, 787), (805, 834))]); hip(o, w, 10, ye, rowp(343, 323) - ye, (116, 130, 128))
# the cream hall: a long plain front, a pale grey roof, the gable end with its windows to the left, a low white end beside it
o = colp(660, 341); w = span(o, 815); g0 = low(o, w, 11); ye = rowp(326, 341); shell(o, w, 11, g0, ye, "nh_plain", CRH, (), [(8.2, 9.3, rowp(348, 341), rowp(336, 341), "win"), (6.0, 7.1, rowp(348, 341), rowp(336, 341), "win")]); hip(o, w, 11, ye, rowp(308, 346.5) - ye, (150, 156, 162), "g", "g")
o2 = o - HE * 2.6 + HD * 2; shell(o2, 2.6, 7, low(o2, 2.6, 7), ye - 1.6, "nh_plain", WHH); pane("nh_iron", [v3(o2 - HD * .3 - HE * .3, ye - 1.9), v3(o2 + HE * 2.6 - HD * .3, ye - .6), v3(o2 + HE * 2.6 + HD * 7.3, ye - .6), v3(o2 + HD * 7.3 - HE * .3, ye - 1.9)], (150, 156, 162), v3(HD, 0), v3(HE, 0), node="nh_hill")
# the red brick building: a bay of windows with white uprights, a blind shaft, then a long front with two white slots and a block of windows
RB, o = (148, 66, 54), np.array([-212.7, 120.1]) + HE * 5.0; g0 = low(o, 27, 15) - .5; T1, T2, T3 = rowp(250, 311), rowp(238, 311), rowp(263, 316); fl = [T1 - 2.3 - 3.05 * i for i in range(4)]
shell(o, 3.3, 14, g0, T1, "nh_brick", RB, [(a, b, y, y + 1.7, "win") for y in fl for a, b in ((.35, 1.2), (2.0, 3.0))]); shell(o + HE * 3.3 - HD * .3, 2.9, 15, g0, T2, "nh_brick", RB)
wn = [(14.2 + 2.7 * i, 16.4 + 2.7 * i, T3 - 3.6 - 2.5 * j, T3 - 2.0 - 2.5 * j, "win") for i in range(3) for j in range(3)]; sl = [(a - 6.2, a - 5.72, T3 - 9.2, T3 - 1.7, "win") for a in (7.35, 10.4)]
shell(o + HE * 6.2, 20.8, 14, g0, T3, "nh_brick", RB, [(a - 6.2, b - 6.2, c, d, e) for a, b, c, d, e in wn] + sl)
c = o + HE * 1.6 - HD * .06; put("nh_plain", box(v3(c, (g0 + T1) / 2), v3(HE, 0) * .24, UP * (T1 - g0) / 2, v3(HD, 0) * .1), (230, 228, 222), node="nh_hill")
for s, w, q, t in ((0, 3.3, 0, T1), (3.3, 2.9, -.3, T2), (6.2, 20.8, 0, T3)):
    dp = 15 if q else 14; c = o + HE * (s + w / 2) + HD * (q + dp / 2); put("nh_plain", box(v3(c, t - .02), v3(HE, 0) * (w / 2 + .06), UP * .14, v3(HD, 0) * (dp / 2 + .06)), (206, 204, 198), node="nh_hill")
HILLB = unary_union(HILLB); OBST.append(HILLB.buffer(2.5)); _hn = COUNT.get("nh_hill", 0); print("the hill's buildings", _hn)
# the mountain and the bush in front of it: dark forest, not brown earth; rock near the top
_F = [p for p in B1.prims if p.node == "bg_far_terrain"]
for p in _F:
    a_ = p.src["attributes"]["COLOR_0"]; a = B1.j["accessors"][a_]; v = B1.j["bufferViews"][a["bufferView"]]; b_ = v.get("byteOffset", 0) + a.get("byteOffset", 0); C = B1.acc(a_).copy(); Wp = np.zeros((len(C), 3)); Wp[p.T.ravel()] = p.V.reshape(-1, 3); X, Y, Z = Wp.T
    az = np.degrees(np.arctan2(X, -Z)) % 360; west = ss(np.clip((az - 142) / 12, 0, 1)) * ss(np.clip((345 - az) / 12, 0, 1)); w = np.maximum(west * ss(np.clip((Y - np.where(az < 196, 185, 130)) / 70, 0, 1)), shapely.contains_xy(HILL, X, Z)); c = C[:, :3] / 65535.0; L_ = c @ [.2126, .7152, .0722]
    t = tolin(np.array((22, 38, 42)))[None] * (1 - ss(np.clip((Y - 850) / 250, 0, 1)))[:, None] + tolin(np.array((66, 70, 74)))[None] * ss(np.clip((Y - 850) / 250, 0, 1))[:, None]; i = w > .5; t = t * np.clip(L_ / max(np.median(L_[i]), 1e-4), .6, 1.5)[:, None]; grey = np.hypot(X, Z); near9 = ss(np.clip((grey - 900) / 900, 0, 1))[:, None]; c = c * (1 - near9) + (c * np.array([.46, .55, .50])) * near9; c = c * (1 - w[:, None]) + t * w[:, None]      # the rest of the far land: the lifted tone was a pale sand
    C[:, :3] = np.clip(c * 65535, 0, 65535).astype(C.dtype); B1.b[b_:b_ + C.nbytes] = C.tobytes(); print("forest over the far land", round(float(i.mean()), 2))
def hill_trees(TB, TK, n=3200):
    from scipy.interpolate import LinearNDInterpolator
    V = np.concatenate([p.V.reshape(-1, 3) for p in _F]); V = V[np.hypot(V[:, 0], V[:, 2]) < 4200]; V = np.unique(V.round(2), axis=0); L = LinearNDInterpolator(V[:, [0, 2]], V[:, 1]); HF = lambda x, z: np.where(np.abs(M2T(np.c_[x, z])).max(1) < 1480, np.asarray(G0.height(x, -z), float), L(x, z))
    r = np.random.default_rng(91); g = np.arange(-3000, 3000, 13.5); X, Z = np.meshgrid(g, g); X = X.ravel() + r.uniform(-5, 5, X.size); Z = Z.ravel() + r.uniform(-5, 5, Z.size); i = shapely.contains_xy(HILL, X, Z); X, Z = X[i], Z[i]; Y = HF(X, Z); i = np.isfinite(Y); X, Z, Y = X[i], Z[i], Y[i]; i = visible(X, Y, Z, HF, 13.0); X, Z, Y = X[i], Z[i], Y[i]
    d = np.hypot(X, Z); i = np.argsort(d)[:n]; print("bush on Knocklofty in sight", len(X), "planted", len(i), "out to", int(d[i].max())); X, Z, Y = X[i], Z[i], Y[i]; m = len(X); h = r.uniform(11, 19, m); rad = np.minimum(r.uniform(6.2, 9.2, m), h * .5); pal = TK[wood(TB[:, 0], TB[:, 2])]
    return np.c_[X, Y - .5, Z, h, rad, r.random(m) * .98].astype("<f4"), (pal[r.integers(0, len(pal), m)] * r.uniform(.7, 1.05, (m, 1))).astype("<f4")
def photo_trees():
    """the two gums over the Gorringe's roof and the round green tree right of its clock"""
    T_, K_ = [], []
    for u, v, d, rr, c in ((596, 263, 262, 4.9, (62, 74, 56)), (578, 300, 258, 3.6, (56, 68, 52)), (632, 298, 262, 4.2, (60, 72, 54)), (686, 270, 262, 5.0, (62, 74, 56)), (716, 300, 262, 3.8, (58, 70, 52)), (838, 316, 250, 4.0, (92, 108, 62))): q = colp(u, d); y = lie(q); T_.append((q[0], y - .2, q[1], rowp(v, d) - y, rr, .37 * len(T_) % .98)); K_.append(tolin(np.array(c)))
    return np.array(T_, "<f4"), np.array(K_, "<f4")
