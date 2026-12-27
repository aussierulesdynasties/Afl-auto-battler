"""The top deck under the Punt Road end's screen, the glass beside the screen, and the gap between it and the Shane Warne Stand.

Photo 03 (the end empty), its camera solved to 3 px on the centre square; photos 10 (2023) and 11 (2022) show the same. The
Olympic Stand's top deck runs on under the screen, its rows on the same curve: square to the Olympic's own at the join, turned
to face as the screen does by the far end (Google Earth, straight down, January 2026), every aisle square to its rows. The
Olympic's last stair stands on the first of them. Two entrances half way up: over the first the back row runs through, over the
second a crossing, and one way up through the back row; six rows more, five chairs each, beside the screen's left. It ends at a
raked wall square to its front, and there the ground is open down to the lower deck, up to the Shane Warne Stand's own raked
end, a line square to the screen: a glazed stair behind, two landings across, a white downpipe. White panes in dark steel stand
beside the screen, and on its right a glass wall runs out under its roof, on the edge of the Shane Warne Stand's, which comes up
to the screen.

The rows keep the Olympic Stand's rise and depth, so they meet its own. On the deck e is metres along its front row and d
metres back, square to the row; from e = 2 on, and everywhere for F(), those are metres along the screen's face from its middle
(positive towards the Shane Warne Stand) and out from the ground's centre, square to the face. Heights as the model's.
"""
import math

import numpy as np

import warne_deck as wd

BC = 62.075                              # the way the screen faces
JOIN, WARNE = 54.25, 70.25               # the Olympic's last bearing drawn elsewhere; the Shane Warne Stand's end
END, WALL = 12.5, 0.25                   # this deck's end wall, its outer face and thickness (photo 03: every deck ends on this line)
G, Z0, R = 0.79, 14.49, 0.686            # rows: depth, first floor, rise (the Olympic Stand's)
OLY, HOLD, TURN = 109.89, 6.0, 28.36     # the radius of the Olympic's first row at the join; the rows run straight on from it for HOLD metres, and face as the screen does after TURN
N, TOP = 14, 20                          # rows under the screen; rows beside its left
FACE, FOOT = 123.83, 26.3                # the screen's face and its foot
SIDE, EDGE_R = -13.72, 12.95            # the housing's left side; its right edge beside the panes
LAND = 7                                 # the row at the landings' level
LID = 12                                 # the row over an entrance's front
AISLES = (-11.65, 1.35)                  # the two aisles under the landings, their middles
ST = (-15.35, -14.25)                    # the Olympic's last stair, from the landing to the top of its deck
DOORS = ((-13.60, -11.40), (-0.05, 1.98))   # the entrances' openings
SIDEW = 0.22                             # the walls beside an entrance
FLIGHTS = ((None, -9.88), (-1.15, 3.45)) # how far the flights beside those run; the first's left one is that stair
LANDS = ((-15.70, -8.20), (-1.24, 3.45)) # the landings
PASS = (0.19, 1.27)                      # the way up through the back row from the crossing over the second entrance
SW = (-11.95, -11.71)                    # the raked wall beside the few rows left of the screen
AW = 1.20                                # an aisle's width
RIMS = 28                                # the Olympic's rows
OLDSTAIR = (53.50, 54.35)                # that stair as it stood, by bearing
ROWS = ('tread_dark', 'tread_dark_riser')
_c, _s = math.cos(math.radians(BC)), math.sin(math.radians(BC))
_t0 = math.radians(BC - JOIN); _S = np.linspace(0.0, TURN, 2837); _way = lambda s: _t0 * np.clip((TURN - s) / (TURN - HOLD), 0.0, 1.0); _T = _way(0.5 * (_S[1:] + _S[:-1]))
_E = -OLY * math.sin(_t0) + np.r_[0, np.cumsum(np.cos(_T) * np.diff(_S))]; _D = OLY * math.cos(_t0) + np.r_[0, np.cumsum(np.sin(_T) * np.diff(_S))]
E0, D0 = float(_E[-1]) - TURN, float(_D[-1])   # the join's e, and the first row's edge where the rows face as the screen does
z = lambda j: Z0 + R * j                 # a row's floor
back = lambda j: D0 + G * j              # its front edge
RK = R / G
nosing = lambda d: Z0 + RK * (d - D0)    # the line over the rows' edges


def F(e, d, h): return np.array([d * _s + e * _c, d * _c - e * _s, h])


def on(e, d):
    """(along, out) on the screen's own axes of the spot e along the deck's rows, d back"""
    s = e - E0
    if s >= TURN: return e, d
    t = float(_way(s)); a, b = (_E[0] + s * math.cos(_t0), _D[0] + s * math.sin(_t0)) if s < 0 else (float(np.interp(s, _S, _E)), float(np.interp(s, _S, _D)))
    return a - (d - D0) * math.sin(t), b + (d - D0) * math.cos(t)


def P(e, d, h): return F(*on(e, d), h)


def along(x, d):
    """the e at which the row's line d back crosses x on the screen's axes"""
    lo, hi = E0 - 4.0, END + 1.0
    for _ in range(40): m = 0.5 * (lo + hi); lo, hi = (m, hi) if on(m, d)[0] < x else (lo, m)
    return lo


def to(e, out):
    """the d at which the line e, square to the rows, stands out metres from the ground's centre"""
    a, b = on(e, D0)[1], on(e, D0 + 1.0)[1]; return D0 + (out - a) / (b - a)


def ed(p): return p[..., 0] * _c - p[..., 1] * _s, p[..., 0] * _s + p[..., 1] * _c


def at_b(b, d):
    """where bearing b meets the line d out: its e"""
    return d * math.tan(math.radians(b - BC))


def by(b, d):
    """the e of bearing b on the Olympic Stand's side of the join, on the row's line d back"""
    return E0 - math.radians(JOIN - b) * (OLY + d - D0)


IN, OUT, LFT, RGT, UP, DN = (-_s, -_c, 0), (_s, _c, 0), (-_c, _s, 0), (_c, -_s, 0), (0, 0, 1.0), (0, 0, -1.0)


