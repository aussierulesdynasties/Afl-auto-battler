"""The top deck under the Punt Road end's screen, the glass beside the screen, and the gap between it and the Shane Warne Stand.

Photo 03 (the end empty), its camera solved to 3 px on the centre square; photos 10 (2023) and 11 (2022) show the same. The
Olympic Stand's top deck runs straight on under the screen: two entrances half way up it, straight aisles, a few rows more
beside the screen's left. It ends at a raked wall square to its front, and there the ground is open down to the lower deck, up
to the Shane Warne Stand's own raked end: a glazed stair behind, two landings across, a white downpipe. White panes in dark
steel stand beside the screen, and on its right a glass wall runs out under its roof.

The rows keep the Olympic Stand's rise and depth, so they meet its own. e is metres along the screen's face from its middle
(positive towards the Shane Warne Stand), d metres out from the ground's centre, square to the face; heights as the model's.
"""
import math

import numpy as np

import warne_deck as wd

BC = 62.075                              # the way the screen faces
JOIN, WARNE = 54.25, 70.25               # the Olympic's last bearing drawn elsewhere; the Shane Warne Stand's end
END, WALL = 12.5, 0.25                   # this deck's end wall, its outer face and thickness (photo 03: every deck ends on this line)
D0, G, Z0, R = 108.93, 0.79, 14.49, 0.686   # rows: first edge, depth, first floor, rise (the Olympic Stand's)
N, TOP = 14, 20                          # rows under the screen; rows beside its left
FACE, FOOT = 123.83, 26.3                # the screen's face and its foot
SIDE = -13.72                            # the screen's left side
LAND = 7                                 # the row at the landings' level
LID = 11                                 # the row over an entrance's front
AISLES = (-11.4, 0.6)                    # the two aisles under the landings, their middles
DOORS = ((-14.05, 1.075), (-0.85, 1.05)) # the entrances: middle, half width
SIDEW, FL = 0.28, 1.00                   # the walls beside an entrance; the flights beside those
AW = 1.10                                # an aisle's width
OLDSTAIR = (53.55, 54.27)                # the Olympic's last stair, by bearing; under the landing its steps go
ROWS = ('tread_dark', 'tread_dark_riser')
_c, _s = math.cos(math.radians(BC)), math.sin(math.radians(BC))
z = lambda j: Z0 + R * j                 # a row's floor
back = lambda j: D0 + G * j              # its front edge
RK = R / G
nosing = lambda d: Z0 + RK * (d - D0)    # the line over the rows' edges


def P(e, d, h): return np.array([d * _s + e * _c, d * _c - e * _s, h])


def ed(p): return p[..., 0] * _c - p[..., 1] * _s, p[..., 0] * _s + p[..., 1] * _c


def at_b(b, d):
    """where bearing b meets the line d out: its e"""
    return d * math.tan(math.radians(b - BC))


def lap(e, d):
    """d of a row's line at e: on the Olympic's own curve at the join, straight from two metres on"""
    t = (e - first(d)) / 2.0
    return d - max(0.0, 1.0 - t) * (0.064 + 0.007 * (d - D0) / G) if t < 1 else d


def first(d):
    """e of a row's line at the join itself"""
    return at_b(JOIN, d - 0.064 - 0.007 * (d - D0) / G)


IN, OUT, LFT, RGT, UP, DN = (-_s, -_c, 0), (_s, _c, 0), (-_c, _s, 0), (_c, -_s, 0), (0, 0, 1.0), (0, 0, -1.0)


class Pen(wd.Pen):
    def __init__(s, mb): wd.Pen.__init__(s, mb, lambda p, uv: (p, uv))

    def box(s, e0, e1, d0, d1, h0, h1, m, top=None):
        a, b, c, d = (e0, d0), (e1, d0), (e1, d1), (e0, d1)
        for (p, q), n in (((a, b), IN), ((b, c), RGT), ((c, d), OUT), ((d, a), LFT)): s.q([P(*p, h0), P(*q, h0), P(*q, h1), P(*p, h1)], m, n)
        s.q([P(*a, h1), P(*b, h1), P(*c, h1), P(*d, h1)], top or m, UP); s.q([P(*a, h0), P(*b, h0), P(*c, h0), P(*d, h0)], m, DN)

    def slab(s, prof, e0, e1, m, edge=None):
        """a wall across e0..e1 whose outline is prof [(d, height)], drawn all round"""
        for e, n in ((e0, LFT), (e1, RGT)):
            c = np.mean(prof, 0)
            for (d0, h0), (d1, h1) in zip(prof, prof[1:] + prof[:1]): s.q([P(e, d0, h0), P(e, d1, h1), P(e, *c)], m, n)
        w = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(prof, prof[1:] + prof[:1]))
        for (d0, h0), (d1, h1) in zip(prof, prof[1:] + prof[:1]):
            n = np.array([(h1 - h0), -(d1 - d0)]) * (1 if w > 0 else -1); n = n[0] * np.array(OUT) + n[1] * np.array(UP)
            s.q([P(e0, d0, h0), P(e1, d0, h0), P(e1, d1, h1), P(e0, d1, h1)], edge or m, n)

    def both(s, p, m, uv=None): s.q(p, m, np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0])), uv); s.q(p, m, -np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0])), uv)


