"""The East Gate and the hotel wrapped round it, built again from the photos of 2026 (eastgate_a, eastgate_b, camera solved) and 2020, plan places from
the satellite. Called by polish.py. Metres: x east, y up, z south; along a front line s runs from south to north, d out from the wall."""
import numpy as np
import shapely
from shapely import Polygon
from shapes import *  # noqa: F401,F403

DARK, EDGE, BRONZE, SEAM, COPPER, REVEAL = (50, 54, 62), (64, 68, 78), (86, 56, 48), (102, 67, 54), (164, 102, 68), (206, 150, 114)
PANE, NIGHT, TEALG, STONE = (176, 196, 206), (26, 30, 32), (92, 158, 166), ((203, 190, 164), (196, 182, 155), (208, 196, 171), (199, 186, 160))
LEDGES = ((3.65, 3.95), (6.87, 7.2), (10.05, 10.35), (13.2, 13.5), (16.3, 16.6), (19.8, 20.38)); ROOF = 20.3


def soft(P, R):
    """a plan outline with the corners named in R (index: radius) rounded"""
    P = [np.array(p, float) for p in P]; o = [P[0]]
    for i in range(1, len(P) - 1):
        r = R.get(i)
        if not r: o.append(P[i]); continue
        a, b = P[i - 1] - P[i], P[i + 1] - P[i]; a /= np.linalg.norm(a); b /= np.linalg.norm(b); c = np.arccos(np.clip(a @ b, -1, 1)); t = r / np.tan(c / 2); p, q = P[i] + a * t, P[i] + b * t; m = P[i] + (a + b) / np.linalg.norm(a + b) * r / np.sin(c / 2)
        u, v = (p - m) / r, (q - m) / r; w = np.arccos(np.clip(u @ v, -1, 1)); o += [m + r * (u * np.sin(w * (1 - k)) + v * np.sin(w * k)) / np.sin(w) for k in np.linspace(0, 1, 6)]
    return np.array(o + [P[-1]])


class Hull(Line):
    """a front line with corners: what stands out from it keeps the same distance along every side and meets in a mitre"""
    def at(self, s, d=0.0, y=0.0):
        s, d, y = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float), np.asarray(y, float)); i = np.clip(np.searchsorted(self.S, s, "right") - 1, 0, len(self.e) - 1)
        p = self.P[i] + self.e[i] * (s - self.S[i])[..., None]; f = np.clip((s - self.S[i]) / (self.S[i + 1] - self.S[i]), 0, 1)[..., None]; g = self.n[i]
        a, b = self.N[i], self.N[i + 1]; a = a / (a * g).sum(-1, keepdims=True); b = b / (b * g).sum(-1, keepdims=True); p = p + (a * (1 - f) + b * f) * d[..., None]; return np.stack([p[..., 0], y, p[..., 1]], -1)

    def nrm(self, s):
        g = self.n[np.clip(np.searchsorted(self.S, np.asarray(s, float), "right") - 1, 0, len(self.e) - 1)]; return np.stack([g[..., 0], 0 * g[..., 0], g[..., 1]], -1)

    def strip(self, a, b, d0, y0, d1, y1):
        s = np.r_[a, self.S[(self.S > a + 1e-6) & (self.S < b - 1e-6)], b]; return grid(np.stack([self.at(s, d0, y0), self.at(s, d1, y1)], 1))


def ledge(G, L, a, b, d, y0, y1, col=EDGE, back=-.05):
    G.add("ao_paint", [L.strip(a, b, back, y1, d, y1), L.strip(a, b, d, y1, d, y0), L.strip(a, b, d, y0, back, y0)] + [quad(L.at(s, back, y0), L.at(s, d, y0), L.at(s, d, y1), L.at(s, back, y1)) for s in (a, b)], col, plain=True)


def pane(G, L, a, b, y0, y1, deep=.16, col=PANE, fr=DARK, w=.09, bars=(), rows=()):
    """a window set back in the wall: its reveal, frame, bars and glass"""
    G.add("ao_mirror", quad(L.at(a, -deep, y0), L.at(b, -deep, y0), L.at(b, -deep, y1), L.at(a, -deep, y1)), col, plain=True); G.add("ao_paint", [L.strip(a, b, -deep, y, .02, y) for y in (y0, y1)] + [quad(L.at(s, -deep, y0), L.at(s, .02, y0), L.at(s, .02, y1), L.at(s, -deep, y1)) for s in (a, b)], fr, plain=True)
    G.add("ao_steel", [beam(L.at(s, -deep + .04, y0), L.at(s, -deep + .04, y1), w) for s in (a + w / 2, b - w / 2, *bars)] + [beam(L.at(a, -deep + .04, y), L.at(b, -deep + .04, y), w) for y in (y0 + w / 2, y1 - w / 2, *rows)], fr)


