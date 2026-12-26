"""The street side of the Brewongle and Clive Churchill Stands (Driver Avenue).
Photos: the aerial of about 2012 with the street side in the sun, Brewongle from the forecourt, the aerial of about 2015. s runs along the roof's back edge from the Trumper Stand (0) to the
Ladies Pavilion (182), e is metres out from that edge. Yellow brick between big concrete fins, the upper part hung out over the street, open landings with rounded concrete fronts, the glazed
decks of the Churchill stepping out to the light tower."""
import numpy as np, math
from rake import *
from common import *
from glbkit import box, beam, tube, pipe
import plan, roofs
C = Line(plan.RC['W_back']); L1 = 181.6
FIN = (173.6, 150.1, 126.5, 103.6); LAND = ((158.2, 165.2), (135.1, 142.4), (112.3, 118.9)); SHADE = ((174.0, 180.75), (165.7, 172.5), (150.7, 157.6), (142.6, 149.2)); OPEN = ((159.42, 161.98, -10.9), (135.12, 137.61, -10.42), (112.63, 115.0, -10.6)); WALL, BOX, BAL = -2.4, -1.7, -1.15        # the open landings; behind each the doorway of the rows upstairs (from, to, how far in)
F = lambda s, e, y: v3(C.P(s, e), y)[0]
q1 = lambda O, m, *p: O.add(m, quads(*[np.array([x]) for x in p]))


def rounded(s0, s1, eb, ef, r=.75, step=2.):
    a = np.radians(np.linspace(0, 90, 5)); k = C.sc((s0 + s1) / 2, ef); r_ = r / k; L = [(s0, eb)] + [(s0 + r_ * (1 - math.sin(t)), ef - r * (1 - math.cos(t))) for t in a[::-1]]; L += [(s, ef) for s in grid(C, s0 + r_, s1 - r_, step)[1:-1]] + [(s1 - r_ * (1 - math.sin(t)), ef - r * (1 - math.cos(t))) for t in a] + [(s1, eb)]; return L


def block(O, m, L, y0, y1, open_back=True):
    A, B = [np.array([F(s, e, y) for s, e in L]) for y in (y0, y1)]; T = [quads(A[:-1], A[1:], B[1:], B[:-1])] + ([] if open_back else [quads(A[-1:], A[:1], B[:1], B[-1:])])
    for P in (A, B): T.append(np.array([[P[i] for i in t] for t in earclip(P[:, [0, 2]])]))
    O.add(m, np.concatenate(T))


def wall(O, m, s0, s1, e, y0, y1, H=(), d=.3, step=2.6):
    """A wall along the street with openings H = (s0, s1, y0, y1); the openings' cheeks go d metres in."""
    X = sorted({s0, s1, *[a for h in H for a in h[:2]], *grid(C, s0, s1, step)}); X = [x for i, x in enumerate(X) if i == 0 or x - X[i - 1] > 1e-6]; Y = sorted({y0, y1, *[a for h in H for a in h[2:]]})
    for a, b in zip(X[:-1], X[1:]):
        for c, dd in zip(Y[:-1], Y[1:]):
            if not any(h[0] - 1e-6 <= a and b <= h[1] + 1e-6 and h[2] - 1e-6 <= c and dd <= h[3] + 1e-6 for h in H): q1(O, m, F(a, e, c), F(b, e, c), F(b, e, dd), F(a, e, dd))
    for a, b, c, dd in H:
        S = grid(C, a, b, step); O.add(m, np.concatenate([sweep(C, S, [(e, y), (e - d, y)]) for y in (c, dd)]))
        for s in (a, b): q1(O, m, F(s, e, c), F(s, e - d, c), F(s, e - d, dd), F(s, e, dd))


