"""The Shane Warne Stand's lower tier as it is since December 2025 (23 Dec 2026).

The model had 23 rows here on a straight rake, half steps in the stairs and white boxes with glass over the entrances. Four
current pictures give the real one: a long-lens photo of 2026 (counted row by row at seven bearings), Ace Seating's
straight-on view of December 2025 (the same count over the left half) and two overhead pictures of January 2026 (the stairs,
the race at the city end, the seats round it).

  rows       33 from the left end to the stair at 194, 36 on to the stair at 226, 39 to the city end, each 0.81 m deep and
             parallel to the fence; the rake steepens from 0.14 to 0.17 m a row
  concourse  one level all round behind them, where the 39th row comes out: behind the shorter blocks a kerb with a rail, and
             a few steps up at every stair
  stairs     1.1 m wide, one step to a row, square to the fence at their foot
  entrances  at every stair but the end ones: a landing on row 23, two grey side walls stepping up with rows 24 to 27, a red
             panel on row 28's edge, steps down between the walls to a lit passage, and beside each wall a bay two seats wide
             without chairs, a dark upstand at its head
  races      the wide one at the city end, open to the sky as far as row 28, whose rows run on over it; a small one under a
             pale hood just right of the stair at 194

rebuild(mb) takes the older tier out and draws this one; build.bowl_all calls it after warne_deck.rebuild. runs() gives its
chairs (tools/grounds/mcg/warne_chairs.py). No photo shows the first 28 degrees from the left end: the rows and the plain wall
behind them are carried on there. The Ponsford's rows rise faster than these in the model, so its own rows fill the bay
right of the city end's race, from the race's wall to that stand's first aisle, front to back, in one line and one paint (photo 09,
2026), and the difference is taken up by the race's wall.
"""
import math

import numpy as np

import warne_deck as wd
from warne_deck import AWY, B0, B1, DNW, FLD, LIP1, UPW, Deck, Pen, Stair, band, end_b, fence, lean, rail1, xyz

SL, GL = 0.80, 0.81                             # first row's front edge behind the fence line; a row's depth
LZ = lambda k: np.maximum(0.00028 * (k - 2) ** 2 + 0.14439 * (k - 2) - 3.9356, -4.18)   # row k's floor (0 = the bowl's datum; the turf is -4.1)
BOT = Deck(lambda b, u: fence(b) + SL + GL * u, lambda b, u: LZ(u), 39)
U = lambda d: (d - SL) / GL                     # metres behind the fence line -> rows
H = 0.55                                        # half a stair's width
# each stair's bearing at the fence and its slant to the left as it climbs, from Google Earth's straight-down view
STAIRS = ((77.20, .07), (82.23, .09), (86.94, 0.0), (92.04, -.02), (97.33, -.02), (102.45, -.07), (107.63, -.100), (112.88, -.103), (118.08, -.128), (123.56, -.140),
          (129.23, -.137), (135.05, -.132), (141.18, -.112), (147.51, -.092), (153.92, -.075), (160.62, -.036), (167.10, -.02), (174.15, 0.0), (180.57, .035), (187.41, .068),
          (194.29, .07), (201.01, .11), (207.49, .13), (213.78, .15), (219.98, .17), (225.99, .16))
LEFT, LAST = 0.62, (231.03, 0.1475)             # the left end's stair: its middle from the end; the last, beside the race
MORE = ((STAIRS[20][0], 33), (STAIRS[25][0], 36))   # from this stair on more rows than this
LAND, BOX, OVER = 23, 24, 28                    # an entrance: the landing's row, the first beside its walls, the one over it
MW, WW, BAY = 0.93, 0.21, 0.97                  # half its width between the walls, a wall, the bay beside it (m)
TOPS = (0.24, 0.48, 0.72, 0.96)                 # the walls' tops, a step to a row
RISE, GO, FOOT, HEAD, DEEP = 0.15, 0.40, -2.13, -0.13, 30.5   # its steps down; the passage's floor, ceiling and end (m behind the fence)
CZ, CS, CG = 1.625, 0.164, 0.30                  # the concourse's floor; the steps up to it: rise, going
RAIL = 1.01                                     # the rail over the kerb
WALL, CEIL = 42.0, 5.84                         # the wall behind the concourse (m behind the fence), the ceiling under the navy tier's walk
# the race at the city end: its right wall's inner face (m behind the fence, bearing), one straight line (photo 09, five points)
RACE_R = (0.0, 235.25), (27.35, 232.28)
DECK = (11.30, -1.50, 0.26)                     # the steel deck over the back of it (photos 06, 07 and 09): its front, its top, its depth
RACE_F, RACE_T, LINTEL = -4.12, 0.65, (-0.435, 0.515)   # its floor, its walls over the rows beside them, the wall over its way in
OFF = lambda b: np.interp(b, (B1 - 2.2, B1, 235.5, 236.0, 236.5, 237.0, 238.0, 239.6), (0, .17, .13, .11, .09, .07, .06, .04))   # that stand's rows are straight, not on the fence's curve
PON = Deck(lambda b, u: fence(b) + (1.45 + 0.82 * (u - 1) + OFF(b) if u >= 1 else 0.12 + (1.33 + OFF(b)) * u), lambda b, u: -4.2 + 0.2013 * u, 33)   # the Ponsford's rows beside it
PON_AISLE = (239.59, 239.51, 239.44, 239.37, 239.30, 239.23, 239.16, 239.09, 239.03, 238.97, 238.90, 238.84, 238.78, 238.72, 238.66, 238.60, 238.55, 238.49, 238.28, 238.23, 238.18, 238.14, 238.22, 238.17,
             238.12, 237.95, 237.87, 237.98, 237.93, 237.88, 237.84, 237.79)   # the last chair of each of its rows, at its first aisle
PON_R = ((23.60, 236.55), (27.85, 236.25))      # where its own back five rows start in the model (depth, bearing): from the race to there they are drawn here
SLOT = 1.40                                     # the passage beside the stair tower
TOWER = 233.75, 235.6, 123.45                     # the stair tower's front beside the race: its two bearings, its radius (build.py screens_all)
DAY = (((25.77, 26.635, 27.97, 29.30, 30.60), ((0.0, 0.75), (0.82, 3.9))), (tuple(24.24 - 0.565 * i for i in range(9)), ((0.0, 2.86),)),   # its panes with the day behind them (the 2026 photo
       ((31.9, 33.0), ((0.0, 0.75), (0.82, 3.9))), ((33.2, 34.5, 35.85, 37.2, 38.5, 39.7), ((0.0, 0.75), (0.82, 3.9))), ((39.9, 41.0), ((0.0, 0.75), (0.82, 3.9))),   # from the boundary):
       ((14.0, 14.72, 15.62), ((0.70, 1.62), (1.68, 2.60), (2.66, 3.45))), ((9.80, 10.42, 11.60), ((0.70, 2.10), (2.16, 3.45))))   # their levels, their sides (of 3.9); the last two its open storeys
