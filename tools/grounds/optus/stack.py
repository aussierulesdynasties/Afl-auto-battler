"""Optus Stadium, finish.py's second half: the levels of the long sides, to photos 2a and 04 (their solved cameras agree to
about 0.3 m), and the parts between the tiers.

  - the lower tier all round: 22 rows 0.8 m deep from a wall 1.15 m high, rising 0.2-0.23 m a row (it was 0.3), its stairs,
    tunnels, fence and the raised block over the north's middle where photos 1a and 2a show them;
  - north: a standing strip behind the last row; club balcony 7.9-8.6 m,
    suites 12.3-13.1 and 16.0-16.9, the top tier's front 19.25-20.0 with its three front rows back (they stood 0.7-1.6 m
    higher); columns, their struts and the V struts where 2a shows them;
  - its east corner: each balcony stops where the photo's does, a set-back slab and a grey beam run on behind to the end
    stand's sloping concrete side, two tall columns, a leaning one;
  - field level: a dark lounge under a pale slab edge, the team benches in its middle, the white player tunnel;
  - white hoops along the back of the lower tier, railings with posts on every front, the ribbon board at its real height.
Lengths in metres, glb axes (x east, y up, z south). A place is (station 0-799, d outward from the middle tier's back line, height).
"""
import math
import numpy as np

COL = [16.0 * k for k in range(7, 22)]                       # north columns, one under every roof truss
COLS = [16.0 * k for k in range(32, 47)]                     # south columns
A0, B0, C0 = 103.3, 111.2, 110.6                             # where the two suite levels and the club balcony stop (east)
A1, B1, C1 = 344.8, 336.5, 337.6                             # and at the west end (04)
EDGE = 96.7                                                  # the end stand's side
# the top tier: an aisle midway between every two trusses, each with its entrance; open bays between four pairs of them, a
# terrace in the middle of the north (1a, 1b, 1c; 1a's camera solved on the trusses' own spacing, 0.25 m)
TOP = [8.0 + 16 * k for k in range(50)]
BAYS = [(120, 136), (312, 328), (520, 536), (712, 728)]
MID = (216, 232)
DARK = [.72, .74, .7, .65, .55, .5, .47, .48, .45, .45, .35, .25, .2, .17, .14, .08, .03, .02, .01, 0, 0, 0, 0]      # the share of dark chairs in each of its rows, front to back
KN = ([8.6, 9.0, 9.6, 11.5, 13.6, 14.5, 15.6, 17.5, 18.4, 19.5], [7.9, 8.15, 8.6, 10.45, 12.3, 13.1, 14.2, 16.0, 16.9, 18.0])      # north heights: build.py's, the photos'
# the lower tier (2a, 1a and 04, solved apart, agree): 22 rows 0.8 m deep from a wall 1.15 m high, rising 0.2-0.23 m a row by station
FOOT, ROWS, RISE = 1.15, 22, ([0, 96, 140, 225, 310, 360, 450, 540, 624, 700, 760, 800], [.21, .21, .205, .202, .202, .205, .21, .221, .232, .226, .212, .21])
LOUNGE, LROW, BENCH = (165.1, 280.5), 4, (206.5, 243.4)      # the open lounge under the north's first four rows, the team benches (1a)
BLOCK, BROW, BUP = (202.2, 247.9), 13, .36                   # the raised rows behind the benches: its sides, its first row, how much higher
# the lower tier's aisles: 1a the north, 2a the east and the south-east, 04 the north-west; the west mirrors the east, the south keeps its spacing. A pair: a stair along a tunnel's side, its place at row 0 and at row 17
AISLES = [15.5, 34.6, 50.7, 66.7, 83.3, 93.6, 105.2, (123.7, 121.2), 135.2, 151.9, 172.0, 187.7, 203.4, 217.2, 232.4, 246.5, 263.3, 278.0, 294.0, 311.2, 325.7, 342.9, 354.2, 366.0, 381.2, 399.0, 415.0, 434.5, 450.5, 467.0, 483.5, 499.5,
          516.3, 533.0, 549.8, 566.5, 583.3, 600.0, 616.8, 632.8, 651.0, 666.0, 682.0, 698.5, 716.1, 733.9, 750.5, 765.5, 783.0, 799.2]
BSTAIR, BESIDE = [203.1, 218.2, 230.5, 247.0], [201.2, 248.9]      # the raised rows' own stairs, the ones beside them
# field tunnels: inner sides at the front, at the back row, that row, the lintel's foot (row, height), the tops of the two sides (row, height), the row where the lintel stands upright
LONG = lambda r, z: [[(0, 1.95), (r, z)]] * 2
SMALL = [(0, 1.9), (4.5, 3.0), (8.7, 3.0)], [(0, .7), (3.4, .75), (3.6, 2.4), (4.5, 3.0), (8.7, 3.0)]
TUNNELS = [((112.9, 122.6), (111.9, 120.4), 17, (15.5, 3.8), LONG(17, 5.0)), ((327.4, 336.2), (328.2, 335.3), 17, (15.5, 3.8), LONG(17, 5.0)), ((721.0, 728.9), (721.2, 727.6), 18.25, (17, 4.25), LONG(18.25, 5.6)),
           ((160.9, 164.6), (160.9, 164.6), 8.7, (4.5, 1.78), SMALL, 4.5), ((281.0, 284.2), (281.0, 284.2), 8.7, (4.5, 1.78), SMALL[::-1], 4.5)]
# the middle tier: build.py's aisles and the photos' places for them (none: one too many), the box seats' sides, the south's east wall
MOVE = [(753.5, 760), (769.2, 776), (784.7, 792), (0.0, None), (15.3, 8), (30.5, 24), (45.7, 40), (61.0, 56), (76.4, 72), (91.9, 88), (359.8, 360), (375.0, 376), (389.9, 392), (404.7, 408), (419.3, 424), (433.9, 440), (448.4, None), (463.0, 456), (477.6, 472), (492.4, 488)] + list(zip(
    [507.3, 522.5, 537.9, 553.7, 569.7, 586.2, 603.0, 620.0, 637.1, 654.2, 671.3, 688.2, 704.9, 721.3, 737.6], [501.5, 516.5, 531.6, 546.6, 561.7, 576.7, 591.8, 606.8, 621.9, 636.9, 685.4, 700.6, 716.1, 731.7, 746.6]))
LOGE, SW, SUITES = (654.2, 678.9), 753.8, 746.4


def bar(a, b, w):
    """A thin rail or post, four sides."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 1.0, 0]); L = np.linalg.norm(u); u = np.array([1.0, 0, 0]) if L < 1e-3 else u / L; v = np.cross(u, d); r = [(u * x + v * y) * w / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; T = []
    for i in range(4): p, q = r[i], r[(i + 1) % 4]; T += [[a + p, a + q, b + q], [a + p, b + q, b + p]]
    return T


def quad(a, b, c, d): return [[a, b, c], [a, c, d]]


def tube(a, b, r, n=12):
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1.0]); u /= np.linalg.norm(u); v = np.cross(u, d); R = [(u * math.cos(t) + v * math.sin(t)) * r for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]; T = []
    for i in range(n): T += quad(a + R[i], a + R[(i + 1) % n], b + R[(i + 1) % n], b + R[i])
    return T


class Bowl:
    def __init__(self, npz, G):
        self.LD = npz["ld"] * [1, -1]; self.EN = npz["en"] * [1, -1]; self.n = len(self.LD); a = math.radians(-11.07); x, z = self.LD[:, 0] + 27.32, self.LD[:, 1] - 5.16
        self.wa = np.degrees(np.arctan2(math.sin(a) * x - math.cos(a) * z, math.cos(a) * x + math.sin(a) * z)); self.N = (self.wa > 31) & (self.wa < 149); self.S = (self.wa > -149) & (self.wa < -31)
        self.T = np.stack([-self.EN[:, 1], self.EN[:, 0]], 1); self.T *= np.sign(((np.roll(self.LD, -1, 0) - self.LD) * self.T).sum())
        ramp = np.clip(np.minimum((self.wa - 31) / 20, (149 - self.wa) / 40), 0, 1); sm = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
        self.ZUF = 20.7 + .8 * ramp; self.ZU0 = 20.7 - .7 * sm((self.wa - 31) / 8) * (1 - sm((self.wa - 141) / 8)); self.kt = np.maximum(0, np.ceil((self.ZUF - self.ZU0) / ((33.5 - self.ZU0) / 24) - .02)).astype(int)
        def ring(mat, h):
            V = G.tris("optus", mat)[0].reshape(-1, 3); i, f, d, ok = self.where(V[:, [0, 2]]); k = ok & ((f < .02) | (f > .98)) & (abs(V[:, 1] - (h if np.isscalar(h) else h[i])) < .03); o = np.full(self.n, np.inf); np.minimum.at(o, np.where(f > .98, i + 1, i)[k] % self.n, d[k]); g = np.isfinite(o); return np.interp(np.arange(self.n), np.where(g)[0], o[g], period=self.n)
        self.LE, self.LA, self.LB, self.LX = ring("optus_slab", self.ZUF), ring("seats", 2.0), ring("concrete", 6.5), ring("optus_slab", 9.6); self.LC = -15.57; self.LS = -3.61
        self.LB = np.where(self.N, self.LX, self.LB); self.row_up = (ring("optus_tread", self.ZU0 + (33.5 - self.ZU0) / 2) - self.LE) / 12

    def where(self, P):
        """(station, place on to the next one, d, found) of points (x, z)."""
        c = np.array([-24.77, 7.65]); n = self.n; an = np.arctan2(*(self.LD - c).T[::-1]); s = np.argsort(an); g = s[np.clip(np.searchsorted(an[s], np.arctan2(P[:, 1] - c[1], P[:, 0] - c[0])), 0, n - 1)]; o, f, d, b = np.zeros(len(P), int), np.zeros(len(P)), np.zeros(len(P)), np.full(len(P), 99)
        for k in range(-30, 31):
            i = (g + k) % n; j = (i + 1) % n; q, w = P - self.LD[i], P - self.LD[j]; u, v = (q * self.T[i]).sum(1), (w * self.T[j]).sum(1); e = (q * self.EN[i]).sum(1); m = (u >= -1e-6) & (v < 1e-6) & (e > -60) & (abs(k) < b)
            t = np.where(abs(u - v) > 1e-9, u / np.where(abs(u - v) > 1e-9, u - v, 1), 0); b[m] = abs(k); o[m] = i[m]; f[m] = t[m]; d[m] = (e * (1 - t) + (w * self.EN[j]).sum(1) * t)[m]
        return o, f, d, b < 99

    def slide(self, V, by):
        """Triangles moved along the ring by some stations, their distance from its front line kept."""
        P = V.reshape(-1, 3); i, f, d, _ = self.where(P[:, [0, 2]]); return np.array([self.at(s + by, x + self.ring(self.LE, s + by) - self.ring(self.LE, s), y) for s, x, y in zip(i + f, d, P[:, 1])]).reshape(V.shape)

    def shift(self, V, by):
        """Triangles moved along the ring by some stations, their distance out kept."""
        P = V.reshape(-1, 3); i, f, d, _ = self.where(P[:, [0, 2]]); return np.array([self.at(s + by, x, y) for s, x, y in zip(i + f, d, P[:, 1])]).reshape(V.shape)

    def rise(self, s): return float(np.interp(s % self.n, *RISE))
    def tread(self, r, up=False): return lambda s: FOOT + self.rise(s) * r + (BUP if up else 0)      # the lower tier's row r
    def rake(self, s, r): return self.tread(r, BLOCK[0] < s % self.n < BLOCK[1] and r >= BROW)(s)
    def cap(self, s): return self.tread(ROWS)(s)
    def ru(self, r): return lambda s: self.ring(self.LE, s) + self.ring(self.row_up, s) * r      # the top tier's row r: its front edge, its height
    def zu(self, r, o=0): return lambda s: self.ring(self.ZU0, s) + (33.5 - self.ring(self.ZU0, s)) / 24 * r + o
    def ring(self, R, s): return R if np.isscalar(R) else float(np.interp(s % self.n, np.arange(self.n + 1), np.r_[R, R[0]]))
    def at(self, s, d, z): s %= self.n; i = int(s); f = s - i; j = (i + 1) % self.n; p = self.LD[i] * (1 - f) + self.LD[j] * f + d * (self.EN[i] * (1 - f) + self.EN[j] * f); return np.array([p[0], z, p[1]])
    def band(self, R0, z0, R1, z1, s0, s1):
        """A strip between two rings (d: a ring, a number or a function of the station), station by station."""
        g = lambda R, s: R(s) if callable(R) else self.ring(R, s); T = []; s = s0
        while s < s1 - 1e-6: e = min(math.floor(s + 1 + 1e-6), s1); T += quad(self.at(s, g(R0, s), g(z0, s)), self.at(e, g(R0, e), g(z0, e)), self.at(e, g(R1, e), g(z1, e)), self.at(s, g(R1, s), g(z1, s))); s = e
        return T
    def plate(self, s, P, w):
        """An upright plate standing along station s: outline P of (d, z), w metres thick."""
        ds = w / .8 / 2; A, B = [self.at(s - ds, *p) for p in P], [self.at(s + ds, *p) for p in P]; T = []
        for i in range(1, len(P) - 1): T += [[A[0], A[i], A[i + 1]], [B[0], B[i], B[i + 1]]]
        for i in range(len(P)): k = (i + 1) % len(P); T += quad(A[i], A[k], B[k], B[i])
        return T


def railing(W, B, R, z, s0, s1, h=1.05, step=1.9, off=.08, top=True, w=.045):
    """Posts every `step` stations (0.8 m each) with a top rail."""
    n = max(1, int(round((s1 - s0) / step))); g = lambda R, s: R(s) if callable(R) else B.ring(R, s); P = [B.at(s, g(R, s) + off, g(z, s)) for s in np.linspace(s0, s1, n + 1)]; T = []
    for p in P: T += bar(p, p + [0, h, 0], w)
    if top:
        for p, q in zip(P, P[1:]): T += bar(p + [0, h, 0], q + [0, h, 0], .055)
    W.add("front_rail", T)


def mouth(W, B, front, back, r1, foot, tops, hd=None):
    """A field tunnel through the lower tier: two concrete sides, a lintel over it, dark inside; W.cuts takes the rows out.

    front, back: its sides' stations at the fence line and at row r1. foot: the lintel's foot (row, height). tops: each side's
    top edge from the front, (row, height). hd: the row of the lintel's top where it stands upright (none: it leans to r1)."""
    t = .4; P = lambda s, r, z: B.at(s, B.ring(B.LA, s) + .8 * r, z); side = lambda k, r: front[k] + (back[k] - front[k]) * r / r1; zt = tops[0][-1][1]; zi = foot[1]; F = [P(front[k], 0, 0) for k in (0, 1)]; K = [P(back[k], r1, 0) for k in (0, 1)]; Y = np.array([0, 1.0, 0]); N = []
    for k in (0, 1):
        d = K[k] - F[k]; L = np.linalg.norm(d); d /= L; n = np.array([-d[2], 0, d[0]]); n *= np.sign((F[k] - F[1 - k]) @ n); N.append((n, d)); a = F[k] + n * t / 2; O = [a] + [a + d * L * r / r1 + Y * z for r, z in tops[k]] + [a + d * (L + .5) + Y * zt, a + d * (L + 3) + Y * (zi - .1), a + d * (L + 3)]; T = []
        for q in (-1, 1): Z = [o + n * q * t / 2 for o in O]; T += [[Z[0], Z[i], Z[i + 1]] for i in range(1, len(Z) - 1)] if len(tops[k]) == 2 else [x for i in range(1, len(Z) - 2) for x in quad(Z[i] * [1, 0, 1], Z[i + 1] * [1, 0, 1], Z[i + 1], Z[i])]
        for i in range(1, len(O) - 1): T += quad(O[i] - n * t / 2, O[i + 1] - n * t / 2, O[i + 1] + n * t / 2, O[i] + n * t / 2)
        W.add("tunnel_white", T + quad(O[0] - n * t / 2, O[0] + n * t / 2, O[1] + n * t / 2, O[1] - n * t / 2))
        for p, q in zip(O[1:], O[2:len(tops[k]) + 1]):      # a low rail on its top
            p, q = p + Y * .22, q + Y * .22
            if np.linalg.norm((q - p)[[0, 2]]) > .5: W.add("front_rail", bar(p, q, .05) + sum([bar(p + (q - p) * f - Y * .22, p + (q - p) * f, .04) for f in np.linspace(.02, .98, max(2, int(np.linalg.norm(q - p) / 1.6)))], []))
    r0 = foot[0]; hd = r1 if hd is None else hd; f = [P(side(k, r0), r0, zi) for k in (0, 1)]; h = [P(side(k, hd), hd, zt) for k in (0, 1)]; b = [K[k] + Y * zt for k in (0, 1)]; e = [K[k] + N[k][1] * .2 + Y * zt for k in (0, 1)]; far = [K[k] + N[k][1] * 3 for k in (0, 1)]
    W.add("tunnel_white", quad(f[0], f[1], h[1], h[0]) + (quad(h[0], h[1], b[1], b[0]) if hd < r1 else []) + quad(b[0], b[1], e[1], e[0]) + quad(e[0] - Y * .6, e[1] - Y * .6, e[1], e[0])); W.add("door_dark", quad(f[0], f[1], far[1] + Y * zi, far[0] + Y * zi) + quad(far[0], far[1], far[1] + Y * zi, far[0] + Y * zi)); W.add("strut_dark", quad(F[0] + Y * .02, F[1] + Y * .02, far[1] + Y * .02, far[0] + Y * .02))
    dm = (N[0][1] + N[1][1]) / 2; dm /= np.linalg.norm(dm); pl = [(N[k][0], (F[k] + N[k][0] * (t - .1)) @ N[k][0]) for k in (0, 1)] + [(dm, (K[0] + K[1]) / 2 @ dm + .15), (-dm, 2.0 - (F[0] + F[1]) / 2 @ dm), (Y, 7.0)]; W.cuts.append(pl); W.mouths.append(pl)