def landing(O, a, b, d0, d1, eb):
    """An open landing in the street wall (016, b21): rounded parapets, a wide straight flight behind each, one over the other, up to the floor behind the seats; daylight comes in over that floor and through the doorway."""
    for y0, y1 in ((8.25, 9.75), (4.4, 6.0)):
        block(O, 's_conc', rounded(a - .1, b + .1, WALL - .1, BAL + .1, step=50), y0, y0 + .22); L = rounded(a - .1, b + .1, WALL - .1, BAL + .1, step=50); M = rounded(a + .12, b - .12, WALL - .1, BAL - .12, step=50); A, B, D, E = [np.array([F(s, e, y) for s, e in P]) for P, y in ((L, y0), (L, y1), (M, y1), (M, y0 + .22))]
        O.add('s_conc', np.concatenate([quads(P[:-1], P[1:], Q[1:], Q[:-1]) for P, Q in ((A, B), (B, D), (D, E))]))
    m = (a + b) / 2; h = 1.65 / C.sc(m, WALL - 4.); fr, f0 = WALL - .1, WALL - .7; ft = f0 - 5.51; u, v = m - h, m + h
    fl = lambda mt, s0, s1, e0, e1, y: O.add(mt, sweep(C, grid(C, s0, s1, 2.4), [(e0, y), (e1, y)]))
    fl('s_dgrey', a, b, fr, eb, 4.62)
    fl('s_dark', a, b, WALL + .4, eb, 3.52)
    for y in (8.47, 12.3):       # the two upper floors, with the well of the stairs through them
        P = [(a, u, fr, eb), (v, b, fr, eb), (u, v, ft, eb)] + ([(u, v, fr, f0)] if y < 12 else [])
        for q in P: fl('s_dgrey', *q, y); fl('w_soff', *q, y - .28)
        for s in (u, v): q1(O, 's_conc', F(s, f0 if y < 12 else fr, y - .28), F(s, ft, y - .28), F(s, ft, y), F(s, f0 if y < 12 else fr, y))
        q1(O, 's_conc', F(u, ft, y - .28), F(v, ft, y - .28), F(v, ft, y), F(u, ft, y))
        rail = [((s, f0 if y < 12 else fr - .05), (s, ft)) for s in (u, v)] + ([((a, fr - .05), (u, fr - .05)), ((v, fr - .05), (b, fr - .05))] if y > 12 else [])
        for (s0, e0), (s1, e1) in rail:
            O.add('s_post', np.concatenate([beam(F(s0, e0, y + k), F(s1, e1, y + k), .05, .05) for k in (.4, .72, 1.05)] + [post4(F(s0 + (s1 - s0) * t, e0 + (e1 - e0) * t, y), 1.05, .025) for t in np.linspace(0, 1, 5 if abs(e1 - e0) > 2 else 3)]))
    for s0, s1 in ((a, u), (v, b)): q1(O, 's_conc', F(s0, fr, 12.02), F(s1, fr, 12.02), F(s1, fr, 12.3), F(s0, fr, 12.3))
    for y0, y1 in ((4.62, 8.47), (8.47, 12.3)):
        n = 20; g = (y1 - y0) / n; t = (f0 - ft) / (n - 1)
        for i in range(n):
            e = f0 - t * i; h0 = y0 + g * i; q1(O, 's_plant', F(u, e, h0), F(v, e, h0), F(v, e, h0 + g), F(u, e, h0 + g))
            if i < n - 1: q1(O, 's_dgrey', F(u, e, h0 + g), F(v, e, h0 + g), F(v, e - t, h0 + g), F(u, e - t, h0 + g))
        q1(O, 's_dark', F(u, f0 - .3, y0), F(v, f0 - .3, y0), F(v, ft, y1 - .3), F(u, ft, y1 - .3))
        for s in (u, v): q1(O, 's_dgrey', F(s, f0, y0), F(s, f0 - .3, y0), F(s, ft, y1 - .3), F(s, ft, y1)); 
        O.add('s_post', np.concatenate([beam(F(s, f0, y0 + g + .95), F(s, ft, y1 + .95), .05, .05) for s in (u + .06, m, v - .06)] + [post4(F(m, f0 - (f0 - ft) * k, y0 + g + (y1 - y0 - g) * k), .95, .025) for k in (.02, .35, .68, .98)]))
    fl('s_dgrey', d0, d1, eb + .12, eb - .25, 12.285)        # under the join with the doorway's floor
    fl('w_soff', a, b, WALL, eb, 14.66); top = 14.35
    for s in (a, b): q1(O, 'w_brick', F(s, WALL, 3.4), F(s, eb, 3.4), F(s, eb, 14.7), F(s, WALL, 14.7))
    B = lambda mt, s0, s1, y0, y1: q1(O, mt, F(s0, eb, y0), F(s1, eb, y0), F(s1, eb, y1), F(s0, eb, y1))
    B('s_dark', a, b, 3.4, 12.1); B('s_dgrey', a, d0, 12.1, 14.7); B('s_dgrey', d1, b, 12.1, 14.7); B('s_dgrey', d0, d1, top, 14.7)


