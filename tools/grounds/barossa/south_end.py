# Run inside polish_parts.py after north_end.py (its helpers): everything south of the clubrooms, off the builder's photos 2 and 8. The open deck round the corner and the plant's louvred
# screen set back on it, the terraces with their stone front and a stair at each end, the viewing pavilion, the garden behind and the shed. Where each stands is in south.py.
print("south end out", k.drop("terraces", ""), k.drop("pavilion", ""), k.drop(E_, "", sel(lambda u, v, h: u < -.02)))
yard = lambda c: (c[:, 0] > -126) & (c[:, 0] < -102) & (c[:, 2] > -31) & (c[:, 2] < -8) & (c[:, 1] > -.6); print("old shed out", [k.drop("others", m, yard) for m in ("brick_shed", "roof_dark", "soffit", "roller")])
surf("bz_step", grain((178, 156, 141), .035, [(6, 1), (40, .5), (220, .6)], seed=57), 4.0); k.paint("bz_riser", (200, 173, 148), .95); surf("bz_brick", grain((110, 92, 80), .10, [(12, .5), (90, .8), (256, 1.2)], n=256, seed=58), 2.0)
for n_, c_, r_, m_ in (("bz_louvre", (108, 97, 88), .7, .0), ("bz_post", (142, 122, 104), .7, .1), ("bz_shedroof", (102, 93, 92), .8, 0), ("bz_trim", (170, 164, 156), .7, 0), ("bz_pane", (204, 200, 194), .35, 0), ("bz_panel", (128, 136, 138), .4, .1), ("bz_awning", (52, 60, 78), .35, .1), ("bz_leaf_d", (104, 118, 52), .85, 0)): k.paint(n_, c_, r_, m_)
def solid(m, w, h0, h1, node="terraces", side=None):
    """A plan shape (building's frame) from h0 up to h1: its top and its sides."""
    flat(m, w, h1, node, size=SIZE.get(m, 4.0))
    for q in polys(w):
        P = np.array(shapely.geometry.polygon.orient(q).exterior.coords)[:-1]; s = 0
        for a, c in zip(P, np.roll(P, -1, 0)):
            L_ = np.hypot(*(c - a))
            if L_ < .01: continue
            if side == "bz_stone": stone(a, c, h0, h1) if node == "club_deck" else k.add(side, quad(C3(*a, h0), C3(*c, h0), C3(*c, h1), C3(*a, h1)), quad((s / SS, -h0 / SS), ((s + L_) / SS, -h0 / SS), ((s + L_) / SS, -h1 / SS), (s / SS, -h1 / SS)), node)
            else: k.add(side or ("bz_riser" if m == "bz_step" else m), quad(C3(*a, h0), C3(*c, h0), C3(*c, h1), C3(*a, h1)), quad((s / 4, h0 / 4), ((s + L_) / 4, h0 / 4), ((s + L_) / 4, h1 / 4), (s / 4, h1 / 4)), node)
            s += L_
band = lambda w, d0, d1: Polygon([*np.array(so.row(d0).coords), *np.array(so.row(d1).coords)[::-1]]).buffer(0).intersection(w)      # what lies between two rows
def grail(P, posts, hooks=(1, 1), r=.026, node="terraces", h=1.0, off=((0, 0),)):
    """A galvanised rail: a round bar h over the points P (u, v, floor), bent back under at its ends, on flat posts at the places given (u, v, floor)."""
    P = [np.array(q, float) for q in P]
    for o in off:
        R_ = [C3(q[0] + o[0], q[1] + o[1], q[2] + h) for q in P]
        for e, on_ in ((0, hooks[0]), (-1, hooks[1])):
            if on_: a, c = R_[e], R_[1 if e == 0 else -2]; d = (a - c) * [1, 0, 1]; d /= np.linalg.norm(d); hk = [a + d * .13 * np.sin(t) - EH * .13 * (1 - np.cos(t)) for t in np.linspace(.5, np.pi, 6)] + [a - d * .2 - EH * .26]; R_ = hk[::-1] + R_ if e == 0 else R_ + hk
        k.add("bz_galv", pipe(R_, r, n=8), node=node)
    for q in posts: k.add("bz_galv", beam(C3(q[0], q[1], q[2] - .1), C3(q[0], q[1], q[2] + h - (.02 if len(off) == 1 else -.03)), .05, .05), node=node)