# ---- what stood there
GONE = {'conc_light', 'tread_dark', 'tread_dark_riser', 'aisle_light', 'mcc_rail_k', 'pon_dot', 'conc_grey', 'tier_rail', 'sw_conc', 'tread_light',
        'pon_box', 'sw_recess_lo', 'pon_wing', 'pon_door', 'pon_fascia', 'skylight', 'scr_frame', 'scr_dark', 'aisle_dark'}
LOWER = {'conc_light', 'tread_dark', 'tread_dark_riser', 'aisle_light', 'aisle_dark', 'tier_band', 'oly_suite', 'recess_soffit', 'tier_ribbon', 'tier_rail',
         'void_ceil', 'conc_grey', 'sw_conc', 'mcc_rail_k', 'mcc_bx_gl'}


def cut(p, uv, lim):
    """the part of a face on the near side of e = lim, with its picture places"""
    e = ed(np.array(p, float))[0] - lim; o, ou = [], []
    for i in range(len(p)):
        k = (i + 1) % len(p)
        if e[i] <= 0: o.append(tuple(p[i])); ou.append(uv[i] if uv else None)
        if (e[i] < 0) != (e[k] < 0) and abs(e[i] - e[k]) > 1e-9:
            t = e[i] / (e[i] - e[k]); o.append(tuple(np.add(p[i], t * np.subtract(p[k], p[i])))); ou.append(tuple(np.add(uv[i], t * np.subtract(uv[k], uv[i]))) if uv else None)
    return (o, ou if uv else None) if len(o) >= 3 else (None, None)


def drop(m, q):
    """the deck below under the screen stood 0.8 m over the Olympic Stand's, a step no photo shows: its points down on to that one's line"""
    q = q.copy(); h = q[:, 2]
    if m in ('oly_suite', 'conc_grey') and h.max() > 8.2: k = np.where(np.abs(h - 7.07) < 0.03, STEP, 0.0)           # the wall over its back walk: its foot
    elif m == 'void_ceil': k = np.where(h < 3.2, STEP, 0.0)
    elif m == 'tier_rail': k = h - np.where(h > 4.6, 4.39, 3.40)
    else: k = STEP
    q[:, 2] = h - k; return q


def meet(m, p):
    """its fronts and walls on to the Olympic Stand's at the join, over the first degree"""
    b = np.degrees(np.arctan2(p[:, 0], p[:, 1])) % 360; r = np.hypot(p[:, 0], p[:, 1]); k = np.clip(JOIN + 1.0 - b, 0, 1) * np.where((p[:, 2] > 12.5) & (r < 110.3), 0.36, -0.15)
    p = p.copy(); p[:, :2] *= ((r + k) / r)[:, None]; return p


STEP = 0.80
SHEETS = {'sw_conc', 'conc_grey', 'tier_rail'}


