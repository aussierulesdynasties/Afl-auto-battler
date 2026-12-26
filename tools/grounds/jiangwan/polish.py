"""Jiangwan Stadium (Shanghai, 1935), as it stood for the AFL matches of 2017 to 2019: the brick arcade and its terrace, the
two stone stands, the north and south gates, the four masts and the 2017 match's temporary stands and marquees.

    python tools/grounds/jiangwan/polish.py ORIGINAL.glb OUTDIR [ORIGINAL_backdrop_part1.glb part2.glb backdrop_trees.bin]      # writes the same names there

Plan: the aerial (local u north, v west, its lean taken out: a point z up shows .5 z north and .26 z east). Section and
fronts: two photos of the west stand solved on that plan (2017: from the middle, and from the east side), two of the east
stand (2018, 2019), the view over the whole stadium from the south, and the west front seen square on. No names on it.
Terrace ring: s metres round the foot of the terrace (clockwise from the south end of the west side), d metres out from it.
Stands: a metres along the front seen from the field (right positive), y metres back from it.
"""
import io, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
HERE = Path(__file__).resolve(); TG = HERE.parents[1] if (HERE.parents[1] / "glbkit.py").exists() else Path("D:/Temp/claude/wt_two/tools/grounds")
sys.path.insert(0, str(TG))
from glbkit import Kit, quad

rng = np.random.default_rng(35)
k = Kit(sys.argv[1]); OUT = Path(sys.argv[2])
for p in {(p.node, p.mat) for p in k.prims}:
    if p != ("concourse", "paving"): k.drop(p[0], p[1], None)

# ------------------------------------------------------------------------------------------------ paints
def png(im): f = io.BytesIO(); im.save(f, "PNG"); return f.getvalue()
def pic(a, amp=2.5): a = np.asarray(a, float); return png(Image.fromarray((a + rng.normal(0, amp, a.shape[:2] + (1,))).clip(0, 255).astype("u1")))
def cloud(n, amp, cells=16): return (np.asarray(Image.fromarray((rng.random((cells, cells)) * 255).astype("u1")).resize((n, n), 3), float)[..., None] / 255 - .5) * 2 * amp
def noise(col, amp=6, size=256, blot=4): return pic(np.array(col, float) + cloud(size, blot), amp)
def masonry(col, rows, per, size=512, joint=2, dark=.74, vary=7, blot=5, amp=2.5):
    """rows of blocks, per to a row, every other row half a block over"""
    a = np.zeros((size, size, 3)) + col; h = size / rows; w = size / per
    for r in range(rows):
        y0, y1 = round(r * h), round((r + 1) * h)
        for c in range(per):
            x = np.arange(round((c + r % 2 / 2) * w), round((c + 1 + r % 2 / 2) * w)) % size; a[y0:y1, x] += rng.normal(0, vary) + np.array([1, .3, -.6]) * rng.normal(0, vary * .3); a[y0:y1, x[:joint]] *= dark
        a[y0:y0 + joint] *= dark
    return pic(a + cloud(size, blot), amp)
def lattice(bg, fg):
    """the fret in the stands' small windows"""
    im = Image.new("RGB", (96, 160), bg); d = ImageDraw.Draw(im)
    for x in (0, 30, 62, 92): d.line((x, 0, x, 159), fill=fg, width=4)
    for y in (2, 38, 78, 118, 157): d.line((0, y, 95, y), fill=fg, width=4)
    for x, y in ((15, 20), (46, 58), (77, 98), (15, 138), (77, 20)): d.rectangle((x - 9, y - 11, x + 9, y + 11), outline=fg, width=3)
    return pic(np.asarray(im), 2)
def carve(col):
    """low relief: a running scroll between two fillets"""
    im = Image.new("L", (512, 128), 128); d = ImageDraw.Draw(im)
    for x in range(-64, 577, 64):
        for r, c in ((26, 92), (17, 160), (9, 98)): d.ellipse((x - r, 64 - r, x + r, 64 + r), outline=c, width=5)
        d.arc((x, 30, x + 64, 98), 200, 340, fill=100, width=5)
    for y in (8, 118): d.line((0, y, 511, y), fill=88, width=5)
    f = np.asarray(im, float)[..., None] / 128; return pic(np.array(col, float) * (.35 + .65 * f), 3)
def iron():
    """black gate bars, holes between"""
    im = Image.new("RGBA", (128, 128), (22, 22, 24, 0)); d = ImageDraw.Draw(im)
    for x in range(0, 128, 32): d.line((x + 3, 0, x + 3, 127), fill=(22, 22, 24, 255), width=8); d.line((0, x + 3, 127, x + 3), fill=(22, 22, 24, 255), width=5)
    return png(im)
def grille():
    """the podium gates' pale lattice of six-armed stars, holes between"""
    c = (164, 165, 158); im = Image.new("RGBA", (256, 256), (*c, 0)); d = ImageDraw.Draw(im); q = 64
    for i in range(-6, 12):
        d.line((0, i * q, 255, i * q), fill=(*c, 255), width=9)
        for s in (-1, 1): d.line((i * q, 0, i * q + s * 128, 256), fill=(*c, 255), width=9)
        for j in range(5): x, y = i * q + (j % 2) * q / 2, j * q; d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(*c, 255))
    return png(im)
def ribs(col, n=16, dark=.8, size=256):
    y = (np.arange(size) * n / size) % 1; f = np.where(y < .3, dark, 1.0); return pic(np.array(col, float) * np.repeat(f[:, None], size, 1)[..., None], 2)
TILE = {}
def paint(name, tile=4.0, **kw): TILE[name] = tile; k.paint(name, **kw)
paint("jw_stone", 4.8, tex=masonry((168, 161, 150), 8, 4, vary=4, dark=.8), rough=.92)                  # the stands' pale artificial stone
paint("jw_plain", 4.0, tex=noise((165, 158, 147), 4, blot=7), rough=.92)               # copings, string courses, posts
paint("jw_worn", 4.0, tex=noise((138, 131, 121), 5, blot=10), rough=.95)               # the towers' stepped roofs, rain-dark
paint("jw_shade", 4.0, tex=noise((66, 64, 62), 3), rough=.9)                           # rooms under the roof
paint("jw_bench", 4.0, tex=noise((148, 140, 126), 5, blot=10), rough=.95)              # the stands' own steps
paint("jw_step", 4.0, tex=noise((80, 72, 67), 4, blot=7), rough=.95)                   # the terrace, dark
paint("jw_aisle", 4.0, tex=noise((112, 103, 95), 4, blot=6), rough=.95)                # its narrow steps
paint("jw_brick", 1.28, tex=masonry((176, 96, 64), 16, 5, 256, 2, .8, 8, 4, 3), rough=.95)
paint("jw_granite", 3.2, tex=masonry((138, 136, 126), 4, 3, 256, 2, .8, 4, 8), rough=.9)      # the plinth under the brick
paint("jw_carve", 2.0, tex=carve((167, 157, 144)), rough=.92)
paint("jw_lattice", 1.0, tex=lattice((38, 42, 42), (122, 142, 130)), rough=.6)
paint("jw_slab", 4.0, tex=noise((186, 180, 168), 5, blot=8), rough=.95)              # the bench slabs on those steps
paint("jw_recess", 4.0, tex=noise((116, 107, 94), 3), rough=.95)                       # behind the eaves' brackets
paint("jw_zinc", 4.0, tex=noise((124, 121, 110), 4, blot=6), rough=.8)                 # the long roof at the south end
paint("jw_iron", .5, tex=iron(), rough=.6, metal=.3, cut=True)
paint("jw_grille", 1.0, tex=grille(), rough=.7, metal=.1, cut=True)
paint("jw_dark", col=(30, 29, 30), rough=.9)
paint("jw_beige", 4.0, tex=noise((186, 172, 146), 3), rough=.9)                        # inside the ways in
paint("jw_plaster", 4.0, tex=noise((226, 223, 212), 3), rough=.95)      # the porch walls on the street side
paint("jw_pane", col=(38, 46, 50), rough=.15, metal=.3)
paint("jw_roof", 4.0, tex=noise((58, 58, 66), 3, blot=3), rough=.7)                    # the west stand's flat roof
paint("jw_under", col=(44, 45, 50), rough=.8)
paint("jw_press", 4.0, tex=noise((176, 176, 170), 3), rough=.7)
paint("jw_navy", 4.0, tex=noise((38, 46, 72), 3), rough=.8)
paint("jw_tile", 1.6, tex=ribs((92, 84, 76), 8, .62), rough=.8)                        # the glazed eaves
paint("jw_urn", col=(74, 70, 66), rough=.7, metal=.2)
paint("jw_steel", col=(168, 172, 176), rough=.45, metal=.4)
paint("jw_white", 4.0, tex=noise((228, 228, 226), 2, blot=2), rough=.7)
paint("jw_red", col=(196, 40, 36), rough=.6)
paint("jw_green", col=(28, 126, 84), rough=.6)
paint("jw_mast", 4.0, tex=noise((124, 68, 56), 4), rough=.75)
paint("jw_head", col=(150, 154, 158), rough=.5, metal=.3)
paint("jw_grass", 6.0, tex=noise((87, 127, 52), 7, blot=6), rough=1.0)
paint("jw_track", 6.0, tex=noise((156, 82, 72), 4, blot=4), rough=.95)
paint("jw_pave", 3.0, tex=masonry((150, 142, 134), 10, 5, 256, 1, .86, 4, 4), rough=.92)
paint("jw_board", col=(56, 58, 63), rough=.6)                                          # the low dark wall round the field
paint("jw_mat", 4.0, tex=noise((116, 110, 122), 3), rough=.8)                          # the hired stands' stairs
paint("jw_deck", 4.0, tex=noise((74, 76, 82), 3), rough=.8)
paint("jw_orange", col=(206, 108, 46), rough=.7)
paint("jw_canvas", 4.0, tex=noise((236, 236, 234), 2, blot=2), rough=.6)
paint("jw_glass", col=(96, 116, 126), rough=.12, metal=.4)
paint("jw_shell", col=(52, 56, 62), rough=.25, metal=.2)                               # the dugouts' covers
paint("jw_sky", col=(40, 110, 178), rough=.6)                                          # their blue seats
paint("lamp_lens", col=(236, 240, 242), rough=.25)

# ------------------------------------------------------------------------------------------------ into the model
C0 = np.array([2.218, 2.502]); EU = np.array([-.46639, .88458]); EV = np.array([-.88458, -.46639])      # north along the ground, west across it
lo = lambda u, v: C0 + np.asarray(u, float)[..., None] * EU + np.asarray(v, float)[..., None] * EV
DROP = 1.55
MAST = [(-77.6, 93.2), (79.2, 93.8), (80.5, -94.2), (-78.5, -94.2)]
G = {}
def emit(mat, tris, node="stands", uv=None):
    """plan triangles (n, 3, 3) into the model; the paint laid flat on each face unless uv (in metres) says how"""
    t = np.asarray(tris, float).reshape(-1, 3, 3)
    if not len(t): return
    if uv is None: n = np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])); a = n.argmax(1); uv = np.where((a == 2)[:, None, None], t[..., [0, 1]], np.where((a == 0)[:, None, None], t[..., [1, 2]], t[..., [0, 2]]))
    uv = np.asarray(uv, float).reshape(-1, 3, 2) / TILE.get(mat, 4.0) * (1, -1); G.setdefault((node, mat), []).append((np.stack([t[..., 0], t[..., 2], -t[..., 1]], -1), uv))
SEATS = {}
def seat(col, P, N):
    """P (n, 3) plan points on the tread, N (n, 2) the way a back faces (out from the ground)"""
    P, N = np.asarray(P, float).reshape(-1, 3), np.asarray(N, float).reshape(-1, 2)
    z = np.stack([N[:, 0], 0 * N[:, 0], -N[:, 1]], 1); y = np.tile([0., 1, 0], (len(P), 1)); x = np.cross(y, z); p = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)
    SEATS.setdefault(col, []).append(np.stack([x, y, z, p], 2).reshape(-1, 12))

# ------------------------------------------------------------------------------------------------ frames: at(s, d) -> plan point, way out
class Ring:
    """the foot of the terrace: two straights of 156.6 m, two half circles of 70.75 m"""
    H, R0 = 78.3, 70.75; Q = np.pi * 70.75; L = 4 * 78.3 + 2 * np.pi * 70.75
    def uv(self, s, d):
        s, d = np.broadcast_arrays(np.asarray(s, float) % self.L, np.asarray(d, float)); H, R, Q = self.H, self.R0, self.Q; t = np.where(s < 2 * H + Q, np.pi / 2 - (s - 2 * H) / R, -np.pi / 2 - (s - 4 * H - Q) / R); r = R + d; c, q = np.cos(t), np.sin(t)
        sel = [s < 2 * H, s < 2 * H + Q, s < 4 * H + Q]; u = np.select(sel, [s - H, H + r * c, H - (s - 2 * H - Q)], -H + r * c); v = np.select(sel, [r, r * q, -r], r * q); nu = np.select(sel, [0 * s, c, 0 * s], c); nv = np.select(sel, [0 * s + 1, q, 0 * s - 1], q); return u, v, nu, nv
    def at(self, s, d=0.): u, v, a, b = self.uv(s, d); return lo(u, v), a[..., None] * EU + b[..., None] * EV
    def k(self, s, d): s = s % self.L; H, Q = self.H, self.Q; return (self.R0 + d) / self.R0 if 2 * H < s < 2 * H + Q or s > 4 * H + Q else 1.0
    def cuts(self, a, b, step=2.5):
        H, Q = self.H, self.Q; g = np.concatenate([[0], np.linspace(2 * H, 2 * H + Q, 89), np.linspace(4 * H + Q, self.L, 89)[:-1]]); g = np.concatenate([g - self.L, g, g + self.L]); return np.r_[a, g[(g > a + .02) & (g < b - .02)], b]
class Rect:
    """a straight front from plan point a to b; d to the left of it"""
    def __init__(self, a, b): self.a = np.array(a, float); e = np.array(b, float) - a; self.L = float(np.hypot(*e)); self.e = e / self.L; self.n = np.array([-self.e[1], self.e[0]])
    def at(self, s, d=0.): s, d = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float)); return self.a + s[..., None] * self.e + d[..., None] * self.n, np.broadcast_to(self.n, s.shape + (2,))
    def k(self, s, d): return 1.0
    def cuts(self, a, b, step=0): return np.array([a, b], float)
    def pt(self, s, d): return self.at(np.array(float(s)), np.array(float(d)))[0]
    def back(self, d): return Rect(self.pt(0, d), self.pt(-1, d))      # the same line seen from behind: along it the other way, d towards the field
class Path:
    """a front with corners, through plan points; d to the left of it, mitred"""
    def __init__(self, P, closed=False):
        P = np.asarray(P, float); P = np.vstack([P, P[:1]]) if closed else P; e = np.diff(P, axis=0); l = np.hypot(*e.T); e /= l[:, None]; n = np.stack([-e[:, 1], e[:, 0]], 1); a = np.vstack([n[-1:] if closed else n[:1], n]); b = np.vstack([n, n[:1] if closed else n[-1:]]); m = a + b; self.p, self.n, self.s = P, m / (1 + (a * b).sum(1))[:, None] / 1.0, np.r_[0, l.cumsum()]; self.L = self.s[-1]
    def at(self, s, d=0.): s, d = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float)); f = lambda c: np.interp(s, self.s, c); N = np.stack([f(self.n[:, 0]), f(self.n[:, 1])], -1); return np.stack([f(self.p[:, 0]), f(self.p[:, 1])], -1) + N * d[..., None], N
    def k(self, s, d): return 1.0
    def cuts(self, a, b, step=0): g = self.s; return np.r_[a, g[(g > a + .01) & (g < b - .01)], b]
def pts(M, s, d, z): P = M.at(s, d)[0]; return np.concatenate([P, np.broadcast_to(np.asarray(z, float), P.shape[:-1])[..., None]], -1)
def sweep(M, a, b, prof, mat, node="stands", close=False):
    """the line prof [(d, z), ...] drawn along the front from a to b"""
    prof = list(prof) + ([prof[0]] if close else []); s = M.cuts(a, b); d, z = np.array(prof, float).T; l = np.r_[0, np.hypot(np.diff(d), np.diff(z)).cumsum()] + z[0]
    P = pts(M, s[:, None] + 0 * d, d[None] + 0 * s[:, None], z[None] + 0 * s[:, None]); T = np.stack(np.broadcast_arrays((s * M.k((a + b) / 2, d.mean()))[:, None], l[None]), -1)
    f = lambda X: np.concatenate([np.stack([X[:-1, :-1], X[1:, :-1], X[1:, 1:]], -2).reshape(-1, 3, X.shape[-1]), np.stack([X[:-1, :-1], X[1:, 1:], X[:-1, 1:]], -2).reshape(-1, 3, X.shape[-1])]); emit(mat, f(P), node, uv=f(T))
