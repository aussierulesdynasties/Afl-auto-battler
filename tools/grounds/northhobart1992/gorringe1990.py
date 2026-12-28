# gorringe1990.py: run by polish.py (after west1992.py). The Gorringe Stand on the heights, bays and stairs of the 2023 practice photo, whose camera is solved on the goal posts to 1.6 px: ground 1.6 m
# above the field, pillars every 5.5 m to 5.2 m, eave 10.6, clock gable 13.6; four stairs out in front, open sides over a raked wall. gor.py holds the old build; its frame is GL / GW in polish.py.
n0 = sum(COUNT.values()); K8 = "nh_gor"; CY = np.array((206, 188, 138.)); BR8 = np.array((150, 78, 66.)); MR = np.array((92, 40, 40.)); PALE = np.array((188, 184, 170.)); CON = np.array((150, 143, 128.)); STL = (112, 114, 112)
TV8, BV8 = v3((-.6672, -.7448), 0), v3((-.7448, .6672), 0); G8 = lambda x, y, z: v3(GW(x, y), z); PX = [20.5 + (i - 3.5) * 5.5 for i in range(8)]; loc = lambda c: np.c_[GL(c[:, [0, 2]]), c[:, 1]]
hm = lambda z: np.interp(z, [0, 2.55, 7.59, 8.5, 9.2, 13.0], [0, 3.74, 8.08, 10.42, 10.77, 15.14]); TZ = lambda r: 4.05 + .31 * r
# what goes: the ground floor, the old posts, windows, rails and boards, the end walls' upper parts before y 7.6
ends = lambda q: (np.abs(q[:, 0] - .6) < .03) | (np.abs(q[:, 0] - 40.4) < .03); inn = lambda q: ~ends(q)
def out8(node, mat, fn=None): n = k.drop(node, mat, None if fn is None else (lambda c: fn(loc(c)))); print("gorringe out", node, mat, n)
out8("gor_walls", "brick", lambda q: (q[:, 1] < 2.21) & inn(q)); out8("gor_walls", "concrete", lambda q: (q[:, 2] < 2.41) | ((q[:, 2] < 2.80) & (q[:, 1] < 1.32) & (q[:, 0] < 1.81))); out8("gor_walls", "render_cream", lambda q: (q[:, 1] < 1.32) & (q[:, 2] < 3.3) & inn(q)); out8("gor_walls", "post_maroon")
out8("gor_walls", "render_cream", lambda q: ends(q) & (q[:, 1] < 7.6) & (q[:, 2] > 2.41))
for n in ("gor_rail", "gor_windows", "gor_posts", "gor_barge"): out8(n, "")
def lift(V):
    q = GL(V[:, [0, 2]]); W = V.copy(); W[:, 1] = np.where((np.abs(V[:, 1] - 2.4) < .02) & ((np.abs(q[:, 0] - .6) < .05) | (np.abs(q[:, 0] - 40.4) < .05)), 4.2, hm(V[:, 1])); return W
for n in ("gor_walls", "gor_end", "gor_roof", "gor_ceiling", "gor_fascia"): k.bend(n, "", lift)
k.move("gor_end", "concrete", None, "render_cream")          # the gable ends are cream right across
for key, L in k.new.items():
    if key[0] == K8: L[:] = [(lift(V.reshape(-1, 3)).reshape(-1, 3, 3), N_, U, C) for V, N_, U, C in L]