def brewongle(O):
    s0 = 103.6; edges = [L1, *FIN]; Z = grid(C, s0, L1, 2.6)
    # the upper part, hung out: pale sheet lip of the roof, a shadow gap, brick, a concrete beam, brackets under it
    O.add('w_sheet', sweep(C, Z, [(-.05, 21.45), (.22, 21.3), (.28, 19.3), (.1, 19.05), (-.25, 19.05)])); O.add('s_dark', sweep(C, Z, [(-.3, 19.35), (-.3, 18.7)])); O.add('w_brick', sweep(C, Z, [(-.3, 18.7), (-.1, 18.7), (-.1, 16.9)])); O.add('s_conc', sweep(C, Z, [(-.1, 16.9), (.06, 16.9), (.06, 15.95), (-.3, 15.95)])); O.add('w_soff', sweep(C, Z, [(-.3, 15.98), (WALL - .3, 15.98)]))
    O.add('s_conc', sweep(C, Z, [(WALL - .4, 15.98), (WALL + .12, 15.98), (WALL + .12, 14.65), (WALL - .4, 14.65)]))
    for a, b in zip(edges[:-1], edges[1:]):
        for s in np.linspace(a, b, 5 if a - b > 12 else 3)[1:-1]:
            o = .17 / C.sc(s, 0); P = [(-.1, 15.98), (-.1, 15.6), (WALL, 14.75), (WALL, 15.98)]
            for k in (-o, o): O.add('s_conc', quads(*[F(s + k, e, y)[None] for e, y in P]))
            q1(O, 's_conc', F(s - o, -.1, 15.6), F(s + o, -.1, 15.6), F(s + o, WALL, 14.75), F(s - o, WALL, 14.75))
    for s in FIN:       # the fins
        o = .72 / C.sc(s, 0); P = [(-2., 23.2), (-.3, 23.5), (.95, 23.3), (1.05, 16.2), (WALL + .1, 13.3), (WALL + .1, 15.9), (-2., 15.9)]
        for k in (-o, o): V = np.array([F(s + k, e, y) for e, y in P]); O.add('s_conc', np.array([[V[i] for i in t] for t in earclip(np.array(P, float))]))
        for (e0, y0), (e1, y1) in zip(P[:-2], P[1:-1]): q1(O, 's_conc', F(s - o, e0, y0), F(s + o, e0, y0), F(s + o, e1, y1), F(s - o, e1, y1))
        o *= .6; O.add('s_conc', np.concatenate([quads(*[p[None] for p in (F(s - o, WALL + .3, 0), F(s + o, WALL + .3, 0), F(s + o, WALL + .3, 13.6), F(s - o, WALL + .3, 13.6))])] + [quads(*[p[None] for p in (F(s + k, WALL, 0), F(s + k, WALL + .3, 0), F(s + k, WALL + .3, 13.6), F(s + k, WALL, 13.6))]) for k in (-o, o)]))
    # the lower wall: tall slots beside the fins, the open landings, brick bays with rounded corners under pale copings
    sl = [(s + k * 1.0, s + k * 2.35) if k > 0 else (s - 2.35, s - 1.0) for s, ks in ((173.6, (-1,)), (150.1, (-1, 1))) for k in ks]; H = [(a, b, 10.45, 14.4) for a, b in sl] + [(a, b, 3.5, 14.65) for a, b in LAND] + [(a + .1, b - .1, 7.9, 9.75) for a, b in SHADE]
    wall(O, 'w_brick', 110., 181.05, WALL, 3.4, 14.65, H, d=.5)
    # the slot between the last bay and the stair tower: three dark openings between pale slabs, brick below
    a, b = 181.05, 182.75; q1(O, 's_dark', F(a, WALL - 1.3, 3.4), F(b, WALL - 1.3, 3.4), F(b, WALL - 1.3, 14.7), F(a, WALL - 1.3, 14.7)); q1(O, 'w_brick', F(a, WALL, 3.4), F(a, WALL - 1.3, 3.4), F(a, WALL - 1.3, 14.7), F(a, WALL, 14.7)); q1(O, 'w_brick', F(L1, WALL + .02, 0.), F(b, WALL + .02, 0.), F(b, WALL + .02, 3.25), F(L1, WALL + .02, 3.25))
    for y0, y1 in ((9.45, 10.3), (6.4, 6.95), (3.2, 3.75), (14.6, 14.75)): O.add('s_conc', np.concatenate([quads(*[np.array([F(*p)]) for p in P]) for P in (((a, WALL - .06, y0), (b, WALL - .06, y0), (b, WALL - .06, y1), (a, WALL - .06, y1)), ((a, WALL - .06, y1), (b, WALL - .06, y1), (b, WALL - 1.3, y1), (a, WALL - 1.3, y1)), ((a, WALL - .06, y0), (b, WALL - .06, y0), (b, WALL - 1.3, y0), (a, WALL - 1.3, y0)))]))
    for a, b in sl:
        S = grid(C, a, b, .22); O.add('w_slot', sweep(C, S, [(WALL - .28, 10.45), (WALL - .28, 14.4)])); O.add('w_slot', np.concatenate([post4(F(s, WALL - .22, 10.45), 3.95, .05) for s in S[1:-1]]))
    for s in (166.6, 156.6, 143.7):
        R = [F(s + .78 * math.cos(t) / C.sc(s, WALL), WALL + .03, 13.6 + .78 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 21)[:-1]]; m = F(s, WALL + .03, 13.6); O.add('s_dark', np.array([[m, R[i], R[(i + 1) % 20]] for i in range(20)])); O.add('s_conc', np.concatenate([beam(R[i], R[(i + 1) % 20], .09, .12) for i in range(20)]))
    bays = [(174.0, 180.75), (165.7, 172.5), (150.7, 157.6), (142.6, 149.2), (127.4, 134.9), (118.8, 125.6)]
    for a, b in bays:    # brick boxes with an open top: a pale rim, the hollow behind it, a second pale band, a concrete band on the wall over them
        block(O, 'w_brick', rounded(a, b, WALL, BOX, step=50), 5.75, 8.55); block(O, 's_conc', rounded(a - .08, b + .08, WALL, BOX + .12, step=50), 5.35, 5.75); block(O, 'w_brick', rounded(a, b, WALL, BOX, step=50), 3.45, 5.35)
        L = rounded(a - .08, b + .08, WALL, BOX + .12, step=50); M = rounded(a + .14, b - .14, WALL, BOX - .12, .5, step=50); A, B, D_, E = [np.array([F(s, e, y) for s, e in P]) for P, y in ((L, 8.55), (L, 8.95), (M, 8.95), (M, 8.0))]
        O.add('s_conc', np.concatenate([quads(P[:-1], P[1:], Q[1:], Q[:-1]) for P, Q in ((A, B), (B, D_), (D_, E))])); O.add('s_dgrey', np.array([[E[i] for i in t] for t in earclip(E[:, [0, 2]])])); O.add('s_conc', band(C, a, b, WALL - .1, WALL + .07, 9.75, 10.35))
    for a, b in SHADE: O.add('s_dgrey', sweep(C, grid(C, a, b, 2.4), [(WALL - .5, 7.9), (WALL - .5, 9.75)]))        # the dark slot behind each box
    for (a, b), (d0, d1, eb) in zip(LAND, OPEN): landing(O, a, b, d0, d1, eb)
    # the canopy over the ticket windows and gates, the ground floor under it
    O.add('s_conc', band(C, 104., 172.6, WALL, .2, 3.0, 3.5)); O.add('s_dgrey', sweep(C, grid(C, 104.1, 172.5, 2.6), [(WALL, 3.515), (.05, 3.515)])); g = [(a, a + 2.6, .25, 2.75) for a in np.arange(105.5, 156., 3.55)] + [(168.2, 170., .25, 2.6)]
    wall(O, 'w_brick', 103.6, L1, WALL + .02, 0., 3.4, g, d=.7)
    for a, b, y0, y1 in g: O.add('w_door', sweep(C, grid(C, a, b, 1.3), [(WALL - .4, y0), (WALL - .4, y1)]))
    # the glazed box under the third fin's bays: louvres, a sunshade, a ribbon of glass
    a, b = 118.7, 134.8; S = grid(C, a, b, 1.6)
    O.add('w_panel', sweep(C, S, [(-1.0, 9.6), (-1.0, 15.9)])); [q1(O, 'w_panel', F(s, WALL, 9.6), F(s, -.2, 9.6), F(s, -.2, 15.9), F(s, WALL, 15.9)) for s in (a, b)]
    for y in np.arange(12.3, 15.8, .24): O.add('w_louv', sweep(C, S, [(-.97, y), (-.78, y + .05), (-.97, y + .16)]))
    O.add('w_slab', band(C, a, b, -1.0, .75, 11.75, 11.9)); O.add('w_slab', band(C, a, b, -1.0, .05, 9.35, 9.75)); O.add('w_brick', sweep(C, S, [(-.15, 9.75), (-.15, 11.0), (-.35, 11.0), (-.35, 9.75)])); O.add('w_slab', np.concatenate([post4(F(s, -.2, 11.0), .75, .03) for s in S])); O.add('w_slab', sweep(C, S, [(-.22, 11.36), (-.16, 11.36), (-.16, 11.42), (-.22, 11.42)]))
    # flues, roof plant, seams
    for s in (131.9, 119.9): p = [F(s, .9, 24.6), F(s, .9, 15.4), F(s, .55, 14.3), F(s, -.8, 13.8)]; O.add('w_steel', np.concatenate([tube(p[0], p[1], .5, n=12), tube(p[1], p[2], .5, n=12), tube(p[2], p[3], .5, n=12)] + [tube(F(s, .9, y - .05), F(s, .9, y + .05), .55, n=12) for y in (17.5, 19.5, 21.5, 23.5, 24.55)]))
    for s in (147.6, 146.9, 146.2): O.add('s_brown', np.concatenate([tube(F(s, .3, 19.), F(s, .3, 15.4), .13, n=6), tube(F(s, .3, 15.4), F(s, WALL, 13.6), .13, n=6)]))


