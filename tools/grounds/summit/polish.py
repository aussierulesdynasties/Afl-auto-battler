"""Summit Sport and Recreation Park, Mount Barker: the clubroom stand, the dugouts, the scorers' box, the fence, the light towers and the land round the oval,
measured off 28 photos of 9 January 2026 (Wikimedia Commons, all with their places) and the aerial. python polish.py BASE_DIR PART2_DIR OUT_DIR

Building frame: u north along the front, f toward the field, y up from the turf; its place and size come from a joint solve of five photo cameras (1 to 2 pixels).
"""
import io, math, os, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union, substring
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.dirname(HERE), os.path.join(os.path.dirname(HERE), "terrain")]
from glbkit import Kit, quad, box, beam, tube, pipe
from drape import Patch
import terrain
BASE, PART2, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
k = Kit(BASE + "/summit.glb"); bg = Kit(BASE + "/summit_backdrop_part1.glb"); rng = np.random.default_rng(7)

# ---------------------------------------------------------------- frames
O = np.array([-70.388, 0, -25.902]); U = np.array([.32205, 0, -.94672]); F = np.array([.94672, 0, .32205]); Y = np.array([0, 1., 0])
O = O - F * 1.2      # the path before the seats is 2.7 m wide in photos 04 and 05; the fence stays on the line the match plays to
M = np.stack([U, Y, F])
W = lambda V: np.asarray(V, float) @ M + O                     # (u, y, f) -> model metres
xz = lambda u, f: tuple((O + U * u + F * f)[[0, 2]])           # (u, f) -> (x, z)
def add(m, V, uv=None, node="stand"): k.add(m, W(V), uv, node)

# ---------------------------------------------------------------- paints
def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
def tile_noise(n, m, seed):
    g = np.random.default_rng(seed).random((m, m)); s = np.arange(n) * m / n; i = s.astype(int); t = s - i; t = t * t * (3 - 2 * t); a = lambda p, q: g[np.ix_(p % m, q % m)]
    return (a(i, i) * (1 - t) + a(i, i + 1) * t) * (1 - t)[:, None] + (a(i + 1, i) * (1 - t) + a(i + 1, i + 1) * t) * t[:, None]
def grainy(col, amp, sizes, n=512, seed=1, spread=(1, 1, 1)):
    a = sum((tile_noise(n, m, seed + j) - .5) * w for j, (m, w) in enumerate(sizes)); a = a / a.std(); return np.asarray(col, float) * (1 + amp * a[:, :, None] * np.asarray(spread))
GREEN = (104, 116, 98); NAVY = (40, 43, 53)
def boards(n=512, per=8):      # boards 150 mm wide: a tile of 1.2 m
    a = grainy(GREEN, .025, [(8, 1), (128, .6)], n, 5); w = n // per
    for i in range(per): a[:, i * w:i * w + 5] *= .72; a[:, i * w + 5:i * w + 9] *= 1.05
    return a
for x in ("materials", "textures", "images", "samplers"): k.j[x] = []      # nothing of the old model stays
k.paint("lamps", (232, 236, 238), .3)
k.paint("sm_board", tex=png(boards()), rough=.85); k.paint("sm_navy", NAVY, .6); k.paint("sm_dark", (30, 31, 36), .8); k.paint("sm_soffit", (56, 55, 48), .9)
k.paint("sm_roof", (170, 164, 148), .7); k.paint("sm_under", (132, 136, 108), .75); k.paint("sm_conc", tex=png(grainy((150, 149, 144), .035, [(6, 1), (40, .6), (200, .5)], 256, 9)), rough=.95)
k.paint("sm_paver", tex=png(grainy((104, 104, 104), .03, [(8, 1), (160, .8)], 256, 11)), rough=.95); k.paint("sm_nosing", (52, 52, 54), .9); k.paint("sm_block", (138, 128, 116), .95)
k.paint("sm_glass", (52, 58, 62), .2); k.paint("sm_blind", (118, 122, 122), .45); k.paint("sm_white", (222, 222, 218), .6); k.paint("sm_rail", (38, 39, 44), .5); k.paint("sm_alu", (176, 180, 184), .45, .3)
k.paint("sm_agg", tex=png(grainy((156, 133, 106), .10, [(64, .6), (200, 1.), (256, .8)], 512, 21, (1, 1.05, 1.15))), rough=.98); k.paint("sm_galv", (150, 153, 156), .55, .3); k.paint("sm_shed", (62, 64, 68), .7); k.paint("sm_solar", (34, 40, 58), .3)
k.paint("sm_picket", (226, 226, 220), .7); k.paint("sm_led", (120, 122, 116), .8)
f0 = lambda V, s: np.asarray(V)[:, :, :] / s


# ---------------------------------------------------------------- shapes of the building
SLOPE_R = .0894; deck = lambda f: 8.70 + SLOPE_R * f; sof = lambda f: 7.70 + .0917 * (f + 2.9); top = lambda f: 6.25 + .048 * (f + 8.28); FLOOR = 2.85
def bx(m, u0, u1, y0, y1, f0, f1, node="stand", uvs=None):
    V = box(((u0 + u1) / 2, (y0 + y1) / 2, (f0 + f1) / 2), ((u1 - u0) / 2, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, (f1 - f0) / 2)); add(m, V, planar(V, uvs) if uvs else None, node)
def planar(V, s):      # texture laid by the face each triangle looks along
    n = abs(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])); a = n.argmax(1); t = np.zeros((len(V), 3, 2))
    for i, (p, q) in enumerate(((2, 1), (0, 2), (0, 1))): t[a == i] = V[a == i][:, :, (p, q)]
    return t / s
def arc(c, r, a0, a1, n=9): return [(c[0] + r * math.cos(t), c[1] + r * math.sin(t)) for t in np.radians(np.linspace(a0, a1, n))]
def wall(m, P, y0, y1, holes=(), s0=0., uvs=1.2):
    """A wall along P [(u, f)], from y0 to y1 (numbers or functions of f), holes [(from, to, low, high)] along its length."""
    P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; lo = y0 if callable(y0) else (lambda f: y0); hi = y1 if callable(y1) else (lambda f: y1)
    S = np.unique(np.r_[L, [x for h in holes for x in h[:2] if 0 < x < L[-1]]]); at = lambda s: np.array([np.interp(s, L, P[:, 0]), np.interp(s, L, P[:, 1])]); T, V = [], []
    for a, b in zip(S[:-1], S[1:]):
        if b - a < 1e-6: continue
        A, B = at(a), at(b); cuts = sorted([h[2:] for h in holes if h[0] <= a + 1e-6 and h[1] >= b - 1e-6]); la, lb = lo(A[1]), lo(B[1]); spans = []
        for y, z in cuts: spans.append((la, lb, y, y)); la = lb = z
        spans.append((la, lb, hi(A[1]), hi(B[1])))
        for p, q, r, t in spans:
            if max(r - p, t - q) < 1e-4: continue
            T.append(quad((A[0], p, A[1]), (B[0], q, B[1]), (B[0], t, B[1]), (A[0], r, A[1]))); V.append(quad((a + s0, p), (b + s0, q), (b + s0, t), (a + s0, r)))
    add(m, np.concatenate(T), np.concatenate(V) / uvs)