def clear(s):
    V = np.array(s.V, float).reshape(-1, 3); b = np.degrees(np.arctan2(V[:, 0], V[:, 1])) % 360; r = np.hypot(V[:, 0], V[:, 1]); keep = []; new = []; edge = []; n = [0, 0, 0, 0]
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        q = np.array(f); lo, hi, r0, r1, h0, h1 = b[q].min(), b[q].max(), r[q].min(), r[q].max(), V[q, 2].min(), V[q, 2].max()
        if hi < 53.4 or lo > 70.3 or r0 < 97: keep.append(i); continue
        if m == 'ne_gl' and 54.2 < lo and hi < 55.8: n[0] += 1; continue
        if m in ('scr_frame', 'skylight', 'sw_conc') and 54.2 < lo and hi < 55.8 and r0 > 99 and r1 < 124.45 and h0 > (1.9 if m == 'sw_conc' else 13.2) and h1 < 33.1: n[0] += 1; continue
        if m in SHEETS and hi - lo < 0.02 and (abs(lo - JOIN) < 0.02 or abs(lo - 55.75) < 0.02) and r1 < 126 and h0 > 1.9: n[0] += 1; continue
        if m in GONE and lo > 54.2 and hi < WARNE + 0.006 and r0 > 108.5 and r1 < 125.35 and h0 > 13.25 and h1 < 28.75 and hi - lo < 5:
            if not (lo > WARNE - 0.006 and m != 'conc_grey') and not (hi < JOIN + 0.005 and m in ROWS): n[0] += 1; continue
        if m in ('aisle_light', 'mcc_rail_k') and OLDSTAIR[0] < lo and hi < OLDSTAIR[1] and r1 < 116.4 and h0 > 14.4 and h1 < z(LAND) + 0.02: n[1] += 1; continue
        if m in LOWER and lo > JOIN - 0.02 and hi < WARNE + 0.02 and r0 > 98 and r1 < 126 and h0 > 2.85 and h1 < 13.95 and hi - lo < 6:
            p, uv = V[q], s.UV[i]; low = h0 < 7.2
            if m in ('aisle_light', 'mcc_rail_k') and lo > 68.3 and low: n[0] += 1; continue                      # the stair the end wall cuts
            if low: p = drop(m, p); n[3] += 1
            elif m in ('tier_ribbon', 'recess_soffit', 'oly_suite'): p = p.copy(); p[np.abs(p[:, 2] - 12.9) < 0.02, 2] = 12.6
            p = meet(m, p)
            if m in ('tier_ribbon', 'tier_band'): m, uv = 'tier_fascia', None
            p = [tuple(x) for x in p]
            if ed(np.array(p))[0].max() > END + 0.001: n[2] += 1; p, uv = cut(p, uv, END)
            if p:
                new.append((p, m, uv)); a = np.array(p); e, d = ed(a); on = e > END - 0.002
                if m in ROWS[:1] and np.ptp(a[:, 2]) < 0.01 and on.sum() == 2: edge.append((float(d[on].min()), float(d[on].max()), float(a[0, 2])))
            continue
        keep.append(i)
    s.F, s.M, s.UV = [s.F[i] for i in keep], [s.M[i] for i in keep], [s.UV[i] for i in keep]
    for p, m, uv in new: s.face(p, m, uv=uv)
    return n, sorted(edge)


# ---- the rows
def halls():
    """the entrances: (left, right) of the opening, of its walls, of the flights and of the landing"""
    out = []
    for c, w in DOORS:
        o = (c - w, c + w); a = (o[0] - SIDEW, o[1] + SIDEW); f = (a[0] - FL, a[1] + FL); out.append((o, a, f, (min(f[0], -99) if c < -10 else f[0] - 0.6, f[1] + 0.9)))
    return out


def ends(j):
    """a row's two ends: from the Olympic's join to the end wall, over the landing's level to the screen's side"""
    return at_b(JOIN, back(j) + 0.4), (END - WALL if j < N else SIDE - 0.12)


def split(a, b, holes):
    o = []
    for h0, h1 in sorted(holes):
        if h1 <= a or h0 >= b: continue
        if h0 > a + 1e-6: o.append((a, h0))
        a = max(a, h1)
    if a < b - 1e-6: o.append((a, b))
    return o


def knots(a, b): return [a] + [x for x in np.arange(math.floor(a) + 1.0, b, 1.0) if a + 0.15 < x < b - 0.15] + [b]


def rows(pen):
    H = halls()
    for j in range(TOP):
        a, b = first(back(j)), ends(j)[1]; a2 = first(back(j + 1)); holes = [w for _, w, _, _ in H] if LAND < j < LID else []
        for p, q in split(a, b, holes):
            K = knots(p, q)
            for u, v in zip(K, K[1:]):
                u2, v2 = (a2 if u == a else u), v; m = ROWS
                pen.q([P(u, lap(u, back(j)), z(j)), P(v, lap(v, back(j)), z(j)), P(v2, lap(v2, back(j + 1)), z(j)), P(u2, lap(u2, back(j + 1)), z(j))], m[0], UP, fit=True)
                if j: pen.q([P(u, lap(u, back(j)), z(j - 1)), P(v, lap(v, back(j)), z(j - 1)), P(v, lap(v, back(j)), z(j)), P(u, lap(u, back(j)), z(j))], m[1], IN, fit=True)
    # the walk behind the last row, under the screen, and the wall behind it
    e0, e1 = SIDE - 0.12, END - WALL; d = back(N)
    pen.q([P(e0, d, z(N)), P(e1, d, z(N)), P(e1, FACE + 0.02, z(N)), P(e0, FACE + 0.02, z(N))], 'conc_floor', UP); pen.q([P(e0, d, z(N - 1)), P(e1, d, z(N - 1)), P(e1, d, z(N)), P(e0, d, z(N))], ROWS[1], IN, fit=True)


