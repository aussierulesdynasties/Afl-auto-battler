"""The old scoreboard of 1911 on the hill and the big screen beside it, built from five close photos (2022, 2023, 2026) and placed by the photos of the
Oatey and west stands. Called by polish.py."""
import math
import numpy as np
import shapely
from shapely import Polygon
from shapes import *  # noqa: F401,F403

O = np.array([12.35, 0., -119.68]); ANG = math.radians(28.5); U = np.array([math.cos(ANG), 0, math.sin(ANG)]); N = np.array([-U[2], 0, U[0]])      # the board's left foot, along it, toward the field
W, DEEP, Y0, Y1, GR = 17.37, 3.45, 7.75, 15.5, 4.2          # wide, the building's depth, the board's foot and top, the ground
CREAM_, LIP, GREEN, BOARD, PANEL, GOLD = (214, 200, 160), (150, 168, 140), (98, 122, 100), (34, 36, 44), (45, 48, 58), (226, 168, 52)
at = lambda u, n, y: O + U * u + N * n + UP * y
bx = lambda u0, u1, n0, n1, y0, y1: box(at((u0 + u1) / 2, (n0 + n1) / 2, (y0 + y1) / 2), U * (u1 - u0) / 2, UP * (y1 - y0) / 2, N * (n1 - n0) / 2)
px = lambda x: W * (x - 220) / 527                                           # from the pixels of the straight-on photo of 2023
py = lambda x, y: Y0 + (Y1 - Y0) * (425 - y) / (425 - 183 + 12 * (x - 220) / 527)


def boards(G, A, T, D, w, holes):
    """weatherboards on a wall w wide from A along T, facing D; holes: (from, to, y0, y1) windows of dark slats"""
    V, S, h = [], [], .19
    for y in np.arange(Y0, Y1 - .05, h):
        q = [(0, w)]
        for a, b, y0, y1 in holes: q = [r for p in q for r in ((p[0], min(p[1], a)), (max(p[0], b), p[1])) if r[1] - r[0] > .02] if y0 - .1 < y < y1 - .1 else q
        for a, b in q: P = lambda s, o, v: A + T * s + D * o + UP * v; V.append(quad(P(a, .045, y), P(b, .045, y), P(b, .008, y + h), P(a, .008, y + h))); S.append(quad(P(a, .0, y), P(b, .0, y), P(b, .045, y), P(a, .045, y)))
    G.add("ao_paint", V, CREAM_, plain=True); G.add("ao_paint", S, (128, 116, 88), plain=True)
    for a, b, y0, y1 in holes:
        m = (a + b) / 2; P = lambda s, o, v: A + T * s + D * o + UP * v; y0, y1 = y0 - .05, y1 + .05
        G.add("ao_paint", quad(P(a, -.1, y0), P(b, -.1, y0), P(b, -.1, y1), P(a, -.1, y1)), (22, 24, 26), plain=True)
        G.add("ao_paint", [quad(P(a, -.08, v), P(b, -.08, v), P(b, .01, v + .07), P(a, .01, v + .07)) for v in np.arange(y0 + .03, y1 - .05, .13)], (70, 72, 72), plain=True)
        G.add("ao_paint", [beam(P(s, .02, y0 - .05), P(s, .02, y1 + .05), .1) for s in (a, m, b)] + [beam(P(a, .02, v), P(b, .02, v), .1) for v in (y0, y1)], CREAM_, plain=True)


def text(G, s, x0, x1, y0, y1, n, col, face="C:/Windows/Fonts/bahnschrift.ttf", slant=0., th=.03, fat=0.):
    """a word drawn into the rectangle u x0..x1, y y0..y1 on the plane n"""
    g = word(s, face); g = g.buffer(fat, join_style=2).simplify(.01) if fat else g; a, _, b, t = g.bounds; f = (x1 - x0) / (b - a); g = shapely.affinity.translate(g, -a, 0)
    if slant: g = shapely.affinity.affine_transform(g, [1, slant, 0, 1, 0, 0])
    G.add("ao_paint", [sheet(g, at(x0, n + th, y0), U * f, UP * (y1 - y0) / min(t, 1.05))], col, plain=True)