def aisles_at(r):
    """The gaps in row r of the lower tier, round the ring: (station, half its width in metres to the next chair's middle)."""
    a = [(np.interp(r, [0, 17], x) if isinstance(x, tuple) else x, .73 if isinstance(x, tuple) else .83) for x in AISLES]; b0, b1 = BLOCK
    if r < BROW: return sorted(a)
    a = [x for x in a if not b0 < x[0] < b1] + [(x, .83) for x in BSTAIR] + [(b0, .4), (b1, .4)]
    return sorted(a + ([(x, .83) for x in BESIDE] if r > BROW else []))


def lower(G, B, W, Q, tier):
    """The lower tier, laid from the photos: 22 rows from a wall a metre high, their chairs and half steps, the raised rows
    behind the benches, the tunnels, the wall and its fence, the standing strip behind (2a, 1a, 04: three cameras agree)."""
    V, N, U = G.tris("optus", "seats"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); keep = ~(ok & (C[:, 1] < 8.7) & (d < -10)); la = lambda r: (lambda s: B.ring(B.LA, s) + .8 * r); a0, a1 = LOUNGE; b0, b1 = BLOCK; nv, nu = [], []
    def strip(R0, z0, R1, z1, s0, s1, v0, v1):      # treads and risers in the bowl's own paint: a piece every two stations
        e = [s0] + [x for x in range(int(math.ceil(s0 / 2 + 1e-6)) * 2, int(math.ceil(s1)), 2) if s0 + .3 < x < s1 - .3] + [s1]
        for p, q in zip(e, e[1:]): A, D, E, F = B.at(p, R0(p), z0(p)), B.at(q, R0(q), z0(q)), B.at(q, R1(q), z1(q)), B.at(p, R1(p), z1(p)); u0, u1 = p * .065625, q * .065625; nv.extend([[A, D, E], [A, E, F]]); nu.extend([[[u0, v0], [u1, v0], [u1, v1]], [[u0, v0], [u1, v1], [u0, v1]]])
    for r in range(ROWS):
        v = .95 - .00465 * min(r, 13)
        for p, q in [(a1, a0 + B.n)] + ([(a0, a1)] if r >= LROW else []):
            for x0, x1 in ([(p, b0), (b0, b1), (b1, q)] if p == a0 and r >= BROW else [(p, q)]):
                z, y = B.tread(r, x0 == b0), B.tread(r - 1, x0 == b0 and r > BROW); strip(la(r), z, la(r + 1), z, x0, x1, v, v - .0028)
                if r and not (p == a0 and r == LROW): strip(la(r), y, la(r), z, x0, x1, v + .0019, v)
    nv = np.array(nv); nn = np.cross(nv[:, 1] - nv[:, 0], nv[:, 2] - nv[:, 0]); L = np.linalg.norm(nn, axis=1); g = L > 1e-9; nn = nn[g] / L[g][:, None]; nn *= np.where(nn[:, 1:2] < -.5, -1, 1); nv = nv[g]
    side = abs(nn[:, 1]) < .5; c = nv.mean(1) - [-24.77, 0, 7.65]; nn[side] *= -np.sign((nn[side] * c[side]).sum(1))[:, None]      # treads face up, risers the ground
    G.put("optus", "seats", np.concatenate([V[keep], nv]), np.concatenate([N[keep], np.repeat(nn[:, None], 3, 1)]), np.concatenate([U[keep], np.array(nu)[g]]))
    for t in TUNNELS: mouth(W, B, *t)
    inside = lambda p, m=.35: any(all(np.asarray(p) @ n < d + (m if n[1] == 0 else 0) for n, d in pl) for pl in W.mouths)
    # chairs and half steps
    old = tier == "lo"; Q, tier = Q[~old], tier[~old]; new, S, T = [], [], []; loc = lambda s, d: np.linalg.norm(B.at(s + .5, d, 0) - B.at(s - .5, d, 0))
    for r in range(ROWS):
        A = aisles_at(r)
        for (a, ga), (b, gb) in zip(A, A[1:] + [(A[0][0] + B.n, A[0][1])]):
            m = (a + b) / 2; w = loc(m, B.ring(B.LA, m) + .8 * r + .42); u0, u1 = a + ga / w, b - gb / w
            if u1 < u0: continue
            for x in np.linspace(u0, u1, max(1, int((u1 - u0) * w / .497)) + 1):
                if r < LROW and a0 - .5 < x % B.n < a1 + .5: continue
                p = B.at(x, B.ring(B.LA, x) + .8 * r + .42, float(B.rake(x, r)))
                if not inside(p): new.append([p[0], p[1], p[2], *(-B.EN[int(x) % B.n])]); S.append("lob" if b0 < x % B.n < b1 and r >= BROW else "lo")
        if r == ROWS - 1: continue
        for a, ga in A:
            if ga < .7 or (r < LROW and a0 < a < a1) or (r == BROW - 1 and b0 < a < b1): continue
            d = B.ring(B.LA, a) + .8 * r; w = (.5 if ga < .8 else .6) / loc(a, d); z = float(B.rake(a, r)); up = np.array([0, B.rise(a) / 2, 0]); c = [B.at(a + q * w, d + o, z) for o in (.4, .8) for q in (-1, 1)]
            if inside(c[0], .1) or inside(c[1], .1): continue
            T += quad(c[0], c[1], c[1] + up, c[0] + up) + quad(c[0] + up, c[1] + up, c[3] + up, c[2] + up) + quad(c[0], c[2], c[2] + up, c[0] + up) + quad(c[1], c[3], c[3] + up, c[1] + up)
    G.put("aisle_steps", "aisle_step", T)
    # the raised rows: a wall across the lower ones, a glass front, a sloping wall at each side
    zb = lambda o: (lambda s: FOOT + B.rise(s) * BROW + o); W.add("suite_wall", B.band(la(BROW), zb(-.25), la(BROW), zb(.63), b0, b1) + B.band(la(BROW), zb(.63), la(BROW + .2), zb(.63), b0, b1)); railing(W, B, la(BROW + .1), zb(.63), b0, b1, .52)
    for s in (b0, b1): z = zb(0)(s); W.add("suite_wall", B.plate(s, [(la(BROW)(s), z - .3), (la(BROW)(s), z + .7), (la(ROWS)(s), z + 2.85), (la(ROWS)(s), z + 1.2)], .2))
    hoops(W, B, [(s, BROW + .12, FOOT + B.rise(s) * BROW, 1.15) for s in BESIDE])
    # the wall at the ground: a metre of concrete, its coping, a fence of upright bars; none across a tunnel or the lounge
    cut = sorted([(t[0][0] - .5, t[0][1] + .5) for t in TUNNELS if not a0 - 6 < t[0][0] < a1 + 6] + [(min(t[0][0] for t in TUNNELS if a0 - 6 < t[0][0] < a1 + 6) - .5, max(t[0][1] for t in TUNNELS if a0 - 6 < t[0][0] < a1 + 6) + .5)])
    for s0, s1 in zip([c[1] for c in cut], [c[0] for c in cut[1:]] + [cut[0][0] + B.n]):
        W.add("suite_wall", B.band(la(0), 0, la(0), FOOT, s0, s1)); W.add("rail_pale", B.band(la(-.05), FOOT - .1, la(-.05), FOOT + .02, s0, s1) + B.band(la(-.05), FOOT + .02, la(.3), FOOT + .02, s0, s1)); fence(W, B, la(.05), lambda s: FOOT + .02, s0, s1, .86)
    slab = lambda s: float(B.rake(s, LROW)) + .02; fence(W, B, la(LROW + .1), slab, a0, a1, .62)
    # the lounge under the north's front rows: a slab edge, glass behind it, a low rail at the grass; the benches in its middle (1a, 2a)
    p, q = BENCH; W.add("suite_wall", B.band(la(LROW - .05), 1.48, la(LROW - .05), slab, a0, a1) + B.band(la(LROW - .05), slab, la(LROW + .3), slab, a0, a1) + B.band(la(LROW - .05), 1.48, la(LROW + .6), 1.48, a0, a1)); W.add("rail_pale", B.band(la(LROW - .08), 1.46, la(LROW - .08), 1.52, a0, a1))
    for s in (a0, a1): W.add("suite_wall", B.plate(s, [(la(LROW - .8)(s), 0), (la(LROW - .8)(s), 1.5), (la(LROW - .05)(s), 2.0), (la(LROW + .6)(s), 2.0), (la(LROW + .6)(s), 0)], .3))
    for x0, x1 in ((a0, p), (q, a1)):
        W.add("strut_dark", B.band(la(-.15), .03, la(LROW + .5), .03, x0, x1)); W.add("door_dark", B.band(la(LROW + .5), 0, la(LROW + .5), .8, x0, x1)); W.add("lounge_glass", B.band(la(LROW + .5), .8, la(LROW + .5), 1.5, x0, x1)); railing(W, B, la(-.1), lambda s: 0, x0, x1, .55, off=0, step=1.87, w=.05)
        for s in np.arange(x0 + .7, x1, 1.4): W.add("strut_dark", bar(B.at(s, la(LROW + .45)(s), 0), B.at(s, la(LROW + .45)(s), 1.5), .08))
    door = [(p, p + 3.3), (q - 3.4, q)]; W.add("suite_wall", B.band(la(0), 1.84, la(LROW - .05), 2.1, p, q) + B.band(la(0), 1.72, la(0), 1.84, p, q) + B.band(la(1.2), 0, la(1.2), .84, p + 3.3, q - 3.4) + B.band(la(.2), .03, la(1.2), .03, p, q)); W.add("door_dark", B.band(la(1.2), .84, la(1.2), 1.84, p + 3.3, q - 3.4) + sum([B.band(la(.15), 0, la(.15), 1.76, *x) for x in door], []))
    for s in (p, q): W.add("suite_wall", B.plate(s, [(la(-.05)(s), 0), (la(-.05)(s), .75), (la(1.0)(s), 1.8), (la(LROW + .6)(s), 1.8), (la(LROW + .6)(s), 0)], .12))      # the benches' side walls (1a)
    for s in (p, p + 1.7, p + 3.3, 214.6, 222.1, 227.6, 234.6, q - 3.4, q - 1.7, q): W.add("rail_pale", bar(B.at(s, la(0)(s), 0), B.at(s, la(0)(s), 1.8), .1))
    for s in np.arange(p + 4.6, q - 3.6, 1.35): W.add("rail_pale", bar(B.at(s, la(1.17)(s), .84), B.at(s, la(1.17)(s), 1.84), .05))
    for x0, x1 in ((p + 5, 215.4), (215.8, 221.6), (222.8, 226.9), (228.2, 233.8), (234.2, 238.9)): W.add("bench_grey", B.band(la(.35), .42, la(.8), .42, x0, x1) + B.band(la(.35), .28, la(.35), .42, x0, x1) + B.band(la(.95), .5, la(.95), .85, x0, x1))
    # behind the last row: a standing strip to a dark concourse, drink benches where the photos show them
    top = lambda s: B.cap(s); under = lambda s: 8.3 if B.N[int(s) % B.n] else 9.6
    W.add("strut_dark", B.band(la(ROWS), B.tread(ROWS - 1), la(ROWS), top, 0, B.n) + B.band(la(ROWS), top, -4.0, top, 0, B.n) + B.band(la(ROWS), lambda s: top(s) + BUP, la(ROWS + 2.6), lambda s: top(s) + BUP, b0, b1) + B.band(la(ROWS), lambda s: top(s) - .3, la(ROWS), lambda s: top(s) + BUP, b0, b1)); W.add("door_dark", B.band(-4.0, 5.0, -4.0, under, 111, B.n + 96) + B.band(lambda s: B.ring(B.LX, s) if B.N[int(s) % B.n] else B.LC, lambda s: 7.95, -4.0, under, 111, B.n + 96))
    W.add("lounge_glass", B.band(la(ROWS + 2.6), 5.5, la(ROWS + 2.6), 7.95, 209.4, 239.6)); W.add("strut_dark", sum([bar(B.at(s, la(ROWS + 2.5)(s), 5.5), B.at(s, la(ROWS + 2.5)(s), 7.95), .14) for s in np.arange(209.4, 239.7, 3.02)], []))
    for s0, s1 in ((108.0, 119.0), (170.0, 181.0)): W.add("counter", B.band(la(ROWS + 1.4), lambda s: top(s) + 1.02, la(ROWS + 1.9), lambda s: top(s) + 1.02, s0, s1) + B.band(la(ROWS + 1.4), lambda s: top(s) + .92, la(ROWS + 1.4), lambda s: top(s) + 1.02, s0, s1)); W.add("strut_dark", sum([bar(B.at(s, la(ROWS + 1.6)(s), top(s)), B.at(s, la(ROWS + 1.6)(s), top(s) + .95), .08) for s in np.arange(s0 + .5, s1, 2.4)], []))
    new = np.array(new); return np.r_[Q, new], np.r_[tier, np.array(S, "<U6")]


