# Run inside polish.py (its Kit, helpers and heights): what stands on the ground. Clubrooms' roof and north end, name on the tower, light towers' heads,
# machine shed, shelter, trees.
C3 = lambda u, v, h: np.array([club(u, v)[0], h, -club(u, v)[1]]); O_ = np.array(club(0, 0)); U_ = np.array(club(1, 0)) - O_; W_ = np.array(club(0, 1)) - O_
def uvh(c): d_ = c[:, [0, 2]] * [1, -1] - O_; return d_ @ U_, d_ @ W_, c[:, 1]
def ubox(m, u0, u1, v0, v1, h0, h1, node="club_roof"): a, b_ = C3(u0, v0, h0), C3(u1, v1, h1); c = C3((u0 + u1) / 2, (v0 + v1) / 2, (h0 + h1) / 2); k.add(m, box(c, np.array([U_[0], 0, -U_[1]]) * (u1 - u0) / 2, (0, (h1 - h0) / 2, 0), np.array([W_[0], 0, -W_[1]]) * (v1 - v0) / 2), node=node)

# ---------------------------------------------------------------- 1. the clubrooms (builder's photos 1, 2, 3 and 7): three folds, then one long piece that rises to a point past the north end over an open terrace
k.clone("roof_white", "bz_roof", baseColorFactor=[.74, .73, .72, 1]); k.paint("bz_fascia", (226, 225, 221), .6); k.paint("bz_zinc", (166, 170, 172), .5, .2); k.paint("bz_soffit", (222, 219, 212), .8)
N1 = 42.1      # where the glass room ends (photo 1); past it the deck is open to the sky line
for m in ("roof_white", "roof_soffit", "steel_white"): k.drop("clubrooms", m)
k.drop("clubrooms", "glass", lambda c: (lambda u, v, h: (h > 8.55) | ((v > 18.5) & (v < 19) & (h > 4.4)) | ((v < 1.8) & (u > N1 - 2.4) & (h > 4.4)))(*uvh(c)))
k.drop("clubrooms", "clad_dark", lambda c: (lambda u, v, h: (h > 4.4) & (v < 18.75) & (v > 1.65) & ((u > 5) | (h > 8.55)))(*uvh(c)))
k.drop("clubrooms", "frame_dark", lambda c: (lambda u, v, h: ((h > 8.55) & (h < 14) & (v < 19) & (v > 1.5)) | ((v < 19) & (v > 1.4) & (u > N1 - .05) & (h > 4.4) & (h < 8.7)))(*uvh(c)))
D, EV, V0, V1, TH = 4.4, 8.6, .8, 23.72, .5; F = [(.6, 8.82), (5.45, 11.1), (10.3, 8.82), (14.8, 11.05), (19.3, 8.82), (25.55, 11.7), (31.8, 8.82)]
A_, B_, Q_, M_, T_, P_ = (31.8, V0, 8.82), (31.8, V1, 8.82), (31.8, 10.4, 8.82), (47.3, 10.0, 9.3), (47.7, V1 + .3, 12.15), (47.4, V0, 11.6)
def plate(P, edges):
    """One sheet of the roof: ribs down the fall, its white underside, white edges on the sides named."""
    P = np.array(P, float); X = np.array([C3(*q) for q in P]); n_ = np.cross(X[1] - X[0], X[2] - X[0]); X = X if n_[1] > 0 else X; T = np.array([[0, i, i + 1] for i in range(1, len(P) - 1)]); uv = np.c_[P[:, 1], P[:, 0]] / 2.0; dn = np.array([0, TH, 0])
    k.add("bz_roof", X[T] if n_[1] > 0 else X[T][:, ::-1], (uv[T] if n_[1] > 0 else uv[T][:, ::-1]), "club_roof"); k.add("bz_soffit", (X - dn)[T][:, ::-1] if n_[1] > 0 else (X - dn)[T], node="club_roof")
    for i, j in edges: a, c = X[i], X[j]; k.add("bz_fascia", quad(a + [0, .02, 0], c + [0, .02, 0], c - dn, a - dn), node="club_roof")
