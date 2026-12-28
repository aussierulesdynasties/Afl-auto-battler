"""Pieces the older stands share: roofs lofted between their two edges, doorway hoods, floodlight arms, letters along an edge."""
import numpy as np, math
from rake import *
from glbkit import box, beam, tube, pipe, quad


def at(c, s, e, y): return v3(c.P(s, e), y)[0]


class Roof:
    """A roof between its front and back edge (plan curves). top, under: [(t, y)], t metres in from the front edge, or minus metres from the back edge."""
    def __init__(r, front, back, top, under, n=46, s=None, b=None):
        u = np.linspace(0, 1, n + 1); s = s or (0, front.L); b = b or (0, back.L); r.F = front.P(s[0] + (s[1] - s[0]) * u); r.B = back.P(b[0] + (b[1] - b[0]) * u); r.D = np.hypot(*(r.B - r.F).T); r.u = (r.B - r.F) / r.D[:, None]; r.top, r.und = top, under; r.s = s[0] + (s[1] - s[0]) * u
    def t(r, t): return np.where(np.asarray(t) >= 0, t, r.D + t) if np.ndim(t) else (np.full(len(r.D), float(t)) if t >= 0 else r.D + t)
    def col(r, t, y): return v3(r.F + r.u * r.t(t)[:, None], y)
    def shell(r, prof):
        R = [r.col(t, y) for t, y in prof]; return np.concatenate([quads(a[:-1], a[1:], b[1:], b[:-1]) for a, b in zip(R[:-1], R[1:])])
    def ends(r):
        T = []
        for i in (0, -1):
            a = [r.col(t, y)[i] for t, y in r.top]; b = [r.col(t, y)[i] for t, y in r.und]; q = a + b[::-1]; d = np.array([np.hypot(*(p[[0, 2]] - r.F[i])) for p in q]); T.append(np.array([[q[0] * 0 + v3(r.F[i] + r.u[i] * d[k], q[k][1])[0] for k in tr] for tr in earclip(np.c_[d, [p[1] for p in q]])]))
        return np.concatenate(T)
    def h(r, p):
        "height of the underside over plan points"
        p = np.atleast_2d(p); i = np.array([np.abs((q - r.F)[:, 0] * r.u[:, 1] - (q - r.F)[:, 1] * r.u[:, 0]).argmin() for q in p]); d = ((p - r.F[i]) * r.u[i]).sum(1); o = []
        for k, a in zip(i, d): t = [(x if x >= 0 else r.D[k] + x) for x, _ in r.und]; o.append(np.interp(a, t, [y for _, y in r.und]))
        return np.array(o)


def letters(O, text, c, word, s0, s1, e, y0, h, mat='s_letter', font='Arial', weight='bold'):
    """A name along an edge, read from the field."""
    m = text(word, font, weight); s = s0 + (s1 - s0) * m[..., 0] / m[..., 0].max(); q = c.P(s.ravel(), e); O.add(mat, v3(q, (y0 + h * m[..., 1]).ravel()).reshape(-1, 3, 3))


def arm(O, c, s, e, y):
    """Floodlight on a cranked arm over the roof's front edge."""
    p, q = at(c, s, e + .5, y), at(c, s, e - 1.1, y + 1.7); m = at(c, s, e + .3, y + 1.6); O.add('s_post', beam(p, m, .1, .1)); O.add('s_post', beam(m, q, .09, .09)); n = q - m; n[1] = 0; n /= np.linalg.norm(n); a = np.cross(UP, n); d = n * .8 - UP * .6
    for k in (-.32, .32): O.add('s_black', box(q + a * k - UP * .05, a * .26, np.cross(a, d) * .2, d * .13)); O.add('s_lampw', box(q + a * k - UP * .05 + d * .14, a * .22, np.cross(a, d) * .16, d * .012))


def hood(O, c, s, e, y, w, h=.5, out=1.1, mat='s_dgrey', slope=.35, side=.3):
    """The canopy over a doorway: e, y its foot on the wall over the opening."""
    f = lambda o, e_, y_: v3(c.P(pos(c, (s, o), e_), e_), y_)[0]; a = w / 2 + side; T = []
    P = [[f(o, e, y), f(o, e - out, y + .12), f(o, e - out, y + h), f(o, e, y + h + slope)] for o in (-a, a)]
    for i in range(4): j = (i + 1) % 4; T.append(quads(*[np.array([x]) for x in (P[0][i], P[1][i], P[1][j], P[0][j])]))
    for p in P: T.append(quads(*[np.array([x]) for x in p]))
    O.add(mat, np.concatenate(T))


def doorway(O, t, d, mat='s_wall', par=.95, hd=None):
    R = t.door(d, par=par); O.add('s_floor', R['floor']); O.add(mat, R['side']); O.add(mat, R['lintel'])
    if hd: hood(O, t.c, d['at'], t.E[d['b']] - t.wall, d.get('y', t.Y[d['a']]) + t.clear, d['w'], **hd)


def crosswall(c, s, e0, e1, y0, y1, w=.12):
    "a wall across the rows (radial), both faces, top and the end towards the field"
    f = lambda o, e, y: v3(c.P(pos(c, (s, o), e), e), y)[0]; q = lambda *p: quads(*[np.array([x]) for x in p])
    return np.concatenate([q(f(o, e0, y0), f(o, e1, y0), f(o, e1, y1), f(o, e0, y1)) for o in (-w, w)] + [q(f(-w, e0, y0), f(w, e0, y0), f(w, e0, y1), f(-w, e0, y1)), q(f(-w, e0, y1), f(w, e0, y1), f(w, e1, y1), f(-w, e1, y1))])


def pillars(O, c, S, e, y0, y1, r=.35, mat='s_conc'):
    for s in S: O.add(mat, tube(at(c, s, e, y0), at(c, s, e, y1), r, n=8))


def rails(O, c, s0, s1, e, y, h=1.0, mat='s_rail', bars=2, post=2.2):
    S = grid(c, s0, s1, 2.6, e)
    for k in range(bars): O.add(mat, pipe(v3(c.P(S, e), y + h * (k + 1) / bars), .025, 4))
    for s in grid(c, s0, s1, post, e): O.add(mat, post4(at(c, s, e, y), h, .025))