def fence(W, B, R, z, s0, s1, h):
    """The fence at the ground: thin upright bars between posts, a rail along its top and one along its foot (1a, 2a)."""
    n = max(1, int(round((s1 - s0) / 1.95))); E = np.linspace(s0, s1, n + 1); Y = np.array([0, 1.0, 0]); P = [B.at(s, R(s), z(s)) for s in E]; T = []
    for p in P: T += bar(p, p + Y * h, .055)
    for p, q in zip(P, P[1:]):
        t = (q - p) / np.linalg.norm(q - p) * .014; T += bar(p + Y * h, q + Y * h, .05) + quad(p + Y * .07, q + Y * .07, q + Y * .11, p + Y * .11)
        for k in range(1, 11): c = p + (q - p) * k / 11; T += quad(c - t + Y * .1, c + t + Y * .1, c + t + Y * h, c - t + Y * h)
    W.add("front_rail", T)


def hoops(W, B, at):
    """White hoops: (station, rows out from the front one, floor, width)."""
    Y = np.array([0, 1.08, 0])
    for s, r, z, w in at: d = B.ring(B.LA, s) + .8 * r; k = w / 2 / .8; a, b = B.at(s - k, d, z), B.at(s + k, d, z); W.add("hoop", bar(a, a + Y, .05) + bar(b, b + Y, .05) + bar(a + Y, b + Y, .05))


def middle(G, B, W, Q, tier):
    """The middle tier's stairs and chairs, at the photos' stations (2a: the east end and the south's eastern half; 04: the west)."""
    # the concrete wall between the south's rows and the east's stands further round: the south's treads run on to it
    V, N, U = G.tris("optus", "seats"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); s = i + f; m = ok & (C[:, 1] > 8.7) & (i == 746) & (d < -3.4); g = ok & (C[:, 1] > 8.7) & (C[:, 1] < 18.8) & (i >= 750) & (i < 754)
    V, N, U = [np.concatenate([x[~g]] + [B.shift(x[m], k) if j == 0 else x[m] for k in range(4, 8)]) for j, x in enumerate((V, N, U))]; G.put("optus", "seats", V, N, U); W.add("strut_dark", B.band(-3.6, 14.7, .9, 14.7, SUITES, SW)); W.add("door_dark", B.band(.88, 14.7, .88, 18.5, SUITES, SW) + B.plate(SUITES + .1, [(-3.6, 17.55), (-3.6, 15.3), (.88, 15.3), (.88, 18.5)], .1)); W.add("suite_wall", B.plate(SUITES + .1, [(-3.61, 16.8), (-3.61, 17.6), (.8, 17.6), (.8, 16.8)], .15))
    # steps: every aisle slides along the ring to its own place
    mat = "aisle_step_mid"; V = G.tris("aisle_steps", mat)[0].reshape(-1, 24, 3, 3); s, d = (lambda w: (w[0] + w[1], w[2]))(B.where(V.reshape(len(V), -1, 3).mean(1)[:, [0, 2]])); keep = np.ones(len(V), bool)
    for a, b in MOVE:
        m = (abs((s - a + 400) % 800 - 400) < 2.2) & (V[..., 1].min((1, 2)) > 8.8) & (V[..., 1].max((1, 2)) < (14.8 if 500 < a < 750 else 18.8))
        if b is None: keep &= ~m
        else: V[m] = B.shift(V[m].reshape(-1, 3, 3), b - a).reshape(-1, 24, 3, 3)
    G.put("aisle_steps", mat, V[keep].reshape(-1, 3, 3))
    # chairs: each row again, between the aisles
    i, f, d, ok = B.where(Q[:, [0, 2]]); s = i + f; M = tier == "mid"; new = []
    for s0, s1, A in ((SW + .7, B.n + EDGE - .3, [b + (B.n if b < 100 else 0) for a, b in MOVE if b is not None and (b < 100 or b > SW)]), (348.2, 497.7, [b for a, b in MOVE if b and 350 < b < 500]), (498.3, SW - .4, [b for a, b in MOVE if b and 500 < b < SW])):
        t = np.where(s < s0 - 3, s + B.n, s); m = M & (t > s0 - 2) & (t < s1 + 2); z = np.round(Q[:, 1], 2)
        rows = [(v, np.median(d[m & (abs(z - v) < .02)])) for v in np.unique(z[m]) if (m & (abs(z - v) < .02)).sum() > 90]; rows = [x for k, x in enumerate(rows) if k == 0 or x[0] - rows[k - 1][0] > .1]
        for v, dd in rows:
            w = np.linalg.norm(B.at(s0 + 60.5, dd, 0) - B.at(s0 + 59.5, dd, 0)); g = [(s0, .3), (s1, .3)] + [(a, .83) for a in A] + ([(x, .55) for x in LOGE] if s0 < LOGE[0] < s1 else [])
            g.sort()
            for (a, ga), (b, gb) in zip(g, g[1:]):
                if (a, b) == LOGE: continue
                u0, u1 = a + ga / w, b - gb / w
                if u1 < u0: continue
                for x in np.linspace(u0, u1, max(1, int((u1 - u0) * w / .497)) + 1): p = B.at(x, dd, v); new.append([p[0], p[1], p[2], *(-B.EN[int(x) % B.n])])
        print("middle tier %d-%d: %d rows, %d chairs before" % (s0, s1 % 800, len(rows), m.sum()), len(new))
        Q, tier, d, s, M = Q[~m], tier[~m], d[~m], s[~m], M[~m]
    n = np.array(new); return np.r_[Q, n], np.r_[tier, ["mid"] * len(n)]