class Pen(wd.Pen):
    def __init__(s, mb): wd.Pen.__init__(s, mb, lambda p, uv: (p, uv))
    at = staticmethod(lambda e, d, h: P(e, d, h))   # flat(): the same on the screen's own axes

    def flat(s): o = Pen(s.mb); o.at = F; return o

    def box(s, e0, e1, d0, d1, h0, h1, m, top=None):
        a, b, c, d = (e0, d0), (e1, d0), (e1, d1), (e0, d1)
        for (p, q), n in (((a, b), IN), ((b, c), RGT), ((c, d), OUT), ((d, a), LFT)): s.q([s.at(*p, h0), s.at(*q, h0), s.at(*q, h1), s.at(*p, h1)], m, n)
        s.q([s.at(*a, h1), s.at(*b, h1), s.at(*c, h1), s.at(*d, h1)], top or m, UP); s.q([s.at(*a, h0), s.at(*b, h0), s.at(*c, h0), s.at(*d, h0)], m, DN)

    def slab(s, prof, e0, e1, m, edge=None):
        """a wall across e0..e1 whose outline is prof [(d, height)], drawn all round"""
        for e, n in ((e0, LFT), (e1, RGT)):
            c = np.mean(prof, 0)
            for (d0, h0), (d1, h1) in zip(prof, prof[1:] + prof[:1]): s.q([s.at(e, d0, h0), s.at(e, d1, h1), s.at(e, *c)], m, n)
        w = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(prof, prof[1:] + prof[:1]))
        for (d0, h0), (d1, h1) in zip(prof, prof[1:] + prof[:1]):
            n = np.array([(h1 - h0), -(d1 - d0)]) * (1 if w > 0 else -1); n = n[0] * np.array(OUT) + n[1] * np.array(UP)
            s.q([s.at(e0, d0, h0), s.at(e1, d0, h0), s.at(e1, d1, h1), s.at(e0, d1, h1)], edge or m, n)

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
    if m == 'oly_suite': h[np.abs(h - 12.9) < 0.02] = 12.6
    if m in ('oly_suite', 'conc_grey') and h.max() > 8.2: k = np.where(np.abs(h - 7.07) < 0.03, STEP, 0.0)           # the wall over its back walk: its foot
    elif m == 'void_ceil': k = np.where(h < 3.2, STEP, 0.0)
    elif m == 'tier_rail': k = h - np.where(h > 4.6, 4.39, 3.40)
    else: k = STEP
    q[:, 2] = h - k; return q


def meet(m, p):
    """its fronts and walls on to the Olympic Stand's at the join, over the first degree"""
    b = np.degrees(np.arctan2(p[:, 0], p[:, 1])) % 360; r = np.hypot(p[:, 0], p[:, 1]); k = np.clip(JOIN + 1.0 - b, 0, 1) * np.where((p[:, 2] > 12.5) & (r < 110.3), 0.36, -0.15)
    p = p.copy(); p[:, :2] *= ((r + k) / r)[:, None]; return p


def bands(m, p, uv):
    """the picture on the dark band and on the boxes under it, at the places it has on the Olympic Stand's side of the join"""
    a = np.asarray(p, float); b = np.degrees(np.arctan2(a[:, 0], a[:, 1])) % 360; h = a[:, 2]
    if m == 'tier_fascia' and h.min() > 12.55 and h.max() < 13.85: return [(12.809 + 0.236 * (x - JOIN), 0.62 * (y - 12.6) / 1.2) for x, y in zip(b, h)]
    if m == 'oly_suite' and h.min() < 6.4 and h.max() > 12.5: return [(x / 14.2, min(1.0, max(0.0, (y - 6.29) / 6.31))) for x, y in zip(b, h)]
    return uv


def shut(new, at=55.75):
    """the pieces either side of that bearing were drawn 10 cm apart, daylight between them: the near side's points on to the far side's"""
    B = lambda p: np.degrees(np.arctan2(p[0], p[1])) % 360; far = {}
    for p, m, _ in new:
        if min(map(B, p)) > at - 0.01:
            for q in p:
                if abs(B(q) - at) < 0.01: far.setdefault((m, round(q[2], 1)), []).append(math.hypot(q[0], q[1]))
    out = []; n = 0
    for p, m, uv in new:
        if max(map(B, p)) < at + 0.01:
            o = []
            for q in p:
                r = math.hypot(q[0], q[1]); c = [x for x in far.get((m, round(q[2], 1)), ()) if 0.005 < abs(x - r) < 0.3] if abs(B(q) - at) < 0.01 else []
                if c: k = min(c, key=lambda x: abs(x - r)) / r; q = (q[0] * k, q[1] * k, q[2]); n += 1
                o.append(q)
            p = o
        out.append((p, m, uv))
    print('PUNT_END: %d points of the bands below brought together' % n); return out


STEP = 0.80
LIP = 14.28                              # the board's grey foot; dark straight under it (photo 03)
BAND_END = 11.55                         # where the dark band under the deck's front ends (photo 03: a metre short of the end wall)
SHEETS = {'sw_conc', 'conc_grey', 'tier_rail'}


def pe_e(p): return ed(p)[0]


EASE, LATE = 45.99, 0.75                  # the glass storey's picture runs this many degrees late up to the join: caught up from here on, so no post is cut there