def roof(O, R):
    """What lies on the roof: the raised seams from fin to fin, the step along its front, the machines."""
    Wf = Line(plan.RC['W_front']); top = lambda p, u=.1: np.array([p[0], hroof(R, p) + u, p[1]])
    def strip(m, P, w, h):
        P = np.asarray(P, float)
        for a, b in zip(P[:-1], P[1:]): t = (b - a) / np.hypot(*(b - a)); n = np.array([-t[1], t[0]]) * w / 2; A = [top(p, 0.) for p in (a - n, b - n, b + n, a + n)]; B = [p + UP * h for p in A]; O.add(m, np.concatenate([quads(*[x[None] for x in B])] + [quads(*[x[None] for x in (A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i])]) for i in range(4)]))
    for s in FIN[:3] + (104.4,):
        a = C.P([s], -.6)[0]; f0 = Wf.at(a[None])[0][0]; b = Wf.P([f0], 4.2)[0]; strip('s_roof', [a, (a + b) / 2, b], .55, .32)
    for e, w in ((4.3, .35), (4.95, .16)): strip('w_seam', Wf.P(np.linspace(62, 138, 28), e), w, .05)
    for o in (0., .032): roofs.path(O, R, [(.3, .5 + o), (6.6, .52 + o), (12.8, .595 + o), (18.9, .55 + o), (60.9 + 20 * o, .55 + o), (60.9 + 20 * o, .15), (62.6, .15)], 'w_seam', .34 - 5 * o, .05)
    roofs.across(O, R, .6 + 6.22 * np.arange(10), 's_panel', .26, .12, f0=.05, f1=.985, sides=True)      # the pale ribs, one every 6.2 metres
    for a, b, f0, f1, w in ((65.2, 66.2, .19, .56, .45), (82.9, 83.9, .19, .66, .45), (115.9, 115.6, .19, .66, .45), (128., 128., .19, .6, .16)): roofs.path(O, R, [(a, f0), (b, f1)], 's_plant', w, .06)
    for s, f in ((85.3, .73), (112.2, .74), (115.8, .74), (127.6, .69)): p, q = roofs.spot(R, [s, s + .5], f); d = q - p; d[1] = 0; d *= 1.1 / np.linalg.norm(d); O.add('w_plant', box(p + UP * .45, d, (0, .5, 0), (-d[2] * .8, 0, d[0] * .8)))      # the small machines on the Brewongle's bays
    for (x, z, rx, rz, y0, y1) in ((-104.4, 14.6, 1.5, 2.6, 22.0, 24.0), (-104.6, 19.5, 1.3, 1.6, 22.0, 23.2)): O.add('w_plant', box((x, (y0 + y1) / 2, z), (rx, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, rz)))
    for x, z in ((-103.3, 13.2), (-103.3, 16.)): O.add('w_sheet', tube((x, 23.9, z), (x, 24.6, z), .8, n=14)); O.add('s_dark', np.array([[(x, 24.5, z), (x + .7 * math.cos(t), 24.5, z + .7 * math.sin(t)), (x + .7 * math.cos(t + .5), 24.5, z + .7 * math.sin(t + .5))] for t in np.arange(0, 6.3, .5)]))
    # the machines on the Churchill roof: an open-topped tank room, a white block against it and two pairs of white cubes (satellite, the 2015 aerials)
    def cube(c, d, a, b, h, m='s_panel'): d = np.array(d, float) / np.hypot(*d); n = np.array([-d[1], d[0]]); q = np.array([np.array(c) + d * i * a / 2 + n * j * b / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); y = min(hroof(R, p) for p in q); O.add('s_grey2', walls(q, y - .1, y + .1 + h)); O.add(m, flat(q, y + .1 + h)); return q, y      # photo 016: white lids, grey sides
    for c, d in (((-61.1, 107.7), (.86, .5)), ((-56.7, 110.3), (.86, .5)), ((-38.5, 120.2), (.92, .4)), ((-35.7, 121.4), (.92, .4))): cube(c, d, 2.6, 3.3, 2.1)
    cube((-50.2, 114.2), (.9, .44), 2.4, 3., 1.8); q = np.array([(-48.2, 113.7), (-42.5, 117.2), (-44.5, 121.5), (-50.5, 118.7)]); y = min(hroof(R, p) for p in q); qi = q.mean(0) + (q - q.mean(0)) * .92
    O.add('s_panel', np.concatenate([walls(q, y - .1, y + 2.5), walls(qi, y - .1, y + 2.5), quads(v3(q, y + 2.5), v3(np.roll(q, -1, 0), y + 2.5), v3(np.roll(qi, -1, 0), y + 2.5), v3(qi, y + 2.5))])); O.add('s_dark', flat(qi, y + .25))
    for u, v, h in ((-1.3, -.9, 1.5), (.6, -.6, 1.7), (-.3, 1.3, 1.2)): c = q.mean(0) + np.array([.85, .52]) * u + np.array([-.52, .85]) * v; O.add('s_grey2', box((c[0], y + .25 + h / 2, c[1]), (.72, 0, .44), (0, h / 2, 0), (-.36, 0, .59)))
    # the old drum and block of plant on the Churchill roof
    c = C.P([88.2], -2.6)[0]; O.add('s_conc', np.concatenate([tube((c[0], 0, c[1]), (c[0], 27.8, c[1]), 2.1, n=16), [[(c[0], 27.8, c[1]), (c[0] + 2.1 * math.cos(t), 27.8, c[1] + 2.1 * math.sin(t)), (c[0] + 2.1 * math.cos(t + .3927), 27.8, c[1] + 2.1 * math.sin(t + .3927))] for t in np.arange(16) * .3927]]))
    for i in range(7): t = i * .9; p = np.array([c[0] + 1.7 * math.cos(t), 27.8, c[1] + 1.7 * math.sin(t)]); O.add('s_post', post4(p, 2.2, .05)); O.add('s_white', post4(p + np.array([.14, .6, 0]), 1.4, .1))
    o = .5 / C.sc(82.6, 0); V = [(82.6, 0.6)]; O.add('s_conc', box(F(82.6, -.3, 19.5), (F(83.6, 0, 0) - F(82.6, 0, 0)) * .55, UP * 3.4, (F(82.6, 1, 0) - F(82.6, 0, 0)) * .8))


def hroof(R, p):
    i = np.argmin(np.abs((p - R.F)[:, 0] * R.u[:, 1] - (p - R.F)[:, 1] * R.u[:, 0])); d = float((p - R.F[i]) @ R.u[i]); return float(np.interp(d, [t if t >= 0 else R.D[i] + t for t, _ in R.top], [y for _, y in R.top]))


Z = np.array([(-105.5, 60.8), (-102.2, 67.8), (-105.5, 69.0), (-101.0, 76.3), (-105.2, 77.8), (-97.9, 89.6)])
FLOORS = ((12.05, 12.6), (8.7, 9.25), (5.4, 6.0))


def churchill(O):
    """Three glazed decks: a saw edge from the Brewongle to the light tower, then round with the stand."""
    s1 = 77.4; cur = C.P(np.linspace(s1, .4, 34), 2.0); P = np.concatenate([Z, cur]); n = np.zeros_like(P)
    t = np.diff(P, axis=0); t /= np.hypot(*t.T)[:, None]; nn = np.c_[t[:, 1], -t[:, 0]]; mid = np.array([-60., 60.]); nn *= np.sign((nn * ((P[:-1] + P[1:]) / 2 - plan.C0)).sum(1))[:, None]
    m = np.concatenate([nn[:1], nn[:-1] + nn[1:], nn[-1:]]); m /= np.maximum(.35, (m * np.concatenate([nn[:1], nn[1:], nn[-1:]])).sum(1))[:, None]      # mitred corners
    off = lambda d: P + m * d; k = len(Z)
    def run(d, y0, y1, a=0, b=None): q = off(d)[a:b]; return quads(v3(q[:-1], y0), v3(q[1:], y0), v3(q[1:], y1), v3(q[:-1], y1))
    def shelf(d0, d1, y, a=0, b=None): p, q = off(d0)[a:b], off(d1)[a:b]; return quads(v3(p[:-1], y), v3(p[1:], y), v3(q[1:], y), v3(q[:-1], y))
    for y0, y1 in FLOORS: O.add('w_slab', np.concatenate([run(0, y0, y1), shelf(0, -1.6, y1), shelf(0, -1.6, y0)]))
    for y0, y1 in ((12.6, 15.45), (9.25, 12.05), (6.0, 8.7)):
        O.add('w_glass', run(-.5, y0, y1)); O.add('w_slab', np.concatenate([run(-.42, y0 + 1.0, y0 + 1.1), run(.0, y1 - .75, y1 - .66), shelf(0, -.45, y1 - .66), shelf(0, -.45, y1 - .75)]))
        q = off(-.44)
        for a, b in zip(q[:-1], q[1:]): L = np.hypot(*(b - a)); N = max(1, round(L / 1.6)); O.add('w_slab', np.concatenate([post4(np.array([*(a + (b - a) * j / N)])[[0, 0, 1]] * [1, 0, 1] + UP * y0, y1 - y0, .04) for j in range(N)]))
    # roof of the stepped part
    back = C.P(np.linspace(s1, 110.6, 14), -.35); R = np.concatenate([off(.15)[:k + 1], back]); O.add('s_roof', np.array([[v3(R[i], 15.62)[0] for i in t_] for t_ in earclip(R)])); O.add('w_slab', np.concatenate([run(.15, 14.95, 15.62, 0, k + 1), shelf(.15, -.6, 14.95, 0, k + 1)])); a = off(0)[0]; b = C.P([112.2], WALL)[0]
    for y0, y1, mt in ((5.4, 15.62, 'w_panel'),): q1(O, mt, v3(a, y0)[0], v3(b, y0)[0], v3(b, y1)[0], v3(a, y1)[0])
    for s, e in ((106.5, .6), (108.3, .6)): O.add('w_plant', box(F(s, e, 16.1), (F(s + 1, e, 0) - F(s, e, 0)) * .7, UP * .5, (F(s, e + 1, 0) - F(s, e, 0)) * .9))
    B = grid(C, s1, 104., 2.6); O.add('w_brick', sweep(C, B, [(-.1, 18.7), (-.1, 15.6)])); O.add('w_sheet', sweep(C, B, [(-.05, 21.45), (.22, 21.3), (.28, 19.3), (.1, 19.05), (-.1, 19.05), (-.1, 18.7)]))
    # round the stand: the roof turns down over a pale band with a dark slit
    S = grid(C, .4, s1, 2.6); O.add('w_sheet', sweep(C, S, [(-.05, 21.45), (.9, 21.0), (1.7, 19.8), (2.05, 18.2), (2.05, 17.3), (1.8, 17.3)])); O.add('s_wall', sweep(C, S, [(1.8, 17.3), (1.8, 16.5)])); O.add('s_dark', sweep(C, S, [(1.62, 16.5), (1.62, 16.15)])); O.add('s_wall', sweep(C, S, [(1.62, 16.15), (2.0, 16.15), (2.0, 15.45), (1.4, 15.45)])); O.add('s_wall', sweep(C, S, [(1.8, 16.5), (1.6, 16.5)]))
    q = off(-.5)[-1]; e = C.P([.4], -3.)[0]; q1(O, 'w_panel', v3(q, 5.4)[0], v3(e, 5.4)[0], v3(e, 21.)[0], v3(q, 21.)[0])
    # under it: columns, a wall set back
    q = off(-1.0); O.add('s_conc', np.concatenate([tube((x, 0, z), (x, 5.45, z), .42, n=12) for x, z in [*q[:k], *q[k + 2::4]]])); g = [(a, a + 3.2, .2, 3.6) for a in np.arange(6., 98., 9.2)]
    wall(O, 's_wall', .4, 103.8, -2., 0., 5.4, g, d=.6); [O.add('w_door', sweep(C, grid(C, a, b, 1.6), [(-2.4, y0), (-2.4, y1)])) for a, b, y0, y1 in g]; w = np.concatenate([off(-1.4), C.P(np.linspace(.4, 110.6, 40), -2.)]); O.add('w_soff', np.array([[v3(w[i], 5.42)[0] for i in t_] for t_ in earclip(w)]))


def build(O, text):
    import west
    brewongle(O); churchill(O); roof(O, west.ROOF)
    q1(O, 'w_brick', F(L1, .0, 14.65), F(L1, -5., 14.65), F(L1, -5., 18.7), F(L1, .0, 18.7)); q1(O, 'w_sheet', F(L1, .2, 18.7), F(L1, -5., 18.7), F(L1, -5., 21.6), F(L1, .2, 21.4)); q1(O, 'w_brick', F(L1, WALL, 0), F(L1, -5., 0), F(L1, -5., 3.4), F(L1, WALL, 3.4))