def north(G, B, W, Q, tier, up):
    """Heights, corner, columns, tunnels. Q rows: x, floor, z, facing x, facing z; up: the same with 1 (dark) or 0 (pale)."""
    def lift(z, i): f = np.interp(z, *KN); t = B.ZUF[i] - .3; k = z > 19.5; return np.where(k, 18.0 + (z - 19.5) * (B.ZU0[i] - .3 - 18.0) / np.maximum(t - 19.5, .1), f)
    old = lambda i, d: ((i >= 110) & (i < 125) | (i >= 160) & (i < 168) | (i >= 318) & (i < 337)) & (d < -11.9)      # build.py's own tunnels
    for node in ("optus", "aisle_steps"):
        for mat in [G.name[p["material"]] for p in G.j["meshes"][G.node(node)["mesh"]]["primitives"]]:
            V, N, U = G.tris(node, mat); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); lo, hi = V[..., 1].min(1), V[..., 1].max(1); keep = np.ones(len(V), bool); n = ok & B.N[i] & (d < .5); V = V.copy()
            low = ok & (d < -10) & (hi <= 8.65) & (i > 87) & (i < 361); st = n & ~low & (lo > 8.5) & (hi <= B.ZUF[i] - .25); ends = ok & (i >= EDGE) & (i < 100) & (d < .2)
            if mat == "optus_slab":
                keep &= ~(n & (hi > B.ZUF[i] - .2) & (d < -4) & (hi < B.ZUF[i] + .1)); keep &= ~(st & (hi - lo > 1.6) & (d > -6.2))                                     # the old fascia; the old columns
                keep &= ~(ok & B.S[i] & (lo > 15.2) & (hi < 15.8) & (d < 0))                                                                                              # the south boxes' grey front
            keep &= ~(ok & (i + f > SUITES) & (i < 752) & (lo > 14.8) & (hi < 18.7) & (d > -3.7) & (d < 1.0))
            if mat == "steel": keep &= ~(ok & B.S[i] & (lo > 16.2) & (hi < 16.4) & (d < 0))
            if mat == "concrete": keep &= ~(n & (lo > 20.4) & (hi < 22.5) & (d < -2))                                                                                    # the deck over the three front rows
            if mat in ("white", "optus_recess", "concrete", "optus_tunroom", "optus_tunfloor", "optus_tunsign", "optus_tunlamp"): keep &= ~(ok & old(i, d) & (hi < 8.65))
            if mat in ("optus_slab", "dark"): keep &= ~(ok & (i >= 316) & (i < 340) & (d < -8.5) & (hi < 8.65))
            if mat == "optus_recess": keep &= ~(ok & (i >= 97) & (i < 100) & (lo > 17.4) & (hi < 23.8))
            if mat == "seats": keep &= ~(ends & (lo > 8.9) & (hi < 18.2))
            if mat in ("concrete", "dark"): keep &= ~(ok & (hi < 8.3) & (d < -4) & (d > -20))      # the old concourse behind the lower tier: lower() lays the photos'
            if mat == "steel": keep &= ~(st & (hi - lo < .2) & (d < -4.5)) & ~(ok & B.S[i] & (lo > 18.4) & (hi < 18.8) & (d < -3))      # bright top rails; the photos' are thin
            if mat in ("aisle_step_mid",): keep &= ~ends
            if mat in ("ribbon", "dark"): keep &= ~(ends & (lo > 6.4) & (hi < 9.1))
            if mat == "white": keep &= ~(ok & (i >= 98) & (i <= 101) & (hi > 5.9) & (d < 1))
            level = lambda z0, z1, e, dmax: st & (i + f < e) & (lo > z0) & (hi < z1) & (d < dmax)
            keep &= ~(st & (i + f > B1) & (lo > 13.2) & (hi < 17.05) & (d < -2.4)) & ~(level(17.1, 19.6, A0, -2.4) | level(13.2, 17.05, B0, -2.4) | level(8.5, 13.65, C0, -4.0))
            if mat in ("optus_recess",): keep &= ~(ok & (i >= 100) & (i < 110) & (d > -2.6) & (d < -.5) & (hi - lo < .1) & (lo > 11.4) & (lo < 15.7))
            if mat.startswith("aisle_step"): keep = np.repeat(keep.reshape(-1, 24 if mat.endswith("mid") else 12).all(1), 24 if mat.endswith("mid") else 12)      # whole steps only
            y = V[..., 1]; ii = np.repeat(i[:, None], 3, 1); V[..., 1] = np.where(st[:, None], lift(y, ii), y)
            if mat == "ribbon":
                e = (i < 63) | (i >= 787); V[..., 1] = np.where(e[:, None], np.where(V[..., 1] > 8.5, 9.2, 8.45), np.where(V[..., 1] > 8.5, 8.83, 7.95)); W.add("rail_pale", B.band(B.LC, 8.83, B.LC, 9.02, 63, EDGE) + B.band(B.LC, 8.83, B.LC, 9.02, 348, 787))
            if mat == "optus_tread":                    # the three front rows back: copies of the first kept row, stepped down and in
                r0 = B.ZU0[i] + (33.5 - B.ZU0[i]) / 24 * B.kt[i]; h = (33.5 - B.ZU0[i]) / 24; src = n & (B.kt[i] > 0) & (lo > r0 - .05) & (hi < r0 + h + .05); add = []
                # each vertex moves along its own station line, a row's depth a row
                VV = V[src]; P = VV.reshape(-1, 3); a, b, dd, _ = B.where(P[:, [0, 2]]); step = (B.row_up[a] * (1 - b) + B.row_up[(a + 1) % B.n] * b); en = B.EN[a] * (1 - b)[:, None] + B.EN[(a + 1) % B.n] * b[:, None]; hh = np.repeat(h[src], 3); kk = np.repeat(B.kt[i][src], 3)
                for k in range(1, 4): m = kk >= k; q = P[m].copy(); q[:, [0, 2]] -= en[m] * (step[m] * k)[:, None]; q[:, 1] -= hh[m] * k; add.append((q.reshape(-1, 3, 3), N[src][m[::3]], None if U is None else (U[src][m[::3]] - [0, 0]) + [0, k * 91 / 4096]))
                V, N = np.concatenate([V[keep]] + [x[0] for x in add]), np.concatenate([N[keep]] + [x[1] for x in add]); U = None if U is None else np.concatenate([U[keep]] + [x[2] for x in add]); keep = np.ones(len(V), bool)
            G.put(node, mat, V[keep], N[keep], None if U is None else U[keep])
    for z0, z1, a, b, by in ((15.9, 19.8, 338.65, 341.75, A1 - 341.7), (7.85, 12.2, 327.95, 332.75, C1 - 332.7)):      # the upper suites and the club balcony run on
        for mat in [G.name[p["material"]] for p in G.j["meshes"][G.node("optus")["mesh"]]["primitives"]]:
            V, N, U = G.tris("optus", mat)
            if not len(V): continue
            i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); m = ok & (i + f > a) & (i + f < b) & (V[..., 1].min(1) > z0) & (V[..., 1].max(1) < z1) & (d < (-1.0 if z0 > 12 else -3.9)) & (d > -16)
            if m.any(): W.g.setdefault("carried", []).append(int(m.sum())); G.put("optus", mat, np.concatenate([V, B.slide(V[m], by)]), np.concatenate([N, N[m]]), None if U is None else np.concatenate([U, U[m]]))
    print("carried west", W.g.pop("carried", 0))
    # chairs
    i, f, d, ok = B.where(Q[:, [0, 2]]); s = i + f; n = ok & B.N[i]; low = n & (Q[:, 1] < 8.6); club = n & (Q[:, 1] > 9.05) & (Q[:, 1] < 12); a = n & (Q[:, 1] > 18); b = n & (Q[:, 1] > 14) & (Q[:, 1] < 17); z = Q[:, 1].copy()
    keep = ~(a & (s < A0 + .5)) & ~(b & ((s < B0 + .5) | (s > B1 - .3))) & ~(club & (s < C0 + .5)) & ~(ok & B.S[i] & (z > 15.2) & (z < 15.4)) & ~(ok & (s > SUITES - .4) & (s < 751) & (z > 14.8) & (d > -4)) & ~(ok & (i >= EDGE - 1) & (i < 100) & (z > 8.9))
    Q[:, 1] = np.where(n & ~low, lift(z, i), z); tier = tier.copy(); tier[club] = "club"; tier[(a | b) | (ok & B.S[i] & (z > 17))] = "suite"; Q, tier = Q[keep], tier[keep]; i, f, d, ok = B.where(Q[:, [0, 2]]); s = i + f
    for lo, hi, a, b, by in ((15.9, 19, 338.65, 341.75, A1 - 341.7), (7.85, 12.2, 327.95, 332.75, C1 - 332.7)): m = ok & (s > a) & (s < b) & (Q[:, 1] > lo) & (Q[:, 1] < hi) & (d > -16) & (tier != "lo"); q = Q[m].copy(); q[:, :3] = B.slide(q[:, None, :3], by)[:, 0]; Q, tier = np.r_[Q, q], np.r_[tier, tier[m]]; i, f, d, ok = B.where(Q[:, [0, 2]]); s = i + f
    # the top tier's front rows
    i, f, d, ok = B.where(up[:, [0, 2]]); h = (33.5 - B.ZU0[i]) / 24; k0 = B.kt[i]; src = ok & B.N[i] & (k0 > 0) & (abs(up[:, 1] - B.ZU0[i] - h * k0) < .1); new = []; en = B.EN[i]; rng = np.random.default_rng(7)
    for k in range(1, 4): m = src & (k0 >= k); q = up[m].copy(); q[:, [0, 2]] -= en[m] * (B.row_up[i[m]] * k)[:, None]; q[:, 1] -= h[m] * k; q[:, 5] = rng.random(len(q)) < .6; new.append(q)
    up = np.concatenate([up] + new)
    # the fascia, and the corners, where the front rows run out: the floor closed under them
    for a, b, k in ((100, MID[0] - 7, 0), (MID[0] - 7, MID[1] + 7, 1), (MID[1] + 7, 348, 0)): W.add("optus_slab", B.band(B.ru(k), B.zu(k, -.75), B.ru(k), B.zu(k), a, b))
    for x0, x1 in ((99, 111), (336, 348)):
        for r in range(4): W.add("optus_tread", B.band(B.ru(r), B.zu(r, -.03), B.ru(r + 1), B.zu(r, -.03), x0, x1) + B.band(B.ru(r + 1), B.zu(r, -.03), B.ru(r + 1), B.zu(r + 1, -.03), x0, x1))
    W.add("door_dark", B.band(-5.7, 13.08, -2.3, 13.08, 333, 347.9) + B.band(-2.3, 16.1, -2.3, 19.9, 344, 347.5))      # the west end: a floor behind the balcony, the wall over it closed
    # behind the lower tier: the corner's pale back wall, the V struts under the club balcony
    W.add("strut_dark", B.band(-4.0, B.cap, -3.0, B.cap, EDGE - 1, 111)); W.add("suite_wall", B.band(-3.0, 5.6, -3.0, 7.7, EDGE - 1, 111)); W.add("door_dark", B.band(-3.0, 7.7, -3.0, 9.3, EDGE - 1, 111))
    for s in (128, 144, 304, 320):
        x = max(B.ring(B.LX, s), B.ring(B.LA, s) + .8 * ROWS) + .5; z = B.cap(s); W.add("strut", tube(B.at(s - .1, x, z), B.at(s - 1.7, x, 7.95), .2, 8) + tube(B.at(s + .1, x, z), B.at(s + 1.7, x, 7.95), .2, 8))
    for s in [112, 160] + [176 + 8 * k for k in range(15)] + [334]:      # plain columns, one every 8 stations (1a)
        x = B.ring(B.LA, s) + .8 * ROWS + 1.1; W.add("rail_pale", tube(B.at(s, x, B.cap(s) - .1), B.at(s, x, 7.95), .19, 10))
    # columns: club, middle, top; the top level's strut leans out to the slab above
    for s in COL:
        if s > C0: W.add("rail_pale", tube(B.at(s, B.ring(B.LE, s) + 1.6, 10.45), B.at(s, B.ring(B.LE, s) + 1.6, 12.3), .37))
        if s > C0 and s + 7.7 < 330: W.add("rail_pale", tube(B.at(s + 7.7, B.ring(B.LE, s) + 1.6, 10.45), B.at(s + 7.7, B.ring(B.LE, s) + 1.6, 12.3), .17, 8))
        if s > B0: W.add("rail_pale", tube(B.at(s, B.ring(B.LE, s) + 1.7, 14.2), B.at(s, B.ring(B.LE, s) + 1.7, 16.0), .34))
        e = B.ring(B.LE, s); W.add("rail_pale", tube(B.at(s, e + 1.5, 18.0), B.at(s, e + 1.5, 19.7), .37) + tube(B.at(s, e + 1.2, 18.0), B.at(s, e + .1, 19.35), .14, 8))
    # the corner
    e = B.ring(B.LE, 104); top = lambda s: B.ring(B.ZU0, s) - .8; mz = lambda d: 9 + (d + 15.57) / 15.57 * 8.5
    W.add("suite_wall", B.band(-4.2, 12.65, -4.2, 13.86, EDGE, 111) + B.band(-4.2, 13.86, -1.4, 13.86, EDGE, 111) + B.band(-4.2, 12.65, -1.4, 12.65, EDGE, 111) + B.band(-4.2, 9.2, -4.2, 10.36, EDGE - 1, 111) + B.band(-4.2, 10.36, -1.4, 10.36, EDGE, 111) + B.band(-4.2, 9.2, -1.4, 9.2, EDGE, 111))
    W.add("door_dark", B.band(-1.5, 9.2, -1.5, 19.9, EDGE, 100) + B.band(-1.6, 10.3, -1.6, 12.7, 100, 111)); railing(W, B, lambda s: -4.2, lambda s: 13.86, EDGE + 1, 110, 1.1)
    W.add("rail_pale", tube(B.at(105.4, e + .8, 5.4), B.at(105.4, e + .8, 16.0), .18) + tube(B.at(97.9, e + .8, 5.4), B.at(97.9, e + .8, 16.0), .24) + tube(B.at(95.3, -2.6, 6.0), B.at(95.3, -2.6, 19.6), .42) + tube(B.at(EDGE - .2, -12.6, 6.4), B.at(EDGE, -9.4, 11.6), .36))
    W.add("suite_wall", B.plate(EDGE, [(-15.95, 9.6), (-15.95, 7.6), (-14.6, 7.2), (-1.0, mz(-1.0) - 2.4), (-1.0, mz(-1.0) + 1.0)], .3))
    W.add("door_dark", B.plate(EDGE - .35, [(-12.6, 5.9), (-12.6, 6.9), (-1.0, mz(-1.0) - 2.4), (-1.0, 5.9)], .1)); W.add("suite_wall", B.band(-4.2, 15.86, -4.2, 16.0, EDGE, A0) + B.band(-4.2, 16.0, -1.6, 16.0, EDGE, A0))
    for s, z0, z1, d1 in ((A0, 16.0, 16.9, -1.4), (B0, 12.3, 13.1, -1.4)): W.add("suite_wall", B.plate(s + .1, [(B.ring(B.LE, s) - .5, z0), (B.ring(B.LE, s) - .5, z1), (d1, z1), (d1, z0)], .1)); railing(W, B, lambda t: B.ring(B.LE, t) - .4, lambda t: z1, s + .1, s + .2, top=False)
    W.add("suite_wall", B.plate(B1 - .1, [(B.ring(B.LE, B1) - .5, 12.3), (B.ring(B.LE, B1) - .5, 13.1), (-1.4, 13.1), (-1.4, 12.3)], .1) + B.plate(A1, [(B.ring(B.LE, A1) - .5, 16.0), (B.ring(B.LE, A1) - .5, 16.9), (-1.4, 16.9), (-1.4, 16.0)], .1)); W.add("strut_dark", B.band(-2.3, 13.0, -2.3, 16.1, B1 - .4, 350)); W.add("rail_pale", tube(B.at(343.9, B.ring(B.LE, 343.9) + 1.7, 5.4), B.at(343.9, B.ring(B.LE, 343.9) + 1.7, 16.0), .32))
    west(G, B, W)
    x = B.ring(B.LX, C0); W.add("suite_wall", B.plate(C0 + .1, [(x, 7.9), (x, 8.6), (x + 3.0, 10.5), (-4.0, 10.5), (-4.0, 7.9)], .1))
    Q, tier = lower(G, B, W, Q, tier); return Q, tier, up


