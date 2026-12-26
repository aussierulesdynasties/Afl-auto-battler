"""The Bill O'Reilly Stand, east side (photos: Victor Trumper Stand 2023 for its south half, w_03 2025 for its north half, the satellite picture for the roof)."""
import numpy as np
from rake import *
from common import *
import plan, roofs
FE = Line(plan.FE)
SP = 79.0                       # where its lower rows meet the Trumper's (metres along the fence line)
# doorway, aisle through the lower rows, aisle through the upper rows
VOM = [(8.9, 8.9, 11.5), (15.2, 17.7, 17.7), (25.5, 25.5, 22.9), (31.7, 34.3, 34.3), (36.9, 36.9, None), (42.5, 45.1, 45.1), (56.2, 56.2, 53.6), (62.3, 64.8, 64.8)]


def build(O, text):
    # ---- ten rows along the fence, doors under the ribbon
    n = 10; E = 1.3 + .82 * np.arange(n + 1); Y = .72 + .2 * np.arange(n); D = [dict(at=s, w=1.5, a=5, b=10) for s in (13., 30.5, 48., 66.3)]
    L = Tier(FE, E, Y, -2.9, SP, [((-2.9, .6), 1.1, 0, n)] + [((d['at'], 0.), 1.15, 0, 5) for d in D] + [((d['at'], 1.5), 1.0, 4, n) for d in D], D, step=2.8, slab=.25); L.clear = 2.02; G, S = L.build(front=0.); O.many(G); O.seat('teal', S)
    for d in D:
        y = Y[5]; f = lambda o, e, h: at(FE, d['at'] + o, e, h); O.add('s_floor', quads(*[np.array([f(*p)]) for p in ((-.9, E[5], y), (.9, E[5], y), (.9, 13.5, y), (-.9, 13.5, y))])); O.add('s_dark', quads(*[np.array([f(*p)]) for p in ((-.9, 13.5, y), (.9, 13.5, y), (.9, 13.5, y + 2.2), (-.9, 13.5, y + 2.2))])); O.add('s_dark', quads(*[np.array([f(*p)]) for p in ((-.9, 9.6, y + 2.03), (.9, 9.6, y + 2.03), (.9, 13.5, y + 2.2), (-.9, 13.5, y + 2.2))]))
        for q in (-.76, .76):
            O.add('s_dark', quads(*[np.array([f(*p)]) for p in ((q, 9.4, y), (q, 13.5, y), (q, 13.5, y + 2.2), (q, 9.4, y + 2.1))])); O.add('s_dgrey', box((f(q * 1.1, 7.4, 0) + UP * (y + .1)), (f(q * 1.1, 9.4, 0) - f(q * 1.1, 5.4, 0)) / 2, (0, .5, 0), (f(q * 1.1 + .05, 7.4, 0) - f(q * 1.1, 7.4, 0)))); O.add('s_post', np.concatenate([beam(f(q * 1.1, 5.4, y + h), f(q * 1.1, 9.4, y + h), .05) for h in (1.05, 1.5)] + [post4(f(q * 1.1, e, y + .5), 1., .03) for e in (5.4, 6.7, 8., 9.4)]))
    O.add('s_wall', L.end(0, par=.3, w=.2, base=0.)); O.add('s_wall', L.end(1, par=.2, w=.15, base=0.))
    # the ribbon over them, in pieces between the doors
    at_ = [-.7] + sum([[d['at'] - .76, d['at'] + .76] for d in D], []) + [71.2]
    for a, b in zip(at_[::2], at_[1::2]): O.add('s_led', band(FE, a, b, 9.62, 9.95, 3.42, 4.76)); O.add('s_dark', band(FE, a, b, 9.75, 9.95, Y[-1] - .15, 3.42)); O.add('s_floor', sweep(FE, grid(FE, a, b, 2.6), [(9.48, Y[-1]), (9.8, Y[-1])]))
    for d in D: O.add('s_dgrey', band(FE, d['at'] - .76, d['at'] + .76, 9.65, 9.95, Y[5] + 2.02, 4.78))
    # white shed and the bare floor behind the last lower rows, before the Trumper Stand
    O.add('s_floor', sweep(FE, grid(FE, 71.2, SP, 2.6), [(9.5, 2.52), (20.4, 2.52)])); q = band(FE, 71.5, 76.3, 10.1, 12.6, 2.52, 4.85); O.add('s_white', q); O.add('s_glaz', band(FE, 74.4, 76.1, 10.04, 10.1, 3.9, 4.6)); O.add('s_dark', sweep(FE, grid(FE, 70.6, SP, 2.6), [(20.4, 2.52), (20.4, 9.9)]))
    # ---- the upper rows
    n = 18; E = 10.3 + .8 * np.arange(n + 1); Y = 4.5 + .5 * np.arange(n); s0 = lambda e: float(np.interp(e, [10.3, 13, 16.5, 19.6, 22.5, 24.7], [.8, 2., 2.9, 3.3, 3.6, 3.8])); s1 = lambda e: float(np.interp(e, [10.3, 15.3, 19.1, 21.8, 24.7], [70.2, 68.8, 68.1, 67.7, 67.3]))
    a, b, w = 6, 11, 2.3; D = [dict(at=v, w=w, a=a, b=b) for v, _, _ in VOM]; A = []
    for v, lo, up in VOM:
        if up == lo: A.append(((lo, 0.), 1.1, 0, n))
        else:
            A.append(((lo, 0.), 1.15, 0, a))
            if up: A.append(((up, 0.), 1.1, a - 1, n))
        q = [x for x in (up, lo) if x and abs(x - v) > 1]
        for x in q[:1]: m = (v + x) / 2; A.append(((m, 0.), abs(x - v) + 1.2, a - 1, a))
    T = Tier(FE, E, Y, s0, s1, A, D, step=2.8, slab=.3); G, S = T.build(front=4.4); O.many(G); O.seat('teal', S); O.add('s_soffit', T.soffit())
    for d in D: doorway(O, T, d, 's_conc', par=.4, hd=dict(h=.42, out=.8, slope=.1, mat='s_dgrey'))
    O.add('s_wall', T.end(0, par=.3, w=.25)); O.add('s_dgrey', T.end(1, par=.95, w=.3, base=3.3))
    for e in np.arange(10.6, 24.6, 2.): O.add('s_post', post4(at(FE, s0(e) - .1, e, T.line(e)), 1.15, .03))
    O.add('s_post', pipe([at(FE, s0(e) - .1, e, T.line(e) + 1.15) for e in np.arange(10.6, 24.7, 2.)], .03, 4)); rails(O, FE, .9, 70, 10.0, 4.78, .35, bars=1)
    yt = Y[-1]; Z = grid(FE, 3.8, 67.3, 3.); O.add('s_floor', sweep(FE, Z, [(24.7, yt), (25.2, yt)])); O.add('s_brown', sweep(FE, np.r_[2.36, Z], [(25.2, yt - 1.2), (25.2, 15.2)]))
    # the end of the stand beside the screen: a pale wall back to the tall round column of ribbed steel that carries the roof's corner (w_03, 2025)
    p, q = at(FE, 2.36, 25.2, 0), np.array([95.35, 0, -26.3]); O.add('s_conc', quads(*[np.array([v]) for v in (p + UP * 3, q + UP * 3, q + UP * 20.35, p + UP * 20.5)])); O.add('s_grey2', tube((95.6, 2.5, -26.95), (95.6, 20.3, -26.95), .74, n=18))
    for s in np.arange(8., 66, 7.2): O.add('s_lampw', band(FE, s, s + 3.6, 25.02, 25.2, 14.55, 14.8))
    # concourse behind the doorways
    y = Y[a]; O.add('s_floor', sweep(FE, grid(FE, 2.4, 67.6, 3), [(E[a], y - .02), (30, y - .02)])); O.add('s_dark', sweep(FE, grid(FE, 2.4, 67.6, 3), [(30, y), (30, 13)]))
    for k, s in ((0, 2.5), (1, 67.5)): O.add('s_dark', T.end(k, par=-.05, w=.1, r0=a, base=y - .3)); O.add('s_dark', crosswall(FE, s, E[-1], 30., y - .3, 12.9))
    # ---- the box terrace: ribbon, two rows of black chairs, glazed boxes
    a, b = 2.4, 67.6; O.add('s_led', band(FE, a, b, 21.9, 22.15, 15.12, 16.06)); O.add('s_soffit', sweep(FE, grid(FE, a, b, 3), [(22.1, 15.13), (25.2, 15.13)])); g, m = glass_rail(FE, a, b, 22.05, 16.02, .35); O.add('s_glass', g); O.add('s_rail', m)
    T = Tier(FE, [22.2, 23.2, 24.2], [15.25, 15.6], a + .4, b - .4, [(s, 1.1, 0, 2) for s in np.arange(9.5, 66, 9.)], step=2.8); G, S = T.build(front=15.2); O.many(G); O.seat('black', S); O.add('s_floor', sweep(FE, grid(FE, a, b, 3), [(24.2, 15.6), (24.2, 15.95), (26.2, 15.95)]))
    R = Roof(plan.RC['O_front'], plan.RC['O_back'], [(0, 21.35), (.05, 22.25), (13., 22.55), (13.05, 22.9), (-4., 23.0), (-3., 22.75), (-1.8, 22.), (-.7, 20.8), (0. - 1e-6, 19.4)], [(0, 21.35), (.6, 21.3), (16.5, 20.4), (-.3, 19.4)])
    hs = lambda s, e: float(R.h(FE.P([s], e))[0])
    Z = grid(FE, a, b, 2.4); top = v3(FE.P(Z, 26.2), R.h(FE.P(Z, 26.2)) + .05); lo = lambda h: v3(FE.P(Z, 26.2), h); O.add('s_glazl', quads(lo(15.95)[:-1], lo(15.95)[1:], lo(18.5)[1:], lo(18.5)[:-1])); O.add('s_dgrey', quads(lo(18.5)[:-1], lo(18.5)[1:], top[1:], top[:-1]))
    for i, s in enumerate(Z): O.add('s_white', post4(at(FE, s, 26.14, 15.95), 2.55, .09 if i % 3 else .28))
    O.add('s_white', band(FE, a, b, 26.05, 26.2, 18.35, 18.55)); O.add('s_white', band(FE, a, b, 26.08, 26.2, 15.95, 16.5)); O.add('s_panel', band(FE, 43.2, 48., 24.3, 26.2, 15.95, 20.45))
    for s in (a, b): O.add('s_dgrey', crosswall(FE, s, 24.2, 26.2, 15.2, hs(s, 25) + .05)); O.add('s_led', crosswall(FE, s, 22., 25.2, 15.12, 16.06, .1))
    # its end behind the round column, shut from the glazed street side back to the pale wall (as the old model's end wall did; no photo shows it from the street)
    u = np.linspace(0, 1, 5)[:, None]; ob = plan.RC['O_back']; w = np.array([95.9, -26.55]) * (1 - u) + ob.P([ob.at(np.array([[103.75, -21.62]]))[0][0]], .1)[0] * u; hw = np.minimum(R.h(w), 20.6) + .05; O.add('s_conc', quads(v3(w[:-1], -.1), v3(w[1:], -.1), v3(w[1:], hw[1:]), v3(w[:-1], hw[:-1])))
    # ---- roof
    roofs.cover(O, R, 'O'); O.add('s_under', R.shell(R.und)); O.add('s_panel', R.ends()); F = Line(plan.RC['O_front'])
    roofs.across(O, R, roofs.SHEETS['O']['s'][2:-1:2], 's_roofd', .1, .04); roofs.across(O, R, (19.8, 59.3), 'w_seam', .3, .06)
    roofs.path(O, R, [(15.5, .67), (21., .63), (28., .596), (39.6, .582), (50., .60), (59.4, .667), (70., .77), (79.5, .866)], 'w_seam', .32, .1); roofs.path(O, R, [(.3, .895), (79.6, .895)], 'w_seam', .16, .05)
    roofs.path(O, R, [(26., .06), (57., .06), (55.5, .82)], 'w_seam', .12, .05)
    for a, b in ((14.8, 26.), (55.6, 65.6)):          # two rows of dark lights let into it
        for s in np.arange(a, b, 1.03): roofs.path(O, R, [(s, .832), (s, .862)], 's_glaz', .78, .07)
    for s in (27.2, 33.6, 40.1, 46.7, 53.2): arm(O, F, s, .6, 22.2)

    for s in np.arange(6, 78, 9.5): p = at(F, s, 3.2, 20.55); O.add('s_black', box(p, (.45, 0, 0), (0, .55, 0), (0, 0, .45)))
    letters(O, text, F, "BILL O'REILLY STAND", 29.5, 40.2, -.02, 21.62, .42)
    # its gutter, two small groups of machines at the screen's end, the lift tower's hut over the back edge (satellite; the hut also in the 2015 aerials)
    from outside import hroof
    for x, z, sx, sz, h in ((93.4, -26.4, 1.1, 1.5, 1.), (94.9, -24.6, .9, 1.7, .7), (94.2, -22.2, 1.3, .8, .9), (96.2, -10.6, .8, 1.6, .9), (97.6, -8., 1., 1.2, 1.1), (96.8, -5.8, 1.3, .7, .7)): y = hroof(R, (x, z)); O.add('s_panel', box((x, y + h / 2 - .05, z), (sx, 0, 0), (0, h / 2, 0), (0, 0, sz)))
    q = np.array([(99.6, 29.4), (103.6, 27.4), (106.6, 31.4), (107.1, 39.4), (104.6, 41.4), (100.6, 39.9)]); O.add('s_panel', walls(q, 21., 26.2)); O.add('s_grey2', flat(q, 26.2)); O.add('s_panel', walls(q, 26.2, 26.6))
    return R