def skin(G, L, a, b, y0, y1, holes, col):
    """a wall at d 0 from a to b less its windows (s0, s1, y0, y1)"""
    c = sorted({a, b, *(q for h in holes for q in h[:2])}); V = []
    for p, q in zip(c[:-1], c[1:]):
        m = (p + q) / 2; h = [x for x in holes if x[0] < m < x[1]]; V += [L.strip(p, q, 0, y0, 0, y1)] if not h else [L.strip(p, q, 0, y0, 0, h[0][2]), L.strip(p, q, 0, h[0][3], 0, y1)]
    G.add("ao_paint", V, col, plain=True)


def fin(G, L, s, y0, y1, out=.32, col=SEAM, th=.07):
    a = L.at(s, 0, y0); N = L.nrm(s); T = L.tan(s); G.add("ao_paint", box(a + N * out / 2 + UP * (y1 - y0) / 2, T * th / 2, UP * (y1 - y0) / 2, N * out / 2), col, plain=True)


def block(G, L, wins, fins, copper, back):
    """one of the two bronze ends: five floors of folded bronze sheets between dark ledges, windows a floor high, a bronze soffit over the open ground floor"""
    n = L.L
    for k in range(5):
        y0, y1 = LEDGES[k][1], LEDGES[k + 1][0]; W, F = wins[k % 2], fins[k % 2]; H = [(a, b, y0 + .3, y1 - .3) for a, b, _ in W]; q = sorted({0., n, *(x for c in copper for x in c)})
        for a, b in zip(q[:-1], q[1:]): cu = any(c[0] <= (a + b) / 2 <= c[1] for c in copper); skin(G, L, a, b, y0, y1, [h for h in H if a <= h[0] and h[1] <= b], COPPER if cu else BRONZE)
        for (a, b, bar), h in zip(W, H): pane(G, L, a, b, h[2], h[3], bars=(bar[0],) if bar else ()); [fin(G, L, x, h[2], h[3], .3, COPPER) for x in (bar or ())]
        for s in F: fin(G, L, s, y0, y1)
        for s in np.arange(.45, n - .2, .45):          # the seams of the sheets
            if not any(a - .1 < s < b + .1 for a, b, *_ in H) and min(abs(s - f) for f in F) > .2: fin(G, L, s, y0, y1, .05, (92, 58, 48), .04)
    for i, (y0, y1) in enumerate(LEDGES): ledge(G, L, 0, n, .5 if i < 5 else .62, y0, y1)
    ledge(G, L, 0, n, .12, 3.12, 3.65, (112, 76, 60)); R = [tuple(L.at(s, .55, 0)[[0, 2]]) for s in L.S] + list(back); G.add("ao_paint", sheet(Polygon([tuple(L.at(s, .1, 0)[[0, 2]]) for s in L.S] + list(back)).buffer(0), UP * 3.13, EX, EZ), (150, 112, 88), plain=True); G.add("ao_paint", sheet(Polygon(R).buffer(0), UP * 20.36, EX, EZ), (74, 76, 82), plain=True)


EX, EZ = np.array([1., 0, 0]), np.array([0, 0, 1.])


def prop(G, L, s, d, tops, y=3.13, col=(206, 200, 186), w=.62):
    """a slanted pale column, or two from one foot"""
    N, T = L.nrm(s), L.tan(s); f = L.at(s, d, 0)
    for ds, dd in tops:
        t = L.at(s + ds, d + dd, y); a = np.array([-w / 2, w / 2]); G.add("ao_paint", plate([(0, 0), (1, 0), (1, 1), (0, 1)], f - T * w / 2 - N * .19, T * w, t - f, N * .38), col, plain=True)


