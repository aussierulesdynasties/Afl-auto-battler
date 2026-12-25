"""Windy Hill, 1990: python polish.py BASE OUT. Reads BASE/windy_hill.glb, writes OUT/windy_hill.glb with OUT/seats_*.bin and OUT/seat_tmpl*.bin.
plan.json: the outlines read off the 1984 aerial through its fitted camera (the first builder's). Metres; x east, y north, z up here.

The posts along the front of the R.S. Reynolds Stand: real, but not where they stood. Photos (Essendon Historical Society; cricket 2 and 3; 1990 match frames) show one slim brown
post a bay standing in the seats, a third of the way back, nothing at the roof's edge. The photo's camera was solved with the 1984 plan: roof edge 12.7 m up, posts 4.8 m in, their feet
3.6 m up, seats from 2.5 to 7.5 m, brick to 9.8 m, sheet above. The A.F. Showers Stand, the Allan T. Hird Stand and the W.H. Cookson Stand rebuilt from their own photos the same way.

After it, in tools/grounds: far_land.py windy_hill -37.7520471 144.9195828 DIR, ikon_park/paint_fit.py and ikon_park/land_colour.py windy_hill IN OUT (once each: its own glb; its backdrop_part1), face_right.py on the glbs, then seat_clear.py --write windy_hill."""
import sys, os, json, math, io
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Polygon, Point
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, beam, box, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); HERE = os.path.dirname(os.path.abspath(__file__))
G = json.load(open(HERE + "/plan.json")); k = Kit(BASE + "/windy_hill.glb"); before = sum(len(p.T) for p in k.prims); TAU = 2 * math.pi
C = np.array(G["c"]); PI = np.array(G["pitch"]); PI = PI[:-1] if np.allclose(PI[0], PI[-1]) else PI
_a = np.arctan2(PI[:, 1] - C[1], PI[:, 0] - C[0]); _r = np.hypot(*(PI - C).T); _o = np.argsort(_a)
def rp(a): return np.interp(a, _a[_o], _r[_o], period=TAU)
def polar(q): q = np.atleast_2d(np.array(q, float))[:, :2]; return np.arctan2(q[:, 1] - C[1], q[:, 0] - C[0]), np.hypot(*(q - C).T)
def off(q): a, r = polar(q); return r - rp(a)                      # how far outside the boundary
def ring(a, o): r = rp(a) + o; return np.array([C[0] + r * math.cos(a), C[1] + r * math.sin(a)])
M = lambda P: np.stack([np.asarray(P)[..., 0], np.asarray(P)[..., 2], -np.asarray(P)[..., 1]], -1)
UP = np.array([0, 0, 1.0]); Q3 = {}; SEATS = {}

# ------------------------------------------------------------------------------------------ what goes: the four stands, the slabs before them, the smeared fence, the pale paving
KEEP = [Polygon(G[n]).buffer(.6) for n in ("club", "nw_bldg", "nb1", "nb2")]
def out_(c):
    q = np.c_[c[:, 0], -c[:, 2]]; a, r = polar(q); d = np.degrees(a) % 360; o = r - rp(a); m = (d > 64.6) & (d < 203.2) & (o > .7)
    return m & np.array([not any(p.contains(Point(x)) for p in KEEP) if t else False for x, t in zip(q, m)])
gone = sum(k.drop(n, "", out_) for n in ("bench_grey", "brick", "concrete", "glass", "roof", "roof_dark", "steel", "steps", "tread", "white"))
def fence_(c): q = np.c_[c[:, 0], -c[:, 2]]; return (np.abs(off(q) - .6) < .35) & (c[:, 1] < 1.05)
gone += k.drop("white", "", fence_)


