"""The Gabba's stand, roof and gates, rebuilt from the real building's own nodes (26 Dec 2026).

    python tools/grounds/gabba/polish.py BASE_DIR OUT_DIR        # gabba.glb and the seats; then seat_legs.py OUT_DIR

ring62.json holds the 62 nodes of the white tube ring round the roof, read off Queensland's own straight-down photo and
put upright (high things lean 0.12 m a metre in it), the way in from each (the rafter), the depth of the roof there and
how far in the playing fence stands. Every place in the stand is (s, m, h): s bays round from the west, going by the
south; m metres in from the ring; h metres over the grass. The heights come from five photos whose cameras were solved
on those nodes: the 2024 Test (from the north-west), the 2017 one-dayer (from the east), the 2017 Heat match, the 2025
street photo from Stanley Street and an aerial from the south-east.
"""
import io, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, ".."))
from glbkit import Kit
from face_right import fix
D = json.load(open(os.path.join(HERE, "ring62.json"))); R, U, INNER, MF = (np.array(D[k], float) for k in ("R", "U", "inner", "fence")); N = 62
rng = np.random.RandomState(1895)

# ---- heights and depths (metres) --------------------------------------------------------------------------------------
Z_RING, Z_EDGE, Z_MAST, M_MAST = 23.25, 23.65, 28.35, 4.35            # the ring, the roof's inner edge, the mast heads
UP0, UPT, UPR, UPN, UPM = 9.775, .78, .52125, 21, 22.0                     # the top deck: front row's floor, tread, riser, rows, its front
LN0, LNR, LNN = .75, .38, 16                                          # the north side's one deep lower deck
LS0, LSR, LSN = .03, .23, 9                                           # the south side's lower deck: its front row is down at the grass (heads and seats over the fence in the 2017 and 2024 photos)
MD0, MDR, MDN = 4.21, .37, 6                                          # its middle deck: rows and steps counted in the 2017 Heat photo
TB0, TBR, TBD = 4.70, .755, 1.334                                     # the table boxes on it: front row's floor, riser, tread
MDW, TERR_H, SOF = 5.6, 7.1, 4.0                                      # how deep the middle deck is to the wall behind it, the floor of the rooms behind that wall, the ceiling under it
T1, E1, T2, E2 = 11.02, 6.15, 20.01, 15.08                            # the two long runs of table boxes (2008 and 2010 photos; 2017 for the second, seen as far as 18.7: the rest of it repeats the first)
VOM = {33.27: (15, -1), 31.7: (16, 1), 30.28: (17, 1), 28.63: (18, 1), 27.25: (19, 1), 25.64: (20, 1), 24.28: (21, -1)}      # the east side's ways up into the middle deck: number, which way its front steps stand
LA = (-1.89, -.155, .95, 2.635, 4.0, 5.85, 7.36, 9.03, 10.25, 11.85, 13.15, 14.85, 16.15, 18.0, 19.96, 21.05, 22.9, 24.055, 25.75, 27.15, 29.14)      # the lower deck's stairs: read off the 2010 England, 2017 Pakistan and Heat and 2024 photos; 5.85 and 11.85 to 18.0 seen by none of them, under the doorways above
RS, ZL = 30.01, TB0 + TBR                                             # where the lower deck's seats end: a paved ramp between them and the terrace (2024); the floor behind the two-row table boxes
TUN = (2.05, 4.8, 18.6, 20.49)                                        # the lower deck's own ways out, down under the stand
TR, WALK = .8, 1.4                                                    # tread; the track between the fence and the first row
DECK, M_DECK = 11.3, 3.9                                              # the open walkway round the outside
B1, B2 = (9.25, 10.15), (3.9, 4.72)                                   # the two ribbon boards
GAP_W, GAP_E = (58.03, 59.03), (34.05, 34.76)                         # the two ways through to the field
SCR_W, SCR_E = (60.15, 61.85), (26.15, 27.95)                         # the two screens
TERR = (30.5, 34.05)                                                  # the terrace at the fence with the yellow umbrellas
# doorways, the same places in every deck: pairs 1.7 bays apart, a pair every three bays (numbers 40 to 78 upstairs, read off the photos)
NUM = {40: 54.15, 41: 52.85, 42: 51.15, 43: 49.85, 44: 48.15, 45: 46.85, 46: 45.15, 47: 43.85, 48: 42.15, 49: 40.85, 50: 39.15, 51: 37.85, 52: 36.15, 53: 34.85, 54: 33.15, 55: 31.85, 56: 30.15,
       57: 28.85, 58: 27.15, 59: 25.75, 60: 24.15, 61: 22.85, 62: 21.15, 63: 19.85, 64: 18.0, 65: 16.15, 66: 14.85, 67: 13.15, 68: 11.85, 69: 10.15, 70: 8.85, 71: 7.15, 72: 5.85, 73: 4.15, 74: 2.85,
       75: 1.15, 76: 58.85, 77: 57.15, 78: 55.85}
TINT = lambda s: "gb_yellow" if s < 13.5 or s > 57 else "gb_teal" if s < 31 else "gb_maroon"      # the concourse's colours by side
DOORS = sorted(NUM.values()); OUTER = (40.85, 39.15, 22.85, 21.15, 19.85, 18.0, 8.85, 7.15)      # pairs with a platform between them have their stairs on the outside
LOW = (54.15, 51.15, 48.15, 45.15, 42.15, 39.15, 36.15, 33.15, 30.15, 27.15, 24.15, 21.15, 18.0, 16.15, 13.15, 10.15, 7.15, 4.15, 1.15, 57.15)      # the lower-s door of each pair
side = lambda d, up=True: (1 if d in LOW else -1) * (-1 if up and d in OUTER else 1)      # which side of a doorway its stair goes up
AISLE = 1.05
HYUNDAI = (56.6, 65.9)                                                # bays with the Hyundai Centre built against them (65.9 = 3.9)

from levels import G, ROAD, KN, KS, ground


A = {}      # paint -> [(V, N, UV)]


def P(s, m, h):
    """(s, m, h) -> model metres; straight between the nodes, as the building is."""
    s, m, h = np.broadcast_arrays(np.asarray(s, float), np.asarray(m, float), np.asarray(h, float)); i = np.floor(s + 1e-9).astype(int); t = (s - i)[..., None]; a, b = i % N, (i + 1) % N
    p = (R[a] + m[..., None] * U[a]) * (1 - t) + (R[b] + m[..., None] * U[b]) * t
    return np.stack([p[..., 0], h, -p[..., 1]], -1)


def mf(s):
    s = np.asarray(s, float); i = np.floor(s + 1e-9).astype(int); t = s - i; return MF[i % N] * (1 - t) + MF[(i + 1) % N] * t


def inn(s):
    s = np.asarray(s, float); i = np.floor(s + 1e-9).astype(int); t = s - i; return INNER[i % N] * (1 - t) + INNER[(i + 1) % N] * t


def inward(s): return P(s, 1., 0.) - P(s, 0., 0.)
def wide(s, m): i = np.floor(s); return float(np.linalg.norm(P(i + .75, m, 0) - P(i + .25, m, 0)) * 2)      # metres a bay
def put(mat, V, Nn=None, uv=None):
    V = np.asarray(V, float).reshape(-1, 3, 3)
    if not len(V): return
    n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1); k = L > 1e-8
    if Nn is None: Nn = np.repeat((n / np.maximum(L, 1e-12)[:, None])[:, None], 3, 1)
    if uv is None:      # flat on: 4 m a picture
        a = np.abs(n); up = a[:, 1] >= np.maximum(a[:, 0], a[:, 2]); q = np.where((a[:, 0] > a[:, 2])[:, None], V[..., 2], V[..., 0])
        uv = np.stack([np.where(up[:, None], V[..., 0], q), np.where(up[:, None], V[..., 2], -V[..., 1])], -1) / 4
    Nn, uv = np.array(np.broadcast_to(Nn, V.shape), float), np.array(uv, float).reshape(-1, 3, 2); f = (n * Nn.sum(1)).sum(1) < 0      # corners run with their normals, or the game lights the back
    V = V.copy(); V[f], Nn[f], uv[f] = V[f][:, ::-1], Nn[f][:, ::-1], uv[f][:, ::-1]; A.setdefault(mat, []).append((V[k], Nn[k], uv[k]))


def quads(a, b, c, d, hint=None):
    """Four-corner faces (arrays (n, 3)), turned to face `hint`."""
    a, b, c, d = (np.asarray(v, float).reshape(-1, 3) for v in (a, b, c, d)); V = np.stack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)], 1).reshape(-1, 3, 3)
    if hint is not None:
        n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); h = np.repeat(np.broadcast_to(np.asarray(hint, float), a.shape), 2, 0); f = (n * h).sum(1) < 0; V[f] = V[f][:, ::-1]
    return V


def cuts(a, b): return np.unique(np.r_[a, np.arange(np.floor(a) + 1, b), b].round(6))
def face(mat, s0, s1, p0, p1, hint):
    """A band from s0 to s1 between two edge lines; each edge (m, h) or a function of s giving them. hint: 'up', 'in' (to the field), 'out', 'down'."""
    c = cuts(s0, s1); e = lambda q, s: q(s) if callable(q) else (np.full(len(s), q[0], float), np.full(len(s), q[1], float))
    A_, B_ = P(c, *e(p0, c)), P(c, *e(p1, c)); x = {"up": [0, 1., 0], "down": [0, -1., 0]}.get(hint); x = x if x is not None else inward((c[:-1] + c[1:]) / 2) * (1 if hint == "in" else -1)
    put(mat, quads(A_[:-1], A_[1:], B_[1:], B_[:-1], x))


def fence_edge(d, h): return lambda s: (mf(s) - d, np.full(len(s), h, float))
def rod(mat, a, b, r, n=6, r2=None):
    """Round bars from a to b, many at once, lit round."""
    a, b = np.asarray(a, float).reshape(-1, 3), np.asarray(b, float).reshape(-1, 3); a, b = np.broadcast_arrays(a, b); d = b - a; d = d / np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]
    s = np.cross(d, np.where(np.abs(d[:, 1:2]) < .95, [[0., 1, 0]], [[1., 0, 0]])); s /= np.linalg.norm(s, axis=1)[:, None]; u = np.cross(d, s); t = np.linspace(0, 2 * np.pi, n + 1) + np.pi / n
    K = np.cos(t)[None, :, None] * s[:, None] + np.sin(t)[None, :, None] * u[:, None]; X, Y = a[:, None] + K * r, b[:, None] + K * (r if r2 is None else r2)
    q = lambda i, j: (X[:, i], X[:, j], Y[:, j], Y[:, i]); V = []; M = []
    for i in range(n):
        x0, x1, y1, y0 = q(i, i + 1); f = K[:, i] + K[:, i + 1] if n < 5 else None; na, nb = (f / np.linalg.norm(f, axis=1)[:, None],) * 2 if n < 5 else (K[:, i], K[:, i + 1])
        V += [np.stack([x0, y1, x1], 1), np.stack([x0, y0, y1], 1)]; M += [np.stack([na, nb, nb], 1), np.stack([na, na, nb], 1)]
    put(mat, np.concatenate(V), np.concatenate(M), np.zeros((len(V) * len(a), 3, 2)))


def line(mat, s0, s1, p, r, n=4):
    c = cuts(s0, s1); q = P(c, *(p(c) if callable(p) else p)); rod(mat, q[:-1], q[1:], r, n)


def block(mat, c, ax, ay, az):
    """A box round c with half sides ax, ay, az."""
    c, ax, ay, az = (np.asarray(v, float) for v in (c, ax, ay, az))
    for x, y, z in ((ax, ay, az), (ay, az, ax), (az, ax, ay)):
        for g in (1, -1): put(mat, quads(c + g * z - x - y, c + g * z + x - y, c + g * z + x + y, c + g * z - x + y, g * z))


def wallslab(mat, s0, m0, lo0, hi0, s1, m1, lo1, hi1, t=.18):
    """A wall between two uprights (s, m, foot, head), t thick."""
    a, b, c, d = P(s0, m0, lo0), P(s1, m1, lo1), P(s1, m1, hi1), P(s0, m0, hi0); w = b - a; w[1] = 0; w = np.cross(w, [0, 1., 0]); w *= t / 2 / np.linalg.norm(w)
    put(mat, quads(a + w, b + w, c + w, d + w, w)); put(mat, quads(a - w, b - w, c - w, d - w, -w)); put(mat, quads(d + w, c + w, c - w, d - w, [0, 1., 0])); put(mat, quads(a + w, d + w, d - w, a - w, a - b)); put(mat, quads(b + w, c + w, c - w, b - w, b - a))


def minus(iv, holes):
    out = [iv]
    for a, b in holes:
        n = []
        for x, y in out:
            if b <= x or a >= y: n.append((x, y)); continue
            if a > x: n.append((x, a))
            if b < y: n.append((b, y))
        out = n
    return [q for q in out if q[1] - q[0] > 1e-4]


def railing(mat, s0, s1, p, h=1.05, bars=4, post=1.9, r=.022):
    """Bars and posts along (m, floor)."""
    e = p if callable(p) else (lambda s: (np.full(len(s), p[0], float), np.full(len(s), p[1], float)))
    for j in range(bars): line(mat, s0, s1, lambda s, j=j: (e(s)[0], e(s)[1] + h * (1 - j / bars)), r * (1.4 if j == 0 else 1), 4)
    c = cuts(s0, s1)
    for a, b in zip(c[:-1], c[1:]):
        k = max(1, int(round((b - a) * wide((a + b) / 2, float(e(np.array([a]))[0][0])) / post))); q = np.linspace(a, b, k + 1)[:-1] + 1e-4; m, z = e(q); rod(mat, P(q, m, z), P(q, m, z + h), r * 1.3, 4)


SEATS = []      # (s, m, h, kind)
def seats_on(s0, s1, m, h, kind=None):
    """Seats half a metre apart along a row from s0 to s1 (as the top row's are in the 2017 Heat photo: 14 seats in 6.5 m), in one run from aisle to aisle; none alone."""
    c = cuts(s0, s1); q = P(c, m(c), 0.); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; n = int((L[-1] - .02) / .502)
    if n < 2: return
    x = np.interp((L[-1] - (n - 1) * .502) / 2 + np.arange(n) * .502, L, c); SEATS.extend(zip(x, m(x), np.full(n, h, float), [kind] * n))


def deck(s0, s1, front, h0, riser, tread, n, doors=(), aisles=(), paint="gb_tread", seat=True, under=None, off=.45, colour=None, skip=(), step="gb_aisle", bare=()):
    """A raked deck: row k's floor at h0 + k riser, its front edge at depth front(s) - k tread. doors: (s, first row cut, last row cut, half width m);
    aisles: (s, first row, last row, width m); skip: (s0, s1, first, last) stretches without rows; bare: rows with no seats. under: paint of the stepped underside."""
    M = lambda k: (lambda s: front(s) - k * tread); H = lambda k: h0 + k * riser; mid = (s0 + s1) / 2
    hw = lambda s, k: 1 / wide(s, float(front(np.array([s]))[0] - k * tread)); near = lambda s: s if s0 - .5 <= s <= s1 + .5 else (s + N if s + N <= s1 + .5 else s - N)
    dr = [(near(d), a, b, w) for d, a, b, w in doors]; ai = [(near(d), a, b, w) for d, a, b, w in aisles]; sk = [(near((a + b) / 2) - (b - a) / 2, near((a + b) / 2) + (b - a) / 2, k0, k1) for a, b, k0, k1 in skip]
    cut = lambda k: [(d - w * hw(d, k), d + w * hw(d, k)) for d, a, b, w in dr if a <= k <= b] + [(a, b) for a, b, k0, k1 in sk if k0 <= k <= k1]
    for k in range(n):
        steps = [(d - w / 2 * hw(d, k), d + w / 2 * hw(d, k)) for d, a, b, w in ai if a <= k <= b]; e0 = lambda s: (M(k)(s), np.full(len(s), H(k))); e1 = lambda s: (M(k + 1)(s), np.full(len(s), H(k))); r0 = lambda s: (M(k)(s), np.full(len(s), H(k - 1)))
        for a, b in minus((s0, s1), cut(k)):
            for x, y in minus((a, b), steps):
                face(paint, x, y, e0, e1, "up")
                if seat and k not in bare: seats_on(x + .05 * hw(x, k), y - .05 * hw(y, k), lambda s: M(k)(s) - off, H(k), colour(k) if colour else None)
            if k:
                for x, y in minus((a, b), cut(k - 1)): face(paint + "_r", x, y, r0, e0, "in")
            if under:
                face(under, a, b, lambda s: (M(k)(s) - .16, np.full(len(s), H(k) - .18)), lambda s: (M(k + 1)(s) - .16, np.full(len(s), H(k) - .18)), "down")
                if k: face(under, a, b, lambda s: (M(k)(s) - .16, np.full(len(s), H(k - 1) - .18)), lambda s: (M(k)(s) - .16, np.full(len(s), H(k) - .18)), "out")
        for x, y in steps:
            if x < s0 or y > s1: continue
            f = lambda d, z: (lambda s: (M(k)(s) - d, np.full(len(s), H(k) + z)))
            up = k < n - 1 and any(a <= k + 1 <= b and abs(d - (x + y) / 2) < .02 for d, a, b, w in ai); ns = max(1, int(np.ceil(riser / .26))) if up else 1
            for q in range(ns):      # the steps: each row's rise shared out
                g, z = tread * q / ns, riser * q / ns; face(step, x, y, f(g, z), f(tread, z) if q == ns - 1 else f(tread * (q + 1) / ns, z), "up"); face("gb_nose", x, y, f(g, z + .006), f(g + .07, z + .006), "up")
                if q:
                    face(step, x, y, f(g, riser * (q - 1) / ns), f(g, z), "in")
                    for w_, sg in ((x, -1), (y, 1)):
                        m_ = float(M(k)(np.array([w_]))[0]); a_, b_ = P(w_, m_ - g, H(k)), P(w_, m_ - tread * (q + 1) / ns, H(k)); u = np.array([0, z, 0]); put(step, quads(a_, b_, b_ + u, a_ + u, (P(w_ + .01 * sg, 20, 0) - P(w_, 20, 0))))


def stair(mat, s0, s1, m0, h0, m1, h1, down=True):
    """Steps running away from the field from (m0, h0) to (m1, h1), going down or up."""
    n = max(2, int(round(abs(h1 - h0) / .17))); m = np.linspace(m0, m1, n + 1); h = np.linspace(h0, h1, n + 1)
    for i in range(n): face("gb_aisle", s0, s1, (m[i], h[i + 1]), (m[i + 1], h[i + 1]), "up"); face("gb_aisle", s0, s1, (m[i], h[i]), (m[i], h[i + 1]), "out" if h1 < h0 else "in")


def number(k, s, m, h, size=.5):
    """The doorway's number in yellow on its dark box, as every doorway has."""
    c = P(s, m, h); u = inward(s); t = np.cross([0, 1., 0], u); block("gb_black", c, t * size * .95, [0, size * .55, 0], u * .06); q = c + u * .1
    for j, g in enumerate("%d" % k):
        x = (j - (len("%d" % k) - 1) / 2) * size * .72; o = q + t * x; w = t * size * .3; v = np.array([0, size * .42, 0]); g = int(g); a, b, c_, d = o - w - v, o + w - v, o + w + v, o - w + v
        put("gb_nums", np.stack([np.stack([a, b, c_]), np.stack([a, c_, d])]), None, [[(g / 10, 1), ((g + 1) / 10, 1), ((g + 1) / 10, 0)], [(g / 10, 1), ((g + 1) / 10, 0), (g / 10, 0)]])


def doorway(d, front, h0, riser, tread, k0, k1, w, lintel, foot, num=None, wall="gb_conc", level=None, paint=None, up=.95, guard=False):
    """A real way in: a landing level with row k0, the rows over it cut away to a concrete head; stairs down behind to the concourse, or (level) straight on through to it at that depth."""
    f = float(front(np.array([d]))[0]); m = lambda k: f - k * tread; h = lambda k: h0 + k * riser; e = w / wide(d, m(k0)); L, Q = d - e, d + e; H = h(k0); mh = m(k1 + 1); land = m(k0 + 1) - 1.0
    if level: me, foot = level, H; face("gb_aisle", L, Q, (m(k0 + 1), H), (me, H), "up"); face("gb_dark", L, Q, (me, H), (me, H + lintel), "in"); face("gb_dark", L, Q, (mh, H + lintel), (me, H + lintel), "down")
    elif H - foot < .12: land = me = 13.5; face("gb_aisle", L, Q, (m(k0 + 1), H), (me, H), "up")
    else: face("gb_aisle", L, Q, (m(k0 + 1), H), (land, H), "up"); n = max(2, int(round((H - foot) / .17))); me = land - n * .29; stair("gb_aisle", L, Q, land, H, me, foot)
    for q in (L, Q):      # its walls: a little over the rows, a rail on top; then on beside the way through
        wallslab(wall, q, m(k0 + 1) + .3, H - .3, h(k0) + .35, q, mh, H - .3, h(k1 + 1) + .35, .16)
        if paint: z = q + (.095 if q == L else -.095) / wide(d, mh); put(paint, quads(P(z, m(k0 + 1) + .3, H - .3), P(z, mh, H - .3), P(z, mh, h(k1 + 1) + .34), P(z, m(k0 + 1) + .3, h(k0) + .34)))
        if level: put("gb_dark", quads(P(q, mh, H), P(q, me, H), P(q, me, H + lintel), P(q, mh, H + lintel)))
        else:      # full height as far as the concourse's back wall, then a low side to the foot of the stair
            mo = max(me, 13.62); g = lambda m_: foot + (m_ - me) / max(land - me, .1) * (H - foot) if m_ < land else H; hi = h0 + (f - mo) / tread * riser - .46; put(paint or wall, quads(P(q, m(k0 + 1), H - .3), P(q, mo, g(mo) - .3), P(q, mo, hi), P(q, m(k0 + 1), H + .1)))
            if mo > me: put(paint or wall, quads(P(q, mo, foot - .1), P(q, me, foot - .1), P(q, me, foot + .95), P(q, mo, g(mo) + .95)))
        a, b = P(q, m(k0 + 1) + .3, h(k0) + .35), P(q, mh, h(k1 + 1) + .35)
        for z in (.3, .6): rod("gb_rail", a + [0, z, 0], b + [0, z, 0], .022, 4)
        for t in np.linspace(0, 1, 4): p = a * (1 - t) + b * t; rod("gb_rail", p, p + [0, .62, 0], .026, 4)
    top = h(k1 + 1) + up; block(paint if guard and paint else wall, (P(L, mh + .05, 0) + P(Q, mh + .05, 0)) / 2 + [0, (H + lintel + top) / 2, 0], (P(Q, mh, 0) - P(L, mh, 0)) / 2 * 1.06, [0, (top - H - lintel) / 2, 0], inward(d) * .12)
    if num: number(num, d, mh + .24, (H + lintel + top) / 2)
    if guard:      # the rail along the head, and one each side of the stair at the front of the landing
        guardrail(L, Q, mh + .05, top, 1.02 - up, 2); w = AISLE / 2 + .08
        for a, b in ((L, d - w / wide(d, m(k0))), (d + w / wide(d, m(k0)), Q)): guardrail(a, b, m(k0) - .08, H, 1.08, 5)