def d3(V, B): return B.where(V.reshape(-1, 3)[:, [0, 2]])[2].reshape(-1, 3)


def west(G, B, W):
    """The north-west corner: build.py closed it with a solid block out at the club balcony's front. Photo 1c looks down on it:
    the club's deck runs on to the end stand, its edge 10.6 m in from the back line, a dark glass wall 5 m behind that under the
    suites; 04, from across the ground: over that wall the suites' floor, open behind a rail, then a glazed wall two storeys
    high beside the upper balcony's end; under the deck the concourse's pale back wall with two lit doorways."""
    a, b, dk, bk = C1, 347.95, -10.6, -5.7
    for mat in ("optus_slab", "dark", "optus_glazed", "optus_glassbox", "optus_blocklamp", "optus_recess"):
        V, N, U = G.tris("optus", mat); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); s = i + f; lo, hi = V[..., 1].min(1), V[..., 1].max(1); out = mat.startswith("optus_g") or mat == "optus_blocklamp"
        if mat == "optus_recess": out = ((hi - lo > 3) & (np.ptp(d3(V, B), axis=1) > 3) & (lo > 7.5) & (s < 343)) | ((hi - lo < .1) & (lo > 13.9) & (lo < 14.5) & (s > B1))      # the rooms' old end walls, across the balconies as they are now; a floor on the terrace's
        drop = ok & (s > 332.6) & (s < 348.05) & ((d < -5.0) | (mat == "optus_recess")) & ((lo > 9.3) & (hi < 10.6) & (d < -11.5) if mat == "optus_slab" else (lo > 7.8) & (hi < 13.2) & ~((hi < 8.2) & (s < a)) if mat == "dark" else out); G.put("optus", mat, V[~drop], N[~drop], None if U is None else U[~drop])
    W.add("suite_wall", B.band(dk, 9.2, dk, 10.36, a, b) + B.band(dk, 10.36, bk, 10.36, a, b) + B.band(dk, 9.2, -4.05, 9.2, a, b) + B.band(bk - .05, 12.95, bk - .05, 13.1, 333, b) + B.band(-4.05, 5.0, -4.05, 8.25, a, b))
    W.add("optus_glazed", B.band(bk, 10.36, bk, 13.0, a, b) + B.plate(a, [(bk, 10.4), (bk, 13.0), (-1.4, 13.0), (-1.4, 10.4)], .1)); x = B.ring(B.LX, a); W.add("suite_wall", B.plate(a + .1, [(x, 7.9), (x, 8.6), (x + 3.0, 10.5), (bk, 10.5), (bk, 7.9)], .1))
    railing(W, B, dk, 10.36, a + .4, b - .2, 1.1); railing(W, B, bk, 13.1, B1 + .3, b - .2, 1.1)
    W.add("optus_glassbox", B.band(-2.36, 13.1, -2.36, 16.0, B1 + .1, A1 + .1)); W.add("strut_dark", sum([bar(B.at(s, -2.42, 13.1), B.at(s, -2.42, 16.0), .09) for s in np.arange(B1 + 1.6, A1, 1.6)], []))
    W.add("optus_glassbox", B.band(-4.5, 13.1, -4.5, lambda s: B.ring(B.ZU0, s) - .8, A1 + .2, b)); W.add("strut_dark", B.plate(A1 + .15, [(-4.5, 13.1), (-4.5, 19.6), (-2.2, 19.6), (-2.2, 13.1)], .08) + B.band(-4.55, 15.9, -4.55, 16.1, A1 + .2, b)
          + sum([bar(B.at(s, -4.56, 13.1), B.at(s, -4.56, B.ring(B.ZU0, s) - .8), .09) for s in np.arange(A1 + .3, b, .78)], []))
    for s in (341.2, 347.0): W.add("optus_blocklamp", B.band(-4.11, 5.05, -4.11, 7.75, s - .7, s + .7))


def top(G, B, W, up):
    """The top tier's aisles, chairs and half steps, laid again; its open bays and the north's terrace. Returns the chairs."""
    ru, zu = B.ru, B.zu; V, N, U = G.tris("optus", "optus_tread"); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); h = (33.5 - B.ZU0[i]) / 24; r0, r1 = (V[..., 1].min(1) - B.ZU0[i]) / h, (V[..., 1].max(1) - B.ZU0[i]) / h; keep = np.ones(len(V), bool); m0, m1 = MID[0] - 7, MID[1] + 7
    for a, b in [(a - 1, b + 1) for a, b in BAYS] + [(m0, m1)]: keep &= ~(ok & (i >= a) & (i < b) & (r0 > 3.9) & (r1 > 4.05) & (r1 < 9.05) & (r0 < 8.9))
    keep &= ~(ok & (i >= m0) & (i < m1) & (r0 > -.1) & (r0 < .9) & (r1 < 1.05)); G.put("optus", "optus_tread", V[keep], N[keep], U[keep])
    # the sloping underside goes flat under those floors
    V, N, U = G.tris("optus", "under"); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); keep = np.ones(len(V), bool)
    for a, b in [(a - 1, b + 1) for a, b in BAYS] + [(m0, m1)]:
        keep &= ~((i >= a) & (i < b)); lo = lambda s: B.ring(B.LE, s) - .3; W.add("suite_wall", B.band(lo, lambda s: B.ring(B.ZU0, s) - .7, ru(4.3), zu(4, -.3), a, b) + B.band(ru(4.3), zu(4, -.3), ru(9), zu(4, -.3), a, b))
    G.put("optus", "under", V[keep], N[keep], None if U is None else U[keep])
    # chairs: where the tier had them, each the colour its nearest old one had
    rng = np.random.default_rng(23); i, f, d, ok = B.where(up[:, [0, 2]]); s = i + f; R = np.round((up[:, 1] - B.ZU0[i]) / ((33.5 - B.ZU0[i]) / 24)).astype(int); new = []; last = np.zeros(B.n, int); rows = {}
    for r in range(23): q = np.where(ok & (R == r))[0]; q = q[np.argsort(s[q])]; rows[r] = (s[q], up[q, 5]); t = np.r_[s[q] - B.n, s[q], s[q] + B.n]; x = np.arange(B.n) + .5; k = np.clip(np.searchsorted(t, x), 1, len(t) - 1); last[np.minimum(x - t[k - 1], t[k] - x) < (12 if 3 < r < 10 else 2.6)] = r
    def free(x, r):
        x %= B.n
        for a, b in BAYS:
            if r == 3 and a - .9 < x < b + .9 or 4 <= r <= 8 and a - 2.75 < x < b + 2.75 or r == 9 and (a - 2.75 < x < a or b < x < b + 2.75): return False
        if m0 - .1 < x < m1 + .1 and (r == 0 or 4 <= r <= 8): return False
        return not (r == 3 and MID[0] - .4 < x < MID[1] + .4)
    for a, b in zip(TOP, TOP[1:] + [TOP[0] + B.n]):
        for r in range(23):
            m = (a + b) / 2; w = np.linalg.norm(B.at(m + .5, ru(r)(m) + .386, 0) - B.at(m - .5, ru(r)(m) + .386, 0)); g = .83 / w; e0, e1 = [last[int(e) % B.n] == r for e in (a, b)]; u0, u1 = a + (.25 / w if e0 else g), b - (.25 / w if e1 else g); n = int(round((u1 - u0) * w / .5)) + 1      # the last row runs on across the aisle's head
            S, C = rows[r]
            for x in np.linspace(u0, u1, n):
                y = x % B.n
                if r > last[int(y)] or not len(S) or not free(x, r): continue
                p = B.at(x, ru(r)(x) + .386, zu(r)(x)); new.append([*p, *(-B.EN[int(y)]), float(rng.random() < DARK[r])])
    # open bays: a floor, a lintel with a rail on it, sloping sides, stairs down outside them
    def lintel(a, b): W.add("suite_wall", B.band(ru(8), zu(7.5), ru(8), zu(9, .35), a, b) + B.band(ru(8), zu(9, .35), ru(8.9), zu(9, .35), a, b) + B.band(ru(8.9), zu(9), ru(8.9), zu(9, .35), a, b) + B.band(ru(8), zu(7.5), ru(8.6), zu(7.5), a, b)); railing(W, B, ru(8), zu(9, .35), a, b, .7, off=.1)
    def room(a, b):
        W.add("strut_dark", B.band(ru(3.99), zu(4, .01), ru(8.6), zu(4, .01), a, b)); W.add("door_dark", B.band(ru(8.6), zu(4), ru(8.6), zu(7.5), a, b))
        for x in (a, b): W.add("suite_wall", B.plate(x, [(ru(3.7)(x), zu(4)(x)), (ru(3.7)(x), zu(4)(x) + .55), (ru(8)(x), zu(9, .35)(x)), (ru(9)(x), zu(9, .35)(x)), (ru(9)(x), zu(4)(x))], .2)); W.add("front_rail", bar(B.at(x, ru(3.8)(x), zu(4)(x) + 1.3), B.at(x, ru(8)(x), zu(9)(x) + 1.05), .05))
    for a, b in BAYS:
        a0, b0 = a - 1, b + 1; room(a0, b0); lintel(a0, b0); railing(W, B, ru(3), zu(3), a + 2.2, b - 1.2, .95, off=.05)
        for x, q in ((a0, -1), (b0, 1)):
            for r in range(4, 9): w = 1.25 / np.linalg.norm(B.at(x + .5, ru(r)(x), 0) - B.at(x - .5, ru(r)(x), 0)); y0, y1 = sorted((x + q * .15, x + q * (.15 + w))); hh = (zu(r + 1)(x) - zu(r)(x)) / 2; W.add("aisle_step_up", B.band(ru(r + .5), zu(r, hh), ru(r + 1), zu(r, hh), y0, y1) + B.band(ru(r + .5), zu(r), ru(r + .5), zu(r, hh), y0, y1))
            p0, p1 = [B.at(y, ru(4)(y) + .1, zu(4)(y)) for y in (y0, y1)]; Y = np.array([0, 1.05, 0]); W.add("hoop", bar(p0, p0 + Y, .05) + bar(p1, p1 + Y, .05) + bar(p0 + Y, p1 + Y, .05))
    # the terrace: the two aisles come down through its lintel to a landing, stairs turn outwards from there
    room(m0, m1); g = .87; lintel(m0, MID[0] - g); lintel(MID[0] + g, MID[1] - g); lintel(MID[1] + g, m1); railing(W, B, ru(3), zu(3), MID[0] + 1.2, MID[1] - 1.2, .95, off=.05)
    for x0, z0 in ((m0, 1), (m1, 1)): W.add("optus_slab", B.plate(x0, [(ru(-.05)(x0), zu(0, -.75)(x0)), (ru(-.05)(x0), zu(0)(x0)), (ru(1)(x0), zu(1)(x0)), (ru(1)(x0), zu(0, -.75)(x0))], .12))
    W.add("optus_slab", B.band(ru(0), zu(1, -.75), ru(3), zu(1, -.75), m0, m1))
    for c, q in ((MID[0], -1), (MID[1], 1)):
        o = lambda u, q=q, c=c: c + q * u; S = lambda u0, u1: tuple(sorted((o(u0), o(u1)))); L0, L1 = 1.45, 4.7; zt = lambda s, q=q, c=c: zu(7, .25)(s) - max(0, ((s - c) * q - L0) / (L1 - L0)) * (zu(7)(s) - zu(4)(s)); fr, bk = ru(6.3), ru(7.5)
        W.add("suite_wall", B.band(fr, zu(4), fr, zt, *S(-g, L1)) + B.band(lambda s: fr(s) + .12, zu(4), lambda s: fr(s) + .12, zt, *S(-g, L1)) + B.band(fr, zt, lambda s: fr(s) + .12, zt, *S(-g, L1)) + B.band(bk, zu(4), bk, zt, *S(L0, L1)) + B.band(fr, zu(7), ru(8), zu(7), *S(-g, L0)))
        x = o(-g); W.add("suite_wall", B.plate(x, [(fr(x), zu(4)(x)), (fr(x), zu(7, .25)(x)), (ru(8)(x), zu(7, .25)(x)), (ru(8)(x), zu(4)(x))], .12)); W.add("door_sign", B.band(lambda s: fr(s) - .02, zu(7, -.35), lambda s: fr(s) - .02, zu(7, -.05), *S(-.1, .5)))
        for r in (7, 8): hh = .28; W.add("suite_wall", B.band(ru(r), zu(r), ru(r + 1), zu(r), *S(-g, g)) + B.band(ru(r + 1), zu(r), ru(r + 1), zu(r + 1), *S(-g, g))); W.add("aisle_step_up", B.band(ru(r + .5), zu(r, hh), ru(r + 1), zu(r, hh), *S(-.7, .7)) + B.band(ru(r + .5), zu(r), ru(r + .5), zu(r, hh), *S(-.7, .7)))
        for u in (-g, g): x = o(u); W.add("suite_wall", B.plate(x, [(ru(8)(x), zu(7)(x)), (ru(8)(x), zu(9, .35)(x)), (ru(9)(x), zu(9, .35)(x)), (ru(9)(x), zu(7)(x))], .12))
        for k in range(9): u0, u1 = L0 + (L1 - L0) * k / 9, L0 + (L1 - L0) * (k + 1) / 9; hi = lambda k: (lambda s: zu(7)(s) - (zu(7)(s) - zu(4)(s)) * k / 9); W.add("aisle_step_up", B.band(fr, hi(k + 1), bk, hi(k + 1), *S(u0, u1)) + quad(*(B.at(o(u0), dd(o(u0)), hi(kk)(o(u0))) for dd, kk in ((fr, k), (bk, k), (bk, k + 1), (fr, k + 1)))))
        for dd in (lambda s: fr(s) + .06, bk): p = [B.at(o(u), dd(o(u)), zt(o(u)) + .85) for u in (-g if dd is not bk else L0, L0, L1)]; W.add("front_rail", (bar(p[0], p[1], .05) if dd is not bk else []) + bar(p[1], p[2], .05) + sum([bar(y - [0, .85, 0], y, .045) for y in p], []))
    # half steps: every aisle's own rows, but where an entrance or a bay takes them
    out = []
    for a in TOP:
        n = last[int(a)]; bay = any(a in b for b in BAYS); mid = a in MID; scr = on_screen(a)
        for r in range(1 if mid else 0, n):
            if (r > 3 if scr else 4 <= r <= 8 and (bay or mid)): continue
            F, K = B.at(a, ru(r)(a), 0)[[0, 2]], B.at(a, ru(r + 1)(a), 0)[[0, 2]]; dd = K - F; out.append(dict(F=F, K=K, d=dd / np.linalg.norm(dd), z=zu(r)(a), h=zu(r + 1)(a) - zu(r)(a), i=None, r=r, a=a, door=not (bay or mid or scr)))
    print("top tier: chairs", len(new), "rows to", last.min(), last.max()); return np.array(new), out


