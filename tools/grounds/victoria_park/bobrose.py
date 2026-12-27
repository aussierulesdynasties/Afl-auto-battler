"""The Bob Rose Stand: the glass front box over the deck, the black upper storeys, brick ends, the old terrace steps and the white wall before them.
u runs along the canopy's front edge from the Sherrin end, v back from it (parts.B); heights and places off photographs 5, 35, 41, 66, 67 and 90."""
from parts import *
from field import D as TD
NB = np.array([.628, .778]); W6 = 5.95; UE = 30.3      # toward the field; the upper storeys' front; the Ryder end
b3 = lambda u, v, y: (lambda p: np.array([p[0], y, p[1]]))(B(u, v))
BF = [(-58.3, -35.5), (-50.8, -44.2), (-53.0, -44.6), (-40.3, -54.0), (-40.2, -52.0), (-30.5, -57.2)]      # the white wall
HATCH = [B(u, v) for u, v in ((14.3, -5.3), (18.0, -5.4), (18.0, -9.2), (14.3, -9.1))]
Q = np.array([(-58.3, -35.5), (-51.9, -43.6), (-40.5, -52.6), (-30.5, -57.2)])      # the old steps run along this line, each a stride behind the last
QV = np.array([(-8.2, -9.6), (-7.1, -7.0), (-5.3, -8.6), (-4.45, -8.8)]); QV = QV / np.array([12.4, 9.7, 9.8, 9.8])[:, None]
def terr(d): return Q + QV * d
STEP, RISE, FOOT = .95, .19, 1.55


def gutter(k, u0, u1, v, y, m="vp_black"): k.add(m, beam(b3(u0, v, y), b3(u1, v, y), .16, .16), node="bobrose")


