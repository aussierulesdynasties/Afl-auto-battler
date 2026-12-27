"""The north side: Messenger, Bradman and Noble stands under the white crescent roof (photos: MLB opening day 2014, w_04 2025, the 2014 and 2015 aerials)."""
import numpy as np, math
from rake import *
import plan, roofs
from glbkit import box, beam, tube, pipe, quad
NU = Arc((5.22, -19.66), 76.3)          # the second tier's front; every upper part is set out from it
W, E_, UW, WS = -23.7, 59., -23.5, -23.3            # its two ends (degrees), the upper tier's west end, the bronze shaft's edge
AX = 17.7                               # the stand is the same either side of this line
EL, EB, YD, Eu4 = 12.4, 12.9, 20.56, 11.65          # the glass behind the lower and the upper concourses, the deck behind the upper tier
mir = lambda f: (lambda e: 2 * AX - f(e))
FC, BC, GC = plan.RC['N_front'], plan.RC['N_back'], plan.RC['N_glass']


def low_line():
    """The line the lower tier's rows follow: s metres along the fence from bearing 325, d metres out."""
    t = np.linspace(0, 2 * np.pi, 7201)[:-1]; p = plan.fence(0, t); b = (plan.bearing(p) - 325) % 360; k = b <= 110; o = np.argsort(b[k]); return Line(plan.Curve(p[k][o], sm=.002))


def P(a, e, y): return v3(NU.P(a, e), y)[0]


