"""Accor Stadium (Stadium Australia) as it stands today, in its oval lay-out: from the November model to the game's files.

    python tools/grounds/accor/polish.py [OUT folder]      (default assets/grounds/accor; model/accor.glb and nothing else goes in)

The November bowl, roof, arches, towers and walls missed the photos by metres, so all of it is drawn again here by numbers measured in the photos whose cameras
were solved (Q = the review folder; 006 from the south and 008 from the east, both from the air after 2022; the 2025 grand final from the south-west stand; 7 April
2023 from the west stand; the aerial of 2025) and in the ground photos from the west field (backs_064, arch_024, arch_027), from the pitch (stands_050, stands_059).
Lengths in metres in the ground's own frame: v across (+ east), u along (+ north), h over the pitch. The street stands 5.1 m over the pitch (LiDAR and three photos).
"""
import io, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); T = os.path.dirname(os.path.dirname(os.path.dirname(HERE))); sys.path.insert(0, os.path.join(T, 'tools', 'grounds'))
from glbkit import Kit, quad, box, beam, tube, pipe
import fence as FN
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(T, 'assets', 'grounds', 'accor')
rng = np.random.default_rng(7); PI = math.pi
CX, CZ, DROP, AX = -.4, 1.85, 5.1, math.radians(10.)      # the frame's middle on the model, the pitch under the model's street level, the long axis east of north
S_, C_ = math.sin(AX), math.cos(AX)

def M(P):      # (v, u, h) -> model x, y, z
    P = np.asarray(P, float); v, u, h = P[..., 0], P[..., 1], P[..., 2]
    return np.stack([CX + u * S_ + v * C_, h - DROP, CZ - u * C_ + v * S_], -1)
def Md(P):     # a direction
    P = np.asarray(P, float); v, u, h = P[..., 0], P[..., 1], P[..., 2]; return np.stack([u * S_ + v * C_, h, -u * C_ + v * S_], -1)
hyp = lambda v, u: 41.2 + .000735 * np.asarray(v) ** 2 - .001076 * np.asarray(u) ** 2      # the roof's sheet, a saddle: rms 0.4 m on 31 points of 006 and 008

# ------------------------------------------------------------------------------------------------ paints
PAL = dict(conc=(172, 171, 166), concd=(120, 119, 116), concl=(196, 194, 188), tread=(150, 152, 152), riser=(122, 124, 125), aisle=(152, 132, 104), nose=(184, 154, 88), wall=(150, 147, 140), walld=(112, 111, 108),
    dark=(48, 50, 54), black=(26, 27, 30), navy=(26, 34, 62), under=(88, 85, 76), underd=(52, 51, 46), grass=(82, 104, 52), louvre=(128, 129, 126), louvrel=(158, 160, 157), fin=(216, 214, 206), fins=(178, 174, 164),
    canopy=(158, 163, 166), yellow=(206, 192, 116), white=(226, 226, 222), gate=(142, 145, 147), maroon=(112, 34, 46), paver=(99, 81, 78), rail=(164, 168, 170), glassf=(52, 72, 78), lit=(206, 172, 118), screenb=(20, 22, 30), sand=(168, 160, 146),
    copperl=(232, 168, 82), cap=(160, 164, 167), core=(188, 188, 184), blue=(96, 170, 196), copper=(150, 110, 84), sheetd=(150, 158, 166), steeld=(120, 126, 130), door=(66, 74, 84), conco=(156, 154, 148), conclo=(172, 168, 160), mast=(74, 110, 146), steelk=(66, 71, 80), green=(150, 176, 52),
    panel=(160, 159, 165), poleb=(104, 142, 178), poleg=(158, 150, 146), polet=(66, 158, 172), poler=(172, 40, 44), poleo=(206, 142, 62))
