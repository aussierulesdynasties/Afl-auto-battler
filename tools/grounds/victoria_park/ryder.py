"""The Ryder Stand: twelve rows of black benches under a long roof on posts, the white boarded back wall with its band of windows, the glazed west end,
the striped boards at both ends, the front walkway and its wide platform, the ramp and five stairs. s is the bay (parts.R: a post at every whole number),
d metres back from the roof's front edge. Heights are the west end's; the whole stand climbs a little to the east (lift)."""
from parts import *
from scipy.spatial import cKDTree
V = lambda s, d, y: (lambda p: np.array([p[0], y, p[1]]))(R(s, d))
W0, W1, WB = -.1, 15.12, 14.4                                                   # the west glass, the east boards, the back wall
def rf(s, d): return 7.42 + .068 * d                                            # the roof's sheets
AISLE = [1.1, 1.92, 4.2, 6.03, 8.88, 11.28, 13.94]; HALF = .10
ROW = lambda j: 3.95 + .70 * j
FL = 2.5; STEPUP = lambda j: 2.62 + .194 * j; TOP = 4.95
BOX = [(3.07, 4.04, 4.55, 7.9), (6.29, 7.13, 11.1, 14.3), (11.46, 12.37, 11.1, 14.3)]
STAIR = [(.99, 1.21), (3.46, 3.79), (8.71, 8.96), (11.18, 11.48), (13.0, 13.3)]
_g = [(s, d) for s in np.linspace(-.6, 15.6, 325) for d in np.arange(-4, 19.1, 1.)]; _tree = cKDTree([R(*q) for q in _g]); _gs = np.array(_g)
def lift(x, y, z):
    """How far the stand has climbed at a point: nothing at the west end or on the path, .35 m at the front and .6 m at the back of the east end."""
    q = _gs[_tree.query(np.stack([x, z], -1))[1]]; s, d = np.clip(q[..., 0], 0, 15), np.clip(q[..., 1], 0, 16); return s / 15 * (.35 + .25 * d / 14.4) * np.clip((y - 1.3) / 1.2, 0, 1)
def bays(a, b): return [a] + [i for i in range(int(np.floor(a)) + 1, int(np.ceil(b))) if a < i < b] + [b]
def line(k, m, a, b, d, y, w, h, node=None, up=UP): 
    q = bays(a, b); [k.add(m, beam(V(p, d, y(p) if callable(y) else y), V(t, d, y(t) if callable(y) else y), w, h, UP if up is None else up), node=node or k.node) for p, t in zip(q[:-1], q[1:])]
def out3(s): e = R(s, 15) - R(s, 1); return np.array([e[0], 0, e[1]]) / np.hypot(*e)
def along(s): e = R(min(s + .02, 15), 5) - R(max(s - .02, 0), 5); return np.array([e[0], 0, e[1]]) / np.hypot(*e)
def crate(k, m, s0, s1, d0, d1, y0, y1, top=None, node=None):
    P = [R(s0, d0), R(s1, d0), R(s1, d1), R(s0, d1)]; [k.wall(m, p, q, y0, y1, node) for p, q in zip(P, P[1:] + P[:1])]; k.put(top or m, quad(*[(p[0], y1, p[1]) for p in P]), node=node)