def tiers(O):
    # ---- lower tier, rows along the fence
    N = low_line(); n = 24; nk = 22; El = 1.3 + .85 * np.arange(n + 1); Yl = .72 + .149 * np.arange(n); race, hw = 88.0, 1.95
    ais = [(s, 1.15, 0, nk) for s in (29.3, 39.8, 50.2, 60.7, 70.8, 80.6, 91.9, 102.4, 112.4)] + [(122.5, 1.15, 0, nk), (131.5, 1.15, 0, 15)]
    west = lambda e: 23.4 - .07 * (e - 1.3)
    # its end under the screen (w_03 of 2025, the aerials of 2023, satellite): the rows run back to the wall with the stand's name, a way along behind them
    strip = lambda e: float(np.interp(e, [14.05, El[n]], [132.3, 123.6])); wall = lambda e: 139. + .125 * e if e < 14.06 else min(132.3, float(np.interp(e, [15.9, 21.7], [133.3, 126.3])))
    L = Tier(N, El[:nk + 1], Yl[:nk], west, wall, ais, bare=[(strip, wall, 15, nk)], step=2.8); L.aisles.append(((race, 0), 2 * hw + 1.2, 0, nk - 1)); G, S = L.build(front=0.)
    LB = Tier(N, El[nk:], Yl[nk:], 116.6, wall, [(122.5, 1.15, 0, n - nk)], bare=[(strip, wall, 0, n - nk)], step=2.8); G2, S2 = LB.build(front=Yl[nk - 1]); O.many(G2); O.seat('teal', S2); O.add('s_riser', LB.end(0, par=0., w=.05, base=3.8))
    Z = grid(N, 132.3, 141.05, 2.6); O.add('s_floor', sweep(N, Z, [(14.05, Yl[14]), (14.05, Yl[15]), (15.9, Yl[15])])); O.add('s_floor', sweep(N, np.array([132.2, 133.4]), [(15.8, Yl[15] + .01), (16.8, Yl[15] + .01)]))
    f = lambda o, e, y: v3(N.P(pos(N, (race, o), e), e), y)[0]
    O.add('s_tread', G['tread']); O.add('s_riser', G['riser'])
    mid = G['step'].mean(1); s_, d_ = N.cur.at(mid[:, [0, 2]]); inr = (np.abs((s_ - race)) < hw + .7) & (d_ < El[nk - 1] + .02); O.add('s_step', G['step'][~inr]); O.seat('teal', S)
    # the players' race: from the ground up through the rows between pale walls half a metre thick; the last row runs on above it
    e0, e1 = El[0] - 1.1, El[nk - 1]; ytop = lambda e: L.line(e) + .85; q4 = lambda m, *a: O.add(m, quads(*[f(*x)[None] for x in a])); hh = 2.35
    q4('s_floor', (-hw, e0, .05), (hw, e0, .05), (hw, e1 + 4, .05), (-hw, e1 + 4, .05))
    for q in (-1, 1):
        a, b = q * hw, q * (hw + .55)
        for w in (a, b): q4('s_wall', (w, e0, 0), (w, e1, 0), (w, e1, ytop(e1)), (w, e0, ytop(e0)))
        q4('s_wall', (a, e0, ytop(e0)), (b, e0, ytop(e0)), (b, e1, ytop(e1)), (a, e1, ytop(e1))); q4('s_wall', (a, e0, 0), (b, e0, 0), (b, e0, ytop(e0)), (a, e0, ytop(e0))); q4('s_dark', (a, e1, 0), (a, e1 + 4, 0), (a, e1 + 4, hh), (a, e1, hh))
    q4('s_wall', (-hw - .55, e1, hh), (hw + .55, e1, hh), (hw + .55, e1, ytop(e1)), (-hw - .55, e1, ytop(e1))); q4('s_dark', (-hw, e1 + 4, 0), (hw, e1 + 4, 0), (hw, e1 + 4, hh), (-hw, e1 + 4, hh)); q4('s_dark', (-hw, e1, hh), (hw, e1, hh), (hw, e1 + 4, hh), (-hw, e1 + 4, hh))
    O.add('s_wall', L.end(0, par=.16, w=.25, base=0., r1=nk)); eW = np.linspace(El[0], El[nk], 14); pW = [v3(N.P(west(e) - .12 / N.sc(west(e), e), e), L.line(e) + .16)[0] for e in eW]      # a low kerb, three white rails on it (close-up of 2015)
    for k in (.32, .6, .92): O.add('s_rail', pipe([q + UP * k for q in pW], .03 if k > .9 else .022, 5))
    O.add('s_rail', np.concatenate([post4(q, .92, .03) for q in pW])); O.add('s_wall', L.end(1, par=.12, w=.3, r1=14, base=0.))
    top = Yl[nk - 1] + .149; back = El[nk]
    # floor of the lower concourse: from the last row to the glass line under the second tier
    A = np.r_[np.linspace(-26.5, WS - .01, 4), np.linspace(WS, E_, 38)]; Sg = np.linspace(west(back - .1), 116.6, len(A)); F = N.P(Sg, back); Bk = NU.P(A, np.where(A < WS, 17.5, EL)); O.add('s_floor', quads(v3(F[:-1], top), v3(F[1:], top), v3(Bk[1:], top), v3(Bk[:-1], top)))
    O.add('s_riser', quads(v3(F[:-1], Yl[nk - 1]), v3(F[1:], Yl[nk - 1]), v3(F[1:], top), v3(F[:-1], top)))
    # ---- second tier
    n2 = 10; E2 = .35 + .8 * np.arange(n2 + 1); Y2 = 6.4 + .45 * np.arange(n2); ais2 = [((W, .72), 1.1, 0, n2)] + [(-15. + 9.97 * i, 1.15, 0, n2) for i in range(8)]
    T2 = Tier(NU, E2, Y2, W, E_, ais2, step=2.8, slab=.4); G, S = T2.build(); O.many(G); O.seat('teal', S); O.add('s_soffit', T2.soffit()); O.add('s_led', band(NU, W - .15, E_ + .15, -.12, .2, 6.2, 7.15))
    g, m = glass_rail(NU, W, E_, .1, 7.1, .5); O.add('s_glass', g); O.add('s_rail', m); O.add('s_white', T2.end(0, par=1.05, w=.3)); O.add('s_white', T2.end(1, par=1.05, w=.3))
    y2 = Y2[-1] + .45; e2 = E2[-1]; Z = grid(NU, WS, 63.5, 3.); O.add('s_floor', sweep(NU, Z, [(e2, Y2[-1]), (e2, y2), (EB, y2)])); O.add('s_soffit', sweep(NU, Z, [(e2, y2 - .4), (EB - .05, y2 - .4)])); rail(O, [P(WS, e, y2) for e in (e2, 9.8, 11.2, EB - .1)], 1.1)
    # ---- the glass and columns behind the concourses
    r0, r1 = 13.2, 14.2; yf = 13.65; u0, u1, yc = 17.7, 18.65, 17.4
    for y0, y1, a0, a1, e in ((top, y2 - .4, WS, 63.5, EL), (y2, r0, WS, 62, EB), (yf, yc, WS, 62, EB)):
        Z = grid(NU, a0, a1, 2.9); O.add('s_glaz' if y0 < 6 else 's_glazl', sweep(NU, Z, [(e, y0), (e, y1)]))
        for a in Z: O.add('s_mull', post4(P(a, e - .06, y0), y1 - y0, .05))
        O.add('s_mull', sweep(NU, Z, rect(e - .1, e, (y0 + y1) / 2 - .06, (y0 + y1) / 2 + .06), True))
    O.add('s_grey', band(NU, WS, -17.1, EB - .35, EB - .05, r0, r1))        # the slab's edge between the shaft and the ribbon
    for a in np.arange(-22.2, E_, 5.02): O.add('s_conc', tube(P(a, 9.95, top), P(a, 9.95, yc + .1), .36, n=10))
    # ---- the middle level: ribbon, black seats behind glass in the west, boxes round the rest
    m0, m1, mb = -17.1, 2 * AX + 17.1, -1.4; O.add('s_led', band(NU, m0, m1, 8.95, 9.25, r0, r1)); O.add('s_soffit', sweep(NU, grid(NU, m0, m1, 3), [(9.2, r0), (EB - .05, r0)])); O.add('s_floor', sweep(NU, grid(NU, m0, mb, 3), [(9.2, yf), (EB - .05, yf)]))
    T3 = Tier(NU, [9.35, 10.17, 10.99, 11.81, 12.63], [yf + .1, yf + .52, yf + .94, yf + 1.36], m0 + .2, mb - .2, [(a, 1.1, 0, 4) for a in (-12.6, -7.6)], step=2.8); G, S = T3.build(front=yf); O.many(G); O.seat('black', S)
    O.add('s_floor', sweep(NU, grid(NU, m0, mb, 3), [(12.63, yf + 1.36), (EB - .05, yf + 1.36)])); g, m = glass_rail(NU, m0, mb, 9.1, r1 - .04, .5); O.add('s_glass', g); O.add('s_rail', m)
    Z = grid(NU, mb, m1, 2.9); O.add('s_grey', sweep(NU, Z, [(9.25, r1), (9.8, r1 + .2), (9.8, 15.9), (10.6, 15.9)])); O.add('s_glazl', sweep(NU, Z, [(10.6, 15.9), (10.6, yc)]))
    for a in Z[::2]: O.add('s_mull', post4(P(a, 10.55, 15.9), yc - 15.9, .07)); O.add('s_mull', beam(P(a, 9.76, r1 + .2), P(a, 9.76, 15.9), .05, .05))
    for a in (m0, mb, m1): O.add('s_wall', wallr(a, 9.2, EB - .05, yf, yc))
    # ---- upper tier: 21 rows, two blocks with the open gap between them (w_04 of 2025 and MLB 2014, both cameras solved together)
    nu = 21; Eu = 8.25 + .85 * np.arange(nu + 1); Yu = 18.66 + .49 * np.arange(nu); LO = 4
    crest = lambda e: float(np.interp(e, [17.2, 19.8, 22.8, 24.3, 25.3, 26.1], [-16.6, -14.5, -12.1, -10.6, -8.2, -6.8])); g1 = lambda e: float(np.interp(e, [21.7, 24.4, 26.1], [13.15, 10.3, 7.6])); g2 = mir(g1); rA, rB = 4, 9
    A1 = (-13.5, -5.6, 1.3, 9.2); A2 = tuple(2 * AX - a for a in A1[::-1]); w = 1.9; so = w / 2 + .16 + .55; UE = 2 * AX - UW
    def ups(As):
        a_ = []; d_ = []; r = LO
        for a in As:
            d_.append(dict(at=a, w=w, a=rA - r, b=rB - r, open=1)); far = 1 if a == A1[0] else -1 if a == A2[-1] else 0        # the outermost pits keep the aisle on their inner side all the way up
            for q in (-1, 1): a_.append(((a, q * so), 1.1, 0, nu - r if q == far else rB - r + 1))
            if not far: a_.append(((a, 0.), 1.15, rB - r, nu - r))
        return a_, d_
    # rows 0-3 run the whole length
    low = Tier(NU, Eu[:LO + 1], Yu[:LO], UW, UE, [(a, 1.15, 0, LO) for a in A1 + A2 + (-21.4, 14.7, 2 * AX - 14.7, 2 * AX + 21.4)], step=2.8); G, S = low.build(); O.many(G); O.seat('teal', S)
    for lo, hi, As, sd in ((crest, g1, A1, 0), (g2, mir(crest), A2, 1)):
        a_, d_ = ups(As); pc = 10.05 if sd == 0 else 2 * AX - 10.05; B = Tier(NU, Eu[LO:], Yu[LO:], lo, hi, a_, d_, bare=[((pc, -.6), (pc, .6), 18 - LO, 21 - LO)], step=2.8); G, S = B.build(front=Yu[LO - 1]); O.many(G); O.seat('teal', S); O.add('s_soffit', B.soffit())
        O.add('s_wall', post8(P(pc, 24.9, B.line(24.9) - .3), R_UNDER(pc, 24.9) - B.line(24.9) + .7, .42))
        for d in B.doors:      # two steps up from the aisle below to its floor
            h0, h1 = Yu[LO - 1], Yu[LO]; hm = (h0 + h1) / 2; ed = Eu[LO]; z = [np.array([NU.P(pos(NU, B.off(d['at'], o), e), e)[0] for o in (-.575, .575)]) for e in (ed - .3, ed)]; zz = np.array([NU.P(pos(NU, B.off(d['at'], o), ed), ed)[0] for o in (-w / 2 - .16, w / 2 + .16)])
            O.add('s_step', quads(v3(z[0][:1], h0), v3(z[0][1:], h0), v3(z[0][1:], hm), v3(z[0][:1], hm))); O.add('s_step', quads(v3(z[0][:1], hm), v3(z[0][1:], hm), v3(z[1][1:], hm), v3(z[1][:1], hm))); O.add('s_riser', quads(v3(zz[:1], h0), v3(zz[1:], h0), v3(zz[1:], h1), v3(zz[:1], h1)))
            for k in (0, 1): O.add('s_step', quads(v3(z[0][k:k + 1], h0), v3(z[1][k:k + 1], h0), v3(z[1][k:k + 1], hm), v3(z[0][k:k + 1], hm)))
        for d in B.doors: R = B.door(d); O.add('s_floor', R['floor']); O.add('s_wall', R['side']); O.add('s_wall', R['lintel'])
        q = 0 if sd == 0 else 1; O.add('s_wall', B.end(1 - q, par=1.0, w=.45, base=None, r0=0)); O.add('s_bronze', B.end(q, par=.8, w=.45, r0=1))
        if sd == 1:
            ee = np.linspace(Eu[5] + .4, Eu[-1], 60); xz = np.array([NU.P(2 * AX - crest(e), e)[0] for e in ee]); L_ = np.r_[0, np.cumsum(np.hypot(*np.diff(xz, axis=0).T))]; at = lambda u: np.array([np.interp(u, L_, xz[:, 0]), np.interp(u, L_, xz[:, 1])]); hi = lambda u: B.line(float(np.interp(u, L_, ee))) - B.slab + .1
            T_ = L_[-1]; dr = [(T_ * f, w) for f, w in ((.36, 1.7), (.57, 2.4), (.84, 1.2), (.94, 1.))]; cut = sorted({0., T_} | {x for m, w in dr for x in (m - w / 2, m + w / 2)} | set(np.linspace(0, T_, 14))); yd = YD
            for u0_, u1_ in zip(cut[:-1], cut[1:]):
                p, q = at(u0_), at(u1_); isd = any(m - w / 2 - .01 < (u0_ + u1_) / 2 < m + w / 2 + .01 for m, w in dr); lo = yd + 2.4 if isd else yd; O.add('s_wall', quads(*[v3(x, y) for x, y in ((p, lo), (q, lo), (q, max(lo, hi(u1_))), (p, max(lo, hi(u0_))))]))
                if isd:
                    t = (q - p) / np.hypot(*(q - p)); inn = np.array([-t[1], t[0]]); inn = inn * np.sign(inn @ (NU.c - p)) * .7; O.add('s_dgrey', quads(v3(p + inn, yd), v3(q + inn, yd), v3(q + inn, lo), v3(p + inn, lo))); O.add('s_wall', quads(v3(p, lo), v3(q, lo), v3(q + inn, lo), v3(p + inn, lo)))
                    for x in (p, q): O.add('s_wall', quads(v3(x, yd), v3(x + inn, yd), v3(x + inn, lo), v3(x, lo)))
        # the crest: a wall, then 1.4 m glass on dark posts, following the outline up from the end, small lights on posts
        cp = .8 - .49; e9 = Eu[-1]; f0, f1 = (crest, g1) if sd == 0 else (g2, mir(crest)); Z = grid(NU, f0(e9), f1(e9), 1.5, e9); O.add('s_bronze', sweep(NU, Z, rect(e9 - .02, e9 + .2, Yu[-1] - .5, Yu[-1] + .49 + .8), True))
        rail(O, [P(a, e9 + .1, Yu[-1] + 1.29) for a in Z], 1.35); cw = crest if sd == 0 else mir(crest); gw = g1 if sd == 0 else g2
        rail(O, [P(cw(e), e, 0) + UP * (B.line(e) + .8) for e in np.r_[np.arange(17.2, 24.5, .75), 24.7, 25.1, 25.5, 25.8, e9]], 1.35); rail(O, [P(gw(e), e, 0) + UP * (B.line(e) + 1.0) for e in np.r_[np.arange(21.7, 24.5, .68), 25., 25.6, e9]], 1.35)
        for e, fn in ((19.3, cw), (24.6, cw), (23.4, gw)): c = P(fn(e), e, B.line(e) + .8); O.add('s_post', post4(c, 2.3, .04)); v = P(fn(e), e - 1, 0) - P(fn(e), e, 0); O.add('s_post', box(c + UP * 2.35 + v * .1, np.cross(v, UP) * .27, (0, .1, 0), v * .16))
    O.add('s_led', band(NU, UW - .15, UE + .15, 7.75, 8.05, u0, u1)); g, m = glass_rail(NU, UW, UE, 7.95, u1 - .04, .62); O.add('s_glass', g); O.add('s_rail', m); O.add('s_soffit', sweep(NU, grid(NU, UW, UE, 3), [(7.9, u0), (8.4, yc), (EB, yc)]))
    O.add('s_white', low.end(0, par=1.0, w=.3)); O.add('s_white', low.end(1, par=1.0, w=.3))
    for a0, a1 in ((g1(12.), g2(12.)), (WS, -16.6), (2 * AX + 16.6, 62.)): O.add('s_floor', sweep(NU, grid(NU, a0, a1, 3), [(Eu[LO], Yu[LO - 1]), (Eu[LO], Yu[LO]), (EB, Yu[LO])]))
    # the timber walls seen through the two pits (w_04, MLB 2014)
    for a in (A1[0], A1[3]): O.add('s_timber', sweep(NU, grid(NU, a - 1.6, a + 1.6, 2.), [(22.5, YD), (22.5, 23.6)]))
    return top, y2, Yu[rA]