_tm = np.concatenate([p.V[p.keep] for p in k.find("gor_walls", "concrete")]); _tr = loc(_tm.mean(1)); print("top tier", _tr[:, 2].max().round(2), "wants", round(TZ(13), 2))
def moved(node, fn): k.bend(node, "", lambda V: (lambda q: np.c_[GW(*fn(q)[:, :2].T)[:, 0], fn(q)[:, 2], GW(*fn(q)[:, :2].T)[:, 1]])(np.c_[GL(V[:, [0, 2]]), V[:, 1]]))
moved("gor_sign", lambda q: np.c_[q[:, 0] - .51, q[:, 1] - .10, np.interp(q[:, 2], [2.3, 2.61], [4.10, 4.44])]); moved("gor_clock", lambda q: np.c_[20.68 + (q[:, 0] - 20.68) * .93, q[:, 1], 12.35 + (q[:, 2] - 10.8) * .93]); moved("gor_name", lambda q: np.c_[q[:, 0], q[:, 1], q[:, 2] + 11.56 - 9.89])
recolour("pediment", np.array([.94, .92, .83]))
_cl = np.concatenate([p.V[p.keep] for p in k.find("gor_ceiling", "")]); _ct = shapely.STRtree(shapely.polygons(_cl[:, :, [0, 2]]))
def under(x, y):
    """the ceiling's height over a place of the stand"""
    P = GW(x, y); h = []
    for i in _ct.query(Point(P), predicate="intersects"):
        a, b, c = _cl[i]; m = np.array([b[[0, 2]] - a[[0, 2]], c[[0, 2]] - a[[0, 2]]]).T
        if abs(np.linalg.det(m)) > 1e-6: u, v = np.linalg.solve(m, P - a[[0, 2]]); h.append(a[1] + u * (b[1] - a[1]) + v * (c[1] - a[1]))
    return min(h) if h else 10.7
# drawing in the stand's frame
def fc(mat, P, col, su, sv=UP): pane(mat, [G8(*p) for p in P], col, su, sv, o=G8(0, 0, 0), node=K8)
def blk(x0, x1, y0, y1, z0, z1, mat, col, sides="flrt", top=None, ct=None):
    if "f" in sides: fc(mat, [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], col, TV8)
    if "b" in sides: fc(mat, [(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)], col, TV8)
    if "l" in sides: fc(mat, [(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], col, BV8)
    if "r" in sides: fc(mat, [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], col, BV8)
    if "t" in sides: fc(top or mat, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], col if ct is None else ct, TV8, BV8)
    if "u" in sides: fc(mat, [(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)], np.asarray(col) * .8, TV8, BV8)
def side(poly, y0, y1, mat, col, cap=None, capm="nh_plain"):
    """a wall along the front, its outline (x, z) seen from the field (left to right along the foot, back along the top), y0 to y1 deep"""
    P = [tuple(map(float, p)) for p in poly]; T9 = shapely.get_coordinates(shapely.get_exterior_ring(shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(P))))).reshape(-1, 4, 2)[:, :3]
    for y in (y0, y1):
        for t in T9: fc(mat, [(a, y, b) for a, b in t], col, TV8)
    for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
        if abs(b - P[0][1]) < 1e-6 and abs(d - P[0][1]) < 1e-6: continue
        up_ = abs(c - a) > .02; fc(capm if up_ and cap is not None else mat, [(a, y0, b), (c, y0, d), (c, y1, d), (a, y1, b)], cap if up_ and cap is not None else col, TV8 if up_ else BV8, BV8 if up_ else UP)
def rodl(P, r=.026, n=6, col=STL): [put("nh_plain", tube(G8(*a), G8(*b), r, r, n), col, node=K8) for a, b in zip(P[:-1], P[1:])]
# ---- the front wall: brick to the first tier, the cream band and its rail over it, open where the stairs come up
B9, G9_ = PX[1], PX[6]; ST = [(B9, -1), (B9, 1), (G9_, -1), (G9_, 1)]; GAPS = sorted(tuple(sorted((p + s * 3.6, p + s * 4.88))) for p, s in ST); F0 = 1.2; nf = np.array([.7448, -.6672])
WIN = [(m - .6 - .975, m - .6 + .975, 2.4, 3.5, "win") for m in (15.0, 26.0)]
wall(GW(.6, 1.0), GW(40.4, 1.0), nf, F0, 4.05, "nh_brick", BR8, WIN, frame=(120, 62, 58), node=K8)
for a, b, *_ in WIN: blk(.6 + a - .2, .6 + b + .2, .965, 1.0, 3.5, 3.76, "nh_brick", BR8 * .72, "flrtu"); blk(.6 + a - .1, .6 + b + .1, .93, 1.0, 2.31, 2.4, "nh_brick", BR8 * .72, "flrtu")
fc("nh_hard", [(.6, 1.0, 4.05), (40.4, 1.0, 4.05), (40.4, 1.32, 4.05), (.6, 1.32, 4.05)], CON, TV8, BV8)
x = .6
for a, b in GAPS + [(40.4, 40.4)]:
    blk(x, a, 1.0, 1.28, 4.05, 4.55, "nh_plain", CY, "fblrt"); L9 = a - x; m = max(1, int(round(L9 / 2.0)))
    for i in range(m + 1): q = x + .06 + (L9 - .12) * i / m; rodl([(q, 1.14, 4.5), (q, 1.14, 5.02)], .022)
    rodl([(x + .06, 1.14, 5.02), (a - .06, 1.14, 5.02)], .026); x = b