def clear(s):
    V = np.array(s.V, float).reshape(-1, 3); b = np.degrees(np.arctan2(V[:, 0], V[:, 1])) % 360; r = np.hypot(V[:, 0], V[:, 1]); keep = []; new = []; edge = []; n = [0, 0, 0, 0]
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        q = np.array(f); lo, hi, r0, r1, h0, h1 = b[q].min(), b[q].max(), r[q].min(), r[q].max(), V[q, 2].min(), V[q, 2].max()
        if m == 'oly_suite' and lo > EASE and hi < JOIN + 0.01 and s.UV[i] is not None: s.UV[i] = [(u + LATE * (x - EASE) / (JOIN - EASE) / 14.2, w) for (u, w), x in zip(s.UV[i], b[q])]
        if hi < 53.4 or lo > 70.3 or r0 < 97: keep.append(i); continue
        if m == 'ne_gl' and 54.2 < lo and hi < 55.8: n[0] += 1; continue
        if m == 'sw_recess_glz' and lo > 70.2 and hi < 71.1 and h0 > 12.1 and h1 < 13.55: n[0] += 1; continue      # the slanted end of that glass: gap() draws it square
        if m in ('scr_frame', 'skylight', 'sw_conc') and 54.2 < lo and hi < 55.8 and r0 > 99 and r1 < 124.45 and h0 > (1.9 if m == 'sw_conc' else 13.2) and h1 < 33.1: n[0] += 1; continue
        if m in SHEETS and hi - lo < 0.02 and (abs(lo - JOIN) < 0.02 or abs(lo - 55.75) < 0.02) and r1 < 126 and h0 > 1.9: n[0] += 1; continue
        if m in GONE and lo > 54.2 and hi < WARNE + 0.006 and r0 > 108.5 and r1 < 125.35 and h0 > 13.25 and h1 < 28.75 and hi - lo < 5:
            if not (lo > WARNE - 0.006 and m != 'conc_grey') and not (hi < JOIN + 0.005 and m in ROWS): n[0] += 1; continue
        if m in ('aisle_light', 'mcc_rail_k') and OLDSTAIR[0] < lo and hi < OLDSTAIR[1] and 109.5 < r0 and r1 < 133 and h0 > 14.4 and h1 < 34.8: n[1] += 1; continue
        if m == 'conc_grey' and 69.9 < lo and hi < 70.02 and r0 > 109.5 and r1 < 124 and h0 > 13.2 and h1 < 28: n[0] += 1; continue
        if m in ('conc_grey', 'conc_light') and lo > WARNE - 0.012 and hi < WARNE + 0.015 and hi - lo < 0.01 and r0 > 109.6 and r1 < 131.6 and h0 > 12.1 and h1 < 29.0: n[0] += 1; continue   # the closing wall of the Shane Warne Stand's older top deck
        if m in ('scr_fascia', 'scr_dark') and r0 > 123.5 and r1 < 133 and h0 > 20.7 and h1 < 30.1 and pe_e(V[q]).min() > 15.0: n[0] += 1; continue      # the older bank's back wall past the glazed stair, over that stand's end
        if m in LOWER and lo > JOIN - 0.02 and hi < WARNE + 0.02 and r0 > 98 and r1 < 126 and h0 > 2.85 and h1 < 13.95 and hi - lo < 6:
            p, uv = V[q], s.UV[i]; low = h0 < 7.2
            if m in ('aisle_light', 'mcc_rail_k') and lo > 68.3 and low: n[0] += 1; continue                      # the stair the end wall cuts
            if low: p = drop(m, p); n[3] += 1
            elif m in ('tier_ribbon', 'recess_soffit', 'oly_suite'): p = p.copy(); p[np.abs(p[:, 2] - 12.9) < 0.02, 2] = 12.6
            p = meet(m, p)
            if m in ('tier_ribbon', 'tier_band'): m, uv = 'tier_fascia', None
            p = [tuple(x) for x in p]; uv = bands(m, p, uv); lim = BAND_END if m == 'tier_fascia' and p[0][2] > 12.5 else END
            if ed(np.array(p))[0].max() > lim + 0.001: n[2] += 1; p, uv = cut(p, uv, lim)
            if p:
                new.append((p, m, uv)); t = [q for q in p if m == 'tier_fascia' and abs(q[2] - 13.8) < 0.01]
                if len(t) == 2: o = [(q[0] * (1 + 2.4 / math.hypot(q[0], q[1])), q[1] * (1 + 2.4 / math.hypot(q[0], q[1])), 13.785) for q in t]; new.append(([(*q[:2], 13.785) for q in t] + o[::-1], 'scr_dark', None))
                a = np.array(p); e, d = ed(a); on = e > END - 0.002
                if m in ROWS[:1] and np.ptp(a[:, 2]) < 0.01 and on.sum() == 2: edge.append((float(d[on].min()), float(d[on].max()), float(a[0, 2])))
            continue
        keep.append(i)
    s.F, s.M, s.UV = [s.F[i] for i in keep], [s.M[i] for i in keep], [s.UV[i] for i in keep]
    for p, m, uv in shut(new): s.face(p, m, uv=uv)
    return n, sorted(edge)


# ---- the rows
def halls():
    """the entrances: (left, right) of the opening, of its walls, of the flights and of the landing"""
    return [(o, (o[0] - SIDEW, o[1] + SIDEW), (ST[0] if f[0] is None else f[0], f[1]), l) for o, f, l in zip(DOORS, FLIGHTS, LANDS)]


def ends(j):
    """a row's two ends: from the Olympic's join to the end wall; over the last row under the screen to the wall beside it; over that one's top the stair alone"""
    return E0, (END - WALL if j < N else SW[0] if j < TOP else ST[1] + 0.02)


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
    for j in range(RIMS):
        a, b = ends(j); d0, d1 = back(j), back(j + 1); holes = [w for _, w, _, _ in H] if LAND < j < LID else []
        for p, q in split(a, b, holes):
            K = knots(p, q)
            for u, v in zip(K, K[1:]):
                pen.q([P(u, d0, z(j)), P(v, d0, z(j)), P(v, d1, z(j)), P(u, d1, z(j))], ROWS[0], UP, fit=True)
                if j: pen.q([P(u, d0, z(j - 1)), P(v, d0, z(j - 1)), P(v, d0, z(j)), P(u, d0, z(j))], ROWS[1], IN, fit=True)
    # the walk behind the last row, under the screen, up to the wall behind it
    d = back(N); K = knots(SW[0], END - WALL); w = lambda e: P(e, to(e, FACE + 0.02), z(N))
    for u, v in zip(K, K[1:]):
        pen.q([P(u, d, z(N)), P(v, d, z(N)), w(v), w(u)], 'conc_floor', UP); pen.q([P(u, d, z(N - 1)), P(v, d, z(N - 1)), P(v, d, z(N)), P(u, d, z(N))], ROWS[1], IN, fit=True)


def front(pen):
    """the deck's front: the board on the Olympic's line, its lip and the slope under it"""
    K = knots(E0, END); f = lambda e: D0 - 0.15 + 0.21 * max(0.0, 1.0 - (e - E0) / 2.0)
    for u, v in zip(K, K[1:]):
        L = lambda d, h: [P(u, f(u) + d, h), P(v, f(v) + d, h)]
        for (d0, h0), (d1, h1), m, n in (((0, 14.50), (0, 15.50), 'conc_light', IN), ((0.09, 15.50), (0.09, 14.49), 'conc_light', OUT), ((0, 15.50), (0.09, 15.50), 'conc_light', UP), ((0, LIP), (0, 14.50), 'conc_grey', IN), ((0, 13.79), (0, LIP), 'scr_dark', IN),
                                     ((0.09, 14.49), (0.15, 14.49), 'conc_light', UP)):
            (p0, p1), (q0, q1) = L(d0, h0), L(d1, h1); pen.q([p0, p1, q1, q0], m, n)
        pen.bar(P(u, f(u) + 0.05, 15.80), P(v, f(v) + 0.05, 15.80), 0.035); pen.bar(P(u, f(u) + 0.05, 15.50), P(u, f(u) + 0.05, 15.80), 0.035)