def wing(G, L, k0, bay, back, foot0, feet):
    """a long wing: thirteen bays of square windows in copper frames, four high, dark posts between, a glass top floor under a broad flat roof. k0 the first
    window's middle from the block, bay (from, to) of the framed box standing out over the two top rows; L runs away from the block"""
    n = L.L; P = 3.23; C = [k0 + P * i for i in range(int((n - k0 + 1.0) / P) + 1)]; C = [c for c in C if c + 1.0 < n - .1]; rows = (4.35, 7.6, 10.75, 13.9); clr = (74, 50, 46)
    H = [(c - .99, c + .99, y, y + 1.8) for c in C for y in rows]
    for y in rows:
        h = [q for q in H if q[2] == y]; skin(G, L, 0, n, y - .62, y + 2.2, h, clr)
        for a, b, y0, y1 in h:
            if a < .02: continue
            for p, q, u, v in ((a - .33, a, y0 - .5, y1 + .33), (b, b + .33, y0 - .5, y1 + .33), (a, b, y0 - .5, y0), (a, b, y1, y1 + .33)): G.add("ao_paint", [L.strip(p, q, .05, u, .05, v), L.strip(p, q, .05, v, 0, v), quad(L.at(p, 0, u), L.at(p, .05, u), L.at(p, .05, v), L.at(p, 0, v)), quad(L.at(q, 0, u), L.at(q, .05, u), L.at(q, .05, v), L.at(q, 0, v))], (152, 88, 55), plain=True)
            pane(G, L, a, b, y0, y1, .12); i = int((a - k0 + 1) / P + .5); x = a + (.62 + .5 * ((i * 7 + rows.index(y) * 5) % 3)); fin(G, L, x, y0 - .22, y1 + .28, .34, (112, 72, 54) if (i + rows.index(y)) % 2 else (56, 48, 48), .1)
    for y0, y1 in ((3.2, 3.73), (6.55, 6.98), (9.8, 10.13), (12.95, 13.28), (16.1, 16.6)): G.add("ao_paint", L.strip(0, n, 0, y0, 0, y1), clr, plain=True)
    for c in C: fin(G, L, min(c + P / 2, n - .15), 3.2, 16.6, .24, DARK, .3)
    ledge(G, L, 0, n, .3, 16.6, 17.12, EDGE); ledge(G, L, 0, n, .1, 3.0, 3.2, clr); G.add("ao_mirror", L.strip(0, n, -.35, 17.12, -.35, 19.9), (150, 172, 184), plain=True); G.add("ao_steel", [beam(L.at(s, -.3, 17.1), L.at(s, -.3, 19.9), .2 if i % 2 else .08) for i, s in enumerate(np.arange(.75, n, P / 2))], DARK); G.add("ao_paint", L.strip(0, n, -.3, 17.12, .1, 17.12), EDGE, plain=True)
    # the box standing out
    a, b = bay; y0, y1, o, w = 10.0, 16.35, 1.35, .5; m = (a + b) / 2; pale = (196, 154, 122); q = lambda s, d, y: L.at(m, d, y) + L.tan(m) * (s - m); X = [(a, b, y0, y0 + w), (a, b, y1 - w, y1), (a, a + w, y0 + w, y1 - w), (b - w, b, y0 + w, y1 - w)]
    G.add("ao_paint", [box(q((r + s) / 2, o / 2 + .02, (u + v) / 2), L.tan(m) * (s - r) / 2, UP * (v - u) / 2, L.nrm(m) * (o / 2 + .02)) for r, s, u, v in X], pale, plain=True); G.add("ao_mirror", quad(q(a + w, .75, y0 + w), q(b - w, .75, y0 + w), q(b - w, .75, y1 - w), q(a + w, .75, y1 - w)), PANE, plain=True)
    G.add("ao_steel", [beam(q(s, .82, y0 + w), q(s, .82, y1 - w), z) for s, z in ((a + w + .1, .2), (m, .3), (b - w - .1, .2), ((a + m) / 2, .1), ((b + m) / 2, .1))] + [beam(q(a + w, .82, y), q(b - w, .82, y), z) for y, z in ((y0 + w + .1, .2), (y1 - w - .1, .2), ((y0 + y1) / 2, .7))], DARK)
    # roof, its dark underside, the end wall, the floor over the open ground
    S = np.linspace(0, n, 24); O = [tuple(L.at(s, 1.35, 0)[[0, 2]]) for s in S]; e = L.tan(n)[[0, 2]] * np.sign(L.tan(n)[[0, 2]] @ (L.at(n, 0)[[0, 2]] - L.at(n - 1, 0)[[0, 2]])); O[-1] = tuple(np.array(O[-1]) + e * 1.6 - L.nrm(n)[[0, 2]] * .5); bk = [tuple(np.array(back[0]) + e * 2.0)] + list(back[1:])
    G.add("ao_paint", plate(Polygon(O + bk).buffer(0), UP * 19.98, EX, EZ, UP * .36), (58, 62, 70), plain=True); W0 = [tuple(L.at(s, .05, 0)[[0, 2]]) for s in S]; G.add("ao_paint", sheet(Polygon(W0 + list(back)).buffer(0), UP * 3.05, EX, EZ), (132, 100, 80), plain=True)
    p, r = np.array([W0[-1][0], 0, W0[-1][1]]), np.array([back[0][0], 0, back[0][1]]); G.add("ao_paint", quad(p + UP * 3.0, r + UP * 3.0, r + UP * 19.98, p + UP * 19.98), clr, plain=True); lp = np.linspace(0, 1, 5); G.add("ao_paint", [beam(p + (r - p) * t + UP * 3, p + (r - p) * t + UP * 19.9, .3) for t in lp], DARK, plain=True)
    for s in np.arange(foot0, n - 1.5, feet): prop(G, L, s, -1.5, ((-1.75, .5), (1.75, .5)), 3.05)
    S = np.linspace(.0, n, 14); wall(G, L, .0, n, -6.2, 0, 3.05, .2, (66, 62, 60))
    A = [L.at(s, -3.2, 20.34) for s in S]; G.add("ao_paint", [grid(np.stack([np.array(A), np.array(A) + UP * .6]))] + [grid(np.stack([np.array(A) + UP * h, np.array(A) + UP * (h - .1) + L.nrm(S) * .16])) for h in (.2, .4, .6)], (58, 62, 68), plain=True)


