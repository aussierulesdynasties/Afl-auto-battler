"""The MCG's outside wall from the north-east glass box round by Gates 4, 5, 6 and 7 to the city end (b 52.4-248.25).

Every corner below was picked in two or more Google Earth captures (January 2026) and solved in 3D, to about 0.3 m:
(bearing from north, metres from the centre), heights over the plaza. The frames, sills, landings, name slabs and
entrance roofs follow the ground photos of Gates 4-7 (2023-2026). The pictures on the faces are paint_south.py's.

What stands here, going round: the two-step glass box; the concourse wall, set back behind everything, with a railed
walk on its top, the louvre strip leaning over it and the top tier's ribbed underside over that; a pair of stair towers
at each gate with a folded entrance roof between them; three big ramp blocks folded in at their middle, open landings at
their ends, a plant box on each; Gate 7's long wall; and the wall under the city end's screen.

build.facade_all calls build() with the stand's own back wall, which this never cuts into: the underside's ribs reach at
most 0.9 m in from it (the exits hang down to z 19.5 a metre in).
"""
import math

import numpy as np

SPAN = (52.4, 248.25)          # the bearings this wall stands on, in place of the footprint's
RAKE = (67.4, 234.45)          # the ribbed underside: glass box to the city end
Z_RAKE = 25.9                  # its top: mcg.json's facade height there, where the stand's upper back wall starts
RIBS, RIB_H, RIB_IN = 7, 0.86, 0.12
IN = RIBS * RIB_IN + 0.06      # how far in from the back wall things run to die into the underside
BLOCKS = (                     # each ramp block: right end, fold, left end (seen from outside), top there; its back; its plant box
    dict(n='N', A=(89.96, 145.89, 19.18), V=(99.42, 140.60, 17.21), B=(109.55, 143.68, 19.16), a=(87.97, 133.25), b=(110.75, 128.64),
         pA=(91.10, 141.0, 24.18), pV=(99.56, 136.31, 22.7), pB=(108.32, 138.6, 23.99), pa=(90.24, 132.42), pb=(109.02, 130.82), slot='A'),
    dict(n='M', A=(130.02, 139.16, 19.33), V=(140.13, 132.74, 17.21), B=(150.71, 134.40, 19.06), a=(128.4, 126.3), b=(152.21, 120.66),
         pA=(131.17, 133.6, 23.66), pV=(140.2, 128.5, 22.3), pB=(149.32, 129.5, 23.82), pa=(130.1, 125.6), pb=(150.6, 121.5), slot='A'),
    dict(n='S', A=(171.63, 131.72, 19.03), V=(182.18, 126.97, 16.84), B=(193.49, 132.62, 19.14), a=(169.69, 117.01), b=(195.58, 118.3),
         pA=(173.07, 126.08, 24.15), pV=(183.35, 122.74, 21.74), pB=(192.2, 126.8, 23.93), pa=(172.22, 118.35), pb=(193.6, 119.0), slot=''))
TOWERS = {                     # each gate's two stair towers: front right, front left, back of the front block, back; tops
    '4N': ((74.74, 140.88), (76.90, 141.0), (74.76, 137.35), 17.37, 18.9), '4S': ((82.83, 141.66), (84.97, 141.86), (82.89, 138.24), 17.2, 18.8),
    '5N': ((114.49, 138.27), (116.72, 137.67), (114.35, 134.95), 18.1, 19.71), '5S': ((122.92, 136.72), (125.09, 136.19), (122.67, 133.19), 17.99, 19.65),
    '6E': ((155.66, 129.06), (158.04, 128.8), (155.57, 125.5), 17.8, 19.4), '6W': ((164.55, 128.1), (166.92, 128.1), (164.53, 124.7), 17.7, 19.3),
    '7E': ((198.55, 127.22), (200.94, 127.46), (198.53, 123.5), 18.2, 19.7), '7W': ((207.28, 128.4), (209.59, 128.9), (207.34, 124.7), 18.0, 19.6)}