for (ua, ha), (ub, hb) in zip(F[:-1], F[1:]): plate([(ua, V0, ha), (ub, V0, hb), (ub, V1, hb), (ua, V1, ha)], [(0, 1), (2, 3)] + ([(3, 0)] if ua < 1 else []))
plate([A_, Q_, P_], [(0, 2)]); plate([Q_, M_, P_], [(1, 2)]); plate([Q_, B_, T_], [(1, 2)]); plate([Q_, T_, M_], [(1, 2)])
def under(u, v):
    """The roof's underside over a place in the building."""
    if u <= 31.8: return np.interp(u, *np.array(F).T) - TH
    for t in ((A_, Q_, P_), (Q_, M_, P_), (Q_, B_, T_), (Q_, T_, M_)):
        t = np.array(t); l_ = np.linalg.solve(np.c_[t[:, :2], np.ones(3)].T, [u, v, 1])
        if (l_ > -1e-6).all(): return float(l_ @ t[:, 2]) - TH
    return EV
def screen(m, line, h0, frame=None, step=1.5):
    """A wall from h0 up to the roof along a line in the building's frame; posts every step."""
    L_ = LineString(line); s = np.unique(np.r_[np.arange(0, L_.length, .5), L_.length]); R = [L_.interpolate(x).coords[0] for x in s]; h = [max(under(*r) + .08, h0) for r in R]
    for a, c, ha, hc in zip(R[:-1], R[1:], h[:-1], h[1:]):
        if max(ha, hc) > h0 + .02: k.add(m, quad(C3(*a, h0), C3(*c, h0), C3(*c, hc), C3(*a, ha)), node="club_roof")
    if frame:
        for x in np.arange(0, L_.length + .01, L_.length / max(1, round(L_.length / step))):
            r = L_.interpolate(x).coords[0]; h_ = under(*r) + .05
            if h_ > h0 + .1: k.add(frame, beam(C3(*r, h0), C3(*r, h_), .09), node="club_roof")
screen("glass", [(0, 18.72), (N1, 18.72)], D, "frame_dark"); screen("glass", [(N1, 18.72), (N1, 9.0)], D, "frame_dark"); screen("clad_dark", [(N1, 9.0), (N1, 1.8)], D); screen("clad_dark", [(N1, 1.8), (0, 1.8)], D); screen("clad_dark", [(0, 1.8), (0, 18.72)], D)
ubox("frame_dark", 0, N1, 18.66, 18.8, 8.5, 8.66); ubox("bz_conc", N1 - .1, 47.08, 1.7, 23.32, D - .3, D + .01, "club_deck")
def slats(a, c, h0, h=1.1, m="frame_dark"):
    a, c = np.array(a, float), np.array(c, float); n_ = max(1, int(np.hypot(*(c - a)) / .12))
    for f in (.08, h): k.add(m, beam(C3(*a, h0 + f), C3(*c, h0 + f), .06), node="club_deck")
    for j in range(n_ + 1): q = a + (c - a) * j / n_; k.add(m, beam(C3(*q, h0), C3(*q, h0 + h), .02, .04), node="club_deck")
# the deck runs on north under the open sky to the tower and the stair (photos 1, 2, 3 and 7, the 2025 aerial): the model had it end with the glass room, the tower standing in the roof
Kn = lambda c: uvh(c); k.drop("clubrooms", "soffit", lambda c: (lambda u, v, h: (u > 45) & (v > 22.9) & (h < 4.6))(*uvh(c))); k.drop("clubrooms", "clad_black"); k.drop("clubrooms", "concrete_step"); k.drop("clubrooms", "steel_galv", lambda c: c[:, 1] > 14); k.drop("clubrooms", "sandstone", lambda c: (lambda u, v, h: (u > 47.07) | ((v > 23.6) & (u > 40)))(*Kn(c)))
k.drop("clubrooms", "frame_dark", lambda c: (lambda u, v, h: (u > 47.2) | ((v > 23.3) & (u > 45.7)) | ((u > 46) & (v > 21.4) & (v < 21.8)))(*Kn(c))); k.drop("clubrooms", "clad_dark", lambda c: (lambda u, v, h: (u > 47.12) & (h < 4.5))(*Kn(c)))
q = k.find("clubrooms", "sandstone")[0]; uv_ = k.acc(q.src["attributes"]["TEXCOORD_0"])[q.T]; i_ = np.argmax(np.ptp(q.V[:, :, 1], 1)); SS = np.ptp(q.V[i_, :, 1]) / np.ptp(uv_[i_, :, 1])      # metres to one repeat of the stone
def stone(u0, u1, v0, v1, h0, h1):
    for a, b_, L_ in (((u0, v1), (u1, v1), u1 - u0), ((u1, v1), (u1, v0), v1 - v0), ((u1, v0), (u0, v0), u1 - u0), ((u0, v0), (u0, v1), v1 - v0)): k.add("sandstone", quad(C3(*a, h0), C3(*b_, h0), C3(*b_, h1), C3(*a, h1)), quad((a[0] / SS, -h0 / SS), (a[0] / SS + L_ / SS, -h0 / SS), (a[0] / SS + L_ / SS, -h1 / SS), (a[0] / SS, -h1 / SS)), "club_deck")
    k.add("sandstone", quad(C3(u0, v0, h0), C3(u1, v0, h0), C3(u1, v1, h0), C3(u0, v1, h0)), quad((0, 0), (1, 0), (1, .2), (0, .2)), "club_deck")