LID = 106.1                                     # where that passage's own floor starts (m from the middle of the ground, build.py's SLOT floor_r)
# the small race: inside of its left wall from the stair's middle (m), its right wall's (depth, bearing); the hood's front and back (depth, height)
PIT_L, PIT_R, HOOD = 0.85, ((3.0, 199.18), (11.7, 198.60)), ((8.4, -2.26), (11.7, -1.37))
# the grey columns just behind the last row, one left of each stair (middles). Seen from 107 on; before that on the upper decks' stair grid
COLUMNS = (75.6, 81.05, 86.3, 91.65, 96.95, 102.43, 107.80, 113.18, 118.91, 124.62, 130.23, 136.19, 142.13, 148.27, 154.59, 160.72, 167.16, 173.22, 179.59, 185.86,
           192.06, 198.41, 204.72, 210.72, 216.67, 222.47, 228.46)
# behind them, where two photos agree on the depth: beige walls 33.5 m behind the fence with pale ends (from, to, width of the left and of the right end)
ROOMS, ROOM = ((109.92, 112.53, 0, 0), (126.31, 129.48, 0, 0), (149.84, 153.60, 0.35, 0), (193.43, 197.17, 0, 0), (207.65, 209.72, 0, 0.42), (211.17, 216.03, 0.31, 0.21),
               (217.26, 222.06, 0.31, 0.40), (228.93, 232.42, 0, 0)), 33.5
# and in the wall at the back the windows: from, to, sill, head
WINDOWS = ((116.56, 122.59, 1.97, 3.77), (126.39, 126.79, 2.09, 3.82), (133.55, 134.84, 2.15, 3.88), (158.08, 158.48, 2.24, 3.96), (200.61, 203.62, 1.79, 3.51), (203.91, 204.41, 1.80, 3.09),
           (204.82, 205.11, 1.80, 3.38), (205.81, 207.12, 2.29, 3.48), (210.11, 210.26, 1.80, 3.63), (210.75, 210.91, 1.80, 3.63), (217.10, 217.40, 2.20, 3.68), (222.79, 224.98, 2.45, 3.49),
           (227.09, 227.48, 2.69, 3.69))
WALLS = ((203.62, 205.11, 'sw_conc'), (225.49, 227.09, 'sw_conc'))   # grey stretches of that wall
BAR, FRIDGES = (174.62, 192.69, 31.0, 2.39), (183.44, 184.38, 185.53, 188.02)   # the food bar: its counter from, to, depth, height; lit fridges behind it


def _line(a, b):
    """a straight wall's bearing at a depth, through two (depth, bearing) points"""
    (d0, b0), (d1, b1) = a, b; p, q = (np.array(xyz(x, float(fence(x)) + d, 0)[:2]) for d, x in ((d0, b0), (d1, b1))); e = (q - p) / (d1 - d0)

    def f(d):
        c = b0 + (b1 - b0) * (d - d0) / (d1 - d0)
        for _ in range(4):   # the point of the line this far behind the fence
            t = d; x = p + e * (t - d0)
            for _ in range(3): c = math.degrees(math.atan2(x[0], x[1])) % 360; t += d - (math.hypot(*x) - float(fence(c))); x = p + e * (t - d0)
        return math.degrees(math.atan2(x[0], x[1])) % 360
    return f


_R, _P, _Q = _line(*RACE_R), _line(*PIT_R), _line(*PON_R)
race_r = lambda d, off=0.0: (lambda b: b + math.degrees(off / (float(fence(b)) + d)))(_R(d))
pit_r = lambda d, off=0.0: (lambda b: b + math.degrees(off / (float(fence(b)) + d)))(_P(d))
at = lambda b, d, z: xyz(b, float(fence(b)) + d, z)


class LowStair(Stair):
    """a stair of this tier: b0 is its bearing at the fence, n the rows it climbs"""
    def __init__(s, b0, t=None):
        s.d, s.b0, s.t, s.r0, s.m = BOT, b0, lean(b0) if t is None else t, float(fence(b0)), {}; s.n_ = 33 + 3 * sum(b0 >= m[0] for m in MORE)


class EdgeStair(LowStair):
    """the one along the left end, its middle off metres from that line all the way up"""
    def __init__(s, off): LowStair.__init__(s, B0 + 0.4, 0.0); s.off = off

    def bc(s, u): return B0 + math.degrees(s.off / (float(fence(B0)) + SL + GL * u))


def stairs(): return EdgeStair(LEFT), [LowStair(b, t) for b, t in STAIRS], LowStair(*LAST)


def rebuild(mb):
    n0, gone = len(mb.F), clear(mb); pen = Pen(mb, lambda P, uv: (P, uv)); S = stairs()
    rows(pen, S); steps(pen, S); k1 = pen.k
    for s in S[1]: entrance(pen, s)
    k2 = pen.k; concourse(pen, S); k3 = pen.k; race(pen, S[2]); tower(pen); pit(pen, S); left_end(pen)
    print('WARNE_LOWER: %d old faces out of %d taken away; drawn: %d for the rows and stairs, %d for the entrances, %d for the concourse, %d for the races and ends' % (gone, n0, k1, k2 - k1, k3 - k2, pen.k - k3))


OLD = {'aisle_dark', 'conc_grey', 'conc_light', 'mcc_bx_gl', 'mcc_ceil', 'mcc_rail_k', 'mcc_white', 'paint_white', 'pon_fascia', 'race_door', 'tread_dark', 'tread_dark_riser',
       'tread_light', 'tread_light_riser', 'void_ceil', 'void_col', 'vom_end', 'vom_in', 'vom_sign', 'walk_dark', 'vom_wing'}


def clear(mb):
    """the older tier: everything behind the fence and under the navy tier's front, back to its passages' ends"""
    gone = set()
    for i, (f, m) in enumerate(zip(mb.F, mb.M)):
        if i == wd.NEW: break   # from here on they are the upper decks', just drawn
        P = np.array([mb.V[j] for j in f])
        if m == 'conc_floor' and np.abs(P[:, 2] - SLOT).max() < 0.02:   # the old race end's lid and filled pocket: they hung over the rows that run there now (race() lays the floor from the last row's back)
            b, d = np.degrees(np.arctan2(P[:, 0], P[:, 1])) % 360, np.hypot(P[:, 0], P[:, 1])
            if 234.7 < b.min() and b.max() < B1 + 0.06 and 102.4 < d.min() and d.max() < LID + 0.03: gone.add(i)
        if m in ('mcc_bx_gl', 'mcc_rail_k') and 1.2 < P[:, 2].min() and P[:, 2].max() < 3.45:   # the glass along the cut ends of that stand's back rows: they run on to the race now
            b = np.degrees(np.arctan2(P[:, 0], P[:, 1])) % 360; d = np.hypot(P[:, 0], P[:, 1]) - fence(b)
            if B1 < b.min() and b.max() < 236.7 and 23.3 < d.min() < 27.6: gone.add(i); continue
        if m not in OLD: continue
        if P[:, 2].max() > 3.45 or P[:, 2].min() < -4.6: continue
        b = np.degrees(np.arctan2(P[:, 0], P[:, 1])) % 360
        if b.min() < B0 - 0.01 or b.max() > B1 + 0.06: continue
        d = np.hypot(P[:, 0], P[:, 1]) - fence(b)
        if d.min() > 0.02 and d.max() < 36.0: gone.add(i)
    keep = [i for i in range(len(mb.F)) if i not in gone]
    mb.F, mb.M, mb.UV = [mb.F[i] for i in keep], [mb.M[i] for i in keep], [mb.UV[i] for i in keep]
    return len(gone)