def ears(P):
    P = [np.array(p, float) for p in P]; x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); area = sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(len(P)))
    if area < 0: P = P[::-1]
    I = list(range(len(P))); T = []
    while len(I) > 3:
        for q in range(len(I)):
            a, b, c = I[q - 1], I[q], I[(q + 1) % len(I)]
            if x(P[a], P[b], P[c]) <= 1e-9: continue
            if any(x(P[a], P[b], P[i]) >= -1e-9 and x(P[b], P[c], P[i]) >= -1e-9 and x(P[c], P[a], P[i]) >= -1e-9 for i in I if i not in (a, b, c)): continue
            T.append((P[a], P[b], P[c])); I.pop(q); break
        else: I.pop(next((q for q in range(len(I)) if abs(x(P[I[q - 1]], P[I[q]], P[I[(q + 1) % len(I)]])) <= 1e-9), 0))
    T.append(tuple(P[i] for i in I)); return np.array(T)
def end(M, s, poly, mat, node="stands", th=0.):
    """a flat side: the shape poly [(d, z), ...] at s, th thick"""
    T = ears(poly)
    for q in ((s,) if not th else (s - th / 2, s + th / 2)): emit(mat, pts(M, np.full(T.shape[:2], q), T[..., 0], T[..., 1]), node, uv=T)
    if th: sweep(M, s - th / 2, s + th / 2, poly, mat, node, close=True)
def bx(M, s0, s1, d0, d1, z0, z1, mat, node="stands"):
    """a block between s0-s1, d0-d1, z0-z1"""
    p = [(d0, z0), (d1, z0), (d1, z1), (d0, z1)]; sweep(M, s0, s1, p, mat, node, close=True); end(M, s0, p, mat, node); end(M, s1, p, mat, node)
