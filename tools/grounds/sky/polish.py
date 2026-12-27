"""Sky Stadium (Wellington Regional Stadium), as it stands in 2026: the bowl, boxes, roof, masts and drum on the measured plan.

    python tools/grounds/sky/polish.py ORIGINAL.glb OUTDIR [ORIGINAL_backdrop_part1.glb]      # writes sky.glb and seats_*.bin there

ORIGINAL.glb is the ground as build.py left it: only its ground round the stadium is kept. Plan: the 2013-14 laser survey
(tools/grounds/legacy/sky/measure: field edge, roof edges and heights, masts) and the aerial for the 36 aisles, the four
tunnels, the roof ribs and the lower roof. The section (rows, entrances, balcony, boxes, screens) was measured off two
photos whose cameras were solved on that plan: Macarthur FC, 22 November 2026 (west stand) and Japan v Spain, 31 July
2023 (south end); the north screen and the masts from All Whites v Peru, 11 November 2017 and the rail yard view.
Plan metres x east, y north, z up; the model has z = -y. s runs clockwise round the field edge from the south, d out from it.
"""
import io, json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = Path(__file__).resolve(); TG = HERE.parents[1] if (HERE.parents[1] / "glbkit.py").exists() else Path("D:/Temp/claude/wt_two/tools/grounds")
sys.path.insert(0, str(TG))
from glbkit import Kit, quad

rng = np.random.default_rng(11)
k = Kit(sys.argv[1]); OUT = Path(sys.argv[2])
for p in {(p.node, p.mat) for p in k.prims}:
    if p[0] != "concourse": k.drop(p[0], p[1], None)