def png(e): f = io.BytesIO(); Image.fromarray(np.clip(e, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
def noise(w, h, cells, seed):
    r = np.random.default_rng(seed); o = np.zeros((h, w))
    for c in cells:
        g = np.pad(r.random((c, c)), ((0, 1), (0, 1)), "wrap"); x, y = np.arange(w) * c / w, np.arange(h) * c / h; i, j = x.astype(int), y.astype(int); u, v = x - i, (y - j)[:, None]; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        o += (g[j][:, i] * (1 - u) + g[j][:, i + 1] * u) * (1 - v) + (g[j + 1][:, i] * (1 - u) + g[j + 1][:, i + 1] * u) * v
    return o / len(cells)
def asphalt(): a, b = noise(512, 512, (3, 7, 17), 1), noise(512, 512, (90, 200), 2); return png(np.array([112, 110, 106.]) + (a[..., None] - .5) * 46 + (b[..., None] - .5) * 30)
def conc(): a, b = noise(256, 256, (4, 9), 3), noise(256, 256, (40, 90), 4); return png(np.array([150, 146, 137.]) + (a[..., None] - .5) * 44 + (b[..., None] - .5) * 26)
def ribs(c, dark=.72, n=16): x = (np.arange(256) * n / 256) % 1; s = np.where(x < .22, dark, 1.0) * (1 - .06 * np.cos(x * TAU)); return png(np.array(c, float)[None, None] * s[None, :, None] * (1 + (noise(256, 256, (5, 60), 5)[..., None] - .5) * .14))
def words(t, fg, bg): i = Image.new("RGB", (1024, 64), bg); f = ImageFont.truetype("arialbd.ttf", 46); d = ImageDraw.Draw(i); w = d.textlength(t, font=f); d.text(((1024 - w) / 2, 5), t, fill=fg, font=f); b = io.BytesIO(); i.save(b, "PNG"); return b.getvalue()
WHITE = (228, 228, 222)
for n, c, r, x in (("wh_asphalt", (255,) * 3, .97, dict(tex=asphalt())), ("wh_conc", (255,) * 3, .95, dict(tex=conc())), ("wh_roofgrey", (255,) * 3, .9, dict(tex=ribs((158, 160, 158)))), ("wh_roofpale", (255,) * 3, .9, dict(tex=ribs((206, 208, 204), .84))), ("wh_sheet", (255,) * 3, .9, dict(tex=ribs((150, 156, 144)))),
                   ("wh_paling", (255,) * 3, .95, dict(tex=ribs((96, 78, 64), .6, 18))), ("wh_under", (62, 58, 54), .95, {}), ("wh_rsoff", (255,) * 3, .95, dict(tex=ribs((116, 116, 106)))), ("wh_green", (255,) * 3, .97, dict(tex=png(np.array([86, 104, 58.]) + (noise(256, 256, (4, 9), 8)[..., None] - .5) * 26 + (noise(256, 256, (60, 128), 9)[..., None] - .5) * 22))), ("wh_brown", (104, 74, 52), .85, {}), ("wh_edge", (88, 74, 62), .85, {}), ("wh_white", WHITE, .8, {}), ("wh_dark", (40, 42, 44), .95, {}), ("wh_glass", (52, 66, 74), .25, {}), ("wh_pane", (150, 172, 184), .3, {}),
                   ("wh_cream", (206, 198, 172), .9, {}), ("wh_blue", (134, 164, 176), .7, {}), ("wh_soffit", (188, 200, 200), .9, {}), ("wh_pipe", (150, 154, 154), .55, {}), ("wh_grey", (134, 134, 130), .9, {}), ("wh_reyn", (255,) * 3, .8, dict(tex=words("R. S.  REYNOLDS  STAND", WHITE, (84, 76, 70)))),
                   ("wh_hird", (255,) * 3, .9, dict(tex=words("ALLAN T.  HIRD  STAND", WHITE, (134, 134, 130)))), ("wh_cook", (255,) * 3, .9, dict(tex=words("W. H.  COOKSON  STAND", WHITE, (134, 66, 50))))): k.paint(n, c, r, **x)
TILE = dict(brick=3.0, wh_asphalt=9.0, wh_conc=4.0, wh_roofgrey=3.2, wh_roofpale=3.2, wh_sheet=2.4, wh_paling=2.7)


def face(mat, P, out=None, uv=None):
    P = np.asarray(P, float); n = np.cross(P[1] - P[0], P[2] - P[0])
    if np.linalg.norm(n) < 1e-9 and len(P) > 3: n = np.cross(P[2] - P[0], P[3] - P[0])
    if out is not None and n @ np.asarray(out, float) < 0: P = P[::-1]; n = -n; uv = None if uv is None else uv[::-1]
    if uv is None:
        s = TILE.get(mat, 3.0); h = np.array([-n[1], n[0]]) / (np.hypot(n[0], n[1]) + 1e-9); uv = P[:, :2] / s if abs(n[2]) / (np.linalg.norm(n) + 1e-12) > .7 else np.c_[P[:, :2] @ h, P[:, 2]] / s
    uv = np.asarray(uv, float); W = M(P)
    for t in ([0, 1, 2], [0, 2, 3])[:len(P) - 2]: Q3.setdefault(mat, []).append((W[t], uv[t]))
def bar(mat, a, b, w, h=None): k.add(mat, beam(M(a), M(b), w, h), node="wh_new")
def p3(q, z): return np.array([q[0], q[1], z])
def slab(mat, P, z0, z1, under=None, side=None):
    P = [np.asarray(p, float)[:2] for p in P]; m = np.mean(P, 0); f = lambda z, i: z[i] if isinstance(z, (list, tuple)) else z
    for i in range(1, len(P) - 1): face(mat, [p3(P[0], f(z1, 0)), p3(P[i], f(z1, i)), p3(P[i + 1], f(z1, i + 1))], UP); face(under or mat, [p3(P[0], f(z0, 0)), p3(P[i], f(z0, i)), p3(P[i + 1], f(z0, i + 1))], -UP)
    for i in range(len(P)): j = (i + 1) % len(P); a, b = P[i], P[j]; o = np.array([b[1] - a[1], a[0] - b[0]]); o = o if o @ ((a + b) / 2 - m) > 0 else -o; face(side or mat, [p3(a, f(z0, i)), p3(b, f(z0, j)), p3(b, f(z1, j)), p3(a, f(z1, i))], [*o, 0])
def rail(P, h=1.0, mat="wh_white", post=2.4, w=.05, bars=(1.0, .5)):
    P = [np.asarray(p, float) for p in P]
    for a, b in zip(P, P[1:]):
        L = np.linalg.norm(b - a); n = max(1, round(L / post))
        for t in bars: bar(mat, a + UP * h * t, b + UP * h * t, w)
        for i in range(n + 1): q = a + (b - a) * i / n; bar(mat, q, q + UP * h, w)
def plant(col, p0, p1, fwd, gap=.5):
    L = np.linalg.norm(p1 - p0); n = int((L + .01) / gap)
    if n < 1: return
    f = np.array([fwd[0], fwd[1], 0.0]); f /= np.linalg.norm(f); y = np.array([0, 1.0, 0]); z = M(f); x = np.cross(y, z)
    for i in range(n): p = M(p0 + (p1 - p0) * ((i + .5) * gap + (L - n * gap) / 2 + .013) / L + .03 * f); SEATS.setdefault(col, []).append(np.c_[x, y, z, p].ravel())


class Stand:
    """A stand along a front line: P(s, d, z) is s along it, d back from it. s runs from 0 to L; F the front points, U the way back at each."""
    def __init__(self, F, U):
        self.F = np.array(F, float); self.U = np.array(U, float); self.U /= np.linalg.norm(self.U, axis=1)[:, None]; self.s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(self.F, axis=0), axis=1))]; self.L = float(self.s[-1])
    def P(self, s, d, z=0.0):
        q = np.array([np.interp(s, self.s, self.F[:, i]) for i in (0, 1)]); u = np.array([np.interp(s, self.s, self.U[:, i]) for i in (0, 1)]); q = q + u * d; return np.array([q[0], q[1], z])
    def fwd(self, s): return self.P(s, 0) - self.P(s, 1)
    def side(self, s, w): return (self.P(min(self.L, s + .1), 5) - self.P(max(0, s - .1), 5)) * w
    def cuts(self, extra=(), step=2.2, a=None, b=None):
        a, b = 0.0 if a is None else a, self.L if b is None else b; c = sorted({a, b} | {round(x, 4) for x in (*extra, *self.s) if a < x < b}); r = [c[0]]
        for x in c[1:]: n = max(1, round((x - r[-1]) / step)); r += list(np.linspace(r[-1], x, n + 1)[1:])
        return r
    def strip(self, mat, d0, z0, d1, z1, out, a=None, b=None, extra=()):
        """a band along the stand between (d0, z0) and (d1, z1); numbers or functions of s"""
        g = lambda v, s: v(s) if callable(v) else v; c = self.cuts(extra, a=a, b=b)
        T = TILE.get(mat, 3.0)
        for s, t in zip(c, c[1:]):
            q = [(s, g(d0, s), g(z0, s)), (t, g(d0, t), g(z0, t)), (t, g(d1, t), g(z1, t)), (s, g(d1, s), g(z1, s))]; up = abs(q[1][2] - q[2][2]) > abs(q[1][1] - q[2][1]); face(mat, [self.P(*x) for x in q], out if len(out) == 3 else self.fwd((s + t) / 2) * out[0], [(x[0] / T, (-x[2] if up else x[1]) / T) for x in q])
    def deck(self, col, d0, z0, n, tread, rise, aisles, a=None, b=None, back=None, posts=(), pd=None, riser0=None, mat="wh_conc"):
        """n rows, the first tread at z0; seats off the aisles; back(s) stops the rows short; posts: where they stand (s), pd how far back"""
        a, b = 0.0 if a is None else a, self.L if b is None else b; c = self.cuts([x for q in aisles for x in q], a=a, b=b); lim = back or (lambda s: 1e9)
        for i in range(n):
            f, z = d0 + i * tread, z0 + i * rise; run = None
            for s, t in zip(c, c[1:]):
                m = (s + t) / 2
                if f + tread > lim(m) + .05: 
                    if run: plant(col, *run); run = None
                    continue
                zb = z - rise if i or riser0 is None else riser0; fw = self.fwd(m); face(mat, [self.P(s, f, zb), self.P(t, f, zb), self.P(t, f, z), self.P(s, f, z)], fw); face(mat, [self.P(s, f, z), self.P(t, f, z), self.P(t, f + tread, z), self.P(s, f + tread, z)], UP)
                if any(q[0] - .01 < m < q[1] + .01 for q in aisles):
                    if i < n - 1 and f + 2 * tread <= lim(m) + .05: h = tread / 2; e0, e1 = f + h, z + rise / 2; face(mat, [self.P(s, e0, z), self.P(t, e0, z), self.P(t, e0, e1), self.P(s, e0, e1)], fw); face(mat, [self.P(s, e0, e1), self.P(t, e0, e1), self.P(t, f + tread, e1), self.P(s, f + tread, e1)], UP)
                    continue
                lo, hi = s, t
                if any(abs(lo - q[1]) < .01 for q in aisles): lo += .05
                pp = [x for x in posts if s - .3 < x < t + .3] if pd is not None and f - .1 < pd < f + tread + .1 else []
                segs = [(lo, hi)]
                for x in pp: segs = [g for u, v in segs for g in ((u, min(v, x - .35)), (max(u, x + .35), v)) if g[1] - g[0] > .45]
                for u, v in segs: plant(col, self.P(u, f + tread, z), self.P(v, f + tread, z), fw)
    def end(self, mat, s, sg, O, th=.25, cap=None):
        """an upright wall across the stand at s; O: its outline (d, z); sg +1 or -1 the outside; cap: paint for its sloping top"""
        w = self.side(s, 1.0); w /= np.linalg.norm(w)
        for sgn, o in ((sg, -.03), (-sg, th)): Q = [self.P(s, d, z) - w * sg * o for d, z in O]; poly(mat, Q, w * sgn)
        for (d0, z0), (d1, z1) in zip(O, O[1:]):
            A, B = self.P(s, d0, z0) + w * sg * .03, self.P(s, d1, z1) + w * sg * .03; n = np.cross(B - A, w); n = n if n[2] > 0 or abs(n[2]) < 1e-6 and n @ self.fwd(s) > 0 else -n; face(cap or mat, [A, B, B - w * sg * (th + .03), A - w * sg * (th + .03)], n)