def guardrail(s0, s1, m, h, up=1.05, bars=4, post=.95):
    """A straight rail with a post at each end."""
    railing("gb_rail", s0, s1, (m, h), up, bars, post); rod("gb_rail", P(s1, m, h), P(s1, m, h + up), .029, 4)


def cutwall(mat, s0, s1, p0, p1, hint, holes):
    for a, b in minus((s0, s1), holes): face(mat, a, b, p0, p1, hint)


# ------------------------------------------------------------------------------------------------------------ the stand
def upper():
    f = lambda s: np.full(np.shape(s), UPM, float); W = 1.2; ds = [d for d in DOORS if not (SCR_W[0] - .6 < d < SCR_W[1] + .3) and not SCR_E[0] < d < SCR_E[1]]
    KK = lambda d: (3, 8) if d in OUTER else (7, 10)      # landing row, last row cut: the pairs beside a platform or the big box open straight onto the walkway, the others have a stair down to it
    e = lambda d, k=5: (W + .16) / wide(d, UPM - k * UPT); M = lambda k: UPM - k * UPT; Z = lambda k: UP0 + k * UPR; ai = []; dr = [(d, KK(d)[0] + 1, KK(d)[1], W) for d in ds]
    box = [(21.15, 22.85, 3, 8), (43.85, 45.15, 7, 10)]; plat = [(18.0, 19.85, 3, 5), (39.15, 40.85, 3, 6), (7.15, 8.85, 3, 5)]; sk = [(a + e(a), b - e(b), k0, k1) for a, b, k0, k1 in box + plat]
    shut = {d: None for a, b, *_ in box for d in (a, b)}; shut.update({d: k1 + 1 for a, b, k0, k1 in plat for d in (a, b)})
    for d in ds:      # a stair up to each doorway, a clear landing in front of it, a stair on from one side to the top and from the other to the row over the doorway
        o = (W + .16 + AISLE / 2 + .08) / wide(d, 16.); k0, k1 = KK(d); ai += [(d, 0, k0 - 1, AISLE + .1), (d, k0, k0, 2 * (W + .24)), (d + side(d) * o, k0, UPN - 1, AISLE)]; k = shut.get(d, k0)
        if k is not None: ai.append((d - side(d) * o, k, k1 + 1, AISLE))
    ai.append((22., 0, 2, AISLE))      # the stair up the middle to the glazed box between doorways 61 and 62
    for s0, s1 in ((SCR_W[1] - N, SCR_E[0]), (SCR_E[1], SCR_W[0])): deck(s0, s1, f, UP0, UPR, UPT, UPN, dr, ai, under="gb_soffit", off=.44, skip=sk)
    # under and behind the east screen: four rows of seats, then bare steps; behind both screens the ribbed cladding comes on down
    a, b = SCR_E; deck(a, b, f, UP0, UPR, UPT, 4, under="gb_soffit", off=.44); face("gb_tread_r", a, b, (M(4), Z(3)), (M(4), Z(4)), "in"); deck(a, b, lambda s: f(s) - 4 * UPT, Z(4), UPR, UPT, 9, seat=False, under="gb_soffit")
    face("gb_tread", a, b, (M(13), Z(12)), (7.4, Z(12)), "up"); face("gb_soffit", a, b, (M(13), Z(12) - .18), (7.4, Z(12) - .18), "down")
    num = {d: k for k, d in NUM.items()}
    for d in ds: k0, k1 = KK(d); doorway(d, f, UP0, UPR, UPT, k0, k1, W, 2.55 if k0 == 3 else 1.84, DECK + .012 if k0 > 3 else Z(3), num[d], paint=TINT(d) if TINT(d) != "gb_yellow" else None, up=.5, guard=True)      # the heads were painted by 2024: maroon round the north, blue-green round the east; no photo shows the west's painted
    for a, b, k0, k1 in sk[:2]:      # the glassed boxes: a floor level with the landings, a leaning bar along its front, white-framed glass hung at the back under the rows above, a dark room behind
        fl, tp, bk, mg = Z(k0), Z(k1 + 1), M(k1 + 1) - .7, M(k1 + 1) + .16; face("gb_aisle", a, b, (M(k0), fl), (bk, fl), "up"); face("gb_conc", a, b, (M(k0), Z(k0 - 1)), (M(k0), fl), "in"); face("gb_dark", a, b, (bk, fl), (bk, tp - .2), "in"); face("gb_dark", a, b, (M(k1 + 1) + .02, tp - .2), (bk, tp - .2), "down")
        face("gb_conc", a, b, (M(k1 + 1) + .02, tp - .25), (M(k1 + 1) + .02, tp + .5), "in"); face("gb_conc", a, b, (M(k1 + 1) + .02, tp + .5), (M(k1 + 1) - .12, tp + .5), "up"); face("gb_conc", a, b, (M(k1 + 1) - .12, tp), (M(k1 + 1) - .12, tp + .5), "out"); guardrail(a, b, M(k1 + 1) - .05, tp + .5, .52, 2)
        z0, z1 = min(fl + 2.04, tp - .1), tp + .36; face("gb_glassrail", a, b, (mg, z0), (mg, z1), "in"); face("gb_glassrail", a, b, (mg - .03, z0), (mg - .03, z1), "out")
        for z in (z0, z1): line("gb_white", a, b, (mg, z), .05, 4)
        q = np.linspace(a, b, 12); rod("gb_white", P(q, mg, fl), P(q, mg, z1), .035, 4); gap = [(22. - .62 / wide(22., 19.), 22. + .62 / wide(22., 19.))]
        for x, y in minus((a, b), gap): railing("gb_black", x, y, (M(k0) - .06, fl), 1.12, 3); rod("gb_black", P(y, M(k0) - .06, fl), P(y, M(k0) - .06, fl + 1.12), .029, 4); face("gb_glassrail", x, y, (M(k0) - .07, fl + .1), (M(k0) - .07, fl + 1.05), "in"); face("gb_glassrail", x, y, (M(k0) - .09, fl + .1), (M(k0) - .09, fl + 1.05), "out")
    for a, b, k0, k1 in sk[2:]:      # the platforms between doorways 63 and 64, and 49 and 50: level with the walkway, a wall behind up to the rows above with a rail on it
        fl, tp = Z(k0), Z(k1 + 1); face("gb_aisle", a, b, (M(k0), fl), (M(k1 + 1), fl), "up"); face("gb_conc", a, b, (M(k0), Z(k0 - 1)), (M(k0), fl), "in"); face("gb_conc", a, b, (M(k1 + 1), fl), (M(k1 + 1), tp), "in"); guardrail(a, b, M(k1 + 1) - .06, tp, 1.08, 5)
        for q in (a, b): wallslab("gb_conc", q, M(k0 + 1), Z(k0) - .5, Z(k0) + .6, q, M(k1 + 1), Z(k0) - .5, tp + .1, .14)      # (open at its front end: the way across from the landing)
        if k1 == 6:      # 49 to 50: glass along its front on a low wall, a pale rail on top
            block_ = lambda z0, z1, m0, mt: (face(mt, a, b, (m0, z0), (m0, z1), "in"), face(mt, a, b, (m0 - .1, z0), (m0 - .1, z1), "out"), face(mt, a, b, (m0, z1), (m0 - .1, z1), "up")); block_(fl, fl + .53, M(k0), "gb_conc"); block_(fl + .53, fl + 1.86, M(k0) - .03, "gb_glassrail"); line("gb_white", a, b, (M(k0) - .08, fl + 1.9), .06, 4)
        else:      # 63 to 64: a rail for a few metres beside each doorway
            w = 1.5 / wide(a, M(k0)); guardrail(a, a + w, M(k0) - .08, fl, 1.08, 5); guardrail(b - w, b, M(k0) - .08, fl, 1.08, 5)
    # the front: board, lip, rail; the soffit behind it
    for s0, s1 in ((SCR_W[1] - N, SCR_W[0]),):
        face("gb_board", s0, s1, (UPM + .28, B1[0]), (UPM + .28, B1[1]), "in"); face("gb_pale", s0, s1, (UPM + .30, B1[1]), (UPM + .30, B1[1] + .16), "in"); face("gb_pale", s0, s1, (UPM + .30, B1[1] + .16), (UPM - .02, B1[1] + .16), "up")
        face("gb_pale", s0, s1, (UPM + .30, B1[0] - .1), (UPM + .30, B1[0]), "in"); face("gb_dark", s0, s1, (UPM + .30, B1[0] - .1), (17., B1[0] - .1), "down"); railing("gb_rail", s0, s1, (UPM + .1, B1[1] + .16), .52, 3); face("gb_conc", s0, s1, (UPM - .02, UP0), (UPM - .02, B1[1] + .16), "out")
    z = lambda m, u=-.55: UP0 + (UPM - m) / UPT * UPR + u
    for s0, s1 in ((SCR_W[1] - N, SCR_E[0]), (SCR_E[1], SCR_W[0])):      # the ends beside the screens: a sloping concrete wall and its rail
        for q in (s0, s1):
            wallslab("gb_conc", q, UPM + .28, B1[0] - .1, UP0 + .5, q, 5.62, z(5.62, -.6), z(5.62, .25), .25); a, b = P(q, UPM, UP0 + .5), P(q, 5.62, z(5.62, .25))
            for h in (.35, .65, .95): rod("gb_rail", a + [0, h, 0], b + [0, h, 0], .022, 4)
    # the black rakers, one a bay (doorway 64 stands right under one: that one stops short of the way through), and the slender posts that hold them off the walkway
    i = np.arange(N, dtype=float); m = np.where(i == 18, 13.3, 14.2); lo, hi = P(i, m, z(m, -1.45)), P(i, 5.6, z(5.6, -1.45)); t = np.cross(np.stack([-U[:, 0], 0 * i, U[:, 1]], -1), [0, 1., 0]); v = np.array([0, .5, 0])
    for a, b in ((t * .22 + v, t * .22 - v), (-t * .22 + v, -t * .22 - v), (t * .22 - v, -t * .22 - v)): put("gb_black", quads(lo + a, hi + a, hi + b, lo + b, a + b))
    put("gb_black", quads(hi + t * .22 + v, hi - t * .22 + v, hi - t * .22 - v, hi + t * .22 - v, -inward(i)))
    for q in (-.05, .05): rod("gb_black", P(i + q * 1.6, 9.3, DECK), P(i + q * .5, 6.9, z(6.9, -1.8)), .11, 6)
    # behind the top row: slats between posts, seen as ribbed cream cladding from the field and as the white band from the street
    def ribs(a, b, z0, z1, n):
        h = np.linspace(z0, z1, n + 1); g = (h[1] - h[0]) * .7; mm = lambda z: 5.83 + (19.4 - z) * .4254
        for z in h[:-1]:
            face("gb_slat", a, b, (mm(z) + .06, z), (mm(z + g) + .06, z + g), "in"); face("gb_slat", a, b, (mm(z + g) + .06, z + g), (mm(z + g) - .1, z + g), "up"); face("gb_slat", a, b, (mm(z) + .06, z), (mm(z) - .1, z), "down"); face("gb_grey", a, b, (mm(z + g) - .1, z + g), (mm(z + g / .7) - .1, z + g / .7), "in")
        y = np.linspace(z0 - .02, z1, int(round((z1 - z0) / .4)) + 1)      # from the street: lapped boards, each one's foot standing out over the next
        for z, u in zip(y[:-1], y[1:]): face("gb_louvre", a, b, (mm(z) - .3, z), (mm(u) - .16, u), "out"); face("gb_grey", a, b, (mm(z) - .3, z), (mm(z) - .16, z), "down")
    ribs(0, N, 19.4, 22.55, 6)
    for a, b in (SCR_W, SCR_E): ribs(a, b, UP0 + 12 * UPR, 19.4, 7)
    c = np.concatenate([i + .02, i + 1 / 3, i + 2 / 3]); rod("gb_white", P(c, 5.63, 18.95), P(c, 4.03, 22.72), .11, 4); rod("gb_white", P(c, 5.63, 19.05), P(c, 6.5, 19.3), .07, 4); line("gb_white", 0, N, (4.3, 22.65), .09, 6)


def box_level(s0, s1, d_back, floor, parapet, gates=(), cut=()):
    """The rooms under the top deck: a concrete front with an opening at the head of each stair, a terrace, dark glass between posts, the dark ceiling."""
    b = lambda h, x=0.: (lambda s: (mf(s) - d_back - x, np.full(len(s), h, float))); g = [(q - .62 / wide(q, 20.), q + .62 / wide(q, 20.)) for q in gates] + list(cut)
    for x, y in minus((s0, s1), g):
        face("gb_conc", x, y, b(floor - .5), b(parapet), "in"); face("gb_conc", x, y, b(parapet), b(parapet, .2), "up"); face("gb_conc", x, y, b(parapet, .2), b(floor + .05, .2), "out")
        for q in (x, y): m = float(mf(q)) - d_back; put("gb_conc", quads(P(q, m, floor), P(q, m - .2, floor), P(q, m - .2, parapet), P(q, m, parapet)))
    for q in gates: e = .62 / wide(q, 20.); face("gb_aisle", q - e, q + e, b(floor + .02), b(floor + .05, .2), "up"); face("gb_conc", q - e, q + e, b(floor - .5), b(floor + .02), "in")
    for x, y in minus((s0, s1), cut): face("gb_floor", x, y, b(floor + .05, .2), (17., floor + .05), "up")
    face("gb_glass", s0, s1, (17., floor + .05), (17., B1[0] - .1), "in")
    c = np.arange(np.ceil(s0 * 4) / 4, s1, .25); rod("gb_dark", P(c, 17.05, floor), P(c, 17.05, B1[0] - .1), .07, 4); line("gb_dark", s0, s1, (17.06, floor + 2.0), .05, 4)
    i = np.arange(np.ceil(s0), s1); i = i[[not any(a - .05 < q < b_ + .05 for a, b_ in cut) for q in i]]; rod("gb_conc", P(i, 18.4, floor), P(i, 18.4, B1[0]), .24, 8)