def face(G):
    """the board: dark frames with their name plates and slots, the gold letters"""
    G.add("ao_paint", quad(at(0, 0, Y0), at(W, 0, Y0), at(W, 0, Y1 + .3), at(0, 0, Y1 + .3)), BOARD, plain=True); V = []
    rows = [(223 + 18.35 * i, 238.5 + 18.35 * i) for i in range(10)]
    for a, b in ((375, 440), (456, 466), (468, 484), (486, 498), (500, 511), (528, 592), (602, 612), (614, 624), (631, 640), (643, 652), (655, 664), (667, 675), (712, 722), (725, 740)):
        for y0, y1 in rows: V.append(plate([(0, 0), (px(b) - px(a), 0), (px(b) - px(a), py(a, y0) - py(a, y1)), (0, py(a, y0) - py(a, y1))], at(px(a), .035, py(a, y1)), U, UP, -N * .035))
    for a, b, q in ((316, 324, range(1, 10)), (327, 336, range(1, 10)), (229, 299, (4, 6))):
        for i in q: y0, y1 = (rows[i][0] - 3, rows[i][1] - 1); V.append(plate([(0, 0), (px(b) - px(a), 0), (px(b) - px(a), py(a, y0) - py(a, y1)), (0, py(a, y0) - py(a, y1))], at(px(a), .035, py(a, y1)), U, UP, -N * .035))
    G.add("ao_paint", V, PANEL, plain=True)
    t = lambda s, x0, x1, y0, y1: text(G, s, px(x0), px(x1), py(x0, y1), py(x0, y0), .03, GOLD, fat=.045)
    for y in (209, 227, 263, 281): t("INNINGS", 253, 302, y, y + 16)
    for y in (211, 265): t("1", 230.5, 235, y, y + 15); t("ST", 237, 249, y - 2, y + 7)
    for y in (230, 284): t("2", 228, 236.5, y - .5, y + 14.5); t("ND", 238, 249, y - 2, y + 7)
    t("WICKETS", 232, 299, 304, 321); t("SUNDRIES", 228, 299, 370, 388); t("TOTAL", 235, 299, 393, 410); t("UMPIRES", 462, 523, 407, 423)
    for s, a, b, y0, y1 in (("BOWLING", 373, 436, 208, 225), ("WKTS", 443, 476, 206, 223), ("RUNS", 485, 519, 204, 221), ("V", 541, 554, 184, 199), ("BATTING", 528, 592, 202, 220), ("OUT", 601, 626, 201, 218), ("B", 631, 639, 201, 218), ("RUNS", 643, 674, 200, 217), ("FALL", 680, 702, 200, 217), ("OF", 703, 711, 205, 213), ("WKTS", 712, 742, 199, 216), ("OVERS", 674, 704, 384, 394), ("R'QD", 678, 702, 397, 408), ("FOR", 693, 705, 227, 237)): t(s, a, b, y0, y1)
    for i in range(9):
        y = 229 + 18.15 * i; a = 363.5 if i == 0 else 361; t(str(i + 1), a, 367.5 if i == 0 else 371.5, y, y + 14.8); y = 221 + 18.2 * i; t(str(i + 1), 683 if i == 0 else 681, 687 if i == 0 else 690.5, y, y + 15)
        if i: G.add("ao_paint", [bx(px(x), px(x + 3), 0, .05, py(x, y + 7), py(x, y + 4.5)) for x in (694, 699)], GOLD, plain=True)