def poly(mat, Q, out):
    import shapely
    Q = np.array(Q); o = Q[0]; e = sum(np.cross(Q[i] - o, Q[(i + 1) % len(Q)] - o) for i in range(1, len(Q))); e = e * (1 if e @ np.array(out, float) > 0 else -1) / np.linalg.norm(e); h = np.cross(UP, e); h /= np.linalg.norm(h); v = np.cross(e, h); q2 = np.c_[(Q - o) @ h, (Q - o) @ v]
    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(q2))): e_ = np.array(t.exterior.coords)[:3]; face(mat, [o + h * x + v * y for x, y in e_], out)
def stairs(a, b, w, z0, z1, rails=(1, 1), foot=0.0, mat="wh_conc"):
    """a flight from a up to b (plan points on its middle line), w wide"""
    a, b = np.array(a, float)[:2], np.array(b, float)[:2]; n = max(2, round((z1 - z0) / .18)); d = (b - a) / n; sd = np.array([-d[1], d[0]]); sd *= w / 2 / np.linalg.norm(sd)
    for i in range(n):
        q, z = a + d * i, z0 + (z1 - z0) * (i + 1) / n; q2 = q + d; face(mat, [p3(q - sd, z), p3(q2 - sd, z), p3(q2 + sd, z), p3(q + sd, z)], UP); face(mat, [p3(q - sd, z - (z1 - z0) / n), p3(q + sd, z - (z1 - z0) / n), p3(q + sd, z), p3(q - sd, z)], [*-d, 0])
        for g in (-1, 1): face(mat, [p3(q + sd * g, foot), p3(q2 + sd * g, foot), p3(q2 + sd * g, z), p3(q + sd * g, z)], [*sd * g, 0])
    for g, on in zip((-1, 1), rails):
        if on: rail([p3(a + sd * g * .94, z0 + .1), p3(b + sd * g * .94, z1)], .95, "wh_white")


def tubes(mat, a, b, r, n=8): k.add(mat, tube(M(a), M(b), r, None, n), node="wh_new")
def gaps(S, L, w=.7): return [(x - w, x + w) for x in L]
def between(a, b, cuts):
    """what is left of a..b outside the cuts"""
    r = [(a, b)]
    for c, d in cuts: r = [g for u, v in r for g in ((u, min(v, c)), (max(u, d), v)) if g[1] - g[0] > .05]
    return r
def wall(S, mat, d, z0, z1, a, b, th=.2, cap=None, cuts=()):
    """an upright wall along the stand, both faces and a top"""
    for u, v in between(a, b, cuts):
        S.strip(mat, d, z0, d, z1, (1,), u, v); S.strip(mat, d + th, z0, d + th, z1, (-1,), u, v); S.strip(cap or mat, d, z1, d + th, z1, UP, u, v)
        for s, g in ((u, -1), (v, 1)): face(mat, [S.P(s, d, z0), S.P(s, d + th, z0), S.P(s, d + th, z1), S.P(s, d, z1)], S.side(s, g))
def srail(S, d, z, a, b, cuts=(), h=1.0, mat="wh_white", post=2.4, bars=(1.0, .5)):
    for u, v in between(a, b, cuts): n = max(1, math.ceil((v - u) / 3)); rail([S.P(s, d, z) for s in np.linspace(u, v, n + 1)], h, mat, post, .05, bars)
def fan(S, mat, da, db, z, a=None, b=None, up=UP): S.strip(mat, da, z, db, z, up, a, b)