def tables(s0, s1, front, h0, rise, depth, n, ai=(), back=True, foot=None, ends=(.14, .14), mids=()):
    """The box seating, as in the 2017 Pakistan photo: pairs of gold seats, in front of each row's floor a white panel that stands .42 m over it and comes down to the row below, a joint at every pair; a dark side table with
    a white plate beside the stairs. foot: how far the front row's own panel comes down (None: none, a board is there). back: the same panel behind the last row. ends: how far the seats stay off the run's own two ends. mids: where a rail splits a double box."""
    deck(s0, s1, front, h0, rise, depth, n, (), ai, seat=False, under=None, step="gb_dark"); near = lambda s: s if s0 - .5 <= s <= s1 + .5 else (s + N if s + N <= s1 + .5 else s - N)
    for k in range(n):
        h = h0 + k * rise; w = wide((s0 + s1) / 2, float(front(np.array([(s0 + s1) / 2]))[0]) - k * depth); e = lambda d, z: (lambda s: (front(s) - k * depth - d, np.full(len(s), h + z)))
        def panel(a, b, d, lo, up):
            g = .02 / w; face("gb_pale", a + g, b - g, e(d - .1, lo), e(d - .1, up), "in"); face("gb_pale", a, b, e(d - .1, up), e(d, up), "up"); face("gb_pale", a, b, e(d, 0), e(d, up), "out"); face("gb_black", a, b, e(d - .085, lo), e(d - .085, up - .01), "in")
            for q, sg in ((a, -1), (b, 1)): x = lambda d_, z: P(q, *(v[0] for v in e(d_, z)(np.array([q])))); put("gb_pale", quads(x(d - .1, lo), x(d, lo), x(d, up), x(d - .1, up), P(q + .01 * sg, 20, 0) - P(q, 20, 0)))
        ha = [(near(q[0]) - q[3] / 2 / w, near(q[0]) + q[3] / 2 / w) for q in ai]
        hm = [(q - .03 / w, q + .03 / w) for q in mids]
        for a, b in minus((s0, s1), ha + hm):
            ea, eb = .45 if any(abs(a - y) < 1e-6 for x, y in ha) else .14 if any(abs(a - y) < 1e-6 for x, y in hm) else ends[0], .45 if any(abs(b - x) < 1e-6 for x, y in ha) else .14 if any(abs(b - x) < 1e-6 for x, y in hm) else ends[1]; a_, b_ = a + ea / w, b - eb / w; ns = int((b_ - a_) * w / .532)
            if ns < 2: continue
            u_ = (b_ - a_) / ns; gr = [2] * (ns // 2); gr[-1] += ns % 2; e_ = a_ + np.r_[0, np.cumsum(gr)] * u_      # two seats to a panel, three in the last where one is left over; the end panels run on behind the side tables
            for t, g_ in enumerate(gr):
                x, y = e_[t] if t else a, e_[t + 1] if t < len(gr) - 1 else b
                if k or foot is not None: panel(x, y, .06, -rise + .02 if k else -foot, .42)
                if k == n - 1 and back: panel(x, y, depth + .06, 0, rise + .42)
                c = (e_[t] + e_[t + 1]) / 2; SEATS.extend((c + u, float(front(np.array([c]))[0]) - k * depth - .95, h, "gold") for u in (np.arange(g_) - (g_ - 1) / 2) * min(.502 if g_ == 2 else .53, u_ * w) / w)
            for q, o in ((a, 1), (b, -1)):
                if (ea if o > 0 else eb) < .4: continue
                c = q + .25 * o / w; f = float(front(np.array([c]))[0]) - k * depth; t = (P(c + .1, f, 0) - P(c - .1, f, 0)); t /= np.linalg.norm(t); block("gb_black", P(c, f - .62, h + .38), t * .2, [0, .38, 0], inward(c) * .3); block("gb_white", P(c - .06 * o / w, f - .28, h + .52), t * .14, [0, .2, 0], inward(c) * .02)


def shelter(a, b, g, z, h=2.55, back=True):
    """The glass-roofed shelter on posts over the north side's lower rows. g(k, h): row k's front edge."""
    face("gb_aisle", a, b, g(5, z), g(11, z), "up"); face("gb_conc", a, b, g(5, z - .6), g(5, z), "in"); face("gb_conc", a, b, g(11, z), g(11, z + h + .5), "in"); face("gb_glassroof", a, b, g(4.8, z + h), g(11, z + h + .5), "up"); face("gb_glassroof", a, b, g(4.8, z + h - .03), g(11, z + h + .47), "down")
    railing("gb_rail", a, b, g(5.1, z), 1.0, 3)
    for q in np.linspace(a + .02, b - .02, 5):
        m = lambda k: float(g(k, 0)(np.array([q]))[0][0]); rod("gb_white", P(q, m(5.1), z), P(q, m(5.1), z + h + .03), .05, 6); rod("gb_white", P(q, m(4.8), z + h - .03), P(q, m(11), z + h + .45), .05, 4)
    line("gb_white", a, b, g(4.8, z + h), .06, 4)


def north():
    s0, s1 = GAP_E[1], GAP_W[0]; f = lambda s: mf(s) - WALK; ds = [d for d in DOORS if 35.6 < d < 57.8]; K0, K1 = 6, 11; W = 1.2; e = lambda d, k=8: (W + .16) / wide(d, float(mf(d)) - WALK - k * TR); ai = []; H = lambda k: LN0 + k * LNR
    g = lambda k, h: (lambda s: (f(s) - k * TR, np.full(len(s), h, float)))
    sh = (40.85 + e(40.85), 42.15 - e(42.15)); race = (46.85 + e(46.85), 48.15 - e(48.15)); box = [(49.85 + e(49.85), 51.15 - e(51.15), 8, 3), (51.15 + e(51.15), 52.85 - e(52.85), 8, 3), (52.85 + e(52.85), 54.15 - e(54.15), 8, 3)]; mid = (51.15 + e(51.15) + .27, 52.85 - e(52.85) - .27)
    for d in ds: o = side(d, False) * (W + .16 + AISLE / 2 + .08) / wide(d, 24.); ai += [(d, 0, K0, AISLE + .1), (d + o, K0, LNN - 1, AISLE)]
    top = [d for d, a, b, w in ai if b == LNN - 1]
    deck(s0, s1, f, LN0, LNR, TR, LNN, [(d, K0 + 1, K1, W) for d in ds], ai, skip=[(sh[0], sh[1], 5, 10), (race[0], race[1], 0, 10), (box[0][0], box[0][1], 8, 15), (mid[0], mid[1], 4, 15), (box[2][0], box[2][1], 8, 15)])
    for d in ds: doorway(d, f, LN0, LNR, TR, K0, K1, W, 2.3, 0, {e_: k - 39 for k, e_ in NUM.items()}[d] % 39 or 39, level=17.6)      # 1 to 39 downstairs in the same order as 40 to 78 upstairs (1, 2, 38 and 39 read off the Pakistan photo)
    bs = (53.3, 52.33, 51.65, 50.26)      # the stairs in the box seating, off the aerial photo
    box_level(s0, s1, WALK + LNN * TR, H(LNN - 1), H(LNN - 1) + 1.05, top + list(bs))
    shelter(sh[0], sh[1], g, H(5))
    for q in sh: m = lambda k: float(f(np.array([q]))[0]) - k * TR; wallslab("gb_conc", q, m(5), H(4), H(5) + .1, q, m(11), H(4), H(11) + .1, .16)
    # the box seating at the back of the middle of the north side
    for a, b, k in ((box[0][0], box[0][1], 8), (mid[0], mid[1], 4), (box[2][0], box[2][1], 8)):
        n = 3 if k == 8 else 5; dp = (16 - k) * TR / n; tables(a, b, (lambda s, k=k: f(s) - k * TR), H(k), (H(15) + .02 - H(k)) / (n - 1) if n > 1 else 0, dp, n, [(q, 0, n - 1, 1.1) for q in bs if a < q < b], back=False, foot=LNR)
        for q in (a, b): m = float(f(np.array([q]))[0]); wallslab("gb_white", q, m - k * TR, H(k) - .3, H(k) + .85, q, m - 16 * TR, H(k) - .3, H(16) + .5, .12)
        for x, y in minus((a, b), [(q - .62 / wide(q, 20.), q + .62 / wide(q, 20.)) for q in bs]): face("gb_white", x, y, g(15.9, H(15)), g(15.9, H(15) + 1.1), "in")
    # the players' race: a dark ramp from the fence up to a covered bay, a dark tunnel mouth at the foot of the stair each side
    a, b = race; face("gb_dark", a, b, g(0, .06), g(5, H(3)), "up"); face("gb_conc", a, b, g(11, H(3)), g(11, H(11)), "in"); face("gb_dark", a, b, g(5, H(3)), g(11, H(3)), "up"); face("gb_pale", a, b, g(5, H(3) + 2.7), g(12, H(3) + 3.1), "up"); face("gb_dark", a, b, g(5, H(3) + 2.6), g(12, H(3) + 3.0), "down"); face("gb_pale", a, b, g(5, H(3) + 2.6), g(5, H(3) + 2.72), "in")
    for q in np.linspace(a + .02, b - .02, 4): m = float(f(np.array([q]))[0]); rod("gb_white", P(q, m - 5.1 * TR, H(3)), P(q, m - 5.1 * TR, H(3) + 2.65), .06, 6)
    for q in (a, b): m = float(f(np.array([q]))[0]); wallslab("gb_conc", q, m, 0, H(0) + .45, q, m - 11 * TR, 0, H(11) + .45, .16)
    for d in (46.85, 48.15):
        m = float(f(np.array([d]))[0]); w = (AISLE / 2 + .25) / wide(d, m)
        for q in (d - w, d + w): wallslab("gb_black", q, m, 0, H(0) + 2.3, q, m - 2.4, 0, H(0) + 2.3 + 3 * LNR, .1)
        put("gb_black", quads(P(d - w, m, H(0) + 2.3), P(d + w, m, H(0) + 2.3), P(d + w, m - 2.4, H(3) + 2.3), P(d - w, m - 2.4, H(3) + 2.3), [0, 1., 0])); put("gb_black", quads(P(d - w, m, H(0) + 2.25), P(d + w, m, H(0) + 2.25), P(d + w, m - 2.4, H(3) + 2.25), P(d - w, m - 2.4, H(3) + 2.25), [0, -1., 0]))
    return s0, s1


def vom(d, num, f0):
    """A way up into the middle deck, as on the east side in the 2017 and 2024 photos: a stair comes up between two walls to a landing at the fourth row, under a concrete head level with the wall behind the deck; from the
    landing steps go down to the front row and up each side to the back."""
    k = 3; f = float(f0(np.array([d]))[0]); W = .65; T = .25; H = MD0 + k * MDR; m = lambda j: f - j * TR; e = W / wide(d, m(5)); L, Q = d - e, d + e; land, mh, foot = m(k) - .9, f - MDW, SOF + .1; n = 7; me = land - n * .29; top = TERR_H + .58
    face("gb_aisle", L, Q, (m(k + 1), H), (land, H), "up"); stair("gb_aisle", L, Q, land, H, me, foot); face("gb_aisle", L, Q, (me, foot), (17., foot), "up"); face("gb_dark", L, Q, (17., foot), (17., 6.9), "in"); face("gb_dark", L, Q, (mh, 6.42), (17., 6.42), "down")
    for q, sg in ((L, -1), (Q, 1)):
        c = q + sg * T / 2 / wide(d, m(5)); wallslab("gb_conc", c, m(k) - .02, H - .3, H + 1.15, c, m(6), H - .3, MD0 + 6 * MDR + 1.15, T); wallslab("gb_conc", c, m(6), H - .3, MD0 + 6 * MDR + 1.15, c, mh, H - .3, top - .02, T)
        put("gb_conc", quads(P(q, land, foot), P(q, mh, foot), P(q, mh, H - .25), P(q, land, H - .25), P(q - sg * .01, 20, 0) - P(q, 20, 0))); put("gb_dark", quads(P(q, mh, foot), P(q, 17., foot), P(q, 17., 6.42), P(q, mh, 6.42), P(q - sg * .01, 20, 0) - P(q, 20, 0)))
    number(num, d, mh + .16, 7.3, .46)


def south():
    s0, s1 = GAP_W[1] - N, GAP_E[0]; f = lambda s: mf(s) - WALK; back = WALK + LSN * TR; zb = B2[0] - .03; g = lambda d, h: (lambda s: (mf(s) - d, np.full(len(s), h, float))); front = lambda s: mf(s) - WALK - 7.6; e = lambda x, h: (lambda s: (front(s) + x, np.full(len(s), h, float)))
    wd = .95; br = (21.023, 21.412); lo = LS0 + (LSN - 1) * LSR; low = -.7      # low: the floor of the lower deck's ways out, under the stand
    deck(s0, RS, f, LS0, LSR, TR, LSN, [(d, 0, 6, wd) for d in TUN], [(d, 0, LSN - 1, AISLE) for d in LA]); c = [(d - wd / wide(d, 27.), d + wd / wide(d, 27.)) for d in TUN]
    for d, (a, b) in zip(TUN, c):      # each goes down from the track between two walls and in under a concrete head; the last two rows and the walkway run on over it
        m = float(f(np.array([d]))[0]); mh = m - 5.3; face("gb_aisle", a, b, (m, LS0), (mh, low), "up"); face("gb_aisle", a, b, (mh, low), (m - 13., low), "up"); face("gb_dark", a, b, (m - 13., low), (m - 13., 1.51), "in"); face("gb_dark", a, b, (mh, 1.51), (m - 13., 1.51), "down"); face("gb_conc", a, b, (m - 5.6, 1.51), (m - 5.6, LS0 + 7 * LSR), "out")
        for q, sg in ((a, -1), (b, 1)): wallslab("gb_conc", q, m - .1, low - .1, LS0 + .5, q, mh - .1, low - .1, 2.57, .16); put("gb_dark", quads(P(q, mh, low), P(q, m - 13., low), P(q, m - 13., 1.51), P(q, mh, 1.51), P(q - sg * .01, 20, 0) - P(q, 20, 0)))
        block("gb_conc", (P(a, mh, 0) + P(b, mh, 0)) / 2 + [0, 2.04, 0], (P(b, mh, 0) - P(a, mh, 0)) / 2 * 1.05, [0, .53, 0], inward(d) * .12); guardrail(a, b, mh, 2.57, .3, 2)
    for a, b in minus((s0, TERR[0]), [br]): face("gb_wall", a, b, g(back + 2.4, 1.51), g(back + 2.4, SOF), "in")      # the walkway behind the lower deck and the wall behind that
    for a, b in minus((s0, TERR[0]), [br] + c): face("gb_wall", a, b, g(back + 2.4, LS0), g(back + 2.4, 1.51), "in")
    face("gb_floor", s0, TERR[0], g(back, lo), g(back + 2.4, lo), "up")
    for a, b in minus((s0, s1), [br]): face("gb_dark", a, b, g(WALK + 7.6, SOF), (17., SOF), "down"); face("gb_dark", a, b, e(0, zb), e(0, SOF), "out")
    # the middle deck: rows of seats and white table boxes by turns
    west = [(x, 0, 2, 1.3) for x in (59.4 - N, 60.2 - N, 61.03 - N, 61.77 - N, .54)]; tables(s0, .95, front, TB0, TBR, TBD, 3, west, mids=[(u[0] + v[0]) / 2 for u, v in zip(west[:-1], west[1:])]); fw = MD0 + MDN * MDR
    def halves(q, n): m = float(front(np.array([q]))[0]); wallslab("gb_black", q, m - .3, TB0, TB0 + .62, q, m - n * TBD, TB0 + (n - 1) * TBR, TB0 + n * TBR + .5, .05)      # the dark rail down the middle of a double box
    for u, v in zip(west[:-1], west[1:]): halves((u[0] + v[0]) / 2, 3)
    run = (10.65, 9.79, 9.33, 8.42, 7.52, 6.63); second = (19.57, 18.72, 18.26, 17.35, 16.45, 15.56)
    for a, b, st in ((E1, T1, run), (E2, T2, second)):
        z = st[1] + .5 / wide(st[1], 21.) if b == T1 else b      # the two boxes next to the seats are two rows deep, a walkway behind them (2008 and 2010)
        md = [(u + v) / 2 for u, v in zip(st[:-1], st[1:]) if u - v > .6]
        if z < b:
            tables(z, b, front, TB0, TBR, TBD, 2, [(st[0], 0, 1, 1.0)], ends=(.5, .14), mids=[q for q in md if q > z]); face("gb_tread", z, b, e(-2 * TBD, ZL), e(-MDW, ZL), "up"); m = float(front(np.array([z]))[0]); wallslab("gb_conc", z, m - 2 * TBD, MD0 - .1, fw + .03, z, m - MDW, MD0 - .1, fw + .03, .1); Z2 = z
            for h in (.3, .6, .9): rod("gb_rail", P(z, m - 2 * TBD, fw + h), P(z, m - MDW, fw + h), .022, 4)
            for d in (2 * TBD, (2 * TBD + MDW) / 2, MDW - .05): rod("gb_rail", P(z, m - d, fw), P(z, m - d, fw + .9), .028, 4)
        tables(a, z, front, TB0, TBR, TBD, 3, [(x, 0, 2, 1.0) for x in (st[1:] if z < b else st)], ends=(.14, .14), mids=[q for q in md if q < z]); face("gb_tread", a, z, e(-3 * TBD, fw), e(-MDW, fw), "up"); face("gb_tread_r", a, z, e(-3 * TBD, TB0 + 2 * TBR), e(-3 * TBD, fw), "in")
        q = a; m = float(front(np.array([q]))[0]); wallslab("gb_conc", q, m, MD0 - .1, TB0 + .2, q, m - 3 * TBD, MD0 - .1, TB0 + 2 * TBR + .7, .12)
        for q in md: halves(q, 2 if q > z else 3)
    # stairs through the seats; ways through the wall behind them: (from, to, which end its steps are at: 0 all of it)
    A1, A2, A3, A4 = (1.325, 2.44, 3.435, 4.8, 6.09), (12.1, 13.1, 14.1, 15.015), (20.075,), (21.465, 22.697, 23.945); H5 = MD0 + 5 * MDR
    for a, b, n, at in ((.95, E1, 6, A1), (T1, E2, 5, A2), (T2, br[0], 6, A3), (br[1], 23.995, 6, A4)):
        deck(a, b, front, MD0, MDR, TR, n + 1, (), [(d, 0, n, 1.0) for d in at], bare=(n,))
        if n == 5: face("gb_tread", a, b, e(-6 * TR, H5), e(-MDW, H5), "up")
    vs = sorted(VOM); lw = lambda d, x: x / wide(d, 22.)
    deck(23.995, s1, front, MD0, MDR, TR, 7, [(d, 4, 6, .9) for d in vs], [(d + lw(d, .15) * VOM[d][1], 0, 2, AISLE) for d in vs] + [(d, 3, 3, 1.88) for d in vs] + [(d + x * lw(d, 1.44), 3, 6, 1.0) for d in vs for x in (-1, 1)], bare=(6,))
    for d in vs: vom(d, VOM[d][0], front)
    ways = [(1.395, 1.605, -1, fw), (2.158, 2.396, 1, fw), (3.178, 3.393, 1, fw), (4.52, 4.76, 1, fw), (6.075, 6.18, 0, fw), (7.934, 8.05, 0, fw), (8.936, 9.06, 0, fw), (9.906, 10.045, 0, ZL), (10.885, 11.0, 0, ZL), (12.03, 12.17, 0, H5), (14.03, 14.17, 0, H5), (14.94, 15.06, 0, H5), (16.93, 17.05, 0, fw), (17.93, 18.05, 0, fw), (19.06, 19.19, 0, fw), (20.385, 20.64, -1, fw), (22.365, 22.62, -1, fw)]
    dB = WALK + 7.6 + MDW; b_ = lambda h, x=0.: (lambda s: (mf(s) - dB - x, np.full(len(s), h, float))); pt = TERR_H + .58; w1 = lambda q: 1.05 / wide(q, 20.); stp = [(a, b, h) if k == 0 else (b - w1(b), b, h) if k > 0 else (a, a + w1(a), h) for a, b, k, h in ways]; doors = [(d - lw(d, .65), d + lw(d, .65)) for d in vs]
    hole = lambda s: H5 if T1 < s < E2 else ZL if Z2 < s < T1 else fw; fo = lambda x: -.6 if abs(x - 10.045) < 1e-6 else 0.      # fo: the wall behind the two-row boxes stands forward between its two ways through
    for x, y in minus((.95, s1), [(a, b) for a, b, *_ in ways] + [br] + doors): face("gb_conc", x, y, b_(min(hole(x), hole(y), hole((x + y) / 2)) - .4, fo(x)), b_(pt, fo(x)), "in")
    for x, y in [br] + doors: face("gb_conc", x, y, b_(TERR_H - .1 if (x, y) == br else 6.42), b_(pt), "in")
    for x, y in minus((.95, s1), [(a, b) for a, b, *_ in ways]):
        face("gb_conc", x, y, b_(pt, fo(x)), b_(pt, .2), "up"); face("gb_conc", x, y, b_(TERR_H, .2), b_(pt, .2), "out"); face("gb_floor", x, y, b_(TERR_H, .2), (17., TERR_H), "up")
        for q, sg in ((x, -1), (y, 1)): put("gb_conc", quads(P(q, float(mf(q)) - dB - fo(x), hole(q)), P(q, float(mf(q)) - dB - .2, hole(q)), P(q, float(mf(q)) - dB - .2, pt), P(q, float(mf(q)) - dB - fo(x), pt), P(q + sg * .01, 20, 0) - P(q, 20, 0)))
    for (a, b, k, h), (x, y, _) in zip(ways, stp):      # steps up from behind the seats to the rooms' own floor, a rail over the rest
        n = int(round((TERR_H - h) / .17)); mm = float(mf((x + y) / 2)) - dB; me = max(mm - n * .28, 17.1); stair("gb_aisle", x, y, mm, h, me, TERR_H, down=False); face("gb_floor", x, y, (me, TERR_H), (17., TERR_H), "up")
        for u, v in minus((a, b), [(x, y)]):
            if v - u > .01: face("gb_conc", u, v, b_(h - .4), b_(TERR_H), "in"); face("gb_floor", u, v, b_(TERR_H), (17., TERR_H), "up"); guardrail(u, v, mm - .06, TERR_H, 1.05, 4)
        for q, sg in ((x, 1), (y, -1)): put("gb_conc", quads(P(q, mm, h), P(q, me, h), P(q, me, TERR_H), P(q, mm, TERR_H), P(q + sg * .01, 20, 0) - P(q, 20, 0)))
    face("gb_glass", .95, s1, (17., TERR_H), (17., B1[0] - .1), "in"); q = np.arange(1., s1, .25); rod("gb_dark", P(q, 17.05, TERR_H), P(q, 17.05, B1[0] - .1), .07, 4); line("gb_dark", .95, s1, (17.06, TERR_H + 1.7), .05, 4); q = np.arange(1., s1); q = q[[not any(a - .05 < x < b + .05 for a, b, *_ in ways) for x in q]]; rod("gb_conc", P(q, 18.4, TERR_H), P(q, 18.4, B1[0]), .24, 8)
    box_level(s0, .95, WALK + 7.6 + 4.0, TB0 + 1.51, 7.8, [west[0][0]])
    for q in [x[0] for x in west[1:]]: u = .46 / wide(q, 22.); face("gb_grey", q - u, q + u, e(-3.97, TB0 + 1.53), e(-3.97, TB0 + 2.5), "in")      # a shut gate in the wall at the head of the other stairs
    for q in (T1, T2, .95): m = float(front(np.array([q]))[0]); wallslab("gb_conc", q, m, MD0 - .1, 5.05, q, m - 4.2, MD0 - .1, 7.35, .14); wallslab("gb_conc", q, m - 4.2, MD0 - .1, 7.35, q, m - MDW, MD0 - .1, 7.35 if q > 1 else pt, .14)      # a sloping wall where seats meet tables
    q = 23.995; m = float(front(np.array([q]))[0]); wallslab("gb_conc", q, m, MD0 - .1, MD0 + .72, q, m - 4.8, MD0 - .1, fw + .72, .2); wallslab("gb_conc", q, m - 4.8, MD0 - .1, fw + .72, q, m - MDW, MD0 - .1, pt, .2)
    for a, b, p in ((s0, br[0], "gb_board"), (br[1], TERR[0], "gb_board"), (TERR[0], s1, "gb_yellow")):
        face(p, a, b, e(.28, B2[0]), e(.28, B2[1]), "in"); face("gb_pale", a, b, e(.30, B2[1]), e(.30, B2[1] + .12), "in"); face("gb_pale", a, b, e(.30, B2[1] + .12), e(-.02, B2[1] + .12), "up"); face("gb_conc", a, b, e(-.02, MD0), e(-.02, B2[1] + .12), "out"); face("gb_pale", a, b, e(.30, zb), e(.30, B2[0]), "in"); face("gb_dark", a, b, e(.30, zb), e(0, zb), "down"); railing("gb_rail", a, b, e(.12, B2[1] + .12), .60, 3)
    for u, v in ((-.175, -.044), (-1.975, -1.847)):      # the white glazed door each side of the west screen's foot
        for q in np.linspace(u, v, 3): m = float(mf(q)) - WALK - 11.75; rod("gb_white", P(q, m, 7.8), P(q, m, B1[0] - .08), .05, 4)
        for h in (7.86, 8.3, 8.75, 9.15): line("gb_white", u, v, lambda s, h=h: (mf(s) - WALK - 11.75, np.full(len(s), h)), .04, 4)
    # the gap in both decks by doorway 62: from the walkway behind the lower deck straight on under the rooms, between concrete walls and under a concrete head (2017 Heat photo)
    a, b = br; m = float(mf(21.2)); face("gb_floor", a, b, (m - back - 2.4, lo), (17., lo), "up"); face("gb_dark", a, b, (17., lo), (17., TERR_H), "in"); face("gb_dark", a, b, (m - 13., TERR_H - .1), (17., TERR_H - .1), "down")
    for q in br: wallslab("gb_conc", q, m - 8.95, lo, 4.95, q, m - 13., lo, 7.35, .2); wallslab("gb_conc", q, m - 13., lo, TERR_H + .2, q, 17.1, lo, TERR_H - .06, .2)
    block("gb_conc", (P(a, m - 13., 0) + P(b, m - 13., 0)) / 2 + [0, 6.64, 0], (P(b, m - 13., 0) - P(a, m - 13., 0)) / 2, [0, .645, 0], inward(21.2) * .12)
    # the terrace at the fence: a floor, white pickets, posts under the middle deck, yellow umbrellas
    a, b = TERR; z = .8; face("gb_aisle", a, b, g(WALK, z), (17., z), "up"); face("gb_glass", a, b, (18.5, z), (18.5, SOF), "in"); face("gb_conc", a, b, g(WALK, 0), g(WALK, z), "in"); c = np.arange(a + .02, b, .022); m = mf(c) - WALK - .1
    X = P(c, m, z); w = (P(c + .005, m, z) - P(c - .005, m, z)); put("gb_white", quads(X - w / 2, X + w / 2, X + w / 2 + [0, 1., 0], X - w / 2 + [0, 1., 0], inward(c)))
    for h in (.25, .8): line("gb_white", a, b, g(WALK + .13, z + h), .03, 4)
    c = np.arange(a + .25, b, .5); rod("gb_white", P(c, front(c) + .05, z), P(c, front(c) + .05, zb), .11, 8)
    for q in np.linspace(a + .25, b - .2, 8):
        o = P(q, float(mf(q)) - WALK - 3.0, z); t = np.linspace(0, 2 * np.pi, 9); rim = o + np.stack([1.55 * np.cos(t), 0 * t + 2.15, 1.55 * np.sin(t)], -1); top = o + [0, 2.85, 0]; rod("gb_white", o, top, .03, 6)
        put("gb_yellow", np.stack([rim[:-1], np.broadcast_to(top, (8, 3)), rim[1:]], 1)); u_ = inward(q); w_ = np.cross([0, 1., 0], u_); block("gb_white", o + [0, .43, 0], w_ * .4, [0, .025, 0], u_ * .4)
        for sg in (-1, 1): c_ = o + w_ * sg * 1.05; block("gb_white", c_ + [0, .2, 0], w_ * .38, [0, .2, 0], u_ * .38); block("gb_white", c_ + w_ * sg * .33 + [0, .57, 0], w_ * .06, [0, .17, 0], u_ * .38)      # a low table and two garden chairs
    m = float(mf(a)); wallslab("gb_conc", a, m - WALK - 1.6, 0, z + .5, a, m - back, LS0, max(z, LS0 + LSN * LSR) + .8, .2); wallslab("gb_conc", a, m - back, LS0, z + 2.1, a, m - back - 2.4, LS0, SOF, .2)
    m = float(mf(RS)); wallslab("gb_conc", RS, m - WALK, 0, z + .45, RS, m - WALK - 1.6, 0, z + .45, .15); wallslab("gb_conc", RS, m - WALK - 1.6, 0, z + .45, RS, m - back, 0, lo + .45, .15)      # the ramp between the seats and the terrace, up from the terrace's floor to the walkway behind the seats
    face("gb_aisle", RS, a, g(WALK, z), g(WALK + 1.6, z), "up"); face("gb_aisle", RS, a, g(WALK + 1.6, z), g(back, lo), "up")
    return s0, s1


def field_edge(rows):
    """The security fence all the way round, open only at the two ways in where it has its gates; the track; the first row's wall and rail."""
    line("gb_rail", 0, N, lambda s: (mf(s) - .04, np.full(len(s), 1.12)), .035, 6); g = lambda d, h: (lambda s: (mf(s) - d, np.full(len(s), h, float)))
    face("gb_fence", 0, N, g(0, 0), g(0, 1.08), "in"); face("gb_fence", 0, N, g(.08, 0), g(.08, 1.08), "out"); face("gb_fence", 0, N, g(0, 1.08), g(.08, 1.08), "up"); face("gb_floor", 0, N, g(.08, .03), g(WALK, .03), "up")
    c = np.concatenate([np.arange(N) + j / 4 for j in range(4)]); rod("gb_rail", P(c, mf(c) - .16, 0), P(c, mf(c) - .16, 1.1), .04, 4)
    for a, b, h in rows:
        face("gb_conc", a, b, g(WALK, 0), g(WALK, h), "in")
        for x, y in minus((a, b), [(d - 1.03 / wide(d, 32.), d + 1.03 / wide(d, 32.)) for d in TUN if a < d < b]): railing("gb_rail", x, y, g(WALK + .05, h), .95, 3)


def ways_in():
    g = lambda d, h: (lambda s: (mf(s) - d, np.full(len(s), h, float)))
    for (a, b), hi in ((GAP_W, 2.55), (GAP_E, 6.9)):
        face("gb_floor", a, b, g(WALK, .03), (9., .03), "up"); face("gb_dark", a, b, (9., 0), (9., hi), "in"); face("gb_dark", a, b, (21.6, hi), (9., hi), "down"); face("gb_conc", a, b, (17., 0), (17., B1[0]), "in") if False else None
        for q in (a, b): put("gb_conc", quads(P(q, 26., 0), P(q, 9., 0), P(q, 9., B1[0]), P(q, 26., B1[0] if q in (GAP_W[1], GAP_E[0]) else 6.5)))
    a, b = GAP_W; z0, z1 = 2.55, B1[0]; m = 21.6; L = wide(a, m) * (b - a); X = lambda x, h: P(a + (b - a) * x / L, m, h); hc = 4.1; r = .3; q = .5; xs = L / 2 + (np.arange(5) - 2) * 1.25      # the curtain wall and its five round holes
    face("gb_conc", a, b, (m, z0), (m, hc - q), "in"); face("gb_conc", a, b, (m, hc + q), (m, z1), "in"); face("gb_conc", a, b, (m, z0), (m - .4, z0), "down"); u = inward(a + .5)
    ed = np.r_[0, np.stack([xs - q, xs + q], 1).ravel(), L]
    for x0, x1 in zip(ed[::2], ed[1::2]):
        if x1 - x0 > .01: put("gb_conc", quads(X(x0, hc - q), X(x1, hc - q), X(x1, hc + q), X(x0, hc + q), u))
    t = np.arange(17) * np.pi / 8; sq = np.stack([np.cos(t), np.sin(t)], -1); sq = sq / np.abs(sq).max(1)[:, None] * q; ci = np.stack([np.cos(t), np.sin(t)], -1) * r
    for x in xs:
        o = np.array([X(x + e[0], hc + e[1]) for e in sq]); c = np.array([X(x + e[0], hc + e[1]) for e in ci]); put("gb_conc", quads(o[:-1], o[1:], c[1:], c[:-1], u)); put("gb_conc", quads(c[:-1], c[1:], c[1:] - u * .4, c[:-1] - u * .4, [0, 0, 0])); put("gb_black", np.stack([c[:-1] - u * .4, c[1:] - u * .4, np.broadcast_to(X(x, hc) - u * .4, (16, 3))], 1))
    face("gb_conc", *GAP_E, (21., 6.9), (21., B1[0]), "in")
    # the sloping walls beside each way in, with their rails
    n = lambda q, sgn: (float(mf(q)) - WALK, float(mf(q)) - WALK - LNN * TR)
    for q, h0, h1, d1 in ((GAP_W[0], LN0, LN0 + LNN * LNR, LNN * TR), (GAP_E[1], LN0, LN0 + LNN * LNR, LNN * TR), (GAP_W[1], LS0, LS0 + LSN * LSR, 7.6), (GAP_E[0], .8, .8, 7.6)):
        m0 = float(mf(q)) - WALK; wallslab("gb_conc", q, m0, 0, h0 + .35, q, m0 - d1, 0, h1 + .35, .3); x, y = P(q, m0, h0 + .35), P(q, m0 - d1, h1 + .35)
        for z in (.35, .7): rod("gb_rail", x + [0, z, 0], y + [0, z, 0], .025, 4)
    for q in (GAP_W[1], GAP_E[0]): m0 = float(mf(q)) - WALK - 7.6; wallslab("gb_conc", q, m0 + .3, B2[0] - .1, 5.05, q, m0 - 4., B2[0] - .1, 7.65, .3)


def screens():
    for (a, b), m, z0, z1, pad, foot in ((SCR_W, 20.6, 8.95, 21.3, .35, 1.2), (SCR_E, 17.6, 12.75, 22.3, .25, 1.1)):
        p, q = P(a + .02, m, 0), P(b - .02, m, 0); p = p * 1.; w = q - p; L = np.linalg.norm(w); w /= L; u = np.cross([0, 1., 0], w); u = u if u @ inward((a + b) / 2) > 0 else -u; c = (p + q) / 2; v = np.array([0, (z1 - z0) / 2, 0])
        block("gb_black", c + [0, (z0 + z1) / 2, 0], w * L / 2, v, u * .45); f = c + u * .46; x = w * (L / 2 - pad); lo, hi = np.array([0, z0 + foot, 0]), np.array([0, z1 - pad, 0])
        if (f - x - f) @ np.cross(u, [0, 1., 0]) < 0: x = -x
        put("screen", quads(f - x + lo, f + x + lo, f + x + hi, f - x + hi, u), None, [[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]]); put("gb_board", quads(f - x + [0, z0 + .12, 0], f + x + [0, z0 + .12, 0], f + x + [0, z0 + foot - .12, 0], f - x + [0, z0 + foot - .12, 0], u))
        for g in (-.8, -.3, .3, .8): rod("gb_dark", c - u * .6 + w * L / 2 * g + [0, DECK - (2.3 if z0 < 10 else 0), 0], c - u * .6 + w * L / 2 * g + [0, 22.9, 0], .16, 6)
        for h in np.arange(z0 + 1.5, z1, 3.): rod("gb_dark", c - u * .6 - w * L * .45 + [0, h, 0], c - u * .6 + w * L * .45 + [0, h, 0], .1, 6)


# ------------------------------------------------------------------------------------------------------------- the roof
def roof():
    nv = 10; ribs = np.array([0, .19, .39, .59, .79, 1.]); k = 4; uu = np.unique(np.concatenate([np.linspace(a, b, k + 1) for a, b in zip(ribs[:-1], ribs[1:])]).round(6)); v = np.linspace(0, 1, nv + 1); gut = .024; base = lambda u: Z_EDGE + (Z_RING + .1 - Z_EDGE) * u
    def H(u):
        e = np.array([.12, 1.75, 1.75, 1.7, 1.6, .15]); j = np.clip(np.searchsorted(ribs, u, "right") - 1, 0, 4); t = (u - ribs[j]) / (ribs[j + 1] - ribs[j]); return e[j] * (1 - t) + e[j + 1] * t - 4 * t * (1 - t) * np.where((j == 0) | (j == 4), .25, .75)
    b = np.sin(np.pi * v); arch = b ** .8
    def sheet(i, uu, dz):
        s = i + gut + (1 - 2 * gut) * v[None, :]; mi = inn(s) - 1.7 * b ** .9; mo = 2.45 + 1.95 * b ** .9; m = mi + (mo - mi) * uu[:, None]; return P(np.broadcast_to(s, m.shape), m, base(uu)[:, None] + H(uu)[:, None] * arch + dz)
    for i in range(N):
        X = sheet(i, uu, 0.)
        for j in range(5):      # each panel between two arches lit smooth, a crease along the arch
            Y = X[j * k:j * k + k + 1]; du, dv = np.gradient(Y, axis=0), np.gradient(Y, axis=1); n = np.cross(du, dv); n /= np.linalg.norm(n, axis=-1, keepdims=True); n = np.where(n[..., 1:2] < 0, -n, n)
            for mat, dz, g in (("membrane_gb", 0., 1), ("membrane_lit_gb", -.05, -1)):
                Z = Y + [0, dz, 0]; f = lambda q: np.concatenate([np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], 2).reshape(-1, 3, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], 2).reshape(-1, 3, 3)]); T, M = f(Z), f(n * g)
                fl = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) * M[:, 0]).sum(1) < 0; T[fl], M[fl] = T[fl][:, ::-1], M[fl][:, ::-1]; put(mat, T, M, np.zeros((len(T), 3, 2)))
        E = sheet(i, np.array([0., 1.]), .02); rod("gb_white", E[0][:-1], E[0][1:], .06, 4); rod("gb_white", E[1][:-1], E[1][1:], .05, 4)
        for u_ in ribs[1:5]: q = sheet(i, np.array([u_]), -.16)[0]; rod("gb_steel", q[:-1], q[1:], .07, 4)
    i = np.arange(N, dtype=float); In = INNER; z = lambda m: Z_RING + .1 + (Z_EDGE - Z_RING - .1) * (m - 1.8) / (In - 1.8)
    q = lambda m, dh=0., ds=0.: P(i + ds, m, z(m) + dh); t = np.cross(-inward(i), [0, 1., 0])
    X, Y = q(np.full(N, 1.6), -.03), q(In - .3, -.03); put("gb_steel", quads(X - t * .3, X + t * .3, Y + t * .3, Y - t * .3, [0, 1., 0])); put("gb_steel", quads(X - t * .3 - [0, .03, 0], X + t * .3 - [0, .03, 0], Y + t * .3 - [0, .03, 0], Y - t * .3 - [0, .03, 0], [0, -1., 0]))
    # the rafters: a dark box beam under each valley, its lower chord bowed down to the back posts, the bars between
    for a, b, w, h in ((np.full(N, .15), In - .1, .1, .17),):
        X, Y = q(a, -.22), q(b, -.22); e = np.array([0, h, 0])
        for c, d in ((t * w + e, t * w - e), (-t * w + e, -t * w - e), (t * w - e, -t * w - e), (t * w + e, -t * w + e)): put("gb_steel", quads(X + c, Y + c, Y + d, X + d, c + d))
    ch = [(6.4, .5), (11.2, 1.55), (16.3, 2.2), (20.5, 1.35), (24., .75), (27., .4)]
    for (a, da), (b, db) in zip(ch[:-1], ch[1:]): rod("gb_steel", q(np.full(N, a), -da), q(np.full(N, b), -db), .1, 6); rod("gb_steel", q(np.full(N, (a + b) / 2), -.4), q(np.full(N, a), -da), .055, 4); rod("gb_steel", q(np.full(N, (a + b) / 2), -.4), q(np.full(N, b), -db), .055, 4)
    for m in (12.6, 19.2): rod("gb_steel", q(np.full(N, m), -.25), np.roll(q(np.full(N, m), -.25), -1, 0), .06, 4)      # the ties from rafter to rafter
    # the lighting gantry hung under the middle of the roof: a dark walkway, a zigzag up to its rail, the lamps along the rail facing the field, a small V under each rafter
    M = 16.2
    for a, b, h in ((M - .45, M + .45, "down"), (M - .45, M + .45, "up")): face("gb_dark", 0, N, (a, 21.25 if h == "down" else 21.6), (b, 21.25 if h == "down" else 21.6), h)
    face("gb_dark", 0, N, (M + .45, 21.25), (M + .45, 21.6), "in"); face("gb_dark", 0, N, (M - .45, 21.25), (M - .45, 21.6), "out"); line("gb_steel", 0, N, (M, 22.55), .05, 4)
    for j in range(4): rod("gb_steel", P(i + j / 4, M, 21.6), P(i + (j + .5) / 4, M, 22.55), .035, 3); rod("gb_steel", P(i + (j + .5) / 4, M, 22.55), P(i + (j + 1) / 4, M, 21.6), .035, 3)
    for g in (-.85, .85): rod("gb_steel", P(i, M, 20.88), P(i, M, 21.3) + t * g, .06, 4)
    for x in np.arange(8) / 8 + .0625:
        for s in i + x:
            c = P(s, M + .1, 22.92); u = inward(s); w = np.cross([0, 1., 0], u); d = u * .9 - np.array([0, .42, 0]); d /= np.linalg.norm(d); h = np.cross(w, d); block("gb_black", c, w * .27, h * .22, d * .13); e = c + d * .14; put("gantry_lamp", quads(e - w * .23 - h * .18, e + w * .23 - h * .18, e + w * .23 + h * .18, e - w * .23 + h * .18, d))
    # masts: two posts from the back of the top row, a dark head, a leg out to the ring and one in to the rafter, thin ties to the neighbours' feet
    hd = P(i, M_MAST, Z_MAST)
    for g in (-1, 1): rod("gb_white", P(i, 5.5, 20.2) + t * .36 * g, hd + t * .3 * g, .13, 8)
    for a in range(N): u = inward(a); block("gb_grey", hd[a], t[a] * .4, [0, .17, 0], u * .22)
    ring = P(i, 0., Z_RING); rod("gb_white", hd - [0, .1, 0], ring, .14, 8); rod("gb_white", hd - [0, .1, 0], q(np.full(N, 14.6), .02), .13, 8); rod("gb_white", ring, np.roll(ring, -1, 0), .18, 10)
    for a, b in ((0, 1), (0, -1)): rod("gb_white", hd, np.roll(ring, -b, 0), .025, 3)
    # outside: a long column from each node down and in to the edge of the walkway, a brace to the raker, the lighter ring part way
    foot = P(i, M_DECK, DECK - .65); rod("gb_white", ring, foot, .21, 8); rod("gb_white", ring, P(i, 6.1, 18.6), .09, 6); c = ring + (foot - ring) * .52; rod("gb_white", c, np.roll(c, -1, 0), .1, 6); block_ = [block("gb_steel", ring[a], t[a] * .3, [0, .3, 0], inward(a) * .3) for a in range(N)]
    rod("gb_white", c[::2], np.roll(ring, -1, 0)[::2], .06, 4)