# ---------------------------------------------------------------- the deck, its dark side wall and rail; the plant's screen of level louvres, open to the sky
SDECK = Polygon([so.CORNER, so.DWEND, (-15.66, 6.1), (.0, 6.1), (.0, FV)]); flat("bz_pave", SDECK, D + .006, size=9.6); wallq("bz_clad", so.CORNER, so.DWEND, -.3, D); wallq("bz_clad", so.DWEND, (-15.66, 6.2), 3.2, D); screen("clad_dark", [(-.02, WV), (-.02, GV)], D)
sw_ = so.DWEND - so.CORNER; blades([(*(so.CORNER + [-.04, .04]), RT), (*(so.DWEND + [-.04, 0]), RT)], (1, 0))
EN_ = [np.array(q) for q in ((-8.84, 3.08), (-7.38, 13.91), (-2.1, 13.2), (-3.52, 2.36))]; ET = 8.55
for i in range(4):
    a, c = EN_[i], EN_[(i + 1) % 4]; L_ = np.hypot(*(c - a)); e = (c - a) / L_
    for h in np.arange(D + .2, ET - .05, .2): bar("bz_louvre", (*(a + e * .05), h), (*(c - e * .05), h), .03, .14, "club_plant")
    for f in np.linspace(0, 1, 5 if L_ > 8 else 3)[:-1]: q = a + e * L_ * f; bar("bz_post", (*q, D), (*q, ET), .09, .09, "club_plant")
    bar("bz_louvre", (*a, ET), (*c, ET), .1, .12, "club_plant")
    o = np.array([-e[1], e[0]]); o = o if o @ (sum(EN_) / 4 - a) > 0 else -o; wallq("bz_gap", a + o * .12 + e * .12, c + o * .12 - e * .12, D, ET - .5, "club_plant")      # the dark behind the louvres
flat("bz_dark", Polygon(EN_).buffer(-.13), D + .04, "club_plant"); mid = lambda f, g: EN_[0] + (EN_[1] - EN_[0]) * f + (EN_[3] - EN_[0]) * g
for f, g in ((.12, .3), (.12, .72), (.3, .3), (.3, .72)): c = mid(f, g); k.add("white_render", box(C3(*c, D + 1.5), D3(np.array([.95, 0])), EH * 1.45, D3(np.array([0, .55]))), node="club_plant")
for a, c in ((mid(.52, 0), mid(.52, 1)), (mid(.52, 1), mid(1, .1))): bar("bz_post", (*a, ET), (*c, ET), .08, .12, "club_plant")
ubox("bz_zinc", -3.4, .1, WV, 13.1, 8.38, 8.5, "club_roof"); wallq("bz_fascia", (-.06, 13.1), (-.06, GV + .05), VH + .05, 8.72, "club_roof"); wallq("bz_fascia", (-.06, GV + .05), (.5, GV + .05), VH + .05, 8.72, "club_roof")      # the white upstand at the corner, over the verandah

# ---------------------------------------------------------------- the terraces: a stone wall along the front, six concrete steps behind it, a rail along the front and one along the top
for q in polys(band(so.TERR, .0, .32)): solid("bz_step", q, -.2, so.W1, side="bz_stone")
solid("bz_step", band(so.TERR, .3, so.D0 + .3), .2, so.W1 - .001)
lev = [so.W1 + so.RISE * (i + 1) for i in range(so.N)]; lev[-1] += .015      # (the top one a finger over the ground it meets)
for i in range(so.N): solid("bz_step", band(so.TERR, so.DI[i], so.DI[i + 1] + .3 if i < so.N - 1 else so.DT + .25), .2 if i == 0 else lev[i - 1] - .3, lev[i])
def along(d, u0, u1, step): R = np.array(so.row(d).coords); us_ = np.linspace(u0, u1, max(2, round(abs(u1 - u0) / step) + 1)); return np.c_[us_, np.interp(us_, R[:, 0], R[:, 1])]
F_ = along(.17, -34.12, -17.8, 1.48); grail(np.c_[F_, np.full(len(F_), so.W1)], np.c_[F_, np.full(len(F_), so.W1)]); F_ = along(10.15, -35.1, -20.3, 1.07); grail(np.c_[F_, np.full(len(F_), D)], np.c_[F_, np.full(len(F_), D)])
# the two stairs: three risers to a terrace step, a landing between; a stone-edged platform at the foot of each, three more risers down from it
def stair(w):
    r_ = so.RISE / 3; q_ = (so.W1 - so.PL) / 3
    for j in range(3): solid("bz_step", band(w, 1.0 + .3 * j, 1.0 + .3 * (j + 1) if j < 2 else so.D0), so.PL - .4, so.PL + q_ * (j + 1))
    for i in range(so.N):
        for j in range(3): solid("bz_step", band(w, so.DI[i] + .3 * j, so.DI[i] + .3 * (j + 1) if j < 2 else (so.DI[i + 1] if i < so.N - 1 else so.DT + .25)), so.W1 + so.RISE * i - .4, so.W1 + so.RISE * i + r_ * (j + 1) + (.015 if i == so.N - 1 and j == 2 else 0))