def post8(p, h, r): return tube(p, p + UP * h, r, n=10)


def wallr(a, e0, e1, y0, y1, w=.12):
    f = lambda o, e, y: P(pos(NU, (a, o), e), e, y); return np.concatenate([quads(*[np.array([f(o, *q)]) for q in ((e0, y0), (e1, y0), (e1, y1), (e0, y1))]) for o in (-w, w)] + [quads(*[np.array([x]) for x in (f(-w, e0, y0), f(w, e0, y0), f(w, e0, y1), f(-w, e0, y1))])])


def rail(O, pts, h, post=.035):
    """Glass on dark posts along points in space (feet of the glass)."""
    Q = np.array(pts); O.add('s_glass', quads(Q[:-1] + UP * .1, Q[1:] + UP * .1, Q[1:] + UP * h, Q[:-1] + UP * h))
    for q in Q: O.add('s_post', post4(q, h + .08, post))


def roof(O, text):
    U = np.linspace(0, 1, 73); F = FC.P(1.6 + U * (FC.L - 1.6)); sb = 1.8 + U * (BC.L - 1.8); B = BC.P(sb, np.interp(sb, [0, 98, 112, 126, 148, 157, 165], [0, 0, 1.0, 2., 2., 1.2, .2]) * OUTW) + (-.18, -.49); n = len(U)        # the outline was read off the overhead for an edge 31.0 up; it is 33.0 (w_04: sky under it at the top of the frame)
    w = np.sin(np.pi * np.clip(U, .02, .98)) ** .55
    def y(u, t): return (1 - t) * 31.3 + t * (33.0 - 1.7 * np.clip(((1 - u) - .8) / .2, 0, 1) + 2.7 * np.sin(np.pi * np.clip((u - .06) / .88, 0, 1)) ** .8) + (2.7 - 1.1 * t) * np.sin(np.pi * np.clip(t, 0, 1)) ** .9 * np.sin(np.pi * np.clip(u, .02, .98)) ** .55
    D = np.hypot(*(B - F).T); tb = 2.0 / D
    # where the solid roof starts: the glass line crossing each front-to-back line
    tg = []
    for i in range(n):
        t = np.linspace(0, .7, 400); q = F[i] + (B[i] - F[i]) * t[:, None]; s, d = GC.at(q); ok = (s > .3) & (s < GC.L - .3); k = np.flatnonzero(ok & (d >= 0)); tg.append(t[k[0]] if len(k) and k[0] > 0 else tb[i])
    tg = np.maximum(np.array(tg), tb); pt = lambda i, t, dy=0.: np.r_[(F[i] + (B[i] - F[i]) * t)[0], y(U[i], t) + dy, (F[i] + (B[i] - F[i]) * t)[1]]
    col = lambda ts, dy=0.: np.array([pt(i, ts[i], dy) for i in range(n)]); sh = lambda A, C: quads(A[:-1], A[1:], C[1:], C[:-1])
    lip = [col(np.zeros(n), -.38), col(np.zeros(n)), col(tb)]; O.add('s_roof', sh(lip[0], lip[1])); O.add('s_roof', sh(lip[1], lip[2])); K = 9
    ti = 1 - 1.9 / D; rows = [col(tg + (ti - tg) * k / K) for k in range(K + 1)]; gut, edge = col(ti, -.3), col(np.ones(n)); O.add('s_plant', sh(rows[-1], gut)); O.add('s_roof', sh(gut, edge))
    tone = np.array([1, 1, 2, 1, 1, 0, 1, 1, 1, 2, 1, 0])        # the sheets: long narrow ribs with a slight change of tone from one to the next (overhead picture)
    for k, (a, b) in enumerate(zip(rows[:-1], rows[1:])):
        for v, m_ in enumerate(roofs.TONE): g = tone[(np.arange(n - 1) * 5 + (k // 4) * 7) % 12] == v; O.add(m_, quads(a[:-1][g], a[1:][g], b[1:][g], b[:-1][g]))
    for h_ in np.arange(1., n - 1): i_ = int(h_); q_ = np.array([r[i_] + (r[min(i_ + 1, n - 1)] - r[i_]) * (h_ - i_) for r in rows]) + UP * .05; w_ = rows[5][min(i_ + 1, n - 1)] - rows[5][i_ if i_ < n - 1 else i_ - 1]; w_ = w_ / np.linalg.norm(w_) * .06; O.add('s_roofd', quads(q_[:-1] - w_, q_[:-1] + w_, q_[1:] + w_, q_[1:] - w_))
    rows += [edge]; under = [col(tg + (1 - tg) * k / 4, 0) - UP * (1.55 * (1 - k / 4) ** .7 + .32) for k in range(5)]
    for a, b in zip(under[:-1], under[1:]): O.add('s_under', sh(a, b))
    O.add('s_roof', sh(rows[-1], under[-1])); O.add('s_white', sh(rows[0], under[0]))
    # the crescent of blue glass between the front beam and the solid roof, on white ribs
    gl = tg > tb + 1e-4; i0, i1 = np.flatnonzero(gl)[[0, -1]]; a, b = lip[2], rows[0]; O.add('s_glassb', sh(a[i0 - 1:i1 + 2] - UP * .12, b[i0 - 1:i1 + 2] - UP * .12))
    ip = lambda A, u: np.array([np.interp(u, U, A[:, k]) for k in range(3)]).T
    for u in np.linspace(U[i0] + .012, U[i1] - .012, 28):
        p, q = ip(a, u), ip(b, u)
        if np.linalg.norm(q - p) > .5: O.add('s_white', beam(p - UP * .1, q - UP * .1, .2, .34))
    # front beam: pale panels leaning back under the lip, with struts from the lip to its foot
    aF = np.degrees(np.arctan2(F[:, 0] - NU.c[0], NU.c[1] - F[:, 1])); bot = np.interp(aF, [-21.7, -12.5, -6.7, -1.1, 10.9, 17., 33.6, 38.5, 48., 57.], [30.15, 30.05, 29.9, 29.75, 29.55, 29.45, 29.45, 29.75, 30.05, 30.15]); t1, t2 = 1.2 / D, 2.3 / D; v = lambda ts, yy: np.c_[(F + (B - F) * ts[:, None])[:, 0], yy, (F + (B - F) * ts[:, None])[:, 1]]
    top = v(t1, np.full(n, 30.92)); foot = v(t2, bot); wb = np.interp(U, [0, .12, .3, .45, .85, 1], [3.2, 3., 1.8, 1.6, 1.6, 3.]) / D; fb = v(t2 + wb, np.interp(aF, [-21.7, -12.4, -7.4, 1., 10., 28., 40., 48., 57.], [29.7, 29.2, 28.85, 28.5, 28.45, 28.45, 28.8, 29.2, 29.7])); bk = v(t2 + wb, np.full(n, 31.0)); O.add('s_roof', sh(lip[0], top)); O.add('s_panel', sh(top, foot)); O.add('s_soffit', sh(foot, fb)); O.add('s_panel', sh(fb, bk))
    LL = np.r_[0, np.cumsum(np.hypot(*np.diff(F, axis=0).T))]
    for s in np.arange(4., LL[-1] - 2, 7.): u = np.interp(s, LL, U); O.add('s_white', beam(ip(lip[0], u) + [0, .06, 0], ip(foot, min(1, u + .012)) + [0, .1, 0], .16, .16))
    for s in np.arange(1., LL[-1], 3.5): u = np.interp(s, LL, U); O.add('s_mull', beam(ip(top, u) - [0, .02, 0], ip(foot, u) + [0, .02, 0], .05, .06))
    # the two folded tips
    for i in (0, n - 1):
        q = [lip[0][i], lip[1][i], lip[2][i]] + [r[i] for r in rows] + [r[i] for r in under[::-1]] + [foot[i]]; c = np.mean(q, 0); O.add('s_panel', np.array([[c, q[j], q[(j + 1) % len(q)]] for j in range(len(q))]))
    # letters on the front beam
    for word in SIGN:
        u0, u1 = np.interp(SIGN[word], aF, U); m = text(word); m = m - [m[..., 0].min(), 0]; k = m[..., 0].max(); uu = np.interp(m[..., 0] / k, [0, 1], [u0, u1]); vv = .12 + m[..., 1] / m[..., 1].max() * .55; a, b = ip(foot, uu.ravel()), ip(top, uu.ravel()); T = a + (b - a) * vv.ravel()[:, None]
        nrm = np.cross(ip(foot, .52) - ip(foot, .5), ip(top, .5) - ip(foot, .5)); nrm /= np.linalg.norm(nrm); nrm *= -np.sign(nrm @ (np.r_[plan.C0[0], 30, plan.C0[1]] - ip(foot, .5))) * -1; O.add('s_letter', (T + nrm * .05).reshape(-1, 3, 3))
    # the safety rail behind the glass (MLB 2014 from the field, the 2014 aerial)
    r = np.array([pt(i, tg[i] + .6 / D[i]) for i in range(i0 + 3, i1 + 1)]); O.add('s_rail', pipe(r + UP * 1.05, .035, 4)); O.add('s_rail', pipe(r + UP * .55, .03, 4))
    for q in r[::1]: O.add('s_rail', post4(q, 1.05, .03))
    return dict(F=F, B=B, U=U, y=y, pt=pt, under=under, rows=rows)


SIGN = {'M A NOBLE STAND': (-.4, 9.3), 'DON BRADMAN STAND': (28.5, 39.8)}         # degrees (MLB 2014)


def under_at(R, a, e):
    """Height of the roof's underside over a place."""
    from scipy.interpolate import griddata
    q = np.concatenate(R['under']); p = NU.P(a, e)[0]; h = griddata(q[:, [0, 2]], q[:, 1], [p], 'linear')[0]; return float(h) if h == h else float(griddata(q[:, [0, 2]], q[:, 1], [p], 'nearest')[0])


def frame(O, R):
    """Masts and struts that carry the roof (w_04, MLB 2014)."""
    tb = lambda a, b, r=.28: O.add('s_white', tube(a, b, r, n=10)); base = lambda a, e, y1, r: O.add('s_conc', box(P(a, e, (YD - .1 + y1) / 2), (P(a + .5, e, 0) - P(a - .5, e, 0)) / np.linalg.norm(P(a + .5, e, 0) - P(a - .5, e, 0)) * r, (0, (y1 - YD + .1) / 2, 0), (P(a, e + 1, 0) - P(a, e, 0)) * r))
    def up(f, a, e, y):         # from the foot through a place on the photo's line of sight up to the roof's underside
        g = P(a, e, y); d = g - f; k = 1.
        for _ in range(12): q = f + d * k; A = math.degrees(math.atan2(q[0] - NU.c[0], NU.c[1] - q[2])); k = (under_at(R, A, float(np.hypot(q[0] - NU.c[0], q[2] - NU.c[1]) - NU.R)) + .3 - f[1]) / d[1]
        tb(f, f + d * k, .24)
    for m in (lambda a: a, lambda a: 2 * AX - a):
        base(m(-17.1), 13.5, 22.9, .63); t = P(m(-17.05), 13.5, 0); t[1] = under_at(R, m(-17.05), 13.5) + .3; tb(P(m(-17.05), 13.5, 22.8), t, .29); tb(P(m(-17.25), 13.6, 22.8), P(m(-21.75), -3.4, 30.1), .24)
    base(17.6, 13., 22.95, .75); base(19.4, 13., 22.2, .45); f, g = P(17.6, 13., 22.8), P(19.4, 13., 22.1)
    for a in (15., 17.7, 20.): up(f, a, 16., 30.76)
    tb(f, P(18.8, -11.8, 28.95), .24); tb(g, P(27.4, -11.8, 28.95), .24)
    # catwalks with lamps hung under the front beam
    for a0, a1 in ((-8.3, -.1), (2 * AX + .1, 2 * AX + 8.3)):
        Z = np.linspace(a0, a1, 9)
        for e in (-7.2, -5.4):
            for y in (26.95, 28.2, 29.2): O.add('s_white', pipe([P(a, e, y) for a in Z], .05, 4))
            for a in Z: O.add('s_white', post4(P(a, e, 26.95), 3.2, .05))
        for a, b in zip(Z[:-1], Z[1:]):
            O.add('s_mull', quads(*[np.array([P(q, e, 26.97)]) for q, e in ((a, -7.2), (b, -7.2), (b, -5.4), (a, -5.4))])); O.add('s_white', beam(P(a, -7.2, 26.95), P(b, -7.2, 28.2), .05, .05)); m = P((a + b) / 2, -7.35, 27.5); ax = (P(b, 0, 0) - P(a, 0, 0)); ax /= np.linalg.norm(ax); O.add('s_black', box(m, ax * .32, (0, .28, 0), np.cross(ax, UP) * .14))
            O.add('s_lampw', box(m + (P((a + b) / 2, -8.35, 0) - P((a + b) / 2, -7.35, 0)) * .15, ax * .27, (0, .23, 0), np.cross(ax, UP) * .02))


# the north-west building (satellite less its lean, front corner between that, w_04 and the 2020 Members photo): front left, front right, then round the back from the west
FL, FR = np.array([-35.2, -104.4]), np.array([-24.7, -111.])
NWB = [(-45.9, -127.5), (-43.2, -134.8), (-22., -144.7), (-15.6, -147.4), (-10.4, -133.), (-11.5, -125.9), (-24.1, -120.2)]
NMID = [(15.5, -131), (18, -138), (22.5, -144.5), (27, -144.5), (52, -137.5), (54, -133), (53.8, -118.5), (45, -121)]
NEB = [(61, -113.3), (67.2, -126), (69.8, -130), (74, -130), (79., -124.4), (80.9, -105), (81.3, -97.), (79.2, -97.)]
OUTW = 1.
WTOW = [(-49.8, -107.), (-42.6, -110.6), (-38.7, -102.8), (-45.8, -98.8)]        # satellite; the bearings of the 2020 Members photo agree within .3 m


def ribbed(O, Pg, y0, y1, mat='s_bronzed', rib='s_bronzer', pitch=.42, d=.12, closed=True, sg=0):
    """Metal cladding on upright ribs."""
    Pg = np.asarray(Pg, float); O.add(mat, walls(Pg, y0, y1, closed)); Q = np.roll(Pg, -1, 0) if closed else Pg[1:]; ar = .5 * np.sum(Pg[:, 0] * np.roll(Pg[:, 1], -1) - np.roll(Pg[:, 0], -1) * Pg[:, 1]); sg = sg or (1 if ar > 0 else -1)
    for a, b in zip(Pg, Q):
        L = np.hypot(*(b - a)); u = (b - a) / L; n = np.array([u[1], -u[0]]) * sg
        for s in np.arange(pitch / 2, L, pitch): q = a + u * s; O.add(rib, strip4(q, u * .07, n * d, y0, y1))


def belt(O, Pg, ys, mat, sg=0):
    """The level joints round a clad building, a hand proud of its ribs."""
    Pg = np.asarray(Pg, float); closed = not sg; Q = np.roll(Pg, -1, 0) if closed else Pg[1:]; ar = .5 * np.sum(Pg[:, 0] * np.roll(Pg[:, 1], -1) - np.roll(Pg[:, 0], -1) * Pg[:, 1]); sg = sg or (1 if ar > 0 else -1); d = Q - Pg[: len(Q)]; d /= np.hypot(*d.T)[:, None]; n = np.c_[d[:, 1], -d[:, 0]] * sg
    m = (n + np.roll(n, 1, 0)) if closed else np.r_[n[:1], n[1:] + n[:-1], n[-1:]]; m /= np.hypot(*m.T)[:, None]; R = Pg + m * .16
    for y in ys: O.add(mat, walls(R, y - .1, y + .1, closed)); J = np.roll(np.arange(len(R)), -1) if closed else np.arange(1, len(R)); I = np.arange(len(J)); [O.add(mat, quads(v3(Pg[I], h), v3(Pg[J], h), v3(R[J], h), v3(R[I], h))) for h in (y - .1, y + .1)]


def strip4(q, u, n, y0, y1):
    p = np.array([q - u, q - u + n, q + u + n, q + u]); return quads(v3(p[:-1], y0), v3(p[1:], y0), v3(p[1:], y1), v3(p[:-1], y1))


def round_off(Pg, r=3., k=4):
    """A plan outline with its corners rounded."""
    Pg = np.asarray(Pg, float); R = []
    for i in range(len(Pg)):
        a, b, c = Pg[i - 1], Pg[i], Pg[(i + 1) % len(Pg)]; u, v = (a - b) / np.hypot(*(a - b)), (c - b) / np.hypot(*(c - b)); q = min(r, .45 * np.hypot(*(a - b)), .45 * np.hypot(*(c - b)))
        for t in np.linspace(0, 1, k): R.append((1 - t) ** 2 * (b + u * q) + 2 * t * (1 - t) * b + t * t * (b + v * q))
    return np.array(R)


def outside(O, top, y2):
    """The base of the stand, its deck at 20 m, the three bronze plant buildings and the west end's fin."""
    yd = YD; b0, b1, b2 = 22.45, 25.4, 25.6; rd = round_off([tuple(FL)] + NWB + [tuple(FR)], 4.)[4:-4]; fu = (FR - FL) / np.hypot(*(FR - FL)); inn = np.array([fu[1], -fu[0]]); inn *= np.sign(inn @ (rd[8] - FL)); SR = FL + fu * 5.2; pc = 1.3
    # the north-west building: bronze cladding, its top storey over the deck a glass room you see through to the trees (MLB 2014, w_04), a white side wall at its front corner
    al = np.r_[[FL], rd, [FR]]; sg = 1 if np.sum(al[:, 0] * np.roll(al[:, 1], -1) - np.roll(al[:, 0], -1) * al[:, 1]) > 0 else -1; wd = (rd[0] - FL) / np.hypot(*(rd[0] - FL)); wo = np.array([wd[1], -wd[0]]); wo *= np.sign(wo @ (FL - al.mean(0))); ws = FL + wd * 6.; mulls = lambda p, q, w: O.add('s_mull', np.concatenate([post4(np.r_[p[0], yd, p[1]] + np.r_[q[0] - p[0], 0, q[1] - p[1]] * f, b0 - yd, w) for f in np.linspace(0, 1, max(2, int(np.hypot(*(q - p)) / 2.4) + 1))]))
    # its west side from the front (close-ups w_08, w_09): a bare concrete end wall 2.8 m deep, a dark slot with steel gratings, then the bronze
    e = FL + wd * 2.8; O.add('s_conc', walls(np.array([FL, e]), 0, b1, False)); O.add('s_conc', prism(np.array([e, e + wd * .3, e + wd * .3 - wo * .9, e - wo * .9]), 0, b1 - .5)); O.add('s_dark', walls(np.array([e - wo * .9, ws - wo * .9, ws]), 0, b1, False)); [O.add('s_grey', prism(np.array([e, ws, ws - wo * .85, e - wo * .85]), y, y + .22)) for y in (7.2, 18.4, 19.3, 23.6, 24.6)]
    # its street side (an_0_1.jpeg through its own camera, an_3_5.jpeg): bronze round both ends, five storeys of glass between them, the west half behind open fins and down to the ground, the rest over a stone base with a deep opening in it
    fd = (rd[8] - rd[7]) / np.hypot(*(rd[8] - rd[7])); fi = np.array([-fd[1], fd[0]]); fi *= np.sign(fi @ (al.mean(0) - rd[7])); at = lambda s, i=0.: rd[7] + fd * s + fi * i; e1, e2, k1, k0 = at(15.4), at(12.6), at(5.9), at(5.2); wg = list(rd[4:8]) + [k0]; east = [e1] + list(rd[8:]) + [FR]; W = lambda m, p, y0, y1: O.add(m, walls(np.array(p), y0, y1, False))
    ribbed(O, [ws] + list(rd[:5]), 0, b1, closed=False, sg=sg); ribbed(O, east, 6.9, b1, closed=False, sg=sg)
    for g_, y0 in ((wg, 0), ([k1, e1], 6.9)): W('s_glaz', g_, y0, yd); W('s_glass', g_, yd, b0); W('s_glaz', g_, b0, b1)
    W('s_stone', [k0, k1], 0, b1); mq = [k0 + fd * .02] + [at(s) for s in (3.4, 1.45, -.4)] + [rd[6], rd[5]] + [at(s) for s in np.arange(7.85, 15.2, 1.95)]; tn = np.array([fd * .045, -fi * .1]); O.add('s_mull', np.concatenate([strip4(q, *tn, 0 if n < 6 else 6.9, b1) for n, q in enumerate(mq)]))
    # the open fins before the glass: blades a foot deep, all turned one way. From the north-west you look straight along them (an_0_1), from the street front they close up to a bronze wall (an_3_5)
    for g_, y0, y1 in ((wg, 3.9, b1 + .1), ([k1, e1], 6.9, b1 - .05)):
        for a, b in zip(g_[:-1], g_[1:]):
            h_ = np.hypot(*(b - a)); u_ = (b - a) / h_; bl = (np.array([u_[1], -u_[0]]) * sg * .9 - u_ * .44) * .3; O.add('s_bronzer', np.concatenate([strip4(a + u_ * s + bl * .3, u_ * .018, bl, y0, y1) for s in np.arange(.2, h_, .42)]))
    belt(O, wg, (7.1, 14.95), 's_mull', sg); belt(O, [k1, e1], (6.95, 14.95), 's_mull', sg); belt(O, list(rd[4:14]), (10.65, 20.75), 's_dark', sg); belt(O, wg[:-1] + [e1], (b1 - .1,), 's_dark', sg)
    W('s_stone', [e2, k1], 0, 6.9); W('s_stone', [e1] + list(rd[8:11]) + [(-20.1, -145.), (-19.2, -144.3), (-17.8, -143.3), (-14.3, -144.)], 0, 6.9); W('s_stone', [e1, e1 + fi * 4.], 0, 6.9); W('s_stone', [e2, e2 + fi * 4.], 0, 6.9); W('s_dgrey', [e2 + fi * 4., e1 + fi * 4.], 0, 6.9); O.add('s_soffit', flat([e1, e1 + fi * 4., e2 + fi * 4., e2], 6.9)); O.add('s_soffit', flat(east + [(-23.2, -140.1)], 6.9))
    O.add('s_bronze', flat(al, b1)); O.add('s_soffit', flat(al, b0)); O.add('s_floor', flat(al, yd)); ov = np.r_[[FL + inn * 3, *rd, FR + inn * 3]]; ov = ov.mean(0) + (ov - ov.mean(0)) * .88; O.add('s_bronzed', walls(ov, b1, b2)); O.add('s_grey', flat(ov, b2))
    for w, h in (([(-28.6, -135.3), (-21.8, -138.), (-19.2, -132.8), (-26., -129.6)], .25), ([(-24.4, -123.7), (-15.6, -127.8), (-14.7, -125.8), (-23., -121.8)], 1.1), ([(-21.6, -141.4), (-17.6, -142.9), (-13.9, -134.4), (-17.7, -132.9)], .5), ([(-18.3, -131.6), (-15.8, -132.6), (-14., -128.9), (-15.9, -127.9)], .9)): O.add('s_plant', flat(w, b2 + h)); O.add('s_plant', walls(w, b2 - .05, b2 + h))      # its plant, off the satellite: the pale slab, the hut on the stand's side, the machine yard at the east end
    ribbed(O, [FR, FL], b0, b1, closed=False, sg=sg); O.add('s_glass', walls(np.array([FL + fu * pc, FR]), yd, b0, False)); mulls(FL + fu * pc, FR, .05)
    # a pale column up to the glass room, the bronze shaft between it and the second tier with the deck's glass along its top
    q_ = [FL, FL + fu * 1.15, FL + fu * 1.15 - inn * 1.9, FL - inn * 1.9]; O.add('s_conc', prism(np.array(q_), 0, 23.2)); ribbed(O, [SR, FL + fu * pc], 0, yd + .1, closed=False, sg=sg); O.add('s_white', prism(np.array([FL + fu * pc - inn * .25, SR - inn * .25, SR + inn * .15, FL + fu * pc + inn * .15]), yd + .1, yd + .3))
    we = NU.P(WS, EB)[0]; O.add('s_glazl', walls(np.array([we, SR]), top, yd - .4, False)); rail(O, v3(np.array([SR + (NU.P(WS, Eu4)[0] - SR) * f for f in np.linspace(0, 1, 4)]), yd), 1.1)
    # deck outline
    dk = [(84.4, -70), (81.3, -97), (79.2, -97), (61, -113.3), (67.2, -126), (54, -133), (53.8, -118.5), (45, -121), (15.5, -131), (22, -147), (22, -151), (-17.8, -151), (-17.8, -146.5), (-15.6, -147.4), (-10.4, -133.), (-11.5, -125.9), (-24.1, -120.2), tuple(FR), tuple(SR)] + [tuple(q) for q in NU.P(np.linspace(WS, 62.5, 14), EB)]
    O.add('s_deck', flat(dk, yd)); O.add('s_soffit', flat(dk, yd - .4))
    ep = [(84.4, -70), (81.3, -97)]; ribbed(O, ep, 0, yd, 's_grey2', 's_grey2', 1.6, .1, False)
    O.add('s_grey2', walls([(54, -133), (67.2, -126)], 0, yd, False)); __import__('front').build(O)
    for q in (ep, [(67.2, -126), (54, -133)], [(15.5, -131), (22, -147), (22, -151), (-17.8, -151), (-17.8, -146.5)]):
        for a, b in zip(q[:-1], q[1:]): a, b = np.array(a, float), np.array(b, float); m = max(2, int(np.hypot(*(b - a)) / 2)); rail(O, v3(a + (b - a) * np.linspace(0, 1, m + 1)[:, None], yd), 1.1, .025)
    for Pg, h in ((NMID, 25.4), (NEB, 25.4)):
        r = round_off(Pg, 3. if Pg is NMID else 2.2); O.add('s_blue', walls(r + (r - r.mean(0)) / np.hypot(*(r - r.mean(0)).T)[:, None] * .22, h - .34, h - .06)); c = r.mean(0); ri = r - (r - c) / np.hypot(*(r - c).T)[:, None] * .3; O.add('s_plant', flat(ri, h - 1.3)); O.add('s_bronzed', walls(ri, h - 1.3, h)); j = np.roll(np.arange(len(r)), -1); O.add('s_bronzed', quads(v3(r, h), v3(r[j], h), v3(ri[j], h), v3(ri, h)))
        if Pg is NMID: ribbed(O, r, 7.1, h); O.add('s_stone', walls(r, 0, 7.1)); belt(O, r, (10.65, 20.6), 's_grey2')
        else:       # its south end is clad in the stand's own pale panels, the rest dark; a slate wedge and a pale plant room inside the rim (2014 aerial, satellite)
            e = np.flatnonzero((r[:, 0] > 80.5) & (r[:, 1] > -105.5)); k = [np.array([80.9, -105.])] + [r[i] for i in e if r[i][1] > -104.9]; ribbed(O, k, 0, h, 's_grey2', 's_grey2', 1.6, .1, False)
            m = max(e); ribbed(O, np.concatenate([np.roll(r, -m, 0), [k[0]]])[:-1][: len(r) - len(k) + 1].tolist() + [k[0].tolist()], 0, h, closed=False)
            for z in (-107.1, -112.7, -118.5): x = np.interp(z, [-124.4, -105], [79., 80.9]); O.add('s_rail', post4(np.array([x + .22, 7., z]), 12., .09))
            w = [(80.7, -97.3), (79.4, -97.3), (66.6, -107.9), (80.2, -108.6)]; O.add('s_grey2', flat(w, h - .2)); O.add('s_dgrey', walls(w, h - 1.3, h - .2))
            w = [(63.6, -113.6), (70.4, -125.), (74.8, -121.4), (72.9, -115.2), (71.9, -109.9), (67.6, -108.4)]; O.add('s_panel', flat(w, h + .3)); O.add('s_dgrey', walls(w, h - 1.3, h)); O.add('s_panel', walls(w, h, h + .3))
        for dx, dz, sx, sz, hh in ((-6, -3, 5, 2.2, 1.6), (6, -4, 3, 2.5, 2.0), (2, 4, 6, 2, 1.4), (-8, 4, 2.5, 2, 1.8), (11, 3, 2, 3, 1.5)) if Pg is NMID else ((3.2, -6, 1.6, 2.4, 1.5), (4.2, 0, 1.4, 3.6, 1.2)):
            p = c + np.array([dx, dz]); O.add('s_panel', box((p[0], h - 1.3 + hh / 2, p[1]), (sx / 1.6, 0, 0), (0, hh / 2, 0), (0, 0, sz / 1.6)))
    # the white marquee on the north deck
    q = np.array([(-6, -144), (11, -144), (11, -129), (-6, -129)], float); O.add('s_white', np.array([[np.r_[q[i][0], yd + 3.9, q[i][1]], np.r_[q[(i + 1) % 4][0], yd + 3.9, q[(i + 1) % 4][1]], np.r_[q.mean(0)[0], yd + 5.6, q.mean(0)[1]]] for i in range(4)])); O.add('s_white', walls(q, yd + 3.4, yd + 3.9));      # four slopes to one point in the middle (overhead picture)
    [O.add('s_white', post4(np.r_[x, yd, z], 3.4, .08)) for x, z in q]
    for x, z in ((-11.3, -146.7), (-5.8, -146.7), (12.7, -146.7), (18.2, -146.7)):
        c = np.array([x, yd + 3.1, z]); rg = np.array([[x + 2.5 * math.cos(t), yd + 2.45, z + 2.5 * math.sin(t)] for t in np.arange(6) * math.pi / 3]); O.add('s_white', np.array([[c, rg[(i + 1) % 6], rg[i]] for i in range(6)])); O.add('s_white', post4(np.array([x, yd, z]), 3.1, .04))
    for x, z, hx, hz, w in ((-11., -140.7, 2.2, 2.2, -.45), (-7.6, -133.2, 1.7, 2.9, 0.), (16.2, -139.2, 1.9, 2.3, .4)):
        cw, sw = math.cos(w), math.sin(w); q = np.array([(x + a * hx * cw - b * hz * sw, z + a * hx * sw + b * hz * cw) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); O.add('s_white', quads(*[np.array([[p[0], yd + (2.9 if i % 2 else 2.5), p[1]]]) for i, p in enumerate(q)])); [O.add('s_white', post4(np.r_[p[0], yd, p[1]], 2.9 if i % 2 else 2.5, .04)) for i, p in enumerate(q)]
    # east end: glazed corner with its two curved balconies
    ea = NU.P(np.linspace(59.7, 62.5, 3), 0)[0]; w = np.array([tuple(NU.P(E_ + .1, 8.4)[0]), tuple(NU.P(62.5, EB)[0]), (84.4, -70)]); O.add('s_glazl', walls(w, top, yd - .4, False)); 
    for y in (8.0, 13.6): c = thick(np.array([w[0], w[1], w[2]]), .3); O.add('s_white', prism(c, y, y + 1.0)); O.add('s_white', flat(c, y))
    # west end: the bronze stair tower behind the Members
    ribbed(O, WTOW, 0, 21.4); O.add('s_plant', flat(WTOW, 21.4)); a, b = np.array(WTOW[2]), np.array(WTOW[1]); u = (b - a) / np.hypot(*(b - a)); n = np.array([-u[1], u[0]]); n *= np.sign(n @ (a - np.mean(WTOW, 0))); O.add('s_conc', prism(np.array([a + n * .12 + u * .1, a + n * 1.0 + u * .1, a + n * 1.0 + u * 4., a + n * .12 + u * 4.]), 13.2, 21.7))      # the pale panel on its east side


def build(O, text):
    global R_UNDER
    R = roof(O, text); R_UNDER = lambda a, e: under_at(R, a, e); top, y2, yA = tiers(O); outside(O, top, y2); frame(O, R); return R