def cornice(G):
    """the green cove that runs round the top, its cream claws, the parapet with its piers, arches and clock gable, the vane, lamps and flag poles"""
    prof = [(0, Y1 - .1), (.12, Y1 - .02), (.34, Y1 + .12), (.55, Y1 + .3), (.66, Y1 + .42), (.66, Y1 + .5)]; top = [(.66, Y1 + .5), (.72, Y1 + .52), (.72, Y1 + .66), (-.1, Y1 + .7)]
    for q, c in ((prof, GREEN), (top, LIP)):
        for (n0, y0), (n1, y1) in zip(q[:-1], q[1:]):
            R = [[at(-n, n, y), at(W + n, n, y), at(W + n, -DEEP - n, y), at(-n, -DEEP - n, y)] for n, y in ((n0, y0), (n1, y1))]; G.add("ao_paint", [quad(R[0][i], R[0][(i + 1) % 4], R[1][(i + 1) % 4], R[1][i]) for i in range(4)], c, plain=True)
    claw = [(.0, Y1 - .62), (.1, Y1 - .66), (.24, Y1 - .52), (.45, Y1 - .25), (.62, Y1 + .1), (.74, Y1 + .5), (.55, Y1 + .52), (.3, Y1 + .2), (0, Y1)]
    for x in (226, 260, 282, 303, 325, 347, 431, 453, 477, 500, 523, 611, 634, 655, 678, 701, 742): G.add("ao_paint", plate(claw, at(px(x) - .06, 0, 0), N, UP, U * .12), CREAM_, plain=True)
    for d in (.06, 1.2, 2.4, 3.35):
        for u, k in ((W, 1), (0, -1)): G.add("ao_paint", plate(claw, at(u, -d - .06, 0), U * k, UP, N * .12), CREAM_, plain=True)
    # the parapet of the front: heights above the lip, from the straight-on photo
    b = Y1 + .6; q = [(0, 0), (0, .95), (.9, .95), (1.0, .55), (1.15, .5), (1.35, .55), (1.45, .82)] + [(1.45 + 2.75 * v, .82 + .33 * float(arc(v))) for v in np.linspace(.06, 1, 11)] + [(4.35, .72), (4.75, .55), (5.2, .62), (5.9, 1.0), (6.7, 1.42), (7.5, 1.68), (7.75, 1.95), (7.82, 2.2), (7.62, 2.4), (10.02, 2.4), (9.86, 2.2), (9.92, 1.95), (10.2, 1.72), (11.0, 1.42), (11.8, .95), (12.35, .66), (12.65, .62), (12.8, .9)] + [(13.0 + 2.6 * v, .95 + .36 * float(arc(v))) for v in np.linspace(.04, 1, 11)] + [(15.95, .6), (16.4, .56), (16.7, .85), (W, .95), (W, 0)]
    g = Polygon([(u, b + h) for u, h in q]).buffer(0)
    for c in (2.85, 14.3):
        for k in (-.36, 0, .36): g = g.difference(shapely.box(c + k - .06, b + .25, c + k + .06, b + .85))
    G.add("ao_paint", plate(g, at(0, .02, 0), U, UP, -N * .18), CREAM_, plain=True)
    side = lambda v: b + .92 + .36 * float(arc(v))
    for u, k in ((W, -1), (0, 1)):
        g = Polygon([(0, b), (DEEP, b)] + [(DEEP * v, side(v)) for v in np.linspace(1, 0, 13)]).buffer(0)
        for m in (-.45, 0, .45): g = g.difference(shapely.box(DEEP / 2 + m - .07, b + .28, DEEP / 2 + m + .07, b + .85))
        G.add("ao_paint", plate(g, at(u, 0, 0), -N, UP, U * k * .18), CREAM_, plain=True)
    G.add("ao_paint", bx(0, W, -DEEP, -DEEP + .18, b, b + .9), CREAM_, plain=True); G.add("ao_paint", quad(at(0, 0, b + .1), at(W, 0, b + .1), at(W, -DEEP, b + .1), at(0, -DEEP, b + .1)), (120, 122, 118), plain=True)
    arch = lambda u0, u1, h0, r, n=.0: [beam(at(u0 + (u1 - u0) * v, n, b + h0 + r * float(arc(v))), at(u0 + (u1 - u0) * w, n, b + h0 + r * float(arc(w))), .1, .16) for v, w in zip(np.linspace(0, 1, 11)[:-1], np.linspace(0, 1, 11)[1:])]
    G.add("ao_paint", arch(1.45, 4.2, .84, .33) + arch(13.0, 15.6, .97, .36) + [beam(at(u, -DEEP * v, side(v)), at(u, -DEEP * w, side(w)), .16, .1) for u in (0, W) for v, w in zip(np.linspace(0, 1, 11)[:-1], np.linspace(0, 1, 11)[1:])], GREEN, plain=True)
    for u, n in ((.2, 0), (1.35, 0), (4.3, 0), (12.9, 0), (15.75, 0), (W - .15, 0), (W - .15, -DEEP + .15), (.15, -DEEP + .15)): G.add("ao_paint", [bx(u - .17, u + .17, n - .17, n + .19, b - .05, b + 1.05), bx(u - .24, u + .24, n - .24, n + .26, b + 1.05, b + 1.13), bx(u - .33, u + .33, n - .33, n + .35, b + 1.13, b + 1.25)], GREEN, plain=True)
    G.add("ao_paint", [bx(7.35, 10.25, -.5, .4, b + 2.42, b + 2.56), bx(7.55, 10.05, -.35, .22, b + 2.32, b + 2.42)], GREEN, plain=True); G.add("ao_paint", [bx(u, u + .09, 0, .3, b + 2.12, b + 2.32) for u in np.arange(7.75, 9.9, .28)], CREAM_, plain=True)
    G.add("ao_paint", bx(9.3, 11.2, -1.7, -.25, b, b + 1.75), CREAM_, plain=True)
    c = at(8.85, .05, b + 1.42); a = np.linspace(0, 2 * math.pi, 29); ring = lambda r, o: c + U * r * np.sin(a)[:, None] + UP * r * np.cos(a)[:, None] + N * o; f = ring(.58, .03); G.add("ao_paint", np.stack([np.repeat((c + N * .03)[None], 28, 0), f[:-1], f[1:]], 1), (236, 236, 230), plain=True)
    p, q = ring(.58, .07), ring(.72, .07); G.add("ao_paint", [grid(np.stack([p, q])), grid(np.stack([q, ring(.74, -.05)])), grid(np.stack([p, f]))], GREEN, plain=True)
    ray = lambda t, r0, r1, w, o: beam(c + (U * math.sin(t) + UP * math.cos(t)) * r0 + N * o, c + (U * math.sin(t) + UP * math.cos(t)) * r1 + N * o, w, .01)
    G.add("ao_paint", [ray(math.pi * i / 6, .4, .54, .05, .045) for i in range(12)] + [ray(math.radians(-32), -.1, .34, .05, .055), ray(math.radians(140), -.1, .46, .035, .06)], (34, 34, 36), plain=True)
    # the vane
    c = at(8.9, 0, b + 2.56); s = lambda h, v: c + UP * h + U * v; G.add("ao_steel", [beam(c, s(2.3, 0), .06), beam(s(1.25, -.65), s(1.25, .75), .05)] , (60, 54, 44)); a = np.linspace(0, math.pi, 7); G.add("ao_paint", [tube(c + UP * (.62 - .22 * math.cos(t0)), c + UP * (.62 - .22 * math.cos(t1)), .22 * math.sin(t0) + .005, .22 * math.sin(t1) + .005, 10) for t0, t1 in zip(a[:-1], a[1:])], (206, 158, 62), plain=True)
    flat = lambda q: G.add("ao_paint", plate(q, c - N * .02, U, UP, N * .04), (206, 158, 62), plain=True); flat([(-1.0, 1.25), (-.62, 1.08), (-.62, 1.42)]); flat([(.35, 1.0), (.5, .9), (1.0, .9), (.92, 1.08), (1.02, 1.25), (.92, 1.42), (1.0, 1.6), (.5, 1.6), (.35, 1.5)]); flat([(0, 2.5), (-.14, 2.1), (.14, 2.1)]); flat([(0, 1.4), (-.13, 1.25), (0, 1.1), (.13, 1.25)])
    # lamps on arms over the board, the two poles with the flags hanging
    for u in (.7, 4.6, 10.9, 13.0, 16.4): G.add("ao_steel", [beam(at(u, 0, b + .9), at(u, .1, b + 1.45), .05), beam(at(u, .1, b + 1.45), at(u, 2.2, b + 1.35), .05), box(at(u, 2.35, b + 1.28), U * .2, UP * .07, N * .22)], (72, 74, 72))
    for u, n, cs in ((1.35, -.4, ((22, 116, 92), (42, 92, 168), (22, 116, 92))), (W - .5, -1.6, ((28, 26, 28), (222, 178, 40), (182, 34, 38)))):
        p = at(u, n, b); G.add("ao_steel", tube(p, p + UP * 4.3, .05, .035, n=8), (222, 222, 220)); w = lambda i, h: p + U * (-.03 - .11 * i + .04 * math.sin(h * 2 + i)) + N * .1 * math.sin(i * 2.2 + h) + UP * h      # limp cloth: folds beside the pole
        for j, col in enumerate(cs): h = np.linspace(4.1 - .62 * j, 4.1 - .62 * (j + 1), 4); G.add("ao_paint", grid(np.array([[w(i, y - .05 * i) for y in h] for i in range(5)])), col, plain=True)