# the cream foot of the wall, between the pillars
for a, b in ((PX[2] + .67, 15.0 - 1.1), (15.0 - 1.1, PX[3] - .67), (PX[4] + .67, PX[5] - .67), ): blk(a, b, .92, 1.0, F0, 2.15, "nh_plain", CY * .94, "flrt")
# ---- the pillars and the posts on them
for p in PX:
    s0 = max(p - .67, .45); s1 = min(p + .67, 40.55); blk(s0, s1, .55, 1.0, F0, 3.45, "nh_plain", CY, "flr"); u0, u1 = max(p - .49, .5), min(p + .49, 40.5)
    fc("nh_plain", [(s0, .55, 3.45), (s1, .55, 3.45), (u1, .70, 3.72), (u0, .70, 3.72)], CY * 1.03, TV8); fc("nh_plain", [(s0, 1.0, 3.45), (s0, .55, 3.45), (u0, .70, 3.72), (u0, 1.0, 3.72)], CY * .96, BV8); fc("nh_plain", [(s1, .55, 3.45), (s1, 1.0, 3.45), (u1, 1.0, 3.72), (u1, .70, 3.72)], CY * .96, BV8)
    blk(u0, u1, .70, 1.30, 3.72, 5.05, "nh_plain", CY, "fblr"); blk(max(p - .60, .42), min(p + .60, 40.58), .60, 1.40, 5.05, 5.20, "nh_plain", CY * 1.03, "fblrtu"); blk(p - .30, p + .30, .62, .70, 4.80, 5.05, "nh_plain", CY * .97, "flru")
    h9 = under(p, 1.0) + .02; put("nh_plain", box(G8(p, 1.0, (5.2 + h9) / 2), TV8 * .11, UP * (h9 - 5.2) / 2, BV8 * .11), MR, node=K8)
    for s in (-1, 1): put("nh_plain", beam(G8(p, 1.0, h9 - .75), G8(p + s * .62, 1.0, h9 - .13), .09, .09), MR, node=K8)
# ---- the way in under the clock: door, ledge, the frieze with the club's sign, a rail before it
wall(GW(18.24, .8), GW(22.76, .8), nf, F0, 4.80, "nh_plain", CY, [(20.5 - .75 - 18.24, 20.5 + .75 - 18.24, F0, 3.62, "roller")], door=(98, 38, 42), node=K8); fc("nh_plain", [(18.24, .8, 4.80), (22.76, .8, 4.80), (22.76, 1.0, 4.80), (18.24, 1.0, 4.80)], CY, TV8, BV8)
blk(18.3, 22.7, .36, .8, 3.82, 4.68, "nh_plain", CY * 1.03, "flru"); blk(18.1, 22.9, .20, .8, 3.72, 3.82, "nh_plain", CY * .97, "flrtu"); blk(18.2, 22.8, .24, 1.0, 4.68, 4.80, "nh_plain", CY * 1.03, "flrtu")
for m in (18.75, 22.25): blk(m - .15, m + .15, .42, .8, 3.35, 3.72, "nh_plain", CY * .96, "flru")
gy8 = lambda x, y: float(Hz("gnd", *GW(np.array([x]), np.array([y])).T)[0])
for i in range(5): q = 17.6 + 1.1 * i; g = gy8(q, -.9); rodl([(q, -.9, g - .05), (q, -.9, g + 1.0)], .024)
for h in (.5, 1.0): rodl([(17.6, -.9, gy8(17.6, -.9) + h), (22.0, -.9, gy8(22, -.9) + h)], .024)
# ---- four stairs: from the landings at the second and seventh pillar out to both sides, behind a brick wall with a cream top
for P in (B9, G9_):
    g = gy8(P, -1.5); zz = np.linspace(g, 2.35, 5); blk(P - 1.5, P + 1.5, -.40, 1.0, F0, 2.35, "nh_hard", CON, "ft")
    for i in range(3): blk(P - 1.5, P + 1.5, -1.3 + .3 * i, -1.0 + .3 * i, F0, zz[i + 1], "nh_hard", CON * (.97 + .03 * (i % 2)), "ft")
    for s in (-1, 1):
        a, b = sorted((P + s * 1.5, P + s * 1.8))
        for q in (a, b): fc("nh_plain", [(q, -1.7, F0), (q, -.2, F0), (q, -.2, 3.0), (q, -.5, 3.0), (q, -1.7, 2.45)], CY * .97, BV8)
        fc("nh_plain", [(a, -1.7, F0), (b, -1.7, F0), (b, -1.7, 2.45), (a, -1.7, 2.45)], CY, TV8); fc("nh_plain", [(a, -1.7, 2.45), (b, -1.7, 2.45), (b, -.5, 3.0), (a, -.5, 3.0)], CY * 1.03, TV8, BV8); fc("nh_plain", [(a, -.5, 3.0), (b, -.5, 3.0), (b, -.2, 3.0), (a, -.2, 3.0)], CY * 1.03, TV8, BV8)
