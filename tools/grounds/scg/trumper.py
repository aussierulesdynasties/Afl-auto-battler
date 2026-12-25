"""The Victor Trumper Stand, south-east (photo of 2023 straight on to it; aisles off the satellite picture)."""
import numpy as np
from rake import *
from common import *
import plan
FE = Line(plan.FE)
AIS = (91.1, 100.1, 110.4, 121.1, 131.2, 142.3, 152.4)
V = (79.5, 89.5, 100.3, 111.1, 121.4, 132.0, 142.4, 153.0)      # doorways and the aisles over them
N0, S1 = 70.4, 162.7                                           # ends of the upper deck
GAP = ((N0, V[0]), (V[0], V[1]), (V[2], V[3]), (V[4], V[5]), (V[6], V[7]), (V[7], S1))      # pale walls that join the doorways in pairs


class Eased(Line):
    """The fence line moved in by m metres at the south end, from s0 on, so the Trumper's decks run into the Churchill's without a step (Victor Trumper Stand 2023; Brewongle and Churchill 2021)."""
    def __init__(s, s0, m): super().__init__(plan.FE); s.g = lambda a: -m * np.clip((np.asarray(a, float) - s0) / (163. - s0), 0, 1.05) ** 1.6
    def P(s, a, e=0.): a = np.atleast_1d(np.asarray(a, float)); return s.cur.P(a, np.asarray(e, float) + s.g(a))
    def at(s, q): a, d = s.cur.at(q); return a, d - s.g(a)


FU, FL = Eased(120., 4.55), Eased(128., 8.05)                  # the upper deck, the terrace under it


def race(O, c, s, w, e0, e1, ytop, back=4., mat='s_white', head=2.4):
    """The players' way in: a flat run from the field through the rows, walls either side, on under the stand into the dark."""
    f = lambda o, e, y: v3(c.P(pos(c, (s, o), e), e), y)[0]; q = lambda m, *p: O.add(m, quads(*[np.array([x]) for x in p])); a = w / 2; b = a + .25
    q('s_floor', f(-a, e0, .05), f(a, e0, .05), f(a, e1 + back, .05), f(-a, e1 + back, .05)); q('s_dark', f(-a, e1 + back, 0), f(a, e1 + back, 0), f(a, e1 + back, head), f(-a, e1 + back, head)); q('s_dark', f(-a, e1, head), f(a, e1, head), f(a, e1 + back, head), f(-a, e1 + back, head)); q(mat, f(-b, e1, head), f(b, e1, head), f(b, e1, ytop(e1)), f(-b, e1, ytop(e1)))
    for k in (-1, 1):
        for o in (a, b): q(mat, f(k * o, e0, 0), f(k * o, e1, 0), f(k * o, e1, ytop(e1)), f(k * o, e0, ytop(e0)))
        q(mat, f(k * a, e0, ytop(e0)), f(k * b, e0, ytop(e0)), f(k * b, e1, ytop(e1)), f(k * a, e1, ytop(e1))); q(mat, f(k * a, e0, 0), f(k * b, e0, 0), f(k * b, e0, ytop(e0)), f(k * a, e0, ytop(e0))); q('s_dark', f(k * a, e1, 0), f(k * a, e1 + back, 0), f(k * a, e1 + back, head), f(k * a, e1, head))