def board(s):
    """the Olympic Stand's top deck had an open rail there: the same solid board and thin rail as photo 03 shows right along both"""
    V = np.array(s.V, float).reshape(-1, 3); pen = Pen(s).flat(); n = 0; done = set()
    for i, (f, m) in enumerate(list(zip(s.F, s.M))):
        if m not in ('tier_rail', 'conc_light', 'tier_fascia'): continue
        q = V[f]; b = np.degrees(np.arctan2(q[:, 0], q[:, 1])) % 360; h0, h1 = q[:, 2].min(), q[:, 2].max()
        if m != 'tier_rail':
            if 20.0 < b.min() and b.max() < JOIN + 0.01 and np.hypot(q[:, 0], q[:, 1]).max() < 112:
                if m == 'tier_fascia' and h0 > 12.55 and h1 < 13.85: s.UV[i] = bands(m, q, None)
                elif m == 'conc_light' and abs(h0 - 13.79) < 0.02 and abs(h1 - 14.5) < 0.02:      # dark up to the board's grey foot
                    k = len(s.V); s.V.extend((float(x), float(y), LIP if h > 14.4 else float(h)) for x, y, h in q); s.F[i] = list(range(k, k + len(f))); s.M[i] = 'scr_dark'; s.UV[i] = None
            continue
        if b.max() > JOIN + 0.01 or b.min() < 20.0 or abs(q[:, 2].min() - 14.5) > 0.02 or abs(q[:, 2].max() - 15.5) > 0.02 or np.hypot(q[:, 0], q[:, 1]).max() > 112: continue
        o = q[np.argmin(q[:, 2] * 100 + b)]; s.M[i] = 'conc_light'; s.UV[i] = [(math.hypot(x - o[0], y - o[1]) / 6, (h - 14.5) / 6) for x, y, h in q]; n += 1; a = [(b[k], q[k]) for k in range(len(f)) if q[k, 2] > 15.4]
        (b0, u), (b1, v) = min(a, key=lambda x: x[0]), max(a, key=lambda x: x[0]); k = lambda w, o, h: np.array([w[0] * (1 + o / math.hypot(w[0], w[1])), w[1] * (1 + o / math.hypot(w[0], w[1])), h])
        if b1 - b0 < 0.05 or (round(b0, 1), round(b1, 1)) in done: continue
        done.add((round(b0, 1), round(b1, 1))); g = -np.array([u[0], u[1], 0]) / math.hypot(u[0], u[1])
        pen.q([k(u, 0.09, 14.49), k(v, 0.09, 14.49), k(v, 0.09, 15.5), k(u, 0.09, 15.5)], 'conc_light', -g); pen.q([k(u, 0, 15.5), k(v, 0, 15.5), k(v, 0.09, 15.5), k(u, 0.09, 15.5)], 'conc_light', UP)
        pen.q([k(u, -0.01, LIP), k(v, -0.01, LIP), k(v, -0.01, 14.5), k(u, -0.01, 14.5)], 'conc_grey', g)
        pen.bar(k(u, 0.05, 15.80), k(v, 0.05, 15.80), 0.035); pen.bar(k(u, 0.05, 15.50), k(u, 0.05, 15.80), 0.035)
    print('PUNT_END: the Olympic Stand\'s front board solid, %d faces, %d lengths' % (n, len(done)))


def steps(pen, e0, e1, js):
    """a straight aisle from e0 to e1 up the rows js, three risers to a row, a dark line at the foot of each as in the photo"""
    for j in js:
        for i in (1, 2):
            d0, d1 = back(j - 1) + G * i / 3, back(j - 1) + G * (i + 1) / 3; lo, hi = z(j - 1) + R * (i - 1) / 3, z(j - 1) + R * i / 3
            pen.q([P(e0, d0, lo), P(e1, d0, lo), P(e1, d0, hi), P(e0, d0, hi)], 'conc_grey', IN); pen.q([P(e0, d0 - 0.004, lo), P(e1, d0 - 0.004, lo), P(e1, d0 - 0.004, lo + 0.07), P(e0, d0 - 0.004, lo + 0.07)], 'aisle_dark', IN); pen.q([P(e0, d0, hi), P(e1, d0, hi), P(e1, d1, hi), P(e0, d1, hi)], 'aisle_light', UP)
            for a, n in ((e0, LFT), (e1, RGT)): pen.q([P(a, d0, lo), P(a, back(j), lo), P(a, back(j), hi), P(a, d0, hi)], 'conc_grey', n)
        d = back(j) - 0.012; pen.q([P(e0, d, z(j) - R / 3), P(e1, d, z(j) - R / 3), P(e1, d, z(j)), P(e0, d, z(j))], 'conc_grey', IN); pen.q([P(e0, d - 0.004, z(j) - R / 3), P(e1, d - 0.004, z(j) - R / 3), P(e1, d - 0.004, z(j) - R / 3 + 0.07), P(e0, d - 0.004, z(j) - R / 3 + 0.07)], 'aisle_dark', IN)


def hoops(pen, e, js):
    """a thin hoop beside each row's step, at the end of its chairs, on the aisle's left"""
    for j in js:
        a, b, t = back(j) + 0.30, back(j) + 0.66, z(j) + 0.88
        for d in (a, b): pen.bar(P(e, d, z(j)), P(e, d, t), 0.03, 'steel_galv')
        pen.bar(P(e, a, t), P(e, b, t), 0.03, 'steel_galv')


def standards(pen, e, js):
    """the dark side of the chairs at the aisle's right, and the dark edge of the row they stand on"""
    for j in js:
        a, b, h = back(j) + 0.22, back(j) + 0.50, z(j)
        pen.box(e - 0.03, e + 0.01, a, b, h, h + 0.40, 'scr_frame'); pen.q([P(e - 0.012, back(j), h - 0.09), P(e - 0.012, back(j + 1), h - 0.09), P(e - 0.012, back(j + 1), h), P(e - 0.012, back(j), h)], 'scr_frame', LFT)


def rail(pen, pts, hs=(1.0, 0.66, 0.33), posts=True):
    for p, q in zip(pts, pts[1:]):
        for h in hs: pen.bar(P(p[0], p[1], p[2] + h), P(q[0], q[1], q[2] + h), 0.04)
    for p in pts if posts else ():
        pen.bar(P(*p), P(p[0], p[1], p[2] + hs[0]), 0.045)


