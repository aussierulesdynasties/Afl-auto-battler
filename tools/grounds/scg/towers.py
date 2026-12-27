"""The six light towers. Feet and heads placed from the photos' own cameras: Trumper Stand 2023, Brewongle and Churchill 2021, the street side, two aerials.
Head: a cage 5.9 wide, 10 high, its front bowed towards the field, thirteen rows of eight round lamps, open steel behind (Sydney_Cricket_Ground 1, from the west)."""
import numpy as np, math
from rake import *
from glbkit import box, beam, tube
T = dict(NW=(-53.6, -98.1, 60.0), NE=(82.5, -63.0, 63.6), SE1=(94.7, 94.7, 66.8), SE2=(58.1, 125.7, 66.8), SW=(-99.8, 90.4, 61.6), W=(-108.1, -18.2, 60.4))
W, HH, SAG, DEEP = 2.95, 5.0, .85, 1.9; ROWS, COLS = 13, 8


def head(O, c, y):
    n = np.array([0., 5.]) - c; n /= np.hypot(*n); a = np.array([-n[1], n[0]]); f = lambda u, w, h: np.array([c[0] + a[0] * u + n[0] * w, y + h, c[1] + a[1] * u + n[1] * w])
    bow = lambda u: DEEP / 2 + SAG * (1 - (u / W) ** 2); U = np.linspace(-W, W, 9); S = []; b = -DEEP / 2
    def slab(h0, h1):
        t = [f(u, bow(u), h1) for u in U]; q = [f(u, bow(u), h0) for u in U]; k = [f(-W, b, h1), f(W, b, h1)]; l = [f(-W, b, h0), f(W, b, h0)]
        top = np.array([[k[0], k[1], t[-1]]] + [[k[0], t[i + 1], t[i]] for i in range(8)]); bot = np.array([[l[0], l[1], q[-1]]] + [[l[0], q[i + 1], q[i]] for i in range(8)]); P = [k[0], *t, k[1]]; R = [l[0], *q, l[1]]
        side = np.concatenate([quads(*[np.array([x]) for x in (P[i], P[(i + 1) % 11], R[(i + 1) % 11], R[i])]) for i in range(11)]); return np.concatenate([top, bot, side])
    S += [slab(HH - .12, HH + .06), slab(-HH - .3, -HH)]
    for k in (-1, 1):       # the two ends: upright pairs with rungs and crosses
        for w in (b + .06, DEEP / 2 - .06): S.append(beam(f(k * (W - .06), w, -HH), f(k * (W - .06), w, HH), .13, .13))
        H = np.linspace(-HH, HH, 5)
        for i in range(4): S += [beam(f(k * (W - .06), b, H[i]), f(k * (W - .06), DEEP / 2, H[i]), .1, .1), beam(f(k * (W - .06), b, H[i]), f(k * (W - .06), DEEP / 2, H[i + 1]), .06, .06), beam(f(k * (W - .06), DEEP / 2, H[i]), f(k * (W - .06), b, H[i + 1]), .06, .06)]
    for u in (-W / 3, W / 3): S.append(beam(f(u, b + .1, -HH), f(u, b + .1, HH), .14, .14))
    S.append(beam(f(0, .2, -HH), f(0, .2, HH), .3, .3))
    for h in np.linspace(-HH, HH, 5)[1:-1]: S.append(beam(f(-W, b + .06, h), f(W, b + .06, h), .12, .12))
    Y = np.linspace(-HH + .42, HH - .42, ROWS); LU = np.linspace(-W + .38, W - .38, COLS); L, B = [], []
    for h in Y:
        V = [f(u, bow(u) - .42, h) for u in np.linspace(-W, W, 5)]; S += [beam(p, q, .07, .1) for p, q in zip(V[:-1], V[1:])]
        for u in LU:
            m = f(u, bow(u) + .05, h); d = np.array([n[0] + a[0] * .25 * u / W, -.28, n[1] + a[1] * .25 * u / W]); d /= np.linalg.norm(d); e = np.array([a[0], 0, a[1]]); e -= d * (e @ d); e /= np.linalg.norm(e); g = np.cross(d, e); r = .27
            R = [m + r * (e * math.cos(t) + g * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9)[:-1]]; bk = m - d * .42
            L.append([[m + d * .02, R[i], R[(i + 1) % 8]] for i in range(8)]); B.append([[bk, R[(i + 1) % 8], R[i]] for i in range(8)])
    O.add('t_head', np.concatenate(S)); O.add('lamp', np.array(L)); O.add('t_can', np.array(B))


def build(O, text):
    for k, (x, z, y) in T.items():
        r0, r1 = (1.45, .86) if k == 'W' else (1.28, .72); m = 't_polew' if k == 'W' else 't_pole'; foot = y - HH - .3; Y = np.linspace(0, foot, 8)
        for a, b in zip(Y[:-1], Y[1:]): O.add(m, tube((x, a, z), (x, b, z), r0 + (r1 - r0) * a / foot, r0 + (r1 - r0) * b / foot, 20 if k == 'W' else 14))
        O.add(m, np.concatenate([tube((x, h - .05, z), (x, h + .05, z), r0 + (r1 - r0) * h / foot + .04, n=14) for h in Y[1:-1]])); head(O, np.array([x, z]), y)
