# Run inside polish_parts.py: the clubrooms from the field side and round the north end (builder's photos 0, 1, 2, 3, 6 and 7, cameras solved together on 45 points; sizes in the
# building's own frame: u north along it, v east to the oval, h up, deck at 4.4). Roof, glass room, verandah, deck, the stone fronts with their deep bays, tower, stair, and what stands on the forecourt.
C3 = lambda u, v, h: np.array([club(u, v)[0], h, -club(u, v)[1]]); O_ = np.array(club(0, 0)); U_ = np.array(club(1, 0)) - O_; W_ = np.array(club(0, 1)) - O_
def uvh(c): d_ = c[:, [0, 2]] * [1, -1] - O_; return d_ @ U_, d_ @ W_, c[:, 1]
EU, EV, EH = np.array([U_[0], 0, -U_[1]]), np.array([W_[0], 0, -W_[1]]), np.array([0, 1., 0]); D3 = lambda d: EU * d[0] + EV * d[1]
def ubox(m, u0, u1, v0, v1, h0, h1, node="club_deck"): k.add(m, box(C3((u0 + u1) / 2, (v0 + v1) / 2, (h0 + h1) / 2), EU * (u1 - u0) / 2, EH * (h1 - h0) / 2, EV * (v1 - v0) / 2), node=node)
def bar(m, a, c, w, h, node="club_deck"): k.add(m, beam(C3(*a), C3(*c), w, h), node=node)
def wallq(m, a, c, h0, h1, node="club_deck"): k.add(m, quad(C3(*a, h0), C3(*c, h0), C3(*c, h1), C3(*a, h1)), node=node)
def flat(m, w, h, node="club_deck", up=True, size=4.0):
    """A level sheet over a plan shape in the building's frame."""
    for q in polys(w):
        R = np.array([[C3(*c, h) for c in np.array(t.exterior.coords)[:3]] for t in polys(shapely.constrained_delaunay_triangles(q))]); n_ = np.cross(R[:, 1] - R[:, 0], R[:, 2] - R[:, 0])[:, 1]
        R = np.where(((n_ > 0) != up)[:, None, None], R[:, ::-1], R); k.add(m, R, R[:, :, [0, 2]] / size, node)
E_ = "clubrooms"; sel = lambda f: (lambda c: f(*uvh(c)))
q = k.find(E_, "sandstone")[0]; uv_ = k.acc(q.src["attributes"]["TEXCOORD_0"])[q.T]; i_ = np.argmax(np.ptp(q.V[:, :, 1], 1)); SS = np.ptp(q.V[i_, :, 1]) / np.ptp(uv_[i_, :, 1])      # metres to one repeat of the stone
k.paint("bz_clear", (170, 192, 200), .15, 0, alpha=.28)
k.clone("roof_white", "bz_roof", baseColorFactor=[.74, .73, .72, 1])
for n_, c_, r_, m_ in (("bz_fascia", (232, 228, 220), .7, 0), ("bz_soffit", (232, 226, 214), .9, 0), ("bz_ceil", (232, 226, 214), .9, 0), ("bz_zinc_u", (172, 174, 174), .6, 0), ("bz_joint", (150, 144, 134), .9, 0), ("bz_zinc", (172, 174, 174), .55, .1), ("bz_gutter", (150, 138, 126), .55, .1), ("bz_purlin", (148, 124, 104), .9, 0), ("bz_inner", (216, 208, 194), .9, 0), ("bz_door", (196, 190, 178), .7, 0),
                       ("bz_dark", (44, 42, 42), .75, 0), ("bz_clad", (62, 59, 59), .65, 0), ("bz_gap", (22, 21, 22), .9, 0), ("bz_blade", (88, 84, 83), .6, .1), ("bz_galv", (176, 180, 184), .35, .6), ("bz_stair", (214, 205, 192), .95, 0), ("bz_letter", (226, 214, 196), .6, 0), ("bz_name", (18, 108, 84), .5, 0), ("bz_letter_s", (150, 140, 128), .7, 0), ("bz_name_s", (9, 58, 45), .6, 0),
                       ("bz_timber", (188, 138, 88), .9, 0), ("bz_hoop", (122, 106, 92), .6, .2), ("bz_leaf", (142, 146, 44), .8, 0), ("bz_lamp", (236, 232, 220), .5, 0)): k.paint(n_, c_, r_, m_)