def entrance(pen, h):
    (o0, o1), (a0, a1), (f0, f1), (l0, l1) = h; zl = z(LAND); zt = z(LID); dm, dl = back(LAND + 1) + 0.0, back(LID)
    # the landing's kerb over row 6's seats, open at the aisle below; a rail over the left half of the opening, one over the foot of the right flight
    c = min(AISLES, key=lambda x: abs(x - 0.5 * (o0 + o1))); g0, g1 = c - AW / 2, c + AW / 2; d = back(LAND) + 0.02
    for u, v in ((l0, g0), (g1, l1)): pen.box(u, v, d, d + 0.12, zl - 0.02, zl + 0.32, 'conc_light')
    for u, v in ((a0 - 0.35, g0 - 0.06), (g1 + 0.06, f1 - 0.15)): rail(pen, [(u, d + 0.06, zl + 0.32), (v, d + 0.06, zl + 0.32)], (0.72, 0.36))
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
    pen.q([P(o0, dl + 3.0, zl - 0.1), P(o1, dl + 3.0, zl - 0.1), P(o1, dl + 3.0, zt), P(o0, dl + 3.0, zt)], 'sw_fascia3', IN)
    pen.q([P(o0, dl, zt - 0.32), P(o1, dl, zt - 0.32), P(o1, dl + 3.0, zt - 0.32), P(o0, dl + 3.0, zt - 0.32)], 'vom_wing', DN)
    # the lid's front and the red panel on it
    pen.q([P(a0, dl, zt - 0.32), P(a1, dl, zt - 0.32), P(a1, dl, zt), P(a0, dl, zt)], 'conc_grey', IN)
    s0, s1, h0, h1, f = o0 - 0.02, o1 + 0.02, zt - 0.42, zt + 0.50, dl - 0.05
    pen.q([P(s0, f, h0), P(s1, f, h0), P(s1, f, h1), P(s0, f, h1)], 'sw_exit_sign', IN, uv=[(0, 0), (1, 0), (1, 1), (0, 1)]); pen.box(s0, s1, f + 0.005, f + 0.05, h0, h1, 'conc_grey')
    r, x = o1 - 0.07, [(dm + 0.25, zl), (dm + 1.1, zl), (dl + 0.6, zl)]                          # the handrail on its right wall
    pen.bar(P(r, x[0][0], zl + 0.45), P(r, x[1][0], zl + 0.95), 0.045); pen.bar(P(r, x[1][0], zl + 0.95), P(r, x[2][0], zl + 0.95), 0.045)


def deck(pen):
    H = halls(); rows(pen); front(pen); flat = pen.flat()
    for c in AISLES: steps(pen, c - AW / 2, c + AW / 2, range(1, LAND + 1)); hoops(pen, c - AW / 2 - 0.04, range(LAND)); standards(pen, c + AW / 2 + 0.05, range(LAND))
    for h in H: entrance(pen, h)
    # the flights beside the entrances: the first's right one up to the row under its chairs, the second's up to the crossing
    for k, (o, a, f, l) in enumerate(H):
        steps(pen, a[1] + 0.01, f[1], range(LAND + 1, LID + k)); standards(pen, f[1] + 0.05, range(LAND + 1, LID)); steps(pen, f[0], a[0] - 0.01, range(LAND + 1, LID + 1)); hoops(pen, f[0] - 0.04, range(LAND + 1, LID))
    # the Olympic's last stair on from there to the top of its deck
    steps(pen, *ST, range(LID + 1, RIMS)); hoops(pen, ST[0] - 0.04, range(LID, RIMS - 1)); standards(pen, ST[1] + 0.05, range(N, TOP))
    steps(pen, *PASS, range(N, N + 1))      # the way up through the back row over the second entrance's crossing
    # the stair beside the end wall
    e = END - WALL - 1.06; steps(pen, e, e + 1.05, range(1, N + 1)); hoops(pen, e - 0.04, range(N))
    # the end wall: straight on top, a metre over the rows, closed under them
    d0, d1 = D0 - 0.23, back(N); top = lambda d: nosing(d) + 0.98
    pen.slab([(d0, 13.4), (d1, z(N) - 2.3), (FACE + 0.6, z(N) - 0.6), (FACE + 0.6, z(N) + 0.95), (d1 + 0.1, z(N) + 0.95), (D0, top(D0)), (d0, top(D0))], END - WALL, END, 'conc_light')
    # the rows beside the screen's left: the raked wall on their right, the wall behind them
    a, b = back(N) + 0.02, back(TOP); t = lambda d: nosing(d) + 0.85
    pen.slab([(a, z(N) - 0.02), (b, z(N) - 0.02), (b + 0.2, t(b)), (b, t(b)), (a, t(a))], *SW, 'conc_light')
    pen.box(ST[1] + 0.22, SW[0] + 0.01, b, b + 0.2, z(N), t(b), 'conc_light')
    # the doors at each end of the wall under the screen
    for c in (-12.0, 11.5): flat.box(c - 0.5, c + 0.5, FACE - 0.06, FACE, z(N), z(N) + 2.05, 'scr_dark'); flat.box(c + 0.30, c + 0.36, FACE - 0.12, FACE - 0.06, z(N) + 0.95, z(N) + 1.10, 'steel_galv')


def olympic_end(pen):
    """over those rows the Olympic's own go on to its back wall, and its stair with them: their raked end"""
    d0, d1, d2 = back(TOP) - 0.6, back(RIMS), back(RIMS) + 0.24; t = lambda d: nosing(d) + 0.9; e0, e1 = ST[1], ST[1] + 0.22
    pen.slab([(d0, t(d0) - 4.2), (d2, t(d1) - 4.2), (d2, t(d1)), (d1, t(d1)), (d0, t(d0))], e0, e1, 'conc_light')
    pen.box(E0, e0 + 0.01, d1, d2, z(RIMS) - 4.6, t(d1), 'conc_light')      # the wall behind the stair's head