PODIUMS = {4: ('4N', '4S', 6.2, 5.3), 5: ('5N', '5S', 6.14, 5.3), 6: ('6E', '6W', 5.9, 4.75), 7: ('7E', '7W', 6.4, 5.5)}  # roof heights: at the towers, in the fold
POD_BACK, DOOR_BACK, SLAB = 0.4, 2.0, 0.45     # the entrance roof's front behind the towers' fronts; the doors behind it; its thickness
WALLS = (                      # the concourse wall: its line, its top, its picture
    ([(67.6, 132.04), (74.70, 132.99)], 18.9, 'sth_new'), ([(74.70, 132.80), (88.5, 133.0)], 17.13, 'sth_rec4'),
    ([(109.6, 129.0), (110.75, 129.3), (117.24, 131.58), (121.87, 129.55), (129.2, 126.5)], 17.5, 'sth_rec'),
    ([(151.4, 120.9), (157.92, 120.5), (164.38, 120.3), (170.2, 119.6)], 16.7, 'sth_rec'),
    ([(194.9, 120.4), (201.39, 120.7), (207.54, 121.6), (212.3, 122.7)], 17.1, 'sth_rec'),
    ([(212.3, 122.7), (215.6, 123.3), (217.8, 123.8), (221.4, 124.75), (222.4, 124.75), (223.7, 125.0), (227.4, 125.75), (228.45, 126.1), (234.45, 127.3)], 16.3, 'sth_sw'))
SW_LEDGES = ((15.15, 16.3), (11.05, 12.15), (5.25, 6.2))   # Gate 7's long wall: its pale floor bands stand proud
CITY = ((235.25, 127.9), 23.25)                # the city end's near corner; its top, under the screen's housing
NE = dict(S=(67.40, 136.25), N=(52.47, 142.99), top=22.8, step=15.95, foot=7.6, out=1.25, back=5.0)
OPEN = ((12.3, 14.45), (8.15, 10.3), (4.0, 6.15), (0.75, 2.55))   # the ramp blocks' open landings, floor to head
LAND_F, LAND_S, LAND_D = 3.55, 8.3, 1.5        # a landing's length along the front, along the end, its depth
UP = np.array([0.0, 0.0, 1.0])


def pol(b, r): t = math.radians(b); return np.array([r * math.sin(t), r * math.cos(t)])
def bearing(p): return math.degrees(math.atan2(p[0], p[1])) % 360
def unit(v): return v / np.linalg.norm(v)


def tower_box(k):
    """a stair tower's plan: front right corner, along the front (right to left seen from outside), inward, width, front depth"""
    fr, fl, u, _, _ = TOWERS[k]; R, L, U = pol(*fr), pol(*fl), pol(*u); e = unit(L - R); n = np.array([-e[1], e[0]])
    if n @ R > 0: n = -n
    return R, e, n, float(np.linalg.norm(L - R)), float((U - R) @ n)


def podium_front(g):
    """a gate's entrance roof, its front edge: at the right tower, in the fold, at the left tower; and inward"""
    a, b, _, _ = PODIUMS[g]; Ra, ea, na, wa, _ = tower_box(a); Rb, eb, nb, wb, _ = tower_box(b)
    P, Q = Ra + ea * wa + na * POD_BACK, Rb + nb * POD_BACK; e = unit(Q - P); n = np.array([-e[1], e[0]])
    if n @ P > 0: n = -n
    return P, (P + Q) / 2, Q, n