PODS = [0, 48, 80, 128, 176, 224, 272, 320, 368, 400, 448, 480, 528, 576, 624, 672, 720, 768]      # the speaker clusters: seven of them read in 2a, the rest by the building's two mirror lines


def fold(G, B, W):
    """The roof's back edge. From the seats (2a: ten arms, both sides of the ground, within 0.5 m) every arm ends just inside the last row, 36.25 m up, and the fabric between two arms in an arch
    1.7 m over that; from there the fabric turns and climbs out to the rim over the facade (4a, 4b, 4c, 3c from outside: white bays running down and in from the rim, a triangle of the arm between them;
    Google Earth's heights fall 2 m within 8 m of the rim). It had run on level to the rim, 12 m too far, over the columns."""
    V = G.tris("optus", "membrane_lit_under")[0]; sdz = lambda V: (lambda P: (lambda i, f, d, ok: (i + f, d, P[:, 1], ok))(*B.where(P[:, [0, 2]])))(V.reshape(-1, 3)); s, d, z, ok = sdz(V)
    k = np.round(s).astype(int) % B.n; di = np.full(B.n, np.inf); de = np.full(B.n, -np.inf); np.minimum.at(di, k, d); np.maximum.at(de, k, d); arm = np.arange(0, B.n, 16)
    ze = np.array([z[(k == a) & (d > de[a] - .3)].min() for a in arm]); ze = np.interp(np.arange(B.n), np.r_[arm, B.n], np.r_[ze, ze[0]]); zi = 40.88; ZF = 36.25 + .57
    df = np.array([.5 * (de[a] - 12.1 + B.ru(23)(a) - .6) for a in range(B.n)]); print("roof: ends at", df.min().round(2), df.max().round(2), "was", de.min().round(2), de.max().round(2))
    def move(V, mask=None):
        s, d, z, ok = sdz(V); ri = lambda R: np.interp(s % B.n, np.arange(B.n + 1), np.r_[R, R[0]]); a, b = ri(di), ri(de); f = np.clip((d - a) / (b - a), 0, 1.02); r = z - (zi + (ri(ze) - zi) * f)
        r = np.where(r > .1, .1 + (r - .1) * (1 - .55 * f ** 2), r) if mask is None else r; P = V.reshape(-1, 3).copy(); q = d < a; d2 = np.where(q, d, a + f * (ri(df) - a)); z2 = np.where(q, z, zi + (ZF - zi) * f + r)
        out = np.array([B.at(x, y, w) for x, y, w in zip(s, d2, z2)]); return out.reshape(-1, 3, 3)
    def smooth(V):                                           # each corner's normal from every face that shares it
        n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); key = np.round(V.reshape(-1, 3), 2); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); S = np.zeros((inv.max() + 1, 3)); np.add.at(S, inv, np.repeat(n, 3, 0)); S /= np.maximum(np.linalg.norm(S, axis=1), 1e-9)[:, None]; return S[inv].reshape(-1, 3, 3)
    edge = None
    for m in ("membrane_lit_under", "roof"):
        V, N, U = G.tris("optus", m); up = np.sign(np.median(N[..., 1])); V2 = move(V)
        if edge is None:                                     # the arch the fabric ends in, station by station
            s, d, z, ok = sdz(V); q = d > de[np.round(s).astype(int) % B.n] - .3; edge = np.full(B.n, np.nan); edge[np.round(s[q]).astype(int) % B.n] = V2.reshape(-1, 3)[q, 1]; bad = np.isnan(edge); edge[bad] = np.interp(np.flatnonzero(bad), np.flatnonzero(~bad), edge[~bad], period=B.n)
        T, UV = [], []; o = 0 if m != "roof" else .12; g = lambda v: 2.3 + (.35 - 2.3) * v; nv = 6
        for t in arm:
            for j in range(12):
                for a in range(nv):
                    def pt(u, v):
                        x = t + g(v) + (16 - 2 * g(v)) * u; x0 = t + g(0) + (16 - 2 * g(0)) * u; y0, y1 = B.ring(df, x0), B.ring(de, x) - .1; return B.at(x, y0 + (y1 - y0) * v, B.ring(edge, x0) * (1 - v) + 40.42 * v - .6 * v * (1 - v) + o)
                    u0, u1, v0, v1 = j / 12, (j + 1) / 12, a / nv, (a + 1) / nv; P = [pt(u0, v0), pt(u1, v0), pt(u1, v1), pt(u0, v1)]; w = lambda v: (.02 + .1 * (1 - v)) if m != "roof" else 1 - (.02 + .1 * (1 - v)); q = [(u0, w(v0)), (u1, w(v0)), (u1, w(v1)), (u0, w(v1))]
                    for c in ((0, 1, 2), (0, 2, 3)): T.append([P[x] for x in c]); UV.append([q[x] for x in c])
        T, UV = np.array(T), np.array(UV); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n0 = np.cross(V2[:, 1] - V2[:, 0], V2[:, 2] - V2[:, 0]); sw = np.sign(np.median(n[:, 1])) != np.sign(np.median(n0[:, 1])); T, UV = (T[:, ::-1], UV[:, ::-1]) if sw else (T, UV)
        A = np.r_[V2, T]; Nn = np.r_[smooth(V2), smooth(T)]; Nn = Nn * (1 if np.sign(np.median(n0[:, 1])) == up else -1); G.put("optus", m, A, Nn, np.r_[U, UV])
    for m in ("membrane_lit_truss", "membrane_lit_slot", "membrane_lit_box", "membrane_lit_panel", "membrane_lit_lattice", "membrane_lit_lilac"): V, N, U = G.tris("optus", m); G.put("optus", m, move(V), N, U)
    V, N, U = G.tris("optus", "white"); s, d, z, ok = sdz(V); s, d, z, ok = (x.reshape(-1, 3) for x in (s, d, z, ok)); sm, dm, zm = (s[:, :1] + (s - s[:, :1] + B.n / 2) % B.n - B.n / 2).mean(1), d.mean(1), z.min(1); K = np.round(sm).astype(int) % B.n; near = abs((sm + 8) % 16 - 8) < 3
    ln = zi + (ze[K] - zi) * np.clip((dm - di[K]) / (de[K] - di[K]), 0, 1); m = ok.all(1) & near & (dm > di[K]) & (dm < de[K] + .4) & (zm > ln - .6) & (z.max(1) < 43.7); post = ok.all(1) & near & ~m & (dm > 19) & (zm > 36.6)
    print("roof trusses moved", m.sum(), "old posts in the window", post.sum()); V[m] = move(V[m], 1); G.put("optus", "white", V[~post], N[~post], None if U is None else U[~post])
    for m in ("optus_strut", "strip", "ledge"): G.put("optus", m, [])      # the old legs out at the wall, and the dark back wall that closed the gap under the rim: the bays show there (4a, 4c)
    for t in arm:                                            # each arm on from its low end: a triangle narrowing up and out to the rim, over the column's head, two legs down to the seats' back wall, a tube from there to the column's head
        a, e = df[t], ZF - .35; L, R, H = B.at(t - 2.3, a, e), B.at(t + 2.3, a, e), B.at(t, 20.4, 39.55); h = tuple(B.at(t + o, de[t] - .25, 40.3) for o in (-.3, .3)); F = B.at(t, 13.1, 33.2)
        for p, q in ((L, h[0]), (R, h[1])): W.add("membrane_lit_box", bar(p, q, .34))
        up = np.array([0, .12, 0]); W.add("membrane_lit_panel", quad(L + up, R + up, h[1] + up, h[0] + up)); at = lambda v, k: (L, R)[k] * (1 - v) + h[k] * v
        for v in (.0, .22, .44, .66): W.add("membrane_lit_lattice", bar(at(v, 0), at(v, 1), .2 if v else .3))
        for v0, v1, k in ((.0, .22, 0), (.22, .44, 1), (.44, .66, 0)): W.add("membrane_lit_lattice", bar(at(v0, k), at(v1, 1 - k), .1))
        for x in (t - 2.1, t + 2.1): W.add("optus_strut", tube(B.at(t + (.25 if x > t else -.25), 13.1, 33.2), B.at(x, a + .1, e - .1), .14, 8))
        W.add("strut", tube(B.at(t, 13.4, 33.3), H, .2, 8))
    # build.py's 13 m of lamp walkway goes: gantry.py lays the whole one
    a0, b0 = np.array([39.5, 96.5]), np.array([37.5, 107.0]); L0 = np.linalg.norm(b0 - a0); e0 = (b0 - a0) / L0; n0 = np.array([-e0[1], e0[0]])
    for m in ("catwalk", "optus_lamp", "optus_lamp_case"):
        V, N, U = G.tris("optus", m); q = V[..., [0, 2]] - (a0 + b0) / 2; k = (abs(q @ e0) < L0 / 2 + 1).all(1) & (abs(q @ n0) < 1.6).all(1) & (V[..., 1].max(1) < 40.3) & (V[..., 1].min(1) > 36.9); G.put("optus", m, V[~k], N[~k], None if U is None else U[~k]); print("walkway out", m, k.sum())
    # and a rail of nine pairs of lamps between the arms at 64 and 80 (2a, far side)
    zz = ZF - .85; W.add("strut_dark", bar(B.at(66.2, B.ring(df, 66), zz), B.at(77.8, B.ring(df, 78), zz), .16))
    for x in np.linspace(67.6, 76.6, 9):
        for o in (.42, -.42):
            c = B.at(x, B.ring(df, x) - .15, zz + o); n = -B.EN[int(x)]; tn = np.array([-n[1], 0, n[0]]); fw = np.array([n[0], -.5, n[1]]); fw /= np.linalg.norm(fw); uu = np.cross(tn, fw); C = [c + tn * a * .25 + uu * b * .25 + fw * w * .18 for w in (-1, 1) for b in (-1, 1) for a in (-1, 1)]
            W.add("strut_dark", sum([quad(*[C[i] for i in q]) for q in ((0, 1, 3, 2), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5))], [])); W.add("optus_lamp", quad(C[4], C[5], C[7], C[6]))