# ------------------------------------------------------------------------------------------------ paints
def noise(col, amp=7, size=256, blot=3):
    a = np.array(col, float)[None, None] + np.asarray(Image.fromarray((rng.random((size // 16, size // 16)) * 255).astype("u1")).resize((size, size), 3), float)[..., None] / 255 * 2 * blot - blot + rng.normal(0, amp, (size, size, 1))
    f = io.BytesIO(); Image.fromarray(a.clip(0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
def png(im): f = io.BytesIO(); im.save(f, "PNG"); return f.getvalue()
def lines(col, dark, n=16, size=256, w=.35):
    """a ribbed sheet: n ribs to a picture, along u"""
    y = (np.arange(size) * n / size) % 1; f = np.where(y < w, dark, 1 - .12 * (y - w)); a = np.array(col, float) * np.repeat(f[:, None], size, 1)[..., None] + rng.normal(0, 2.5, (size, size, 1)); return png(Image.fromarray(a.clip(0, 255).astype("u1")))
def clad():
    """the drum's sheets: fine flat ribs, a joint every 8.6 m, faint panel lines"""
    a = np.zeros((256, 512, 3)) + (126, 130, 134); y = np.arange(256) % 16; a[y < 2] *= .93; a[np.arange(256) % 64 < 2] *= .95; a[:, :3] *= .86; a[:, 255:257] *= .95; return png(Image.fromarray((a + rng.normal(0, 2.2, (256, 512, 1))).clip(0, 255).astype("u1")))
def wave():
    """the band over the balcony in 2026: navy, a teal hill, a green one, a purple one, thin at their feet (Macarthur photo, aisles 9 to 4)"""
    W, H = 2048, 48; a = np.zeros((H * 2, W, 3)) + (50, 46, 74); x = np.arange(W) / W; y = np.arange(H * 2)[:, None] / (H * 2)
    for X, Y, c in (([.06, .10, .15, .22, .34, .42, .47], [1.05, .3, .06, .3, .80, .93, 1.05], (78, 150, 84)), ([0, .04, .10, .20, .27], [1.05, .5, .3, .62, 1.05], (62, 138, 160)), ([.40, .46, .52, .58, .64, .70], [1.05, .72, .42, .40, .70, 1.05], (84, 160, 78)), ([.80, .86, .93, 1.0], [1.05, .55, .28, .3], (122, 62, 130))):
        q = np.interp(x, X, Y, left=2, right=2); a[y > q] = c
    return png(Image.fromarray(a.astype("u1")).resize((W // 2, H), 3))
def plates():
    """six by six tiles, aisle 1 to 36: the board over the entrance above, the number on the back wall below"""
    im = Image.new("RGB", (1020, 1020), (60, 60, 66)); d = ImageDraw.Draw(im)
    try: big, small = ImageFont.truetype("arialbd.ttf", 52), ImageFont.truetype("arialbd.ttf", 26)
    except OSError: big = small = ImageFont.load_default()
    for n in range(36):
        x, y = n % 6 * 170, n // 6 * 170; c = [((112, 60, 126), (74, 160, 84)), ((96, 50, 130), (66, 148, 90)), ((122, 58, 98), (70, 110, 190))][n % 3]
        d.rectangle((x, y, x + 169, y + 92), fill=c[0]); d.polygon([(x, y), (x + 46, y), (x + 20, y + 40), (x, y + 92)] if n % 2 else [(x + 169, y), (x + 110, y + 92), (x + 169, y + 92)], fill=c[1]); d.text((x + 85, y + 22), str(n + 1), font=small, fill=(236, 236, 240), anchor="mm")
        d.rectangle((x, y + 96, x + 90, y + 169), fill=(34, 38, 52)); d.text((x + 45, y + 133), str(n + 1), font=big, fill=(226, 228, 232), anchor="mm")
    return png(im)
for n, c in dict(sky_sign_blue=(38, 56, 108), sky_sign_red=(208, 52, 58), sky_roof_blue=(74, 104, 172), sky_roof_red=(222, 112, 96)).items(): k.paint(n, col=c, rough=.6)      # the lettering, on the wall (2024 photo) and on the roof (aerial)
k.paint("sky_step", tex=noise((126, 128, 131), 6), rough=.95)          # the rows' concrete
k.paint("sky_stair", tex=noise((176, 180, 184), 4), rough=.9)          # aisle steps
k.paint("sky_wall", tex=noise((178, 180, 180), 5, blot=5), rough=.9)   # pale precast wall at the field, balcony front
k.paint("sky_edge", tex=noise((112, 114, 116), 5, blot=7), rough=.95)  # the dark concrete over it, columns, entrance walls
k.paint("sky_louvre", tex=lines((184, 188, 184), .6, 32), rough=.6, metal=.2)      # ribbed wall behind the last row
k.paint("sky_under", tex=lines((172, 168, 160), .84, 24), rough=.75, metal=.1)       # canopy sheets from below
k.paint("sky_canopy", tex=noise((170, 166, 158), 4), rough=.75)
k.paint("sky_glow", tex=lines((238, 222, 160), .9, 12), rough=.6, em=.7)           # the see-through strip of the canopy
k.paint("sky_roof", tex=noise((150, 150, 153), 3, blot=3), rough=.65, metal=.1)
k.paint("sky_clad", tex=clad(), rough=.55, metal=.2)    # the silver drum
k.paint("sky_pave", tex=noise((190, 172, 156), 6, blot=6), rough=.92)   # the wide deck to the south
k.paint("sky_dark", (34, 35, 40), rough=.7)
k.paint("sky_glass", (84, 104, 120), rough=.12, metal=.45)
k.paint("sky_pane", (40, 46, 52), rough=.15, metal=.2)                 # the boxes' front, dark inside
k.paint("sky_steel", (150, 156, 160), rough=.5, metal=.35)
k.paint("sky_white", (226, 228, 230), rough=.6)                        # masts, stairs down to the field
k.paint("sky_navy", (52, 48, 96), rough=.7)                            # the side walls of the south boxes
k.paint("sky_band", tex=wave(), rough=.55)
k.paint("sky_board", (92, 54, 124), rough=.55)
k.paint("sky_blue", (30, 96, 176), rough=.7)                           # the curtain in the tunnels
k.paint("sky_plate", tex=plates(), rough=.6)
k.paint("sky_leg", (82, 70, 68), rough=.8)                             # seat brackets
k.paint("sbface", (22, 24, 30), rough=.25)
k.paint("roof_lamp", (206, 212, 216), rough=.25, em=5)                # the floodlights along the roof edge: Oval3DTowers dims them and gives each its night glow
k.paint("lamp_lens", (236, 240, 242), rough=.25)

G = {}
def emit(mat, tris, node="stands", uv=None, tile=4.0):
    """plan triangles (n, 3, 3) into the model; texture laid flat on each face, tile metres to a picture"""
    t = np.asarray(tris, float).reshape(-1, 3, 3)
    if not len(t): return
    n = np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])); a = n.argmax(1)
    if uv is None: uv = np.where((a == 2)[:, None, None], t[..., [0, 1]], np.where((a == 0)[:, None, None], t[..., [1, 2]], t[..., [0, 2]])) / tile
    G.setdefault((node, mat), []).append((np.stack([t[..., 0], t[..., 2], -t[..., 1]], -1), uv))
SEATS = {}
def seat(col, P, N):
    """P (n, 3) plan points on the tread, N (n, 2) the way a back faces (out from the ground)"""
    P, N = np.asarray(P, float).reshape(-1, 3), np.asarray(N, float).reshape(-1, 2)
    z = np.stack([N[:, 0], 0 * N[:, 0], -N[:, 1]], 1); y = np.tile([0., 1, 0], (len(P), 1)); x = np.cross(y, z); p = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)
    SEATS.setdefault(col, []).append(np.stack([x, y, z, p], 2).reshape(-1, 12))

# ------------------------------------------------------------------------------------------------ frames
class Ring:
    """the field edge: s metres along it (0 at the south, clockwise), d metres out from it"""
    def __init__(self):
        O = np.array(json.load(open(TG / "legacy/sky/measure/fence_lidar_enu.json"))["outline_enu_m"]); C = np.array([.67, .17]); q = O - C; a = np.arctan2(q[:, 1], q[:, 0]); r = np.hypot(*q.T) + .3; B = lambda t: np.stack([np.ones_like(t)] + [f(i * t) for i in range(1, 9) for f in (np.cos, np.sin)], 1)
        w = np.linalg.lstsq(B(a), r, rcond=None)[0]; t = -np.pi / 2 - np.linspace(0, 2 * np.pi, 7201); self.p = C + (B(t) @ w)[:, None] * np.stack([np.cos(t), np.sin(t)], 1)
        self.s = np.r_[0, np.hypot(*np.diff(self.p, axis=0).T).cumsum()]; self.L = self.s[-1]; g = np.gradient(self.p, axis=0); g[0] = g[-1] = self.p[1] - self.p[-2]; g /= np.hypot(*g.T)[:, None]; self.n = np.stack([-g[:, 1], g[:, 0]], 1)
        if ((self.p - C) * self.n).sum() < 0: self.n = -self.n
        self.grid = np.linspace(0, self.L, 189)[:-1]
    def at(self, s, d=0.):
        s = np.asarray(s, float) % self.L; f = lambda c: np.interp(s, self.s, c); return np.stack([f(self.p[:, 0]), f(self.p[:, 1])], -1) + (N := np.stack([f(self.n[:, 0]), f(self.n[:, 1])], -1)) * np.asarray(d, float)[..., None], N
    def of(self, x, y): i = ((self.p - (x, y)) ** 2).sum(1).argmin(); return float(self.s[i])
    def k(self, s, d):
        """metres along a row d out for each metre of s"""
        return float(np.linalg.norm(self.at(s + .5, d)[0] - self.at(s - .5, d)[0]))
    def cuts(self, a, b, step=2.5):
        """places from a to b: the same ones for every row, so rows meet without cracks"""
        g = np.concatenate([self.grid - self.L, self.grid, self.grid + self.L]); g = g[(g > a + .05) & (g < b - .05)]; return np.r_[a, g, b]
class Rect:
    """a straight stand: s along its front, d back from it (away from the ground)"""
    def __init__(self, a, b): self.a = np.array(a, float); e = np.array(b, float) - a; self.L = float(np.hypot(*e)); self.e = e / self.L; self.n = np.array([-self.e[1], self.e[0]])
    def at(self, s, d=0.): s, d = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float)); return self.a + s[..., None] * self.e + d[..., None] * self.n, np.broadcast_to(self.n, s.shape + (2,))
    def cuts(self, a, b, step=0): return np.array([a, b], float)
    def spread(self, a, b, d, pitch): n = int((b - a) / pitch + 1e-6); return (a + b) / 2 + pitch * (np.arange(n) - (n - 1) / 2)
    def inv(self, x, y): q = np.stack([np.asarray(x, float), np.asarray(y, float)], -1) - self.a; return q @ self.e, q @ self.n
def pts(M, s, d, z): P = M.at(s, d)[0]; return np.concatenate([P, np.broadcast_to(np.asarray(z, float), P.shape[:-1])[..., None]], -1)
def sweep(M, a, b, prof, mat, node="stands", step=2.5, close=False, **kw):
    """the line prof [(d, z), ...] drawn along the stand from a to b"""
    prof = list(prof) + ([prof[0]] if close else []); s = M.cuts(a, b, step); d, z = np.array(prof, float).T
    P = pts(M, s[:, None] + 0 * d, d[None] + 0 * s[:, None], z[None] + 0 * s[:, None]); A, B, C, D = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]
    emit(mat, np.concatenate([np.stack([A, B, C], -2).reshape(-1, 3, 3), np.stack([A, C, D], -2).reshape(-1, 3, 3)]), node, **kw)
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
    for q in ((s,) if not th else (s - th / 2, s + th / 2)): emit(mat, pts(M, np.full(T.shape[:2], q), T[..., 0], T[..., 1]), node)
    if th: sweep(M, s - th / 2, s + th / 2, poly, mat, node, close=True)
def bx(M, s0, s1, d0, d1, z0, z1, mat, node="stands", step=2.5):
    """a block between s0-s1, d0-d1, z0-z1"""
    p = [(d0, z0), (d1, z0), (d1, z1), (d0, z1)]; sweep(M, s0, s1, p, mat, node, step, close=True); end(M, s0, p, mat, node); end(M, s1, p, mat, node)
def bar(a, b, w, h, mat, node="stands"):
    """a square bar between two plan points"""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, (0, 0, 1.) if abs(d[2]) < .98 else (1., 0, 0)); s /= np.linalg.norm(s); u = np.cross(s, d); c = [i * s * w / 2 + j * u * h / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    emit(mat, np.concatenate([quad(a + c[i], a + c[(i + 1) % 4], b + c[(i + 1) % 4], b + c[i]) for i in range(4)] + [quad(*[a + q for q in c]), quad(*[b + q for q in c])]), node)
def rail(M, line, h=1.0, mat="wa_steel", posts=2.0, w=.05, mid=True, node="rails"):
    """a handrail over the line [(s, d, z), ...] of floor points"""
    P = np.array(line, float); W = pts(M, P[:, 0], P[:, 1], P[:, 2])
    for a, b in zip(W, W[1:]):
        for f in ((h, h * .5) if mid else (h,)): bar(a + (0, 0, f), b + (0, 0, f), w, w, mat, node)
        n = max(1, int(round(np.linalg.norm(b - a) / posts)))
        for i in range(n + 1): q = a + (b - a) * i / n; bar(q, q + (0, 0, h), w * .9, w * .9, mat, node)
def rsweep(a, b, prof, mat, node, tile=4.0, span=None, step=2.5):
    """sweep round the ring with the picture running along it: tile metres to a picture, or once up the profile and span metres along"""
    s = R.cuts(a, b, step); d, z = np.array(prof, float).T; l = np.r_[0, np.hypot(np.diff(d), np.diff(z)).cumsum()]; v = (1 - l / l[-1]) if span else l / tile; u = (s - 139) / span if span else s / tile
    P = pts(R, s[:, None] + 0 * d, d[None] + 0 * s[:, None], z[None] + 0 * s[:, None]); T = np.stack(np.broadcast_arrays(u[:, None], v[None]), -1); f = lambda X: np.concatenate([np.stack([X[:-1, :-1], X[1:, :-1], X[1:, 1:]], -2).reshape(-1, 3, X.shape[-1]), np.stack([X[:-1, :-1], X[1:, 1:], X[:-1, 1:]], -2).reshape(-1, 3, X.shape[-1])]); emit(mat, f(P), node, uv=f(T))
def comp(holes, a=0., b=None):
    """what is left of the ring when the holes [(s0, s1), ...] are taken out"""
    L = R.L; H = []
    for u, v in holes:
        u, v = (u % L, u % L + (v - u)); H += [(u, min(v, L))] + ([(0, v - L)] if v > L else [])
    H = sorted(H); out = []; at = 0.
    for u, v in H:
        if u > at + 1e-6: out.append((at, u))
        at = max(at, v)
    if at < L - 1e-6: out.append((at, L))
    return out
def inside(s, holes): s = s % R.L; return any((s - u) % R.L < v - u for u, v in holes)
Rect.pt = lambda M, u, d, z: np.array([*M.at(np.array(float(u)), np.array(float(d)))[0], z])
def loc(s, d=0.):
    """a flat frame at a place on the ring: u along it, d out"""
    p, n = R.at(s, d); return Rect(p, p + (n[1], -n[0]))
def srail(a, b, d, z, h=1.0, posts=2.0, bars=(1.0, .5), w=.045, mat="sky_steel", node="rails"):
    """a rail round the ring"""
    for f in bars: sweep(R, a, b, [(d - w / 2, z + h * f - w), (d + w / 2, z + h * f - w), (d + w / 2, z + h * f), (d - w / 2, z + h * f)], mat, node, close=True)
    n = max(1, int(round((b - a) / posts)))
    for q in np.linspace(a, b, n + 1): p = R.at(q, d)[0]; bar((*p, z), (*p, z + h), w, w, mat, node)

R = Ring(); print("field edge %.1f m round" % R.L)
AI = [9.7, 21.7, 33.5, 45.3, 57.2, 70, 84.2, 98.3, 112.3, 125.8, 139.5, 153.4, 167.3, 181, 194.6, 207.3, 218.6, 230, 241.3, 253.1, 264.6, 276.2, 287.8, 301, 315.1, 329.2, 343.3, 357.4, 371.9, 386, 400, 414.2, 428.6, 441.6, 453.5, 465.5]      # the 36 aisles (aerial)
NO = {a: (20 - 1 - i) % 36 or 36 for i, a in enumerate(AI)}            # their numbers: 19 at 9.7, falling clockwise
TU = [63.2, 201.1, 293.9, 435.2]                                       # the four tunnels
RB = [a + f * ((b - a) % R.L) for a, b in zip(AI, AI[1:] + AI[:1]) for f in (.25, .75)]      # roof ribs and columns, two to a block
PF = [(15, 14), (12, 11), (8, 7), (5, 4), (33, 32), (30, 29), (26, 25), (23, 22)]     # blocks with a wheelchair platform between these two aisles
D0, Z0, P, N = .35, 1.30, .80, 32
zf = lambda i: Z0 + .375 * min(i, 10) + .40 * max(0, i - 10)           # the floor of row i (0 is the front one)
df = lambda i: D0 + i * P                                              # its front edge
U = lambda a, u, d: a + u / R.k(a, d)                                  # u metres along the row from an aisle's middle
at = {v: a for a, v in NO.items()}
PLAT = []
for p, q in PF: PLAT.append((at[p], at[p] + (at[q] - at[p]) % R.L))    # number p comes before q going clockwise
wide = {a: tuple(any(abs(((a - e) + 5) % R.L - 5) < .01 for e in [x[j] for x in PLAT]) for j in (1, 0)) for a in AI}      # platform on its (left, right)
def small(a):
    """the flat bit either side of an entrance: 1.95 m out from the middle, 2.8 where neither side has a platform"""
    l, r = wide[a]; return (1.95, 1.95) if l or r else (2.8, 2.8)
SC, SL = 15.6, 462.1; SR = SC + (SC + R.L - SL) + R.L                  # the south boxes' middle and ends
NC, NH, WC, WH = 247.2, 6.77, 132.65, 10.0                            # the north screen's room and the west one: middle, half width
def slant(i):
    """the south boxes' side walls run back outwards: from s 462.1 at row 20 to 456 behind the last row"""
    f = (df(i + .5) - df(20)) / (25.95 - df(20)); return SL - f * 6.1, SR + f * 6.1
LW = (SR - R.L + 6.1, 105.)                                             # behind the last row here: a lounge, not louvres (China photo)
HA = [(at[a] + at[b]) / 2 for a, b in ((16, 15), (15, 14), (14, 13), (13, 12))]      # short aisles from its doors, halfway between two aisles, eleven rows down
def holes(i):
    H = [(U(t, -2.25, df(i)), U(t, 2.25, df(i))) for t in TU] if i <= 7 else []
    if 12 <= i <= 15: H += [(U(a, -1.95, df(i + .5)), U(a, 1.95, df(i + .5))) for a in AI]
    if i >= 20: H.append(slant(i))
    if i >= 23: H.append((NC - NH, NC + NH))
    if i >= 28: H.append((WC - WH, WC + WH))
    return H
FLAT = [(U(a, -small(a)[0], 9.15), U(a, small(a)[1], 9.15)) for a in AI] + PLAT       # row 11 is down at row 10's level here
NOTCH = [(U(a, -1.95, 9.95), U(a, 1.95, 9.95)) for a in AI]
def bowl():
    for i in range(N):
        d, z = df(i), zf(i); H = holes(i)
        for a, b in comp(H + (FLAT if i == 11 else [])): sweep(R, a, b, [(d, z), (d + P, z)], "sky_step", "rows")
        if i == 11:
            for a, b in FLAT: sweep(R, a, b, [(d, zf(10)), (d + P, zf(10))], "sky_step", "rows")
        if i: 
            for a, b in comp(H + holes(i - 1) + (FLAT if i in (11, 12) else [])): sweep(R, a, b, [(d, zf(i - 1)), (d, z)], "sky_step", "rows")
        if i == 12:
            for a, b in FLAT:
                for u, v in comp([(b, a + R.L)] + NOTCH): sweep(R, u, v, [(d, zf(10)), (d, z)], "sky_edge", "rows")
    for a, b in FLAT:       # the ends of the flat bits
        for q in (a, b): end(R, q, [(df(11), zf(10)), (df(12), zf(10)), (df(12), zf(11)), (df(11), zf(11))], "sky_edge", "rows")
    # behind the last row: ribbed wall, columns under the balcony
    sweep(R, *LW, [(25.95, zf(31)), (25.95, 15.75)], "sky_pane", "rows"); H = [slant(31), LW, (NC - NH, NC + NH), (WC - WH, WC + WH)]
    for q in [a for a in AI if LW[0] < a < LW[1]] + HA: M = loc(q); bx(M, -.62, .62, 25.86, 25.95, zf(31), zf(31) + 2.12, "sky_dark", "rows"); [bx(M, *sorted((g * .62, g * .74)), 25.8, 25.95, zf(31), zf(31) + 2.2, "sky_edge", "rows") for g in (-1, 1)]
    for a, b in comp(H): sweep(R, a, b, [(25.95, zf(31)), (25.95, 15.75)], "sky_louvre", "rows") if not inside((a + b) / 2, [LW]) else None
    for q in RB:
        if inside(q, [h for h in H if h != LW]): continue
        M = loc(q); bx(M, -.52, .52, 25.2, 25.95, zf(31), 15.75, "sky_edge", "rows"); p = [(23.0, 15.3), (25.2, 15.1), (25.95, 15.1), (25.95, 15.75), (23.0, 15.75)]; end(M, 0, p, "sky_edge", "rows", th=1.0)
def seats():
    n = 0
    for i in range(N):
        d = df(i); H = holes(i) + ([(slant(i)[0] - .35, slant(i)[1] + .35)] if i > 19 else []) + ([(U(q, -.62, 25.5), U(q, .62, 25.5)) for q in RB] if i == 31 else []) + (FLAT if i in (10, 11) else [])
        w = .68 if i < 10 else 1.98 if i <= 16 else .57
        if i not in (10, 11): H += [(U(a, -w, d + .4), U(a, w, d + .4)) for a in AI]
        if i > 20: H += [(U(a, -.57, d + .4), U(a, .57, d + .4)) for a in HA]
        for a, b in comp(H):
            m = (b - a) * R.k((a + b) / 2, d + .4) - .06
            if m < 1.0: continue
            c = int(m / .497); s = np.linspace(a, b, 60); l = np.r_[0, np.hypot(*np.diff(R.at(s, np.full(60, d + .4))[0], axis=0).T).cumsum()]; q = np.interp(l[-1] / 2 + m / c * (np.arange(c) - (c - 1) / 2), l, s)
            Q, nn = R.at(q, np.full(c, d + .06)); put("seat_sky_gold", np.c_[Q, np.full(c, zf(i))], nn); n += c
    # loose seats on the flat bits: singles beside an entrance, pairs along a platform
    for a in AI:
        for j, sg in ((0, -1), (1, 1)):
            if wide[a][j]: continue
            u = np.array([1.05, 1.68] + ([2.4] if small(a)[0] > 2 else [])) * sg; q = np.array([U(a, v, 8.8) for v in u]); Q, nn = R.at(q, np.full(len(q), df(10) + .06)); put("seat_sky_gold", np.c_[Q, np.full(len(q), zf(10))], nn)
    for a, b in PLAT:
        m = (a + b) / 2
        for v in (-4.5, -1.5, 1.5, 4.5): q = np.array([U(m, v + e, 8.8) for e in (-.28, .28)]); Q, nn = R.at(q, np.full(2, df(10) + .06)); put("seat_sky_gold", np.c_[Q, np.full(2, zf(10))], nn)
LEGS = []
def put(col, P, nn):
    """seats, each with the dark bracket in the gap beside it"""
    seat(col, P, nn); e = np.stack([nn[:, 1], -nn[:, 0]], 1); c = P[:, :2] + nn * .50; f = lambda w, z: np.c_[c + e * w, P[:, 2] + z]; A, B, C, D = f(.228, 0), f(.272, 0), f(.272, .52), f(.228, .52); LEGS.append(np.concatenate([np.stack([A, B, C], 1), np.stack([A, C, D], 1)]))
def tile(M, u0, u1, d, z0, z1, n, top, lean=0.):
    """a board or a number of the plates picture, facing the field"""
    x, y = (n - 1) % 6 / 6, (n - 1) // 6 / 6; w, h, o = (170 / 1020, 93 / 1020, 0) if top else (91 / 1020, 74 / 1020, 96 / 1020); p = [pts(M, np.array(u), np.array(dd), np.array(z)) for u, dd, z in ((u0, d, z0), (u1, d, z0), (u1, d + lean, z1), (u0, d + lean, z1))]
    t = [(x, y + o + h), (x + w, y + o + h), (x + w, y + o), (x, y + o)]; emit("sky_plate", [[p[0], p[1], p[2]], [p[0], p[2], p[3]]], "rows", uv=np.array([[t[0], t[1], t[2]], [t[0], t[2], t[3]]]))
def aisles():
    for a in HA:
        for i in range(21, 32): bx(loc(a), -.55, .55, df(i) - .40, df(i), zf(i - 1), zf(i - 1) + .20, "sky_stair", "rows", 9)
    for a in AI:
        M = loc(a); z10, z16 = zf(10), zf(16); hl = 20 if inside(a, [slant(20)]) else 23 if inside(a, [(NC - NH, NC + NH)]) else 28 if inside(a, [(WC - WH, WC + WH)]) else 32
        for i in range(1, 11): bx(M, -.65, .65, df(i) - .40, df(i), zf(i - 1), zf(i - 1) + .1875, "sky_stair", "rows", 9)
        for i in range(17, hl): bx(M, -.55, .55, df(i) - .40, df(i), zf(i - 1), zf(i - 1) + .20, "sky_stair", "rows", 9)
        # the entrance: two flights, walls between, the way in under the landing
        for sg in (-1, 1):
            u0, u1 = sorted((sg * 1.0, sg * 1.95)); t = 3.2 / 11; prof = [(9.95, z10)]
            for j in range(12): prof += [(9.95 + j * t, z10 + (j + 1) * .2)] + ([(9.95 + (j + 1) * t, z10 + (j + 1) * .2)] if j < 11 else [])
            sweep(M, u0, u1, prof, "sky_stair", "rows")
            wl = [(9.95, z10 - .1), (9.95, z10 + .95), (13.15, z16 + .95), (13.95, z16 + .95), (13.95, z10 - .1)]; end(M, sg * .9, wl, "sky_edge", "rows", th=.2)
            side = [(9.95, z10), (9.95, zf(12))]
            for i in range(12, 16): side += [(df(i), zf(i)), (df(i + 1), zf(i))]
            end(M, sg * 1.95, side + [(13.15, z10)], "sky_edge", "rows")
            rail(M, [(sg * .9, 9.98, z10 + .95), (sg * .9, 13.1, z16 + .95)], .12, "sky_steel", posts=1.6, w=.04, mid=False)
            rail(M, [(sg * .60, df(17) - .05, zf(17) - .1), (sg * 1.93, df(17) - .05, zf(17) - .1)], .9, "sky_steel", posts=.7, w=.04)      # before the seats over the flights
        sweep(M, -1.0, 1.0, [(12.2, 7.15), (12.2, z16), (13.15, z16)], "sky_edge", "rows"); sweep(M, -.8, .8, [(12.2, 7.15), (19, 7.15), (19, z10), (9.9, z10)], "sky_dark", "rows")
        for sg in (-1, 1): sweep(M, sg * .8 - .01, sg * .8 + .01, [(13.9, z10), (19, z10), (19, 7.15), (13.9, 7.15)], "sky_dark", "rows"); end(M, sg * .8, [(13.9, z10), (19, z10), (19, 7.15), (13.9, 7.15)], "sky_dark", "rows")
        tile(M, -1.0, 1.0, 12.14, 7.08, 7.92, NO[a], True, .12); rail(M, [(-1.0, 12.3, z16), (1.0, 12.3, z16)], 1.0, "sky_steel", posts=1.0, w=.04, mid=False)
        if hl == 32: tile(M, -.36, .36, *((25.84, 14.62) if LW[0] < a < LW[1] and False else (25.84, 14.7)), 15.3, NO[a], False)
        elif hl > 20: tile(M, -.45, .45, df(hl) - .012, *((10.5, 11.25) if hl == 23 else (12.45, 13.2)), NO[a], False)
    for a, b in PLAT:      # rail before the upper block of a platform
        for u, v in comp([(b, a + R.L)] + NOTCH): srail(u + .02, v - .02, df(12) - .05, zf(12) - .1, .95, 1.6, w=.04)
        for q, sg in ((a, 1), (b, -1)): M = loc(q); bx(M, *sorted((sg * 1.97, sg * 3.5)), 9.5, 9.86, zf(10), zf(10) + 1.2, "sky_wall", "rows")
    for a in AI:
        if small(a)[0] > 2:
            for sg in (-1, 1): u, v = sorted((U(a, sg * 1.99, 9.95), U(a, sg * 2.8, 9.95))); srail(u, v, df(12) - .05, zf(12) - .1, .95, 1.0, w=.04)
def front():
    G4 = [(U(t, -2.25, 0), U(t, 2.25, 0)) for t in TU]; ST = {20: 1, 17: -1, 10: 1, 9: -1}; GA = [at[n] for n in (*ST, 21, 16, 13, 6)]      # stairs down to the field, which way they go; and the aisles with a gate panel
    for a, b in comp(G4):
        sweep(R, a, b, [(-.35, -.1), (-.35, .95), (-.05, .95)], "sky_wall", "fence"); sweep(R, a, b, [(-.05, .95), (-.05, Z0), (D0, Z0)], "sky_edge", "fence"); sweep(R, a, b, [(-.40, .95), (-.33, .95), (-.33, 1.02), (-.40, 1.02)], "sky_steel", "fence", close=True)
        for u, v in comp([(b, a + R.L)] + [(U(g, -.65, 0), U(g, .65, 0)) for g in GA]): srail(u + .03, v - .03, .02, Z0, .95, 2.0)
    for g in GA:
        M = loc(g); sg = ST.get(NO[g], 0); V = lambda a, b: sorted((sg * a, sg * b))
        for u in (-.62, .62): bar(M.pt(u, .02, Z0 - .05), M.pt(u, .02, Z0 + 1.1), .07, .07, "sky_white", "rails")
        if not sg:      # three grey boards between two white posts
            for z in (.05, .42, .79): bx(M, -.58, .58, 0, .05, Z0 + z, Z0 + z + .31, "sky_steel", "rails")
            continue
        bx(M, -.65, .65, -1.35, -.36, Z0 - .12, Z0, "sky_stair", "rails")
        for j in range(1, 7): bx(M, *V(.65 + (j - 1) * .28, .65 + j * .28), -1.35, -.42, Z0 - j * .186 - .06, Z0 - j * .186, "sky_stair", "rails")
        for d in (-1.33, -.44): bar(M.pt(sg * .65, d, Z0 - .12), M.pt(sg * 2.33, d, .02), .05, .2, "sky_steel", "rails")
        rail(M, [(-sg * .65, -1.33, Z0), (sg * .65, -1.33, Z0), (sg * 2.33, -1.33, .186)], 1.0, "sky_steel", posts=1.2, w=.045); rail(M, [(-sg * .65, -1.33, Z0), (-sg * .65, -.42, Z0)], 1.0, "sky_steel", posts=.9, w=.045)
        for u in (-.6, .6): bx(M, u - .04, u + .04, -1.33, -1.25, 0, Z0 - .1, "sky_steel", "rails")
    for t in TU:       # a tunnel through the lower rows: walls, the board over it, a curtain inside, a pipe gate at the field
        M = loc(t); z8 = zf(8); wl = [(-.4, -.1), (-.4, 1.5), (.35, 1.5)] + [(df(i), zf(i) + .12) for i in range(1, 8)] + [(6.75, z8 + .12), (6.75, z8), (14, z8), (14, -.1)]
        for sg in (-1, 1): end(M, sg * 2.15, wl, "sky_edge", "rows", th=.2); rail(M, [(sg * 2.15, -.3, 1.5), (sg * 2.15, .35, 1.5)] + [(sg * 2.15, df(i), zf(i) + .12) for i in range(1, 8)] + [(sg * 2.15, 6.7, z8 + .12)], .75, "sky_steel", posts=1.3, w=.045)
        sweep(M, -2.05, 2.05, [(-.4, .01), (14, .01)], "sky_edge", "rows"); sweep(M, -2.05, 2.05, [(14, 0), (14, 3.9), (6.75, 3.9)], "sky_dark", "rows"); sweep(M, -2.25, 2.25, [(6.75, 3.9), (6.75, z8)], "sky_edge", "rows"); bx(M, -2.05, 2.05, 6.62, 6.74, 3.9, 4.45, "sky_board", "rows")
        bx(M, -2.0, 2.0, 11.9, 12, .85, 2.75, "sky_blue", "rows"); rail(M, [(-2.2, 6.68, z8), (2.2, 6.68, z8)], .85, "sky_steel", posts=1.5, w=.045)
        for sg in (-1, 1): rail(M, [(sg * 2.02, -.3, 0), (sg * .04, -.3, 0)], 1.05, "sky_steel", posts=.66, w=.05)
def balcony():
    rsweep(0, R.L, [(22.85, 15.2), (22.85, 16.25)], "sky_wall", "balcony"); sweep(R, 0, R.L, [(22.85, 16.25), (23.0, 16.25), (23.0, 16.05), (24.0, 16.05), (24.0, 16.4), (25.1, 16.4)], "sky_step", "balcony"); sweep(R, 0, R.L, [(22.85, 15.2), (23.0, 15.2), (23.0, 15.75), (25.95, 15.75)], "sky_edge", "balcony")
    rsweep(0, R.L, [(25.1, 18.45), (25.1, 16.4)], "sky_glass", "balcony"); sweep(R, 0, R.L, [(20.5, 18.45), (25.1, 18.45)], "sky_edge", "balcony"); rsweep(0, R.L, [(20.5, 19.85), (20.5, 18.45)], "sky_band", "balcony", span=R.L / 6); sweep(R, 0, R.L, [(20.5, 18.45), (20.45, 18.45), (20.45, 18.52), (20.5, 18.52)], "sky_canopy", "balcony")
    srail(0, R.L, 23.06, 16.05, 1.0, 3.2, bars=(1.0,), w=.04, node="balcony")
    hide = [(NC - 9, NC + 9)]
    BC = [a - .065 * D + j * D / 3 for a, D in ((a, (b - a) % R.L) for a, b in zip(AI, AI[1:] + AI[:1])) for j in range(3)]
    for a, b in zip(BC, BC[1:] + [BC[0] + R.L]):      # three columns to an aisle's bay; beside each, four seats in front and two behind on both sides
        if not inside(a, hide):
            for d, z, n in ((23.12, 16.05, 4), (24.12, 16.4, 2)):
                for sg in (-1, 1): q = np.array([U(a, sg * (.36 + .49 * j), d) for j in range(n)]); Q, nn = R.at(q, np.full(n, d)); put("seat_sky_grey", np.c_[Q, np.full(n, z)], nn)
        M = loc(a); bx(M, -.14, .14, 24.78, 25.08, 16.4, 18.45, "sky_dark", "balcony")
        for f in np.arange(1, 5) / 5: g = a + f * (b - a); p = R.at(g, 25.06)[0]; bar((*p, 16.4), (*p, 18.45), .06, .06, "sky_steel", "balcony")
def boxes():
    """south: two floors of boxes in place of the last twelve rows, and the screen; north and west: a room under the balcony"""
    a, b = SL, SR; N_ = "boxes"; z20 = zf(20); d20 = df(20)
    sweep(R, a, b, [(d20, zf(19)), (d20, z20), (17.4, z20)], "sky_step", N_); rsweep(a, b, [(17.4, 11.65), (17.4, z20)], "sky_pane", N_)
    sweep(R, a, b, [(17.4, 11.65), (16.2, 11.65)], "sky_edge", N_); rsweep(a, b, [(16.2, 12.65), (16.2, 11.65)], "sky_board", N_); sweep(R, a, b, [(16.2, 12.65), (16.35, 12.65), (16.35, 12.45), (18.6, 12.45)], "sky_step", N_)
    rsweep(a, b, [(18.6, 15.2), (18.6, 12.45)], "sky_pane", N_); sweep(R, a, b, [(22.86, 15.2), (18.2, 15.2), (18.2, 15.35), (22.86, 15.35)], "sky_wall", N_); srail(a, b, 16.42, 12.45, 1.0, 3.0, bars=(1.0,), w=.04, node=N_)
    for q in RB:
        for w in (q, q + R.L):
            if a < w < b: M = loc(w); bx(M, -.2, .2, 17.0, 17.38, z20, 11.65, "sky_wall", N_); bx(M, -.2, .2, 18.2, 18.58, 12.45, 15.2, "sky_wall", N_)
    for w in np.arange(a + 1, b, 1.5):
        for d, z0, z1 in ((17.36, z20, 11.65), (18.56, 12.45, 15.2)): p = R.at(w, d)[0]; bar((*p, z0), (*p, z1), .06, .06, "sky_steel", N_)
    q = np.arange(a + .5, b - .4, .5 / R.k(SC, 16.9)); q = q[:len(q) // 9 * 9 - 1]; q = q[np.arange(len(q)) % 9 != 8]; Q, nn = R.at(q, np.full(len(q), 16.62)); put("seat_sky_grey", np.c_[Q, np.full(len(q), 12.45)], nn)
    bx(R, SC + R.L - 5.6, SC + R.L + 6.4, 17.5, 17.85, 12.45, 13.85, "sky_wall", N_); bx(R, SC + R.L - 2.9, SC + R.L + 3.2, 16.12, 16.2, 11.7, 12.6, "sbface", N_)      # the desk; the score strip, dark
    for sg, e in ((0, a), (1, b)):      # the side walls: one across the front floor's end, one slanting back beside the last rows
        end(R, e, [(16.2, 11.65), (16.2, 12.65), (16.35, 12.65), (16.35, 15.3), (18.7, 15.3), (18.7, z20), (17.3, z20), (17.3, 11.65)], "sky_navy", N_)
        for i in range(20, 32):
            f = lambda d: slantd(d)[sg]; s0, s1 = f(df(i)), f(df(i + 1)); A = [pts(R, np.array(s), np.array(d), np.array(z)) for s, d, z in ((s0, df(i), zf(i) - .45), (s1, df(i + 1), zf(i) - .45), (s1, df(i + 1), 15.75 if i > 27 else 15.3), (s0, df(i), 15.75 if i > 27 else 15.3))]; emit("sky_navy", quad(*A), N_)
        g = [slantd(d)[sg] for d in (d20, 25.95)]; T = [pts(R, np.array(s), np.array(d), np.array(15.3)) for s, d in ((e, d20), (e, 22.86), (slantd(22.86)[sg], 22.86))]; emit("sky_wall", [T], N_)
    # the south screen, hung from the roof
    M = loc(SC); screen(M, -5.35, 5.35, 15.35, 19.6, 17.7, N_)
    # north: a low room, the big screen over it with a panel each side, in the balcony's place
    d = df(23); a, b = NC - NH, NC + NH; bx(R, a, b, d, 19.95, zf(22) - .1, 11.6, "sky_wall", N_); rsweep(a, b, [(19.9, 15.3), (19.9, 11.6)], "sky_pane", N_); sweep(R, a, b, [(19.9, 15.2), (22.86, 15.2)], "sky_edge", N_)
    for q in (a, b): end(R, q, [(d, zf(22) - .1), (d, 11.6), (19.9, 11.6), (19.9, 15.2), (22.9, 15.2), (22.9, 15.75), (25.95, 15.75), (25.95, zf(22) - .1)], "sky_wall", N_)
    M = loc(NC); screen(M, -6.75, 6.75, 13.0, 19.6, 19.55, N_)
    for sg in (-1, 1): u, v = sorted((sg * 6.75, sg * 11.0)); bx(M, u, v, 19.75, 20.2, 13.12, 19.6, "sky_navy", N_)
    # west: a glazed room over the middle of the last rows
    d = df(28); a, b = WC - WH, WC + WH; bx(R, a, b, d, 23.35, zf(27) - .1, 13.4, "sky_wall", N_); rsweep(a, b, [(23.3, 15.75), (23.3, 13.4)], "sky_glass", N_)
    for q in (a, b): end(R, q, [(d, zf(27) - .1), (d, 13.4), (23.3, 13.4), (23.3, 15.75), (25.95, 15.75), (25.95, zf(27) - .1)], "sky_wall", N_)
    for w in np.arange(a + 1.2, b, 1.6): p = R.at(w, 23.26)[0]; bar((*p, 13.4), (*p, 15.75), .06, .06, "sky_steel", N_)
def slantd(d): f = (d - df(20)) / (25.95 - df(20)); return SL - f * 6.1, SR + f * 6.1
def screen(M, u0, u1, z0, z1, d, node):
    bx(M, u0 - .25, u1 + .25, d, d + .6, z0 - .25, z1 + .15, "sky_dark", node); bx(M, u0, u1, d - .04, d, z0, z1, "sbface", node)
def roof():
    zc = lambda d: 20.9 - (d - 7.2) / 13.1 * 1.05      # canopy underside
    rsweep(0, R.L, [(7.2, zc(7.2)), (16.6, zc(16.6))], "sky_under", "roof"); sweep(R, 0, R.L, [(7.2, zc(7.2) + .14), (16.6, zc(16.6) + .14)], "sky_canopy", "roof"); rsweep(0, R.L, [(16.6, zc(16.6)), (20.3, zc(20.3))], "sky_glow", "roof")
    for d in (9.2, 11.8, 14.4, 16.6): sweep(R, 0, R.L, [(d - .07, zc(d) + .1), (d - .07, zc(d) + .34), (d + .07, zc(d) + .34), (d + .07, zc(d) + .1)], "sky_steel", "roof")
    for q in RB: M = loc(q); end(M, 0, [(7.3, 20.68), (7.3, 21.2), (20.35, 20.75), (20.35, 19.65)], "sky_edge", "roof", th=.34)
    # the inner edge: a pale walk between two pipes, floodlights under it
    sweep(R, 0, R.L, [(6.75, 20.70), (7.5, 20.70), (7.5, 20.76), (6.75, 20.76)], "sky_canopy", "roof", close=True)
    for d, z in ((6.8, 21.25), (6.8, 20.66)): sweep(R, 0, R.L, [(d - .06, z - .06), (d + .06, z - .06), (d + .06, z + .06), (d - .06, z + .06)], "sky_white", "roof", close=True)
    for q in np.linspace(0, R.L, 390)[:-1]: p = R.at(q, 6.8)[0]; bar((*p, 20.66), (*p, 21.25), .06, .06, "sky_white", "roof")
    for n, q in enumerate(np.linspace(0, R.L, 205)[:-1]):
        M = loc(q + (n % 3 - 1) * .25); t = .55; c, s_ = np.cos(t), np.sin(t); F = lambda u, f, h: pts(M, np.array(u), np.array(6.85 - f * c - h * s_), np.array(20.38 - f * s_ + h * c)); B = [[F(u, f, h) for u, h in ((-.27, -.22), (.27, -.22), (.27, .22), (-.27, .22))] for f in (-.12, .12)]
        emit("sky_steel", np.concatenate([quad(B[0][j], B[0][(j + 1) % 4], B[1][(j + 1) % 4], B[1][j]) for j in range(4)] + [quad(*B[0])]), "roof"); emit("roof_lamp", quad(*B[1]), "roof")
    # the outer roof: a dark step at the canopy, rising outwards to 22.3 near the edge, two pale rolls at the lip
    sweep(R, 0, R.L, [(20.3, 19.8), (20.3, 21.62)], "sky_edge", "roof"); O = [(20.1, 21.5), (20.1, 21.65), (27, 22.0), (33.5, 22.3), (35.2, 22.2)]; rsweep(0, R.L, O, "sky_roof", "roof")
    sweep(R, 0, R.L, [(35.2, 22.2), (35.95, 21.98), (36.3, 21.75), (36.3, 21.5), (35.95, 21.35)], "sky_canopy", "roof"); sweep(R, 0, R.L, [(35.95, 21.35), (35.95, 21.15)], "sky_dark", "roof"); sweep(R, 0, R.L, [(35.95, 21.15), (36.2, 21.05), (36.2, 20.8), (35.6, 20.8)], "sky_canopy", "roof")
    zr = lambda d: np.interp(d, [20.1, 27, 33.5, 35.2], [21.65, 22.0, 22.3, 22.2])
    for n, (a, b) in enumerate(zip(RB, RB[1:] + [RB[0] + R.L])):      # seams on the frames, small vents in rows (aerial)
        M = loc(a); end(M, 0, [(20.1, 21.64), (20.1, 21.71), (27, 22.06), (33.5, 22.36), (35.2, 22.26), (35.2, 22.1)], "sky_canopy", "roof", th=.16)
        for f, d in ((.12, (30.5, 33.2, 31.6)[n % 3]), (.5, (33.4, 29.6, 32.2)[n % 3]), (.82, (31.2, 33.6, 27.8)[n % 3])):
            if inside(a + f * (b - a), [(7.5, 24), (243.5, 254.5)]): continue
            M = loc(a + f * (b - a)); bx(M, -.28, .28, d, d + .85, zr(d) - .15, zr(d) + .33, "sky_canopy", "roof")
    bx(R, 12, 23.2, 25, 34, 21.6, 24.7, "sky_roof", "roof"); bx(R, 244.6, 253.3, 26, 33.6, 21.6, 24.3, "sky_roof", "roof")
    for u in (8.0, 11.7): bx(R, u, u + .2, 25, 34, 21.6, 24.7, "sky_roof", "roof")
    for d in (25, 33.8): bx(R, 8.0, 11.9, d, d + .2, 21.6, 24.7, "sky_roof", "roof")
S_ = np.linspace(0, R.L, 2401); U_ = np.r_[0, np.hypot(*np.diff(R.at(S_, 0 * S_ + 35.6)[0], axis=0).T).cumsum()]      # metres along the outside wall
at_u = lambda u: np.interp(np.asarray(u) % U_[-1], U_, S_)
def signs():
    """the lettering of the Sky Stadium years, from the ground's own mark (sign.json: outlines in the mark's units, 244 wide): on the north wall at the place and
    size measured on the 2024 photo (35.8 m wide, letters .25 deep on level rails), and painted on the roof, west and east, letter by letter off the aerial"""
    L = json.loads(HERE.with_name("sign.json").read_text()); tri = lambda q: ears(q["o"]) if not q["h"] else np.concatenate([ears(p) for p in split(q)])
    def split(q):      # a letter with a hole, cut in two through the hole
        from shapely.geometry import Polygon, box
        p = Polygon(q["o"], q["h"]); x = float(np.mean(np.array(q["h"][0])[:, 0])); return [list(g.exterior.coords)[:-1] for bb in (box(-9, -9, x, 99), box(x, -9, 299, 99)) for g in getattr(p.intersection(bb), "geoms", [p.intersection(bb)]) if g.area > .01]
    k_, base, left = .147, 12.93, 359.8; W = lambda x, y, d: pts(R, at_u(left - np.asarray(x) * k_), np.asarray(d) + 0. * np.asarray(x), base + (49.3 - np.asarray(y)) * k_)
    for n, m in (("sky", "sky_sign_blue"), ("stadium", "sky_sign_red")):
        for q in L[n]:
            T = tri(q); V = W(T[..., 0], T[..., 1], 36.15); V[(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, :2] * V[:, 0, :2]).sum(1) < 0] = V[(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, :2] * V[:, 0, :2]).sum(1) < 0][:, ::-1]; emit(m, V, "drum")
            for o in [q["o"], *q["h"]]: o = np.array(o + o[:1]); A, B = W(o[:, 0], o[:, 1], 36.15), W(o[:, 0], o[:, 1], 35.9); emit(m, np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(A) - 1)]), "drum")
    for ys, x0, x1 in (((18.5, 23.7, 28.8, 33.9, 39.2, 44.3), 0, 98), ((28.8, 33.9, 39.2, 44.3), 98, 243)):
        for y in ys: x = np.arange(x0, x1 + 1, 7.); A = W(x, 0 * x + y, 35.8); [bar(A[i], A[i + 1], .12, .12, "sky_edge", "drum") for i in range(len(x) - 1)]
    # the roof: metres along the curve 22 m out from the field edge, falling; sky's scale .167, STADIUM the same letters set wider
    T22 = np.r_[0, np.hypot(*np.diff(R.at(S_, 0 * S_ + 22.)[0], axis=0).T).cumsum()]; zr = lambda d: np.interp(d, [20.1, 27, 33.5, 35.2], [21.65, 22.0, 22.3, 22.2]) + .08
    for c in (185.19 + 11.0, 457.78 + 40.15):      # where the s begins, west and east
        F = lambda x, y, m: pts(R, np.interp(c - np.asarray(x), T22, S_), 20.65 + np.asarray(y) * .168, zr(20.65 + np.asarray(y) * .168))
        def flat(m, P): e = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])[:, 2] < 0; P[e] = P[e][:, ::-1]; emit(m, P, "roof")
        for q in L["sky"]: T = tri(q); flat("sky_roof_blue", F(T[..., 0] * .1636, T[..., 1], 0))
        for q, x in zip(L["stadium"], (0, 3.95, 7.8, 12.95, 16.65, 20.1, 25.35)): T = tri(q); cx = (min(p[0] for p in q["o"]) + max(p[0] for p in q["o"])) / 2; flat("sky_roof_red", F((T[..., 0] - cx) * .163 + 19.0 + x, T[..., 1] - 2.7, 0))