def opening(a, b, s0, s1, y0, y1, cols, rows=(), glass="sm_glass", back=.10, w=.07, sill=None, node="stand"):
    """A framed window or door in the wall from a to b (u, f): cols and rows are the places (0 to 1) of its bars; back: how far the panes sit in."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.linalg.norm(b - a); n = np.array([-d[1], d[0]]) * (1 if sill is None else sill); p = lambda s, y, i: (a[0] + d[0] * s + n[0] * i, y, a[1] + d[1] * s + n[1] * i)
    add(glass, quad(p(s0, y0, back), p(s1, y0, back), p(s1, y1, back), p(s0, y1, back)), node=node)
    for s in [0, *cols, 1]:
        x = s0 + (s1 - s0) * s; x = min(max(x, s0 + w / 2), s1 - w / 2); add("sm_navy", box(p(x, (y0 + y1) / 2, back / 2 - .01), np.array([d[0], 0, d[1]]) * w / 2, (0, (y1 - y0) / 2, 0), np.array([n[0], 0, n[1]]) * (back / 2 + .02)), node=node)
    for r in [0, *rows, 1]:
        y = y0 + (y1 - y0) * r; y = min(max(y, y0 + w / 2), y1 - w / 2); c = p((s0 + s1) / 2, y, back / 2 - .01); add("sm_navy", box(c, np.array([d[0], 0, d[1]]) * (s1 - s0) / 2, (0, w / 2, 0), np.array([n[0], 0, n[1]]) * (back / 2 + .02)), node=node)
# the inside of a wall is to its right going along it: S wing and front run south to north with the field on the left, so sill = -1 puts panes behind them

# walls: the south wing (its rounded front corner), the north wing, the rear, the council's end room
R = 1.2; f8 = -8.28
SW = [(-12.65, -12.0), (-12.65, f8 - R)] + arc((-12.65 + R, f8 - R), R, 180, 90)[1:] + [(-6.2, f8)]; NW = [(6.04, f8), (12.9 - R, f8)] + arc((12.9 - R, f8 - R), R, 90, 0)[1:] + [(12.9, -16.3)]
sl = lambda P: np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.asarray(P), axis=0), axis=1))]
Ls = sl(SW); Ln = sl(NW); sS = lambda u: Ls[-1] - (-6.2 - u); sN = lambda u: u - 6.04; sNf = lambda f: Ln[-1] - (f + 16.3)
wall("sm_board", SW, FLOOR, top, [(sS(-10.7), sS(-6.9), 3.17, 5.08)]); wall("sm_dark", SW, top, sof)
wall("sm_board", NW, FLOOR, top, [(sN(6.9), sN(9.33), FLOOR, 5.1), (sNf(-9.6), sNf(-10.45), FLOOR, 4.95)]); wall("sm_dark", NW, top, sof)
opening((-12.65, f8), (-6.2, f8), 1.95, 5.75, 3.17, 5.08, (.31, .62), (.2,), "sm_blind", sill=-1)
opening((6.04, f8), (12.9, f8), .86, 3.29, FLOOR, 5.1, (.25, .5, .75), (.42,), "sm_blind", sill=-1); bx("sm_navy", 6.97, 9.26, FLOOR + .06, 3.76, f8 - .09, f8 - .05)
bx("sm_dark", 9.45, 10.6, 3.58, 5.1, f8 - .02, f8 + .05); bx("sm_navy", 10.0, 10.04, 3.6, 5.08, f8 + .05, f8 + .06)      # the black two-door board beside them
for u0, u1 in ((-10.9, -6.9), (6.9, 10.6)): bx("sm_white", u0, u1, 6.0, 6.06, f8, f8 + .07)                                 # white light strips
bx("sm_navy", 12.84, 12.95, FLOOR, 4.95, -10.45, -9.6); bx("sm_glass", 12.95, 12.96, 3.85, 4.75, -9.82, -9.70); bx("sm_alu", 12.95, 13.02, 3.82, 3.86, -10.36, -10.22)
# the middle: seven tall panes, a clear band over them, a glass door each side
g = f8 - .12
for u in (-6.13, -4.9, 4.9, 5.97): bx("sm_navy", u - .08, u + .08, FLOOR, sof(g), g - .1, g + .1)
bx("sm_navy", -6.2, 6.04, 5.72, 5.9, g - .09, g + .11); bx("sm_dark", -6.2, 6.04, 6.86, sof(g), g - .02, g + .06); bx("sm_navy", -6.2, 6.04, 6.8, 6.9, g - .06, g + .08); bx("sm_navy", -6.2, 6.04, FLOOR, 2.95, g - .06, g + .08)
add("sm_blind", quad((-4.82, 2.95, g), (4.82, 2.95, g), (4.82, 5.72, g), (-4.82, 5.72, g))); add("sm_glass", quad((-6.05, 5.9, g), (5.9, 5.9, g), (5.9, 6.8, g), (-6.05, 6.8, g)))
for i in range(1, 7): u = -4.9 + 1.4 * i; bx("sm_navy", u - .045, u + .045, 2.95, 5.72, g - .03, g + .06)
for u0, u1 in ((-6.05, -4.98), (4.98, 5.89)):
    add("sm_glass", quad((u0, 2.95, g), (u1, 2.95, g), (u1, 4.93, g), (u0, 4.93, g))); add("sm_blind", quad((u0, 5.0, g), (u1, 5.0, g), (u1, 5.72, g), (u0, 5.72, g))); bx("sm_navy", u0, u1, 4.9, 5.02, g - .04, g + .07); bx("sm_alu", u1 - .16, u1 - .12, 3.7, 4.1, g + .02, g + .08)
# the south end: the council's room, the entrance glass between it and the wing
A0, A1, RR = -20.2, -17.55, -20.2
wall("sm_board", [(-9.7, RR), (-12.9, RR), (-12.9, A1), (-6.9, A1)], 2.2, top); wall("sm_dark", [(-9.7, RR), (-12.9, RR), (-12.9, A1), (-6.9, A1)], top, sof)
wall("sm_dark", [(-9.6, -11.75), (-12.65, -12.0)], FLOOR, sof); wall("sm_dark", [(-6.9, A1), (-6.9, -14.0)], FLOOR, sof)
a, b = (-6.9, -14.0), (-9.6, -11.75); LG = math.hypot(2.7, 2.25)
opening(a, b, 0, LG, FLOOR, 5.55, (.2, .5, .8), (), "sm_glass", .12, .1, sill=1); opening(a, b, 0, LG, 5.6, sof(-13), (.5,), (), "sm_glass", .12, .08, sill=1)
for y, z in ((4.0, .34), (4.95, .22)): bx("sm_white", -11.6, -11.6 + z, y - z * .6, y + z * .6, -11.83, -11.79)      # the defibrillator and its sign
bx("sm_white", -12.7, -12.64, 4.8, 5.05, -10.2, -10.0)
# the north room and the rear
wall("sm_dark", [(12.9, -16.3), (12.9, RR), (-1.0, RR)], 5.3, sof); wall("sm_navy", [(12.9, -16.3), (12.9, RR), (-1.0, RR)], 2.55, 3.55); wall("sm_block", [(12.86, -16.3), (12.86, RR + .04), (-9.7, RR + .04)], .6, 2.55); wall("sm_block", [(12.86, -13.0), (12.86, -16.3)], .6, FLOOR)
opening((12.9, -16.3), (12.9, RR), 0, 3.9, 3.55, 5.3, (.34, .67), (), "sm_blind", .1, .1, sill=1); opening((12.9, RR), (-1.0, RR), 0, 13.9, 3.55, 5.3, [i / 9 for i in range(1, 9)], (), "sm_glass", .1, .09, sill=1)
for s in (1.3, 2.6): bx("sm_dark", 12.89, 12.92, 2.57, 3.53, -16.3 - s - .015, -16.3 - s + .015)
wall("sm_board", [(-1.0, RR), (-9.7, RR)], 2.55, top); wall("sm_dark", [(-1.0, RR), (-9.7, RR)], top, sof)
for u in (-10.2, -1.6, 7.5):      # downpipes with their cranked heads
    add("sm_dark", beam((u, 1.4, RR - .14), (u, 5.45, RR - .14), .16)); add("sm_dark", beam((u, 5.4, RR - .14), (u, 5.62, RR - 1.2), .16)); add("sm_dark", beam((u, 5.58, RR - 1.2), (u, sof(RR - 1.2), RR - 1.2), .16))
def louvre(u, fa, fb, y0, y1, out):
    bx("sm_navy", min(u, u + out * .05), max(u, u + out * .05), y0, y1, fa, fb)
    for i in range(4): y = y0 + (y1 - y0) * (i + .5) / 4; add("sm_dark", box((u + out * .07, y, (fa + fb) / 2), (.05, .02 * out, 0), (0, .012, 0), (0, 0, (fb - fa) / 2 - .05)))
louvre(-12.9, -19.8, -18.5, 5.86, 6.12, -1); louvre(12.9, -13.6, -12.5, 6.2, 6.5, 1)
# the council's sign on the boards: the round device and two lines of letters, traced from photos 03 and 14
def sign():
    n = (640, 192); im = Image.fromarray(np.clip(np.tile(boards()[:192, :320], (1, 2, 1)), 0, 255).astype("u1")); d = ImageDraw.Draw(im); c = (214, 214, 206); d.ellipse((6, 6, 186, 186), fill=c)
    for i in range(11):      # the reeds with their round heads
        t = math.radians(-78 + i * 13); r = 60 + 14 * (i % 3); x, y = 70 + 1.25 * r * math.sin(t + .5), 176 - 1.3 * r * abs(math.cos(t * .55)); d.line((78, 180, (78 + x) / 2 - 6, (180 + y) / 2, x, y), fill=GREEN, width=5); d.ellipse((x - 8, y - 8, x + 8, y + 8), fill=GREEN)
    fb = ImageFont.truetype("C:/Windows/Fonts/calibri.ttf", 84); fs = ImageFont.truetype("C:/Windows/Fonts/calibri.ttf", 52)
    for s, y, ft, w in (("MOUNT BARKER", 24, fb, 430), ("DISTRICT COUNCIL", 108, fs, 370)):
        x0, y0, x1, y1 = ft.getbbox(s); t = Image.new("L", (x1 - x0, y1 - y0)); ImageDraw.Draw(t).text((-x0, -y0), s, 255, ft); t = t.resize((w, int((y1 - y0) * w / (x1 - x0) * 1.12)), Image.LANCZOS); im.paste(Image.new("RGB", t.size, c), (636 - w, y), t)
    return png(np.array(im))
k.paint("sm_sign", tex=sign(), rough=.8); q = [[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]]
add("sm_sign", quad((-12.92, 3.05, -19.45), (-12.92, 3.05, -17.9), (-12.92, 3.515, -17.9), (-12.92, 3.515, -19.45)), q); add("sm_sign", quad((12.92, 3.72, -14.3), (12.92, 3.72, -15.85), (12.92, 4.185, -15.85), (12.92, 4.185, -14.3)), q)

# the roof: 35 pleats of steel deck running front to back, the edges at the pleats' tops; under it the dark ceiling with its navy edge beam
N = 35; uf = lambda i, f: (-14.25 + 28.5 * i / N) * (1 + f / 22.6 * 0) + (-14.5 + 28.3 * i / N - (-14.25 + 28.5 * i / N)) * (-f / 22.6); DR = -22.6; PD = .30
prof = [(0, 0), (.04, 0), (.45, -PD), (.55, -PD), (.96, 0), (1, 0)]
for m, dy in (("sm_roof", 0), ("sm_under", -.035)):
    for i in range(N):
        for (a, ya), (b, yb) in zip(prof[:-1], prof[1:]): add(m, quad((uf(i + a, 0), deck(0) + ya + dy, 0), (uf(i + b, 0), deck(0) + yb + dy, 0), (uf(i + b, DR), deck(DR) + yb + dy, DR), (uf(i + a, DR), deck(DR) + ya + dy, DR)), node="stand_roof")
for f in (0, DR):      # the sheet's thickness at both ends
    for i in range(N):
        for (a, ya), (b, yb) in zip(prof[:-1], prof[1:]): add("sm_under", quad((uf(i + a, f), deck(f) + ya, f), (uf(i + b, f), deck(f) + yb, f), (uf(i + b, f), deck(f) + yb - .035, f), (uf(i + a, f), deck(f) + ya - .035, f)), node="stand_roof")
for i, s in ((0, -1), (N, 1)):      # the flat turned-down sheet along each side
    e = .30; add("sm_under", quad((uf(i, 0), deck(0), 0), (uf(i, DR), deck(DR), DR), (uf(i, DR) - s * .10, deck(DR) - .36, DR), (uf(i, 0) - s * .10, deck(0) - .36, 0)), node="stand_roof")
C4 = [(-13.9, -2.9), (13.8, -2.9), (13.5, -22.3), (-14.2, -22.3)]; q = [(u, sof(f), f) for u, f in C4]; add("sm_soffit", quad(*q), node="stand_roof"); q2 = [(u, sof(f) + .30, f) for u, f in C4]; add("sm_dark", quad(*q2), node="stand_roof")
for i in range(4): a, b = C4[i], C4[(i + 1) % 4]; add("sm_navy", beam((a[0], sof(a[1]) + .17, a[1]), (b[0], sof(b[1]) + .17, b[1]), .12, .36), node="stand_roof")
for s, u in ((-1, -13.95), (1, 13.75)):      # the little props from the beam to the roof's edge
    for f in (-3.4, -9.8, -20.8): add("sm_navy", beam((u, sof(f) + .2, f), (u + s * .32, deck(f) - .30, f), .07, .1), node="stand_roof")
for u in (-9.2, -3.1, 3.1, 9.2): bx("sm_dark", u - .28, u + .28, sof(-3.6) - .42, sof(-3.6) - .1, -3.75, -3.4, "stand_roof"); bx("sm_dark", u - .04, u + .04, sof(-3.6) - .12, sof(-3.6) + .02, -3.62, -3.54, "stand_roof")
for u in (-10, -5, 0, 5, 10): bx("sm_white", u - .09, u + .09, sof(-6) - .015, sof(-6) + .01, -6.09, -5.91, "stand_roof")

# the terrace, the six rows, the stairs, the two players' races
slab = [(-15.9, -4.5), (15.9, -4.5), (15.9, -7.0), (15.5, -7.84), (14.28, -13.07), (12.8, -13.3), (12.8, -20.1), (-12.84, -20.15), (-17.04, -16.4), (-16.2, -8.5), (-15.9, -7.0)]
sp = Polygon(slab); T = np.array([np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(sp).geoms]); V = np.stack([T[:, :, 0], np.full(T.shape[:2], FLOOR), T[:, :, 1]], 2); add("sm_paver", V, planar(V, 3.0))
V = V.copy(); V[:, :, 1] = 2.55; add("sm_conc", V, planar(V, 3.0)); wall("sm_conc", slab + slab[:1], 2.2, FLOOR, uvs=3.0)
RISE, GO, TOPF = .46, .78, -4.5; yk = lambda i: .09 + RISE * i; fk = lambda i: .18 - GO * i      # row i (0 in front): its tread's height and front edge
BLK = [(-13.90, -10.2, 7), (-8.5, -1.15, 14), (1.75, 8.6, 13), (10.2, 13.77, 7)]; ST = [(-10.2, -8.5), (-1.15, 1.75), (8.6, 10.2)]
for u0, u1, _ in BLK:
    for i in range(6): bx("sm_conc", u0, u1, -.25 if i == 0 else yk(i) - RISE - .02, yk(i), fk(i) - GO - (.02 if i < 5 else 0), fk(i), uvs=3.0)
    wall("sm_conc", [(u0, .18), (u1, .18)], -.25, .09, uvs=3.0)
for u0, u1 in ST:
    for j in range(15):
        y1 = .19 * (j + 1); fr = TOPF + (14 - j) * .312; bx("sm_conc", u0, u1, max(-.1, y1 - .24), y1, fr - (.312 if j < 14 else .02), fr, uvs=3.0)
        if j < 14: bx("sm_nosing", u0 + .02, u1 - .02, y1, y1 + .006, fr - .06, fr)
    bx("sm_nosing", u0 + .02, u1 - .02, FLOOR, FLOOR + .006, TOPF - .06, TOPF)
# the sides of the rows where the stairs' steps leave a gap: a cheek under each block's end
for u in [x for b in BLK for x in b[:2]]:
    P = [(.18, -.25)] + [p for i in range(6) for p in ((fk(i), yk(i)), (fk(i) - GO, yk(i)))] + [(TOPF, -.25)]; g = Polygon([(a, b) for a, b in P]).buffer(0)
    t = np.array([np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(g).geoms]); V = np.stack([np.full(t.shape[:2], u), t[:, :, 1], t[:, :, 0]], 2); add("sm_conc", V, planar(V, 3.0))
def rail(P, hh=.95, post=1.6, bars=None, node="rails", w=.05, mid=False, hand=False):
    """A steel balustrade along P [(u, y, f)] at the feet: posts, a flat top bar; bars: thin uprights every so far; hand: a round handrail inside it."""
    P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; at = lambda s: np.array([np.interp(s, L, P[:, i]) for i in range(3)]); up = np.array([0, hh, 0])
    for a, b in zip(P[:-1], P[1:]):
        add("sm_rail", beam(a + up, b + up, w, .03), node=node)
        if bars or mid: add("sm_rail", beam(a + [0, .1, 0], b + [0, .1, 0], w, .03), node=node)
        if hand: add("sm_galv", tube(a + [0, hh - .16, 0], b + [0, hh - .16, 0], .024, n=6), node=node)
    n = max(1, round(L[-1] / post))
    for s in np.linspace(0, L[-1], n + 1): p = at(s); add("sm_rail", beam(p - [0, .1, 0], p + up, .05), node=node)
    if bars:
        for s in np.arange(bars, L[-1], bars): p = at(s); d = at(min(s + .05, L[-1])) - at(max(s - .05, 0)); d /= np.linalg.norm(d); add("sm_rail", box(p + [0, hh / 2 + .05, 0], d * .006, (0, hh / 2 - .05, 0), np.cross(d, Y) * .03), node=node)
for u0, u1, _ in BLK: rail([(u0 + .03, FLOOR, -4.62), (u1 - .03, FLOOR, -4.62)], .95, 1.75, mid=False); add("sm_rail", beam((u0 + .03, FLOOR + .5, -4.62), (u1 - .03, FLOOR + .5, -4.62), .02), node="rails")
u = .1; P = [(u, 0, .35), (u, 0, .05), (u, FLOOR, -4.5), (u, FLOOR, -4.95)]
for a, b in zip(P[:-1], P[1:]): add("sm_rail", tube(np.add(a, [0, .95, 0]), np.add(b, [0, .95, 0]), .025, n=6), node="rails")
for t in (0, .25, .5, .75, 1): p = np.array(P[1]) * (1 - t) + np.array(P[2]) * t; add("sm_rail", beam(p - [0, .05, 0], p + [0, .95, 0], .05), node="rails")
for p in (P[0], P[3]): add("sm_rail", beam(p, np.add(p, [0, .95, 0]), .05), node="rails")
ST_T = [(.5, .80), (-4.35, 3.8), (-6.95, 3.8)]
def slabside(m, u, t, prof):      # a wall standing along f: prof [(f, y)] its outline
    g = Polygon(prof); T = np.array([np.array(q.exterior.coords)[:3] for q in shapely.constrained_delaunay_triangles(g).geoms])
    for x in (u - t / 2, u + t / 2): V = np.stack([np.full(T.shape[:2], x), T[:, :, 1], T[:, :, 0]], 2); add(m, V, planar(V, 3.0))
    for (a, b), (c, d) in zip(prof, prof[1:] + prof[:1]): V = quad((u - t / 2, b, a), (u + t / 2, b, a), (u + t / 2, d, c), (u - t / 2, d, c)); add(m, V, planar(V, 3.0))
for s, ui, uo in ((-1, -13.96, -15.75), (1, 13.83, 15.62)):
    slabside("sm_navy", ui, .12, ST_T + [(-6.95, 2.86), (-4.5, 2.86), (-4.5, -.25), (.5, -.25)]); slabside("sm_navy", uo - s * .11, .04, [(a, b + .02) for a, b in ST_T] + [(-6.95, -.25), (.5, -.25)])
    slabside("sm_conc", uo + s * .04, .24, [(.75, .45), (-4.3, 3.5), (-6.95, 3.5), (-8.2, 2.8), (-8.2, -.3), (.75, -.3)]); slabside("sm_navy", uo + s * .18, .04, [(a, b + .02) for a, b in ST_T] + [(-6.95, 2.85), (-4.35, 2.85), (.26, 0.), (.5, 0.)])
    u0, u1 = sorted((ui, uo - s * .1)); bx("sm_navy", u0, u1, 2.35, 3.8, -4.47, -4.35); bx("sm_dark", u0, u1, 2.35, 2.55, -8.3, -4.47); bx("sm_dark", u0, u1, 0, 2.55, -8.36, -8.3); bx("sm_navy", (u0 + u1) / 2 - .48, (u0 + u1) / 2 + .48, 0, 2.1, -8.3, -8.25)
    bx("sm_conc", u0, u1, -.25, .03, -8.3, .5, uvs=3.0); bx("sm_dark", ui - .06, ui + .06, 0, 2.6, -8.3, -4.5)
    rail([(ui, FLOOR, -6.95), (uo, FLOOR, -6.95)] if s < 0 else [(ui, FLOOR, -6.95), (uo, FLOOR, -6.95)], .95, .9, .12)
# the seats: tip-up, folded, on the risers behind each row
def chair():
    P = []; n = 7; x = np.linspace(-1, 1, n); hw, y0, y1 = .222, .42, .90; yt = y1 - .10 * abs(x) ** 3; z = lambda y: .055 - .10 * (y - y0)
    for a, b, p, q in zip(x[:-1], x[1:], yt[:-1], yt[1:]): P += [((a * hw, y0, z(y0)), (b * hw, y0, z(y0)), (b * hw, q, z(q))), ((a * hw, y0, z(y0)), (b * hw, q, z(q)), (a * hw, p, z(p)))]
    for a, b, p, q in zip(x[:-1], x[1:], yt[:-1], yt[1:]): P += [((a * hw, p, z(p)), (b * hw, q, z(q)), (b * hw, q - .01, z(q) - .03)), ((a * hw, p, z(p)), (b * hw, q - .01, z(q) - .03), (a * hw, p - .01, z(p) - .03))]
    pan = [(-.2, .37, .10), (.2, .37, .10), (.2, .70, .155), (.12, .76, .165), (-.12, .76, .165), (-.2, .70, .155)]; bk = [(a, b, c - .045) for a, b, c in pan]
    P += [(pan[0], pan[i], pan[i + 1]) for i in range(1, 5)] + [(pan[i], bk[i], bk[(i + 1) % 6]) for i in range(6)] + [(pan[i], bk[(i + 1) % 6], pan[(i + 1) % 6]) for i in range(6)]
    P += [((-.03, .38, .09), (.03, .38, .09), (.03, .30, -.02)), ((-.03, .38, .09), (.03, .30, -.02), (-.03, .30, -.02))]; sit = (0, .42, .30)
    return np.array(P + [(sit,) * 3], "<f4")
chair().tofile(OUT + "/seat_tmpl.bin"); S = []
for u0, u1, n in BLK:
    w = (u1 - u0) / n
    for i in range(6):
        for j in range(n): p = W((u0 + w * (j + .5), yk(i), fk(i) - GO + .01)); S.append(np.c_[np.stack([U, Y, F], 1), p].ravel())
np.array(S, "<f4").tofile(OUT + "/seats_seat_summit_lime.bin"); print("seats", len(S))

# ---------------------------------------------------------------- the fence: white pickets on the line it had, broken by the dugouts
Q = np.concatenate([p.V.reshape(-1, 3) for p in k.find("fence", "pickets")])[:, [0, 2]]; c0 = np.array([-2.5, 1.7]); an = np.arctan2(*(Q - c0).T[::-1]); r = np.hypot(*(Q - c0).T); bins = np.round((an + np.pi) / (2 * np.pi) * 720).astype(int) % 720
ring = np.array([c0 + r[bins == i].mean() * np.array([math.cos(t), math.sin(t)]) for i, t in enumerate(np.arange(720) / 720 * 2 * np.pi - np.pi) if (bins == i).any()]); fence = Polygon(ring); fl = fence.exterior; k.drop("fence", ""); k.drop("extras", ""); k.drop("towers", ""); k.drop("concourse", "")
def dugout(at, L, D=2.45):
    s = fl.project(Point(at)); a, b = (np.array(fl.interpolate((s + e) % fl.length).coords[0]) for e in (-L / 2, L / 2)); c = (a + b) / 2; d = (b - a) / np.linalg.norm(b - a); n = c - c0; n -= d * (n @ d); n /= np.linalg.norm(n)      # n away from the field
    X = lambda V: np.stack([c[0] + V[..., 0] * d[0] + V[..., 2] * n[0], V[..., 1], c[1] + V[..., 0] * d[1] + V[..., 2] * n[1]], -1); ad = lambda m, V, uv=None: k.add(m, X(np.asarray(V, float)), uv, "dugouts"); h = L / 2; yf, yb = 2.5, 2.2; yy = lambda z: yf + (yb - yf) * z / D
    B = lambda m, x0, x1, y0, y1, z0, z1: ad(m, box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, (z1 - z0) / 2)))
    ad("sm_conc", box((0, -.06, D / 2), (h + .1, 0, 0), (0, .09, 0), (0, 0, D / 2 + .1)))
    for x in (-h, 0, h):
        for z in ((0, D) if x else (D,)): ad("sm_navy", beam((x, 0, z), (x, yy(z), z), .09))
    ad("sm_white", box((0, yy(D / 2) + .07, D / 2 - .1), (h + .32, 0, 0), (0, .02, 0), (0, (yb - yf) / D * (D / 2 + .5), D / 2 + .5))); ad("sm_navy", box((0, yy(D / 2) + .0, D / 2 - .1), (h + .30, 0, 0), (0, .045, 0), (0, (yb - yf) / D * (D / 2 + .48), D / 2 + .48)))
    sheet = lambda m, x0, x1, y0, y1, z: ad(m, quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)), np.array(quad((x0, y0, 0), (x1, y0, 0), (x1, y1, 0), (x0, y1, 0)))[:, :, :2] / 1.2)
    B("sm_navy", -h, h, .02, 1.0, D - .05, D - .02); sheet("sm_board", -h, h, 1.0, yy(D), D - .035); sheet("sm_board", -h, h, 0, yy(D), D + .03); B("sm_navy", -h, h, .98, 1.05, D - .08, D + .04); B("sm_white", -.16, .16, 1.25, 1.62, D - .11, D - .08)
    for x in (-h, h):
        side = [(x, 0, 0), (x, 0, D), (x, 1.0, D), (x, 1.0, 0)]; ad("sm_board", quad(*side), np.array(quad(*side))[:, :, [2, 1]] / 1.2); ad("sm_navy", beam((x, 1.0, 0), (x, 1.0, D), .06)); ad("sm_navy", beam((x, 1.0, D * .55), (x, yy(D * .55), D * .55), .05)); e = x - math.copysign(.02, x)
        up = [(x, 1.0, D * .55), (x, 1.0, D), (x, yy(D), D), (x, yy(D * .55), D * .55)]; ad("sm_board", quad(*up), np.array(quad(*up))[:, :, [2, 1]] / 1.2)
    for x0, x1 in ((-h + .25, -.2), (.2, h - .25)):
        for y, z in ((.46, D - .62), (.46, D - .47), (.78, D - .30)): B("sm_alu", x0, x1, y - .02, y + .02 if y < .7 else y + .12, z - .065 if y < .7 else z - .015, z + .065 if y < .7 else z + .015)
        for x in (x0 + .3, x1 - .3): ad("sm_alu", beam((x, 0, D - .55), (x, .45, D - .55), .05)); ad("sm_alu", beam((x, .45, D - .5), (x, .9, D - .28), .04))
    return s, L, Polygon([tuple(X(np.array(p, float))[[0, 2]]) for p in ((-h - .1, 0, 0), (h + .1, 0, 0), (h + .1, 0, D + .1), (-h - .1, 0, D + .1))])
DG = [dugout((-75.15, -3.75), 4.8), dugout((-60., -45.75), 4.3)]
def pickets():
    cuts = sorted([(s - L / 2 - .05, s + L / 2 + .05) for s, L, _ in DG]); free = []; at = 0.
    e = [(a % fl.length, b % fl.length) for a, b in cuts]; e.sort(); free = [(e[i][1], e[(i + 1) % 2][0] + (fl.length if i == 1 else 0)) for i in range(2)]; w, t = .034, .011; V = []; H = .98
    for a, b in free:
        n = max(1, round((b - a) / 2.4)); s = np.linspace(a, b, n + 1); g = np.array([fl.interpolate(x % fl.length).coords[0] for x in s])
        for p in g: V.append(box((p[0], .49, p[1]), (.05, 0, 0), (0, .53, 0), (0, 0, .05))); V.append(box((p[0], 1.03, p[1]), (.06, 0, 0), (0, .015, 0), (0, 0, .06)))
        for p, q in zip(g[:-1], g[1:]):
            d = (q - p); L = np.linalg.norm(d); d /= L; o = (p + q) / 2 - c0; m = np.array([-d[1], d[0]]); m = m if m @ o > 0 else -m; v = lambda x, y, z: (p[0] + d[0] * x + m[0] * z, y, p[1] + d[1] * x + m[1] * z)
            for y in (.25, .76): V.append(beam(v(0, y, .035), v(L, y, .035), .035, .07))
            j = int((L - .11) / .12); x0 = (L - (j - 1) * .12) / 2
            for i in range(j):
                x = x0 + i * .12; f = [(-w, .08), (w, .08), (w, H - .035), (w * .5, H), (-w * .5, H), (-w, H - .035)]
                for z in (-t, t): r = [v(x + a, y, z) for a, y in f]; V.append(np.array([(r[0], r[c], r[c + 1]) for c in range(1, 5)]))
                for a in (-w, w): V.append(quad(v(x + a, .08, -t), v(x + a, .08, t), v(x + a, H - .035, t), v(x + a, H - .035, -t)))
    return np.concatenate(V)
V = pickets(); k.add("sm_picket", V, node="fence"); print("fence", len(V))

# ---------------------------------------------------------------- the scorers' box north of the stand (solved from photos 01 and 11), the scoreboard on the east side
mx, mz, al = -60.219, -62.44, -.821; A = np.array([math.cos(al), 0, math.sin(al)]); Nn = np.array([-A[2], 0, A[0]]); BX = lambda V: np.array([mx, 0, mz]) + np.asarray(V, float) @ np.stack([A, Y, Nn])      # x along the front, z toward the field
bb = lambda m, x0, x1, y0, y1, z0, z1: k.add(m, BX(box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, (z1 - z0) / 2))), node="scorers")
L, D, y0, y1 = 8.1, 3.0, 1.55, 5.15; wy0, wy1 = 2.68, 4.22
def bw(p, q, a, b, ya, yb): v = quad((p[0], ya, p[1]), (q[0], ya, q[1]), (q[0], yb, q[1]), (p[0], yb, p[1])); s = quad((a, ya), (b, ya), (b, yb), (a, yb)); k.add("sm_board", BX(v), s / 1.2, "scorers")
for (p, q, a, b, ya, yb) in (((5.6, 0), (L, 0), 5.6, L, y0, y1), ((0, 0), (5.6, 0), 0, 5.6, wy1, y1), ((L, 0), (L, -D), 0, D, y0, y1), ((L, -D), (0, -D), 0, L, y0, y1), ((0, -D), (0, -2.1), 0, .9, y0, y1), ((0, -2.1), (0, 0), .9, D, wy1, y1)): bw(p, q, a, b, ya, yb)
bb("sm_navy", .0, 5.6, y0 + .1, wy0, -.05, .0); bb("sm_navy", 0, .05, y0 + .1, wy0, -2.1, 0); bb("sm_conc", 0, L, .3, y0 + .1, -D, .02); bb("sm_navy", -.06, L + .06, y1, y1 + .07, -D - .06, .06)
k.add("sm_glass", BX(quad((0, wy0, -.06), (5.6, wy0, -.06), (5.6, wy1, -.06), (0, wy1, -.06))), node="scorers"); k.add("sm_glass", BX(quad((.06, wy0, 0), (.06, wy0, -2.1), (.06, wy1, -2.1), (.06, wy1, 0))), node="scorers")
for x in (.05, .75, 4.7, 5.55): bb("sm_navy", x - .05, x + .05, wy0, wy1, -.08, .02)
for z in (-2.05, -1.2): bb("sm_navy", -.02, .08, wy0, wy1, z - .05, z + .05)
for y in (wy0, wy1): bb("sm_navy", 0, 5.6, y - .05, y + .05, -.08, .02); bb("sm_navy", -.02, .08, y - .05, y + .05, -2.1, 0)
sx, sz = 73.5, -11.5
sb = lambda m, x0, x1, y0, y1, d0, d1: k.add(m, box((sx + (d0 + d1) / 2, (y0 + y1) / 2, sz + (x0 + x1) / 2), (0, 0, (x1 - x0) / 2), (0, (y1 - y0) / 2, 0), ((d1 - d0) / 2, 0, 0)), node="scoreboard")
sb("sm_dark", -2.5, 2.5, 2.0, 3.9, 0, .22)
for x in (-1.8, 0, 1.8): sb("sm_galv", x - .06, x + .06, -.6, 2.0, .06, .18)
for y in (2.35, 2.95): sb("sm_led", .35, 2.3, y, y + .32, -.012, 0); [sb("sm_nosing", x - .22, x + .22, y - .05, y + .4, -.012, 0) for x in (-2.05, -1.35, -.65)]

# ---------------------------------------------------------------- the four light towers, 30 m, at the feet the aerial and photo 01 give
TW = [(-44.4, -74.8), (72.7, -40.0), (39.2, 75.2), (-77.9, 41.4)]
# ---------------------------------------------------------------- the land: a patch cut out of the backdrop, its own heights at the edge, the real rise and fall inside
Lp = lambda pts: [xz(*p) for p in pts]
ab = lambda a, b: (-151.5 + .651 * a + .759 * b, 1.0 + .759 * a - .651 * b)      # the car park's own frame: a down its length (south-east), b across it (toward the oval)
reach = Polygon([(-172, -55), (-140, -62), (-105, -80), (-70, -108), (-20, -120), (40, -112), (70, -128), (104, -128), (112, -60), (118, 0), (112, 60), (80, 110), (62, 150), (50, 168), (-20, 170), (-62, 158), (-95, 105), (-150, 45), (-180, 5)])
P = Patch(bg, lambda x, z: shapely.contains_xy(reach, x, z), fence); print("land edge off by", P.off, "area", P.area.area)
t = terrain.load("summit"); dem = lambda x, z: np.asarray(t.height(np.asarray(x, float), -np.asarray(z, float)))
ctl = [(xz(u, f), y) for (u, f), y in {(-16.4, -7.5): 2.72, (-17.5, -12): 2.75, (-18, -16.5): 2.83, (-13.5, -21): 2.81, (-16.4, -19.6): 2.82, (-20.1, -22.9): 2.68, (-28, -30): 2.45, (-36, -37.5): 2.0, (-23, -8): 2.65, (-32, -7.5): 2.6, (-45, -8): 2.5, (-9, -21.5): 2.3, (0, -21.5): 1.9, (12, -21.5): 1.4, (6, -30): 1.2,
        (13.6, -17): 1.5, (16.4, -7.5): 2.72, (15.5, -13.2): 2.78, (20, -7.3): 2.8, (24, -12.2): 2.78, (24, -7.4): 2.75, (30, -9.5): 2.6, (39.4, -8.8): 2.2, (32, -5.5): 2.0, (54.4, -4.9): 1.2, (62, -3): .7, (20, -17): 1.5, (30, -18): 1.1}.items()]
ctl += [(ab(a, b), y) for (a, b), y in {(-8, 8): .3, (10, 3): .7, (10, 30): 1.3, (40, 3): 1.0, (40, 34): 1.9, (60, 2): 1.4, (60, 19): 1.9, (100, 2): 2.2, (100, 18): 2.5, (140, 2): 3.1, (140, 16): 3.3, (166, 8): 3.7, (-10, 22): .2}.items()] + [((-157, -20), -.1), ((-60.5, -61.5), 1.55), ((-55, -68.2), 1.5), ((-59, -57), 1.2), ((-50, -71), .7), ((73, -12), -.25), ((78, -10), -.6)]
X = np.array([p for p, _ in ctl]); C = np.array([y for _, y in ctl]) - dem(X[:, 0], X[:, 1]); ex = np.array([P.old.exterior.interpolate(s).coords[0] for s in np.arange(0, P.old.exterior.length, 12)]); ey = np.interp(np.arange(0, P.old.exterior.length, 12), np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[P.edge, P.edge[:1]], axis=0), axis=1))], np.r_[P.edge_y, P.edge_y[:1]]) - dem(ex[:, 0], ex[:, 1])
far = np.array([(100, 40), (100, -40), (40, 110), (0, 120), (0, -105), (50, -95), (90, -90), (60, 95), (-40, -100), (30, -100), (95, 0), (0, 98), (30, 92)]); from scipy.interpolate import RBFInterpolator
rb = RBFInterpolator(np.concatenate([X, ex, far]), np.concatenate([C, ey, np.zeros(len(far))]), kernel="linear", smoothing=0)
sm = lambda q: np.clip(q, 0, 1) ** 2 * (3 - 2 * np.clip(q, 0, 1))
def H(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); y = dem(x, z) + rb(np.c_[x, z]); d = shapely.distance(shapely.points(x, z), fence); w = sm((d - 2.5) / np.where(x < -30, 7.5, 13.0)); y = y * w - .02 * (1 - w)
    return np.where(d < 9.5, np.maximum(y, -.22), y)
near = unary_union([Polygon(Lp([(-34, 3), (34, 3), (44, -16), (18, -24), (-24, -30)])).buffer(3), LineString(ring.tolist() + ring[:1].tolist()).buffer(12)]); P.height(H, 4.0, [(near, 1.6)])
# the land's paint: dry grass and green, as the photos have it, in the backdrop's own scale of light; at the patch's edge the backdrop's own colours
gm = Image.open(BASE + "/summit_backdrop_part1_ground_baked.webp").convert("RGB"); gm = np.asarray(gm.resize((2048, 2048), Image.BOX), float)
def mapcol(x, z): i = np.clip(((x * 3.3326e-4 + .5) * 2048).astype(int), 0, 2047); j = np.clip(((z * 3.3326e-4 + .5) * 2048).astype(int), 0, 2047); return gm[j, i]
g2 = np.random.default_rng(3).random((64, 64))
def ns(x, z, m): a, b = x / m + 640, z / m + 640; i, j = np.floor(a).astype(int), np.floor(b).astype(int); u, v = a - i, b - j; q = lambda p, r: g2[p % 64, r % 64]; return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - v) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * v
TAN, OLV, GRN = np.array([134, 110, 74.]), np.array([98, 98, 56.]), np.array([70, 88, 46.])
GZ = [(xz(-26, -9), 13, .8), (xz(-22, -24), 9, .7), (xz(20, -5), 6, .3), ((-41, 94), 8, .5), ((22, 92), 12, .6), ((-60, 62), 5, .5), ((55, 60), 7, .4), ((76, -18), 16, .45), ((-118, -22), 9, .8), ((-90, 30), 9, .6), ((62, -58), 9, .5), ((5, 128), 10, .3)]
def colour(x, z):
    d = shapely.distance(shapely.points(x, z), P.old.exterior); f = shapely.distance(shapely.points(x, z), fence); a = .22 + .75 * (ns(x, z, 11) - .5) + .45 * (ns(x, z, 3.1) - .5)
    for (cx, cz), r, w in GZ: a = a + w * np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / r ** 2)
    a = a + .35 * np.exp(-((f - 3.0) / 1.2) ** 2); a = np.clip(a, 0, 1)[:, None]; c = np.where(a < .5, TAN + (OLV - TAN) * a * 2, OLV + (GRN - OLV) * (a * 2 - 1)); w = sm(d / 14)[:, None]; m = mapcol(x, z)
    dull = np.abs(m - m.mean(1, keepdims=True)).max(1) < 9; m = np.where(dull[:, None], TAN, m); return m * (1 - w) + c * w
def grass(n=512):
    a = sum((tile_noise(n, m, 30 + i) - .5) * w for i, (m, w) in enumerate([(5, .5), (24, .8), (90, 1.), (256, 1.2)])); a /= a.std(); b = tile_noise(n, 40, 77) - .5; return 218 * (1 + .09 * a[:, :, None] * np.array([1, .95, 1.1]) + .10 * b[:, :, None] * np.array([1, -.2, .6]))
bg.paint("sm_grass", tex=png(grass()), rough=1.); bg.paint("sm_gravel", tex=png(grainy((112, 112, 111), .16, [(100, .6), (256, 1.)], 512, 41)), rough=1.); bg.paint("sm_asphalt", tex=png(grainy((86, 87, 87), .05, [(5, .6), (30, .5), (256, .8)], 512, 43)), rough=1.)
bg.paint("sm_path", tex=png(grainy((138, 118, 94), .09, [(64, .6), (200, 1.), (256, .8)], 512, 21, (1, 1.05, 1.15))), rough=1.); bg.paint("sm_line", (176, 176, 170), .9); bg.paint("sm_kerb", (134, 132, 126), .95); bg.paint("sm_footpath", tex=png(grainy((146, 138, 126), .03, [(6, 1), (200, .6)], 256, 47)), rough=1.); bg.paint("sm_bed", tex=png(grainy((74, 62, 48), .14, [(40, .6), (200, 1.)], 256, 49)), rough=1.); bg.paint("sm_tac", (150, 134, 104), .9)
V, C = P.mesh(colour); C = np.clip(C * 255 / 218, 0, 255); bg.add("sm_grass", V, V[:, :, [0, 2]] / 6.0, "summit_land", C)
def lay(m, g, lift=.03, s=3.0):
    g = g if hasattr(g, "area") else Polygon(g).buffer(0); V = P.lay(g.intersection(P.area.buffer(-.02)), lift); bg.add(m, V, V[:, :, [0, 2]] / s, "summit_land"); return g
strip = lambda pts, w, cap=2: LineString(pts).buffer(w / 2, cap_style=cap, join_style=1)
bodies = unary_union([Polygon(Lp(slab)).buffer(.02), Polygon(Lp([(-13.96, .5), (13.83, .5), (13.83, -5), (-13.96, -5)]))])
apron = Polygon(Lp([(-15.9, .1), (15.9, .1), (15.9, 6), (-15.9, 6)])).difference(fence.buffer(.02)).buffer(0)
NE_, NW_ = [(15.5, -7.84), (20.4, -8.1), (24, -7.8), (39.4, -7.1), (54.0, -3.2)], [(14.28, -13.07), (17.5, -12.2), (21.8, -11.4), (24, -11.2), (39.4, -10.5), (54.8, -6.6)]      # the two edges of each ramp, wide at the terrace
SW_, SE_ = [(-12.95, -20.4), (-14.6, -21.2), (-16.8, -22.4), (-18.9, -24.1), (-26, -30.9)], [(-17.04, -16.4), (-18.2, -18.2), (-19.4, -19.9), (-21.3, -21.7), (-28.4, -28.5)]
npath = unary_union([Polygon(Lp(NE_ + NW_[::-1])), strip(Lp([(54.0, -5.0), (59.5, -3.3)]), 3.5)]).buffer(.03); cr1, cr2 = np.array(ab(18.4, 29.1)), np.array(ab(17.6, 10.4))
spath = unary_union([Polygon(Lp(SW_ + SE_[::-1])), strip([xz(-26.5, -29.1), ab(18.6, 34), ab(18.4, 29.1), ab(17.6, 10.4), ab(17.0, 6.0)], 3.5)]).buffer(.03)
gravel = fence.buffer(2.35).difference(fence).difference(Polygon(Lp([(-15.95, 8), (15.95, 8), (15.95, -9), (-15.95, -9)]))); lay("sm_gravel", gravel.union(unary_union([g for _, _, g in DG]).buffer(1.3).difference(fence)), .03, 1.6)
k.add("sm_agg", *(lambda V: (V, V[:, :, [0, 2]] / 2.2))(P.lay(apron, .045)), node="stand")      # the tan path before the seats takes the roof's shade
# roads and car parks, traced from the aerial
lotE = lambda a: float(np.interp(a, [56, 168], [20.9, 16.8])); main = [ab(-7, 0), ab(167, 0), ab(173, -1), ab(173, 17), ab(167.8, 16.8), ab(56, 20.9), ab(56, 37.8), ab(27, 36.5), ab(10, 38.5), ab(3.8, 38.2), ab(-9.4, 35), ab(-15.8, 29), ab(-10, 15.6), ab(-10, 8)]
isl1 = Polygon([ab(-1, 18.5), ab(12.6, 18.5), ab(12.6, 24.5), ab(-1, 24.5)]).buffer(-.8).buffer(.8); isl2 = Polygon([ab(23, 18.3), ab(50, 18.3), ab(50, 21.3), ab(23, 21.3)]).buffer(-.7).buffer(.7)
arm_in = [(-27.9, 110.3), (-21.4, 105.6), (-4.6, 104.7), (10, 102), (20, 96), (30, 89), (40, 80), (50, 69), (60, 54.7), (66.7, 33.3), (69.3, 20.7)]; arm_out = [(80, 20), (80, 38.7), (75.2, 47), (69.6, 60), (60, 80), (40, 96), (20, 108), (0, 115.6), (-10, 116.8), (-26, 119.6)]
arm = Polygon(arm_in + arm_out + [ab(166, 14)]); entry = Polygon([(79, 20.6), (80, 18.6), (86.7, 12.7), (97.8, 12), (97.8, 16.7), (90, 16.7), (84, 19.3), (81, 22)])
rW = [(100, -136), (86.7, -126), (76, -108), (73.3, -96.7), (72.8, -85), (74.7, -75.3), (82.0, -60), (92, -40), (96.7, -20), (97.7, 0), (97.3, 20), (94, 40), (90.4, 48), (81.6, 64), (66.4, 88), (40, 109.6), (24, 124.8), (16, 142.4), (10.3, 147.6), (-22.3, 147.6), (-36, 142), (-39, 136), (-43.8, 128.5)]
rE = [(-50.3, 128), (-48, 137), (-39, 147.6), (-22.3, 154), (15, 155), (28, 158), (40, 170), (50, 175), (38.4, 160), (32, 149), (28.8, 139), (30.4, 130.4), (40, 116.8), (60, 100), (80, 78.4), (89, 62.4), (99.3, 40), (102.3, 20), (102.7, 0), (101.3, -20), (95.3, -40), (88, -60), (81.3, -72), (79.3, -86), (82.7, -106), (100, -135)]
road = Polygon(rW + rE).buffer(1.5).buffer(-1.5); side = strip([(-160, -2), (-125, 45.9), (-88, 87), (-52, 129)], 4.6)
asph = unary_union([Polygon(main).buffer(0), arm.buffer(0), entry]).buffer(.6).buffer(-.6).difference(unary_union([isl1, isl2])); lay("sm_asphalt", asph.union(road).union(side), .035, 5.0)
fp = strip([(77.3, -53), (86.7, -34.7), (92, -20), (92.7, 0), (93, 11)], 2.2).union(strip([(20, 141), (27, 124), (42, 107.5), (66, 86), (80, 64), (89, 45), (92, 32), (93.4, 17.5)], 1.8)).difference(road.buffer(.2)).difference(asph); lay("sm_asphalt", fp, .03, 5.0)
lay("sm_footpath", strip([(85.5, -49.5), (89.6, -39.3), (94.4, -20), (95.7, 0), (95.9, 9.5)], 2.8).difference(road.buffer(.05)), .03)
lay("sm_asphalt", strip([xz(59, -3.4), (-46, -96), (-13.3, -147)], 3.4).difference(npath), .032, 5.0); lay("sm_asphalt", strip([(-20, -125), (18, -101), (45, -84), (66, -66), (77.3, -53)], 2.4).difference(fence.buffer(3)), .03, 5.0)
plaza = unary_union([Polygon([ab(13.8, 24.8), ab(23, 24.8), ab(23, 33.5), ab(13.8, 33.5)]), Polygon([ab(13.2, 6), ab(22, 6), ab(22, 15), ab(13.2, 15)])]); lay("sm_path", unary_union([spath, npath, plaza]).difference(Polygon(Lp(slab)).buffer(.02)), .05, 2.2)
for b0, b1 in ((26, 32), (7, 13.5)):      # the raised crossings' white bars
    for a0, a1 in ((13.9, 15.7), (21.1, 22.9)):
        for b in np.arange(b0, b1, 1.0): lay("sm_line", [ab(a0, b), ab(a1, b), ab(a1, b + .5), ab(a0, b + .5)], .062)
def bays(inner, outer, pitch=2.6, w=.1):      # white lines between two lines, across
    a, b = LineString(inner), LineString(outer); n = int(a.length / pitch)
    for s in np.linspace(0, 1, n + 1): lay("sm_line", strip([a.interpolate(s, normalized=True).coords[0], b.interpolate(s, normalized=True).coords[0]], w), .05)
bays([ab(24, .1), ab(165, .1)], [ab(24, 5.4), ab(165, 5.4)]); bays([ab(-3, .1), ab(12, .1)], [ab(-3, 5.4), ab(12, 5.4)]); bays([ab(24, 18.2), ab(49, 18.2)], [ab(24, 12.9), ab(49, 12.9)]); bays([ab(0, 18.4), ab(12, 18.4)], [ab(0, 13.1), ab(12, 13.1)])
bays([ab(24, 21.4), ab(49, 21.4)], [ab(24, 26.7), ab(49, 26.7)]); bays([ab(29, 36.6), ab(55, 37.7)], [ab(29, 31.4), ab(55, 32.4)]); bays([ab(60, lotE(60)), ab(160, lotE(160))], [ab(60, lotE(60) - 5.4), ab(160, lotE(160) - 5.4)])
ai = LineString(arm_in[2:]); bays(list(ai.coords), list(ai.parallel_offset(5.2, "right" if ai.parallel_offset(1, "right").distance(Point(0, 0)) > ai.distance(Point(0, 0)) else "left").coords))
for g in (asph, ):      # kerbs where the asphalt meets grass
    for q in [g] if g.geom_type == "Polygon" else g.geoms:
        for r in [q.exterior, *q.interiors]:
            l = LineString(r.coords).difference(unary_union([road.buffer(.6), plaza.buffer(.3), side.buffer(.8), spath.buffer(.2), Polygon([ab(-20, 4), ab(5, 4), ab(5, 40), ab(-20, 40)]) .difference(isl1.buffer(1))]))
            for s in ([l] if l.geom_type == "LineString" else getattr(l, "geoms", [])):
                if s.length > 1: bg.add("sm_kerb", P.kerb(s), node="summit_land")
l = LineString(rW[2:15]).difference(entry.buffer(.8)); [bg.add("sm_kerb", P.kerb(s), node="summit_land") for s in getattr(l, "geoms", [l])]; l = LineString(rE[8:]); bg.add("sm_kerb", P.kerb(l), node="summit_land")
ctr = LineString([(np.array(LineString(rW[1:15]).interpolate(s, normalized=True).coords[0]) + np.array(LineString(rE[8:][::-1]).interpolate(s, normalized=True).coords[0])) / 2 for s in np.linspace(0, 1, 60)]); s = 0
while s < ctr.length - 3: lay("sm_line", substring(ctr, s, s + 3).buffer(.05, cap_style=2), .05); s += 12
for isl in (isl1, isl2): lay("sm_bed", isl, .04)
bed = Polygon([xz(-13.2, -20.5), xz(-14.9, -20.4), xz(-18.6, -24.2), (-109.5, -8.7), (-110.5, -10.7), (-103.5, -23), xz(-8, -27.5), xz(12, -26), xz(12, -23.4), xz(-8, -23.4)]); lay("sm_bed", bed.difference(spath.buffer(.2)), .04)
lay("sm_path", strip([ab(14, 34.5), (-104, -22), (-95.5, -34), (-88, -46)], 2.0).difference(plaza), .045, 2.2)
hedge = strip(Lp([(17, -14.2), (30, -13.6), (46, -11.2)]), 3.0); lay("sm_bed", hedge, .04)
# the hard ground west of the stand and round the shed: pale earth
yard = Polygon([(-172, -40), (-150, -46), (-118, -46), (-100, -56), (-92, -50), (-98, -42), (-118, -39.5), (-131, -31), (-138, -30), ab(-10, 15), ab(-10, 2), (-162, -6), (-171, -20)]); lay("sm_path", yard.difference(asph), .028, 5.0)
# old slabs, roads and cars of the backdrop on this land go
hid = P.old.buffer(1.0)
for n in ("bg_carparks", "bg_roads", "bg_road_kerbs", "bg_road_lines", "bg_cars"): print(n, bg.drop(n, "", lambda c: shapely.contains_xy(hid, c[:, 0], c[:, 2])))

# ---------------------------------------------------------------- what stands on the land
gy = lambda x, z: float(P.at(x, z))
for (x, z) in TW:
    y = gy(x, z); n = np.array([-2.5 - x, 1.7 - z]); n /= np.linalg.norm(n); s = np.array([-n[1], n[0]]); f = lambda a, h, o: np.array([x + s[0] * a + n[0] * o, h, z + s[1] * a + n[1] * o])
    k.add("sm_conc", box((x, y + .15, z), (.75, 0, 0), (0, .45, 0), (0, 0, .75)), node="towers"); k.add("sm_galv", tube((x, y + .5, z), (x, 30.2, z), .30, .14, 12), node="towers"); k.add("sm_galv", tube((x, y + .58, z), (x, y + .64, z), .45, .45, 12), node="towers")
    for h in (30.0, 28.7):
        k.add("sm_dark", beam(f(-2.5, h, .15), f(2.5, h, .15), .12), node="towers")
        for a, up in [(a, 1) for a in (-2.2, -1.32, -.44, .44, 1.32, 2.2)] + ([(a, -1) for a in (-.95, .95)]):
            c = f(a, h + up * .34, .34); fw = np.array([n[0], 0, n[1]]) * .88 + np.array([0, -.47, 0]); si = np.array([s[0], 0, s[1]]); u = np.cross(si, fw); k.add("sm_dark", box(c, si * .37, u * .2, fw * .06), node="towers"); k.add("lamps", quad(*[c + fw * .065 + si * i * .34 + u * j * .17 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), np.array([[(.2, .2), (.4, .2), (.4, .4)], [(.2, .2), (.4, .4), (.2, .4)]]), "towers"); k.add("sm_dark", beam(f(a, h, .15), c, .06), node="towers")
def shed():      # the dark machinery shed west of the car park (photo 14): five bays, one open, solar panels on its slope toward the yard
    c = np.array([-157.6, -19.4]); d = np.array([.611, .792]); e = np.array([.792, -.611]); L, D, h, rr = 10.0, 5.4, 3.5, 5.2; y = gy(*c) - .1; X = lambda a, b, q: np.array([c[0] + d[0] * a + e[0] * b, y + q, c[1] + d[1] * a + e[1] * b]); ad = lambda m, V: k.add(m, V, node="shed")
    op = (-8.0, -5.4); ad("sm_shed", quad(X(-L, D, 0), X(op[0], D, 0), X(op[0], D, h), X(-L, D, h))); ad("sm_shed", quad(X(op[1], D, 0), X(L, D, 0), X(L, D, h), X(op[1], D, h))); ad("sm_shed", quad(X(op[0], D, 3.0), X(op[1], D, 3.0), X(op[1], D, h), X(op[0], D, h)))
    ad("sm_dark", quad(X(op[0] - 1, D - 3, 0), X(op[1] + 1, D - 3, 0), X(op[1] + 1, D - 3, h), X(op[0] - 1, D - 3, h))); ad("sm_dark", quad(X(op[0], D, 0), X(op[0], D - 3, 0), X(op[0], D - 3, h), X(op[0], D, h))); ad("sm_dark", quad(X(op[1], D, 0), X(op[1], D - 3, 0), X(op[1], D - 3, h), X(op[1], D, h))); ad("sm_conc", quad(X(-L, D + .3, .12), X(L, D + .3, .12), X(L, D - 3, .12), X(-L, D - 3, .12)))
    ad("sm_shed", quad(X(-L, -D, 0), X(L, -D, 0), X(L, -D, h), X(-L, -D, h)))
    for a in (-L, L): ad("sm_shed", quad(X(a, -D, 0), X(a, D, 0), X(a, D, h), X(a, -D, h))); ad("sm_shed", np.array([[X(a, -D, h), X(a, D, h), X(a, 0, rr)]]))
    for a0, a1 in ((-4.4, -1.6), (-.9, 1.9), (2.6, 5.4)):      # roller doors, set in
        ad("sm_navy", box((X(a0, D + .03, 1.55) + X(a1, D + .03, 1.55)) / 2, np.r_[d * (a1 - a0) / 2, 0][[0, 2, 1]], (0, 1.45, 0), np.r_[e * .03, 0][[0, 2, 1]])); [ad("sm_shed", beam(X(a0, D + .065, q), X(a1, D + .065, q), .02, .03)) for q in np.arange(.3, 2.9, .3)]
    for s in (-1, 1): ad("sm_shed", quad(X(-L - .2, s * (D + .3), h - .08), X(L + .2, s * (D + .3), h - .08), X(L + .2, 0, rr + .03), X(-L - .2, 0, rr + .03)))
    for i in range(16):
        for a0, a1 in ((.06, .47), (.5, .91)): p = lambda a, t: X(a, (D + .3) * (1 - t), h - .08 + (rr + .11 - h) * t + .10); x0 = -9.6 + i * 1.2; ad("sm_solar", quad(p(x0, a0), p(x0 + 1.14, a0), p(x0 + 1.14, a1), p(x0, a1)))
shed()
# balustrades down both ramps: close bars on the outer side, open posts and a handrail on the side of the oval
def path_rail(line, d0, d1, bars, post):
    s = np.arange(d0, d1 + .01, 1.5); pts = [line.interpolate(x).coords[0] for x in s]; y = P.at([p[0] for p in pts], [p[1] for p in pts]) + .05; Pw = np.array([[p[0], h, p[1]] for p, h in zip(pts, y)]); rail((Pw - O) @ M.T, 1.0, post, bars, hand=True)
for pts, bars in ((NE_, .45), (NW_, .12), (SE_, .45), (SW_, .12)): l = LineString(Lp(pts)); path_rail(l, 0, (33 if pts in (NE_, NW_) else l.length), bars, 2.4)
rail([(15.9, FLOOR, -7.0), (15.5, FLOOR, -7.84), (15.6, FLOOR, -8.3)], .95, .9, .12); rail([(-15.9, FLOOR, -7.0), (-16.2, FLOOR, -8.5), (-17.0, FLOOR, -16.2)], .95, .9, .12)
for a, b in (((20.4, -11.4), (20.9, -7.9)), ((-14.0, -21.0), (-18.0, -17.6))): bg.add("sm_tac", P.lay(LineString([xz(*a), xz(*b)]).buffer(.3, cap_style=2).intersection(unary_union([npath, spath]).buffer(-.12)), .062), node="summit_land")

# ---------------------------------------------------------------- trees: the young ones along the road and in the car park, from the aerial; none on the new asphalt or in the shed
t0 = np.fromfile(PART2 + "/backdrop_trees.bin", "<f4").reshape(-1, 6); tc = np.fromfile(PART2 + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3); assert len(t0) == len(tc)
blk = unary_union([asph, road, side, plaza, spath, npath, Polygon(Lp(slab)), Polygon([(-170, -23), (-158, -32), (-145, -15), (-157, -8)]), P.area.intersection(fence.buffer(20))]).buffer(1.0); keep = ~shapely.contains_xy(blk, t0[:, 0], t0[:, 2])
E = [(99.5, 44.5), (96, 50.6), (88.5, 61.8), (81.6, 80), (75, 88.2), (68.5, 97.3), (61.3, 104.5), (52.5, 111.3), (44.4, 118.2), (35.7, 126), (30.7, 135.2), (31.7, 145.2), (108, 45), (91.8, 70), (88.5, 43.8), (86.6, 50.2), (81.4, 61.9), (76.5, 70), (70.8, 79.2), (65, 86.7), (58.6, 93), (50.8, 100.5), (43.7, 106.9), (35.2, 113.8), (80, 44.6), (76.7, 48.6), (76, 55.4), (92, -54), (95.4, -43.6), (99.8, -33.4), (102.6, -23), (103.8, -12), (105, -1), (104.8, 9.7), (103.5, 20.7), (102.3, 30.6), (91.6, 32.9), (84.3, -28), (82.9, -21.7), (88, 8.2), (18.7, 115.8), (7.5, 126.8), (-8.2, 135.8), (-22, 138.7), (5, 139.3), (57.5, -70), (61.5, -65), (67.5, -59.5), (84, -101), (92, -96.5), (85, -94.5), (87.5, -85), (92, -79), (83.5, -78), (86, -71), (91, -69.5)]
E += [(-123, -26), (-119.7, -21), (-115.5, -16.5), (-105.5, -3.5), (-99.5, .6), (-96.8, 5.8), (-85.5, 27), (-90.3, 31.7), (-87.7, 38.5), (-167.5, -36), (-165, -37.5), (-158, -37)] + [ab(a, 19.8) for a in (25, 28.5, 32, 35.5, 39, 43, 47)] + [ab(a, 21.5) for a in (1, 4.5, 8)]
new = []; r2 = np.random.default_rng(12)
for x, z in E:
    big = (x, z) in ((18.7, 115.8), (7.5, 126.8), (-8.2, 135.8), (-22, 138.7), (5, 139.3)); h = r2.uniform(4.2, 5.4) if big else r2.uniform(2.6, 3.8); inside = P.area.contains(Point(x, z)); new.append((x, gy(x, z) if inside else H([x], [z])[0], z, h, h * r2.uniform(.30, .37), r2.random()))
hb = LineString(Lp([(17.5, -14.2), (30, -13.6), (45.5, -11.2)]))
for s in np.arange(0, hb.length, 1.5): x, z = hb.interpolate(s).coords[0]; h = r2.uniform(1.6, 3.4); new.append((x + r2.normal(0, .5), gy(x, z) - .5, z + r2.normal(0, .5), h, h * r2.uniform(.28, .36), r2.random()))
new = [t for t in new if not (-85 < t[0] < -70 and -52.5 < t[2] < -40)]      # photo 14: nothing grows above the ramp's rail beside the building; photo 06: the shrubs start 53 m north
new = np.array(new, "<f4"); ref = tc[keep]; lum = ref.mean(1); mid = ref[np.argsort(lum)[len(lum) // 2:]]; nc = mid[r2.integers(0, len(mid), len(new))]; np.concatenate([t0[keep], new]).astype("<f4").tofile(OUT + "/backdrop_trees.bin"); np.concatenate([tc[keep], nc]).astype("<f4").tofile(OUT + "/backdrop_trees_col.bin"); print("trees", len(t0), "->", keep.sum(), "+", len(new))
k.save(OUT + "/summit.glb"); bg.save(OUT + "/summit_backdrop_part1.glb"); np.save(OUT + "/camshift.npy", -F * 1.2)