TOWERS = ((82.95, 98.3), (-90.4, 77.5), (98.4, -76.7), (-72.7, -106.5))      # their feet, off the straight-down photo
def towers():
    """The four light towers: a white tapering tube to 69 m, its dark top to 73.6 m, and an open fan of eleven rows of lamps bowed toward the field,
    straight sided, wider at the top. The fan's bottom and top bows (half chord, chord ahead of the tube's axis, bow) are fitted to three photos."""
    up = np.array([0, 1., 0]); lo, hi = np.array((2.7, -.54, 1.07)), np.array((4.98, 1.41, 2.91)); rows = (1., .91, .82, .73, .645, .555, .47, .387, .297, .22, .135)
    for x, z in TOWERS:
        o = np.array([x, 0., z]); f = np.array([2.47 - x, 0, 3.47 - z]); f /= np.linalg.norm(f); r = np.array([-f[2], 0, f[0]]); h = np.array([0, 12., 24, 36, 48, 60, 69, 73.6]); w = np.array([1.4, 1.3, 1.2, 1.08, .97, .85, .76, .72])
        for a in range(7): rod("gb_white" if a < 6 else "gb_steel", o + up * h[a], o + up * h[a + 1], w[a], 16, w[a + 1])
        t = np.linspace(0, 2 * np.pi, 17); c = o + up * 73.6; put("gb_steel", np.array([[c, c + (r * np.cos(a) + f * np.sin(a)) * .72, c + (r * np.cos(b) + f * np.sin(b)) * .72] for a, b in zip(t[:-1], t[1:])]), np.broadcast_to(up, (16, 3, 3)))
        block("gb_conc", o + up * .3, r * 2.2, up * .3, f * 2.2)
        def at(t, k, back=0.):      # across the fan (-1 to 1), up it (0 to 1): the point, which way the fan faces there, how far along
            p = []
            for hw, q, d in (lo, hi): a = 2 * np.arctan(d / hw); R_ = hw / np.sin(a); e = np.asarray(t, float)[:, None] * a; p.append((o + f * (q + d - R_ + R_ * np.cos(e)) + r * R_ * np.sin(e), f * np.cos(e) + r * np.sin(e), R_ * a))
            n = p[0][1] * (1 - k) + p[1][1] * k; n = n / np.linalg.norm(n, axis=1)[:, None]; return p[0][0] * (1 - k) + p[1][0] * k + up * (69. + 9.2 * k) - n * back, n, p[0][2] * (1 - k) + p[1][2] * k
        T = np.linspace(-1, 1, 13); q = at(T, 0.)[0]; rod("gb_grey", q[:-1], q[1:], .2, 6)
        for u in (-1, -.6, -.2, .2, .6, 1.): rod("gb_grey", at([u], 0.)[0], at([u], 1.)[0], .065, 4)
        for k in (.245, .505, .76):      # the walkways behind the lamps
            q, b = at(T, k)[0], at(T, k, .75)[0]; put("gb_dark", quads(q[:-1], q[1:], b[1:], b[:-1], up)); put("gb_dark", quads(q[:-1] - up * .12, q[1:] - up * .12, b[1:] - up * .12, b[:-1] - up * .12, -up)); put("gb_dark", quads(b[:-1], b[1:], b[1:] - up * .12, b[:-1] - up * .12, o - q[6])); put("gb_dark", quads(q[:-1], q[1:], q[1:] - up * .12, q[:-1] - up * .12, q[6] - o)); rod("gb_grey", b[:-1] + up, b[1:] + up, .03, 4); rod("gb_grey", b[::3], b[::3] + up, .03, 4)
            for u in (-.45, .45): e = at([u], k, .7)[0][0]; rod("gb_grey", o + up * min(e[1], 73.4), e, .09, 4)
        for k in rows:
            q, _, L = at(T, k); rod("gb_grey", q[:-1], q[1:], .045, 4); n = int(round(2 * L / .87)); u = (np.arange(n) + .5) / n * 2 - 1; p, nn, _ = at(u, k)
            for c, a in zip(p, nn):
                if k < .5 and abs(((c - o) * r).sum()) < 1.05: continue      # none where the tube stands
                d = a * .86 - up * .5; d /= np.linalg.norm(d); s_ = np.cross(up, d); s_ /= np.linalg.norm(s_); v = np.cross(d, s_); c = c + a * .2; e = np.linspace(0, 2 * np.pi, 7)[:-1]; R_ = [s_ * np.cos(b) * .3 + v * np.sin(b) * .3 for b in e]
                F = np.array([c + d * .16 + e_ for e_ in R_]); B_ = np.array([c - d * .2 + e_ * .5 for e_ in R_]); put("lamps", np.array([[F[0], F[b], F[b + 1]] for b in range(1, 5)])); put("gb_black", quads(B_, np.roll(B_, -1, 0), np.roll(F, -1, 0), F, np.array(R_))); put("gb_black", np.array([[B_[0], B_[b + 1], B_[b]] for b in range(1, 5)]))
        c = at([.05], 1.)[0][0]; rod("gb_grey", c, c + up * 3., .035, 4)


# ---------------------------------------------------------------------------------------------------- the street side
def flats():
    """The balconied flats across Vulture Street, behind the north-east light tower: bays, floors and heights off the January 2024 photo, their outline off the straight-down one."""
    a, b, c = np.array((127.3, -107.)), np.array((137.9, -152.5)), np.array((155.5, -101.3)); e1, e2 = (b - a) / np.linalg.norm(b - a), (c - a) / np.linalg.norm(c - a); L, D = 46.7, 28.8; X = lambda u, v: tuple(a + e1 * u + e2 * v); W_, S_ = tuple(-e2), tuple(-e1); fl = 2.97; hs = [48.7 - fl * k for k in range(12)]; base = 14.
    def bx(mat, u0, u1, v0, v1, h0, h1, top=None, under=None): prism(mat, top, [X(u0, v0), X(u1, v0), X(u1, v1), X(u0, v1)], h0, h1, under)
    def pane(u0, u1, v0, v1, h0, h1, o): e = .07; q, p = np.array(X(u0, v0)), np.array(X(u1, v1)); o_ = np.array(o); wall("gb_white", tuple(q + o_ * .03), tuple(p + o_ * .03), h0 - e, h1 + e, o); wall("gb_shopglass", tuple(q + o_ * .06), tuple(p + o_ * .06), h0, h1, o)
    bx("gb_steel", 1.4, L, 1.4, D, base, 51.67)
    for m, u0, u1 in (("gb_steel", 0, 12.7), ("gb_pale", 12.7, 16.2), ("gb_pale", 34.8, L)): bx(m, u0, u1, 0, 1.5, base, 51.67)
    for u in (24.9, 32.5): bx("gb_white", u, u + .3, -.05, 1.5, base, 51.67)
    bx("gb_pale", 28.4, 32.5, .5, 1.5, base, 51.67); bx("gb_white", 0, 1.5, 6.8, 7.1, base, 51.67); bx("gb_steel", 0, 1.5, 21.1, D, base, 51.67)
    for k, h in enumerate(hs):
        bx("gb_white", -.12, L + .1, -.12, D + .1, h, h + .26, "gb_white", "gb_soffit"); v1 = (13.2, 15., 11.2, 9.6)[k % 4] if k else 6.9; u1 = (8.6, 7.4, 6.2, 8., 5.2)[k % 5]
        bx("gb_white", -.4, u1, -.4, -.1, h, h + 1.5, "gb_white", "gb_white"); bx("gb_white", -.4, -.1, -.1, v1, h, h + 1.5, "gb_white", "gb_white"); bx("gb_white", 16.2, 24.9, -.1, .1, h, h + 1.5, "gb_white"); wall("gb_glassrail", X(-.08, v1), X(-.08, 21.1), h + .26, h + 1.3, S_); wall("gb_glassrail", X(25.2, -.06), X(28.4, -.06), h + .26, h + 1.25, W_)
        for u, w_, h0, h1 in ((9.6, 2., .5, 2.7), (6.9, .7, 1.75, 2.35), (1.2, 1.3, 1.6, 2.75), (13.9, 1., .35, 2.75), (35.5, 2.4, .4, 2.75), (39.2, 1.1, .4, 2.75), (43.2, 1.1, 1.4, 1.75)): pane(u, u + w_, 0, 0, h + h0, h + h1, W_)
        pane(29.4, 31.6, .5, .5, h + .4, h + 2.75, W_)
        for v, w_ in ((22.4, 1.1), (25.4, 1.6)): pane(0, 0, v, v + w_, h + .5, h + 2.7, S_)
        for u in (18., 21.5, 25.6): pane(u, u + 2.2, 1.4, 1.4, h + .3, h + 2.7, W_)
        for v in (2., 8.5, 12.5, 16.5): pane(1.4, 1.4, v, v + 2.6, h + .3, h + 2.7, S_)
    bx("gb_white", -.45, L + .2, -.45, D + .2, 51.67, 52.2, "gb_roofgrey", "gb_soffit"); bx("gb_dark", 7., 38., 6.5, 22., 52.2, 54.9); bx("gb_white", 6.6, 38.4, 6.1, 22.4, 54.9, 55.2, "gb_roofgrey", "gb_soffit")
    for u0, u1, top in ((L, 53.5, 38.8), (53.5, 61.6, 26.9)):      # its two lower wings, white bands over dark glass
        bx("gb_steel", u0, u1 - .4, .5, D - .5, base, top - .9)
        for k in range(int((top - base) / fl)): h = top - .9 - fl * (k + 1); bx("gb_white", u0, u1, -.1, D, h, h + 1.4, "gb_white", "gb_soffit")
        bx("gb_white", u0, u1, -.1, D, top - .9, top, "gb_roofgrey", "gb_soffit")