def drum():
    ext = lambda s: np.interp(s, [4.5, 40, 60, 80, 100], [46.0, 45.0, 43.5, 40.3, 36.9])      # the lower roof's outer edge, south to west (aerial)
    def wall(a, b, dw, top, n):
        s = R.cuts(a, b); d = dw(s); f = lambda dd, z: pts(R, s, d + dd, np.full(len(s), float(z))); Q = lambda A, B, m: emit(m, np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(s) - 1)]), "drum")
        A, B, u = f(0, 3.4), f(0, top), np.r_[0, np.hypot(*np.diff(f(0, 0)[:, :2], axis=0).T).cumsum()] / 17.2; emit("sky_clad", np.concatenate([np.stack([A[:-1], A[1:], B[1:]], 1), np.stack([A[:-1], B[1:], B[:-1]], 1)]), "drum", uv=np.concatenate([np.stack([np.c_[u[:-1], 0 * u[1:]], np.c_[u[1:], 0 * u[1:]], np.c_[u[1:], 0 * u[1:] - (top - 3.4) / 4]], 1), np.stack([np.c_[u[:-1], 0 * u[1:]], np.c_[u[1:], 0 * u[1:] - (top - 3.4) / 4], np.c_[u[:-1], 0 * u[1:] - (top - 3.4) / 4]], 1)])); Q(f(0, 3.4), f(-2, 3.4), "sky_dark"); Q(f(-2, -.05), f(-2, 3.4), "sky_dark")
        for i, q in enumerate(RB):      # columns under it, small dark windows in it
            w = q if a <= q <= b else None
            if w is None: continue
            M = loc(w); dd = float(dw(np.array(w))); bx(M, -.35, .35, dd - .8, dd - .1, -.05, 3.4, "sky_edge", "drum")
        for i in range(36):      # four rows of slots, one of each to a bay (every one measured on the 2024 photo from the north)
            for z, o in ((19.2, 0), (14.9, -6.4), (10.3, 6.45), (5.7, 0)):
                w = float(at_u(339 + i * U_[-1] / 36 + o))
                w += R.L if w < a else 0
                if a + 1 < w < b - 1 and z < top - 1: M = loc(w); dd = float(dw(np.array(w))); bx(M, -1.2, 1.2, dd - .02, dd + .05, z - .25, z + .25, "sky_dark", "drum")
    wall(100, R.L + 4.5, lambda s: 0 * s + 35.6, 21.0, 0); wall(4.5, 100, lambda s: ext(s) - .6, 19.9, 1)
    s = R.cuts(4.5, 100); E = ext(s); J = lambda d, z: pts(R, s, d, np.full(len(s), float(z)) if np.isscalar(z) else z); A, B, C, D = J(0 * s + 35.7, 20.7), J(E, 20.1), J(E, 19.75), J(E - .6, 19.75)
    for X, Y, m in ((A, B, "sky_roof"), (B, C, "sky_canopy"), (C, D, "sky_canopy")): emit(m, np.concatenate([quad(X[i], X[i + 1], Y[i + 1], Y[i]) for i in range(len(s) - 1)]), "drum")
    e = float(ext(4.5)); end(R, 4.5, [(35.6, 3.4), (35.6, 20.7), (e, 20.1), (e, 19.75), (e - .6, 19.75), (e - .6, 3.4)], "sky_clad", "drum"); end(R, 4.5, [(33.6, -.05), (33.6, 3.4), (e - .6, 3.4), (e - .6, -.05)], "sky_dark", "drum")
    for q in np.arange(6.5, 47, .75): M = loc(q); bx(M, -.09, .09, 36.3, 38.7, 20.62, 20.85, "sky_dark", "drum")      # the dark slats beside the main roof