# ---- the gap
def gap(pen, edge):
    e1 = lambda d, h=0.0: wd.LEFT_E + 0.06 if h > 13.3 else at_b(WARNE, d) + 0.05
    # the lower deck's end: a raked wall on its own rows' ends, closed under them; the boxes over it shut on the same line
    if edge:
        f, l = edge[0], edge[-1]; k = (l[2] - f[2]) / (l[0] - f[0]); t = lambda d: f[2] + k * (d - f[0]) + 0.92
        for d0, d1, h in edge: pen.box(END - 0.02, END + 0.16, d0, d1 + 0.001, h - 0.75, t(0.5 * (d0 + d1)), 'conc_grey')
        pen.slab([(f[0] - 0.12, 2.3), (l[1], h - 1.2), (l[1], t(l[1])), (f[0] - 0.12, t(f[0]))], END + 0.16, END + 0.24, 'conc_light')
        print('PUNT_END: lower deck ends on %d rows, d %.2f-%.2f z %.2f-%.2f' % (len(edge), f[0], l[1], f[2], l[2]))
    pen.slab([(112.6, 6.1), (FACE, 6.1), (FACE, 21.9), (back(N), z(N) - 2.35), (D0 + 0.07, 13.45), (D0 + 0.07, 12.55), (112.6, 12.55)], END - 0.2, END, 'conc_grey')
    # across the gap: a landing at the lower deck's back, one at the boxes' level, a parapet down between them; dark behind them, over it the glazed stair
    pen.box(END, e1(0, 14), 112.2, 112.42, 13.4, 14.75, 'conc_grey')
    for d, h0, h1 in ((113.0, 6.15, 7.35), (112.2, 11.9, 13.4)):
        pen.box(END, e1(d) + 0.1, d, d + 0.22, h0, h1, 'conc_grey'); pen.box(END, e1(d) + 0.4, d + 0.22, d + 3.2, h0, h0 + 0.25, 'conc_grey')
    lo, hi = (14.15, 7.3), (12.5, 10.3); pen.q([P(hi[0], 113.7, hi[1]), P(lo[0], 113.7, lo[1]), P(lo[0], 113.7, lo[1] + 1.0), P(hi[0], 113.7, hi[1] + 1.0)], 'conc_grey', IN)
    db = 120.4; v = 'scr_dark'; pen.q([P(END, db, 3.9), P(e1(db), db, 3.9), P(e1(db), db, 13.4), P(END, db, 13.4)], v, IN); pen.q([P(END, db, 13.4), P(e1(db, 14), db, 13.4), P(e1(db, 14), db, 17.0), P(END, db, 17.0)], v, IN)
    pen.q([P(END, 109.5, 3.95), P(e1(109.5), 109.5, 3.95), P(e1(db), db, 3.95), P(END, db, 3.95)], 'conc_floor', UP); pen.q([P(END, db, 17.0), P(e1(db, 17), db, 17.0), P(e1(FACE, 17), FACE, 17.0), P(END, FACE, 17.0)], v, UP)
    d = FACE - 0.25; x = 15.95; m = 'scr_frame'; pen.q([P(END, d, 17.0), P(x, d, 17.0), P(x, d, FOOT), P(END, d, FOOT)], m, IN); pen.q([P(15.2, d, FOOT), P(x, d, FOOT), P(x, d, 30.6), P(15.2, d, 30.6)], m, IN)
    pen.both([P(x, d, 17.0), P(x, 131.0, 17.0), P(x, 131.0, 30.4), P(x, d, 30.6)], m)       # and open past the glazed stair to the next stand's end, dark at the back
    y = wd.LEFT_E + 0.1; pen.q([P(x, 131.0, 17.0), P(y, 131.0, 17.0), P(y, 131.0, 30.4), P(x, 131.0, 30.4)], m, IN); pen.q([P(x, FACE, 17.0), P(y, FACE, 17.0), P(y, 131.0, 17.0), P(x, 131.0, 17.0)], v, UP)
    panes(pen, (13.05, 14.6, 15.65), d - 0.03, [18.0 + 1.09 * i for i in range(7)], 0.07)
    pen.box(END, 15.85, d - 0.35, d, 24.6, 24.95, 'scr_dark')
    # and dark on the Shane Warne Stand's side, behind the ends of its lower decks
    bp = lambda r, h: np.array(wd.xyz(WARNE, r, h)); f = float(wd.fence(WARNE)); a, b = float(wd.NAVY.r(WARNE, wd.N1)), f + wd.WALL2 - 0.05
    pen.q([bp(b, 8.7), bp(128.0, 8.7), bp(128.0, 13.5), bp(b, 13.5)], v, LFT); pen.q([bp(a - 1.0, 4.4), bp(128.0, 4.4), bp(128.0, 8.75), bp(a - 1.0, 8.75)], v, LFT)
    pen.flat().q([F(BAND_END, 109.18, 12.6), F(BAND_END, 112.4, 12.6), F(BAND_END, 112.4, 13.8), F(BAND_END, 108.78, 13.8)], 'conc_grey', RGT)
    x = wd.LEFT_E; pen.flat().q([F(at_b(WARNE, 111.6), 111.6, 13.5), F(x + 0.02, 111.45, 13.5), F(x + 0.02, x / math.tan(math.radians(WARNE - BC)), 13.5)], 'scr_dark', UP)      # over the recess there
    if x > 17.0: pen.flat().q([F(16.03, 111.688, 12.19), F(17.51, 111.53, 12.19), F(17.65, 111.515, 13.5), F(16.03, 111.688, 13.5)], 'sw_recess_glz', IN, uv=[(0.18, 0.609), (0.929, 0.609), (0.999, 0.675), (0.18, 0.675)])      # and its glass square at the end, up to that lid, in one plane with the next pane
    # the white downpipe in the middle of the gap
    c = P(14.3, 111.6, 0); pen.mb.cyl((c[0], c[1]), 0.10, 7.9, 15.6, 'steel_white', n=10)


def warne_wall(pen):
    """the Shane Warne Stand's top deck ends in a raked wall on a line square to the screen: pale and straight on top, stepped under its rows, over a dark beam with round holes"""
    d = wd.TOP; Rr = [float(d.r(WARNE, j)) for j in range(wd.N + 1)]; Rr[0] = float(wd.rail3(WARNE)) + 0.02; zz = lambda j: wd.T0 + wd.R * j; bp = lambda r, h, o: F(wd.LEFT_E + o, math.sqrt(r * r - (wd.LEFT_E + o) ** 2), h)
    k = wd.R / ((Rr[-1] - Rr[1]) / (wd.N - 1)); top = lambda r: wd.T0 + k * (r - Rr[1]) + wd.R + 0.92; low = lambda r: max(top(r) - 3.55, 13.5)
    for j in range(wd.N):
        a, c, s = Rr[j], Rr[j + 1], zz(j) - wd.SLAB
        for o, n in ((-0.10, LFT), (0.10, RGT)): pen.q([bp(a, s, o), bp(c, s, o), bp(c, top(c), o), bp(a, top(a), o)], 'conc_light', n)
        pen.q([bp(a, top(a), -0.10), bp(c, top(c), -0.10), bp(c, top(c), 0.10), bp(a, top(a), 0.10)], 'conc_light', UP); pen.q([bp(a, s, -0.10), bp(c, s, -0.10), bp(c, s, 0.0), bp(a, s, 0.0)], 'conc_light', DN)
        for o, n in ((-0.04, LFT), (0.04, RGT)): pen.q([bp(a, low(a), o), bp(c, low(c), o), bp(c, s + 0.01, o), bp(a, s + 0.01, o)], BEAM, n)
        pen.q([bp(a, low(a), -0.04), bp(c, low(c), -0.04), bp(c, low(c), 0.04), bp(a, low(a), 0.04)], BEAM, DN)
        if low(c) > 13.51: pen.q([bp(a, 13.5, 0.02), bp(c, 13.5, 0.02), bp(c, low(c), 0.02), bp(a, low(a), 0.02)], 'scr_dark', LFT)      # dark under it
        if j % 3 == 1 and j > 3: hole(pen, bp, 0.5 * (a + c), 0.5 * (low(a) + s), 0.22, LFT)
    a = Rr[0]; pen.q([bp(a, low(a), -0.10), bp(a, low(a), 0.10), bp(a, top(a), 0.10), bp(a, top(a), -0.10)], 'conc_light', IN)


BEAM = 'scr_frame'


def hole(pen, bp, r, h, w, n): pen.q([bp(r + w * math.cos(t), h + w * math.sin(t), -0.045) for t in np.linspace(0, 2 * math.pi, 13)[:-1]], 'sw_fascia3', n)