def build(O, text):
    # ---- 23 low rows
    n = 23; E = 1.3 + .8 * np.arange(n + 1); Y = .95 + .13 * np.arange(n); N = 79.
    L = Tier(FE, E, Y, N, 156.2, [((N, .65), 1.1, 0, n)] + [((s, 0.), 1.15, 0, n) for s in AIS], step=2.8); G, S = L.build(front=0.); O.many(G); O.seat('teal', S)
    O.add('s_wall', L.end(0, par=.9, w=.2, r0=10, base=0.)); O.add('s_conc', L.end(1, par=.9, w=.25, base=0.)); yb = Y[-1] - .12; Z = grid(FE, N - .3, 163, 3); Eb = E[-1]
    O.add('s_floor', sweep(FE, Z, [(Eb, Y[-1]), (Eb, yb), (26., yb)])); O.add('s_dark', sweep(FE, Z, [(26., yb), (26., 6.4)])); O.add('s_soffit', sweep(FE, grid(FE, 74.4, 163, 3), [(20.2, 6.3), (26., 6.3)])); pillars(O, FE, np.arange(84, 156, 10.2), 23.4, yb, 6.4, .4)
    # ---- the terrace: dark slab with a white top edge, three rows in the shade
    a, b = 74.4, 162.6; O.add('s_black', band(FL, a, b, 20.0, 20.4, 5.86, 7.1)); O.add('s_white', band(FL, a, b, 19.94, 20.46, 7.1, 7.27)); O.add('s_floor', sweep(FL, grid(FL, a, b, 3), [(20.3, 6.65), (20.9, 6.65)]))
    TA = sorted(V + tuple((p + q) / 2 for p, q in zip(V[:-1], V[1:]))); T = Tier(FL, [20.9, 21.7, 22.5, 23.3], [6.65, 6.86, 7.07], a + .3, b - .3, [((s, 0.), 1.05, 0, 3) for s in TA], step=2.8); G, S = T.build(); O.many(G); O.seat('teal', S); O.add('s_floor', sweep(FL, grid(FL, a, b, 3), [(23.3, 7.07), (27., 7.07)])); O.add('s_dark', sweep(FL, grid(FL, N0, b + 6., 3), [(27., 7.0), (27., 9.45)])); pillars(O, FL, np.arange(77, 162, 10.2), 25., 7.05, 9., .4)
    O.add('s_wall', T.end(0, par=.4, w=.3, base=5.78)); O.add('s_soffit', sweep(FU, grid(FU, N0, S1, 3), [(20.7, 9.42), (27., 9.42)]))
    # a rail with a pale plate across the foot of each aisle
    def foot(c, s, e, y, w, h, l):
        f = lambda o, y_: v3(c.P(pos(c, (s, o), e), e), y_)[0]; t = f(.5, 0) - f(-.5, 0); O.add('s_panel', box((f(0, y) + f(0, y + h)) / 2, t * w / 2, UP * h / 2, np.cross(t, UP) * .03))
        if l: O.add('s_rail', pipe(np.array([f(-l, y + h * .45), f(l, y + h * .45)]), .022, 5)); [O.add('s_rail', post4(f(k, y - .15), .15 + h * .45, .02)) for k in (-l, l)]
    for s in TA: foot(FL, s, 20.36, 7.36, .62, .3, .95)
    for s in V: foot(FU, s, 20.85, 10.42, .42, .28, 0)
    # ---- the upper deck: beside a pale wall the flight stops at the wall's top
    walled = lambda v, q: any((q > 0 and v == g0) or (q < 0 and v == g1) for g0, g1 in GAP)
    n = 20; E = 21. + .8 * np.arange(n + 1); Y = 9.9 + .5 * np.arange(n); a, b, w = 3, 8, 2.3; D = [dict(at=v, w=w, a=a, b=b) for v in V]; o = w / 2 + .16 + .5
    A = [((v, 0.), 1.15, 0, a) for v in V] + [((v, q * o), 1., a + 2 * walled(v, q), b) for v in V for q in (-1, 1)] + [((v, 0.), 1.15, b, n) for v in V] + [((v, q * .8), 1.6, b, b + 1) for v in V for q in (-1, 1)] + [((S1, -.6), 1.1, 0, n)]
    k = w / 2 + .16; g = [((p, k if p in V else 0.), (q, -k if q in V else -1.2), a, a + 2) for p, q in GAP]; T = Tier(FU, E, Y, N0, S1, A, D, g, [((S1, -3.4), (S1, 0.), 15, 20)], step=2.8); G, S = T.build(front=9.7); O.many(G); O.seat('teal', S); O.add('s_soffit', T.soffit())
    for d in D: doorway(O, T, d, 's_conc', hd=dict(h=.55, out=1., slope=.3, mat='s_conc'))
    y = Y[a]; ew = E[a + 2]
    for p, q, _, _ in g:
        s0, s1 = pos(FU, p, ew), pos(FU, q, ew); O.add('s_floor', sweep(FU, grid(FU, s0, s1), [(E[a], Y[a - 1]), (E[a], y), (ew, y)])); O.add('s_conc', band(FU, s0, s1, ew - .02, ew + .13, y, y + 1.9))
    O.add('s_black', band(FU, N0 - .1, S1 + .1, 20.5, 20.9, 9.4, 10.26)); O.add('s_white', band(FU, N0 - .1, S1 + .1, 20.46, 20.94, 10.26, 10.38)); O.add('s_dgrey', T.end(0, par=.95, w=.3)); O.add('s_dgrey', T.end(1, par=.25, w=.5)); q = lambda e, h: at(FU, S1 + .25, e, T.line(e) + h); es = np.arange(E[0] + .1, E[-1], 1.55)      # the dark rail beside the last stair (Victor Trumper Stand 2023)
    for h in (.62, 1.0): O.add('s_post', pipe([q(e, h) for e in es], .025, 4))
    O.add('s_post', np.concatenate([post4(q(e, .2), .8, .022) for e in es]))
    O.add('s_floor', sweep(FU, grid(FU, N0, S1, 3), [(E[a], y - .02), (36.2, y - .02)])); O.add('s_dark', sweep(FU, grid(FU, N0, S1, 3), [(36.2, y), (36.2, 18.)]))
    for i, s in ((0, N0 + .15), (1, S1 - .15)): O.add('s_dark', T.end(i, par=-.05, w=.12, r0=a, base=y - .3))      # its two ends closed; the back wall stays inside the street glass
    # ---- roof, back wall and its ribs
    F, B = plan.RC['T_front'], plan.RC['T_back']; R = Roof(F, B, [(0, 25.25), (0.02, 25.85), (3.2, 26.1), (3.25, 26.3), (-4.6, 25.2), (-3.2, 24.8), (-1.9, 23.8), (-.8, 22.3), (-1e-6, 20.6)], [(0, 25.25), (.4, 25.15), (21., 22.9), (-.4, 20.6)], n=60)
    O.add('s_roof', R.shell(R.top)); O.add('s_soffit', R.shell(R.und)); O.add('s_white', R.ends()); ew = 37.1; hh = lambda s, e: float(R.h(FU.P([s], e))[0]); Z = grid(FU, N0 + .3, S1, 2.6); w0 = v3(FU.P(Z, ew), Y[-1]); w1 = v3(FU.P(Z, ew), R.h(FU.P(Z, ew)) + .05); O.add('s_tan', quads(w0[:-1], w0[1:], w1[1:], w1[:-1])); O.add('s_floor', sweep(FU, Z, [(E[-1], Y[-1]), (ew, Y[-1])]))
    for z in range(2): h = .33 + .36 * z; m0 = w0 + (w1 - w0) * h; O.add('s_brown', quads(m0[:-1] * 1., m0[1:] * 1., m0[1:] + UP * .06, m0[:-1] + UP * .06) + 0.)
    # small white hatches along the walkway at the roof's front (2015 aerial, satellite)
    from outside import hroof; Tf = Line(F)
    for s in np.arange(5., Tf.L - 3, 6.3): p = Tf.P([s], 4.5)[0]; d = Tf.P([s + .5], 4.5)[0] - p; d = d / np.hypot(*d) * .5; O.add('s_panel', box((p[0], hroof(R, p) + .2, p[1]), (d[0], 0, d[1]), (0, .22, 0), (-d[1], 0, d[0])))
    for i in range(0, 61, 1):
        s = N0 + 1.2 + i * 5.1
        if s > S1 - .5: break
        e0 = float(FU.at(F.P([F.at(FU.P([s], 16.))[0][0]], 0.))[1][0]) + .5; p = at(FU, s, e0, hh(s, e0) - .22); q = at(FU, s, ew + .2, hh(s, ew + .2) - .22); O.add('s_ribs', beam(p, q, .3, .5)); O.add('s_ribs', beam(q + UP * .2, at(FU, s, ew + .2, Y[-1]), .3, .35))      # its foot behind the wall, clear of the last row
        if i % 2: p = at(FU, s + 2.5, e0 + 4, hh(s + 2.5, e0 + 4) - .75); O.add('s_black', box(p, (.45, 0, 0), (0, .6, 0), (0, 0, .45)))
    # railing and the small platforms along the roof's front, the name on its edge
    c = Line(F); rails(O, c, .5, F.L - .5, 2.4, 26.05, 1.1, 's_white', post=2.6)
    for s in (14, 37, 58, 80): O.add('s_white', band(c, s, s + 4.5, .9, 2.4, 25.95, 26.2)); rails(O, c, s, s + 4.5, 1., 26.2, 1.1, 's_white', post=1.5)
    s0 = [float(F.at(FE.P([x], 16.))[0][0]) for x in (112.8, 117.6)]; letters(O, text, c, 'VICTOR TRUMPER STAND', s0[0], s0[1], -.03, 25.38, .32)
    # its roof ends over the Churchill's: a grey wall fills the step between the two (aerial from the west)
    K = [R.col(t, 0.)[-1] for t in np.linspace(.4, float(R.D[-1]) - 1.6, 14)]; hi = [float(np.interp(np.hypot(*(p[[0, 2]] - R.F[-1])), [t if t >= 0 else R.D[-1] + t for t, _ in R.und], [y for _, y in R.und])) + .06 for p in K]
    O.add('w_panel', np.concatenate([quads(*[np.array([v]) for v in (p + UP * 21.6, q + UP * 21.6, q + UP * b, p + UP * a)]) for p, q, a, b in zip(K[:-1], K[1:], hi[:-1], hi[1:])]))
    return R