def outside():
    lv = [(a - 1.5 / wide(a, 16.), b + 1.5 / wide(b, 16.)) for a, b in ((18.0, 19.85), (21.15, 22.85), (39.15, 40.85))]
    for a, b in minus((0, N), lv): face("gb_floor", a, b, (13.55, DECK), (19.5, DECK), "up")
    face("gb_floor", 0, N, (M_DECK, DECK), (13.55, DECK), "up"); face("gb_pale", 0, N, (M_DECK - .02, DECK - .5), (M_DECK - .02, DECK + .03), "out"); face("gb_soffit", 0, N, (M_DECK, DECK - .45), (14., DECK - .45), "down")
    for a, b in minus((3.95, 59.), STAIRHEADS): railing("gb_rail", a, b, (M_DECK + .06, DECK), 1.5, 5, 1.45, .028)
    # the concourse's back wall under the rake: pale panels, open at the doorways, a coloured pier beside each, the bay's number on a hexagon under the raker
    dw = lambda d: 1.2 / wide(d, 13.6); w = [(d - dw(d), d + dw(d)) for d in DOORS]; z = UP0 + (UPM - 13.6) / UPT * UPR - .35; tint = TINT
    bx = [(43.85, 45.15)]; zb = UP0 + 7 * UPR - .06      # behind the glazed boxes the panels stop under the box's floor and its own back wall carries on up
    for a, b in minus((0, N), w + bx): face("gb_panel", a, b, (13.6, DECK), (13.6, z), "out")
    for x in bx:
        for a, b in minus(x, w): face("gb_panel", a, b, (13.6, DECK), (13.6, zb), "out"); face("gb_soffit", a, b, (12.7, zb), (13.6, zb), "down"); face("gb_panel", a, b, (12.7, zb), (12.7, 15.3), "out")
    for d in DOORS:
        for g in (-1, 1):
            if any(x0 - .01 < d + g * .1 < x1 + .01 for x0, x1 in bx): continue
            a = d + g * dw(d); block(tint(d), P(a + g * .035, 13.5, DECK + (z - DECK) / 2), (P(a + .05, 13.5, 0) - P(a - .05, 13.5, 0)) / 2 * .7, [0, (z - DECK) / 2, 0], inward(d) * .1)
    at = {17 if d == 16.15 else int(round(d + .1)): d for d in DOORS}; no = {6: 428, 7: 427, 9: 426, 10: 425, 12: 424, 13: 423, 15: 422, 17: 421, 18: 420, 20: 419}      # one by each doorway; the numbers the photos show
    for k in at:      # two square plates stood on their corners and folded back from a shared upright edge, one read from each way along the walkway
        u = -inward(k); x = np.cross([0, 1., 0], u); c = P(k, 8.75, 16.3)
        for g in (-1, 1):
            a = u * .5 + x * g * .866; r = np.cross([0, 1., 0], a); o = c + a * .1 + x * g * .52 - u * .3; q = [o + r * .74, o + [0, .8, 0], o - r * .74, o - [0, .8, 0]]; put(tint(at[k]), np.array([[q[0], q[1], q[2]], [q[0], q[2], q[3]]]), np.broadcast_to(a, (2, 3, 3))); put("gb_dark", np.array([[q[2], q[1], q[0]], [q[3], q[2], q[0]]]) - a * .05, np.broadcast_to(-a, (2, 3, 3)))
            if k in no: sign("%d" % no[k], o + a * .03, r, .86, .44)
    i = np.arange(N, dtype=float); s0, s1 = 3.95, 56.6; j = i[(i > 3.5) & (i < 57)]; rod("gb_white", P(j, M_DECK + .1, DECK - .45), P(j, 9.6, 6.9), .13, 6); rod("gb_conc", P(j, 9.7, 0), P(j, 9.7, DECK - .4), .34, 10); line("gb_white", s0, s1, (9.6, 6.9), .14, 6)
    # below it: a dark wall, a strip of windows
    face("gb_wall", s0, s1, (10.6, 0), (10.6, 8.1), "out"); face("gb_glass", s0, s1, (10.6, 8.1), (10.6, 9.6), "out"); face("gb_wall", s0, s1, (10.6, 9.6), (10.6, DECK - .45), "out"); face("gb_conc", s0, s1, (10.3, 6.3), (10.3, 6.9), "out"); face("gb_conc", s0, s1, (10.3, 6.9), (10.6, 6.9), "up"); face("gb_conc", s0, s1, (10.3, 6.3), (10.6, 6.3), "down")
    c = np.concatenate([i + g for g in (.2, .4, .6, .8)]); c = c[(c > s0) & (c < s1)]; rod("gb_white", P(c, 10.55, 8.1), P(c, 10.55, 9.6), .05, 4)
    e = np.r_[np.arange(10.6, -.9, -1.45), -.95]
    for m0, m1 in zip(e[:-1], e[1:]):      # the paving under the walkway follows the street
        g = lambda m: (lambda s: (np.full(len(s), m), (lambda p: ground(p[..., 0], p[..., 2]))(P(s, m, 0.)))); face("gb_floor", 0, N, g(m0), g(m1), "up")
    # the shops under the walkway on Vulture Street: lit glass between white bars, over a low plinth
    M = 8.2      # one glazed box from gate 6 to gate 5, a concrete pier at every column
    for a in range(41, 47):
        a, b = a + (.1 if a == 41 else .04), a + .96; g0 = float(ground(*Q((a + b) / 2, M))); sl = g0 + 1.75
        face("gb_shopglass", a, b, (M + .06, sl), (M + .06, 6.5), "out"); face("gb_conc", a, b, (M, 0), (M, sl), "out"); face("gb_conc", a, b, (M, sl), (M + .1, sl), "up"); q = np.linspace(a, b, 9); rod("gb_white", P(q, M, sl), P(q, M, 6.5), .045, 4)
        for h in (sl + .03, sl + 2.6): line("gb_white", a, b, (M, h), .04, 4)
    for a in range(41, 48): a = a + (.05 if a == 41 else 0); face("gb_conc", a - .05, a + .05, (M - .04, 0), (M - .04, 6.5), "out")
    face("gb_dark", 41, 47.05, (M - .04, 6.5), (M - .04, 6.75), "out"); face("gb_roofgrey", 41, 47.05, (M - .04, 6.75), (10.6, 6.75), "up")
    for a, k in ((41., 1), (47.05, -1)): p, q = Q(a, M - .04), Q(a, 10.6); wall("gb_conc", p, q, 0, 6.75, (P(a - k * .1, M, 0.) - P(a, M, 0.))[[0, 2]])
    gates()


# ------------------------------------------------------------------------------------- the buildings against the stand
XZ = lambda p, h: np.array([p[0], h, p[1]], float)
LAB = ["HYUNDAI CENTRE", "2", "9", "7", "10", "1", "11"] + ["%d" % k for k in range(428, 418, -1)]
def labs():
    """The real signs' words and numbers, set in type: name -> place in the sheet (u0, v0, u1, v1), and the sheet."""
    im = Image.new("RGBA", (1024, 1024), (18, 52, 98, 0)); d = ImageDraw.Draw(im); at = {}; navy, white = (18, 62, 112, 255), (240, 242, 244, 255)
    def font(sz, name="bahnschrift.ttf", var="Bold SemiCondensed"):
        try: f = ImageFont.truetype(name, sz)
        except OSError: return ImageFont.load_default()
        try: f.set_variation_by_name(var)
        except Exception: pass
        return f
    def text(k, box, fg, f):      # drawn to fill the box, both ways
        b = d.textbbox((0, 0), k, font=f); t = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(t).text((-b[0], -b[1]), k, font=f, fill=255); w, h = int(box[2] - box[0]), int(box[3] - box[1]); t = t.resize((w, h), Image.LANCZOS); im.paste(Image.new("RGBA", (w, h), fg), (int(box[0]), int(box[1])), t)
    def put_(k, x, y, w, h, bg=None): at[k] = ((x + 2) / 1024, (y + 2) / 1024, (x + w - 2) / 1024, (y + h - 2) / 1024); d.rectangle((x, y, x + w - 1, y + h - 1), fill=bg) if bg else None
    def logo(cx, cy, w):      # the maker's oval and leaning H
        h = w * .5; d.ellipse((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), outline=white, width=max(3, int(w * .055))); a = w * .3; e = h * .33; t = w * .075
        d.line([(cx - a * .8, cy + e), (cx - a * .25, cy - e)], fill=white, width=int(t)); d.line([(cx + a * .25, cy + e), (cx + a * .8, cy - e)], fill=white, width=int(t)); d.line([(cx - a * .5, cy + e * .25), (cx + a * .5, cy - e * .25)], fill=white, width=int(t))
    put_(LAB[0], 0, 0, 1024, 100, navy); logo(88, 50, 164); text("HYUNDAI", (196, 20, 590, 82), white, font(120, var="Bold")); text("CENTRE", (626, 20, 1012, 82), white, font(120, var="Bold"))
    put_("stack", 0, 104, 240, 190, navy); logo(120, 150, 130); text("HYUNDAI", (30, 200, 210, 234), white, font(90, var="Bold")); text("CENTRE", (42, 246, 198, 280), white, font(90, var="Bold"))
    put_("lions", 244, 104, 300, 190); fs = font(100, "segoescb.ttf"); text("Brisbane", (262, 108, 526, 172), (58, 48, 112, 255), fs); text("LIONS", (246, 176, 542, 262), (240, 236, 236, 255), font(120, "ariblk.ttf")); text("LIONS", (252, 181, 536, 257), (176, 34, 52, 255), font(120, "ariblk.ttf")); text("AUSTRALIAN FOOTBALL CLUB", (250, 270, 538, 290), (40, 40, 46, 255), font(50))
    put_("ticket", 548, 104, 300, 50, (22, 26, 28, 255)); text("Gate 2", (562, 110, 620, 126), white, font(40)); text("Ticket Office", (562, 130, 690, 149), white, font(40))
    put_("11", 852, 104, 110, 100, (246, 192, 30, 255)); text("11", (880, 122, 934, 186), (24, 26, 28, 255), font(120)); put_("6", 966, 104, 56, 100, (112, 30, 44, 255)); text("6", (978, 120, 1010, 188), white, font(120))
    put_("ticket1", 548, 158, 300, 50, (22, 26, 28, 255)); text("Gate 1", (562, 164, 616, 180), white, font(40)); text("Ticket Offices", (562, 184, 696, 203), white, font(40))
    put_("led", 0, 720, 1024, 72, (188, 12, 66, 255)); d.rectangle((742, 720, 1023, 791), fill=(10, 150, 84, 255)); text("BAG CHECK LANES", (238, 732, 408, 752), white, font(60)); text("EXPRESS LANE", (813, 736, 948, 757), white, font(60)); text("NO SMOKING OR VAPING WITHIN THE VENUE", (288, 763, 678, 784), white, font(60, var="Bold SemiCondensed"))
    for i, k in enumerate(("2", "9", "7", "10", "1")): x = i * 204; put_(k, x, 300, 200, 270, (20, 22, 26, 255) if k != "9" else (30, 56, 92, 255)); w = 124 if len(k) == 1 else 160; w = 60 if k == "1" else w; text(k, (x + 100 - w / 2, 334, x + 100 + w / 2, 536), (246, 248, 248, 255), font(260, var="Bold Condensed"))
    for i, k in enumerate(LAB[7:]): n = int(k); x, y = i % 10 * 102, 580 + i // 10 * 60; put_(k, x, y, 98, 54, (246, 192, 30, 255) if n > 422 else (16, 126, 138, 255)); text(k, (x + 12, y + 8, x + 86, y + 46), (24, 26, 28, 255) if n > 422 else (240, 242, 242, 255), font(70))
    return at, im
SIGN, SHEET = labs()
def sign(k, c, x, w, h):
    """A flat sign centred on c, x to its reader's right."""
    c, x = np.asarray(c, float), np.asarray(x, float); x = x / np.linalg.norm(x) * w / 2; y = np.array([0, h / 2, 0]); u0, v0, u1, v1 = SIGN[k]; put("gb_signs" if k == "lions" or k.isdigit() and len(k) == 3 else "gb_lit", quads(c - x - y, c + x - y, c + x + y, c - x + y, np.cross(x, y)), None, [[(u0, v1), (u1, v1), (u1, v0)], [(u0, v1), (u1, v0), (u0, v0)]])


def area(p): p = np.asarray(p, float); return ((p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]).sum()) / 2
def cap(mat, pts, h, up=True):
    """A flat top (or underside) over any simple outline."""
    p = [(float(q[0]), float(q[1])) for q in pts]; p = p if area(p) > 0 else p[::-1]; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(p) > 2:
        for i in range(len(p)):
            a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]
            if cr(a, b, c) > 1e-9 and not any(cr(a, b, q) >= 0 and cr(b, c, q) >= 0 and cr(c, a, q) >= 0 for q in p if q not in (a, b, c)): break
        put(mat, np.array([[XZ(a, h), XZ(c, h), XZ(b, h)] if up else [XZ(a, h), XZ(b, h), XZ(c, h)]])); p.pop(i)
def wall(mat, a, b, h0, h1, out=None):
    """An upright face between two plan points, turned toward `out`."""
    d = np.array([b[0] - a[0], 0, b[1] - a[1]], float); n = np.cross(d, [0, 1., 0]) if out is None else np.array([out[0], 0, out[1]], float); put(mat, quads(XZ(a, h0), XZ(b, h0), XZ(b, h1), XZ(a, h1), n))
def openwall(mat, a, b, h0, h1, holes, out, side="gb_conc"):
    """An upright face with real openings: each hole (from, to: metres along a to b, foot, head, depth, paint of its back)."""
    a, b, o = np.array(a, float), np.array(b, float), np.array(out, float); o /= np.linalg.norm(o); L = np.linalg.norm(b - a); v = (b - a) / L; p = lambda d, i=0.: a + v * d - o * i; xs = sorted({0., L, *[q[0] for q in holes], *[q[1] for q in holes]}); ys = sorted({h0, h1, *[q[2] for q in holes], *[q[3] for q in holes]})
    for x0, x1 in zip(xs[:-1], xs[1:]):
        for y0, y1 in zip(ys[:-1], ys[1:]):
            if not any(q[0] < (x0 + x1) / 2 < q[1] and q[2] < (y0 + y1) / 2 < q[3] for q in holes): wall(mat, p(x0), p(x1), y0, y1, tuple(o))
    for d0, d1, y0, y1, i, back in holes:
        wall(side, p(d0), p(d0, i), y0, y1, tuple(v)); wall(side, p(d1), p(d1, i), y0, y1, tuple(-v)); wall(back, p(d0, i), p(d1, i), y0, y1, tuple(o)); put(side, quads(XZ(p(d0), y1), XZ(p(d1), y1), XZ(p(d1, i), y1), XZ(p(d0, i), y1), [0, -1., 0]))
        if y0 > h0: put(side, quads(XZ(p(d0), y0), XZ(p(d1), y0), XZ(p(d1, i), y0), XZ(p(d0, i), y0), [0, 1., 0]))
def smooth(pts, k=6):
    """A closed outline with its corners rounded (Catmull-Rom)."""
    p = np.array(pts, float); a, b, c, d = np.roll(p, 1, 0), p, np.roll(p, -1, 0), np.roll(p, -2, 0); t = np.arange(k)[:, None, None] / k
    return [tuple(q) for q in (.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)).transpose(1, 0, 2).reshape(-1, 2)]
def panels(pts, top, foot=None, mat="gb_mesh", w=2.2):
    """A security fence of dark mesh panels in black frames, its top level (or `top` metres over the ground), its foot on the paving."""
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); n = max(1, int(round(L / w))); o = np.array([-(b - a)[1], (b - a)[0]]) / L
        for i in range(n):
            p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; f = [float(ground(*k)) + .06 if foot is None else foot for k in (p, q)]
            put(mat, quads(XZ(p, f[0]), XZ(q, f[1]), XZ(q, top), XZ(p, top), [o[0], 0, o[1]]))
            rod("gb_black", XZ(p, f[0] - .06), XZ(p, top), .055, 4); y = [f[0] + .02, f[0] + (top - f[0]) * .33, f[0] + (top - f[0]) * .68]
            for h0, h1 in ((f[0] + .03, f[1] + .03), (y[1], y[1]), (y[2], y[2]), (top, top)): rod("gb_black", XZ(p, h0), XZ(q, h1), .035, 4)
        rod("gb_black", XZ(b, float(ground(*b)) if foot is None else foot), XZ(b, top), .055, 4)
def prism(mat, top, pts, h0, h1, under=None, edge=None, eh=.5, skip=()):
    """An outline carried up from h0 to h1: walls (a band `edge` along the top), a roof, an underside."""
    p = [(float(q[0]), float(q[1])) for q in pts]; p = p if area(p) > 0 else p[::-1]
    for a, b in zip(p, p[1:] + p[:1]):
        if any({a, b} == {tuple(map(float, x)), tuple(map(float, y))} for x, y in skip): continue
        o = (b[1] - a[1], a[0] - b[0]); wall(mat, a, b, h0, h1 - (eh if edge else 0), o)
        if edge: wall(edge, a, b, h1 - eh, h1, o)
    if top: cap(top, p, h1)
    if under: cap(under, p, h0, False)
def ribbed(mat, pts, h0, h1, pitch=.42, d=.09):
    """Folded sheet round an outline: every fold a real one. The raised faces are `mat`, the grooves and the folds' sides `mat`2: lit from behind at night the
    real boxes glow in stripes (tg_v, lv10), which one paint all over drowned."""
    p = [np.array(q, float) for q in pts]; p = p if area(p) > 0 else p[::-1]
    for a, b in zip(p, p[1:] + p[:1]):
        v = b - a; L = np.linalg.norm(v); v /= L; o = np.array([v[1], -v[0]]); n = max(2, int(L / pitch)); q = [a + v * L * (k + f) / n + o * g for k in range(n) for f, g in ((0, 0), (.35, 0), (.5, d), (.85, d))] + [b]
        for i, (x, y) in enumerate(zip(q[:-1], q[1:])): wall(mat if i % 4 == 2 or not mat.startswith("gb_box") else mat + "2", x, y, h0, h1, tuple(o))
def fins(a, b, h0, h1, out, n=6, blade="gb_silver"):
    """A dark window behind a row of deep grey upright blades, under a grey hood."""
    a, b, o = np.array(a, float), np.array(b, float), np.array(out, float); wall("gb_glass", a + o * .04, b + o * .04, h0, h1, out)
    for t in (np.arange(n) + .5) / n:
        c = a + (b - a) * t; r = (b - a) / np.linalg.norm(b - a) * .06
        for g in (-1, 1): wall(blade, c + r * g, c + r * g + o * .95, h0 - .15, h1 + .1, tuple(r * g))
        wall(blade, c - r + o * .95, c + r + o * .95, h0 - .15, h1 + .1, out)
    for h in (h1 + .1, h0 - .15): put("gb_grey", quads(XZ(a, h), XZ(b, h), XZ(b + o, h), XZ(a + o, h), [0, 1. if h > h0 else -1., 0]))
def flight(a, b, w, h1, h0, land=(), par=(.45, .45), cut=None):
    """A stair from the top at plan point a down to b, w wide, resting on its landings (start, length down the run), between solid concrete sides par high, yellow noses, a rail down each side and one in the middle."""
    a, b = np.array(a, float), np.array(b, float); v = b - a; L = np.linalg.norm(v); v /= L; o = np.array([v[1], -v[0]]) * w / 2; n = int(round((h1 - h0) / .17)); go = (L - sum(q[1] for q in land)) / n; ri = (h1 - h0) / n
    d, h, kn, todo = 0., h1, [(0., h1)], list(land); p = lambda d, g: a + v * d + o * g
    for k in range(n):
        if todo and d >= todo[0][0]: x = todo.pop(0)[1]; kn.append((d, h)); put("gb_step", quads(XZ(p(d, -1), h), XZ(p(d + x, -1), h), XZ(p(d + x, 1), h), XZ(p(d, 1), h), [0, 1., 0])); d += x; kn.append((d, h))
        wall("gb_step", p(d, -1), p(d, 1), h - ri, h, tuple(v)); h -= ri; put("gb_step", quads(XZ(p(d, -1), h), XZ(p(d + go, -1), h), XZ(p(d + go, 1), h), XZ(p(d, 1), h), [0, 1., 0])); d += go; put("gb_yellow", quads(XZ(p(d - .07, -1), h + .004), XZ(p(d, -1), h + .004), XZ(p(d, 1), h + .004), XZ(p(d - .07, 1), h + .004), [0, 1., 0]))
    kn.append((L, h0))
    for g, pr in ((-1, par[0]), (1, par[1])):
        e = o / (w / 2) * .28 * g; n_ = np.array([e[0], 0, e[1]])
        for (d0, y0), (d1, y1) in zip(kn[:-1], kn[1:]):
            x0, x1 = p(d0, g), p(d1, g)
            for q0, q1 in ([(d0, d1)] if not cut or g != cut[0] or not d0 < cut[1] < d1 else [(d0, cut[1]), (cut[1], d1)]):      # `cut`: that side starts at cut[2] up to cut[1] along it (a wall with openings stands below)
                f = lambda d: y0 + (y1 - y0) * (d - d0) / (d1 - d0) + pr; z_ = cut[2] if cut and g == cut[0] and q1 <= cut[1] + 1e-6 else 0; put("gb_conc", quads(XZ(p(q0, g) + e, z_), XZ(p(q1, g) + e, z_), XZ(p(q1, g) + e, f(q1)), XZ(p(q0, g) + e, f(q0)), n_))
            put("gb_conc", quads(XZ(x0, max(min(y0, y1) - .3, 0)), XZ(x1, max(min(y0, y1) - .3, 0)), XZ(x1, y1 + pr), XZ(x0, y0 + pr), -n_)); put("gb_conc", quads(XZ(x0, y0 + pr), XZ(x1, y1 + pr), XZ(x1 + e, y1 + pr), XZ(x0 + e, y0 + pr), [0, 1., 0]))
        wall("gb_conc", p(L, g), p(L, g) + e, 0, h0 + pr, tuple(v)); wall("gb_conc", p(0, g), p(0, g) + e, h1 - .3, h1 + pr, tuple(-v))
    for g in (-.93, 0, .93):
        for (d0, y0), (d1, y1) in zip(kn[:-1], kn[1:]):
            x0, x1 = XZ(p(d0, g), y0), XZ(p(d1, g), y1); k = max(1, int((d1 - d0) / 2.2))
            for u in (.5, .95): rod("gb_rail", x0 + [0, u, 0], x1 + [0, u, 0], .024, 4)
            for t in np.linspace(0, 1, k + 1)[:-1]: c = x0 * (1 - t) + x1 * t; rod("gb_rail", c, c + [0, .95, 0], .024, 4)
def louvre(a, b, h0, h1, out, mat="gb_grey", pitch=.26):
    """Fixed blades across a dark opening in a wall, in a thin frame."""
    a, b, o = np.array(a, float), np.array(b, float), np.array(out, float); o = o / np.linalg.norm(o); wall("gb_black", a + o * .02, b + o * .02, h0, h1, tuple(o)); n = max(3, int((h1 - h0) / pitch)); g = (h1 - h0) / n; O = np.array([o[0], .55, o[1]])
    for k in range(n): y = h0 + k * g; put(mat, quads(XZ(a + o * .14, y + .02), XZ(b + o * .14, y + .02), XZ(b + o * .03, y + g * .72), XZ(a + o * .03, y + g * .72), O))
    for h in (h0, h1): rod(mat, XZ(a + o * .08, h), XZ(b + o * .08, h), .06, 4)
    for q in (a, b): rod(mat, XZ(q + o * .08, h0), XZ(q + o * .08, h1), .06, 4)