def masts():
    for (x, y), top in (((-43.4, 83.4), 50.9), ((72.3, 60.4), 49.9), ((-72.0, -61.3), 50.5), ((43.4, -83.9), 51.6)):
        M = loc(R.of(x, y)); N_ = "towers"; zb = 21.7; F = lambda z, u=0.: np.array([*M.at(np.array(u), np.array(28.4 + (18.2 - 28.4) * (z - zb) / (top - zb)))[0], z]); B = lambda z, u=0.: np.array([*M.at(np.array(u), np.array(33.8 + (18.9 - 33.8) * (z - zb) / (top - zb)))[0], z])
        bar(F(zb - .3), F(top - .6), .42, .42, "sky_white", N_); bar(B(zb - .3), B(top - 1.6), .36, .36, "sky_white", N_); L = np.linspace(zb + 1.2, top - 3, 8)
        for i, z in enumerate(L): bar(F(z), B(z), .16, .16, "sky_white", N_)
        for i, (z, w) in enumerate(zip(L, L[1:])): bar(F(z), B(w), .12, .12, "sky_white", N_)
        up = F(top) - F(top - 9); up /= np.linalg.norm(up); al = np.array([*M.e, 0.]); fw = np.cross(up, al); fw = fw if fw[:2] @ M.n < 0 else -fw; o = F(top - 8.6) + fw * .75; Q = lambda u, v, w=0.: o + al * u + up * v + fw * w      # the head: five panels in a frame leaning with the mast (Phoenix v Auckland, China photos)
        for u in (-2.7, -.9, 0, .9, 2.7): bar(Q(u, 0), Q(u, 8.6), .13, .13, "sky_white", N_)
        for j in range(6): bar(Q(-2.7, j * 1.72), Q(2.7, j * 1.72), .14, .14, "sky_white", N_)
        for v in [j * 1.72 + e for j in range(4) for e in (.42, 1.3)]:      # lamps in the lower four panels, two rows to a panel
            for u in (-2.3, -1.4, -.48, .48, 1.4, 2.3):
                m = Q(u, v, .22); T = np.linspace(0, 2 * np.pi, 9)[:-1]; tip = fw; lu = np.cross(al, tip); c = [m + .29 * (np.cos(q) * al + np.sin(q) * lu) for q in T]; bk = m - tip * .34; emit("lamp_lens", [[m, c[i], c[(i + 1) % 8]] for i in range(8)], N_); emit("sky_steel", [[bk, c[(i + 1) % 8], c[i]] for i in range(8)], N_)
        for z in (top - 9.0, top - 4.2): c = (F(z) + B(z)) / 2; w = np.linalg.norm(F(z) - B(z)) / 2 + .7; dv = np.array([*M.n, 0.]); C = [c + al * i * 1.2 + dv * j * w for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; emit("sky_white", np.concatenate([quad(*C), quad(*[q - (0, 0, .12) for q in C])]), N_); [bar(C[i] + (0, 0, h), C[(i + 1) % 4] + (0, 0, h), .05, .05, "sky_white", N_) for i in range(4) for h in (.5, 1.0)]; [bar(q, q + (0, 0, 1.0), .05, .05, "sky_white", N_) for q in C]
        for sg in (-1, 1):
            for z, u, d in ((top - 9.2, 15, 33.5), (top - 16, 11, 34.2)): p = M.at(np.array(sg * float(u)), np.array(d))[0]; bar(B(z), (*p, 21.5), .05, .05, "sky_white", N_)      # stays
A = lambda x, y: np.array([(x - 500) * .624 + 2.2, (500 - y) * .624 - 9.6])      # a place on the 1000 px aerial, 624 m wide
DECK = np.array([A(*p) for p in ((353.6, 635.5), (335.5, 654.5), (321.8, 702), (306.8, 752), (286, 820), (247.7, 920), (218, 1000), (286, 1000), (297.7, 957), (381.8, 854.5), (406.8, 874), (463.6, 777), (541, 679.5), (519, 655), (440, 662), (390, 640), (368, 615))])
def within(P, x, y):
    c = np.zeros(np.shape(x), bool)
    for (x0, y0), (x1, y1) in zip(P, np.roll(P, -1, 0)): c ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0 if y1 != y0 else 1e-9) + x0)
    return c