class Wall:
    def __init__(s, mb, back):
        s.mb = mb; bs = np.array([b for b, _ in back]); P = np.array([pol(b, r) for b, r in back]); s.bs, s.P = bs, P; s.n = 0

    def wa(s, b):
        """the stand's back wall at bearing b (straight between its sections): radius"""
        i = min(max(int(np.searchsorted(s.bs, b)) - 1, 0), len(s.bs) - 2); a, c = s.P[i], s.P[i + 1]; d = pol(b, 1.0); e = c - a
        den = d[0] * e[1] - d[1] * e[0]
        return float((a[0] * e[1] - a[1] * e[0]) / den) if abs(den) > 1e-9 else float(np.hypot(*a))

    def face(s, pts, m, uv=None, out=None):
        pts = [tuple(map(float, p)) for p in pts]
        if out is not None:
            k = sum((np.cross(np.subtract(pts[i], pts[0]), np.subtract(pts[i + 1], pts[0])) for i in range(1, len(pts) - 1)), np.zeros(3))
            o = np.array([*out, 0.0]) if len(out) == 2 else np.asarray(out, float)
            if k @ o < 0: pts = pts[::-1]; uv = uv[::-1] if uv else None
        s.mb.face(pts, m, uv=uv); s.n += len(pts) - 2

    def quad(s, p, q, z0, z1, m, uv=None, out=None, zp=None, zq=None):
        """an upright face over p-q, z0 to z1 (zp, zq: its top at each end); uv: (u at p, u at q, picture height)"""
        a, b = (z1 if zp is None else zp), (z1 if zq is None else zq)
        t = None if uv is None else [(uv[0], z0 / uv[2]), (uv[1], z0 / uv[2]), (uv[1], b / uv[2]), (uv[0], a / uv[2])]
        s.face([(*p, z0), (*q, z0), (*q, b), (*p, a)], m, t, (p + q) / 2 if out is None else out)

    def flat(s, pts, z, m, up=True, size=4.0):
        s.face([(*p, z) for p in pts], m, [(p[0] / size, p[1] / size) for p in pts], UP if up else -UP)

    def ledge(s, p, q, z0, z1, d, m, out, ends=False):
        """a band d proud of the wall p-q"""
        o = np.asarray(out, float) * d; a, b = p + o, q + o
        s.quad(a, b, z0, z1, m, (0, np.linalg.norm(q - p) / 2, 2.0), out)
        s.face([(*p, z1), (*q, z1), (*b, z1), (*a, z1)], m, None, UP); s.face([(*p, z0), (*q, z0), (*b, z0), (*a, z0)], m, None, -UP)
        if ends:
            for c, h in ((p, p - q), (q, q - p)): s.quad(c, c + o, z0, z1, m, (0, d / 2, 2.0), h)

    # ---- the pieces
    def underside(s):
        """the top tier's underside: each rib a downstand over the one below it, the louvre strip leaning out from its foot"""
        i0, i1 = np.searchsorted(s.bs, RAKE[0]), np.searchsorted(s.bs, RAKE[1])
        b = [RAKE[0]] + [float(x) for x in s.bs[i0:i1] if RAKE[0] + 1e-3 < x < RAKE[1] - 1e-3] + [RAKE[1]]
        P = np.array([pol(x, s.wa(x)) for x in b])
        def keep(i, j):   # as few points as hold the wall's line to 3 cm
            if j - i < 2: return []
            e = unit(P[j] - P[i]); d = np.abs((P[i + 1:j] - P[i]) @ np.array([-e[1], e[0]])); k = int(d.argmax())
            return [] if d[k] < 0.03 else keep(i, i + 1 + k) + [i + 1 + k] + keep(i + 1 + k, j)
        K = [0] + keep(0, len(P) - 1) + [len(P) - 1]; bb = [b[k] for k in K]; w = [s.wa(x) for x in bb]
        L = np.concatenate([[0.0], np.cumsum([math.dist(P[a], P[c]) for a, c in zip(K, K[1:])])])
        for i in range(len(bb) - 1):
            A, B = (lambda d, i=i: pol(bb[i], w[i] + d)), (lambda d, i=i: pol(bb[i + 1], w[i + 1] + d)); u = (L[i] / 4.0, L[i + 1] / 4.0)
            for k in range(RIBS):
                z1 = Z_RAKE - k * RIB_H; z0 = z1 - RIB_H; d = 0.03 - k * RIB_IN; p, q = A(d), B(d)
                s.face([(*p, z0), (*q, z0), (*q, z1), (*p, z1)], 'sth_rake', [(u[0], 0), (u[1], 0), (u[1], 1), (u[0], 1)], p + q)
                s.face([(*A(d), z0), (*B(d), z0), (*B(d - RIB_IN), z0), (*A(d - RIB_IN), z0)], 'sth_shade', None, -UP)
            zr = Z_RAKE - RIBS * RIB_H; d = 0.03 - RIBS * RIB_IN; k0, k1 = L[i] / 6.2, L[i + 1] / 6.2; zf = 15.0; v0 = (zf - 17.13) / 2.75
            s.face([(*A(0.05), zf), (*B(0.05), zf), (*B(d), zr), (*A(d), zr)], 'sth_louvre', [(k0, v0), (k1, v0), (k1, 1), (k0, 1)], P[K[i]] + P[K[i + 1]])
        for x, sg in ((RAKE[0], -1), (RAKE[1], 1)):   # its two ends
            r = s.wa(x); o = pol(x + sg, r) - pol(x, r)
            s.face([(*pol(x, r + 0.05), 15.0), (*pol(x, r + 0.05), Z_RAKE), (*pol(x, r - IN), Z_RAKE), (*pol(x, r - IN), 15.0)], 'sth_conc', None, o)

    def concourse(s):
        """the wall itself, the walk behind its parapet, the dark rail on it"""
        for line, zt, m in WALLS:
            pts = [pol(b, max(r, s.wa(b) + 0.1)) for b, r in line]; L = np.concatenate([[0.0], np.cumsum([math.dist(p, q) for p, q in zip(pts, pts[1:])])])
            tw, th = {'sth_new': (16.5, zt), 'sth_sw': (48.5, 17.0)}.get(m, (12.4, zt))
            for i, (p, q) in enumerate(zip(pts, pts[1:])):
                e = unit(q - p); n = np.array([-e[1], e[0]]); n = n if n @ p > 0 else -n
                u = [(L[-1] - x) / (L[-1] if m in ('sth_sw', 'sth_new') else tw) for x in (L[i], L[i + 1])]
                s.quad(p, q, 0.0, zt, m, (*u, th), n)
                ip, iq = pol(bearing(p), min(np.hypot(*p) - 0.3, s.wa(bearing(p)) - 0.3)), pol(bearing(q), min(np.hypot(*q) - 0.3, s.wa(bearing(q)) - 0.3))
                hp, hq = p - n * 0.25, q - n * 0.25; zd = zt - 0.9
                s.face([(*p, zt), (*q, zt), (*hq, zt), (*hp, zt)], 'sth_cap', None, UP); s.quad(hp, hq, zd, zt, 'sth_conc', (0, 1, 2.0), -n)
                s.face([(*hp, zd), (*hq, zd), (*iq, zd), (*ip, zd)], 'sth_conc', None, UP)
                for h in (0.35, 0.7, 1.05): s.mb.beam((*(p - n * 0.12), zt + h), (*(q - n * 0.12), zt + h), 0.05, 0.05, 'sth_steel')
                for t in np.arange(0.0, L[i + 1] - L[i], 2.6): c = p + e * t - n * 0.12; s.mb.beam((*c, zt), (*c, zt + 1.05), 0.05, 0.05, 'sth_steel')
                if m == 'sth_sw':
                    for z0, z1 in SW_LEDGES: s.ledge(p, q, z0, z1, 0.28, 'sth_cap', n)
        (p, q) = pol(*WALLS[0][0][-1]), pol(WALLS[1][0][0][0], max(WALLS[1][0][0][1], s.wa(WALLS[1][0][0][0]) + 0.1))   # the higher wall's end, by Gate 4
        s.quad(pol(74.7, s.wa(74.7) - 0.5), pol(74.7, s.wa(74.7) + 0.1), 16.0, 18.9, 'sth_conc', (0, 0.3, 2.0), pol(76.0, 130.0) - pol(74.7, 130.0))

    def tower(s, k):
        R, e, n, w, df = tower_box(k); _, _, _, zf, zu = TOWERS[k]; L = R + e * w; o = -n
        far = lambda C: next(t for t in np.arange(df, 30.0, 0.1) if np.hypot(*(C + n * t)) <= s.wa(bearing(C + n * t)) - IN); dR, dL = far(R), far(L)
        s.quad(L, R, 0.0, zf, 'sth_twf', (0, 1, zf), o)                                   # the glazed front block
        s.flat([R, L, L + n * df, R + n * df], zf, 'sth_roof')
        s.quad(L + n * df, R + n * df, zf - 0.05, zu, 'sth_twp', (0, w / 8, 19.8), o)      # the taller block behind it
        s.flat([R + n * df, L + n * df, L + n * dL, R + n * dR], zu, 'sth_roof')
        inner = {'N': 'L', 'E': 'L', 'S': 'R', 'W': 'R'}[k[1]]                             # its side to the entrance: three round windows (Gate 6, 2023)
        for C, d, h, side in ((R, dR, -e, 'R'), (L, dL, e, 'L')):
            s.quad(C, C + n * df, 0.0, zf, 'sth_tws', (0, 1, zf), h)
            s.quad(C + n * df, C + n * d, 0.0, zu, 'sth_twr' if side == inner else 'sth_twp', ((d - df) / 8, 0, zu), h)
        for z0 in (14.55, 10.9, 7.35):                                                     # the sills under its three window floors
            z = z0 * zf / 18.2
            for p, q, h in ((L, R, o), (R, R + n * df, -e), (L, L + n * df, e)): s.ledge(p, q, z - 0.36, z, 0.14, 'sth_cap', h)
        for t in (0.17, 0.78):                                                             # two flagpoles, leaning off the front (Gate 7, 2025)
            c = R + e * w * t
            s.mb.beam((*(c + o * 0.3), 4.75), (*(c + o * 1.15), 12.8), 0.11, 0.11, 'sth_teal'); s.mb.beam((*c, 5.35), (*(c + o * 0.42), 5.35), 0.07, 0.07, 'sth_steel')
            s.mb.box((*(c + o * 0.2), 0.0), 0.42, 0.42, 0.2, math.atan2(e[1], e[0]), 'sth_steel', z0=4.6)

    def podium(s, g):
        """a gate's entrance: the folded roof between its towers, glass under it, set back"""
        P, V, Q, n = podium_front(g); _, _, zs, zv = PODIUMS[g]; o = -n
        far = lambda C: next(t for t in np.arange(1.0, 40.0, 0.1) if np.hypot(*(C + n * t)) <= s.wa(bearing(C + n * t)) - 0.2)
        for A, B, za, zb in ((P, V, zs, zv), (V, Q, zv, zs)):
            Ai, Bi = A + n * far(A), B + n * far(B); Ad, Bd = A + n * DOOR_BACK, B + n * DOOR_BACK; h = np.linalg.norm(B - A)
            s.face([(*A, za), (*B, zb), (*Bi, zb), (*Ai, za)], 'sth_pod', [(0, 0), (h / 6, 0), (h / 6, 2.6), (0, 2.6)], UP)
            s.face([(*A, za - SLAB), (*B, zb - SLAB), (*B, zb + 0.06), (*A, za + 0.06)], 'sth_white', None, o)
            s.face([(*A, za - SLAB), (*B, zb - SLAB), (*Bd, zb - SLAB), (*Ad, za - SLAB)], 'sth_white', None, -UP)
            s.quad(Ad, Bd, 0.0, 0.0, 'sth_glass', (0, h / 4, 4.0), o, zp=za - SLAB, zq=zb - SLAB)

    def block(s, k):
        A, V, B = (pol(*k[c][:2]) for c in 'AVB'); zA, zV, zB = (k[c][2] for c in 'AVB'); W, Vu, H = 49.5, 24.4, 19.5; mid = (A + B) / 2
        ends = []
        for C, zc, D, u0, u1 in ((B, zB, k['b'], 0.0, Vu), (A, zA, k['a'], W, Vu)):   # each half, from its outer end to the fold
            L = np.linalg.norm(V - C); e = (V - C) / L; n = np.array([-e[1], e[0]]); n = n if n @ C > 0 else -n
            Dp = pol(*D); g = unit(Dp - C); lb = np.linalg.norm(Dp - C)
            far = next(t for t in np.arange(5.0, 40.0, 0.1) if np.hypot(*(C + g * t)) <= s.wa(bearing(C + g * t)) - IN); Dp = C + g * far
            h = np.array([-g[1], g[0]]); h = h if h @ (C - V) > 0 else -h
            U = lambda t: (u0 + (u1 - u0) * t / L) / W; Z = lambda t: zc + (zV - zc) * t / L
            pic = 'sth_enda' if (C is A and k['slot']) else 'sth_endb'
            F1, S1 = C + e * LAND_F, C + g * LAND_S
            s.quad(F1, V, 0.0, 0.0, 'sth_blk', (U(LAND_F), U(L), H), n, zp=Z(LAND_F), zq=zV)
            s.quad(S1, Dp, 0.0, zc, pic, (LAND_S / 13.5, min(far, 13.45) / 13.5, H), h)
            edges = [0.0] + [z for o in OPEN[::-1] for z in o] + [None]
            for z0, z1 in zip(edges[::2], edges[1::2]):   # the solid bands round the open landings
                s.quad(C, F1, z0, z1, 'sth_blk', (U(0), U(LAND_F), H), n, zp=zc if z1 is None else None, zq=Z(LAND_F) if z1 is None else None)
                s.quad(C, S1, z0, zc if z1 is None else z1, pic, (0, LAND_S / 13.5, H), h)
            I = C + e * LAND_D + g * LAND_D; Fi, Si = F1 + g * LAND_D, S1 + e * LAND_D; c1, c2 = C + g * LAND_D, C + e * LAND_D
            for z0, z1 in OPEN:
                for z, up, m in ((z0, True, 'sth_dark'), (z1, False, 'sth_dark')):
                    s.flat([C, F1, Fi, c1], z, m, up); s.flat([c1, I, Si, S1], z, m, up)
                s.quad(I, Fi, z0, z1, 'sth_dark', (0, 1, 2.0), n); s.quad(I, Si, z0, z1, 'sth_dark', (0, 2, 2.0), h)
                s.quad(F1, Fi, z0, z1, 'sth_conc', (0, 1, 2.0), -e); s.quad(S1, Si, z0, z1, 'sth_conc', (0, 1, 2.0), -g)
                for y in (0.55, 1.05):
                    a, c, d = F1 - n * 0.08, C - n * 0.08 - h * 0.08, S1 - h * 0.08
                    s.mb.beam((*a, z0 + y), (*c, z0 + y), 0.06, 0.06, 'sth_steel'); s.mb.beam((*c, z0 + y), (*d, z0 + y), 0.06, 0.06, 'sth_steel')
            ends.append((C, zc, Dp, e, n, L))
        (B_, zB, Db, *_), (A_, zA, Da, *_) = ends; Vd = pol(bearing(V), s.wa(bearing(V)) - IN)
        for C, zc, D, e, n, L in ends:                    # its two roofs, falling to the fold; five round vents on each
            s.face([(*C, zc), (*V, zV), (*Vd, zV), (*D, zc)], 'sth_roof', [(p[0] / 4, p[1] / 4) for p in (C, V, Vd, D)], UP)
            for j in range(5):
                t = 3.6 + 3.95 * j; c = C + e * t - n * 1.6; z = zc + (zV - zc) * t / L
                s.mb.cyl((*c, 0.0), 0.55, z - 0.1, z + 0.35, 'sth_cap', n=10, top='sth_dark')
        P = {c: pol(*k[c][:2]) for c in ('pA', 'pV', 'pB', 'pa', 'pb')}; z = {c: k[c][2] for c in ('pA', 'pV', 'pB')}; z0 = zV - 0.2
        for a, c in (('pB', 'pV'), ('pV', 'pA')): s.quad(P[a], P[c], z0, 0.0, 'sth_plant', (0, np.linalg.norm(P[a] - P[c]) / 10, 5.0), mid, zp=z[a], zq=z[c])
        Pv = pol(bearing(P['pV']), s.wa(bearing(P['pV'])) - 0.5)
        for f, r, sg in (('pA', 'pa', -1), ('pB', 'pb', 1)):
            g = unit(P[r] - P[f]); far = next(t for t in np.arange(3.0, 30.0, 0.1) if np.hypot(*(P[f] + g * t)) <= s.wa(bearing(P[f] + g * t)) - 0.5); D = P[f] + g * far
            s.quad(P[f], D, z0, z[f], 'sth_plant', (0, far / 10, 5.0), pol(bearing(P[f]) + sg, 130) - pol(bearing(P[f]), 130))
            s.face([(*P[f], z[f]), (*P['pV'], z['pV']), (*Pv, z['pV']), (*D, z[f])], 'sth_plant', [(0, .2), (1, .2), (1, .8), (0, .8)], UP)

    def low_box(s):
        """beside Gate 7: the dark box for passes and envelopes (photo 2025), against the tower and the ramp block"""
        R, e, n, w, df = tower_box('7E'); a, c = pol(194.6, 123.85), R + n * df * 0.55; z = 5.2
        s.quad(a, c, 0.0, z, 'sth_dark', (0, 2, 2.0)); s.flat([a, c, pol(198.6, 120.5), pol(194.6, 120.3)], z, 'sth_pod')

    def glass_box(s):
        S, N = pol(*NE['S']), pol(*NE['N']); e = unit(N - S); n = np.array([-e[1], e[0]]); n = n if n @ S > 0 else -n
        S2 = S + n * NE['out'] - e * 0.65; N2 = N + n * NE['out']; b0, b1 = RAKE[0], SPAN[0]
        W = lambda b, d=0.0: pol(b, s.wa(b) + d)
        for P, Q, z0, z1 in ((S, N, NE['step'], NE['top']), (S2, N2, NE['foot'], NE['step'])):
            L = np.linalg.norm(Q - P); k = int(round(L / 1.3)); p = L / k; d = 0.16
            for j in range(k):                            # pleated glass: a flat, a step back, a flat, a step out
                q = [P + e * p * (j + f) - n * g for f, g in ((0, 0), (0.66, 0), (0.66, d), (1, d), (1, 0))]
                for i, (a, c) in enumerate(zip(q, q[1:])):
                    if np.linalg.norm(a - c) < 1e-6: continue
                    u = ((0.02, 0.79), (0.80, 0.86), (0.88, 1.28), (0.80, 0.86))[i]
                    s.quad(a, c, z0, z1, 'sth_ne', (u[0] / 7.8, u[1] / 7.8, 6.6), n if i % 2 == 0 else (e if i == 1 else -e))
            s.ledge(P, Q, z1 - 0.12, z1 + 0.06, 0.08, 'sth_cap', n, True)
        zs, zt, zf = NE['step'], NE['top'], NE['foot']
        s.face([(*S2, zs), (*N2, zs), (*(N - n * 0.2), zs), (*(S - n * 0.2), zs)], 'sth_cap', None, UP)
        ring = [W(b, -0.3) for b in np.linspace(b0, b1, 7)]
        for a, c, p, q in zip(ring, ring[1:], np.linspace(S, N, 7), np.linspace(S, N, 7)[1:]): s.face([(*p, zt), (*q, zt), (*c, zt), (*a, zt)], 'sth_podr', None, UP)
        out = pol(b0 + 1, 130) - pol(b0, 130); Sb = W(b0 + 0.3, -0.3)
        s.quad(S, Sb, zs, zt, 'sth_ne', (0, np.linalg.norm(S - Sb) / 7.8, 6.6), out); s.quad(S2, Sb, zf, zs, 'sth_ne', (0, np.linalg.norm(S2 - Sb) / 7.8, 6.6), out)
        s.quad(N, W(b1), zs, zt, 'sth_ne', (0, 1, 6.6), -out); s.quad(N2, W(b1), zf, zs, 'sth_ne', (0, 1, 6.6), -out)
        S3, N3 = S2 - n * NE['back'], N2 - n * NE['back']   # the open ground floor under it: soffit, dark back wall, pale foot
        s.face([(*S2, zf), (*N2, zf), (*N3, zf), (*S3, zf)], 'sth_dark', None, -UP); s.quad(S3, N3, 0.9, zf, 'sth_dark', (0, 8, 2.0), n); s.quad(S3, N3, 0.0, 0.9, 'sth_cap', (0, 8, 2.0), n)
        s.quad(S3, Sb, 0.0, zf, 'sth_conc', (0, 2, 2.0), out)
        for t in np.linspace(0.02, 0.98, 5): c = S2 + (N2 - S2) * t - n * 0.5; s.mb.beam((*c, 0.0), (*c, zf), 0.45, 0.45, 'sth_cap')

    def city(s, end):
        """the wall under the city end's screen: from its near corner to the Ponsford end wall (end: that wall's foot)"""
        C = pol(*CITY[0]); zt = CITY[1]; E = np.array(end, float); b0 = CITY[0][0]; o = pol(233.0, 130) - pol(235.0, 130)
        s.quad(E, C, 0.0, zt, 'sth_city', (0, 1, 24.0), C + E)
        i0, i1 = pol(b0, s.wa(b0) - 0.4), pol(SPAN[1], s.wa(SPAN[1]) - 0.2); m0, m1 = pol(240.0, s.wa(240.0) - 0.3), pol(244.5, s.wa(244.5) - 0.3)
        for a, c, p, q in ((i0, m0, 0, .365), (m0, m1, .365, .71), (m1, i1, .71, 1)): s.face([(*a, zt), (*c, zt), (*(C + (E - C) * q), zt), (*(C + (E - C) * p), zt)], 'sth_podr', None, UP)
        s.quad(C, i0, 0.0, zt, 'sth_conc', (0, 2, 2.0), o)
        W = pol(*WALLS[-1][0][-1]); a, c = pol(RAKE[1], s.wa(RAKE[1]) + 0.35), pol(b0, s.wa(b0) + 0.35)   # the dark slot between it and Gate 7's wall
        s.quad(a, c, 0.0, zt, 'sth_dark', (0, 1, 2.0)); s.flat([a, c, i0, pol(RAKE[1], s.wa(RAKE[1]) - 0.4)], zt, 'sth_podr')
        s.quad(W, a, 0.0, WALLS[-1][1], 'sth_conc', (0, 1, 2.0), -o)
        s.quad(a, pol(RAKE[1], s.wa(RAKE[1]) - IN), 15.0, zt, 'sth_conc', (0, 1, 2.0), -o)