stair(so.NST); stair(so.SST)
ends = lambda l, d: tuple(so.cut(l, d)); n0_, s0_ = ends(so.NE_, 0), ends(so.SE_, 0)
def platform(w, foot, out_):
    """Its floor, a stone edge round it, and three risers down along `foot` (two points), going out_."""
    solid("bz_step", w, -.2, so.PL, side="bz_stone"); a, c = np.array(foot, float); o = np.array(out_, float); r_ = (so.PL - so.G) / 3
    for j in (1, 2): solid("bz_step", Polygon([a + o * .3 * (j - 1), c + o * .3 * (j - 1), c + o * .3 * j, a + o * .3 * j]), -.2, so.PL - r_ * j)
NPL = unary_union([band(so.NST, 0, 1.02), Polygon([n0_, (-17.35, 26.11), (-14.45, 26.23), (-14.45, FV), so.CORNER])]).buffer(.01).buffer(-.01); platform(NPL, [(-14.45, FV + .02), (-14.45, 26.1)], (1, 0))
sf0, sf1 = np.array([-38.07, 34.86]), np.array([-39.05, 32.68]); SPL = unary_union([band(so.SST, 0, 1.02), Polygon([s0_, (-34.55, 32.9), sf0, sf1, ends(so.CH, 1.0), ends(so.CH, .3)])]).buffer(.01).buffer(-.01); platform(SPL, [sf0 + [-.0, -.12], sf1], (-.916, .40))
def climb(at_, extra=()):
    """A stair rail's line and posts: level over each landing, sloping over the risers. at_(d): the place in plan at a distance behind the front."""
    P, Q = [], []
    for i in range(so.N): z = so.W1 + so.RISE * i; d = so.DI[i]; P += [(*at_(d - .42 if i else d - .75), z), (*at_(d - .02), z)]; Q.append((*at_(d - .25), z))
    z = D; P += [(*at_(so.DI[-1] + .75), z), (*at_(so.DI[-1] + 1.2), z)]; Q.append((*at_(so.DI[-1] + 1.0), z)); return [*extra, *P], Q