def porthole(c, out, r=.7):
    """A round window in a wall: a raised rim, dark glass."""
    c, u = np.asarray(c, float), np.array([out[0], 0, out[1]], float); u /= np.linalg.norm(u); x = np.cross([0, 1., 0], u); t = np.arange(17) * np.pi / 8; e = x * np.cos(t)[:, None] + np.array([0, 1., 0]) * np.sin(t)[:, None]; R_ = c + e * r; F = c + e * (r + .1)
    put("gb_conc", quads(F[:-1] + u * .05, F[1:] + u * .05, R_[1:] + u * .05, R_[:-1] + u * .05, u)); put("gb_conc", quads(F[:-1], F[1:], F[1:] + u * .05, F[:-1] + u * .05, e[:-1])); put("gb_black", np.stack([R_[:-1] + u * .02, R_[1:] + u * .02, np.broadcast_to(c + u * .02, (16, 3))], 1), np.broadcast_to(u, (16, 3, 3)))
def capsule(c, ax, half, r, n=8):
    c, ax = np.array(c, float), np.array(ax, float); ax = ax / np.linalg.norm(ax); o = np.array([ax[1], -ax[0]]); return [tuple(c + ax * half * g + r * (ax * np.cos(t) * g + o * np.sin(t) * g)) for g in (1, -1) for t in np.linspace(-np.pi / 2, np.pi / 2, n)]
def plant(c, ax, half, r, h0, h1, n, wallm="gb_pale"):
    """The open-topped plant drum on a roof: a smooth oval screen, square cooling fans inside."""
    q = capsule(c, ax, half, r); ax = np.array(ax, float) / np.linalg.norm(ax); prism(wallm, None, q, h0, h1); cap("gb_dark", q, h0 + .06)
    q = [(c[0] + (x - c[0]) * .97, c[1] + (y - c[1]) * .97) for x, y in q]
    for a, b in zip(q, q[1:] + q[:1]): wall("gb_grey", a, b, h0, h1, (c[0] - a[0], c[1] - a[1]))      # the inside of the screen
    for k in range(n):
        e = np.array(c) + ax * (k - (n - 1) / 2) * 2 * (half + r * .55) / n; o = np.array([ax[1], -ax[0]]); s_ = min(r * .62, (half + r) / n * .8); prism("gb_pale", "gb_pale", [e + ax * s_ * x + o * s_ * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], h0, h1 - .9); t = np.arange(12) * np.pi / 6; cap("gb_black", e + np.stack([np.cos(t), np.sin(t)], -1) * s_ * .8, h1 - .86)
def gatebox(p, h0, h1, mat, signs, posts=None):
    """A gate: a folded-metal box over the way in, dark band under it, on dark posts; its number (and a dark screen beside it) on the real faces. signs: (number, middle on the plan, width, height, screen width: reader's right +, left -)."""
    p = [np.array(q, float) for q in p]; p = p if area(p) > 0 else p[::-1]; ribbed(mat, p, h0, h1); prism("gb_black", "gb_grey", p, h1, h1 + .18); prism("gb_dark", None, p, h0 - 1., h0, "gb_soffit"); c = sum(p) / len(p)
    for q in posts or [q + (c - q) * .16 for q in p]: rod("gb_black", XZ(q, 0), XZ(q, h0 - .95), .3, 10)
    for k, m, w, H_, sc in signs:
        e = []
        for a, b in zip(p, p[1:] + p[:1]): v = (b - a) / np.linalg.norm(b - a); o = np.array([v[1], -v[0]]); e.append((abs((np.array(m) - a) @ o), v, o, a))
        _, v, o, a = min(e, key=lambda q: q[0]); q = a + v * ((np.array(m) - a) @ v) + o * .2; O = np.array([o[0], 0, o[1]]); r = np.cross([0, 1., 0], O); y = (h0 + h1) / 2 - .2
        block("gb_black", XZ(q - o * .04, y), r * w / 2 * 1.03, [0, H_ / 2 * 1.03, 0], O * .06); sign(k, XZ(q + o * .03, y), r, w, H_)
        if sc: block("gb_black", XZ(q - o * .04, y) + r * np.sign(sc) * (w / 2 + abs(sc) / 2 + .05), r * abs(sc) / 2, [0, H_ / 2 * 1.03, 0], O * .06)
def window(a, b, h0, h1, out):
    """A window with a grey frame proud of the wall and cross bars."""
    a, b, o = np.array(a, float), np.array(b, float), np.array(out, float); o /= np.linalg.norm(o); wall("gb_glass", a + o * .03, b + o * .03, h0, h1, tuple(o))
    for h in (h0, h1): rod("gb_grey", XZ(a + o * .06, h), XZ(b + o * .06, h), .07, 4)
    for h in np.linspace(h0, h1, 4)[1:3]: rod("gb_grey", XZ(a + o * .05, h), XZ(b + o * .05, h), .035, 4)
    for t in (0, .5, 1): c = a * (1 - t) + b * t; rod("gb_grey", XZ(c + o * .06, h0), XZ(c + o * .06, h1), .07 if t != .5 else .035, 4)
def parapet(pts, h0, h1, t=.2, mat="gb_conc"):
    """A solid low wall along an outline's edge, both faces and its top."""
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.array(a, float), np.array(b, float); v = (b - a) / np.linalg.norm(b - a); o = np.array([v[1], -v[0]]) * t / 2; block(mat, (XZ(a, h0) + XZ(b, h1)) / 2, XZ((b - a) / 2 + v * t / 2, 0), [0, (h1 - h0) / 2, 0], XZ(o, 0))
def umbrella(x, z, h, mat, r=1.6):
    o = XZ((x, z), h); t = np.linspace(0, 2 * np.pi, 9); rim = o + np.stack([r * np.cos(t), 0 * t + 2.25, r * np.sin(t)], -1); rod("gb_white", o, o + [0, 2.9, 0], .04, 6); put(mat, np.stack([rim[1:], np.broadcast_to(o + [0, 2.95, 0], (8, 3)), rim[:-1]], 1)); put(mat, np.stack([rim[:-1], np.broadcast_to(o + [0, 2.93, 0], (8, 3)), rim[1:]], 1))
def palm(x, z, h):
    """A queen palm: a full head of long fronds, the old ones hanging down the trunk; h metres of trunk over the paving."""
    g0 = float(ground(x, z)); h += g0; r = np.random.RandomState(int(abs(x * 13 + z * 7))); c = XZ((x + .15, z), h); rod("gb_trunk", XZ((x, z), g0 - .2), c, .21, 6, .14)
    t = np.linspace(0, 1, 9)
    for k in range(34):
        a = k * 2.4 + r.rand() * .4; f = k / 33; e = 1.3 - 1.5 * f + r.rand() * .15; n_ = 3.3 + r.rand() * .5 - .6 * f; d = np.array([np.cos(a), 0, np.sin(a)]); w = np.array([-d[2], 0, d[0]]); X = c + d * n_ * (t - .24 * t * t * (1 + f))[:, None] + np.array([0, 1., 0]) * n_ * (e * t - 1.2 * t * t)[:, None]
        for g in (-1, 1):      # each frond a row of narrow leaflets hanging off its rib
            l = (.95 * np.sin(np.pi * (.12 + .8 * t[1:])))[:, None]; tip = X[1:] + (w * g * .62 + d * .35) * l - np.array([0, .5, 0]) * l; q = np.stack([X[:-1], X[1:], tip], 1)
            for y in (1., -1.): put("gb_palm", q if y * g < 0 else q[:, ::-1], np.broadcast_to(w * -g * .35 + np.array([0, y, 0]), (8, 3, 3)))
def sail(inn_, out_, dip=1.1, cut=2.2, ends=0.):
    """White fabric slung between points: inn_ and out_ are matching corners (x, h, z), its edges hollowed between them."""
    A, B = np.array(inn_, float), np.array(out_, float); k = 8; v = np.linspace(0, 1, 7)
    for i in range(len(A) - 1):
        u = np.linspace(0, 1, k + 1)[:, None]; e = 4 * u * (1 - u); a, b = A[i] + (A[i + 1] - A[i]) * u, B[i] + (B[i + 1] - B[i]) * u; w = b - a; L = np.linalg.norm(w, axis=1, keepdims=True); w = w / L; a, b = a + w * e * np.minimum(dip, L * .2), b - w * e * np.minimum(cut, L * .3); X = a[:, None] + (b - a)[:, None] * v[None, :, None]; X[..., 1] -= (e * .45 * np.sin(np.pi * v)[None])
        for q, d in ((0, 1), (len(A) - 2, -1)):      # the two end edges hollowed too
            if ends and i == q: X = X + d * (X[-1:] - X[:1]) / np.linalg.norm(X[-1:] - X[:1], axis=-1, keepdims=True) * ends * (4 * v * (1 - v))[None, :, None] * ((1 - u if d > 0 else u) ** 2)[..., None]; j = 0 if d > 0 else -1; rod("gb_white", X[j, :-1], X[j, 1:], .07, 6)
        g = np.cross(np.gradient(X, axis=0), np.gradient(X, axis=1)); g /= np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9); g *= np.where(g[..., 1:2] < 0, -1, 1); c4 = lambda q: [v_.reshape(-1, 3) for v_ in (q[:-1, :-1], q[1:, :-1], q[1:, 1:], q[:-1, 1:])]
        for mat, y, dz in (("membrane_gb", 1., 0), ("membrane_lit_gb", -1., -.05)): put(mat, quads(*c4(X + [0, dz, 0])), quads(*c4(g * y)))
        rod("gb_white", X[:-1, -1], X[1:, -1], .09, 6); rod("gb_white", X[:-1, 0], X[1:, 0], .07, 6)
def barfence(pts, inset=.38, rails=False):
    """The fence along the footpath, on its posts just inside the kerb line pts, following the ground: black bars, or open panels of three rails."""
    p = np.array(pts, float); v = np.diff(p, axis=0); v /= np.linalg.norm(v, axis=1)[:, None]; o = np.stack([-v[:, 1], v[:, 0]], -1); o *= np.sign((o * -p[:-1]).sum(1))[:, None]; m = np.vstack([o[:1], o[:-1] + o[1:], o[-1:]]); m /= np.linalg.norm(m, axis=1)[:, None]; p = p + m * inset
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; at = lambda d: np.stack([np.interp(d, L, p[:, 0]), np.interp(d, L, p[:, 1])], -1); T3 = lambda q, h: np.stack([q[:, 0], ground(q[:, 0], q[:, 1]) + h, q[:, 1]], -1)
    if rails:
        d = np.linspace(0, L[-1], max(2, int(L[-1] / 2.1)) + 1)
        for e in (-.09, .09): q = at(np.clip(d + e, 0, L[-1])); rod("gb_grey", T3(q, -.1), T3(q, 1.12), .034, 4)
        a, b = at(d[:-1] + .09), at(d[1:] - .09)
        for h in (.2, .66, 1.09): rod("gb_grey", T3(a, h), T3(b, h), .034, 4)
        return
    q = at(np.linspace(0, L[-1], max(2, int(L[-1] / 2.4)) + 1)); rod("gb_black", T3(q, -.1), T3(q, 1.22), .04, 4)
    for h in (.14, 1.14): rod("gb_black", T3(q[:-1], h), T3(q[1:], h), .028, 4)
    q = at(np.arange(.1, L[-1], .19)); rod("gb_black", T3(q, .1), T3(q, 1.34), .013, 3)
def Q(s, m): p = P(s, m, 0.); return (float(p[0]), float(p[2]))