NE_, NW_ = 54.6, 49.6      # the deck's north end by the field, and behind the tower
ubox("bz_conc", 47.08, NE_, 15.9, 23.32, 3.9, D + .01, "club_deck"); ubox("bz_conc", 47.08, NW_, 1.7, 15.9, 3.9, D + .01, "club_deck"); ubox("clad_dark", 47.13, NE_ + .05, 23.32, 23.4, 3.75, D + .05, "club_deck")
stone(47.08, NE_, 22.62, 23.12, 3.2, 3.9); stone(53.7, NE_, 22.62, 23.12, -1.0, 3.2); ubox("clad_dark", 53.7, NE_, 17.2, 22.62, -1.2, 3.9, "club_deck"); ubox("white_render", 47.08, 53.7, 17.0, 17.3, 0, 3.9, "club_deck"); ubox("door_white", 49.2, 50.2, 17.3, 17.36, .2, 2.4, "club_deck"); ubox("frame_dark", 49.1, 50.3, 17.3, 17.33, .2, 2.5, "club_deck"); ubox("bz_soffit", 47.08, 53.7, 17.3, 22.62, 3.8, 3.9, "club_deck")
ubox("clad_dark", NW_ - .2, NW_, 1.7, 16.1, -1.6, 3.9, "club_deck"); ubox("clad_dark", NW_ - .2, NE_, 15.9, 16.1, -1.6, 3.9, "club_deck"); ubox("clad_dark", 47.08, NW_, 1.7, 1.9, -1.6, 3.9, "club_deck")
slats((46.9, 23.17), (NE_ - .1, 23.17), D); slats((NW_ - .1, 1.8), (NW_ - .1, 16.0), D); slats((N1, 1.8), (NW_ - .1, 1.8), D); slats((NW_ - .1, 16.0), (52.2, 16.0), D)
# the stair: from the deck's corner down to the north-east, dark sides, slatted rails (photo 7; its foot off the aerial)
sd = (np.array([U_[0], 0, -U_[1]]) + np.array([W_[0], 0, -W_[1]])) / 2 ** .5; ss = np.array([-sd[2], 0, sd[0]]); s0 = C3(54.0, 21.9, 0); g0 = .2; nr = 23; rs = (D - g0) / (nr + 1); land = 1.7
k.add("bz_conc", box(s0 + sd * land / 2 + [0, D - .16, 0], sd * land / 2, (0, .16, 0), ss * 1.3), node="club_stair"); k.add("bz_black", box(s0 + sd * land / 2 + [0, (D - .3) / 2, 0], sd * land / 2, (0, (D - .3) / 2, 0), ss * 1.25), node="club_stair")
for i in range(nr): y_ = D - rs * (i + 1); c = s0 + sd * (land + .3 * i + .15); k.add("bz_conc", box(c + [0, y_ - rs / 2 - .02, 0], sd * .15, (0, rs / 2 + .02, 0), ss * 1.3), node="club_stair"); k.add("bz_black", box(c + [0, (y_ - rs - .04 - .4) / 2, 0], sd * .15, (0, (y_ - rs - .04 + .4) / 2, 0), ss * 1.25), node="club_stair")
for e in (-1.27, 1.27):
    A0 = s0 + ss * e + sd * (.9 if e > 0 else 1.2) + [0, D, 0]; A1 = s0 + ss * e + sd * land + [0, D, 0]; A2 = s0 + ss * e + sd * (land + .3 * nr) + [0, g0 + rs, 0]
    for a, c in ((A0, A1), (A1, A2)):
        for f_ in (.1, 1.08): k.add("frame_dark", beam(a + [0, f_, 0], c + [0, f_, 0], .06), node="club_stair")
        n_ = max(1, int(np.linalg.norm(c - a) / .13))
        for j in range(n_ + 1): q_ = a + (c - a) * j / n_; k.add("frame_dark", beam(q_ - [0, .1, 0], q_ + [0, 1.08, 0], .02, .045), node="club_stair")