def ashlar(n=1024, reps=SS):
    """Split sandstone laid in broken courses (photo 7): flat blocks .12 to .3 high and .3 to 1.1 long, honey to pink, thin pale joints."""
    r_ = np.random.default_rng(91); a = np.zeros((n, n, 3)); px_ = n / reps; y = 0; PAL = np.array([(214, 172, 132), (226, 190, 148), (198, 150, 112), (208, 164, 134), (232, 200, 160), (188, 146, 106), (216, 170, 118)], float)
    H_ = []
    while y < n - 1: h = int(r_.choice([.14, .2, .27]) * px_); h = n - y if n - y - h < .12 * px_ else h; H_.append((y, h)); y += h
    for y, h in H_:
        x = -int(r_.integers(0, int(.5 * px_))); x0_ = x
        while x < n + x0_:
            w = int(r_.uniform(.35, 1.1) * px_); w = n + x0_ - x if n + x0_ - x - w < .25 * px_ else w; c = PAL[r_.integers(len(PAL))] * r_.uniform(.95, 1.04); two = h > .24 * px_ and r_.random() < .35; I = (np.arange(x, x + w)) % n
            for yy, hh in (((y, h // 2), (y + h // 2, h - h // 2)) if two else ((y, h),)): c2 = c if not two else PAL[r_.integers(len(PAL))] * r_.uniform(.9, 1.06); a[yy:yy + hh, I] = c2; a[yy:yy + 2, I] = c2 * .72; a[yy + hh - 2:yy + hh, I] = (222, 200, 172); a[yy:yy + hh, I[:2]] = (206, 180, 150)
            x += w
    m = (noise(n, 14, 92) - .5) * .5 + (noise(n, 60, 93) - .5) * .45 + (noise(n, 256, 94) - .5) * .35; return a * (1 + .22 * m[:, :, None] * np.array([1, 1.08, 1.2]))
k.paint("bz_stone", tex=png(ashlar()), rough=.95)
surf("bz_block", grain((226, 181, 132), .07, [(5, .8), (24, .8), (120, .8)], n=256, seed=81, spread=(1, 1.06, 1.16)), 1.6)

# ---------------------------------------------------------------- what the model had there goes
N1, FV, D = 42.8, 23.26, 4.4      # the glass room's north end, the stone's face, the deck
for m in ("roof_white", "roof_soffit", "steel_white", "clad_black", "concrete_step", "steel_maroon", "steel_galv"): k.drop(E_, m, sel(lambda u, v, h: (u > -8.9)))
k.drop(E_, "glass", sel(lambda u, v, h: ((h > 8.55) & (v > 1)) | ((v > 18.5) & (v < 19) & (h > D)) | ((v < 1.8) & (v > .5) & (u > 31.6) & (h > D)) | ((v > 19) & (h < D))))
k.drop(E_, "clad_dark", sel(lambda u, v, h: ((h > D) & (v < 18.75) & (v > 1.65) & ((u > 5) | (h > 8.55))) | ((h > D) & (v > .5) & (v < 2.1) & (u > 0)) | (v > 18.8) | (u > 47)))
k.drop(E_, "frame_dark", sel(lambda u, v, h: ((h > 8.55) & (h < 14) & (v < 19) & (v > 1.5)) | ((v > 18.5) & (v < 18.95) & (u > 0)) | ((v > 21) & (u > -6.35)) | ((v > 18.95) & (u > 0)) | ((v < 2.1) & (v > .5) & (u > 31.6)) | (u > 41.9)))
for m in ("roof_dark", "soffit", "roller", "steel_dark", "white_render", "door_white", "concrete"): k.drop(E_, m, sel(lambda u, v, h: (v > 18) & ((u > 0) | (h > 7))))
k.drop(E_, "sandstone", sel(lambda u, v, h: (u > -.5) | (v > 22.9)))
stone = lambda a, c, h0, h1: (lambda L_, s: k.add("bz_stone", quad(C3(*a, h0), C3(*c, h0), C3(*c, h1), C3(*a, h1)), quad((s, -h0 / SS), (s + L_, -h0 / SS), (s + L_, -h1 / SS), (s, -h1 / SS)), "club_deck"))(np.hypot(a[0] - c[0], a[1] - c[1]) / SS, (a[0] - a[1]) / SS)
k.move(E_, "sandstone", None, "bz_stone")

# ---------------------------------------------------------------- 1. the roof: three folds, then the long blade that rises to a point past the north end; white on top, underneath and on its edges
F0, FW, TH = 19.99, -1.86, .57
S_, R1, V1, R2, V2, R3, A_ = [(u, F0, h) for u, h in ((1.37, 8.69), (6.14, 10.6), (10.33, 8.83), (14.82, 10.69), (19.22, 8.82), (25.36, 11.35), (31.61, 8.92))]
Sw, R1w, V1w, R2w, V2w, R3w, VW = [(u, FW, h) for u, h in ((2.9, 8.8), (7.77, 10.83), (11.7, 8.95), (16.14, 10.87), (20.4, 8.95), (26.55, 11.49), (32.57, 9.04))]
T_, M_, P_, Q_ = (46.96, 20.37, 11.89), (44.39, 6.5, 9.11), (44.47, -1.69, 11.36), (32.51, 6.8, 9.36)
PLATES = [([S_, R1, R1w, Sw], (0, 2, 3)), ([R1, V1, V1w, R1w], (0, 2)), ([V1, R2, R2w, V1w], (0, 2)), ([R2, V2, V2w, R2w], (0, 2)), ([V2, R3, R3w, V2w], (0, 2)), ([R3, A_, Q_], (0,)), ([R3, Q_, R3w], ()), ([R3w, Q_, VW], (2,)), ([A_, T_, Q_], (0,)), ([T_, M_, Q_], (0,)), ([M_, P_, Q_], (0,)), ([P_, VW, Q_], (0,))]
UNDER = []
for P3, edges in PLATES:
    X = np.array([C3(*q) for q in P3]); n_ = np.cross(X[1] - X[0], X[2] - X[0]); T3 = np.array([[0, i, i + 1] for i in range(1, len(X) - 1)]); T3 = T3 if n_[1] > 0 else T3[:, ::-1]; uv_ = np.array([[q[1], q[0]] for q in P3]) / 2.0; dn = EH * TH
    k.add("bz_roof", X[T3], uv_[T3], "club_roof"); k.add("bz_soffit", (X - dn)[T3][:, ::-1], node="club_roof"); UNDER += [np.array([P3[i] for i in t]) for t in T3]
    for e in edges: a, c = X[e], X[(e + 1) % len(X)]; k.add("bz_fascia", quad(a + EH * .02, c + EH * .02, c - dn, a - dn), node="club_roof")
def under(u, v):
    """The roof's underside over a place in the building (None past its edges)."""
    for t in UNDER:
        l_ = np.linalg.solve(np.c_[t[:, :2], np.ones(3)].T, [u, v, 1])
        if (l_ > -1e-6).all(): return float(l_ @ t[:, 2]) - TH
for P3, a, c, n1, n2 in (((A_, T_, Q_), A_, T_, 7, 5), ((T_, M_, Q_), T_, M_, 5, 5)):      # the lining's joints: along the edge and across it
    w = Polygon([q[:2] for q in P3]).buffer(-.05); d_ = np.array(c[:2]) - np.array(a[:2]); L_ = np.hypot(*d_); d_ /= L_; e_ = np.array([-d_[1], d_[0]]); e_ = e_ if (np.array(Q_[:2]) - np.array(a[:2])) @ e_ > 0 else -e_
    G_ = [LineString([np.array(a[:2]) + e_ * s - d_ * 20, np.array(a[:2]) + e_ * s + d_ * 40]) for s in np.arange(1.2, 14, 2.4)] + [LineString([np.array(a[:2]) + d_ * s - e_ * 2, np.array(a[:2]) + d_ * s + e_ * 20]) for s in np.arange(2.4, L_, 3.0)]
    for g_ in G_:
        g_ = g_.intersection(w)
        if g_.length > .4: p_, r_ = [np.array(x) for x in (g_.coords[0], g_.coords[-1])]; s_ = (r_ - p_) / np.hypot(*(r_ - p_)); s_ = np.array([-s_[1], s_[0]]) * .009; k.add("bz_joint", quad(*[C3(*x, (under(*x) or 0) - .012) for x in (p_ - s_, r_ - s_, r_ + s_, p_ + s_)]), node="club_roof")
def screen(m, line, h0, frame=None, step=1.5):
    """A wall from h0 up to the roof along a line in the building's frame; posts every step."""
    L_ = LineString(line); s = np.unique(np.r_[np.arange(0, L_.length, .5), L_.length]); R = [L_.interpolate(x).coords[0] for x in s]; h = [max((under(*r) or 8.6) + .08, h0) for r in R]
    for a, c, ha, hc in zip(R[:-1], R[1:], h[:-1], h[1:]): k.add(m, quad(C3(*a, h0), C3(*c, h0), C3(*c, hc), C3(*a, ha)), node="club_roof")
    if frame:
        for x in np.arange(0, L_.length + .01, L_.length / max(1, round(L_.length / step))): r = L_.interpolate(x).coords[0]; bar(frame, (*r, h0), (*r, (under(*r) or 8.6) + .05), .09, .09, "club_roof")
GV, WV = 18.6, 1.8      # the glass room's field side and its west side
screen("glass", [(0, GV), (N1, GV)], D, "frame_dark"); screen("glass", [(N1, GV), (N1, WV)], D, "frame_dark"); screen("glass", [(N1, WV), (31.7, WV)], D, "frame_dark"); screen("clad_dark", [(31.7, WV), (0, WV)], D); screen("clad_dark", [(0, WV), (0, GV)], D); ubox("bz_zinc", -.3, 3.0, WV, GV, 8.58, 8.7, "club_roof")
VH = 7.86      # the verandah's sheet
for a, c in (((0, GV + .07), (N1 + .1, GV + .07)), ((N1 + .07, GV + .1), (N1 + .07, WV))): bar("bz_dark", (*a, (7.12 + VH) / 2), (*c, (7.12 + VH) / 2), .12, VH - 7.12)      # the dark band over the doors

# ---------------------------------------------------------------- the verandah: level sheet on maroon portals, pale purlins, a round gutter along its edge, turning the corner to the north
VX, VY, VW_ = 46.86, 22.76, -4.5; VE, VB = (-2.85, VY), (-1.75, 13.2)      # its south edge, a little off square (photo 2)
SHEET = unary_union([rect(-.1, GV, VX, VY), rect(N1, VW_, VX, VY), Polygon([VE, VB, (0, VB[1]), (0, VY)])]).buffer(.001); flat("bz_zinc", SHEET, VH + .05); flat("bz_zinc_u", SHEET, VH, up=False)
k.add("bz_gutter", pipe([C3(*VB, VH + .02), C3(VE[0] - .06, VY + .06, VH + .02), C3(VX + .06, VY + .06, VH + .02), C3(VX + .06, VW_, VH + .02)], .075, n=8), node="club_deck"); bar("bz_fascia", (*VB, VH + .02), (*VE, VH + .02), .05, .14)
for v in (19.3, 20.3, 21.3, 22.3): bar("bz_purlin", (-2.6, v, VH - .04), (VX - (VY - v), v, VH - .04), .05, .08)
for i, u in enumerate((43.4, 44.4, 45.4, 46.4)): bar("bz_purlin", (u, VW_, VH - .04), (u, VY - (VX - u), VH - .04), .05, .08)
PY = 22.62
def portal(p, c): bar("steel_maroon", (*p, D), (*p, VH - .17), .17, .17); bar("steel_maroon", (*p, VH - .3), (*c, VH - .3), .1, .25)
for u in (1.66, 6.0, 10.32, 14.8, 19.18, 23.38, 27.57, 31.72, 37.17, 42.61): portal((u, PY), (u, GV + .1))
portal((-2.65, PY), (-1.9, 13.5))
for q_ in ((-2.4, 18.25), (-1.9, 13.5)): bar("steel_maroon", (*q_, D), (*q_, VH - .17), .17, .17)
portal((46.7, PY), (N1 + .1, GV + .1))
for v in (18.81, 12.68, 6.45, .49, -3.66): portal((46.7, v), (N1 + .1 if v > 1 else N1 - .2, v))

# ---------------------------------------------------------------- 4. the deck and the stone fronts under it: wide bays between deep piers, black inside their reveals, and the wall far behind them
ta, tb, tc, td = [np.array(q) for q in ((51.63, 19.54), (53.95, 21.52), (56.41, 18.64), (54.09, 16.65))]      # the tower's four corners: turned to the stair, not to the building
sd = np.array([.711, .703]); sn = np.array([sd[1], -sd[0]]); s0 = np.array([50.93, 23.3]); SW_ = 3.35; at_ = lambda s, w: s0 + sd * s + sn * w      # the stair's frame: down it, and across it to the tower
Np = lambda v: np.array([53.52 + (v - 15.26) * .2394, v]); WE = -5.2
DECK = unary_union([rect(-.1, GV - .1, 50.9, FV), Polygon([Np(WE), Np(15.4), (53.9, 16.4), td, ta, at_(.12, SW_), at_(.12, 0), (50.9, FV), (N1 - .2, FV), (N1 - .2, WV - .1), (41.1, WV - .1), (41.1, WE)]).buffer(0)]); flat("bz_conc", DECK, D + .005)
wallq("bz_dark", (41.1, WE), Np(WE), -1.6, D); wallq("bz_dark", (41.1, WE), (41.1, WV), 3.4, D)
HL = 3.34      # the bays' head
def front(p0, p1, holes, out_, deep=.8, h1=D - .02):
    """A stone front from p0 to p1 (plan, building's frame) with openings (from, to along it): stone face, black reveals and frame."""
    p0, p1 = np.array(p0, float), np.array(p1, float); L_ = np.hypot(*(p1 - p0)); d = (p1 - p0) / L_; o = np.array(out_, float); X = lambda s, e=0.: p0 + d * s + o * e; S0 = 0.
    stone(X(0), X(L_), HL, h1)
    for a, c in [*holes, (L_, None)]:
        if a - S0 > .02:
            stone(X(S0), X(a), -.6, HL)
            if S0 > 0: wallq("bz_dark", X(S0, -.06), X(S0, -deep), -.6, HL); stone(X(S0, -.06), X(S0), -.6, HL)
            if c is not None: wallq("bz_dark", X(a, -.06), X(a, -deep), -.6, HL); stone(X(a, -.06), X(a), -.6, HL)
            if S0 > 0 or c is not None: wallq("bz_dark", X(S0, -deep), X(a, -deep), -.6, HL)
        if c is None: break
        for s in (a + .025, c - .025): k.add("bz_dark", box((C3(*X(s, -.02), 0) + C3(*X(s, -.02), HL)) / 2, D3(d) * .025, EH * HL / 2, D3(o) * .05), node="club_deck")
        k.add("bz_dark", box(C3(*X((a + c) / 2, -.02), HL - .03), D3(d) * (c - a) / 2, EH * .03, D3(o) * .05), node="club_deck"); k.add("bz_dark", quad(*[C3(*q, HL - .002) for q in (X(a), X(c), X(c, -deep), X(a, -deep))]), node="club_deck"); S0 = c
VF = so.CORNER[0]; front((VF, FV), (50.83, FV), [(a - VF, c - VF) for a, c in ((-10.04, -7.73), (-6.51, .67), (1.97, 10.07), (11.29, 18.32), (19.56, 26.27), (27.57, 34.34), (35.58, 42.35), (43.56, 50.25))], (0, 1))
q = k.find("others", "roller") or k.find(E_, "roller"); wallq("bz_dark", (-6.51, FV - .8), (.67, FV - .8), -.3, HL); wallq("bz_dark", (-10.04, FV - .3), (-7.73, FV - .3), -.3, HL)
for h in np.arange(.2, 3.25, .11): bar("bz_gap", (-6.46, FV - .78, h), (.62, FV - .78, h), .03, .025); bar("bz_gap", (22.0, GV + .03, h), (25.2, GV + .03, h), .03, .025) if h < 2.5 else None      # the two roller doors' slats
CE = HL + .04; flat("bz_ceil", rect(.3, GV, 50.25, FV - .75), CE, up=False)
for a, c, m in ((.3, 1.05, "bz_gap"), (1.05, 11.33, "bz_inner"), (11.33, 18.4, "bz_dark"), (18.4, 28.9, "bz_dark"), (28.9, 32.07, "bz_inner"), (32.07, 35.75, "bz_dark"), (35.75, 42.7, "bz_inner")): wallq(m, (a, GV), (c, GV), -.3, CE)
def door(a, c, leaf="bz_door", v=GV, head=2.5):
    """A door in the wall behind the bays: dark frame, leaf or leaves."""
    ubox("bz_gap", a - .05, c + .05, v, v + .02, .2, head + .05); n_ = 2 if c - a > 1.3 else 1
    for i in range(n_): ubox(leaf, a + (c - a) * i / n_ + .015, a + (c - a) * (i + 1) / n_ - .015, v + .01, v + .04, .2, head)
for a, c in ((2.17, 4.07), (4.45, 5.7), (8.25, 9.95), (29.42, 31.29), (40.26, 41.16)): door(a, c)
door(-9.55, -8.15, "bz_clad", FV - .3, 2.6); door(20.43, 21.29, "bz_clad"); door(25.45, 27.2, "bz_clad"); wallq("bz_dark", (.3, GV), (.3, FV - .75), -.3, CE)
W3 = [(42.7, GV), (42.7, 16.05), (48.5, 16.05), (48.5, 10.65)]
for a, c in zip(W3[:-1], W3[1:]): wallq("bz_inner", a, c, -.3, CE)
door(44.15, 45.3, v=16.05, head=2.6); wallq("bz_inner", (48.5, 10.65), Np(9.75) - [.75, 0], -.3, CE)
for a, c in (((50.25, FV - .8), (51.5, 19.6)), ((51.5, 19.6), (53.95, 16.75)), ((53.95, 16.75), Np(15.26))): wallq("bz_dark", a, c, -.6, CE)
flat("bz_ceil", Polygon([(42.7, GV), (42.7, 16.05), (48.5, 16.05), (48.5, 10.65), Np(9.75), Np(15.26), (53.95, 16.75), (51.5, 19.6), (50.25, FV - .7), (50.25, GV)]), CE, up=False)
for u in (2.6, 5.0, 8.2, 21.6, 28.6, 31.2): k.add("bz_galv", tube(C3(u, 21.5, .1), C3(u, 21.5, 1.35), .055, n=8), node="club_deck"); k.add("bz_gap", tube(C3(u, 21.5, 1.35), C3(u, 21.5, 1.5), .058, n=8), node="club_deck")
# round the corner, to the courts (photo 0)
nL = np.hypot(*(Np(WE) - Np(15.4))); n0 = Np(15.4); no = np.array([.9725, -.2328]); front(n0, Np(WE), [((15.4 - a) * 1.0283, (15.4 - c) * 1.0283) for a, c in ((15.26, 9.75), (8.09, 1.16), (-.22, -4.5))], no)
for a, c in ((8.09, 1.16), (-.22, -4.5)):
    pa, pc = Np(a), Np(c); wallq("bz_inner", pa - no * 2.6, pc - no * 2.6, -.6, CE); wallq("bz_dark", pa - no * .8, pa - no * 2.6, -.6, CE); wallq("bz_dark", pc - no * .8, pc - no * 2.6, -.6, CE); flat("bz_ceil", Polygon([pa - no * .75, pc - no * .75, pc - no * 2.6, pa - no * 2.6]), CE, up=False)
def blades(P, inner, long=1.40, gap=.135, node="club_rail", posts=()):
    """The rail: flat upright blades edge on to the way it runs, a flat bar on top, two behind them. P: (u, v, height of the top); inner: which side the bars are on."""
    P = np.array(P, float); X = np.array([C3(*q) for q in P]); d = np.diff(X[:, [0, 2]], axis=0); L_ = np.hypot(*d.T); s = np.r_[0, np.cumsum(L_)]; n_ = int(s[-1] / gap); ip = D3(np.array(inner, float)); ip /= np.linalg.norm(ip); B_ = []
    for x in np.linspace(.02, s[-1] - .02, n_ + 1):
        i = min(np.searchsorted(s, x, side="right") - 1, len(L_) - 1); t = (x - s[i]) / L_[i]; c = X[i] * (1 - t) + X[i + 1] * t; e = np.array([d[i, 0], 0, d[i, 1]]) / L_[i]; o = np.cross(e, EH); B_.append(box(c - EH * (long / 2), e * .007, EH * long / 2, o * .036)[:8])
    k.add("bz_blade", np.concatenate(B_), node=node)
    for a, c in zip(X[:-1], X[1:]):
        k.add("bz_blade", beam(a + EH * .006, c + EH * .006, .085, .014), node=node)
        for f in (.36, 1.04): k.add("bz_blade", beam(a + ip * .05 - EH * f, c + ip * .05 - EH * f, .02, .05), node=node)
RT = 5.45; blades([(VF - .04, FV + .04, RT), (50.9, FV + .04, RT)], (0, -1)); blades([(*(td + [.02, -.05]), RT), (53.95, 16.15, RT), (*(Np(15.4) + no * .04), RT), (*(Np(WE) + no * .04), RT), (41.2, WE, RT), (41.2, WV - .1, RT)], (-1, 0))

# ---------------------------------------------------------------- 5. the tower: square to the stair, 3.0 by 3.8 m, dark panels, the ground's name on its two outer faces with two lamps over each
TT_ = 10.4; TC = [ta, tb, tc, td]
for i in range(4): wallq("bz_clad", TC[i], TC[(i + 1) % 4], -1.6, TT_, "club_tower")
flat("bz_zinc", Polygon(TC), TT_ - .02, "club_tower")
for i in range(4):
    a, c = TC[i], TC[(i + 1) % 4]; e = (c - a) / np.hypot(*(c - a)); o = np.array([e[1], -e[0]]); o = o if o @ (a - (ta + tc) / 2) > 0 else -o; L_ = np.hypot(*(c - a)); k.add("bz_dark", beam(C3(*(a - e * .05 + o * .03), TT_ - .03), C3(*(c + e * .05 + o * .03), TT_ - .02), .09, .11), node="club_tower")
    for h in (5.5, 7.93): k.add("bz_gap", beam(C3(*(a + o * .001), h), C3(*(c + o * .001), h), .02, .02), node="club_tower")
    for f in (1 / 3, 2 / 3): k.add("bz_gap", beam(C3(*(a + e * L_ * f + o * .001), -.5), C3(*(a + e * L_ * f + o * .001), TT_ - .1), .02, .02, up=D3(o)), node="club_tower")
FONT = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 400); FONT.set_variation_by_name("Bold Condensed")
def letters(text, h, width, at0, along, out_, m, t=.075):
    """Letters t thick cut from a sheet, h high, `width` long, from the point at0 (their foot) along a direction, standing off the wall."""
    b_ = FONT.getbbox(text); im_ = Image.new("L", (b_[2] - b_[0] + 20, b_[3] - b_[1] + 20)); ImageDraw.Draw(im_).text((10 - b_[0], 10 - b_[1]), text, 255, FONT, stroke_width=4); a = np.asarray(im_); s_ = h / a.shape[0]; sx = width / a.shape[1]
    cs, hi_ = cv2.findContours((a > 127).astype("u1"), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); X = lambda p_, e: np.asarray(at0) + along * p_[0] * sx + np.array([0, h - p_[1] * s_, 0]) + out_ * e
    for i, c in enumerate(cs):
        if hi_[0][i][3] >= 0: continue
        c = cv2.approxPolyDP(c, 3.0, True)[:, 0]; hs = []; j = hi_[0][i][2]
        while j >= 0:
            q = cv2.approxPolyDP(cs[j], 3.0, True)[:, 0]
            if len(q) > 2: hs.append(q)
            j = hi_[0][j][0]
        if len(c) < 3: continue
        for q in polys(Polygon(c, hs).buffer(0)):
            for r in polys(shapely.constrained_delaunay_triangles(q)): k.add(m, [[X(p_, .05 + t) for p_ in np.array(r.exterior.coords)[:3]]], node="club_name")
            for r in [q.exterior, *q.interiors]:
                R_ = np.array(r.coords)
                for a_1, c_1 in zip(R_[:-1], R_[1:]): k.add(m + "_s", quad(X(a_1, .03), X(c_1, .03), X(c_1, .05 + t), X(a_1, .05 + t)), node="club_name")
for a, c, lam in ((ta, tb, (.7, 2.15)), (tb, tc, (1.08, 2.8))):      # seen from the oval, seen from the car park: both read from the left as you face them
    e = (c - a) / np.hypot(*(c - a)); o = np.array([-e[1], e[0]]); o = o if o @ (a - (ta + tc) / 2) > 0 else -o; al, ot = D3(e), D3(o); P0 = lambda s, h: C3(*(a + e * s), h)
    letters("BAROSSA", .5, 2.27, P0(.36, 9.32), al, ot, "bz_letter"); letters("PARK", .5, 1.3, P0(.36, 8.7), al, ot, "bz_letter"); letters("LYNDOCH", .31, 1.4, P0(.38, 7.64), al, ot, "bz_name"); k.add("bz_letter", box(P0(.58, 8.31) + ot * .08, al * .21, EH * .04, ot * .06), node="club_name")
    for s in lam: k.add("bz_gap", box(P0(s, 10.05) + ot * .22, al * .13, EH * .02 + ot * .0, ot * .2 - EH * .03), node="club_tower"); k.add("bz_lamp", quad(*[P0(s, 10.0) + al * x + ot * y for x, y in ((-.07, .2), (.07, .2), (.07, .34), (-.07, .34))]), node="club_tower")
# the lift's lobby on the tower's south side: a flat roof over glass
e = (tb - ta) / np.hypot(*(tb - ta)); la, ld = ta - e * 2.2, td - e * 2.2; LOB = Polygon([ta, td, ld, la])
flat("bz_zinc", LOB.buffer(.06, join_style=2), 7.78, "club_tower"); flat("bz_soffit", LOB, 7.15, "club_tower", up=False)
for a, c in ((ta, la), (la, ld), (ld, td)): wallq("bz_clad", a, c, 7.14, 7.76, "club_tower"); bar("bz_gutter", (*a, 7.76), (*c, 7.76), .14, .07, "club_tower")
for a, c in ((ta, la), (ld, td)): wallq("bz_clear", a + (ld - la) * .02, c + (ld - la) * .02, D, 7.15, "club_tower"); bar("frame_dark", (*a, 5.4), (*c, 5.4), .03, .03, "club_tower")
bar("steel_maroon", (*(la + e * .95 + (ld - la) * .12), D), (*(la + e * .95 + (ld - la) * .12), 7.15), .17, .17, "club_tower"); bar("bz_dark", (*(la + e * 1.25 + (ld - la) * .3), D), (*(la + e * 1.25 + (ld - la) * .3), 7.15), .16, .16, "club_tower")

# ---------------------------------------------------------------- 2. the stair: from the deck's corner north-east past the tower, eleven steps, a landing, twelve more; solid dark sides, blades, a round rail inside
g0 = .55; N_A, N_B, GO = 11, 12, .29; RS = (D - g0) / (N_A + N_B); LA0 = .12 + N_A * GO; LA1 = LA0 + 1.2; EN = LA1 + (N_B - 1) * GO; hm = D - N_A * RS; X3 = lambda s, w, h: C3(*at_(s, w), h); SIN, SOUT = .07, SW_ - .07
def tread(s, h, l): k.add("bz_stair", box(X3(s + l / 2, SW_ / 2, h - .11), D3(sd) * l / 2, EH * .11, D3(sn) * (SOUT - SIN) / 2), node="club_stair"); k.add("bz_joint", box(X3(s + .03, SW_ / 2, h + .001), D3(sd) * .03, EH * .004, D3(sn) * (SOUT - SIN) / 2), node="club_stair")
for i in range(1, N_A): tread(.12 + GO * (i - 1), D - RS * i, GO + .02)
tread(LA0 - GO, hm, 1.2 + GO)
for i in range(1, N_B): tread(LA1 + GO * (i - 1), hm - RS * i, GO + .02)
prof = [(0, D - .05), (.12, D - .2), (LA0, hm - .2), (LA1, hm - .2), (EN, g0 - .02)]
for w, sg in ((SIN, -1), (SOUT, 1)):
    for (a, ha), (c, hc) in zip(prof[:-1], prof[1:]): k.add("bz_dark", quad(X3(a, w, -.6), X3(c, w, -.6), X3(c, w, hc), X3(a, w, ha)), node="club_stair")
    k.add("bz_dark", quad(X3(0, w, -.6), X3(-.05, w, -.6), X3(-.05, w, D), X3(0, w, D)), node="club_stair")
wallq("bz_dark", (50.83, FV), at_(0, SIN), -.6, D, "club_stair"); wallq("bz_dark", at_(0, SOUT), tb, -.6, D, "club_stair")
TOPS_ = lambda s: np.interp(s, [0, LA0, LA1, EN + .15], [RT, hm + 1.02, hm + 1.02, g0 + 1.05]); ms = lambda s, w, off: (*at_(s, w), float(TOPS_(s)) + off)
blades([ms(s, 0, 0) for s in (0, LA0, LA1, EN + .15)], sn, node="club_stair"); blades([ms(s, SW_, 0) for s in (.85, LA0, LA1, EN + .15)], -sn, node="club_stair")
for w, i0, sg in ((.17, .3, 1), (SW_ - .17, -.12, -1)):
    R_ = [X3(i0, w, ms(i0, w, -.12)[2] - .27), X3(i0 - .12, w, ms(i0, w, -.12)[2] - .25), X3(i0 - .19, w, ms(i0, w, -.12)[2] - .13), X3(i0 - .12, w, ms(i0, w, -.12)[2] - .02), X3(i0, w, ms(i0, w, -.12)[2])] + [X3(s, w, ms(s, w, -.12)[2]) for s in (LA0 - .05, LA0 + .05, LA1 - .05, LA1 + .05, EN + .1, EN + .35)]
    k.add("bz_galv", pipe(R_, .024, n=8), node="club_stair")
    for s in (i0 + .05, 1.7, LA0, LA1, LA1 + 1.6, EN): k.add("bz_blade", beam(X3(s, w - sg * .05, ms(s, w, -1.1)[2]), X3(s, w - sg * .05, ms(s, w, -.14)[2]), .05, .02), node="club_stair")

# ---------------------------------------------------------------- 3. on the forecourt: sandstone blocks, bent-rod hoops round the beds, two staked saplings (photos 7, 0, 3 and 2)
gy = lambda p_: at([(club(*p_)[0], -club(*p_)[1])])[0]; r5 = np.random.default_rng(5)
def block(c, half, ang=0., h=.55, seed=0):
    """A sawn block of sandstone, its corners not quite true."""
    c = np.array(c, float); a = np.radians(ang); x, y = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]); y0 = min(gy(c + x * half[0] * i + y * half[1] * j) for i in (-1, 1) for j in (-1, 1)); P = {}
    for i in (-1, 1):
        for j in (-1, 1):
            for l_, hh in ((0, -.06), (1, h)): q = c + x * half[0] * i + y * half[1] * j + r5.uniform(-.035, .035, 2); P[i, j, l_] = C3(*q, y0 + hh + r5.uniform(-.03, .03) * l_)
    for f in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))): L_ = np.linalg.norm(P[(*f[1], 0)] - P[(*f[0], 0)]) / 1.6; o_ = r5.random(); k.add("bz_block", quad(P[(*f[0], 0)], P[(*f[1], 0)], P[(*f[1], 1)], P[(*f[0], 1)]), quad((o_, .4), (o_ + L_, .4), (o_ + L_, 0), (o_, 0)), "forecourt")
    k.add("bz_block", quad(P[-1, -1, 1], P[1, -1, 1], P[1, 1, 1], P[-1, 1, 1]), quad((0, 0), (half[0] * 2 / 1.6, 0), (half[0] * 2 / 1.6, half[1] * 2 / 1.6), (0, half[1] * 2 / 1.6)), "forecourt")