def build(k, Z):
    k.node = "bobrose"; r = np.array([BU[0], 0, BU[1]]); o = np.array([NB[0], 0, NB[1]])
    # ------------ the front box: soffit, black sill, two bands of glass, black head, ribbed roof
    ys = lambda v: 1.0 * np.clip((v - .15) / 5.8, 0, 1) * 1.62      # how far floor, glass and roof have risen v metres back
    for u, s in ((0.2, -1), (UE - .15, 1)):      # the raking ends
        P = [(.12, 6.14), (.12, 6.79), (W6, 6.79 + 1.62), (W6, 6.14 + 1.62)]; k.put("vp_black", quad(*[b3(u, v, y) for v, y in P])); k.put("vp_black", quad(b3(u, .12, 9.6), b3(u, W6, 11.25), b3(u, W6, 12.75), b3(u, .12, 10.5)))
        k.put("vp_glass", quad(b3(u - s * .06, .12, 6.79), b3(u - s * .06, W6, 8.41), b3(u - s * .06, W6, 11.25), b3(u - s * .06, .12, 9.6)), node="glass")
        for a, c in ((6.79, 8.41), (7.5, 9.12), (9.6, 11.25)): k.add("vp_blind", beam(b3(u, .12, a), b3(u, W6, c), .05, .06), node="frames")
        for v in (.12, 2.0, 3.95): k.add("vp_mullion", beam(b3(u, v, 6.79 + ys(v)), b3(u, v, 9.6 + ys(v)), .03, .05, r), node="frames")
        k.add("vp_black", pipe([b3(u + s * .1, -.2, 10.45), b3(u + s * .1, -.05, 9.9), b3(u + s * .1, -.05, 6.4), b3(u + s * .1, .25, 6.0), b3(u + s * .1, 2.6, 6.0), b3(u + s * .1, 2.75, 4.2)], .07, n=8))
    k.put("vp_dark", quad(b3(.2, .12, 6.14), b3(UE - .15, .12, 6.14), b3(UE - .15, W6, 7.76), b3(.2, W6, 7.76)))
    f0, f1 = B(.2, .12), B(UE - .15, .12); L = UE - .35
    k.wall("vp_black", f0, f1, 6.14, 6.79); k.wall("vp_black", f0, f1, 9.6, 10.55); k.wall("vp_glass", B(.2, .2), B(UE - .15, .2), 6.79, 9.6, node="glass")
    for y, h in ((6.80, .06), (7.48, .09), (9.6, .05)): k.add("vp_blind", beam(b3(.2, .1, y), b3(UE - .15, .1, y), .05, h), node="frames")
    for i in range(1, 23): u = .2 + L * i / 23; k.add("vp_mullion", beam(b3(u, .13, 6.8), b3(u, .13, 9.6), .025, .05, o), node="frames")
    for u, m in ((10.05, .12), (19.35, .7), (19.95, .06)): k.add("vp_blind", beam(b3(u, .14, 7.5), b3(u, .14, 9.58), m, .03, o), node="frames")
    for i in range(5): u = 10.7 + i * 1.72; k.add("vp_blind", box(b3(u + .85, .15, 9.38 - .04 * (i % 2)), r * .83, UP * (.2 + .05 * (i % 3)), o * .01), node="frames")
    # the painted score line and its grey apron
    k.add("vp_black", box(b3(14.92, .02, 7.31), r * 7.68, UP * .18, o * .06)); k.add("vp_blackpanel", box(b3(14.92, .02, 6.865), r * 7.68, UP * .265, o * .07))
    for t, u in (("TIME", 7.95), ("GOALS", 9.3), ("BEHINDS", 10.25), ("TOTAL", 11.3), ("HOME", 13.75), ("VISITORS", 17.95), ("GOALS", 20.3), ("BEHINDS", 21.25), ("TOTAL", 22.3)):
        k.sign("vp_w_" + t.lower(), words(t, (238, 240, 242), squash=.72, font="arialbd.ttf"), b3(u, -.05, 7.32), r, .22)
    k.sign("vp_w_name", words("BOB  ROSE  STAND", (238, 240, 242), font="arialbd.ttf", px=120), b3(15.02, .06, 6.35), r, .44, w=4.6)
    for u in (5.2, 15.05, 25.0):
        k.add("vp_plinth", box(b3(u, .08, 10.12), r * .48, UP * .25, o * .03))
        for i in range(5): k.add("vp_steeldark", box(b3(u, .04, 9.94 + .09 * i), r * .43, UP * .022, o * .02))
    for u in (2.2, 26.1): k.add("vp_plinth", box(b3(u, .0, 10.16), r * .19, UP * .12, o * .08))
    k.put("vp_beige", quad(b3(-.05, -.35, 10.62), b3(30.35, -.35, 10.62), b3(30.35, W6, 12.72), b3(-.05, W6, 12.72)), uv=np.array([[[0, 6.6], [30.4, 6.6], [30.4, 0]], [[0, 6.6], [30.4, 0], [0, 0]]]) / 1.52); k.put("vp_dark", quad(b3(-.05, -.35, 10.5), b3(30.35, -.35, 10.5), b3(30.35, .2, 10.55), b3(-.05, .2, 10.55)))
    gutter(k, -.1, 30.4, -.38, 10.52); k.add("vp_black", beam(b3(.3, -.02, 9.72), b3(30, -.02, 9.72), .06, .06))
    for u in (0, 30.3): k.add("vp_black", beam(b3(u, -.35, 10.58), b3(u, W6, 12.68), .1, .2))
    # ------------ the ground floor under it, behind the deck
    H = [(1.5, 5.2, 4.75, 6.6, "vp_glass", 3), (8.2, 9.9, 4.05, 6.5, "vp_glass", 4), (10.4, 20.1, 4.35, 6.9, "vp_glass", 4)]
    openwall(k, "vp_brick_dk", B(0, W6), B(UE, W6), [(0, 2.2), (UE, 2.2), (UE, 8.5), (0, 8.5)], H, NB)
    for a, c in ((5.9, 7.7), (20.5, 22.4), (22.9, 24.6)): k.add("vp_black", box(b3((a + c) / 2, W6 - .06, 5.4), r * (c - a) / 2, UP * 1.4, o * .05))
    k.put("vp_plinth", quad(b3(10.4, W6 - .02, 4.35), b3(20.1, W6 - .02, 4.35), b3(20.1, W6 - .02, 4.9), b3(10.4, W6 - .02, 4.9)))
    for u in (.9, 7.7, 14.6, 21.4, 29.2): k.add("vp_black", box(b3(u, 2.75, 5.2), r * .16, UP * 2.1, o * .16))
    k.put("vp_lawn", quad(b3(.3, .45, 4.0), b3(30.9, .45, 4.0), b3(30.9, W6, 4.0), b3(.3, W6, 4.0))); k.wall("vp_timber_grey", B(.3, .4), B(30.9, .4), 3.15, 4.02); k.wall("vp_timber_grey", B(.3, .4), B(.3, W6), 3.15, 4.02); k.wall("vp_timber_grey", B(30.9, .4), B(30.9, 3.2), 3.15, 4.02)
    k.rail([b3(.35, 4.6, 4.0), b3(.35, .5, 4.0), b3(30.85, .5, 4.0), b3(30.85, 3.0, 4.0)], 1.08, gap=1.75, bars=.13)
    for u in (10.6, 12.2, 15.7, 18.9): k.add("vp_blueseat", box(b3(u, 4.9, 4.42), r * .4, UP * .4, o * .25), node="bluetips")
    # ------------ the black upper storeys: real openings, white frames, blinds part way down
    rnd = np.random.default_rng(4); UW = [(1.0, 5.4, 13.35, 15.25), (5.82, 10.18, 13.35, 15.25), (10.68, 15.0, 13.35, 15.25)]; RW = [(a, c, y0, y1) for a, c in ((15.56, 19.96), (20.4, 24.82), (25.32, 29.7)) for y0, y1 in ((13.42, 15.42), (15.97, 17.88))]
    for h in UW + RW: openwall(k, "vp_black", B(0, W6), B(UE, W6), [(h[0] - .001, h[2] - .001), (h[0], h[2] - .001), (h[0], h[2])], [h + ("vp_glass", 3)], NB)
    openwall(k, "vp_black", B(0, W6), B(UE, W6), [(0, 8.4), (UE, 8.4), (UE, 18.55), (15.12, 18.55), (15.12, 15.8), (0, 15.8)], [h + (None,) for h in UW + RW], NB, depth=.02)
    for i, (a, c, y0, y1) in enumerate(UW + RW):
        for j in range(3):
            w = (c - a) / 3; f = [0, .3, .62, .85, .9, .9][int(rnd.integers(0, 6))] if i not in (0, 7) else [.15, .1, .2][j]
            if f: k.add("vp_blind", box(b3(a + w * (j + .5), W6 + .125, y1 - (y1 - y0) * f / 2), r * (w / 2 - .03), UP * (y1 - y0) * f / 2, o * .008), node="frames")
    k.add("vp_black", pipe([b3(15.12, W6 - .1, 18.4), b3(15.12, W6 - .1, 13.0), b3(14.4, W6 - .1, 12.8)], .07, n=8))
    # its roofs: silver ribs up to the ridge, the flat between, the long white roof behind
    sheet = lambda m, u0, u1, P: [k.put(m, quad(b3(u0, *p), b3(u1, *p), b3(u1, *q), b3(u0, *q)), uv=np.array([[[u0, p[0]], [u1, p[0]], [u1, q[0]]], [[u0, p[0]], [u1, q[0]], [u0, q[0]]]]) / k.size[m]) for p, q in zip(P[:-1], P[1:])]
    sheet("vp_sheet", .02, 15.1, [(W6 - .3, 15.82), (9.3, 17.12), (14.5, 16.6)]); sheet("vp_sheet", 15.0, UE + .1, [(W6 - .3, 18.55), (9.3, 19.8), (11.3, 19.8)]); sheet("vp_bluesheet", 15.0, UE + .1, [(11.3, 19.8), (12.9, 17.56)])
    sheet("vp_sheet", 15.0, UE + .1, [(12.9, 17.56), (29.1, 17.8)]); sheet("vp_sheet", 0, 15.0, [(20.1, 17.65), (29.1, 17.8)]); sheet("vp_plinth", 7.4, 15.0, [(14.5, 16.6), (20.1, 16.62)])
    gutter(k, -.2, 15.2, W6 - .32, 15.75); gutter(k, 14.95, UE + .2, W6 - .32, 18.48); k.put("vp_black", quad(b3(15.05, W6, 15.8), b3(15.05, 9.3, 17.1), b3(15.05, 9.3, 19.75), b3(15.05, W6, 18.5))); k.put("vp_black", np.concatenate([quad(b3(15.05, 9.3, 17.1), b3(15.05, 14.5, 16.6), b3(15.05, 12.9, 17.56), b3(15.05, 11.3, 19.78)), [[b3(15.05, 9.3, 17.1), b3(15.05, 11.3, 19.78), b3(15.05, 9.3, 19.75)]]]))
    k.wall("vp_plinth", B(7.4, 20.1), B(15, 20.1), 16.6, 17.66)
    # brick tower, masts, plant, the walkway rail
    for a, c in (((0.05, 14.5), (7.4, 14.5)), ((7.4, 14.5), (7.4, 20.1)), ((7.4, 20.1), (.05, 20.1))): k.wall("vp_brick_dk", B(*a), B(*c), 15.5, 20.05)
    k.put("vp_conc_old", quad(b3(-.05, 14.4, 20.08), b3(7.5, 14.4, 20.08), b3(7.5, 20.2, 20.08), b3(-.05, 20.2, 20.08))); k.add("vp_black", box(b3(6.0, 13.9, 17.4), r * 1.05, UP * .75, o * .5)); k.add("vp_white", tube(b3(.55, 14.42, 17), b3(.55, 14.42, 19.6), .05, n=8))
    for u, v, h in ((5.2, 15, 3.0), (5.5, 15.6, 2.2), (4.9, 15.4, 1.9), (3.2, 17, 1.2)): k.add("vp_galv", tube(b3(u, v, 20), b3(u, v, 20 + h), .025, n=6), node="plant")
    for w in (0, .35): k.add("vp_galv", pipe([b3(4.4, 14.0 - w, 19.3), b3(4.9, 14.0 - w, 19.75), b3(8.2, 14.0 - w, 19.75), b3(8.6, 14.0 - w, 19.3), b3(8.6, 14.0 - w, 17.0)], .06, n=6), node="plant")
    for u in (6.3, 7.4, 8.6): k.add("vp_galv", tube(b3(u, 13.7, 17), b3(u, 13.7, 20.2), .04, n=6), node="plant")
    c = b3(10.5, 16.7, 18.2); k.add("vp_plinth", np.concatenate([box(c, r * 1.05, UP * 1.2, o * 2.3), *[box(b3(10.5 + s, 16.7 + t, 16.8), r * .06, UP * .22, o * .06) for s in (-.9, .9) for t in (-2, 0, 2)]]), node="plant")
    for i in range(4):
        for s in (-.52, .52): q = b3(10.5 + s, 16.7 - 1.72 + i * 1.15, 19.42); k.add("vp_steeldark", tube(q - UP * .02, q + UP * .10, .44, n=12), node="plant")
    k.put("vp_steeldark", quad(b3(9.6, 14.37, 17.3), b3(11.4, 14.37, 17.3), b3(11.4, 14.37, 18.1), b3(9.6, 14.37, 18.1)), node="plant")
    for u, v in ((12.6, 16), (13.4, 17.6), (12.9, 19)): k.add("vp_plinth", box(b3(u, v, 17.1), r * .5, UP * .5, o * .4), node="plant")
    k.rail([b3(6.9, 9.6, 17.1), b3(15.0, 9.6, 17.1)], 1.0, gap=2.4, node="plant"); k.add("vp_galv", np.concatenate([tube(b3(.6, 7.6, 16.5), b3(.6, 7.6, 18.0), .02, n=5), tube(b3(-.6, 7.6, 17.9), b3(1.8, 7.6, 17.9), .012, n=4), *[tube(b3(u, 7.3, 17.9), b3(u, 7.9, 17.9), .008, n=4) for u in (-.4, .1, .6, 1.1, 1.5)]]), node="plant")
    # ------------ the Ryder end: a strip of orange brick, then black sheet, brick at the bottom
    rt = [(29.0, 17.8), (12.9, 17.56), (11.3, 19.78), (9.25, 19.78)]; en = np.array(BU)
    openwall(k, "vp_brick_or", B(UE, W6), B(UE, 9.25), [(0, -1.6), (3.3, -1.6), (3.3, 19.75), (0, 18.5)], [(.3, 1.35, 16.7, 18.35, "vp_glass"), *[(.3, 2.15, y, y + .57, "vp_dark", 4) for y in (11.25, 8.45, 5.68, 2.75)]], en, frame="vp_steeldark", fw=.03)
    w = lambda v: v - 9.25
    openwall(k, "vp_clad", B(UE, 9.25), B(UE, 29.0), [(0, 3.55), (w(29), 3.55), *[(w(v), y) for v, y in rt]], [(w(10.1), w(15.25), 10.2, 11.45, "vp_blind", 4, 2), (w(18.0), w(21.9), 10.2, 11.55, "vp_blind", 6, 2), (w(23.3), w(27.4), 10.95, 11.6, "vp_glass", 6), (w(10.1), w(15.3), 5.4, 7.65, "vp_blind", 4)], en, depth=.07)
    k.wall("vp_brick_or", B(UE - .06, 9.25), B(UE - .06, 29), -1.6, 3.55)
    for y in (13.6, 16.6, 11.75, 9.4, 7.8, 5.3): k.add("vp_steeldark", beam(b3(UE + .015, 9.3, y), b3(UE + .015, 29, y), .03, .035 if y != 13.6 else .08))
    k.add("vp_black", np.concatenate([tube(b3(UE + .12, 6.05, -1), b3(UE + .12, 6.05, 18.2), .08, n=8), tube(b3(UE + .12, 6.05, 18.1), b3(UE + .12, 6.05, 18.5), .17, .2, n=8), *[tube(b3(UE + .1, v, 3.6), b3(UE + .1, v, 17.1), .07, n=8) for v in (28.3, 28.6)], box(b3(UE + .15, 28.4, 17.2), en3(BW) * .3, UP * .25, r * .12), box(b3(UE + .02, 10.6, .75), en3(BW) * 1.15, UP * 1.2, r * .03)]))
    A = [B(UE, 13.2), B(33.3, 13.2), B(33.3, 20.6), B(UE, 20.6)]
    for a, c in zip(A[:-1], A[1:]): k.wall("vp_brick_or", a, c, -1.7, 2.75)
    k.floor("vp_roof", Polygon([B(UE, 13.1), B(33.4, 13.1), B(33.4, 20.7), B(UE, 20.7)]), 2.8); k.add("vp_plinth", beam(b3(33.35, 13.1, 2.72), b3(33.35, 20.7, 2.72), .1, .16))
    for v in (14.6, 17.5):
        k.add("vp_white", box(b3(33.5, v, .55), en3(BW) * .42, UP * .3, r * .15)); q = b3(33.66, v - .08, .55); k.add("vp_steeldark", tube(q, q + r * .02, .2, n=12))
    for v in (21.9, 24.4): q = b3(31.9, v, -1.2); k.add("vp_blackpanel", np.concatenate([tube(q, q + UP * 3.5, 1.2, n=16), tube(q + UP * 3.5, q + UP * 3.8, 1.2, .3, n=16)]))
    # ------------ the Sherrin end: red brick, then white ribbed sheet over black brick; the street face of black and white panels
    we = -en; openwall(k, "vp_brick_dk", B(0, W6), B(0, 20.1), [(0, -1.4), (14.15, -1.4), (14.15, 20.05), (8.55, 20.05), (8.55, 16.6), (3.35, 17.1), (0, 15.75)], [(2.6, 3.1, 9.2, 9.6, "vp_plinth"), (9.6, 10.4, 12.6, 13.5, "vp_dark"), (9.6, 10.4, 7.2, 8.1, "vp_dark")], we, frame=None)
    for v in (6.4, 9.6, 13.2): k.add("vp_black" if v < 7 else "vp_brick_dk", tube(b3(-.1, v, 0), b3(-.1, v, 15.3 if v < 7 else 11), .07, n=8))
    openwall(k, "vp_sheet", B(0, 20.1), B(0, 29), [(0, 4.2), (8.9, 4.2), (8.9, 17.8), (0, 17.65)], [(.15, .75, 5.0, 16.5, "vp_glass", 1, 6), *[(1.3, 3.3, y, y + 1.4, "vp_glass", 3) for y in (13.4, 9.3, 5.2)]], we); k.wall("vp_blackpanel", B(.06, 20.1), B(.06, 29), -1.4, 4.2); k.add("vp_white", box(b3(-.06, 26.2, 9.0), en3(BW) * 2.5, UP * 2.6, r * .04)); k.add("vp_white", box(b3(-.06, 26.6, 15.2), en3(BW) * 1.6, UP * 1.2, r * .04))
    k.P("vp_street", tex=street(), size=1.0, rough=.45); k.add("vp_street", quad(b3(0, 29, 3.6), b3(UE, 29, 3.6), b3(UE, 29, 17.8), b3(0, 29, 17.7)), np.array([[[0, 1], [2, 1], [2, 0]], [[0, 1], [2, 0], [0, 0]]], float), "bobrose"); k.wall("vp_blackpanel", B(0, 28.9), B(UE, 28.9), -1.6, 3.6); k.add("vp_white", beam(b3(-.1, 29.1, 17.75), b3(UE + .1, 29.1, 17.8), .1, .2))
    for u in (3, 8, 13, 18, 23, 28): k.add("vp_glass", box(b3(u, 28.95, .9), r * 1.3, UP * .9, o * .1), node="glass"); k.add("vp_black", box(b3(u + 2.3, 29.1, 1), r * .22, UP * 2.6, o * .25))
    # ------------ the old steps before it, their yellow aisle, and what closes them in
    deck = Polygon([B(.3, .4), B(30.9, .4), B(30.9, 30), B(.3, 30)]); n = 13
    for j in range(n):
        a, c, y = terr(j * STEP), terr((j + 1) * STEP), FOOT + RISE * j; k.floor("vp_conc_old", Polygon([*a, *c[::-1]]).buffer(0).difference(deck), y, "terraces")
        for q in lines(LineString(c).difference(deck)):
            for p, t in zip(q[:-1], q[1:]): k.wall("vp_conc_old", p, t, y, y + RISE, "terraces")
        if 4 <= j < 12:
            p, t = c[0], c[0] + (c[1] - c[0]) / np.hypot(*(c[1] - c[0])) * 2.2; g = np.array([*(p - t)[::-1]]) * [-1, 1]; g = g / np.hypot(*g) * .09; g = g if g @ BW < 0 else -g; y1 = y + RISE + .006; k.put("vp_yellow", quad([p[0], y1, p[1]], [t[0], y1, t[1]], [t[0] - g[0], y1, t[1] - g[1]], [p[0] - g[0], y1, p[1] - g[1]]), node="lines")
    e = terr(n * STEP); k.floor("vp_path", Polygon([e[0], e[1], B(.3, W6), B(-.0, W6), B(-.3, 12), B(-3.6, 11)]).buffer(0).difference(deck), FOOT + RISE * n, "terraces"); k.wall("vp_oldwall", B(-3.6, 11), B(0, 12), 0, FOOT + RISE * n + .9, "terraces")
    # the white wall: three lengths, the middle one set back and taller, then up beside the Ryder Stand
    for i, (y, w) in enumerate(((2.92, .22), (3.2, .22), (3.22, .22), (3.2, .22), (2.95, .22))): k.block("vp_white", BF[i], BF[i + 1], w, .6, y, "whitewall")
    hi = FOOT + RISE * n; L0, L1 = np.array(BF[0]), terr(n * STEP)[0]; k.block("vp_white", L0, L1, .22, -.4, 2.92, "whitewall", y1b=hi + .75)
    f = (L1 - L0) / np.hypot(*(L1 - L0)); g = np.array([-f[1], f[0]]); g = g if g @ [1, -1] < 0 else -g; c = L0 + f * .72 + g * .13; k.sign("vp_w_exit", exitsign(), (c[0], 2.52, c[1]), (-f[0], 0, -f[1]), .8)      # photo 35: half a metre across, right under the wall's top at the corner
    c = E(214.4, 7.24); k.add("vp_galv", tube((c[0], .9, c[1]), (c[0], 2.75, c[1]), .035, n=6), node="notices"); w = np.array([.09, -.995]); k.sign("vp_w_ladies", ladies(), (c[0] - w[0] * .05, 2.28, c[1] - w[1] * .05), (-w[1], 0, w[0]), .56)
    pts = [np.array([*(L0 + (L1 - L0) * f)[:1], 2.92 + (hi + .75 - 2.92) * f, (L0 + (L1 - L0) * f)[1]]) for f in (.0, .25, .5, .75, 1)]; k.rail(pts, .85, gap=2.9, mids=(), m="vp_steeldark"); k.mesh(pts, .02, .85)
    R0, R1, R2 = np.array(BF[-1]), np.array((-36.0, -68.0)), np.array((-39.6, -66.9)); k.block("vp_white", R0, R1, .22, 1.2, 2.95, "whitewall", y1b=5.1); k.block("vp_white", R1, R2, .22, 3.4, 5.1, "whitewall")
    k.wall("vp_dark", R0 + (R1 - R0) * .25, R1, -1.2, 3.4, "whitewall"); k.wall("vp_dark", R1, R2, -1.2, 3.4, "whitewall"); k.block("vp_white", R0, R0 + (R1 - R0) * .25, .22, -.6, 1.3, "whitewall")
    pts = [np.array([(R0 + (R1 - R0) * f)[0], 2.95 + 2.15 * f, (R0 + (R1 - R0) * f)[1]]) for f in (.0, .25, .5, .75, 1)] + [np.array([R2[0], 5.1, R2[1]])]; k.rail(pts, .75, gap=2.6, mids=(), m="vp_steeldark"); k.mesh(pts, .02, .75)
    # the cellar way: white cheeks, yellow steps down to two mesh doors
    h = [np.asarray(p) for p in HATCH]; P = lambda s, t: h[0] + (h[1] - h[0]) * s + (h[3] - h[0]) * t
    for i in range(5): t0, t1, y = 1 - i / 5, 1 - (i + 1) / 5, 1.0 - .2 * (i + 1); k.floor("vp_yellow", Polygon([P(0, t0), P(1, t0), P(1, t1), P(0, t1)]), y, "whitewall"); k.wall("vp_yellow", P(0, t0), P(1, t0), y, y + .2, "whitewall")
    for s in (0, 1): k.block("vp_white", P(s, -.05), P(s, 1), .25, 0, 1.95, "whitewall", y1b=1.35)
    k.block("vp_white", P(.5, -.02), P(.5, .06), .3, 0, 1.9, "whitewall"); k.wall("vp_dark", P(0, .02), P(1, .02), 0, 1.85, "whitewall"); k.mesh([np.array([P(0, .05)[0], 0, P(0, .05)[1]]), np.array([P(1, .05)[0], 0, P(1, .05)[1]])], .05, 1.8)
    k.rail([np.array([*p[:1], 1.08, p[1]]) for p in (P(-.35, .75), P(-.35, 1.12), P(1.35, 1.12), P(1.35, .75))], 1.0, gap=1.6)
    k.rail([np.array([p[0], 1.09, p[1]]) for p in ((-39.6, -51.1), (-31.2, -55.6))], 1.05, gap=1.75, mids=(.5,)); q = B(9.2, -2.9); k.rail([np.array([B(10.8, -5.0)[0], 3.2, B(10.8, -5.0)[1]]), np.array([B(18.2, -5.0)[0], 3.2, B(18.2, -5.0)[1]])], .22, gap=2.4, mids=())
    d = np.array([.655, 0, -.756]); f = np.array([.756, 0, .655]); c = np.array([-56.2, 2.05, -37.95]) + f * .16; k.add("vp_black", box(c, d * .42, UP * .62, f * .05), node="notices"); k.add("vp_blind", box(c + f * .04, d * .34, UP * .53, f * .02), node="notices")
    # ------------ the asphalt between the wall and the terraces
    path = Polygon([*arc(lambda t: E(t, TD(t)), 213.7, 252.6, 1.5), B(33.8, -9.5), (-30.4, -57.1), *BF[::-1], (-60.4, -38.0), E(213.2, 14.5), E(213.5, 9)]).buffer(0); k.floor("vp_asphalt", path.difference(Polygon(HATCH)), 1.08, "paths")