at_line = lambda a, c, da, dc: (lambda d: np.array(a) + (np.array(c) - np.array(a)) * (d - da) / (dc - da))
mid_ = at_line((so.cut(so.NE_, 1.2) + so.cut(so.DW, 2.2)) / 2 + [-.1, 0], (so.cut(so.NE_, 9.0) + so.cut(so.DW, 9.0)) / 2 + [-.2, 0], 1.6, 9.0); wal = lambda d: so.cut(so.DW, d) + [-.32, -.03]; sth = lambda d: so.cut(so.CH, d) + [.22, -.07]
for f_, off in ((mid_, ((-.09, 0), (.09, 0))), (wal, ((0, 0),)), (sth, ((0, 0),))): lo = f_(.75); P, Q = climb(f_, [(*f_(.55), so.PL), (*f_(.95), so.PL)]); grail(P, [(*lo, so.PL), *Q], h=.95, off=off)
grail([(-17.6, 24.95, so.PL), (-17.27, 25.98, so.PL), (-14.6, 26.1, so.PL), (-13.75, 26.13, so.G), (-13.5, 26.14, so.G)], [(-17.6, 24.95, so.PL), (-17.27, 25.98, so.PL), (-15.95, 26.04, so.PL), (-14.6, 26.1, so.PL), (-13.7, 26.13, so.G)], (0, 1))
grail([(-14.9, FV + .22, so.PL), (-14.45, FV + .22, so.PL), (-13.7, FV + .22, so.G), (-13.4, FV + .22, so.G)], [(-14.6, FV + .22, so.PL), (-13.65, FV + .22, so.G)], (0, 1))
u_ = np.array([-.916, .40]); s1 = np.array([-34.38, 30.8]); s2 = np.array([-34.66, 32.75]); s3 = sf0 + [.12, -.12]; mm = (s2 + s3) / 2; grail([(*s1, so.PL), (*s2, so.PL), (*s3, so.PL), (*(s3 + u_ * .8), so.G), (*(s3 + u_ * 1.05), so.G)], [(*s1, so.PL), (*s2, so.PL), (*mm, so.PL), (*s3, so.PL), (*(s3 + u_ * .85), so.G)], (0, 1))
# the south stair's outer wall, following the steps, and the planted bank between it and the pavilion
ck = [so.cut(so.CH, d) for d in (.35, 1.0, so.D0, *[x + .3 for x in so.DI[1:]], so.DT + .2)]; ch = [so.PL + .12, so.PL + .2, so.W1 + .16, *[l_ + .16 for l_ in lev[:so.N - 1]], D + .06]; o_ = np.array([-.28, .08]); PN, PS_ = [so.uv(so.pq(so.PLEN, x)) for x in (-so.PDEP, 0.0)]
for (a, c, ha, hc) in zip(ck[:-1], ck[1:], ch[:-1], ch[1:]):
    for x, y in ((a, c), (c + o_, a + o_)): hx, hy = (ha, hc) if x is a else (hc, ha); k.add("bz_step", quad(C3(*x, -.2), C3(*y, -.2), C3(*y, hy), C3(*x, hx)), node="terraces")
    k.add("bz_step", quad(C3(*a, ha), C3(*c, hc), C3(*(c + o_), hc), C3(*(a + o_), ha)), node="terraces")
k.add("bz_step", quad(C3(*ck[0], -.2), C3(*(ck[0] + o_), -.2), C3(*(ck[0] + o_), ch[0]), C3(*ck[0], ch[0])), node="terraces")
nw = so.uv(so.pq(so.PLEN, 0)) - so.uv(so.pq(so.PLEN, -1)); onN = lambda q: PS_ + nw * ((q - PS_) @ nw) / (nw @ nw) + [.03, 0]; bk = [np.minimum(x, D) - .12 for x in ch]
for i in range(1, len(ck) - 1): k.add("bz_bed", quad(C3(*(ck[i] + o_), bk[i]), C3(*(ck[i + 1] + o_), bk[i + 1]), C3(*onN(ck[i + 1]), bk[i + 1]), C3(*onN(ck[i]), bk[i])), (lambda Q: Q[:, :, [0, 2]] / 3.0)(quad(C3(*(ck[i] + o_), 0), C3(*(ck[i + 1] + o_), 0), C3(*onN(ck[i + 1]), 0), C3(*onN(ck[i]), 0))), "terraces")
a, c = ck[1] + o_, onN(ck[1]); solid("bz_step", Polygon([a, c, c + (0, .2), a + (0, .2)]), -.2, bk[1] + .1)

