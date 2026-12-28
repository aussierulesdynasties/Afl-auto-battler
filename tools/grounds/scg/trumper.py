"""The Victor Trumper Stand, south-east (photo of 2023 straight on to it; aisles off the satellite picture)."""
import numpy as np
from rake import *
from common import *
import plan, roofs
FE = Line(plan.FE)
AIS = (91.1, 100.1, 110.4, 121.1, 131.2, 142.3, 152.4)
V = (79.5, 89.5, 100.3, 111.1, 121.4, 132.0, 142.4, 153.0)      # doorways and the aisles over them
N0, S1 = 70.4, 162.7                                           # ends of the upper deck
Y0, RISE = 10.05, .43                                          # the upper deck's first tread and the step from row to row
# the roof across: its front edge and the bend of its ribs over the back wall solved through the same camera (25.0 and 24.1 up); the bent back stands over the street wall as before
TOP = [(0, 25.03), (0.02, 25.62), (3.2, 25.9), (3.25, 26.1), (-4., 25.2), (-2.9, 24.75), (-1.8, 23.85), (-.8, 22.4), (-1e-6, 20.6)]; UND = [(0, 25.03), (.4, 24.95), (-4.1, 24.55), (-3.1, 24.2), (-2.05, 23.3), (-1.05, 22.), (-.45, 20.6)]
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
    # 25 rows and their pitch counted and solved through the photo's own camera (Victor Trumper Stand 2023, 4000 px wide; the row spacing again in the 2012 aerial), the doorways' floor four rows up
    n = 25; E = 21. + .8 * np.arange(n + 1); Y = Y0 + RISE * np.arange(n); a, b, w = 4, 12, 2.3; D = [dict(at=v, w=w, a=a, b=b) for v in V]; o = w / 2 + .16 + .5
    A = [((v, 0.), 1.15, 0, a) for v in V] + [((v, q * o), 1., a + 2 * walled(v, q), b) for v in V for q in (-1, 1)] + [((v, 0.), 1.15, b, n) for v in V] + [((v, q * .8), 1.6, b, b + 1) for v in V for q in (-1, 1)] + [((S1, -.6), 1.1, 0, n)]
    k = w / 2 + .16; g = [((p, k if p in V else 0.), (q, -k if q in V else -1.2), a, a + 2) for p, q in GAP]; T = Tier(FU, E, Y, N0, S1, A, D, g, [], step=2.8, clear=2.8); G, S = T.build(front=9.85); O.many(G); O.seat('teal', S); O.add('s_soffit', T.soffit())
    for d in D:        # a plain concrete head over each, a bowed sheet of glass standing on it
        doorway(O, T, d, 's_conc'); e_ = E[b] - .08; u = np.linspace(-1, 1, 7); f_ = lambda o, h: v3(FU.P(pos(FU, (d['at'], o), e_), e_), h)[0]; yt = T.line(E[b]) + .85
        lo = np.array([f_(x * (w / 2 + .1), yt - .03) for x in u]); hi = np.array([f_(x * (w / 2 + .1), yt + .3 + .6 * np.cos(x * np.pi / 2)) for x in u]); O.add('s_glass', quads(lo[:-1], lo[1:], hi[1:], hi[:-1])); O.add('s_rail', pipe(hi, .022, 4))
    y = Y[a]; ew = E[a + 2]
    for p, q, _, _ in g:
        s0, s1 = pos(FU, p, ew), pos(FU, q, ew); O.add('s_floor', sweep(FU, grid(FU, s0, s1), [(E[a], Y[a - 1]), (E[a], y), (ew, y)])); O.add('s_conc', band(FU, s0, s1, ew - .02, ew + .13, y, y + 1.9))
    O.add('s_black', band(FU, N0 - .1, S1 + .1, 20.5, 20.9, 9.4, 10.26)); O.add('s_white', band(FU, N0 - .1, S1 + .1, 20.46, 20.94, 10.26, 10.38)); O.add('s_dgrey', T.end(0, par=.95, w=.3)); O.add('s_dgrey', T.end(1, par=.25, w=.5)); q = lambda e, h: at(FU, S1 + .25, e, T.line(e) + h); es = np.arange(E[0] + .1, E[-1], 1.55)      # the dark rail beside the last stair (Victor Trumper Stand 2023)
    for h in (.62, 1.0): O.add('s_post', pipe([q(e, h) for e in es], .025, 4))
    O.add('s_post', np.concatenate([post4(q(e, .2), .8, .022) for e in es]))
    EC = 37.; O.add('s_floor', sweep(FU, grid(FU, N0, S1, 3), [(E[a], y - .02), (EC, y - .02)])); O.add('s_dark', sweep(FU, grid(FU, N0, S1, 3), [(EC - .02, y - .12), (EC - .02, T.line(EC) - .4)]))
    for i, s in ((0, N0 + .15), (1, S1 - .15)): O.add('s_dark', T.end(i, par=-.05, w=.12, r0=a, base=y - .3))      # its two ends closed; the back wall stays inside the street glass
    # ---- roof, back wall and its ribs
    F, B = plan.RC['T_front'], plan.RC['T_back']; R = Roof(F, B, TOP, UND, n=60)
    roofs.cover(O, R, 'T', back=(4.05, 's_clear')); O.add('s_soffit', R.shell(R.und)); O.add('s_panel', R.ends()); roofs.across(O, R, [s for i, s in enumerate(roofs.SHEETS['T']['s'][1:-1])], 's_roofd', .1, .04, f1=.858)
    LT = roofs.SHEETS['T']['s'][-1]; f_ = 1 - 4. / R.D.mean(); roofs.path(O, R, [(.1, f_), (LT - .1, f_)], 's_dark', .22, .08)
    for i, s in enumerate(np.arange(1.05, LT - .3, 1.075)): roofs.across(O, R, [s], 's_panel' if i % 6 == 0 else 's_clearr', .16 if i % 6 == 0 else .3, .05, f0=f_ + .012, f1=.995)      # the bent back sheet: tan, ribbed, a pale joint every sixth rib (overhead picture)
    roofs.path(O, R, [(10., .245), (55., .25), (110., .243), (110.3, .52), (113., .53)], 's_plant', .16, .1)
    ew = 41.12; hh = lambda s, e: float(R.h(FU.P([s], e))[0]); Z = grid(FU, N0 + .3, S1, 2.6); w0 = v3(FU.P(Z, ew), Y[-1]); w1 = v3(FU.P(Z, ew), R.h(FU.P(Z, ew)) + .05); O.add('s_tan', quads(w0[:-1], w0[1:], w1[1:], w1[:-1])); O.add('s_floor', sweep(FU, Z, [(E[-1], Y[-1]), (ew, Y[-1])]))
    yw = lambda s: hh(s, ew); O.add('s_brown', np.concatenate([beam(at(FU, a_, ew - .07, yw(a_) - .5), at(FU, b_, ew - .07, yw(b_) - .5), .1, .12) for a_, b_ in zip(Z[:-1], Z[1:])]))      # the pipe along the top of the back wall
    # small white hatches along the walkway at the roof's front (2015 aerial, satellite)
    from outside import hroof; Tf = Line(F)
    for s in 4.05 + 6.45 * np.arange(17): p, q = roofs.spot(R, [s, s + .5], .127); d = q - p; d[1] = 0; d *= .7 / np.linalg.norm(d); O.add('s_panel', box(p + UP * .16, d, (0, .2, 0), (-d[2] * 1.1, 0, d[0] * 1.1)))
    for i in range(0, 61, 1):
        s = N0 + 3.0 + i * 5.1
        if s > S1 - .5: break
        e0 = float(FU.at(F.P([F.at(FU.P([s], 16.))[0][0]], 0.))[1][0]) + .5; p = at(FU, s, e0, hh(s, e0) - .22); q = at(FU, s, ew + .2, hh(s, ew + .2) - .22); O.add('s_ribs', beam(p, q, .3, .5)); O.add('s_ribs', beam(at(FU, s, ew, hh(s, ew) - .1), at(FU, s, ew, Y[-1]), .3, .3))      # its foot stands half in the back wall, clear of the last row
        if i % 2 == 0: O.add('s_black', box(at(FU, s + 2.55, ew - .08, Y[-1] + 2.35), (at(FU, s + 2.9, ew, 0) - at(FU, s + 2.55, ew, 0)), UP * .19, (at(FU, s + 2.55, ew + .1, 0) - at(FU, s + 2.55, ew, 0)))); p = at(FU, s + 2.5, e0 + 4, hh(s + 2.5, e0 + 4) - .75); O.add('s_black', box(p, (.45, 0, 0), (0, .6, 0), (0, 0, .45)))
    # railing and the small platforms along the roof's front, the name on its edge
    c = Line(F); q = [(.7, .69), (.7, .083)]        # the railing steps back round four pale landings, two gratings lie in front of it (overhead picture)
    for s in (7.05, 39.6, 71.8, 104.2): q += [(s - 2., .083), (s - 1.5, .15), (s + 1.5, .15), (s + 2., .083)]
    roofs.railing(O, R, q + [(LT - 1.3, .083), (LT - 1.3, .69)], post=2.2)
    for s in (20.1, 56.): roofs.path(O, R, [(s - 1.5, .045), (s + 1.5, .045)], 's_plant', 1.9, .09)
    s0 = [float(F.at(FE.P([x], 16.))[0][0]) for x in (112.8, 117.6)]; letters(O, text, c, 'VICTOR TRUMPER STAND', s0[0], s0[1], -.03, 25.16, .32)
    # its end wall by the O'Reilly, from that stand's glass to its own street wall, and the small tower in the angle (overhead picture: the tower's pale roof stands in the sun two metres off the O'Reilly's wall, so close under its roof). Plain: no photo shows either from the street
    n_ = np.array([-R.u[0][1], R.u[0][0]]); n_ *= np.sign(n_ @ (R.F[5] - R.F[0])); t_ = np.r_[np.linspace(16.2, float(R.D[0]) - 4.2, 5), float(R.D[0]) - np.array([3.2, 2.1, 1.1, .75, .5])]; p_ = R.F[0] + R.u[0] * t_[:, None] + n_ * .22; h_ = np.interp(t_, [a if a >= 0 else R.D[0] + a for a, _ in R.und], [b for _, b in R.und]) + .06
    O.add('w_panel', quads(v3(p_[:-1], -.1), v3(p_[1:], -.1), v3(p_[1:], h_[1:]), v3(p_[:-1], h_[:-1]))); q_ = np.array([(97.8, 59.4), (100.4, 60.3), (98.3, 66.9), (95.8, 65.6)]); O.add('s_conc', walls(q_, -.1, 21.8)); O.add('s_grey2', flat(q_, 21.5))
    # its roof ends over the Churchill's: a grey wall fills the step between the two (aerial from the west)
    K = [R.col(t, 0.)[-1] for t in np.linspace(.4, float(R.D[-1]) - 1.6, 14)]; hi = [float(np.interp(np.hypot(*(p[[0, 2]] - R.F[-1])), [t if t >= 0 else R.D[-1] + t for t, _ in R.und], [y for _, y in R.und])) + .06 for p in K]
    O.add('w_panel', np.concatenate([quads(*[np.array([v]) for v in (p + UP * 21.6, q + UP * 21.6, q + UP * b, p + UP * a)]) for p, q, a, b in zip(K[:-1], K[1:], hi[:-1], hi[1:])]))
    return R