def warne_low(pen):
    """and its two lower decks: a pale wall beside their stair, straight on top, stepped under the rows, over a dark beam with round holes (photo 03)"""
    bp = lambda r, h, o: np.array(wd.xyz(WARNE + math.degrees(o / r), r, h)); b = math.radians(WARNE); nl, nr = (-math.cos(b), math.sin(b), 0), (math.cos(b), -math.sin(b), 0)
    f = float(wd.fence(WARNE)); r2, r1 = float(wd.rail2(WARNE)), float(wd.rail1(WARNE))
    for d, n, f0, rise, a, c, ta, tc, foot, holes in ((wd.LOW, wd.N2, wd.F2, wd.R2, r2 - wd.OUT, f + wd.WALL2, 8.95, 11.25, (wd.TOP2 - wd.BOARD, 8.75), (0.36, 0.55, 0.74, 0.92)),
                                                      (wd.NAVY, wd.N1 - 1, wd.F1, wd.R1, r1 - wd.OUT, float(wd.NAVY.r(WARNE, wd.N1)), 4.20, 7.20, (wd.TOP1 - wd.BOARD, 4.55), (0.42, 0.62, 0.82))):
        E = [a] + [float(d.r(WARNE, j)) for j in range(1, n)] + [c]; top = lambda r: float(np.interp(r, (a, c), (ta, tc))); low = lambda r: float(np.interp(r, (a, c), foot))
        for j, (p, q) in enumerate(zip(E, E[1:])):
            s = max(f0 + rise * j - wd.SLAB, low(q) + 0.02)
            for o, m in ((-0.10, nl), (0.10, nr)): pen.q([bp(p, s, o), bp(q, s, o), bp(q, top(q), o), bp(p, top(p), o)], 'conc_light', m)
            pen.q([bp(p, top(p), -0.10), bp(q, top(q), -0.10), bp(q, top(q), 0.10), bp(p, top(p), 0.10)], 'conc_light', UP); pen.q([bp(p, s, -0.10), bp(q, s, -0.10), bp(q, s, 0.0), bp(p, s, 0.0)], 'conc_light', DN)
            for o, m in ((-0.04, nl), (0.04, nr)): pen.q([bp(p, low(p), o), bp(q, low(q), o), bp(q, s + 0.01, o), bp(p, s + 0.01, o)], BEAM, m)
            pen.q([bp(p, low(p), -0.04), bp(q, low(q), -0.04), bp(q, low(q), 0.04), bp(p, low(p), 0.04)], 'conc_light', DN)
        pen.q([bp(a, foot[0], -0.10), bp(a, foot[0], 0.10), bp(a, ta, 0.10), bp(a, ta, -0.10)], 'conc_light', FLD_W); pen.q([bp(c, foot[1], -0.10), bp(c, foot[1], 0.10), bp(c, tc, 0.10), bp(c, tc, -0.10)], 'conc_light', np.negative(FLD_W))
        for k in holes:
            r = a + k * (c - a); h = 0.5 * (low(r) + f0 + rise * (sum(r >= x for x in E[1:n])) - wd.SLAB); hole(pen, bp, r, h, 0.2, nl)


FLD_W = wd.FLD(WARNE)


# ---- the glass
def panes(pen, cols, d, hs, w=0.10, line=None, m='scr_day', fr='scr_frame'):
    """panes in dark steel: cols across (e, or along line), hs their level bars. Those that face the field are white with the day behind them (photos 03 and 10), dark at the
    back; the wall out under the roof's edge is clear, the sky through it (photos 03 and 06), dark from the air (photo 25)"""
    at = line or (lambda x, h: P(x, d, h))
    for a, b in zip(cols, cols[1:]):
        for lo, hi in zip(hs, hs[1:]):
            q = [at(a, lo), at(b, lo), at(b, hi), at(a, hi)]; uv = [(0, 0), (1, 0), (1, 1), (0, 1)]; pen.both(q, m, uv) if m != 'scr_day' else (pen.q(q, m, IN, uv), pen.q(q, 'scr_dark', OUT))
    for i, x in enumerate(cols): pen.bar(at(x, hs[0]), at(x, hs[-1]), w * (1.8 if i in (0, len(cols) - 1) else 1), fr)
    for i, h in enumerate(hs): pen.bar(at(cols[0], h), at(cols[-1], h), w * (1.5 if i in (0, len(hs) - 1) else 1), fr)


def glass(pen, zu):
    """beside the screen's face, up to its roof's underside zu"""
    lv = lambda a, b, n: [a + (b - a) * i / n for i in range(n + 1)]; d = FACE - 0.02; x0, x1 = EDGE_R + 0.06, 15.2
    panes(pen, (x0, x1), d, lv(32.35, zu, 7), 0.12); panes(pen, (x0, 14.56, x1), d, lv(FOOT, 31.1, 4), 0.10); pen.box(x0 - 0.08, x1 + 0.08, d - 0.02, d + 0.2, 31.1, 32.35, 'scr_frame'); pen.box(x0 - 0.08, x1 + 0.08, d - 0.02, d + 0.2, 24.7, FOOT, 'scr_frame')
    a, b = (x1, FACE), (redge(109.2), 109.2); L = math.dist(a, b); on = lambda t, h: P(a[0] + (b[0] - a[0]) * t / L, a[1] + (b[1] - a[1]) * t / L, h)   # the glass wall out under the roof's edge, down to the next stand's roof
    panes(pen, (0.0, 0.9, 3.9, 6.9, 9.9, 12.9, L), 0, lv(RZ + 0.05, zu, 7), 0.13, on, 'scr_cheek')
    e1 = ST[1] + 0.11; db = back(TOP) + 0.1; t = z(TOP) + 0.85; panes(pen, (e1 + 0.2, SW[1] - 0.03), db, lv(t, zu, 10), 0.12)
    ln = lambda d, h: P(e1, d, max(h, nosing(d) + 0.9))     # and over the Olympic's raked end
    r0, r1 = back(TOP) + 0.1, back(RIMS) + 0.1; C = lv(r0, r1, 3); hs = lv(28.4, 38.6, 8)
    for u, v in zip(C, C[1:]):
        for lo, hi in zip(hs, hs[1:]):
            q = [ln(u, lo), ln(v, lo), ln(v, hi), ln(u, hi)]
            if q[3][2] - q[0][2] > 0.02 or q[2][2] - q[1][2] > 0.02: pen.both(q, 'scr_day', [(0, 0), (1, 0), (1, 1), (0, 1)])
    for u in C: pen.bar(ln(u, 0), ln(u, hs[-1]), 0.16, 'scr_frame')
    for h in hs[1:]:
        if h > ln(r0, 0)[2]: pen.bar(ln(r0, h), ln(min(r1, D0 + (h - 0.9 - Z0) / RK), h), 0.09, 'scr_frame')
    panes(pen, (E0, e1), r1, lv(nosing(r1) + 0.9, hs[-1], 4), 0.09)       # its corner, back to where that stand's own end stands