# ---------------------------------------------------------------- the pavilion: a stone front with three wide openings, two with their dark flaps propped out; a glass room and an open deck above; a flat white roof
V3 = lambda a, o, h: (lambda q: np.array([q[0], h, q[1]]))(so.pq(a, o)); PV = "pavilion"; uq = lambda a, o: so.uv(so.pq(a, o)); PL_, PD, GA, GD = so.PLEN, so.PDEP, 6.9, 6.2; PR, PT = 7.6, 7.92; OPEN = [(1.5, 6.5), (7.1, 12.0), (12.6, 17.9)]
Q3 = lambda m, a, c, h0, h1, node=PV: k.add(m, quad(V3(*a, h0), V3(*c, h0), V3(*c, h1), V3(*a, h1)), node=node); B3 = lambda m, a, c, w, h, node=PV: k.add(m, beam(V3(*a), V3(*c), w, h), node=node)
front(uq(0, 0), uq(PL_, 0), OPEN, uq(0, 1) - uq(0, 0)); Q3("bz_dark", (.1, -2.6), (PL_ - .1, -2.6), -.1, HL); k.add("bz_dark", quad(V3(.1, -.75, HL), V3(PL_ - .1, -.75, HL), V3(PL_ - .1, -2.6, HL), V3(.1, -2.6, HL)), node=PV)
for (a, c), up_ in zip(OPEN, (1, 0, 1)):
    if up_:
        t, l_ = np.radians(47), 2.25; h1, h2, o2 = HL - .05, HL - .05 - l_ * np.cos(t), .12 + l_ * np.sin(t)
        for z in (0, .06): k.add("bz_awning", quad(V3(a + .05, .12 + z, h1), V3(c - .05, .12 + z, h1), V3(c - .05, o2 + z, h2), V3(a + .05, o2 + z, h2)), node=PV)
        B3("bz_trim", (a + .05, o2 + .03, h2), (c - .05, o2 + .03, h2), .09, .14)
        for x in (a + .1, c - .1): B3("bz_gap", (x, .02, 1.2), (x, .1 + l_ * .6 * np.sin(t), HL - l_ * .6 * np.cos(t)), .04, .04)
stone(uq(PL_, -PD), uq(PL_, 0), -.3, D); Q3("bz_clad", (0, -PD), (0, 0), -.3, D); Q3("bz_clad", (0, -PD), (PL_, -PD), 3.6, D)
for m, h, r in (("bz_pave", D + .01, 1), ("bz_dark", D - .25, 0)): Z = quad(V3(0, 0, h), V3(PL_, 0, h), V3(PL_, -PD, h), V3(0, -PD, h)); k.add(m, Z if r else Z[:, ::-1], Z[:, :, [0, 2]] / 9.6, PV)
for a, c in (((0, -.02), (GA, -.02)), ((GA, -.02), (GA, -GD)), ((GA, -GD), (0, -GD)), ((0, -GD), (0, -.02))):
    Q3("glass", a, c, D, PR); a_, c_ = np.array(a), np.array(c); L_ = np.hypot(*(c_ - a_)); n_ = max(2, round(L_ / 1.75))
    for f in np.arange(n_ + 1) / n_: q = a_ + (c_ - a_) * f; B3("frame_dark", (*q, D), (*q, PR), .07, .07)
    for h in (D + .06, PR - .06): B3("frame_dark", (*a, h), (*c, h), .07, .1)
for a, c in (((GA, -.06), (PL_ - .06, -.06)), ((PL_ - .06, -.06), (PL_ - .06, -PD + 2.2)), ((.06, -GD), (.06, -PD))):      # the open deck's barrier: glass between slim posts, a rail on top
    Q3("bz_clear", a, c, D + .08, D + 1.04); a_, c_ = np.array(a), np.array(c); n_ = max(1, round(np.hypot(*(c_ - a_)) / 1.6)); B3("bz_blade", (*a, D + 1.08), (*c, D + 1.08), .06, .04)
    for f in np.arange(n_ + 1) / n_: q = a_ + (c_ - a_) * f; B3("bz_blade", (*q, D), (*q, D + 1.08), .045, .045)
for q in ((GA + 3.6, -.22), (PL_ - .7, -.22), (PL_ - .7, -PD + .3), (GA + 3.6, -PD + .3), (.25, -PD + .3)): B3("steel_maroon", (*q, D), (*q, PR + .05), .16, .16)
R0, R1_, R2_, R3_ = -.5, PL_ + .7, .7, -PD - 1.4      # the roof's edges: along the front, and out
k.add("bz_roof", quad(V3(R0, R2_, PT), V3(R1_, R2_, PT), V3(R1_, R3_, PT), V3(R0, R3_, PT)), quad((0, 0), (0, (R1_ - R0) / 2), ((R2_ - R3_) / 2, (R1_ - R0) / 2), ((R2_ - R3_) / 2, 0)), PV); k.add("bz_soffit", quad(V3(R0, R2_, PR), V3(R0, R3_, PR), V3(R1_, R3_, PR), V3(R1_, R2_, PR)), node=PV)
for a, c in (((R0, R2_), (R1_, R2_)), ((R1_, R2_), (R1_, R3_)), ((R1_, R3_), (R0, R3_)), ((R0, R3_), (R0, R2_))): Q3("bz_fascia", a, c, PR, PT)
PVPAN = globals().get("PVPAN", [(5.2, 10.6, -4.6, -8.2), (10.9, 16.4, -2.2, -6.2)])
for a0, a1, o0, o1 in PVPAN: k.add("bz_panel", box((V3(a0, o0, PT + .1) + V3(a1, o1, PT + .1)) / 2, (V3(a1, 0, 0) - V3(a0, 0, 0)) / 2, EH * .03, (V3(0, o0, 0) - V3(0, o1, 0)) / 2), node=PV)