def front(pen):
    """the deck's front: the board on the Olympic's line, its lip and the slope under it"""
    a = at_b(JOIN, 108.93); K = knots(a, END); f = lambda e: 108.78 + 0.15 * max(0.0, 1.0 - (e - a) / 2.0)
    for u, v in zip(K, K[1:]):
        L = lambda d, h: [P(u, f(u) + d, h), P(v, f(v) + d, h)]
        for (d0, h0), (d1, h1), m, n in (((0, 14.50), (0, 15.50), 'tier_rail', IN), ((0.09, 15.50), (0.09, 14.49), 'conc_light', OUT), ((0, 15.50), (0.09, 15.50), 'conc_light', UP), ((0, 13.79), (0, 14.50), 'conc_light', IN),
                                     ((0.09, 14.49), (0.15, 14.49), 'conc_light', UP)):
            (p0, p1), (q0, q1) = L(d0, h0), L(d1, h1); pen.q([p0, p1, q1, q0], m, n, uv=[(0, 0), (1, 0), (1, 1), (0, 1)] if m == 'tier_rail' else None)


def steps(pen, c, w, js, slant=0.0):
    """a straight aisle up the rows js, three risers to a row"""
    h = w / 2; cc = lambda d: c + slant * (d - 116.0)
    for j in js:
        for i in (1, 2):
            d0, d1 = back(j - 1) + G * i / 3, back(j - 1) + G * (i + 1) / 3; lo, hi = z(j - 1) + R * (i - 1) / 3, z(j - 1) + R * i / 3; e0, e1, e2, e3 = cc(d0) - h, cc(d0) + h, cc(d1) + h, cc(d1) - h
            pen.q([P(e0, d0, lo), P(e1, d0, lo), P(e1, d0, hi), P(e0, d0, hi)], 'conc_grey', IN); pen.q([P(e0, d0, hi), P(e1, d0, hi), P(e2, d1, hi), P(e3, d1, hi)], 'aisle_light', UP)
            for a, b, n in ((e0, e3, LFT), (e1, e2, RGT)): pen.q([P(a, d0, lo), P(b, back(j), lo), P(b, back(j), hi), P(a, d0, hi)], 'conc_grey', n)
        d = back(j) - 0.012; pen.q([P(cc(d) - h, d, z(j) - R / 3), P(cc(d) + h, d, z(j) - R / 3), P(cc(d) + h, d, z(j)), P(cc(d) - h, d, z(j))], 'conc_grey', IN)


def hoops(pen, e, js):
    """the dark handrail beside an aisle, a post at each second row"""
    a, b = js[0], js[-1]; p, q = (e, back(a) - 0.1, z(a - 1)), (e, back(b) + 0.2, z(b)); t = lambda d: nosing(d) + 0.86
    pen.bar(P(e, p[1], t(p[1])), P(e, q[1], t(q[1])), 0.045)
    for j in list(js)[::2] + [b]: d = back(j) + 0.2; pen.bar(P(e, d, z(j)), P(e, d, t(d)), 0.04)
    pen.bar(P(e, p[1], p[2]), P(e, p[1], t(p[1])), 0.045)


def rail(pen, pts, hs=(1.0, 0.66, 0.33), posts=True):
    for p, q in zip(pts, pts[1:]):
        for h in hs: pen.bar(P(p[0], p[1], p[2] + h), P(q[0], q[1], q[2] + h), 0.04)
    for p in pts if posts else ():
        pen.bar(P(*p), P(p[0], p[1], p[2] + hs[0]), 0.045)