def slot(G, x, z0, z1, top, back, low=True):
    """the dark glass stair between a pier and its block"""
    L = Line([(x, z0), (x, z1)]); n = L.L; rows = (20.0, 17.5, 16.6, 14.1, 13.2); G.add("ao_paint", [quad(L.at(s, 0, 0), L.at(s, back, 0), L.at(s, back, top), L.at(s, 0, top)) for s in (0, n)] + [L.strip(0, n, back, top, .1, top), L.strip(0, n, 0, top - .85, 0, top), L.strip(0, n, .1, top - .85, .1, top), L.strip(0, n, 0, top - .85, .1, top - .85)], EDGE, plain=True)
    pane(G, L, .08, n - .08, 11.75, top - .8, .12, bars=(n * .52,), rows=rows, w=.11); d = .32
    for a, b, c, e in ((0, n, 11.4, 11.75), (0, n, 3.1, 3.55), (0, .1, 3.1, 11.75), (n - .1, n, 3.1, 11.75)): G.add("ao_paint", box(L.at((a + b) / 2, d / 2, (c + e) / 2), L.tan(1) * (b - a) / 2, UP * (e - c) / 2, L.nrm(1) * d / 2), EDGE, plain=True)
    G.add("ao_paint", [beam(L.at(s, d + .02, 3.5), L.at(s, d + .02, 11.7), .07) for s in (.05, n - .05)] + [beam(L.at(0, d + .02, 11.7), L.at(n, d + .02, 11.7), .07)], REVEAL, plain=True); pane(G, L, .1, n - .1, 3.55, 11.4, .02, bars=(n * .52,), rows=(9.8, 7.3, 6.0), w=.11)
    G.add("ao_glass", L.strip(.1, n - .1, -1.2, 0, -1.2, 3.1), NIGHT, plain=True); G.add("ao_steel", [beam(L.at(s, -1.15, 0), L.at(s, -1.15, 3.1), .1) for s in (.15, n / 3, n * 2 / 3, n - .15)] + [beam(L.at(.1, -1.15, 2.3), L.at(n - .1, -1.15, 2.3), .1)], EDGE); G.add("ao_paint", [L.strip(0, n, -1.2, 3.1, .3, 3.1)], EDGE, plain=True)


