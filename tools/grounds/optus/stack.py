"""Optus Stadium, finish.py's second half: the levels of the long sides, to photos 2a and 04 (their solved cameras agree to
about 0.3 m), and the parts between the tiers.

  - north: the lower tier rises 0.2 m a row (it was 0.3), 20 rows to a standing strip at 6.0 m; club balcony 7.9-8.6 m,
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
EDGE = 96                                                    # the end stand's side
# the top tier: an aisle midway between every two trusses, each with its entrance; open bays between four pairs of them, a
# terrace in the middle of the north (1a, 1b, 1c; 1a's camera solved on the trusses' own spacing, 0.25 m)
TOP = [8.0 + 16 * k for k in range(50)]
BAYS = [(120, 136), (312, 328), (520, 536), (712, 728)]
MID = (216, 232)
DARK = [.72, .74, .7, .65, .55, .5, .47, .48, .45, .45, .35, .25, .2, .17, .14, .08, .03, .02, .01, 0, 0, 0, 0]      # the share of dark chairs in each of its rows, front to back
KN = ([8.6, 9.0, 9.6, 11.5, 13.6, 14.5, 15.6, 17.5, 18.4, 19.5], [7.9, 8.15, 8.6, 10.45, 12.3, 13.1, 14.2, 16.0, 16.9, 18.0])      # north heights: build.py's, the photos'
LOUNGE, BENCH = (169.4, 281.4), (209.8, 240.0)               # the open lounge under the north's front rows, the team benches (1a)
# the lower tier's aisles: 1a shows the north's middle, 2a the north-east and the south-east, 04 the north-west; the rest at the same spacing
AISLES = [-37.5, -19.0, -2.5, 15.0, 34.1, 51.0, 67.3, 83.0, 97.1, 107.2, 123.1, 136.9, 153.4, 172.0, 186.7, 202.6, 217.4, 231.6, 247.3, 263.3, 278.3, 294.0, 311.2, 325.7, 342.9, 352.0, 367.5, 382.5, 397.0, 411.5, 426.5, 441.0, 455.5, 470.0, 485.0, 500.0, 515.5, 531.0, 547.0, 563.0, 579.5, 596.0, 612.5, 629.5, 646.5, 663.0, 679.5, 696.0, 714.3, 730.5, 746.0]
BLOCK = (203, 247)                                           # raised rows behind the benches (1a)
# field tunnels: inner sides at the front, inner sides at the back row, that row, where its lintel's foot is (row, height), its sides' height at the front
TUNNELS = [((112.9, 123.1), (113.1, 121.7), 15.4, (12.0, 3.77), 2.0), ((327.4, 336.2), (328.2, 335.3), 13.2, (10.2, 3.75), 2.0), ((722.0, 729.9), (717.7, 724.5), 13.0, (12.0, 4.6), 2.1),
           ((165.9, 169.4), (165.4, 169.0), 4.2, (3.0, 1.9), 2.02), ((281.4, 285.0), (281.7, 284.5), 4.0, (3.0, 1.85), 2.02)]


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

    def soft(self, s):
        """How steep the lower tier is at station s, of 0.3 m a row: the north rises 0.2."""
        s = np.asarray(s, float) % self.n; return 1 - np.clip(np.minimum((s - 88) / 24, (360 - s) / 24), 0, 1) / 3
    def cap(self, s): return 6.0 + (self.soft(s) - 2 / 3) * 1.5
    def ru(self, r): return lambda s: self.ring(self.LE, s) + self.ring(self.row_up, s) * r      # the top tier's row r: its front edge, its height
    def zu(self, r, o=0): return lambda s: self.ring(self.ZU0, s) + (33.5 - self.ring(self.ZU0, s)) / 24 * r + o
    def rake(self, s, r): return np.minimum(2 + .3 * r * self.soft(s), self.cap(s)) + np.where((np.asarray(s) > BLOCK[0]) & (np.asarray(s) < BLOCK[1]) & (np.asarray(r) >= 12), .5, 0)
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


def mouth(W, B, front, back, r1, foot, z0):
    """A field tunnel through the lower tier: two sloping concrete sides, a leaning lintel, dark inside; W.cuts takes the rows out."""
    t = .4; P = lambda s, r, z: B.at(s, B.ring(B.LA, s) + .8 * r, z); side = lambda k, r: front[k] + (back[k] - front[k]) * r / r1; zt = float(B.rake((back[0] + back[1]) / 2, r1)) + .15; zi = foot[1]; F = [P(front[k], 0, 0) for k in (0, 1)]; K = [P(back[k], r1, 0) for k in (0, 1)]; Y = np.array([0, 1.0, 0]); N = []
    for k in (0, 1):
        d = K[k] - F[k]; L = np.linalg.norm(d); d /= L; n = np.array([-d[2], 0, d[0]]); n *= np.sign((F[k] - F[1 - k]) @ n); N.append((n, d)); a = F[k] + n * t / 2; O = [a, a + Y * z0, a + d * L + Y * zt, a + d * (L + .5) + Y * zt, a + d * (L + 3)]; O.insert(4, a + d * (L + 3) + Y * (zi - .1)); T = []
        for q in (-1, 1): Z = [o + n * q * t / 2 for o in O]; T += [[Z[0], Z[i], Z[i + 1]] for i in range(1, len(Z) - 1)]
        for i in range(1, 4): T += quad(O[i] - n * t / 2, O[i + 1] - n * t / 2, O[i + 1] + n * t / 2, O[i] + n * t / 2)
        W.add("tunnel_white", T + quad(O[0] - n * t / 2, O[0] + n * t / 2, O[1] + n * t / 2, O[1] - n * t / 2)); g = [a + Y * (z0 + .9), a + d * L + Y * (zt + .9)]; W.add("front_rail", bar(*g, .05) + sum([bar(a + d * L * f + Y * (z0 + (zt - z0) * f), a + d * L * f + Y * (z0 + (zt - z0) * f + .9), .045) for f in np.linspace(0, 1, max(2, int(L / 1.6)))], []))
    r0 = foot[0]; f = [P(side(k, r0), r0, zi) for k in (0, 1)]; b = [K[k] + Y * zt for k in (0, 1)]; e = [K[k] + N[k][1] * .5 + Y * zt for k in (0, 1)]; far = [K[k] + N[k][1] * 3 for k in (0, 1)]
    W.add("tunnel_white", quad(f[0], f[1], b[1], b[0]) + quad(b[0], b[1], e[1], e[0]) + quad(e[0] - Y * .6, e[1] - Y * .6, e[1], e[0])); W.add("door_dark", quad(f[0], f[1], far[1] + Y * zi, far[0] + Y * zi) + quad(far[0], far[1], far[1] + Y * zi, far[0] + Y * zi)); W.add("strut_dark", quad(F[0] + Y * .02, F[1] + Y * .02, far[1] + Y * .02, far[0] + Y * .02))
    W.add("front_rail", bar(b[0] + Y * .9, b[1] + Y * .9, .05) + sum([bar(b[0] + (b[1] - b[0]) * f_, b[0] + (b[1] - b[0]) * f_ + Y * .9, .045) for f_ in np.linspace(0, 1, 5)], []))
    dm = (N[0][1] + N[1][1]) / 2; dm /= np.linalg.norm(dm); pl = [(N[k][0], (F[k] + N[k][0] * (t - .1)) @ N[k][0]) for k in (0, 1)] + [(dm, (K[0] + K[1]) / 2 @ dm + .5), (-dm, 2.0 - (F[0] + F[1]) / 2 @ dm), (Y, 7.0)]; W.cuts.append(pl); W.mouths.append(pl)


def lower(G, B, W, Q, tier):
    """The lower tier's aisles and chairs, laid again round the photos' aisles; the raised rows; the tunnels."""
    V, N, U = G.tris("optus", "seats"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); low = ok & (C[:, 1] < 8.7) & (d < -10); holes = [(110, 125), (160, 168), (318, 336)]      # the old tunnels: whole rows from beside them
    keep = np.ones(len(V), bool); add = []
    for a, b in holes:
        keep &= ~(low & (i >= a) & (i < b)); g = 126 if a < 200 else 300; m = low & (i >= g) & (i < g + b - a); P = V[m].reshape(-1, 3); j, e, dd, _ = B.where(P[:, [0, 2]]); s0 = j + e; s1 = s0 - g + a; o = dd - np.array([B.ring(B.LA, x) for x in s0]); add.append((np.array([B.at(x, B.ring(B.LA, x) + q, y) for x, q, y in zip(s1, o, P[:, 1])]).reshape(-1, 3, 3), N[m], U[m]))
    V, N, U = [np.concatenate([x[keep]] + [y[k] for y in add]) for k, x in enumerate((V, N, U))]
    P = V.reshape(-1, 3); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); low = ok & (C[:, 1] < 8.7) & (d < -10); j, e, dd, _ = B.where(P[:, [0, 2]]); lv = np.repeat(low, 3); s = j + e
    r = np.repeat((d - np.array([B.ring(B.LA, x) for x in i + f])) / .8, 3); blk = np.repeat((i >= BLOCK[0]) & (i < BLOCK[1]), 3) & (r > 11.97)
    y = np.where(P[:, 1] <= 2, P[:, 1], np.minimum(2 + (P[:, 1] - 2) * B.soft(s), B.cap(s))) + np.where(blk, .5, 0); P = P.copy(); P[lv, 1] = y[lv]; V = P.reshape(-1, 3, 3)
    a, b = LOUNGE; keep = ~(low & (i + f > a) & (i + f < b) & (V[..., 1].max(1) < 2.02) & (r[::3] < .12)); G.put("optus", "seats", V[keep], N[keep], U[keep])
    for t in TUNNELS: mouth(W, B, *t)
    inside = lambda p, m=.35: any(all(np.asarray(p) @ n < d + (m if n[1] == 0 else 0) for n, d in pl) for pl in W.mouths)
    # chairs and half steps
    old = tier == "lo"; Q, tier = Q[~old], tier[~old]; new = []; S = []; en = lambda s: B.EN[int(s) % B.n]; loc = lambda s, d: np.linalg.norm(B.at(s + .5, d, 0) - B.at(s - .5, d, 0))
    for a, b in zip(AISLES, AISLES[1:] + [AISLES[0] + B.n]):
        for r in range(20):
            m = (a + b) / 2; w = loc(m, B.ring(B.LA, m) + .8 * r + .42); u0, u1 = a + .83 / w, b - .83 / w; n = int(round((u1 - u0) * w / .5)) + 1
            for x in np.linspace(u0, u1, n):
                nn = B.N[int(x) % B.n]; z = float(B.rake(x, r))
                if (r > 14 and not nn) or 2 + .3 * r * B.soft(x) > B.cap(x) - .1: continue
                p = B.at(x, B.ring(B.LA, x) + .8 * r + .42, z)
                if not inside(p): new.append([p[0], z, p[2], *(-en(x))]); tt = "lob" if BLOCK[0] < x < BLOCK[1] and r >= 12 else "lo"; S.append(tt)
    T = []
    for a in AISLES:
        for r in range(20):
            if (r > 13 and not B.N[int(a) % B.n]) or 2 + .3 * (r + 1) * B.soft(a) > B.cap(a) + .02: continue
            d = B.ring(B.LA, a) + .8 * r; w = .6 / loc(a, d); z = float(B.rake(a, r)); h = .15 * float(B.soft(a)); c = [B.at(a + q * w, d + o, z) for o in (.4, .8) for q in (-1, 1)]; up = np.array([0, h, 0])
            if inside(c[0], .1) or inside(c[1], .1): continue
            T += quad(c[0], c[1], c[1] + up, c[0] + up) + quad(c[0] + up, c[1] + up, c[3] + up, c[2] + up) + quad(c[0], c[2], c[2] + up, c[0] + up) + quad(c[1], c[3], c[3] + up, c[1] + up)
    G.put("aisle_steps", "aisle_step", T); a, b = BLOCK; zr = lambda r, o: (lambda s: 2 + .3 * r * float(B.soft(s)) + o); la = lambda r: (lambda s: B.ring(B.LA, s) + .8 * r)
    W.add("suite_wall", B.band(la(11.95), zr(11, .1), la(11.95), zr(12, .8), a, b) + B.band(la(11.95), zr(12, .8), la(12.15), zr(12, .8), a, b)); railing(W, B, la(12), zr(12, .8), a, b, .45)
    for s in (a, b): W.add("suite_wall", B.plate(s, [(la(11.95)(s), zr(12, 0)(s)), (la(11.95)(s), zr(12, .85)(s)), (la(20.5)(s), zr(20, .85)(s)), (la(20.5)(s), zr(20, 0)(s))], .25))
    new = np.array(new); return np.r_[Q, new], np.r_[tier, np.array(S, "<U6")]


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
            if mat == "steel": keep &= ~(ok & B.S[i] & (lo > 16.2) & (hi < 16.4) & (d < 0))
            if mat == "concrete": keep &= ~(n & (lo > 20.4) & (hi < 22.5) & (d < -2))                                                                                    # the deck over the three front rows
            if mat in ("white", "optus_recess", "concrete", "optus_tunroom", "optus_tunfloor", "optus_tunsign", "optus_tunlamp"): keep &= ~(ok & old(i, d) & (hi < 8.65))
            if mat in ("optus_slab", "dark"): keep &= ~(ok & (i >= 316) & (i < 340) & (d < -8.5) & (hi < 8.65))
            if mat == "optus_recess": keep &= ~(ok & (i >= 97) & (i < 100) & (lo > 17.4) & (hi < 23.8))
            if mat == "seats": keep &= ~(ends & (lo > 8.9) & (hi < 18.2)); low[:] = False      # lower() does its rows
            if mat == "steel": keep &= ~(st & (hi - lo < .2) & (d < -4.5)) & ~(ok & B.S[i] & (lo > 18.4) & (hi < 18.8) & (d < -3))      # bright top rails; the photos' are thin
            if mat in ("aisle_step_mid",): keep &= ~ends
            if mat in ("ribbon", "dark"): keep &= ~(ends & (lo > 6.4) & (hi < 9.1))
            if mat == "white": keep &= ~(ok & (i >= 98) & (i <= 101) & (hi > 5.9) & (d < 1))
            level = lambda z0, z1, e, dmax: st & (i + f < e) & (lo > z0) & (hi < z1) & (d < dmax)
            keep &= ~(st & (i + f > B1) & (lo > 13.2) & (hi < 17.05) & (d < -2.4)) & ~(level(17.1, 19.6, A0, -2.4) | level(13.2, 17.05, B0, -2.4) | level(8.5, 13.65, C0, -4.0))
            if mat in ("optus_recess",): keep &= ~(ok & (i >= 100) & (i < 110) & (d > -2.6) & (d < -.5) & (hi - lo < .1) & (lo > 11.4) & (lo < 15.7))
            if mat.startswith("aisle_step"): keep = np.repeat(keep.reshape(-1, 24 if mat.endswith("mid") else 12).all(1), 24 if mat.endswith("mid") else 12)      # whole steps only
            y = V[..., 1]; ii = np.repeat(i[:, None], 3, 1); V[..., 1] = np.where(st[:, None], lift(y, ii), y)
            if low.any(): P = V[low].reshape(-1, 3); a, b, _, _ = B.where(P[:, [0, 2]]); q = a + b; P[:, 1] = np.where((P[:, 1] > 6.55) & ~B.N[a], P[:, 1], np.where(P[:, 1] <= 2, P[:, 1], np.minimum(2 + (P[:, 1] - 2) * B.soft(q), B.cap(q)))); V[low] = P.reshape(-1, 3, 3)
            if mat == "ribbon":
                e = (i < 61) | (i >= 787); V[..., 1] = np.where(e[:, None], np.where(V[..., 1] > 8.5, 9.2, 8.45), np.where(V[..., 1] > 8.5, 8.65, 7.9)); W.add("rail_pale", B.band(B.LC, 8.65, B.LC, 9.02, 61, EDGE) + B.band(B.LC, 8.65, B.LC, 9.02, 348, 787))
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
    keep = ~(a & (s < A0 + .5)) & ~(b & ((s < B0 + .5) | (s > B1 - .3))) & ~(club & (s < C0 + .5)) & ~(ok & B.S[i] & (z > 15.2) & (z < 15.4)) & ~(ok & (i >= EDGE - 1) & (i < 100) & (z > 8.9))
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
    W.add("door_dark", B.band(-11.6, 13.08, -2.3, 13.08, 333, 347.5) + B.band(-2.3, 16.1, -2.3, 19.9, 344, 347.5))      # the west end: a floor behind the balcony, the wall over it closed
    # behind the lower tier: a standing strip, a dark concourse, V struts
    W.add("strut_dark", B.band(lambda s: B.ring(B.LX, s) - .8, B.cap, -4.0, B.cap, 100, 348) + B.band(-12.6, B.cap, -1.0, B.cap, EDGE - 1, 100) + B.band(-3.0, 5.9, -3.0, 9.3, EDGE - 1, 110)); W.add("door_dark", B.band(-4.0, 5.9, -4.0, 8.2, 110, 348))
    for s in [112 + 32 * k for k in range(3)] + [176 + 8 * k for k in range(7)] + [232 + 16 * k for k in range(7)]:
        x = B.ring(B.LX, s) + .5; W.add("strut", tube(B.at(s - .1, x, 6.0), B.at(s - 1.7, x, 7.95), .2, 8) + tube(B.at(s + .1, x, 6.0), B.at(s + 1.7, x, 7.95), .2, 8))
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
    W.add("rail_pale", tube(B.at(103.9, e + .8, 6.0), B.at(103.9, e + .8, 16.0), .4) + tube(B.at(95.3, -2.6, 6.0), B.at(95.3, -2.6, 19.6), .42) + tube(B.at(EDGE - .2, -12.6, 6.4), B.at(EDGE, -9.4, 11.6), .36))
    W.add("suite_wall", B.plate(EDGE, [(-15.95, 9.6), (-15.95, 7.6), (-14.6, 7.2), (-1.0, mz(-1.0) - 2.4), (-1.0, mz(-1.0) + 1.0)], .3))
    W.add("door_dark", B.plate(EDGE - .35, [(-12.6, 5.9), (-12.6, 6.9), (-1.0, mz(-1.0) - 2.4), (-1.0, 5.9)], .1)); W.add("suite_wall", B.band(-4.2, 15.86, -4.2, 16.0, EDGE, A0) + B.band(-4.2, 16.0, -1.6, 16.0, EDGE, A0))
    for s, z0, z1, d1 in ((A0, 16.0, 16.9, -1.4), (B0, 12.3, 13.1, -1.4)): W.add("suite_wall", B.plate(s + .1, [(B.ring(B.LE, s) - .5, z0), (B.ring(B.LE, s) - .5, z1), (d1, z1), (d1, z0)], .1)); railing(W, B, lambda t: B.ring(B.LE, t) - .4, lambda t: z1, s + .1, s + .2, top=False)
    W.add("suite_wall", B.plate(B1 - .1, [(B.ring(B.LE, B1) - .5, 12.3), (B.ring(B.LE, B1) - .5, 13.1), (-1.4, 13.1), (-1.4, 12.3)], .1) + B.plate(A1, [(B.ring(B.LE, A1) - .5, 16.0), (B.ring(B.LE, A1) - .5, 16.9), (-1.4, 16.9), (-1.4, 16.0)], .1)); W.add("strut_dark", B.band(-2.3, 13.0, -2.3, 16.1, B1 - .4, 350)); W.add("rail_pale", tube(B.at(343.9, B.ring(B.LE, 343.9) + 1.7, 13.9), B.at(343.9, B.ring(B.LE, 343.9) + 1.7, 16.0), .34))
    x = B.ring(B.LX, C0); W.add("suite_wall", B.plate(C0 + .1, [(x, 7.9), (x, 8.6), (x + 3.0, 10.5), (-4.0, 10.5), (-4.0, 7.9)], .1))
    # field level
    a, b = LOUNGE; p, q = BENCH; la = lambda o: (lambda s: B.ring(B.LA, s) + o)
    W.add("suite_wall", B.band(la(-.3), 1.72, la(-.3), 2.34, a, b) + B.band(la(-.3), 2.34, la(.1), 2.34, a, b) + B.band(la(.1), 1.99, la(.1), 2.34, a, b) + B.band(la(-.3), 1.72, la(2.6), 1.72, a, b))
    for s0, s1 in ((a, p), (q, b)):
        W.add("door_dark", B.band(la(2.6), 0, la(2.6), 1.72, s0, s1) + B.band(la(0), .02, la(2.6), .02, s0, s1))
        for s in np.arange(s0 + 2, s1 - 1, 4.2): W.add("suite_wall", tube(B.at(s, B.ring(B.LA, s) + .35, 0), B.at(s, B.ring(B.LA, s) + .35, 1.75), .13, 8))
    W.add("bench_blue", B.band(la(.7), 0, la(.7), 1.72, p, q)); W.add("tunnel_white", B.band(la(-1.1), 2.3, la(-.3), 2.42, p, q) + B.band(la(-1.1), 2.18, la(-1.1), 2.3, p, q) + B.band(la(.2), .45, la(.65), .45, p, q) + B.band(la(.2), .1, la(.2), .45, p, q)); W.add("door_dark", B.band(la(-.3), .02, la(.7), .02, p, q))
    for s in (a, b, p, q): W.add("suite_wall", B.plate(s, [(B.ring(B.LA, s) - .3, 0), (B.ring(B.LA, s) - .3, 2.34), (B.ring(B.LA, s) + 2.6, 2.34), (B.ring(B.LA, s) + 2.6, 0)], .2))
    Q, tier = lower(G, B, W, Q, tier); return Q, tier, up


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


def crown(G, B, W):
    """What stands behind the last row and hangs from the roof's edge (1a, 2a): a tall balustrade with a post every 2.6 m, a round column under each truss and a shorter one midway, the
    window posts, a pipe of small blue lamps, the speakers. And a dark wall inside the facade, so nothing shows through the gaps between the levels."""
    V, N, U = G.tris("optus", "steel"); C = V.mean(1); i, f, d, ok = B.where(C[:, [0, 2]]); m = ok & (d > 20) & (V[..., 1].min(1) > 31) & (V[..., 1].max(1) < 37.6); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); out = (n[:, 0] * B.EN[i][:, 0] + n[:, 2] * B.EN[i][:, 1]) > 0
    G.like("steel_out", "steel"); G.put("optus", "steel_out", V[m & out], N[m & out], None if U is None else U[m & out]); G.put("optus", "steel", V[~m], N[~m], None if U is None else U[~m])      # the glass's own bars belong to the outside
    G.put("optus", "rail_pale", []) if "rail_pale" in G.name else None
    on = lambda s: any(-.4 < (s - o + 400) % B.n - 400 < 47.7 for o in SCREENS); top = lambda s, o=0: B.zu(22)(s) + 1.97 + o; dr = lambda s: B.ru(23)(s) + .15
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
        W.add("strut", tube(B.at(t, 20.5, low(t)), B.at(t, 20.5, 38.9), .27, 8) + tube(B.at(t + 8, 20.5, low(t + 8)), B.at(t + 8, 20.5, 38.0), .21, 8))
        for q in (4, 12): W.add("strut_dark", bar(B.at(t + q, 21.2, low(t + q)), B.at(t + q, 21.2, 37.1), .13))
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
    for s in (750.15, 498.0): W.add("suite_wall", B.plate(s, [(-15.6, 8.6), (-15.6, 9.55), (1.6, 18.95), (1.6, 13.5), (-4.0, 13.5)], .25))


def fronts(W, B):
    """What runs right round: hoops behind the lower tier, railings on every front, the suites' walls, the south's columns and counter."""
    # hoops, four to a block between two aisles
    for s0, s1 in zip(AISLES, AISLES[1:] + [AISLES[0] + B.n]):
        m = (s0 + s1) / 2; w = (s1 - s0) * .8 - 1.6; k = 8 if s0 in (AISLES[10], 696.0) else 4 if w > 7.5 else 3 if w > 5 else 0; nn = B.N[int(m) % B.n]
        if w > 26 or (EDGE - 4 < m < 100): continue
        for j in range(k):
            c = m + (j - (k - 1) / 2) * 1.62; d = (B.ring(B.LA, m) + 20.35 / 22 * (B.ring(B.LX, m) - B.ring(B.LA, m))) if nn else B.ring(B.LB, m) + .3; z = float(B.cap(m)); a, b = B.at(c - .7, d, z), B.at(c + .7, d, z); up = np.array([0, 1.08, 0]); W.add("hoop", bar(a, a + up, .055) + bar(b, b + up, .055) + bar(a + up, b + up, .055))
    for s in [1.5 + 16.55 * k for k in range(6)] + [348.5 + 15.6 * k for k in range(29)]:      # V struts under the middle tier's front (2a: 14.9, 32.9, 51, 67.6, 84; 698, 714, 730, 746, 763, 781)
        if s < EDGE - 3 or s > 350: x = B.ring(B.LB, s) + .5; W.add("strut_dark", tube(B.at(s - .1, x, 6.5), B.at(s - 1.6, x + .9, 8.0), .2, 6) + tube(B.at(s + .1, x, 6.5), B.at(s + 1.6, x + .9, 8.0), .2, 6))
    a, b = MID[0] - 7, MID[1] + 7; railing(W, B, B.LE, B.ZU0, b, a + B.n, 1.0); railing(W, B, B.ru(1), B.zu(1), a, b, 1.0)
    railing(W, B, B.LC, lambda s: 9.0, 0, EDGE - .5, 1.0); railing(W, B, B.LC, lambda s: 9.0, 348, B.n, 1.0)
    railing(W, B, B.LX, lambda s: 8.6, C0 + .3, C1, 1.0); railing(W, B, B.LE, lambda s: 13.1, B0 + .3, B1 - .2, 1.0, off=-.4); railing(W, B, B.LE, lambda s: 16.9, A0 + .3, A1, 1.0, off=-.4)
    S0, S1 = np.where(B.S)[0][[0, -1]]; railing(W, B, B.LS, lambda s: 17.6, S0, S1, 1.0, off=0)
    a, b = LOUNGE; lf = lambda s: B.ring(B.LA, s) + (-.25 if a < s < b else .06)
    cut = sorted((t[0][0] - .6, t[0][1] + .6) for t in TUNNELS)      # no fence across a tunnel
    for s0, s1 in zip([c[1] for c in cut], [c[0] for c in cut[1:]] + [cut[0][0] + B.n]): railing(W, B, lf, lambda s: 2.34 if a < s < b else 2.0, s0, s1, 1.0, step=.9, off=0, w=.04)
    # suite walls (2a: three to a bay, one beside each column)
    def wall(s, d0, z): W.add("suite_wall", B.plate(s, [(d0, z), (d0, z + .12), (d0 + 1.25, z + 1.3), (d0 + 2.6, z + 1.3), (d0 + 2.6, z)], .12)); return s
    out = []
    for z, e, w in ((13.1, B0, B1), (16.9, A0, A1)): out += [(wall(s, B.ring(B.LE, s) + .02, z), z) for s in np.arange(COL[0] - .5, w - 1, 16 / 3) if s > e + 1]
    out += [(wall(s, B.LS + .02, 17.6), 17.6) for s in np.arange(COLS[0] + 1, S1, 16 / 3) if s > S0 + 1]
    for s in COLS:
        if S0 < s < S1: W.add("rail_pale", tube(B.at(s, B.LS + 2.5, 18.5), B.at(s, B.LS + 2.5, 20.6), .37) + tube(B.at(s, B.LS + 2.2, 18.5), B.at(s, B.LS + .6, 19.9), .14, 8) + tube(B.at(s, B.LS + .5, 14.7), B.at(s, B.LS + .5, 16.85), .36))
    for s in np.arange(S0 + 3, S1 - 12, 15.2): W.add("rail_pale", B.band(B.LS + .05, 15.52, B.LS + .45, 15.52, s, s + 11) + B.band(B.LS + .05, 15.36, B.LS + .05, 15.52, s, s + 11) + sum([bar(B.at(t, B.LS + .25, 14.7), B.at(t, B.LS + .25, 15.4), .05) for t in np.arange(s, s + 11.1, 2.2)], []))
    return out


def loge(W, B, Q, tier):
    """The box seats in the south's middle tier (2a): four counters across, on every second row, between sloping white sides."""
    H, D = 5.7 / 13, 11.96 / 13; row = lambda r: (B.LC + D * r, 9.0 + H * r); L, R = 680.8, 657.4; i, f, d, ok = B.where(Q[:, [0, 2]]); s = i + f; Q0 = Q[ok & (tier == "mid") & (s > 681.5) & (s < 687)]; old = ok & (tier == "mid") & (s > 648.9) & (s < 681.3); Q, tier = Q[~old], tier[~old]; new = []
    G = [(.0, .145), (.19, .475), (.515, .815), (.855, 1.0)]; at = lambda t: L + (R - L) * t
    def chairs(a, b, r):
        d0, z = row(r); n = int((abs(b - a) * .8 * (1 + 0 * d0)) / .5); w = .5 / (np.linalg.norm(B.at(a + 1, d0, 0) - B.at(a, d0, 0))); m = (a + b) / 2
        for k in range(n): t = m + (k - (n - 1) / 2) * w; p, q = B.at(t, d0 + .54, z), B.at(t, d0 - .46, z); v = (q - p)[[0, 2]]; new.append([p[0], z, p[2], *(v / np.linalg.norm(v))])
    for r in range(13):
        chairs(656.6, 649.6, r)
        if r % 2 == 0:
            for a, b in G: chairs(at(a + .012), at(b - .012), r)
    for r in range(1, 13, 2):
        d0, z = row(r)
        for a, b in G:
            a, b = at(a), at(b); W.add("loge_white", B.band(d0 + .02, z + .5, d0 + .02, z + .84, b, a) + B.band(d0 + .02, z + .84, d0 + .4, z + .84, b, a) + B.plate(b, [(d0 - .75, z - H + .45), (d0 - .75, z + .5), (d0 + .02, z + .84), (d0 + .4, z + .84), (d0 + .4, z + .3), (d0, z + .3)], .12))
    for t, w, h in ((0, .24, .75), (.33, .18, .3), (.66, .18, .3), (1, .24, 1.0)): (d0, z0), (d1, z1) = row(0), row(12.8); W.add("loge_white", B.plate(at(t), [(d0, z0), (d0, z0 + h), (d1, z1 + h), (d1, z1)], w))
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
    for mat in ("optus_wingglass", "optus_bandglass"): G.put("optus", mat, [])      # clear glass: only its frames show, the sky through them (1a, 2a)
    gone = ok & (up[:, 1] > 22.7) & np.any([((s - o) % B.n > .3) & ((s - o) % B.n < 47.3) for o in SCREENS], 0)      # nobody sits behind the screens
    print("chairs beside the screens", len(new), "taken from behind them", gone.sum()); return np.r_[up[~gone], np.array(new)]