# ------------------------------------------------------------------------------------------ the R.S. Reynolds Stand
R = Stand([[-41.9, 76.2], [-50, 72.3], [-57.2, 67.3], [-63.4, 61.3], [-68.5, 54.2], [-72.7, 46.1]], [[-11.9, 14.5], [-10.2, 12.2], [-9.6, 11], [-10, 10.8], [-11.5, 11.8], [-13.9, 13.8]])
rb = lambda s: float(np.interp(s, R.s, [18.7, 15.9, 14.6, 14.7, 16.5, 19.6])); L = R.L
AI = [(.05, 1.25)] + [(x - .6, x + .6) for x in R.s[1:-1] + 1.1] + [(L - 1.25, L - .05)]; DW, ZG = 1.02, 2.5
T0 = 2.3
for i in range(6): d, z = -3.6 + .77 * i, .28 * (i + 1); R.strip("wh_conc", d, z - .28 if i else -.1, d, z, (1,), T0); fan(R, "wh_conc", d, d + .77, z, T0)      # the standing steps before it (1984 aerial, 1990 frames)
for s, g in ((T0, -1), (L, 1)): poly("wh_conc", [R.P(s, d, z) for i in range(6) for d, z in ((-3.6 + .77 * i, .28 * i), (-3.6 + .77 * i, .28 * i + .28))] + [R.P(s, 1.02, 1.68), R.P(s, 1.02, 0)], R.side(s, g))
srail(R, -.45, 1.4, T0 + .2, L - .3, [(x[0] - .5, x[1] + .5) for x in AI], mat="wh_pipe")
wall(R, "wh_conc", DW, 0, ZG + 1.0, 0, L, .18, cuts=AI[1:])                                          # the low grey wall at the front (1990)
for a, b in AI[1:]: m = (a + b) / 2; stairs(R.P(m, -.52), R.P(m, DW + .2), b - a - .02, 1.12, ZG, foot=.8); fan(R, "wh_conc", DW + .15, DW + .25, ZG, a, b)
fan(R, "wh_conc", DW, 2.5, ZG)
NR, TR, RR = 14, .82, .385; ZT = ZG + (NR - 1) * RR; DT = 2.5 + NR * TR
R.deck("seat_wh_bench_dark", 2.5, ZG, NR, TR, RR, AI, back=lambda s: rb(s) - .3, posts=R.s, pd=4.84, riser0=ZG)
R.strip("wh_conc", DT, ZT, lambda s: max(DT, rb(s) - .2), ZT, UP)
R.strip("brick", lambda s: rb(s) - .2, ZT - 1.2, lambda s: rb(s) - .2, 9.8, (1,)); R.strip("wh_sheet", lambda s: rb(s) - .2, 9.8, lambda s: rb(s) - .2, 12.1, (1,))
R.strip("brick", lambda s: rb(s), 0, lambda s: rb(s), 9.8, (-1,)); R.strip("wh_sheet", lambda s: rb(s), 9.8, lambda s: rb(s), 12.1, (-1,))
def rake(d): return ZG + 1.05 if d < 2.5 else min(ZT, ZG + (d - 2.5) / TR * RR) + 1.05
O = [(DW, 0), (DW, rake(1)), (2.5, rake(2.5)), (DT - TR, ZT + 1.05)]
R.end("brick", 0, -1, O + [(rb(0), ZT + 1.05), (rb(0), 0)], cap="wh_conc"); R.end("brick", L, 1, O + [(rb(L), ZT + 1.05), (rb(L), 0)], cap="wh_conc")
for s, g in ((L, 1),):                                                                   # above the raking ends: open strip, then sheet up to the roof, on posts
    q = [(4.84, 9.7), (rb(s), 9.7), (rb(s), 12.05), (4.84, 12.4)]
    for o, gg in ((0, g), (.08, -g)): poly("wh_sheet", [R.P(s, d, z) - R.side(s, g) * 5 * o for d, z in q], R.side(s, gg))
    bar("wh_edge", R.P(s, 4.84, 9.7), R.P(s, rb(s), 9.7), .12)
    for d in (9.6, 14.2): bar("wh_brown", R.P(s, d, rake(d)), R.P(s, d, 9.7), .14)
ZF, ZB = 12.66, 12.05
zr = lambda s, d: ZF + (ZB - ZF) * d / rb(s)
dn = lambda s: rb(s) + .5
R.strip("wh_roofgrey", 0, ZF + .3, dn, lambda s: zr(s, dn(s)) + .3, UP); R.strip("wh_rsoff", 0, ZF, dn, lambda s: zr(s, dn(s)), -UP); R.strip("wh_edge", 0, ZF - .05, 0, ZF + .34, (1,)); R.strip("wh_edge", dn, ZB - .1, dn, ZB + .32, (-1,))
for s, g in ((0, -1), (L, 1)): face("wh_edge", [R.P(s, 0, ZF - .05), R.P(s, dn(s), ZB - .05), R.P(s, dn(s), ZB + .32), R.P(s, 0, ZF + .34)], R.side(s, g))
for s in R.s:
    s_ = min(max(s, .15), L - .15); bar("wh_under", R.P(s_, .3, ZF - .16), R.P(s_, 4.84, zr(s, 4.84) - .28), .18, .34); bar("wh_under", R.P(s_, 4.84, zr(s, 4.84) - .28), R.P(s_, rb(s), zr(s, rb(s)) - .25), .2, .5)
    f = ZG + math.floor((4.84 - 2.5) / TR) * RR; tubes("wh_brown", R.P(s_, 4.84, f), R.P(s_, 4.84, zr(s, 4.84) - .4), .085)
for s in R.s[1:-1]: a, b = R.P(s, .4, zr(s, .4) + .34), R.P(s, rb(s), zr(s, rb(s)) + .34); bar("wh_roofpale", a, b, .4, .08)      # the pale strips over the frames (1984 aerial)
for d in (1.6, 3.3, 6.6, 8.6, 10.6, 12.6):
    c = R.cuts(step=4)
    for s, t in zip(c, c[1:]): bar("wh_under", R.P(s, d, zr(s, d) - .08), R.P(t, d, zr(t, d) - .08), .09, .16)
sm = L * .60; a, b = R.P(sm - 4, -.03, 0), R.P(sm + 4, -.03, 0); fw = R.fwd(sm); up = 1 if np.cross(fw, UP)[:2] @ (b - a)[:2] < 0 else -1; a, b = (a, b) if up > 0 else (b, a)
def sign(mat, a, b, z0, z1, fw): h = np.cross(UP, fw); a, b = (a, b) if (b - a) @ h > 0 else (b, a); face(mat, [[*a[:2], z0], [*b[:2], z0], [*b[:2], z1], [*a[:2], z1]], fw, [(0, 1), (1, 1), (1, 0), (0, 0)])
for q, (s, t) in enumerate(((R.s[2] - 4.0, R.s[2] + 4.0),)):
    a, b = R.P(s, -.12, 0), R.P(t, -.12, 0); w = R.fwd((s + t) / 2); sign("wh_reyn", a, b, ZF - .02, ZF + .44, w / np.linalg.norm(w))
# the lower roof behind it and behind the Hird Stand (1984 aerial)
for P, z in (([[-62.8, 104.4], [-47.4, 111.7], [-38.5, 102.1], [-53.7, 91.2]], 8.6), ([[-47.3, 111.8], [-20.8, 119.6], [-19.6, 105.4], [-38.5, 102.1]], 8.6)): slab("brick", P, 0, z - .3); slab("wh_roofgrey", P, z - .3, z, side="wh_edge")

# ------------------------------------------------------------------------------------------ the Allan T. Hird Stand
# front line = under the roof's edge. Read through the solved photo: roof corner (-44.8, 81.6) 12.2 m up; deck front 2 m behind the roof edge, 6.5 to 7.4 up (that photo and cricket 3 together); lower wall 3.1 m up, starting 4 m along from the Reynolds side
H = Stand([[-44.8, 81.6], [-36.3, 86.5], [-21.5, 91.3], [-17.5, 93.3]], [[-7.0, 12], [-4.7, 12.4], [-3.2, 12.4], [-2.5, 11.8]]); L = H.L; HB = 12.2; ZHF, ZHB = 12.25, 11.75; S0, S1 = .1, L - 1.6; Z6 = 6.5; FD = 2.0
AH = [(S0 + .05, S0 + 1.15), (L * .36 - .55, L * .36 + .55), (L * .68 - .55, L * .68 + .55), (S1 - 1.15, S1 - .05)]
lw = Stand([[-37.8, 75.1], [-30.6, 77.4], [-16.1, 82.3]], [[0, 1], [0, 1], [0, 1]]); LQ = np.array([[-37.8, 75.1], [-30.6, 77.4], [-16.1, 82.3]])      # the lower deck's front wall (1984 aerial)
def hs(q):                                                                                       # where a plan point sits: s along the stand, d back from its front
    A = np.array([[*H.P(x, 0)[:2], *H.P(x, 1)[:2]] for x in np.linspace(-0.0, L, 400)]); u = A[:, 2:] - A[:, :2]; w = np.asarray(q)[:2] - A[:, :2]; i = np.argmin(abs(w[:, 0] * u[:, 1] - w[:, 1] * u[:, 0])); return float(np.linspace(0, L, 400)[i]), float((w[i] * u[i]).sum())