def flight(k, a, b, w, n, node="stairs"):
    """Open yellow treads between black stringers from a (x, y, z) up to b, mesh sides with rails."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) * [1, 0, 1]; L = np.linalg.norm(d); d /= L; r = np.cross(d, UP)
    for i in range(n): c = a + (b - a) * (i + .5) / n; c[1] = a[1] + (b[1] - a[1]) * (i + 1) / n; k.add("vp_yellow", box(c - UP * .02, r * w / 2, UP * .02, d * .14), node=node)
    for s in (-1, 1):
        o = r * s * w / 2; k.add("vp_black", beam(a + o, b + o, .06, .24), node=node); k.rail([a + o, b + o], 1.05, gap=1.6, mids=(.72,), node=node); k.mesh([a + o, b + o], .05, .95)
def landing(k, P, y, foot, open_=(), node="stairs"):
    P = [np.asarray(p, float) for p in P]; k.floor("vp_yellow", Polygon(P), y, node); n = len(P)
    for i in range(n):
        p, q = P[i], P[(i + 1) % n]; k.add("vp_black", beam((p[0], y - .1, p[1]), (q[0], y - .1, q[1]), .07, .2), node=node); k.add("vp_black", tube((p[0], foot, p[1]), (p[0], y, p[1]), .07, n=8), node=node)
        if i not in open_: e = [np.array([p[0], y, p[1]]), np.array([q[0], y, q[1]])]; k.rail(e, 1.05, gap=1.6, mids=(.72,), node=node); k.mesh(e, .05, .95)


def build(k, Z):
    before = {q: len(v) for q, v in k.new.items()}; seats = {q: len(v) for q, v in Z.s.items()}; front(k, Z); ends(k)
    for q, parts in k.new.items():
        for part in parts[before.get(q, 0):]: v = part[0]; v[..., 1] += lift(v[..., 0], v[..., 1], v[..., 2])
    for q, rows in Z.s.items():
        for r in rows[seats.get(q, 0):]: r[7] += float(lift(np.float64(r[3]), np.float64(r[7]), np.float64(r[11])))
    sheds(k); path(k)


def front(k, Z):
    k.node = "ryder"; N = [W0, *range(1, 15), W1]; at = lambda s, d: R(s, d)
    k.P("vp_dkboard", tex=boards((44, 47, 52), 256, 8, 81), size=1.4, rough=.75); k.P("vp_dkbeam", (58, 54, 48), .85); k.P("vp_dkfloor", tex=grain((78, 82, 90), .04, [(6, 1), (50, .7)], 256, 83), size=3.0, rough=.8); k.P("vp_dkconc", tex=grain((126, 122, 115), .09, [(7, .8), (40, .8)], 256, 85), size=2.4, rough=.95); k.P("vp_dugroof2", (150, 156, 160), .6); k.P("vp_oldpipe", (128, 70, 66), .8)
    # ------------ floors: the front walkway and its wide part, twelve steps with white edges, the back walkway
    k.sweep("vp_dkconc", at, N, [(2.55, FL), (ROW(0), FL), (ROW(0), STEPUP(0))]); k.sweep("vp_dkfloor", at, [3.79, *range(4, 9), 8.71], [(.4, FL + .004), (2.6, FL + .004)])
    for j in range(12): k.sweep("vp_dkconc", at, N, [(ROW(j), STEPUP(j)), (ROW(j + 1), STEPUP(j)), (ROW(j + 1), STEPUP(j + 1) if j < 11 else TOP)], "terraces")
    for j in range(13): d = ROW(j); y = STEPUP(j) if j < 12 else TOP; k.sweep("vp_white", at, N, [(d - .006, y - .05), (d - .006, y + .004), (d + .045, y + .004)], "lines")
    k.sweep("vp_dkconc", at, N, [(ROW(12), TOP), (WB, TOP)]); aisles = [(W0 + .02, .3), *[(a - HALF, a + HALF) for a in AISLE], (14.86, W1 - .02)]
    for a, b in aisles:      # yellow edges up each aisle
        for j in range(13): y = STEPUP(j) if j < 12 else TOP; k.sweep("vp_yellow", at, [a, b], [(ROW(j) - .012, y - .05), (ROW(j) - .012, y + .008), (ROW(j) + .07, y + .008)], "lines")
    # ------------ the benches: five narrow slats, black end boards, numbered backs
    ss = np.linspace(0, 15, 601); mid = np.array([R(s, 8) for s in ss]); nn = np.array([R(s, 9) - R(s, 7) for s in ss]); nn /= np.hypot(*nn.T)[:, None]
    back = lambda q: nn[np.argmin(((mid + nn * ((np.asarray(q) - mid) * nn).sum(1)[:, None] - q) ** 2).sum(1))]
    e = [x for a in aisles for x in a][1:-1]
    for j in range(12):
        d, y = ROW(j) + .36, STEPUP(j)
        for a, b in zip(e[::2], e[1::2]):
            run = [(a + .02, b - .02)]
            for s0, s1, d0, d1 in BOX: run = [r for u, v in run for r in (((u, min(v, s0 - .03)), (max(u, s1 + .03), v)) if d0 - .3 < d < d1 + .3 else ((u, v),)) if r[1] - r[0] > .12]
            for u, v in run:
                q = bays(u, v); P = np.array([R(s, d) for s in q]); Z.row("seat_vp_black", P, y, back); B_ = np.array([R(s, d + .235) for s in q]); board(k, B_, y + .70, y + .86, back, "vp_num_black", "vp_black", start=.5 * ((j * 3 + int(u)) % 8))
                L = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; n = max(1, int(round(L[-1] / 2.0)))
                for i in range(n + 1): t = np.interp(L[-1] * np.clip(i / n, .004, .996), L, q); f, g = V(t, d - .22, y), V(t, d + .2, y); k.put("vp_black", quad(f, g, g + UP * .43, f + UP * .43), node="benches")
    for s in (.6, 1.5, 2.4, 2.9, 4.45, 4.8, 5.15, 5.6, 6.5, 7.0, 7.6, 8.2, 9.4, 10.0, 10.7, 11.8, 12.4, 13.6, 14.4):      # pairs of blue tip-ups along the front
        for t in (-.27, .27): c = V(s, 3.55, FL) + along(s) * t; o = out3(s); r = along(s); k.add("vp_blueseat", np.concatenate([box(c + UP * .62 + o * .1, r * .22, UP * .22 + o * .04, o * .03), box(c + UP * .55 - o * .02, r * .2, UP * .2, o * .03)]), node="bluetips"); k.add("vp_steeldark", beam(c, c + UP * .45, .05, .05), node="bluetips")
    # ------------ the front: black boards under a pipe rail, a pale strip, brick and low windows below, the wide platform standing further out
    def parapet(a, b, d, n=None):
        q = bays(a, b); L = (b - a) * 5.82; n = n or max(1, int(round(L / 1.6)))
        for p, t in zip(q[:-1], q[1:]): k.wall("vp_dkboard", R(p, d - .04), R(t, d - .04), FL - .04, 3.36); k.wall("vp_dkboard", R(p, d + .04), R(t, d + .04), FL - .04, 3.36); k.wall("vp_plinth", R(p, d - .05), R(t, d - .05), 1.78, FL)
        line(k, "vp_black", a, b, d, 3.37, .12, .05); k.add("vp_galv", pipe([V(s, d, 3.53) for s in q], .034, n=8), node="rails")
        for i in range(n + 1): s = a + (b - a) * np.clip(i / n, .003, .997); k.add("vp_black", box(V(s, d - .07, 2.78), along(s) * .05, UP * .80, out3(s) * .06))
    for a, b in ((W0, .99), (1.21, 3.46), (8.96, 11.18), (11.48, 13.0), (13.3, W1)): parapet(a, b, 2.55)
    parapet(3.79, 5.5, .4); parapet(8.24, 8.71, .4, 1)
    for s in (3.79, 8.71): p, q = R(s, .4), R(s, 2.55); k.wall("vp_dkboard", p, q, FL - .05, 3.36); k.wall("vp_plinth", p, q, 1.2, FL); k.add("vp_galv", tube(V(s, .4, 3.53), V(s, 2.55, 3.53), .034, n=8), node="rails"); [k.add("vp_black", beam(V(s, d, 1.9), V(s, d, 3.56), .11, .11), node="rails") for d in (.4, 2.55)]
    for a, b in ((3.79, 5.5), (5.5, 8.71)): q = bays(a, b); [k.wall("vp_timber_grey", R(p, .42), R(t, .42), 1.1, FL) for p, t in zip(q[:-1], q[1:])]
    glz = [(.17, .28), (.62, .82), (2.23, 2.36), (2.42, 2.58), (2.76, 2.98), (3.08, 3.38), (9.2, 9.42), (9.55, 9.8), (10.56, 10.8), (10.86, 11.1), (11.56, 11.78), (11.84, 12.06), (13.5, 13.75), (14.1, 14.35)]
    for i in range(15):
        lo, hi = (W0 if i == 0 else i), (W1 if i == 14 else i + 1); a, b = R(lo, 2.62), R(hi, 2.62); L = np.hypot(*(b - a)); f = lambda s: (s - lo) / (hi - lo) * L
        openwall(k, "vp_brick", a, b, [(0, .2), (L, .2), (L, 1.8), (0, 1.8)], [(f(u), f(v), 1.34, 1.72, "vp_glass", 2) for u, v in glz if lo <= u < v <= hi], -out3(i)[[0, 2]])
    for a, b in ((.1, .9), (2.3, 3.4), (10.46, 11.1), (11.55, 12.3)): k.add("vp_oldpipe", pipe([V(a, 2.36, 1.3), V(a + .02, 2.36, 1.68), V(b, 2.36, 1.62)], .08, n=8), node="plant")      # the old water pipes along the foot of the wall
    for i, (a, b) in enumerate(STAIR):      # yellow steps from the path up to the walkway
        d1 = 2.5; n = 7; rise = (FL - 1.2) / n
        for t in range(n): d = d1 - .29 * (n - t); crate(k, "vp_plinth", a, b, d, d1, 1.1 if t == 0 else 1.2 + rise * t, 1.2 + rise * (t + 1) - .012, "vp_yellow", "steps")
        for s in (a, b): k.rail([V(s, d1 - .29 * n - .1, 1.2), V(s, d1 + .05, FL)], .75, gap=2.0, mids=(), m="vp_galv")
    # the small brick entrance beside the exit sign (photos 62 and 85): a low wall with a pipe guard on it, black boards closing its east end
    k.block("vp_brick", R(9.5, 1.36), R(10.46, 1.36), .24, .9, 2.26); k.block("vp_brick", R(10.44, 1.25), R(10.44, 2.55), .22, .9, 2.16, top="vp_dkconc"); k.wall("vp_dkboard", R(10.46, 1.70), R(10.46, 2.52), 2.16, 3.2); k.wall("vp_dkboard", R(10.45, 1.70), R(10.45, 2.52), 2.16, 3.2)
    k.put("vp_dkfloor", quad(*[V(s, d, 1.95) for s, d in ((10.30, 1.48), (10.44, 1.48), (10.44, 2.55), (10.30, 2.55))])); k.put("vp_dark", quad(*[V(s, d, 1.0) for s, d in ((9.5, 1.48), (10.30, 1.48), (10.30, 2.55), (9.5, 2.55))])); k.wall("vp_dark", R(9.5, 1.36), R(9.5, 2.55), .9, 2.26)
    hoop = lambda s: pipe([V(s, 1.38, 2.26), V(s, 1.38, 3.18), V(s, 1.67, 3.18), V(s, 1.67, 2.0)], .034, n=6)
    for s in (10.44, 10.14): k.add("vp_black", hoop(s), node="rails"); k.add("vp_black", tube(V(s, 1.38, 2.72), V(s, 1.67, 2.72), .03, n=6), node="rails")
    k.add("vp_black", tube(V(10.14, 1.38, 3.18), V(10.44, 1.38, 3.18), .034, n=6), node="rails")
    # the two entrances under the walkway
    for s0, s1, d0, h0, h1, m in ((1.23, 1.72, .8, 2.62, 3.1, "vp_plinth"), (1.72, 2.12, .8, 2.62, 3.1, "vp_dkboard"), (12.41, 12.54, .6, 2.5, 2.5, "vp_plinth"), (12.92, 13.0, .6, 2.5, 2.5, "vp_plinth")):
        for p, q, a, b in ((R(s0, d0), R(s1, d0), h0, h0), (R(s0, d0), R(s0, 2.5), h0, h1), (R(s1, d0), R(s1, 2.5), h0, h1)): k.wall(m, p, q, .9, a, y1b=b)
    k.put("vp_plinth", quad(V(1.2, .68, 2.66), V(2.15, .68, 2.66), V(2.15, 2.5, 3.16), V(1.2, 2.5, 3.16))); k.add("vp_plinth", box(V(12.72, 1.5, 2.56), along(12.7) * 2.1, UP * .06, out3(12.7) * 1.05)); k.put("vp_dark", quad(V(12.54, 1.6, .9), V(12.92, 1.6, .9), V(12.92, 1.6, 2.5), V(12.54, 1.6, 2.5))); k.add("vp_steeldark", box(V(12.70, 1.5, 1.7), along(12.7) * .05, UP * .8, out3(12.7) * .05))
    c = V(1.48, .76, 1.75); k.add("vp_steeldark", tube(c, c - out3(1.5) * .02, .30, n=20))
    for s in (3.86, 8.45): k.add("vp_red", box(V(s, .2, 2.92), along(s) * .44, UP * .5, out3(s) * .15))
    c = np.array([32.13, 2.08, -52.0]); k.add("vp_galv", tube((31.96, .2, -52.04), (31.96, 2.34, -52.04), .025, n=6), node="plant"); k.sign("vp_w_exit2", words("EXIT", (28, 62, 140), (238, 240, 240), px=80, pad=.6), c - out3(10.2) * .02, along(10.2), .52, w=.64)
    # the ramp: down from the platform to the east, round the landing, back to the path
    a0, a1, y1 = 6.15, 7.83, 1.92; I = [(5.5, FL), (a0, FL), *[(s, FL + (y1 - FL) * (s - a0) / (a1 - a0)) for s in (7.0, a1)], (8.24, y1)]; O = [(8.24, y1), (a1, y1), *[(s, 1.22 + (y1 - 1.22) * (s - 5.64) / (a1 - 5.64)) for s in (7.0, 6.0, 5.64)]]
    for Q, d0, d1 in ((I, -.98, .4), (O, -2.42, -1.02)):
        for (a, ya), (b, yb) in zip(Q[:-1], Q[1:]): k.put("vp_dkfloor", quad(V(a, d0, ya), V(b, d0, yb), V(b, d1, yb), V(a, d1, ya))); k.wall("vp_timber_grey", R(a, d0), R(b, d0), .95, ya + .03, None, y1b=yb + .03)
    k.put("vp_dkfloor", quad(V(a1, -1.1, y1), V(8.24, -1.1, y1), V(8.24, -.9, y1), V(a1, -.9, y1))); k.wall("vp_timber_grey", R(8.24, -2.42), R(8.24, .4), .95, y1 + .03); k.wall("vp_timber_grey", R(5.5, -.98), R(5.5, .4), .95, FL + .03)
    k.rail([V(5.5, .35, FL), *[V(s, -.95, y) for s, y in I[:-1]]], 1.05, gap=1.7, bars=.13); k.rail([V(8.22, .35, y1), *[V(s, -2.38, y) for s, y in O]], 1.05, gap=1.7, bars=.13); k.rail([V(s, .36, y) for s, y in I[1:]], 1.05, gap=1.7, bars=.13)
    # ------------ posts with their braces, rafters, purlins, the roof
    for s in range(1, 16):
        s = min(s, 15.02); t = rf(s, 5.5) - .3; f = V(s, 5.5, STEPUP(2)); k.add("vp_black", tube(f, V(s, 5.5, t), .085, n=8), node="columns"); r, o = along(s), out3(s)
        for v in (r, -r, o, -o): k.add("vp_black", beam(V(s, 5.5, t - .95), V(s, 5.5, t) + v * .85, .07, .07, np.cross(v, UP)), node="columns")
    k.add("vp_black", box(V(W0, 3.4, 5.0), out3(0) * .11, UP * 2.6, along(0) * .11), node="columns")
    for s in np.arange(0, 15.01, .5): a, b = V(s, .15, rf(s, .15) - .17), V(s, 16.3, rf(s, 16.3) - .17); k.add("vp_dkbeam", beam(a, b, .10, .26), node="roofframe")
    for d in np.arange(.7, 16.2, 1.06): line(k, "vp_dkbeam", -.33, 15.33, d, lambda s: rf(s, d) - .07, .05, .10, "roofframe", None)
    e = [-.36, 2.4, 2.65, 4.05, 4.3, 5.5, 8.65, 9.2, 9.5, 9.75, 9.95, 11.8, 12.0, 15.36]; paint = ["vp_beige", "vp_bluesheet"] * 7
    for (a, b), m in zip(zip(e[:-1], e[1:]), paint):
        q = bays(a, b)
        for p, t in zip(q[:-1], q[1:]):
            T = lambda w: np.array([[[p * 5.82, 0], [t * 5.82, 0], [t * 5.82, w]], [[p * 5.82, 0], [t * 5.82, w], [p * 5.82, w]]]) / 1.52
            k.put(m, quad(V(p, .1, rf(p, .1) + .02), V(t, .1, rf(t, .1) + .02), V(t, 16.6, rf(t, 16.6) + .02), V(p, 16.6, rf(p, 16.6) + .02)), uv=T(16.5), node="roof"); k.put("vp_lining", quad(V(p, .15, rf(p, .15) - .02), V(t, .15, rf(t, .15) - .02), V(t, 16.55, rf(t, 16.5) - .02), V(p, 16.55, rf(p, 16.5) - .02)), uv=T(16.4), node="roof")
    for s in (2.78, 5.5, 8.65, 11.45): k.add("vp_white", beam(V(s, .2, rf(s, .2) + .05), V(s, 16.4, rf(s, 16.4) + .05), .22, .05), node="roof")
    line(k, "vp_white", -.36, 15.36, .06, lambda s: rf(s, 0) + .02, .05, .07, "roof"); line(k, "vp_black", -.36, 15.36, .08, lambda s: rf(s, 0) - .08, .05, .13, "roof"); line(k, "vp_black", -.36, 15.36, 16.62, lambda s: rf(s, 16.6) - .06, .14, .16, "roof")
    for s in (-.36, 15.36): k.add("vp_black", beam(V(s, .05, rf(s, 0) - .07), V(s, 16.65, rf(s, 16.6) - .07), .06, .26), node="roof")
    P = [V(s, d, rf(s, d) + .75) for s, d in ((8.15, 1.6), (9.05, 1.6), (9.05, 5.0), (8.15, 5.0))]; k.put("vp_white", quad(*P), node="plant"); k.rail([*P, P[0]], 1.0, gap=1.7, node="plant"); [k.add("vp_galv", tube(p - UP * .8, p, .04, n=6), node="plant") for p in P]
    for s, d in ((6.7, 14.8), (3.1, 14.2), (12.1, 14.2)): c = V(s, d, rf(s, d)); k.add("vp_plinth", box(c + UP * .35, along(s) * .8, UP * .35, out3(s) * .5), node="plant")
    for s in (2.93, 5.86, 8.8, 11.9):      # the lamps under the front edge
        c = V(s, .5, rf(s, .5) - .7); f = -out3(s) * .85 - UP * .5; k.add("vp_steeldark", tube(c - f * .1, c + f * .28, .08, .22, n=10), node="plant"); k.add("vp_black", beam(c, c + UP * .6, .04, .04), node="plant")
    # ------------ the back wall: brick below, white boards, a band of windows you see through, a post and a brace every half bay
    pan = [W0, .5, *np.arange(1, 15.01, .5)[:-1], W1]
    for i, (a, b) in enumerate(zip(pan[:-1], pan[1:])):
        p, q = R(a, WB), R(b, WB); L = np.hypot(*(q - p)); H = [(.20, L - .20, 6.72, 7.72, "vp_glass_clear", 1)] if i else [((.27 - a) * 5.9, (.42 - a) * 5.9, TOP + .02, 7.1, None)]
        openwall(k, "vp_cream", p, q, [(0, 4.7), (L, 4.7), (L, rf(b, WB) - .03), (0, rf(a, WB) - .03)], H, -out3(a)[[0, 2]], depth=.06, frame="vp_black", fw=.07)
        k.wall("vp_brick", R(a, WB + .04), R(b, WB + .04), -1.6, 5.0)
        if i % 2 == 0: k.add("vp_render", box(V(a, WB + .1, 1.7), along(a) * .16, UP * 3.3, out3(a) * .08))
        if i: k.add("vp_black", np.concatenate([box(V(a, WB - .08, (TOP + rf(a, WB)) / 2), along(a) * .06, UP * (rf(a, WB) - TOP) / 2, out3(a) * .06), beam(V(a, WB - .15, 6.15), V(a, WB - 1.5, rf(a, WB - 1.5) - .3), .08, .08, along(a))]), node="columns"); k.add("vp_black", beam(V(a, WB + .1, 7.75), V(a, WB + 1.6, rf(a, 16) - .12), .07, .07, along(a)), node="columns")
        if i % 2 and i > 1: [k.add("vp_dark", box(V(a + (b - a) * f, WB + .07, 4.1), along(a) * .26, UP * .38, out3(a) * .02)) for f in (.3, .7)]
    for a, b in ((.33, 1.09), (1.3, 2.8), (2.8, 6.09), (7.18, 8.83), (9.05, 11.26), (12.39, 13.86), (14.1, 14.86)):      # timber rail along the back walkway
        q = bays(a, b); line(k, "vp_black", a, b, 12.45, 5.86, .07, .15, "rails"); line(k, "vp_black", a, b, 12.45, 5.04, .06, .1, "rails"); n = max(1, int(round((b - a) * 5.82 / 1.65)))
        for i in range(n + 1): s = a + (b - a) * i / n; k.add("vp_black", box(V(s, 12.45, 5.42), along(s) * .045, UP * .44, out3(s) * .06), node="rails")
    # ------------ the three boxes among the seats
    for i, (s0, s1, d0, d1) in enumerate(BOX):
        y0, y1 = STEPUP(max(0, int((d0 - ROW(0)) / .7))) - .1, 6.2 if i == 0 else 7.9; w0, w1 = (4.5, 5.55) if i == 0 else (6.0, 7.1); p, q = R(s0, d0), R(s1, d0); L = np.hypot(*(q - p)); g = .08
        W4 = [(g + (L - 2 * g) * j / 4 + .05, g + (L - 2 * g) * (j + 1) / 4 - .05, w0, w1, "vp_glass") for j in range(4)]; openwall(k, "vp_dkboard", p, q, [(0, y0), (L, y0), (L, y1), (0, y1)], W4, -out3(s0)[[0, 2]], frame="vp_black" if i == 0 else "vp_render")
        for s, v in ((s0, -1), (s1, 1)): a, b = R(s, d0), R(s, d1); D_ = np.hypot(*(b - a)); openwall(k, "vp_dkboard", a, b, [(0, y0), (D_, y0), (D_, y1), (0, y1)], [(.3, 1.1, w0 + .05, w1, "vp_glass")], (along(s) * v)[[0, 2]], frame="vp_render")
        k.wall("vp_dkboard", R(s0, d1), R(s1, d1), y0, y1); k.put("vp_steeldark", quad(V(s0, d0, y1), V(s1, d0, y1), V(s1, d1, y1), V(s0, d1, y1)))
        if i == 0:
            c = (V(s0, d0, 5.88) + V(s1, d0, 5.88)) / 2 - out3(s0) * .05; k.sign("vp_w_blue", stars(), c, V(s1, d0, 0) - V(s0, d0, 0), .62, w=L + .1); k.add("vp_red", box(c - UP * 1.28, (V(s1, d0, 0) - V(s0, d0, 0)) * .48, UP * .08, out3(s0) * .01))


def ends(k):
    k.node = "ryder"; W, Ea = -along(0), along(15); D0 = 2.55; D_ = WB - D0
    # ------------ the west end: glass over stripes over render over brick
    w2 = W[[0, 2]]; a, b = R(W0, D0), R(W0, WB); s = lambda d: d - D0; F = lambda d, y, o=0: V(W0, d, y) + W * o; gb = lambda d: 3.35 + (4.98 - 3.35) * (d - 3.4) / (WB - 3.4)
    openwall(k, "vp_brick", a, b, [(0, -1.6), (D_, -1.6), (D_, 4.35), (s(9), 2.0), (0, 1.8)], [(s(8.3), s(9.2), -1.2, 1.0, "vp_steeldark"), (s(11.6), s(12.4), -.7, 1.1, "vp_dark", 5)], w2, frame="vp_white")
    openwall(k, "vp_render", a + w2 * .02, b + w2 * .02, [(0, 1.8), (s(9), 2.0), (D_, 4.35), (D_, 4.95), (s(3.4), 2.9), (0, 2.5)], [], w2); k.add("vp_render", box(F(2.8, .3, .03), out3(0) * .28, UP * 1.5, W * .04))
    k.put("vp_dkboard", quad(F(D0, 2.46), F(3.4, 2.46), F(3.4, 3.36), F(D0, 3.36))); k.add("vp_galv", tube(F(D0, 3.53), F(3.4, 3.53), .034, n=8), node="rails")
    n = 13; w = (WB - 3.3) / n
    for i in range(n): d0, d1 = 3.3 + w * i, 3.3 + w * (i + 1); k.put("vp_stripe_w" if i % 2 else "vp_stripe_b", quad(F(d0, gb(d0) - 1.0, .06), F(d1, gb(d0) - 1.0, .06), F(d1, gb(d1), .06), F(d0, gb(d0), .06))); k.add("vp_black", beam(F(d1, gb(d0) - 1.0, .08), F(d1, gb(d1), .08), .04, .05, out3(0)))
    k.put("vp_glass_clear", quad(F(3.4, gb(3.4)), F(WB, gb(WB)), F(WB, rf(0, WB) - .25), F(3.4, rf(0, 3.4) - .25)), node="glass"); k.add("vp_black", beam(F(3.4, gb(3.4), .06), F(WB, gb(WB), .06), .12, .1))
    for i in range(14): d = 3.4 + (WB - 3.4) * i / 13; k.add("vp_black", beam(F(d, gb(d)), F(d, rf(0, d) - .22), .05, .07, W), node="frames")
    for i in range(1, 6): f = i / 5; k.add("vp_black", beam(F(3.4, gb(3.4) * (1 - f) + (rf(0, 3.4) - .25) * f), F(WB, gb(WB) * (1 - f) + (rf(0, WB) - .25) * f), .05, .06, UP), node="frames")
    k.add("vp_orange", pipe([F(WB + .1, -1.2, .2), F(WB + .1, 1.75, .2), F(3.0, 1.72, .2), F(2.45, 1.8, .1)], .09, n=8)); k.add("vp_black", np.concatenate([pipe([F(13.6, 1.5, .15), F(4.2, 1.35, .15), F(4.2, -1, .15)], .055, n=6), pipe([F(3.45, rf(0, 3.4) - .4, .16), F(3.45, 2.7, .16), F(7.2, 2.2, .2), F(7.2, -1.2, .2)], .085, n=8)]))
    r = V(0, 5, 0) - V(0, 10, 0); k.sign("vp_w_wood", words("WOODSMEN'S ENTRANCE", (236, 232, 222), font="arialbd.ttf"), F(11.2, 2.45, .03), r, .36, w=2.4); k.sign("vp_w_gents", words("< GENTS", (236, 236, 232), (28, 30, 34), px=80, pad=.5), F(13.5, 2.35, .05), r, .42, w=1.2)
    # ------------ the east end: striped boards under a rail, open above
    e2 = Ea[[0, 2]]; a, b = R(W1, D0), R(W1, WB); F = lambda d, y, o=0: V(W1, d, y) + Ea * o; tp = lambda d: 3.4 + np.clip((d - 3.6) / 9.4, 0, 1) * 2.45
    openwall(k, "vp_brick", a, b, [(0, -1.6), (D_, -1.6), (D_, 4.35), (s(8.6), 2.0), (0, 1.8)], [(s(4.0), s(4.7), -1.0, 1.1, "vp_dark"), (s(5.6), s(7.0), -1.0, 1.3, "vp_dark", 2), (s(9.4), s(10.8), .1, 1.6, "vp_glass", 4, 4)], e2, frame="vp_steeldark")
    openwall(k, "vp_render", a + e2 * .02, b + e2 * .02, [(0, 1.8), (s(8.6), 2.0), (D_, 4.35), (D_, 5.0), (s(3.6), 2.5), (0, 2.5)], [], e2); [k.add("vp_render", box(F(d, .3, .03), out3(15) * .3, UP * 1.6, Ea * .05)) for d in (2.85, 7.6)]
    n = 12
    for i in range(n): d0, d1 = D0 + .05 + (D_ - .1) * i / n, D0 + .05 + (D_ - .1) * (i + 1) / n; lo = tp(d0) - 1.0; k.put("vp_stripe_w" if i % 2 else "vp_stripe_b", quad(F(d0, lo, .06), F(d1, lo, .06), F(d1, tp(d1) - .05, .06), F(d0, tp(d0) - .05, .06))); k.put("vp_dkboard", quad(F(d0, tp(d0) - .9, -.03), F(d1, tp(d1) - .9, -.03), F(d1, tp(d1) - .05, -.03), F(d0, tp(d0) - .05, -.03))); (k.add("vp_black", box(F(d1, tp(d1) - .45, .02), out3(15) * .05, UP * .62, Ea * .09)) if i % 2 else None)
    k.add("vp_galv", pipe([F(d, tp(d) + .14) for d in (D0, 3.6, 13.0, WB)], .032, n=8), node="rails"); k.add("vp_black", tube(F(5.5, -1, .2), F(5.5, rf(15, 5.5) - .3, .2), .09, n=8))
    k.add("vp_orange", pipe([F(2.6, -.6, .22), F(2.6, 1.62, .22), F(8.8, 1.75, .22), F(8.8, -.8, .22)], .09, n=8)); k.add("vp_plinth", box(F(6.4, 1.5, .75), out3(15) * 1.4, UP * .07, Ea * .75))
    k.sign("vp_w_exit3", words("EXIT >", (24, 104, 62), (236, 240, 236), px=80, pad=.5), F(9.1, 1.75, .05), V(15, 10, 0) - V(15, 5, 0), .42, w=.8); k.sign("vp_w_emerg", words("EMERGENCY EXITS", (236, 240, 236), (24, 104, 62), px=60, pad=.9), F(9.1, 1.23, .05), V(15, 10, 0) - V(15, 5, 0), .5, w=.8)
    # ------------ the open stairs at both back corners
    g = -1.05; A = V(.3, WB + .1, TOP); o = out3(.3); r = along(.3); L1 = [A - r * .75, A + r * .75, A + r * .75 + o * 1.5, A - r * .9 + o * 1.5]; landing(k, [p[[0, 2]] for p in L1], TOP, g, (0, 2)); m = np.array([-32.4, 1.9, -82.6]); flight(k, m + [.15, 0, .7], A + o * 1.55 - r * .1, 1.25, 17)
    landing(k, [(-33.2, -83.9), (-30.3, -83.9), (-30.2, -82.0), (-33.0, -82.0)], 1.9, g, (2,)); flight(k, (-29.7, g + .05, -77.3), (-30.7, 1.9, -82.0), 1.2, 15)
    A = V(W1, WB - 1.0, TOP) + Ea * .1; o = Ea; r = out3(15); L1 = [A - r * .9, A + r * .9, A + r * .9 + o * 1.7, A - r * .9 + o * 1.7]; landing(k, [p[[0, 2]] for p in L1], TOP, g, (0, 3)); q = A - r * 4.7 + o * .85; q[1] = 2.4; flight(k, q, A - r * .95 + o * .85, 1.2, 14)
    P = q[[0, 2]]; r2, o2 = r[[0, 2]], o[[0, 2]]; landing(k, [P - o2 * .7, P + o2 * 2.0, P + o2 * 2.0 - r2 * 1.4, P - o2 * .7 - r2 * 1.4], 2.4, g, (0,)); f = q + o * 1.35; h = f + r * 4.2; h[1] = g + .05; flight(k, h, f, 1.2, 17)


def sheds(k):
    # ------------ the sheds between the stand and Abbott Street
    for P, h, m, t in (([(-26.7, -84.9), (-10.7, -82.8), (-11.3, -80.7), (-27.3, -77.6)], 2.0, "vp_brick", "vp_beige"), ([(49.5, -75.2), (56.4, -74.9), (56.0, -71.4), (49.3, -73.6)], 1.6, "vp_brick", "vp_beige"), ([(56.6, -74.6), (68.5, -73.0), (68.2, -69.8), (56.3, -71.3)], 1.5, "vp_steeldark", "vp_dugroof2")):
        for p, q in zip(P, P[1:] + P[:1]): k.wall(m, p, q, -1.6, h, "sheds")
        k.floor(t, Polygon(P).buffer(.15, join_style=2), h + .02, "sheds")


def path(k):
    """The asphalt between the terraces' top step and the stand, level with that step, and the way down beside the stand's west end."""
    from field import D
    from bobrose import BF
    H = [(226, 1.10), (252.9, 1.10), (253, 1.12), (260.2, 1.12), (260.4, 1.18), (272.8, 1.18), (275.2, 1.2), (304, 1.2)]; k.node = "paths"; C0 = np.array(BF[-1]); C1 = np.array((-36.0, -68.0)); W = R(W0, 2.62); g = np.array([-28.9, -57.75]); far = R(W0, 10.5); f1 = C0 + (C1 - C0) * .66
    y = lambda x, z: np.array([float(np.interp(t, *zip(*H)) + (1.2 - np.interp(t, *zip(*H))) * np.clip((d - D(t)) / 3, 0, 1)) - .004 for t, d in (tk(a, b) for a, b in zip(np.atleast_1d(x), np.atleast_1d(z)))])
    inner = arc(lambda t: E(t, D(t)), 252.4, 303.9, 1.0); front_ = [R(s, 2.66) for s in np.arange(15.12, 0, -.5)]; first = [B(33.8, -9.5), g, W]
    k.floor("vp_asphalt", Polygon([*inner, (58.2, -50.2), (57.6, -52.4), *front_, *first[::-1]]).buffer(0), y, "paths")
    # the way down: from the gap at the white wall's end along the low white wall, then north between the two stands
    P = lambda u, v: (1 - v) * ((1 - u) * C0 + u * W) + v * ((1 - u) * f1 + u * far); Y = lambda u, v: (1 - v) * (1.08 - 1.33 * u) + v * -.36; n = 6
    for i in range(n):
        for j in range(n): q = [(i / n, j / n), ((i + 1) / n, j / n), ((i + 1) / n, (j + 1) / n), (i / n, (j + 1) / n)]; k.put("vp_asphalt", quad(*[(P(*e)[0], Y(*e), P(*e)[1]) for e in q]), node="paths")
    k.block("vp_white", g, W, .2, -.4, 1.95, "whitewall"); w = (W - g) / np.hypot(*(W - g)); o = np.array([w[1], -w[0]]); o = o if o @ (far - W) > 0 else -o
    a, b = g + o * .2, W + o * .2 - w * .3; k.add("vp_galv", tube((a[0], 1.86, a[1]), (b[0], .72, b[1]), .026, n=6), node="rails"); k.add("vp_yellow", np.concatenate([tube((p[0], h, p[1]), (p[0] + e * w[0] * .22, h - e * .06, p[1] + e * w[1] * .22), .03, n=6) for p, h, e in ((a, 1.86, -1), (b, .72, 1))]), node="rails")