def verandah(G):
    """the bar's verandah under the board: a low rust-red roof, green posts, cream arches of slats, the red sign, the paling front, the brick foot of the building"""
    D, a, e = 2.45, .12, 7.35; pst = np.linspace(a, W - a, 8); by = lambda n0, n1, u0, u1: (u0, u1, n0, n1)
    G.add("ao_paint", grid(np.array([[at(u, n, y) for n, y in ((0, Y0 - .02), (D + .35, e + .12))] for u in (-.35, W + .35)])), (112, 60, 52), plain=True); G.add("ao_paint", grid(np.array([[at(u, n, y - .06) for n, y in ((0, Y0 - .02), (D + .33, e + .12))] for u in (-.35, W + .35)])), (120, 134, 112), plain=True)
    G.add("ao_paint", [beam(at(u, 0, Y0 + .02), at(u, D + .33, e + .15), .035) for u in np.arange(-.3, W + .4, .45)], (96, 50, 44), plain=True)
    G.add("ao_paint", [bx(-.4, W + .4, D + .33, D + .45, e - .02, e + .12)], (62, 70, 60), plain=True); G.add("ao_paint", [bx(a - .08, W - a + .08, D - .06, D + .06, e - .25, e - .02)] + [bx(u - .06, u + .06, 0, D, e - .25, e - .02) for u in (a, W - a)] + [bx(u - .08, u + .08, D - .08, D + .08, GR, e) for u in pst] + [bx(u, u + .06, D + .05, D + .3, e - .06, e + .06) for u in np.arange(.2, W, .55)], GREEN, plain=True)
    # the arches: a cream bow in each bay, slats from it up to the beam
    def bay(P, T, w):
        q = np.linspace(.09, w - .09, 13); y = lambda s: 6.45 + .5 * math.sqrt(max(1 - ((s - w / 2) / (w / 2 - .05)) ** 2, 0)); f = lambda s, h: P + T * s + UP * h
        G.add("ao_paint", [quad(f(s, y(s)), f(t, y(t)), f(t, y(t) + .09), f(s, y(s) + .09)) for s, t in zip(q[:-1], q[1:])] + [quad(f(s - .03, y(s) + .08), f(s + .03, y(s) + .08), f(s + .03, e - .25), f(s - .03, e - .25)) for s in np.arange(.14, w - .1, .125) if e - .25 - y(s) > .12], CREAM_, plain=True)
    for u0, u1 in zip(pst[:-1], pst[1:]): bay(at(u0, D, 0), U, u1 - u0)
    for u in (a, W - a): bay(at(u, D, 0), -N, D)
    G.add("ao_paint", bx(.02, W - .02, D + .08, D + .13, 5.72, 6.52), (198, 40, 42), plain=True); n = D + .13; X = lambda x: W * (x - 183) / 525; Y = lambda y: 6.52 - (y - 457) * .8 / 25
    text(G, "WEST END DRAUGHT", X(273), X(532), Y(480.5), Y(463), n, (244, 242, 238), "C:/Windows/Fonts/ariblk.ttf", .16)
    for x in (197, 646):
        o = [(X(x), Y(464.5)), (X(x + 6), Y(462)), (X(x + 25), Y(459)), (X(x + 44), Y(462)), (X(x + 50), Y(464.5)), (X(x + 49), Y(478)), (X(x + 25), Y(481.5)), (X(x + 1), Y(478))]; g = Polygon(o); m = Y(470)
        for h, c, k in ((g.buffer(.02), (240, 238, 234), .01), (g.buffer(-.02).intersection(shapely.box(0, m, 99, 99)), (190, 36, 40), .016), (g.buffer(-.02).intersection(shapely.box(0, 0, 99, m)), (28, 28, 30), .016)): G.add("ao_paint", sheet(h, at(0, n + k, 0), U, UP), c, plain=True)
        text(G, "WEST", X(x + 13), X(x + 37), Y(469), Y(462), n, (244, 242, 238), "C:/Windows/Fonts/ariblk.ttf"); text(G, "END", X(x + 15), X(x + 36), Y(478.5), Y(471), n, (244, 242, 238), "C:/Windows/Fonts/ariblk.ttf")
    text(G, "BORN IN 1859", X(563), X(612), Y(464.5), Y(461), n, (244, 242, 238)); text(G, "S", X(572), X(578), Y(479), Y(471.5), n, (244, 242, 238)); text(G, "A", X(598), X(604), Y(479), Y(471.5), n, (244, 242, 238)); G.add("ao_paint", sheet([(X(580), Y(470)), (X(595), Y(470)), (X(595), Y(480)), (X(592), Y(478)), (X(590), Y(475.5)), (X(580), Y(474.5))], at(0, n + .02, 0), U, UP), (244, 242, 238), plain=True)
    G.add("ao_paint", [quad(at(u, D + .03, GR + .1), at(u + .07, D + .03, GR + .1), at(u + .07, D + .03, 5.6), at(u, D + .03, 5.6)) for u in np.arange(.22, W - .25, .135)], (150, 164, 146), plain=True); G.add("ao_paint", [bx(a, W - a, D - .04, D + .02, y, y + .1) for y in (GR + .22, 5.35)] + [bx(a, W - a, D - .06, D + .09, 5.6, 5.68)], GREEN, plain=True)
    # the brick foot: a window in its side, the bar's dark opening behind the palings
    G.add("ao_brick", [quad(at(0, 0, GR - .1), at(W, 0, GR - .1), at(W, 0, Y0), at(0, 0, Y0)), quad(at(0, -DEEP, GR - .1), at(W, -DEEP, GR - .1), at(W, -DEEP, Y0), at(0, -DEEP, Y0))], (176, 106, 84)); w0, w1 = 1.05, 2.3
    for u, k in ((W, 1), (0, -1)):
        P = lambda d, y, o=0.: at(u + k * o, -d, y); G.add("ao_brick", [quad(P(p, y0), P(q, y0), P(q, y1), P(p, y1)) for p, q, y0, y1 in ((0, w0, GR - .1, Y0), (w1, DEEP, GR - .1, Y0), (w0, w1, GR - .1, 6.5), (w0, w1, 7.2, Y0))], (176, 106, 84)); G.add("ao_paint", quad(P(w0, 6.5, -.12), P(w1, 6.5, -.12), P(w1, 7.2, -.12), P(w0, 7.2, -.12)), (24, 26, 28), plain=True); G.add("ao_paint", [beam(P(s, 6.5), P(s, 7.2), .09) for s in (w0, (w0 + w1) / 2, w1)] + [beam(P(w0, y), P(w1, y), .09) for y in (6.5, 7.2)] + [beam(P(w0, y, -.05), P(w1, y, -.05), .02, .06) for y in np.arange(6.6, 7.15, .13)], CREAM_, plain=True)
    G.add("ao_paint", [bx(.9, W - .9, .02, .06, 5.2, 7.0)], (34, 34, 34), plain=True); G.add("ao_paint", bx(.5, W - .5, 1.2, 1.7, GR, 5.25), (92, 74, 58), plain=True)
    # the hand rail along the ramp in front
    s = np.linspace(.6, W - .8, 9); G.add("ao_steel", [beam(at(u, D + 1.15, GR), at(u, D + 1.15, GR + 1.05), .05) for u in s] + [beam(at(p, D + 1.15, GR + 1.05), at(q, D + 1.15, GR + 1.05), .05) for p, q in zip(s[:-1], s[1:])], (96, 108, 98))