for P, s in ST:
    X = lambda u: P + s * u; far = PX[PX.index(P) + s]
    O8 = [(X(1.4), F0), (far, F0), (far, 4.29), (X(3.5), 4.29), (X(1.85), 3.0), (X(1.4), 3.0)]; O8 = O8 if s > 0 else [O8[1], O8[0], *O8[:1:-1]]; side(O8, -.5, -.2, "nh_brick", BR8, CY)
    B8 = [(X(1.4), 2.98), (X(1.85), 2.98), (X(3.5), 4.27), (far, 4.27), (far, 4.45), (X(3.44), 4.45), (X(1.79), 3.16), (X(1.4), 3.16)]; side(B8 if s > 0 else B8[::-1], -.55, -.15, "nh_plain", CY, CY * 1.03)      # its cream top
    e0, e1 = sorted((far, far - s * .3)); blk(e0, e1, -.2, .56, F0, 4.29, "nh_brick", BR8, "lr"); blk(e0 - .04, e1 + .04, -.2, .60, 4.27, 4.45, "nh_plain", CY, "lrtu")
    for i in range(9): z = 2.35 + (4.05 - 2.35) * (i + 1) / 9; u0, u1 = (1.5 + 2.1 * i / 8, 1.5 + 2.1 * (i + 1) / 8) if i < 8 else (3.6, abs(far - P)); a, b = sorted((X(u0), X(u1))); fc("nh_hard", [(a, -.2, z), (b, -.2, z), (b, 1.0, z), (a, 1.0, z)], CON, TV8, BV8); fc("nh_hard", [(X(u0), -.2, z - .19), (X(u0), 1.0, z - .19), (X(u0), 1.0, z), (X(u0), -.2, z)], CON * .84, BV8)
    q = far - s * .35; rodl([(X(3.5), -.35, 4.45), (X(3.5), -.35, 5.02), (q, -.35, 5.02), (q, -.35, 4.45)]); rodl([(X(3.5), -.35, 4.74), (q, -.35, 4.74)], .02); rodl([((X(3.5) + q) / 2, -.35, 4.45), ((X(3.5) + q) / 2, -.35, 5.02)], .022); rodl([(q, -.35, 5.02), (q, .52, 5.02)]); rodl([(q, .52, 5.02), (q, .52, 4.45)])
    rodl([(X(1.5), -.35, 3.16), (X(1.5), -.35, 3.30), (X(3.5), -.35, 5.02)]); [rodl([(X(u), -.35, float(np.interp(u, [1.85, 3.5], [3.16, 4.45]))), (X(u), -.35, float(np.interp(u, [1.5, 3.5], [3.30, 5.02])))], .022) for u in (2.2, 2.9)]
