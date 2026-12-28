"""Shapes for the SCG's stands: a plan line with rows, aisles, doorways and seats laid along it. Model metres, x east, y up, z south.
A curve gives P(s, e) (plan point at s along, e metres out from the field) and sc(s, e) (metres on the ground per unit of s)."""
import math
import numpy as np
UP = np.array([0., 1, 0])


class Arc:
    """A round line: s in degrees (0 north, 90 east) round the centre, e metres outside the radius."""
    def __init__(s, c, R): s.c = np.asarray(c, float); s.R = R
    def P(s, a, e=0.):
        a = np.radians(np.atleast_1d(np.asarray(a, float))); r = s.R + np.broadcast_to(np.asarray(e, float), a.shape); return np.c_[s.c[0] + r * np.sin(a), s.c[1] - r * np.cos(a)]
    def sc(s, a, e): return (s.R + e) * math.pi / 180


class Line:
    """Any curve with P(s, d), s in metres."""
    def __init__(s, cur, e0=0.): s.cur, s.e0, s.L = cur, e0, cur.L
    def P(s, a, e=0.): return s.cur.P(a, np.asarray(e, float) + s.e0)
    def at(s, q): a, d = s.cur.at(q); return a, d - s.e0
    def sc(s, a, e): q = s.P([a - .5, a + .5], e); return max(.2, float(np.hypot(*(q[1] - q[0]))))


def pos(c, p, e):
    """A place along the curve: a number, or (a, metres to the side) so that aisles keep their width all the way up."""
    if isinstance(p, tuple): a = p[0](e) if callable(p[0]) else p[0]; return a + p[1] / c.sc(a, e)
    return p(e) if callable(p) else p


def v3(q, y): q = np.atleast_2d(q); return np.c_[q[:, 0], np.broadcast_to(np.asarray(y, float), (len(q),)), q[:, 1]]


def quads(A, B, C, D): return np.concatenate([np.stack([A, B, C], 1), np.stack([A, C, D], 1)])


def grid(c, s0, s1, step=2.6, e=8.):
    L = abs(s1 - s0) * c.sc((s0 + s1) / 2, e); n = max(1, int(round(L / step))); return np.linspace(s0, s1, n + 1)


def sweep(c, S, prof, closed=False, caps=False):
    """The outline prof [(e, y), ...] carried along the places S."""
    prof = [tuple(p) for p in prof]; R = [v3(c.P(S, e), y) for e, y in prof]; n = len(R); T = []
    for i in range(n if closed else n - 1): a, b = R[i], R[(i + 1) % n]; T.append(quads(a[:-1], a[1:], b[1:], b[:-1]))
    if closed and caps:
        for k in (0, -1): P = [r[k] for r in R]; T.append(np.array([[P[0], P[i], P[i + 1]] for i in range(1, n - 1)]))
    return np.concatenate(T)


def rect(e0, e1, y0, y1): return [(e0, y0), (e0, y1), (e1, y1), (e1, y0)]


def band(c, s0, s1, e0, e1, y0, y1, step=2.6): return sweep(c, grid(c, s0, s1, step), rect(e0, e1, y0, y1), True, True)


def glass_rail(c, s0, s1, e, y0, h=1.0, step=2.6, post=1.8, r=.03):
    """(glass, metal): a glass balustrade with a rail along the top and posts."""
    S = grid(c, s0, s1, step); g = sweep(c, S, [(e, y0 + .06), (e, y0 + h)]); m = [sweep(c, S, rect(e - .035, e + .035, y0 + h, y0 + h + .05), True)]
    for a in grid(c, s0, s1, post): p = v3(c.P(a, e), 0)[0]; m.append(post4(p + UP * y0, h, r))
    return g, np.concatenate(m)


def post4(p, h, r):
    """An upright square post, four sides."""
    q = np.array([[-r, 0, -r], [r, 0, -r], [r, 0, r], [-r, 0, r]]) + p; t = q + UP * h; i = np.arange(4); j = (i + 1) % 4; return quads(q[i], q[j], t[j], t[i])


def earclip(P):
    """Triangles of a simple polygon (n, 2)."""
    P = np.asarray(P, float); A = .5 * np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]); I = list(range(len(P))); I = I if A > 0 else I[::-1]; T = []
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); g = 0
    while len(I) > 3 and g < 9999:
        g += 1
        for k in range(len(I)):
            a, b, c = P[I[k - 1]], P[I[k]], P[I[(k + 1) % len(I)]]
            if cr(a, b, c) <= 1e-9: continue
            if any(cr(a, b, P[m]) >= -1e-9 and cr(b, c, P[m]) >= -1e-9 and cr(c, a, P[m]) >= -1e-9 for m in I if m not in (I[k - 1], I[k], I[(k + 1) % len(I)])): continue
            T.append((I[k - 1], I[k], I[(k + 1) % len(I)])); I.pop(k); break
        else: I.pop(0)
    T.append(tuple(I)); return np.array(T)