def flat(M, s0, s1, d0, d1, z, mat, node="stands"): sweep(M, s0, s1, [(d0, z), (d1, z)], mat, node)
def bar(a, b, w, h, mat, node="stands"):
    """a square bar between two plan points"""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, (0, 0, 1.) if abs(d[2]) < .98 else (1., 0, 0)); s /= np.linalg.norm(s); u = np.cross(s, d); c = [i * s * w / 2 + j * u * h / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    emit(mat, np.concatenate([quad(a + c[i], a + c[(i + 1) % 4], b + c[(i + 1) % 4], b + c[i]) for i in range(4)] + [quad(*[a + q for q in c]), quad(*[b + q for q in c])]), node)
def rail(M, line, h=1.0, mat="jw_steel", posts=2.0, w=.05, bars=(1.0, .5), node="rails"):
    """a handrail over the line [(s, d, z), ...] of floor points"""
    P = np.array(line, float); W = pts(M, P[:, 0], P[:, 1], P[:, 2])
    for a, b in zip(W, W[1:]):
        for f in bars: bar(a + (0, 0, h * f), b + (0, 0, h * f), w, w, mat, node)
        n = max(1, int(round(np.linalg.norm(b - a) / posts)))
        for i in range(n + 1): q = a + (b - a) * i / n; bar(q, q + (0, 0, h), w * .9, w * .9, mat, node)
def lathe(p, prof, mat, n=12, node="stands"):
    """a turned shape on plan point p: prof [(radius, z), ...]"""
    t = np.linspace(0, 2 * np.pi, n + 1); r, z = np.array(prof, float).T; X = np.stack([p[0] + r * np.cos(t)[:, None], p[1] + r * np.sin(t)[:, None], z + 0 * t[:, None]], -1)
    emit(mat, np.concatenate([np.stack([X[:-1, :-1], X[1:, :-1], X[1:, 1:]], -2).reshape(-1, 3, 3), np.stack([X[:-1, :-1], X[1:, 1:], X[:-1, 1:]], -2).reshape(-1, 3, 3)]), node)
def win(x, w, z0, z1, deep=.3, back="jw_pane"): return dict(x0=x - w / 2, x1=x + w / 2, z0=z0, z1=z1, deep=deep, back=back)
def arch(x, w, crown, z0=0., deep=1.0, back="jw_dark", ring=0., rmat="jw_carve", n=12): return dict(x0=x - w / 2, x1=x + w / 2, z0=z0, r=w / 2, sp=crown - w / 2, deep=deep, back=back, ring=ring, rmat=rmat, n=n)
def wall(M, x0, x1, d, z0, z1, ops, mat, c=0., node="stands", inner=None):
    """an upright wall at d from x0 to x1 (metres along it from s = c), its windows and arches cut out and lined; they go in towards greater d"""
    kk = M.k(c, d); F = lambda x, z, e=0.: pts(M, c + np.asarray(x, float) / kk, d + np.asarray(e, float), z); X = {x0, x1}
    for o in ops:
        o["cx"] = (o["x0"] + o["x1"]) / 2; o["xs"] = o["cx"] - o["r"] * np.cos(np.linspace(0, np.pi, o["n"] + 1)) if "r" in o else np.array([o["x0"], o["x1"]]); X |= set(np.round(o["xs"], 5)); o["top"] = (lambda x, o=o: o["sp"] + np.sqrt(np.maximum(o["r"] ** 2 - (x - o["cx"]) ** 2, 0))) if "r" in o else (lambda x, o=o: o["z1"] + 0 * x)
    X = np.array(sorted(X)); X = X[np.r_[True, np.diff(X) > 1e-4]]; T, U = [], []
    def quad4(xa, xb, la, lb, ha, hb, e=0., m=mat):
        a = F([xa, xb, xb, xa], [la, lb, hb, ha], e); u = np.array([(xa + c, la), (xb + c, lb), (xb + c, hb), (xa + c, ha)]); emit(m, [a[[0, 1, 2]], a[[0, 2, 3]]], node, uv=[u[[0, 1, 2]], u[[0, 2, 3]]])
    for xa, xb in zip(X, X[1:]):
        m = (xa + xb) / 2; at = (z0, z0)
        for o in sorted((o for o in ops if o["x0"] < m < o["x1"]), key=lambda o: o["z0"]):
            if o["z0"] > at[0] + 1e-4: quad4(xa, xb, *at, o["z0"], o["z0"])
            at = (float(o["top"](xa)), float(o["top"](xb)))
        quad4(xa, xb, *at, z1, z1)
    for o in ops:
        xs = o["xs"]; L = [(o["x0"], o["z0"])] + [(x, float(o["top"](x))) for x in xs] + [(o["x1"], o["z0"])] + ([(o["x0"], o["z0"])] if o["z0"] > z0 + .02 else [])
        for (xa, za), (xb, zb) in zip(L, L[1:]):
            if abs(xa - xb) + abs(za - zb) < 1e-4: continue
            q = np.concatenate([F([xa, xb], [za, zb]), F([xb, xa], [zb, za], o["deep"])]); l = np.hypot(xa - xb, za - zb); u = np.array([(0, za), (l, za), (l, za + o["deep"]), (0, za + o["deep"])]); emit(o.get("lining", inner or mat), [q[[0, 1, 2]], q[[0, 2, 3]]], node, uv=[u[[0, 1, 2]], u[[0, 2, 3]]])
        if o["back"]:
            for xa, xb in zip(xs, xs[1:]):
                a = F([xa, xb, xb, xa], [o["z0"], o["z0"], o["top"](xb), o["top"](xa)], o["deep"]); f = lambda x, z: ((x - o["x0"]) / (o["x1"] - o["x0"]), (z - o["z0"]) / (o["z1"] - o["z0"])) if o["back"] == "jw_lattice" else (x, z); u = np.array([f(xa, o["z0"]), f(xb, o["z0"]), f(xb, float(o["top"](xb))), f(xa, float(o["top"](xa)))]); emit(o["back"], [a[[0, 1, 2]], a[[0, 2, 3]]], node, uv=[u[[0, 1, 2]], u[[0, 2, 3]]])
        if o.get("ring"):
            t = np.linspace(0, np.pi, o["n"] + 1); r0, r1 = o["r"], o["r"] + o["ring"]; pr = -.05
            for ta, tb in zip(t, t[1:]):
                q = [(-np.cos(ta) * r0, np.sin(ta) * r0), (-np.cos(tb) * r0, np.sin(tb) * r0), (-np.cos(tb) * r1, np.sin(tb) * r1), (-np.cos(ta) * r1, np.sin(ta) * r1)]; a = F([o["cx"] + x for x, _ in q], [o["sp"] + z for _, z in q], pr); la, lb = ta * (r0 + r1) / 2, tb * (r0 + r1) / 2; w = o["ring"]
                if o["rmat"] == "jw_brick": u = np.array([(0, la), (0, lb), (w, lb), (w, la)])
                else: u = np.array([(la, 0), (lb, 0), (lb, -TILE["jw_carve"]), (la, -TILE["jw_carve"])])
                b = F([o["cx"] + x for x, _ in q[2:]], [o["sp"] + z for _, z in q[2:]], 0.); e = np.array([a[3], a[2], b[0], b[1]]); g = F([o["cx"] + x for x, _ in q[:2]], [o["sp"] + z for _, z in q[:2]], 0.); h = np.array([a[0], a[1], g[1], g[0]])
                emit(o["rmat"], [a[[0, 1, 2]], a[[0, 2, 3]]], node, uv=[u[[0, 1, 2]], u[[0, 2, 3]]]); emit("jw_brick" if o["rmat"] == "jw_brick" else "jw_plain", [e[[0, 1, 2]], e[[0, 2, 3]], h[[0, 1, 2]], h[[0, 2, 3]]], node)
def balus(M, a, b, d, z, h=.95, step=1.25, node="stands", posts=True):
    """the stone balustrade: sunk panels between square posts that stand a little over the coping"""
    sweep(M, a, b, [(d, z), (d, z + .14), (d + .05, z + .14), (d + .05, z + h - .17), (d - .02, z + h - .17), (d - .02, z + h), (d + .26, z + h), (d + .26, z + h - .17), (d + .24, z + h - .17), (d + .24, z)], "jw_plain", node)
    for e in (a, b): end(M, e, [(d, z), (d + .24, z), (d + .24, z + h), (d, z + h)], "jw_plain", node)
    if posts:
        n = max(1, int(round((b - a) / step)))
        for q in np.linspace(a + .12, b - .12, n + 1): bx(M, q - .11, q + .11, d - .04, d + .28, z, z + h + .12, "jw_plain", node)
def comp(holes, L):
    """what is left of 0..L when the holes are taken out"""
    H = []
    for u, v in holes: w = v - u; u %= L; H += [(u, min(u + w, L))] + ([(0, u + w - L)] if u + w > L else [])
    out = []; at = 0.
    for u, v in sorted(H):
        if u > at + 1e-6: out.append((at, u))
        at = max(at, v)
    return out + ([(at, L)] if at < L - 1e-6 else [])


R = Ring(); L = R.L; NAVY = "seat_jw_navy"; PITCH = .56
SU = lambda u: u + 78.3            # s on the west straight at u north
SE = lambda u: 457.17 - u          # and on the east straight
SN, SS = 269.0, 646.7              # the middles of the north and south gates
# ------------------------------------------------------------------------------------------------ the terrace
TR, RI = .745, .375                # a step's depth and height (aerial and the photos of 2017 and 2019)
WALK, AISLE, TOP = 1.30, 1.30 + 5 * .375, 1.30 + 19 * .375
def drow(i):
    """step i: where its face stands, how deep it goes, floor before it and on it; 0-4 below the cross-aisle, 5-18 above"""
    d = 1.6 + TR * i if i < 5 else 6.85 + TR * (i - 5); return d, (6.85 if i == 4 else 17.55 if i == 18 else d + TR), WALK + RI * i, WALK + RI * (i + 1)
ENT = [SU(-67.3), SU(-44), SU(44), SU(68)] + [169, 189.5, 209.4, 229.2, 249, 288.8, 308.4, 328.2, 347.9, 367.6] + [SE(68), SE(43.6), SE(-44.2), SE(-68.9)] + [547.6, 567, 585.8, 605.8, 625.5, 667.5, 685.8, 706.4, 725.2, 745.2]     # the ways in
DIV = [1.7, 154.9, 202.6, 335.4, 379.5, 534.7, 579.3, 712.9]                           # pale walls up the terrace, a stair beside each
WC, EC = SU(.5), SE(0)                                                                 # the two stands' middles
WB, EB = 28.1, 23.9                                                                    # and where the dark terrace starts beside them
OW = 1.3                                                                               # half an entrance's width
STAND = [(WC - WB, WC + WB), (EC - EB, EC + EB)]
def rel(s, a): return (s - a + L / 2) % L - L / 2
def cutout(i):
    d = np.mean(drow(i)[:2]); g = lambda c, h: (c - h / R.k(c, d), c + h / R.k(c, d)); H = STAND + [g(SN, 6.5), g(SS, 6.3)]
    return H + ([g(e, OW) for e in ENT] if 5 <= i <= 8 else [])
def aisles(i):
    """the narrow stairs on row i: beside the walls, by the ways in; [(from, to), ...]"""
    d = np.mean(drow(i)[:2]); O = [(e + a / R.k(e, d), e + b / R.k(e, d)) for e in ENT for a, b in (((-.6, .6),) if i < 5 else ((-2.65, -1.5), (1.5, 2.65)))]
    O += [(q + .3 / R.k(q, d), q + 1.7 / R.k(q, d)) if j % 2 else (q - 1.7 / R.k(q, d), q - .3 / R.k(q, d)) for j, q in enumerate(DIV)]
    return O + [(WC - WB - 1.4, WC - WB - .1), (WC + WB + .1, WC + WB + 1.4), (EC - EB - 1.5, EC - EB - .1), (EC + EB + .1, EC + EB + 1.5)]
def terrace():
    for i in range(19):
        d0, d1, z0, z1 = drow(i); runs = comp(cutout(i), L)
        for a, b in runs: sweep(R, a, b, [(d0, z0), (d0, z1), (d1, z1)], "jw_step", "terrace")
        for a, b in aisles(i):      # a half step in front of each step
            a, b = a % L, a % L + b - a
            if any(p <= a + .01 and b - .01 <= q for p, q in runs): p = [(d0 - TR / 2, z0), (d0 - TR / 2, z0 + RI / 2), (d0, z0 + RI / 2)]; sweep(R, a, b, p, "jw_aisle", "terrace"); [end(R, s, [(d0 - TR / 2, z0), (d0, z0), (d0, z0 + RI / 2), (d0 - TR / 2, z0 + RI / 2)], "jw_aisle", "terrace") for s in (a, b)]; sweep(R, a, b, [(d0 - .004, z0 + RI / 2), (d0 - .004, z1 + .004), (d0 + TR / 2, z1 + .004)], "jw_aisle", "terrace")
    for a, b in comp(STAND + [(SN - 6.5, SN + 6.5), (SS - 6.3, SS + 6.3)], L):
        flat(R, a, b, 0, 1.6, WALK, "jw_aisle", "terrace"); sweep(R, a, b, [(0, -.3), (0, WALK - .3)], "jw_brick", "terrace"); sweep(R, a, b, [(.0, WALK - .3), (-.09, WALK - .3), (-.09, WALK), (0.02, WALK)], "jw_plain", "terrace")
        for f in (1.0, .55): sweep(R, a, b, [(.10, WALK + f - .05), (.15, WALK + f - .05), (.15, WALK + f), (.10, WALK + f)], "jw_white", "rails", close=True)
        for s in np.linspace(a + .1, b - .1, int((b - a) / 2.5) + 1): p = R.at(s, .125)[0]; bar((*p, WALK), (*p, WALK + 1), .05, .05, "jw_white", "rails")
    for a, b in comp(STAND + [(SN - 6.5 / 1.25, SN + 6.5 / 1.25), (SS - 14.4 / 1.25, SS + 14.4 / 1.25)], L): sweep(R, a, b, [(17.25, TOP), (17.25, TOP + .66)], "jw_step", "terrace"); sweep(R, a, b, [(17.25, TOP + .66), (17.2, TOP + .66), (17.2, TOP + .82), (17.86, TOP + .82), (17.86, TOP + .5), (17.8, TOP + .5)], "jw_plain", "terrace")
    for q in DIV: end(R, q, [(1.7, WALK - .1), (1.7, WALK + .55), (4.6, AISLE + .4), (6.85, AISLE + .4), (17.3, TOP + .7), (17.3, TOP - .5), (6.85, AISLE - .5)], "jw_plain", "terrace", th=.45)
def seats():
    """the seated blocks of 2017: the four straight pieces beside the stands"""
    for a, b in ((SU(-76.2), WC - WB - 1.5), (WC + WB + 1.5, SU(76.2)), (SE(76.8), EC - EB - 1.6), (EC + EB + 1.6, SE(-76.8))):
        a += 1.5; b -= 1.5
        for i in range(19):
            d, z = drow(i)[0], drow(i)[3]; E = [e for e in ENT if a < e < b]; H = sorted([(e - .7, e + .7) for e in E] if i < 5 else [(e - 2.75, e + 2.75) for e in E] if i < 10 else [h for e in E for h in ((e - 2.75, e - 1.4), (e + 1.4, e + 2.75))]); at = a
            for p, q in H + [(b, b)]:
                n = int((p - at) / PITCH + 1e-6)
                if n > 0: s = (at + p) / 2 + PITCH * (np.arange(n) - (n - 1) / 2); seat(NAVY, pts(R, s, np.full(n, d + .04), z), R.at(s, 0 * s)[1])
                at = q
class Out:
    """the outer wall seen from outside: metres along its own face (the other way round), d in towards the ground"""
    def __init__(self): H, Q = R.H, R.Q; self.S = np.array([0, 2 * H, 2 * H + Q, 4 * H + Q, L]); g = (R.R0 + 17.8) / R.R0; self.F = np.r_[0, np.cumsum([2 * H, Q * g, 2 * H, Q * g])]; self.L = self.F[-1]
    def of(self, s): return self.L - np.interp(np.asarray(s, float) % L, self.S, self.F)      # terrace metres to wall metres
    def ring(self, o): return np.interp((self.L - np.asarray(o, float)) % self.L, self.F, self.S)
    def at(self, s, d=0.): P, N = R.at(self.ring(s), 17.8 - np.asarray(d, float)); return P, -N
    def k(self, s, d): return 1.0
    def cuts(self, a, b, step=0): n = max(1, int(np.ceil((b - a) / 2.6))); return np.linspace(a, b, n + 1)
O = Out()
OUTF = [(WC, 26.4), (EC, 27.6), (SN, 9.6), (SS, 14.4)]      # where the stands and gates stand in the brick wall: middle, half width
def outer():
    """an arch at every way in, the others spaced evenly between"""
    E = np.sort(O.of(ENT)); B = []
    for a, b in zip(E, np.r_[E[1:], E[0] + O.L]): n = max(1, round((b - a) / 5.05)); B += [(a + (b - a) * j / n, a + (b - a) * (j + 1) / n, j == 0) for j in range(n)]
    for (p, _, _), (c, q, way) in zip(B[-1:] + B[:-1], B):
        p = p - O.L if p > c else p; x0, x1 = (p - c) / 2, (q - c) / 2
        for m, w in OUTF:      # stop at a gate or a stand
            t = (float(O.of(m)) - c + O.L / 2) % O.L - O.L / 2
            if t > 0: x1 = min(x1, t - w)
            else: x0 = max(x0, t + w)
        if x1 - x0 < .05: continue
        ops = [arch(0, 2.95, 2.70, z0=0, deep=.75 if way else 1.1, back=None if way else "jw_dark", ring=.45, rmat="jw_brick", n=10)] if x0 < -1.95 and x1 > 1.95 else []
        ops += [win(x, .55, 4.55, 5.6, .22) for x in (-1.27, 0, 1.27) if x0 + .4 < x < x1 - .4]; wall(O, x0, x1, 0, -.4, TOP + .5, ops, "jw_brick", c=c, node="arcade")
        for u, v in ((x0, -1.475), (1.475, x1)) if "r" in (ops or [{}])[0] else ((x0, x1),): sweep(O, c + u, c + v, [(0, 1.2), (-.10, 1.2), (-.10, -.4)], "jw_granite", "arcade"); [end(O, c + z, [(0, -.4), (0, 1.2), (-.1, 1.2), (-.1, -.4)], "jw_granite", "arcade") for z in (u, v)]
        if way: way_in(float(O.ring(c)))
def way_in(e):
    """a stair from the arch up to the cross-aisle, rails round the hole, the coloured board over it"""
    k0, k1 = R.k(e, 8), R.k(e, 15); g = lambda x, d: e + x / R.k(e, d); W = OW + .12; F, T = .18, AISLE; n = 17; st = (T - F) / n; d0 = 7.6; tr = .30
    M = Rect(*[R.at(e, 0)[0] + q * np.array([R.at(e, 0)[1][1], -R.at(e, 0)[1][0]]) for q in (0, 1)])      # flat frame at the entrance
    flat(M, -OW, OW, 6.85, d0, T, "jw_aisle", "terrace")
    for i in range(n): z = T - st * i; d = d0 + tr * i; sweep(M, -OW, OW, [(d, z), (d, z - st), (d + tr, z - st)], "jw_aisle", "terrace")
    de = d0 + tr * n; flat(M, -OW, OW, de - .3, 18.6, F, "jw_aisle", "terrace"); up = [(6.85, T)] + [q for i in range(5, 9) for q in ((drow(i)[0], drow(i)[3]), (drow(i)[1], drow(i)[3]))]
    for x in (-OW, OW):
        end(M, x, [(6.85, T - .05)] + up + [(9.83, 5.0), (17.1, 7.9), (17.1, F - .05), (de, F - .05), (d0, T - .1)], "jw_beige", "terrace"); s = 1 if x > 0 else -1
        end(M, x + s * .09, [(6.75, T), (6.75, T + .55), (9.9, T + 2.05), (9.9, T + 1.4), (6.95, T)], "jw_plain", "terrace", th=.18); rail(M, [(x + s * .09, 6.85, T + .55), (x + s * .09, 9.83, T + 2.0)], h=.62, bars=(1.0,), posts=1.2)
    for s in (-1, 1): bx(M, *sorted((s * 1.28, s * 1.62)), 17.0, 17.12, -.1, 2.9, "jw_beige", "terrace")      # the passage is narrower than the arch: a return on each side
    sweep(M, -OW, OW, [(9.83, 5.05), (9.83, 4.92), (17.1, 7.9), (17.1, 2.6)], "jw_beige", "terrace")
    z = AISLE + 5 * RI; bx(M, -OW - .1, OW + .1, 9.83, 9.95, z - .02, z + .12, "jw_plain", "terrace"); rail(M, [(-OW - .1, 9.9, z), (OW + .1, 9.9, z)], posts=1.4)
    bx(M, -.95, .95, 9.80, 9.85, z + .25, z + .95, "jw_green" if R.uv(e, 0)[0] > 0 else "jw_red", "terrace")
    p = M.pt(-OW - .45, 7.05); bar((*p, T), (*p, T + 6.6), .1, .1, "jw_steel", "rails"); [bar((*(p + M.e * q), T + 6.6), (*(p + M.e * q - M.n * .35), T + 6.5), .22, .12, "jw_steel", "rails") for q in (-.25, .25)]
    for x in (-OW + .02, OW - .02): rail(M, [(x, d0, T), (x, de, F)], h=.95, bars=(1.0,), posts=2.6, w=.045)
    a, b = M.pt(-1.0, 17.9), M.pt(1.0, 17.9); q = lambda P, z: (*P, z)      # the iron gate, one leaf shut
    for u, v in ((-1.47, 0), (1.47, 1.45)): P0, P1 = M.pt(u, 17.35 if v == 0 else 17.35), M.pt(v, 17.35 if v == 0 else 16.1); l = np.hypot(*(P1 - P0)); emit("jw_iron", [[q(P0, .16), q(P1, .16), q(P1, 2.1)], [q(P0, .16), q(P1, 2.1), q(P0, 2.1)]], "arcade", uv=[[(0, 0), (l, 0), (l, 1.94)], [(0, 0), (l, 1.94), (0, 1.94)]])
terrace(); seats(); outer()

# ------------------------------------------------------------------------------------------------ the main entrance: the west stand's street front (2021 photo square on, 3450 pixels wide, 63.4 to the metre on this wall)
def shade(H, blur=5, deep=3.2, lift=.5):
    """a relief (0..1) as light and dark: the hollows beside every edge darker, the edges themselves a little lighter; tiles sideways"""
    from PIL import ImageFilter
    h, w = H.shape; W = np.concatenate([H] * 3, 1); f = lambda r: np.asarray(Image.fromarray((W * 255).astype("u1")).filter(ImageFilter.GaussianBlur(r)), float)[:, w:2 * w] / 255; a = f(blur) - H; return (1 - deep * np.maximum(a, 0) * .5 + lift * np.maximum(-a, 0) * .5).clip(.38, 1.15)
def scroll(col, n=3, W=1024, Hh=512):
    """the band round the arches: a running spiral with buds between a round moulding and a plain fillet (1 m wide, n scrolls to 2 m)"""
    im = Image.new("L", (W * 3, Hh), 60); d = ImageDraw.Draw(im); p = W / n; q = Hh
    for y0, y1, c in ((0, .17 * q, 150), (.82 * q, q, 190), (.79 * q, .82 * q, 20), (.17 * q, .2 * q, 30)): d.rectangle((0, y0, W * 3, y1), fill=c)
    for i in range(-1, 3 * n + 1):
        cx, cy = (i + .5) * p, .5 * q; t = np.linspace(0, 3.6 * np.pi, 70); r = .235 * q * (1 - t / t[-1] * .83); X = np.stack([cx + r * np.cos(t + 2.2), cy + r * np.sin(t + 2.2)], 1); d.line([tuple(v) for v in X], fill=205, width=int(.05 * q), joint="curve"); d.ellipse((cx - 15, cy - 15, cx + 15, cy + 15), fill=215)
        t = np.linspace(0, 1, 30); Y = np.stack([cx + .16 * p + t * .78 * p, cy + .235 * q * np.cos(np.pi * t) * (1 if i % 2 else 1)], 1); d.line([tuple(v) for v in Y], fill=205, width=int(.045 * q), joint="curve")
        for x, y in ((.5, .30), (.5, -.29), (.38, .24), (.62, -.23)): x, y = cx + x * p, cy + y * q * .8; d.ellipse((x - 17, y - 17, x + 17, y + 17), fill=215)
    H = np.asarray(im.crop((W, 0, 2 * W, Hh)).resize((W // 2, Hh // 2), 1), float) / 255; return pic(np.array(col, float) * shade(H)[..., None], 2)
def rose(col, n=128):
    """a flower in low relief on a plain ground (0.6 m square)"""
    N = n * 4; y, x = (np.mgrid[:N, :N] + .5) / N * .6 - .3; r = np.hypot(x, y); a = np.arctan2(y, x); H = np.full((N, N), .12)
    H = np.where(r < .245 + .018 * np.cos(9 * a), .5 + .25 * np.cos(9 * a), H); H = np.where(r < .185, .2, H); H = np.where(r < .165 + .014 * np.cos(7 * a + 1), .7 + .2 * np.cos(7 * a + 1), H); H = np.where(r < .095, .25, H); H = np.where(r < .075, .55 + .4 * np.cos(5 * a), H); H = np.where(r < .03, 1, H)
    H = np.asarray(Image.fromarray((H.clip(0, 1) * 255).astype("u1")).resize((n, n), 1), float) / 255; return pic(np.array(col, float) * shade(H, 4)[..., None], 2)
def stars():
    """the middle gate: a dark lattice of six-armed stars, the light of the field between"""
    c = (30, 30, 32); im = Image.new("RGBA", (256, 256), (*c, 0)); d = ImageDraw.Draw(im); q = 64
    for i in range(-6, 12):
        d.line((0, i * q, 255, i * q), fill=(*c, 255), width=9)
        for s in (-1, 1): d.line((i * q, 0, i * q + s * 128, 256), fill=(*c, 255), width=9)
        for j in range(5): x, y = i * q + (j % 2) * q / 2, j * q; d.ellipse((x - 12, y - 12, x + 12, y + 12), fill=(*c, 255))
    return png(im)
CARVED = (184, 180, 170)
paint("jw_ring", 2.0, tex=scroll(CARVED), rough=.92); paint("jw_rose", .6, tex=rose(CARVED), rough=.92); paint("jw_star", 1.0, tex=stars(), rough=.6, metal=.2, cut=True)
paint("jw_dado", 2.4, tex=masonry((74, 76, 72), 4, 2, 256, 2, .8, 4, 5), rough=.8); paint("jw_beam", 4.0, tex=noise((62, 48, 38), 3), rough=.9)
paint("jw_ashlar", 4.8, tex=masonry((178, 175, 166), 10, 5, vary=4, dark=.66), rough=.92); paint("jw_gold", col=(240, 208, 108), rough=.45, metal=.1); paint("jw_fair", 4.0, tex=noise((174, 170, 161), 4, blot=7), rough=.92); paint("jw_groove", 4.0, tex=noise((78, 72, 62), 3), rough=.95); paint("jw_tiles", 4.0, tex=noise((128, 125, 115), 5, blot=8), rough=.9); paint("jw_pale", col=(150, 158, 150), rough=.4)
class raised:
    """everything drawn inside stands that much higher"""
    def __init__(self, h): self.h = h
    def __enter__(self): self.n = {q: len(v) for q, v in G.items()}
    def __exit__(self, *a):
        for q, v in G.items():
            for P, _ in v[self.n.get(q, 0):]: P[..., 1] += self.h
def cutup(o, h):
    """an outline with holes as plain outlines: cut apart through each hole"""
    from shapely.geometry import Polygon, box
    from shapely.ops import unary_union
    p = [Polygon(o, h).buffer(0)]
    for q in h:
        x = float(np.mean(np.array(q)[:, 0])); n = []
        for g in p: n += [v for bb in (box(-99, -99, x, 99), box(x, -99, 99, 99)) for v in getattr(g.intersection(bb), "geoms", [g.intersection(bb)]) if v.geom_type == "Polygon" and v.area > 1e-5]
        p = n
    return [list(g.exterior.coords)[:-1] for v in p for g in getattr(v, "geoms", [v]) if g.geom_type == "Polygon"]
def plate(M, poly, d0, d1, mat, node="stands", uv=None, holes=()):
    """a flat piece on a wall: the outline [(along, height), ...], its face at d0, back to d1"""
    T = np.concatenate([ears(p) for p in (cutup(poly, holes) if holes else [poly])]); emit(mat, pts(M, T[..., 0], np.full(T.shape[:2], float(d0)), T[..., 1]), node, uv=T if uv is None else uv(T))
    for o in (poly, *holes):
        o = np.array(list(o) + [o[0]], float); A, B = [pts(M, o[:, 0], np.full(len(o), float(d)), o[:, 1]) for d in (d0, d1)]; l = np.r_[0, np.hypot(*np.diff(o, axis=0).T).cumsum()]; w = d1 - d0
        emit(mat, np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(o) - 1)]), node)
BASE, CR = 2.2, 5.5; SP = CR - 2.33
def foot(M, a, b, d, ends=(True, True), inner=None):
    """the moulded base course round the whole front, 2.2 m high: a square coping, a neck, the plain band, the spreading foot"""
    p = [(d + .02, 1.97), (d - .30, 1.97), (d - .30, 1.66), (d - .22, 1.62), (d - .22, 1.46), (d - .15, 1.42), (d - .15, 1.0), (d - .19, .96), (d - .34, .60), (d - .34, .14), (d - .42, .14), (d - .42, -.3)]; p = [(x, z * BASE / 1.97 if z > .2 else z) for x, z in p]; sweep(M, a, b, p, "jw_fair")
    for e, s in zip(ends, (a, b)): end(M, s, p + [((inner or d + .02), -.3), ((inner or d + .02), BASE)], "jw_fair") if e else None
    if inner: flat(M, a, b, d, inner, BASE, "jw_fair")
def lamp(p):
    """the bronze lantern on its stone foot, on each pylon's pedestal"""
    lathe(p, [(.46, 1.97), (.46, 2.03), (.38, 2.12), (.36, 2.32), (.42, 2.38), (.42, 2.46), (0, 2.46)], "jw_granite", 8); lathe(p, [(.17, 2.46), (.16, 2.85), (.08, 2.95), (.08, 3.22), (.2, 3.34), (.25, 3.38), (.25, 3.44), (.22, 3.46)], "jw_urn", 8)
    lathe(p, [(.215, 3.44), (.215, 4.3)], "jw_pale", 8); [bar((*(p + .225 * np.array([np.cos(t), np.sin(t)])), 3.44), (*(p + .225 * np.array([np.cos(t), np.sin(t)])), 4.32), .05, .05, "jw_urn") for t in np.arange(8) * np.pi / 4]
    lathe(p, [(.22, 4.28), (.35, 4.33), (.33, 4.39), (.14, 4.6), (.05, 4.66), (.05, 4.76), (0, 4.8)], "jw_urn", 8)
def dougong(B, x):
    """one of the five stone brackets under each eave: a low bowed arm on the wall, a second one further out carrying the beam, the piece between them"""
    f = lambda q: [(x + s * a, z) for s, L_ in ((1, q), (-1, q[::-1])) for a, z in L_]
    plate(B, f([(.13, 12.0), (.17, 12.18), (.31, 12.21), (.45, 12.34), (.52, 12.54), (.52, 12.68), (.3, 12.68), (.27, 12.52), (.14, 12.40)]), .28, .48, "jw_fair"); bx(B, x - .11, x + .11, -.02, .58, 12.44, 12.74, "jw_fair")
    plate(B, f([(.2, 12.72), (.42, 12.79), (.52, 12.94), (.52, 13.13), (.3, 13.13), (.3, 12.99), (.11, 12.99), (.11, 13.13)]), -.14, .08, "jw_fair"); bx(B, x - .09, x + .09, .48, .58, 12.02, 12.44, "jw_fair")
def cloudlet(B, x): plate(B, [(x - .36, 11.98), (x + .36, 11.98), (x + .3, 12.12), (x + .2, 12.2), (x + .2, 12.38), (x + .08, 12.46), (x + .02, 12.6), (x - .16, 12.58), (x - .14, 12.4), (x - .24, 12.26)], .5, .58, "jw_fair")
def edge(o):      # the dark line behind each gold stroke
    from shapely.geometry import Polygon
    g = Polygon(o).buffer(.022, join_style=2); return list(getattr(g, "geoms", [g]))
def frieze(B, x, w, lettered):
    """the carved panel over an arch, 3.3 m high and as wide as its bay: two bands of flowers and long sunk tablets, between them six coffers, or the gold inscription"""
    F, W_ = .5, .6; ops = [] if lettered else [win(x + (i - 2.5) * 1.34, .97, 9.83, 10.6, .07, "jw_fair") for i in range(6)]; band = ((8.60, 9.46), (10.96, 11.80))
    ops += [win(x, 3.30, a + .13, b - .13, .05, "jw_fair") for a, b in band]; wall(B, x - w, x + w, F, 8.55, 11.86, ops, "jw_fair", inner="jw_groove"); flat(B, x - w, x + w, F, W_, 8.55, "jw_fair")
    for o in ops:      # the hollows' own dark edge
        for x0, x1, z0, z1 in ((o["x0"], o["x1"], o["z1"] - .055, o["z1"]), (o["x0"], o["x1"], o["z0"], o["z0"] + .03), (o["x0"], o["x0"] + .03, o["z0"], o["z1"]), (o["x1"] - .03, o["x1"], o["z0"], o["z1"])): e = F + o["deep"] - .004; emit("jw_groove", quad(*pts(B, [x0, x1, x1, x0], [e] * 4, [z0, z0, z1, z1])))
    rs = lambda c, z0: (lambda T: (T - (c, z0)) + .3)
    for a, b in band:
        m = (a + b) / 2
        for s in (-1, 1):
            for t in (-1, 1): plate(B, [(x + s * 1.66, m + t * (b - a - .26) / 2), (x + s * 1.36, m + t * (b - a - .26) / 2), (x + s * 1.66, m)], F, F + .05, "jw_fair")      # the tablet's pointed ends
            for t in (-1, 1): q = [np.array([*B.pt(x + s * h, F - .008), z]) for h, z in ((1.53, m + t * (b - a) / 2), (1.82, m))]; bar(*q, .045, .045, "jw_fair")
            c = x + s * 2.62; t = np.linspace(0, 2 * np.pi, 19)[:-1]; plate(B, [(c + .27 * np.cos(v), m + .27 * np.sin(v)) for v in t], F - .045, F, "jw_rose", uv=rs(c, m))
            for i in (-1, 1):
                for j, z0 in ((1, a), (-1, b)): u = np.linspace(0, np.pi, 10); plate(B, [(c + i * .53 + .25 * np.cos(v), z0 + j * .25 * np.sin(v)) for v in u], F - .035, F, "jw_rose", uv=rs(c + i * .53, z0))
            for h, g in ((3.38, .05), (3.52, .05), (3.70, .10), (w - .04, .08)): bx(B, x + s * h - g / 2, x + s * h + g / 2, F - .025, F + .01, a, b, "jw_fair")
    for z in (9.50, 10.92): bx(B, x - w, x + w, F - .02, F + .01, z - .02, z + .02, "jw_fair")
    bx(B, x - w, x + w, F - .07, F + .1, 11.86, 11.92, "jw_fair"); bx(B, x - w, x + w, F - .02, F + .1, 11.92, 12.0, "jw_fair")
    for s in (-1, 1):      # its two lower corners come down in a scroll with a waved edge
        plate(B, [(x + s * h, z) for h, z in ((w, 8.55), (2.20, 8.55), (2.32, 8.10), (2.52, 8.13), (2.74, 8.09), (2.94, 8.03), (3.08, 7.97), (3.28, 8.01), (3.48, 7.95), (3.70, 7.99), (w, 7.94))], F - .01, W_, "jw_ring", uv=lambda T: np.stack([T[..., 0] * .95, -(.36 + (8.55 - T[..., 1]) / .6 * 1.25)], -1))
    if lettered:
        import json
        for o, h in json.loads(HERE.with_name("sign.json").read_text()): plate(B, o, F - .07, F, "jw_gold", holes=h); [plate(B, list(g.exterior.coords)[:-1], F - .012, F, "jw_groove") for g in edge(o)]
def west_front(M, yb):
    """three great arches between two pylons and the towers, under a tiled eave (seen from the street, b along it to the right, d inwards)"""
    B = M.back(yb); X = (-11.7, 0, 11.7); D = .6; A = [arch(x, 4.66, CR, 0, 1.2, None, 1.03, "jw_ring", 26) for x in X]; wall(B, -15.8, 15.8, D, -.4, 14.5, A, "jw_ashlar")
    for x in X:
        for s in (-1, 1):      # the band runs on down to the base; the stops cut into the arch's inner edge
            q = np.array([(x + s * 2.33, 2.15), (x + s * 3.36, 2.15), (x + s * 3.36, SP), (x + s * 2.33, SP)]); p = pts(B, q[:, 0], np.full(4, D - .05), q[:, 1]); u = np.array([(0, 0), (0, -2), (1.05, -2), (1.05, 0)]); emit("jw_ring", [p[[0, 1, 2]], p[[0, 2, 3]]], uv=[u[[0, 1, 2]], u[[0, 2, 3]]])
            for h in (2.33, 3.36): bx(B, x + s * h - .002, x + s * h + .002, D - .05, D, 2.15, SP, "jw_fair")
            for t in (3.0, 47.0, 85.5): t = np.radians(t); e = np.array([s * np.cos(t), np.sin(t)]); n = np.array([-e[1], e[0]]); c = np.array([x, SP]); plate(B, [tuple(c + e * r + n * h) for r, h in ((2.36, -.13), (2.28, -.10), (2.20, -.05), (2.22, .02), (2.27, .05), (2.36, .13))], D - .05, D + .5, "jw_fair")
    # the base course between the arches, its ends the arches' feet
    for a, b in ((-15.8, -13.8), (-9.6, -7.6), (-4.2, -2.1), (2.1, 4.2), (7.6, 9.6), (13.8, 15.8)): foot(B, a, b, D, (abs(a) < 15 and abs(abs(a) - 4.2) > .1 and abs(abs(a) - 7.6) > .1, abs(b) < 15 and abs(abs(b) - 4.2) > .1 and abs(abs(b) - 7.6) > .1), inner=1.8)
    for c in [x + s * 3.0 for x in X for s in (-1, 1)]: plate(B, [(c - .22, 1.13), (c + .22, 1.13), (c + .22, 1.57), (c - .22, 1.57)], D - .165, D - .14, "jw_rose", uv=lambda T, c=c: (T - (c, 1.35)) + .3)
    # the porch: white plaster over a dark dado, a dark timber ceiling, three gates in dark stone rings
    wall(B, -14.6, 14.6, 5.4, -.1, 4.3, [arch(x, 3.0, 3.25, 0, 1.2, None if x == 0 else "jw_dark", .73, "jw_dado", 18) for x in X], "jw_plaster", inner="jw_dado"); flat(B, -14.6, 14.6, 0, 6.6, .16, "jw_granite"); bx(B, -14.6, 14.6, 5.15, 5.42, 4.27, 5.62, "jw_beam"); flat(B, -14.6, 14.6, 1.78, 5.45, 5.6, "jw_beam")
    for x in np.arange(-13.6, 14, 1.7): bx(B, x - .11, x + .11, 1.8, 5.2, 5.28, 5.6, "jw_beam")
    [end(B, s * 14.6, [(1.8, -.1), (5.45, -.1), (5.45, 5.62), (1.8, 5.62)], "jw_plaster") for s in (-1, 1)]; wall(B, -14.6, 14.6, 1.8, 0, 5.62, [arch(x, 4.66, CR, 0, .01, None, 0, n=18) for x in X], "jw_plaster")
    for a, b in ((-14.6, -13.2), (-10.2, -1.5), (1.5, 10.2), (13.2, 14.6)): bx(B, a, b, 5.34, 5.41, .16, 1.42, "jw_dado")
    for x in X:
        for s in (-1, 1): a, b = sorted((x + s * 1.5, x + s * 2.23)); bx(B, a, b, 5.35, 5.41, 1.42, 1.78, "jw_dado")
        if x: gate(B, x, 3.0, 3.25, 6.3, .16, 14); bx(B, x - .05, x + .05, 6.24, 6.32, .16, 3.22, "jw_urn")
    # the middle gate looks through to the field: a passage under the stand to the podium's middle arch
    wall(B, -1.6, 1.6, 6.55, .1, 3.35, [arch(0, 2.2, 2.75, .70, .05, None, 0, n=14)], "jw_urn"); gate(B, 0, 2.2, 2.75, 6.58, .70, 12, "jw_star"); bx(B, -.05, .05, 6.5, 6.6, .16, 2.75, "jw_urn"); y = yb - 3.2
    for s in (-1, 1): end(B, s * 1.6, [(6.6, -.1), (y, -.1), (y, 3.35), (6.6, 3.35)], "jw_beige")
    flat(B, -1.6, 1.6, 6.6, y, .03, "jw_granite"); flat(B, -1.6, 1.6, 6.6, y, 3.35, "jw_beige"); wall(M, -2.1, 2.1, 3.2, -.3, 3.6, [arch(0, 3.2, 3.35, 0, .02, None, 0, n=12)], "jw_beige")
    for x, w in ((-11.7, 4.05), (0, 4.12), (11.7, 4.05)):
        a, b = x - w, x + w
        with raised(.2):
            frieze(B, x, w, x == 0); sweep(B, a, b, [(.58, 11.98), (.58, 13.3)], "jw_recess"); [dougong(B, x + i * 1.66) for i in range(-2, 3)]; [cloudlet(B, x + i * 1.66 + .83) for i in range(-2, 2)]; bx(B, a, b, -.2, .12, 13.13, 13.27, "jw_fair")
        # the eave: two rows of stone rafters, rolls of tile, the parapet with its stepped end blocks
            sweep(B, a, b, [(.6, 13.27), (-.3, 13.3), (-.3, 13.42), (-.62, 13.46), (-.62, 13.66), (.5, 14.62), (.62, 14.62)], "jw_tiles"); n = 31
            for i in range(n): c = a + (i + .5) * (b - a) / n; bx(B, c - .055, c + .055, -.42, .1, 13.29, 13.40, "jw_fair"); bx(B, c - .055, c + .055, -.74, -.25, 13.46, 13.57, "jw_fair"); bar((*B.pt(c, -.68), 13.67), (*B.pt(c, .5), 14.66), .13, .12, "jw_tiles")
        with raised(.38):
            bx(B, a, b, .42, .95, 14.35, 14.52, "jw_fair"); bx(B, a, b, .48, .95, 14.5, 15.0, "jw_stone"); bx(B, a, b, .40, 1.0, 15.0, 15.14, "jw_fair")
            for s in (-1, 1):
                for u, z0, z1, o in ((1.15, 14.42, 15.02, .1), (.82, 15.0, 15.42, .1), (.42, 15.4, 15.62, .1)): c, e = sorted((x + s * w, x + s * (w - u))); bx(B, c, e, .48 - o, 1.05, z0, z1, "jw_fair")
                c = x + s * (w - .45); [bx(B, c - h, c + h, .33, .4, z, z + .07, "jw_fair") for h, z in ((.3, 14.62), (.22, 14.86), (.3, 15.1))]
    for s in (-1, 1):
        a, b = sorted((s * 4.17, s * 7.63)); t = 16.3; bx(B, a, b, -.8, 1.5, -.4, t - .5, "jw_ashlar"); bx(B, a - .06, b + .06, -.86, 1.56, t - .5, t, "jw_fair"); p = B.pt(s * 5.9, .3); bar((*p, t), (*p, 20.9), .1, .1, "jw_steel")
        foot(B, a - .1, b + .1, -.8, inner=.9); c = s * 5.9; foot(B, c - 1.05, c + 1.05, -2.05, inner=-1.0); 
        with raised(BASE - 1.97): lamp(B.pt(c, -1.5))
        foot(B, *sorted((s * 15.75, s * 23.2)), 0); C = M.back(yb - 1.0); foot(C, *sorted((s * 22.9, s * 26.6)), 0)


# ------------------------------------------------------------------------------------------------ the two stone stands
MW = Rect(lo(.5, 70.45), lo(1.5, 70.45)); ME = Rect(lo(0, -70.7), lo(-1, -70.7))      # a along the front seen from the field, y back from it
def urn(p, z, r, h, turn):
    """the bronze ting on a tower: a deep round pot on a foot, two handles bent upwards"""
    lathe(p, [(r * .62, z), (r * .5, z + .12 * h), (r * .82, z + .22 * h), (r, z + .38 * h), (r * .98, z + .5 * h), (r * .74, z + .64 * h), (r * .74, z + .7 * h), (r * .98, z + .74 * h), (r * .98, z + .82 * h), (0, z + .82 * h)], "jw_urn", 16)
    for q in (-1, 1): a = (*(p + turn * q * r * .9), z + .6 * h); b = (*(p + turn * q * r * 1.24), z + .7 * h); c = (*(p + turn * q * r * 1.2), z + h); bar(a, b, .14, .14, "jw_urn"); bar(b, c, .14, .14, "jw_urn")
def tower(M, a0, a1, y0, y1, z0, z1, steps, zu, hu, front, back):
    """a square tower: moulded head with its little brackets, stepped roof, urn; front and back its windows"""
    wall(M, a0, a1, y0, z0, z1, front, "jw_stone"); B = M.back(y1); wall(B, -a1, -a0, 0, -.4, z1, back, "jw_ashlar" if len(steps) == 5 else "jw_stone")
    for a in (a0, a1): end(M, a, [(y0, -.4), (y1, -.4), (y1, z1), (y0, z1)], "jw_stone")
    P = Path([M.pt(a0, y0), M.pt(a1, y0), M.pt(a1, y1), M.pt(a0, y1)][::-1], True)      # clockwise from above would face in: d < 0 is outside... kept to the left
    s = 1 if ((P.at(0, 1)[0] - M.pt((a0 + a1) / 2, (y0 + y1) / 2)) ** 2).sum() > ((P.at(0, 0)[0] - M.pt((a0 + a1) / 2, (y0 + y1) / 2)) ** 2).sum() else -1
    for za, zb, o in ((z1 - .34, z1, .10), (z1 - .50, z1 - .34, .05), (z1 - 1.72, z1 - 1.6, .06)): sweep(P, 0, P.L, [(0, za), (s * o, za), (s * o, zb), (0, zb)], "jw_plain")
    for i in range(4):
        n = 5; u0, u1 = P.s[i], P.s[i + 1]
        for t in np.linspace(u0 + .5, u1 - .5, n): bx(P, t - .24, t + .24, 0, s * .09, z1 - 1.5, z1 - .55, "jw_carve")
    c = ((a0 + a1) / 2, (y0 + y1) / 2); w, h = (a1 - a0) / 2, (y1 - y0) / 2; z = z1
    for i, dz in enumerate(steps):
        f = (.93 if len(steps) < 5 else .80) - (.60 if len(steps) < 5 else .47) * (i / (len(steps) - 1)) ** .8; bx(M, c[0] - w * f, c[0] + w * f, c[1] - h * f, c[1] + h * f, z - .05, z + dz, "jw_worn"); z += dz
    bx(M, c[0] - .62, c[0] + .62, c[1] - .62, c[1] + .62, z - .05, zu + .02, "jw_worn"); urn(M.pt(*c), zu, .98 if hu > 1.4 else .82, hu, M.e)
def rowsteps(M, a, b, y, z, dy, dz, n, mat): sweep(M, a, b, [q for i in range(n) for q in ((y + dy * i, z + dz * i), (y + dy * i, z + dz * (i + 1)))] + [(y + dy * n, z + dz * n)], mat)
def benches(M, a, b, y, z, node="stands"):
    """a row of the stands' stone benches: a slab over the step's edge, on short blocks, the dark gap between them under its lip"""
    bx(M, a, b, y - .1, y + .3, z, z + .06, "jw_slab", node); bx(M, a, b, y - .012, y + .02, z - .11, z, "jw_shade", node)
    n = max(2, round((b - a) / .95)); [bx(M, u, u + .34, y - .09, y + .01, z - .11, z + .01, "jw_bench", node) for u in np.linspace(a, b - .34, n + 1)]
def gate(M, x, w, crown, y, z, n=16, mat="jw_iron"):
    """a lattice gate filling an arch"""
    c = np.linspace(-w / 2, w / 2, n + 1); t = np.maximum(np.minimum(crown - w / 2 + np.sqrt(np.maximum(w * w / 4 - c ** 2, 0)), crown), z + .05); f = lambda i, h: (*M.pt(x + c[i], y), h)
    for i in range(n): emit(mat, [[f(i, z), f(i + 1, z), f(i + 1, t[i + 1])], [f(i, z), f(i + 1, t[i + 1]), f(i, t[i])]], uv=[[(c[i], 0), (c[i + 1], 0), (c[i + 1], t[i + 1])], [(c[i], 0), (c[i + 1], t[i + 1]), (c[i], t[i])]])
def stand(M, west):
    if west: pod, st0, st1, dv0, dv1, dk, y0, n, P, H, ta, zt, yt, yb, zp, zw, zl, zm = 20.1, 20.2, 21.9, 22.0, 22.4, 4.0, 6.5, 14, .75, .4357, (15.8, 23.1), 16.5, 17.5, 25.8, 5.45, 4.83, 2.5, 4.44
    else: pod, st0, st1, dv0, dv1, dk, y0, n, P, H, ta, zt, yt, yb, zp, zw, zl, zm = 21.3, 21.5, 23.2, 23.3, 23.9, 4.3, 7.3, 13, .745, .35, (15.8, 23.0), 14.6, 17.0, 24.6, 5.35, 5.05, 2.7, 4.40
    bars_ = 5.72; zt0 = dk + n * H; Y = y0 + n * P; low = 17.6 if west else 18.6
    # the podium: a flat middle with three arches, a rounded shoulder and a wing each side
    ops = [arch(x, w, cr, 0, 3.2, None if west and x == 0 else "jw_dark", .62, "jw_carve", 14) for x, w, cr in ((-bars_, 3.8, 3.3), (0, 4.1, 3.55), (bars_, 3.8, 3.3))]; wall(M, -9.75, 9.75, 0, -.3, dk, ops, "jw_stone", inner="jw_stone")
    if not west: [(gate(M, x, w, cr, .3, -.05, mat="jw_grille"), bx(M, x - .06, x + .06, .26, .34, -.05, cr - .02, "jw_press")) for x, w, cr in ((-bars_, 3.8, 3.3), (0, 4.1, 3.55), (bars_, 3.8, 3.3))]
    t = np.linspace(0, np.pi, 9); sh = [(11.6 - 1.85 * np.cos(q), .72 - .72 * np.sin(q)) for q in t]
    F = [(-pod, .85)] + [(-a, y) for a, y in sh[::-1]][:-1] + [(-9.75, 0), (9.75, 0)] + sh[1:] + [(pod, .85)]; F = Path([M.pt(a, y) for a, y in F]); i0, i1 = F.s[1], F.s[9]
    for s in (-1, 1):
        a, b = (F.s[1], F.s[9]) if s < 0 else (F.s[10], F.s[18]); sweep(F, a, b, [(0, -.3), (0, dk)], "jw_stone")
        wall(M, *sorted((s * 13.45, s * pod)), .85, -.3, dk, [win(s * x, .85, 1.7, 3.05, .22, "jw_lattice") for x in (15.0, 17.1)], "jw_stone"); bx(M, s * 11.6 - .42, s * 11.6 + .42, -.02, .03, 1.62, 3.1, "jw_plain"); bx(M, s * 11.6 - .34, s * 11.6 + .34, -.03, .04, 1.7, 3.02, "jw_dark")
    sweep(F, 0, F.L, [(0, dk - .32), (-.10, dk - .28), (-.10, dk - .02), (-.04, dk), (-.04, dk + .12), (0, dk + .12)], "jw_plain")
    balus(F, F.s[9], F.s[10], .0, dk + .1, zp - dk - .22, posts=True)
    for a, b, h in ((F.s[1], F.s[9], zp - .2), (F.s[10], F.s[18], zp - .2), (0, F.s[1], zw), (F.s[18], F.L, zw)): balus(F, a, b, .0, dk + .1, h - dk - .22)
    deck = [M.pt(a, y) for a, y in ((-pod, .85), (pod, .85), (pod, y0), (-pod, y0))]; flat(M, -pod, pod, .85, y0, dk, "jw_bench"); flat(M, -9.8, 9.8, .02, .9, dk, "jw_bench"); [flat(M, *sorted((s * 9.7, s * 13.4)), .15, .9, dk, "jw_bench") for s in (-1, 1)]
    for s in (-1, 1):
        q = lambda a, b: tuple(sorted((s * a, s * b)))
        # the low platform beside the wing, and from it the long stair up to the tower
        sweep(M, *q(low, dv0), [(-.45, -.3), (-.45, WALK)], "jw_stone"); end(M, s * low, [(-.45, -.3), (.85, -.3), (.85, WALK), (-.45, WALK)], "jw_stone"); flat(M, *q(low, dv1), -.45, .86, WALK, "jw_bench"); flat(M, *q(pod - .05, dv1), .8, 1.7, WALK, "jw_bench"); balus(M, *q(low, dv0), -.45, WALK, zl - WALK - .12)
        balus(Rect(M.pt(s * low, -.4 if s > 0 else .85), M.pt(s * low, .85 if s > 0 else -.4)), 0, 1.25, -.24, WALK, zl - WALK - .12, posts=False)
        zs = zt0 if not west else 9.5; m = int(round((zs - WALK) / .183)); r = (zs - WALK) / m; tr = (Y - .1 - 1.6) / m; rowsteps(M, *q(st0 - .06, st1 + .1), 1.6, WALK, tr, r, m, "jw_bench")
        if west: flat(M, *q(st0 - .06, st1 + .1), Y - .1, yt + .1, zs, "jw_bench")
        end(M, s * (pod - .0), [(.85, -.3), (.85, dk), (y0, dk), (y0, -.3)], "jw_stone"); fy = lambda y: WALK + (y - 1.6) / tr * r; yd = 1.6 + (dk - WALK) / r * tr
        S = Rect(M.pt(s * pod, .9), M.pt(s * pod, 2.0)); balus(S, 0, yd - 1.0, -.24 if s < 0 else 0, dk + .02, .93)      # the deck's edge along the stair
        for u in np.arange(1.7, yd, 1.2): bx(M, *q(st0 - .1, st0 + .14), u, u + .22, fy(u) - .1, dk + .1, "jw_plain") if fy(u) < dk - .3 else None
        sl = [(-.45, -.3), (-.45, WALK + .95), (1.3, WALK + .95), (1.7, WALK + .9), (Y, fy(Y) + .9), (yt + .3, fy(Y) + .9), (yt + .3, -.3)]; end(M, s * (dv0 + dv1) / 2, sl, "jw_plain", th=dv1 - dv0)      # the wall between stand and terrace
        rail(M, [(s * (dv0 + .1), 7.4, fy(7.4) + .88), (s * (dv0 + .1), Y, fy(Y) + .88)], h=1.0, bars=(1.0, .12), posts=.6, w=.045)
    # the rows, two ways in through them from the deck
    V = ((10.6, 13.4) if west else (10.95, 13.65)); cut = 6; hz = dk + (cut + 1) * H
    for i in range(n):
        y, z = y0 + P * i, dk + H * i; runs = [(-st0, st0)] if i >= cut else [(-st0, -V[1]), (-V[0], V[0]), (V[1], st0)]
        for a, b in runs: sweep(M, a, b, [(y, z), (y, z + H), (y + P, z + H)], "jw_bench")
        A = ([(-V[0] + .25, -V[0] + 1.35), (V[0] - 1.35, V[0] - .25), (-V[1] - 1.35, -V[1] - .25), (V[1] + .25, V[1] + 1.35)] if west else [(-.6, .6), (V[0] - 1.35, V[0] - .25), (-V[1] - 1.35, -V[1] - .25)]) + ([(-st0 + .1, -st0 + 1.2), (st0 - 1.2, st0 - .1)] if west else [])
        for a, b in A: bx(M, a, b, y - P / 2, y + .01, z - .01, z + H / 2, "jw_bench"); bx(M, a, b, y - .006, y + P / 2, z + H - .01, z + H + .006, "jw_aisle")
        if west and 0 < i < n - 1: [benches(M, *sorted((q * (V[1] + 1.45), q * (st0 - 1.3))), y, z + H) for q in (-1, 1)]
        B = ([(-9.1, 9.1)] if i <= cut else [(-10.7, -2.2), (2.2, 10.7)]) if west else [(-V[0] + .3 if i <= cut else -V[1], -.7), (.7, V[0] - 1.45), (-st0 + .4, -V[1] - 1.45), (V[1] + .3 if i <= cut else V[0], st0 - .4)]
        for a, b in B: w = int((b - a) / PITCH + 1e-6); s = (a + b) / 2 + PITCH * (np.arange(w) - (w - 1) / 2); seat(NAVY, pts(M, s, np.full(w, y + .04), z + H), M.at(s, 0 * s)[1])
    for s in (-1, 1):
        q = lambda a, b: tuple(sorted((s * a, s * b))); yc = y0 + cut * P; prof = [(y0 - .02, dk)] + [p for i in range(cut) for p in ((y0 + P * i, dk + H * (i + 1)), (y0 + P * (i + 1), dk + H * (i + 1)))]
        for a in V: end(M, s * a, prof + [(yc, dk + H * cut), (yc + 3, dk + H * cut), (yc + 3, dk)], "jw_beige"); e = .1 if a == V[1] else -.1; end(M, s * (a + e), [(y0 - .1, dk), (y0 - .1, dk + .75), (yc + .1, hz + .3), (yc + .1, hz - 1.0), (y0 + .6, dk)], "jw_plain", th=.2); rail(M, [(s * (a + e), y0, dk + .72), (s * (a + e), yc, hz + .22)], h=.7, mat="jw_white" if not west else "jw_steel", bars=(1.0,), posts=1.1)
        flat(M, *q(*V), y0 - .1, yc + 3, dk + .005, "jw_bench"); sweep(M, *q(*V), [(yc, hz), (yc, hz - .45), (yc + 3, hz - .45), (yc + 3, dk)], "jw_beige"); rail(M, [(s * V[0], yc + .05, hz), (s * V[1], yc + .05, hz)], mat="jw_white" if not west else "jw_steel", posts=1.4); bx(M, *q(V[0] + .8, V[1] - .8), yc + 2.93, yc + 3.02, dk, dk + 2.1, "jw_dark")
    (west_top if west else east_top)(M, Y, zt0, yt, yb)
    # towers and the lower blocks beside them
    for s in (-1, 1):
        q = lambda a, b: tuple(sorted((s * a, s * b)))
        if west:
            fr = [win(s * 19.5, .8, 12.0, 13.3, .3)]; bk = [win(-s * 20.0, .65, a, b, .3, "jw_lattice") for a, b in ((2.5, 4.1), (7.6, 9.0), (12.35, 13.8))]
            tower(M, *q(*ta), yt, yb, 8.6, zt, (.34,) * 5, 18.2, 1.6, fr, bk)
            wall(M, *q(ta[1], 26.5), 17.5, 8.6, 12.75, [win(s * 24.8, .7, 10.6, 11.7, .3)], "jw_stone"); B = M.back(24.8); wall(B, *sorted((-s * ta[1], -s * 26.5)), 0, -.4, 12.75, [], "jw_ashlar"); end(M, s * 26.5, [(17.5, -.4), (24.8, -.4), (24.8, 12.75), (17.5, 12.75)], "jw_stone"); flat(M, *q(ta[1], 26.5), 17.5, 24.8, 12.4, "jw_bench")
            for u0, u1, y in ((ta[1], 26.6, 17.44), (ta[1], 26.6, 24.56)): bx(M, *q(u0, u1), y, y + .3, 12.45, 12.87, "jw_plain")
            bx(M, *q(26.3, 26.62), 17.44, 24.86, 12.45, 12.87, "jw_plain"); bx(M, *q(st0 + .1, st0 + 1.2), yt - .02, yt + .03, 9.5, 11.6, "jw_dark")
        else:
            tower(M, *q(*ta), yt, yb, 8.4, zt, (.42,) * 4, 16.6, 1.2, [win(s * 19.8, .72, 10.1, 11.65, .3)], [win(-s * 19.4, .65, a, b, .3) for a, b in ((2.1, 3.6), (6.6, 8.0), (10.4, 11.8))])
def west_top(M, Y, z, yt, yb):
    """the broadcast room under the flat roof"""
    flat(M, -15.8, 15.8, Y, 22, z, "jw_bench"); bx(M, -11.3, 11.3, 18.0, 25.0, z, 11.2, "jw_navy"); bx(M, -2.1, 2.1, 6.5 + 7 * .75 + .02, 18.0, 7.0, 10.15, "jw_navy")
    wall(M, -11.3, 11.3, 17.95, 11.2, 13.6, [win(x, 6.9, 12.05, 13.05, .15) for x in (-7.25, 0, 7.25)], "jw_press"); [end(M, a, [(17.95, z), (25, z), (25, 13.6), (17.95, 13.6)], "jw_press") for a in (-11.3, 11.3)]
    for s in (-1, 1):
        q = lambda a, b: tuple(sorted((s * a, s * b))); sweep(M, *q(11.3, 15.8), [(22, z), (22, 13.6)], "jw_shade"); bx(M, *q(12.2, 14.9), 21.9, 22.05, z, 12.4, "jw_dark"); bx(M, *q(11.3, 15.8), 17.6, 17.75, z, z + 1.0, "jw_shade")
        end(M, s * 15.72, [(yt, z - .5), (25.1, z - .5), (25.1, 13.7), (yt, 13.7)], "jw_shade")
    for a, b, y0, y1 in ((-18.2, 18.2, 5.15, yt - .02), (-15.8, 15.8, yt - .02, 25.4)): bx(M, a, b, y0, y1, 13.72, 14.0, "jw_roof"); flat(M, a + .05, b - .05, y0 + .05, y1, 13.70, "jw_under")
    sweep(M, -18.25, 18.25, [(5.1, 13.62), (5.1, 14.06), (5.3, 14.06), (5.3, 13.62)], "jw_roof", close=True)
    for x in np.linspace(-17.6, 17.6, 12): bar(M.pt(x, 5.4).tolist() + [13.62], M.pt(x, 17.3).tolist() + [13.42], .12, .3, "jw_under"); bar(M.pt(x, 17.3).tolist() + [12.8 if abs(x) < 15.6 else 13.3], M.pt(x, 10.8).tolist() + [13.55], .1, .14, "jw_under")
    for y in (9.2, 13.2): bar(M.pt(-18, y).tolist() + [13.6], M.pt(18, y).tolist() + [13.6], .1, .16, "jw_under")
    west_front(M, yb)
def east_top(M, Y, z, yt, yb):
    """the plain wall behind the last row, its windows and doors, the two flag poles"""
    flat(M, -15.8, 15.8, Y - .02, yt + .05, z, "jw_bench"); w = [win(s * x, .72, 10.1, 11.65, .3) for s in (-1, 1) for x in (3.2, 6.4, 9.5, 12.6)] + [win(0, .72, 10.1, 11.65, .3)] + [win(s * 15.0, .95, z + .02, z + 2.5, .35, "jw_dark") for s in (-1, 1)]
    wall(M, -15.8, 15.8, yt, z - .4, 14.75, w, "jw_stone"); sweep(M, -15.8, 15.8, [(yt, 14.35), (yt - .08, 14.35), (yt - .08, 14.75), (yt + .5, 14.75), (yt + .5, 14.0)], "jw_plain"); flat(M, -15.8, 15.8, yt + .5, yb, 14.0, "jw_roof")
    front_wall(M, yb, -1.55)
def front_wall(M, yb, dz=0.):
    """the street front: three great arches between two pylons and the towers, under a tiled eave (seen from outside, b along it); dz lower at the east"""
    B = M.back(yb); X = (-11.7, 0, 11.7); wall(B, -15.8, 15.8, .6, -.4, 14.6 + dz, [arch(x, 4.7, 5.2, 0, 1.7, None, 1.15, "jw_carve", 18) for x in X], "jw_stone")
    # the porch behind them: pale plaster, a dark ceiling, three wide arches with lattice gates at its back
    wall(B, -14.6, 14.6, 5.4, -.1, 5.7, [arch(x, 3.5, 3.95, 0, .9, "jw_dark", .5, "jw_plain", 16) for x in X], "jw_plaster"); flat(B, -14.6, 14.6, 0, 6.3, .16, "jw_granite"); flat(B, -14.6, 14.6, 2.25, 5.45, 5.65, "jw_dark"); [end(B, s * 14.6, [(2.25, -.1), (5.45, -.1), (5.45, 5.7), (2.25, 5.7)], "jw_plaster") for s in (-1, 1)]
    for x in X:
        gate(B, x, 3.5, 3.95, 5.75, .16)      # the lattice gate
        w = 3.35 if x == 0 else 3.2; z = 8.0 + dz * .6; bx(B, x - w, x + w, .52, .62, z + .5, z + 3.0, "jw_plain"); bx(B, x - w + .9, x + w - .9, .52, .62, z, z + .55, "jw_plain")      # the sunk panel over the arch, its corners cut in; no lettering on it
        for i in range(5): bx(B, x + (i - 2) * 1.2 - .5, x + (i - 2) * 1.2 + .5, .47, .54, z + .85, z + 2.6, "jw_plain")
    for a, b in ((-15.75, -7.7), (-4.1, 4.1), (7.7, 15.75)):      # the eave: brackets, two courses of tile, the parapet over it
        flat(B, a, b, -.3, .6, 13.18 + dz, "jw_recess"); sweep(B, a, b, [(.57, 12.0 + dz), (.57, 13.18 + dz)], "jw_recess")
        for x in np.arange(a + .45, b - .2, .86): bx(B, x - .17, x + .17, -.1, .6, 12.65 + dz, 13.16 + dz, "jw_plain"); bx(B, x - .3, x + .3, .2, .6, 12.15 + dz, 12.68 + dz, "jw_plain")
        sweep(B, a, b, [(.6, 13.18 + dz), (-.4, 13.2 + dz), (-.4, 13.42 + dz), (.45, 14.2 + dz), (.6, 14.2 + dz)], "jw_tile"); bx(B, a, b, .35, .95, 14.15 + dz, 14.95 + dz, "jw_stone"); bx(B, a + 1.6, b - 1.6, .32, 1.0, 14.9 + dz, 15.35 + dz, "jw_plain")
    for s in (-1, 1):
        a, b = sorted((s * 4.17, s * 7.63)); t = 16.3 + dz; bx(B, a, b, -.8, 1.5, -.4, t - .5, "jw_stone"); bx(B, a - .06, b + .06, -.86, 1.56, t - .5, t, "jw_plain"); p = B.pt(s * 5.9, .3); bar((*p, t), (*p, 20.9 if not dz else 19.6), .1, .1, "jw_steel")
        bx(B, a - .3, b + .3, -1.15, .6, -.4, 1.8, "jw_plain"); bx(B, s * 5.9 - 1.1, s * 5.9 + 1.1, -2.4, -1.1, -.4, 1.55, "jw_plain"); lathe(B.pt(s * 5.9, -1.75), [(.35, 1.55), (.3, 1.9), (.1, 2.1), (.08, 2.5), (.26, 2.6), (.26, 3.35), (.1, 3.55), (0, 3.6)], "jw_urn", 8)
        bx(B, *sorted((s * 15.75, s * 22.8)), -.22, .3, -.4, 1.8, "jw_plain")
stand(MW, True); stand(ME, False)
for s in (-1, 1):      # the pale bench blocks beside the west stand, and the walls at their far ends
    for i in range(19):
        d0, d1, z0, z1 = drow(i); a, b = sorted((WC + s * 22.35, WC + s * 27.9)); sweep(R, a, b, [(d0, z0), (d0, z1), (d1, z1)], "jw_bench", "terrace")
        g, h = sorted((WC + s * 22.45, WC + s * 23.65)); bx(R, g, h, d0 - TR / 2, d0 + .01, z0 - .01, z0 + RI / 2, "jw_bench", "terrace") if i else None      # the stair beside the stand
        if 0 < i < 18: benches(R, *sorted((WC + s * 23.8, WC + s * 27.5)), d0, z1, "terrace")
    flat(R, a, b, -.1, 1.6, WALK, "jw_bench", "terrace"); sweep(R, a, b, [(0, -.3), (0, WALK)], "jw_stone", "terrace"); end(R, WC + s * 27.95, [(0, -.3), (0, WALK + .5), (1.7, WALK + .55), (4.6, AISLE + .4), (6.85, AISLE + .4), (17.6, TOP + .8), (17.6, -.3)], "jw_plain", "terrace", th=.4); rail(R, [(q, .1, WALK) for q in (a, b)], h=1.0, mat="jw_white", node="rails")

# ------------------------------------------------------------------------------------------------ gates, masts
GN = Rect(lo(149.05, -1.3), lo(149.05, -2.3)); GS = Rect(lo(-149.05, 0), lo(-149.05, 1))      # along the gap, d out from the foot of the terrace
def cut(M, h, z0):
    """the walls that hold the terrace back beside a gate, and the paved way between them"""
    for s in (-1, 1): end(M, s * (h + .25), [(-.1, -.3), (-.1, z0), (1.6, z0 + .1), (4.6, AISLE + .55), (6.85, AISLE + .55), (17.3, TOP + .85), (17.9, TOP + .85), (17.9, -.3)], "jw_stone", th=.6); rail(M, [(s * (h + .25), 1.6, z0 + .1), (s * (h + .25), 17.2, TOP + .8)], h=.8, bars=(1.0,), posts=1.6)
    sweep(M, -h, h, [(-5.2, .035), (7, .035), (12, .19), (27, .19)], "jw_pave", "apron")
def gates():
    cut(GN, 6.5, 2.0); M = GN      # north: two square pylons and a pale beam between them
    for s in (-1, 1):
        a, b = sorted((s * 6.35, s * 9.6)); bx(M, a, b, 14.0, 18.6, -.4, 10.1, "jw_stone"); bx(M, a - .08, b + .08, 13.92, 18.68, 10.1, 10.6, "jw_plain"); bx(M, a - .12, b + .12, 18.0, 18.75, -.4, 1.2, "jw_granite")
    bx(M, -6.4, 6.4, 15.0, 17.4, 6.5, 8.7, "jw_stone"); bx(M, -6.4, 6.4, 14.9, 17.5, 8.4, 8.75, "jw_plain")
    cut(GS, 6.05, 2.0); M = GS; B = M.back(22.0)      # south: the gate house, towers, side doors, pylons, the wide way under a beam
    for s in (-1, 1):
        q = lambda a, b: tuple(sorted((s * a, s * b))); r = lambda a, b: tuple(sorted((-s * a, -s * b)))
        wall(B, *r(10, 14.4), 0, -.4, 10.4, [win(-s * 12.2, .5, 2.5, 3.7, .3), win(-s * 12.2, .5, 5.8, 7.0, .3)], "jw_stone"); wall(M, *q(10, 14.4), 15.6, -.4, 10.4, [win(s * 12.2, .5, 5.8, 7.0, .3)], "jw_stone"); [end(M, s * a, [(15.6, -.4), (22, -.4), (22, 10.4), (15.6, 10.4)], "jw_stone") for a in (10, 14.4)]; flat(M, *q(10, 14.4), 15.6, 22, 10.38, "jw_worn")
        for z0, z1, o in ((-.4, 1.2, .14), (9.7, 9.85, .06), (10.1, 10.45, .1)): bx(M, *q(10 - o, 14.4 + o), 15.6 - o, 22 + o, z0, z1, "jw_plain")
        for W, d in ((B, 1.2), (M, 16.8)): sg = -s if W is B else s; wall(W, *sorted((sg * 6.1, sg * 10.05)), d, -.4, 8.3, [arch(sg * 8.0, 1.6, 3.2, 0, 2.0, None, .35, "jw_carve", 10)], "jw_stone")
        for W, d in ((B, 1.2), (M, 16.8)): sg = -s if W is B else s; a, b = sorted((sg * 6.1, sg * 10.05)); sweep(W, a, b, [(d, 7.2), (d - .6, 7.25), (d - .6, 7.45), (d, 7.95)], "jw_tile")
        bx(M, *q(6.1, 10.05), 16.8, 20.8, 8.2, 8.75, "jw_plain"); bx(M, *q(6.9, 9.3), 16.9, 20.7, 8.7, 9.2, "jw_plain"); flat(M, *q(5.9, 10.05), 12, 27, .185, "jw_pave", "apron")
        bx(M, *q(4.85, 6.12), 15.4, 22.3, -.4, 10.2, "jw_stone"); bx(M, *q(4.77, 6.2), 15.3, 22.4, 10.2, 10.6, "jw_plain"); bx(M, *q(5.2, 5.8), 15.8, 21.9, 10.55, 11.1, "jw_plain")
        for d0, d1 in ((17.6, 20.2),): T = [(s * 4.87, 5.9), (s * 4.87, 7.35), (s * 3.2, 7.35)]; P = [pts(M, [x for x, _ in T], [d] * 3, [z for _, z in T]) for d in (d0, d1)]; emit("jw_stone", P); a, b = P; emit("jw_stone", [[a[0], a[2], b[2]], [a[0], b[2], b[0]]])      # the haunch under the beam
    bx(M, -4.87, 4.87, 17.6, 20.2, 7.3, 9.1, "jw_stone"); bx(M, -4.87, 4.87, 17.5, 20.3, 8.85, 9.15, "jw_plain")
    for x in np.linspace(-4, 4, 7): bx(M, x - .12, x + .12, 17.7, 17.95, 9.1, 9.75, "jw_plain"); bx(M, x - .12, x + .12, 19.85, 20.1, 9.1, 9.75, "jw_plain")
    for z in (9.45, 9.72): bx(M, -4.87, 4.87, 17.75, 17.9, z - .1, z, "jw_plain"); bx(M, -4.87, 4.87, 19.9, 20.05, z - .1, z, "jw_plain")
def masts():
    for u, v in MAST:
        p = lo(u, v); c = lo(0, 0); n = (p - c) / np.hypot(*(p - c)); e = np.array([n[1], -n[0]]); M = Rect(p, p + e); M = M if (M.n @ n) > 0 else Rect(p, p - e)      # d away from the field
        f = lambda a, d, z: np.array([*M.pt(a, d), z]); w = lambda z: 2.1 if z < 33 else 2.1 + (z - 33) / 8.7 * 1.9
        for s in (-1, 1):
            for z0, z1 in ((-.3, 11), (11, 22), (22, 33), (33, 37.3), (37.3, 41.7)): bar(f(s * w(z0), 0, z0), f(s * w(z1), 0, z1), 1.2 - z0 * .008, 1.2 - z0 * .008, "jw_mast", "masts")
            bx(M, s * 2.1 - 1.0, s * 2.1 + 1.0, -1.0, 1.0, -.4, .5, "jw_granite", "masts")
        for z in (12.5, 24.0, 35.5):      # platforms between the legs, railed
            h = w(z) + .3; bx(M, -h, h, -.75, .75, z, z + .18, "jw_head", "masts")
            for d in (-.72, .72): rail(M, [(-h, d, z + .18), (h, d, z + .18)], node="masts", posts=1.6)
        for a in (-.25, .25): bar(f(a, .9, 2.5), f(a, .9, 41.3), .06, .06, "jw_head", "masts")
        for z in np.arange(3, 41, .9): bar(f(-.25, .9, z), f(.25, .9, z), .04, .04, "jw_head", "masts")
        for z in np.arange(4, 41, 5.5): bar(f(0, .9, z), f(2.0, .1, z), .06, .06, "jw_head", "masts"); bar(f(0, .9, z), f(-2.0, .1, z), .06, .06, "jw_head", "masts")
        H0, H1, wb, wt = 41.6, 49.4, 6.7, 8.0; tilt = lambda z: -.24 * (z - 41.6); g = lambda t, z: f(t * (wb + (wt - wb) * (z - H0) / (H1 - H0)), tilt(z), z)      # the head leans out over the field
        for i in range(4):
            z = H0 + .7 + i * 2.13; bar(g(-1, z - .5), g(1, z - .5), .14, .18, "jw_head", "masts"); y = tilt(z)
            W_ = wb + (wt - wb) * (z - H0) / (H1 - H0)
            for x in np.linspace(-W_ + .5, W_ - .5, 13):
                o = f(x, y - .15, z); ax = np.array([*(-M.n * .93), -.37]); ax /= np.linalg.norm(ax); rt = np.array([*M.e, 0.]); up = np.cross(rt, ax); up *= np.sign(up[2]); t = np.linspace(0, 2 * np.pi, 9); C = [o + ax * .28 + (rt * np.cos(q) + up * np.sin(q)) * .45 for q in t]; D = o - ax * .2
                emit("lamp_lens", [[o + ax * .30, C[j], C[j + 1]] for j in range(8)], "masts"); emit("jw_head", [[D, C[j], C[j + 1]] for j in range(8)], "masts")
        bar(g(-1, H1), g(1, H1), .14, .14, "jw_head", "masts")
        for t in np.linspace(-1, 1, 9): bar(g(t, H0), g(t, H1), .1, .14, "jw_head", "masts")
        for i in range(8): t0, t1 = -1 + i / 4, -1 + (i + 1) / 4; a, b = (g(t0, H0), g(t1, H1)) if i % 2 else (g(t1, H0), g(t0, H1)); bar(a, b, .06, .06, "jw_head", "masts")
        bx(M, -6.7, 6.7, .1, .75, H0 - .25, H0 - .12, "jw_head", "masts"); rail(M, [(-6.6, .72, H0 - .12), (6.6, .72, H0 - .12)], node="masts", posts=2.2)
# ------------------------------------------------------------------------------------------------ the ground inside the ring
FC = np.array([.3, 3.7]); FA, FB = 87.0, 67.4; ang = np.radians(62.0); E1 = np.array([np.cos(ang), -np.sin(ang)]); E2 = np.array([-E1[1], E1[0]])      # GroundModels.FIT
def oval(t, o=0.): return FC + (FA + o) * np.cos(t)[..., None] * E1 + (FB + o) * np.sin(t)[..., None] * E2
def ground():
    t = -np.linspace(0, 2 * np.pi, 241)[:-1]; F = Path(oval(t, .10), True)
    if ((F.at(0, 1)[0] - FC) ** 2).sum() < ((F.at(0, 0)[0] - FC) ** 2).sum(): F = Path(oval(-t, .10), True)
    sweep(F, 0, F.L, [(0, -.1), (0, 1.02), (.08, 1.02), (.08, -.1)], "jw_board", "fence"); sweep(F, 0, F.L, [(-.03, 1.0), (-.03, 1.06), (.12, 1.06), (.12, 1.0)], "jw_steel", "fence")
    for s in np.arange(0, F.L, 2.5): M = Rect(F.at(s)[0], F.at(s + .1)[0]); bx(M, 0, .05, .08, .5, .0, .05, "jw_steel", "fence"); bar(np.array([*M.pt(.02, .5), .03]), np.array([*M.pt(.02, .1), .8]), .04, .04, "jw_steel", "fence")      # props behind it
    s = np.linspace(0, L, 361); P = R.at(s, .02)[0]; a = np.arctan2((P - FC) @ E2 / FB, (P - FC) @ E1 / FA); I = oval(a, .3); K = [I + (P - I) * f for f in (0, .5, 1)]; z = (.0, .012, .012); A = [np.c_[K[i], np.full(len(s), z[i])] for i in range(3)]
    for i in range(2): u, v = A[i], A[i + 1]; emit("jw_grass", np.concatenate([np.stack([u[:-1], u[1:], v[1:]], 1), np.stack([u[:-1], v[1:], v[:-1]], 1)]), "apron")
    for a, b in ((2 * R.H + 1, 2 * R.H + R.Q - 1), (4 * R.H + R.Q + 1, L - 1)): sweep(R, a, b, [(-4.85, .02), (0, .02)], "jw_track", "apron")      # the red running track, round the ends
    for a, b in ((WC - 26, WC + 26),): flat(R, a, b, -1.7, 0, .03, "jw_pave", "apron")
    for a, b, d in ((WC - 21, WC + 23, 0),):      # the dugouts in front of the west stand: seven clear shelters, blue seats
        for i in range(7):
            x = -18.6 + i * 6.05; M = MW; bx(M, x - 1.85, x + 1.85, -.72, -.66, .05, 1.75, "jw_shell"); sweep(M, x - 1.85, x + 1.85, [(-.66, 1.75), (-1.0, 1.82), (-1.75, 1.66)], "jw_shell"); [end(M, x + s * 1.85, [(-.66, .05), (-.66, 1.75), (-1.0, 1.82), (-1.7, 1.66), (-1.35, .05)], "jw_shell") for s in (-1, 1)]
            bx(M, x - 1.7, x + 1.7, -1.2, -.8, .40, .46, "jw_sky"); [bx(M, x + q * .56 - .22, x + q * .56 + .22, -.86, -.8, .46, .88, "jw_sky") for q in range(-2, 3)]; bx(M, x - 1.6, x + 1.6, -1.05, -.95, .05, .40, "jw_steel")
# ------------------------------------------------------------------------------------------------ hired for the match of 14 May 2017 (aerial and photos of the day)
def stairs(M, a, b, d0, z0, d1, z1, mat):
    n = max(1, int(round((z1 - z0) / .18))); t = (d1 - d0) / n; r = (z1 - z0) / n; sweep(M, a, b, [q for i in range(n) for q in ((d0 + t * i, z0 + r * i), (d0 + t * i, z0 + r * (i + 1)))] + [(d1, z1)], mat, "hired")
def hired(a, b, rows=20, z0=.95, back=None):
    """a scaffold stand between two local points of its front, seen from behind left to right so it rises away from the field"""
    M = Rect(lo(*a), lo(*b)); W = M.L; P, H = .78, .34; F = 1.5; n = max(2, round(W / 9.5)); xs = np.linspace(0, W, n + 1); aw = .62; X = [.7] + list(xs[1:-1]) + [W - .7]
    flat(M, 0, W, 0, F, z0, "jw_deck", "hired"); sweep(M, 0, W, [(0, z0 - .25), (0, z0)], "jw_deck", "hired"); rail(M, [(0, .05, z0), (W, .05, z0)], node="hired", posts=2.4)
    for i in range(rows):
        d, z = F + P * i, z0 + H * i; sweep(M, 0, W, [(d, z), (d, z + H), (d + P, z + H)], "jw_deck", "hired")
        for x in X: bx(M, x - aw, x + aw, d - P / 2, d + .005, z - .01, z + H / 2, "jw_mat", "hired"); sweep(M, x - aw, x + aw, [(d - .006, z + H / 2), (d - .006, z + H + .008), (d + P / 2, z + H + .008)], "jw_mat", "hired")
        for p, q in zip(X, X[1:]):
            k_ = int((q - p - 2 * aw - .12) / .5 + 1e-6); s = (p + q) / 2 + .5 * (np.arange(k_) - (k_ - 1) / 2); seat(NAVY, pts(M, s, np.full(k_, d + .06), z + H), M.at(s, 0 * s)[1])
    D, T = F + P * rows, z0 + H * rows; rail(M, [(0, D - .05, T), (W, D - .05, T)], h=1.1, node="hired", posts=2.4); sweep(M, 0, W, [(D + .0, T - .4), (D + .0, T + 1.0)], "jw_deck", "hired")
    for x in (0, W): rail(M, [(x, F, z0 + .1), (x, D - .05, T)], h=1.05, node="hired", posts=2.4); end(M, x, [(0, z0 - .25), (0, z0), (F, z0), (D, T), (D, T - .35), (F + .3, z0 - .25)], "jw_deck", "hired")
    for x in np.linspace(.1, W - .1, max(3, round(W / 3.2))):      # the scaffold under it
        for d in np.linspace(.1, D - .1, 7): z = z0 + max(0, d - F) / P * H - .1; bar(np.array([*M.pt(x, d), .0]), np.array([*M.pt(x, d), z]), .06, .06, "jw_steel", "hired")
        for q in range(1, 6): d0, d1 = np.linspace(.1, D - .1, 7)[q:q + 2]; z = z0 + max(0, d0 - F) / P * H - .2; bar(np.array([*M.pt(x, d0), .2]), np.array([*M.pt(x, d1), z]), .05, .05, "jw_steel", "hired")
    dd = np.linspace(.1, D - .1, 7)
    for d in dd[1:]:
        for z in np.arange(1.6, z0 + max(0, d - F) / P * H - .3, 2.0): bar(np.array([*M.pt(.1, d), z]), np.array([*M.pt(W - .1, d), z]), .05, .05, "jw_steel", "hired")
    for x in X[:1] + X[-1:]:      # down to the grass at each end of the front deck
        s = -1 if x < W / 2 else 1; e = 0 if s < 0 else W; S = Rect(M.pt(e, F / 2 - .55), M.pt(e, F / 2 + .55)) if s > 0 else Rect(M.pt(e, F / 2 + .55), M.pt(e, F / 2 - .55)); S = S if (S.n @ M.e) * s > 0 else Rect(S.pt(1.1, 0), S.pt(0, 0)); m = 5
        for i in range(m): bx(S, 0, 1.1, .28 * i, .28 * (i + 1), .0, z0 * (m - i) / (m + 1), "jw_deck", "hired")
        rail(S, [(0, .05, z0 * .8), (0, .28 * m, .02)], node="hired", bars=(1.0,), posts=1.3); rail(S, [(1.1, .05, z0 * .8), (1.1, .28 * m, .02)], node="hired", bars=(1.0,), posts=1.3)
def marquee(q, eave=3.6, ridge=5.4, front=(0,), floor=.35):
    """a white frame tent on four local corners; the sides in front are glazed"""
    P = np.array([lo(*p) for p in q]); f = lambda p, z: np.array([*p, z]); n = 4
    for i in range(4):
        a, b = P[i], P[(i + 1) % 4]; M = Rect(a, b); l = M.L; g = i in front; bars_ = max(2, round(l / 5)); emit("jw_deck", quad(f(a, -.05), f(b, -.05), f(b, floor), f(a, floor)), "hired"); emit("jw_glass" if g else "jw_canvas", quad(f(a, floor), f(b, floor), f(b, eave), f(a, eave)), "hired")
        for x in np.linspace(0, l, bars_ + 1): p = M.pt(x, 0); bar(f(p, 0), f(p, eave), .14, .14, "jw_white", "hired")
        bar(f(a, eave), f(b, eave), .16, .3, "jw_white", "hired")
        if g: bar(f(a, floor + 1.0), f(b, floor + 1.0), .06, .08, "jw_white", "hired"); bar(f(a, floor), f(b, floor), .1, .1, "jw_white", "hired")
    L_ = [np.hypot(*(P[(i + 1) % 4] - P[i])) for i in range(4)]; j = 0 if L_[0] >= L_[1] else 1; A, B, C, D = [P[(j + i) % 4] for i in range(4)]; m0, m1 = (D + A) / 2, (B + C) / 2; c = (m0 + m1) / 2; w = np.hypot(*(D - A)) / 2; ln = np.hypot(*(m1 - m0)); r0, r1 = m0 + (m1 - m0) * w * .8 / ln, m1 + (m0 - m1) * w * .8 / ln
    o = lambda p: p + (p - c) / np.hypot(*(p - c)) * .3; A, B, C, D = map(o, (A, B, C, D)); e = lambda p: f(p, eave + .12); t = lambda p: f(p, ridge)
    emit("jw_canvas", np.concatenate([quad(e(A), e(B), t(r1), t(r0)), quad(e(C), e(D), t(r0), t(r1)), [[e(B), e(C), t(r1)], [e(D), e(A), t(r0)]]]), "hired")
def works():
    hired((-86.4, -13.6), (-87.2, 14.6)); hired((-80.2, -34.8), (-87.1, -15.4)); hired((-61.6, -55.4), (-79, -35.6))
    hired((90.6, 22.6), (90.9, -5)); hired((90.9, -8), (86.4, -34.6)); hired((82.6, -38.2), (63.6, -56.6))
    marquee([(70, 54), (88.5, 66), (110, 33), (92, 22)], front=(3, 0), eave=4.0, ridge=6.0, floor=.9); marquee([(103, 52.5), (110.5, 56), (120, 38.5), (112.4, 34)], front=())
    marquee([(121.5, -9.5), (131, -12), (116, -53.5), (106.8, -48.8)], front=(3,), eave=4.0, ridge=5.8); marquee([(132, -14), (141.5, -18), (135, -33.5), (127, -28.5)], front=())
    marquee([(-86, 57.5), (-76.5, 55), (-91, 17.5), (-101, 20.5)], front=(1,), eave=4.0, ridge=5.8, floor=.9); marquee([(-100.5, 55.5), (-89, 57.5), (-95.6, 42), (-104.5, 46)], front=())
    for a, b, c, d in ((-121, -110, -49, 49), (-160, -121, -4.6, 4.6)):      # the covered way from the south gate, open below its dull pale roof
        M = Rect(lo(a, c), lo(a, d)) if b - a < 12 else Rect(lo(b, c), lo(a, c)); W, D = M.L, (b - a if b - a < 12 else d - c)
        M = M if ((M.pt(W / 2, D / 2) - lo((a + b) / 2, (c + d) / 2)) ** 2).sum() < 1 else Rect(M.pt(W, 0), M.pt(0, 0)); sweep(M, -.4, W + .4, [(-.4, 3.7), (-.4, 3.95), (D / 2, 4.5), (D + .4, 3.95), (D + .4, 3.7), (-.4, 3.7)], "jw_zinc", "hired")
        for x in np.linspace(.2, W - .2, round(W / 4.5) + 1): bar((*M.pt(x, .2), 0), (*M.pt(x, .2), 3.8), .18, .18, "jw_white", "hired"); bar((*M.pt(x, D - .2), 0), (*M.pt(x, D - .2), 3.8), .18, .18, "jw_white", "hired")
        flat(M, 0, W, 0, D, .04, "jw_pave", "hired")
        if W > 60: bx(M, .3, W / 2 - 5.2, D * .55, D * .55 + .1, .04, 3.7, "jw_navy", "hired"); bx(M, W / 2 + 5.2, W - .3, D * .55, D * .55 + .1, .04, 3.7, "jw_navy", "hired")
gates(); masts(); ground(); works()

# ------------------------------------------------------------------------------------------------ before the main entrance: the paved square, five lawns stepping down between flights of steps, the sunken plaza below
PL = Rect(lo(0, 0), lo(1, 0)); PZ, LOW, GR = .13, -5.1, .15      # along u (north), d = v (west); heights: the square, the sunken plaza, the streets around
PIT = [(-23.1, 33.4, 95.9, 163.9), (-33, 36, 163.9, 216), (-10, 10, 216, 231)]      # where the flat land is cut away for them: u from, to, v from, to
def pavers(cols, rows, per, size=512, joint=2, dark=.6, vary=6, turn=False, stack=False):
    """paving in even courses, each stone its own shade"""
    a = np.zeros((size, size, 3)); h, w = size / rows, size / per
    for r in range(rows):
        y0, y1 = round(r * h), round((r + 1) * h)
        for c in range(per): o = 0 if stack else r % 2 / 2; x = np.arange(round((c + o) * w), round((c + 1 + o) * w)) % size; a[y0:y1, x] = np.array(cols[rng.integers(len(cols))], float) + rng.normal(0, vary); a[y0:y1, x[:joint]] *= dark + .15
        a[y0:y0 + joint] *= dark
    return pic(np.swapaxes(a, 0, 1) if turn else a, 2.5)
paint("jw_setts", 3.2, tex=pavers([(90, 87, 85), (84, 82, 80), (95, 90, 88), (87, 85, 80)], 16, 8, turn=True, vary=5), rough=.95)      # 0.2 by 0.4 m, lying away from the building
paint("jw_slabs", 2.64, tex=pavers([(118, 105, 95), (112, 101, 91), (123, 108, 98)], 2, 6, 384, 2, .78, 4, stack=True), rough=.95)
paint("jw_lawn", 6.0, tex=noise((58, 76, 32), 7, blot=6), rough=1.0); paint("jw_band", 2.0, tex=pavers([(72, 68, 67), (77, 72, 70), (68, 64, 64)], 10, 5, 256, 1, .8, 4), rough=.95); paint("jw_flight", 2.4, tex=pavers([(152, 132, 115), (144, 123, 107), (158, 138, 122), (137, 118, 103)], 20, 4, 512, 3, .62, 6), rough=.95)
paint("jw_black", 2.4, tex=pavers([(58, 64, 62), (64, 70, 68), (54, 60, 58)], 4, 2, 256, 1, .8, 3), rough=.55); paint("jw_low", 4.8, tex=pavers([(96, 96, 94), (103, 103, 100), (90, 91, 90), (80, 82, 82), (99, 98, 95)], 16, 6, 512, 1, .82, 4), rough=.9)
def forecourt():
    N = "forecourt"; f = lambda *a: flat(PL, *a, N); b = lambda *a: bx(PL, *a, N); W0, W1, U0, U1 = -22.7, 24.2, -15.5, 16.5; base = LOW - .3
    f(-23.1, 24.5, 95.9, 100.7, PZ, "jw_slabs"); f(U0, U1, 100.7, 112.6, PZ, "jw_setts"); f(U0, U1, 112.6, 112.86, PZ, "jw_black"); f(U0, U1, 112.86, 118.8, PZ, "jw_setts"); f(U0, U1, 118.8, 120.55, PZ, "jw_slabs"); b(U0, U1, 120.55, 120.8, base, PZ + .02, "jw_granite")
    for u0, u1 in ((-23.1, U0), (U1, 24.5)):      # the striped ways down both sides: pale slab, dark setts, then two low steps
        for i in range(10): v = 100.7 + 1.99 * i; f(u0, u1, v, v + .95, PZ, "jw_slabs"); f(u0, u1, v + .95, v + 1.99, PZ, "jw_band")
        n = 21; p, h = 43.3 / n, (PZ - LOW) / (2 * n)
        for i in range(n): v, z = 120.6 + p * i, PZ - 2 * h * i; b(u0 + .4 if u0 < 0 else u0, u1 if u0 < 0 else u1 - .3, v, v + .95, base, z, "jw_slabs"); b(u0 + .4 if u0 < 0 else u0, u1 if u0 < 0 else u1 - .3, v + .95, v + p, base, z - h, "jw_band")
    F = [((-14.7, -10.9), (-7.8, -6.2), (-.3, 3.7), (12.7, 14.2)), ((-12.9, -10.8), (-5.8, -1.4), (6.6, 10.1), (14.4, 16.4)), ((-9.4, -6.9), (-1.6, 2.6), (6.6, 8.9), (12.7, 16.4)), ((-15.2, -13), (-6.4, -4.2), (-3.7, -1.6), (5.2, 9.7), (12.6, 14.7))]
    for k_ in range(5):
        v, z = 120.8 + 8.68 * k_, PZ - 1.0 * k_; g = [(v, base), (v, z), (v + 5.2, z - .16), (v + 5.2, base)]; sweep(PL, U0, U1, g, "jw_lawn", N); [end(PL, e, g, "jw_granite", N) for e in (U0, U1)]; b(U0, U1, v + 5.2, v + 5.4, base, z - .13, "jw_black")      # a lawn, its dark kerb
        n = 7 if k_ < 4 else 8; t, r = (3.28 / n, .84 / n) if k_ < 4 else (3.0 / n, (z - .16 - LOW) / n); sweep(PL, U0, U1, [q for i in range(n) for q in ((v + 5.4 + t * i, z - .16 - r * i), (v + 5.4 + t * i, z - .16 - r * (i + 1)))][1:] + [(v + 5.4 + t * n, z - .16 - r * n)], "jw_flight", N)
        for a, c in F[k_] if k_ < 4 else (): b(a + .3 * k_, min(c + .3 * k_, U1), v + 6.3, v + 7.4, z - 1.0, z - .16 + .02, "jw_black")      # dark granite seats let into the flight
    b(-5.1, 6.9, 159.6, 164.0, base, LOW + .75, "jw_black")      # the low dark stage at the foot
    for k_ in range(5): v, z = 120.6 + 8.66 * k_, PZ - 1.0 * k_; b(24.5, 33.1, v, v + 8.66, base, z - .12, "jw_lawn"); b(24.2, 24.5, v, v + 8.66, base, z + .12, "jw_plain"); b(24.5, 33.1, v + 8.4, v + 8.66, base, z + .06, "jw_plain")      # the boxed lawns on the north side
    b(24.5, 33.1, 120.35, 120.6, base, GR + .3, "jw_plain"); f(24.5, 33.4, 95.9, 120.4, PZ, "jw_low")
    def edge(M, a, c, node=N): bx(M, a, c, 0, .35, base, GR + .12, "jw_plain", node); rail(M, [(a, .17, GR + .1), (c, .17, GR + .1)], h=1.05, posts=1.8, node=node)      # a wall that holds the street back, a rail on it
    E = lambda u0, v0, u1, v1: Rect(lo(u0, v0), lo(u1, v1)); Lw = lambda u0, v0, u1, v1: edge(E(u0, v0, u1, v1), 0, float(np.hypot(u1 - u0, v1 - v0)))
    Lw(-22.75, 118.0, -22.75, 163.9); Lw(33.45, 163.9, 33.45, 118.0) if False else Lw(33.05, 118.0, 33.05, 163.9); Lw(-33.0, 163.55, -22.7, 163.55); Lw(33.0, 163.55, 36.0, 163.55); Lw(-32.65, 163.6, -32.65, 216.3); Lw(36.35, 163.6, 36.35, 216.3); Lw(-33, 216, -10, 216); Lw(10, 216, 36.3, 216); Lw(-9.7, 216, -9.7, 231); Lw(10.0, 216, 10.0, 231)
    b(-26.0, -17.3, 159.6, 163.85, base, GR + .55, "jw_ashlar"); b(-26.1, -17.2, 159.5, 163.95, GR + .5, GR + .75, "jw_plain"); rail(PL, [(-25.9, 159.7, GR + .7), (-17.4, 159.7, GR + .7), (-17.4, 163.7, GR + .7), (-25.9, 163.7, GR + .7), (-25.9, 159.7, GR + .7)], h=.95, posts=1.4, node=N)      # the stone block at the south corner
    f(-33, 36, 163.8, 216, LOW, "jw_low"); f(-10, 7, 168, 216, LOW + .01, "jw_slabs"); n = 34; t, r = 10.2 / n, (GR - LOW) / n
    f(-10, 10, 216, 231 - 10.2, LOW, "jw_slabs"); sweep(PL, -10, 10, [q for i in range(n) for q in ((231 - 10.2 + t * i, LOW + r * i), (231 - 10.2 + t * i, LOW + r * (i + 1)))] + [(231, GR)], "jw_flight", N); [rail(PL, [(u, 231 - 10.2, LOW), (u, 231, GR)], h=.95, posts=2.6, node=N) for u in (-9.3, -4.6, 4.9, 9.6)]
    for i in range(24): v = 166 + 2.07 * i; f(17, 24, v, v + .95, LOW + .01, "jw_slabs"); f(17, 24, v + .95, v + 2.07, LOW + .01, "jw_band")
forecourt()
TREES = [(-27, v, GR, 6.5) for v in (122, 128, 134, 141, 150, 157)] + [(12.4, v, LOW, 7.0) for v in (169, 173.5, 178.5, 183.5, 187)] + [(12.8, v, LOW, 6.6) for v in (195, 200.5, 206, 211.5)] + [(-28.4, v, LOW, 7.2) for v in np.arange(170, 214, 5.6)] + [(28.4, v, LOW, 6.5) for v in (171, 176.5, 183, 190)] + [(28.7, v, z, 4.2) for v, z in ((125, 0), (134, -1), (143, -2), (152, -3), (160, -4))]
def cut_land(path):
    """the flat land and its paving taken out where the square and the pit are: every triangle clipped along the rectangles"""
    q = Kit(path); tot = 0
    def out(T, box):      # what is left of triangles T (n, 3, 3: u, v, y) outside the box
        keep, now = [], [t for t in T]
        for ax, val, sg in ((0, box[0], -1), (0, box[1], 1), (1, box[2], -1), (1, box[3], 1)):
            nxt = []
            for P in now:
                d = sg * (P[:, ax] - val); o, i = [], []
                for a in range(len(P)):
                    c = (a + 1) % len(P); (o if d[a] > 0 else i).append(P[a])
                    if (d[a] > 0) != (d[c] > 0): x = P[a] + (P[c] - P[a]) * d[a] / (d[a] - d[c]); o.append(x); i.append(x)
                if len(o) > 2: keep.append(np.array(o))
                if len(i) > 2: nxt.append(np.array(i))
            now = nxt
        return [np.array([p[0], p[j], p[j + 1]]) for p in keep for j in range(1, len(p) - 1)]
    for p in list(q.prims):
        if p.node not in ("bg_near_ground", "bg_near_ground_foot", "bg_plaza", "bg_roads", "bg_road_lines", "bg_road_kerbs", "bg_carparks_plain", "bg_far_water"): continue
        V = p.V.reshape(-1, 3, 3); P = np.stack([V[..., 0], -V[..., 2]], -1) - C0; T = np.stack([P @ EU, P @ EV, V[..., 1]], -1); hit = np.zeros(len(T), bool)
        for b in PIT: hit |= (T[..., 0].max(1) > b[0]) & (T[..., 0].min(1) < b[1]) & (T[..., 1].max(1) > b[2]) & (T[..., 1].min(1) < b[3])
        hit &= p.keep.reshape(-1) if p.keep.size == len(T) else True
        if not hit.any(): continue
        S = list(T[hit])
        for b in PIT: S = out(S, b)
        p.keep[hit] = False; tot += int(hit.sum())
        cl = None
        if p.node == "bg_far_water": x = q.acc(p.src["attributes"]["COLOR_0"]); x = x[p.T[hit].ravel(), :3].astype(float).mean(0) / (1.0 if x.dtype.kind == "f" else np.iinfo(x.dtype).max); cl = 255 * np.where(x < .0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)
        if p.node.startswith(("bg_near", "bg_far")) and S: S = np.array(S); xy = C0 + S[..., :1] * EU + S[..., 1:2] * EV; W = np.stack([xy[..., 0], S[..., 2], -xy[..., 1]], -1); e = np.cross(W[:, 1] - W[:, 0], W[:, 2] - W[:, 0])[:, 1] < 0; W[e] = W[e][:, ::-1]; q.add(p.mat, W, uv=W[..., [0, 2]] / 3000 + .5, node=p.node, col=cl)
    q.save(path); print("land triangles recut round the square:", tot)

def prune():
    """the paints nothing uses any more, and their pictures, out of the file"""
    use = {p.mat for p in k.prims if p.keep.any()} | {m for _, m in G}; j = k.j; old = j["materials"]; keep = [i for i, m in enumerate(old) if m["name"] in use]; at = {i: n for n, i in enumerate(keep)}; j["materials"] = [old[i] for i in keep]
    for p in k.prims:
        if p.keep.any(): p.src = dict(p.src, material=at[p.src["material"]])
    T = lambda m: [v for v in (m.get("pbrMetallicRoughness", {}).get("baseColorTexture"), m.get("emissiveTexture"), m.get("normalTexture")) if v]
    tx = sorted({v["index"] for m in j["materials"] for v in T(m)}); im = sorted({j["textures"][t]["source"] for t in tx}); tn = {t: n for n, t in enumerate(tx)}; imn = {t: n for n, t in enumerate(im)}
    for m in j["materials"]:
        for v in {id(v): v for v in T(m)}.values(): v["index"] = tn[v["index"]]
    j["textures"] = [dict(j["textures"][t], source=imn[j["textures"][t]["source"]]) for t in tx]; j["images"] = [j["images"][t] for t in im]
prune()
for (nd, m), q in G.items(): k.add(m, np.concatenate([a for a, _ in q]), uv=np.concatenate([b for _, b in q]), node=nd)
OUT.mkdir(parents=True, exist_ok=True); k.save(str(OUT / "jiangwan.glb")); tot = 0
for c, q in SEATS.items(): a = np.concatenate(q).astype("<f4"); tot += len(a); a.tofile(OUT / ("seats_%s.bin" % c)); print("%-18s %6d" % (c, len(a)))
print("seats", tot, "| triangles", {n: sum(len(a) for (nd, _), q in G.items() if nd == n for a, _ in q) for n in sorted({n for n, _ in G})}, sum(len(a) for q in G.values() for a, _ in q))
def scraps(j, B):
    """cut-off scraps of road lying loose within 60 m of the walls (under 50 square metres, joined to nothing): their triangles are folded to a point (the roads there are painted on the land, their lines stay)"""
    from PIL import Image, ImageDraw
    def acc(i): a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; w = {"VEC3": 3, "SCALAR": 1}[a["type"]]; return np.frombuffer(B, {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]], a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)
    S, W = 4, 420; n = 0; areas = []
    for name in ("bg_roads",):
        for p in [m for m in j["meshes"] if m["name"] == name][0]["primitives"]:
            P, I = acc(p["attributes"]["POSITION"]), acc(p["indices"]).reshape(-1, 3); T = P[I][..., [0, 2]] * [1, -1] - C0; q = np.stack([T @ EU, T @ EV], -1); d = np.hypot(np.maximum(np.abs(q[..., 0]) - 78.3, 0), q[..., 1]).min(1) - 70.75; near = np.flatnonzero(d < 130)
            K = {}; up = {}
            def top(a):
                while up[a] != a: up[a] = up[up[a]]; a = up[a]
                return a
            for i in near:
                c = [tuple(np.round(P[v, [0, 2]] * 4).astype(int)) for v in I[i]]
                for a in c: up.setdefault(a, a)
                for a in c[1:]: up[top(a)] = top(c[0])
                K[i] = c[0]
            G_ = {}
            for i in near: G_.setdefault(top(K[i]), []).append(i)
            # pieces a metre apart are one road
            ids = np.zeros((W * S, W * S), int); GG = []
            for g in G_.values():
                im = Image.new("L", (W * S, W * S)); dr = ImageDraw.Draw(im)
                for t in q[g]: c = [tuple((v + W / 2) * S) for v in t]; dr.polygon(c, fill=255); dr.line(c + c[:1], fill=255, width=5)
                m = np.asarray(im) > 0; hit = [i for i in np.unique(ids[m]) if i]; GG.append(list(g)); n0 = len(GG); ids[m] = n0
                for i in hit: GG[-1] += GG[i - 1]; GG[i - 1] = []; ids[ids == i] = n0
            G_ = {i: g for i, g in enumerate(GG) if g}
            out = []
            for g in G_.values():
                g = list(g); e, f = q[g, 1] - q[g, 0], q[g, 2] - q[g, 0]; area = np.abs(e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]).sum() / 2
                areas.append(area); out += g if d[g].min() < 60 and area < 50 else []
            I[out] = I[out][:, :1]; n += len(out)
    print("loose road scraps folded away:", n, "triangles;", "near roads", sorted(int(v) for v in areas))