STAIRHEADS = [(4.05, 7.6), (18.3, 23.3), (38.2, 40.9), (48.3, 52.1), (56.97, 58.27)]      # where the big stairs reach the walkway
def gates():
    # --- west: the Hyundai Centre, three blue-banded stretches over concrete, the plant drum on top
    H = 20.1; e = lambda s: Q(s, -.35); teeth = [(-129.9, 55.1), (-124.9, 53.4), (-124.5, 55.4), (-119.8, 53.3), (-119.2, 55.4), (-114.3, 53.)]; back = [(-114.4, 46.5)] + [e(s) for s in (3., 2., 1., 0., -1., -2., -3.)] + [(-119.4, -18.6), (-122., -18.), (-125.4, -17.4), (-129., -17.6), (-132.4, 6.4), (-132.9, 9.3), (-131.9, 38.)]
    prism("gb_silver", "gb_roofgrey", teeth + back, 14.1, H, "gb_conc"); prism("gb_conc", None, teeth + back, 6.5, 14.1, "gb_soffit"); lip = [Q(s, 4.3) for s in (3., 2., 1., 0., -1., -2., -3.)]; prism("gb_silver", "gb_roofgrey", [e(s) for s in (3., 2., 1., 0., -1., -2., -3.)][::-1] + lip, 14.1, 18.7, "gb_soffit")
    wx = lambda z: -131.9 + (z - 38.) / 17.1 * 2.; foot_ = [(-127.5, 51.4), (-114.35, 50.)] + back[:-1] + [(-131.9, 38.), (wx(42.8), 42.8), (wx(42.8) + 2.4, 42.8), (wx(46.3) + 2.4, 46.3), (wx(46.3), 46.3), (wx(52.6), 52.6), (-127.5, 52.6)]; prism("gb_conc", None, foot_, 0, 6.5); wall("gb_conc", (-114.33, 50.), (-114.3, 53.), 0, 6.5, (-1, 0))
    for z in (47.7, 48.95, 50.3, 51.5): porthole(XZ((wx(z) - .02, z), 3.9), (-1, .117), .3)
    for a, b, o in (((wx(42.9) + 2.36, 42.9), (wx(46.2) + 2.36, 46.2), (-1., .117)), ((-127.45, 51.45), (-114.5, 50.07), (.106, 1.))):
        a, b, o = np.array(a), np.array(b), np.array(o) / np.hypot(*o); n_ = int(round(np.linalg.norm(b - a) / 1.1)); wall("gb_shopglass", a + o * .02, b + o * .02, 2.4, 6.2, tuple(o)); wall("gb_dark", a + o * .02, b + o * .02, 6.2, 6.5, tuple(o))
        for t in np.linspace(0, 1, n_ + 1): rod("gb_white", XZ(a + (b - a) * t + o * .06, 2.4), XZ(a + (b - a) * t + o * .06, 6.2), .045, 4)
        for h in (2.5, 4.75, 5.3, 6.2): rod("gb_white", XZ(a + o * .06, h), XZ(b + o * .06, h), .04, 4)
    for x_, z_ in ((-130.4, 44.6), (-128., 53.6), (-124.2, 52.6), (-120.4, 52.3), (-116.4, 51.8)): t = np.arange(8) * np.pi / 4; cap("gantry_lamp", np.stack([x_ + .15 * np.cos(t), z_ + .15 * np.sin(t)], -1), 6.47, False)
    low = [(-139., 8.3), (-137.9, 37.7), (-131.8, 37.7), (-133.2, 8.3)]; prism("gb_conc", None, low, 0, 12.2); prism("gb_silver", "gb_roofgrey", low, 12.2, 17.4)
    lx = lambda z: -139. + (z - 8.3) / 29.4 * 1.1; nx = lambda z: -132.4 + (6.4 - z) / 24. * 3.4
    for a, b, y0, y1, out, w in (((nx(5.) - .05, 5.), (nx(-17.4) - .05, -17.4), 17.6, 19.6, (-1, -.14), 11.), ((lx(37.5) - .05, 37.5), (lx(8.6) - .05, 8.6), 14.9, 16.9, (-1, .037), 11.5), ((wx(55.) - .05, 55.), (wx(38.2) - .05, 38.2), 17.8, 19.6, (-1, .117), 15.6)):
        wall("gb_navy", a, b, y0, y1, out); o = np.array(out) / np.linalg.norm(out); q = np.add(a, b) / 2 + o * .05; q = q if y0 != 17.8 else np.array([wx(46.3) - .1, 46.3]); sign(LAB[0], XZ(q, (y0 + y1) / 2), np.cross([0, 1., 0], [o[0], 0, o[1]]), w, w * .1)
    v = np.array((5., -1.7)); o = np.array((1.7, 5.)) / np.hypot(1.7, 5.); a = np.array(teeth[0]) + o * .05; wall("gb_navy", a, a + v, 14.1, H - .2, tuple(o)); sign("stack", XZ(a + v * .55 + o * .05, 17.), np.cross([0, 1., 0], [o[0], 0, o[1]]), 2.9, 2.3)
    for p, q in ((teeth[1], teeth[2]), (teeth[3], teeth[4])): p, q = np.array(p), np.array(q); d = q - p; window(p + d * .08, p + d * .62, 14.5, 16.9, (-d[1], d[0]))
    for z in (-13.5, -8., -2.5): fins((nx(z + 1.9), z + 1.9), (nx(z - 1.9), z - 1.9), 14.4, 17., (-1, -.14), 7)
    for a, b, n in ((34.8, 30.8, 6), (27., 16.8, 14), (13.6, 9.8, 6)): fins((lx(a), a), (lx(b), b), 11.9, 14.5, (-1, .037), n)
    for y0, y1 in ((14.5, 17.4), (7.5, 10.3)): fins((wx(52.4), 52.4), (wx(46.5), 46.5), y0, y1, (-1, .117), 6)
    sign("lions", XZ((wx(49.6) - .07, 49.6), 12.35), np.cross([0, 1., 0], [-1, 0, .117]), 3.7, 2.34); q = XZ((wx(49.5) - .1, 49.5), 5.95); r = np.cross([0, 1., 0], [-1, 0, .117]); block("gb_black", q, r * 3.05, [0, .48, 0], [.06, 0, 0]); sign("ticket", q + [-.09, 0, 0], r, 6., .92)
    box = [(-137.3, 38.6), (-137.3, 43.7), (-132.6, 43.7), (-131.6, 38.4)]; prism("gb_navy", "gb_roofgrey", box, 0, 17.4); window((-137.35, 43.), (-137.35, 39.4), 5., 15.6, (-1, 0)); window((-137.2, 43.75), (-136., 43.75), 5., 15.6, (0, 1)); sign("stack", XZ((-134.35, 43.8), 14.7), [1., 0, 0], 2.7, 2.1)
    plant((-128.9, 29.3), (0, 1.), 5.3, 2.9, H, 23.8, 3, "gb_silver")
    for x, z, a, b in ((-126.6, 12.4, 1., .8), (-123., 12.4, .7, .7), (-126.4, 8.6, .6, 1.2), (-124.2, 8.4, .7, 1.2), (-122.2, 16.6, .7, .7)): prism("gb_grey", "gb_grey", [(x - a, z - b), (x + a, z - b), (x + a, z + b), (x - a, z + b)], H, H + 1.1)
    # its gate 2, the terrace behind, the two stairs down from the walkway, gate 1 on their wall, the concrete house with round windows by the tower
    gatebox([(-129., 55.5), (-116.8, 57.1), (-118.8, 69.3), (-130.7, 66.8)], 6.4, 11.9, "gb_box_y", [("2", (-130.4, 63.6), 2.1, 2.85, -5.), ("2", (-122.1, 68.6), 2.1, 2.85, 0)])
    ter = [(-114.3, 53.), (-113.9, 57.), (-111.1, 57.2), (-111.1, 60.2), (-99.6, 62.2), Q(4.9, 4.2), Q(4.0, 4.2)]; prism("gb_conc", "gb_floor", ter, 0, DECK, skip=[(ter[i], ter[i + 1]) for i in range(4)])
    for i, (d0, d1) in enumerate(((.4, 3.7), (.3, 2.6), (.3, 2.75), (.4, 5.6))):      # glazed doors under the terrace, set back in its wall
        a, b = np.array(ter[i]), np.array(ter[i + 1]); v = (b - a) / np.linalg.norm(b - a); o = np.array((-v[1], v[0])); openwall("gb_conc", a, b, 0, DECK, [(d0, d1, 0, 5.3, .5, "gb_shopglass")], tuple(o)); n_ = int(round((d1 - d0) / 1.05)); c = lambda t: a + v * t - o * .45
        for t in np.linspace(d0, d1, n_ + 1): rod("gb_steel", XZ(c(t), 2.3), XZ(c(t), 5.3), .045, 4)
        for h in (4.55, 5.25): rod("gb_steel", XZ(c(d0), h), XZ(c(d1), h), .045, 4)
    rl = [np.array(q, float) for q in ter[1:5]]
    for x, y in zip(rl[:-1], rl[1:]):
        d = y - x
        for g in (1, -1): wall("gb_glassrail", x, y, DECK + .1, DECK + 1.15, (d[1] * g, -d[0] * g))
        rod("gb_white", XZ(x, DECK + 1.15), XZ(y, DECK + 1.15), .035, 4)
    for x, z in ((-104.2, 59.7), (-101., 60.2)): umbrella(x, z, DECK, "gb_yellow", 1.35)
    pl = [(-114.2, 50.6), (-113., 57.2), (-109.4, 57.4), (-109.4, 50.6)]; prism("gb_dark", "gb_roofgrey", pl, DECK, 15.4); prism("gb_conc", "gb_roofgrey", [(-109.4, 53.), (-109.4, 57.4), (-104.6, 57.6), (-104.6, 53.)], DECK, 15.3)
    for a, b, o in ((pl[0], pl[1], (-1, .18)), (pl[1], pl[2], (-.05, 1))): louvre(a, b, DECK + 2., 15.3, o)
    for z in (65.4, 69.5): flight((-95.5, z), (-111.7, z - 2.92), 3.5, DECK, 2.35, ((2.4, 1.2),))      # and the level wall their feet stand behind, with the ticket windows in it
    d = np.array((-17.5, -3.15)) / np.hypot(17.5, 3.15); o = np.array((-d[1], d[0])); o = o if o[1] > 0 else -o; f = lambda t, y=0.: np.array((-95.5, 69.5)) + d * t + o * (2.04 + y); parapet([f(11.8, -.15), f(17.8, -.15)], 0, 5.05, .3)
    O = np.array([o[0], 0, o[1]]); x = np.cross([0, 1., 0], O); block("gb_black", XZ(f(5.2, .1), 5.46), x * 2.25, [0, .37, 0], O * .1); sign("ticket1", XZ(f(5.2, .22), 5.46), x, 4.3, .7); block("gb_pale", XZ(f(5.6, .45), 6.1), x * 1.3, [0, .14, 0], O * .45)
    for t in (1.5, 2.6, 3.7, 4.8): block("gb_black", XZ(f(t, .03), 3.75), x * .17, [0, .5, 0], O * .03)
    for t, w_, h in ((8.45, .95, 4.7), (6.75, .7, 4.75)): block("gb_pale", XZ(f(t, .3), (2.3 + h) / 2), x * w_, [0, (h - 2.3) / 2, 0], O * .3)
    for t in (9.8, 10.5): rod("gb_white", XZ(f(t, .12), 2.3), XZ(f(t, .12), 8.45), .09, 6)
    A, B, C = (-90.4, 73.6), (-86.8, 80.7), (-81.6, 83.6); q = np.array((A[0] + 95.6, A[1] - 71.7)); openwall("gb_conc", (-95.6, 71.7), A, 0, DECK, [(.25, 3.6, 0, 5.08, 2.2, "gb_dark")], (-q[1], q[0])); prism("gb_conc", "gb_floor", [(-95.6, 63.3), (-95.6, 71.7), A, Q(6.2, 4.2), Q(4.9, 4.2)], 0, DECK, skip=[((-95.6, 71.7), A)]); parapet([(-95.6, 71.6), A], DECK - .2, DECK + .9)
    prism("gb_conc", "gb_floor", [A, B, C, Q(7.65, 4.2), Q(6.2, 4.2)], 0, DECK, skip=[(B, C)]); parapet([A, B, C, Q(7.65, 4.1)], DECK - .2, DECK + .9); u = np.array((-(80.7 - 83.6), 86.8 - 81.6)); u = np.array((-u[0], u[1])) if u[1] < 0 else u; b, d = np.array(B), np.subtract(C, B); o = np.array((-d[1], d[0])); o = o / np.linalg.norm(o); o = o if o[1] > 0 else -o; pt = lambda t: b + d * t
    for t in (.09, .3): porthole(XZ(pt(t), 9.5), tuple(o), .8)
    r = np.cross([0, 1., 0], [o[0], 0, o[1]]); sign("11", XZ(pt(.45) + o * .06, 5.72), r, 1.2, 1.); L = float(np.hypot(*d)); openwall("gb_conc", B, C, 0, DECK, [(.8, 3.7, 0, 5.05, 1.3, "gb_shopglass")], tuple(o)); a_, b_ = pt(.8 / L) - o * 1.25, pt(3.7 / L) - o * 1.25      # gate 11: a glazed way in, set back in the wall
    for t in np.linspace(0, 1, 6): rod("gb_steel", XZ(a_ * (1 - t) + b_ * t, 2.1), XZ(a_ * (1 - t) + b_ * t, 5.05), .05, 4)
    for h in (4.5, 5.0): rod("gb_steel", XZ(a_, h), XZ(b_, h), .05, 4)
    window(pt(.55), pt(.72), 9.6, 10.5, tuple(o))
    a, d = np.array((-95.5, 71.7)), np.array((-17.5, -3.15)); d = d / np.linalg.norm(d); o = np.array((d[1], -d[0])); o = o if o[1] > 0 else -o; g = [a + d * 2.4 + o * .1, a - d * .6 + o * .1, a - d * .6 + o * 1.7, a + d * 2.4 + o * 1.7]; ribbed("gb_box_y", g, 6.2, 9.25); prism("gb_dark", "gb_grey", g, 9.25, 9.35); prism("gb_dark", None, g, 5.15, 6.2, "gb_dark"); sign("1", XZ(a + d * .75 + o * 1.76, 5.67), np.cross([0, 1., 0], [o[0], 0, o[1]]), .8, .95); porthole(XZ(a - d * 2.6 + o * .02, 8.6), tuple(o), .75)
    mid = lambda s, m=0.: tuple(P(s, 2.05 + m, 16.75)); sail([tuple(P(3.6, 6.4, 17.7)), tuple(P(5., 6.4, 17.7)), tuple(P(6., 6.4, 17.7)), tuple(P(7., 6.4, 17.7))], [(-112.6, 15.7, 56.8), mid(5.), mid(6.), mid(7.)], .5, 1.6)
    # --- south-east: gate 9's box under a concrete slab with a louvre, the plant screen curved behind it, gate 10 on the long stair wall, two stairs, white fabric over the forecourt
    p1, p2, p3 = np.array((77., 108.2)), np.array((79.7, 97.6)), np.array((70.7, 104.6)); t = lambda a, b, k: tuple(a + (b - a) * k); gatebox([p1, p2, (73.4, 95.6), p3], 7.5, 13.15, "gb_box_t", [("9", t(p1, p2, .225), 2.3, 2.92, 5.75), ("9", t(p3, p1, .545), 2.6, 2.9, 0)], [t(p1, p2, .5) + (np.array((-.6, -.2))), t(p1, p2, .95) + np.array((-.6, 0.))])
    a, b = np.array((76., 106.3)), np.array((79., 96.8)); v = (b - a) / np.linalg.norm(b - a); o = np.array((-v[1], v[0])); prism("gb_conc", "gb_conc", [a, b, b - o * 1.7, a - o * 1.7], 13.2, 18.); louvre(a + (b - a) * .14, a + (b - a) * .84, 15.5, 17.1, o)
    for k in (.22, .46, .69): block("gantry_lamp", XZ(a + (b - a) * k + o * .3, 15.3), XZ(o * .14, 0), [0, .09, 0], XZ(v * .2, 0))
    e = [np.array(q) for q in ((73.4, 95.), (68.3, 97.3), (69., 101.2), (70.9, 104.2), (74., 105.6), tuple(a))]; k_ = np.linspace(0, 1, 7)[1:-1]; cr = lambda p0, p1, p2, p3_, t: .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3_) * t * t + (3 * p1 - p0 - 3 * p2 + p3_) * t ** 3)
    body = [tuple(a), tuple(b), tuple(e[0]), tuple(e[1])] + [tuple(q) for j in (1, 2, 3) for q in [*(cr(e[j - 1], e[j], e[j + 1], e[min(j + 2, 5)], t) for t in k_), e[j + 1]]]; prism("gb_conc", "gb_roofgrey", body, 7.5, 15.6, "gb_pale")      # the concrete block, round at its street corner
    prism("gb_conc", None, [(68., 97.4), (69.2, 100.3), (73.2, 99.9), (72.6, 95.2)], 0, 7.5); panels([(69.1, 106.85), (73.8, 107.42), (77.6, 108.35), (81.6, 101.6)], 4.85); rod("gb_black", (81.8, 2.4, 101.3), (81.8, 5.25, 101.3), .3, 4); O_ = np.array((.965, -.262)); sign("9", XZ(np.array((75.75, 107.85)) + np.array((-.26, .965)) * .07, 3.95), (.965, 0, .262), .8, 1.)      # the way in under it stands behind a mesh fence
    dr = [(75.4, 106.), (74.4, 105.4), (73.4, 104.), (72.9, 102.2), (73., 100.2), (73.8, 98.6), (75.2, 97.8), (76.9, 98.4), (77.8, 100.2)]; dr = smooth(dr, 5); prism("gb_steel", None, dr, 15.6, 19.8); cap("gb_dark", dr, 17.2)
    dr = [(75.4 + (x - 75.4) * .97, 101.4 + (y - 101.4) * .97) for x, y in dr]
    for q, w in zip(dr, dr[1:] + dr[:1]): wall("gb_grey", q, w, 17.2, 19.8, (75.4 - q[0], 101.4 - q[1]))
    for z in (100.4, 103.2): block("gb_pale", (75.4 + (z - 101.) * -.2, 18.1, z), [.95, 0, 0], [0, .9, 0], [0, 0, 1.]); cap("gb_black", [(75.4 + (z - 101.) * -.2 + .75 * np.cos(e), z + .75 * np.sin(e)) for e in np.arange(12) * np.pi / 6], 19.02)
    bx = [(66.2, 96.2), (68.2, 96.2), (68.2, 98.9), (66.2, 98.9)]; prism("gb_grey", "gb_dark", bx, DECK, 17.); [louvre(x, y, DECK + 2.4, 16.8, e) for x, y, e in ((bx[0], bx[3], (-1, 0)), (bx[3], bx[2], (0, 1)))]
    t2 = [(86.1, 97.2), (91.2, 97.2), (92.6, 72.), (87.7, 80.)]; prism("gb_conc", "gb_floor", t2, 0, 15.); plant((89.2, 90.4), (.12, -1.), 2.4, 1.8, 15., 17.8, 2, "gb_teal"); prism("gb_grey", "gb_dark", [(87.3, 79.8), (89.2, 79.8), (89.2, 82.6), (87.3, 82.6)], 15., 16.8)
    fc = [Q(21.3, 4.2), (73.4, 95.), (78.9, 96.6), (86.1, 96.6), (87.6, 80.4), Q(23.3, 4.2)]; prism("gb_conc", "gb_floor", fc, 7.4, DECK, "gb_foyer")
    # under it a white hall: its back and side walls, two roller shutters, a blue door, the lamps in its ceiling, two round posts
    h0, h1, h2, h3 = (73.2, 99.9), (72.4, 87.4), (86.9, 83.6), (87.2, 90.4); o = np.array((h1[1] - h2[1], h2[0] - h1[0])); o = o / np.linalg.norm(o); q = lambda t, y=.04: np.array(h1) + (np.array(h2) - np.array(h1)) * t + o * y
    wall("gb_foyer", h0, h1, 0, 7.4, (1, 0)); wall("gb_foyer", h1, h2, 0, 7.4, tuple(o)); wall("gb_foyer", h2, h3, 0, 7.4, (-1, 0)); face("gb_wall", 21., 23.6, (4.2, 0), (4.2, 7.4), "out")
    for t0, t1, m_, h in ((.08, .3, "gb_silver", 5.6), (.36, .58, "gb_silver", 5.6), (.72, .82, "gb_teal", 5.)):
        wall(m_, q(t0), q(t1), 2.5, h, tuple(o))
        for y in np.arange(2.7, h, .24) if m_ == "gb_silver" else (): rod("gb_grey", XZ(q(t0, .06), y), XZ(q(t1, .06), y), .018, 3)
        for t in (t0, t1): rod("gb_dark", XZ(q(t, .06), 2.5), XZ(q(t, .06), h), .05, 4)
    for x in (75.5, 78.6, 81.7, 84.8):
        for z in (87.5, 90.5, 93.5): t = np.arange(8) * np.pi / 4; cap("gantry_lamp", np.stack([x + .16 * np.cos(t), z + .16 * np.sin(t)], -1), 7.37, False)
    for x, z in ((76.4, 95.4), (84.9, 95.)): rod("gb_foyer", (x, 2.3, z), (x, 7.4, z), .34, 12)
    prism("gb_conc", "gb_floor", [(67.3, 104.7), (73.9, 107.2), (77.5, 108.1), (81.3, 101.8), (82.4, 96.5), (87.1, 90.4), (86.9, 83.7), (72.5, 87.5), (72.6, 95.2), (73.2, 99.9), (68.9, 100.4)], 0, 2.52)
    parapet([(79., 96.5), (86.1, 96.5)], DECK - .1, 12.9)
    for h in (13.4, 13.9): rod("gb_rail", (79., h, 96.5), (86.1, h, 96.5), .03, 4)
    for x in np.linspace(79.1, 86., 5): rod("gb_rail", (x, 12.9, 96.5), (x, 13.9, 96.5), .03, 4)
    wz = lambda x: 104.07 + .1275 * (x - 49.3); W = lambda x, d=0.: np.array((x - .126 * d, wz(x) + .992 * d)); O = np.array((-.126, .992)); hs = [(38.4, wz(38.4)), (49.3, wz(49.3)), (49.3, 101.2), (54., 101.6), (54., 98.7), Q(20.1, 3.9), Q(19.5, 3.9), Q(19., 3.9), Q(18.4, 3.9)]
    prism("gb_conc", "gb_floor", hs, 0, DECK); parapet([W(38.6, -.12), W(49.3, -.12)], DECK - .2, DECK + .95); prism("gb_conc", None, [W(37.2), W(38.4), (38.4, 100.6), (37.2, 100.6)], 0, DECK - .5)
    v = np.array((.9918, .1276)); o = np.array((-.1276, .9918)); e = np.array((49.33, 102.28)); f = lambda d, y=0.: e + v * d + o * (1.78 + y)
    flight(tuple(e), tuple(e + v * 18.65), 3., DECK, 2.52, ((5.3, 1.6), (12.5, 1.4)), (.95, .5), (-1, 9.4, 3.6)); parapet([f(16.3, -.14), f(24.7, -.14)], 0, 4.5, .28); prism("gb_conc", "gb_floor", [tuple(e + v * 18.6 - o * 1.6), tuple(e + v * 18.6 + o * 1.6), tuple(f(24.6, -.2)), (74.2, 104.)], 0, 2.52)
    openwall("gb_conc", f(0), f(9.4), 0, 3.6, [(.0, 4.6, 1.25, 3.08, .5, "gb_shopglass"), (7.95, 9.2, .5, 3.4, .5, "gb_black")], tuple(o)); wall("gb_pale", f(.1, .02), f(4.6, .02), .4, 1.2, tuple(o)); wall("gb_pale", f(7.95, .02), f(9.2, .02), .42, .8, tuple(o))
    for t in np.linspace(0, 4.6, 8): rod("gb_steel", XZ(f(t, -.42), 1.25), XZ(f(t, -.42), 3.08), .04, 4)
    for h in (1.28, 1.85, 2.45, 3.05): rod("gb_steel", XZ(f(0, -.42), h), XZ(f(4.6, -.42), h), .035, 4)
    flight((54., 99.86), (71.1, 101.98), 2.05, DECK, 2.52, ((7.6, 1.6),), (.5, .5))
    tr = [(54., 98.72), (69.2, 100.4), (68., 97.4), (73.4, 95.), Q(21.3, 3.9), Q(20.7, 3.9), Q(20.1, 3.9)]; prism("gb_conc", "gb_floor", tr, 0, DECK); parapet([(54., 98.6), (69.2, 100.28)], DECK - .2, 12.2); put("gb_silver", quads((56.6, 12.2, 98.96), (69.2, 12.2, 100.36), (69.2, 13.7, 100.36), (56.6, 12.5, 98.96), [0, 0, 1.])); put("gb_silver", quads((56.6, 12.2, 98.86), (69.2, 12.2, 100.26), (69.2, 13.7, 100.26), (56.6, 12.5, 98.86), [0, 0, -1.]))
    g = [W(46.3), W(54.1), W(54.1, 1.5), W(46.3, 1.5)]; ribbed("gb_box_g", g, 4.9, 8.3); cap("gb_dark", g, 8.32); prism("gb_dark", None, g, 3.87, 4.9, "gb_dark"); sign("10", XZ(W(53., 1.57), 4.38), np.cross([0, 1., 0], [O[0], 0, O[1]]), 1.5, .92)
    for x, y in ((39.2, 7.9), (44.2, 8.4), (44.2, 1.5)): porthole(XZ(W(x, .02), y), tuple(O), .55)
    louvre(W(44.4), W(45.6), 9.9, 10.8, O); louvre(W(61.6, .02), W(62.6, .02), 2.25, 3.3, O); louvre(W(63.6, .02), W(64.4, .02), 2.35, 3.38, O); louvre(W(54.65, .02), W(55.5, .02), 5.5, 6.95, O)
    sail([tuple(P(*q)) for q in ((20.06, 6.75, 17.55), (21.01, 6.95, 17.55), (22.05, 4.95, 19.), (22.99, 6.75, 17.55), (23.94, 6.4, 17.55))], [tuple(P(20., 2.1, 16.6)), (67.8, 17.1, 98.), (82.2, 14.4, 95.8), (87.5, 17., 80.2), tuple(P(24., 2.1, 16.4))], 1.2, 2.4, .9)
    # --- north-east: gate 7, the terraces with green floors, the plant house with its two drums, the white frame, the house with the shield, one long stair
    A_, B_, C_, D_ = (np.array(q) for q in ((103.7, -76.5), (113.3, -80.), (117., -69.7), (109.5, -64.8))); u = (C_ - B_) / np.linalg.norm(C_ - B_); o = np.array((-u[1], u[0])); o = o if o[0] > 0 else -o; O = np.array([o[0], 0, o[1]]); x = np.cross([0, 1., 0], O)
    gatebox([A_, B_, C_, D_], 7.15, 12.5, "gb_box_p", [("7", tuple(B_ + (C_ - B_) * .268), 2.06, 2.9, 0)], [B_ + (-.5, .6), B_ + (-1.7, 1.2), C_ + (-1.2, -.6), A_ + (1.1, .3), D_ + (-.6, -.8)]); m = (B_ + C_) / 2; q = np.linalg.norm(C_ - B_); block("gb_black", XZ(m + o * .04, 6.53), x * q / 2, [0, .42, 0], O * .05); sign("led", XZ(m + o * .11, 6.53), x, q * .985, .74)
    prism("gb_conc", "gb_green", [Q(35.6, 3.4), Q(37.5, 3.4), (100.6, -73.), (106.6, -73.6), (112.4, -64.8), (106., -60.)], 6.5, DECK - .06, "gb_foyer")      # the hall under the green terrace, open to the gate: pale back wall with maroon doors, round columns, lamps
    for a, b, m_ in ((35.6, 36.1, "gb_foyer"), (36.1, 36.5, "gb_maroon"), (36.5, 36.8, "gb_foyer"), (36.8, 37.2, "gb_maroon"), (37.2, 37.5, "gb_foyer")): face(m_, a, b, (6.6, 0), (6.6, 6.5), "out")
    for q in (35.6, 37.5): put("gb_foyer", quads(P(q, 3.4, 0), P(q, 6.6, 0), P(q, 6.6, 6.5), P(q, 3.4, 6.5))); face("gb_foyer", 35.6, 37.5, (6.6, 6.5), (3.4, 6.5), "down")
    for x_, z_ in ((103.0, -64.2), (97.2, -68.2), (107.8, -66.6)): rod("gb_foyer", (x_, .3, z_), (x_, 6.5, z_), .36, 12)
    for t in (.2, .5, .8):
        for k in (.25, .55, .85): c = np.array(Q(35.6, 3.4)) * (1 - t) * (1 - k) + np.array(Q(37.5, 3.4)) * t * (1 - k) + np.array((108., -62.5)) * (1 - t) * k + np.array((102.5, -73.)) * t * k; e = np.arange(8) * np.pi / 4; cap("gantry_lamp", np.stack([c[0] + .16 * np.cos(e), c[1] + .16 * np.sin(e)], -1), 6.47, False)
    panels([(112.2, -80.3), (107., -82.4), (98.2, -81.7)], 4.75); parapet([(98.2, -81.7), (95.6, -82.4)], 0, 4.7, .16, "gb_black")
    p = [(112.4, -68.6), (119.6, -72.), (127.2, -56.2), (120.4, -52.8)]; prism("gb_white", "gb_white", p, 0, 15.6); plant((118.7, -65.6), (.45, -1.), .1, 2.9, 15.6, 18.6, 1); plant((121.6, -59.6), (.45, -1.), .1, 2.9, 15.6, 18.6, 1)
    a, b = np.array(p[1]), np.array(p[2]); L = np.linalg.norm(b - a); v = (b - a) / L; o = np.array((-v[1], v[0])); o = o if o[0] > 0 else -o; f = lambda d, y=0.: tuple(a + v * d + o * y); wall("gb_dark", f(0, .03), f(3.5, .03), 0, 7.2, tuple(o)); prism("gb_black", "gb_grey", [f(-.1, .02), f(L, .02), f(L, 1.5), f(-.1, 1.5)], 6.75, 7.2, "gb_pale"); wall("gb_shopglass", f(3.6, .03), f(L - .2, .03), 2.7, 6.75, tuple(o))      # glazed under a flat canopy
    for d in np.linspace(3.6, L - .2, 9): rod("gb_white", XZ(f(d, .07), 2.7), XZ(f(d, .07), 6.75), .05, 4)
    for h in (2.72, 4.05, 5.4, 6.72): rod("gb_white", XZ(f(3.6, .07), h), XZ(f(L - .2, .07), h), .045, 4)
    prism("gb_conc", "gb_green", [Q(34.7, 3.4), Q(33.3, 3.4), (120.4, -36.6), (125., -46.8), (119.4, -50.6)], 0, DECK - .06); prism("gb_white", "gb_floor", [(119.6, -51.6), (126.4, -54.6), (128., -52.4), (127.6, -50.), (125.4, -48.4), (122.4, -48.2)], 0, DECK)
    h = 15.2; fr = [np.array(q) for q in ((105.4, -61.8), (112.6, -66.4), (118.8, -54.6), (111.2, -49.6))]      # the white frame over the terrace between
    for a, b in zip(fr, fr[1:] + fr[:1]): rod("gb_white", XZ(a, h), XZ(b, h), .16, 6); rod("gb_white", XZ(a, 0), XZ(a, h), .16, 6)
    for t in (.25, .5, .75): rod("gb_white", XZ(fr[0] * (1 - t) + fr[3] * t, h), XZ(fr[1] * (1 - t) + fr[2] * t, h), .11, 6)
    prism("gb_conc", "gb_floor", [Q(35.6, 3.4), (105.9, -60.2), (112.5, -65.), (119.2, -51.6), Q(34.75, 3.4)], 0, DECK - .05)
    # the front along Vulture Street: one straight wall from the light tower to gate 6, the long stair of four flights behind its sloping top, the house set back behind that
    fa, fb = np.array((96., -82.6)), np.array((59.4, -90.4)); L = float(np.linalg.norm(fb - fa)); v = (fb - fa) / L; o = np.array((-v[1], v[0])); o = o if o[1] < 0 else -o; f = lambda d, i=0.: tuple(fa + v * d - o * i); ot = tuple(o); foot_h = float(ground(*f(1.1, 2.)))
    flight(f(23.4, 1.98), f(1.1, 1.98), 3.4, DECK, foot_h, ((4.15, 1.9), (10.2, 2.), (16.3, 2.)), (.45, 1.), (1, 18.2, 4.2))
    openwall("gb_conc", f(5.2), f(23.4), 0, 4.2, [(6., 11.4, 1.4, 3.9, .3, "gb_shopglass")], ot); wall("gb_conc", f(23.4, .0), f(23.4, .28), DECK - .3, DECK + 1., tuple(-v))
    for t in np.linspace(11.2, 16.6, 7): rod("gb_white", XZ(f(t, .22), 1.4), XZ(f(t, .22), 3.9), .045, 4)
    for h in (1.42, 2.23, 3.06, 3.88): rod("gb_white", XZ(f(11.2, .22), h), XZ(f(16.6, .22), h), .04, 4)
    openwall("gb_conc", f(23.4), f(L), 0, 12.35, [(5.5, 12.3, 0, 6.66, 3.2, "gb_wall")], ot); wall("gb_conc", f(23.4, .25), f(L, .25), DECK, 12.35, tuple(-o)); put("gb_conc", quads(XZ(f(23.4), 12.35), XZ(f(L), 12.35), XZ(f(L, .25), 12.35), XZ(f(23.4, .25), 12.35), [0, 1., 0]))      # gate 6: a deep opening in the wall
    pl = [f(23.4), f(23.4, 3.96), Q(39.5, 4.2), Q(40., 4.2), Q(40.4, 4.2), Q(40.7, 4.2), f(L)]; prism("gb_conc", "gb_floor", pl, 6.7, DECK, "gb_soffit", skip=[(f(23.4), f(L))]); wall("gb_conc", f(L), Q(40.7, 4.2), 0, 6.7, tuple(v)); wall("gb_conc", f(L), f(L, .25), DECK, 12.35, tuple(v)); wall("gb_conc", f(23.4), f(23.4, 3.96), 0, 6.7, tuple(-v))
    for d, h in ((25.6, 9.3), (35.6, 9.3), (21.2, 2.8), (25.6, 2.8)): porthole(XZ(f(d, -.02), h), ot, .65)
    x = np.cross([0, 1., 0], [o[0], 0, o[1]]); c = np.array(f(36.6, -.55)); block("gb_black", XZ(c, 4.4), [o[0] * .5, 0, o[1] * .5], [0, .55, 0], XZ(v * .05, 0))      # its number on a blade off the wall
    for g in (1, -1): n_ = v * g; sign("6", XZ(c + n_ * .07, 4.4), np.cross([0, 1., 0], [n_[0], 0, n_[1]]), .62, 1.08)
    prism("gb_conc", "gb_floor", [f(16.2, 4.25), f(22.7, 4.25), Q(39.5, 4.2), Q(39., 4.2), Q(38.6, 4.2), (80.4, -77.6)], 0, DECK - .01); wl = [f(16.2, 3.98), f(22.7, 3.98), f(22.7, 4.28), f(16.2, 4.28)]; prism("gb_conc", "gb_conc", wl, 0, 14.)
    hs = [f(3.1, 4.), f(16.2, 4.), (80.4, -77.6), (92.1, -75.7)]; prism("gb_conc", "gb_white", hs, 0, 16.5); parapet(hs + hs[:1], 16.45, 16.8, .22); prism("gb_conc", "gb_white", [f(.1, 4.), f(3.1, 4.), (92.1, -75.7), (94.4, -75.3)], 0, 15.3)
    O = np.array([o[0], 0, o[1]]); c = XZ(f(7.6, 3.98), 12.9); t = np.arange(33) * np.pi / 16; e = (x * np.cos(t)[:, None] + np.array([0, 1., 0]) * np.sin(t)[:, None]) * 1.85      # the round shield: a pale disc standing off the wall, four colours in its middle
    put("gb_white", quads(c + e[:-1], c + e[1:], c + e[1:] + O * .2, c + e[:-1] + O * .2, e[:-1])); put("gb_pale", np.stack([c + e[:-1] + O * .2, c + e[1:] + O * .2, np.broadcast_to(c + O * .2, (32, 3))], 1), np.broadcast_to(O, (32, 3, 3)))
    for gx, gy, m_ in ((-1, 1, "gb_yellow"), (1, 1, "gb_brown"), (-1, -1, "gb_soffit"), (1, -1, "gb_navy")): block(m_, c + O * .22 + x * gx * .37 + np.array([0, gy * .46, 0]), x * .37, [0, .46, 0], O * .03)
    # --- north-west: gate 4's dark-roofed box, the block with round windows, two stairs side by side behind one front wall, the terrace and the glass room over them
    p = [np.array(q) for q in ((-77.2, -94.2), (-72.2, -104.8), (-63.6, -101.2), (-68.6, -90.6))]; ribbed("gb_grey", p, 8.4, 13.4); prism("gb_black", "gb_dark", p, 13.4, 13.6); prism("gb_dark", None, p, 7.4, 8.4, "gb_soffit"); c = np.mean(p, 0)
    for q in p: q = q + (c - q) * .16; rod("gb_black", XZ(q, 0), XZ(q, 7.5), .3, 10)
    fa, fb = np.array((-21.5, -102.9)), np.array((-57.3, -107.4)); L = float(np.linalg.norm(fb - fa)); v = (fb - fa) / L; o = np.array((-v[1], v[0])); o = o if o[1] < 0 else -o; f = lambda d, i=0.: tuple(fa + v * d - o * i); ot = tuple(o); TOP = 15.
    flight(f(20.8, 2.), f(35.8, 2.), 3.4, DECK, float(ground(*f(35.9, 2.))), ((3.9, 1.5), (9.5, 1.3)), (1., .45), (-1, 10.8, 7.)); flight(f(25.4, 5.93), f(40.2, 5.93), 3.4, DECK, float(ground(*f(40.3, 6.))), ((4., 1.1), (9.2, 1.3)), (1., .45))
    openwall("gb_conc", f(-13.7, 1.35), f(.3, 1.35), 0, 10.7, [(.35, 10.1, 0, 6.7, 3.2, "gb_wall")], ot); wall("gb_conc", f(-13.7, 1.35), Q(47.25, 10.6), 0, 10.7, tuple(-v))
    prism("gb_conc", "gb_floor", [f(-3.6, 1.35), f(.3, 1.35), Q(48.3, 3.9), Q(48., 3.9)], 10.7, DECK - .01)
    for d in (-10.8, -3.4): porthole(XZ(f(d, 1.33), 9.15), ot, .65)
    openwall("gb_conc", f(17.2), f(35.8), 0, 7., [(.02, 5.2, 0, 6.8, 3.2, "gb_wall")], ot); wall("gb_conc", f(30.3), f(35.8), 7., 7.95, ot); wall("gb_conc", f(30.3, .28), f(35.8, .28), 4.6, 7.95, tuple(-o)); put("gb_conc", quads(XZ(f(30.3), 7.95), XZ(f(35.8), 7.95), XZ(f(35.8, .28), 7.95), XZ(f(30.3, .28), 7.95), [0, 1., 0])); wall("gb_conc", f(35.8), f(35.8, .28), 0, 7.95, tuple(v))
    wall("gb_conc", f(17.2), f(20.8), 7., 12.35, ot); wall("gb_conc", f(17.2, .28), f(20.8, .28), DECK, 12.35, tuple(-o)); put("gb_conc", quads(XZ(f(17.2), 12.35), XZ(f(20.8), 12.35), XZ(f(20.8, .28), 12.35), XZ(f(17.2, .28), 12.35), [0, 1., 0])); prism("gb_conc", "gb_conc", [f(20.8, 3.95), f(25.4, 3.95), f(25.4, 4.23), f(20.8, 4.23)], 0, 12.3)
    pl = [f(17.2), f(20.8), f(20.8, 3.95), f(25.4, 3.95), f(25.4, 7.9), Q(50.6, 4.2), Q(50.2, 4.2), Q(49.8, 4.2)]; prism("gb_conc", "gb_floor", pl, 6.9, DECK, "gb_soffit", skip=[(f(17.2), f(20.8))]); wall("gb_conc", f(20.8), f(20.8, 3.95), 0, 7., tuple(v)); wall("gb_conc", f(20.8, 3.95), f(25.4, 3.95), 0, 7., ot)
    tr = [f(25.4, 7.9), f(40.4, 7.9), (-66.6, -91.6), Q(52.4, 4.2), Q(51.6, 4.2), Q(51.1, 4.2), Q(50.6, 4.2)]; prism("gb_conc", "gb_floor", tr, 0, DECK); parapet([f(25.4, 7.9), f(40.4, 7.9), (-66.6, -91.6)], DECK, 12.3, .2); rod("gb_yellow", XZ(f(26.4, 8.), 12.62), XZ(f(40.2, 8.), 12.62), .07, 5)
    for t in np.linspace(26.4, 40.2, 8): rod("gb_yellow", XZ(f(t, 8.), 12.3), XZ(f(t, 8.), 12.62), .04, 4)
    prism("gb_conc", "gb_roofgrey", [f(0), f(17.2), Q(49.8, 4.2), Q(49.4, 4.2), Q(49., 4.2), Q(48.6, 4.2), Q(48.3, 4.2)], 0, TOP, skip=[(f(0), f(17.2))]); parapet([Q(48.3, 4.2), f(0), f(17.2), Q(49.8, 4.2)], TOP - .02, TOP + .25, .25)
    openwall("gb_conc", f(0), f(17.2), 0, TOP, [(3.6, 8.8, 0, 7., 3.2, "gb_wall"), (12.2, 13.8, 0, 6.1, .3, "gb_black")], ot); louvre(f(10.9), f(15.2), 7.3, 9.7, ot)
    for d, h in ((13.1, 12.2), (7.5, 9.2), (.85, 5.), (18.7, 9.2), (21.1, 9.1)): porthole(XZ(f(d, -.02), h), ot, .65)
    for d in (24.5, 25.9, 27.3): porthole(XZ(f(d, -.02), 5.), ot, .32)      # the ticket windows
    prism("gb_conc", "gb_roofgrey", [f(10., 2.4), f(17.1, 2.4), f(17.1, 4.6), f(10., 4.6)], TOP, 16.6); c = np.array([-35.3, 18.1, -100.4]); n_ = np.array([.2, .9, -.4]); n_ /= np.linalg.norm(n_); a = np.cross(n_, [1., 0, 0]); a /= np.linalg.norm(a); b = np.cross(n_, a); t = np.linspace(0, 2 * np.pi, 17)[:, None]; e = (a * np.cos(t) + b * np.sin(t)) * 1.35 + n_ * .32      # the white dish on its roof
    for g in (1, -1): put("gb_white", np.stack([c + e[:-1], c + e[1:], np.broadcast_to(c, (16, 3))], 1), np.broadcast_to(n_ * g, (16, 3, 3)))
    rod("gb_rail", (c[0], TOP, c[2]), c, .09, 6)
    g = [(-62.9, -91.8), (-54.6, -96.4), (-51.5, -92.7), (-58.7, -87.8)]; prism("gb_glass", "gb_roofgrey", g, DECK, DECK + 3.4, edge="gb_white", eh=.3)
    # the open yard between the Hyundai Centre and the office tower: a paved floor behind its wall, broad stairs up to the walkway, white roofs
    yard = [(-126.6, -51.), (-126.6, -21.6), (-118.4, -19.8), Q(58.6, -.4), Q(57.7, -.4), Q(57., -.4), (-107.6, -53.2)]; prism("gb_conc", "gb_floor", yard, 0, 4.6); c = np.array(yard, float)
    for a, b in ((c[0], c[1]), (c[1], c[2])):
        for h in (.35, .7, 1.05): rod("gb_rail", XZ(a, 4.6 + h), XZ(b, 4.6 + h), .025, 4)
        for t in np.linspace(0, 1, 14): q = XZ(a * (1 - t) + b * t, 4.6); rod("gb_rail", q, q + [0, 1.05, 0], .03, 4)
    for s_ in (57.18, 57.62, 58.06): u = -inward(s_); a = np.array(Q(s_, 3.6)); flight(a, a + np.array((u[0], u[2])) * 11.4, 4.2, DECK, 4.6)
    for q in ([(-127.2, -61.4), (-127., -53.), (-114., -55.6), (-114., -61.4)], [(-122., -67.8), (-122., -61.6), (-114.2, -61.6), (-114.4, -66.4)], [(-113.4, -55.6), (-107., -53.6), Q(56.6, -1.2), Q(55.9, -1.2), (-109.8, -61.6)]): prism("gb_pale", "gb_roofgrey", q, 0, 8.6)
    # the office tower on the corner: white bands over strips of brown glass, twelve floors, the plant on its roof
    x0, x1, z0, z1, ch = -107.4, -83.4, -104.4, -68.4, 1.6; ring = lambda g: [(x0 + ch - g * .4, z0 - g), (x1 - ch + g * .4, z0 - g), (x1 + g, z0 + ch - g * .4), (x1 + g, z1 - ch + g * .4), (x1 - ch + g * .4, z1 + g), (x0 + ch - g * .4, z1 + g), (x0 - g, z1 - ch + g * .4), (x0 - g, z0 + ch - g * .4)]; prism("gb_conc", None, ring(-1.2), 0, 5.); fl = 3.72
    for k in range(12):
        h = 5. + k * fl; prism("gb_white", "gb_white", ring(0), h, h + 1.75, "gb_soffit"); prism("gb_brown", None, ring(-.75), h + 1.75, h + fl)
        for p, q in zip(ring(-.72), ring(-.72)[1:] + ring(-.72)[:1]):
            n = int(np.hypot(*np.subtract(q, p)) / 3.)
            for t in (np.arange(n) + .5) / max(n, 1): c = np.array(p) * (1 - t) + np.array(q) * t; rod("gb_black", XZ(c, h + 1.75), XZ(c, h + fl), .07, 4)
    h = 5. + 12 * fl; prism("gb_white", "gb_roofgrey", ring(0), h, h + 1.5, "gb_soffit"); prism("gb_pale", "gb_roofgrey", [(-100., -95.), (-90., -95.), (-90., -78.), (-100., -78.)], h + 1.5, h + 4.6)
    for z in (-103., -80.): prism("gb_pale", None, [(-108.2, z), (-108.2, z + 5.5), (-107.3, z + 5.5), (-107.3, z)], 0, h + 1.4)
    for x, z, h in ((-67., -114., 7.2), (-61.4, -111.8, 7.8), (-55.3, -111.8, 8.9), (-49.3, -110.5, 7.3), (-43.2, -109.9, 7.6), (-37.1, -108.1, 6.6), (-29.9, -107., 9.4), (-23.1, -106.4, 7.4), (-17.6, -106.6, 7.6), (77.2, -89.2, 6.6), (85.4, -87.6, 7.), (93.6, -86., 7.3), (101.6, -84.9, 7.3)): palm(x, z, h)
    barfence([q for q in KN if -21 < q[0] < 121.5] + [(121.9, -82.12)], rails=True); barfence([(121.9, -82.12), (131, -80.86), (136.3, -80.1)]); barfence([*[p for p in KS if -188 < p[0] < -144], (-143.6, 69.17)]); barfence([(-131.2, 72.1), *[q for q in KS if -131 < q[0] < 88], (92., 113.5)])