fr = np.array([hs(q) for q in (LQ[0] + (LQ[1] - LQ[0]) * t for t in (0, .5, 1))] + [hs(LQ[1] + (LQ[2] - LQ[1]) * t) for t in (.25, .5, .75, 1)]); dl = lambda x: float(np.interp(x, fr[:, 0], fr[:, 1])); a0, a1 = fr[0, 0], min(S1 + .8, fr[-1, 0])
NL, TL, RL, ZL = 7, .88, .36, 2.2; D0 = -3.3; AL = [(a0 + .05, a0 + 1.15), (L * .5 - .55, L * .5 + .55), (a1 - 1.15, a1 - .05)]; GD = FD + 1.7; ZG_ = ZL + (NL - 1) * RL
H.strip("wh_conc", dl, -.1, dl, ZL + .9, (1,), a0, a1); H.strip("wh_conc", lambda x: dl(x) + .2, ZL, lambda x: dl(x) + .2, ZL + .9, (-1,), a0, a1); H.strip("wh_conc", dl, ZL + .9, lambda x: dl(x) + .2, ZL + .9, UP, a0, a1)
H.strip("wh_conc", dl, ZL, D0, ZL, UP, a0, a1); H.deck("seat_wh_bench_dark", D0, ZL, NL, TL, RL, AL, a=a0, b=a1, riser0=ZL); H.strip("wh_conc", D0 + NL * TL, ZG_, GD, ZG_, UP, a0, a1)
n = 9; P_ = [H.P(x, dl(x) + .1, ZL + .9) for x in np.linspace(a0, a1, n)]; rail(P_, .35, "wh_white", 2.4, .05, (1.0,))
for x, g in ((a0, -1), (a1, 1)):
    d = dl(x); u = d + 4.6 if g < 0 else d; O = [(u, -.1), (u, ZL + (.95 if g > 0 else 0))] + ([(d + 6.0, ZL), (d + 6.0, ZL + .95)] if g < 0 else []) + [(D0 + .3, ZL + 1.05), (D0 + NL * TL, ZG_ + 1.05), (GD, ZG_ + 1.05), (GD, -.1)]
    if g < 0: H.end("wh_conc", x, g, [(d, -.1), (d, ZL + .9), (d + 4.5, ZL + .9), (d + 4.5, -.1)], .2)
    H.end("wh_conc", x, g, O, .2)
d = dl(a0); w0 = H.side(a0, -1); w0 /= np.linalg.norm(w0); q0, q1 = H.P(a0, d + .3) + w0 * .7, H.P(a0, d + 4.6) + w0 * .7; stairs(q0, q1, 1.25, 0, ZL); q2 = H.P(a0, d + 6.0) + w0 * .7; v2 = w0[:2] * .65      # the flight up to it from the way in beside the Reynolds Stand
slab("wh_conc", [q1[:2] - v2, q1[:2] + v2, q2[:2] + v2, q2[:2] - v2], 0, ZL); rail([p3(q1[:2] + v2 * .9, ZL), p3(q2[:2] + v2 * .9, ZL), p3(q2[:2] - v2 * .9, ZL)], .95)
H.strip("wh_conc", GD, 0, GD, Z6, (1,), 0, a0); face("wh_dark", [H.P(.5, GD - .03, 0), H.P(a0 - .5, GD - .03, 0), H.P(a0 - .5, GD - .03, 2.3), H.P(.5, GD - .03, 2.3)], H.fwd(1))
H.strip("wh_dark", GD, ZG_, GD, Z6, (1,), a0); H.strip("wh_glass", GD - .05, ZG_ + .35, GD - .05, Z6 - .3, (1,), a0); H.strip("wh_white", GD - .07, ZG_ + .3, GD - .07, ZG_ + .45, (1,), a0); H.strip("wh_white", GD - .07, Z6 - .4, GD - .07, Z6 - .25, (1,), a0); H.strip("wh_white", GD - .07, ZG_ + 1.25, GD - .07, ZG_ + 1.33, (1,), a0)
for x in np.linspace(a0 + .1, L - .1, 13): bar("wh_white", H.P(x, GD - .08, ZG_), H.P(x, GD - .08, Z6 - .05), .09)
ZP = Z6 + .92; H.strip("wh_grey", FD - .42, Z6, FD - .42, ZP, (1,), S0, S1); H.strip("wh_grey", FD - .2, Z6 + .1, FD - .2, ZP, (-1,), S0, S1); H.strip("wh_grey", FD - .42, ZP, FD - .2, ZP, UP, S0, S1); H.strip("wh_under", FD - .42, Z6, GD, Z6, -UP)
a, b = H.P(L * .5 - 3.6, FD - .5), H.P(L * .5 + 3.6, FD - .5); w = H.fwd(L * .5); a[2] = b[2] = 0; sign("wh_hird", a, b, Z6 + .22, Z6 + .67, w / np.linalg.norm(w))
fan(H, "wh_conc", FD - .3, FD + .9, Z6 + .02, S0, S1); H.deck("seat_wh_bench_dark", FD + .9, Z6 + .02, 8, .82, .36, AH, a=S0, b=S1, riser0=Z6 + .02); ZU = Z6 + .02 + 7 * .36; DU = FD + .9 + 8 * .82; fan(H, "wh_conc", DU, HB - .2, ZU)
H.strip("wh_dark", DU + 1.2, ZU, DU + 1.2, ZU + .5, (1,)); H.strip("wh_glass", DU + 1.2, ZU + .5, DU + 1.2, 11.9, (1,))
for x in np.linspace(.05, L - .05, 13): bar("wh_edge", H.P(x, DU + 1.17, ZU), H.P(x, DU + 1.17, 11.95), .1)
for x, g in ((S0, -1), (S1, 1)): H.end("wh_grey", x, g, [(FD - .42, Z6), (FD - .42, ZP), (FD + .9, ZP), (DU, ZU + 1.05), (HB, ZU + 1.05), (HB, 0), (GD, 0), (GD, Z6)], .22); poly("wh_glass", [H.P(x, d, z) for d, z in ((DU + 1.2, ZU + 1.05), (HB, ZU + 1.05), (HB, 11.7), (DU + 1.2, 11.9))], H.side(x, g))
H.strip("brick", HB, 0, HB, ZHB, (-1,))
hz = lambda d: ZHF + (ZHB - ZHF) * d / HB
H.strip("wh_roofgrey", 0, ZHF + .22, HB + .3, hz(HB) + .22, UP); H.strip("wh_rsoff", 0, ZHF, HB + .3, hz(HB), -UP); H.strip("wh_edge", 0, ZHF - .05, 0, ZHF + .26, (1,)); H.strip("wh_edge", HB + .3, hz(HB) - .05, HB + .3, hz(HB) + .26, (-1,))
for x, g in ((0, -1), (L, 1)): face("wh_edge", [H.P(x, 0, ZHF - .05), H.P(x, HB + .3, hz(HB) - .05), H.P(x, HB + .3, hz(HB) + .26), H.P(x, 0, ZHF + .26)], H.side(x, g))
for x in np.linspace(1.6, L - 1.6, 8): bar("wh_edge", H.P(x, .8, hz(.8) + .42), H.P(x, 11.4, hz(11.4) + .42), .26, .42); bar("wh_under", H.P(x, .1, ZHF - .2), H.P(x, DU + 1.2, hz(DU + 1.2) - .25), .18, .4)      # the raised rafters (1984 aerial)

