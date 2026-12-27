"""The oval's own edge: fence, terraces and their benches, races, ramps, dugouts, goal net, light poles. Angles are bearings from the oval's middle
(parts.E: 0 east, 90 south), d metres behind the fence."""
from parts import *
# how far behind the fence the terraces' top step is, by bearing (satellite picture)
DT = np.array([43.5, 50, 60, 75, 90, 105, 125, 140, 150, 160, 169.5, 174, 185, 205, 211.8, 213.5, 222, 230, 240, 255, 262, 270, 280, 290, 300, 304]); DD = np.array([4.7, 6.3, 7.9, 7.4, 7.5, 7.6, 8.0, 7.5, 7.7, 8.2, 8.3, 5.2, 5.3, 5.8, 5.9, 8.2, 8.1, 8.5, 8.5, 8.4, 8.7, 8.1, 7.7, 7.1, 7.6, 7.8])
def D(t): return np.interp(t, DT, DD)
def rel(t, f): return E(t, D(t) * f)      # f: share of the way from the fence to the top step
def up(p, y): return np.array([p[0], y, p[1]])
def P3(t, d, y): return up(E(t, d), y)


TERR = [(43.5, 169.5, 9, .06, 1.10), (174.3, 195.9, 7, .06, .78), (198.1, 211.7, 7, .06, .78), (213.5, 226.0, 11, .06, 1.07), (226.0, 252.9, 11, .06, 1.10), (260.3, 272.8, 11, .06, 1.18), (275.2, 276.6, 10, .06, 1.2), (281.0, 294.6, 10, .06, 1.2), (302.2, 304.0, 10, .06, 1.2)]
def terrace(k, t0, t1, n, h0, h1, first=0, node="terraces"):
    S = np.linspace(t0, t1, max(2, int((t1 - t0) / 2.0) + 2)); h = lambda j: h0 + (h1 - h0) * j / n
    for j in range(first, n):      # tread j, then the riser at its back
        k.sweep("vp_conc", rel, S, [(j / n + (0 if j > first else (.03 if j == 0 else 0)), h(j)), ((j + 1) / n, h(j))], node); k.sweep("vp_conc_old", rel, S, [((j + 1) / n, h(j)), ((j + 1) / n, h(j + 1))], node)
        w = (.17 if j == n - 1 and t0 < 60 else .075) / float(np.mean(D(S))); k.sweep("vp_yellow", rel, S, [((j + 1) / n, h(j + 1) - .035), ((j + 1) / n, h(j + 1) + .004), ((j + 1) / n + w, h(j + 1) + .004)], "lines")
    for t, s in ((t0, 1), (t1, -1)):      # the ends, down to the ground
        for j in range(first, n): a, b = rel(t, j / n), rel(t, (j + 1) / n); k.wall("vp_conc_old", a, b, -.3, h(j), node)


def bench(k, S, t0, t1, d, y, gap=.12):
    """A free-standing slatted bench on galvanised legs from bearing t0 to t1."""
    P = np.array(arc(lambda t: E(t, d), t0, t1, 1.0)); out = lambda q: (lambda t: E(t, 1) - E(t, 0))(tk(*q)[0]); S.row("seat_vp_terrace", P, y, out, legs=None)
    A = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; L = A[-1]; n = max(1, int(round(L / 1.7))); e = (L - int(L / .5 + 1e-6) * .5) / 2
    for i in range(n + 1):      # the legs between two people's places
        s = np.clip(e + .5 * round((L * i / n - e) / .5), .06, L - .06); t = t0 + (t1 - t0) * s / L; o = out(E(t, d)); o = o / np.hypot(*o); c = up(E(t, d), y); b = np.array([o[0], 0, o[1]])
        for a in (beam(c - b * .19 + UP * .40, c + b * .22 + UP * .40, .045, .045), beam(c - b * .12, c - b * .12 + UP * .40, .045, .045, b), beam(c + b * .12, c + b * .27 + UP * .86, .045, .045, b)): k.add("vp_galv", a, node="benches")