NAMES = ("gold", "teal", "maroon", "white")
def deal():
    """The seats' colours, chair by chair at random as in every photo: half blue-green, the rest gold and maroon; the Cricketers' Club's own block all gold."""
    S = np.array([(s % N, m, h) for s, m, h, _ in SEATS]); kind = np.array([k or "" for *_, k in SEATS]); r = rng.rand(len(S)); c = np.where(r < .47, 1, np.where(r < .76, 0, 2)); c[kind == "gold"] = 0
    qcc = (S[:, 2] > LN0 + 6.5 * LNR) & (S[:, 2] < 7.) & (((S[:, 0] > 56.15) & (S[:, 0] < 57.1)) | ((S[:, 0] > 57.35) & (S[:, 0] < GAP_W[0]))); c[qcc] = 0
    p = P(S[:, 0], S[:, 1], S[:, 2]); i = np.floor(S[:, 0]); a = P(i + .25, S[:, 1], 0) ; b = P(i + .75, S[:, 1], 0); x = b - a; x /= np.linalg.norm(x, axis=1)[:, None]; back = np.cross(x, [0, 1., 0]); f = (back * -inward(S[:, 0])).sum(1) < 0; back[f] *= -1; side = np.cross([0, 1., 0], back)
    return p, side, back, c


def through(q, x, z):
    """Which seats have a wall, a rail or a post going through them: those are left out (a chair is .4 m wide, its pan 0.2 m in front of its own point, its back .3 m behind and .86 m high)."""
    import trimesh
    V = np.concatenate([np.concatenate([v for v, *_ in p]) for m, p in A.items() if not m.startswith(("gb_tread", "gb_aisle", "gb_nose"))]).reshape(-1, 3); ray = trimesh.Trimesh(V, np.arange(len(V)).reshape(-1, 3), process=False).ray; bad = np.zeros(len(q), bool)
    at = lambda a: q + x * a[0] + np.array([0, a[1], 0]) + z * a[2]
    pairs = [((u, y, -.2), (u, y, .3)) for u in (-.19, 0, .19) for y in (.68, .83)] + [((-.195, y, d), (.195, y, d)) for y in (.68, .83) for d in (-.18, .05, .28)]
    for a, b in pairs + [((u, .45, -.2), (u, .45, .2)) for u in (-.19, .19)]:
        o, d = at(a), at(b) - at(a); L = np.linalg.norm(d, axis=1); loc, i, _ = ray.intersects_location(o, d / L[:, None], multiple_hits=False); bad[i[np.linalg.norm(loc - o[i], axis=1) < L[i]]] = True
    return bad


def pictures():
    r = np.random.RandomState(5)
    def png(a): f = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
    def cloud(n, o):
        g = np.zeros((n, n))
        for k in o: q = np.asarray(Image.fromarray(r.rand(k, k).astype("f4")).resize((n, n), Image.BICUBIC)); q = (q + q[::-1] + q[:, ::-1] + q[::-1, ::-1]) / 4; g += q - q.mean()
        return g / g.std()
    n = 512; c = cloud(n, (4, 8, 16, 32, 64)); y, x = np.mgrid[:n, :n]; conc = np.array([186., 183, 175]) + c[..., None] * 5; j = ((x % 256) < 2) | ((y % 256) < 2); conc[j] -= 34      # poured in 2 m panels
    t = np.array([158., 154, 146]) + cloud(n, (8, 32, 128))[..., None] * 5
    try: f = ImageFont.truetype("arialbd.ttf", 118)
    except OSError: f = ImageFont.load_default()
    im = Image.new("RGB", (960, 128), (16, 17, 18)); d = ImageDraw.Draw(im)
    for k in range(10): b = d.textbbox((0, 0), str(k), font=f); d.text((k * 96 + 48 - (b[0] + b[2]) / 2, 64 - (b[1] + b[3]) / 2), str(k), font=f, fill=(232, 232, 226))      # white since the 2024 repaint
    b = io.BytesIO(); im.save(b, "PNG"); return png(conc), png(t), b.getvalue()


def main(base, out):
    k = Kit(os.path.join(base, "gabba.glb"))
    # everything of the old model goes: the stand, the towers, the blocks against it
    for m in ("aisle_concrete", "walk", "glass", "concrete", "membrane", "membrane_lit_under", "dark", "site", "screen", "screenface", "facade", "girder", "lattice", "paletile", "gatefront", "navywall", "n7front", "n7strip", "n7roof", "glassblock", "roundglass", "darkglass"): k.drop("", m)
    k.drop("gabba", "steel"); k.drop("gabba", "lamps")
    for m in ("hyundai", "roofdeck", "whiterender", "deckdots", "skylight", "timber"): k.drop("gabba", m)
    upper(); a, b = north(); c, d = south(); field_edge([(a, b, LN0), (c, RS, LS0), (RS, TERR[0], .8)]); ways_in(); screens(); roof(); towers(); outside(); flats()
    conc, tread, nums = pictures(); p = k.paint
    p("gb_conc", tex=conc, rough=.9); p("gb_tread", tex=tread, rough=.92); p("gb_tread_r", (128, 125, 118), .92); p("gb_aisle", (182, 175, 156), .9); p("gb_nose", (214, 184, 84), .8); p("gb_floor", (138, 135, 128), .93); p("gb_soffit", (176, 160, 136), .92)
    p("gb_pale", (206, 205, 200), .7); p("gb_board", (22, 28, 58), .45); p("gb_yellow", (246, 192, 30), .7); p("gb_rail", (172, 175, 178), .45, .4); p("gb_white", (222, 223, 220), .5); p("gb_steel", (74, 77, 80), .55, .2); p("gb_black", (30, 31, 33), .6); p("gb_grey", (140, 142, 143), .5, .2); p("lamps", (225, 230, 236), .25)
    p("gb_dark", (52, 53, 55), .85); p("gb_glass", (34, 42, 48), .12, .1); p("gb_glassrail", (120, 142, 148), .15, .1); p("gb_glassroof", (150, 164, 168), .2, .1); p("gb_slat", (206, 203, 194), .6, .1); p("gb_louvre", (228, 230, 232), .55, .05); p("gb_panel", (188, 190, 192), .7); p("gb_wall", (70, 72, 75), .85)
    p("gb_fence", (60, 62, 66), .6); p("gb_nums", tex=nums, rough=.6); p("membrane_gb", (222, 220, 214), .75); p("membrane_lit_gb", (214, 206, 190), .85); p("gantry_lamp", (236, 238, 240), .3); f_ = io.BytesIO(); SHEET.save(f_, "PNG"); p("gb_signs", tex=f_.getvalue(), rough=.5, cut=True); p("gb_lit", tex=f_.getvalue(), rough=.5); p("gb_box_y", (240, 190, 40), .6, .1); p("gb_box_t", (16, 126, 138), .5, .1); p("gb_box_p", (128, 130, 172), .5, .1); p("gb_box_y2", (214, 166, 32), .6, .1); p("gb_box_t2", (12, 104, 116), .5, .1); p("gb_box_p2", (96, 96, 138), .5, .1); p("gb_box_g", (98, 108, 104), .55, .1); p("gb_box_g2", (56, 62, 60), .6, .1);          # gate 10's box has no light in it
    p("gb_mesh", (24, 28, 33), .6, .1, alpha=.62); p("gb_foyer", (206, 204, 196), .8); p("gb_shopglass", (58, 68, 74), .15, .1); p("gb_teal", (16, 126, 138), .5, .1); p("gb_maroon", (120, 30, 48), .6); p("gb_navy", (18, 52, 98), .45); p("gb_silver", (186, 190, 194), .45, .2); p("gb_roofgrey", (178, 180, 180), .8)
    p("gb_step", (150, 142, 122), .92); p("gb_green", (62, 96, 78), .95); p("gb_brown", (84, 66, 52), .15, .1); p("gb_trunk", (124, 112, 96), .95); p("gb_palm", (74, 104, 48), .85); p("screen", (18, 19, 22), .4)
    node = {"membrane_gb": "roof", "membrane_lit_gb": "roof", "gb_steel": "frame", "gb_white": "frame", "gb_louvre": "frame", "gb_rail": "nocast_rails", "gb_nose": "nocast_rails", "gb_nums": "nocast_rails", "screen": "screens", "lamps": "towers", "gb_grey": "frame", "gb_palm": "outside", "gb_trunk": "outside", "gb_mesh": "nocast_mesh"}
    for m, parts in A.items():
        if m not in [x["name"] for x in k.j["materials"]]: raise SystemExit("no paint " + m)
        k.new.setdefault((node.get(m, "stand"), m, False), []).extend((v, n, u, None) for v, n, u in parts)
    print({m: sum(len(q[0]) for q in v) for m, v in sorted(A.items())}); k.save(os.path.join(out, "gabba.glb")); print("turned", fix(os.path.join(out, "gabba.glb"))); q, x, z, c = deal(); ok = ~through(q, x, z); print("seats left out, a wall or rail through them", int((~ok).sum())); q, x, z, c = q[ok], x[ok], z[ok], c[ok]
    for i, n in enumerate(NAMES):
        w = c == i
        f = os.path.join(out, "seats_seat_gabba_%s.bin" % n)
        if not w.any():
            if os.path.exists(f): os.remove(f)
            continue
        M = np.zeros((int(w.sum()), 3, 4), "<f4"); M[:, :, 0] = x[w]; M[:, 1, 1] = 1; M[:, :, 2] = z[w]; M[:, :, 3] = q[w]; M.tofile(f); print(n, int(w.sum()))
    print("seats", len(q))


if __name__ == "__main__": main(*sys.argv[1:3])
