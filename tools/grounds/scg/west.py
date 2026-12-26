"""The Clive Churchill and Brewongle Stands, south-west and west (photos: Brewongle and Clive Churchill Stands 2021, Victor Trumper Stand 2023; aisles of the low rows off the satellite picture)."""
import numpy as np
from rake import *
from common import *
from trumper import race
import plan, roofs
FE = Line(plan.FE); W = Line(plan.RC['W_front']); L1 = 142.4
LOW = (175.7, 189.8, 203.6, 218., 233.3, 248.7, 262.6, 276.9)
F_AIS = (3.5, 20.9, 39.6, 58.1, 67.1, 86.1, 105., 124.4, 139.); U_AIS = (3.5, 38.5, 51.5, 58.2, 77.5, 95.5, 115., 134.); DOOR = (9.3, 29.8, 48.6, 67.1, 86.1, 105., 124.4)
SC = (17.2, 27.9, 12.2, 14.85, 20.1)                          # the second screen: from, to along the roof's edge, how far in, bottom, top
ROOF = Roof(plan.RC['W_front'], plan.RC['W_back'], [(0, 21.25), (.3, 22.75), (.8, 23.1), (12., 22.7), (-1.5, 22.2), (-1e-6, 21.4)], [(0, 21.25), (.5, 21.25), (10.5, 20.55), (20., 19.7), (-1e-6, 19.4)], n=60, s=(-2.2, plan.RC['W_front'].L - 2.05), b=(-2.2, plan.RC['W_back'].L + 3.8))
BX = 58.6                                                     # the boxes start here and run to the north end