def scoreboard(G):
    for p in G.k.find("ao_hill"):          # the first model's one goes
        c = p.V.mean(1) - np.array([15.23, 0, -120.91]); t = np.array([.850, 0, .527]); n = np.array([-.527, 0, .850]); a, b = c @ t, c @ n; p.keep &= ~((a > -3) & (a < 23.6) & (b > -9.4) & (b < 3.9) & (p.V[..., 1].max(1) > 4.35))
    face(G); cornice(G); verandah(G); win = [(1.12, 2.45, 14.35, 15.1), (1.12, 2.45, 10.7, 11.4)]; A = at(W, 0, 0)
    boards(G, A, -N, U, DEEP, win); boards(G, at(0, 0, 0), -N, -U, DEEP, win); boards(G, at(0, -DEEP, 0), U, -N, W, []); G.add("ao_paint", [beam(at(u, n, Y0), at(u, n, Y1), .13) for u in (0, W) for n in (0, -DEEP)], CREAM_, plain=True)
    G.add("ao_paint", [beam(at(u, -DEEP, 10.9), at(u, -DEEP - 6.0, GR), .2, .26) for u in (.12, 5.8, 11.5, W - .12)], (206, 192, 154), plain=True)
    # the dark ribbed wall and the hut beside the brick foot
    for u0, u1, n0, n1, h in ((W + .05, W + 4.4, -6.2, -3.2, 7.45), (W + 2.2, W + 4.0, -3.2, -1.9, 7.55)): G.add("ao_paint", bx(u0, u1, n0, n1, GR - .1, h), (74, 76, 78), plain=True); G.add("ao_paint", [bx(u0 - .02, u1 + .02, n0 - .02, n1 + .02, y, y + .04) for y in np.arange(GR + .1, h, .2)], (92, 94, 96), plain=True)