# ---- the Shane Warne Stand's roof, on to the screen
RZ, RA = 32.0, (14.367, 103.2)           # its top; its front corner
redge = lambda d: RA[0] + (15.25 - RA[0]) * min(1.0, (d - RA[1]) / (FACE - RA[1]))     # its edge there, straight from that corner to the screen's side (photo 03)


def roof_end(pen):
    """that roof was cut on a line from the ground's middle, 2 m short of the screen at its back: the rest of it, on to the glass wall"""
    old = lambda d: at_b(70.0, d) + 0.02; r = math.hypot; fall = lambda e, d: 0.8 * (r(e, d) - 104.2) / 30.8; top = lambda e, d: RZ - fall(e, d); sof = lambda e, d: 31.71 - (r(e, d) - 104.2) * 0.05714
    K = [RA[1] + 0.01, 107.0, 111.0, 115.0, 119.0, FACE, 127.0, 131.0, None]; e1 = 135.0 * math.sin(math.radians(70.0 - BC)); far = lambda e: math.sqrt(135.0 ** 2 - e * e)      # None: its back edge, as far out as that roof's own
    A = lambda d: ((redge(d), d), (old(d), d)) if d else ((redge(200.0), far(redge(200.0))), (e1 + 0.02, far(e1 + 0.02)))
    for a, b in zip(K, K[1:]):
        (p, q), (s, t) = A(a), A(b); m = 'roof_soffit_s%d' % min(3, int((r(0.5 * (p[0] + t[0]), 0.5 * (p[1] + t[1])) - 104.2) / 7.7)); H = lambda f, *w: [P(*x, f(*x)) for x in w]; lip = lambda *x: top(*x) - 0.4; low = lambda *x: min(sof(*x), lip(*x))
        pen.q(H(top, p, q, t, s), 'roof_grey', UP); pen.q(H(sof, p, q, t, s), m, DN)
        for n in (LFT, RGT): pen.q(H(lip, p, s) + H(top, s, p), 'roof_fascia', n); pen.q(H(low, p, s) + H(lip, s, p), 'sw_soffit', n)
    pen.q(H(sof, s, t) + H(top, t, s), 'roof_fascia', OUT)      # its back, on in that roof's line
    K = [109.2, 113.0, 117.0, 121.0, FACE]; w = lambda d: redge(109.2) + (15.2 - redge(109.2)) * (d - 109.2) / (FACE - 109.2)      # the glass wall's dark foot, down on to it as it falls to the back
    for a, b in zip(K, K[1:]): pen.both([P(w(a), a, top(w(a), a) - 0.05), P(w(b), b, top(w(b), b) - 0.05), P(w(b), b, RZ + 0.08), P(w(a), a, RZ + 0.08)], 'scr_frame')


EDGE = []


def dark(s):
    """the right tower's front, where the gap's own wall stands now; behind it and the lower panes dark steel, not a pale ceiling"""
    V = np.array(s.V, float).reshape(-1, 3); k = []; n = 0
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        if m == 'fac_blue' and s.name == 'screens':      # the outside wall there, down under the deck that now runs over it, its flat top out
            q = V[f]; y = np.degrees(np.arctan2(q[:, 0], q[:, 1]))
            if np.ptp(q[:, 2]) < 0.05 and abs(q[0, 2] - 24.4) < 0.1 and y.min() > 68.3 and y.max() < WARNE + 0.02: n += 1; continue
            for w in f:
                if math.degrees(math.atan2(V[w][0], V[w][1])) > 68.3 and math.hypot(V[w][0], V[w][1]) < 124.7 and 24 < V[w][2] < 24.8: s.V[w] = (V[w][0], V[w][1], 21.3)
        if m in ('roof_soffit_n', 'roof_soffit_s3'):      # the ceiling behind the band under the screen: its foot stood 3 cm out in front of that band, a pale line from the seats
            for w in f:
                e, d = ed(np.array(s.V[w], float))
                if abs(d - 123.8) < 0.02 and abs(s.V[w][2] - 24.7) < 0.03 and -12.2 < e < 13.0: s.V[w] = tuple(F(e, d + 0.15, s.V[w][2] + 0.237))
        if m in ('scr_frame', 'scr_glass', 'scr_louvre', 'box_glass', 'roof_soffit_s3'):
            p = V[f]; b = np.degrees(np.arctan2(p[:, 0], p[:, 1])) % 360; r = np.hypot(p[:, 0], p[:, 1])
            if m == 'roof_soffit_s3':
                if b.min() > 66 and b.max() < WARNE + 0.01 and p[:, 2].max() < 30.1: s.M[i] = 'scr_dark'; n += 1
            elif s.name == 'screens' and m == 'scr_frame' and np.ptp(ed(p)[1]) < 0.02 and abs(ed(p)[1][0] - FACE) < 0.02 and p[:, 2].min() > 26.2 and p[:, 2].max() < 40.1 and ed(p)[0].max() > 13.7:     # the front of its housing narrower on the right, up to the panes
                for w in f:
                    if ed(V[w])[0] > EDGE_R: s.V[w] = tuple(F(EDGE_R, FACE, V[w][2]))
            elif s.name == 'screens' and b.min() > 68.39 and b.max() < WARNE + 0.01 and r.max() < 124.5 and p[:, 2].min() > -4.3: n += 1; continue
        k.append(i)
    s.F, s.M, s.UV = [s.F[i] for i in k], [s.M[i] for i in k], [s.UV[i] for i in k]
    if n: print('PUNT_END: %s, %d faces of the right tower and behind it' % (s.name, n))


def pre_build(s):
    dark(s)
    if s.name == 'screens': pen = Pen(s); glass(pen, ZU[0]); roof_end(pen); return
    if s.name not in ('bowl', 'h11_hoops') and not s.name.startswith('bowl'): return
    n, edge = clear(s); print('PUNT_END: %s, %d old faces taken away, %d of the stair under the landing, %d cut at the end wall, %d of the deck below lowered on to the line beside it' % (s.name, *n))
    if s.name != 'bowl': return
    board(s); pen = Pen(s); deck(pen); olympic_end(pen); gap(pen, edge); warne_wall(pen); warne_low(pen); print('PUNT_END: %d faces drawn' % pen.k)


ZU = [41.55]


def register(zu):
    import mb as _m
    ZU[0] = zu
    if pre_build not in _m.PRE_BUILD: _m.PRE_BUILD.append(pre_build)