def build(O, text):
    q1 = lambda m, *p: O.add(m, quads(*[np.array([x]) for x in p]))
    # ---- 15 low rows, the players' way in beside the Trumper Stand
    n = 15; E = 1.3 + .84 * np.arange(n + 1); Y = .95 + .155 * np.arange(n); a, b = 162.8, 283.
    L = Tier(FE, E, Y, a, b, [((s, 0.), 1.15, 0, n) for s in LOW], step=2.8); G, S = L.build(front=0.); O.many(G); O.seat('teal', S); O.add('s_conc', L.end(0, par=.95, w=.25, base=0.)); O.add('s_wall', L.end(1, par=.95, w=.25, base=0.))
    race(O, FE, 159.5, 4.4, .6, 20.4, lambda e: float(np.interp(e, [1.3, 13.9, 20.4], [1.9, 3.95, 4.5])), back=5., head=2.6, mat='s_conc'); yb = Y[-1] - .12
    for h in (.35, .62, .88, 1.15): O.add('s_white', pipe(v3(FE.P(np.linspace(156.3, 160.5, 4), .45), h), .035, 5))       # the white gate rails across it
    for s in (156.3, 158.4, 160.5): O.add('s_white', post4(at(FE, s, .45, 0.), 1.18, .05))
    O.add('s_conc', band(FE, 161.75, 162.75, .8, 1.0, 0., 1.5))
    for p, q in ((156.1, 157.1), (161.9, 162.9)):          # solid between its walls and the rows
        O.add('s_conc', sweep(FE, np.array([p, q]), [(.8, 0.), (.8, 1.75), (1.3, 1.88), (13.9, 3.93), (20.4, 4.48), (20.4, 0.)]))
    O.add('s_floor', sweep(FE, grid(FE, a, b, 3), [(E[-1], Y[-1]), (E[-1], yb), (26., yb)])); O.add('s_dark', sweep(FE, grid(FE, a, b, 3), [(26., yb), (26., 5.8)])); O.add('s_soffit', sweep(W, grid(W, 0, L1, 3), [(-2.4, 5.76), (13., 5.76)])); pillars(O, FE, np.arange(168, 282, 9.4), 17.4, yb, 5.8, .38)
    O.add('s_conc', crosswall(FE, b - .15, E[-1], 26., 1.2, yb + 1.1))      # down past the lane's floor beside it
    # ---- the terrace over them: ribbon, maroon seats at the Trumper end, tables along the rest
    O.add('s_led', band(W, 0, L1, -2.5, -2.2, 5.77, 6.75)); Z = grid(W, 0, L1, 3); O.add('s_floor', sweep(W, Z, [(-2.2, 6.1), (-.6, 6.1), (-.6, 6.35), (7.5, 6.35)])); O.add('s_dark', sweep(W, Z, [(7.5, 6.35), (7.5, 9.1)])); O.add('s_soffit', sweep(W, Z, [(1.6, 9.0), (7.5, 9.0)])); pillars(O, W, np.arange(5, 142, 9.4), 5.8, 6.35, 9.05, .34); O.add('s_conc', crosswall(W, L1 - .15, -2.2, 7.5, 6.0, 7.45)); O.add('s_wall', crosswall(W, L1 - .15, 7.44, 17.1, 5.3, 11.9, w=.13))      # the building's north end, behind the lounge
    for o in (0., -.13): O.add('s_wall', quads(*[v3(W.P(pos(W, (L1, o), e_), e_), y)[0][None] for e_, y in ((3., 8.95), (7.46, 8.95), (7.46, 11.9), (3., 9.7))]))
    T = Tier(W, [-1.7, -.75, .15], [6.1, 6.45], .6, 17., [((s, 0.), 1.1, 0, 2) for s in (5.6, 10.6)], step=2.8); G, S = T.build(); O.many(G); O.seat('maroon', S)
    for s0, s1 in ((.9, 5.), (6.2, 10.), (11.2, 16.8)): rails(O, W, s0, s1, -2.0, 6.1, .95, 's_white', bars=2)
    for i, s in enumerate(np.arange(19., 140.5, 2.75)):
        for e, y in ((-1.35, 6.1), (.75, 6.35)):
            u = W.P([s - .5, s + .5], e); t = u[1] - u[0]; t = np.array([t[0], 0, t[1]]) / np.hypot(*t); m = at(W, s, e, y); r = np.cross(UP, t); O.add('s_white', box(m + UP * .74, t * .95, UP * .03, r * .36)); O.add('s_black', box(m + UP * .36, t * .06, UP * .36, r * .06))
            for k in (-.55, .55): c = at(W, s, e + .72, y) + t * k; O.add('s_black', box(c + UP * .44, t * .22, UP * .03, r * .2)); O.add('s_black', box(c + r * (.2 if np.dot(r, at(W, s, e + 1, y) - m) > 0 else -.2) + UP * .66, t * .22, UP * .2, r * .02)); O.add('s_black', box(c + UP * .2, t * .03, UP * .22, r * .03))
    # ---- the upper deck: six rows, the way across behind a pale wall, the rows behind it with their doorways
    O.add('s_led', band(W, 0, L1, 1.5, 1.8, 9.0, 10.1)); n = 6; E = 1.9 + .81 * np.arange(n + 1); Y = 9.55 + .46 * np.arange(n); yc = 12.3
    T = Tier(W, E, Y, 0, L1, [((s, 0.), 1.15, 0, n) for s in F_AIS], step=2.8); G, S = T.build(front=9.4); O.many(G); O.seat('teal', S); O.add('s_soffit', T.soffit()); O.add('s_wall', T.end(0, par=.5, w=.12)); O.add('s_wall', T.end(1, par=.95, w=.25)); e = E[-1]
    O.add('s_floor', sweep(W, Z, [(e, Y[-1]), (e, yc), (8.2, yc)])); O.add("s_soffit", sweep(W, Z, [(e, yc - .5), (12.2, yc - .5)])); at_ = [0.] + sum([[(s, -.6), (s, .6)] for s in F_AIS], []) + [L1]
    for p, q in zip(at_[::2], at_[1::2]): O.add('s_wall', band(W, pos(W, p, e), pos(W, q, e), e - .04, e + .1, Y[-1], yc + .72))
    O.add('s_wall', crosswall(W, L1 + .125, e - .04, 8.24, yc - .5, yc + 1.1, w=.125))        # the way across stops at a wall, not at a drop
    for s in F_AIS: f = lambda o, e_, y: v3(W.P(pos(W, (s, o), e_), e_), y)[0]; m = (Y[-1] + yc) / 2; q1('s_step', f(-.57, e - .3, m), f(.57, e - .3, m), f(.57, e, m), f(-.57, e, m)); q1('s_step', f(-.57, e - .3, Y[-1]), f(.57, e - .3, Y[-1]), f(.57, e - .3, m), f(-.57, e - .3, m))
    R = Roof(plan.RC['W_front'], plan.RC['W_back'], [(0, 21.25), (.3, 22.75), (.8, 23.1), (12., 22.7), (-1.5, 22.2), (-1e-6, 21.4)], [(0, 21.25), (.5, 21.25), (10.5, 20.55), (20., 19.7), (-1e-6, 19.4)], n=60, s=(-2.2, plan.RC['W_front'].L - 2.05), b=(-2.2, plan.RC['W_back'].L + 3.8)); hh = lambda s, e: float(R.h(W.P([s], e))[0])
    E = 8.2 + .81 * np.arange(12); Y = 12.75 + .46 * np.arange(11); s0, s1, es, y0, y1 = SC; D = [dict(at=s, w=2.3, a=0, b=5, y=yc) for s in DOOR]; CAB = (59.2, 62.2, 6, 9)                 # the camera room that stands in the rows, from row 6 to row 8
    A = [((s, 0.), 1.1, 0, 11) for s in U_AIS if s < 50] + [((s, 0.), 1.1, 0, 9) for s in U_AIS if s > 50 and s != 58.2] + [((s0 - .45, 0.), 1.1, 0, 5)]      # the last one: up the bare steps beside the block next to the second screen
    g = [(s0 - .5, s1 + .5, 5, 11), (BX, L1, 9, 11), CAB]; T = Tier(W, E, Y, 0, L1, A, D, g, [(s0 + .1, (DOOR[1], -1.31), 0, 5), ((DOOR[1], 1.31), 31.5, 0, 5)], step=2.8); G, S = T.build(front=yc); O.many(G); O.seat('teal', S)
    for (s, _), wd, r0, _ in A:                              # a half step at the foot of each aisle
        hm = (yc + Y[0]) / 2; f = lambda o, e_, y: v3(W.P(pos(W, (s, o), e_), e_), y)[0]; a_, b_, ea = -wd / 2, wd / 2, E[0]
        q1('s_step', f(a_, ea - .28, hm), f(b_, ea - .28, hm), f(b_, ea, hm), f(a_, ea, hm)); q1('s_step', f(a_, ea - .28, yc), f(b_, ea - .28, yc), f(b_, ea - .28, hm), f(a_, ea - .28, hm))
        for o in (a_, b_): q1('s_step', f(o, ea - .28, yc), f(o, ea, yc), f(o, ea, hm), f(o, ea - .28, hm))
    for d in D: doorway(O, T, d, 's_wall', par=.8, hd=dict(h=1.3, out=.45, slope=.1, side=.17, mat='s_green'))
    O.add('s_wall', T.end(0, par=.5, w=.12, base=yc - .5)); O.add('s_wall', T.end(1, par=2.2, w=.3, base=yc - .5))
    # the hall under the Churchill's rows: its four doorways open on it (dark inside in Brewongle and Clive Churchill Stands 2021), not on the hollow behind the glass
    Zh = grid(W, 0, 75., 3); eh = E[-1] + .15; O.add('s_dgrey', sweep(W, Zh, [(12.0, yc - .012), (eh, yc - .012), (eh, Y[-1] - .25)])); O.add('w_soff', sweep(W, Zh, [(12.2, yc - .5), (eh + .1, yc - .5)])); O.add('w_soff', sweep(W, grid(W, s0 - .6, s1 + .6, 3), [(12.1, y0 - .08), (eh, y0 - .08)]))
    for s_ in (.15, 74.85): O.add('s_dgrey', crosswall(W, s_, 12.1, eh, yc - .3, y0 - .1)); O.add('s_dgrey', crosswall(W, s_, 14.5, eh, y0 - .1, Y[-1] - .3))
    # behind them: a low wall and columns with the open slot over it in the Churchill, the boxes over the rows in the Brewongle
    for p, q in ((0, s0 - .5), (s1 + .5, BX)): O.add('s_wall', band(W, p, q, E[-1], E[-1] + .2, Y[-1] - .3, Y[-1] + .75)); O.add('s_dark', sweep(W, grid(W, p, q, 3), [(E[-1] + .2, Y[-1] - .3), (22., Y[-1] - .3)]))
    pillars(O, W, [2.5, 7.5, 12.5, 32.5, 37.5, 42.5, 47.5, 52.5], E[-1] + .7, Y[-1], 20.2, .2, 's_dgrey'); e9 = E[9]; Z = grid(W, BX, L1, 2.6); O.add('s_dark', sweep(W, Z, [(e9, Y[8]), (e9 + .3, Y[8]), (e9 + .3, 18.75)])); O.add('s_dgrey', sweep(W, Z, [(10.6, 18.68), (e9 + .3, 18.68)])); O.add('s_dark', crosswall(W, BX, e9, 22., 14.5, 20.6))
    eb = 10.5; O.add('s_beige', band(W, BX, L1, eb, eb + .22, 18.66, 19.72)); O.add('s_floor', sweep(W, Z, [(eb + .2, 19.5), (eb + 1.6, 19.5)])); P = W.P(Z, eb + 1.6); h = R.h(P) + .05; O.add('s_glaz', quads(v3(P[:-1], 19.5), v3(P[1:], 19.5), v3(P[1:], h[1:]), v3(P[:-1], h[:-1])))
    for i, s in enumerate(Z): O.add('s_dgrey', post4(at(W, s, eb + 1.55, 19.5), hh(s, eb + 1.6) - 19.5 + .03, .05))
    for s, w in ((60.5, 3.6), (79., 1.9), (98., 1.9), (116.3, 1.9), (134.4, 1.9)): O.add('s_beige', band(W, s - w / 2, s + w / 2, eb + .02, eb + 1.7, 19.6, 20.62))
    O.add('s_beige', crosswall(W, BX, eb, 17., 18.66, 20.6, .12)); O.add('s_beige', crosswall(W, L1, eb, 16.2, 18.66, 20.6, .12)); O.add('s_beige', band(W, CAB[0], CAB[1], E[CAB[2]] + .04, 16., Y[CAB[2] - 1], 18.7))
    for s in (79., 98., 116.3, 134.4): O.add('s_conc', tube(at(W, s, 16.4, 16.3), at(W, s, 16.4, 18.7), .45, n=10))
    # ---- the second screen, hung from the roof over the bare steps
    A_, B_ = W.P([s0], es)[0], W.P([s1], es)[0]; t = B_ - A_; Lq = np.hypot(*t); t /= Lq; nrm = np.array([-t[1], t[0]]); nrm *= np.sign(np.dot(nrm, plan.C0 - (A_ + B_) / 2)); f = lambda u, d, y: v3((A_ + t * u - nrm * d)[None], y)[0]
    q1('sbface', *((f(0, 0, y0), f(Lq, 0, y0), f(Lq, 0, y1), f(0, 0, y1)))); g0, g1, dd = -.35, Lq + .35, 1.3; top = 20.55
    for u0, u1, h0, h1 in ((g0, 0, y0 - .3, top), (Lq, g1, y0 - .3, top), (0, Lq, y0 - .3, y0), (0, Lq, y1, top)): q1('s_black', f(u0, .0, h0), f(u1, .0, h0), f(u1, .0, h1), f(u0, .0, h1))
    q1('s_black', f(g0, 0, y0 - .3), f(g1, 0, y0 - .3), f(g1, dd, y0 - .3), f(g0, dd, y0 - .3)); q1('s_dark', f(g0, dd, 13.5), f(g1, dd, 13.5), f(g1, dd, y0), f(g0, dd, y0))
    for u, k in ((g0, -1), (g1, 1)): O.add('s_beige', np.concatenate([box((f(u + k * .1, 3., 0) + UP * ((15.2 + top) / 2)), (f(1, 0, 0) - f(0, 0, 0)) * .1, UP * (top - 15.2) / 2, (f(0, 3., 0) - f(0, 0, 0)))]))
    # ---- roof
    roofs.cover(O, R, 'W'); O.add('s_under', R.shell(R.und)); O.add('s_panel', R.ends()); F = W; roofs.across(O, R, [s for s in roofs.SHEETS['W']['s'][1:-1]], 's_roofd', .1, .04, f0=.045)
    for s in (28.6, 34.7, 46.9, 53, 65.1, 71.1, 77.4, 83.7, 89.7): arm(O, F, s, .8, 23.05)
    for s in np.arange(5, 140, 9.6): p = at(F, s, 3., 20.35); O.add('s_black', box(p, (.45, 0, 0), (0, .5, 0), (0, 0, .45)))
    letters(O, text, F, 'CLIVE CHURCHILL STAND', 23.3, 28.4, .1, 21.75, .4); letters(O, text, F, 'BREWONGLE STAND', 97.7, 102.2, .1, 21.75, .4); rails(O, F, 129.5, 142, 1.6, 23.0, 1.1, 's_white', bars=2, post=2.8)
    # its north end: a boxed edge, an upright band with a pale slope over it, running into the stair tower (Sydney_Cricket_Ground 1 and 5aa, 2017; the 2015 aerial; satellite)
    n = 14; k = np.linspace(0, 1, n); D = R.D[-1]; o = R.F[-1]; e = R.u[-1]; A, B = np.array([-87.3, -7.05]), np.array([-101.45, -10.15]); out = A + (B - A) * k[:, None]; t = np.clip(((out - o) @ e), 0, None); t[0] = 0.; inn = o + e * t[:, None]; pr = lambda q, x: np.interp(x, [a if a >= 0 else D + a for a, _ in q], [b for _, b in q])
    top = [(0, 21.25), (.3, 22.75), (.8, 23.1), (12., 22.7), (D, 22.)]; und = [(0, 21.25), (10.5, 20.55), (20., 19.7)]; yt, yu = pr(top, np.maximum(t, .3)), pr(und, t); y1, y0 = np.linspace(21.45, 21.37, n), np.linspace(20.6, 20.2, n)
    S = lambda p, a, q, b: quads(v3(p[:-1], a[:-1]), v3(p[1:], a[1:]), v3(q[1:], b[1:]), v3(q[:-1], b[:-1])); rid = out + (inn - out) * np.minimum(1.7 / np.maximum(np.hypot(*(inn - out).T), .01), 1.)[:, None]; yr = np.linspace(23.05, 23.15, n); O.add('s_roof', np.concatenate([S(out, y1, rid, yr), S(rid, yr, inn, yt)])); O.add('s_grey2', S(out, y0, out, y1)); O.add('s_under', S(out, y0, inn, np.minimum(yu, y0 + .5)))
    f0, f1 = v3(R.F[-1:], 0)[0], v3(out[:1], 0)[0]; c = [f1 + UP * y0[0], f1 + UP * y1[0], f0 + UP * 22.75, f0 + UP * 21.25]; O.add('s_clad', np.array([[c[0], c[1], c[2]], [c[0], c[2], c[3]]])); O.add('s_dgrey', pipe(v3(rid, yr + .03), .04, 4))
    # the concrete stair tower there: 7 metres by 3, two hoods high on its north face, the phone aerials on top (Brewongle 2021; the aerial; both street photos)
    P = np.array([(-108.5, -12.8), (-100.4, -11.3), (-101.0, -8.0), (-109.1, -9.5)]); H = 27.7; O.add('s_conc', prism(P, 0, H)); u = P[1] - P[0]; u /= np.hypot(*u); w = np.array([u[1], -u[0]]); g = lambda a, b, y: np.array([P[1][0] - u[0] * a + w[0] * b, y, P[1][1] - u[1] * a + w[1] * b])
    for y in (24.95, 23.4):
        a0, a1, b = .8, 2.6, .85; q = lambda *p_: quads(*[x[None] for x in p_]); O.add('s_dark', np.concatenate([q(g(a0, 0, y + .35), g(a1, 0, y + .35), g(a1, b, y - .15), g(a0, b, y - .15)), q(g(a0, b, y - .15), g(a1, b, y - .15), g(a1, b, y - .28), g(a0, b, y - .28))] + [np.array([[g(a, 0, y + .35), g(a, b, y - .15), g(a, b, y - .28)], [g(a, 0, y + .35), g(a, b, y - .28), g(a, 0, y - .75)]]) for a in (a0, a1)])); O.add('s_dark', q(g(a0 + .05, .02, y + .3), g(a1 - .05, .02, y + .3), g(a1 - .05, .02, y - .7), g(a0 + .05, .02, y - .7)))
    G = lambda a, b, y: np.array([P[0][0] + (P[1][0] - P[0][0]) * a + (P[3][0] - P[0][0]) * b, y, P[0][1] + (P[1][1] - P[0][1]) * a + (P[3][1] - P[0][1]) * b])
    for a0, a1 in ((.03, .4), (.58, .97)):         # two bunches of aerials, one at each end (satellite)
        C4 = [(a0, .06), (a1, .06), (a1, .94), (a0, .94)]; m = (a0 + a1) / 2
        for h in (H + 1.1, H + 2.2): O.add('s_post', np.concatenate([beam(G(*C4[i], h), G(*C4[(i + 1) % 4], h), .07, .07) for i in range(4)]))
        for i, (a, b) in enumerate(C4 + [(m, .06), (a1, .5), (m, .94), (a0, .5)]): O.add('s_post', post4(G(a, b, H), 3.1 + .35 * (i % 3), .05)); O.add('s_white', post4(G(m + (a - m) * 1.1, .5 + (b - .5) * 1.12, H + 1.55 + .3 * (i % 3)), 1.9, .14))
    O.add('s_post', post4(G(.78, .5, H), 5.6, .09)); O.add('s_white', post4(G(.78, .5, H + 2.7), 2.9, .2))
    return R