def screen(G):
    """the big screen on two pairs of dark columns, two flag poles behind it"""
    c = np.array([-1.65, 0, -119.0]); t = math.radians(-11.3); u = np.array([math.cos(t), 0, math.sin(t)]); n = np.array([-u[2], 0, u[0]]); h = 8.35; y0, y1 = 7.35, 16.85
    G.add("ao_steel", box(c - n * .2 + UP * (y0 + y1) / 2, u * h, UP * (y1 - y0) / 2, n * .19), (42, 42, 44)); G.add("scoreboard", plate([(-h + .12, y0 + .12), (h - .12, y0 + .12), (h - .12, y1 - .12), (-h + .12, y1 - .12)], c + n * .02, u, UP, -n * .05), (24, 30, 74))
    for x in (-4.6, 5.55): G.add("ao_steel", [beam(c + u * x - n * .5 + UP * 4.1, c + u * x - n * .5 + UP * (y0 + .1), .34), beam(c + u * (x + 1.0) - n * 1.9 + UP * 4.1, c + u * (x + .75) - n * .7 + UP * 9.6, .3), beam(c + u * x - n * .5 + UP * 5.1, c + u * (x + 1.0) - n * 1.8 + UP * 4.6, .16), box(c + u * x - n * .5 + UP * 4.14, u * .4, UP * .05, n * .4), box(c + u * (x + 1.0) - n * 1.9 + UP * 4.14, u * .4, UP * .05, n * .4)], (52, 52, 54))
    for x in (-5.1, 5.6): G.add("ao_steel", [tube(c + u * x - n * .7 + UP * y1, c + u * x - n * .7 + UP * (y1 + 4.3), .05, .035, n=8), ], (206, 206, 204)); G.add("ao_steel", box(c + u * x - n * .3 + UP * (y1 + .3), u * .55, UP * .12, n * .25), (60, 60, 62))