def entrance(pen, h):
    (o0, o1), (a0, a1), (f0, f1), (l0, l1) = h; l0 = max(l0, at_b(OLDSTAIR[0], back(LAND) + 0.4)); zl = z(LAND); zt = z(LID); dm, dl = back(LAND + 1) + 0.0, back(LID)
    # the landing's kerb over row 6's seats, its rail, open at the aisle below
    c = min(AISLES, key=lambda x: abs(x - 0.5 * (o0 + o1))); g0, g1 = c - AW / 2, c + AW / 2; d = back(LAND) + 0.02
    for u, v in ((l0, g0), (g1, l1)):
        pen.box(u, v, d, d + 0.12, zl - 0.02, zl + 0.12, 'conc_light'); k = max(1, round((v - u) / 1.3)); rail(pen, [(u + (v - u) * i / k, d + 0.06, zl + 0.12) for i in range(k + 1)], (0.95, 0.62, 0.30))
    # its floor in to the entrance, the walls beside it, dark beyond
    pen.q([P(o0, dm - 0.01, zl + 0.004), P(o1, dm - 0.01, zl + 0.004), P(o1, dl + 3.0, zl + 0.004), P(o0, dl + 3.0, zl + 0.004)], 'conc_floor', UP)
    top = lambda x: min(nosing(x) + 0.78, zt + 0.02)
    k = [dm] + [x for x in (dm + 0.6, dm + 1.2, dl - 0.25)] + [dl + 0.02]
    for (i, o, n) in ((o0, a0, LFT), (o1, a1, RGT)):
        m = np.negative(n)
        pen.q([P(i, dm, zl), P(o, dm, zl), P(o, dm, top(dm)), P(i, dm, top(dm))], 'conc_grey', IN)
        for x, y in zip(k, k[1:]):
            pen.q([P(o, x, zl - 0.1), P(o, y, zl - 0.1), P(o, y, top(y)), P(o, x, top(x))], 'conc_grey', n); pen.q([P(i, x, zl - 0.1), P(i, y, zl - 0.1), P(i, y, top(y)), P(i, x, top(x))], 'conc_grey', m)
            pen.q([P(i, x, top(x)), P(o, x, top(x)), P(o, y, top(y)), P(i, y, top(y))], 'conc_light', UP)
        pen.q([P(i, dl, zl - 0.1), P(i, dl + 3.0, zl - 0.1), P(i, dl + 3.0, zt - 0.3), P(i, dl, zt - 0.3)], 'vom_wing', m)
        r0 = [(0.5 * (i + o), x, top(x)) for x in (dm + 0.1, dl - 0.1)]; rail(pen, r0, (0.42,))
    pen.q([P(o0, dl + 3.0, zl - 0.1), P(o1, dl + 3.0, zl - 0.1), P(o1, dl + 3.0, zt), P(o0, dl + 3.0, zt)], 'sw_fascia3', IN)
    pen.q([P(o0, dl, zt - 0.32), P(o1, dl, zt - 0.32), P(o1, dl + 3.0, zt - 0.32), P(o0, dl + 3.0, zt - 0.32)], 'vom_wing', DN)
    # the lid's front and the red panel on it
    pen.q([P(a0, dl, zt - 0.32), P(a1, dl, zt - 0.32), P(a1, dl, zt), P(a0, dl, zt)], 'conc_grey', IN)
    s0, s1, h0, h1, f = o0 - 0.02, o1 + 0.02, zt - 0.36, zt + 0.42, dl - 0.05
    pen.q([P(s0, f, h0), P(s1, f, h0), P(s1, f, h1), P(s0, f, h1)], 'sw_exit_sign', IN, uv=[(0, 0), (1, 0), (1, 1), (0, 1)]); pen.box(s0, s1, f + 0.005, f + 0.05, h0, h1, 'conc_grey')
    rail(pen, [(a0, dl + 0.12, zt), (0.5 * (a0 + a1), dl + 0.12, zt), (a1, dl + 0.12, zt)], (1.05, 0.70, 0.36))