VE = 50.3      # the verandah's end (photo 1), where it turns the corner and runs back over the terrace (photos 6 and 7)
ubox("bz_zinc", 47.3, VE, 2.0, 23.82, 7.95, 8.13, "club_deck"); ubox("bz_zinc", N1, 47.3, 2.0, 18.5, 7.95, 8.13, "club_deck"); ubox("bz_soffit", N1, VE, 2.0, 18.5, 7.92, 7.95, "club_deck"); ubox("bz_soffit", 47.3, VE, 18.5, 23.8, 7.92, 7.95, "club_deck"); ubox("clad_dark", 47.3, VE + .06, 23.82, 23.88, 7.85, 8.23, "club_deck"); ubox("clad_dark", VE, VE + .06, 1.95, 23.82, 7.85, 8.23, "club_deck")
for v in (2.3, 7.6, 12.9, 18.2, 22.97): ubox("steel_maroon", VE - .35, VE - .15, v - .1, v + .1, D, 7.95, "club_deck"); k.add("steel_maroon", beam(C3(VE - .25, v, 7.8), C3(N1 if v < 19 else 47.0, v, 7.8), .12, .2), node="club_deck")
print("verandah", k.move("clubrooms", "roof_dark", lambda c: (lambda u, v, h: (v > 18.4) & (h > 7))(*uvh(c)), "bz_zinc"))

# the verandah is .65 m higher (photo 1: 2.6 m from the rail to its edge) and its posts carry no knees
def up_(V): u, v, h = uvh(V); return V + np.where((v > 14.0) & (h > 5.9) & (h < 7.8), .65, 0)[:, None] * [0, 1, 0]
for q in k.find("clubrooms", "steel_maroon"): y_ = q.V[:, :, 1]; q.keep &= ~((y_.min(1) > 5.85) & (y_.max(1) < 7.25) & (y_.max(1) - y_.min(1) > .9))
for q in k.find("clubrooms", "steel_maroon"): y_ = q.V[:, :, 1]; q.keep &= ~((y_.min(1) > 5.85) & (y_.max(1) < 7.25) & (np.ptp(uvh(q.V.reshape(-1, 3))[0].reshape(-1, 3), axis=1) < .2) & (np.ptp(uvh(q.V.reshape(-1, 3))[1].reshape(-1, 3), axis=1) < .2))
for m in ("steel_maroon", "bz_zinc", "soffit", "clad_dark", "roof_dark"): k.bend("clubrooms", m, up_)
# the tower: some 6 m over the deck, not ten (photo 3: its top is as far over the verandah's edge as that is over the rail), with the ground's name on the two faces that carry it
TT_ = 10.7; TU, TV = (52.2, 57.4), (17.0, 21.5)
ubox("clad_black", *TU, *TV, -1.6, TT_, "club_tower"); ubox("steel_galv", TU[0] - .05, TU[1] + .05, TV[0] - .05, TV[1] + .05, TT_, TT_ + .1, "club_tower")
ubox("clad_dark", 49.2, TU[0], 16.8, 21.0, 7.25, 7.6, "club_tower")      # the lift's glass lobby on its south side (photos 1 and 6)
for a, c in (((49.8, 17.2), (49.8, 20.6)), ((49.8, 20.6), (TU[0], 20.6)), ((49.8, 17.2), (TU[0], 17.2))):
    k.add("glass", quad(C3(*a, D), C3(*c, D), C3(*c, 7.25), C3(*a, 7.25)), node="club_tower")
    for t_ in (0, .5, 1): q_ = np.array(a) + (np.array(c) - a) * t_; k.add("frame_dark", beam(C3(*q_, D), C3(*q_, 7.25), .08), node="club_tower")