# ------------------------------------------------------------------------------------------ the W.H. Cookson Stand: an upper tier under a roof, open benches below that run on past its end
K = Stand([[-17.6, 92.9], [-5.0, 93.0], [9.8, 93.3]], [[-.6, 13], [0, 13], [0, 13]]); L = K.L; KB = 13.0; KF = 1.2; ZKF, ZKB = 12.5, 12.0
AK = [(.05, 1.15), (L / 3 - .55, L / 3 + .55), (2 * L / 3 - .55, 2 * L / 3 + .55), (L - 1.15, L - .05)]
FW = Stand([[-16.4, 83.0], [22.4, 83.5], [38.6, 83.7]], [[-.6, 10], [0, 10], [0, 10]]); LF2 = FW.L; s9 = FW.s[1]
A2 = [(.05, 1.15)] + [(x - .6, x + .6) for x in (9.7, 19.4, 29.1, 38.8, 48.4)] + [(LF2 - 1.15, LF2 - .05)]
NB, TB, RB = 11, .84, .2; ZK0 = .55; ZK1 = ZK0 + (NB - 1) * RB; DK = NB * TB
FW.strip("wh_conc", 0, -.1, 0, ZK0, (1,)); FW.deck("seat_wh_bench_pale", 0, ZK0, NB, TB, RB, A2, riser0=-.1)
FW.strip("wh_conc", DK, ZK1, 10.0, ZK1, UP); FW.strip("wh_conc", 10.0, 0, 10.0, ZK1, (-1,), 0, LF2)
srail(FW, 9.9, ZK1, 27.5, LF2, mat="wh_pipe")
for i in range(5):                                                                               # the benches at the far end come further down, a triangle before the line (1984 aerial)
    y = 83.55 - .84 * (i + 1); x0 = 22.6 + 3.05 * (i + 1); z = ZK0 - .1 * (i + 1)
    if i < 4: face("wh_conc", [[x0, y, z], [38.6, y, z], [38.6, y + .84, z], [x0, y + .84, z]], UP); face("wh_conc", [[x0, y, -.1], [38.6, y, -.1], [38.6, y, z], [x0, y, z]], [0, -1, 0]); face("wh_conc", [[x0, y, -.1], [x0, y + .84, -.1], [x0, y + .84, z], [x0, y, z]], [-1, 0, 0]); face("wh_conc", [[38.6, y, -.1], [38.6, y + .84, -.1], [38.6, y + .84, z], [38.6, y, z]], [1, 0, 0]); plant("seat_wh_bench_pale", np.array([x0 + .2, y + .84, z]), np.array([37.4, y + .84, z]), [0, -1])
for s, g in ((0, -1), (LF2, 1)): FW.end("wh_conc", s, g, [(0, -.1), (0, ZK0 + .75), (DK, ZK1 + .95), (10, ZK1 + .95), (10, -.1)], .2)
K.strip("wh_conc", -.4, ZK1, 3.2, ZK1, UP); K.strip("brick", 3.2, ZK1, 3.2, 4.65, (1,))
for s in np.linspace(3.2, L - 3.2, 5): face("wh_dark", [K.P(s - .75, 3.17, ZK1), K.P(s + .75, 3.17, ZK1), K.P(s + .75, 3.17, ZK1 + 2.05), K.P(s - .75, 3.17, ZK1 + 2.05)], K.fwd(s))
K.strip("wh_under", 0, 4.6, 3.2, 4.6, -UP); K.strip("brick", 0, 4.6, 0, 5.75, (1,)); K.strip("brick", .2, 4.8, .2, 5.75, (-1,)); K.strip("wh_conc", 0, 5.75, .2, 5.75, UP)
for s in np.linspace(.2, L - .2, 7): k.add("wh_conc", box(M(K.P(s, -.02, 5.15)), M(K.side(s, 1) / np.linalg.norm(K.side(s, 1)) * .19), [0, .78, 0], M(K.fwd(s) / np.linalg.norm(K.fwd(s)) * .24)), node="wh_new")
st = np.linspace(.2, L - .2, 7); a, b = K.P(st[3] + .3, -.04), K.P(st[4] - .3, -.04); sign("wh_cook", a, b, 5.03, 5.31, np.array([0, -1.0, 0]))
fan(K, "wh_conc", 0, 1.1, 4.8); K.deck("seat_wh_bench_dark", 1.1, 4.8, 9, .82, .41, AK, riser0=4.8); ZV = 4.8 + 8 * .41; DV = 1.1 + 9 * .82; fan(K, "wh_conc", DV, KB - .2, ZV)
K.strip("wh_grey", DV + 1.2, ZV, DV + 1.2, ZV + 1.0, (1,)); K.strip("wh_glass", DV + 1.2, ZV + 1.0, DV + 1.2, 12.1, (1,))
for s in np.linspace(.05, L - .05, 12): bar("wh_edge", K.P(s, DV + 1.17, ZV), K.P(s, DV + 1.17, 12.15), .1)
K.strip("brick", KB, 0, KB, 12.0, (-1,))
rk = lambda d: 5.75 if d < 1.1 else min(ZV + 1.05, 5.75 + (d - 1.1) / .82 * .41)
for s, g in ((0, -1), (L, 1)): K.end("wh_conc", s, g, [(0, 4.5), (0, 5.8), (1.1, 5.85), (DV, ZV + 1.05), (KB, ZV + 1.05), (KB, ZV - .5), (DV, ZV - .6), (1.1, 4.35)], .3); poly("wh_sheet", [K.P(s, d, z) - K.side(s, g) for d, z in ((3.2, 0), (KB, 0), (KB, ZV - .4), (DV, ZV - .4), (3.2, 5.9))], K.side(s, g))
for s, g in ((0, -1), (L, 1)): poly("wh_glass", [K.P(s, d, z) - K.side(s, g) for d, z in ((DV + 1.2, ZV + 1), (KB, ZV + 1), (KB, 12.0), (DV + 1.2, 12.1))], K.side(s, g))
kz = lambda d: ZKF + (ZKB - ZKF) * (d - KF) / (KB - KF)
K.strip("wh_roofgrey", KF, ZKF + .22, KB + .4, kz(KB) + .22, UP); K.strip("wh_rsoff", KF, ZKF, KB + .4, kz(KB), -UP); K.strip("wh_edge", KF, ZKF - .05, KF, ZKF + .26, (1,)); K.strip("wh_edge", KB + .4, kz(KB) - .05, KB + .4, kz(KB) + .26, (-1,))
for s, g in ((0, -1), (L, 1)): face("wh_edge", [K.P(s, KF, ZKF - .05), K.P(s, KB + .4, kz(KB) - .05), K.P(s, KB + .4, kz(KB) + .26), K.P(s, KF, ZKF + .26)], K.side(s, g))
for s in np.linspace(.4, L - .4, 7): bar("wh_under", K.P(s, KF + .1, ZKF - .22), K.P(s, DV + 1.2, kz(DV + 1.2) - .3), .2, .45)