def deck():
    """the wide paved deck the crowd walks in on from the station, over two floors of parking (aerial; heights off the rail yard photo, its camera solved on the four masts)"""
    top, low = 6.0, 5.0; P = [tuple(p) for p in DECK]; tri = []; idx = list(range(len(P))); area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(P, P[1:] + P[:1])); idx = idx if area > 0 else idx[::-1]; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(idx) > 3:      # cut ears off the outline
        for i in range(len(idx)):
            a, b, c = (P[idx[(i + j) % len(idx)]] for j in range(3))
            if cr(a, b, c) > 1e-6 and not any(min(cr(a, b, P[q]), cr(b, c, P[q]), cr(c, a, P[q])) > -1e-9 for q in idx if P[q] not in (a, b, c)): tri.append((a, b, c)); del idx[(i + 1) % len(idx)]; break
        else: break
    tri.append(tuple(P[q] for q in idx)); T3 = np.array(tri); emit("sky_pave", np.concatenate([T3, np.full(T3.shape[:2] + (1,), top)], -1), "deck"); emit("sky_edge", np.concatenate([T3[:, ::-1], np.full(T3.shape[:2] + (1,), low)], -1), "deck")
    V = [np.array(p) for p in P[:13]]
    for i, (a, b) in enumerate(zip(V, V[1:])):
        L = np.linalg.norm(b - a); M = Rect(a, b); M = M if not within(DECK, *(M.at(np.array(L / 2), np.array(1.))[0])) else Rect(b, a); M = Rect(a, b) if L < .1 else M; n = max(1, round(L / 6.5))      # d < 0 is under the deck
        bx(M, 0, L, -.25, .02, low, top + .12, "sky_wall", "deck")
        if i < 3: louv = L if i < 2 else L * .7; f = (lambda u: u) if np.allclose(M.at(np.array(0.), np.array(0.))[0], a) else (lambda u: L - u); u0, u1 = sorted((f(0), f(louv))); bx(M, u0, u1, -.12, -.04, top + .1, top + 2.4, "sky_louvre", "deck")
        rail(M, [(0, -.15, top), (L, -.15, top)], 1.05, "sky_steel", posts=3.2, w=.06, node="deck")
        for j in range(n + 1): bx(M, j * L / n - .3, j * L / n + .3, -1.2, -.6, -.3, low, "sky_wall", "deck")
        if i > 1: bx(M, 0, L, -6, -.1, 2.3, 2.65, "sky_wall", "deck")
        sweep(M, 0, L, [(-9, -.3), (-9, low)], "sky_dark", "deck")
    C = [A(150 + x / 2.2, 600 + (y - 680) / 2.2) for x, y in ((380, 910), (470, 935), (560, 980), (640, 1030), (690, 1072))]
    for a, b in zip(C, C[1:]):      # the thin curved canopy over the gates, and the four dark shelters off it
        M = Rect(a, b); L = np.linalg.norm(b - a); bx(M, -.1, L + .1, -1.3, 1.3, top + 3.5, top + 3.7, "sky_roof", "deck"); [bx(M, u - .1, u + .1, -.1, .1, top, top + 3.5, "sky_steel", "deck") for u in np.linspace(.5, L - .5, 4)]
    for x, y in ((450, 890), (518, 915), (592, 955), (655, 995)):
        c = A(150 + x / 2.2, 600 + (y - 680) / 2.2); g = np.array([.42, .91]); M = Rect(c - g * 6, c + g * 6); bx(M, 0, 12, -2, 2, top + 2.9, top + 3.1, "sky_dark", "deck"); [bx(M, u - .1, u + .1, d - .1, d + .1, top, top + 2.9, "sky_steel", "deck") for u in (.4, 6, 11.6) for d in (-1.8, 1.8)]