FONT = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 400); FONT.set_variation_by_name("Bold Condensed"); k.paint("bz_letter", (208, 203, 194), .6); k.paint("bz_name", (22, 118, 92), .5)
def letters(text, h, width, at0, along, out_, m, t=.07):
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
        w = Polygon(c, hs).buffer(0)
        for q in polys(w):
            for r in polys(shapely.constrained_delaunay_triangles(q)): k.add(m, [[X(p_, .05 + t) for p_ in np.array(r.exterior.coords)[:3]]], node="club_name")
            for r in [q.exterior, *q.interiors]:
                R_ = np.array(r.coords)
                for a_1, c_1 in zip(R_[:-1], R_[1:]): k.add(m, quad(X(a_1, .0), X(c_1, .0), X(c_1, .05 + t), X(a_1, .05 + t)), node="club_name")
eu, ev = np.array([U_[0], 0, -U_[1]]), np.array([W_[0], 0, -W_[1]])
for at0, al, ot in ((lambda s, h: C3(TU[0] + s, TV[1], h), eu, ev), (lambda s, h: C3(TU[1], TV[1] - s, h), -ev, eu)):      # seen from the oval, seen from the north
    letters("BAROSSA", .7, 3.0, at0(.6, TT_ - 1.4), al, ot, "bz_letter"); letters("PARK", .7, 1.72, at0(.6, TT_ - 2.3), al, ot, "bz_letter"); letters("LYNDOCH", .46, 1.95, at0(.6, TT_ - 3.75), al, ot, "bz_name")
    c = at0(.88, TT_ - 2.8) + ot * .05; k.add("bz_letter", box(c, al * .28, (0, .045, 0), ot * .06), node="club_name")

# ---------------------------------------------------------------- 2. the light towers (aus_air: each a round tapering pole, two bars across it, lamps in pairs above and below each bar)
print("old towers", k.drop("towers", ""))
def light(x, z, foot=0.0, aim=(0, 0)):
    d_ = np.array([aim[0] - x, 0, aim[1] - z], float); d_ /= np.linalg.norm(d_); s = np.array([-d_[2], 0, d_[0]]); y0 = foot; top = y0 + 34.2; n = "light_towers"
    k.add("concrete", tube((x, y0 - .5, z), (x, y0 + .18, z), .75, n=16), node=n); k.add("concrete", np.array([[(x + .75 * np.cos(a), y0 + .18, z + .75 * np.sin(a)), (x, y0 + .18, z), (x + .75 * np.cos(b_), y0 + .18, z + .75 * np.sin(b_))] for a, b_ in zip(np.linspace(0, 6.2832, 17)[:-1], np.linspace(0, 6.2832, 17)[1:])]), node=n)
    k.add("steel_galv", pipe([(x, y0 + .15, z), (x, y0 + 12, z), (x, y0 + 24, z), (x, top, z)], [.36, .29, .21, .13], n=14), node=n); k.add("steel_dark", box(np.array([x, y0 + 4.4, z]) + s * .42, s * .12, (0, .3, 0), d_ * .16), node=n)
    for h_, w_, m_ in ((top - .35, 5.4, 4), (top - 2.35, 4.4, 3)):
        c = np.array([x, h_, z]) + d_ * .16; k.add("steel_galv", tube(c - s * w_ / 2, c + s * w_ / 2, .07, n=8), node=n)
        for e in np.linspace(-w_ / 2 + .3, w_ / 2 - .3, m_ * 2 if m_ == 3 else 7):
            for up_ in (.42, -.42):
                g_ = c + s * e + d_ * .28 + [0, up_, 0]; f = d_ * .82 - np.array([0, .57, 0]); r_ = np.cross(s, f); k.add("steel_dark", box(g_, s * .23, r_ * .33, f * .07), node=n); q = g_ + f * .075; k.add("led", quad(q - s * .19 - r_ * .28, q + s * .19 - r_ * .28, q + s * .19 + r_ * .28, q - s * .19 + r_ * .28), node=n); k.add("steel_galv", beam(c + s * e, g_, .04), node=n)
light(34.4, -75.6, at([(34.4, -75.6)])[0]); light(71.8, 31.9, at([(71.8, 31.9)])[0]); light(-56.4, -62.4, .2); light(-40.0, 74.6, at([(-40.0, 74.6)], False)[0])