def crown(G, B, W):
    """What stands behind the last row and hangs from the roof's edge (1a, 2a): a tall balustrade with a post every 2.6 m, a round column under each truss and a shorter one midway, the
    window posts, a pipe of small blue lamps, the speakers. And a dark wall inside the facade, so nothing shows through the gaps between the levels."""
    on = lambda s: any(-.4 < (s - o + 400) % B.n - 400 < 47.7 for o in SCREENS)
    V, N, U = G.tris("optus", "steel"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); m = ok & (d > 20) & (V[..., 1].min(1) > 31) & (V[..., 1].max(1) < 37.6); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); out = (n[:, 0] * B.EN[i][:, 0] + n[:, 2] * B.EN[i][:, 1]) > 0
    G.like("steel_out", "steel"); G.put("optus", "steel_out", V[m & out], N[m & out], None if U is None else U[m & out]); G.put("optus", "steel", V[~m], N[~m], None if U is None else U[~m])      # the glass's own bars belong to the outside
    # the white rail along the window's top is the facade's: from the seats 2a shows only a thin dark line there, and one pane of pale teal glass from it down to the last row
    V, N, U = G.tris("optus", "white"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); m = ok & (d > 20) & (V[..., 1].min(1) > 36.3) & (V[..., 1].max(1) < 37.6); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    out = (n[:, 0] * B.EN[i][:, 0] + n[:, 2] * B.EN[i][:, 1] > .3) | (n[:, 1] > .7); G.like("white_out", "white"); G.put("optus", "white_out", V[m & out], N[m & out], None if U is None else U[m & out]); G.put("optus", "white", V[~m], N[~m], None if U is None else U[~m])
    lo = np.full(B.n, np.nan); np.fmin.at(lo, i[m], V[m][..., 1].min(1)); ok = ~np.isnan(lo); lo = np.interp(np.arange(B.n), np.flatnonzero(ok), lo[ok], period=B.n); rim = lambda s: B.ring(lo, s)
    print("the window's top rail", m.sum(), "drawn from outside", (m & out).sum(), "its foot", lo.min().round(2), lo.max().round(2), "d", d[m].min().round(2), d[m].max().round(2))
    for a in range(0, B.n, 4): W.add("strut_dark", bar(B.at(a, 21.2, rim(a) - .02), B.at(a + 4, 21.2, rim(a + 4) - .02), .11))
    W.add("optus_wingglass", B.band(21.32, lambda s: B.zu(22)(s) if not on(s) else 22.8, 21.32, lambda s: rim(s), 0, B.n))
    G.put("optus", "rail_pale", []) if "rail_pale" in G.name else None
    top = lambda s, o=0: B.zu(22)(s) + 1.97 + o; dr = lambda s: B.ru(23)(s) + .15
    for a in range(0, B.n, 2):
        if on(a) or on(a + 2) or on(a + 1): continue
        for o, w in ((0, .1), (-.75, .06)): W.add("strut", bar(B.at(a, dr(a), top(a, o)), B.at(a + 2, dr(a + 2), top(a + 2, o)), w))
        W.add("strut_dark", bar(B.at(a, 13.4, top(a, .42)), B.at(a + 2, 13.4, top(a + 2, .42)), .09))
    for o in SCREENS:                                    # beside the screens the whole window shows: a bar every 1.56 m and two pipes (2a, both sides), and the balustrade runs up to the end walls
        w0 = 8 * math.floor((o - 1 - 4) / 8) + 4; XS = np.arange(w0, 8 * math.ceil((o + 48 - 4) / 8) + 4, 4)      # from window post to window post
        for z in np.arange(24.25, 37.0, 1.56):
            if abs(z - 33.6) > .1:
                for x in XS: W.add("strut_dark", bar(B.at(x, 21.2, z), B.at(x + 4, 21.2, z), .13))
        for z, w in ((33.7, .32), (32.5, .17)):
            for x in XS: W.add("strut", tube(B.at(x, 20.9, z), B.at(x + 4, 20.9, z), w, 8))
        for a0, a1 in ((2 * math.ceil(o / 2 - 1.2) , o - .1), (o + 47.4, 2 * math.ceil((o + 47.7) / 2))):
            for q, w in ((0, .1), (-.75, .06)): W.add("strut", bar(B.at(a0, dr(a0), top(a0, q)), B.at(a1, dr(a1), top(a1, q)), w))
            W.add("strut_dark", bar(B.at(a0, 13.4, top(a0, .42)), B.at(a1, 13.4, top(a1, .42)), .09))
    for k in range(50):
        t = 16.0 * k
        for j in range(1, 5):
            s = t + 3.2 * j
            if not on(s): W.add("strut", bar(B.at(s, dr(s), top(s, -2.6)), B.at(s, dr(s), top(s)), .18))
        low = lambda s: 22.8 if on(s) else top(s, -2.6)
        W.add("strut", tube(B.at(t, 20.5, low(t)), B.at(t, 20.45, 39.55), .33, 10) + tube(B.at(t + 8, 20.5, low(t + 8)), B.at(t + 8, 20.5, rim(t + 8) + .15), .21, 8))
        for q in (4, 12): W.add("strut_dark", bar(B.at(t + q, 21.2, low(t + q)), B.at(t + q, 21.2, rim(t + q)), .13))
        for x, two in [(t, 1)] + [(t + 8 + y * g, y == 1.65) for y in (0, .85, 1.65, 2.45, 3.3, 4.1) for g in ((1,) if y == 0 else (1, -1))]:
            if on(x): continue
            for h in ((.42, .68) if two else (.42,)):
                a0, a1 = B.at(x - .29, 13.3, top(x, h - .08)), B.at(x + .29, 13.3, top(x, h - .08)); u = np.array([0, .19, 0]); W.add("optus_led", quad(a0, a1, a1 + u, a0 + u))
    T = []
    for s in PODS:
        rim = [(-.45, 39.9), (.45, 39.9), (2.0, 38.35), (1.75, 37.85), (1.0, 37.5), (0, 37.3), (-.6, 37.25)]; T += B.plate(s, [(-22.3 + x, z) for x, z in rim], .35)
        w = .43 / np.linalg.norm(B.at(s + .5, -23, 0) - B.at(s - .5, -23, 0)); q = [B.at(x, y, z) for z in (37.05, 39.4) for y in (-23.5, -22.8) for x in (s - w, s + w)]; T += quad(q[0], q[1], q[5], q[4]) + quad(q[2], q[3], q[7], q[6]) + quad(q[0], q[2], q[6], q[4]) + quad(q[1], q[3], q[7], q[5]) + quad(q[0], q[1], q[3], q[2]) + quad(q[4], q[5], q[7], q[6]); T += bar(B.at(s, -22.4, 39.8), B.at(s, -22.4, 41.4), .16)
    G.put("optus", "optus_pod", T); G.put("optus", "louvre", []); V, N, U = G.tris("optus", "optus_gantry"); z = V[..., 1]; m = ((abs(z - 38.5) < .02) | (abs(z - 40.7) < .02)).all(1); G.put("optus", "optus_gantry", V[~m], N[~m], None if U is None else U[~m])      # and the old ones' fronts and brackets
    for a, b, z in ((47.5, 398.4, 31.4), (446, 800, 31.4), (0, 47.5, 22.6), (398.4, 446, 22.6)): W.add("door_dark", B.band(20.3, 5.0, 20.3, z, a, b))
    # where the long side's middle tier meets the lower one of the south: a concrete wall up the rake (2a), the same at the far end
    V, N, U = G.tris("optus", "white"); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); s = i + f; m = ok & (V[..., 1].min(1) > 15) & (V[..., 1].max(1) < 19) & (d > -4) & (d < .5) & ((abs(s - 750) < .6) | (abs(s - 498) < .6)); G.put("optus", "white", V[~m], N[~m], None if U is None else U[~m])
    for s in (SW, 498.0): W.add("suite_wall", B.plate(s, [(-15.6, 8.6), (-15.6, 9.55), (1.6, 18.95), (1.6, 13.5), (-4.0, 13.5)], .25) + B.plate(s, [(-15.9, 7.9), (-15.9, 9.9), (-14.2, 10.8), (-14.2, 7.9)], 1.1))


def fronts(W, B):
    """What runs right round: hoops behind the lower tier, railings on every front, the suites' walls, the south's columns and counter."""
    # hoops along the back of the lower tier, between its stairs (1a: twelve in one block, four at each end of the raised rows)
    A = [a for a, g in aisles_at(ROWS - 1) if g > .7]
    for s0, s1 in zip(A, A[1:] + [A[0] + B.n]):
        m, raised = (s0 + s1) / 2, BLOCK[0] < (s0 + s1) / 2 < BLOCK[1]; w = 1.07; k = min(int((s1 - s0 - 2.4) / w) + 1, 14)
        if EDGE - 4 < m < 111 or 218 < m < 230 or 172 < m < 187: continue
        c = [s0 + 1.7 + w * j for j in range(4)] if raised and s0 < 210 else [s1 - 1.7 - w * j for j in range(4)] if raised else [m + (j - (k - 1) / 2) * w for j in range(k)]
        hoops(W, B, [(x, ROWS + .15, B.cap(x) + (BUP if raised else 0), .78) for x in c])
    for s in [16.0 * k for k in range(6)] + [16.0 * k for k in range(22, 50)]:      # V struts under the middle tier's front, one to a column (2a)
        x = B.ring(B.LA, s) + .8 * ROWS + .5; W.add("strut_dark", tube(B.at(s - .15, x + .15, B.cap(s)), B.at(s - 1.7, x - .05, 8.1), .28, 6) + tube(B.at(s + .15, x + .15, B.cap(s)), B.at(s + 1.7, x - .05, 8.1), .28, 6))
    a, b = MID[0] - 7, MID[1] + 7; railing(W, B, B.LE, B.ZU0, b, a + B.n, 1.0); railing(W, B, B.ru(1), B.zu(1), a, b, 1.0)
    railing(W, B, B.LC, lambda s: 9.0, 0, EDGE - .5, 1.0); railing(W, B, B.LC, lambda s: 9.0, 348, B.n, 1.0)
    railing(W, B, B.LX, lambda s: 8.6, C0 + .3, C1, 1.0); railing(W, B, B.LE, lambda s: 13.1, B0 + .3, B1 - .2, 1.0, off=-.4); railing(W, B, B.LE, lambda s: 16.9, A0 + .3, A1, 1.0, off=-.4)
    S0, S1 = np.where(B.S)[0][0], SUITES; railing(W, B, B.LS, lambda s: 17.6, S0, S1, 1.0, off=0)
    # suite walls (2a: three to a bay, one beside each column)
    def wall(s, d0, z): W.add("suite_wall", B.plate(s, [(d0, z), (d0, z + .12), (d0 + 1.25, z + 1.3), (d0 + 2.6, z + 1.3), (d0 + 2.6, z)], .12)); return s
    out = []
    for z, e, w in ((13.1, B0, B1), (16.9, A0, A1)): out += [(wall(s, B.ring(B.LE, s) + .02, z), z) for s in np.arange(COL[0] - .5, w - 1, 16 / 3) if s > e + 1]
    out += [(wall(s, B.LS + .02, 17.6), 17.6) for s in np.arange(COLS[0] + 1, S1, 16 / 3) if s > S0 + 1]
    for s in COLS:
        if S0 < s < S1: W.add("rail_pale", tube(B.at(s, B.LS + 2.5, 18.5), B.at(s, B.LS + 2.5, 20.6), .37) + tube(B.at(s, B.LS + 2.2, 18.6), B.at(s, B.LS + .6, 20.0), .14, 8) + tube(B.at(s, B.LS + .5, 14.7), B.at(s, B.LS + .5, 16.85), .36))
    for s in np.arange(S0 + 3, S1 - 12, 15.2): W.add("rail_pale", B.band(B.LS + .05, 15.52, B.LS + .45, 15.52, s, s + 11) + B.band(B.LS + .05, 15.36, B.LS + .05, 15.52, s, s + 11) + sum([bar(B.at(t, B.LS + .25, 14.7), B.at(t, B.LS + .25, 15.4), .05) for t in np.arange(s, s + 11.1, 2.2)], []))
    return out