# ---- the sides: a raked wall under the open air, then the full wall from 7.6 m back; grey render at Ryde Street, pale grey-green at Argyle Street
for x_, sg, col, F8 in ((.6, -1, np.array((160, 156, 144.)), ((1.0, 5.2), (2.55, 5.95), (4.6, 6.8), (7.6, 7.4))), (40.4, 1, np.array((170, 176, 160.)), ((1.0, 5.2), (7.6, 7.4)))):
    xo, xi = x_ + sg * .02, x_ - sg * .26; P = [(1.0, 4.1), (7.6, 4.1), *F8[::-1]]
    for xx_ in (xo, xi): fc("nh_plain", [(xx_, y, z) for y, z in P], col, BV8)
    for (a, b), (c, d) in zip(F8[:-1], F8[1:]): blk_ = [(xo + sg * .04, a, b), (xi - sg * .04, a, b), (xi - sg * .04, c, d), (xo + sg * .04, c, d)]; fc("nh_plain", [(p, q, r + .10) for p, q, r in blk_], CY, TV8, BV8); [fc("nh_plain", [(e, a, b - .02), (e, c, d - .02), (e, c, d + .10), (e, a, b + .10)], CY * .96, BV8) for e in (xo + sg * .04, xi - sg * .04)]
    h = under(x_, 7.6); a, b = sorted((xo, xi)); blk(a, b, 7.45, 7.75, 4.1, h, "nh_plain", CY * .95, "fblr"); fc("nh_plain", [(xo, 1.0, 1.0), (xi, 1.0, 1.0), (xi, 1.0, 5.2), (xo, 1.0, 5.2)], col, TV8)
    if sg > 0: fc("nh_plain", [(xo, .98, 1.0), (xo, 7.6, 1.0), (xo, 7.6, 4.2), (xo, .98, 4.2)], col * .97, BV8)
# ---- half steps in the aisles, the seats set out again between them
AIS = [(.6, 1.8), (11.15, 12.15), (15.5, 16.4), (19.55, 20.45), (23.5, 24.5), (27.5, 28.5), (39.3, 40.4)]; CLR = [(.6, 3.4), (10.3, 12.15), (27.5, 30.7), (37.6, 40.4)]
for a, b in AIS[1:]:
    for r in range(13): y = 1.3 + .8 * (r + 1); blk(a, min(b, 40.38), y - .38, y, TZ(r) - .02, TZ(r) + .155, "nh_hard", CON * 1.02, "flrt")
SE = []
for r in range(14):
    x = 2.9 if r >= 8 else .6; sg = []
    for a, b in sorted(CLR + AIS[1:] if r == 0 else AIS):
        if a > x: sg.append((x, a))
        x = max(x, b)
    if x < 40.4: sg.append((x, 40.4))
    for a, b in sg: n = int((b - a + 1e-6) / .5); f_ = (b - a - n * .5) / 2; SE += [(a + f_ + .5 * i + .25, 1.3 + .8 * r, TZ(r)) for i in range(n)]
ND = sorted(i for i, n in enumerate(k.j["nodes"]) if n.get("name", "").startswith("gor_seat_")); W9_ = [tuple(k.j["nodes"][i]["translation"]) for i in ND]; T0 = k.j["nodes"][ND[0]]; _s0 = loc(np.array([W9_[0]]))[0]; print("a seat stood at", _s0.round(2), "seats before", len(ND), "now", len(SE))
for i, (x, y, z) in enumerate(SE):
    t = [float(v) for v in G8(x, y, z)]
    if i < len(ND): k.j["nodes"][ND[i]]["translation"] = t
    else: k.j["nodes"].append(dict(T0, name="gor_seat_%04d" % i, translation=t)); k.j["scenes"][k.j.get("scene", 0)]["nodes"].append(len(k.j["nodes"]) - 1)
for i in ND[len(SE):]: k.j["nodes"][i].pop("mesh", None)
# ---- the boards along the gables, cream-yellow, with their finials
for i, (xg, yp, ap, ba, hw) in enumerate([(9.49, 1.1, 11.0, 9.7, 2.6), (20.68, 1.4, 11.8, 9.72, 4.4), (31.52, 1.1, 11.0, 9.7, 2.6)]):
    for s in (-1, 1): put("nh_plain", beam(G8(xg + s * (hw + .12), yp - .08, hm(ba) - .20), G8(xg, yp - .08, hm(ap) - .10), .16, .26), CY * 1.06, node=K8)
    if i != 1: put("nh_plain", beam(G8(xg, yp - .08, hm(ap) - .35), G8(xg, yp - .08, hm(ap) + .55), .11), CY * 1.06, node=K8)
print("gorringe", sum(COUNT.values()) - n0, "triangles")