# ---------------------------------------------------------------- 3. what stood in the wrong place, and the trees
shed = lambda c: (c[:, 0] > -124) & (c[:, 0] < -102) & (c[:, 2] > -31) & (c[:, 2] < -8) & (c[:, 1] > -.6)
print("shed's roller doors out", k.drop("others", "roller", shed))      # builder's photo 6: a plain dark wall there, two white windows at its right
for m in ("brick_shed", "roof_dark", "soffit"): k.bend("others", m, lambda V: np.where(shed(V)[:, None], V + [0, 1.5, 0], V))
sh = [q for q in k.find("others", "brick_shed")][0].V.reshape(-1, 3); z1 = sh[:, 2].max(); print("shed", sh.min(0).round(2), sh.max(0).round(2))
print("shelter", len([0 for q in k.find("others", "roof_white") for _ in q.V])); sl = lambda V: np.where(((V[:, 0] > 84) & (V[:, 0] < 92) & (V[:, 2] > 48.5) & (V[:, 2] < 55.5))[:, None], V + [5.2, at([(93.2, 53.0)])[0] - at([(88, 52)])[0], 1.2], V)
k.bend("others", "soffit", lambda V: V - np.where(shed(V)[:, None], [0, .16, 0], 0))      # its lining lay in the roof sheet itself
for m in ("roof_white", "white_render"): k.bend("others", m, sl)
print("house on the lawn", l.drop("houses", "", lambda c: (c[:, 0] > 18) & (c[:, 0] < 44) & (c[:, 2] > 98) & (c[:, 2] < 122)))
t0 = np.fromfile(BASE + "/trees.bin", "<f4").reshape(-1, 6).copy(); t0[:, 1] += lift_(t0[:, 0], t0[:, 2]); q_ = (np.abs(t0[:, [0, 2]]) < 179).all(1); t0[q_, 1] = at(t0[q_][:, [0, 2]]) - .05; g_ = shapely.points(t0[:, 0], t0[:, 2])
REAL = [(-47, -185, 5), (-34, -174, 5), (-26, -166, 5), (-43, -164, 5), (-39, -154, 5), (-17.5, -157, 5), (-30, -148, 5), (-9, -151, 5), (-22, -139, 5), (-2.5, -140, 5), (7.5, -132.5, 5), (17.5, -125, 5), (26, -108, 9), (37, -102, 10), (47, -93, 9), (33, -88, 5), (39, -88, 6), (59, -82.5, 5), (67.5, -73, 4.5), (76, -64, 5.5), (85, -56, 5), (94, -48, 6),
        (102.5, -40, 5), (110, -31, 6), (121, -19, 7), (130, -11, 6), (147, 4, 6.5), (159, 17, 6.5), (173, 30, 6), (120, 8, 5.5), (78, 52, 6), (-7, 123, 12), (7, 128, 9), (-15, 117, 6), (-112, 30, 8), (-102, 38, 9), (-97, 47, 8), (-83, 57, 5), (138, 90, 9), (137, 142, 11)]      # off the 2025 aerial: x, z, crown's radius
corr = Polygon(E([(-80, -215), (-8, -140), (105, -28), (215, 82), (190, 105), (140, 60), (150, 175), (60, 178), (10, 142), (-62, 82), (-128, 26), (-128, -24), (-110, -84), (-118, -160), (-90, -215)])).union(LineString(E(p.BVW)).buffer(19)); gone = shapely.contains(corr, g_) | shapely.contains(done.buffer(1.0), g_)
r2 = np.random.default_rng(16); new = []
for x, z, r in REAL:
    x, z = x + .54, z + .8; new.append((x, at([(x, z)])[0] - .1, z, min(17.5, 5.5 + r * 1.35) * r2.uniform(.94, 1.06), r * .93, r2.random()))
np.concatenate([t0[~gone], np.array(new, "<f4")]).astype("<f4").tofile(OUT + "/trees.bin"); print("trees", len(t0), "out", int(gone.sum()), "in", len(new))
n_t = int((~gone).sum()) + len(new); r3 = np.random.default_rng(31); u = r3.random((n_t, 1)); c_t = (np.array([56, 64, 40.]) * (1 - u) + np.array([70, 66, 34.]) * u) * np.exp(r3.normal(0, .13, (n_t, 1))) / 255      # each gum its own olive (aerial and builder's photos: 40 to 110 over the crowns)
np.where(c_t <= .04045, c_t / 12.92, ((c_t + .055) / 1.055) ** 2.4).astype("<f4").tofile(OUT + "/trees_col.bin")