# ------------------------------------------------------------------------------------------ the A.F. Showers Stand
S = Stand([[-74.7, 18.4], [-74.4, 11.7], [-73.6, -3.7], [-72.0, -20.8]], [[-1, .03], [-1, 0], [-1, -.03], [-1, -.12]]); L = S.L; sb = lambda s: float(np.interp(s, S.s, [18.1, 20.3, 21.0, 12.4])); BF = .6; ZS = 2.55
ZSF, ZSB = 10.8, 9.75; BAY = [x for x in np.linspace(.2, L - .2, 6)]; PD = 6.4; AS = [(.05, 1.25)] + [(x + .5, x + 1.6) for x in BAY[1:-1]] + [(L - 1.25, L - .05)]
S.strip("brick", BF + .1, 0, BF + .1, ZS - .1, (1,)); S.strip("wh_white", BF, ZS - .15, BF, ZS + .02, (1,)); S.strip("wh_dark", BF, ZS + .02, BF, ZS + .68, (1,)); S.strip("wh_white", BF, ZS + .68, BF, ZS + .84, (1,)); S.strip("wh_white", BF + .15, ZS, BF + .15, ZS + .84, (-1,)); S.strip("wh_white", BF, ZS + .84, BF + .15, ZS + .84, UP); S.strip("wh_white", BF, ZS - .15, BF + .1, ZS - .15, -UP)
srail(S, BF + .07, ZS + .84, .05, L - .05, h=.3, bars=(1.0,), post=1.9); fan(S, "wh_conc", BF, 2.6, ZS)
mid = L / 2
for i, s in enumerate(np.concatenate([[b + 2.1, b + 5.5] for b in BAY[:-1]])):                     # two dark windows a bay in the brick under the balcony; the doorway between white pillars in the middle
    if abs(s - mid) < 2: continue
    f = S.fwd(s); g = lambda m, x, y, z0, z1, d: face(m, [S.P(x, d, z0), S.P(y, d, z0), S.P(y, d, z1), S.P(x, d, z1)], f); g("wh_glass", s - .6, s + .6, .35, 2.2, BF + .08); bar("wh_white", S.P(s, BF + .06, .35), S.P(s, BF + .06, 2.2), .05)
    for z in (.35, 2.2): bar("wh_edge", S.P(s - .62, BF + .06, z), S.P(s + .62, BF + .06, z), .07)
face("wh_dark", [S.P(mid - 1.1, BF + .07, 0), S.P(mid + 1.1, BF + .07, 0), S.P(mid + 1.1, BF + .07, 2.25), S.P(mid - 1.1, BF + .07, 2.25)], S.fwd(mid))
for x in (-1.45, 1.45): k.add("wh_white", box(M(S.P(mid + x, BF - .1, 1.2)), M(S.side(mid, 1) / np.linalg.norm(S.side(mid, 1)) * .32), [0, 1.2, 0], M(S.fwd(mid) * .28)), node="wh_new")
NS, TS, RS = 17, .88, .29; ws = lambda s: min(sb(s) - .3, 18.9); ZST = ZS + (NS - 1) * RS; DST = 2.6 + NS * TS
S.deck("seat_wh_bench_dark", 2.6, ZS, NS, TS, RS, AS, back=lambda s: ws(s) - .1, posts=BAY, pd=PD, riser0=ZS); S.strip("wh_conc", DST, ZST, lambda s: max(DST, ws(s)), ZST, UP)
sr = lambda s, d: ZSF + (ZSB - ZSF) * d / 18.5
S.strip("brick", ws, lambda s: ZS, ws, 7.6, (1,)); S.strip("wh_cream", ws, 7.6, ws, 7.75, (1,)); S.strip("wh_pane", ws, 7.75, ws, 9.25, (1,)); S.strip("wh_cream", ws, 9.25, ws, lambda s: sr(s, ws(s)), (1,))
wo = lambda s: ws(s) + .3; S.strip("brick", wo, 0, wo, 7.6, (-1,)); S.strip("wh_pane", wo, 7.6, wo, 9.25, (-1,)); S.strip("wh_cream", wo, 9.25, wo, lambda s: sr(s, wo(s)), (-1,))
for i, s in enumerate(np.linspace(.3, L - .3, 11)): bar("wh_cream", S.P(s, ws(s) - .1, 7.3), S.P(s, ws(s) - .1, sr(s, ws(s))), .5, .3)
for s in np.arange(.9, L - .5, .62): bar("wh_edge", S.P(s, ws(s) - .02, 7.75), S.P(s, ws(s) - .02, 9.25), .035)
S.strip("wh_edge", lambda s: ws(s) - .03, 8.48, lambda s: ws(s) - .03, 8.53, (1,))
sk = lambda d: ZS + .95 if d < 2.6 else min(ZST, ZS + (d - 2.6) / TS * RS) + .95
for s, g in ((0, -1), (L, 1)): e = ws(s) + .3; m = min(DST, e - .2); S.end("brick", s, g, [(BF + .1, 0), (BF + .1, ZS + .95), (2.6, ZS + .95), (m, sk(m)), (e, sk(m)), (e, 0)], .3, cap="wh_cream")
q = [(PD, sk(PD)), (ws(L), sk(ws(L))), (ws(L), sr(L, ws(L))), (PD, sr(L, PD))]                     # the far end is glass in small panes from the rake to the roof (def 1)
for o, g in ((.1, 1), (.16, -1)): poly("wh_pane", [S.P(L, d, z) + S.side(L, -1) * 5 * o for d, z in q], S.side(L, g))
for x_ in (L - .1, L):
    for d in np.arange(PD, ws(L) + .1, .75): bar("wh_edge", S.P(x_, d, sk(d)), S.P(x_, d, sr(L, d)), .05)
    for z in np.arange(4.6, 10, .75):                                                            # each bar runs from the first upright back to the wall, above the rake
        d1 = min(ws(L), 2.6 + (z - .95 - ZS) / RS * TS)
        if z < sr(L, PD) - .3 and d1 > PD + .2: bar("wh_edge", S.P(x_, PD, z), S.P(x_, d1, z), .05)
S.strip("wh_roofpale", 0, ZSF + .3, lambda s: sb(s) + .3, lambda s: sr(s, sb(s)) + .3, UP); S.strip("wh_soffit", 0, ZSF, lambda s: sb(s) + .3, lambda s: sr(s, sb(s)), -UP); S.strip("wh_white", 0, ZSF - .06, 0, ZSF + .36, (1,)); S.strip("wh_white", lambda s: sb(s) + .3, lambda s: sr(s, sb(s)) - .05, lambda s: sb(s) + .3, lambda s: sr(s, sb(s)) + .33, (-1,))
for s, g in ((0, -1), (L, 1)): e = sb(s) + .3; face("wh_white", [S.P(s, 0, ZSF - .06), S.P(s, e, sr(s, e) - .06), S.P(s, e, sr(s, e) + .33), S.P(s, 0, ZSF + .36)], S.side(s, g))
for s in BAY:                                                                                    # deep tapered ribs, a pale blue post under each a third of the way back
    w = S.side(s, 1); w /= np.linalg.norm(w); 
    for (d0, h0), (d1, h1) in (((.3, .18), (PD, .75)), ((PD, .75), (ws(s), .4))):
        a, b = [S.P(s, d0, sr(s, d0)), S.P(s, d1, sr(s, d1)), S.P(s, d1, sr(s, d1) - h1), S.P(s, d0, sr(s, d0) - h0)], w * .16
        for g in (1, -1): face("wh_blue", [x + b * g for x in a], w * g)
        face("wh_blue", [a[3] - b, a[3] + b, a[2] + b, a[2] - b], -UP)
    f = ZS + math.floor((PD - 2.6) / TS) * RS; tubes("wh_blue", S.P(s, PD, f), S.P(s, PD, sr(s, PD) - .7), .08)