def deck(pen):
    H = halls(); rows(pen); front(pen)
    for c in AISLES: steps(pen, c, AW, range(1, LAND + 1)); hoops(pen, c + AW / 2 + 0.04, range(1, LAND + 1))
    for h in H: entrance(pen, h)
    # the flights beside the entrances, on up to the walk; the left one beside the Olympic's own stair
    for (o, a, f, l) in H:
        if f[0] > -14: steps(pen, 0.5 * (f[0] + a[0]), FL - 0.06, range(LAND + 1, N + 1)); hoops(pen, f[0] - 0.02, range(LAND + 1, N))
        steps(pen, 0.5 * (f[1] + a[1]), FL - 0.06, range(LAND + 1, N + 1)); hoops(pen, f[1] + 0.02, range(LAND + 1, N))
    # the stair beside the end wall
    e = END - WALL - 0.55; steps(pen, e, 1.02, range(1, N + 1))
    for j in range(0, N, 1): pen.bar(P(e - 0.60, back(j) + 0.45, z(j)), P(e - 0.60, back(j) + 0.45, z(j) + 0.92), 0.045)
    # the end wall: straight on top, a metre over the rows, closed under them
    d0, d1 = 108.70, back(N); top = lambda d: nosing(d) + 0.98
    pen.slab([(d0, 13.4), (d1, z(N) - 2.3), (FACE + 0.6, z(N) - 0.6), (FACE + 0.6, z(N) + 0.95), (d1 + 0.1, z(N) + 0.95), (D0, top(D0)), (d0, top(D0))], END - WALL, END, 'conc_light')
    # the rows beside the screen's left: the raked wall on their right, the wall behind them
    w0, w1 = SIDE - 0.12, SIDE + 0.12; da = back(N) - 0.1; db = back(TOP); t2 = lambda d: nosing(d) + 0.85
    pen.slab([(da, z(N - 1)), (db, z(N - 1)), (db + 0.2, t2(db)), (da, t2(da))], w0, w1, 'conc_light')
    pen.box(at_b(JOIN, db) - 0.05, w1, db, db + 0.2, z(N), t2(db), 'conc_light')
    # the doors at each end of the wall under the screen
    for c in (-12.0, 11.5): pen.box(c - 0.5, c + 0.5, FACE - 0.06, FACE, z(N), z(N) + 2.05, 'scr_dark'); pen.box(c + 0.30, c + 0.36, FACE - 0.12, FACE - 0.06, z(N) + 0.95, z(N) + 1.10, 'steel_galv')


def olympic_end(pen):
    """over those rows the Olympic's own go on to its back wall: their raked end"""
    n = 8; r0, r1 = 126.02, 132.10; bp = lambda r, h, o=0.0: np.array(wd.xyz(JOIN + math.degrees(o / r), r, h)); nl, nr = (-math.cos(math.radians(JOIN)), math.sin(math.radians(JOIN)), 0), (math.cos(math.radians(JOIN)), -math.sin(math.radians(JOIN)), 0)
    zt = lambda r: Z0 + RK * (r - 109.89)
    for i in range(n):
        a, b = r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n
        for o, m in ((0.0, nl), (0.22, nr)): pen.q([bp(a, zt(a) - 3.0, o), bp(b, zt(b) - 3.0, o), bp(b, zt(b) + 0.9, o), bp(a, zt(a) + 0.9, o)], 'conc_light', m)
        pen.q([bp(a, zt(a) + 0.9), bp(b, zt(b) + 0.9), bp(b, zt(b) + 0.9, 0.22), bp(a, zt(a) + 0.9, 0.22)], 'conc_light', UP)


# ---- the gap
def gap(pen, edge):
    e1 = lambda d: at_b(WARNE, d) + 0.05
    # the lower deck's end: a raked wall on its own rows' ends, closed under them; the boxes over it shut on the same line
    if edge:
        f, l = edge[0], edge[-1]; k = (l[2] - f[2]) / (l[0] - f[0]); t = lambda d: f[2] + k * (d - f[0]) + 0.92
        for d0, d1, h in edge: pen.box(END - 0.02, END + 0.16, d0, d1 + 0.001, h - 0.75, t(0.5 * (d0 + d1)), 'conc_grey')
        pen.slab([(f[0] - 0.12, 2.3), (l[1], h - 1.2), (l[1], t(l[1])), (f[0] - 0.12, t(f[0]))], END + 0.16, END + 0.24, 'conc_light')
        print('PUNT_END: lower deck ends on %d rows, d %.2f-%.2f z %.2f-%.2f' % (len(edge), f[0], l[1], f[2], l[2]))
    pen.slab([(112.6, 6.1), (FACE, 6.1), (FACE, 21.9), (back(N), z(N) - 2.35), (109.0, 13.45), (109.0, 12.55), (112.6, 12.55)], END - 0.2, END, 'conc_grey')
    # across the gap: a landing at the lower deck's back, one at the boxes' level; behind them concrete, over it the glazed stair
    for d, h0, h1 in ((113.0, 6.25, 7.35), (112.2, 12.15, 14.0)):
        pen.box(END, e1(d) + 0.1, d, d + 0.22, h0, h1, 'conc_light'); pen.box(END, e1(d) + 0.4, d + 0.22, d + 3.2, h0, h0 + 0.25, 'conc_grey')
    db = 120.4; pen.q([P(END, db, 3.9), P(e1(db), db, 3.9), P(e1(db), db, 17.0), P(END, db, 17.0)], 'conc_grey', IN)
    pen.q([P(END, 109.5, 3.95), P(e1(109.5), 109.5, 3.95), P(e1(db), db, 3.95), P(END, db, 3.95)], 'conc_floor', UP); pen.q([P(END, db, 17.0), P(e1(db), db, 17.0), P(e1(FACE), FACE, 17.0), P(END, FACE, 17.0)], 'conc_floor', UP)
    d = FACE - 0.25; pen.q([P(END, d, 17.0), P(e1(d), d, 17.0), P(e1(d), d, FOOT), P(END, d, FOOT)], 'scr_frame', IN)
    panes(pen, (13.15, 15.05), d - 0.03, [18.0 + 1.05 * i for i in range(7)], 0.07)
    pen.box(END, 15.6, d - 0.35, d, 24.5, 24.85, 'scr_dark')
    # the white downpipe beside the Shane Warne Stand's end
    c = P(e1(111.6) - 0.62, 111.6, 0); pen.mb.cyl((c[0], c[1]), 0.10, 7.9, 15.6, 'steel_white', n=10)