def en3(v): return np.array([v[0], 0, v[1]])
def lines(g): return [] if g.is_empty else [np.array(g.coords)] if g.geom_type == "LineString" else [c for x in getattr(g, "geoms", []) for c in lines(x)]
def exitsign():
    im = Image.new("RGB", (400, 400), (238, 240, 238)); d = ImageDraw.Draw(im); d.text((200, 120), "EXIT", font=ImageFont.truetype(FONT + "arialbd.ttf", 150), fill=(24, 104, 62), anchor="mm"); d.rectangle((120, 255, 370, 315), fill=(24, 104, 62)); d.polygon([(30, 285), (130, 225), (130, 345)], fill=(24, 104, 62)); return im
def ladies():
    im = Image.new("RGB", (320, 400), (238, 240, 244)); d = ImageDraw.Draw(im); d.rectangle((8, 8, 311, 391), fill=(22, 66, 158)); d.text((160, 95), "LADIES", font=ImageFont.truetype(FONT + "arialbd.ttf", 74), fill=(238, 240, 244), anchor="mm"); d.line((90, 250, 280, 250), fill=(238, 240, 244), width=16); d.polygon([(40, 250), (110, 210), (110, 290)], fill=(238, 240, 244)); return im
def street(n=1024):
    """The street face: four storeys of narrow panels, black, off-white and glass, out of step from storey to storey."""
    r = np.random.default_rng(12); a = np.zeros((n, n, 3)); w = n // 32
    for f in range(4):
        y0, y1 = f * n // 4, (f + 1) * n // 4; g = r.integers(0, 32, 3)
        for i in range(32):
            glass = any(0 <= i - q < 4 for q in g); c = (214, 208, 190) if (i + f) % 4 < 2 else (36, 38, 44); a[y0:y1, i * w:(i + 1) * w] = c
            if glass: a[y0 + 60:y1 - 70, i * w:(i + 1) * w] = (150, 162, 158)
            a[y0:y1, i * w:i * w + 2] = 20
        a[y0:y0 + 5] = 24; a[y1 - 66:y1 - 62] = 24
    return a