def flat(P, y): P = np.asarray(P, float); return v3(P, y)[earclip(P)]


def walls(P, y0, y1, closed=True):
    P = np.asarray(P, float); Q = np.roll(P, -1, 0) if closed else P[1:]; P = P if closed else P[:-1]; return quads(v3(P, y0), v3(Q, y0), v3(Q, y1), v3(P, y1))


def prism(P, y0, y1): return np.concatenate([walls(P, y0, y1), flat(P, y1)])


def thick(P, w):
    """An open plan line made w metres thick: the outline of the wall."""
    P = np.asarray(P, float); d = np.gradient(P, axis=0); d /= np.hypot(*d.T)[:, None]; n = np.c_[-d[:, 1], d[:, 0]] * w / 2; return np.concatenate([P + n, (P - n)[::-1]])


class Tier:
    """One rake of seats. E: front edges of the treads and the back edge of the last (n + 1), Y: tread heights (n). s0, s1: ends (number, tuple or function of e).
    aisles (place, width, first row, last row + 1); gaps (left, right, first row, last row + 1) stay empty, bare ones keep their steps without seats; doors dict(at, w, a, b, y: its floor if lower than row a): rows a..b-1 cut out, the floor stays at row a's height and runs back under the rake."""
    def __init__(t, c, E, Y, s0, s1, aisles=(), doors=(), gaps=(), bare=(), step=2.6, slab=.45, seat_w=.5, seat_back=.33, wall=.16, clear=2.15, keep_end=.05):
        t.c, t.E, t.Y, t.s0, t.s1, t.n = c, np.asarray(E, float), np.asarray(Y, float), s0, s1, len(Y); t.gaps = list(gaps); t.bare = list(bare); t.aisles, t.doors, t.step, t.slab, t.seat_w, t.seat_back, t.wall, t.clear, t.keep_end = list(aisles), list(doors), step, slab, seat_w, seat_back, wall, clear, keep_end
        t.g = np.gradient(t.Y).mean() / np.diff(t.E).mean() if t.n > 1 else 0.

    def line(t, e): return np.interp(e, np.r_[t.E[0], t.E[1:]], np.r_[t.Y[0], t.Y[1:], t.Y[-1] + (t.Y[-1] - t.Y[-2] if t.n > 1 else 0)])

    def off(t, p, d): a, o = p if isinstance(p, tuple) else (p, 0.); return (a, o + d)

    def cuts(t, i):
        """What stands in row i: (place left, place right, kind)."""
        r = [(t.off(p, -w / 2), t.off(p, w / 2), 'aisle') for p, w, a, b in t.aisles if a <= i < b]
        r += [(t.off(d['at'], -d['w'] / 2 - t.wall), t.off(d['at'], d['w'] / 2 + t.wall), 'door') for d in t.doors if d['a'] <= i < d['b']]; r += [(p, q, 'gap') for p, q, a, b in t.gaps if a <= i < b]; r += [(p, q, 'bare') for p, q, a, b in t.bare if a <= i < b]; return r

    def row(t, i):
        """The row's pieces: (left, right, kind) as places."""
        e = (t.E[i] + t.E[i + 1]) / 2; f = lambda p: pos(t.c, p, e); lo, hi = f(t.s0), f(t.s1); C = sorted(((f(a), f(b), k, a, b) for a, b, k in t.cuts(i)), key=lambda q: q[0]); out = []; at, ap = lo, t.s0
        C = [q for q in C if q[1] > lo and q[0] < hi]
        for a, b, k, pa, pb in C:
            if a > at + 1e-6: out.append((ap, pa, 'tread'))
            if b > at: out.append((pa if a >= at - 1e-6 else ap, pb if b < hi else t.s1, k)); at, ap = max(at, b), pb if b < hi else t.s1
        if at < hi - 1e-6: out.append((ap, t.s1, 'tread'))
        return out

    def build(t, front=None):
        """dict tread, riser, step (aisle steps), and seats (n, 3, 4)."""
        c = t.c; O = dict(tread=[], riser=[], step=[]); seats = []; E, Y = t.E, t.Y
        for i in range(t.n):
            y = Y[i]; below = Y[i - 1] if i else (y if front is None else front); e0, e1 = E[i], E[i + 1]
            R = t.row(i)
            for z, (a, b, k) in enumerate(R):
                if k in ('door', 'gap'): continue
                kl, kr = [t.keep_end + (.05 if q is None else .1 if q == 'door' else 0.) for q in (R[z - 1][2] if z else None, R[z + 1][2] if z + 1 < len(R) else None)]      # clear of an end wall, of a doorway's wall
                f0, f1, g0, g1 = pos(c, a, e0), pos(c, b, e0), pos(c, a, e1), pos(c, b, e1); L = (f1 - f0) * c.sc((f0 + f1) / 2, e0); n = max(1, int(round(L / t.step))); u = np.linspace(0, 1, n + 1)
                F = c.P(f0 + (f1 - f0) * u, e0); B = c.P(g0 + (g1 - g0) * u, e1); m = 'step' if k == 'aisle' else 'tread'
                O[m].append(quads(v3(F[:-1], y), v3(F[1:], y), v3(B[1:], y), v3(B[:-1], y)))
                if y - below > .01: O['step' if k == 'aisle' else 'riser'].append(quads(v3(F[:-1], below), v3(F[1:], below), v3(F[1:], y), v3(F[:-1], y)))
                if k == 'aisle' and i + 1 < t.n:
                    up = Y[i + 1] - y; dr = [d for d in t.doors if d['a'] <= i + 1 < d['b'] and abs(pos(c, d['at'], e1) - (g0 + g1) / 2) * c.sc(g0, e1) < d['w'] / 2]
                    if dr: up = (dr[0].get('y', Y[dr[0]['a']]) - y) if dr[0]['a'] == i + 1 else 0.
                    m = max(0, int(math.ceil(up / .21 - .15)) - 1)
                    for q in range(1, m + 1):
                        h = y + up * q / (m + 1); d = .27 * (m + 1 - q); s = sweep(c, np.array([pos(c, a, e1 - d), pos(c, b, e1 - d)]), [(e1 - d, h - up / (m + 1)), (e1 - d, h), (e1 - d + .27, h)]); O['step'].append(s)
                if k == 'tread':
                    es = e1 - t.seat_back - (.08 if i == t.n - 1 else 0.); l, r = (max(pos(c, a, es + q) for q in (-.42, 0., .28)), min(pos(c, b, es + q) for q in (-.42, 0., .28)));      # the last row a hand clear of the wall behind it; where an end runs at a slant the pan's front corner is clear of it too
                    sc = c.sc((l + r) / 2, es); L = (r - l) * sc - kl - kr; n = int(L / t.seat_w + 1e-6)
                    if n >= 3:
                        w = L / n; S = l + (kl + w * (np.arange(n) + .5)) / sc; P = c.P(S, es); A = c.P(S - .2 / sc, es); Bq = c.P(S + .2 / sc, es); T = Bq - A; T /= np.hypot(*T.T)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
                        o = c.P(S, es + 1.) - P; N *= np.sign((N * o).sum(1))[:, None]; X = np.c_[N[:, 1], np.zeros(n), -N[:, 0]]; M = np.zeros((n, 3, 4)); M[:, :, 0] = X; M[:, 1, 1] = 1; M[:, 0, 2], M[:, 2, 2] = N[:, 0], N[:, 1]; M[:, 0, 3], M[:, 1, 3], M[:, 2, 3] = P[:, 0], y, P[:, 1]; seats.append(M)
        return {k: (np.concatenate(v) if v else np.zeros((0, 3, 3))) for k, v in O.items()}, (np.concatenate(seats) if seats else np.zeros((0, 3, 4)))

    def soffit(t, drop=None):
        """The underside, a straight slope under the rows, open where the doorways run through."""
        c = t.c; h = t.slab if drop is None else drop; lo, hi = pos(c, t.s0, t.E[0]), pos(c, t.s1, t.E[0]); R = []
        e = [t.E[0]]; 
        while e[-1] < t.E[-1] - 1e-6: e.append(min(t.E[-1], e[-1] + max(3.0, (t.E[-1] - t.E[0]) / 5)))
        cut = [(d, t.E[d['a']], t.through(d)) for d in t.doors]; e = sorted(set(np.round(e, 3)) | {round(x, 3) for _, a, b in cut for x in (a, min(b, t.E[-1]))})
        for e0, e1 in zip(e[:-1], e[1:]):
            m = (e0 + e1) / 2; g = [pos(c, t.s0, m)]; H = sorted([(pos(c, t.off(d['at'], -d['w'] / 2 - t.wall), m), pos(c, t.off(d['at'], d['w'] / 2 + t.wall), m)) for d, a, b in cut if a <= m <= b]); end = pos(c, t.s1, m); at = g[0]
            for a, b in H + [(end, end)]:
                if a > at:
                    f = lambda x, e_: pos(c, x, e_); S = grid(c, at, a, 3.2, m); F, B = v3(c.P(S, e0), t.line(e0) - h), v3(c.P(S, e1), t.line(e1) - h); R.append(quads(F[:-1], F[1:], B[1:], B[:-1]))
                at = max(at, b)
        return np.concatenate(R) if R else np.zeros((0, 3, 3))

    def through(t, d):
        """How far out the doorway's way runs before it is clear of the rake overhead."""
        y = d.get('y', t.Y[d['a']]) + t.clear + .12 + t.slab; k = np.interp(y, t.line(t.E), t.E); return float(k) if y < t.line(t.E[-1]) else t.E[-1]

    def door(t, d, par=.95, out=.0):
        """dict floor, side (walls with the sloping top beside the rows, and the wall over the opening), lintel: one doorway, open at both ends. d['open']: rows from a up whose walls are left out, the way across to the flights beside it."""
        c = t.c; a, b = d['a'], d['b']; y = d.get('y', t.Y[a]); e0, eb, e2 = t.E[a], t.E[b], max(t.through(d), t.E[b] + .3) + out; w = d['w'] / 2; p = d['at']; W = t.wall; ew = t.E[a + d.get('open', 0)]; R = dict(floor=[], side=[], lintel=[]); P = lambda o, e, h: v3(c.P(pos(c, t.off(p, o), e), e), h)[0]
        R['floor'].append(quads(*[P(o, e, y)[None] for o, e in ((-w - W, e0), (w + W, e0), (w + W, e2), (-w - W, e2))])); top = lambda e: t.line(e) + par
        if a > 0 and y - t.Y[a - 1] > .01: R['floor'].append(quads(*[P(o, e0, h)[None] for o, h in ((-w - W, t.Y[a - 1]), (w + W, t.Y[a - 1]), (w + W, y), (-w - W, y))]))      # the step up to its floor
        for q in (-1, 1):
            i, o = q * w, q * (w + W); f = top(ew) - .25
            for side, ys in ((i, 0), (o, 0)):
                R['side'].append(quads(P(side, ew, y - .3)[None], P(side, eb, y - .3)[None], P(side, eb, top(eb) - .1)[None], P(side, ew, f)[None]))
                R['side'].append(quads(P(side, eb, y - .3)[None], P(side, e2, y - .3)[None], P(side, e2, max(y + t.clear, t.line(e2) - t.slab))[None], P(side, eb, max(y + t.clear, t.line(eb) - t.slab))[None]))
            R['side'].append(quads(P(i, ew, f)[None], P(o, ew, f)[None], P(o, eb, top(eb) - .1)[None], P(i, eb, top(eb) - .1)[None])); R['side'].append(quads(P(i, ew, y - .3)[None], P(o, ew, y - .3)[None], P(o, ew, f)[None], P(i, ew, f)[None]))
        yl = y + t.clear; yt = top(eb) - .1; q = lambda e, h0, h1: quads(P(-w - W, e, h0)[None], P(w + W, e, h0)[None], P(w + W, e, h1)[None], P(-w - W, e, h1)[None])
        R['lintel'] += [q(eb, yl, yt), q(eb - W, yl, yt), quads(P(-w - W, eb - W, yt)[None], P(w + W, eb - W, yt)[None], P(w + W, eb, yt)[None], P(-w - W, eb, yt)[None])]
        R['lintel'].append(quads(P(-w - W, eb - W, yl)[None], P(w + W, eb - W, yl)[None], P(w + W, e2, yl)[None], P(-w - W, e2, yl)[None])); return {k: np.concatenate(v) for k, v in R.items()}

    def end(t, which, par=1.0, w=.2, r0=0, r1=None, base=None, out=1):
        """A solid end wall along the rake: base height (None: the underside), its top par above the rows."""
        c = t.c; p = t.s0 if which == 0 else t.s1; sg = -1 if which == 0 else 1; r1 = t.n if r1 is None else r1; es = t.E[r0:r1 + 1]; T = []; Q = lambda o, e, y: v3(c.P(pos(c, p, e) + sg * o / c.sc(pos(c, p, e), e), e), y)[0]
        lo = lambda e: (t.line(e) - t.slab) if base is None else base; hi = lambda e: t.line(e) + par
        for e0, e1 in zip(es[:-1], es[1:]):
            A = [[Q(o, e, y) for e, y in ((e0, lo(e0)), (e1, lo(e1)), (e1, hi(e1)), (e0, hi(e0)))] for o in (0, w)]
            for a in A: T.append(quads(*[np.array([x]) for x in a]))
            T.append(quads(*[np.array([x]) for x in (A[0][3], A[0][2], A[1][2], A[1][3])]))
        for e in (es[0], es[-1]): T.append(quads(*[np.array([x]) for x in (Q(0, e, lo(e)), Q(w, e, lo(e)), Q(w, e, hi(e)), Q(0, e, hi(e)))]))
        return np.concatenate(T)