for c, hf, an, h in (((51.68, 28.32), (1.02, .3), -79, .46), ((50.35, 27.5), (.5, .28), -50, .44), ((45.5, 25.45), (.97, .38), 2, .52), ((43.1, 27.8), (.52, .24), -84, .5), ((42.3, 27.45), (1.0, .28), -48, .52), ((50.0, 24.75), (.4, .4), -20, .5), ((36.0, 25.8), (.42, .8), 5, .55), ((26.9, 25.7), (.75, .5), 3, .6), ((18.7, 25.7), (.8, .5), -3, .6), ((10.5, 25.7), (.8, .5), 2, .6),
                     ((3.4, 30.9), (1.05, .35), 10, .5), ((8.6, 31.0), (.45, .4), 12, .5), ((21.9, 32.1), (.65, .4), 14, .5), ((25.8, 32.9), (1.0, .4), 18, .5), ((29.4, 31.0), (.5, .4), 20, .5), ((48.5, 37.6), (.7, .35), 35, .5)): block(c, hf, an, h)
for v in NBEDS: block(Np(v) + no * 2.15, (1.0, .28), 76.5, .5)
def hoops(line, step=.42, w=.5, h=.5):
    """Bent rods over one another along the edge of a bed."""
    L_ = LineString(line)
    for s in np.arange(w / 2, L_.length - w / 2 + .01, step):
        c = np.array(L_.interpolate(s).coords[0]); e = np.array(L_.interpolate(min(s + .05, L_.length)).coords[0]) - np.array(L_.interpolate(max(s - .05, 0)).coords[0]); e /= np.hypot(*e); y0 = gy(c); a = np.linspace(0, np.pi, 9)
        k.add("bz_hoop", pipe([C3(*(c - e * w / 2 * x), y0 + y) for x, y in [(1, -.05), *[(np.cos(t), h - w / 2 + np.sin(t) * w / 2) for t in a], (-1, -.05)]], .008, n=4), node="forecourt")
