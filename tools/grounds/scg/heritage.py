"""The Members' and the Ladies' Pavilions, set out from the photos: 2020 front on, 2015 dusk from the north-east, 2025 from the field, 2017 from Driver Avenue, 2014 from the air.
Each building has its own frame: along its front, back from it, height."""
import copy, math
import numpy as np
from rake import *
from common import *
import plan


class Fr:
    """Plan frame: o the corner, u along the front, w straight back from it."""
    def __init__(s, a, b):
        s.o = np.array(a, float); d = np.array(b, float) - s.o; s.L = np.hypot(*d); s.u = d / s.L; w = np.array([s.u[1], -s.u[0]]); s.w = w * np.sign(w @ (s.o - plan.C0))
    def __call__(s, u, w, y): u, w, y = np.broadcast_arrays(*[np.asarray(v, float) for v in (u, w, y)]); return np.stack([s.o[0] + u * s.u[0] + w * s.w[0], y, s.o[1] + u * s.u[1] + w * s.w[1]], -1)
    def uw(s, q): r = np.linalg.solve(np.c_[s.u, s.w], (np.atleast_2d(q) - s.o).T); return r[0], r[1]
    def q(s, *p): return quads(*[s(*x)[None] for x in p])
    def tri(s, *p): return np.array([[s(*x) for x in p]])
    def fan(s, *p): P = [s(*x) for x in p]; return np.array([[P[0], P[i], P[i + 1]] for i in range(1, len(P) - 1)])
    def box(s, u0, u1, w0, w1, y0, y1): return box(s((u0 + u1) / 2, (w0 + w1) / 2, (y0 + y1) / 2), s.v(u=(u1 - u0) / 2), [0, (y1 - y0) / 2, 0], s.v(w=(w1 - w0) / 2))
    def v(s, u=0., w=0., y=0.): return np.array([u * s.u[0] + w * s.w[0], y, u * s.u[1] + w * s.w[1]])
    def bar(s, a, b, t, h=None): return beam(s(*a), s(*b), t, h)


M = Fr((-63.244, -55.354), (-44.889, -68.422))        # Members, middle: between the columns beside the two wings
ML = Fr((-70.917, -47.282), (-63.244, -55.354))       # west wing: 0 at the outer end
LE = copy.copy(ML); LE.w = ML.w + .04 * ML.u; LE.o = ML.o + (.17 - .04 * 7.55) * ML.u        # its brick end wall and the low wing behind it, one line a hair off square (2022 match photo)
MR = Fr((-35.2, -74.15), (-44.889, -68.422))       # east wing: 0 at the outer end; its end wall is not square to its front (close-ups m20 and w_09, satellite): it runs 18 degrees off north
_d = np.array([-math.sin(math.radians(18)), -math.cos(math.radians(18))]); MR.w = _d / (_d @ MR.w)
LA = Fr((-71.73, -45.45), (-88.16, -8.21))            # Ladies: 0 at the north end of the front eave


def wall(O, f, w, u0, u1, y0, y1, H=(), mat='h_brick', d=.22, glass='h_pane', trim=True, step=None, bars=True, lint=.28, skip=None):
    """An upright wall at w with real openings H [(centre, width, sill, head)]; d which way and how deep the glass sits. f(u, w, y)."""
    K = [((skip[0] + skip[1]) / 2, skip[1] - skip[0], skip[2], skip[3])] if skip else []; us = sorted({u0, u1} | {round(c + k * b / 2, 4) for c, b, _, _ in [*H, *K] for k in (-1, 1)} | (set(np.linspace(u0, u1, max(2, int(abs(u1 - u0) / step) + 1))) if step else set())); ys = sorted({y0, y1} | {v for h in [*H, *K] for v in h[2:]}); T = []
    for a, b in zip(us[:-1], us[1:]):
        for c, e in zip(ys[:-1], ys[1:]):
            m, n = (a + b) / 2, (c + e) / 2
            if not any(abs(m - h[0]) < h[1] / 2 and h[2] < n < h[3] for h in [*H, *K]): T.append(f.q((a, w, c), (b, w, c), (b, w, e), (a, w, e)))
    if T: O.add(mat, np.concatenate(T))
    s = np.sign(d)
    for c, b, a, e in H:
        l, r = c - b / 2, c + b / 2; O.add(mat, np.concatenate([f.q((l, w, a), (l, w + d, a), (l, w + d, e), (l, w, e)), f.q((r, w, a), (r, w + d, a), (r, w + d, e), (r, w, e)), f.q((l, w, e), (r, w, e), (r, w + d, e), (l, w + d, e)), f.q((l, w, a), (r, w, a), (r, w + d, a), (l, w + d, a))]))
        if glass: O.add(glass, f.q((l, w + d, a), (r, w + d, a), (r, w + d, e), (l, w + d, e)))
        g = w + d - .05 * s
        if bars and glass:
            for p, q in (((l + .05, g, a), (l + .05, g, e)), ((r - .05, g, a), (r - .05, g, e)), ((l, g, e - .05), (r, g, e - .05)), ((l, g, a + .05), (r, g, a + .05)), ((l, g, (a + e) / 2), (r, g, (a + e) / 2))): O.add('h_cream', f.bar(p, q, .08))
        if trim: O.add('h_cream', f.box(l - .1, r + .1, w - .09 * s, w + .06 * s, a - .14, a + .012)); O.add('h_cream', f.box(l - .12, r + .12, w - .07 * s, w + .05 * s, e - .012, e + lint))


def arch(O, f, c, w, b, y0, d=.3, mat='h_cream', dark='s_dark', t=.32, n=12, glass=None):
    """A round-headed opening drawn in front of a wall: the dark way in set back, a raised ring round it. y0 the foot, b the width; returns the hole for wall()."""
    r = b / 2
    return None