def pier(G, P, top, step=1.25):
    """a pale concrete pier in cast lifts, four plan corners"""
    P = [np.array([x, 0, z]) for x, z in P]; y = 0; i = 0
    while y < top - .01:
        h = min(step, top - y); h = h if top - y - h > .4 else top - y; G.add("ao_paint", [quad(a + UP * y, b + UP * y, b + UP * (y + h), a + UP * (y + h)) for a, b in zip(P, P[1:] + P[:1])], STONE[(i * 7 + i // 3) % 4], plain=True); y += h; i += 1
    G.add("ao_paint", quad(*(p + UP * top for p in P)), STONE[0], plain=True)
    for a, b in ((P[0], P[1]), (P[1], P[2])): n = np.cross(b - a, UP); n = n / np.linalg.norm(n); n = n if n @ (a - sum(P) / 4) > 0 else -n; G.add("ao_paint", [box((a + b) / 2 + UP * y + n * .0, (b - a) / 2, UP * .012, n * .012) for y in np.arange(step, top - .5, step)], (140, 130, 112), plain=True)


def east_gate(G):
    """the glass hall over the gate: the upper glass, the long window box standing out under it, the open gate with its round columns behind"""
    U = Line([(128.2, -8.2), (121.5, -42.2)]); B = Line([(134.45, -8.74), (127.68, -44.82)]); n, m = U.L, B.L; f = .62; q = lambda L, s, d, y: L.at(s, d, y); T, N = U.tan(1), U.nrm(1); hull = (52, 57, 66)
    bx = lambda L, a, b, d0, d1, y0, y1, c, mat="ao_paint": G.add(mat, box(L.at((a + b) / 2, (d0 + d1) / 2, (y0 + y1) / 2), L.tan(1) * (b - a) / 2, UP * (y1 - y0) / 2, L.nrm(1) * (d1 - d0) / 2), c, plain=mat == "ao_paint")
    # the upper glass
    y0, y1 = 11.5, 20.8; bx(U, -.75, n + .4, -.7, .12, y1 - .62, y1, hull); bx(U, -.75, -.1, -1.2, .12, y0, y1, hull); bx(U, n - .25, n + .4, -1.2, .12, y0, y1, hull); G.add("ao_mirror", U.strip(-.1, n - .25, 0, y0, 0, y1 - .6), TEALG, plain=True)
    J = np.linspace(-.1, n - .25, 15); R = (19.0, 16.45, 14.25); G.add("ao_steel", [beam(q(U, s, .02, y0), q(U, s, .02, y1 - .6), .05) for s in J[1:-1]] + [beam(q(U, 0, .02, y), q(U, n - .3, .02, y), .05) for y in R], (40, 60, 66))
    G.add("ao_steel", [box(q(U, s + a, .06, y + b), T * .05, UP * .05, N * .04) for s in J[1:-1] for y in R for a in (-.16, .16) for b in (-.16, .16)], (206, 212, 212)); G.add("ao_steel", [beam(q(U, s, -.35, y0), q(U, s, -.35, y1 - .6), .12, .3) for s in J[1:-1]], (120, 136, 140))
    for x in (.23, .39, .55, .7, .845): bx(U, x * n - .75, x * n + .75, -.55, .0, y1, y1 + .62, (60, 66, 76)); bx(U, x * n - .45, x * n - .15, 0, .2, y1 + .12, y1 + .4, (150, 60, 50))
    # the long window box
    y0, y1 = 6.98, 11.92; D = 1.0; IN = -7.2
    bx(B, 0, m, -D, 0, y1 - .52, y1, hull); bx(B, 0, m, -D, 0, y0, y0 + .46, hull); bx(B, 0, .32, -D, 0, y0, y1, hull); bx(B, m - .32, m, -D, 0, y0, y1, hull)
    for a, b, c, e in ((.32, m - .32, y1 - .58, y1 - .52), (.32, m - .32, y0 + .46, y0 + .52), (.32, .38, y0 + .46, y1 - .52), (m - .38, m - .32, y0 + .46, y1 - .52)): bx(B, a, b, -D, .03, c, e, REVEAL)
    bx(B, m - 1.6, m - .4, -.98, -.9, y0 + .5, y1 - .56, (150, 100, 66)); G.add("ao_mirror", B.strip(.3, m - .3, -D, y0 + .4, -D, y1 - .5), (120, 150, 150), plain=True); G.add("ao_steel", [beam(q(B, s, -D + .05, y0 + .45), q(B, s, -D + .05, y1 - .5), .05) for s in np.linspace(.35, m - .35, 17)[1:-1]], (62, 74, 78))
    G.add("ao_paint", [B.strip(0, m, IN, y1, 0, y1), B.strip(0, m, IN - 8, y0, 0, y0)] + [quad(q(B, s, IN, y0), q(B, s, 0, y0), q(B, s, 0, y1), q(B, s, IN, y1)) for s in (0, m)], hull, plain=True)
    for s in np.arange(2.0, m - 1, 2.55): bx(B, s - .012, s + .012, .0, .015, y0, y0 + .46, (34, 37, 43)); bx(B, s - .012, s + .012, .0, .015, y1 - .52, y1, (34, 37, 43))
    G.add("ao_lamp", [box(q(B, s, d, y0 - .02), T * .09, UP * .015, N * .09) for s in np.arange(2, m, 4.4) for d in (-1.4, -4.4)], (255, 226, 176), plain=True)
    for s in (1.6, 11.8, 22.0, 32.2): c = q(B, s, -3.2, 0); G.add("ao_steel", tube(c, c + UP * y0, .43, n=18), (56, 61, 68)); bx(B, s - .14, s + .14, -3.2, -.9, y0 - .42, y0, (48, 52, 60))
    # the gate: a thin canopy with the name on it, glass to the hall behind, doors, pairs of silver gates
    d1 = 0.1; G.add("ao_paint", [U.strip(-1.6, n + 1.6, -3.4, 4.05, d1, 4.05), U.strip(-1.6, n + 1.6, d1, 4.05, d1, 3.86), U.strip(-1.6, n + 1.6, d1, 3.86, -3.4, 3.86)], (64, 69, 78), plain=True); G.add("ao_glass", U.strip(-1.6, n + 1.6, -3.4, 0, -3.4, y0), (54, 64, 66), plain=True)
    G.add("ao_steel", [beam(q(U, s, -3.35, 0), q(U, s, -3.35, y0), .14) for s in np.linspace(-1.5, n + 1.5, 16)] + [beam(q(U, -1.6, -3.35, y), q(U, n + 1.6, -3.35, y), .1, .22) for y in (2.5, 5.5)], (48, 52, 58)); letters(G, U, "East Gate", 14.92, 20.46, 4.28, 1.02, d1 + .02, (238, 238, 232), -.09, "C:/Windows/Fonts/segoeui.ttf"); G.add("ao_steel", beam(q(U, 14.5, .06, 4.18), q(U, 20.9, .06, 4.18), .06), (60, 64, 70))
    G.add("ao_steel", [w for s in np.arange(1.5, n, 2.45) for k in (-.32, .32) for w in (beam(q(U, s + k, .5, .05), q(U, s + k, .5, 1.75), .07), beam(q(U, s + k, -.6, .05), q(U, s + k, -.6, 1.05), .07), beam(q(U, s + k, .5, 1.0), q(U, s + k, -.6, 1.0), .06))], (196, 198, 196))


def ribbed_link(G):
    """the dark box of upright fins with a strip of windows, between the stair and the long window box, on the pier's front"""
    L = Line([(130.6, -3.4), (130.6, -8.6)]); n = L.L; G.add("ao_paint", [L.strip(0, n, 0, 6.85, 0, 8.11), L.strip(0, n, 0, 9.71, 0, 11.05), L.strip(0, n, 0, 6.85, -2.4, 6.85), L.strip(0, n, 0, 11.05, -2.4, 11.05), quad(L.at(0, 0, 6.85), L.at(0, -2, 6.85), L.at(0, -2, 11.05), L.at(0, 0, 11.05))], (52, 55, 62), plain=True); G.add("ao_glass", L.strip(0, n, -.1, 8.1, -.1, 9.72), PANE, plain=True)
    for s in np.arange(.06, n, .47): fin(G, L, s, 6.85, 11.05, .22, (66, 62, 62), .06)


def pylon(G, foot, r, H=13.1, w=1.12, hb=1.94, name=(8.4, 12.3), scr=(3.42, 6.45), low=False):
    """a tall concrete sign: the sponsor's blue box with its name on top, the ground's name in bronze up its edge, a screen; r: along its face, to the right of who reads it"""
    o, r = np.array(foot, float), np.array(r, float); r /= np.linalg.norm(r); f = np.cross(UP, r) * -1; f = -f if np.linalg.det(np.stack([r, UP, f])) < 0 else f; th = .5; at = lambda u, y, d=0.: o + r * u + UP * y + f * (th + d)
    G.add("ao_paint", [box(o + UP * H / 2, r * w, UP * H / 2, f * th), box(o - f * .35 + UP * (H / 2 - .03), r * (w + .1), UP * (H / 2 - .03), f * .12)], (204, 197, 182), plain=True); G.add("ao_paint", [box(at(0, y, .0), r * w, UP * .015, f * .008) for y in (H * .245, H * .51, H * .76)], (150, 143, 128), plain=True)
    k = hb / 1.94; bb = "C:/Windows/Fonts/segoeuib.ttf"; m = H + .78 + hb / 2; G.add("ao_paint", box(o + UP * m, r * w * .87, UP * hb / 2, f * .3), (32, 62, 150), plain=True); W = lambda t, u, y, h: G.add("ao_paint", plate(word(t, bb), at(-u, y, -.17), r * 2 * u / word(t, bb).bounds[2], UP * h, -f * .03), (240, 242, 244), plain=True)
    W("NRMA", w * .74, m - .1 * k, .5 * k, ); W("INSURANCE", w * .5, m - .57 * k, .17 * k); t = np.linspace(-.35, np.pi + .35, 17); G.add("ao_paint", [pipe(np.array([at(.42 * k ** .5 * np.cos(v), m + .15 * k + .52 * k * np.sin(v), -.19) for v in t]), .035, 4)] + [beam(at(z * q * .5, m + .66 * k, -.17), at(z * q, m + .84 * k, -.17), .05) for z in (-1, 1) for q in (.12, .24, .36)], (240, 242, 244), plain=True)
    G.add("ao_steel", [beam(o + r * u + UP * H, o + r * u + UP * (H + .85), .1) for u in (-.7, 0, .7)] + [beam(o - r * (w + .23) + UP * (H + .25) + f * .3, o + r * (w + .23) + UP * (H + .25) + f * .3, .09)] + [box(o + r * u + UP * (H + .3) + f * .5, r * .13, UP * .13, f * .1) for u in np.linspace(-w - .1, w + .1, 5)], (44, 46, 52))
    A = lambda t, y0, y1, h, u: (lambda g: G.add("ao_paint", plate(g, at(u, y0, .07), UP * (y1 - y0) / g.bounds[2], -r * h, -f * .06), (140, 86, 54), plain=True))(word(t, "C:/Windows/Fonts/segoeui.ttf")); y0, y1 = name; h = y1 - y0; e = w - .15; A("Adelaide", y0, y0 + .57 * h, .4 * h / 3.9, e); A("val", y0 + .795 * h, y1, .4 * h / 3.9, e); q = h / 3.9
    t = np.linspace(0, 2 * np.pi, 25); G.add("ao_paint", pipe(np.array([at(e - .19 * q + .3 * q * np.cos(a), y0 + .685 * h + .36 * q * np.sin(a), .05) for a in t]), .055 * q, 6), (150, 92, 58), plain=True)
    a, b = scr; G.add("ao_paint", box(at(0, (a + b) / 2, .02), r * w * .75, UP * ((b - a) / 2 + .1), f * .05), (28, 30, 34), plain=True); G.add("ao_glass", quad(at(-w * .68, a, .08), at(w * .68, a, .08), at(w * .68, b, .08), at(-w * .68, b, .08)), (14, 15, 18), plain=True)
    if low: G.add("ao_paint", box(at(0, a - .75, .02), r * w * .75, UP * .42, f * .04), (34, 34, 36), plain=True); g = word("OVAL", "C:/Windows/Fonts/segoeui.ttf"); G.add("ao_paint", plate(g, at(-w * .4, a - .9, .09), r * w * .8 / g.bounds[2], UP * .3, -f * .03), (230, 230, 226), plain=True)


def drum(G):
    """the rust-red round screen by the gate"""
    c = np.array([138.0, 0, -9.0]); r, h = 1.92, 3.3; t = np.linspace(0, 2 * np.pi, 41); P = c + r * np.stack([np.cos(t), 0 * t, np.sin(t)], 1)
    for k, col in enumerate(((112, 60, 44), (100, 52, 40))): G.add("ao_paint", [quad(P[i], P[i + 1], P[i + 1] + UP * h, P[i] + UP * h) for i in range(k, 40, 2)], col, plain=True)
    G.add("ao_paint", [beam(c + (p - c) * 1.012, c + (p - c) * 1.012 + UP * h, .05) for p in P[:-1:2]], (84, 44, 34), plain=True); G.add("ao_paint", [tri for i in range(40) for tri in [np.stack([c + UP * h, P[i] + UP * h, P[i + 1] + UP * h])[None]]], (70, 44, 36), plain=True)


def build(G, EL):
    G.k.drop("ao_hotel", ""); G.node = "ao_hotel"
    # south end: the block, its undercroft, the stair, the pier with the hotel's name
    S = Hull(soft([(130.6, 16.75), (134.65, 16.4), (135.95, 12.5), (136.65, 8.2), (136.8, 5.5), (136.1, .35), (130.6, -.15)], {5: 1.3}))
    A = ((7.26, 8.85, None), (10.01, 12.1, (10.28, 10.64)), (15.74, 17.37, None)); B = ((6.57, 8.23, None), (9.49, 11.58, (10.85, 11.16)), (15.94, 17.57, None))
    fa = (4.4, 5.08, 5.78, 6.44, 9.24, 12.35, 12.88, 14.04, 14.84, 18.17, 18.69, 19.3); fb = (4.19, 5.32, 5.84, 8.65, 12.2, 12.93, 13.83, 14.43, 14.84, 18.12, 18.69, 19.23)
    block(G, S, (A, B), (fa, fb), ((0, 4.0), (20.75, S.L)), [(122.0, -.15), (122.0, 16.75)]); prop(G, S, 10.9, -1.2, ((-.55, .4), (1.1, -1.4)), w=.75); X = Line([(134.9, 3.0), (134.9, 0.0)]); prop(G, X, 2.6, 0, ((.1, .1),), w=.8); U = Line([(131.0, 14.0), (131.0, -.1)]); wall(G, U, 0, U.L, 0, 0, 3.13, .2, (188, 178, 160))
    G.add("ao_paint", [box(U.at(a, .03, 1.15), U.tan(1) * w / 2, UP * 1.15, U.nrm(1) * .03) for a, w in ((2.3, 1.3), (9.6, 1.25), (10.95, 1.25), (12.6, 1.2))], (168, 160, 144), plain=True); G.add("ao_paint", [box(S.at(s, -1.6, .25), S.tan(s) * 1.0, UP * .25, S.nrm(s) * .3) for s in (13.4, 15.2, 17.0)], (196, 188, 172), plain=True)
    slot(G, 129.9, .05, -3.0, 21.5, -6); pier(G, [(128.6, -3.0), (128.6, -6.1), (119.5, -6.1), (119.5, -3.0)], 23.3); ribbed_link(G)
    Q = Line([(128.6, -3.0), (128.6, -6.1)]); k = "C:/Windows/Fonts/segoeui.ttf"
    for ch, a, y in zip("OVAL", (.55, 1.15, 1.75, 2.35), (2.0, 1.86, 2.1, 1.94)): letters(G, Q, ch, a, a + (.36 if ch != "L" else .26), y, .36, .03, (44, 42, 40), -.03, k)
    letters(G, Q, "HOTEL", 1.85, 2.6, 1.42, .13, .03, (44, 42, 40), -.03, k)
    east_gate(G)
    # north end
    pier(G, [(121.3, -43.7), (120.7, -46.3), (111.6, -44.3), (112.2, -41.7)], 23.7); slot(G, 122.0, -46.4, -50.9, 21.0, -6)
    M = Hull(soft([(120.4, -51.2), (125.2, -51.6), (124.5, -56.8), (120.5, -64.3), (117.0, -67.3), (112.6, -66.8)], {1: .9})); s1, s2, s3 = (M.loc(p)[0] for p in ((125.0, -52.8), (124.5, -56.8), (120.5, -64.3)))
    A = ((1.75, 3.35, None), (s1 + 1.7, s1 + 3.2, None), (s2 + 3.2, s2 + 4.8, None)); B = ((2.2, 3.75, None), (s1 + 1.4, s1 + 2.9, None), (s2 + 2.6, s2 + 4.2, None)); fa = (.6, 1.3, 3.9, s1 - .1, s1 + .7, s1 + 3.9, s2 + .5, s2 + 1.4, s2 + 2.3, s2 + 5.6, s2 + 6.5, s2 + 7.4, s3 + 1.2, s3 + 2.6); fb = (.6, 1.6, 4.1, s1 - .1, s1 + .6, s1 + 3.5, s2 + .5, s2 + 1.2, s2 + 1.9, s2 + 5.0, s2 + 6.0, s2 + 7.0, s3 + 1.2, s3 + 2.6)
    block(G, M, (A, B), (fa, fb), ((0, .5), (s3 + 4.6, M.L)), [(108.0, -62.0), (112.0, -50.6)]); [prop(G, M, s, -1.4, t) for s, t in ((s1 + .8, ((-1.0, .3), (1.6, .3))), (s2 + 1.6, ((-1.6, .4), (1.6, .4))), (s2 + 6.6, ((-1.4, .4), (1.4, .4))))]
    V = Line([(118.0, -51.6), (118.6, -57.0), (114.6, -64.6)]); wall(G, V, 0, V.L, 0, 0, 3.13, .2, (178, 168, 150))
    # the two long wings behind the ends
    W = Line([(132.1, 17.0), (131.9, 18.3), (130.4, 28.8), (128.9, 38.8), (126.9, 48.8), (124.4, 58.8)], curved=True); wing(G, W, 2.1, (16.9, 23.5), [(113.6, 55.6), (117.0, 38.0), (118.5, 18.3)], 1.2, 6.46)
    W = Line([(114.6, -65.6), (108.0, -78.6), (100.1, -90.5), (96.9, -94.3)], curved=True); wing(G, W, 2.2, (15.0, 21.6), [(88.0, -88.5), (98.5, -75.5), (106.5, -60.0)], 3.4, 6.46)
    E = Line([(95.4, -93.2), (88.6, -101.6)]); G.add("ao_paint", E.strip(0, E.L, 0, 0, 0, 19.2), (74, 50, 46), plain=True); [fin(G, E, s, 0, 19.2, .2, DARK, .25) for s in np.arange(.2, E.L, 2.1)]; p = [tuple(E.at(s, .3, 0)[[0, 2]]) for s in (0, E.L)] + [(82.0, -95.4), (89.0, -87.6)]; G.add("ao_paint", plate(Polygon(p).buffer(0), UP * 19.2, EX, EZ, UP * .5), (58, 62, 70), plain=True); a, b = (np.array([q[0], 0, q[1]]) for q in p[1:3]); G.add("ao_paint", quad(a, b, b + UP * 19.2, a + UP * 19.2), (74, 50, 46), plain=True)
    # the flat roof that joins them to the stand, with the rows of plant on it
    e = [tuple(EL.at(s, 9.9, 0)[[0, 2]]) for s in np.linspace(EL.L - 8, 8, 60)]; o = [(114, 55.4), (125.0, 47), (127.6, 36), (130.2, 18), (129.4, -1), (127.6, -8), (120.8, -42.4), (121.0, -50), (113.5, -65), (99.4, -89.4), (92.0, -91.0)]; G.add("ao_paint", sheet(Polygon(o + e[::-1]).buffer(0), UP * ROOF, EX, EZ), (108, 106, 102), plain=True)
    for x, z, k in ((124.6, 1.5, 9), (127.0, 2.2, 9)):
        for i in range(k): c = np.array([x + .0 * i, ROOF, z + 2.35 * i]); G.add("ao_paint", box(c + UP * .75, EX * .55, UP * .62, EZ * .95), (214, 214, 208), plain=True); G.add("ao_paint", [box(c + UP * .75 + EX * .56, EX * .01, UP * .5, EZ * .8), box(c + UP * .07, EX * .5, UP * .07, EZ * .9)], (112, 116, 118), plain=True)
    pylon(G, (138.42, 0, -32.55), (.1145, 0, -.9934)); drum(G); q = Hull([(133.6, 19.4), (139.6, 19.0), (137.8, 27.0), (136.5, 33.0)]); wall(G, q, 0, q.L, 0, 0, 1.32, -.3, (200, 184, 158))      # the low wall by the lawn
