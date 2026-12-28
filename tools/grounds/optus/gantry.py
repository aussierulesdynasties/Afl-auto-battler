"""Optus Stadium: the two lamp gantries under the roof, and the teal OPTUS STADIUM that hangs from each (finish.py calls build).

Photo 1a (January 2018, looking north) shows the north gantry whole: 66 stations from truss to truss, 3 m out from the
seats' line, its foot 35.2-35.4 m up, a rail each side, about thirty lamps on the deck. Photo 04, solved apart, puts it in
the same place. Photo 3a, taken from behind the east goals, shows the south one as its mirror image, lamp for lamp (photo
2a has its east end; the model had 13 m of it). The letters are not there in 2018; 1c (October 2026), 04, 3a and 3b show
them on both sides, under the gantry's middle. Their shapes are 1c's, squared up.
All in "strut", which the roof's own light reaches (Oval3DTurf ROOF_FILL): the photos have it pale grey.
A place is (station, d outward, height), as in stack.py; x in the letters runs left to right for someone on the ground.
"""
import math
import numpy as np
from shapely import affinity, constrained_delaunay_triangles
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union
from stack import bar, quad, tube

ENDS = [(192.5, 256.6), (591.4, 655.5)]                      # each gantry's ends (north 1a and 04; the south mirrors it, 3a)
FOOT, NEAR, FAR = 35.35, 2.3, 3.7                            # the girders' underside; the two girders
CAP, BASE = 1.6, 33.38                                       # the letters' height and foot (1c and 04)
LAMPS = [170, 235, 262, 305, 325, 355, 385, 565, 592, 655, 695, 725, 755, 900, 915, 985, 1045, 1075, 1140, 1265, 1290, 1325, 1340, 1360, 1400, 1435, 1455, 1475]      # 1a, in its own px: 45 is station 258.5, 1590 is 192.2
POSTS = [215, 460, 775, 875, 1245, 1700]                     # 1c: what the letters hang on, in the letters' own x
W = 35.0                                                     # the strokes, letters 150 high


def smooth(P, n=7):
    P = np.array(P, float); Q = np.r_[[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]; o = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o + [P[-1]])


def ell(x0, y0, x1, y1, n=28): t = np.linspace(0, 2 * np.pi, n, endpoint=False); return Polygon(np.c_[(x0 + x1) / 2 + (x1 - x0) / 2 * np.cos(t), (y0 + y1) / 2 + (y1 - y0) / 2 * np.sin(t)])


def bowl(a, b, c, d, e, n): return Polygon([(a, b)] + [(c - e + e * np.sin(t), (b + d) / 2 - (d - b) / 2 * np.cos(t)) for t in np.linspace(0, np.pi, n)] + [(a, d)])


def U(x0, x1):
    r = (x1 - x0) / 2; o = unary_union([box(x0, 32, x1, 182 - r), ell(x0, 182 - 2 * r, x1, 184)])
    return o.difference(unary_union([box(x0 + W, 0, x1 - W, 182 - r), ell(x0 + W, 182 - 2 * r + W, x1 - W, 187 - W)]))


def T(x0, x1): c = (x0 + x1) / 2; return unary_union([box(x0, 31, x1, 62), box(c - W / 2, 31, c + W / 2, 181)])


def S(x0, x1):
    k = (x1 - x0) / 110; P = [(97, 53), (88, 35), (58, 17), (26, 30), (19, 49), (30, 68), (58, 77), (85, 90), (92, 110), (80, 129), (52, 136), (24, 126), (12, 104)]
    return LineString(smooth([(x0 + x * k, y + 28.5) for x, y in P])).buffer(16.5, cap_style=2, join_style=1, resolution=5)


def A(x0, x1):
    c = (x0 + x1) / 2; leg = Polygon([(x0, 181), (c - 21, 31), (c + 21, 31), (x1, 181), (x1 - 36, 181), (c + 17, 120), (c, 66), (c - 17, 120), (x0 + 36, 181)])
    return unary_union([leg, Polygon([(c - 30, 122), (c + 30, 122), (c + 38, 150), (c - 38, 150)])]).difference(Polygon([(c, 66), (c - 17, 120), (c + 17, 120)]))


def M(x0, x1): c = (x0 + x1) / 2; return Polygon([(x0, 181), (x0, 31), (x0 + 44, 31), (c, 118), (x1 - 44, 31), (x1, 31), (x1, 181), (x1 - W, 181), (x1 - W, 95), (c + 13, 181), (c - 13, 181), (x0 + W, 95), (x0 + W, 181)])


LETTERS = [ell(52, 27, 188, 184).difference(ell(52 + W, 25 + W, 188 - W, 186 - W)),
           unary_union([box(208, 31, 208 + W, 181), bowl(208, 31, 311, 139, 54, 14)]).difference(bowl(208 + W, 62, 311 - W, 108, 22, 12)), T(330, 449), U(457, 569), S(588, 698),
           S(820, 931), T(963, 1088), A(1090, 1226), bowl(1255, 31, 1381, 181, 68, 16).difference(bowl(1255 + W, 62, 1381 - W, 150, 40, 14)), box(1406, 31, 1442, 181), U(1472, 1602), M(1633, 1790)]