PN = list(PAL); PS = 7; assert len(PN) <= PS * PS
UVC = {n: ((i % PS + .5) / PS, (i // PS + .5) / PS) for i, n in enumerate(PN)}
def png(im): b = io.BytesIO(); im.save(b, 'PNG', optimize=True); return b.getvalue()
def pal_png():
    im = Image.new('RGB', (PS * 16, PS * 16))
    for i, n in enumerate(PN): im.paste(PAL[n], (i % PS * 16, i // PS * 16, i % PS * 16 + 16, i // PS * 16 + 16))
    return png(im)
OBJ = {}      # (node, paint) -> [(triangles in v, u, h, places in the picture)]
NODE = 'bowl'
def put(mat, V, uv=None):
    V = np.asarray(V, float).reshape(-1, 3, 3)
    if len(V): OBJ.setdefault((NODE, mat), []).append((V, np.zeros((len(V), 3, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 3, 2)))
def pc(col, *Ts):
    for V in Ts:
        V = np.asarray(V, float).reshape(-1, 3, 3); put('acc_paint', V, np.broadcast_to(UVC[{'conc': 'conco', 'concl': 'conclo'}.get(col, col) if NODE == 'outside' else col], (len(V), 3, 2)))
UP = (0., 0., 1.)
def bm(a, b, w, h=None): return beam(a, b, w, h, up=UP)
def tb(a, b, r, r2=None, n=6): return tube(a, b, r, r2, n)      # glbkit's tube turns about y; any frame does for a round bar
def bx(c, hv, hu, hh, yaw=0.):      # a box, half sizes across, along (turned by yaw), up
    cy, sy = math.cos(yaw), math.sin(yaw); return box(c, np.array([cy, sy, 0.]) * hv, np.array([-sy, cy, 0.]) * hu, np.array([0., 0., 1.]) * hh)
def grid(Q):      # (n, m, 3) -> triangles
    Q = np.asarray(Q, float); a, b, c, d = Q[:-1, :-1], Q[1:, :-1], Q[1:, 1:], Q[:-1, 1:]; return np.stack([np.stack([a, b, c], 2), np.stack([a, c, d], 2)], 2).reshape(-1, 3, 3)
def gridx(f, a, b): A, B = np.meshgrid(a, b, indexing='ij'); return f(A, B)
def pol(r, t, h): r, t, h = np.broadcast_arrays(np.asarray(r, float), np.asarray(t, float), np.asarray(h, float)); return np.stack([r * np.cos(t), r * np.sin(t), h], -1)      # t from east towards north
def arc(t0, t1, r, step=2.5): return np.linspace(t0, t1, max(2, int(math.ceil(abs(t1 - t0) * r / step)) + 1))
def ringp(t, prof):      # prof: (r, h), numbers or functions of t
    ev = lambda q: q(t) if callable(q) else np.broadcast_to(float(q), t.shape); return grid(np.stack([pol(ev(r), t, ev(h)) for r, h in prof], 1))
def ringh(r, off=0.): return lambda t: hyp(r * np.cos(t), r * np.sin(t)) + off
FONT = os.path.join(T, 'tools', 'grounds', 'mcg', 'fonts', 'Montserrat.ttf')
def font(px, w='Bold'): f = ImageFont.truetype(FONT, px); f.set_variation_by_name(w); return f
def text(d, x, y, s, px, fill, w='Bold', sp=0., sx=1.):      # letters set apart by sp of their size, from x, middle at y; returns where they end
    f = font(px, w)
    for c in s: d.text((x, y), c, font=f, fill=fill, anchor='lm'); x += f.getlength(c) + sp * px
    return x
def tlen(s, px, w='Bold', sp=0.): f = font(px, w); return sum(f.getlength(c) + sp * px for c in s) - sp * px

def bird(d, x, y, H, col=(236, 172, 84), cb=None):      # Accor's mark (arch_027): a leaning A, its right leg whole, its left a feather that curls in under it; x left, y bottom, H high
    p = lambda a, b: (x + a * H, y - b * H)
    d.polygon([p(.22, .98), p(.34, 1.0), p(.72, .0), p(.52, .0), p(.38, .40), p(.18, .86)], fill=col)
    q = [(.0, .02), (.02, .20), (.09, .36), (.19, .45), (.36, .47), (.46, .44), (.36, .40), (.29, .30), (.22, .14), (.12, .04)]; d.polygon([p(a, b) for a, b in q], fill=col)

# ------------------------------------------------------------------------------------------------ curves the rows run along
class Curve:      # the front edge of a stand: s metres along it, d metres behind it
    def __init__(self, pts, fine=.4):
        p = np.asarray(pts, float); q = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        from scipy.interpolate import CubicSpline
        c = CubicSpline(q, p); t = np.linspace(0, q[-1], int(q[-1] / fine) * 4 + 1); P = c(t); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
        self.L = s[-1]; self.s = np.linspace(0, self.L, int(self.L / fine) + 1); self.P = np.stack([np.interp(self.s, s, P[:, i]) for i in (0, 1)], 1)
        g = np.gradient(self.P, self.s, axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True); self.N = np.stack([-g[:, 1], g[:, 0]], 1); self.N *= np.sign((self.N * self.P).sum(1).mean()); self.G = g
        self.k = np.gradient(self.N, self.s, axis=0); self.k = (self.k * g).sum(1)      # how fast a row grows longer behind the front
    def at(self, s): return tuple(np.interp(s, self.s, self.P[:, i]) for i in (0, 1))
    def nrm(self, s): n = np.stack([np.interp(s, self.s, self.N[:, i]) for i in (0, 1)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)
    def __call__(self, s, d, h):
        s, d, h = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float), np.asarray(h, float)); v, u = self.at(s); n = self.nrm(s); return np.stack([v + n[..., 0] * d, u + n[..., 1] * d, h], -1)
    def grow(self, s, d): return 1 + np.interp(s, self.s, self.k) * d
    def near(self, v, u): return float(self.s[np.argmin(np.hypot(self.P[:, 0] - v, self.P[:, 1] - u))])
class Turn:      # the same stand on another side of the ground: (v, u) times (fv, fu)
    def __init__(self, c, fv, fu): self.c, self.f, self.L = c, np.array([fv, fu, 1.]), c.L
    def __call__(self, s, d, h): return self.c(s, d, h) * self.f
    def nrm(self, s): return self.c.nrm(s) * self.f[:2]
    def grow(self, s, d): return self.c.grow(s, d)

SEATS = {}
def noise(x, k): return np.sin(x * 1.0 + k) * .6 + np.sin(x * 2.3 + 1.7 * k) * .3 + np.sin(x * 4.1 + 2.9 * k) * .1
def plant(P, s, d, h, col):      # seats at s along a row (z away from the pitch, x along the row)
    if not len(s): return
    o = M(P(s, d, h)); n = P.nrm(s); z = Md(np.c_[n, np.zeros(len(n))]); y = np.tile([0., 1., 0.], (len(s), 1)); x = np.cross(y, z)
    A = np.concatenate([np.stack([x[:, k], y[:, k], z[:, k], o[:, k]], 1) for k in range(3)], 1).astype('<f4'); col = np.broadcast_to(np.asarray(col), (len(s),))
    for c in np.unique(col): SEATS.setdefault(str(c), []).append(A[col == c])
    

def cells(P, D, H, keep, ds=.5, least=1.6):      # which stretches of which rows stand: keep(v, u, h) looked at on the row's front, middle and back; -> places s, ok[row, stretch]
    n = max(4, int(round(P.L / ds))); sb = np.linspace(0, P.L, n + 1); ok = np.zeros((len(H), n), bool)
    for i, h in enumerate(H):
        k = np.ones(n + 1, bool)
        for d in np.linspace(D[i], D[i + 1], 3): q = P(sb, d, h); k &= keep(q[:, 0], q[:, 1], q[:, 2])
        k = k[1:] & k[:-1]
        for a, b in runs(k):
            if (sb[b] - sb[a]) * P.grow((sb[a] + sb[b]) / 2, D[i]) >= least: ok[i, a:b] = True
    return sb, ok
def runs(k): k = np.r_[False, k, False]; e = np.flatnonzero(k[1:] != k[:-1]); return list(zip(e[::2], e[1::2]))
def stand(P, rows, aisles, slots=(), keep=None, colf=None, stepc='aisle', seg=2.6, pitch=.5, half=.52, slotw=1.45, side=1.1, sign='navy', base=None, hb=None, back=None, nose=True, room=None, gaps=(), least=1.6, over=1.0, open_=None, soff=None, front=None, within=()):
    """Stepped rows along the curve P. rows: (depth, height, seats). aisles: places s, or (s, first row, last row). slots: (s, first row, last row): a doorway cut down through
    those rows, its floor at the tread in front of it, stairs up both its sides. keep(v, u, h): where a row may stand. hb: how far down the walls go that close an end, a
    front or a back; back(v, u, h) -> how high the wall behind the last row goes. gaps: (s0, s1, r0, r1) no seats there. front(s): how far behind P the one smooth wall
    runs that cuts the first rows. within: (r0, r1, (s0, s1), ...) those rows only in those stretches. open_, soff: from that row on they hang free over a gap, level underneath at soff."""
    D = np.r_[0, np.cumsum([r[0] for r in rows])]; H = [r[1] for r in rows]; hb = H[0] - .6 if hb is None else hb; done = []; aisles = [a if isinstance(a, tuple) else (a, 0, len(rows)) for a in aisles]
    sb, okk = cells(P, D, H, keep or (lambda v, u, h: np.ones(len(v), bool)), least=least); sm = (sb[1:] + sb[:-1]) / 2; ENDS = []
    for r0, r1, *w in within: okk[r0:r1] &= np.any([(sm > x) & (sm < y) for x, y in w], 0)
    fw = np.zeros(len(sb)) if front is None else np.maximum(0., front(sb)); W = lambda s: np.interp(s, sb, fw); ok = okk & (np.minimum(fw[:-1], fw[1:])[None] < np.asarray(D[1:])[:, None] - .02)
    for i, (dep, h, seated) in enumerate(rows):
        d0, d1 = D[i], D[i + 1]; hp = H[i - 1] if i else (base if base is not None else h - .5); mid = (d0 + d1) / 2
        for ia, ib in runs(ok[i]):
            a, b = sb[ia], sb[ib]; cut = []; tan = []; land = [(q[0] - (slotw + side) / P.grow(q[0], mid), q[0] + (slotw + side) / P.grow(q[0], mid)) for q in slots if q[1] - 1 == i and seated]      # the landing at a doorway's mouth, no seats from stair to stair
            for s, r0, r1 in aisles:
                if not r0 <= i < r1: continue
                w = half / P.grow(s, mid); sl = [q for q in slots if abs(q[0] - s) < .01 and q[1] <= i < q[2]]
                if sl: k = 1 / P.grow(s, mid); w_ = (slotw + .07) * k; cut.append((s - w_, s + w_)); tan += [(s - (slotw + side) * k, s - w_), (s + w_, s + (slotw + side) * k)]
                else: tan.append((s - w, s + w))
            marks = sorted({round(float(np.clip(x, a, b)), 4) for q in cut + tan + land for x in q} | {a, b})
            for x0, x1 in zip(marks[:-1], marks[1:]):
                if x1 - x0 < .02: continue
                m = (x0 + x1) / 2
                if any(l <= m <= r for l, r in cut): continue
                at = any(l <= m <= r for l, r in tan); sg = .6 if W(np.linspace(x0, x1, 9)).max() > d0 else seg; s = np.linspace(x0, x1, max(2, int(math.ceil((x1 - x0) * P.grow(m, mid) / sg)) + 1)); c = stepc if at else 'tread'
                pc(c, grid(np.stack([P(s, np.clip(W(s), d0, d1), h), P(s, d1 + (.05 if i + 1 < len(rows) else 0.), h)], 1)))      # its back edge tucked under the next row's front
                e_ = [x0] + ([float(x) for x in sb[1:-1][okk[i - 1][1:] != okk[i - 1][:-1]] if x0 + .001 < x < x1 - .001] if i else []) + [x1]
                for y0, y1 in zip(e_[:-1], e_[1:]):      # a row that begins further back has a plain front wall, not a riser
                    b_ = not i or okk[i - 1, min(ok.shape[1] - 1, max(0, int(np.searchsorted(sb, (y0 + y1) / 2)) - 1))]; s_ = s if len(e_) == 2 else np.linspace(y0, y1, max(2, int(math.ceil((y1 - y0) * P.grow(m, mid) / sg)) + 1)); q = W(s_) <= d0
                    if q.any(): pc(('nose' if at and nose else 'riser') if b_ else 'conc', grid(np.stack([P(s_, d0, np.where(q, hp, h)), P(s_, d0, h)], 1)))
                if at and h - hp > .24 and i and W(m) < d0 - .4 and not any(q[2] == i and abs(q[0] - m) * P.grow(m, mid) < slotw for q in slots) and ok[i - 1, max(0, int(np.searchsorted(sb, x0 - .15)) - 1):min(ok.shape[1], int(np.searchsorted(sb, x1 + .15)))].all():      # the half step between two rows
                    s_ = np.array([x0, x1]); pc(c, grid(np.stack([P(s_, d0 - .3, (h + hp) / 2), P(s_, d0, (h + hp) / 2)], 1))); pc('nose' if nose else 'riser', grid(np.stack([P(s_, d0 - .3, hp), P(s_, d0 - .3, (h + hp) / 2)], 1)))
                    for e in (x0, x1): pc('riser', grid(np.stack([P(np.full(2, e), np.array([d0 - .3, d0]), hp), P(np.full(2, e), np.array([d0 - .3, d0]), (h + hp) / 2)], 1)))
                if not at and seated and not any(l <= m <= r for l, r in land):
                    L = (x1 - x0) * P.grow(m, d0 + .5); g = .14 if any(abs(x - e) < .01 for x in (x0, x1) for e in (a, b)) else .03; n = int((L - 2 * g) / pitch + .1)
                    if n < 2: continue
                    q = m + (np.arange(n) - (n - 1) / 2) * min((L - 2 * g) / n, pitch * 1.09) / P.grow(m, d0 + .5)      # the row filled from aisle to aisle
                    for g0, g1, r0, r1 in gaps:
                        if r0 <= i < r1: q = q[(q < g0) | (q > g1)]
                    if front is not None: q = q[W(q) < d0 - .36]      # room for legs behind the front wall
                    if room is not None: w_ = P(q, d0 + .5, h); q = q[room(w_)]
                    plant(P, q, d0 + dep - .39, h, colf(i, q, P(q, d0 + .5, h))); done.append(len(q))
            for e, o, j in ((a, 1, ia - 1), (b, -1, ib)):
                if not (0 <= j < ok.shape[1] and okk[i, j]): ENDS.append((round(float(e), 4), o, i))
        for ia, ib in runs(ok[i] & ~(okk[i - 1] if i else np.zeros_like(ok[i]))):      # rows that begin further back: a front wall down to the ground, or a slab's edge with a rail on it
            s = np.linspace(sb[ia], sb[ib], max(2, int((sb[ib] - sb[ia]) / seg) + 2))
            if soff is not None and i >= open_: pc('concl', grid(np.stack([P(s, d0, soff), P(s, d0, h)], 1))); railing(P, sb[ia], sb[ib], d0 + .06, h, 1.1, 4, 1.1); continue
            if front is None and (i or hp > hb): pc('conc', grid(np.stack([P(s, d0, hb), P(s, d0, hp)], 1)))
            if i: pc('conc', grid(np.stack([P(s, d0, h), P(s, d0, h + over)], 1)), grid(np.stack([P(s, d0 + .12, h), P(s, d0 + .12, h + over)], 1))); pc('concl', grid(np.stack([P(s, d0, h + over), P(s, d0 + .12, h + over)], 1)))
        for ia, ib in runs(ok[i] & ~(ok[i + 1] if i + 1 < len(rows) else np.zeros_like(ok[i]))):      # the wall behind the last row
            s = np.linspace(sb[ia], sb[ib], max(2, int((sb[ib] - sb[ia]) / seg) + 2)); q = P(s, d1, h); t = np.full(len(s), h + over) if back is None else np.asarray(back(q[:, 0], q[:, 1], q[:, 2]), float) + 0 * s
            q2 = q.copy(); q2[:, 2] = np.maximum(t, q[:, 2] + .05); pc('wall', grid(np.stack([q, q2], 1))); q3 = q.copy(); q3[:, 2] = hb if back is None else q[:, 2] - .3; pc('concd', grid(np.stack([q3, q], 1)))
            for e in (sb[ia], sb[ib]):      # and round the corner of it
                if back is None: continue
                j = np.flatnonzero(ok[:, min(len(sb) - 2, max(0, int(np.searchsorted(sb, e)) + (0 if e == sb[ib] else -1)))]); 
                if len(j) and j[-1] > i: x = P(np.full(2, e), np.array([d1, D[j[-1] + 1]]), h); y_ = x.copy(); y_[:, 2] = np.maximum(np.asarray(back(x[:, 0], x[:, 1], x[:, 2]), float), x[:, 2] + .05); pc('wall', grid(np.stack([x, y_], 1)))
    for e, o in sorted({q[:2] for q in ENDS}):      # the wall that closes the rows' ends: one slope along their edges with a rail on it (stands_057, ANZ_Stadium_Essendon); a lone row's, a metre over its tread
        k_ = sorted(i for x, y, i in ENDS if (x, y) == (e, o)); G = [[k_[0]]]
        for i in k_[1:]: G[-1].append(i) if i == G[-1][-1] + 1 and not (open_ is not None and i == open_) else G.append([i])
        for g in G:
            i0, i1 = g[0], g[-1]; lo_ = hb if open_ is None or i0 < open_ else soff if soff is not None else None; k = .14 * o / P.grow(e, D[i0])
            if len(g) < 3:
                for i in g:
                    dd = np.array([D[i], D[i + 1]]); h = H[i]; up = h + over; b_ = lo_ if lo_ is not None else h - 1.5
                    for x in (e, e + k): pc('conc', grid(np.stack([P(np.full(2, x), dd, b_ if x == e else h), P(np.full(2, x), dd, up)], 1)))
                    q = np.array([e, e + k]); pc('concl', grid(np.stack([P(q, dd[0], up), P(q, dd[1], up)], 1))); pc('conc', grid(np.stack([P(q, dd[0], h), P(q, dd[0], up)], 1)), grid(np.stack([P(q, dd[1], h), P(q, dd[1], up)], 1)))
                continue
            x = np.array([D[i0]] + [D[i] for i in g[1:]] + [D[i1 + 1]]); y = np.array([H[i] for i in g] + [H[i1]]); f = float(W(e))
            if f > x[0]: y = np.r_[np.interp(f, x, y), y[x > f]]; x = np.r_[f, x[x > f]]
            z = y + .4; b_ = np.full(len(x), lo_) if lo_ is not None else y - 1.5; c = np.array([e, e + k])
            pc('conc', grid(np.stack([P(e, x, b_), P(e, x, z)], 1)), grid(np.stack([P(e + k, x, y - .45), P(e + k, x, z)], 1)), *[grid(np.stack([P(c, x[j], b_[j]), P(c, x[j], z[j])], 1)) for j in (0, -1)]); pc('concl', grid(np.stack([P(e - k * .3, x, z), P(e + k * 1.3, x, z)], 1)), *[grid(np.stack([P(e + k * j, x, z), P(e + k * j, x, z - .1)], 1)) for j in (-.3, 1.3)])
            t = P(e + k / 2, x, z); r = P(e + k / 2, x, y + 1.12); pc('rail', *[tb(a_, b_, .02, n=4) for a_, b_ in zip(t, r)], *[tb(t[j] + (r[j] - t[j]) * w, t[j + 1] + (r[j + 1] - t[j + 1]) * w, .024 if w == 1 else .014, n=4) for j in range(len(x) - 1) for w in (.25, .5, .75, 1)])
    if front is not None:      # the front: one smooth wall, higher where it cuts further into the rows (stands_057)
        for ia, ib in runs(okk[:open_ if open_ else len(rows)].any(0)):
            s = np.linspace(sb[ia], sb[ib], int((sb[ib] - sb[ia]) / .6) + 2); w = W(s); q = np.clip(w / .9, 0, 1); hl = np.interp(w, D[:-1], H); up = hl + .02 + .85 * q * q * (3 - 2 * q); pc('navy', grid(np.stack([P(s, w - .03, -.4), P(s, w - .03, up), P(s, w + .11, up), P(s, w + .11, hl - .35)], 1)))
            for j in (0, -1): pc('navy', grid(np.stack([P(np.full(2, s[j]), w[j] + np.array([-.03, .11]), -.4), P(np.full(2, s[j]), w[j] + np.array([-.03, .11]), up[j])], 1)))
    for s, r0, r1 in slots:      # the doorway: floor, side walls up past the rows, the wall over the door, a passage on in under the rows
        f = H[r0 - 1]; a, b = D[r0], D[r1]; top = H[r1] if r1 < len(H) else H[-1] + .4; E = lambda o, d, t=0.: s + o * (slotw + t) / P.grow(s, np.asarray(d, float)); LR = np.array([-1., 1.]); dp = next((x for x in np.arange(4.5, 1.2, -.1) if np.hypot(*P(np.array([s]), b + x, 0.)[0, :2]) < 132.8), 1.2)      # its sides run straight in, the same width all the way
        rect = lambda d0, h0, d1, h1: grid(np.stack([P(E(LR, d0), d0, h0), P(E(LR, d1), d1, h1)], 1)); dd = np.r_[a, D[r0 + 1:r1 + 1]]; hh = np.r_[H[r0] + .15, [H[j] + .5 for j in range(r0, r1)]]; rl = np.r_[H[r0] + 1.05, [H[j] + 1.05 for j in range(r0, r1)]]; q = np.array([b - .02, b + dp])
        pc('concd', rect(a, f, b + dp, f))
        for o in (-1, 1):
            for t in (0., .14): pc('conc', grid(np.stack([P(E(o, dd, t), dd, f), P(E(o, dd, t), dd, hh)], 1)))
            pc('concl', grid(np.stack([P(E(o, dd), dd, hh), P(E(o, dd, .14), dd, hh)], 1)), grid(np.stack([P(np.array([E(o, a), E(o, a, .14)]), a, f), P(np.array([E(o, a), E(o, a, .14)]), a, hh[0])], 1)))
            g_ = P(E(o, dd, .07), dd, rl); lo_ = P(E(o, dd, .07), dd, hh); pc('rail', *[tb(a_ - [0, 0, z], b_ - [0, 0, z], .028, n=4) for a_, b_ in zip(g_[:-1], g_[1:]) for z in (0, .28)], *[tb(x, y, .025, n=4) for x, y in zip(lo_, g_)])
            pc('walld', grid(np.stack([P(E(o, q), q, f), P(E(o, q), q, f + 2.35)], 1)))
        for d_ in (b - .02, b + .13): pc('conc', rect(d_, f + 2.35, d_, top + 1.))
        pc('concl', rect(b - .02, top + 1., b + .13, top + 1.)); pc('walld', rect(b - .02, f + 2.35, b + dp, f + 2.35)); pc('dark', rect(b + dp, f, b + dp, f + 2.35))
        if sign: w = slotw / P.grow(s, b - .1) * .86; SIGNS.append((P, np.array([s - w, s + w]), b - .1, f + 2.42, f + 2.98, sign))
    return D, H, sum(done), sb, ok
SIGNS = []
def railing(P, s0, s1, d, h, top=1.0, bars=2, step=2.2, col='rail', keep=None):
    s = np.linspace(s0, s1, max(2, int(math.ceil((s1 - s0) * P.grow((s0 + s1) / 2, d) / step)) + 1)); q = P(s, d, h)
    if keep is not None: q = q[keep(s)]
    for a, b in zip(q[:-1], q[1:]):
        if np.hypot(*(a - b)[:2]) > 2 * step: continue
        for j in range(bars): z = top * (1 - j / max(1, bars) * .9); pc(col, tb(a + [0, 0, z], b + [0, 0, z], .025, n=4))
    for a in q: pc(col, tb(a, a + [0, 0, top], .025, n=4))
def slab(P, s0, s1, prof, col, step=2.5):      # a run along the curve, prof (d, h)
    s = np.linspace(s0, s1, max(2, int(math.ceil((s1 - s0) * P.grow((s0 + s1) / 2, 0) / step)) + 1)); f = lambda q: q(s) if callable(q) else float(q); pc(col, grid(np.stack([P(s, f(d), f(h)) for d, h in prof], 1))) if isinstance(col, str) else None; return s

# ------------------------------------------------------------------------------------------------ seat colours: waves of slate blue, aqua and teal (006, stands_050, stands_059, 7 April 2023)
PER, AQU, CLB = 'seat_acc_slate', 'seat_acc_aqua', 'seat_acc_club'
def wave_low(i, s, k, n=20):      # the lower tier: a slate front, an aqua wave that swells and thins along the stand, slate again, aqua at the back (006, stands_059)
    f = i + .55 * rng.standard_normal(len(s)); lo = 4.6 + 3.2 * noise(s * .075, k); hi = lo + 5.5 + 4.6 * noise(s * .062, k + 2); c = np.where((f > lo) & (f < hi), AQU, PER)
    if i > n: c = np.where(f > n + 7.5 + 4.5 * noise(s * .045, k + 5), AQU, PER)
    return c.astype('<U20')
def wave_up(i, s, k):      # the top tier: slate, an aqua wave through its middle rows
    f = i + .6 * rng.standard_normal(len(s)); lo = 9 + 6 * noise(s * .045, k); hi = lo + 8 + 6 * noise(s * .035, k + 3); return np.where((f > lo) & (f < hi), AQU, PER).astype('<U20')
def wave_mid(i, s, k): f = i + .6 * rng.standard_normal(len(s)); return np.where(f > 1. + 4.5 * noise(s * .06, k), AQU, PER).astype('<U20')

# ------------------------------------------------------------------------------------------------ the bowl
EL, EW = 84.4, 64.4      # the oval the front row stands clear of: half length, half width (the game's 160 x 118 m oval meets it)
_q = [(0, 85.1), (10, 84.9), (16.5, 84), (26.5, 81), (36, 76.7), (41, 73.0), (44.6, 69.6), (48.1, 65.5), (50.9, 62), (52.8, 59.2), (53.7, 56.8), (53.88, 55.3), (53.9, 54), (53.9, 52.9), (53.9, 51.7), (53.9, 50.6)]      # along the fence to the corner, then parallel to the wing (the corners in the oval lay-out: ANZ_Stadium_Essendon and ANZ_Cricket, solved)
ENDC = Curve([(-v, u) for v, u in _q[:0:-1]] + _q)
WG = 65.      # the wings' front row in the oval lay-out: straight, the boards' curve leaves it towards its ends (ANZ_Stadium_Essendon, ANZ_Cricket: v 64.9 at u 50)
WINGC = Curve([(WG, u) for u in np.linspace(-50, 50, 11)])                                                                           # the wings pulled in for the oval: straight
MIDC = Curve([(67, -99), (72.5, -92), (81.2, -77.5), (87.4, -63), (89, -47), (89.2, -30), (89.2, 0), (89.2, 30), (89, 47), (87.7, 63), (85.3, 77), (81.3, 87.5), (76, 96), (71, 102)])      # the club tier's front (006, 008, 2025 grand final, 7 April 2023)
UPC = Curve([MIDC(s, 11., 0.)[:2] for s in np.linspace(0, MIDC.L, 24)])
DECK = Curve([(-41.4, 111.7), (-35, 112.9), (-24, 114.5), (-12, 115.6), (0, 116.), (12, 115.6), (24, 114.5), (35, 112.9), (41.4, 111.7)])      # the northern deck (7 April 2023)
DKE = [np.linspace(0, 41.4, 24), np.interp(np.linspace(0, 41.4, 24), DECK.P[::4, 0], DECK.P[::4, 1])]      # its front edge
def frontcut(C, gap=.75, far=17.):      # how far behind the curve C the front wall runs: gap behind the fence
    from scipy.spatial import cKDTree
    L = FN.line(7201); tr = cKDTree(L); d = np.arange(0, far, .1); s = C.s; X = np.stack([C(s, x, 0.)[:, :2] for x in d], 1); a = np.arctan2(X[..., 0], X[..., 1]); sg = np.where(np.hypot(X[..., 0], X[..., 1]) > FN.R(a), 1, -1); q = tr.query(X.reshape(-1, 2))[0].reshape(X.shape[:2]) * sg - gap
    w = np.zeros(len(s))
    for i, r in enumerate(q):
        j = np.flatnonzero(r < 0)
        if len(j): j = j[-1]; w[i] = d[j] + (0 if j + 1 >= len(d) else .1 * -r[j] / (r[j + 1] - r[j]))
    return lambda x: np.interp(x, s, w)
FRE, FRW = frontcut(ENDC), frontcut(WINGC)
YL, YE = 7.3, 6.4      # the walk between the lower tier's two halves: the wings', the ends'
class Bend:      # the end stands' rows sink towards the corners: the walk from 6.4 to 5.4 over the pitch, the last row from 12.4 to 10.4 (both cameras, all four corners)
    def __init__(self, c, s0, s1, g): self.c, self.L = c, c.L; self.g = lambda s: g + (1 - g) * (lambda q: q * q * (3 - 2 * q))(np.clip((np.minimum(s, c.L - np.asarray(s, float)) - s0) / (s1 - s0), 0, 1))
    def __call__(self, s, d, h): p = self.c(s, d, h); z = p[..., 2]; p[..., 2] = np.where(z > .6, .6 + (z - .6) * np.broadcast_to(self.g(s), z.shape), z); return p
    def nrm(self, s): return self.c.nrm(s)
    def grow(self, s, d): return self.c.grow(s, d)
CLUB_S = 14.0      # underside of the boxes
NSC = np.array([.777, .629]); NSD = float(NSC @ [49., 114.3])      # the plane of the two northern screens

def lower():
    global NODE
    NODE = 'bowl'; front = [(.83, .6 + r * .2895, True) for r in range(20)]; walk = [(1.9, YE, False)]; rear = [(.83, YE + .35 + r * .30, True) for r in range(20)]; rows = front + walk + rear
    ais = [ENDC.near(v, u) for v, u in ((5.5, 85.05), (16.3, 84.05), (26.5, 81), (36, 76.7), (40.7, 73.4), (44.3, 70.0), (48.1, 65.5), (51.9, 60.6))]; sc = ais[4]; ais = [ENDC.L - s for s in ais] + ais; s0 = .5 * round(ENDC.near(-53.7, 56.8) / .5) * (ENDC.L / .5 / round(ENDC.L / .5)); s1 = ENDC.L - s0; side_ = [(s0 + .6, 0, 20), (s1 - .6, 0, 20), (.6, 21, 41), (ENDC.L - .6, 21, 41)]; SOFF = 5.96; GE = .83; SF = .6 + (SOFF - .6) * GE
    n = 0
    for fu in (1, -1):
        P = Bend(Turn(ENDC, 1, fu), s0, ENDC.L - ENDC.near(30, 79.), GE)
        def keep(v, u, h, fu=fu):
            a, b = np.abs(v), np.abs(u); inn = MIDC_d(a, u) > -1.6; k = b > 40.
            k &= ~inn | (h < 11.0)      # nothing under the boxes without room to stand
            if fu > 0: k &= ((a > 42.5) | (h < 11.95) | (b < np.interp(a, *DKE) - .35)) & (np.where(a > 46, a * NSC[0] + b * NSC[1], 0) < NSD - .5)      # under the deck, and short of the corner screens
            return k
        D, H, m, sb, ok = stand(P, rows, ais + side_, [(s, 21, 30) for s in ais], keep, lambda i, s, w, fu=fu: wave_low(i, s, 1.3 + fu), hb=0., base=0., back=lambda v, u, h, fu=fu: np.where((fu < 0) & (np.abs(v) < 63.5), np.maximum(h + .12, 10.7), np.where(np.abs(u) < 77, h + 1.12, np.maximum(h + 1.1, CLUB_S + .2))), least=2.2, open_=20, soff=SOFF, front=FRE, gaps=((s0 - .1, s0 + .6, 0, 20), (s1 - .6, s1 + .1, 0, 20)), within=((0, 20, (s0, s1)),) + (((31, 41, (0, ENDC.L - sc), (sc, ENDC.L)),) if fu < 0 else ())); n += m      # the southern stand is ten rows deep behind the walk between the two corner aisles, twenty outside them
        railing(P, 1., P.L - 1., D[21] + .02, YE, .95, 1, 2.4, keep=lambda s: ~np.any([np.abs(s - a) * P.grow(a, 18.5) < 2.7 for a in ais], 0))
        FRONT.append((P, D, H, sb, ok)); D20 = D[20]
        if fu < 0: q = np.linspace(ENDC.L - sc, sc, 61); a = P.c(q, D[31], 10.7); b = a.copy(); b[:, 1] = -114.6; pc('conc', grid(np.stack([a, b], 1)))
        if fu < 0:
            for g in (1, -1):      # the walk runs on behind the corner rows to the panel wall
                h_ = float(P(sc, D[-1], H[-1])[2]); k_ = a[-1] if a[-1][0] * g > 0 else a[0]; m_ = lambda s_, d_: (abs(P(s_, d_, 0.)[0]) * g, float(P(s_, d_, 0.)[1])); z = [np.array([x, y, h_]) for x, y in ((k_[0], -114.8), (62.7 * g, -114.8), (MIDC(0., 10.8, 0.)[0] * g, MIDC(0., 10.8, 0.)[1]), (98. * g, m_(sc + 2., D[-1])[1]), m_(sc + 2., D[-1]), m_(sc, D[-1]), (k_[0], k_[1]))]
                pc('concd', *[np.array([[z[0], z[i], z[i + 1]]]) for i in range(1, 6)])
    WR = 25; dr = np.linspace(.19, .335, WR); hs = .6 + np.r_[0, np.cumsum(dr[1:] * (YL - .33 - .6) / dr[1:].sum())]      # the lowest rows lie flat: they roll in and out
    wing = [(.868, h, True) for h in hs] + [(1.6, YL, False)] + [(1.0, YL + .36 + r * .36, True) for r in range(10)]
    wa = [50 + 15.4 * k for k in range(-3, 4)]; wb = [50 + 15.4 * k + 7.7 for k in range(-3, 3)]
    for fv in (1, -1):
        P = Turn(WINGC, fv, 1)
        def colf(i, s, w):
            c = wave_low(i - WR + 25, s, 4.1 + fv, 24); return np.where(np.abs(w[:, 1]) < 38.5, CLB, c) if i > WR + 1 else c
        D, H, m, sb, ok = stand(P, wing, [(s, 0, WR + 11) for s in wa] + [(s, WR + 1, WR + 11) for s in wb], [(s, WR + 1, WR + 7) for s in wa], None, colf, hb=0., base=0., back=lambda v, u, h: h + .06, sign='name', front=FRW); n += m
        railing(P, .3, P.L - .3, D[WR + 1] + .02, YL, .95, 1, 2.2, keep=lambda s: ~np.any([np.abs(s - a) < 2.7 for a in wa] + [np.abs(s - a) < .8 for a in wb], 0))
        f = np.array([fv, 1, 1.]); q = lambda *p: np.array(p, float) * f; W1, W2, W3 = 98.3, 109., H[-1] + .05      # the club's concourse behind the rows
        pc('concd', quad(q(W1, -50.2, W3), q(W2, -50.2, W3), q(W2, 50.2, W3), q(W1, 50.2, W3)))
        for k in range(-3, 4):
            for u in (15.4 * k - 3.85, 15.4 * k + 3.85): pc('concl', tb(q(W1 + 1.2, u, W3), q(W1 + 1.2, u, CLUB_S), .38, n=10))      # two to a bay, clear of the stairs (stands_050)
            a, b = 15.4 * k - 5.2, 15.4 * k + 5.2; a, b = max(a, -50), min(b, 50)      # the bars' lit openings, set back in the wall
            c = [q(W2, a, W3 + 1.1), q(W2, b, W3 + 1.1), q(W2, b, W3 + 2.5), q(W2, a, W3 + 2.5)]; d = [p + q(1.6, 0, 0) for p in c]
            pc('lit', quad(*d)); pc('white', *[quad(c[j], c[(j + 1) % 4], d[(j + 1) % 4], d[j]) for j in range(4)])
            pc('sand', quad(q(W2, a, W3), q(W2, b, W3), q(W2, b, W3 + 1.1), q(W2, a, W3 + 1.1)), quad(q(W2, a, W3 + 2.5), q(W2, b, W3 + 2.5), q(W2, b, CLUB_S), q(W2, a, CLUB_S)))
            e = min(15.4 * (k + 1) - 5.2, 50.); 
            if e > b: pc('sand', quad(q(W2, b, W3), q(W2, e, W3), q(W2, e, CLUB_S), q(W2, b, CLUB_S)))
        for su in (1, -1):      # the corner ways in at pitch level, between the wing and the end stand: floor, a real passage on in, the wall over it
            g = np.array([fv, su, 1.]); r = lambda *p: np.array(p, float) * g; a, b, x0, x1, hh = 50.05, 56.45, 89.4, 108., 3.6
            c0 = 50.6; e0 = np.abs(ENDC(s1, D20, 0.)[:2]); b = e0[1]      # the end stand's rows hang over the way in to 0.6 m short of the wing (ANZ_Stadium_Essendon, ANZ_Cricket, stands_057)
            pc('concd', quad(r(61.5, 36., -.008), r(65.2, 36., -.008), r(65.2, a, -.008), r(56.5, a, -.008)))      # the floor between the boards and the front row
            pc('concd', quad(r(58, a, .012), r(x1, a, .012), r(x1, b, .012), r(58, b, .012)))
            pc('walld', quad(r(x0, a, 0), r(x1, a, 0), r(x1, a, hh), r(x0, a, hh)), quad(r(e0[0], b, 0), r(x1, b, 0), r(x1, b, hh), r(e0[0], b, hh)), quad(r(e0[0], b, hh), r(x0, b, hh), r(x0, b, SF), r(e0[0], b, SF)), quad(r(x0, a, hh), r(x1, a, hh), r(x1, b, hh), r(x0, b, hh))); pc('dark', quad(r(x1, a, 0), r(x1, b, 0), r(x1, b, hh), r(x1, a, hh)))
            for x in (x0, x0 + .3): pc('walld', quad(r(x, a, hh), r(x, b, hh), r(x, b, 9.), r(x, a, 9.)))
            pc('under', quad(r(e0[0], c0, SF), r(x0, c0, SF), r(x0, b, SF), r(e0[0], b, SF)))
            PE = FRONT[0 if su > 0 else 1][0]; q = np.linspace(sc + 2, ENDC.L, 14); e_ = PE(q, D20 + 1.9 + 16.6, 6.45 + 19 * .30) * [fv, 1, 1]; w_ = e_.copy(); w_[:, 0] = 98. * fv; w_[:, 2] = e_[-1, 2]; e_ = e_[np.abs(e_[:, 1]) < 80.5]; w_ = w_[-len(e_):]; t_ = w_.copy(); t_[:, 2] = CLUB_S; x = e_[0].copy(); x[2] = CLUB_S; pc('walld', quad(e_[0], w_[0], t_[0], x)); pc('concd', grid(np.stack([e_, w_], 1))); pc('walld', grid(np.stack([w_, t_], 1)))      # the walk behind the last row, dark under the boxes
            for x in (71.3, 73.8, 76.9, 80.4): pc('concl', tb(r(x, 51.25, 0), r(x, 51.25, SF), .35, n=12))
            pc('conc', quad(r(x0, 50.05, YL), r(W2, 50.05, YL), r(W2, 50.05, CLUB_S), r(x0, 50.05, CLUB_S)))      # the club concourse's end
    t = np.linspace(0, 2 * PI, 121); pc('concd', ringp(t, [(109.3, 5.02), (136.4, 5.02)]))      # the street-level walk under the rear rows
    return n
FRONT = []
def MIDC_d(v, u):      # metres behind the club tier's front (east side; |v| for the west), far less than nought beyond its ends
    v, u = np.broadcast_arrays(np.asarray(v, float), np.asarray(u, float)); D = (v[..., None] - MIDC.P[::4, 0]) ** 2 + (u[..., None] - MIDC.P[::4, 1]) ** 2; j = D.argmin(-1) * 4; w = np.stack([v, u], -1) - MIDC.P[j]
    d = (w * MIDC.N[j]).sum(-1); t = (w * MIDC.G[j]).sum(-1); return np.where(np.abs(t) > 1.5, -99., d)

def su(C, u): return float(np.interp(u, C.P[:, 1], C.s))
def middle():      # boxes, club tier and the open walk behind it; both wings
    global NODE
    n = 0; L = MIDC.L; ais = [su(MIDC, u) for u in (-88, -76.5, -64, -49, -30.4, -11, 8.4, 28, 47.4, 64.6, 79, 92)]; ais = [a for a in ais if 5 < a < L - 5]
    for fv in (1, -1):
        NODE = 'bowl'; P = Turn(MIDC, fv, 1); s = np.linspace(0, L, 90); face = lambda prof: grid(np.stack([P(s, d, h) for d, h in prof], 1))
        pc('concl', face([(-1.3, CLUB_S), (-1.3, CLUB_S - .35), (-.9, CLUB_S - .35), (-.9, CLUB_S)])); pc('under', face([(-1.2, CLUB_S), (20., CLUB_S)]))
        ribbon(P, s, -1.32, 14.02, 15.3, -fv); pc('concl', face([(-1.32, 15.3), (-1.14, 15.3), (-1.14, 14.4)]))
        P1 = Shift(P, -1.1); _, _, m, *_ = stand(P1, [(1.05, 14.5, True), (1.05, 14.9, True)], [2.4 + 7.7 * k for k in range(int(L / 7.7) + 1) if 2.4 + 7.7 * k < L - 1], (), None, lambda i, s, w: np.full(len(s), AQU), 'tread', half=.45, base=14.4, hb=14.1, nose=False, back=lambda v, u, h: h + .1); n += m
        put('acc_glass', face([(1.1, 14.95), (1.1, 17.2)])); pc('dark', face([(4.4, 14.9), (4.4, 17.2)])); pc('tread', face([(1.0, 14.9), (4.4, 14.9)])); pc('concl', face([(-.0, 17.2), (4.4, 17.2)]))
        for q in np.linspace(0, L, int(L / 3.85) + 1): pc('white', bx(P(q, 1.1, 16.05), .06, .05, 1.15, 0.)); 
        for q in np.linspace(0, L, int(L / 7.7) + 1): pc('wall', grid(np.stack([P(np.full(2, q), np.array([-.9, 4.4]), 14.5), P(np.full(2, q), np.array([1.1, 4.4]), 17.2)], 1)))      # walls between the boxes
        pc('concl', face([(0, 17.2), (0, 18.75), (.14, 18.75), (.14, 17.9)])); P2 = Shift(P, .14)
        _, _, m, *_ = stand(P2, [(.85, 18.0 + .48 * i, True) for i in range(12)], ais, [(a, 4, 9) for a in ais], None, lambda i, s, w: wave_mid(i, s, 2.2 + fv), base=17.9, hb=17.2, back=lambda v, u, h: h + .05, sign='green'); n += m
        yb = 18.0 + .48 * 11; pc('concd', face([(10.3, yb), (14.2, yb)])); pc('walld', face([(14.2, yb), (14.2, 26.4)])); pc('under', face([(11., 26.4), (14.2, 26.4)]))
        for q in np.linspace(2, L - 2, int(L / 7.7)): pc('conc', tb(P(q, 11.9, yb), P(q, 11.9, 26.4), .3, n=8))
        railing(P, .4, L - .4, 10.36, yb, 1.0, 2, 2.6)
        for q in (0., L):      # each end closed from the ground to the top tier
            pc('wall', grid(np.stack([P(np.full(2, q), np.array([-1.3, 14.2]), 7. if q == 0 else 12.), P(np.full(2, q), np.array([-1.3, 14.2]), CLUB_S)], 1)), grid(np.stack([P(np.full(2, q), np.array([10.3, 14.2]), yb), P(np.full(2, q), np.array([10.3, 14.2]), 26.4)], 1)))
    return n
class Shift:      # the same curve, its rows counted from d0 behind it
    def __init__(self, c, d0): self.c, self.d0, self.L = c, d0, c.L
    def __call__(self, s, d, h): return self.c(s, np.asarray(d, float) + self.d0, h)
    def nrm(self, s): return self.c.nrm(s)
    def grow(self, s, d): return self.c.grow(s, d + self.d0)

UPR = [(.8, 27.4 + .58 * i, True) for i in range(42)]
def upper():
    global NODE
    NODE = 'bowl'; n = 0; s0 = UPC.near(83.5, -96.); L = UPC.near(84., 98.); ais = [su(UPC, u) for u in (-88, -76, -63, -49, -30.4, -11, 8.4, 28, 47.4, 64.6, 80, 91)]; ais = [a for a in ais if s0 + 3 < a < L - 3]
    for fv in (1, -1):
        P = Turn(UPC, fv, 1); s = np.linspace(s0, L, 90); face = lambda prof: grid(np.stack([P(s, d, h) for d, h in prof], 1))
        keep = lambda v, u, h: (np.hypot(v, u) < 134.2) & (h < hyp(v, u) - 2.75)
        P3 = Cut(P, s0, L); pc('concl', face([(0, 26.4), (0, 28.1), (.16, 28.1), (.16, 27.3)])); FACES.append(('up', P, s0, L, fv))
        D, H, m, sb, ok = stand(Shift(P3, .16), UPR, [a - s0 for a in ais], [(a - s0, 4, 9) for a in ais[:-1]], keep, lambda i, s, w: wave_up(i, s, 1.1 + 1.9 * fv), base=27.3, hb=26.4, back=lambda v, u, h: hyp(v, u) - .35, sign='green', over=1.1); n += m
        # from outside: the stepped underside of the rows on its raking beams, over the balcony
        for i in range(9, 41):
            for ia, ib in runs(ok[i]):
                q = np.linspace(sb[ia], sb[ib], max(2, int((sb[ib] - sb[ia]) / 3.2) + 1)); X = Shift(P3, .16); a, b, y = D[i], D[i + 1], H[i] - .32; pc('under', grid(np.stack([X(q, a, y - .02), X(q, b, y - .02)], 1))); pc('underd', grid(np.stack([X(q, a + .05, y - .6), X(q, a + .05, y)], 1)))
        for q in np.arange(3.6, L - s0, 7.2):
            m_ = min((a - s0 for a in ais), key=lambda a: abs(a - q)); q = m_ + (2. if q >= m_ else -2.) if abs(q - m_) < 2. else q      # clear of the doorways' passages
            j = min(len(sb) - 2, int(q / (L - s0) * (len(sb) - 1))); t = np.flatnonzero(ok[:, j])
            if len(t) and t[-1] > 9: X = Shift(P3, .16); a, b = X(q, D[6], H[6] - 1.35), X(q, D[t[-1] + 1], H[t[-1]] - .95); pc('under', bm(a, b, .45, 1.1))
        BACK.append((P3, sb, ok, D, H, fv))
        q = P(s, 11.95, 31.15); r = np.hypot(q[:, 0], q[:, 1]); q, r = q[r < 133.2], r[r < 133.2]; pc('dark', grid(np.stack([q, q * np.c_[133.7 / r, 133.7 / r, np.ones(len(r))]], 1)), grid(np.stack([q * [1, 1, 0] + [0, 0, 26.4], q * [1, 1, 0] + [0, 0, 32.]], 1)))      # the plant floor behind the props, in the dark under the rows
    return n
FACES = []; BACK = []
class Cut:      # a stretch of a curve
    def __init__(self, c, a, b): self.c, self.a, self.L = c, a, b - a
    def __call__(self, s, d, h): return self.c(np.asarray(s, float) + self.a, d, h)
    def nrm(self, s): return self.c.nrm(np.asarray(s, float) + self.a)
    def grow(self, s, d): return self.c.grow(np.asarray(s, float) + self.a, d)

def deck():      # the northern stand's upper deck
    global NODE
    NODE = 'bowl'; P = DECK; L = P.L; s = np.linspace(0, L, 40); face = lambda prof: grid(np.stack([P(s, d, h) for d, h in prof], 1)); ais = [L / 2 + v for v in (-24.2, -8.2, 8.2, 24.2)]; edge = [.7, L - .7]
    ribbon(P, s, -.02, 14.65, 15.9, 1); pc('concl', face([(-.02, 14.65), (-.02, 14.2), (.3, 14.2)]), face([(-.02, 15.9), (.16, 15.9), (.16, 15.4)])); pc('under', face([(.3, 14.2), (12., 14.2)]))
    _, H, n, *_ = stand(Shift(P, .16), [(.8, 15.6 + .44 * i, True) for i in range(12)], ais + [(e, 0, 12) for e in edge], [(a, 3, 9) for a in ais], None, lambda i, s, w: np.full(len(s), AQU), 'tread', nose=False, base=15.4, hb=14.2, back=lambda v, u, h: hyp(v, u) - .3, sign='green')
    for q in np.linspace(1.2, L - 1.2, 15): a = P(q, 9.75, H[-1]); pc('concl', bx((a[0], a[1], (H[-1] + hyp(a[0], a[1])) / 2), .14, .12, (hyp(a[0], a[1]) - H[-1]) / 2 - .1))
    return n

# ------------------------------------------------------------------------------------------------ the two ends under the roof: screens and grey panel walls
def panelwall(P, h0, off=.35, step=3.6, col='wall', top=99.):      # a wall along a line on the plan, up to the roof's sheet, in panels with dark joints
    P = np.asarray(P, float)
    for a, b in zip(P[:-1], P[1:]):
        L = np.hypot(*(b - a)); n = max(1, int(round(L / step))); q = a + (b - a) * np.linspace(0, 1, n + 1)[:, None]; t = np.minimum(hyp(q[:, 0], q[:, 1]) - off, top); g = np.stack([np.c_[q, np.full(n + 1, h0)], np.c_[q, t]], 1); pc(col, grid(g))
        d = np.array([*(b - a), 0]) / L; m = np.array([-d[1], d[0], 0.]); m *= -np.sign(m[:2] @ (a + b) / 2)      # joints stand just proud on the pitch's side
        for k in range(n + 1): pc('walld', bm(g[k, 0] + m * .03, g[k, 1] + m * .03, .07, .07))
        for z in np.arange(h0 + 3.4, float(t.min()), 3.4): pc('walld', bm(np.r_[a, z] + m * .03, np.r_[b, z] + m * .03, .07, .07))
def screenbox(a, b, h0, h1, faces):      # a screen house between two points on the plan; faces: (from, to, kind) along it in metres, the front towards the middle
    a, b = np.array([*a, 0.]), np.array([*b, 0.]); L = np.linalg.norm(b - a); d = (b - a) / L; m = np.array([-d[1], d[0], 0.]); m *= -np.sign(m[:2] @ (a + b)[:2]); z = np.array([0, 0, 1.])
    pc('screenb', bx((a + b)[:3] / 2 + z * (h0 + h1) / 2 - m * .8, .7, L / 2 + .35, (h1 - h0) / 2 + .3, math.atan2(m[1], m[0])))
    for x0, x1, kind in faces:
        Q = [a + d * x0 + z * h0 + m * .06, a + d * x1 + z * h0 + m * .06, a + d * x1 + z * h1 + m * .06, a + d * x0 + z * h1 + m * .06]
        if m @ np.cross(Q[1] - Q[0], Q[3] - Q[0]) < 0: Q = [Q[1], Q[0], Q[3], Q[2]]
        if kind == 'screen': put('screen', quad(*Q))
        else: sign(kind, Q)
def ends():
    global NODE
    NODE = 'bowl'
    # the southern screen: one dark face from end to end, 124 m by 10 (stands_057, stands_059), no frames; the match's score once in its middle, the words either side as on it that day
    a, b = (62.2, -113.4), (-62.2, -113.4); W = 124.4; sw = 21.4; pc('screenb', bx((0, -114.1, 16.1), W / 2 - .05, .66, 5.05)); q = lambda x0, x1, o: [(W / 2 - x0, -113.4 + o, 11.), (W / 2 - x1, -113.4 + o, 11.), (W / 2 - x1, -113.4 + o, 21.2), (W / 2 - x0, -113.4 + o, 21.2)]
    face('plain', q(0, W, 0.)); put('screen', quad(*q((W - sw) / 2, (W + sw) / 2, .05)))
    for k, x0, x1 in (('all', .080, 9.6), ('live', .278, 29.), ('live', .722, 29.), ('all', .920, 9.6)): face(k, q(x0 * W - x1 / 2, x0 * W + x1 / 2, .04))
    for x in (-1, 1):      # its two name boards on top of it, a walk with a rail between them and behind (stands_059)
        v0, v1 = (62.4, 33.0) if x > 0 else (-33.0, -62.4); face('strip', [(v0, -113.3, 21.5), (v1, -113.3, 21.5), (v1, -113.3, 22.7), (v0, -113.3, 22.7)]); pc('screenb', bx(((v0 + v1) / 2, -113.6, 22.1), 14.8, .24, .62)); pc('white', bm((v0, -113.28, 21.5), (v1, -113.28, 21.5), .05, .07))
    q = np.linspace(-33, 33, 27); pc('rail', *[bm((-33, -113.6, z), (33, -113.6, z), .06, .06) for z in (22.0, 22.5)], *[bm((v, -113.6, 21.4), (v, -113.6, 22.5), .06, .06) for v in q])
    a = np.radians(np.linspace(-90 - 37, -90 + 37, 33)); pc('dark', grid(np.stack([pol(135.7, a, 14.), pol(135.7, a, ringh(135.7, -.3)(a))], 1))); pc('walld', *[bm(pol(135.6, x, 14.), pol(135.6, x, float(ringh(135.6, -.4)(x))), .12, .12) for x in a])      # the dark back wall far behind it
    s0 = UPC.near(83.5, -96.)
    for fv in (1, -1):
        f = np.array([fv, 1.]); w = np.array(sorted([tuple(UPC(s, .12, 0.)[:2]) for s in np.linspace(0, s0, 5)], key=lambda p: -p[1])) * f; e = MIDC(0., 10.8, 0.)[:2] * f; panelwall(w, 26.4); panelwall([e, (62.6 * fv, -114.8)], 5., top=24.); panelwall([(62.6 * fv, -114.8), (0, -114.8)], 10., top=21.4)
        # the northern corner screen (7 April 2023), the panel wall from the deck round it to the boxes
        A, B = np.array([49., 114.3]) * f, np.array([63.7, 100.5]) * f; screenbox(A, B, 15.0, 25.0, [(0, 20.1, 'screen')]); d = (B - A) / 20.16; m = np.array([-d[1], d[0]]); m *= -np.sign(m @ (A + B)); q = lambda x, z: np.r_[A + d * x + m * .1, z]; Q = [q(0, 25.4), q(20.1, 25.4), q(20.1, 27.9), q(0, 27.9)]
        pc('screenb', quad(*[np.r_[p[:2] - m * .04, p[2] + (.12 if i > 1 else -.2)] for i, p in enumerate(Q)])); sign('head', Q if fv > 0 else [Q[1], Q[0], Q[3], Q[2]])
        D0 = DECK(DECK.L if fv > 0 else 0., np.array([0.1, 11.5]), 0.)[:, :2]; back = m * -1.6; E1 = MIDC(MIDC.L, -1.25, 0.)[:2] * f
        W0, W1 = np.array([51.6, 118.2]) * f, A + back; r_ = lambda a: a / np.hypot(*a) * 127.; X_ = [r_(D0[1]), r_(W0)] + [127. * np.array([math.cos(x), math.sin(x)]) * f for x in np.radians((64., 60.))] + [UPC(UPC.L, .12, 0.)[:2] * f]      # beside the deck the back wall runs on, in the open, to behind the screen: plain panels low down, louvres above, pale posts, a walk with a rail in front of it
        for a_, b_ in zip(X_[:-1], X_[1:]):
            q_ = np.linspace(a_, b_, 4); t_ = hyp(q_[:, 0], q_[:, 1]) - .3; C_a = lambda z: np.c_[q_, np.broadcast_to(z, 4)]; pc('conc', grid(np.stack([C_a(12.), C_a(21.6)], 1))); pc('louvre', grid(np.stack([C_a(21.6), C_a(t_)], 1))); m_ = -a_ / np.hypot(*a_); O = np.r_[m_ * .12, 0]
            pc('concl', *[bm(C_a(14.3)[i] + O, C_a(t_)[i] + O, .24, .2) for i in range(4)], bm(C_a(21.6)[0] + O, C_a(21.6)[-1] + O, .2, .24), bm(C_a(t_ - .35)[0] + O, C_a(t_ - .35)[-1] + O, .3, .5)); pc('walld', *[bm(C_a(z)[0] + O * .4, C_a(z)[-1] + O * .4, .06, .06) for z in np.arange(22.4, float(t_.min()) - .6, .8)])
        F3 = lambda p, z: np.r_[p, z]; n_ = [D0[0], W1, X_[2], X_[1], X_[0], D0[1]]; pc('concd', *[np.array([[F3(n_[0], z), F3(n_[i], z), F3(n_[i + 1], z)]]) for i in range(1, 5) for z in (14.3, 13.9)])
        pc('concl', quad(F3(D0[0], 12.), F3(W1, 12.), F3(W1, 14.5), F3(D0[0], 14.5))); w_ = np.linspace(D0[0], W1, 6); pc('rail', *[bm(F3(D0[0], z), F3(W1, z), .06, .06) for z in (14.95, 15.4)], *[bm(F3(x, 14.4), F3(x, 15.4), .06, .06) for x in w_])
        panelwall([A + back, B + back], 12., top=27.6); panelwall([B + back, E1, MIDC(MIDC.L, 11.05, 0.)[:2] * f], 12., top=26.4); pc('wall', *[quad(np.r_[x, 5.], np.r_[y, 5.], np.r_[y, 12.], np.r_[x, 12.]) for x, y in ((D0[0], A + back), (A + back, B + back), (B + back, E1))])
        s1 = UPC.near(84., 98.); panelwall(np.array(sorted([tuple(UPC(s, .12, 0.)[:2]) for s in np.linspace(s1, UPC.L, 4)], key=lambda p: p[1])) * f, 26.4)
        for s, h0 in ((s1, 26.4), (s0, 26.4)):      # the top tier's two ends, up to the sheet
            q = UPC(np.full(12, s), np.linspace(0.05, 36, 12), 0.)[:, :2]; q = q[np.hypot(q[:, 0], q[:, 1]) < 136.6]; panelwall(q * f, h0)
        # the panels hung at the wing's ends: the All Accor sign over the ribbon, the advertising board above it (their places read off 7 April 2023 and the 2025 final)
        def on(C, d, ang): q = C(C.s, d, 0.)[:, :2] - [-79.7, 25.2]; return C(C.s[np.argmin(np.abs(np.degrees(np.arctan2(q[:, 0], q[:, 1])) - ang))], d, 0.)[:2]
        nall, nbrd = [on(MIDC, -1.9, x) for x in (66.1, 63.1)], [on(UPC, -.7, x) for x in (66.8, 63.6)]
        for (v0, u0), (v1, u1), h0, h1, k in ((*nall, 15.6, 19.2, 'all'), (*nbrd, 27.2, 30.9, 'board'), ((71.6, -91.0), (67.0, -97.6), 14.9, 18.4, 'all'), ((82.4, -97.), (76.4, -104.), 28.2, 31.8, 'board')):
            p0, p1 = np.array([v0, u0]) * f, np.array([v1, u1]) * f; d = (p1 - p0) / np.hypot(*(p1 - p0)); m = np.array([-d[1], d[0]]); m *= -np.sign(m @ (p0 + p1)); r = lambda p, z, o: np.r_[p + m * o, z]
            pc('navy', bx(np.r_[(p0 + p1) / 2 - m * .2, (h0 + h1) / 2], .18, np.hypot(*(p1 - p0)) / 2, (h1 - h0) / 2, math.atan2(m[1], m[0]))); Q = [r(p0, h0 + .1, .02), r(p1, h0 + .1, .02), r(p1, h1 - .1, .02), r(p0, h1 - .1, .02)]
            if np.cross(np.r_[p1 - p0, 0], [0, 0, 1]) @ np.r_[m, 0] < 0: Q = [Q[1], Q[0], Q[3], Q[2]]
            sign(k, Q)
            for t in (.2, .8): p = p0 + (p1 - p0) * t - m * .3; pc('steeld', bm(np.r_[p, h1 - .3], np.r_[p, float(hyp(*p)) - .5], .16, .16))

# ------------------------------------------------------------------------------------------------ the roof
OPEN = [(1, 0, 57.1), (-1, 0, 57.1), (0, 1, 106.), (0, -1, 106.)] + [(x * .704, y * .7102, .704 * 57.1 + .7102 * 84.6) for x in (1, -1) for y in (1, -1)]
RE = 137.5
def rin(t): c, s = np.cos(t), np.sin(t); return np.min([np.where(c * a + s * b > 1e-6, d / np.maximum(c * a + s * b, 1e-6), 1e9) for a, b, d in OPEN], 0)
def inroof(v, u, e=0.): return (np.hypot(v, u) < RE + e) & (np.max([v * a + u * b - d for a, b, d in OPEN], 0) > -e)
K = 5 * math.sqrt(8)      # the sheets' bays: lines v + u and v - u every 14.14 m, squares of 10 m on the corner
# the see-through sheets, darker from above, in their steps round the opening (today's aerial, roof_above_008): bay i along v + u, from-to bays along v - u
CLEAR = {-12: [(-2,1),(3,5)], -11: [(-3,1),(2,6)], -10: [(-4,1),(5,7)], -9: [(-6,0),(6,8)], -8: [(-7,-1)], -7: [(-8,-2)], -6: [(-9,-3)], -5: [(-9,-4)], -4: [(-10,-5)], -3: [(-11,-6)], -2: [(-10,-7)], -1: [(-12,-8)], 0: [(-11,-9)], 1: [(-11,-10),(7,8)], 2: [(-12,-10),(6,9)], 3: [(-11,-10),(5,9)], 4: [(-12,-10),(4,8)], 5: [(-13,-9),(3,7)], 6: [(-12,-8),(2,7)], 7: [(-12,-7),(1,5)], 8: [(-11,-6),(0,4)], 9: [(-10,-5),(-1,3)], 10: [(-9,-3),(-2,1)], 11: [(-8,-4),(-2,0)], 12: [(-6,-5),(-2,-1)]}
def bays():      # the sheets bay by bay, their corners drawn in to the roof's edges
    for clear in (0, 1):
        T_ = []
        for i in range(-14, 14):
            for j in range(-14, 14):
                if any(a <= j < b for a, b in CLEAR.get(i, [])) != bool(clear): continue
                A, B = np.meshgrid(np.linspace(i, i + 1, 7), np.linspace(j, j + 1, 7), indexing='ij'); v, u = (A + B) / 2 * K, (A - B) / 2 * K; ok = inroof(v, u, .02)
                if not ok.any(): continue
                if ok.all(): A, B = A[::2, ::2], B[::2, ::2]; v, u = v[::2, ::2], u[::2, ::2]
                g = np.array([v * a + u * b - d for a, b, d in OPEN]); m = g.argmax(0); o = np.minimum(g.max(0), 0); n_ = np.array([(a, b) for a, b, _ in OPEN])[m]; v, u = v - o * n_[..., 0], u - o * n_[..., 1]; q = np.minimum(1, RE / np.maximum(np.hypot(v, u), 1)); v, u = v * q, u * q
                X = np.stack([v, u, hyp(v, u) + .12], -1); T_.append(np.concatenate([grid(X), uvgrid(np.stack([(v + u) / K, (v - u) / K], -1))], -1))
        T_ = np.concatenate(T_); V, U = T_[..., :3], T_[..., 3:]; big = np.linalg.norm(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]), axis=1) > 1e-3; put('acc_roofc' if clear else 'acc_roof', V[big], U[big])
def roof():
    global NODE
    NODE = 'roof'; cor = sorted([math.atan2(y * b, x * a) for a, b in ((57.1, 84.6), (35.5, 106.)) for x in (1, -1) for y in (1, -1)]); t = np.unique(np.round(np.r_[np.linspace(-PI, PI, 193), cor], 9)); f = np.linspace(0, 1, 9)
    R = rin(t)[:, None] * (1 - f) + RE * f; X = np.stack([R * np.cos(t)[:, None], R * np.sin(t)[:, None]], -1); H = hyp(X[..., 0], X[..., 1]); uv = lambda V: np.stack([(V[..., 0] + V[..., 1]) / K, (V[..., 0] - V[..., 1]) / K], -1)
    bays()
    for m, o in (('acc_soffit', -.14),): V = grid(np.dstack([X, H + o])); put(m, V, uv(V))
    for i in (0, -1): q = np.c_[X[:, i], H[:, i]]; pc('white', grid(np.stack([q + [0, 0, -.45], q + [0, 0, .3]], 1)))      # the gutter edge, inside and out
    NODE = 'nocast_steel'; k = np.arange(-14, 15); pts = np.arange(-15, 16) * K / 2; n = 0
    def ends_(a, b):      # the part of a bay's line that has roof over it
        w = np.linspace(0, 1, 41)[:, None]; q = a + (b - a) * w; ok = inroof(q[:, 0], q[:, 1], .02)
        return [(q[i], q[j - 1]) for i, j in runs(ok) if j - i > 6]
    Z = lambda p, o: np.r_[p, float(hyp(*p)) + o]
    for i in range(-28, 29):
        for g in (1, -1):
            for j in range(-28, 28):      # v + u = i K crossed by v - u = j K
                a, b = (np.array([(i + j) / 2, (i - j) / 2]) * K if g > 0 else np.array([(i + j) / 2, (j - i) / 2]) * K), (np.array([(i + j + 1) / 2, (i - j - 1) / 2]) * K if g > 0 else np.array([(i + j + 1) / 2, (j + 1 - i) / 2]) * K)
                if min(np.hypot(*a), np.hypot(*b)) > RE + 10: continue
                for p, q in ends_(a, b):      # a dark box girder with a light ladder of steel under it (7 April 2023, stands_059)
                    pc('steelk', bm(Z(p, -.55), Z(q, -.55), .34, .75)); L = np.hypot(*(q - p))
                    if L > 9.9:
                        w = [p + (q - p) * t for t in (0, .25, .5, .75, 1)]; w = [x for x in w if inroof(*x, -.9)]
                        pc('steeld', *[tb(Z(x, -2.5), Z(y, -2.5), .12, n=5) for x, y in zip(w[:-1], w[1:])], *[tb(Z(x, -2.5), Z(x, -.9), .08, n=4) for x in w[:4]])
                    if g > 0 and L > 1.5:      # the purlins of the bay beside it, along the other family: two a bay
                        o = np.array([1., 1.]) / math.sqrt(2)
                        for m in (1, 2):
                            for r, w in ends_(p + o * m * K / math.sqrt(2) / 3, q + o * m * K / math.sqrt(2) / 3): pc('steelk', bm(Z(r, -.32), Z(w, -.32), .2, .32))
    edge_truss()
def edge_truss():      # the truss across each end, from wall to wall: its lower chord 1.7 m behind the opening's edge, two legs up from each knot; the shallow ladder along the cut corners (their places off 7 April 2023 and stands_059)
    X = lambda v, u, o: np.array([v, u, float(hyp(v, u)) + o])
    for fu in (1, -1):
        v = np.arange(-11, 12) * 7.1; h = np.minimum(np.interp(np.abs(v), [0, 13.5, 21, 28, 35.5, 45, 54, 78], [20.9, 21.7, 22.6, 23.6, 24.9, 26.6, 28.1, 32.0]), hyp(v, 107.7) - 1.3); B = [np.array([a, 107.7 * fu, b]) for a, b in zip(v, h)]; C = pipe(np.array(B), .24, 8); pc('concl', C)
        for a, b in zip(v, B):
            e = abs(a) < 36
            pc('concl', tb(b, X(a, 106. * fu, -.5) if e else X(a, 107.7 * fu, -.9), .13, n=6), tb(b, X(a + 1.2, 111.2 * fu, -.9), .09, n=5)); 
            if abs(a) < 70: pc('steeld', tb(b, X(a + 7.1, 107.7 * fu, -.9), .08, n=4) if int(round(a / 7.1)) % 2 else tb(b, X(a - 7.1, 107.7 * fu, -.9), .08, n=4))
        a = np.linspace(-35.5, 35.5, 11); pc('concl', pipe(np.array([X(x, 106.1 * fu, -.62) for x in a]), .2, 7))
        for fv in (1, -1):
            q = [np.array([fv * (35.5 + 21.6 * t), fu * (106. - 21.4 * t)]) for t in np.linspace(0, 1, 12)]; A = [X(*x, -.6) for x in q]; D = [X(*x, -2.0) for x in q]; pc('concl', pipe(np.array(A), .16, 6), pipe(np.array(D), .16, 6), *[tb(x, y, .08, n=5) for x, y in zip(A, D)])
TOPX, TOPH = [0, 7, 21, 35, 49, 63, 78, 92, 106, 122, 142.6], [55.6, 55.4, 54.8, 53.4, 51.5, 49, 45.7, 42.2, 38, 32.2, 20.9]
def arches():
    global NODE
    NODE = 'steel_arch'; ub = K * np.arange(-9, 10) ; ut = K * (np.arange(-9, 9) + .5)
    for fv in (1, -1):
        lo = [np.array([[fv * v, u, float(hyp(v, u)) + (.35 if v < 60 else .9)] for u in ub]) for v in (57.1, 71.1)]; top = np.array([[fv * 64.1, u, np.interp(abs(u), TOPX, TOPH)] for u in ut])
        for C in lo:
            for a, b in zip(C[:-1], C[1:]): pc('white', tb(a, b, .36, n=8))
        x = np.linspace(-142.6, 142.6, 43); P = np.c_[np.full(43, fv * 64.1), x, np.interp(np.abs(x), TOPX, TOPH)]; q = np.linspace(-1, 1, 5); P[:, 2] = np.interp(np.abs(x), *smooth(TOPX, TOPH))
        pc('white', pipe(P, .5, 10)); top[:, 2] = np.interp(np.abs(top[:, 1]), *smooth(TOPX, TOPH))
        for i, t in enumerate(top):
            for C in lo:
                for j in (i, i + 1): pc('white', tb(t, C[j], .17, n=6))
        for i in range(len(ub)):
            pc('white', tb(lo[0][i], lo[1][i], .16, n=6))
            if i: pc('white', tb(lo[0][i - 1], lo[1][i], .11, n=5), tb(lo[1][i - 1], lo[0][i], .11, n=5))
        for su_ in (1, -1):      # the chords run together at the arch's foot
            tip = np.array([fv * 64.1, su_ * 142.6, 20.6]); e = [C[-1 if su_ > 0 else 0] for C in lo]
            for p in e: pc('white', tb(p, tip, .36, .3, n=8))
            for t in (.33, .66): a, b, c = e[0] + (tip - e[0]) * t, e[1] + (tip - e[1]) * t, np.array([fv * 64.1, e[0][1] + (tip[1] - e[0][1]) * t, 0]); c[2] = np.interp(abs(c[1]), *smooth(TOPX, TOPH)); pc('white', tb(a, b, .13, n=6), tb(a, c, .13, n=6), tb(b, c, .13, n=6))
            foot(fv, su_)
def smooth(X, Y):
    from scipy.interpolate import PchipInterpolator
    x = np.linspace(X[0], X[-1], 120); return x, PchipInterpolator(X, Y)(x)
def foot(fv, fu):      # the concrete foot (arch_022): two walls leaning back from the street to the arch's shoe, an arched way through between them
    global NODE
    n0, NODE = NODE, 'outside'; f = np.array([fv, fu, 1.]); top, st = 18.4, DROP; m = lambda v, u, h: np.array([v, u, h], float) * f
    for v0, v1, w0, w1 in ((59.0, 61.2, 61.2, 62.7), (66.4, 68.9, 65.5, 67.0)):      # street: v0..v1, top: w0..w1
        A = [m(v0, 157.5, st), m(v1, 157.5, st), m(w1, 146.2, top), m(w0, 146.2, top)]; B = [m(v0, 141.5, st), m(v1, 141.5, st), m(w1, 141.8, top), m(w0, 141.8, top)]
        pc('sand', quad(*A), quad(*B), quad(A[0], B[0], B[3], A[3]), quad(A[1], B[1], B[2], A[2]), quad(A[3], A[2], B[2], B[3]))
        for t in np.linspace(.12, .9, 7): a, b = A[0] + (A[3] - A[0]) * t, A[1] + (A[2] - A[1]) * t; n_ = m(0, .78, .62) / 1; pc('under', bm(a + n_ * .012, b + n_ * .012, .05, .03))      # cast joints
    x = lambda t: 63.95 + 2.45 * np.cos(t); t = np.linspace(0, PI, 13); hh = 11.4 + 2.5 * np.sin(t); sl = lambda h, off=0.: 157.5 - (h - st) / (top - st) * 11.3 - off      # the wall between them, its face following their slope a little behind, over the vault
    V = np.array([m(x(a), sl(h, .9), h) for a, h in zip(t, hh)]); W_ = np.array([m(x(a), 141.6, h) for a, h in zip(t, hh)]); T_ = np.array([m(np.interp(x(a), [61.5, 66.4], [62.6, 65.6]), sl(top, .9), top) for a in t]); pc('sand', grid(np.stack([V, T_], 1)), grid(np.stack([W_, np.array([m(p[0] * fv, 141.6, top) for p in T_])], 1)), quad(m(61.2, 146.2, top), m(67, 146.2, top), m(67, 141.8, top), m(61.2, 141.8, top))); pc('under', grid(np.stack([V, W_], 1)))
    a, b = m(64.1, 142.6, 20.75), m(64.1, 145.7, 19.5); d = (b - a) / np.linalg.norm(b - a); e1 = np.array([1., 0, 0]); e2 = np.cross(d, e1); t = np.linspace(0, 2 * PI, 21); C = lambda p, r: p + r * (np.cos(t)[:, None] * e1 + np.sin(t)[:, None] * e2)      # the shoe: the chords run into a closed drum that lies on the two legs, its end shut by a plate with ribs (arch_022, roof_above_006)
    pc('white', grid(np.stack([C(a - d * 2.4, .46), C(a - d * .2, .92), C(b, .92), C(b + d * .02, .82), C(b - d * .14, .82), C(b - d * .14, 0.)], 1)), *[bx(b - d * .06 + e1 * x, .04, .1, .8 * math.sqrt(1 - (x / .82) ** 2)) for x in (-.4, 0., .4)], bx(m(64.1, 144.4, 18.75), .62, 1.2, .42)); NODE = n0

def rim():      # the rim truss in three chords (arch_024, 006, 008), its props down to the walls, the grey louvres in it
    global NODE
    NODE = 'steel_rim'; N = 120; t = np.arange(N) * 2 * PI / N; s2 = lambda a: np.cos(a) ** 2; rB = lambda a: 137.5 + 1. * (1 - s2(a)); e = lambda a: hyp(RE * np.cos(a), RE * np.sin(a))
    A = pol(137.9, t, e(t) - .1); B = pol(rB(t), t, e(t) - 5.5); th = t + PI / N; C = pol(141.7, th, e(th) + 1.9)
    for i in range(N):
        j = (i + 1) % N; pc('white', tb(A[i], A[j], .22, n=6), tb(B[i], B[j], .27, n=6), tb(C[i], C[j], .24, n=7), tb(B[i] - [0, 0, .7], A[i], .2, n=6), tb(*((B[i], A[j]) if i % 2 else (A[i], B[j])), .15, n=5))
        for P, r in ((A[i], .1), (A[j], .1), (B[i], .14), (B[j], .14)): pc('white', tb(P, C[i], r, n=5))
        if i % 2 == 0: pc('steeld', bm(B[i] - [0, 0, 1.2], B[j] - [0, 0, 1.2], .2, .5)); pc('steeld', bm(B[j] - [0, 0, 1.2], B[(i + 2) % N] - [0, 0, 1.2], .2, .5))
    NODE = 'outside'; q = np.linspace(0, 2 * PI, 241); r0 = 136.9
    pc('louvre', ringp(q, [(r0, lambda a: e(a) - 2.9), (r0, lambda a: e(a) - .3)])); pc('concl', ringp(q, [(r0, lambda a: e(a) - 5.4), (r0, lambda a: e(a) - 2.9)]))
    for a in np.linspace(0, 2 * PI, 241)[:-1]: pc('steeld', bm(pol(r0 + .05, a, e(a) - 5.4), pol(r0 + .05, a, e(a) - .4), .1, .1))
    for k in range(4): pc('louvrel', ringp(q, [(r0 + .02, lambda a: e(a) - .8 - k * .55), (r0 + .16, lambda a: e(a) - .95 - k * .55)]))
    NODE = 'steel_rim'; dl = 2 * PI / N      # the props: from each foot one straight up to the rim, two fanning out to its inner chord, 14.4 m apart (008, backs_064)
    for w in (0, PI):
        for j in range(-5, 6):
            m = w + 2 * j * dl; F_ = pol(130.4, m, 31.2); pc('concl', tb(pol(rB(m), m, e(m) - 5.6), F_, .27, n=7), *[tb(pol(rB(x) - 2.4, x, e(x) - 6.4), F_, .23, n=7) for x in (m - dl * .95, m + dl * .95)]); pc('conc', bx(F_ - [0, 0, .05], .7, .5, .3, m))

# ------------------------------------------------------------------------------------------------ outside
ST = DROP      # street level over the pitch
def outside():
    global NODE
    NODE = 'ring'; q = np.load(os.path.join(HERE, 'work', 'ring.npz'))      # the red brick road round the bowl and the grey strips by it (today's aerial; paving.py laid them on the backdrop's paving)
    for m, n in (('acc_ringr', 'red'), ('acc_ringg', 'grey'), ('acc_ringp', 'fill'), ('acc_ringp', 'edge'), ('acc_ringo', 'orange')): X, Y, Z = np.moveaxis(q[n].astype(float), -1, 0); X = X + .4; Z = Z - 1.85; put(m, np.stack([X * C_ + Z * S_, X * S_ - Z * C_, Y + 5.1], -1), q[n][..., [0, 2]] / 2.)
    for m, n in (('aisle', 'gutter'), ('concd', 'kerbface'), ('sand', 'kerbtop')): X, Y, Z = np.moveaxis(q[n].astype(float), -1, 0); X = X + .4; Z = Z - 1.85; pc(m, np.stack([X * C_ + Z * S_, X * S_ - Z * C_, Y + 5.1], -1))      # the kerb of the street south east (backs_065)
    NODE = 'outside'; full = np.linspace(0, 2 * PI, 241); pc('paver', ringp(full, [(128., ST), (151., ST)]))
    e = lambda a: hyp(RE * np.cos(a), RE * np.sin(a)); top = lambda a: np.minimum(31., e(a) - 5.6); ta = math.asin(62 / 137.)
    for w in (0, PI):      # the grey walls either side of the ends, street to rim
        t = arc(w + ta, w + PI - ta, 137, 1.8); m = t[(np.abs(np.sin(t)) > 0)]; R = 137.
        D = np.degrees(np.minimum(t - w, PI - (t - w))); pc('panel', ringp(t, [(R, ST), (R, top)])); pc('conc', ringp(t, [(R, top), (134.6, top)])); X = lambda d, r, h: pol(r, w + np.radians(np.asarray(d, float)), h)      # one skin of pale lavender-grey panels, upright joints and nothing else (roof_above_006)
        for i, a in enumerate(t[:-1]):
            if i % 2 == 0: pc('walld', bm(pol(R + .02, a, ST), pol(R + .02, a, float(top(a))), .06, .05))
        for d in (40.6, 44.1, 47.6, 51.4, 55.3, 59.8, 64.6, 69.4, 74.2, 79., 84.2): pc('white', *[bx(X(x, R + .14, 12.9), .16, .16, .13) for x in (d, 180 - d)])      # small lamps along the wall
        def recess(d0, d1, h0, h1, col, inn=.35, bars=0, mid=()):      # an opening let into the wall, its sides, frames in it
            q = np.linspace(d0, d1, max(3, int((d1 - d0) * R * PI / 180 / 2.) + 1)); f3 = lambda r, h: X(q, r, h); r = R + .05; pc(col, grid(np.stack([f3(r, h0), f3(r, h1)], 1)))
            for h in (h0, h1, *mid): pc('concl', *[bm(a_, b_, .22, .12) for a_, b_ in zip(f3(R + .1, h)[:-1], f3(R + .1, h)[1:])])
            for x in np.linspace(d0, d1, bars or 2): pc('concl', bm(X(x, R + .1, h0), X(x, R + .1, h1), .1, .2))
        recess(69.5, 110.5, 9.0, 10.8, 'dark', bars=52, mid=(9.9,))      # the two strips of small windows
        for d0, d1 in ((75., 79.), (85.5, 95.), (99.6, 104.8)): recess(d0, d1, ST, 8.5, 'gate', bars=int((d1 - d0) * 1.6) + 1, mid=(6.3, 7.4))      # the glazed doors
        for d0 in (55.2, 111.6): recess(d0, d0 + 13.2, ST, 8.5, 'gate', bars=8); pc('walld', *[bm(X(x, R + .12, ST + .3 * k), X(x + 1.8, R + .12, ST + .3 * k), .05, .05) for x in np.linspace(d0, d0 + 13.2, 8)[:-1] for k in range(1, 11)])      # roller doors under the two canopies (arch_022)
        for d0 in (40.4, 136.9): recess(d0, d0 + 2.7, 9.4, 12.3, 'dark', bars=2)      # the way in from the raised yard
        c = X(110.3 if w else 69.7, R + .4, 11.9); n_ = X(110.3 if w else 69.7, 1., 0.); pc('dark', tb(c - n_ * .5, c + n_ * .5, .9, n=14))      # a round dark drum on it
    for w0, w1, h0, h1, side in ((38.3, 42.3, 28.5, 30.8, ((1, 1), (1, -1), (-1, 1), (-1, -1))), (38.3, 45.4, 20.6, 23.6, ((1, 1), (1, -1), (-1, 1), (-1, -1)))):      # the band windows high beside each ramp (008 the north-east, 006 the south-west)
        for g in side:
            f = np.array([*g, 1.]); q = np.radians(np.linspace(w0, w1, 5)); X = lambda r, h: pol(r, q, h) * f; put('acc_glass', grid(np.stack([X(137.05, h0), X(137.05, h1)], 1)))
            for h in (h0, (h0 + h1) / 2, h1): pc('fins', *[bm(a, b, .12, .14) for a, b in zip(X(137.1, h)[:-1], X(137.1, h)[1:])])
            for a, b in zip(X(137.1, h0), X(137.1, h1)): pc('fins', bm(a, b, .14, .12))
    for w0, w1, h0, h1 in ((45.3, 48.2, 16.7, 20.4), (49.7, 52.4, 22., 25.3)):      # two pairs of white sheets on the southern walls (006)
        for g in (1, -1):
            for a, b in ((w0, (w0 + w1) / 2 - .1), ((w0 + w1) / 2 + .1, w1)): q = np.radians(np.linspace(a, b, 3)); pc('white', grid(np.stack([pol(137.09, q, h0) * [g, -1, 1], pol(137.09, q, h1) * [g, -1, 1]], 1)))
    for f, dc, scul in ((1, .35, True), (-1, 0., True)):      # the two long fronts, the west the east turned round (008, backs_064)
        P = lambda r, u, h: pol(r, np.arcsin(np.clip(np.asarray(u, float) / 137., -1, 1)) + (0 if f > 0 else PI), h); us = lambda a, b, st=1.9: np.linspace(a, b, max(2, int(abs(b - a) / st) + 1)); fc = lambda a, b, prof: grid(np.stack([P(r, us(a, b), h) for r, h in prof], 1))
        # street: ticket boxes, gates and shops under the canopy
        pc('walld', fc(-62, 62, [(131.5, ST), (131.5, 9.6)])); pc('concl', fc(-62, 62, [(131.5, 9.6), (139., 9.6)]))
        for i, u in enumerate(np.arange(-56, 56, 7.)):
            k = i % 4; pc('maroon' if k in (1, 3) else 'door', fc(u, u + 6.2, [(132.6, ST + 2.75), (132.6, ST + 3.75)])); pc('conc', fc(u, u + 6.2, [(131.5, ST + 3.75), (132.6, ST + 3.75)]), fc(u, u + 6.2, [(131.5, ST + 2.75), (132.6, ST + 2.75)]))
            for a, b in ((u + .3, u + 2.8), (u + 3.4, u + 5.9)): pc('gate' if k in (0, 2) else 'glassf', fc(a, b, [(131.75, ST + (.05 if k in (0, 2) else 1.05)), (131.75, ST + 2.5)])); pc('white', *[bm(P(131.8, x, ST), P(131.8, x, ST + 2.55), .09, .09) for x in (a, (a + b) / 2, b)])
            pc('walld', grid(np.stack([P(np.array([131.5, 132.6]), u, ST), P(np.array([131.5, 132.6]), u, ST + 3.75)], 1)))
        # glass between round columns, the ring beam on brackets over it
        put('acc_glass', fc(-46, 46, [(133.4, 9.6), (133.4, 17.6)])); pc('dark', fc(-46, 46, [(130.2, 9.6), (130.2, 17.6)])); pc('conc', fc(-46, 46, [(133.4, 9.7), (130.2, 9.7)]))
        for u in np.arange(-46, 46.1, 2.3): pc('walld', bm(P(133.5, u, 9.6), P(133.5, u, 17.6), .1, .14))
        for u in np.arange(-43.2, 43.3, 14.4): pc('concl', tb(P(137.6, u, ST), P(137.6, u, 18.1), .85, n=14))
        pc('conc', fc(-46.5, 46.5, [(133., 17.9), (138.6, 17.9), (138.6, 19.3), (136.2, 19.3)]))
        for u in np.arange(-45, 45.1, 3.6): a, b = P(133.4, u, 17.3), P(138.2, u, 17.75); pc('conc', bm(a, b, .5, .8))
        for s in (-46.5, 46.5): pc('conc', grid(np.stack([P(np.array([131.5, 138.6]), s, 9.6), P(np.array([131.5, 138.6]), s, 19.3)], 1)))
        # the pale fins, each a blade turned a third of the way out, dark glass behind
        pc('black', fc(-46, 46, [(136.4, 19.3), (136.4, 30.9)]))
        for u in np.arange(-44, 44, 2.2):
            cut = scul and -7.6 < u + 1.1 - (.3 if f > 0 else -3.6) < 7.6; h0 = 21.6 if cut else 19.0; a, b = P(138.9, u, 0), P(137.35, u + 2.1, 0); a2, b2 = P(139.03, u + .04, 0), P(137.48, u + 2.16, 0)
            if f < 0: a, b, a2, b2 = P(138.9, u + 2.16, 0), P(137.35, u + .06, 0), P(139.03, u + 2.12, 0), P(137.48, u, 0)      # both fronts' blades turn to the north (008, backs_064)
            z = lambda p, h: np.array([p[0], p[1], h])
            for h1, h2, c in ((h0, h0 + 2.2, 'fins'), (h0 + 2.2, 30.8, 'fin')):
                for x, y in ((a, b), (a2, b2)): pc(c, quad(z(x, h1), z(y, h1), z(y, h2), z(x, h2)))
                for x, y in ((a, a2), (b, b2)): pc(c, quad(z(x, h1), z(y, h1), z(y, h2), z(x, h2)))
            for h in (h0, 30.8): pc('fin', quad(z(a, h), z(b, h), z(b2, h), z(a2, h)))
            for h in np.arange(h0 + 2.2, 30.5, 1.75): pc('fins', bm(z(a2, h) + (a2 - a) * .1, z(b2, h) + (b2 - b) * .1, .03, .035))
        for h in (19.6, 23.2, 26.8, 30.4): pc('steeld', fc(-46, 46, [(136.6, h - .1), (136.6, h + .1)]))
        # the plant's louvre over the fins, dark brackets along it; beyond them glazed ends
        pc('louvrel', fc(-46, 46, [(136.9, 30.9), (136.9, 33.0)])); pc('concl', fc(-46, 46, [(136.4, 30.9), (138.9, 30.9)]), fc(-62, 62, [(137., 33.), (136.6, 33.), (136.6, 31.2), (129.6, 31.2)]))
        for h in np.arange(31.05, 32.95, .24): pc('louvre', fc(-46, 46, [(136.92, h), (137.0, h - .1)]))
        for u in np.arange(-45, 46, 3.75): pc('walld', bm(P(137.05, u, 31.), P(137.05, u, 33.), .12, .12), bm(P(137.05, u, 33.), P(138.2, u, 32.3), .1, .1), bm(P(138.2, u, 32.3), P(138.2, u, 31.), .1, .1))
        for s in (1, -1):
            a, b = 46. * s, 62. * s; pc('concl', fc(a, b, [(137., 33.), (137., 29.7)]), fc(a, b, [(137., 27.3), (137., 26.6), (131., 26.6)])); pc('glassf', fc(a, b, [(136.75, 29.7), (136.75, 27.3)])); pc('concl', fc(a, b, [(137., 29.7), (136.75, 29.7)]), fc(a, b, [(137., 27.3), (136.75, 27.3)]))
            for u in np.linspace(a, b, 15): pc('white', bm(P(136.85, u, 27.3), P(136.85, u, 29.7), .12, .12))
            for u in np.linspace(a, b, 6): pc('fins', bm(P(137.02, u, 29.7), P(137.02, u, 33.), .05, .04))
            pc('wall', fc(a, b, [(131., 9.6), (131., 26.6)])); pc('concl', grid(np.stack([P(np.array([131., 137.]), b, ST), P(np.array([131., 137.]), b, 31.)], 1)), grid(np.stack([P(np.array([131., 137.]), a, 19.3), P(np.array([131., 137.]), a, 31.)], 1)))
            for h in (12.4, 15.2, 18., 20.8, 23.6): pc('walld', fc(a, b, [(131.04, h - .03), (131.04, h + .03)]))
            for u in (50 * s, 57.5 * s): pc('concl', bm(P(131.4, u, 9.6), P(131.4, u, 18.), .8, .8), bm(P(131.4, u, 17.6), P(136.4, u - 2.6 * s, 26.6), .32, .32), bm(P(131.4, u, 17.6), P(136.4, u + 2.6 * s, 26.6), .32, .32))
            for u in (51.5 * s, 55.5 * s): Q = [P(131.12, u - .9, 20.), P(131.12, u + .9, 20.), P(131.12, u + .9, 21.6), P(131.12, u - .9, 21.6)]; pc('glassf', quad(*Q)); pc('white', *[bm(Q[i], Q[(i + 1) % 4], .1, .1) for i in range(4)])
        # the street canopy, a lattice under pale sheets, on branching columns
        c0, c1 = -53.5, 53.5; hc = lambda r: 9.7 + (r - 139.) / 17. * 1.5 + .25 * np.sin((r - 139.) / 17. * PI); rr = np.linspace(138.8, 156., 6); edge = lambda u: 156. - 5. * (np.abs(u) / 53.5) ** 4; U = us(c0, c1, 2.0); R_ = np.stack([138.8 + (edge(U) - 138.8) * x for x in np.linspace(0, 1, 6)], 1); Q = np.stack([P(R_[:, j], U, hc(R_[:, j])) for j in range(6)], 1)
        put('acc_canopy', grid(Q)); pc('white', pipe(Q[:, -1] - [0, 0, .05], .13, 6)); pc('concl', pipe(Q[:, 0] - [0, 0, .1], .1, 5))
        for j in range(1, 5): pc('steeld', *[bm(p - [0, 0, .2], q - [0, 0, .2], .1, .24) for p, q in zip(Q[::2, j][:-1], Q[::2, j][1:])])
        for i in range(0, len(U), 2): pc('steeld', *[bm(Q[i, j] - [0, 0, .2], Q[i, j + 1] - [0, 0, .2], .1, .24) for j in range(5)])
        for u in np.arange(-50.4, 50.5, 14.4):
            r = 150.; h = hc(r) - 1.9; a = P(r, u, ST); b = P(r, u, h); pc('concl', tb(a, b, .3, .24, n=10))
            for dr, du in ((-3, -2.4), (-3, 2.4), (3, -2.4), (3, 2.4)): pc('concl', tb(b, P(r + dr, u + du, hc(r + dr) - .3), .1, n=5))
        # the name (arch_027): raised letters on a dark mesh screen in a frame, propped off the balcony
        c = 0.35 if f > 0 else -3.2; w = 20.6; r = 138.4; n_ = P(1., c, 0) - P(0, c, 0); n_ = n_ / np.linalg.norm(n_); d = np.array([-n_[1], n_[0], 0]); o = P(r, c, 0) - n_ * 1.2; h0, h1 = 33.6, 42.2; z = np.array([0, 0, 1.])
        put('acc_mesh', quad(o - d * w + z * h0, o + d * w + z * h0, o + d * w + z * h1, o - d * w + z * h1))
        for x in np.linspace(-w, w, 24): pc('navy', bm(o + d * x + z * h0 - n_ * .05, o + d * x + z * h1 - n_ * .05, .09, .09))
        for h in np.linspace(h0, h1, 6): pc('navy', bm(o - d * w + z * h - n_ * .1, o + d * w + z * h - n_ * .1, .09, .09))
        for x in np.linspace(-w, w, 12): pc('walld', bm(o + d * x + z * (h1 - .1), o + d * x - n_ * 1.6 + z * (h1 + .2), .08, .08), bm(o + d * x + z * h0, o + d * x - n_ * 1.4 + z * (h0 - .5), .1, .1), bm(o + d * x + z * (h1 - 1.), o + d * x - n_ * 1.4 + z * (h0 - .5), .08, .08))
        pc('navy', bm(o - d * w + z * (h1 + .15) - n_ * .5, o + d * w + z * (h1 + .15) - n_ * .5, 1., .08))
        letters(o + n_ * .1, d, n_, h0, w)
        coil(P, .3 if f > 0 else -3.6)
def polys(s, wght='Bold'):      # a word's outlines, one em high
    from matplotlib.textpath import TextPath; from matplotlib.font_manager import FontProperties; from fontTools.ttLib import TTFont; from fontTools.varLib.instancer import instantiateVariableFont; from shapely.geometry import Polygon; import tempfile
    p = os.path.join(tempfile.gettempdir(), 'acc_mont_%s.ttf' % wght)
    if not os.path.exists(p): instantiateVariableFont(TTFont(FONT), {'wght': {'Bold': 700, 'SemiBold': 600, 'Medium': 500}[wght]}).save(p)
    out = []; x = 0.
    for ch in s:
        if ch == ' ': x += .3; continue
        tp = TextPath((0, 0), ch, size=1., prop=FontProperties(fname=p)); L = [q for q in tp.to_polygons() if len(q) > 3]; g = None
        area = lambda q: float(np.sum(q[:-1, 0] * q[1:, 1] - q[1:, 0] * q[:-1, 1])); big = np.sign(area(max(L, key=lambda q: abs(area(q))))); from shapely.ops import unary_union
        g = unary_union([Polygon(q).buffer(0) for q in L if area(q) * big > 0]).difference(unary_union([Polygon(q).buffer(0) for q in L if area(q) * big < 0]))
        out.append((ch, x, g)); x += tp.get_extents().x1 + .16
    return out, x - .16
def solid(g, F, depth, col, side=None):      # a flat outline g made solid: F(x, y, z out)
    import shapely
    for q in (g.geoms if hasattr(g, 'geoms') else [g]):
        q = shapely.segmentize(q.simplify(.004), 9.); T_ = [np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(q).geoms]; pc(col, np.array([[F(x, y, depth) for x, y in t] for t in T_]))
        for r in [q.exterior] + list(q.interiors): c = np.array(r.coords); pc(side or col, grid(np.stack([[F(x, y, 0) for x, y in c], [F(x, y, depth) for x, y in c]], 1)))
def letters(o, d, n, h0, w):      # arch_027: ACCOR 4.2 m high from 0.31 of the way along, STADIUM 1.9 m under its right end, the mark on the left
    z = np.array([0, 0, 1.]); full = 2 * w
    def word(s, x0, x1, y, H, wt, sx):
        P, L = polys(s, wt); cap = polys('H', wt)[0][0][2].bounds[3]; k = H / cap; sp = (x1 - x0 - L * k * sx) / max(1, len([c for c in s if c != ' ']) - 1); i = 0
        for ch, x, g in P: solid(g, lambda a, b, e, x=x, i=i: o + d * (x0 + (x + a) * k * sx + sp * i - w) + z * (h0 + y + b * k) + n * (.12 + e), .28, 'white', 'concl'); i += 1
    word('ACCOR', full * .195, full * .944, 3.5, 4.1, 'Bold', 1.22); word('STADIUM', full * .525, full * .944, 1.18, 1.85, 'Bold', 1.12)
    from shapely.geometry import Polygon
    H = 6.2; x0, y0 = full * .035, 1.1; k = lambda P: Polygon([(a * H, b * H) for a, b in P]); F = lambda a, b, e: o + d * (x0 + a - w) + z * (h0 + y0 + b) + n * (.12 + e)
    solid(k([(.30, 1.0), (.37, .93), (.80, .0), (.60, .0), (.44, .36), (.34, .30), (.27, .20), (.24, .24), (.38, .44), (.24, .80), (.25, .92)]).buffer(0), F, .28, 'copperl', 'copper'); solid(k([(.0, .0), (.10, .02), (.19, .10), (.27, .24), (.40, .43), (.30, .42), (.17, .55), (.12, .52), (.05, .34), (.07, .20), (.09, .12)]).buffer(0), F, .28, 'copperl', 'copper')
def coil(P, c0):      # the ring sculpture over each long front's canopy (backs_064, 065, 072): white wire wound both ways round a horseshoe that leans back over two concrete posts, a few small coloured sheets caught in it
    t = np.radians(np.linspace(-32, 212, 241)); ax = np.stack([P(145. - 3.4 * math.sin(a), c0 + 7.2 * math.cos(a), 13.0 + 1.9 * math.sin(a)) for a in t]); g = np.gradient(ax, axis=0); g /= np.linalg.norm(g, axis=1)[:, None]; n = np.cross(g, [0, 0, 1.]); n /= np.linalg.norm(n, axis=1)[:, None]; b = np.cross(g, n); k = np.arange(241)
    W = lambda a, r: ax + (n * np.cos(a)[:, None] + b * np.sin(a)[:, None]) * r; A, B = W(k * 2 * PI / 20, 1.12), W(-k * 2 * PI / 20 + 1., 1.12); pc('white', pipe(A, .045, 4), pipe(B, .045, 4), *[pipe(W(k * 0. + a, 1.1)[::4], .035, 4) for a in np.linspace(0, 2 * PI, 6)[:-1]])
    for i, c in zip(range(14, 226, 17), ('poler', 'blue', 'cap', 'polet', 'white', 'yellow', 'white', 'poleo', 'blue', 'white', 'polet', 'cap', 'poleo')): j = np.arange(i, i + 5); pc(c, grid(np.stack([A[j], A[j] + g[j] * .55], 1)))
    for u in (-5.2, 5.2): a = P(144.6, c0 + u, 10.2); pc('concl', tb(a, a + [0, 0, 1.6], .34, n=10))

def ramps():      # the four round ramp towers (towers_034, arch_022, backs_064)
    global NODE
    for cv, cu, sg in ((132., 86.6, 1), (-132.5, 86.6, -1), (-134., -85.5, 1), (132.5, -86.6, -1)):
        NODE = 'outside'; c = np.array([cv, cu, 0.]); turns = 5; n = 44 * turns; g = math.atan2(-cu, -cv); t = g + sg * np.linspace(0, turns * 2 * PI, n + 1); p = 4.5; h = ST + .15 + np.linspace(0, turns * p, n + 1); q = lambda r, o: c + np.c_[r * np.cos(t), r * np.sin(t), h + o]
        rows = [(9.2, -.45), (9.2, 1.0), (9.32, 1.0), (9.32, 0), (16.95, 0), (16.95, 1.25), (17.1, 1.25), (17.1, -.55), (9.2, -.45)]; cols = ['concl', 'concl', 'concl', 'conc', 'concl', 'concl', 'fin', 'concd']
        for (r0, o0), (r1, o1), c_ in zip(rows[:-1], rows[1:], cols): pc(c_, grid(np.stack([q(r0, o0), q(r1, o1)], 1)))
        for i in range(0, n, 2): a = q(17.13, 0)[i]; pc('rail', bm(a, a + [0, 0, 1.25], .05, .05))      # the parapet's perforated sheets, joint by joint
        for k in range(16): a = 2 * PI * k / 16; r = 15.6; pc('conc', tb(c + [r * math.cos(a), r * math.sin(a), ST], c + [r * math.cos(a), r * math.sin(a), 27.4], .34, n=8))
        ring = np.linspace(0, 2 * PI, 41); w = lambda r, z: c + np.c_[r * np.cos(ring), r * np.sin(ring), np.full(41, float(z))]; surf = lambda *rh: grid(np.stack([w(r, z) for r, z in rh], 1))
        pc('core', surf((7.1, ST), (7.1, 38.6), (6.75, 38.6), (6.75, 35.4), (0, 35.4))); pc('conc', surf((9.2, 27.6), (17.1, 27.6), (17.1, 28.9), (16.95, 28.9), (16.95, 28.05), (9.2, 28.05))); pc('rail', surf((7.13, 35.2), (7.13, 38.3)))
        for a in np.linspace(0, 2 * PI, 25)[:-1]: pc('steeld', bm(c + [7.2 * math.cos(a), 7.2 * math.sin(a), 33.], c + [7.2 * math.cos(a), 7.2 * math.sin(a), 38.6], .1, .1))
        for x in (-2.7, 2.7):      # the plant in its open top (006, 008)
            pc('cap', tb(c + [x, 0, 35.4], c + [x, 0, 37.7], 1.5, n=14)); k_ = np.c_[1.5 * np.cos(ring), 1.5 * np.sin(ring), 0 * ring]; pc('dark', np.stack([np.repeat((c + [x, 0, 37.7])[None], 40, 0), (c + [x, 0, 37.7] + k_)[:-1], (c + [x, 0, 37.7] + k_)[1:]], 1))
        pc('white', bx(c + [0, 3.6, 36.3], 1.5, 1.1, .9))
        d = -np.array([cv, cu]) / math.hypot(cv, cu); m = np.array([-d[1], d[0]]); L_ = math.hypot(cv, cu) - 137.6 - 6.9; t_ = math.atan2(cu, cv); e_ = float(hyp(RE * math.cos(t_), RE * math.sin(t_))) - .2; G = lambda x, y, z: np.r_[c[:2] + d * (6.9 + L_ * x) + m * y, 36.2 + (e_ - 36.2) * x + z]      # the steel walk from it to the roof
        pc('steeld', quad(G(0, -.8, 0), G(1, -.8, 0), G(1, .8, 0), G(0, .8, 0)))
        for y in (-.8, .8):
            pc('white', bm(G(0, y, 0), G(1, y, 0), .16, .2), bm(G(0, y, 1.5), G(1, y, 1.5), .14, .14), *[bm(G(a, y, 0), G(b, y, 1.5), .08, .08) for k in range(8) for a, b in ((k / 8, (k + 1) / 8) if k % 2 else ((k + 1) / 8, k / 8),)], *[bm(G(k / 8, y, 0), G(k / 8, y, 1.5), .08, .08) for k in range(9)])
        put('acc_canopy', surf((7.2, 30.9), (18.4, 32.5))); pc('white', pipe(w(18.4, 32.45)[:-1], .13, 5, True)); NODE = 'nocast_steel'
        for a in np.linspace(0, 2 * PI, 49)[:-1]: pc('steeld', bm(c + [7.2 * math.cos(a), 7.2 * math.sin(a), 30.6], c + [18.35 * math.cos(a), 18.35 * math.sin(a), 32.25], .1, .32))
        for a in np.linspace(0, 2 * PI, 25)[:-1]: pc('steeld', bm(c + [7.2 * math.cos(a), 7.2 * math.sin(a), 30.95], c + [18.35 * math.cos(a), 18.35 * math.sin(a), 32.55], .12, .1))
        for r in (10.0, 12.8, 15.6): pc('steeld', *[bm(a, b, .08, .18) for a, b in zip(w(r, 30.75 + (r - 7.2) / 11.2 * 1.6)[:-1], w(r, 30.75 + (r - 7.2) / 11.2 * 1.6)[1:])])
        for a in np.linspace(0, 2 * PI, 13)[:-1]: pc('concl', tb(c + [14.6 * math.cos(a), 14.6 * math.sin(a), 28.], c + [15.8 * math.cos(a), 15.8 * math.sin(a), 31.8], .12, n=6))
        NODE = 'outside'; d = -np.array([cv, cu]) / math.hypot(cv, cu); m = np.array([-d[1], d[0]]); R = math.hypot(cv, cu)      # a bridge from the ramp to every floor
        for i in range(1, turns + 1):
            z = ST + .15 + p * i; a, b = c[:2] + d * 16.4, c[:2] + d * (R - 136.6); L_ = [np.r_[x + m * y, z] for x, y in ((a, -2.4), (b, -2.4), (b, 2.4), (a, 2.4))]; pc('conc', quad(*L_), quad(*[x - [0, 0, .45] for x in L_]))
            for s in ((0, 1), (3, 2)):
                x, y = L_[s[0]], L_[s[1]]; x = x + (y - x) * .16; pc('concl', quad(x - [0, 0, .45], y - [0, 0, .45], y + [0, 0, 1.25], x + [0, 0, 1.25]))
            pc('dark', quad(*[np.r_[c[:2] + d * (R - 137.06) + m * y, z + h_] for y, h_ in ((-1.9, .02), (1.9, .02), (1.9, 2.5), (-1.9, 2.5))]))
def street():      # beside the arches' feet: yellow canopies; the long pale service building at the northern corners (006, 008)
    global NODE
    NODE = 'outside'
    for fu in (1, -1):
        for fv in (1, -1):
            a0, a1 = (math.radians(54.5), math.radians(68.6)); t = np.linspace(a0, a1, 9); f = np.array([fv, fu, 1.]); q = lambda r, h, t=t: pol(r, t, h) * f; put('acc_yellow', grid(np.stack([q(137.6, 9.4), q(141., 10.4), q(145., 10.7), q(148.6, 10.1)], 1)))
            for r, h in ((137.6, 9.4), (141., 10.4), (145., 10.7), (148.6, 10.1)): pc('white', pipe(q(r, h - .1), .1, 5))
            for a in t[::2]: pc('white', *[bm(pol(r0, a, h0 - .15) * f, pol(r1, a, h1 - .15) * f, .1, .2) for (r0, h0), (r1, h1) in zip(((137.6, 9.4), (141., 10.4), (145., 10.7)), ((141., 10.4), (145., 10.7), (148.6, 10.1)))]); pc('concl', tb(pol(146.6, a, ST) * f, pol(146.6, a, 10.4) * f, .16, n=8))

    # the long pale service building beside each foot, rooflights along it, and the raised yard between it and the wall (006 the two southern, 008 the north-east, the aerial all four)
    for fv, fu, r1 in ((1, 1, 163.5), (-1, 1, 160.), (1, -1, 160.), (-1, -1, 160.)):
        f = np.array([fv, fu, 1.]); q = lambda r, a, h: pol(r, np.radians(a), h) * f; a = np.linspace(43.6, 60.8, 13); r0, top = 149.6, 10.; g = lambda prof, a=a: grid(np.stack([q(r, a, h) for r, h in prof], 1))
        pc('cap', g([(r0, top), (r1, top)])); pc('white', g([(r0, top + .25), (r0 + .3, top + .25), (r0 + .3, top)]), g([(r1 - .3, top), (r1 - .3, top + .25), (r1, top + .25)])); pc('concl', g([(r1, top + .25), (r1, ST + 2.9)]), g([(r0, ST), (r0, top + .25)])); pc('walld', g([(r1 - .25, ST + 2.9), (r1 - .25, ST)])); pc('conc', g([(r1, ST + 2.9), (r1 - .25, ST + 2.9)]))
        for x in (a[0], a[-1]): rr = np.linspace(r0, r1, 3); pc('concl', grid(np.stack([q(rr, x, ST), q(rr, x, top + .25)], 1)))
        for x in a[1:-1]: pc('conc', bm(q(r1 - .2, x, ST), q(r1 - .2, x, ST + 2.9), .3, .3))
        for x in np.linspace(46.4, 58.2, 4):      # the rooflights
            y = np.radians([x - 1.25, x + 1.25]); w = lambda r, h, y=y: pol(r, y, h) * f; m_ = (r0 + r1) / 2 + .8; pc('white', grid(np.stack([w(m_ - 1.7, top), w(m_ - 1.7, top + .8), w(m_ + 1.7, top + .8), w(m_ + 1.7, top)], 1)), *[grid(np.stack([pol(np.array([m_ - 1.7, m_ + 1.7]), y_, top) * f, pol(np.array([m_ - 1.7, m_ + 1.7]), y_, top + .8) * f], 1)) for y_ in y]); pc('sheetd', grid(np.stack([w(m_ - 1.45, top + .83), w(m_ + 1.45, top + .83)], 1)))
        b = np.linspace(40.2, 54.2, 9); pc('conc', g([(136.9, 9.4), (r0, 9.4)], b)); pc('walld', grid(np.stack([q(np.linspace(136.9, r0, 3), 54.2, ST), q(np.linspace(136.9, r0, 3), 54.2, 9.4)], 1)), grid(np.stack([q(np.linspace(136.9, r0, 3), 40.2, ST), q(np.linspace(136.9, r0, 3), 40.2, 9.4)], 1)), g([(r0, ST), (r0, 9.4)], np.linspace(40.2, 43.6, 3)))
        for x0, x1 in ((40.2, 40.2), (54.2, 54.2)): P0, P1 = q(137.2, x0, 9.4), q(149.6, x1, 9.4); pc('rail', *[bm(P0 + [0, 0, z], P1 + [0, 0, z], .06, .06) for z in (.55, 1.05)], *[bm(P0 + (P1 - P0) * k / 6, P0 + (P1 - P0) * k / 6 + [0, 0, 1.05], .05, .05) for k in range(7)])
        k = q(149.6, np.linspace(40.2, 43.6, 4), 9.4); pc('rail', *[bm(x + [0, 0, z], y + [0, 0, z], .06, .06) for x, y in zip(k[:-1], k[1:]) for z in (.55, 1.05)], *[bm(x, x + [0, 0, 1.05], .05, .05) for x in k])

# ------------------------------------------------------------------------------------------------ pitch side: the green out to the stands, the fence all round
def towers():      # the 19 light masts of Olympic Boulevard (backs_065 with its camera solved, backs_072, today's aerial from above and by their shadows): a lattice 31 m high leaning north out from between two concrete frames, a square plate on it, a flat truss through the frames, five rows of eight solar panels along it
    global NODE
    NODE = 'nocast_masts'; q = np.load(os.path.join(HERE, 'work', 'forecourt.npz')); L = lambda x, y, z: np.array([(x + .4) * C_ + (z - 1.85) * S_, (x + .4) * S_ - (z - 1.85) * C_, y + 5.1]); cb, sb = math.cos(math.radians(7.)), math.sin(math.radians(7.))
    for j, (x, z, y) in enumerate(q['masts']):
        F = lambda a, h, n: L(x + a * cb + n * sb, y + h, z + a * sb - n * cb)      # a across, h up from the paving, n along to the north; the plate's middle over nought
        bb = lambda a0, a1, n0, n1, h0, h1: np.concatenate([quad(*[F(*c) for c in f_]) for f_ in (((a0, h1, n0), (a1, h1, n0), (a1, h1, n1), (a0, h1, n1)), ((a0, h0, n0), (a1, h0, n0), (a1, h0, n1), (a0, h0, n1)), ((a0, h0, n0), (a0, h1, n0), (a0, h1, n1), (a0, h0, n1)), ((a1, h0, n0), (a1, h1, n0), (a1, h1, n1), (a1, h0, n1)), ((a0, h0, n0), (a1, h0, n0), (a1, h1, n0), (a0, h1, n0)), ((a0, h0, n1), (a1, h0, n1), (a1, h1, n1), (a0, h1, n1)))])
        for a in (-2.2, 2.2):      # the frames: two posts, a beam on top, a deep one half way, the low way through shut by a dark door
            a0, a1 = a - .45, a + .45; pc('conc', bb(a0, a1, -9.55, -8.45, -.3, 9.6), bb(a0, a1, -5.75, -4.65, -.3, 9.6), bb(a0, a1, -8.45, -5.75, 8.6, 9.6), bb(a0, a1, -8.45, -5.75, 3.1, 5.0), bb(a0, a1, -8.45, -5.75, -.3, .55)); pc('door', bb(a - .1, a + .1, -8.45, -5.75, .55, 3.1))
        w = 1.5; c = [(w * math.cos(k), w * math.sin(k)) for k in np.radians((-30, 90, 210))]; lean = lambda h: -8.6 * (1 - h / 30.6); G = lambda a, h, n: F(a, h, n + lean(h)); hs = (2.6, 7., 11.2, 15., 19.1, 23.5, 28.3)      # a dark column with its ladder, a three-armed star at each level, crossed rods between the arms' ends
        pc('mast', tb(G(0, -.2, 0), G(0, 29.4, 0), .3, n=8), *[tb(G(.42, 6., o), G(.42, 28.6, o), .035, n=4) for o in (-.2, .2)], *[bm(G(.42, h, -.2), G(.42, h, .2), .04, .04) for h in np.arange(6.2, 28.6, .8)])
        for i, h in enumerate(hs):
            for k in range(3):
                (a, n), (d, e) = c[k], c[(k + 1) % 3]; pc('mast', bm(G(0, h, 0), G(a, h, n), .15, .13))
                if i < 6: pc('mast', tb(G(a, h, n), G(d, hs[i + 1], e), .05, n=4), tb(G(d, h, e), G(a, hs[i + 1], n), .05, n=4), tb(G(a, h, n), G(a, hs[i + 1], n), .025, n=3))
        a = [G(x_, 28.45, y_) for x_, y_ in ((-1.3, -1.3), (1.3, -1.3), (1.3, 1.3), (-1.3, 1.3))]; pc('mast', *[bm(a[k], a[(k + 1) % 4], .16, .14) for k in range(4)], *[tb(G(x_ * .3, 28.4, y_ * .3), F(x_, 30.65, y_), .09, n=5) for x_, y_ in ((-1.5, -1.5), (1.5, -1.5), (1.5, 1.5), (-1.5, 1.5))]); pc('steeld', quad(*a))
        t = [F(a, h, n) for h in (30.65, 30.95) for a, n in ((-2.55, -2.55), (2.55, -2.55), (2.55, 2.55), (-2.55, 2.55))]; pc('cap', quad(*t[4:])); pc('sand', quad(*t[:4])); pc('mast', *[quad(t[k], t[(k + 1) % 4], t[(k + 1) % 4 + 4], t[k + 4]) for k in range(4)])
        nb = np.linspace(-14.4, 10.2, 11)      # the truss: four chords, posts and braces
        pc('mast', *[tb(F(a, h, nb[0]), F(a, h, nb[-1]), .13, n=5) for a in (-1.3, 1.3) for h in (6.7, 8.5)], *[bm(F(a, 6.7, n), F(a, 8.5, n), .1, .1) for a in (-1.3, 1.3) for n in nb], *[bm(F(a, 6.7 + 1.8 * (k % 2), nb[k]), F(a, 8.5 - 1.8 * (k % 2), nb[k + 1]), .08, .08) for a in (-1.3, 1.3) for k in range(10)], *[bm(F(-1.3, h, n), F(1.3, h, n), .09, .09) for h in (6.7, 8.5) for n in nb], *[bm(F(-1.3 if k % 2 else 1.3, h, nb[k]), F(1.3 if k % 2 else -1.3, h, nb[k + 1]), .07, .07) for h in (6.7, 8.5) for k in range(10)])
        for r in range(5):      # the panels: each row tipped to the north, its pale back edge behind it
            m = 9.2 - 2.3 * r; P_ = lambda n0, h0, n1, h1: [F(-4.95, h0, n0), F(4.95, h0, n0), F(4.95, h1, n1), F(-4.95, h1, n1)]; pc('navy', quad(*P_(m, 8.95, m - 1.45, 9.95))); pc('cap', quad(*P_(m - 1.45, 9.95, m - 2.2, 9.2))); pc('cap', *[bm(F(a, 8.98, m + .0), F(a, 9.98, m - 1.45), .07, .07) for a in np.linspace(-4.95, 4.95, 9)], bm(F(-4.95, 8.92, m), F(4.95, 8.92, m), .08, .1))
        if j in (15, 17): pc('black', bb(3.6, 3.85, -4.9, -3.2, -.2, 7.7)); pc('poler', bb(3.55, 3.9, -5.4, -4.9, -.2, 9.5))      # the tall sign beside two of them: a black slab, a red blade
        if j == 15: sign('two', [F(3.88, 6.5, -4.4), F(3.88, 6.5, -3.7), F(3.88, 7.4, -3.7), F(3.88, 7.4, -4.4)])
    NODE = 'poles'; g = np.random.default_rng(11); kinds = g.choice(['poleb'] * 60 + ['poleg'] * 9 + ['poler', 'poler', 'poler', 'polet', 'poleo'], len(q['poles']))
    for (x, y, z, h), c in zip(q['poles'], kinds):      # the field of painted poles (backs_065, 072; every foot by its own shadow in today's aerial, the heights by 065, where all their tops lie close to one line)
        r_ = .22; a, b, lo, l1 = L(x, y - .15, z), L(x, y + h, z), L(x, y + 1.3, z), L(x, y + 2.3, z); cap = lambda p: np.array([[p, p + r_ * np.array([math.cos(k * PI / 3), math.sin(k * PI / 3), 0]), p + r_ * np.array([math.cos(k * PI / 3 + PI / 3), math.sin(k * PI / 3 + PI / 3), 0])] for k in range(6)])
        k = g.random() if c == 'poleb' else 1.
        if k < .35: pc('poleg', tube(a, lo, r_, n=6)); pc(c, tube(lo, b, r_, n=6), cap(b))
        elif k < .75: pc(c, tube(a, lo, r_, n=6), tube(l1, b, r_, n=6), cap(b)); pc('poleg', tube(lo, l1, r_, n=6))
        else: pc(c, tube(a, b, r_, n=6), cap(b))
    for i, (x, y, z) in enumerate(q['blocks']):      # the concrete blocks beside the southern mast, two square sockets in each face (backs_065, 072)
        yaw = math.radians(12 + 7 * math.sin(i * 2.3)); p = L(x, y + .48, z); pc('concl', bx(p, .66, .66, .5, yaw)); u_, w_ = np.array([math.cos(yaw), math.sin(yaw), 0]), np.array([-math.sin(yaw), math.cos(yaw), 0])
        for n_ in (w_, -w_): f4 = lambda x0, x1, z0, z1, o: quad(*[p + n_ * (.66 + o) + u_ * k + np.array([0, 0, e]) for k, e in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]); pc('poleg', f4(-.65, .65, -.49, .49, .006)); pc('dark', *[f4(o - .09, o + .09, -.02, .16, .012) for o in (-.24, .24)])
    x, y, z = q['tent']; t = np.linspace(0, 2 * PI, 13); c = L(x, y, z); r_ = lambda r, h: c + np.c_[r * np.cos(t), r * np.sin(t), np.full(13, h)]; pc('steeld', grid(np.stack([r_(5., 3.1), r_(3.4, 4.3), r_(.5, 5.3), r_(0., 5.4)], 1))); pc('white', *[bm(r_(5., 3.15)[k], r_(.4, 5.38)[k], .12, .08) for k in range(0, 12, 2)]); pc('steeld', *[tb(r_(4.6, 0.)[k], r_(4.6, 3.2)[k], .09, n=6) for k in range(0, 12, 2)])      # the low round pavilion among the poles
def fenceline(): return FN.line(721)      # one smooth line round the ground (fence.py)
def pitchside():
    global NODE
    NODE = 'ground'; F = fenceline(); t = np.linspace(0, 2 * PI, 241); g = lambda k, h: np.c_[EW * k * np.cos(t), EL * k * np.sin(t), np.full(241, h)]
    n = np.stack([np.gradient(F[:, 1]), -np.gradient(F[:, 0])], 1); n /= np.linalg.norm(n, axis=1)[:, None]; n *= np.sign((n * F).sum(1))[:, None]; a = np.arctan2(F[:, 1], F[:, 0])
    z = lambda P, h: np.c_[P, np.full(len(P), float(h))]      # the grass out to the fence is the game's own turf (Oval3D._apron_skirt, .3 under the field, 8 m out)
    pc('concd', grid(np.stack([z(F + n * .1, -.004), z(F + n * 8., -.004)], 1)))      # the floor behind the fence, out under the rows
    NODE = 'fence'; H = 1.05; Q = lambda o, h: z(F + n * o, h); 
    pc('navy', grid(np.stack([Q(.0, H), Q(.14, H), Q(.14, -.4)], 1))); pc('navy', grid(np.stack([Q(.0, -.4), Q(.0, H)], 1)))      # plain: the match's own boards stand in front of it
    for i in range(0, 720, 8): p = Q(.16, 0)[i]; pc('steeld', bm(p, p + [0, 0, H], .07, .07))
def uvgrid(Q): a, b, c, d = Q[:-1, :-1], Q[1:, :-1], Q[1:, 1:], Q[:-1, 1:]; return np.stack([np.stack([a, b, c], 2), np.stack([a, c, d], 2)], 2).reshape(-1, 3, 2)

# ------------------------------------------------------------------------------------------------ signs: one picture, every board a part of it
SG, SQ = 1024, {}
def sign_png():
    im = Image.new('RGB', (SG, SG), (12, 17, 46)); d = ImageDraw.Draw(im); y = 0; W_ = (238, 240, 244)
    def cell(name, w, h, x=0, bg=(12, 17, 46)): d.rectangle((x, y, x + w - 1, y + h - 1), fill=bg); SQ[name] = (x + 2, y + 2, x + w - 2, y + h - 2)
    def mid(s, px, cx, cy, wt='Bold', sp=.1, col=W_): L = tlen(s, px, wt, sp); text(d, cx - L / 2, cy, s, px, col, wt, sp)
    cell('card', 170, 256); bird(d, 56, 132, 62); mid('ACCOR', 30, 85, 160); mid('STADIUM', 13, 85, 188, 'SemiBold', .2)
    cell('wide', 620, 256, 180); bird(d, 236, 176, 104); text(d, 364, 112, 'ACCOR', 84, W_, 'Bold', .12); text(d, 366, 172, 'STADIUM', 38, W_, 'SemiBold', .3)
    cell('all', 220, 86, 804); text(d, 822, 42, 'All', 58, W_, 'Bold', .02); mid('ACCOR LIVE', 13, 960, 34, 'SemiBold', .12); mid('LIMITLESS', 13, 960, 52, 'SemiBold', .12); y += 86
    cell('board', 220, 86, 804); bird(d, 826, y + 62, 38); text(d, 872, y + 43, 'ACCOR', 32, W_, 'Bold', .08); y = 262
    cell('strip', 512, 40, 0, (30, 34, 44)); mid('ACCOR STADIUM', 24, 256, y + 20, 'SemiBold', .22); cell('name', 200, 40, 520); text(d, 540, y + 19, 'All', 30, W_, 'Bold', .02); mid('ACCOR LIVE', 9, 660, y + 14, 'SemiBold', .1); mid('LIMITLESS', 9, 660, y + 27, 'SemiBold', .1)
    cell('green', 200, 40, 730, (150, 176, 52)); mid('AISLE', 22, 830, y + 20, 'Bold', .1, (24, 40, 20)); y += 46
    cell('navy', 200, 40, 0); mid('ACCOR', 22, 100, y + 20, 'Bold', .1); cell('members', 700, 34, 210, (172, 171, 166)); mid('ACCOR STADIUM MEMBERSHIP', 22, 560, y + 17, 'SemiBold', .3, (54, 60, 74)); y += 46
    cell('cathy', 700, 34, 0, (120, 124, 128)); mid('CATHY FREEMAN STAND', 24, 350, y + 17, 'SemiBold', .3, (240, 240, 238)); cell('tickets', 200, 40, 710, (112, 34, 46)); mid('Tickets', 24, 810, y + 19, 'SemiBold', .04); y += 46
    cell('strips', 1000, 40, 0, (22, 32, 70)); L_ = tlen('ACCOR STADIUM', 27, 'SemiBold', .16); mid('ACCOR STADIUM', 27, 512, y + 20, 'SemiBold', .16, (200, 208, 222)); bird(d, 512 - L_ / 2 - 26, y + 31, 22, (200, 208, 222)); y += 46
    cell('head', 512, 64, 0, (40, 42, 50)); bird(d, 62, y + 53, 44); e_ = text(d, 116, y + 32, 'ACCOR', 50, (226, 214, 200), 'Bold', .12); text(d, e_ + 6, y + 40, 'STADIUM', 22, (226, 214, 200), 'SemiBold', .16); y += 70
    y -= 70; cell('two', 48, 64, 530, (26, 27, 30)); mid('2', 60, 554, y + 32, 'Bold', 0.); y += 70
    cell('sms', 1000, 24, 0, (214, 190, 40)); mid('SMS SAFETY AND SECURITY', 14, 500, y + 12, 'Bold', .12, (30, 30, 30))
    return png(im)
SIGN_B = sign_png()
FQ = {}
def face_png():      # the great screen: near black, a blue glow across its middle (stands_057); every part has the same ground, so no edge shows
    im = Image.new('RGB', (1024, 768)); g = lambda t: math.exp(-((t - .47) / .15) ** 2); c = lambda t: tuple(int(a + (b - a) * g(t)) for a, b in zip((7, 10, 30), (11, 24, 78))); d = ImageDraw.Draw(im); W_ = (232, 236, 244); H = 352
    for y in range(H): [d.line((0, y0 + y, 1023, y0 + y), fill=c(y / H)) for y0 in (0, H)]
    def mid(s, px, cx, cy, wt='SemiBold', sp=.1): L = tlen(s, px, wt, sp); text(d, cx - L / 2, cy, s, px, W_, wt, sp)
    FQ['live'] = (4, 1, 1004, H - 1); mid('LIVE LIMITLESS', 66, 504, 176, 'Medium', .32); y = H; FQ['all'] = (4, y + 1, 335, y + H - 1); FQ['plain'] = (600, y + 1, 640, y + H - 1)
    text(d, 16, y + 150, 'All', 112, W_, 'Bold', .0); [text(d, 190, y + 122 + 27 * i, w, 20, W_, 'SemiBold', .04) for i, w in enumerate(('ACCOR', 'LIVE', 'LIMITLESS'))]; mid('ALL.COM', 30, 170, y + 244, 'SemiBold', .16)
    y = 2 * H; d.rectangle((0, y, 1023, 767), fill=(14, 22, 52)); L = tlen('ACCOR STADIUM', 30, 'SemiBold', .16); mid('ACCOR STADIUM', 30, 524, y + 25, 'SemiBold', .16); bird(d, 524 - L / 2 - 30, y + 37, 25, W_); FQ['strip'] = (2, y + 5, 1022, y + 46); return png(im)
FACE_B = face_png()
def face(name, Q): x0, y0, x1, y1 = FQ[name]; a, b, c, d = [(x / 1024, y / 768) for x, y in ((x0, y1), (x1, y1), (x1, y0), (x0, y0))]; put('acc_face', quad(*Q), [[a, b, c], [a, c, d]])
def rib_png():      # the ribbon along the middle tier's front, lit in the ground's own colours (stands_050 and 7 April 2023 show it lit end to end, words every 21 m)
    im = Image.new('RGB', (1024, 64), (16, 34, 92)); d = ImageDraw.Draw(im); W_ = (240, 242, 248); e = text(d, 96, 31, 'ACCOR STADIUM', 40, W_, 'Bold', .14); bird(d, 48, 51, 38); e = text(d, 660, 31, 'All', 48, W_, 'Bold', 0.); text(d, e + 14, 31, 'ACCOR LIVE LIMITLESS', 15, W_, 'SemiBold', .1); return png(im)
def ribbon(P, s, d, h0, h1, sg):      # sg: which way the words run along the curve, read from the pitch
    s = np.asarray(s, float); x = np.r_[0, np.cumsum(np.hypot(*np.diff(P(s, d, h0)[:, :2], axis=0).T))]; x = sg * x / 20.5; A = np.stack([np.stack([x, np.ones_like(x)], 1), np.stack([x, 0 * x], 1)], 1); put('acc_rib', grid(np.stack([P(s, d, h0), P(s, d, h1)], 1)), uvgrid(A))
def sign(name, Q): x0, y0, x1, y1 = SQ[name]; a, b, c, d = [(x / SG, y / SG) for x, y in ((x0, y1), (x1, y1), (x1, y0), (x0, y0))]; put('acc_sign', quad(*Q), [[a, b, c], [a, c, d]])
def hung():      # over the doorways, on the top tier's front
    global NODE
    NODE = 'bowl'
    for P, q, d, h0, h1, k in SIGNS:
        A = P(q, d, h0); n = P.nrm(q)[0]; lr = 1 if np.cross(np.r_[(A[1] - A[0])[:2], 0], [0, 0, 1])[:2] @ -n > 0 else -1; i, j = (0, 1) if lr > 0 else (1, 0); up = np.array([0, 0, h1 - h0]); sign(k, [A[i], A[j], A[j] + up, A[i] + up])
    for tag, P, s0, L, fv in FACES:
        def run(name, u, w, h0, h1):
            s = su(UPC, u); q = np.linspace(s - w / 2, s + w / 2, 7); A = P(q, -.03, h0); B = P(q, -.03, h1); x0, y0, x1, y1 = SQ[name]
            if fv < 0: A, B = A[::-1], B[::-1]
            A, B = A[::-1], B[::-1]      # letters read from the pitch
            for i in range(6): a, b = [(x0 + (x1 - x0) * k / 6) / SG for k in (i, i + 1)]; put('acc_sign', quad(A[i], A[i + 1], B[i + 1], B[i]), [[(a, y1 / SG), (b, y1 / SG), (b, y0 / SG)], [(a, y1 / SG), (b, y0 / SG), (a, y0 / SG)]])
        run('members', -56, 26, 26.7, 27.9)
        if fv > 0: run('cathy', 2, 22, 26.7, 27.9); run('sms', 62, 24, 26.5, 27.2)
        else: run('members', 40, 26, 26.7, 27.9)

# ------------------------------------------------------------------------------------------------ lights
def bank(c, aim, nx, ny, w=.62, h=.62, gap=.12):      # floodlights in a frame, their faces to aim
    c = np.asarray(c, float); d = np.asarray(aim, float) - c; d /= np.linalg.norm(d); x = np.cross(d, [0, 0, 1.]); x /= np.linalg.norm(x); y = np.cross(x, d)
    for i in range(nx):
        for j in range(ny):
            o = c + x * (i - (nx - 1) / 2) * (w + gap) + y * (j - (ny - 1) / 2) * (h + gap); q = lambda a, b, e: o + x * a * w / 2 + y * b * h / 2 + d * e
            put('acc_lamp', quad(q(-.88, -.88, .02), q(.88, -.88, .02), q(.88, .88, .02), q(-.88, .88, .02))); b_ = [o - d * .34 + x * a * w * .28 + y * b * h * .28 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f_ = [q(a, b, 0) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            pc('steeld', quad(*b_), *[quad(f_[k], f_[(k + 1) % 4], b_[(k + 1) % 4], b_[k]) for k in range(4)])
def lights():
    global NODE
    NODE = 'nocast_steel'
    for fv in (1, -1):
        for fu in (1, -1):
            f = np.array([fv, fu, 1.]); aim = np.array([-10. * fv, 12. * fu, 0]); z = lambda u, o=0.: float(hyp(57., u)) + o      # the banks, all read off 7 April 2023 (camera solved, the north-east quarter; the others turned round)
            hp = lambda u: 48.7 - (u - 50.7) * .204; pf = lambda v, u, o: np.array([v, u, hp(u) + o]) * f      # the platform under the arch, two rows of six big lamps on it, leaning on its rail
            for u in np.linspace(51.3, 60.9, 6): [bank(pf(62.6, u, o), aim, 1, 1, .9, .9) for o in (2.45, 1.15)]; pc('steeld', tb(pf(63.05, u, 0), pf(63.05, u, 3.0), .06, n=5))
            pc('steeld', quad(pf(62.2, 50.2, 0), pf(64.4, 50.2, 0), pf(64.4, 62., 0), pf(62.2, 62., 0)), quad(pf(62.2, 50.2, -.1), pf(64.4, 50.2, -.1), pf(64.4, 62., -.1), pf(62.2, 62., -.1))); pc('steeld', *[tb(pf(63.05, 50.6, o), pf(63.05, 61.6, o), .05, n=4) for o in (1.15, 2.45)], *[bm(pf(v, 50.2, -.12), pf(v, 62., -.12), .1, .22) for v in (62.2, 64.4)], *[tb(pf(64.35, u, 0), pf(64.35, u, 1.05), .03, n=4) for u in np.linspace(50.3, 61.9, 8)], *[tb(pf(64.35, 50.3, o), pf(64.35, 61.9, o), .03, n=4) for o in (.55, 1.05)])
            for u in (51.5, 56., 60.6): pc('white', tb(pf(62.3, u, -.2), np.array([57.4, u, z(u, .5)]) * f, .09, n=5), tb(pf(64.3, u, -.2), np.array([70.6, u, float(hyp(71.1, u)) + .9]) * f, .09, n=5), tb(pf(64.1, u, 0), np.array([64.1, u, float(np.interp(u, TOPX, TOPH))]) * f, .06, n=4))
            a, b = pf(62.6, 55.5, 0), np.array([57.7, 55.5, z(55.5, .5)]) * f; pc('steeld', *[bm(a + [0, y, 0], b + [0, y, 0], .05, .05) for y in (-.22, .22)], *[bm(a + (b - a) * t + [0, -.22, 0], a + (b - a) * t + [0, .22, 0], .04, .04) for t in np.linspace(.06, .94, 14)])      # the ladder up to it
            for i, u in enumerate(np.linspace(80.9, 94.6, 12)):      # the long bank under the roof's edge, two rows
                c = np.array([56.6, u, z(u)]) * f; [bank(c + [0, 0, o], aim, 1, 1, .85, .85) for o in (-2.3, -3.4)]
                if i % 2 == 0: pc('steeld', tb(c + [fv * .35, 0, -3.5], c + [fv * .35, 0, -.6], .05, n=4))
            pc('steeld', *[bm(np.array([56.95, 80.3, z(80.3, o)]) * f, np.array([56.95, 95.2, z(95.2, o)]) * f, .1, .1) for o in (-2.3, -3.4)])
            for u in (70.9, 67.8, 47.85):      # the clusters of four
                c = np.array([56.5, u, 35. if u > 60 else 37.4]) * f; bank(c, aim, 2, 2, .95 if u > 60 else .62, .95 if u > 60 else .62); pc('steeld', *[tb(c + [fv * .35, y, -1.], np.r_[c[:2] + [fv * .35, y], z(u, -.4)], .05, n=4) for y in (-.55, .55)])
                if u > 60: pc('black', bx(c + [fv * .1, 0, -2.4], .45, .5, .5)); pc('steeld', tb(c + [fv * .35, 0, -2.2], c + [fv * .35, 0, -.9], .05, n=4))
            for u, h in ((52.4, 35.6), (49.6, 35.5), (41.7, 35.5), (40.1, 35.6), (74., 31.9), (76.3, 31.8)): c = np.array([56.5, u, h]) * f; bank(c, aim, 1, 1, .8, .8); pc('steeld', tb(c + [fv * .3, 0, 0], np.r_[c[:2] + [fv * .3, 0], z(u, -.4)], .045, n=4))
        for u in (-28, 0, 28):      # the speakers
            c = np.array([fv * 55.9, u, float(hyp(57., u)) - 1.9]); pc('black', bx(c, .4, .65, .42), bx(c - [0, .8, .1], .32, .12, .3), bx(c + [0, .8, -.1], .32, .12, .3)); pc('steeld', *[tb(c + [0, y, .4], c + [fv * .9, y, 1.7], .05, n=4) for y in (-.5, .5)])
    for fu in (1, -1):
        for v in (-39.5, -10.5, 10.5, 39.5):      # the speakers in their frames
            c = np.array([v, 104.6 * fu + (0 if abs(v) < 20 else .8 * fu), float(hyp(v, 105.)) - 3.0]); pc('black', bx(c, .75, .5, .55), bx(c + [1.5, 0, .1], .45, .4, .45), bx(c - [1.5, 0, -.1], .45, .4, .45))
            for y in (-.7, .7): pc('concl', bm(c + [-3.1, y, .85], c + [3.1, y, .85], .09, .12), *[tb(c + [x, y, .85], c + [x * .8, fu * 1.6, 2.3], .05, n=4) for x in (-2.6, 2.6)])
            pc('concl', *[bm(c + [x, -.7, .85], c + [x, .7, .85], .08, .1) for x in np.linspace(-3.1, 3.1, 7)])

# ------------------------------------------------------------------------------------------------ the pictures on the big surfaces, and out it goes
def roof_png(under=False, n=512, clear=False):      # one bay of the sheets, 10 m: from above dark bars at its edges, fine ribs between; from below nine bright panes a row between dark ribs, three rows (7 April 2023)
    P_, r_ = ((226, 234, 240), (58, 64, 74)) if under else ((92, 109, 128), (68, 82, 98)) if clear else ((127, 143, 161), (112, 127, 145)); im = Image.new('RGB', (n, n), P_); d = ImageDraw.Draw(im); q = 5 if under else 2
    for k in range(9): x = n * k / 9; c = 6 * ((k * 5) % 3 - 1); d.rectangle((x, 0, x + n / 9, n), fill=tuple(v + c for v in P_)); d.rectangle((x - q, 0, x + q, n), fill=r_)
    if under: [d.rectangle((0, n * k / 3 - 9, n, n * k / 3 + 9), fill=r_) for k in (1, 2)]
    else: [d.rectangle((0, n * k / 7 - 1, n, n * k / 7 + 1), fill=(76, 91, 108) if clear else (120, 135, 153)) for k in range(1, 7)]
    w = 12 if under else 9; e = (58, 64, 74) if under else (44, 50, 58)
    for a in (0, n - w): d.rectangle((a, 0, a + w, n), fill=e); d.rectangle((0, a, n, a + w), fill=e)
    return png(im)
def brick_png(c, n=256):      # two metres of small pavers in a running bond, a few tones apart
    im = Image.new('RGB', (n, n), tuple(int(v * .72) for v in c)); d = ImageDraw.Draw(im); g = np.random.default_rng(7)
    for r in range(16):
        for k in range(9): x = k * n / 8 - (r % 2) * n / 16; m = g.uniform(.88, 1.1); [d.rectangle((x + o + 1, r * 16 + 1, x + o + n / 8 - 1, r * 16 + 15), fill=tuple(int(v * m) for v in c)) for o in ((0,) if k < 8 else (0,))]
    return png(im)
def canopy_png(n=128):
    im = Image.new('RGB', (n, n), PAL['canopy']); return png(im)
def mesh_png():
    im = Image.new('RGBA', (64, 64), (20, 34, 54, 0)); d = ImageDraw.Draw(im)
    for k in range(0, 64, 8): d.line((k, 0, k, 64), fill=(20, 34, 54, 235), width=4); d.line((0, k, 64, k), fill=(20, 34, 54, 235), width=4)
    return png(im)
def seat_tmpl():      # the moulded tip-up shell on its bracket: back on +z, away from the pitch
    w = .225; back = [(-w, .40, .13), (w, .40, .13), (w, .70, .215), (w - .06, .80, .24), (-w + .06, .80, .24), (-w, .70, .215)]; m = np.array(back); mid = m.mean(0) + [0, 0, .035]; T_ = [(m[k], m[(k + 1) % 6], mid) for k in range(6)]
    pan = np.array([(-w, .40, .13), (w, .40, .13), (w - .01, .44, -.24), (-w + .01, .44, -.24)]); c = pan.mean(0) - [0, .03, 0]; T_ += [(pan[k], pan[(k + 1) % 4], c) for k in range(4)]; lip = np.array([(-w + .01, .44, -.24), (w - .01, .44, -.24), (w - .02, .385, -.235), (-w + .02, .385, -.235)]); T_ += [(lip[0], lip[1], lip[2]), (lip[0], lip[2], lip[3])]
    b2 = m + [0, -.005, .035]; T_ += [(b2[2], b2[1], b2[0]), (b2[3], b2[2], b2[0]), (b2[4], b2[3], b2[0]), (b2[5], b2[4], b2[0])]; T_ += [(m[2], m[3], b2[3]), (m[2], b2[3], b2[2]), (m[3], m[4], b2[4]), (m[3], b2[4], b2[3]), (m[4], m[5], b2[5]), (m[4], b2[5], b2[4])]
    return np.array(T_, '<f4')
def leg_tmpl():      # one steel bracket under each seat, off the riser behind it
    a = .035; P = lambda x, y, z: (x, y, z); T_ = []
    for x in (-a, a): T_ += [(P(x, .0, .12), P(x, .0, .05), P(x, .40, .02)), (P(x, .0, .12), P(x, .40, .02), P(x, .40, .14))]
    T_ += [(P(-a, 0, .05), P(a, 0, .05), P(a, .40, .02)), (P(-a, 0, .05), P(a, .40, .02), P(-a, .40, .02))]; return np.array(T_, '<f4')
def standing():      # the seats nobody could stand up at, under the roof's own steel, are left out (and one left alone by that)
    from scipy.spatial import cKDTree
    k = list(SEATS); A = np.concatenate([np.concatenate(SEATS[c]) for c in k]); col = np.concatenate([np.full(sum(map(len, SEATS[c])), i) for i, c in enumerate(k)]); p = A[:, [3, 7, 11]].astype(float)
    T_ = np.concatenate([M(v) for (nd, _), q in OBJ.items() if nd in ('nocast_steel', 'steel_rim', 'outside') for v, _ in q]); T_ = T_[T_[..., 1].max(1) > p[:, 1].min()]; c = T_[..., [0, 2]].mean(1); r = np.hypot(*np.moveaxis(T_[..., [0, 2]] - c[:, None], -1, 0)).max(1); n0 = len(p); p = np.concatenate([p + d * A[:, [2, 6, 10]] for d in (0, -.12, .06, .14)]); q = p[:, [0, 2]];      # over the back, the middle and the front of the pan
    near = cKDTree(q).query_ball_point(c, r)
    n = np.array([len(x) for x in near]); t = np.repeat(np.arange(len(T_)), n); i = np.concatenate([np.array(x, int) for x in near if len(x)]); a, b, d = [T_[t][:, j] for j in range(3)]; e = (b[:, 0] - a[:, 0]) * (d[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (d[:, 0] - a[:, 0]); e = np.where(np.abs(e) < 1e-9, 1e-9, e)
    x, z = q[i].T; u = ((x - a[:, 0]) * (d[:, 2] - a[:, 2]) - (z - a[:, 2]) * (d[:, 0] - a[:, 0])) / e; w = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / e; y = a[:, 1] + u * (b[:, 1] - a[:, 1]) + w * (d[:, 1] - a[:, 1]) - p[i, 1]
    ok = np.ones(len(p), bool); ok[i[(u > -.02) & (w > -.02) & (u + w < 1.02) & (y > -.3) & (y < 2.1)]] = False; ok = ok.reshape(-1, n0).all(0); p = p[:n0]; j = np.flatnonzero(ok); m = np.array([len(x) for x in cKDTree(p[j]).query_ball_point(p[j], .98)]); ok[j[m < 2]] = False
    print('left out under the steel', (~ok).sum()); return {c: A[ok & (col == i)] for i, c in enumerate(k)}
PAINT = dict(acc_paint=lambda k: k.paint('acc_paint', rough=.86, tex=pal_png()), acc_roof=lambda k: k.paint('acc_roof', rough=.6, tex=roof_png()), acc_roofc=lambda k: k.paint('acc_roofc', rough=.6, tex=roof_png(clear=True)), acc_ringr=lambda k: k.paint('acc_ringr', rough=.9, tex=brick_png((114, 76, 72))), acc_ringp=lambda k: k.paint('acc_ringp', rough=.9, tex=brick_png(PAL['paver'])), acc_ringo=lambda k: k.paint('acc_ringo', rough=.9, tex=brick_png((138, 98, 78))), acc_ringg=lambda k: k.paint('acc_ringg', rough=.9, tex=brick_png((78, 80, 86))), acc_soffit=lambda k: (k.paint('acc_soffit', rough=.8, tex=roof_png(True)), k.j['materials'][-1].update(doubleSided=False)), acc_rib=lambda k: k.paint('acc_rib', rough=.7, tex=rib_png(), em=.45), acc_face=lambda k: k.paint('acc_face', rough=1., tex=FACE_B, em=.3),
    acc_lamp=lambda k: k.paint('acc_lamp', (206, 212, 216), .3), acc_glass=lambda k: k.paint('acc_glass', (58, 78, 86), .12, .1), acc_canopy=lambda k: k.paint('acc_canopy', PAL['canopy'], .6), acc_yellow=lambda k: k.paint('acc_yellow', PAL['yellow'], .6), acc_mesh=lambda k: k.paint('acc_mesh', (34, 50, 66), .7),
    acc_sign=lambda k: k.paint('acc_sign', rough=.5, tex=SIGN_B), screen=lambda k: k.paint('screen', (16, 18, 24), .3))
if __name__ == '__main__':
    n = dict(lower=lower(), middle=middle(), upper=upper(), deck=deck()); ends(); roof(); arches(); rim(); outside(); ramps(); street(); towers(); pitchside(); hung(); lights()
    k = Kit(os.path.join(HERE, 'model', 'accor.glb'))
    for p in k.prims: p.keep[:] = False
    os.makedirs(OUT, exist_ok=True); tot = {}
    for m in sorted({m for _, m in OBJ}): PAINT[m](k)
    for (nd, m), v in OBJ.items():
        V, U = np.concatenate([a for a, _ in v]), np.concatenate([b for _, b in v])
        if nd == 'bowl': r = np.hypot(V[..., 0], V[..., 1]); V = V * np.stack([np.minimum(1, 136.5 / np.maximum(r, 1)), np.minimum(1, 136.5 / np.maximum(r, 1)), np.ones(r.shape)], -1)      # nothing of the bowl comes out through the round outside wall
        k.add(m, M(V), U, nd); tot[nd, m] = len(V)
    out = os.path.join(OUT, 'accor.glb'); k.save(out); from face_right import fix; fix(out)
    seat_tmpl().tofile(os.path.join(OUT, 'seat_tmpl.bin')); leg_tmpl().tofile(os.path.join(OUT, 'leg_tmpl.bin')); S = standing(); np.concatenate(list(S.values())).astype('<f4').tofile(os.path.join(OUT, 'legs_acc_leg.bin'))
    for c, v in S.items(): v.astype('<f4').tofile(os.path.join(OUT, 'seats_%s.bin' % c)); print(c, len(v))
    print('seats', sum(map(len, S.values()))); print('triangles', sum(tot.values())); print({'/'.join(a): b for a, b in sorted(tot.items(), key=lambda q: -q[1])}); print(os.path.getsize(out) / 1e6, 'MB')