def warne_wall(pen):
    """the Shane Warne Stand's top deck ends in a raked wall: pale and straight on top, stepped and dark under its rows"""
    d = wd.TOP; Rr = [float(d.r(WARNE, j)) for j in range(wd.N + 1)]; Rr[0] = float(wd.rail3(WARNE)) + 0.02; zz = lambda j: wd.T0 + wd.R * j; bp = lambda r, h, o: np.array(wd.xyz(WARNE + math.degrees(o / r), r, h))
    b = math.radians(WARNE); nl, nr = (-math.cos(b), math.sin(b), 0), (math.cos(b), -math.sin(b), 0); k = wd.R / ((Rr[-1] - Rr[1]) / (wd.N - 1)); top = lambda r: wd.T0 + k * (r - Rr[1]) + wd.R + 0.92; pale = lambda r: top(r) - 1.0
    for j in range(wd.N):
        a, c, f = Rr[j], Rr[j + 1], zz(j) - 0.62
        pen.q([bp(a, f, -0.03), bp(c, f, -0.03), bp(c, pale(c), -0.03), bp(a, pale(a), -0.03)], 'sw_conc', nl); pen.q([bp(a, f, -0.03), bp(c, f, -0.03), bp(c, f, 0.5), bp(a, f, 0.5)], 'sw_conc', DN)
        pen.q([bp(c, f, -0.03), bp(c, f, 0.5), bp(c, f + wd.R, 0.5), bp(c, f + wd.R, -0.03)], 'sw_conc', FLD_W)
        for o, n in ((-0.10, nl), (0.10, nr)): pen.q([bp(a, pale(a), o), bp(c, pale(c), o), bp(c, top(c), o), bp(a, top(a), o)], 'conc_light', n)
        pen.q([bp(a, top(a), -0.10), bp(c, top(c), -0.10), bp(c, top(c), 0.10), bp(a, top(a), 0.10)], 'conc_light', UP); pen.q([bp(a, pale(a), -0.10), bp(c, pale(c), -0.10), bp(c, pale(c), 0.0), bp(a, pale(a), 0.0)], 'conc_light', DN)
    a = Rr[0]; pen.q([bp(a, pale(a), -0.10), bp(a, pale(a), 0.10), bp(a, top(a), 0.10), bp(a, top(a), -0.10)], 'conc_light', FLD_W)


FLD_W = wd.FLD(WARNE)


# ---- the glass
def panes(pen, cols, d, hs, w=0.10, line=None, m='ne_gl', fr='scr_frame'):
    """white panes in dark steel: cols across (e, or along line), hs their level bars"""
    at = line or (lambda x, h: P(x, d, h))
    for a, b in zip(cols, cols[1:]):
        for lo, hi in zip(hs, hs[1:]):
            q = [at(a, lo), at(b, lo), at(b, hi), at(a, hi)]; pen.both(q, m, [(0, 0), (1, 0), (1, 1), (0, 1)])
    for i, x in enumerate(cols): pen.bar(at(x, hs[0]), at(x, hs[-1]), w * (1.8 if i in (0, len(cols) - 1) else 1), fr)
    for i, h in enumerate(hs): pen.bar(at(cols[0], h), at(cols[-1], h), w * (1.5 if i in (0, len(hs) - 1) else 1), fr)