def cage(k, t0, t1, d0, d1, y0, y1, step=1.6, top=True, wall=.0):
    """Chain mesh on a pipe frame round a race; wall: its concrete sides that high first."""
    for t in (t0, t1):
        n = max(1, int(round((d1 - d0) / step))); q = [P3(t, d0 + (d1 - d0) * i / n, y0) for i in range(n + 1)]
        if wall: k.block("vp_plinth", E(t, d0), E(t, d1), .16, y0 - .3, y0 + wall, "races")
        for p in q: k.add("vp_galv", tube(p + UP * wall, p + UP * (y1 - y0), .024, n=6), node="rails")
        k.add("vp_galv", pipe([p + UP * (y1 - y0) for p in q], .024, n=6), node="rails"); k.mesh(q, wall, y1 - y0)
    if top:
        n = max(1, int(round((d1 - d0) / step)))
        for i in range(n + 1): d = d0 + (d1 - d0) * i / n; k.add("vp_galv", tube(P3(t0, d, y1), P3(t1, d, y1), .02, n=6), node="rails")
        a, b, c, e = P3(t0, d0, y1), P3(t0, d1, y1), P3(t1, d1, y1), P3(t1, d0, y1); L, W = np.linalg.norm(b - a), np.linalg.norm(e - a); z = k.size["vp_mesh"]; k.add("vp_mesh", quad(a, b, c, e), np.array([[[0, 0], [L, 0], [L, W]], [[0, 0], [L, W], [0, W]]]) / z, "mesh")


def dugout(k, t0, t1, d0, d1, y, name=None, h=2.15, bays=7):
    """An interchange box: black steel posts, a grey sheet roof falling to the back, clear sides, the red-stripped bench inside."""
    A, B = P3(t0, d0, y), P3(t1, d0, y); o = np.cross(UP, B - A); o = o / np.linalg.norm(o) * (d1 - d0); o = o if o @ (P3(t0, d1, y) - A) > 0 else -o; C, Dd = B + o, A + o; fr = lambda s: A + (B - A) * s; bk = lambda s: Dd + (C - Dd) * s; o = (Dd - A) / np.linalg.norm(Dd - A); r = (B - A) / np.linalg.norm(B - A)
    for s in np.linspace(0, 1, bays + 1): k.add("vp_black", np.concatenate([beam(bk(s), bk(s) + UP * (h - .35), .06, .06, o), beam(fr(s) + UP * h, bk(s) + UP * (h - .35), .06, .09)]), node="dugouts")
    for s in (0, .33, .67, 1): k.add("vp_black", beam(fr(s), fr(s) + UP * h, .07, .07, o), node="dugouts")
    a, b = fr(0) - r * .15 - o * .3 + UP * (h + .09), fr(1) + r * .15 - o * .3 + UP * (h + .09); c, d = bk(1) + r * .15 + o * .15 + UP * (h - .29), bk(0) - r * .15 + o * .15 + UP * (h - .29)
    k.put("vp_dugroof", np.concatenate([quad(a, b, c, d), quad(d - UP * .06, c - UP * .06, b - UP * .06, a - UP * .06)]), node="dugouts"); k.add("vp_black", beam(a - UP * .05, b - UP * .05, .05, .12), node="dugouts")
    for p, q in ((A, Dd), (B, C)): k.put("vp_black", quad(p, q, q + UP * .55, p + UP * .55), node="dugouts"); k.put("vp_glass_clear", quad(p + UP * .55, q + UP * .55, q + UP * (h - .4), p + UP * (h - .05)), node="glass")
    k.put("vp_black", quad(Dd, C, C + UP * .75, Dd + UP * .75), node="dugouts"); k.put("vp_glass_clear", quad(Dd + UP * .75, C + UP * .75, C + UP * (h - .4), Dd + UP * (h - .4)), node="glass")
    i = -o * .5; k.add("vp_black", beam(Dd + i + UP * .45, C + i + UP * .45, .42, .05), node="dugouts"); k.put("vp_red", quad(Dd - o * .03 + UP * .72, C - o * .03 + UP * .72, C - o * .03 + UP * .98, Dd - o * .03 + UP * .98), node="dugouts")
    if name:      # the name on the roof, read from behind
        n = np.cross(b - a, d - a); n = n / np.linalg.norm(n) * np.sign(n[1]); c0 = (a + b + c + d) / 4 + n * .02; v = (a - d) / np.linalg.norm(a - d); k.sign("vp_name_" + name[:2].strip().lower(), words(name, (236, 238, 240), font="arialbd.ttf"), c0, -r, .72, up=v)