# ---------------------------------------------------------------- the garden: low sandstone walls, staked young trees in the bed and on the lawn
def low(P, w=.38, h=.42):
    """A low wall of sawn sandstone along plan points (model's x, z)."""
    P = np.array(LineString(P).segmentize(1.6).coords); y = at(P, True); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); N_ = np.c_[-d[:, 1], d[:, 0]] * w / 2; s = 0
    X = lambda i, sg, t: np.array([P[i, 0] + N_[i, 0] * sg, y[i] + (h if t else -.25), P[i, 1] + N_[i, 1] * sg])
    for i in range(len(P) - 1):
        L_ = np.hypot(*(P[i + 1] - P[i])) / 1.6
        for a, c in ((X(i, -1, 0), X(i + 1, -1, 0)), (X(i + 1, 1, 0), X(i, 1, 0))): k.add("bz_block", quad(a, c, c + EH * (h + .25), a + EH * (h + .25)), quad((s, .4), (s + L_, .4), (s + L_, 0), (s, 0)), "garden")
        k.add("bz_block", quad(X(i, -1, 1), X(i + 1, -1, 1), X(i + 1, 1, 1), X(i, 1, 1)), quad((s, 0), (s + L_, 0), (s + L_, .25), (s, .25)), "garden"); s += L_
    for i, j in ((0, 1), (len(P) - 1, -1)): k.add("bz_block", quad(X(i, -1, 0), X(i, 1, 0), X(i, 1, 1), X(i, -1, 1)), quad((0, .4), (.25, .4), (.25, 0), (0, 0)), "garden")
low(so.BEDWALL); low(so.STONE)
def young(c, h, seed):
    """A young tree in the bed: two or three thin stems, small leaves from knee height up, two stakes."""
    r_ = np.random.default_rng(seed); y0 = at([c], True)[0] - .05; X = lambda a, b_, y: np.array([c[0] + a, y0 + y, c[1] + b_]); Lf = []
    for i in (-1, 1): k.add("bz_post", beam(X(.42 * i, .1, 0), X(.44 * i, .1, 1.35), .05, .05), node="garden")
    for i in range(3):
        a_ = r_.uniform(0, 6.28); l_ = r_.uniform(.12, .42); t_ = np.array([np.cos(a_) * l_, np.sin(a_) * l_]); hh = h * r_.uniform(.75, 1.0); k.add("bz_timber", pipe([X(0, 0, 0), X(*(t_ * .4), hh * .4), X(*t_, hh)], [.02, .015, .005], n=4), node="garden")
        for _ in range(int(48 * h / 2)):
            f = r_.uniform(.3, 1.02); b0 = X(*(t_ * f), hh * f) + r_.normal(0, .15, 3) * [1, .6, 1]; d_ = r_.normal(size=3); d_[1] -= .4; d_ *= r_.uniform(.12, .2) / np.linalg.norm(d_); w_ = np.cross(d_, r_.normal(size=3)); w_ *= .05 / np.linalg.norm(w_); Lf += [[b0, b0 + d_ * .5 + w_, b0 + d_], [b0, b0 + d_, b0 + d_ * .5 - w_]]
    k.add("bz_leaf_d", np.array(Lf), node="garden")
for i, q in enumerate(so.YOUNG): young(q, 1.95 + .65 * ((i * 37) % 10) / 10, 300 + i)
for i, q in enumerate(so.LAWNTREES): sapling(so.uv(q), .6 + i, h=2.3, seed=40 + i)