def build(W_, B):
    add, mid = W_.add, (52 + 1790) / 2
    for s0, s1 in ENDS:
        c = (s0 + s1) / 2; step = np.linalg.norm(B.at(c + .5, NEAR, 0) - B.at(c - .5, NEAR, 0)); at = lambda x, d, y: B.at(c - (x - mid) / 150 * CAP / step, d, BASE + (181 - y) / 150 * CAP)
        # the gantry: two girders, the deck between them, a rail each side, its hangers up to the trusses, a cage at each end
        for d in (NEAR, FAR):
            o = .06 if d == NEAR else -.06
            for z0, z1, e in ((FOOT, FOOT + .45, 0), ): add("strut", B.band(d, z0, d, z1, s0, s1) + B.band(d + o, z0, d + o, z1, s0, s1) + B.band(d - 2 * o, z0, d + 3 * o, z0, s0, s1) + B.band(d - 2 * o, z1, d + 3 * o, z1, s0, s1))
            n = int(round((s1 - s0) / 1.9)); P = [B.at(s, d, FOOT + .45) for s in np.linspace(s0, s1, n + 1)]
            for p in P: add("strut", bar(p, p + [0, 1.1, 0], .05))
            for h in (.55, 1.1):
                for p, q in zip(P, P[1:]): add("strut", bar(p + [0, h, 0], q + [0, h, 0], .05))
        add("strut", B.band(NEAR, FOOT + .3, FAR, FOOT + .3, s0, s1)); add("strut", sum([bar(B.at(s, NEAR, FOOT + .1), B.at(s, FAR, FOOT + .1), .08) for s in np.arange(s0 + 1, s1, 2.0)], []))
        for s in (s0, s1): add("strut", bar(B.at(s, NEAR, FOOT + .22), B.at(s, FAR, FOOT + .22), .4))
        for t in np.arange(round(s0 / 16) * 16, s1 + 1, 16.0):
            for d in (NEAR, FAR):
                for k in (-1, 1):
                    add("strut", tube(B.at(min(max(t + k * .9, s0 + .1), s1 - .1), d, FOOT + .2), B.at(t + k * 2.0, d, 38.1), .08, 6))
        for s, k in ((s0, 1), (s1, -1)):
            for d in (NEAR, FAR):
                for x in (0, 1.7): add("strut", bar(B.at(s + k * x, d, FOOT + .4), B.at(s + k * x, d, 38.2), .07))
                add("strut", bar(B.at(s, d, 37.9), B.at(s + k * 1.7, d, 37.9), .07))
            add("strut", bar(B.at(s, NEAR, 37.9), B.at(s, FAR, 37.9), .07) + sum([bar(B.at(s + k * 1.7, 2.75, z), B.at(s + k * 1.7, 3.25, z), .04) for z in np.arange(36.1, 38.2, .3)], []) + bar(B.at(s + k * 1.7, 2.75, 35.8), B.at(s + k * 1.7, 2.75, 38.2), .05) + bar(B.at(s + k * 1.7, 3.25, 35.8), B.at(s + k * 1.7, 3.25, 38.2), .05))
        for x in LAMPS:
            s = 258.5 - (x - 45) * 66.3 / 1545; s = s if s0 < 400 else 848 - s; p = B.at(s, NEAR - .1, FOOT + 1.0); n = -B.EN[int(s) % B.n]; t = np.array([-n[1], 0, n[0]]); f = np.array([n[0], -.45, n[1]]); f /= np.linalg.norm(f); u = np.cross(t, f)
            C = [p + t * a * .29 + u * b * .24 + f * w * .1 for w in (-1, 1) for b in (-1, 1) for a in (-1, 1)]
            add("strut_dark", sum([quad(*[C[i] for i in q]) for q in ((0, 1, 3, 2), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5))], []) + bar(p - [0, .55, 0], p, .06)); add("gantry_lamp", quad(C[4], C[5], C[7], C[6]))
        # the letters, 0.27 m deep, on posts from the gantry and two thin rails
        for g in LETTERS:
            g = g.buffer(-1.2).buffer(1.2).simplify(.7)
            for t in constrained_delaunay_triangles(g).geoms:
                P = list(t.exterior.coords)[:3]
                for d in (NEAR - .27, NEAR): add("sign_teal", [[at(x, d, y) for x, y in P]])
            for r in [g.exterior] + list(g.interiors):
                P = list(r.coords)
                for a, b in zip(P, P[1:]): add("sign_teal", quad(at(*[a[0]], NEAR - .27, a[1]), at(b[0], NEAR - .27, b[1]), at(b[0], NEAR, b[1]), at(a[0], NEAR, a[1])))
        for x in POSTS:
            p = at(x, NEAR + .08, 165); add("strut", bar(p, np.array([p[0], FOOT + .1, p[2]]), .09))
        for y in (75, 155):
            P = [at(x, NEAR + .05, y) for x in np.linspace(-20, 1838, 14)]
            for p, q in zip(P, P[1:]): add("strut", bar(p, q, .05))