# ---- the rows
def ends(S, k, u):
    """where row k stops at depth u, as holes: before the block it belongs to, and at the race"""
    o = []; A = [s for s in S[1] if s.b0 in (MORE[0][0], MORE[1][0])]
    if k >= MORE[0][1]: o.append((B0 - 1.0, A[k >= MORE[1][1]].b(u, -H)))
    return o + [(S[2].b(u, H) if k < OVER else race_r(SL + GL * u), B1 + 1.0)]


def rows(pen, S):
    pt = lambda u, z: (lambda b: xyz(b, float(BOT.r(b, u)), z)); a = MW + WW; A = next(s for s in S[1] if s.b0 == MORE[0][0])
    for k in range(39):
        def cut(u, w):   # the holes at depth u: the entrances' width w, the small race, the ends
            o = [(s.b(u, -w), s.b(u, w)) for s in S[1]] if w else []
            return sorted(o + ends(S, k, u) + ([(A.b(u, H), pit_r(SL + GL * u, 0.2))] if k < 14 else []))
        z = LZ(k); w = a if BOX <= k < OVER else 0
        front = pt(k, z) if k else (lambda b: at(b, 0.10, z))
        ha = cut(k, w) if k else cut(U(0.10), w)
        band(pen, front, pt(k + 1, z), ha, cut(k + 1, w), 'conc_floor', UPW, every=2.0)
        if k:
            h = cut(k, a if BOX <= k < OVER else MW if k == OVER else 0)
            if k == 14: h = sorted(ends(S, k, k))
            band(pen, pt(k, LZ(k - 1)), pt(k, z), h, h, 'conc_grey', FLD, every=2.0)


def nose(pen, s, u, z, v0=-H, v1=H):
    """a step's pale edge: 5 cm of its floor and of its face"""
    e, f = u - 0.004 / GL, u + 0.05 / GL; up = (0, 0, 1.0)
    pen.q([s.p(e, v0, z + 0.004), s.p(e, v1, z + 0.004), s.p(f, v1, z + 0.004), s.p(f, v0, z + 0.004)], 'conc_light', up)
    pen.q([s.p(e, v0, z - 0.045), s.p(e, v1, z - 0.045), s.p(e, v1, z + 0.004), s.p(e, v0, z + 0.004)], 'conc_light', s.n(-1.0))


def steps(pen, S):
    """the stairs lie in the rows: only their edges are drawn, and the steps up from the last row"""
    left, mid, last = S
    for s in [left] + mid + [last]:
        v0, v1 = (-LEFT + 0.05, H) if s is left else (-H, H); door = s in mid
        for k in range(1, s.n_):
            if not (door and BOX <= k < OVER + 2): nose(pen, s, k, LZ(k), v0, v1)
        n, z = s.n_, LZ(s.n_ - 1); m = int(round((CZ - z) / CS))
        if m < 1: continue
        r = (CZ - z) / m; up = (0, 0, 1.0)
        for i in range(m):
            u, q = n + i * CG / GL, z + r * i; pen.q([s.p(u, v0, q), s.p(u, v1, q), s.p(u, v1, q + r), s.p(u, v0, q + r)], 'conc_grey', s.n(-1.0)); nose(pen, s, u, q + r, v0, v1)
            if i < m - 1: pen.q([s.p(u, v0, q + r), s.p(u, v1, q + r), s.p(u + CG / GL, v1, q + r), s.p(u + CG / GL, v0, q + r)], 'conc_floor', up)
        e = n + (m - 1) * CG / GL
        for g, v in ((-1, v0), (1, v1)): pen.q([s.p(n, v, z), s.p(e, v, z), s.p(e, v, CZ), s.p(n, v, CZ)], 'conc_grey', s.side() * -g)