# ---------------------------------------------------------------- the shed: dark brick, its gable to the oval with two pale windows, a grey roof with a lighter edge, a flat carport on its north side
x0, z0, x1, z1 = so.SHED; YS = at([((x0 + x1) / 2, (z0 + z1) / 2)], True)[0]; YE, YR, zm, SH = YS + 2.42, YS + 3.72, (z0 + z1) / 2, "shed"; X3_ = lambda x, y, z: np.array([x, y, z], float)
def face(a, c, h, n_=1): L_ = np.hypot(a[0] - c[0], a[1] - c[1]); k.add("bz_brick", quad(X3_(a[0], YS - .5, a[1]), X3_(c[0], YS - .5, c[1]), X3_(c[0], h, c[1]), X3_(a[0], h, a[1])), quad((0, 1.5), (L_ / 2, 1.5), (L_ / 2, 0), (0, 0)), SH)
WIN = [(z1 - 2.3, z1 - 4.68, YS + .88, YS + 1.98), (z1 - 6.0, z1 - 8.36, YS + .92, YS + 2.04)]; face((x0, z1), (x1, z1), YE); face((x1, z0), (x0, z0), YE)
for x in (x0, x1): face((x, z0), (x, z1), YE) if x == x0 else None; k.add("bz_brick", np.array([[X3_(x, YE, z0), X3_(x, YE, z1), X3_(x, YR, zm)]]), np.array([[(0, 0), (5, 0), (2.5, .6)]]), SH)
zs = [z1, *[v for w in WIN for v in w[:2]], z0]      # the oval's gable with its two window openings
for a, c in zip(zs[:-1], zs[1:]):
    w = next((w for w in WIN if w[0] == a), None)
    for h0, h1 in (((YS - .5, w[2]), (w[3], YE)) if w else ((YS - .5, YE),)): k.add("bz_brick", quad(X3_(x1, h0, a), X3_(x1, h0, c), X3_(x1, h1, c), X3_(x1, h1, a)), quad((a / 2, -h0 / 2), (c / 2, -h0 / 2), (c / 2, -h1 / 2), (a / 2, -h1 / 2)), SH)
for a, c, h0, h1 in WIN:
    xg = x1 - .09; k.add("bz_pane", quad(X3_(xg, h0, a), X3_(xg, h0, c), X3_(xg, h1, c), X3_(xg, h1, a)), node=SH)
    for p_, q_ in ((X3_(xg, h0, a), X3_(xg, h0, c)), (X3_(xg, h1, a), X3_(xg, h1, c)), *[(X3_(xg + .02, h0, a + (c - a) * f), X3_(xg + .02, h1, a + (c - a) * f)) for f in (.01, .27, .74, .99)]): k.add("bz_gap", beam(p_, q_, .07, .07), node=SH)
sl_ = (YR - YE) / ((z1 - z0) / 2); ov = .62; ex0, ex1 = x0 - ov, x1 + ov
for sg in (1, -1):
    ze = zm + sg * ((z1 - z0) / 2 + ov); ye = YR - sl_ * abs(ze - zm); T_1 = quad(X3_(ex0, YR + .1, zm), X3_(ex1, YR + .1, zm), X3_(ex1, ye + .1, ze), X3_(ex0, ye + .1, ze)); T_1 = T_1 if sg < 0 else T_1; k.add("bz_shedroof", T_1, node=SH); k.add("bz_louvre", T_1[:, ::-1] - EH * .16, node=SH)
    k.add("bz_trim", beam(X3_(ex0, ye + .03, ze), X3_(ex1, ye + .03, ze), .1, .13), node=SH)
    for x in (ex0, ex1): k.add("bz_louvre", beam(X3_(x, YR + .0, zm), X3_(x, ye + .0, ze), .05, .22), node=SH); k.add("bz_trim", beam(X3_(x, YR + .12, zm), X3_(x, ye + .12, ze), .09, .03), node=SH)
CX0, CX1, CZ, CY = -126.0, -112.0, -27.2, 7.1; k.add("bz_shedroof", box(X3_((CX0 + CX1) / 2, CY, (CZ + z0) / 2), (CX1 - CX0, 0, 0) * np.array(.5), (0, .06, 0), (0, 0, (z0 - CZ) / 2)), node=SH)
for x in (CX1 - .15, (CX0 + CX1) / 2, CX0 + .15):
    for z in (CZ + .15, (CZ + z0) / 2): y = at([(x, z)], True)[0]; k.add("bz_louvre", beam(X3_(x, y - .1, z), X3_(x, CY, z), .1, .1), node=SH)
print("south end done")