hoops([(52.0, 28.65), (52.6, 28.98), (53.25, 29.35), (53.95, 29.42), (54.55, 29.2), (55.1, 28.85), (55.6, 28.5), (56.1, 28.15)]); hoops([(49.8, 25.4), (50.0, 26.5)]); hoops(list(Polygon(ROUND).buffer(-.12).exterior.coords), .47)
for u in PIERBEDS: hoops([(u - .55, FV + .1), (u - .55, FV + 1.75)]); hoops([(u + .55, FV + .1), (u + .55, FV + 1.75)])
def sapling(c, turn, h=2.1, seed=1):
    """A young tree: thin stem, feathered leaves, two timber stakes with a strap between."""
    r_ = np.random.default_rng(seed); c = np.array(c, float); y0 = gy(c) - .05; t = np.array([np.cos(turn), np.sin(turn)]); top = C3(*c, y0 + h)
    for i in (-1, 1): p_ = c + t * .4 * i; k.add("bz_timber", beam(C3(*p_, y0), C3(*(p_ + t * .03 * i), y0 + 1.52), .055, .055), node="forecourt"); k.add("bz_letter", beam(C3(*(p_ + t * .03 * i), y0 + 1.36), C3(*c, y0 + 1.3), .008, .06), node="forecourt")
    k.add("bz_timber", pipe([C3(*c, y0), C3(*(c + [.03, .02]), y0 + .8), C3(*(c - [.02, .01]), y0 + 1.5), top], [.017, .015, .012, .006], n=5), node="forecourt"); Lf = []
    for _ in range(30):      # feather leaves: a stalk with pairs of leaflets, each turned its own way
        b0 = C3(*c, y0 + r_.uniform(h - .75, h - .02)); a_ = r_.uniform(0, 6.28); d_ = np.array([np.cos(a_), r_.uniform(-.25, .75), np.sin(a_)]); d_ /= np.linalg.norm(d_); ln = r_.uniform(.25, .52); s_ = np.cross(d_, EH); s_ /= np.linalg.norm(s_)
        for j in range(1, 8):
            q = b0 + d_ * ln * (.25 + .75 * j / 7) - EH * .1 * (j / 7) ** 2
            for sg in (-1, 1): l_ = (s_ * sg + d_ * .5 - EH * r_.uniform(.1, .6)); l_ *= .115 / np.linalg.norm(l_); w_ = np.cross(l_, r_.normal(size=3)); w_ *= .021 / np.linalg.norm(w_); Lf += [[q, q + l_ * .5 + w_, q + l_], [q, q + l_, q + l_ * .5 - w_]]
    k.add("bz_leaf", np.array(Lf), node="forecourt")
sapling((53.6, 28.3), -.37, seed=3); sapling((50.75, 25.05), .9, h=2.05, seed=4)