def trim(mb, back, pull):
    """draw in behind the ribbed underside what the stand's own rows, aisles and step ends pushed out through it"""
    w = Wall(None, back)
    def lim(b, z):
        if not RAKE[0] <= b <= RAKE[1] or not 15.0 < z <= Z_RAKE + 0.02: return None
        zr = Z_RAKE - RIBS * RIB_H
        d = 0.03 - (math.floor(max(0.0, Z_RAKE - z) / RIB_H + 1e-6) + 1) * RIB_IN if z > zr else 0.05 + (z - 15.0) / (zr - 15.0) * (-0.02 - RIBS * RIB_IN)
        return w.wa(b) + d - 0.05
    pull(mb, 'south wall', lim)


def build(mb, back, end):
    """back: the stand's own back wall, [(bearing, radius)] going round; end: the point on the Ponsford end wall (x, y)"""
    w = Wall(mb, back)
    w.underside(); w.concourse(); w.glass_box(); w.low_box(); w.city(end)
    for k in TOWERS: w.tower(k)
    for g in PODIUMS: w.podium(g)
    for k in BLOCKS: w.block(k)
    print('south wall: %d faces laid, b %.1f-%.1f; 3 ramp blocks, %d towers, %d entrance roofs' % (w.n, *SPAN, len(TOWERS), len(PODIUMS)))