bowl(); aisles(); front(); seats(); balcony(); boxes(); roof(); drum(); signs(); masts(); deck()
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
def chair():
    """one tip-up chair, folded as the empty ones are (2017 panorama, seen from behind; Macarthur photo, from the front): a moulded back .46 wide, nearly square,
    its top rolled forward, the folded pan in front of it with its round end showing below. z runs back from the front of the step."""
    def slab(o, front, back):
        """a closed plate: outline o [(x, y)], its front and back faces' z at a height and a place across"""
        o = [np.array(p, float) for p in o]; n = len(o); f = np.array([(x, y, front(x, y)) for x, y in o]); b = np.array([(x, y, back(x, y)) for x, y in o]); T = ears(o); area = sum(o[i - 1][0] * o[i][1] - o[i][0] * o[i - 1][1] for i in range(n)); r = range(n) if area > 0 else range(n)[::-1]; r = list(r); out = []
        for t in T: a, c, d = [(x, y, back(x, y)) for x, y in t]; out.append((a, d, c)); a, c, d = [(x, y, front(x, y)) for x, y in t]; out.append((a, c, d))      # seen from behind and from the field
        for i, j in zip(r, r[1:] + r[:1]): out += [(f[i], b[i], b[j]), (f[i], b[j], f[j])]
        t = np.array(out, float); return t if np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() < 0 else t[:, ::-1]      # clockwise from outside, as Godot draws
    lean = lambda y: .545 + (y - .40) * .19; curl = lambda x: -.5 * x * x
    B = slab([(-.205, .41), (0, .40), (.205, .41), (.23, .50), (.23, .82), (.20, .875), (0, .89), (-.20, .875), (-.23, .82), (-.23, .50)], lambda x, y: lean(y) - .03 + curl(x) - (.04 if y > .87 else 0), lambda x, y: lean(y) + curl(x))
    P = slab([(-.14, .27), (.14, .27), (.20, .35), (.205, .74), (.15, .80), (-.15, .80), (-.205, .74), (-.20, .35)], lambda x, y: .425 + (y - .3) * .10, lambda x, y: .475 + (y - .3) * .10)
    M = [np.tile([p], (3, 1)) for p in ((0, 0, .35), (0, .44, .10), (0, .44, .52))]      # marks, not drawn: the floor and the pan when it is down, where a supporter sits (Oval3DCrowd.sitting_spot)
    np.concatenate([B, P, np.array(M, float)]).astype("<f4").tofile(OUT / "seat_tmpl.bin"); print("chair", len(B) + len(P), "triangles")