def glass(pen, zu):
    """beside the screen's face, up to its roof's underside zu"""
    lv = lambda a, b, n: [a + (b - a) * i / n for i in range(n + 1)]; d = FACE - 0.02
    panes(pen, (13.80, 15.12), d, lv(32.4, zu, 7), 0.12); panes(pen, (13.80, 14.50, 15.12), d, lv(FOOT, 31.2, 4), 0.10); pen.box(13.72, 15.2, d - 0.02, d + 0.2, 31.2, 32.4, 'scr_frame'); pen.box(13.72, 15.2, d - 0.02, d + 0.2, 24.7, FOOT, 'scr_frame')
    a, b = (15.2, FACE), (14.05, 109.9); L = math.dist(a, b); on = lambda t, h: P(a[0] + (b[0] - a[0]) * t / L, a[1] + (b[1] - a[1]) * t / L, h)   # the glass wall out under the roof's edge
    panes(pen, (0.0, 0.9, 3.9, 6.9, 9.9, 12.9, L), 0, lv(32.9, zu, 7), 0.13, on)
    db = back(TOP) + 0.1; e0 = at_b(JOIN, db) + 0.25; t = nosing(back(TOP)) + 0.85
    panes(pen, (e0, SIDE - 0.05), db, lv(t, zu, 10), 0.12)
    ln = lambda r, h: np.array(wd.xyz(JOIN + math.degrees(0.11 / r), r, max(h, Z0 + RK * (r - 109.89) + 0.9)))     # and over the Olympic's raked end
    r0, r1 = 126.2, 132.0; C = lv(r0, r1, 3); hs = lv(28.4, 38.6, 8)
    for u, v in zip(C, C[1:]):
        for lo, hi in zip(hs, hs[1:]):
            q = [ln(u, lo), ln(v, lo), ln(v, hi), ln(u, hi)]
            if q[3][2] - q[0][2] > 0.02 or q[2][2] - q[1][2] > 0.02: pen.both(q, 'ne_gl', [(0, 0), (1, 0), (1, 1), (0, 1)])
    for u in C: pen.bar(ln(u, 0), ln(u, hs[-1]), 0.16, 'scr_frame')
    for h in hs[1:]:
        if h > ln(r0, 0)[2]: pen.bar(ln(r0, h), ln(min(r1, 109.89 + (h - 0.9 - Z0) / RK), h), 0.09, 'scr_frame')


EDGE = []


def dark(s):
    """the right tower's front, where the gap's own wall stands now; behind it and the lower panes dark steel, not a pale ceiling"""
    V = np.array(s.V, float).reshape(-1, 3); k = []; n = 0
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        if m in ('scr_frame', 'scr_glass', 'scr_louvre', 'box_glass', 'roof_soffit_s3'):
            p = V[f]; b = np.degrees(np.arctan2(p[:, 0], p[:, 1])) % 360; r = np.hypot(p[:, 0], p[:, 1])
            if m == 'roof_soffit_s3':
                if b.min() > 66 and b.max() < WARNE + 0.01 and p[:, 2].max() < 30.1: s.M[i] = 'scr_dark'; n += 1
            elif s.name == 'screens' and b.min() > 68.39 and b.max() < WARNE + 0.01 and r.max() < 124.5 and p[:, 2].min() > -4.3: n += 1; continue
        k.append(i)
    s.F, s.M, s.UV = [s.F[i] for i in k], [s.M[i] for i in k], [s.UV[i] for i in k]
    if n: print('PUNT_END: %s, %d faces of the right tower and behind it' % (s.name, n))


def pre_build(s):
    dark(s)
    if s.name == 'screens': glass(Pen(s), ZU[0]); return
    if s.name not in ('bowl', 'h11_hoops') and not s.name.startswith('bowl'): return
    n, edge = clear(s); print('PUNT_END: %s, %d old faces taken away, %d of the stair under the landing, %d cut at the end wall, %d of the deck below lowered on to the line beside it' % (s.name, *n))
    if s.name != 'bowl': return
    pen = Pen(s); deck(pen); olympic_end(pen); gap(pen, edge); warne_wall(pen); print('PUNT_END: %d faces drawn' % pen.k)


ZU = [41.55]


def register(zu):
    import mb as _m
    ZU[0] = zu
    if pre_build not in _m.PRE_BUILD: _m.PRE_BUILD.append(pre_build)