def mast(k, x, z, h=30.3):
    c = up((x, z), 0); k.add("vp_pole", tube(c - UP * .5, c + UP * h, .27, .11, n=12), node="light_poles"); k.add("vp_plinth", tube(c - UP * .5, c + UP * .25, .55, n=12), node="light_poles")
    o = np.array([18.4 - x, 0, 17.4 - z]); o = o / np.linalg.norm(o); r = np.cross(o, UP)
    for y, n in ((h - .1, 3), (h - 1.0, 2)):
        k.add("vp_pole", beam(c + UP * y - r * 1.6, c + UP * y + r * 1.6, .09, .09), node="light_poles")
        for i in range(n):
            q = c + UP * (y + .1) + r * (i - (n - 1) / 2) * 1.25 + o * .18; f = o * .82 - UP * .57; u = np.cross(np.cross(f, UP), f); u = u / np.linalg.norm(u)
            k.add("vp_steeldark", box(q, r * .27, u * .24, f * .12), node="light_poles"); a, b = r * .24, u * .21; k.add("vp_lamp", quad(q + f * .125 - a - b, q + f * .125 + a - b, q + f * .125 + a + b, q + f * .125 - a + b), node="lamps")


def build(k, S):
    k.P("vp_dugroof", (72, 76, 82), .55); k.P("vp_lamp", (236, 238, 240), .4)
    T = np.arange(0, 360.01, 1.5)
    # ------------ the fence, all the way round: a concrete kerb, galvanised posts and rails, chain mesh
    kerb = lambda t: .10 + .22 * np.clip(min(t - 172, 306 - t) / 2, 0, 1)
    for a, b in zip(T[:-1], T[1:]):
        h, q = kerb(a), kerb(b); P = [E(a, -.09), E(b, -.09), E(b, .09), E(a, .09)]; f = lambda i, y: up(P[i], y)
        k.put("vp_conc_old", np.concatenate([quad(f(1, -.3), f(0, -.3), f(0, h), f(1, q)), quad(f(3, -.3), f(2, -.3), f(2, q), f(3, h)), quad(f(0, h), f(3, h), f(2, q), f(1, q))]), node="fence")
        k.mesh([P3(a, 0, 0), P3(b, 0, 0)], (h + q) / 2 + .03, 1.08, node="fence")
    k.add("vp_galv", pipe([P3(t, 0, 1.1) for t in T[:-1]], .026, n=6, closed=True), node="fence"); k.add("vp_galv", pipe([P3(t, 0, kerb(t) + .04) for t in T[:-1]], .016, n=6, closed=True), node="fence")
    L = np.r_[0, np.cumsum([np.linalg.norm(E(b, 0) - E(a, 0)) for a, b in zip(T[:-1], T[1:])])]
    for s in np.arange(0, L[-1] - 1, L[-1] / round(L[-1] / 3.0)): t = np.interp(s, L, T); k.add("vp_galv", tube(P3(t, 0, 0), P3(t, 0, 1.13), .032, n=6), node="fence")
    # ------------ terraces
    for t0, t1, n, h0, h1 in TERR: terrace(k, t0, t1, n, h0, h1)
    for t0, t1, d, h1 in ((252.9, 260.3, 4.4, 1.12), (276.6, 281.0, 4.0, 1.2), (294.6, 302.2, 4.0, 1.2)):      # behind the dugouts the steps start higher
        n = 10; terrace(k, t0, t1, n, .06, h1, int(round(d / D((t0 + t1) / 2) * n))); k.floor("vp_path", Polygon([*arc(lambda t: E(t, .1), t0, t1, 1.0), *arc(lambda t: E(t, d), t1, t0, 1.0)]), .05, "terraces")
    # ------------ slatted benches on the front steps
    for d, L in ((1.25, [(67.2, 69.5), (70.3, 74), (75, 78.7), (79.7, 83.8), (84.9, 88.5), (89.5, 92.7), (93.7, 98.3), (99.2, 103.6), (104.5, 109), (110, 112.3), (113.6, 114.6), (115.4, 120.1), (121, 125.2), (126, 130.1), (131, 135.2), (136, 140), (140.8, 144.9), (145.7, 149.6), (150.2, 154), (155, 157.3), (161.2, 163.6), (164.4, 168.9)]),
                 (2.1, [(84.9, 88.5), (89.5, 92.7), (93.7, 98.3), (99.2, 103.6), (104.5, 109), (110, 112.3), (113.6, 114.6), (115.4, 120.1), (121, 125.2), (126, 130.1), (131, 135.2), (136, 140), (140.8, 144.9), (145.7, 149.6), (150.2, 154), (155, 157.3), (161.2, 163.6), (164.4, 168.9)])):
        for a, b in L: j = int(d / (D((a + b) / 2) / 9)); bench(k, S, a, b, D((a + b) / 2) * (j + .42) / 9, .06 + 1.04 * j / 9)
    for j in (1, 2):
        for a, b in ((175, 179.3), (180, 184.3), (185, 189.2), (189.9, 193.9), (194.5, 195.7), (198.3, 199.2), (199.9, 203.7), (204.4, 208.9), (209.7, 211.5)): bench(k, S, a, b, D((a + b) / 2) * (j + .42) / 7, .06 + .72 * j / 7)
        for a, b in ((214, 216.3), (217, 221.6), (222.4, 225.9), (228.4, 232.6), (239.8, 244.7), (245, 249.7)): bench(k, S, a, b, D((a + b) / 2) * (j + .42) / 11, .06 + 1.01 * j / 11)
        for a, b in ((260.9, 265.9), (266.4, 271.3)): bench(k, S, a, b, D((a + b) / 2) * (j + .42) / 11, .06 + 1.12 * j / 11)
        for a, b in ((284.6, 288.5), (289, 292.8)): bench(k, S, a, b, D((a + b) / 2) * (j + .42) / 10, .06 + 1.14 * j / 10)
    # ------------ the walkway along the front of the Sherrin Stand, up one more yellow step
    W = np.linspace(172.4, 212.4, 24); at = lambda t, f: (rel(t, 1.0) if f == 0 else S0(t, f))
    def S0(t, f):      # f metres short of the stand's plinth, out along the bearing
        c, s = np.cos(np.radians(t)), np.sin(np.radians(t)); o = np.array(EC) - SC; b = o @ (c, s); r = -b + np.sqrt(b * b - o @ o + (80.3 - f) ** 2); return np.array(EC) + r * np.array([c, s])
    for s0, s1 in ((174.3, 195.9), (195.9, 198.1), (198.1, 212.4)):
        W = np.linspace(s0, s1, max(2, int((s1 - s0) / 1.5)))
        if s0 != 195.9: k.sweep("vp_walk", lambda t, f: rel(t, 1.0) + (S0(t, 0) - rel(t, 1.0)) * f, W, [(0, .782), (.27, .782)], "walkway"); k.sweep("vp_walk", lambda t, f: rel(t, 1.0) + (S0(t, 0) - rel(t, 1.0)) * f, W, [(.27, .782), (.27, .90)], "walkway"); k.sweep("vp_yellow", lambda t, f: rel(t, 1.0) + (S0(t, 0) - rel(t, 1.0)) * f, W, [(.268, .87), (.268, .904), (.295, .904)], "lines")
        k.sweep("vp_walk", lambda t, f: rel(t, 1.0) + (S0(t, 0) - rel(t, 1.0)) * f, W, [(.27, .90), (1.0, .90)], "walkway")
    # ------------ the players' race beside the Sherrin Stand and the caged race through the terrace
    k.floor("vp_asphalt", Polygon([E(169.6, .1), E(171, .1), E(172.4, .1), E(174.3, .1), E(174.3, 10), E(172.4, 10), E(171, 10), E(169.6, 10)]), .03, "races")
    for t, y0, y1 in ((169.6, .3, 1.18), (172.45, .35, 1.25), (174.35, .35, 1.2)):      # walls falling to the gates, a barred rail along them
        k.block("vp_oldwall", E(t, .25), E(t, 5.2), .2, -.3, y0, "races", y1b=y1); k.block("vp_oldwall", E(t, 5.2), E(t, 10.2), .2, -.3, y1, "races")
        if t < 174: k.rail([P3(t, .3, y0), P3(t, 5.2, y1), P3(t, 8.0, y1)], .95, gap=1.6, bars=.13)
    k.floor("vp_path", Polygon([E(169.5, 8.0), E(172.5, 8.0), E(174.4, 6.6), E(174.4, 11), E(172.4, 11.4), E(169.5, 11.4)]), 1.14, "races"); k.wall("vp_oldwall", E(169.6, 8.0), E(172.45, 8.0), .86, 1.15, "races"); k.wall("vp_dark", E(169.6, 8.4), E(172.45, 8.4), 0, 1.0, "races"); k.wall("vp_dark", E(172.45, 7), E(174.35, 7), 0, 1.0, "races")
    k.rail([P3(t, 8.05, 1.14) for t in (169.6, 171, 172.45)], 1.0, gap=1.6, bars=.13); cage(k, 172.5, 174.3, .4, 6.6, .03, 2.05)
    for a, b in ((169.7, 171.0), (171.05, 172.35), (172.6, 174.2)): k.rail([P3(a, .12, .05), P3(b, .12, .05)], 1.05, gap=2, mids=(.5,)); k.mesh([P3(a, .12, .05), P3(b, .12, .05)], .1, 1.0)
    k.floor("vp_asphalt", Polygon([E(195.9, .1), E(198.1, .1), E(198.1, 6.6), E(195.9, 6.6)]), .04, "races"); cage(k, 195.95, 198.05, .3, 6.5, 0, 1.85, wall=.95); k.wall("vp_dark", E(195.95, 6.5), E(198.05, 6.5), 0, .9, "races")
    # the way up between the Sherrin and Bob Rose stands, a chain-mesh fence each side
    k.floor("vp_asphalt", Polygon([E(211.75, .1), E(213.5, .1), E(213.5, 8.4), E(213.4, 14), E(212.4, 14), E(212.3, 8.4)]), lambda x, z: np.array([np.clip(.03 + .13 * (tk(a, b)[1] - .1), .03, 1.07) for a, b in zip(np.atleast_1d(x), np.atleast_1d(z))]), "races")
    for t in (211.75, 213.5): q = [P3(t, d, np.clip(.13 * d, 0, 1.0)) for d in (.2, 2.9, 5.6, 8.2)]; k.rail(q, 1.1, gap=2.7); k.mesh(q, .06, 1.08)
    # ------------ dugouts
    a, b = P3(226.05, .15, 0), P3(227.95, .15, 0); o = up(E(227, 1) - E(227, 0), 0); o /= np.linalg.norm(o); r = (b - a) / np.linalg.norm(b - a); c = (a + b) / 2 + o * .75; w = np.linalg.norm(b - a) / 2
    k.add("vp_black", np.concatenate([box(c + UP * .74 - r * w, r * .03, UP * .74, o * .75), box(c + UP * .74 + r * w, r * .03, UP * .74, o * .75), box(c + o * .75 + UP * .74, r * w, UP * .74, o * .03), box(c + UP * 1.5, r * (w + .1), UP * .05, o * .95), box(c - o * .7 + UP * .72, r * w, UP * .38, o * .02)]), node="dugouts")
    dugout(k, 253.6, 259.75, 1.4, 3.85, .06, "Victoria Park", bays=7); dugout(k, 277.05, 280.35, 1.4, 3.75, .06, "CITY OF YARRA", bays=5); dugout(k, 295.35, 301.45, 1.3, 3.75, .06, bays=7)
    # ------------ the caged ramp before the Ryder Stand, white inside
    k.floor("vp_conc", Polygon([E(272.8, .1), E(275.2, .1), E(275.2, 6.6), E(272.8, 6.6)]), lambda x, z: np.array([.03 + .17 * max(0, tk(a, b)[1] - .1) for a, b in zip(np.atleast_1d(x), np.atleast_1d(z))]), "races"); k.floor("vp_conc", Polygon([E(272.8, 6.6), E(275.2, 6.6), E(275.2, 8.2), E(272.8, 8.2)]), 1.18, "races")
    for t in (272.8, 275.2): k.block("vp_white", E(t, .2), E(t, 6.6), .16, -.3, 1.22, "races"); q = [P3(t, d, 1.22) for d in (.3, 2.4, 4.5, 6.5)]; k.rail(q, 1.05, gap=2.1); k.mesh(q, .04, 1.03)
    k.rail([P3(t, 6.55, 1.2) for t in (272.8, 275.2)], 1.05, gap=1.8); k.mesh([P3(t, 6.55, 1.2) for t in (272.8, 275.2)], .04, 1.03)
    # ------------ the rail along the terraces' east end (the way in beside it is level: outside.py)
    q = [P3(304.05, d, np.clip(.16 * d, 0, 1.2)) for d in np.linspace(.3, 9, 5)]; k.rail(q, 1.05, gap=2.2, bars=.13)
    # ------------ east side: low walls behind the fence, the ramp down to the gate
    for a, b, d in ((306.6, 330.5, .55), (.8, 13.0, .55), (355.0, 359.6, .9)):
        q = arc(lambda t: E(t, d), a, b, 2.0)
        for u, v in zip(q[:-1], q[1:]): k.block("vp_plinth", u, v, .22, -.2, .42, "races")
    q = [E(t, d) for t, d in ((21.3, .8), (21.5, 3.1), (27.5, 3.2), (34.6, 5.0), (34.7, 2.9), (27.6, 1.4), (22.8, 1.1), (21.3, .8))]; k.floor("vp_path", Polygon(q), .10, "races")
    for u, v, h in ((0, 1, .75), (1, 2, .75), (2, 3, .6), (4, 5, .75), (5, 6, .75)): k.block("vp_plinth", q[u], q[v], .2, -.2, h, "races")
    k.rail([up(q[i], .75) for i in (1, 2, 3)], .95, gap=1.8)
    # ------------ rails on the terraces, the notice posts
    for t0, t1 in ((229.6, 236.4), (240.5, 250.0)): k.rail([P3(t, D(t) + .55, 1.09) for t in np.linspace(t0, t1, 5)], 1.0, gap=2.0)
    for t, d in ((215.7, 7.6), (236.3, 9.4), (247.7, 7.1), (152.0, 8.6), (72.3, 6.9), (201.2, 6.6), (120.5, 9.2)):
        p = P3(t, d, .9 if 198 < t < 212 else 1.05); o = up(E(t, 1) - E(t, 0), 0); o /= np.linalg.norm(o); k.add("vp_black", box(p + UP * .95, o * .28, UP * .97, np.cross(o, UP) * .07), node="notices")      # they face along the terrace (photos 35, 54)
    # ------------ the net behind the west goals
    for N in ([(-66.8, 25.2, 9.5), (-67.5, 9.9, 9.5), (-64.4, -5.5, 9.4)], [(105.18, 12.6, 9.2), (105.29, 24.9, 9.2), (103.2, 38.8, 9.2)]):
        for x, z, h in N: c = up((x, z), 0); k.add("vp_pole", tube(c - UP * .3, c + UP * h, .10, .08, n=8), node="net"); k.add("vp_black", tube(c, c + UP * 2.0, .17, n=8), node="net")
        for (x0, z0, h0), (x1, z1, h1) in zip(N[:-1], N[1:]):
            L = np.hypot(x1 - x0, z1 - z0); s = np.linspace(0, 1, 11); top = [np.array([x0 + (x1 - x0) * q, h0 + (h1 - h0) * q - .9 * 4 * q * (1 - q) * .6 - .1, z0 + (z1 - z0) * q]) for q in s]; k.add("vp_black", pipe(top, .012, n=4), node="net"); z = k.size["vp_net"]
            for a, b, u, v in zip(top[:-1], top[1:], s[:-1] * L, s[1:] * L): p, q = a * [1, 0, 1] + UP * .1, b * [1, 0, 1] + UP * .1; k.add("vp_net", quad(p, q, b, a), np.array([[[u, 0], [v, 0], [v, b[1]]], [[u, 0], [v, b[1]], [u, a[1]]]]) / z, "net_mesh")
    for x, z in ((-26.5, -50), (71, -40), (-63.5, 49), (86, 67)): mast(k, x, z)
    # ------------ the phone mast at the Sherrin Stand's north corner (photo 86, the satellite picture)
    c = up((-80.3, -48.5), -.8); k.add("vp_galv", tube(c, c + UP * 18.4, .19, .15, n=10), node="phone_mast"); k.add("vp_white", box(c + np.array([.3, 1.1, 1.6]), (.45, 0, 0), UP * .9, (0, 0, .35)), node="phone_mast")
    for y0, y1, rr, n in ((16.1, 18.05, .95, 6), (14.1, 15.95, 1.4, 9)):
        for i in range(n):
            t = 2 * np.pi * i / n + .3; o = np.array([np.cos(t), 0, np.sin(t)]); w = np.array([-o[2], 0, o[0]]); m = up((-80.3, -48.5), (y0 + y1) / 2) + o * rr; k.add("vp_weather" if i % 3 == 1 else "vp_white", box(m, w * .15, UP * (y1 - y0) / 2, o * .07), node="phone_mast"); k.add("vp_galv", beam(m - o * .1, m * [0, 1, 0] + up((-80.3, -48.5), 0) * [1, 0, 1], .05, .05), node="phone_mast")