def loge(W, B, Q, tier):
    """The box seats in the south's middle tier (2a): four counters across, on every second row, between sloping white sides."""
    H, D = 5.7 / 13, 11.96 / 13; row = lambda r: (B.LC + D * r, 9.0 + H * r); R, L = LOGE; new = []
    G = [(.0, .145), (.19, .475), (.515, .815), (.855, 1.0)]; at = lambda t: L + (R - L) * t
    def chairs(a, b, r):
        d0, z = row(r); n = int((abs(b - a) * .8 * (1 + 0 * d0)) / .5); w = .5 / (np.linalg.norm(B.at(a + 1, d0, 0) - B.at(a, d0, 0))); m = (a + b) / 2
        for k in range(n): t = m + (k - (n - 1) / 2) * w; p, q = B.at(t, d0 + .54, z), B.at(t, d0 - .46, z); v = (q - p)[[0, 2]]; new.append([p[0], z, p[2], *(v / np.linalg.norm(v))])
    for r in range(13):
        if r % 2 == 0:
            for a, b in G: chairs(at(a + .012), at(b - .012), r)
    for r in range(1, 13, 2):
        d0, z = row(r)
        for a, b in G:
            a, b = at(a), at(b); W.add("loge_white", B.band(d0 + .02, z + .5, d0 + .02, z + .84, b, a) + B.band(d0 + .02, z + .84, d0 + .4, z + .84, b, a) + B.plate(b, [(d0 - .75, z - H + .45), (d0 - .75, z + .5), (d0 + .02, z + .84), (d0 + .4, z + .84), (d0 + .4, z + .3), (d0, z + .3)], .12))
    for t, w, h in ((0, .24, .6), (.33, .18, .3), (.66, .18, .3), (1, .24, .8)): (d0, z0), (d1, z1) = row(0), row(13); W.add("loge_white", B.plate(at(t), [(d0, z0), (d0, z0 + h), (d1, z1 + min(h, .45)), (d1, z1)], w))
    n = np.array(new); return np.r_[Q, n], np.r_[tier, ["mid"] * len(n)], len(n)


SCREENS = (0.0, 398.5)                                       # the east screen's place on the ring, the west one's (the same seen from behind)
def on_screen(s): return any(1.0 < (s - o) % 800 < 47.0 for o in SCREENS)


def screens(G, B, W, up):
    """Under and beside the two screens (2a): a platform with a rail over four rows of chairs, a dark wall with two paler piers, the glass down to the platform on the left, chairs right up to the glass."""
    for mat in ("screen_void", "screen_pier"): G.put("optus", mat, [])
    for mat in ("optus_rail", "dark"):
        V, N, U = G.tris("optus", mat); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); s = i + f; lo, hi = V[..., 1].min(1), V[..., 1].max(1); m = ok & (lo > 22) & (hi < 25.9) & (d > -4) & (d < 4) & np.any([((s - o + 3) % B.n > 0) & ((s - o + 3) % B.n < 56) for o in SCREENS], 0); back = ok & (lo > 31.6) & (d > 9) & (mat == "optus_rail") & ~np.any([((s - o + 3) % B.n > 0) & ((s - o + 3) % B.n < 53) for o in SCREENS], 0)
        near = np.any([((s - o + 6) % B.n > 0) & ((s - o + 6) % B.n < 60) for o in SCREENS], 0); m |= ok & (mat == "optus_rail") & (lo > 23.5) & (d < 13) & near      # a black frame stood in the screens' own plane, over the end seats: the bars are the window's, 21 m back
        m |= back; G.put("optus", mat, V[~m], N[~m], None if U is None else U[~m])      # crown() stands the one behind the last row again
    V, N, U = G.tris("optus", "optus_slab"); i, f, d, ok = B.where(V.mean(1)[:, [0, 2]]); m = ok & (V[..., 1].max(1) > 22.5) & (V[..., 1].min(1) < 22.3) & (abs(d) < .6) & np.any([((i + f - o) % B.n > 0) & ((i + f - o) % B.n < 48) for o in SCREENS], 0); V[m, :, 1] = np.minimum(V[m, :, 1], 22.2); G.put("optus", "optus_slab", V, N, U)
    i, f, d, ok = B.where(up[:, [0, 2]]); s = i + f; new = []
    for o in SCREENS:
        a, b = o + .3, o + 47.3; z = 22.83; w0, w1 = o + 1.4, o + 40.0
        W.add("screen_void", B.band(.3, z, .3, 25.75, w0, w1) + B.band(.3, 25.75, -1.6, 25.75, w0, w1) + B.plate(w0, [(.3, z), (.3, 25.75), (2.0, 25.75), (2.0, z)], .1) + B.plate(w1, [(-.9, z), (-.9, 25.75), (2.0, 25.75), (2.0, z)], .1))
        for p, q in ((12.0, 16.0), (31.2, 34.9)): W.add("screen_pier", B.band(-.2, z, -.2, 25.85, o + p, o + q) + sum([B.plate(o + x, [(-.2, z), (-.2, 25.85), (.4, 25.85), (.4, z)], .05) for x in (p, q)], []))
        A, E = B.at(a, 0, 0), B.at(b, 0, 0); ta, tb = (B.at(e + .5, 0, 0) - B.at(e - .5, 0, 0) for e in (a, b)); ta, tb = ta / np.linalg.norm(ta), tb / np.linalg.norm(tb); X = np.array([-np.sign(A[0]), 0, 0]); Y = np.array([0, 1.0, 0]); W.cuts.append([(-ta, -(ta @ A)), (tb, tb @ E), (-Y, -z + .05), (Y, 40.0), (X, 0.0)])
        W.add("suite_wall", B.band(-2.45, z, .3, z, a, b) + B.band(-2.45, 22.2, -2.45, z, a, b)); W.add("screen_void", B.band(-.9, z + .01, .3, z + .01, w0, w1))
        railing(W, B, lambda s: -2.4, lambda s: z, a, b, 1.05, step=2.4, off=0, w=.05)
        zs = np.unique(np.round(up[ok & np.any([abs((s - e + 400) % B.n - 400) < 8 for e in (a, b)], 0), 1], 2))
        for zr in zs[np.r_[True, np.diff(zs) > .3]]:          # chairs up to the glass, on treads that lay bare
            if zr < 22.7 or zr > 32.6: continue
            m = ok & (abs(up[:, 1] - zr) < .06)
            for end, sgn in ((a, 1), (b, -1)):
                t = (s[m] - end + 400) % B.n - 400; t = t[(t * sgn < .3) & (t * sgn > -8)]
                if not len(t): continue
                t0 = (t * sgn).max(); x = end + sgn * t0; dd = float(d[m][np.argmin(abs((s[m] - x + 400) % B.n - 400))]); wid = np.linalg.norm(B.at(x + .5, dd, 0) - B.at(x - .5, dd, 0))
                for k in range(1, int((-t0 - .1) * wid / .5) + 1): u = x + sgn * k * .5 / wid; p = B.at(u, dd, zr); n = -B.EN[int(u) % B.n]; new.append([*p, *n, float(np.random.default_rng(int(u * 97 + zr * 10)).random() < DARK[int(np.clip(round((zr - B.ring(B.ZU0, a)) / ((33.5 - B.ring(B.ZU0, a)) / 24)), 0, 22))])])
        r = lambda q: (B.ring(B.LE, a) + B.ring(B.row_up, a) * q, B.ring(B.ZU0, a) + (33.5 - B.ring(B.ZU0, a)) / 24 * q)
        for x0, x1 in ((a - 5, a), (b, b + 5)):              # treads right up to the side walls
            for k in range(23): W.add("optus_tread", B.band(B.ru(k), B.zu(k, -.03), B.ru(k + 1), B.zu(k, -.03), x0, x1) + B.band(B.ru(k + 1), B.zu(k, -.03), B.ru(k + 1), B.zu(k + 1, -.03), x0, x1))
        for e in (a, b): W.add("suite_wall", B.plate(e, [(r(4)[0], r(4)[1] - .3), (r(4)[0], r(4)[1] + .75), (r(23)[0], r(23)[1] + .75), (r(23)[0], r(23)[1] - .3)], .16))
    for mat in ("optus_wingglass", "optus_bandglass"): G.put("optus", mat, [])      # the old panes: crown's one pane stands in the window now (1a, 2a)
    gone = ok & (up[:, 1] > 22.7) & np.any([((s - o) % B.n > .3) & ((s - o) % B.n < 47.3) for o in SCREENS], 0)      # nobody sits behind the screens
    print("chairs beside the screens", len(new), "taken from behind them", gone.sum()); return np.r_[up[~gone], np.array(new)]


def slim(G):
    """The roof's tubes, light strips and top cloth in longer pieces (the phone's triangle budget): they were cut every 0.2 m and 0.9 m. Runs of up to `most` quads that share their
    ends become one, wherever every corner taken out lies within `tol` metres of the straight line; the cloth's underside, seen from the seats, stays as it was."""
    def run(V, N, U, most, tol, turn):
        n = len(V) // 2; a, b = V[0:2 * n:2], V[1:2 * n:2]; ok = (np.abs(b[:, 0] - a[:, 0]).max(1) < 1e-3) & (np.abs(b[:, 1] - a[:, 2]).max(1) < 1e-3)
        C = lambda X: np.stack([X[0:2 * n:2, 0], X[0:2 * n:2, 1], X[0:2 * n:2, 2], X[1:2 * n:2, 2]], 1); Q = [C(X) for X in (V, N, U)]
        if turn: Q = [np.roll(X, -1, 1) for X in Q]                     # chains the other way across the sheet
        k = lambda p, q: (np.round(np.c_[p, q] * 200)).astype(int); head = {tuple(x): i for i, x in enumerate(k(Q[0][:, 0], Q[0][:, 1])) if ok[i]}; nxt = [head.get(tuple(x), -1) if ok[i] else -1 for i, x in enumerate(k(Q[0][:, 3], Q[0][:, 2]))]
        first = np.ones(n, bool); first[[j for j in nxt if j >= 0]] = False; out = [[], [], []]; done = ~ok
        for i in np.r_[np.flatnonzero(first), np.arange(n)]:
            while i >= 0 and not done[i]:
                g = [i]; done[i] = True; j = nxt[i]
                while j >= 0 and not done[j] and len(g) < most:
                    P = Q[0][g + [j]]; far = 0.
                    for x, y in ((0, 3), (1, 2)): A, B_ = P[0, x], P[-1, y]; e = (B_ - A) / max(np.linalg.norm(B_ - A), 1e-9); M = P[1:, x] - A; far = max(far, np.linalg.norm(M - (M @ e)[:, None] * e, axis=1).max())
                    if far > tol: break
                    g.append(j); done[j] = True; j = nxt[j]
                for o, X in zip(out, Q): q = [X[g[0], 0], X[g[0], 1], X[g[-1], 2], X[g[-1], 3]]; q = q[-1:] + q[:-1] if turn else q; o += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
                i = j
        odd = np.r_[np.repeat(~ok, 2), np.ones(len(V) - 2 * n, bool)]; return [np.r_[np.array(o).reshape(-1, *X.shape[1:]), X[odd]] for o, X in zip(out, (V, N, U))]
    for m, most, tol, both in (("membrane_lit_truss", 5, .015, 0), ("membrane_lit_lilac", 5, .015, 0), ("roof", 2, .04, 1)):
        V, N, U = G.tris("optus", m); u = U is None; U = np.zeros((len(V), 3, 2)) if u else U; was = len(V); V, N, U = run(V, N, U, most, tol, 0)
        if both: V, N, U = run(V, N, U, most, tol, 1)
        G.put("optus", m, V, N, None if u else U); print("slim", m, was, "->", len(V))