if len(sys.argv) > 3:      # the surroundings stood 1.55 m too high (over the arches' feet): the west front's foot is 0.15 m over the field, so all of them come down
    import json, struct, os
    for f in sys.argv[3:]:
        b = open(f, "rb").read(); name = os.path.basename(f)
        if name.endswith(".glb"):
            n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); top = {c for q in j["nodes"] for c in q.get("children", [])}
            for i, q in enumerate(j["nodes"]):
                if i not in top: assert "matrix" not in q; t = q.get("translation", [0, 0, 0]); q["translation"] = [t[0], t[1] - DROP, t[2]]
            r = b[20 + n:]; mat = [i for i, m in enumerate(j["materials"]) if m["name"] == "ground"]
            if mat:      # the land stopped short of the walls (the far water showed in the gap): it goes on under their foot, painted from the same map (its picture lies flat over 3 km)
                q = R.cuts(0, L); A, B = R.at(q, 17.2)[0], R.at(q, 36.)[0]; V = np.concatenate([np.stack([A[:-1], A[1:], B[1:]], 1), np.stack([A[:-1], B[1:], B[:-1]], 1)]).reshape(-1, 2)
                P = np.stack([V[:, 0], np.full(len(V), .12 + DROP), -V[:, 1]], 1); e = np.cross(P[1::3] - P[::3], P[2::3] - P[::3])[:, 1] < 0; P = P.reshape(-1, 3, 3); P[e] = P[e][:, ::-1]; P = P.reshape(-1, 3).astype("<f4")
                raw = bytearray(r[8:]); scraps(j, raw); raw += b"\0" * (-len(raw) % 4); base = len(j["accessors"])
                for X, ty in ((P, "VEC3"), (np.tile(np.array([0, 1, 0], "<f4"), (len(P), 1)), "VEC3"), ((P[:, [0, 2]] / 3000 + .5).astype("<f4"), "VEC2")):
                    j["bufferViews"].append({"buffer": 0, "byteOffset": len(raw), "byteLength": X.nbytes, "target": 34962}); raw += X.tobytes(); a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126, "count": len(X), "type": ty}
                    if len(j["accessors"]) == base: a.update(min=X.min(0).tolist(), max=X.max(0).tolist())
                    j["accessors"].append(a)
                j["meshes"].append({"name": "bg_near_ground_foot", "primitives": [{"attributes": {"POSITION": base, "NORMAL": base + 1, "TEXCOORD_0": base + 2}, "material": mat[0]}]}); j["nodes"].append({"name": "bg_near_ground_foot", "mesh": len(j["meshes"]) - 1, "translation": [0, -DROP, 0]}); j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
                j["buffers"][0]["byteLength"] = len(raw); r = struct.pack("<II", len(raw), 0x004E4942) + bytes(raw)
            h = json.dumps(j, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4); b = struct.pack("<III", 0x46546C67, 2, 20 + len(h) + len(r)) + struct.pack("<II", len(h), 0x4E4F534A) + h + r
        else:      # the near trees' places: x, height of the foot, z, ...; none within two metres of the walls and masts, none on the open garden before the west front
            t = np.frombuffer(b, "<f4").reshape(-1, 6).copy(); t[:, 1] -= DROP; c = np.fromfile(os.path.join(os.path.dirname(f), "backdrop_trees_col.bin"), "<f4").reshape(len(t), -1); p = np.stack([t[:, 0], -t[:, 2]], 1) - C0; u, v = p @ EU, p @ EV; d = np.hypot(np.maximum(np.abs(u) - 78.3, 0), v) - 70.75
            bad = (d < 20) | ((np.abs(u) < 30) & (np.abs(v) < 101)) | ((np.abs(v) < 17) & (np.abs(u) < 176)) | np.any([(u > b[0] - 1) & (u < b[1] + 1) & (v > min(b[2], 163 if j else b[2]) - 1) & (v < b[3] + 1) for j, b in enumerate(PIT)], 0) | ((np.abs(u) < 34) & (v > 60) & (v < 164)) | (np.min([np.hypot(u - a, v - b_) for a, b_ in MAST], 0) < 5); print("trees", len(t), "taken out", bad.sum()); t, c = t[~bad], c[~bad]
            X = np.array([(*(lo(u, v) * (1, -1)), y, h) for u, v, y, h in TREES]); g = np.random.default_rng(5); t = np.concatenate([t, np.stack([X[:, 0], X[:, 2], X[:, 1], X[:, 3] * g.uniform(.9, 1.1, len(X)), X[:, 3] * .8, g.uniform(0, 3, len(X))], 1).astype("<f4")]); c = np.concatenate([c, np.array([[.05, .07, .04]], "<f4").repeat(len(X), 0)]); c.tofile(OUT / "backdrop_trees_col.bin"); b = t.tobytes()      # the ones round the square, from the aerial
        open(OUT / name, "wb").write(b)
        if name == "jiangwan_backdrop_part1.glb": cut_land(str(OUT / name))