# ---- the entrances
def entrance(pen, s):
    P = s.p; nb, sd, up = s.n(-1.0), s.side(), (0, 0, 1.0); nf = -nb; a = MW + WW; z0 = LZ(LAND); E = U(DEEP)
    for g in (-1, 1):   # the walls either side: a pale end, tops in steps
        i, o = g * MW, g * a
        pen.q([P(BOX, i, z0), P(BOX, o, z0), P(BOX, o, TOPS[0]), P(BOX, i, TOPS[0])], 'conc_light', nb)
        for k, t in enumerate(TOPS):
            u0, u1 = BOX + k, BOX + k + 1
            pen.q([P(u0, i, t), P(u0, o, t), P(u1, o, t), P(u1, i, t)], 'conc_light', up)
            if k: pen.q([P(u0, i, TOPS[k - 1]), P(u0, o, TOPS[k - 1]), P(u0, o, t), P(u0, i, t)], 'conc_light', nb)
            pen.q([P(u0, o, LZ(u0)), P(u1, o, LZ(u0)), P(u1, o, t), P(u0, o, t)], 'conc_grey', sd * g)
            pen.q([P(u0, i, FOOT), P(u1, i, FOOT), P(u1, i, t), P(u0, i, t)], 'conc_grey', sd * -g)
        pen.q([P(OVER, i, LZ(OVER)), P(OVER, o, LZ(OVER)), P(OVER, o, TOPS[3]), P(OVER, i, TOPS[3])], 'conc_grey', nf)
        pen.q([P(OVER, i, FOOT), P(E, i, FOOT), P(E, i, HEAD), P(OVER, i, HEAD)], 'vom_wing', sd * -g, fit=True)
        c, h = g * (MW + WW / 2), lambda k: TOPS[0] + (TOPS[3] - TOPS[0]) / 3 * k + 0.20; pen.bar(P(BOX + 0.15, c, h(0.15)), P(OVER - 0.1, c, h(3.9)), 0.035)   # a thin rail over it
        for k in (0.15, 1.9, 3.9): pen.bar(P(BOX + k, c, TOPS[int(k)] - 0.02), P(BOX + k, c, h(k)), 0.03)
        # the bay beside it: a dark upstand on row 28's edge, a pale line along its top
        q0, q1 = g * a, g * (a + BAY); lo, hi = LZ(OVER - 1), 0.65; f = OVER - 0.02 / GL; k = OVER + 0.08 / GL
        pen.q([P(f, q0, lo), P(f, q1, lo), P(f, q1, hi - 0.07), P(f, q0, hi - 0.07)], 'vom_wing', nb, fit=True)
        pen.q([P(f, q0, hi - 0.07), P(f, q1, hi - 0.07), P(f, q1, hi), P(f, q0, hi)], 'conc_light', nb); pen.q([P(f, q0, hi), P(f, q1, hi), P(k, q1, hi), P(k, q0, hi)], 'conc_light', up)
        pen.q([P(k, q0, LZ(OVER)), P(k, q1, LZ(OVER)), P(k, q1, hi), P(k, q0, hi)], 'conc_grey', nf); pen.q([P(f, q1, lo), P(k, q1, lo), P(k, q1, hi), P(f, q1, hi)], 'conc_grey', sd * g)
    n = int(round((z0 - FOOT) / RISE))   # the steps down between them, the passage on under the rows
    for i in range(n):
        u, q = BOX + i * GO / GL, z0 - (z0 - FOOT) / n * i; q1 = z0 - (z0 - FOOT) / n * (i + 1); w = u + GO / GL if i < n - 1 else E
        pen.q([P(u, -MW, q1), P(u, MW, q1), P(u, MW, q), P(u, -MW, q)], 'conc_grey', nf); pen.q([P(u, -MW, q1), P(u, MW, q1), P(w, MW, q1), P(w, -MW, q1)], 'conc_floor', up)
    pen.q([P(OVER, -MW, HEAD), P(OVER, MW, HEAD), P(E, MW, HEAD), P(E, -MW, HEAD)], 'vom_wing', (0, 0, -1.0), fit=True)
    pen.q([P(E, -MW, FOOT), P(E, MW, FOOT), P(E, MW, HEAD), P(E, -MW, HEAD)], 'vom_end', nb, fit=True)
    f, k = OVER - 0.03 / GL, OVER + 0.05 / GL; W = lambda u, lo, hi: [P(u, -MW, lo), P(u, MW, lo), P(u, MW, hi), P(u, -MW, hi)]   # the slab's dark edge, the red panel on it
    pen.q(W(f, HEAD, 0.05), 'sw_fascia3', nb, fit=True); pen.q(W(f, 0.05, TOPS[3]), 'sw_exit_sign', nb, uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    pen.q(W(k, LZ(OVER), TOPS[3]), 'conc_grey', nf); pen.q([P(f, -MW, TOPS[3]), P(f, MW, TOPS[3]), P(k, MW, TOPS[3]), P(k, -MW, TOPS[3])], 'conc_grey', up)
    A, B = P(U(20.30), MW - 0.07, 0.20), P(U(22.44), MW - 0.07, -0.78); pen.bar(A, B, 0.04)   # a handrail inside the right wall
    for t in (0.12, 0.88): q = np.add(A, np.subtract(B, A) * t); pen.bar(q, q + sd * 0.07, 0.03)


# ---- the concourse behind the rows
def concourse(pen, S):
    left, mid, last = S; pt = lambda u, z: (lambda b: xyz(b, float(BOT.r(b, u)), z)); w = lambda d, z: (lambda b: at(b, d, z)); far = lambda d: (race_r(d), B1 + 1.0); D = lambda u: SL + GL * u
    A, B = (next(s for s in mid if s.b0 == m[0]) for m in MORE); blocks = ((33, None, A), (36, A, B), (39, B, None)); every = [left] + mid + [last]
    for n, a, c in blocks:
        z = LZ(n - 1); m = int(round((CZ - z) / CS)); mine = [s for s in every if s.n_ == n]; v = lambda s: (-LEFT + 0.05 if s is left else -H, H)
        lim = lambda u: ([(B0 - 1.0, a.b(u, -H))] if a else []) + [(c.b(u, -H), B1 + 1.0) if c else far(D(u))]
        gaps = lambda u: sorted(lim(u) + [(s.b(u, v(s)[0]), s.b(u, v(s)[1])) for s in mine])
        if m >= 1:   # the kerb, and the floor behind it round the steps
            band(pen, pt(n, z), pt(n, CZ), gaps(n), gaps(n), 'conc_grey', FLD, every=2.0); e = n + (m - 1) * CG / GL
            band(pen, pt(n, CZ), pt(e, CZ), gaps(n), gaps(e), 'conc_floor', UPW, every=2.0)
        else: e = n
        band(pen, pt(e, CZ), pt(U(WALL), CZ), lim(e), lim(U(WALL)), 'conc_floor', UPW, every=2.0)
        # the rail on the kerb, open at the steps, with a return beside each
        for p, q in wd.pieces(gaps(n)):
            if q - p < 0.4: continue
            k = [p + 0.03] + [x for x in np.arange(math.ceil(B0), B1, 1.0) if p + 0.3 < x < q - 0.3] + [q - 0.03]; L = [pt(n + 0.08, CZ)(b) for b in k]
            pen.rail(L, (RAIL, 0.55), 0.045, posts=L)
        if m > 1:
            for s in mine:
                for x in v(s):
                    if s is left and x < 0: continue
                    g = 0.05 if x > 0 else -0.05; pen.rail([s.p(n + 0.08, x + g, CZ), s.p(e, x + g, CZ)], (RAIL, 0.55), 0.045, posts=[s.p(e, x + g, CZ)])
    for s, n in ((A, 33), (B, 36)):   # where the next block's rows run on past this one's kerb: its floor's side, a rail along it
        for k in range(n, n + 3): pen.q([s.p(k, -H, LZ(k)), s.p(k + 1, -H, LZ(k)), s.p(k + 1, -H, CZ), s.p(k, -H, CZ)], 'conc_grey', s.side())
        L = [s.p(u, -H - 0.05, CZ) for u in (n + 0.08, n + 1.55, n + 3)]; pen.rail(L, (RAIL, 0.55), 0.045, posts=L)
    # the ceiling: up under the navy tier's rows, level from under its walk to the wall
    o0, o1 = 0.40, 0.40 + (CEIL - LIP1) / (wd.R1 / wd.G1); lid = Pen(pen.mb); r = lambda o, z: (lambda b: xyz(b, float(rail1(b)) + o, z))
    band(lid, r(o0, LIP1), r(o1, CEIL), [], [], 'void_ceil', DNW, every=2.0); band(lid, r(o1, CEIL), w(WALL, CEIL), [], [], 'void_ceil', DNW, every=2.0); pen.k += lid.k
    band(pen, w(WALL, SLOT), w(WALL, CEIL), [(end_b(float(fence(233.6)) + WALL), B1 + 1.0)], [(end_b(float(fence(233.6)) + WALL), B1 + 1.0)], 'walk_dark', FLD, every=2.0)
    def panel(b0, b1, lo, hi, m, d, glass=False):   # a piece of wall d metres behind the fence
        k = [b0] + [x for x in np.arange(math.ceil(B0), B1, 1.0) if b0 + 0.3 < x < b1 - 0.3] + [b1]; r = float(fence(0.5 * (b0 + b1))) + d; n = max(1, round(math.radians(b1 - b0) * r / 1.2)); t = lambda x: (x - b0) / (b1 - b0) * n
        for p, q in zip(k, k[1:]): pen.q([at(p, d, lo), at(q, d, lo), at(q, d, hi), at(p, d, hi)], m, FLD(p), uv=[(t(p), 0), (t(q), 0), (t(q), 1), (t(p), 1)] if glass else None)
    for b0, b1, m in WALLS: panel(b0, b1, CZ, CEIL, m, WALL - 0.05)
    for b0, b1, lo, hi in WINDOWS: panel(b0, b1, lo, hi, 'sw_day', WALL - 0.10, True)
    for b0, b1, e0, e1 in ROOMS:
        z1 = min(CEIL, LIP1 + (ROOM - 19.53) * wd.R1 / wd.G1); panel(b0 + e0, b1 - e1, CZ, z1, 'sw_beige', ROOM)
        if e0: panel(b0, b0 + e0, CZ, z1, 'conc_light', ROOM)
        if e1: panel(b1 - e1, b1, CZ, z1, 'conc_light', ROOM)
        for b, g in ((b0, -1), (b1, 1)): pen.q([at(b, ROOM, CZ), at(b, WALL, CZ), at(b, WALL, z1), at(b, ROOM, z1)], 'walk_dark', np.array(xyz(b + 90 * g, 1.0, 0)), fit=True)
    b0, b1, d, h = BAR; panel(b0, b1, CZ, h - 0.06, 'vom_wing', d); panel(b0, b1, h - 0.06, h, 'conc_grey', d - 0.04); k = list(np.arange(b0, b1, 2.0)) + [b1]
    for p, q in zip(k, k[1:]): pen.q([at(p, d - 0.04, h), at(q, d - 0.04, h), at(q, d + 0.7, h), at(p, d + 0.7, h)], 'conc_grey', (0, 0, 1.0))
    for b in np.arange(b0 + 0.36, b1, 0.727): pen.bar(at(b, d - 0.05, CZ), at(b, d - 0.05, h - 0.06), 0.07, 'conc_grey')
    for b in FRIDGES:   # a lit glass door in a dark cabinet that stands on the floor
        p, q, d1, z1 = b - 0.03, b + 0.55, ROOM + 0.03, 3.28; panel(b, b + 0.52, 1.94, 3.20, 'sw_day', ROOM, True); panel(p, q, CZ, z1, 'walk_dark', d1)
        pen.q([at(p, d1, z1), at(q, d1, z1), at(q, d1 + 0.7, z1), at(p, d1 + 0.7, z1)], 'walk_dark', (0, 0, 1.0), fit=True)
        for c, g in ((p, -1), (q, 1)): pen.q([at(c, d1, CZ), at(c, d1 + 0.7, CZ), at(c, d1 + 0.7, z1), at(c, d1, z1)], 'walk_dark', np.array(xyz(c + 90 * g, 1.0, 0)), fit=True)
    for b in COLUMNS:   # square, 0.6 m
        n = next(n for n, _, c in blocks if not c or b < c.bc(n)); d = SL + GL * n + 0.35; h = math.degrees(0.30 / (float(fence(b)) + d)); z1 = min(CEIL, LIP1 + (float(fence(b)) + d + 0.3 - float(rail1(b)) - 0.40) * wd.R1 / wd.G1)
        c = [at(b - h, d - 0.3, 0), at(b + h, d - 0.3, 0), at(b + h, d + 0.3, 0), at(b - h, d + 0.3, 0)]; mid_ = np.mean(c, 0)
        for p, q in zip(c, c[1:] + c[:1]): pen.q([(*p[:2], CZ), (*q[:2], CZ), (*q[:2], z1), (*p[:2], z1)], 'sw_conc', 0.5 * np.add(p, q) - mid_)


# ---- the races
def wall(pen, inner, outer, us, top, base_in, base_out, sd, nb):
    """a race's side wall in steps: inner(d) and outer(d) its faces' bearings, us the depths where its top steps, top(i), base(i) heights"""
    for i, (d0, d1) in enumerate(zip(us, us[1:])):
        t = top(i); I0, I1, O0, O1 = inner(d0), inner(d1 - 1e-5), outer(d0), outer(d1 - 1e-5); up = (0, 0, 1.0)
        pen.q([at(I0, d0, t), at(O0, d0, t), at(O1, d1, t), at(I1, d1, t)], 'conc_light', up)
        lo = top(i - 1) if i else base_in; pen.q([at(I0, d0, lo), at(O0, d0, lo), at(O0, d0, t), at(I0, d0, t)], 'conc_light', nb)
        pen.q([at(I0, d0, base_in), at(I1, d1, base_in), at(I1, d1, t), at(I0, d0, t)], 'sw_conc', sd); pen.q([at(O0, d0, base_out(i)), at(O1, d1, base_out(i)), at(O1, d1, t), at(O0, d0, t)], 'conc_grey', -np.asarray(sd))


def lamp(pen, p, n, r=0.12):
    """a round lamp on a race's wall"""
    n = np.asarray(n, float); x = np.cross(n, (0, 0, 1.0)); x /= np.linalg.norm(x); p = np.asarray(p, float) + n * 0.03
    pen.q([p + x * r * math.cos(t) + np.array([0, 0, r * math.sin(t)]) for t in np.arange(8) * math.pi / 4], 'globe_lamp', n)


def tower(pen):
    """the day through the tower's panes and its open storeys, on its painted front (paint5.py daylight)"""
    b0, b1, r = TOWER; A, B = (np.array(xyz(b, r, 0.0)) for b in (b0, b1)); n = -np.array(xyz(0.5 * (b0 + b1), 1.0, 0.0)); up = np.array((0, 0, 1.0))
    for zs, us in DAY:
        lo, hi = min(zs), max(zs); zs = sorted(zs)
        for z0, z1 in zip(zs, zs[1:]):
            for u0, u1 in us: p = lambda u, h: A + (B - A) * u / 3.9 + n * 0.03 + up * h; g0, g1 = z0 + (0.0 if z0 == lo else 0.035), z1 - (0.0 if z1 == hi else 0.035); pen.q([p(u0, g0), p(u1, g0), p(u1, g1), p(u0, g1)], 'scr_day', n, uv=[(0, 0), (1, 0), (1, 1), (0, 1)])


def race(pen, s):
    """the city end's race, the Ponsford's rows right of it, the end of the rows that run on over it"""
    nb, sd, up = s.n(-1.0), s.side(), (0, 0, 1.0); Z = SL + GL * OVER; li = lambda d: s.b(U(d), H + 0.2); lo = lambda d: s.b(U(d), H); ri = race_r; ro = lambda d: min(race_r(d, 0.2), B1)
    us = [0.12] + [SL + GL * k for k in range(1, OVER + 1)]; wall(pen, li, lo, us, lambda i: LZ(i) + RACE_T, RACE_F, lambda i: LZ(i), sd, nb)
    zp = lambda j: -4.2 + 0.2013 * j; ds = [0.12] + [1.45 + 0.82 * (j - 1) for j in range(1, 28)] + [Z]
    wall(pen, ri, ro, ds, lambda i: zp(i) + RACE_T, RACE_F, lambda i: zp(i), -sd, nb)
    mid = lambda f, g: lambda d: 0.5 * (f(d) + g(d)); up_ = RACE_T + 0.38; V = lambda d: (d - 1.45) / 0.82 + 1   # a black rail over each wall, a post at every third row
    for f, z, row, runs_ in ((mid(li, lo), lambda d: LZ(U(d)), U, ((0.5, Z - 0.1),)), (mid(ri, ro), lambda d: zp(V(d)), V, ((0.5, Z - 0.1),))):
        for d0, d1 in runs_:
            k = np.linspace(d0, d1, 2 + int((d1 - d0) / 6)); pen.rail([at(f(d), d, z(d) + up_) for d in k], (0.0,), 0.045)
            for d in np.linspace(d0, d1, 2 + int((d1 - d0) / 2.4)): j = max(int(row(d) + 1e-6), 0); pen.bar(at(f(d), d, (LZ(j) if row is U else zp(j)) + RACE_T - 0.02), at(f(d), d, z(d) + up_), 0.035)
    E = 31.0; cut = lambda f, d: f(min(d, Z)) - (0 if d <= Z else math.degrees(s.t * (d - Z) / (float(fence(231)) + d)))   # the way in under the rows, straight on
    M = DECK[0]; c = lambda d, a, b: [a + (b - a) * t for t in (0, 0.5, 1)]
    for d0, d1, r in ((-0.02, M, ri), (M, Z, ri)):   # the floor, 2.8 m strips
        A, B = c(d0, li(d0), r(max(d0, 0.0))), c(d1, li(d1), r(d1)); [pen.q([at(A[i], d0, RACE_F), at(A[i + 1], d0, RACE_F), at(B[i + 1], d1, RACE_F), at(B[i], d1, RACE_F)], 'mcc_slab_d', up, fit=True) for i in (0, 1)]
    a0, a1, b0, b1 = li(Z), ri(Z), cut(li, E), cut(ri, E)
    pen.q([at(a0, Z, RACE_F), at(a1, Z, RACE_F), at(b1, E, RACE_F), at(b0, E, RACE_F)], 'walk_dark', up, fit=True); pen.q([at(a0, Z, LINTEL[0]), at(a1, Z, LINTEL[0]), at(b1, E, LINTEL[0]), at(b0, E, LINTEL[0])], 'walk_dark', (0, 0, -1.0), fit=True)
    x = b0 + (b1 - b0) * 0.90; pen.q([at(b0, E, RACE_F), at(x, E, RACE_F), at(x, E, LINTEL[0]), at(b0, E, LINTEL[0])], 'race_door', nb, uv=[(0, 0), (1.5, 0), (1.5, 1), (0, 1)])   # photo 09: a brown roller door across most of it,
    pen.q([at(x, E, RACE_F), at(b1, E, RACE_F), at(b1, E, LINTEL[0]), at(x, E, LINTEL[0])], 'walk_dark', nb, fit=True); lamp(pen, at(ri(22.6), 22.6, -2.80), -np.asarray(sd))   # dim and lamp-lit, not a black hole
    for x0, x1, g in ((a0, b0, 1), (a1, b1, -1)): pen.q([at(x0, Z, RACE_F), at(x1, E, RACE_F), at(x1, E, LINTEL[0]), at(x0, Z, LINTEL[0])], 'walk_dark', sd * g, fit=True)
    x0, x1 = lo(Z), race_r(Z, 0.2); X = [x0 + (x1 - x0) * t for t in (0, 0.25, 0.5, 0.75, 1)]; f, k = Z - 0.05, Z + 0.10   # the wall over it, a rail on that
    for p, q in zip(X, X[1:]):
        pen.q([at(p, f, LINTEL[0]), at(q, f, LINTEL[0]), at(q, f, LINTEL[1]), at(p, f, LINTEL[1])], 'conc_light', nb); pen.q([at(p, f, LINTEL[1]), at(q, f, LINTEL[1]), at(q, k, LINTEL[1]), at(p, k, LINTEL[1])], 'conc_light', up)
        pen.q([at(p, k, LZ(OVER)), at(q, k, LZ(OVER)), at(q, k, LINTEL[1]), at(p, k, LINTEL[1])], 'conc_grey', -np.asarray(nb))
    L = [at(b, Z + 0.02, LINTEL[1]) for b in X]; pen.rail(L, (0.27,), 0.045, posts=L)
    for d, z, side in ((4.0, -2.755, 1), (5.0, -2.455, -1), (3.6, -2.655, -1), (2.4, -2.805, -1)): lamp(pen, at(li(d) if side > 0 else ri(d), d, z), np.asarray(sd) * side)
    d0, z, t = DECK; e = 0.12; q = lambda v, d, h: at(li(d) + (ri(d) - li(d)) * v, d, h); g = [i / 3 for i in range(4)]   # the steel deck: a pale beam along its front, two struts down to the walls,
    g8 = (0.0, 0.10, 0.18, 0.46, 0.54, 0.82, 0.90, 1.0); R0, R1, RM = z + 1.05, z - t, z + 0.55; line = [q(v, d0 - 0.06, 0) for v in (0.0, 0.5, 1.0)]   # its rail, the posts in pairs down over the beam, a board across it (photo 09)
    for h in (R0, RM):
        for a, b in zip(line, line[1:]): pen.bar(np.add(a, (0, 0, h)), np.add(b, (0, 0, h)), 0.055, 'steel_galv')
    for v in g8: pen.bar(q(min(max(v, 0.006), 0.994), d0 - 0.06, R1), q(min(max(v, 0.006), 0.994), d0 - 0.06, R0), 0.06, 'steel_galv')
    for n, y in ((nb, d0 - 0.02), (-np.asarray(nb), d0 + 0.01)): pen.q([q(0.02, y, z + 0.10), q(0.98, y, z + 0.10), q(0.98, y, z + 0.90), q(0.02, y, z + 0.90)], 'sw_board' if n is nb else 'scr_dark', n, uv=[(0.5005, 0.03), (0.8485, 0.03), (0.8485, 0.97), (0.5005, 0.97)])
    for v, w in zip(g, g[1:]):
        pen.q([q(v, d0, z - t), q(w, d0, z - t), q(w, d0, z), q(v, d0, z)], 'steel_galv', nb); pen.q([q(v, d0, z), q(w, d0, z), q(w, Z, z), q(v, Z, z)], 'mcc_slab_d', up, fit=True)
        pen.q([q(v, d0, z - t), q(w, d0, z - t), q(w, d0 + e, z - t), q(v, d0 + e, z - t)], 'conc_grey', (0, 0, -1.0)); pen.q([q(v, d0 + e, z - t + 0.1), q(w, d0 + e, z - t + 0.1), q(w, Z, z - t + 0.1), q(v, Z, z - t + 0.1)], 'walk_dark', (0, 0, -1.0), fit=True)
        pen.q([q(v, d0 + e, z - t), q(w, d0 + e, z - t), q(w, d0 + e, z - t + 0.1), q(v, d0 + e, z - t + 0.1)], 'conc_grey', -np.asarray(nb))
    for v, w, h in ((0.16, 0.0, 1.15), (0.84, 1.0, 1.55)): pen.bar(q(v, d0 + 0.10, z - t), q(w, d0 + 0.10, z - t - h), 0.09, 'steel_galv')
    # the Ponsford's own rows in the wedge between the race and its side, the passage's floor behind them
    pw = lambda u, z: (lambda b: xyz(b, float(PON.r(b, u)), z)); hole = lambda d: [(B0 - 1.0, race_r(d, 0.2))]; dp = lambda u: float(PON.r(233.0, u)) - float(fence(233.0))
    def on(u0, z0, u1, z1, a, c, m, n):   # a strip of one row from bearing a(u0), a(u1) to c, in quarter degrees
        p0, p1, q0, q1 = a(u0), a(u1), c(u0), c(u1); n_ = max(1, int(math.ceil((q0 - p0) / 0.5))); k = [i / n_ for i in range(n_ + 1)]
        for s0, s1 in zip(k, k[1:]): pen.q([pw(u0, z0)(p0 + (q0 - p0) * s0), pw(u0, z0)(p0 + (q0 - p0) * s1), pw(u1, z1)(p1 + (q1 - p1) * s1), pw(u1, z1)(p1 + (q1 - p1) * s0)], m, n(p0 + (q0 - p0) * s0))
    A_ = lambda u: min(race_r(dp(u), 0.2), B1 - 0.005); N_ = PON.n; end = lambda j: (lambda u: B1) if j < 28 else (lambda u: _Q(dp(u)))
    for j in range(N_):
        on(j, zp(j), j + 1, zp(j), A_, end(j), 'tread_dark', UPW)
        if j: on(j, zp(j - 1), j, zp(j), A_, end(j), 'tread_dark_riser', FLD)
    top = zp(N_ - 1); on(N_, SLOT, N_, top, A_, end(N_), 'conc_grey', AWY); k = np.linspace(A_(N_), _Q(dp(N_)), 6)   # the back row from behind, and that stand's own panel along it
    for i, (p, q) in enumerate(zip(k, k[1:])): u = 1.0 * i; pen.q([pw(N_, top)(p), pw(N_, top)(q), pw(N_, top + 1.28)(q), pw(N_, top + 1.28)(p)], 'tier_balus_po', FLD(p), uv=[(u, 0), (u + 1, 0), (u + 1, 1), (u, 1)])
    D = dp(N_); q = lambda d: [(B0 - 1.0, race_r(d, 0.2)), (end_b(float(fence(234.5)) + d), B1 + 1.0)]
    band(pen, pw(N_, SLOT), lambda b: at(b, WALL, SLOT), q(D), q(WALL), 'conc_floor', UPW)
    g = lambda d: [(B0 - 1.0, end_b(float(fence(234.5)) + d)), (B1, B1 + 1.0)]; L_ = LID - float(fence(235.1))   # and on to the passage beside the stair tower
    band(pen, pw(N_, SLOT), lambda b: xyz(b, LID, SLOT), g(D), g(L_), 'conc_floor', UPW)
    t = SLOT + 1.0; i0, i1, o0, o1 = race_r(Z), race_r(WALL), race_r(Z, 0.2), race_r(WALL, 0.2)   # the rows' end over the race: a wall beside that passage
    pen.q([at(i0, Z, LZ(OVER)), at(i1, WALL, LZ(OVER)), at(i1, WALL, t), at(i0, Z, t)], 'sw_conc', -np.asarray(sd)); pen.q([at(o0, Z, SLOT - 0.2), at(o1, WALL, SLOT - 0.2), at(o1, WALL, t), at(o0, Z, t)], 'sw_conc', sd)
    pen.q([at(i0, Z, t), at(o0, Z, t), at(o1, WALL, t), at(i1, WALL, t)], 'conc_light', up); pen.q([at(i0, Z, LINTEL[1]), at(o0, Z, LINTEL[1]), at(o0, Z, t), at(i0, Z, t)], 'conc_light', nb)


def pit(pen, S):
    """the small race beside the stair at 194: walls down the rake, open to its hood, dark under it"""
    s = next(x for x in S[1] if x.b0 == MORE[0][0]); nb, sd, up = s.n(-1.0), s.side(), (0, 0, 1.0); li, lo = (lambda d: s.b(U(d), PIT_L)), (lambda d: s.b(U(d), H)); E = SL + GL * 14; (h0, hz0), (h1, hz1) = HOOD
    top = lambda d: max(-3.51 + 2.1 * (d - 0.12) / (h1 - 0.12), LZ(max(math.floor(U(d) + 1e-6), 0)) + 0.12)
    ds = [0.12, 3.0, 6.0, h0, h1, E]
    for a, b, g in ((li, lo, 1), (pit_r, lambda d: pit_r(d, 0.2), -1)):
        for d0, d1 in zip(ds, ds[1:]):   # its walls: tops straight up the rake
            t0, t1 = (max(-3.51 + 2.1 * (d - 0.12) / (h1 - 0.12), hz0 if d == h0 else -9) if d < h1 else hz1 for d in (d0, d1)); I0, I1, O0, O1 = a(d0), a(d1), b(d0), b(d1)
            pen.q([at(I0, d0, t0), at(O0, d0, t0), at(O1, d1, t1), at(I1, d1, t1)], 'conc_light', up); pen.q([at(I0, d0, RACE_F), at(I1, d1, RACE_F), at(I1, d1, t1), at(I0, d0, t0)], 'sw_conc', sd * g)
            pen.q([at(O0, d0, RACE_F), at(O1, d1, RACE_F), at(O1, d1, t1), at(O0, d0, t0)], 'conc_grey', sd * -g)
            if d1 <= h0: pen.q([at(I0 + g * 0.012, d0 + 0.02, t0 - 0.36), at(I1 + g * 0.012, d1, t1 - 0.36), at(I1 + g * 0.012, d1, t1 - 0.10), at(I0 + g * 0.012, d0 + 0.02, t0 - 0.10)], 'sw_exit_sign', sd * g, uv=[(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)])   # red pads under the rail
        pen.q([at(a(0.12), 0.12, RACE_F), at(b(0.12), 0.12, RACE_F), at(b(0.12), 0.12, -3.51), at(a(0.12), 0.12, -3.51)], 'conc_light', nb)
        L = [at(0.5 * (a(d) + b(d)), d, (-3.51 + 2.1 * (d - 0.12) / (h1 - 0.12) if d < h1 else hz1)) for d in (0.4, 3.0, 5.7, h0, h1)]; pen.rail(L, (0.40,), 0.045, posts=L)
    k = lambda d, n=3: [li(d) + (pit_r(d) - li(d)) * i / n for i in range(n + 1)]; T = 0.12
    for (d0, z0, d1, z1, m, n, fit) in ((-0.02, RACE_F, h0, RACE_F, 'conc_grey', up, False), (h0, RACE_F, E, RACE_F, 'sw_fascia3', up, True), (h0, hz0, h1, hz1, 'conc_light', up, False), (h1, hz1, E, hz1, 'conc_light', up, False),
                                        (h0, hz0 - T, E, hz1 - T - 0.02, 'vom_wing', (0, 0, -1.0), True)):
        A, B = k(max(d0, 0.0)), k(d1); [pen.q([at(A[i], d0, z0), at(A[i + 1], d0, z0), at(B[i + 1], d1, z1), at(B[i], d1, z1)], m, n, fit=fit) for i in range(3)]
    A = k(h0); B = k(E); [pen.q([at(A[i], h0, hz0 - T), at(A[i + 1], h0, hz0 - T), at(A[i + 1], h0, hz0), at(A[i], h0, hz0)], 'conc_light', nb) for i in range(3)]
    [pen.q([at(B[i], E - 0.03, RACE_F), at(B[i + 1], E - 0.03, RACE_F), at(B[i + 1], E - 0.03, hz1 - T), at(B[i], E - 0.03, hz1 - T)], 'sw_fascia3', nb, fit=True) for i in range(3)]
    C = [lo(E)] + B[1:-1] + [pit_r(E, 0.2)]; [pen.q([at(C[i], E, LZ(14)), at(C[i + 1], E, LZ(14)), at(C[i + 1], E, hz1), at(C[i], E, hz1)], 'conc_grey', -np.asarray(nb)) for i in range(3)]
    L = [at(b, E - 0.10, hz1) for b in C]; pen.rail(L, (0.40,), 0.045, posts=L)


def left_end(pen):
    """the side towards the Olympic Stand, whose rows rise faster: a wall up to them and on over them, dark behind its walk"""
    b = B0 + 0.01; a = math.radians(b); nx = (math.cos(a), -math.sin(a), 0.0); P = lambda d, z: at(b, d, z); oly = lambda d: min(-4.2 + 0.2013 * (math.floor((d - 1.45) / 0.82 + 1e-6) + 1), 1.03) if d > 1.45 else -4.2
    E = 24.82; ds = sorted({0.12, E} | {SL + GL * k for k in range(1, 30) if SL + GL * k < E} | {1.45 + 0.82 * j for j in range(0, 28) if 1.45 + 0.82 * j < E})
    for d0, d1 in zip(ds, ds[1:]):
        m = 0.5 * (d0 + d1); lo, hi = LZ(max(math.floor(U(m)), 0)), oly(m) + 0.10
        if hi > lo + 0.02: pen.q([P(d0, lo - 0.02), P(d1, lo - 0.02), P(d1, hi), P(d0, hi)], 'conc_grey', nx)
    t = lambda d: oly(d) if d > 22.4 else -4.2 + 0.2013 * ((d - 1.45) / 0.82 + 1)      # and on it the pale wall between the two, straight up the rake, to its end short of the fence (photo 03)
    k = [3.0, 22.4, E]; o = lambda p, w: (p[0] + nx[0] * w, p[1] + nx[1] * w, p[2])
    for p, q in zip(k, k[1:]):
        A, B, C, D = P(p, t(p) - 0.35), P(q, t(q) - 0.35), P(q, t(q) + 0.95), P(p, t(p) + 0.95)
        for w, n in ((0.0, tuple(-x for x in nx)), (0.16, nx)): pen.q([o(A, w), o(B, w), o(C, w), o(D, w)], 'conc_light', n)
        pen.q([D, C, o(C, 0.16), o(D, 0.16)], 'conc_light', (0, 0, 1))
    A, D = P(k[0], t(k[0]) - 0.35), P(k[0], t(k[0]) + 0.95); pen.q([A, o(A, 0.16), o(D, 0.16), D], 'conc_light', (-math.sin(a), -math.cos(a), 0.0))
    s = wd.R1 / wd.G1; d0 = float(rail1(b)) + 0.40 - float(fence(b)); c = lambda d: min(CEIL, LIP1 + (d - d0) * s)
    a = d0 + max(0.0, 3.05 - LIP1) / s; pen.q([P(a, 3.05), P(E, 3.05), P(E, c(E)), P(a, c(a))], 'vom_wing', nx, fit=True)   # from where that ceiling clears the older wall
    k = [E, d0 + (CEIL - LIP1) / s, WALL]
    for p, q in zip(k, k[1:]): pen.q([P(p, 0.2), P(q, 0.2), P(q, c(q)), P(p, c(p))], 'walk_dark', nx, fit=True)


# ---- the seats
def runs():
    """every unbroken run of chairs: [(deck, row, [(x, y, floor z, heading the back faces, bearing)])]"""
    left, mid, last = stairs(); out = []; e = 0.05; A = next(s for s in mid if s.b0 == MORE[0][0])
    for k in range(39):
        u = k + wd.SEAT_U / GL; d = SL + GL * u; w = (H if k < LAND or k >= OVER + 2 else MW + WW + BAY) + e
        o = [(s.b(u, -w), s.b(u, w)) for s in mid if s.n_ > k] + [(B0 - 1.0, left.b(u, H + e))] + [(last.b(u, -H - e), last.b(u, H + e) if k >= OVER else B1 + 1.0)] + ends((left, mid, last), k, u)
        if k < 14: o.append((A.b(u, 0), pit_r(d, 0.2 + e)))
        if k >= OVER: o.append((race_r(d, -0.10), B1 + 1.0))
        out += [('bot', k, wd.line_up(BOT, k, a, c)) for a, c in wd.pieces(o)]
    for j, b in enumerate(PON_AISLE, 1):   # the bay beside the race: the Ponsford's rows, all the way to its first aisle
        d = float(PON.r(235.0, j)) - float(fence(235.0)) + wd.SEAT_U; r = float(PON.r(b, j)) + wd.SEAT_U; out.append(('pon', j, wd.line_up(PON, j, race_r(d, 0.2 + e), b + math.degrees(0.5 * wd.PITCH / r))))
    return [q for q in out if q[2]]