emit("sky_leg", np.concatenate(LEGS), "seat_posts")
prune()
for (nd, m), q in G.items(): k.add(m, np.concatenate([a for a, _ in q]), uv=np.concatenate([b for _, b in q]), node=nd)
OUT.mkdir(parents=True, exist_ok=True); chair(); k.save(str(OUT / "sky.glb")); tot = 0
for c, q in SEATS.items(): a = np.concatenate(q).astype("<f4"); tot += len(a); a.tofile(OUT / ("seats_%s.bin" % c)); print("%-18s %6d" % (c, len(a)))
print("seats", tot, "| triangles", {n: sum(len(a) for (nd, _), q in G.items() if nd == n for a, _ in q) for n in {n for n, _ in G}}, sum(len(a) for q in G.values() for a, _ in q))
if len(sys.argv) > 3:      # the surroundings: part 1, part 2, the near trees' places
    k = Kit(sys.argv[3]); n = sum(k.drop(nd, "", lambda c: within(DECK, c[:, 0], -c[:, 2]) & (c[:, 1] > -1.2)) for nd in ("bg_bld_block", "bg_roof_block", "bg_roof_plant")); print("surroundings:", n, "triangles out")      # the stand-in buildings where the deck is
    soup = lambda K, nd: np.concatenate([p.V[p.keep] for p in K.find(nd, "")]); land = soup(k, "bg_near_ground")
    # the land stopped short of the drum and the harbour's green showed in the gap: it goes on under the walls, painted from the same map
    near = land[np.abs(land[:, :, [0, 2]]).min(1).max(1) < 200]; a, b, c = (near[:, i][:, [0, 2]] for i in range(3)); X = lambda p, q: p[..., 0] * q[..., 1] - p[..., 1] * q[..., 0]
    def covered(p): u, v, w = X(b - a, p - a), X(c - b, p - b), X(a - c, p - c); return bool((((u >= 0) & (v >= 0) & (w >= 0)) | ((u <= 0) & (v <= 0) & (w <= 0))).any())
    th = np.linspace(0, 2 * np.pi, 145); D = np.stack([np.cos(th), np.sin(th)], 1); ri = 1 / np.hypot(D[:, 0] / 88, D[:, 1] / 105); ro = []
    for d, r0 in zip(D, ri): bare = [r for r in np.arange(r0, 175, 1.) if not covered(d * r)]; ro.append(max(bare, default=r0) + 4)
    ro = np.maximum.reduce([ro, np.roll(ro, 1), np.roll(ro, -1)]); ro[-1] = ro[0]; P, Q = D * ri[:, None], D * ro[:, None]; print("land carried in from", ro.min().round(), "to", ro.max().round(), "m")
    V = np.concatenate([np.stack([P[:-1], Q[1:], Q[:-1]], 1), np.stack([P[:-1], P[1:], Q[1:]], 1)]); V = np.stack([V[..., 0], np.full(V.shape[:2], .02), V[..., 1]], -1); e = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] < 0; V[e] = V[e][:, ::-1]
    k.add("ground", V, uv=V[..., [0, 2]] / 3000 + .5, node="bg_near_ground_foot")
    # the railway: two whole rails on every track (they were broken into white dashes), rust brown as in the yard photos
    B = soup(k, "bg_rail_bed").reshape(-1, 2, 3, 3); qa, qb, qc, qd = B[:, 0, 0], B[:, 0, 1], B[:, 0, 2], B[:, 1, 2]; h = (qd + qc - qa - qb)[:, [0, 2]]; h /= np.linalg.norm(h, axis=1)[:, None] + 1e-9; T = []; i = 0; k.drop("bg_rails", "rails")
    while i < len(B):
        j = i
        while j + 1 < len(B) and j - i < 5 and np.abs(qd[j] - qa[j + 1]).max() < .02 and np.abs(qc[j] - qb[j + 1]).max() < .02 and h[i] @ h[j + 1] > .9997: j += 1
        for f in (.5 - .72 / 2.8, .5 + .72 / 2.8):
            w = .06 / 2.8; p = [qa[i] + (qb[i] - qa[i]) * (f - w), qa[i] + (qb[i] - qa[i]) * (f + w), qd[j] + (qc[j] - qd[j]) * (f + w), qd[j] + (qc[j] - qd[j]) * (f - w)]; T += [[p[0], p[1], p[2]], [p[0], p[2], p[3]]]
        i = j + 1
    T = np.array(T); T[..., 1] += .12; e = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])[:, 1] < 0; T[e] = T[e][:, ::-1]; k.add("rails", T, node="bg_rails", col=(118, 104, 92)); print("rails", len(T)); k.save(str(OUT / "sky_backdrop_part1.glb"))
    # no trees standing in the harbour
    m = land.mean(1); wet = lambda x, z: np.median(m[np.argpartition((m[:, 0] - x) ** 2 + (m[:, 2] - z) ** 2, 3)[:3], 1]) < -1.2 or max(abs(x), abs(z)) > 1500
    k = Kit(sys.argv[4]); p, = k.find("bg_trees_joined", ""); ids = np.unique(p.V.reshape(-1, 3).round(2), axis=0, return_inverse=True)[1].reshape(-1, 3); up = np.arange(ids.max() + 1)
    def root(i):
        while up[i] != i: up[i] = up[up[i]]; i = up[i]
        return i
    for x, y, z in ids: a, b, c = root(x), root(y), root(z); up[b] = up[a]; up[c] = up[a]
    g = np.array([root(i) for i in ids[:, 0]]); out = {q for q in np.unique(g) if wet(*p.V[g == q].reshape(-1, 3)[:, [0, 2]].mean(0)) and p.V[g == q][..., 1].mean() < 14}; go = np.isin(g, list(out)); p.keep &= ~go; print("far crowns", len(np.unique(g)), "in the water", len(out)); k.save(str(OUT / "sky_backdrop_part2.glb"))
    t = np.fromfile(sys.argv[5], "<f4").reshape(-1, 6); c = np.fromfile(sys.argv[5].replace(".bin", "_col.bin"), "<f4").reshape(len(t), -1); bad = (t[:, 1] < -1.2); print("near trees", len(t), "in the water", bad.sum()); t[~bad].tofile(OUT / "backdrop_trees.bin"); c[~bad].tofile(OUT / "backdrop_trees_col.bin")