stairs(S.P(5.6, -.12), S.P(1.4, -.12), 1.25, 0, ZS); stairs(S.P(L - 5.6, -.12), S.P(L - 1.4, -.12), 1.25, 0, ZS)
for a, b in ((.1, 1.45), (L - 1.45, L - .1)): slab("wh_conc", [S.P(a, -.75), S.P(b, -.75), S.P(b, BF + .1), S.P(a, BF + .1)], 0, ZS); rail([S.P(a, -.7, ZS), S.P(b, -.7, ZS)], 1.0)

# ------------------------------------------------------------------------------------------ the ground round it, and the fence
GR = [[[-105.8, -30.6], [-73.2, -36.7], [-78.4, -73.8], [-110.7, -67.5]], [[-72.1, -37.0], [-43.0, -40.8], [-48.3, -76.4], [-77.5, -74.1]], [[54.3, 102.6], [85.3, 100.6], [82.9, 72.0], [52.3, 80.9]], [[86.6, 100.4], [113.0, 97.1], [107.8, 60.6], [84.2, 63.7]]]      # the four bowling greens the pale paving had covered (1984 aerial)
from shapely.ops import unary_union, triangulate
import shapely
cc = k.find("concourse", "concourse")[0]; U_ = unary_union([Polygon(np.c_[t[:, 0], -t[:, 2]]).buffer(.002, join_style=2) for t in cc.V]).simplify(.01); cc.keep[:] = False; GP = [Polygon(g) for g in GR]
for m, g in [("wh_asphalt", U_.difference(unary_union(GP)))] + [("wh_green", g.intersection(U_)) for g in GP]:
    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)): face(m, [p3(q, 0.0) for q in np.array(t.exterior.coords)[:3]], UP)
k.move("roof", "roof", None, "wh_roofpale")
CL = G["club"]                                                                                   # the club rooms: brick (cricket 2, def 1), a dark flat roof with a pale strip along the street side (1984 aerial)
for n in ("render", "roof", "white", "brick", "roof_dark"): k.drop(n, "", lambda c: np.array([Polygon(CL).buffer(.5).contains(Point(x, -z)) for x, _, z in c]))
k.drop("wh_roofpale", "")
slab("brick", CL, 0, 3.6); slab("wh_white", CL, 3.6, 3.85); slab("wh_grey", [[-88.2, 47.5], [-74.3, 46.9], [-75.3, 20.3], [-89.4, 20.8]], 3.8, 3.9)
AN = np.linspace(0, TAU, 241)
for i, (a, b) in enumerate(zip(AN, AN[1:])):                                                     # a white fence, sheet on a pipe frame, all the way round (1990 frames)
    p, q = ring(a, .5), ring(b, .5); p2, q2 = ring(a, .54), ring(b, .54); IN = [*(C - p), 0]
    face("wh_white", [p3(p, .06), p3(q, .06), p3(q, .98), p3(p, .98)], IN); face("wh_white", [p3(p2, .06), p3(q2, .06), p3(q2, .98), p3(p2, .98)], [*(p - C), 0]); bar("wh_white", p3(p, 1.0), p3(q, 1.0), .07); bar("wh_white", p3(ring(a, .6), 0), p3(ring(a, .6), 1.0), .06)

# ------------------------------------------------------------------------------------------ out
SEATS["seat_wh_bench_dark"] = [q for q in SEATS["seat_wh_bench_dark"] if np.hypot(q[3] + 86.32, q[11] - 18.06) > .15 and np.hypot(q[3] + 85.19, q[11] - 20.68) > .15]      # the two seats the raking end wall runs over
def tmpl(parts): return np.concatenate([box(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]), [(x1 - x0) / 2, 0, 0], [0, (y1 - y0) / 2, 0], [0, 0, (z1 - z0) / 2]) for x0, x1, y0, y1, z0, z1 in parts]).astype("<f4")
bench = tmpl(((-.25, .25, .42, .46, .30, .60), (-.25, .25, .64, .80, .15, .18), (-.02, .02, 0, .80, .18, .22), (-.02, .02, 0, .42, .48, .52)))
nrm = np.cross(bench[:, 1] - bench[:, 0], bench[:, 2] - bench[:, 0]); mm = bench.mean(1); bench = bench[~((np.abs(nrm[:, 0]) > np.abs(nrm[:, 1:]).max(1)) & (np.abs(np.abs(mm[:, 0]) - .25) < 1e-3))]
for f in os.listdir(OUT):
    if f.startswith("seats_") or f.startswith("seat_tmpl"): os.remove(OUT + "/" + f)
open(OUT + "/seat_tmpl.bin", "wb").write(open(HERE + "/../../../assets/grounds/york_park/seat_tmpl.bin", "rb").read())
for col, Q in SEATS.items(): np.array(Q, "<f4").tofile(OUT + "/seats_%s.bin" % col); bench.tofile(OUT + "/seat_tmpl_%s.bin" % col)
for m, Q in Q3.items(): k.add(m, np.array([x[0] for x in Q]), np.array([x[1] for x in Q]), node="wh_new")
kb = Kit(BASE + "/windy_hill_backdrop_part1.glb")                                                 # no parked cars inside the ground or on the greens
print("carpark over the ground:", kb.drop("bg_carparks_plain", "", lambda c: np.array([U_.contains(Point(x, -z)) for x, _, z in c]) | (off(np.c_[c[:, 0], -c[:, 2]]) < 3)))      # a parking lot lay over the ground and its fence
for p in kb.find("bg_cars"):
    c = p.V.mean(1); near = np.flatnonzero((np.abs(c[:, 0] - C[0]) < 130) & (np.abs(-c[:, 2] - C[1]) < 130)); par = {i: i for i in near}; seen = {}
    def root(i):
        while par[i] != i: i = par[i]
        return i
    for i in near:
        for v in p.V[i].round(2): t = tuple(v); (par.__setitem__(root(i), root(seen[t])) if t in seen else seen.__setitem__(t, i))
    grp = {}
    for i in near: grp.setdefault(root(i), []).append(i)
    n = 0
    for I in grp.values():
        q = np.array([p.V[I][..., 0].mean(), -p.V[I][..., 2].mean()])
        if off(q)[0] < 17 or any(g.buffer(2.5).contains(Point(q)) for g in GP): p.keep[I] = False; n += len(I)
    print("cars out:", n, "triangles")
kb.save(OUT + "/windy_hill_backdrop_part1.glb")
k.save(OUT + "/windy_hill.glb"); print("gone", gone, "triangles", before, "->", sum(int(p.keep.sum()) for p in k.prims), "seats", {c: len(v) for c, v in SEATS.items()})