def archway(O, g, c, w, r, y0, ys, u0, u1, y1, depth, mat, sg, H=(), trim='h_cream', glass='h_pane', back='s_dark', n=14):
    """A face w of frame g with a true round arch cut through it, depth metres deep (sg: which way in)."""
    wall(O, g, w, u0, u1, 0., y1, [h for h in H], mat, d=.2 * sg, trim=False, glass=glass, skip=(c - r, c + r, y0, ys + r)); t = np.linspace(0, math.pi, n + 1); A = [(c + r * math.cos(a), ys + r * math.sin(a)) for a in t]; wi = w + depth * sg
    for k in (-1, 1): O.add(mat, g.fan((c + k * r, w, ys + r), *[(c + k * r * math.cos(a), w, ys + r * math.sin(a)) for a in t[:n // 2 + 1]]))
    L = [(c + r, y0)] + A + [(c - r, y0)]; O.add(mat, np.concatenate([g.q((p[0], w, p[1]), (q[0], w, q[1]), (q[0], wi, q[1]), (p[0], wi, p[1])) for p, q in zip(L[:-1], L[1:])])); O.add(back, g.fan(*[(p[0], wi, p[1]) for p in L])); O.add('s_floor', g.q((c - r, w, y0 + .01), (c + r, w, y0 + .01), (c + r, wi, y0 + .01), (c - r, wi, y0 + .01)))
    O.add(trim, ring(g, c, w - .05 * sg, ys, r, r + .32, 0, 180, n))


def disc(f, c, w, y, r, n=20): a = np.linspace(0, 2 * math.pi, n + 1); return f.fan((c, w, y), *[(c + r * math.cos(t), w, y + r * math.sin(t)) for t in a])


def ring(f, c, w, y, r0, r1, a0=0., a1=360., n=20):
    a = np.radians(np.linspace(a0, a1, n + 1)); P = f(c + r0 * np.cos(a), w, y + r0 * np.sin(a)); Q = f(c + r1 * np.cos(a), w, y + r1 * np.sin(a)); return quads(P[:-1], P[1:], Q[1:], Q[:-1])


def bell(O, f, u, w, prof, mat='h_roof', cap=True):
    """A square turret whose sides sweep in: prof [(y, half side)]."""
    for (y0, a), (y1, b) in zip(prof[:-1], prof[1:]):
        for i in range(4):
            c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; p, q = c[i], c[(i + 1) % 4]; O.add(mat, f.q((u + a * p[0], w + a * p[1], y0), (u + a * q[0], w + a * q[1], y0), (u + b * q[0], w + b * q[1], y1), (u + b * p[0], w + b * p[1], y1)))
    if cap: y, b = prof[-1]; O.add(mat, f.q((u - b, w - b, y), (u + b, w - b, y), (u + b, w + b, y), (u - b, w + b, y)))


def pole(O, f, u, w, y0, y1, flag=None):
    O.add('s_white', tube(f(u, w, y0), f(u, w, y1), .05, .03, 6))
    if flag:        # hanging limp from the top, two and a half metres long (Members Pavilion 3 January 2020, 2022 match photos)
        a = f(u, w, y1 - .12); d = np.array([.946, 0, .324]); n = np.array([-.324, 0, .946])
        T = [(0, 0), (.2, -.3), (.34, -.72), (.46, -1.15), (.58, -1.6), (.78, -2.0), (.98, -2.3)]; B = [(0, -1.5), (.06, -1.6), (.14, -1.75), (.28, -1.95), (.44, -2.15), (.66, -2.38), (.88, -2.55)]
        P, Q = [np.array([a + d * x + UP * y + n * .1 * math.sin(i * 2.1 + k) for i, (x, y) in enumerate(L)]) for k, L in ((0, T), (.6, B))]; O.add(flag, quads(P[:-1], P[1:], Q[1:], Q[:-1]))


def column(O, f, u, w, y0, y1, r=.13, mat='h_pale', cap=True):
    O.add(mat, tube(f(u, w, y0), f(u, w, y1), r, n=8))
    if cap: O.add('h_dgreen', f.box(u - r * 1.6, u + r * 1.6, w - r * 1.6, w + r * 1.6, y1 - .42, y1)); O.add('h_dgreen', np.concatenate([f.bar((u + k * r, w, y1 - .65), (u + k * .75, w, y1 - .06), .06) for k in (-1, 1)]))


def lattice(O, f, u0, u1, w, y0, h=.76, mat='h_lace'):
    """The Members' cream iron balustrade: a rail, a row of round arches with a spike in each, a row of rings, a foot rail (close-up of 2012)."""
    n = max(1, int(round((u1 - u0) / .66))); b = (u1 - u0) / n; O.add(mat, f.box(u0, u1, w - .035, w + .035, y0 + h - .06, y0 + h)); O.add(mat, f.box(u0, u1, w - .025, w + .025, y0, y0 + .05)); O.add(mat, f.box(u0, u1, w - .02, w + .02, y0 + .3, y0 + .335)); T = []
    for i in range(n):
        c = u0 + (i + .5) * b; r = b * .47
        T += [ring(f, c, w, y0 + .335, r - .085, r, 0, 180, 8), f.box(c - .035, c + .035, w - .012, w + .012, y0 + .335, y0 + h - .1), ring(f, c - b / 4, w, y0 + .175, b / 4 - .07, b / 4 - .005, 0, 360, 8), ring(f, c + b / 4, w, y0 + .175, b / 4 - .07, b / 4 - .005, 0, 360, 8), f.bar((c - r * .55, w, y0 + .36), (c, w, y0 + .58), .055), f.bar((c + r * .55, w, y0 + .36), (c, w, y0 + .58), .055), f.fan((c - b / 2, w, y0 + h - .06), (c - b / 2 + .13, w, y0 + h - .06), (c - b / 2, w, y0 + h - .3)), f.fan((c + b / 2, w, y0 + h - .06), (c + b / 2 - .13, w, y0 + h - .06), (c + b / 2, w, y0 + h - .3))]
    O.add(mat, np.concatenate(T))


def balusters(O, f, a, b, h=.85, mat='h_lace', step=.19):
    """A rail on turned iron balusters from a to b (feet), on the slope."""
    a, b = f(*a), f(*b); L = np.linalg.norm(b - a); n = max(1, int(L / step)); O.add('h_dgreen' if mat == 'h_lace' else mat, beam(a + UP * h, b + UP * h, .09, .06)); O.add(mat, beam(a + UP * .08, b + UP * .08, .05, .04)); T = []
    for i in range(n + 1): p = a + (b - a) * i / n; T += [post4(p + UP * .08, h - .1, .022), post4(p + UP * .3, .25, .045)]
    O.add(mat, np.concatenate(T))


def slope(O, f, *p, mat='h_roof', edge=0): O.add(mat, f.fan(*p))



def sweep(O, f, a, b, c, d, n=5):
    """An iron awning that hangs in a curve: steep at the wall line a-b, all but flat at the gutter c-d (2020 and 2022 photos)."""
    a, b, c, d = [np.array(v, float) for v in (a, b, c, d)]; t = np.linspace(0, 1, n + 1); L = lambda p, q: np.array([(*(p[:2] + (q - p)[:2] * k), q[2] + (p[2] - q[2]) * (1 - k) ** 2) for k in t]); A, B = L(a, d), L(b, c)
    for i in range(n): O.add('h_roof', f.fan(A[i], B[i], B[i + 1], A[i + 1]))



def door(O, F, c, w, wd, y0, y1, s=-1):
    """A pair of framed timber leaves just inside a wall opening; s which way is in."""
    O.add('h_dgreen', np.concatenate([F.box(c + k * wd / 4 - wd / 4 + .02, c + k * wd / 4 + wd / 4 - .02, min(w + .02 * s, w + .05 * s), max(w + .02 * s, w + .05 * s), y0, y1) for k in (-1, 1)] + [F.box(p, q, min(w + .05 * s, w - .04 * s), max(w + .05 * s, w - .04 * s), a, b) for p, q, a, b in ((c - wd / 2 - .08, c - wd / 2, y0, y1 + .1), (c + wd / 2, c + wd / 2 + .08, y0, y1 + .1), (c - wd / 2, c + wd / 2, y1, y1 + .1))]))


def gutter(O, f, a, b, h=.2, t=.14, mat='h_gut'): O.add(mat, f.bar(a, b, t, h))


# ---------------------------------------------------------------------------- the low rows along the fence
def ring_line():
    t = np.linspace(0, 2 * np.pi, 7201)[:-1]; p = plan.fence(0, t); b = (plan.bearing(p) - 250) % 360; k = b <= 110; o = np.argsort(b[k]); return Line(plan.Curve(p[k][o], sm=.002))


def walks(O, H, E, Y, took, RA, fe):
    """The floor behind the low rows: the rows' own steps go on without seats to the Ladies' terrace, under the Members' lower deck to its back wall, and into the lane between the two, which falls to the street."""
    lv, mv = Y[11], Y[-1]; d = E[1] - E[0]; cut = {}
    for i, a, b in took: cut.setdefault(i, []).append((a, b))
    S = np.arange(35.75, 121., .25); lane = lambda s: s < RA + 1.35
    def zone(P, s, e):
        ul, wl = LA.uw(P); um, wm = ML.uw(P); front = np.ones(len(P), bool)
        for f in (ML, M, MR): u, w = f.uw(P); front &= ~((w > 11.1) & (u > (-9 if f is MR else -.05)) & (u < f.L + 3))
        m = (s > RA + 1.35) & ((wm < 7.6) | (um > 0)) & front & (s < fe(e) + .6); side = ((ul < 2.7) & (um < .1)) | (ul > 38.7)
        l = ~m & (s < RA + 6) & ((s > 37.4) | (e > 13.5)) & ((wl < 2.4) | (side & (wl < 9.))) & ((e > 10.5) | (np.abs(s - RA) > 1.35)); return np.where(m, 2, np.where(l, 1, 0))
    for i in range(int(27 / d)):
        e0, e1 = E[0] + i * d, E[0] + (i + 1) * d; k = zone(H.P(S, (e0 + e1) / 2), S, (e0 + e1) / 2)
        for z, y, y_ in ((1, Y[min(i, 11)], Y[min(i - 1, 11)] if i else 0.), (2, Y[min(i, 21)], Y[min(i - 1, 21)] if i else 0.)):
            on = np.r_[0, k == z, 0]; j = np.flatnonzero(np.diff(on.astype(int)))
            for a, b in zip(S[j[::2]] - .25, S[j[1::2] - 1] + .25):
                if z == 2: a = max(a, RA + 1.35)
                part = [(a, b)]
                for p, q in cut.get(i, []): part = [v for a_, b_ in part for v in ((a_, min(b_, p)), (max(a_, q), b_)) if v[1] - v[0] > .02]
                for a_, b_ in part:
                    Z = np.linspace(a_, b_, max(2, int(np.ceil((b_ - a_) / 2.6)) + 1)); p, q = H.P(Z, e0), H.P(Z, e1); O.add('s_floor', quads(v3(p[:-1], y), v3(p[1:], y), v3(q[1:], y), v3(q[:-1], y)))
                    if y > y_: O.add('s_floor', quads(v3(p[:-1], y_), v3(p[1:], y_), v3(p[1:], y), v3(p[:-1], y)))
    # the two lanes beside the Ladies' end walls fall to the street
    W = np.array([8.6, 17.]); lim = []
    for w in W: u = np.linspace(-12, 2.7, 300); lim.append(u[np.flatnonzero(ML.uw(LA(u, w, 0)[:, [0, 2]])[0] < .1)[0]])
    O.add('s_floor', LA.q((lim[0], W[0], lv), (2.7, W[0], lv), (2.7, W[1], 0.), (lim[1], W[1], 0.)))
    c = []
    for w in W: u = np.linspace(38.7, 50, 300); s = H.at(LA(u, w, 0)[:, [0, 2]])[0]; c.append(u[np.flatnonzero(s > 37.4)[-1]])
    O.add('s_floor', LA.q((38.7, W[0], lv), (c[0], W[0], lv), (c[1], W[1], 0.), (38.7, W[1], 0.)))
    r = []
    for w in (9.9, 11.2, 19.): u = np.linspace(-9, .1, 300); q = H.at(MR(u, w, 0)[:, [0, 2]]); r.append(u[np.flatnonzero(q[0] < fe(q[1][0]) + .6)[0]])
    yl = 2.54; O.add('s_floor', np.concatenate([MR.q((r[0], 9.9, yl), (.1, 9.9, yl), (.1, 11.2, yl), (r[1], 11.2, yl)), MR.q((r[1], 11.2, yl), (.1, 11.2, yl), (.1, 19., 0.), (r[2], 19., 0.))]))      # and the one between the Members' end wall and the Messenger Stand
    # pickets on where the Members' rows stand above the lane
    es = [10.5, 13., 15.5, 18., 19.6]; yy = lambda e: float(np.interp(e, E[1:], Y)); f = lambda o, e, y: v3(H.P(pos(H, (RA + 1.35, o), e), e), y)[0]
    O.add('s_wall', np.concatenate([quads(*[f(o, e, y)[None] for e, y in ((a, lv - .02), (b, lv - .02), (b, yy(b) + .12), (a, yy(a) + .12))]) for a, b in zip(es[:-1], es[1:]) for o in (-.19, -.05)] + [quads(*[f(o, e, yy(e) + .12)[None] for o, e in ((-.19, a), (-.05, a), (-.05, b), (-.19, b))]) for a, b in zip(es[:-1], es[1:])]))
    O.add('h_lace', pipe([f(-.12, e, yy(e) + 1.05) for e in es], .035, 5)); O.add('h_lace', np.concatenate([post4(f(-.12, e, yy(e) + .1), .95, .022) for e in np.arange(10.6, 19.6, .22)]))


def low_rows(O, info):
    H = ring_line(); E = 1.3 + .85 * np.arange(23); Y = .95 + .095 * np.arange(22); S = np.linspace(34, 118, 169); g = np.linspace(0, 22, 111)
    # how far back each building lets the rows run
    def reach(limit):
        r = []
        for s in S: P = H.P(np.full(len(g), s), g); r.append(g[limit(P)].max() if limit(P).any() else 0.)
        return np.array(r)
    lad = reach(lambda P: LA.uw(P)[1] < 1.35)
    def mem_(P):
        o = np.zeros(len(P), bool) | True
        for f in (ML, M, MR):
            u, w = f.uw(P); o &= ~((w > 6.6) & (u > -6) & (u < f.L + 6))
        return o
    mem = reach(mem_)
    N = info['north']; ne = [N.P(23.4 - .07 * (e - 1.3) - .55, e)[0] for e in E]; east = np.array([float(H.at(p[None])[0][0]) for p in ne])
    fe = lambda e: float(np.interp(e, E, east))
    RA = 72.95                                                            # the players' way down between the two pavilions
    aisL, aisM = (63.7, 54.7, 45.4), (82.6, 94.6, 106.1); cols = np.array([f(u, 0, 0)[[0, 2]] for f, U in ((ML, (0., 5.24)), (M, (0., 7.37, 14.85, M.L)), (MR, (MR.L / 2, 0.))) for u in U] + [f(u, WP, 0)[[0, 2]] for f, U in INNER for u in U])
    def rows(lo, hi, R, ais, name):
        """Each row runs where the building is far enough behind it."""
        for i in range(22):
            ok = R > E[i + 1] + .02; k = np.where(ok & (S > lo(E[i])) & (S < hi(E[i])))[0]
            if len(k) < 3: break
            v = east_end((E[i] + E[i + 1]) / 2)[1] if name == 'M' else None; more = [v] if v else []
            a, b = max(lo(E[i]), S[k[0]] if S[k[0]] > lo(E[i]) + .5 else 0), min(hi(E[i]), S[k[-1]] if S[k[-1]] < hi(E[i]) - .5 else 999); T = Tier(H, E[i:i + 2], Y[i:i + 1], a, b, [((s, 0.), 1.15, 0, 1) for s in [*ais, *more] if a - .4 < s < b + .4], step=2.6, seat_w=.52); G, X = T.build(front=Y[i - 1] if i else 0.); O.many(G)
            q = X[:, [0, 2], 3]; X = X[(np.hypot(*(q[:, None] - cols[None]).transpose(2, 0, 1)) > .42).all(1)]; O.seat('maroon', X)
            took.append((i, a, b))
        return i
    took = []; Se = np.linspace(100, 121, 400)
    def east_end(e):
        u, w = MR.uw(H.P(Se, np.full(len(Se), e))); lim = -.95 if w[np.argmin(np.abs(u))] < -.35 else .12; k = lambda v: float(np.interp(-v, -u, Se)); return k(lim), (k(1.0) if lim > 0 else None)
    rows(lambda e: 37.6, lambda e: RA - 1.35, np.minimum(lad, 12.3), aisL, 'L'); rows(lambda e: RA + 1.35, lambda e: min(fe(e), east_end(e + .42)[0]), mem, aisM, 'M')
    balusters(O, MR, (.0, 2.9, 1.68), (.0, 5.4, 2.02)); balusters(O, MR, (.0, 5.4, 2.02), (.0, 7.45, 2.2))
    # the way down: a ramp between white pickets from the paving in front of the Ladies' end to the field
    f = lambda o, e, y: v3(H.P(pos(H, (RA, o), e), e), y)[0]; top = lambda e: float(np.interp(e, [1.3, 10.5], [.25, Y[11]])); es = [.2, 3.5, 7., 10.5]
    for a, b in zip(es[:-1], es[1:]): O.add('h_ramp', quads(*[f(o, e, top(e))[None] for o, e in ((-1.15, a), (1.15, a), (1.15, b), (-1.15, b))]))
    for q in (-1, 1):
        O.add('s_wall', np.concatenate([quads(*[f(q * o, e, y)[None] for e, y in ((a, 0.), (b, 0.), (b, top(b) + .12), (a, top(a) + .12))]) for a, b in zip(es[:-1], es[1:]) for o in (1.15, 1.37)] + [quads(*[f(q * o, e, top(e) + .12)[None] for o, e in ((1.15, a), (1.37, a), (1.37, b), (1.15, b))]) for a, b in zip(es[:-1], es[1:])]))
        O.add('s_wall', np.concatenate([quads(*[f(q * 1.36, e, y)[None] for e, y in ((a, 0.), (b, 0.), (b, h), (a, h))]) for a, b, h in zip(E[:11], E[1:12], Y + .01)]))      # the cut ends of the rows beside it
        O.add('h_lace', pipe([f(q * 1.23, e, top(e) + 1.05) for e in es], .035, 5)); O.add('h_lace', np.concatenate([post4(f(q * 1.23, e, top(e) + .1), .95, .022) for e in np.arange(.3, 10.5, .22)]))
    walks(O, H, E, Y, took, RA, fe)
    # ends: the wall beside the Churchill's rows, and the one beside the Messenger's
    for s, sg, n in ((37.5, -1, 13), (None, 1, 11)):
        for i in range(n):
            e0, e1 = E[i], E[i + 1]; a = (lambda e: s) if s else fe; h0, h1 = Y[i] + .9, Y[i] + .9 + .095
            A = [H.P(a(e0), e0)[0], H.P(a(e1), e1)[0]]; d = (H.P(a(e0) + .22 * sg, e0)[0] - A[0]) * 1.0
            for o in (0, 1): O.add('s_wall', quads(v3(A[0] + d * o, 0), v3(A[1] + d * o, 0), v3(A[1] + d * o, h1), v3(A[0] + d * o, h0)))
            O.add('s_wall', quads(v3(A[0], h0), v3(A[1], h1), v3(A[1] + d, h1), v3(A[0] + d, h0)))
            if i == 0: O.add('s_wall', quads(v3(A[0], 0), v3(A[0] + d, 0), v3(A[0] + d, h0), v3(A[0], h0)))
    return H, S, lad, mem


# ---------------------------------------------------------------------------- Members
# The upper deck, solved from the white step edges in the 2012 close-up and the sight lines of three more (2015, 2020, 2022): 7 rows in the wings, 9 in the middle, a floor behind them, the wall of windows on the brick's own line.
WP, WB, YF = 3.6, 7.5, 9.03; INNER = ((ML, (.05,)), (M, (.12, 7.47, 14.95, M.L + .08)), (MR, (.08,)))
DOOR = (6.3, 7.5), (15.2, 16.4), (11.88, 12.96)
WIN = {'M': ((.6, 1.6), (2.1, 3.9), (4.25, 5.9), (9.3, 10.1), (10.4, 12.4), (12.8, 14.85), (17.4, 18.75), (19.1, 20.5), (20.9, 22.4)), 'L': ((1.7, 3.6), (3.85, 5.8), (6.05, 7.9), (8.2, 9.75)), 'R': ((8.3, 10.1), (6.2, 8.0), (3.95, 5.35))}


def low_floor(f, u, w=7.4):
    """The floor level behind the low rows at (u, w) of a building's frame."""
    e = ring_line().at(f(u, w, 0)[[0, 2]][None])[1][0]; return .95 + .095 * min(int((e - 1.3) / .85), 21)


def back_wall(O, f, u0, u1, wins, doors, top, sill, bar, head, ys=YF, dh=11.2, blind=()):
    """The wall behind a deck: a low pale wall, openings with a bar across and glass set back, doorways from the floor. ys the deck's floor."""
    ed = sorted([(a, b, 'w') for a, b in wins] + [(a, b, 'd') for a, b in doors] + [(a, b, 'b') for a, b in blind]); at = u0
    for i, (a, b, k) in enumerate(ed):
        end = u1 if i == len(ed) - 1 else (b + ed[i + 1][0]) / 2; c = (a + b) / 2; y0 = ys(f, c) if callable(ys) else ys
        wall(O, f, WB, at, end, y0 - (.6 if callable(ys) else .05), top, [(c, b - a, y0 + .02, dh) if k == 'd' else (c, b - a, sill, head)], 'h_inner', .16, glass=None if k == 'd' else 'h_inner' if k == 'b' else 'h_pane', bars=False, lint=.1); at = end
        if k == 'd': O.add('h_cream', np.concatenate([f.box(v - .05, v + .05, WB - .04, WB + .18, y0, dh) for v in (a, b)])); continue
        n = max(1, int(round((b - a) / .95))); w = WB + .12
        O.add('h_cream', np.concatenate([f.bar((a, w, bar), (b, w, bar), .06, .08)] + [f.bar((v, w, sill), (v, w, head), .06, .06) for v in np.linspace(a, b, n + 1)]))


def turret(O, f, u, w, y0, y1, b0, b1, ph, flag, ch=1.0):
    h = y1 - y0; bell(O, f, u, w, [(y0 - (.85 if ch > 1 else .35), b0 + .7), (y0 - .2, b0 - .02), (y0 + h * .11, b0 * .62 + b1 * .38), (y0 + h * .25, b0 * .35 + b1 * .65), (y0 + h * .5, b0 * .16 + b1 * .84), (y0 + h * .72, b0 * .05 + b1 * .95), (y1, b1)]); O.add('h_roof', f.box(u - b1 - .08, u + b1 + .08, w - b1 - .08, w + b1 + .08, y1, y1 + .12)); pole(O, f, u, w, y1 + .1, ph, flag)


def clock(O, f, u, w):
    bell(O, f, u, w, [(13.7, 2.3), (14.9, 1.95), (15.4, 1.5), (15.9, 1.22), (16.68, 1.05)], cap=False); O.add('h_cream', f.box(u - 1.12, u + 1.12, w - 1.12, w + 1.12, 16.66, 16.82)); b = .98; y0, y1 = 16.82, 19.2
    O.add('h_dgreen', f.box(u - b + .1, u + b - .1, w - b + .1, w + b - .1, y0, y1))
    for i in (-1, 1):
        for j in (-1, 1): O.add('h_cream', f.box(u + i * b - .13, u + i * b + .13, w + j * b - .13, w + j * b + .13, y0, y1))
    O.add('h_cream', f.box(u - b - .05, u + b + .05, w - b - .05, w + b + .05, y1 - .16, y1)); O.add('h_cream', f.box(u - b - .05, u + b + .05, w - b - .05, w + b + .05, y0, y0 + .12)); y = (y0 + y1) / 2; r = .86; rot = lambda k: Turn(f, u, w, k)
    for k in range(4):
        g = rot(k); O.add('s_white', disc(g, 0, -b + .02, y, r - .04, 28)); O.add('h_iron', ring(g, 0, -b - .02, y, r - .05, r + .05, n=28)); O.add('h_cream', ring(g, 0, -b - .01, y, r + .05, r + .14, n=28))
        for m in range(12):
            a = math.radians(30 * m); s, c = math.sin(a), math.cos(a); O.add('h_iron', g.fan(*[(q * c * (1 if m % 3 else 1.5) + p * s, -b - .005, y + p * c - q * s * (1 if m % 3 else 1.5)) for p, q in ((r * .74, -.045), (r * .74, .045), (r * .92, .06), (r * .92, -.06))]))
        for a, L, t in ((325, .58, .07), (120, .86, .05)): a = math.radians(a); s, c = math.sin(a), math.cos(a); O.add('h_iron', g.fan(*[(p * s + q * c, -b - .03, y + p * c - q * s) for p, q in ((-.15, -t), (-.15, t), (L * r, .02), (L * r, -.02))]))
    O.add('h_cream', f.box(u - 1.24, u + 1.24, w - 1.24, w + 1.24, y1, y1 + .14)); bell(O, f, u, w, [(y1 + .12, 1.4), (y1 + .5, 1.12), (y1 + 1.0, .9), (y1 + 1.6, .74), (21.45, .64)]); O.add('h_roof', f.box(u - .7, u + .7, w - .7, w + .7, 21.45, 21.6)); pole(O, f, u, w, 21.6, 28.7, 'h_flagb')


class Turn(Fr):
    """The same frame turned k quarter turns about (u, w)."""
    def __init__(s, f, u, w, k): p = f(u, w, 0)[[0, 2]]; s.o = p; U, W_ = f.u, f.w; s.u, s.w = [(U, W_), (W_, -U), (-U, -W_), (-W_, U)][k % 4]; s.L = f.L


def pediment(O, f, c, w, y, b, h, back):
    """The round gable over the middle: tympanum with the arms, a brown dentil ring, the green lid running back into the roof."""
    R = (b * b / 4 + h * h) / (2 * h); a = math.asin(b / 2 / R); A = np.linspace(-a, a, 25); U = c + R * np.sin(A); Yc = y + h - R; Z = Yc + R * np.cos(A); fl = lambda rr, ww: f(c + rr * np.sin(A), ww, Yc + rr * np.cos(A))
    P = fl(R - .3, w + .12); O.add('h_cream2', np.array([[f(c, w + .12, y), P[i], P[i + 1]] for i in range(24)])); O.add('h_cream2', f.q((U[0], w + .12, y), (U[-1], w + .12, y), (U[-1], w + .12, y + .02), (U[0], w + .12, y + .02)))
    p, q, r, s = fl(R - .34, w + .1), fl(R - .12, w + .02), fl(R - .12, w - .22), fl(R + .06, w - .25); O.add('h_red', quads(p[:-1], p[1:], q[1:], q[:-1])); O.add('h_dgreen', quads(q[:-1], q[1:], r[1:], r[:-1])); O.add('h_dgreen', quads(r[:-1], r[1:], s[1:], s[:-1])); e = fl(R + .06, back); O.add('h_roof', quads(s[:-1], s[1:], e[1:], e[:-1]))
    O.add('h_cream', f.box(c - b / 2 - .15, c + b / 2 + .15, w - .2, w + .2, y - .06, y + .08))
    # the arms: a shield between two supporters, a scroll either side
    sh = [(-.27, .95), (.27, .95), (.27, .5), (.0, .2), (-.27, .5)]; O.add('h_scroll', f.fan(*[(c + p, w + .07, y + q) for p, q in sh])); O.add('s_white', f.fan(*[(c + p * .82, w + .05, y + .06 + q * .92) for p, q in sh])); O.add('h_red', f.box(c - .22, c + .22, w + .03, w + .06, y + .57, y + .69)); O.add('h_red', f.box(c - .06, c + .06, w + .03, w + .06, y + .34, y + .9))
    for k in (-1, 1):
        O.add('h_scroll', np.concatenate([f.bar((c + k * x0, w + .06, y + y0), (c + k * x1, w + .06, y + y1), .06, t) for x0, y0, x1, y1, t in ((.42, .2, .5, .62, .16), (.5, .62, .42, 1.0, .1), (.42, 1.0, .55, 1.08, .09))]))
        t = np.linspace(0, 3.4 * math.pi, 26); rr = .34 * (1 - t / t[-1] * .8); C = np.c_[c + k * (1.18 + rr * np.cos(t)), y + .47 + rr * np.sin(t)]; O.add('h_scroll', np.concatenate([f.bar((p[0], w + .07, p[1]), (q[0], w + .07, q[1]), .04, .075) for p, q in zip(C[:-1], C[1:])]))
        t = np.linspace(0, 1, 12); C = np.c_[c + k * (1.5 + 1.35 * t), y + .3 + .16 * np.sin(t * 2.2 * math.pi) * (1 - t) + .05 * (1 - t)]; O.add('h_scroll', np.concatenate([f.bar((p[0], w + .07, p[1]), (q[0], w + .07, q[1]), .04, .1 - .05 * v) for p, q, v in zip(C[:-1], C[1:], t)]))


def gable_end(O, f, u, wf, wa, wb, yf, ya, yb, out, sill, over=.62):
    """Cream gable over the brick: barge boards, a tie with five struts, dark between them."""
    o = u + out * over; a, b, c = (o, wf, yf), (o, wa, ya), (o, wb, yb); O.add('h_cream', np.concatenate([f.bar((o, wf - .1, yf - .3), (o, wa, ya - .28), .07, .32), f.bar((o, wb + .1, yb - .3), (o, wa, ya - .28), .07, .32)])); ty = ya - .46 * (ya - sill); kf, kb = (ya - ty) / (ya - yf), (ya - ty) / (ya - yb); l, r = wa - (wa - wf) * kf, wa + (wb - wa) * kb
    O.add('h_cream', f.bar((o, l, ty), (o, r, ty), .1, .16)); O.add('s_dark', f.tri((o - out * over * .5, l, ty), (o - out * over * .5, r, ty), (o - out * over * .5, wa, ya - .1)))
    for t in (-.62, -.3, 0., .3, .62): m = wa + ((r - wa) if t > 0 else (wa - l)) * t; O.add('h_cream', f.bar((o, m, ty), (o, m, ty + (ya - ty) * (1 - abs(t)) - .12), .08, .12))
    O.add('h_cream', f.fan((u + out * .02, wf + .35, sill), (u + out * .02, wb - .35, sill), (u + out * .02, wb - .35, yb), (u + out * .02, wa, ya - .1), (u + out * .02, wf + .35, yf)))


def ceiling(O, f, u0, u1, y, up, hip=False, da=0.):
    """Boards under a verandah roof: level over the posts, then rising with the roof over the seats."""
    W = np.array([-1.5, -.6, 1.1, 5.4, 11.]); a = np.array([0, 0, 1., 1., 1.]); U = np.array([u0, u0 + .4, u0 + 3.6, u1]) if hip else np.array([u0, u1]); b = np.array([0, 0, 1., 1.]) if hip else np.ones(2); h = lambda i, j: y + up * min(b[i], a[j]); X = lambda i, j, k: max(U[i] + (da * max(W[j], 0) if i == len(U) - 1 else 0.), (.4 if j == 4 else .03) if hip and k == 3 else -9.)      # behind the wall it stays inside the brick
    O.add('h_under', np.concatenate([f.q((X(i, j, j), W[j], h(i, j)), (X(i + 1, j, j), W[j], h(i + 1, j)), (X(i + 1, j + 1, j), W[j + 1], h(i + 1, j + 1)), (X(i, j + 1, j), W[j + 1], h(i, j + 1))) for i in range(len(U) - 1) for j in range(4)]))


def wing(O, f, side, dy, flag):
    """One end of the Members: hipped verandah roof with its turret, the main roof and its gable end behind, brick end wall, weatherboard under the side stair."""
    L = f.L; e = 11.42 + dy; r = 13.45 + dy; wr = 3.7; uo, ut = (-.7, 4.3) if side == 'L' else (-.3, 3.95); da = 0. if side == 'L' else .33; go = -.7 if side == 'L' else -.35; wf, wa, wb = 7.05, 11.8, 16.15; yf, ya, yb = 12.3, 15.35 + dy * .4, 11.9; fe = LE if side == 'L' else f; G = lambda w: (.17 + .04 * (w - 7.55) if side == 'L' else 0.) - .35
    slope(O, f, (uo, -1.6, e), (L + 1.4, -1.6, e), (L + .2 + da * wr, wr, r), (ut, wr, r)); slope(O, f, (uo, -1.6, e), (ut, wr, r), (ut, wr + .05, r), (uo, wf - .3, e)); slope(O, f, (ut, wr, r), (L + .6 + da * wr, wr, r), (L + .6 + da * wf, wf + 1.6, r - .75), (ut, wf + .8, 12.62)); slope(O, f, (ut, wr, r), (ut, wf + .8, 12.62), (uo, wf - .3, e))
    for a, b in (((uo, -1.6), (L + .55, -1.6)), ((uo, -1.6), (uo, wf - .3))): gutter(O, f, (*a, e - .12), (*b, e - .12), .2, .2); O.add('h_dgreen', f.bar((a[0] + (.12 if a[0] == b[0] else 0), a[1] + (.12 if a[1] == b[1] else 0), e - .32), (b[0] + (.12 if a[0] == b[0] else 0), b[1] + (.12 if a[1] == b[1] else 0), e - .32), .12, .26))
    ceiling(O, f, uo + .1, L + .5, e - .3, .88, True, da)
    turret(O, f, ut, wr + .1, r - .75, 14.2 + dy, 1.45, .53, 20.1 + dy, flag, .95)
    # main roof, ridge along the front, on into the middle's side
    # the way up the main roof: a white step between hooped rails (2015, 2020, 2022; placed where the rays of two photos meet)
    t0, t1, hp = (9.32, 10.68, (9.98, 10.74)) if side == 'L' else (10.8, 11.36, (10.72, 11.44)); wm = 9.3; ym = yf + (ya - yf) * (wm - wf) / (wa - wf); O.add('s_white', f.box(t0, t1, wm - .3, wm + .3, ym - .2, ym + .16)); hk = [(-.45, -.3), (.1, .5), (.3, .74), (.5, .86), (.7, .84), (.86, .6)]
    O.add('s_white', np.concatenate([pipe([f(u, wm + a, ym + b) for a, b in hk], .035, 5) for u in hp] + [tube(f(u, wm + .2, ym), f(u, wm + .2, ym + .66), .03, n=5) for u in hp]))
    ub = L + 4.5 + da * 9; slope(O, f, (G(wf), wf, yf), (ub, wf, yf), (ub, wa, ya), (G(wa), wa, ya)); slope(O, f, (G(wb), wb, yb), (ub, wb, yb), (ub, wa, ya), (G(wa), wa, ya)); gutter(O, f, (G(wf), wf, yf - .06), (L + .5, wf, yf - .06), .14, .16, 'h_dgreen'); gutter(O, f, (G(wb), wb, yb - .06), (L, wb, yb - .06), .14, .16, 'h_dgreen')
    gable_end(O, fe, 0., wf, wa, wb, yf, ya, yb, -1, 11.95, .27)
    # brick end wall, openings read off the 2015 photo at the east end
    b0, b1 = 7.55, 15.4; F = Turn(fe, 0, 0, 1)        # u' = w, w' = -u
    slits = [(9.12, .44, 10.05, 11.85), (10.09, .44, 10.05, 11.85), (9.12, .42, 7.3, 8.5), (10.09, .42, 7.3, 8.5), (12.97, .42, 7.25, 8.47), (13.87, .42, 7.25, 8.47), (9.63, 1.4, 3.7, 4.42)]; rw_ = 13.45
    slits += [(13.45, 1.5, 9.2, 11.35)] if side == 'R' else [(13.45, 1.5, 8.82, 10.95)]        # west: the way onto the link, where the east end has the boarded one
    wall(O, F, 0., b0, b1, 0., 12.0, slits, d=-.06, trim=False, bars=False, glass='s_dark')
    if side == 'L': door(O, F, 13.45, 0., 1.5, 8.82, 10.95)
    if side == 'R': O.add('h_cream', F.box(12.71, 14.19, -.14, -.04, 9.2, 11.35)); O.add('h_pale', np.concatenate([F.box(12.71, 12.81, -.04, .03, 9.2, 11.35), F.box(14.09, 14.19, -.04, .03, 9.2, 11.35), F.box(12.61, 14.29, -.04, .1, 9.1, 9.22)] + [F.box(x, x + .05, -.04, -.01, 9.4, 11.1) for x in (13.16, 13.43, 13.7)])); O.add('h_roof', F.fan((12.45, .02, 12.05), (14.6, .02, 12.05), (14.65, .85, 11.45), (12.4, .85, 11.45))); O.add('h_dgreen', np.concatenate([F.bar((x, .02, 11.4), (x, .82, 11.45), .05) for x in (12.5, 14.55)]))        # the boarded opening under its iron hood
    O.add('h_dgreen', np.concatenate([ring(F, 9.63, .03, 4.42, .62, .71, 0, 180, 12), F.box(8.92, 9.0, 0., .05, 3.7, 4.42), F.box(10.26, 10.34, 0., .05, 3.7, 4.42), F.box(8.92, 10.34, 0., .05, 4.38, 4.46), F.box(9.6, 9.66, 0., .05, 3.7, 4.42)])); O.add('s_dark', disc(F, 9.63, .02, 4.42, .7, 24)[:12]); O.add('h_cream', F.box(8.83, 10.43, -.02, .09, 3.6, 3.7)); O.add('s_dark', disc(F, rw_, .02, 5.5, .4, 16)); O.add('h_brick', ring(F, rw_, .05, 5.5, .4, .52, 0, 360, 16)); T = np.radians(np.linspace(0, 360, 17)); q0, q1 = [F(rw_ + .4 * np.cos(T), y_, 5.5 + .4 * np.sin(T)) for y_ in (.02, .05)]; O.add('h_brick', quads(q0[:-1], q0[1:], q1[1:], q1[:-1]))
    O.add('h_cream', F.box(b0 - .02, b1 + .02, -.02, .05, *((5.96, 6.9) if side == 'L' else (6.3, 7.05)))); wall(O, f, b1, .48 if side == 'L' else 0., L + 3.5 + da * 8, 0., 12.0, [(3., .9, 8.4, 10.6), (5.5, .9, 8.4, 10.6), (8., .9, 8.4, 10.6), (3., .9, 3.8, 6.), (5.5, .9, 3.8, 6.), (8., .9, 3.8, 6.)], d=-.2); wall(O, f, b0, .17 if side == 'L' else 0., .5 if side == 'L' else 1.45, 0., 12.0)
    for q, y_ in ((7.85, 12.0), (11.52, 9.55), (10.8, 6.85), (15.2, 12.0)) if side == 'R' else ((7.66, 12.0), (15.3, 12.0)): O.add('h_red', F.bar((q, .09, .1), (q, .09, y_), .1))
    # the raking side: boards below, the iron rail above
    ra, rb = 6.2, 9.58; O.add('h_board', f.fan((0., .15, 5.05), (0., b0, 5.05), (0., b0, rb), (0., .15, ra))); O.add('h_board', f.q((0., b0, 5.05), (.2, b0, 5.05), (.2, b0, rb), (0., b0, rb))); O.add('h_board', f.fan((-.02, .15, 5.85), (-.02, b0, 5.85), (-.45, b0, 5.1), (-.45, .15, 5.1))) if side == 'R' else None; O.add('h_lace', f.bar((-.03, .15, ra), (-.03, b0, rb), .08, .12)); balusters(O, f, (0., .2, ra + .05), (0., b0 - .1, rb)); O.add('h_dgreen', f.bar((0., .15, ra + .98), (0., b0, rb + .98), .09, .16))
    for y in np.arange(6.3, 9.5, .24): w0 = .15 + (y - ra) / (rb - ra) * (b0 - .15); O.add('h_boardl', f.q((-.012, max(.15, w0), y), (-.012, b0, y), (-.03, b0, y + .035), (-.03, max(.15, w0), y + .035)))
    # between the decks: the board under the balustrade and the awning with its gutter
    lattice(O, f, .15, L - .12, 0., 6.14); O.add('h_dgreen', f.box(-.05, L + .1, -.06, .08, 5.86, 6.16)); ao = -2.0 if side == 'L' else -.5; sweep(O, f, (-.0, -.02, 5.98), (L + .1, -.02, 5.98), (L + .1, -1.45, 5.12), (ao, -1.45, 5.12)); gutter(O, f, (ao, -1.47, 5.03), (L - .3, -1.47, 5.03), .16, .16)
    if side == 'L': sweep(O, f, (0., b0, 5.98), (-.0, -.02, 5.98), (ao, -1.45, 5.12), (ao, b0, 5.12)); gutter(O, f, (ao - .02, -1.4, 5.03), (ao - .02, b0, 5.03), .16, .16); O.add('h_under', f.q((ao, -1.42, 5.04), (0., -1.42, 5.04), (0., b0, 5.04), (ao, b0, 5.04)))
    else: slope(O, f, (-.0, -.02, 5.98), (ao, -1.45, 5.12), (ao, .2, 5.12))
    O.add('h_under', f.q((0, -.02, 5.0), (L, -.02, 5.0), (L, -1.4, 5.0), (-1.4, -1.4, 5.0)))
    um = 5.24 if side == 'L' else L / 2
    for u in (0., um): column(O, f, u, 0., 5.95, e - .1); column(O, f, u, 0., .6, 5.0)
    for u in INNER[0 if side == 'L' else 2][1]: column(O, f, u, WP, 7.7, e - .1, .1); column(O, f, u, WP, 1.2, 5.0, .1)
    # back walls of both decks, windows between cream posts
    U = np.arange(1.2, L - 1. + da * 11, 2.05); wall(O, f, 11., .45, L + 1.2 + da * 11, YF - .05, 12.2, [], 'h_inner', .15); wall(O, f, 11., .45, L + 1.2 + da * 11, 0., 5.1, [(u, 1.3, 3.5, 4.6) for u in U], 'h_inner', .15, lint=.12); O.add('s_floor', f.q((.25, WB, YF), (L + .7 + da * 4, WB, YF), (L + 1.2 + da * 11, 11., YF), (.45, 11., YF)))
    u0, u1, W, D, B = (.5, 11.05, WIN['L'], (), ()) if side == 'L' else (1.45, 13.26, WIN['R'], DOOR[2:], ((1.6, 3.15),))
    back_wall(O, f, u0, u1, W, D, 12.1 + dy, 10.05 + dy * .6, 11.08 + dy * .6, 11.35 + dy * .6, blind=B); back_wall(O, f, u0, u1, W, D + B, 5.05, 3.55 if side == 'L' else 3.7, 4.15, 4.75, low_floor, 4.65)
    if side == 'R': O.add('s_floor', f.q((.02, 5.4, YF - .01), (1.2, 5.4, YF - .01), (1.2, WB + .1, YF - .01), (.02, WB + .1, YF - .01)))
    if side == 'R': O.add('s_white', f.box(12.68, 12.94, WB - .16, WB - .06, 10.93, 11.15))        # the exit sign over the way in


def members(O, text):
    f = M; L = f.L
    wing(O, ML, 'L', 0., 'h_flagr'); wing(O, MR, 'R', .15, 'h_flagb')
    # front roof, red band, skirt roof
    a, b = -.7, 22.7; e, we = 12.84, -.55; wr, yr = 3.45, 15.82; uB, uC = 3.5, 19.05
    P = [(we, e), (1.1, 13.98), (2.4, 14.98), (wr, yr)]; lo = [a, a + 1.8, a + 3.2, uB]; hi = [b, b - 1.6, b - 2.8, uC]
    for i in range(3): (w0, y0), (w1, y1) = P[i], P[i + 1]; slope(O, f, (lo[i], w0, y0), (hi[i], w0, y0), (hi[i + 1], w1, y1), (lo[i + 1], w1, y1))
    r1, v1, r2, v2, r3, bw = 4.3, 8.0, 12.2, 16.0, 19.5, 22.0; yv1, y1_, y2_, yv2 = 13.9, 15.6, 15.95, 14.3
    slope(O, f, (a, we, e), (lo[1], 1.1, 13.98), (lo[2], 2.4, 14.98), (uB, wr, yr), (r1, bw - 2., y1_), (a, bw, e)); slope(O, f, (r1, bw - 2, y1_), (a, bw, e), (v1, bw, yv1)); slope(O, f, (uB, wr, yr), (v1, wr + 3.2, yv1), (v1, bw, yv1), (r1, bw - 2, y1_)); slope(O, f, (uB, wr, yr), (r2, wr, yr), (v1, wr + 3.2, yv1))
    slope(O, f, (r2, wr, yr), (v1, wr + 3.2, yv1), (v1, bw, yv1), (r2, bw, y2_)); slope(O, f, (r2, wr, yr), (v2, wr + 3.2, yv2), (v2, bw, yv2), (r2, bw, y2_)); slope(O, f, (r2, wr, yr), (uC, wr, yr), (v2, wr + 3.2, yv2)); slope(O, f, (uC, wr, yr), (v2, wr + 3.2, yv2), (v2, bw - 2, yv2), (r3, bw - 2, 15.6)); slope(O, f, (b, we, e), (hi[1], 1.1, 13.98), (hi[2], 2.4, 14.98), (uC, wr, yr), (r3, bw - 2, 15.6), (b, bw - 2, e))
    for p, q in (((a, we), (b, we)), ((a, we), (a, 5.)), ((b, we), (b, 5.))): O.add('h_dgreen', f.bar((*p, e - .02), (*q, e - .02), .16, .08)); O.add('h_cream', f.bar((*p, e - .16), (*q, e - .16), .13, .2))
    O.add('h_under', f.q((a, we, e - .22), (b, we, e - .22), (b, 5., e - .22), (a, 5., e - .22))); O.add('h_red', f.box(-.2, 22.6, -.12, .12, 12.05, 12.62)); O.add('h_red', np.concatenate([f.box(u, u + .11, -.24, -.12, 12.42, 12.6) for u in np.arange(-.15, 22.5, .33)])); O.add('h_red', f.box(-.2, 22.6, -.2, -.1, 12.22, 12.3))
    for u, k in ((-.2, 1), (22.6, -1)): O.add('h_red', f.box(u - .1, u + .1, -.1, 5., 12.05, 12.62))
    slope(O, f, (-.05, .0, 12.1), (22.45, .0, 12.1), (22.4, -1.5, 11.56), (.1, -1.5, 11.56)); gutter(O, f, (.08, -1.52, 11.46), (22.42, -1.52, 11.46), .18, .16, 'h_gut'); O.add('h_dgreen', f.bar((-.1, -1.38, 11.3), (22.4, -1.38, 11.3), .1, .16)); ceiling(O, f, -.2, 22.4, 11.4, .72)
    pediment(O, f, 11.05, -.62, 12.86, 7.9, 1.6, 2.6)
    turret(O, f, uB, wr + .1, 14.7, 16.52, 1.85, .54, 22.8, 'h_flagr', 1.05); turret(O, f, uC, wr + .1, 14.7, 16.52, 1.85, .54, 22.4, 'h_flagb', 1.05); clock(O, f, 11.2, 3.0)
    turret_r = [(15.0, 1.3), (15.5, .9), (16.7, .7)]; bell(O, f, r1, bw - 2.6, turret_r); O.add('h_roof', f.box(r1 - .78, r1 + .78, bw - 3.38, bw - 1.82, 16.7, 16.85))
    # roof lights: two pairs on the south slope of the middle ridge, two small ones behind the front
    for w in (10.6, 16.2):
        for k in (0., 1.75): g = lambda u, ww, o=.09: (u, ww, yv1 + (y2_ - yv1) * (u - v1) / (r2 - v1) + o); O.add('h_pane', f.q(g(8.9, w + k), g(11.5, w + k), g(11.5, w + k + 1.6), g(8.9, w + k + 1.6))); O.add('h_dgreen', np.concatenate([f.bar(g(8.85, w + k, .05), g(11.55, w + k, .05), .08, .1), f.bar(g(8.85, w + k + 1.65, .05), g(11.55, w + k + 1.65, .05), .08, .1), f.bar(g(8.85, w + k, .05), g(8.85, w + k + 1.65, .05), .08, .1), f.bar(g(11.5, w + k, .05), g(11.5, w + k + 1.65, .05), .08, .1)]))
    for u in (r1 + 1.3, r2 + 1.4): O.add('s_white', f.box(u - .5, u + .5, 5.4, 6.3, 15.0, 15.62))
    # the decks
    lattice(O, f, .12, L - .12, -1.72, 5.4); O.add('h_dgreen', f.box(-.1, L + .1, -1.78, -1.64, 4.86, 5.42)); gutter(O, f, (-.1, -1.86, 4.78), (L + .1, -1.86, 4.78), .16, .16); O.add('h_under', f.q((0, -1.7, 4.86), (L, -1.7, 4.86), (L, 11, 4.86), (0, 11, 4.86)))
    for u, g in ((0., 1), (L, -1)): O.add('h_lace', f.bar((u, 0., 6.88), (u, -1.72, 6.18), .06)); O.add('h_lace', f.bar((u, 0., 6.2), (u, -1.72, 5.45), .05)); O.add('h_lace', f.box(u - .06, u + .06, -1.78, -1.66, 5.4, 6.42)); O.add('h_lace', np.concatenate([f.bar((u, -t, 6.2 - .43 * t), (u, -t, 6.86 - .41 * t), .03) for t in np.arange(.2, 1.7, .2)]))
    s0, s1 = 10.25, 12.35; O.add('s_white', f.box(s0, s1, -1.82, -1.76, 5.42, 6.2)); C = Line(plan.Curve(np.array([f(u, 0, 0)[[0, 2]] for u in np.linspace(0, L, 40)]), sm=.0)); back = -1 if (C.P([1.], [1.])[0] - C.P([1.], [0.])[0]) @ f.w < 0 else 1
    for word, y in (('MEMBERS', 5.86), ('PAVILION', 5.5)): m = text(word, 'Times New Roman', 'bold'); w_ = m[..., 0].max(); q = f((s0 + s1) / 2 + (m[..., 0] / w_ - .5) * 1.72, -1.835, y + .27 * m[..., 1]); O.add('h_letter', q.reshape(-1, 3, 3))
    for u in (0., 7.37, 14.85, L): column(O, f, u, 0., 5.6, 11.42); column(O, f, u, 0., .6, 4.86)
    for u in INNER[1][1]: column(O, f, u, WP, 7.7, 11.42, .1); column(O, f, u, WP, 1.2, 4.86, .1)
    U = np.arange(1.35, L - 1., 2.02); wall(O, f, 11., 0., L, YF - .05, 12.2, [], 'h_inner', .15); wall(O, f, 11., 0., L, 0., 4.9, [(u, 1.3, 3.5, 4.55) for u in U], 'h_inner', .15, lint=.1); O.add('s_floor', f.q((-.85, WB, YF), (L + .4, WB, YF), (L + .6, 11., YF), (-1.2, 11., YF)))
    back_wall(O, f, .1, 22.84, WIN['M'], DOOR[:2], 12.15, 10.15, 11.3, 11.95); back_wall(O, f, .1, 22.84, WIN['M'], DOOR[:2], 4.9, 3.75, 4.2, 4.7, low_floor, 4.65)
    g = Fr(ML(11.05, WB, 0)[[0, 2]], f(.1, WB, 0)[[0, 2]]); g.o = g.o - g.w * WB; back_wall(O, g, 0., g.L, (), ((g.L / 2 - .68, g.L / 2 + .68),), 12.1, 10., 11., 11.3); back_wall(O, g, 0., g.L, (), ((g.L / 2 - .68, g.L / 2 + .68),), 4.95, 3.5, 4., 4.7, low_floor, 4.65)
    # the upper rows, one rake round the bend; two more rows in front of the middle
    K = [ML(0, 0, 0)[[0, 2]], M(0, 0, 0)[[0, 2]], M(L, 0, 0)[[0, 2]], MR(0, 0, 0)[[0, 2]]]; pts = np.concatenate([np.linspace(p, q, 60)[:-1] for p, q in zip(K[:-1], K[1:])] + [[K[-1]]]); C = Line(plan.Curve(pts, sm=.02)); sg = (C.P([20.], [1.])[0] - C.P([20.], [0.])[0]) @ M.w
    assert sg > 0, 'the rake must run back'; l1 = ML.L; rise = (YF - 6.06) / 7; E = np.r_[.06 + .763 * np.arange(8), WB]; Y = 6.06 + rise * np.arange(8); ais = [(lambda e: l1 - .35 + .05 * max(e, 0.), 1.1, 0, 7), (l1 + 6.94, 1.1, 0, 7), (l1 + 15.44, 1.1, 0, 7), (lambda e: l1 + L - .5 + .14 * max(e, -1.), 1.1, 0, 7)]; sk = math.tan(math.acos(1 / np.hypot(*MR.w))); T = Tier(C, E, Y, .1, lambda e: C.L - .12 + sk * max(e, 0.), [((s, 0.), w, a_, b_) for s, w, a_, b_ in ais], bare=[(.1, (lambda e: C.L - .12 + sk * max(e, 0.)), 7, 8)], step=2.6); G, S = T.build(front=6.06 - rise); O.many(G)
    cols = np.array([f_(u, w, 0)[[0, 2]] for f_, V in INNER for u, w in [(v, WP) for v in V]]); keep = lambda S: S[(np.hypot(*(S[:, [0, 2], 3][:, None] - cols[None]).transpose(2, 0, 1)) > .4).all(1)]; O.seat('maroon', keep(S)); O.add('h_under', T.soffit())
    T2 = Tier(C, [.06 - 2 * .763, .06 - .763, .06], [6.06 - 2 * rise, 6.06 - rise], l1 + .1, l1 + L - .1, [((s, 0.), 1.1, 0, 2) for s in (l1 + 6.94, l1 + 15.44, l1 + L - .66, l1 + .65)], step=2.6); G, S = T2.build(front=4.9); O.many(G); O.seat('maroon', S); y = 6.06 - 2 * rise; O.add('s_floor', f.q((0, -1.7, y), (L, -1.7, y), (L, -1.45, y), (0, -1.45, y)))
    # behind (aerial of about 2012, street side): the tall block between two round gables, a hipped wing either side of it on the front, the brick box, all cream with brown lines
    bw = 22.0; far = 31.4; g0, g1, ey, ry = 7.7, 15.6, 13.6, 16.2; c = (g0 + g1) / 2; F = Turn(f, 0, 0, 1); fr = 32.0; lo = 8.5; band_ = lambda g, w, u0, u1, y: O.add('h_quoin', g.box(u0, u1, w - .05, w + .05, y - .12, y + .12))
    wall(O, f, bw, g1, b - .4, 0., 12.8, [(18.5, 1., 8.6, 10.7), (21., 1., 8.6, 10.7)], 'h_cream2', d=-.2, trim=False)
    wall(O, F, .3, 14.6, bw + .3, 0., 12.62, [(17.9, 1.1, 9.3, 11.7), (17.6, .9, 5.3, 6.4)], 'h_cream2', d=-.2, trim=False); wall(O, f, bw + .3, -.3, g0, 0., 12.62, [(3.2, 1., 9.4, 11.6)], 'h_cream2', d=-.2, trim=False)
    for y in (12.3, 8.6): band_(F, .3, 14.6, bw + .3, y); band_(f, bw + .3, -.3, g0, y)
    def gable(w, h):
        R_ = 2.5; P = [(c - 4.05, h - 2.55), (c - 1.8, h - 1.25), (c - 1.72, h - .66)] + [(c + R_ * math.sin(t), h - R_ + R_ * math.cos(t)) for t in np.linspace(-.7, .7, 9)] + [(c + 1.72, h - .66), (c + 1.8, h - 1.25), (c + 4.05, h - 2.55)]; O.add('h_quoin', np.concatenate([f.box(c + k * 1.8 - .24, c + k * 1.8 + .24, w - .27, w + .27, h - 1.3, h - .68) for k in (-1, 1)]))
        O.add('h_cream2', f.fan((c, w, h - 3.2), *[(u, w, y) for u, y in [(c - 4.05, 11.5)] + P + [(c + 4.05, 11.5)]])); [O.add('h_quoin' if min(p[1], q[1]) > h - 1.3 else 'h_cream', f.bar((p[0], w, p[1]), (q[0], w, q[1]), .5, .12)) for p, q in zip(P[:-1], P[1:])]; O.add('h_quoin', f.bar((c - 4., w, h - 2.75), (c + 4., w, h - 2.75), .34, .2))
        for u in (c - 4.05, c + 4.05): O.add('h_quoin', f.box(u - .3, u + .3, w - .3, w + .3, 0. if w > 30 else 11., h - 2.5)); O.add('h_cream', f.box(u - .4, u + .4, w - .4, w + .4, h - 2.5, h - 2.25)); bell(O, f, u, w, [(h - 2.25, .3), (h - 1.9, .34), (h - 1.6, .16), (h - 1.2, .04)], 'h_cream')
    gable(bw, 17.5); gable(far, 17.8)
    for u in (g0 - .3, g1 + .3): slope(O, f, (u, bw + .2, ey), (u, far - .2, ey), (c, far - .2, ry), (c, bw + .2, ry)); gutter(O, f, (u, bw + .3, ey - .06), (u, far - .3, ey - .06), .14, .12)
    tw = [(w, 1.05, 10.6, 12.9) for w in (23.3, 30.2)]
    for u, d in ((g0, -.2), (g1, .2)): wall(O, F, -u, bw, far, 0., ey, tw, 'h_cream2', d=d, trim=False); band_(F, -u, bw, far, ey - .35); band_(F, -u, bw, far, 10.3)
    wall(O, f, far, g0, g1, lo, 14.6, [(u, 1., 9.8, 12.5) for u in (9.4, 11.65, 13.9)], 'h_cream2', d=-.2, trim=False); band_(f, far, g0, g1, 13.6)
    # the front: one long wall, a hipped wing either side of the tall block
    fw = [(u, 1.0, s_, h_) for u in (-5.2, -3.4, -.4, 1.6, 3.6, 5.6, 9.4, 11.65, 13.9, 17.4, 19.4, 21.4, 23.2) for s_, h_ in ((1.0, 2.9), (5.0, 7.9))]; wall(O, f, fr, -6.4, 24.4, 0., lo, fw, 'h_cream2', d=-.2, trim=False)
    for y in (lo - .2, 4.55): band_(f, fr, -6.4, 24.4, y)
    for u in (-6.3, -1.4, 7.7, 15.6, 24.3): O.add('h_quoin', f.box(u - .3, u + .3, fr - .1, fr + .16, 0., lo))
    slope(O, f, (g0 - .3, fr + .35, lo), (g1 + .3, fr + .35, lo), (g1 + .3, far, lo + 1.), (g0 - .3, far, lo + 1.))
    e, w0, w1 = lo + .02, 21.5, fr + .35
    A = (4.2, 27.3, 12.7); C4 = [(-1.2, w1), (g0, w1), (g0, bw + .3), (-1.2, bw + .3)]; [slope(O, f, (*C4[i], e), (*C4[(i + 1) % 4], e), A) for i in range(4)]
    A = (20., 27.3, 12.5); C4 = [(g1, w1), (24.8, w1), (24.8, bw), (g1, bw)]; [slope(O, f, (*C4[i], e), (*C4[(i + 1) % 4], e), A) for i in range(4)]; wall(O, F, -24.4, bw, fr, 0., lo, [(w, 1., s_, h_) for w in (24., 27., 30.) for s_, h_ in ((1., 2.9), (5., 7.9))], 'h_cream2', d=.2, trim=False)
    O.add('h_quoin', f.box(-1.45, -1.15, bw + .4, 31.9, lo - .2, 10.75)); O.add('h_cream', f.box(-1.52, -1.08, bw + .35, 31.95, 10.75, 10.9)); O.add('h_quoin', f.box(-1.75, -.85, 31.3, 32.2, lo - 1., 11.9)); O.add('h_cream', f.box(-1.9, -.7, 31.15, 32.35, 11.9, 12.15))
    slope(O, f, (-6.8, w0 - .3, e), (-6.8, w1, e), (-1.4, 29.6, 10.7), (-1.4, 24.2, 10.7)); slope(O, f, (-6.8, w1, e), (-1.2, w1, e), (-1.4, 29.6, 10.7)); slope(O, f, (-6.8, w0 - .3, e), (-1.2, w0 - .3, e), (-1.4, 24.2, 10.7)); gutter(O, f, (-6.8, w0 - .3, e - .05), (-6.8, w1, e - .05), .14, .12)
    archway(O, F, 28.05, 6.4, 1.6, 0., 2.25, w0, fr, lo, 5., 'h_cream2', -1, [(w, 1.05, 5.1, 7.95) for w in (30.8, 29.0, 27.1)] + [(31.1, 1., 1.0, 2.9), (24.4, 1., 5.4, 7.6), (24.4, 1., 1.2, 2.9)], glass='h_pane')
    for w in (30.8, 29.0, 27.1): O.add('h_cream', ring(F, w, 6.4 + .04, 7.95, .52, .7, 0, 180, 8)); O.add('h_pane', disc(F, w, 6.4 + .02, 7.95, .52, 14)[:7])
    for y in (lo - .2, 4.55): band_(F, 6.4, w0, fr, y)
    O.add('h_quoin', f.box(-6.7, -6.1, w0 - .1, w0 + .3, 0., lo)); wall(O, f, w0, -6.4, -1.4, 0., lo, [(-4., 1., 5.2, 7.6)], 'h_cream2', d=.2, trim=False)
    x0, x1, z0, z1 = -6.4, -3.0, fr, 35.7; wall(O, F, 6.4, z0, z1, 0., 6.2, [(34.2, .9, 1., 2.8)], 'h_cream2', d=-.2, trim=False); wall(O, f, z1, x0, x1, 0., 6.2, [(-4.7, 1., 1., 2.8)], 'h_cream2', d=-.2, trim=False); wall(O, F, 3.0, z0, z1, 0., 6.2, [], 'h_cream2', d=.2); P = [(x0 - .35, z0), (x0 - .35, z1 + .35), (x1 + .35, z1 + .35), (x1 + .35, z0)]; [slope(O, f, (*p, 6.2), (*q, 6.2), (-4.7, 33.6, 7.4)) for p, q in zip(P[:-1], P[1:])]; O.add('h_roof', f.fan((*P[0], 6.2), (*P[3], 6.2), (-4.7, 33.6, 7.4))); band_(F, 6.4, z0, z1, 4.55)
    # the low wing goes on from the west end wall in the same line: four slits, a cream band under the eave (2022 match photo), iron roof hipped at the street
    x0, x1, z0, z1 = 0., 6.8, 15.4, 25.6; sl = (16.9, 18.55, 20.2, 21.8, 23.3); g = LE; F = Turn(g, 0, 0, 1); wall(O, F, 0., z0, z1, 0., 6.68, [(w, .46, 4.92, 6.2) for w in sl], d=-.03, trim=False, bars=False, glass='s_dark'); wall(O, g, z1, x0, x1, 0., 6.68, [(1.8, .34, 4.98, 6.12), (4.4, .34, 4.98, 6.12)], d=-.06, trim=False, bars=False, glass='s_dark'); wall(O, F, -x1, z0, z1, 0., 6.68, [], d=.2)
    for a_, b_ in zip((z0, 17.07, 20.37, 21.97, 23.47), (16.73, 20.03, 21.63, 23.13, z1)): O.add('h_cream', F.box(a_, b_, -.02, .04, 6.05, 6.66))
    O.add('h_cream', np.concatenate([F.box(z0, z1, -.02, .04, 6.2, 6.66)] + [F.box(a, b, -.02, .04, 5.98, 6.2) for a, b in zip((z0, *[v + .23 for v in sl]), (*[v - .23 for v in sl], z1))] + [F.box(v - .27, v + .27, -.02, .07, 4.84, 4.93) for v in sl])); O.add('h_cream', g.box(x0 - .04, x1, z1 - .02, z1 + .04, 6.12, 6.66)); e = 6.7; A, B = (3.4, z0, 9.), (3.4, z1 - 3.4, 9.)
    slope(O, g, (x0 - .4, z0, e), (x0 - .4, z1 + .4, e), B, A); slope(O, g, (x0 - .4, z1 + .4, e), (x1 + .3, z1 + .4, e), B); slope(O, g, (x1 + .3, z0, e), (x1 + .3, z1 + .4, e), B, A); gutter(O, g, (x0 - .4, z0, e - .05), (x0 - .4, z1 + .4, e - .05), .14, .12, 'h_dgreen'); gutter(O, g, (x0 - .4, z1 + .4, e - .05), (x1 + .3, z1 + .4, e - .05), .14, .12, 'h_dgreen')
    x1 = -7.4; O.add('h_under', f.q((x1, w0, 5.0), (0., w0, 5.0), (0., 13.8, 5.0), (x1, 13.8, 5.0)))
    r = Fr((-34.932, -73.494), (-44.889, -68.422)); slope(O, r, (.2, 15.4, 11.4), (7., 15.4, 11.4), (7., 21.5, 9.9), (.2, 21.5, 9.9)); F = Turn(r, 0, 0, 1); wall(O, F, 0. - .5, 15.4, 21.2, 0., 10.0); wall(O, r, 21.2, .5, 7., 0., 10.); slope(O, r, (-3.2, 15.2, 7.8), (.0, 15.2, 8.6), (.0, 20., 8.6), (-3.2, 20., 7.8)); wall(O, F, 3.0, 15.4, 19.8, 0., 7.8); wall(O, r, 15.4, -3., 0., 0., 7.9); wall(O, r, 19.8, -3., 0., 0., 7.9)


# ---------------------------------------------------------------------------- Ladies
def ladies(O, text):
    f = LA; A0, A1 = 0., 40.8; we, wb = 0., 17.0; y0 = 13.16; ra, rb, rw, ry = 8.2, 32.8, 9.7, 17.95; cx, cw, R = 20.4, 20.1, 8.8
    # the hipped roof, its cream fascia, the boarding under it
    B0, B1 = (-2.2, wb), (42.3, wb + .6); slope(O, f, (A0, we, y0), (A1, we, y0), (rb, rw, ry), (ra, rw, ry)); slope(O, f, (A0, we, y0), (ra, rw, ry), (*B0, y0)); slope(O, f, (A1, we, y0), (rb, rw, ry), (*B1, y0)); slope(O, f, (*B0, y0), (*B1, y0), (rb, rw, ry), (ra, rw, ry))
    O.add('h_under', np.concatenate([f.fan(*[(u, w, y - .13) for u, w, y in p]) for p in (((A0, we, y0), (A1, we, y0), (rb, rw, ry), (ra, rw, ry)), ((A0, we, y0), (ra, rw, ry), (*B0, y0)), ((A1, we, y0), (rb, rw, ry), (*B1, y0)), ((*B0, y0), (*B1, y0), (rb, rw, ry), (ra, rw, ry)))]))        # dark timber under the iron: the openings of the street wall look up at it
    for p, q in (((A0, we), (A1, we)), ((A0, we), B0), ((A1, we), B1), (B0, B1)):
        if p == B0: continue
        O.add('h_cream', f.bar((*p, y0 - .24), (*q, y0 - .24), .1, .42)); O.add('h_dgreen', f.bar((*p, y0 + .0), (*q, y0 + .0), .2, .1))
    for a0, a1 in ((B0[0], 9.4), (31.2, B1[0])): O.add('h_cream', f.bar((a0, wb + .02 + (.6 if a0 > 20 else 0) * .5, y0 - .24), (a1, wb + .02 + (.6 if a0 > 20 else 0) * .8, y0 - .24), .1, .42))
    O.add('h_under', f.q((.1, .1, y0 - .46), (A1 - .1, .1, y0 - .46), (A1 - .1, 2.2, y0 - .46), (.1, 2.2, y0 - .46)))
    # ridge: two flat-topped posts, the iron cresting between them, the lantern in the middle
    for a in (ra + .45, rb - .3): bell(O, f, a, rw + .05, [(17.2, 1.5), (17.55, .98), (17.72, .72), (17.92, .53), (18.12, .45), (18.48, .43)]); O.add('h_roof', f.box(a - .48, a + .48, rw - .43, rw + .53, 18.48, 18.58)); pole(O, f, a, rw + .05, 18.56, 24.3, 'h_flagb' if a < cx else None)
    X = np.arange(ra + 1.4, rb - 1.2, .72); X = X[np.abs(X - cx) > 1.5]        # thin rods with a little arrow head, no rail (2022 match photos, 2018 street photo); the iron crowns of 2020 are gone from the turrets
    for a, b in ((ra + 1.2, cx - 1.3), (cx + 1.3, rb - 1.0)): O.add('h_roof', f.box(a, b, rw - .28, rw + .28, ry - .15, ry + .1))
    O.add('s_rail', np.concatenate([f.bar((x, rw, ry + .08), (x, rw, ry + .98), .022) for x in X] + [f.bar((x - .1, rw, ry + .9), (x + .1, rw, ry + .98), .022) for x in X]))
    # the lantern: an eight-sided arcade of thin posts and pointed cusped arches on a band, deep eave, onion dome
    lc, lw = cx + .35, rw + .1; bell(O, f, lc, lw, [(16.9, 1.4), (17.3, 1.12), (17.7, .97), (18.04, .92)]); d_ = (np.array([-6.964, 82.52]) - f(lc, lw, 0)[[0, 2]]); an = math.atan2(d_ @ f.w, d_ @ f.u) + np.radians(np.arange(9) * 45); rg = lambda r, y: f(lc + r * np.cos(an), lw + r * np.sin(an), y)
    for r, a, b in ((1.16, 18.04, 18.45), (1.13, 20.42, 20.68)): p, q = rg(r, a), rg(r, b); O.add('h_cream', quads(p[:-1], p[1:], q[1:], q[:-1])); O.add('h_cream', np.array([[f(lc, lw, b), q[i], q[i + 1]] for i in range(8)]))
    AR = [(.24, 18.45), (.24, 19.72), (.2, 19.8), (.235, 19.86), (.19, 19.95), (.12, 19.98), (.1, 20.05), (0., 20.17)]
    for i in range(8):
        c_, s_ = math.cos(an[i]), math.sin(an[i]); O.add('h_quoin', tube(f(lc + 1.09 * c_, lw + 1.09 * s_, 18.4), f(lc + 1.09 * c_, lw + 1.09 * s_, 20.5), .055, n=6)); p, q = [np.array([lc + 1.07 * math.cos(b), lw + 1.07 * math.sin(b)]) for b in (an[i], an[i] + math.pi / 4)]; n = np.array([math.cos(an[i] + math.pi / 8), math.sin(an[i] + math.pi / 8)])
        P = lambda x, y, d=0.: (*(p + (q - p) * (.5 + x / np.hypot(*(q - p))) - n * d), y); w_ = .41
        for a, b in zip(AR[:-1], AR[1:]):
            for k in (-1, 1):
                O.add('h_cream', f.q(P(k * a[0], a[1], .1), P(k * a[0], a[1]), P(k * b[0], b[1]), P(k * b[0], b[1], .1)))        # the thickness of the timber
                if b[1] > a[1]: O.add('h_cream', np.concatenate([f.q(P(k * a[0], a[1], d), P(k * w_, a[1], d), P(k * w_, b[1], d), P(k * b[0], b[1], d)) for d in (0., .1)]))
        O.add('h_cream', np.concatenate([f.q(P(-w_, 20.17, d), P(w_, 20.17, d), P(w_, 20.5, d), P(-w_, 20.5, d)) for d in (0., .1)]))
    an = np.radians(np.arange(25) * 15.); ew = [(1.54, 20.66), (1.52, 20.77), (1.0, 20.95), (.88, 21.04), (.95, 21.24), (.985, 21.58), (.94, 21.92), (.78, 22.22), (.53, 22.43), (.27, 22.54), (.03, 22.58)]
    for (r0, a), (r1, b) in zip(ew[:-1], ew[1:]): p, q = rg(r0, a), rg(r1, b); O.add('h_dome', quads(p[:-1], p[1:], q[1:], q[:-1]))
    O.add('h_under', np.array([[f(lc, lw, 20.67), p, q] for p, q in zip(rg(1.53, 20.67)[:-1], rg(1.53, 20.67)[1:])])); O.add('h_quoin', np.concatenate([beam(f(lc + 1.1 * math.cos(t), lw + 1.1 * math.sin(t), 20.58), f(lc + 1.44 * math.cos(t), lw + 1.44 * math.sin(t), 20.58), .07, .14) for t in an[:-1]])); pole(O, f, lc, lw, 22.5, 28.5, 'h_flagb')
    # columns, both decks
    cols = (2.75, 8.3, 10.2, 15.67, 20.9, 22.75, 27.9, 32.75, 34.5, 39.2); cb = 2.3
    for a in cols: column(O, f, a, cb, 7.5, y0 - .42, .12, 'h_yellow'); column(O, f, a, cb, 2.4, 6.6, .12, 'h_yellow')
    for a in (2.1, 39.6): column(O, f, a, 6.9, 9.6, y0 - .42, .1, 'h_yellow'); column(O, f, a, 6.9, 3.6, 6.6, .1, 'h_yellow')
    # upper parapet, the awning under it, lower parapet on brick
    a0, a1 = 2.6, 39.4; O.add('h_maroon', f.box(a0, a1, cb - .1, cb + .06, 7.62, 8.42)); O.add('h_dgreen', f.box(a0, a1, cb - .14, cb + .1, 8.4, 8.48)); O.add('h_marl', np.concatenate([f.box(a, a + .05, cb - .13, cb - .09, 7.64, 8.4) for a in np.arange(a0 + .9, a1, 1.0)]))
    e = 6.72; sweep(O, f, (a0 - .1, cb - .05, 7.66), (a1 + .1, cb - .05, 7.66), (a1 + 1.4, .3, e), (a0 - 1.4, .3, e)); sweep(O, f, (a0 - .3, 8.6, 7.66), (a0 - .1, cb - .05, 7.66), (a0 - 1.4, .3, e), (a0 - 1.7, 8.6, e)); sweep(O, f, (a1 + .3, 8.6, 7.66), (a1 + .1, cb - .05, 7.66), (a1 + 1.4, .3, e), (a1 + 1.7, 8.6, e))
    for p, q in (((a0 - 1.4, .3), (a1 + 1.4, .3)), ((a0 - 1.4, .3), (a0 - 1.7, 8.6)), ((a1 + 1.4, .3), (a1 + 1.7, 8.6))): O.add('h_cream', f.bar((*p, e - .12), (*q, e - .12), .1, .2)); O.add('h_dgreen', f.bar((*p, e + .0), (*q, e + .0), .16, .07))
    O.add('h_under', f.q((a0 - 1.3, .35, e - .2), (a1 + 1.3, .35, e - .2), (a1 + 1.3, 9.6, e - .2), (a0 - 1.3, 9.6, e - .2)))
    gap = [(9.25, 1.55), (21.8, 1.55), (33.6, 1.45)]; ed = [a0] + [v for c, w in gap for v in (c - w / 2, c + w / 2)] + [a1]
    for a, b in zip(ed[::2], ed[1::2]): O.add('h_maroon', f.box(a, b, cb - .1, cb + .06, 2.55, 3.32)); O.add('h_dgreen', f.box(a, b, cb - .14, cb + .1, 3.3, 3.38)); O.add('h_brick', f.box(a, b, cb - .12, cb + .12, 1.2, 2.56))
    for c, w in gap:            # steps from the terrace down to the walk behind the low rows
        n = 3
        for i in range(n): O.add('s_step', f.box(c - w / 2, c + w / 2, cb - .1 - .32 * (n - i), cb + .3, 1.95 + .0 * i, 2.0 + .16 * (i + 1) - .04))
        for k in (-1, 1): O.add('h_dgreen', f.bar((c + k * w / 2, cb, 3.35), (c + k * w / 2, cb - 1.3, 2.85), .05)); O.add('h_dgreen', f.bar((c + k * w / 2, cb - 1.3, 1.95), (c + k * w / 2, cb - 1.3, 2.88), .05))
    O.add('h_maroon', f.box(22.9 - 1.0, 22.9 + 1.05, cb - .2, cb - .13, 7.72, 8.4)); m = None
    for word, y in (('LADIES', 8.09), ('PAVILION', 7.8)): m = text(word, 'Times New Roman', 'bold'); k = m[..., 0].max(); wd = 1.1 if word == 'LADIES' else 1.45; O.add('h_cream', f(22.92 - (m[..., 0] / k - .5) * wd, cb - .215, y + .22 * m[..., 1]).reshape(-1, 3, 3))
    # the two rakes
    C = Line(plan.Curve(np.array([f(a, cb, 0)[[0, 2]] for a in np.linspace(0, 42, 90)]), sm=.0)); assert (C.P([5.], [1.])[0] - C.P([5.], [0.])[0]) @ f.w > 0
    for Y0, dy, n, E0 in ((7.5, .43, 9, .1), (2.45, .25, 8, .1)):
        E = E0 + .8 * np.arange(n + 1); Y = Y0 + dy * np.arange(n); T = Tier(C, E, Y, 3.0, 39.1, [((c, 0.), 1.15, 0, n) for c, w in gap] + [((3.55, 0.), 1.0, 0, n), ((38.55, 0.), 1.0, 0, n)], step=2.8); G, S = T.build(front=Y0 - .3); O.many(G); O.seat('maroon', S); O.add('h_under', T.soffit()); eb = cb + E[-1]; yt = Y[-1]
        O.add('s_floor', np.concatenate([f.q((1.6, eb, yt), (40., eb, yt), (40., 16.2, yt), (1.6, 16.2, yt)), f.q((.9, 10.6, yt), (1.6, 10.6, yt), (1.6, 16.2, yt), (.9, 16.2, yt)), f.q((40., 10.6, yt), (40.5, 10.6, yt), (40.5, 16.2, yt), (40., 16.2, yt)), f.q((13.3, 16.2, yt), (26.3, 16.2, yt), (26.3, 20.3, yt), (13.3, 20.3, yt)), f.q((13.3, 20.3, yt), (26.3, 20.3, yt), (23.5, 25.4, yt), (16.1, 25.4, yt))])); O.add('h_under', f.q((1.6, eb, yt - .4), (40., eb, yt - .4), (40., 16.2, yt - .4), (1.6, 16.2, yt - .4)))
        for a in (3.0, 39.1): O.add('h_dgreen', np.concatenate([f.bar((a, cb + .1, Y0 + 1.0), (a, eb, yt + 1.05), .07), f.bar((a, cb + .1, Y0 + .55), (a, eb, yt + .6), .05)] + [f.bar((a, cb + .1 + t, Y0 + dy / .8 * t), (a, cb + .1 + t, Y0 + dy / .8 * t + 1.0), .035) for t in np.arange(0., eb - cb, .3)])); O.add('h_under', f.fan((a, cb, Y0 - .5), (a, eb, yt - .5), (a, eb, yt), (a, cb, Y0))); O.add('h_yellow', f.fan((a + (.03 if a > 20 else -.03), cb + .1, Y0 + .05), (a + (.03 if a > 20 else -.03), eb, Y0 + .05), (a + (.03 if a > 20 else -.03), eb, yt + .05))) if Y0 > 5 else None
        O.add('h_dgreen', np.concatenate([f.bar((a, eb, yt + 1.0), (a, 10.6, yt + 1.0), .06) for a in (1.7, 39.9)]))
    # brick: the end walls from the back of the decks, the long west wall, the ground under the terrace
    hi, lo = [(3.3, 1.25, 11.28, 12.6), (5.0, 1.25, 11.28, 12.6), (6.75, 1.25, 11.28, 12.6)], []
    wall(O, f, 16.2, 1.0, 9.8, 0., y0 - .2, hi, d=-.3, glass=None); wall(O, f, 16.2, 31., 40.4, 0., y0 - .2, [(41.4 - c, b, s, h) for c, b, s, h in hi], d=-.3, glass=None); F = Turn(f, 0, 0, 1)
    for a, k in ((1.0, -1), (40.4, 1)):
        d = .14 * k; wall(O, F, -a, 10.6, 16.2, 0., y0 - .2, ([(12.2, .4, 8.2, 9.6), (13.6, .4, 8.2, 9.6)] if k > 0 else [(13.75, 1.5, 8.82, 10.5)]) + [(12.2, .4, 4.8, 6.1), (13.6, .4, 4.8, 6.1), (15., .4, 4.8, 6.1)], d=d, bars=False, trim=False, glass='s_dark'); O.add('h_cream', np.concatenate([F.box(p, q, -a + k * -.05 - .05, -a + k * -.05 + .05, 9.75, 10.2) for p, q in (((10.6, 12.95), (14.55, 16.25)) if k < 0 else ((10.6, 16.25),))]))
        if k < 0: door(O, F, 13.75, -a, 1.5, 8.82, 10.5)
        O.add('h_brick', f.fan((a, 10.6, 0), (a + k * -1.6, 10.6, 0), (a + k * -1.6, 10.6, y0 - .4), (a, 10.6, y0 - .4)))
        O.add('h_brick', np.concatenate([f.q((a + k * -1.6, cb, 0.), (a + k * -1.6, 10.6, 0.), (a + k * -1.6, 10.6, 4.4), (a + k * -1.6, cb, 2.4))]))
    for a, b in ((1.0, 9.7), (31.1, 40.4)): O.add('h_cream', f.box(a, b, 16.14, 16.28, 9.75, 10.1)); O.add('h_red', np.concatenate([f.bar((x, 16.3, .2), (x, 16.3, y0 - .3), .11) for x in ((a + .35, b - .2) if a < 20 else (a + .2, b - .35))]))
    street(O, f, 19.8, 20.1, 8.93, text)


class Drum:
    """The round front: u the angle in degrees from the middle, w metres in from the wall face."""
    def __init__(s, f, c, w, r): s.f, s.c, s.k, s.r = f, c, w, r
    def __call__(s, u, w, y): a = np.radians(np.asarray(u, float)); r = s.r - np.asarray(w, float); return s.f(s.c + r * np.sin(a), s.k + r * np.cos(a), y)
    q = Fr.q; fan = Fr.fan; tri = Fr.tri
    def bar(s, a, b, t, h=None): return beam(s(*a), s(*b), t, h)
    def box(s, u0, u1, w0, w1, y0, y1):
        if u1 - u0 > 7: k = np.linspace(u0, u1, int((u1 - u0) / 5) + 2); return np.concatenate([s.box(a, b, w0, w1, y0, y1) for a, b in zip(k[:-1], k[1:])])
        P = lambda u, w, y: s(u, w, y)[None]; c = [(u0, w0), (u1, w0), (u1, w1), (u0, w1)]; return np.concatenate([quads(P(*c[i], y0), P(*c[(i + 1) % 4], y0), P(*c[(i + 1) % 4], y1), P(*c[i], y1)) for i in range(4)] + [quads(*[P(*p, y) for p in c]) for y in (y0, y1)])


def street(O, f, cx, cw, R, text):
    """The Driver Avenue side: the brick drum under its cone, a square tower either side, the arched way in, the cream tower."""
    r0 = 6.7; D = Drum(f, cx, cw, r0); deg = 360 / (2 * math.pi * r0); ey = 13.3; bays = np.arange(-3, 4) * 29. - 1.4; mid = (bays[:-1] + bays[1:]) / 2; wd = .95 * deg; H = []       # sizes from the two 2017 street photos solved together
    for m in mid: H += [(m - 5.5, wd, 11.6, 13.5), (m + 5.5, wd, 11.6, 13.5), (m - 5.5, wd, 5.32, 7.97), (m + 5.5, wd, 5.32, 7.97)]
    wall(O, D, 0., -90., 90., 0., ey + .85, H, d=.2, step=7., lint=.4)
    for m in mid: O.add('h_cream', np.concatenate([D.fan((m + q * 5.5 - .1 * deg, -.17, 7.97), (m + q * 5.5 + .1 * deg, -.17, 7.97), (m + q * 5.5 + .19 * deg, -.17, 8.5), (m + q * 5.5, -.17, 8.58), (m + q * 5.5 - .19 * deg, -.17, 8.5)) for q in (-1, 1)] + [D.q((m + q * 5.5 + e * .1 * deg, -.17, 7.97), (m + q * 5.5 + e * .19 * deg, -.17, 8.5), (m + q * 5.5 + e * .19 * deg, 0., 8.5), (m + q * 5.5 + e * .1 * deg, 0., 7.97)) for q in (-1, 1) for e in (-1, 1)]))
    for b in bays: O.add('h_brick', D.box(b - 3.7, b + 3.7, -.2, .05, 0., ey + .8)); O.add('h_red', np.concatenate([D.bar((b, -.2, ey - 1.5), (b, -.75, ey - .2), .07), D.bar((b, -.75, ey - .2), (b, -1.75, ey + .02), .07), D.bar((b, -.2, ey + .5), (b, -1.9, ey - .02), .06), D.bar((b, -.2, ey - 1.6), (b, -.2, ey + .5), .08)]))
    for m in mid: O.add('h_cream', ring(D, m, -.09, 2.85, .62 * deg, .95 * deg, n=20) if 0 else np.concatenate([D.q(*[(m + r_ * deg * math.cos(t), -.09, 2.85 + r_ * math.sin(t)) for r_, t in ((.55, t0), (.9, t0), (.9, t1), (.55, t1))]) for t0, t1 in zip(np.linspace(0, 2 * math.pi, 21)[:-1], np.linspace(0, 2 * math.pi, 21)[1:])])); O.add('h_pane', np.concatenate([D.tri((m, -.05, 2.85), (m + .56 * deg * math.cos(t0), -.05, 2.85 + .56 * math.sin(t0)), (m + .56 * deg * math.cos(t1), -.05, 2.85 + .56 * math.sin(t1))) for t0, t1 in zip(np.linspace(0, 2 * math.pi, 21)[:-1], np.linspace(0, 2 * math.pi, 21)[1:])]))
    for b in (bays[1], bays[3], bays[5]): O.add('h_red', np.concatenate([D.bar((b + 3.3, -.27, .1), (b + 3.3, -.27, ey - .6), .11), D.bar((b + 3.3, -.27, ey - .6), (b + 3.3, -2.1, ey - .1), .09)]))
    for m in mid: O.add('h_cream', np.concatenate([D.box(m - 10.8, m + 10.8, -.07, .02, 9.72, 10.12), D.box(m - 10.8, m + 10.8, -.15, .02, 11.28, 11.42), D.box(m - 10.8, m + 10.8, -.09, .02, 11.18, 11.28), D.box(m - 10.8, m + 10.8, -.17, .02, 5.06, 5.2), D.box(m - 10.8, m + 10.8, -.07, .02, 4.12, 4.54)])); O.add('h_cream2', np.concatenate([D.box(m + t - .8, m + t + .8, -.1, -.06, 9.79, 10.05) for t in np.arange(-9.2, 9.6, 3.05)]))
    a = np.radians(np.linspace(-112, 112, 45)); rg = lambda r, y: f(cx + r * np.sin(a), cw + r * np.cos(a), y); T = [(R, ey), (R * .55, ey + 2.2), (1.55, 17.25)]
    for (r0, y0), (r1, y1) in zip(T[:-1], T[1:]): p, q = rg(r0, y0), rg(r1, y1); O.add('h_roof', quads(p[:-1], p[1:], q[1:], q[:-1]))
    O.add('h_roof', np.concatenate([beam(f(cx + r0 * math.sin(b), cw + r0 * math.cos(b), y0 + .03), f(cx + r1 * math.sin(b), cw + r1 * math.cos(b), y1 + .03), .05, .07) for (r0, y0), (r1, y1) in zip(T[:-1], T[1:]) for b in np.radians(np.linspace(-110, 110, 41))]))
    p = rg(1.55, 17.25); O.add('h_roof', np.array([[f(cx, cw, 17.42), p[i], p[i + 1]] for i in range(len(p) - 1)])); p, q, r = rg(R - .05, ey - .02), rg(R - .05, ey - .2), rg(r0, ey + .8); O.add('h_cream', quads(p[:-1], p[1:], q[1:], q[:-1])); O.add('h_inner', quads(q[:-1], q[1:], r[1:], r[:-1])); p, q = rg(R + .06, ey + .05), rg(R + .06, ey - .06); O.add('h_dgreen', quads(p[:-1], p[1:], q[1:], q[:-1]))
    # from the cone back to the main ridge: a level ridge with its sheet strip, sloping down either side
    rw = 9.7
    for k in (-1, 1): slope(O, f, (cx, rw + .3, 17.9), (cx, cw, 17.35), (cx + k * R * .995, cw - .5, ey), (cx + k * R * .995, 16.2, max(ey, 13.74)), (cx + k * 7.6, 16.0, 13.9)); O.add('h_sheet', f.q((cx, rw + .6, 17.98), (cx, cw - .2, 17.47), (cx + k * 1.7, cw - .2, 16.72), (cx + k * 1.7, rw + .6, 17.23)))
    # two square towers
    for c, s, wc in ((11.25, -1, 18.7), (28.35, 1, 18.95)):
        h = 2.05; F = [Turn(f, c, wc, k) for k in range(4)]; top = 16.15
        for k, g in enumerate(F):
            up = k in (1, 2, 3); hh = [(x, .44, 11.87, 13.08) for x in (-1.06, 0., 1.06)] if k == 2 else ([(0., .44, 11.87, 13.08)] if k in (1, 3) else [])
            lowh = []
            if s > 0 and k == 2: lowh = [(0., 2.9, 4.4, 8.)]
            if s < 0 and k == 2: lowh = [(0., .85, 5.32, 7.97)]
            wall(O, g, -h, -h, h, 0., top, hh, d=.22, trim=False)if not lowh else (wall(O, g, -h, -h, h, 10.3, top, hh, d=.22, trim=False), wall(O, g, -h, -h, h, 0., 10.3, lowh, d=.25) if s < 0 else None)
            for x, b, y0, y1 in hh: O.add('h_cream', ring(g, x, -h - .03, y1, b / 2, b / 2 + .15, 0, 180, 8)); O.add('h_cream', g.box(x - b / 2 - .15, x + b / 2 + .15, -h - .08, -h + .02, y0 - .1, y0)); O.add('h_cream', np.concatenate([g.box(x + q * (b / 2 + .08) - .08, x + q * (b / 2 + .08) + .08, -h - .03, -h, y0, y1) for q in (-1, 1)])); O.add('h_pane', disc(g, x, -h - .01, y1, b / 2, 16)[:8])
            for y0, y1, o in ((9.73, 10.14, .09), (11.35, 11.49, .1)): O.add('h_cream', g.box(-h - o, h + o, -h - o, -h + .02, y0, y1))
            if k == 2: O.add('h_cream', disc(g, 0, -h - .05, 14.49, .52, 20)); O.add('h_cream2', ring(g, 0, -h - .08, 14.49, .22, .3, n=16)); O.add('s_dark', np.concatenate([g.box(-.2, .2, -h - .075, -h - .06, y, y + .035) for y in (14.35, 14.42, 14.49, 14.56, 14.63)]))
            O.add('h_corb', np.concatenate([g.box(-h - .12, h + .12, -h - .14, -h + .02, 16.12, 16.28), g.box(-h - .06, h + .06, -h - .08, -h + .02, 15.68, 15.8)])); X = np.linspace(-h - .02, h + .02, 9); O.add('h_corb', np.concatenate([g.box(x - .08, x + .08, -h - .1, -h, 15.8, 16.12) for x in X] + [np.concatenate([g.q(*[(x + r_ * math.cos(t), -h - .1, 15.94 + r_ * math.sin(t)) if r_ else (x + .26 * math.cos(t), -h - .1, 16.14) for r_, t in ((.17, t0), (0, t0), (0, t1), (.17, t1))]) for t0, t1 in zip(np.linspace(0, math.pi, 7)[:-1], np.linspace(0, math.pi, 7)[1:])]) for x in (X[:-1] + X[1:]) / 2]))
        e = 2.55; P = [(c - e, wc - e), (c + e, wc - e), (c + e, wc + e), (c - e, wc + e)]
        for i in range(4): slope(O, f, (*P[i], 16.42), (*P[(i + 1) % 4], 16.42), (c, wc, 17.98)); O.add('h_dgreen', f.bar((*P[i], 16.35), (*P[(i + 1) % 4], 16.35), .12, .13))
        O.add('h_under', f.q(*[(*p, 16.29) for p in P]))
        if s > 0:                   # the arched way in: a round cream arch on the field-away face
            g = F[2]; r = 1.24
            archway(O, g, .12, -h, r, 4.4, 7.9, -h, h, 10.3, 4.03, 'h_brick', 1, back='h_brick'); O.add('h_cream', np.concatenate([g.box(.12 + q * (r + .17) - .19, .12 + q * (r + .17) + .19, -h - .14, -h, 7.72, 7.92) for q in (-1, 1)] + [g.box(.12 + q * (r + .17) - .13, .12 + q * (r + .17) + .13, -h - .11, -h, 7.45, 7.72) for q in (-1, 1)])); wi = -h + 4.0
            L = [(1.08, 4.42)] + [(1.08 * math.cos(t), 6.05 + 1.08 * math.sin(t)) for t in np.linspace(0, math.pi, 13)] + [(-1.08, 4.42)]; O.add('s_dark', g.fan(*[(x, wi, y) for x, y in L])); O.add('h_cream', ring(g, 0, wi - .04, 6.05, 1.08, 1.4, 0, 180, 12)); O.add('h_cream', np.concatenate([g.box(q * 1.2 - .16, q * 1.2 + .16, wi - .1, wi, 5.8, 6.07) for q in (-1, 1)]))
            q = -1.85; O.add('h_brick', g.box(q - .42, q + .42, -h - .4, -h, 0., 9.07)); C_ = [(q - .45, -h - .43), (q + .45, -h - .43), (q + .45, -h), (q - .45, -h)]; O.add('h_cream', np.concatenate([g.box(q - .46, q + .46, -h - .44, -h, 9.03, 9.13), g.box(q - .45, q + .45, -h - .43, -h, 7.8, 7.88), g.fan((q - .45, -h - .43, 9.13), (q + .45, -h - .43, 9.13), (q + .26, -h - .1, 9.73), (q - .26, -h - .1, 9.73)), g.tri((q - .45, -h - .43, 9.13), (q - .45, -h, 9.13), (q - .26, -h - .1, 9.73)), g.tri((q + .45, -h - .43, 9.13), (q + .45, -h, 9.13), (q + .26, -h - .1, 9.73))]))
            O.add('h_brick', np.concatenate([g.box(-1.5, 1.5, -h - .3 * i - .35, -h - .3 * i, 0., 4.4 - .3 * i) for i in range(4)]))
    cream_tower(O)
    bridge(O)


def cream_tower(O):
    """The rough-cast tower on its brick foot by the street, with the little gabled porch. Every size is from the two 2017 street photos solved together (Sydney_Cricket_Ground 1 and 5aa): they agree to a hand's width."""
    c0 = np.array([-108.87, -22.85]); g0 = Fr(c0, c0 + (.35, 9.9)); h = 1.95; yb = 8.5
    for k in range(4):
        g = Turn(g0, 0, 0, k); a, b = (g(0, -h, 0) - g(0, 0, 0))[[0, 2]]; west = a < -1.4; at_u = lambda x, z: float(g.uw((x, z))[0][0]); c = at_u(-111., -23.0) if west else (at_u(-109.05, -24.9) if b < -1.4 else 0.)
        # rough-cast: a blind slot under a green hood, brick at the back of it on the street face
        wall(O, g, -h, -h, h, yb, 13.0, [(c, .34, 10.08, 10.98)], 'h_cream2', .16, 'h_brick' if west else 'h_cream2', trim=False, bars=False); t = np.linspace(0, math.pi, 7)
        for q in (-1, 1): O.add('h_corb', g.box(c + q * .21 - .05, c + q * .21 + .05, -h - .06, -h + .02, 10.72, 11.06)); O.add('h_corb', g.fan((c + q * .17, -h - .05, 11.02), *[(c + q * .17 * math.cos(v), -h - .05, 10.83 + .17 * math.sin(v)) for v in t[:4]]))
        O.add('h_corb', g.box(c - .3, c + .3, -h - .12, -h + .02, 11.02, 11.17)); O.add('h_corb', g.box(c - .22, c + .22, -h - .09, -h + .02, 9.92, 10.09)); O.add('h_cream', g.box(-h - .07, h + .07, -h - .07, -h + .02, yb, yb + .12))
        # the green arcade under the eaves
        O.add('h_corb', g.box(-h - .03, h + .03, -h - .03, -h + .02, 12.22, 12.95)); O.add('h_corb', g.box(-h - .14, h + .14, -h - .14, -h + .02, 12.86, 13.04)); X = np.linspace(-h + .1, h - .1, 7)
        O.add('h_corb', np.concatenate([g.box(x - .09, x + .09, -h - .12, -h, 11.98, 12.9) for x in X] + [g.box(x - .13, x + .13, -h - .13, -h, 12.2, 12.28) for x in X] + [ring(g, x, -h - .09, 12.55, .2, .3, 0, 180, 8) for x in (X[:-1] + X[1:]) / 2]))
        if not west: wall(O, g, -h - .02, -h - .02, h + .02, 0., yb, [], 'h_brick', .2, trim=False); continue
        # the arched window on the street face: brick arch, two casements under small panes, a louvre in half the round, a cream keystone up to the string course
        c = at_u(-111., -23.27); r = .58; w = -h - .02; wi = w + .15; ys = 7.2; y0 = 5.29; archway(O, g, c, w, r, y0, ys, -h - .02, h + .02, yb, .15, 'h_brick', 1, trim='h_brick', back='h_pane'); F = lambda p_, q_, t_=.08: g.bar((*p_[:1], wi - .05, p_[1]), (*q_[:1], wi - .05, q_[1]), .07, t_)
        O.add('h_cream', np.concatenate([F((c + x, y0), (c + x, ys), .09) for x in (-r + .05, r - .05)] + [F((c, y0), (c, ys), .15), F((c, ys), (c, ys + r), .07), F((c - r, y0 + .05), (c + r, y0 + .05), .12), F((c - r, ys - .05), (c + r, ys - .05), .16), F((c - r, 6.72), (c + r, 6.72), .07)] + [F((c + x, 6.72), (c + x, ys), .05) for x in (-.3, .3)] + [ring(g, c, wi - .06, ys, r - .08, r + .01, 0, 180, 12)]))
        lv = -1 if at_u(-111., -23.5) < c else 1; O.add('s_dark', np.concatenate([F((c + lv * .04, y), (c + lv * math.sqrt(max(.0, (r - .08) ** 2 - (y - ys) ** 2)), y), .035) for y in np.arange(ys + .06, ys + r - .1, .075)]))
        O.add('h_cream', g.fan((c - .1, w - .13, 7.72), (c + .1, w - .13, 7.72), (c + .17, w - .13, 8.5), (c - .17, w - .13, 8.5))); O.add('h_cream', np.concatenate([g.q((c + q * .1, w - .13, 7.72), (c + q * .17, w - .13, 8.5), (c + q * .17, w, 8.5), (c + q * .1, w, 7.72)) for q in (-1, 1)])); O.add('h_cream', g.box(c - .21, c + .21, w - .17, w + .02, 8.42, 8.68))
        O.add('h_cream', g.box(-h - .06, h + .06, w - .06, w + .02, 4.92, 5.2)); O.add('h_cream', g.box(c - .85, c + .85, w - .14, w + .02, 4.94, 5.29))
    e = 2.3; P = [(-e, -e), (e, -e), (e, e), (-e, e)]
    for i in range(4): slope(O, g0, (*P[i], 13.22), (*P[(i + 1) % 4], 13.22), (0, 0, 15.12)); O.add('h_dgreen', g0.bar((*P[i], 13.17), (*P[(i + 1) % 4], 13.17), .1, .1)); O.add('h_cream', g0.bar((*[v * .97 for v in P[i]], 13.07), (*[v * .97 for v in P[(i + 1) % 4]], 13.07), .08, .12))
    O.add('h_under', g0.q(*[(*p, 13.03) for p in P]))
    # the porch against its north face, gable to the north
    p = Fr((-111.58, -24.86), (-107.65, -25.0)); p.w = np.array([-p.u[1], p.u[0]]); p.w *= np.sign(-p.w[1]); L = p.L; c = L / 2; d = 2.52; ye, ya = 6.42, 8.15; f1 = d + .45      # w runs north
    for u in (-.42, L + .42): slope(O, p, (u, -.1, ye), (u, f1, ye), (c, f1, ya), (c, -.1, ya)); O.add('h_dgreen', p.bar((u, -.1, ye - .05), (u, f1 - .05, ye - .05), .12, .12)); O.add('h_under', p.q((u, -.1, ye - .04), (u, f1, ye - .04), (c, f1, ya - .04), (c, -.1, ya - .04)))
    wn = [(L - (x + 111.38), .4, 5.28, 6.06) for x in ()] + [(x, .4, 5.28, 6.06) for x in (.8, 1.88, 2.93)]; wall(O, p, d, 0., L, 0., 6.4, wn, d=-.12, trim=False, bars=False)
    for x, b_, y0, y1 in wn: O.add('h_cream', np.concatenate([p.bar((x + q * .17, d - .08, y0), (x + q * .17, d - .08, y1), .07) for q in (-1, 1)] + [p.bar((x - .2, d - .08, y), (x + .2, d - .08, y), .06) for y in (y0 + .03, (y0 + y1) / 2, y1 - .03)])); O.add('h_cream', p.box(x - .25, x + .25, d, d + .1, 5.18, 5.29))
    O.add('h_cream', p.box(-.05, L + .05, d - .02, d + .06, 4.96, 5.24)); O.add('h_cream2', p.fan((-.1, d + .1, 6.42), (L + .1, d + .1, 6.42), (c, d + .02, ya - .1))); O.add('h_cream', p.box(-.12, L + .12, d - .02, d + .2, 6.24, 6.42))
    for x in (.12, 1.33, 2.4, L - .12): O.add('h_cream', np.concatenate([p.box(x - .06, x + .06, d, d + .2, 6.0, 6.25), p.box(x - .06, x + .06, d, d + .11, 5.74, 6.0)]))
    F = Turn(p, 0, 0, 1); zs = 1.33; wall(O, F, 0., 0., d, 0., 6.4, [(zs, .3, 5.24, 5.98)], 'h_brick', d=-.12, glass='h_brick', trim=False, bars=False); O.add('h_brick', p.q((L, 0, 0), (L, d, 0), (L, d, 6.4), (L, 0, 6.4)))
    for q in (-1, 1): O.add('h_corb', F.box(zs + q * .18 - .04, zs + q * .18 + .04, -.02, .06, 5.78, 6.04))
    O.add('h_corb', F.box(zs - .26, zs + .26, -.02, .1, 6.02, 6.15)); O.add('h_cream', p.box(-.06, .02, 0., d + .06, 4.96, 5.24)); O.add('h_cream', p.box(L - .02, L + .06, 0., d + .06, 4.96, 5.24)); O.add('h_cream', F.box(zs - .3, zs + .3, -.02, .1, 4.98, 5.26)); O.add('h_red', p.bar((-.1, .62, .1), (-.1, .62, 5.95), .1)); O.add('h_red', p.bar((-.1, .62, 5.95), (-.4, .62, 6.3), .1))
    for q in (-1, 1): O.add('h_cream', p.bar((c + q * (c + .46), f1, 6.2), (c, f1, ya - .14), .07, .28))
    O.add('h_cream', p.bar((c - 1.2, f1, 7.07), (c + 1.2, f1, 7.07), .07, .12)); O.add('h_cream', np.concatenate([p.bar((c + x, f1, 7.07), (c + x, f1, ya - .2 - .87 * abs(x)), .07) for x in (-.8, -.4, 0., .4, .8)]))
    # the low wing between it and the square tower: brick to the string course, rough-cast over it, a roof that climbs against the tower
    A, B = np.array([-103.42, -25.85]), np.array([-107.15, -25.02]); q = Fr(A, B); q.w = np.array([-q.u[1], q.u[0]]); q.w *= np.sign(q.w[1]); L = q.L; D = 3.6       # w runs south
    for w in (0., D): O.add('h_cream2', q.q((0, w, yb), (L, w, yb), (L, w, 9.12), (0, w, 9.12)))
    O.add('h_brick', q.q((0, D, 0.), (L, D, 0.), (L, D, yb), (0, D, yb)))
    # its street face: a round-headed cream window half behind the porch (2017 street photo 3aa, laid over 5aa)
    c, r, y0, ys = 2.57, .67, 5.19, 6.4; archway(O, q, c, 0., r, y0, ys, 0., L, yb, .16, 'h_brick', 1, trim='h_brick', back='h_pane'); G = lambda p_, q_, t_: q.bar((p_[0], .11, p_[1]), (q_[0], .11, q_[1]), .06, t_)
    O.add('h_cream', np.concatenate([G((c + x, y0), (c + x, ys), .1) for x in (-r + .05, r - .05)] + [G((c, y0), (c, ys), .12), G((c - r, y0 + .06), (c + r, y0 + .06), .12), G((c - r, ys), (c + r, ys), .12), G((c - r, 6.2), (c + r, 6.2), .04)] + [G((c + k * .32 - .13, y0 + .1), (c + k * .32 - .09, ys), .035) for k in (-1, 1)] + [G((c + k * .32 + .17, y0 + .1), (c + k * .32 + .11, ys), .035) for k in (-1, 1)] + [ring(q, c, .1, ys, r - .1, r + .01, 0, 180, 12)]))
    O.add('h_cream', q.box(0., L, -.05, .02, 4.94, 5.14))
    O.add('h_cream', q.box(0, L, -.05, .02, yb, yb + .1)); T = (L - .1, 1.85, 10.62); slope(O, q, (-.05, -.32, 9.2), (L + .7, -.32, 9.2), T); slope(O, q, (-.05, -.32, 9.2), T, (-.05, D + .3, 9.2)); slope(O, q, (-.05, D + .3, 9.2), T, (L + .1, D + .3, 9.2)); O.add('h_dgreen', q.bar((-.05, -.34, 9.15), (L + .7, -.34, 9.15), .1, .1)); O.add('h_under', q.q((-.05, -.3, 9.1), (L + .7, -.3, 9.1), (L + .7, .0, 9.1), (-.05, .0, 9.1)))
    O.add('h_corb', np.concatenate([q.box(x - .04, x + .04, -.28, 0., 9.0, 9.1) for x in np.arange(.3, L, .42)]))


def bridge(O):
    """The covered link from the Ladies' north end to the Members' brick end wall: way it runs and width of its roof from the
    satellite, heights and where it meets the wall from the 2020 and 2022 photos."""
    d = np.array([.539, -.842]) / np.hypot(.539, .842); q0 = LE(.0, 13.45, 0)[[0, 2]]; f = Fr(q0 - d * 9., q0)
    def end(F, u, w):          # where the line w metres off the middle meets the wall plane u of F
        p = f(0., w, 0)[[0, 2]]; a, b = F(u, 0., 0)[[0, 2]], F(u, 10., 0)[[0, 2]]; return float(np.linalg.solve(np.c_[d, a - b], a - p)[0])
    h, e, y = 1.3, 1.7, 8.8; L0, L1 = (lambda w: end(LA, 1.02, w)), (lambda w: end(LE, .03, w)); P = lambda t, w, v, i=0.: f((L0(w) + i) * (1 - t) + (L1(w) - i) * t, w, v); line = lambda w, v, t, g=None: beam(P(0, w, v), P(1, w, v), t, g)
    for q in (-1, 1):
        A = [P(0, q * e, 10.97), P(1, q * e, 10.97), P(1, 0, 11.88), P(0, 0, 11.88)]; O.add('h_roof', quads(*[v[None] for v in A])); O.add('h_inner', quads(*[(v - [0, .1, 0])[None] for v in A])); O.add('h_dgreen', line(q * (e + .04), 10.94, .1, .12)); O.add('h_red', line(q * h, 10.76, .08, .26)); O.add('h_dgreen', line(q * h, 8.58, .14, .4)); O.add('h_dgreen', line(q * h, y + .96, .07))
        O.add('h_dgreen', np.concatenate([beam(P(t, q * h, y), P(t, q * h, 10.8), .1) for t in (.012, .34, .67, .988)])); m = int(round((L1(q * h) - L0(q * h)) / .3))
        for a, b in ((0., 1.), (1., 0.)): O.add('h_gut', np.concatenate([beam(P((i + a) / m, q * h, y + .06), P((i + b) / m, q * h, y + .92), .03) for i in range(m)]))
    O.add('s_floor', quads(*[v[None] for v in (P(0, -h, y), P(1, -h, y), P(1, h, y), P(0, h, y))])); O.add('h_under', quads(*[v[None] for v in (P(0, -h, y - .36), P(1, -h, y - .36), P(1, h, y - .36), P(0, h, y - .36))]))

def build(O, text):
    import north
    t = np.linspace(0, 2 * np.pi, 7201)[:-1]; p = plan.fence(0, t); b = (plan.bearing(p) - 325) % 360; k = b <= 110; o = np.argsort(b[k]); N = Line(plan.Curve(p[k][o], sm=.002)); O.flip = -1 if np.cross(LA.v(u=1.), UP) @ LA.v(w=-1.) > 0 else 1
    r = low_rows(O, dict(north=N)); members(O, text); ladies(O, text); return r
