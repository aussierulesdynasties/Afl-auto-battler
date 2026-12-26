"""Football Park, Adelaide, as it stood in 1997: python polish.py BASE OUT. Writes OUT/football_park.glb, OUT/seats_*.bin, OUT/seat_tmpl*.bin and OUT/football_park_backdrop_part1.glb with
OUT/backdrop_trees*.bin (BASE: the ground's own backdrop_part1.glb and backdrop_part2.glb and the backdrop_trees*.bin leafy_trees.py made). Model metres: x east, y up, z south, origin = the middle of the fence.

Every number is measured. The fence is a superellipse fitted to the sharp aerial of 2017 (half axes 72.52 and 90.47 m, power 2.278, 0.4 m rms); every edge of the bowl lies at a constant distance
d behind it all the way round, which is what the photos show. Heights come from three photos whose cameras were solved on the fence, square, goal posts and light towers: the 1997 aerial
(Getty, the director's), the seat photo from the north-west upper deck of about 2008 (Wikimedia Commons) and the March 2004 photo from the members' stand (austadiums.com). s = metres along the
fence from due east, going south, west and north; d = metres behind it. The tunnel mouths, stairs and slots of the back terrace: the opening photo of 1974 (SANFL history pages).
After it, in tools/grounds: face_right.py on both glbs."""
import sys, os, json, math, io, struct
import numpy as np, shapely
from PIL import Image
from shapely.geometry import Polygon, LineString, Point, box as sbox2
from shapely.ops import unary_union
sys.path.insert(0, os.environ.get("KIT", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")))
from glbkit import Kit, beam, box, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); TAU = 2 * math.pi

# ------------------------------------------------------------------------------------------ the fence, and P(s, d, y)
A, B, NN = 72.52, 90.47, 2.278
_t = np.linspace(0, TAU, 36001); _c, _s = np.cos(_t), np.sin(_t); _r = ((np.abs(_c) / A) ** NN + (np.abs(_s) / B) ** NN) ** (-1 / NN); _x, _z = _r * _c, _r * _s
_L = np.r_[0, np.cumsum(np.hypot(np.diff(_x), np.diff(_z)))]; PER = _L[-1]
def P(s, d=0.0, y=0.0):
    s = np.asarray(s, float) % PER; x, z = np.interp(s, _L, _x), np.interp(s, _L, _z); g = lambda u: np.sign(u) * np.abs(u) ** (NN - 1); nx, nz = g(x / A) / A, g(z / B) / B; l = np.hypot(nx, nz)
    return np.stack(np.broadcast_arrays(x + nx / l * d, np.asarray(y, float), z + nz / l * d), -1)
def out_at(s): v = P(s, 1) - P(s); return v / np.linalg.norm(v)
def tan_at(s): v = P(s + .05) - P(s - .05); return v / np.linalg.norm(v)
UP = np.array([0, 1.0, 0]); wrap = lambda a: a % PER

empty = OUT + "/_empty.glb"; j = json.dumps(dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], buffers=[dict(byteLength=4)])).encode(); j += b" " * (-len(j) % 4)
open(empty, "wb").write(struct.pack("<III", 0x46546C67, 2, 32 + len(j)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", 4, 0x004E4942) + b"\0" * 4); k = Kit(empty); os.remove(empty); SEATS = {}

# ------------------------------------------------------------------------------------------ paints
def png(e): f = io.BytesIO(); Image.fromarray(np.clip(e, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
def noise(w, h, cells, seed):
    r = np.random.default_rng(seed); o = np.zeros((h, w))
    for c in cells:
        g = np.pad(r.random((c, c)), ((0, 1), (0, 1)), "wrap"); x, y = np.arange(w) * c / w, np.arange(h) * c / h; i, j = x.astype(int), y.astype(int); u, v = x - i, (y - j)[:, None]; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        o += (g[j][:, i] * (1 - u) + g[j][:, i + 1] * u) * (1 - v) + (g[j + 1][:, i] * (1 - u) + g[j + 1][:, i + 1] * u) * v
    return o / len(cells)
def flat(c, amp=40, fine=26, big=(3, 7, 17), small=(60, 128), seed=1, n=256): return png(np.array(c, float) + (noise(n, n, big, seed)[..., None] - .5) * amp + (noise(n, n, small, seed + 1)[..., None] - .5) * fine)
def ribs(dark=.8, n=16): x = (np.arange(256) * n / 256) % 1; s = np.where(x < .22, dark, 1.0) * (1 - .05 * np.cos(x * TAU)); return png(250 * s[None, :, None] * (1 + (noise(256, 256, (5, 60), 5)[..., None] - .5) * .12) * np.ones(3))
def brick(c):
    e = np.ones((256, 256, 3)) * np.array(c, float); r = np.random.default_rng(7)
    for i in range(32):
        for q in range(17): x = q * 16 - (8 if i % 2 else 0); e[i * 8 + 1:i * 8 + 8, max(0, x + 1):x + 16] *= 1 + (r.random() - .5) * .22
    return png(e * (1 + (noise(256, 256, (3, 8), 9)[..., None] - .5) * .16))
W3 = (255,) * 3
CARS = [(222, 222, 220), (222, 222, 220), (214, 216, 214), (38, 48, 84), (44, 56, 104), (70, 84, 118), (168, 34, 34), (150, 150, 152), (112, 116, 120), (38, 40, 44), (196, 176, 130), (112, 30, 40), (24, 28, 34), (16, 17, 19)]      # the last two: windows, tyres
pal = np.zeros((16, 16 * len(CARS), 3))
for i, c in enumerate(CARS): pal[:, i * 16:i * 16 + 16] = c
for n, c, r, x in (("fp_conc", W3, .95, dict(tex=flat((114, 111, 108), 30, 22))), ("fp_step", W3, .96, dict(tex=flat((112, 108, 106), 34, 22, seed=11))), ("fp_riser", W3, .97, dict(tex=flat((78, 75, 73), 24, 18, seed=71))), ("fp_block", (152, 145, 126), .95, dict(tex=ribs(.84, 12))), ("fp_wall", W3, .95, dict(tex=flat((108, 105, 100), 26, 18, seed=21))), ("fp_asphalt", W3, .97, dict(tex=flat((92, 92, 94), 30, 24, seed=31))),
                   ("fp_road", W3, .97, dict(tex=flat((104, 104, 106), 26, 22, seed=41))), ("fp_brick", W3, .96, dict(tex=brick((112, 92, 90)))), ("fp_paver", W3, .96, dict(tex=brick((128, 106, 106)))), ("fp_grass", W3, 1.0, dict(tex=flat((68, 80, 42), 40, 26, (2, 5, 11), (40, 128), 51, 512))), ("fp_turf", W3, 1.0, dict(tex=flat((38, 94, 18), 10, 14, seed=61))),
                   ("fp_tan", (158, 152, 114), .8, dict(tex=ribs(.86))), ("fp_grey", (130, 134, 152), .7, dict(tex=ribs(.86))), ("fp_blue", (110, 134, 164), .7, dict(tex=ribs(.86))), ("fp_seam", (176, 178, 186), .7, {}), ("fp_tseam", (128, 120, 90), .8, {}), ("fp_under", (74, 72, 70), .95, dict(tex=ribs(.7))),
                   ("fp_steel", (92, 94, 98), .8, {}), ("fp_white", (166, 167, 164), .75, {}), ("fp_cream", (156, 152, 138), .85, {}), ("fp_fence", (158, 159, 155), .8, {}), ("fp_pipe", (138, 140, 142), .6, {}), ("fp_dark", (30, 31, 34), .95, {}), ("fp_glass", (34, 42, 50), .25, {}), ("fp_pane", (120, 140, 150), .2, dict(alpha=.35)), ("fp_red", (168, 34, 40), .8, {}),
                   ("fp_mast", (188, 189, 187), .6, {}), ("fp_lamp", (150, 156, 164), .35, {}), ("screen", (18, 20, 22), .5, {}), ("fp_cars", W3, .35, dict(tex=png(pal)))): k.paint(n, c, r, **x)
TILE = dict(fp_conc=4.0, fp_step=3.0, fp_riser=3.0, fp_block=2.8, fp_wall=3.5, fp_asphalt=9.0, fp_road=8.0, fp_brick=2.6, fp_paver=2.6, fp_grass=26.0, fp_turf=5.0, fp_tan=6.5, fp_grey=6.5, fp_blue=5.4, fp_under=4.0)

# ------------------------------------------------------------------------------------------ shapes along the ring
def cuts(a, b, extra=(), step=3.3):
    c = sorted({a, b} | {round(x, 4) for x in extra if a < x < b}); r = [c[0]]
    for x in c[1:]: n = max(1, math.ceil((x - r[-1]) / step)); r += list(np.linspace(r[-1], x, n + 1)[1:])
    return np.array(r)
val = lambda v, s: np.array([v(x) for x in s], float) if callable(v) else np.full(len(s), float(v))
def quads(mat, a, b, c, d, ref, uv, node): 
    """rows of quads a b c d (n, 3); ref (n, 3) the side they face; uv four (n, 2)"""
    n = np.cross(b - a, c - a); z = np.linalg.norm(n, axis=1) < 1e-9; n[z] = np.cross(c - a, d - a)[z]; f = (n * ref).sum(1) < 0; V = np.stack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)], 1); T = np.stack([np.stack([uv[0], uv[1], uv[2]], 1), np.stack([uv[0], uv[2], uv[3]], 1)], 1)
    V[f] = V[f][:, :, ::-1]; T[f] = T[f][:, :, ::-1]; k.add(mat, V.reshape(-1, 3, 3), T.reshape(-1, 3, 2), node=node)
def strip(mat, s, d0, y0, d1, y1, ref, node="bowl"):
    """a band along the ring between (d0, y0) and (d1, y1); ref: u up, n down, i to the field, o away from it"""
    s = np.asarray(s, float); D0, Y0, D1, Y1 = (val(v, s) for v in (d0, y0, d1, y1)); a, b = P(s, D0, Y0), P(s, D1, Y1); T = TILE.get(mat, 3.0); u = s / T; L = np.hypot(D1 - D0, Y1 - Y0); v0 = (D0 if abs(D1 - D0).max() > abs(Y1 - Y0).max() else Y0) / T; v1 = v0 + L / T
    R = np.tile(UP, (len(s) - 1, 1)) if ref == "u" else np.tile(-UP, (len(s) - 1, 1)) if ref == "n" else (P(s, 1) - P(s))[:-1] * (1 if ref == "o" else -1); U0, U1 = np.c_[u, v0], np.c_[u, v1]
    quads(mat, a[:-1], a[1:], b[1:], b[:-1], R, (U0[:-1], U0[1:], U1[1:], U1[:-1]), node)
def cross(mat, s, O, sg, node="bowl"):
    """an upright face across the ring at s; O its outline [(d, y)]; it faces along (+1) or against (-1) the ring"""
    g = Polygon(O).buffer(0); T = TILE.get(mat, 3.0)
    if g.is_empty: return
    t = tan_at(s) * sg
    for h in getattr(g, "geoms", [g]):
        for q in shapely.get_parts(shapely.constrained_delaunay_triangles(h)):
            c = np.array(q.exterior.coords)[:3]; V = P(np.full(3, s), c[:, 0], c[:, 1]); f = np.cross(V[1] - V[0], V[2] - V[0]) @ t < 0; o = [2, 1, 0] if f else [0, 1, 2]; k.add(mat, V[o][None], (c / T)[o][None], node=node)
def rwall(mat, s0, s1, O, cap=None, node="bowl", n=1):
    """a wall across the ring from s0 to s1 with outline O, its first n + 1 .. points the top edge: top = O[:n + 1]"""
    cross(mat, s0, O, -1, node); cross(mat, s1, O, 1, node)
    for i in range(len(O)): (d0, y0), (d1, y1) = O[i], O[(i + 1) % len(O)]; up = i < n; m = np.array([y0 - y1, 0]); strip(cap if up and cap else mat, [s0, s1], d0, y0, d1, y1, "u" if up else ("i" if d0 < np.mean([q[0] for q in O]) else "o"), node)
def block(mat, s0, s1, d0, d1, y0, y1, node="bowl", step=3.3, bottom=False, top=None):
    s = cuts(s0, s1, step=step); strip(mat, s, d0, y0, d0, y1, "i", node); strip(mat, s, d1, y0, d1, y1, "o", node); strip(top or mat, s, d0, y1, d1, y1, "u", node)
    if bottom: strip(mat, s, d0, y0, d1, y0, "n", node)
    g = lambda v, x: v(x) if callable(v) else v
    for x, sg in ((s0, -1), (s1, 1)): cross(mat, x, [(g(d0, x), g(y0, x)), (g(d1, x), g(y0, x)), (g(d1, x), g(y1, x)), (g(d0, x), g(y1, x))], sg, node)
def slab(mat, s, w, O, node="bowl"):
    """a piece w thick standing across the ring at s, its outline O [(d, y)]"""
    g = shapely.geometry.polygon.orient(Polygon(O)); O = list(g.exterior.coords)[:-1]; o = out_at(s); T = TILE.get(mat, 3.0); a, b = s - w / 2, s + w / 2; cross(mat, a, O, -1, node); cross(mat, b, O, 1, node)
    for (d0, y0), (d1, y1) in zip(O, O[1:] + O[:1]): L = math.hypot(d1 - d0, y1 - y0); quads(mat, P([a], d0, y0), P([b], d0, y0), P([b], d1, y1), P([a], d1, y1), (o * (y1 - y0) - UP * (d1 - d0))[None], [np.array([q]) / T for q in ((0, 0.), (w, 0.), (w, L), (0, L))], node)
def bar(mat, a, b, w, h=None, node="steel"): k.add(mat, beam(np.asarray(a, float), np.asarray(b, float), w, h), node=node)
def pole(mat, a, b, r, r2=None, n=8, node="steel"): k.add(mat, tube(np.asarray(a, float), np.asarray(b, float), r, r2, n), node=node)
def rail(P_, h=1.0, mat="fp_pipe", post=1.5, w=.05, bars=(1.0, .5)):
    P_ = [np.asarray(p, float) for p in P_]
    for a, b in zip(P_, P_[1:]):
        L = np.linalg.norm(b - a); n = max(1, math.ceil(L / post))
        for t in bars: bar(mat, a + UP * h * t, b + UP * h * t, w)
        for i in range(n + 1): q = a + (b - a) * i / n; bar(mat, q, q + UP * h, w)
def between(a, b, holes):
    r = [(a, b)]
    for c, d in holes: r = [g for u, v in r for g in ((u, min(v, c)), (max(u, d), v)) if g[1] - g[0] > .04]
    return r
def plant(col, a, b, d, y, gap=.5, ends=.06):
    """benches in half-metre lengths along the ring from a to b, the back of their row's step at d"""
    d = d - .25; s = np.linspace(a, b, max(3, int((b - a) / .5) + 2)); q = P(s, d); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; n = int((L[-1] - 2 * ends + .01) / gap)
    if n < 2: return
    e = np.interp((np.arange(n) + .5) * gap + (L[-1] - n * gap) / 2, L, s); p = P(e, d, y); z = P(e) - P(e, 1); z /= np.linalg.norm(z, axis=1)[:, None]; x = np.cross(np.tile(UP, (n, 1)), z)
    SEATS.setdefault(col, []).append(np.stack([x, np.tile(UP, (n, 1)), z, p], 2).reshape(n, 12))

# ------------------------------------------------------------------------------------------ the lower terrace: 24 rows round the whole ground
AIS = [.5, 14.5, 28.4, 40, 51, 72.7, 83.5, 94, 105, 116, 127, 138, 148.5, 159, 169.5, 180, 191, 201.5, 212, 223, 235, 247.5, 262.5, 277, 290, 302, 313, 324, 334, 345, 356, 366.5, 377, 388, 399.5, 410.5, 421, 432, 443, 454, 465, 476, 487, 499, 512.5]
HW = lambda a: 1.0 if a in (247.5, 277) else .6
RAMP = (60.2, 64.3); D0, TR, RI, NR = .7, .76, .19, 24; WY = .15 + RI * NR; WD = D0 + TR * NR; WALL = 20.6
S0 = RAMP[1]; S1 = RAMP[0] + PER                                         # the rows run from the ramp's one side round to its other
AH = [(a - HW(a), a + HW(a)) for a in AIS]; AH = sorted([(a + (PER if a < S0 else 0), b + (PER if a < S0 else 0)) for a, b in AH]); ED = [x for h in AH for x in h]
SC = cuts(S0, S1, ED)
strip("fp_fence", cuts(0, PER, (), 2.6), 0, -.6, 0, 1.0, "i"); strip("fp_fence", cuts(0, PER, (), 2.6), .07, -.6, .07, 1.0, "o"); strip("fp_fence", cuts(0, PER, (), 2.6), 0, 1.0, .07, 1.0, "u")
strip("fp_turf", cuts(0, PER, (), 2.6), -6.0, 0, 0, 0, "u")      # the grass runs to the foot of the fence (every photo); the game's own turf ends short of it at the four corners
strip("fp_conc", SC, .07, 0, D0, 0, "u")
for i in range(NR):
    d, y = D0 + TR * i, .15 + RI * i; strip("fp_riser", SC, d, y - (RI if i else .15), d, y, "i"); strip("fp_step", SC, d, y, d + TR, y, "u")
    for a, b in between(S0 + .25, S1 - .25, AH): plant("seat_fp_timber" if i < 6 else "seat_fp_silver", a, b, d + TR, y)
strip("fp_riser", SC, WD, WY - RI, WD, WY, "i"); strip("fp_conc", SC, WD, WY, WALL, WY, "u")
# the vehicle ramp through it, down to the grass at the south-east corner
RY = lambda d: 3.0 * min(1.0, max(0.0, (d - .07) / 21.9)); rk = lambda d: max(.15, .15 + RI * (d - D0) / TR)
for d0, d1 in ((.07, 11), (11, 22), (22, 30.5)): strip("fp_asphalt", list(RAMP), d0, RY(d0), d1, RY(d1), "u")
for s0, s1 in ((RAMP[0] - .02, RAMP[0] + .25), (RAMP[1] - .25, RAMP[1] + .02)): rwall("fp_wall", s0, s1, [(.07, 1.05), (WD, rk(WD) + 1.05), (WALL + .2, WY + 1.1), (WALL + .2, 0), (.07, 0)], "fp_conc", n=2)

# ------------------------------------------------------------------------------------------ the back terrace behind the walkway: wall, stairs, hooded openings, slots, nine rows
BD, BT, BR, BN, BY = 20.85, .95, .27, 9, 5.7; BB = BD + BT * BN; WT = 6.25; RH = .36; WM = 5.25; by = lambda d: BY + BR * min(BN - 1, max(0, math.floor((d - BD) / BT + 1e-6)))
G0, G1 = 68.2, 55.4 + PER                                                # it stops at the ramp's portal
ST = [a for a in AIS if a not in (51,)]; ST = sorted(a + (PER if a < G0 else 0) for a in ST); ST = [a for a in ST if G0 + .8 < a < G1 - .8]
SL = [a + 5.3 for i, a in enumerate(ST) if i % 2 == 0 and a + 7.2 < G1]; SLH = [(a - 1.2, a + 1.2) for a in SL]; SH = [(a - .6, a + .6) for a in ST]
bc = cuts(G0, G1, [x for h in SLH + SH for x in h] + [x + g for h in SH for x, g in ((h[0], -.15), (h[1], .15))] + [x + g for h in SLH for x, g in ((h[0], -.2), (h[1], .2))]); mid = (bc[:-1] + bc[1:]) / 2
def runs(ok):
    """the stretches of bc whose middles pass"""
    r, c = [], None
    for i, m in enumerate(mid):
        if ok(m): c = [bc[i], bc[i + 1]] if c is None else c + [bc[i + 1]]
        elif c: r.append(np.array(c)); c = None
    return r + ([np.array(c)] if c else [])
inn = lambda m, H, g=0.0: any(a - g < m < b + g for a, b in H)
HD = [a + 2.45 for a in ST if not inn(a + 2.45, SLH, 1.0) and a + 2.45 <= G1 - 1.6]; HH = [(m - .95, m + .95) for m in HD]; HY = WY + .95; HB = WALL + 1.3      # the hoods' middles, their openings, the openings' tops and backs
for a, b in ((s[0], s[-1]) for s in runs(lambda m: not inn(m, SLH, .2) and not inn(m, SH))):
    for u, v in between(a, b, HH): c_ = cuts(u, v); strip("fp_wall", c_, WALL, WY, WALL, WM, "i"); strip("fp_wall", c_, WALL - .05, WM, WALL - .05, WT, "i"); strip("fp_dark", c_, WALL - .05, WM, WALL, WM, "n")
for a, b in HH: strip("fp_wall", [a, b], WALL - .05, HY, WALL - .05, WT, "i")
for s in runs(lambda m: not inn(m, SLH, .2) and not inn(m, SH)): strip("fp_conc", s, WALL - .05, WT, WALL + .2, WT, "u"); strip("fp_wall", s, WALL + .2, BY, WALL + .2, WT, "o"); strip("fp_step", s, WALL + .2, BY, BD, BY, "u")
for s in runs(lambda m: not inn(m, SLH, .2) and not inn(m, SH)):      # a thick pipe on short posts along the wall's top (both photos of 1974)
    if s[-1] - s[0] < 1.0: continue
    q = np.linspace(s[0] + .25, s[-1] - .25, max(2, int((s[-1] - s[0]) / 2.4) + 1)); e = P(q, WALL + .1, WT); [bar("fp_pipe", a + UP * RH, b + UP * RH, .075) for a, b in zip(e, e[1:])]; [bar("fp_pipe", a, a + UP * RH, .06) for a in e]
CUT = 2                                                                    # the stairs land on the third row
for i in range(BN):
    d, y = BD + BT * i, BY + BR * i
    for s in runs(lambda m: not inn(m, SLH) and not (i < CUT and inn(m, SH))):
        if i: strip("fp_riser", s, d, y - BR, d, y, "i")
        strip("fp_step", s, d, y, d + BT, y, "u")
    if i >= CUT and i < BN - 1:
        for a, b in SH: strip("fp_riser", [a, b], d + BT / 2, y, d + BT / 2, y + BR / 2, "i"); strip("fp_step", [a, b], d + BT / 2, y + BR / 2, d + BT, y + BR / 2, "u"); [cross("fp_step", x, [(d + BT / 2, y), (d + BT, y), (d + BT, y + BR / 2), (d + BT / 2, y + BR / 2)], g) for x, g in ((a, -1), (b, 1))]
    for a, b in between(G0 + .3, G1 - .3, [(x - .2, y_ + .2) for x, y_ in SLH] + [((x - .15, y_ + .15) if i < CUT else (x, y_)) for x, y_ in SH]): plant("seat_fp_silver", a, b, d + BT, y)
YC = BY + BR * CUT; DC = BD + BT * CUT; nst = 9
for a, b in SH:
    for q in range(nst): t = (DC - WALL) / (nst - 1); d, y = WALL + t * q, WY + (YC - WY) * (q + 1) / nst; strip("fp_riser", [a, b], d, y - (YC - WY) / nst, d, y, "i"); (q < nst - 1) and strip("fp_step", [a, b], d, y, d + t, y, "u")
    for x, x2 in ((a - .15, a), (b, b + .15)): rwall("fp_wall", x, x2, [(WALL - .02, WT + .02), (DC, WT + .02), (DC, WY - .1), (WALL - .02, WY - .1)], "fp_conc", n=1)
for m in HD:                                                               # the hooded openings beside the stairs, standing out from the wall, dark inside
    F = [(-1.45, WY), (1.45, WY), (.62, WT + .22), (-.62, WT + .22)]; Hh = [(-.95, WY), (.95, WY), (.36, HY), (-.36, HY)]; f, bk = WALL - .55, WALL + .2
    g = Polygon(F).difference(Polygon(Hh)); q_ = [P(m + u, WALL - .3, y) for u, y in ((-1.62, WY + .35), (-.82, WT + .55), (.82, WT + .55), (1.62, WY + .35))]; [bar("fp_pipe", a, b, .065) for a, b in zip(q_, q_[1:])]; [bar("fp_pipe", P(m + u, WALL - .3, WT + .2), P(m + u, WALL - .3, WT + .55), .05) for u in (-.5, .5)]
    for q in shapely.get_parts(shapely.constrained_delaunay_triangles(g)): c = np.array(q.exterior.coords)[:3]; V = np.array([P(m + u, f, y) for u, y in c]); V = V if np.cross(V[1] - V[0], V[2] - V[0]) @ -out_at(m) > 0 else V[::-1]; k.add("fp_conc", V[None], (c / 4)[None], node="bowl")
    for O, inward, parts in ((F, 1, (("fp_conc", f, bk),)), (Hh, -1, (("fp_wall", f, WALL), ("fp_dark", WALL, HB)))):
        c0 = np.mean(O, 0)
        for (u0, y0), (u1, y1) in zip(O, O[1:] + O[:1]):
            if y0 == y1 == WY: continue
            n = np.array([y1 - y0, u0 - u1]); n = n * (1 if n @ (np.array([(u0 + u1) / 2, (y0 + y1) / 2]) - c0) > 0 else -1) * inward; ref = tan_at(m) * n[0] + UP * n[1]
            for mt, e0, e1 in parts: quads(mt, *[np.array([P(m + u, d, y)]) for u, d, y in ((u0, e0, y0), (u1, e0, y1), (u1, e1, y1), (u0, e1, y0))], ref[None], [np.array([[0, 0.]]), np.array([[1, 0.]]), np.array([[1, .3]]), np.array([[0, .3]])], "bowl")
    b_ = np.array([P(m + u, HB, y) for u, y in Hh]); quads("fp_dark", b_[[0]], b_[[1]], b_[[2]], b_[[3]], -out_at(m)[None], [np.zeros((1, 2))] * 4, "bowl"); b_ = [P([m + u], d, WY + .004) for u, d in ((-.95, WALL - .02), (.95, WALL - .02), (.95, HB), (-.95, HB))]; quads("fp_dark", *b_, UP[None], [np.zeros((1, 2))] * 4, "bowl")
top = lambda d: by(d) + .95
for a, b in SLH:                                                           # the slots: from the walkway down to the promenade
    strip("fp_conc", [a, b], WALL, WY, 22.4, WY, "u"); n = 10; t = .3
    for q in range(n): d, y = 22.4 + t * q, WY - (WY - 3.0) * (q + 1) / n; strip("fp_riser", [a, b], d, y, d, y + (WY - 3.0) / n, "o"); strip("fp_step", [a, b], d, y, d + t, y, "u")
    strip("fp_conc", [a, b], 22.4 + n * t, 3.0, BB + .3, 3.0, "u")
    for x, x2 in ((a - .2, a), (b, b + .2)): rwall("fp_wall", x, x2, [(WALL - .02, WT + .45), (BD + .5, WT + .45), (BB, BY + BR * (BN - 1) + 1.0), (BB, 2.9), (22.4, 2.9), (22.4, WY - .1), (WALL - .02, WY - .1)], "fp_conc", n=2)
    for x in (a - .1, b + .1): rail([P(x, d, y) for d, y in ((WALL + .1, WT + .45), (BD + .5, WT + .45), (BB - .1, BY + BR * (BN - 1) + 1.0))], .28, post=1.5, bars=(1.0,))
    x0, x1 = a + .1, b - .1; rail([P(x0, 22.4, WY), P(x0, 22.4 + n * t, 3.0)], .95, post=1.5, bars=(1.0,)); rail([P(x1, 22.4, WY), P(x1, 22.4 + n * t, 3.0)], .95, post=1.5, bars=(1.0,))
YB = BY + BR * (BN - 1); BWT = YB + 1.05                                   # its back wall, with a doorway where each slot comes out
for s in runs(lambda m: not inn(m, SLH)): strip("fp_wall", s, BB, YB, BB, BWT, "i"); strip("fp_wall", s, BB + .25, 2.9, BB + .25, BWT, "o"); strip("fp_conc", s, BB, BWT, BB + .25, BWT, "u")
for a, b in SLH:
    for d, r in ((BB, "i"), (BB + .25, "o")): strip("fp_wall", [a, b], d, 5.5, d, BWT, r)
    strip("fp_conc", [a, b], BB, 5.5, BB + .25, 5.5, "n"); strip("fp_conc", [a, b], BB, BWT, BB + .25, BWT, "u"); [cross("fp_wall", x, [(BB, 2.9), (BB + .25, 2.9), (BB + .25, 5.5), (BB, 5.5)], g) for x, g in ((a, 1), (b, -1))]
for x, g in ((G0, -1), (G1, 1)):                                           # its two ends at the ramp
    O = [(WALL, WT)] + [(BD + BT * i + h, BY + BR * i + 1.0) for i in range(BN) for h in (0, BT)] + [(BB + .25, 2.9), (WALL, 2.9)]; w = .25 * g; rwall("fp_wall", min(x, x + w), max(x, x + w), O, "fp_conc", n=len(O) - 3)

# ------------------------------------------------------------------------------------------ the scoreboard over the ramp, and the way under it
for a, b, y in ((G1 - PER + .25, RAMP[0], WY), (RAMP[1], G0 - .25, WY)):       # level decks each side of the ramp behind the walkway
    s = [a, b]; strip("fp_conc", s, WALL, y, 26.6, y, "u"); strip("fp_wall", s, 26.6, 2.9, 26.6, y, "o"); block("fp_wall", a, b, 26.4, 26.6, y, y + 1.05, top="fp_conc")
for x, g in ((RAMP[0], 1), (RAMP[1], -1)): w = -.25 * g; rwall("fp_wall", min(x, x + w), max(x, x + w), [(WALL + .2, WY + 1.1), (26.6, WY + 1.1), (26.6, 2.9), (WALL + .2, 2.9)], "fp_conc", n=1)
BS = (57.6, 64.7); c0, c1 = P(BS[0], 25.6), P(BS[1], 25.6); ax = c1 - c0; W = np.linalg.norm(ax); ax /= W; o_ = np.cross(ax, UP); o_ = o_ if o_ @ out_at(61) > 0 else -o_; cen = (c0 + c1) / 2
def plate(mat, u0, u1, v0, v1, off, th, node="board"): k.add(mat, box(cen + ax * (u0 + u1) / 2 + UP * (v0 + v1) / 2 + o_ * (off + th / 2), ax * abs(u1 - u0) / 2, UP * abs(v1 - v0) / 2, o_ * th / 2), node=node)
plate("fp_dark", -3.55, 3.55, 9.5, 17.0, 0, 1.5); plate("fp_white", -3.65, 3.65, 17.0, 17.18, -.05, 1.6); plate("fp_conc", -3.6, 3.6, 9.3, 9.5, -.05, 1.6)
a, b = cen - ax * 3.3 - o_ * .03, cen + ax * 3.3 - o_ * .03; q = [a + UP * 9.8, b + UP * 9.8, b + UP * 16.7, a + UP * 16.7]; f = np.cross(q[1] - q[0], q[2] - q[0]) @ -o_ > 0; uvq = np.array([[0, 1], [1, 1], [1, 0], [0, 0.]]) if ax @ np.cross(UP, -o_) > 0 else np.array([[1, 1], [0, 1], [0, 0], [1, 0.]])
for t in ((0, 1, 2), (0, 2, 3)): t = t if f else t[::-1]; k.add("screen", np.array(q)[list(t)][None], uvq[list(t)][None], node="scoreboard")
for u in (-3.2, 3.2): bar("fp_steel", cen + ax * u + o_ * .7 + UP * 3.0, cen + ax * u + o_ * .7 + UP * 9.4, .4)
for u0, u1, v0, v1, m in ((-7.4, -3.75, 9.6, 12.6, "fp_red"), (3.75, 7.2, 9.8, 13.4, "fp_red"), (-7.4, -3.75, 12.7, 13.6, "fp_white")): plate(m, u0, u1, v0, v1, .3, .16)      # the two red boards beside it, plain
for u in (-7.1, -4.2, 4.2, 6.9): bar("fp_steel", cen + ax * u + o_ * .62 + UP * (WY - .2 if abs(u) > 4 else 3), cen + ax * u + o_ * .62 + UP * 12.4, .18)

# ------------------------------------------------------------------------------------------ the tan ring roof: north and east
R0, R1 = 329.6, 53.5 + PER; RI_, RO = 22.45, lambda s: 34.4 if s < 353 else 32.1; TY = lambda d: 11.0 - .03 * (d - 22.4)
s = cuts(R0, R1, [353, 353.01]); strip("fp_tan", s, RI_, TY(RI_), RO, lambda x: TY(RO(x)), "u", "ringroof"); strip("fp_under", s, RI_, TY(RI_) - .14, RO, lambda x: TY(RO(x)) - .14, "n", "ringroof")
strip("fp_cream", s, RI_ - .06, 9.25, RI_ - .06, 11.12, "i", "ringroof"); strip("fp_white", s, RI_ - .06, 11.12, RI_ + .22, 11.12, "u", "ringroof"); strip("fp_under", s, RI_ + .06, 9.25, RI_ + .06, 11.0, "o", "ringroof"); strip("fp_cream", s, RI_ - .06, 9.25, RI_ + .06, 9.25, "n", "ringroof")
strip("fp_white", s, RO, lambda x: TY(RO(x)) - .4, RO, lambda x: TY(RO(x)) + .1, "o", "ringroof"); strip("fp_white", s, lambda x: RO(x) - .3, lambda x: TY(RO(x)) + .1, RO, lambda x: TY(RO(x)) + .1, "u", "ringroof")
for x, g in ((R0, -1), (R1, 1)): cross("fp_white", x, [(RI_ - .06, 9.25), (RI_ + 2.4, 10.2), (RO(x), TY(RO(x)) - .4), (RO(x), TY(RO(x)) + .1), (RI_ - .06, 11.12)], g, "ringroof")
for d in (24.6, 27.0, 29.6): strip("fp_steel", cuts(R0, R1, step=5), d, TY(d) - .34, d, TY(d) - .14, "i", "ringroof")
n = round((R1 - R0) / 6.5)
for x in np.linspace(R0 + .3, R1 - .3, n + 1):
    e = RO(x); bar("fp_steel", P(x, RI_ + .1, TY(RI_) - .5), P(x, 26.5, TY(26.5) - .42), .22, .5); bar("fp_steel", P(x, 26.5, TY(26.5) - .42), P(x, e - .2, TY(e) - .42), .22, .55); bar("fp_tseam", P(x, RI_ + .3, TY(RI_) + .02), P(x, e - .3, TY(e) + .02), .14, .05)
    pole("fp_mast", P(x, 33.6 if e < 33 else 35.4, 2.95), P(x, e - .35, TY(e) - .5), .17); pole("fp_mast", P(x, BB - .1, BWT - .1), P(x, BB - .1, TY(BB) - .6), .12)
block("fp_white", 332, 339, 24.2, 25.6, TY(24) - .05, TY(24) + 1.15, "ringroof")      # the long white box on it at the north-west end (1997)

# ------------------------------------------------------------------------------------------ the members' stand along the west: an upper deck over the back terrace, nineteen rows up to a closed back, on frames whose legs rake out over the rooms behind (the construction photo of 1973, its
# camera solved on the roof beams, the parapet and the wall below; the ends' glass from the photos of 1974 and 2004, the outside from the aerial of the 2000s and the photo at its wall)
M0, M1 = 200.2, 327.4; UD, UT, UR, UN, UY = 24.2, .814, .335, 19, 10.45; UB = UD + UT * UN; YU = UY + UR * (UN - 1); FR = list(np.linspace(M0 + .6, M1 - .6, 20))
MA = [M0 + .9] + FR[1:-1] + [M1 - .9]; MH = [(a - .5, a + .5) for a in MA]; VO = [((a + b) / 2 - 1.05, (a + b) / 2 + 1.05) for a, b in list(zip(FR, FR[1:]))[::2]]; NV = 7; RM0, RM1, RMY = 32.9, 44.8, 11.2
mc = cuts(M0, M1, [x for h in MH + VO for x in h]); mm = (mc[:-1] + mc[1:]) / 2; deck = lambda d: UY + UR * (d - UD) / UT; soff = lambda d: deck(d) - .55
def mruns(ok):
    r, c = [], None
    for i, m in enumerate(mm):
        if ok(m): c = [mc[i], mc[i + 1]] if c is None else c + [mc[i + 1]]
        elif c: r.append(np.array(c)); c = None
    return r + ([np.array(c)] if c else [])
strip("fp_cream", mc, 22.8, 9.7, 22.8, 11.4, "i", "members"); strip("fp_wall", mc, 23.0, UY, 23.0, 11.4, "o", "members"); strip("fp_cream", mc, 22.8, 11.4, 23.0, 11.4, "u", "members"); strip("fp_conc", mc, 23.0, UY, UD, UY, "u", "members")
for i in range(UN):
    d, y = UD + UT * i, UY + UR * i
    for s in mruns(lambda m: not (i < NV and inn(m, VO))):
        if i: strip("fp_riser", s, d, y - UR, d, y, "i", "members")
        strip("fp_step", s, d, y, d + UT, y, "u", "members")
    if i < UN - 1:
        for a, b in MH: strip("fp_riser", [a, b], d + UT / 2, y, d + UT / 2, y + UR / 2, "i", "members"); strip("fp_step", [a, b], d + UT / 2, y + UR / 2, d + UT, y + UR / 2, "u", "members"); [cross("fp_step", x, [(d + UT / 2, y), (d + UT, y), (d + UT, y + UR / 2), (d + UT / 2, y + UR / 2)], g, "members") for x, g in ((a, -1), (b, 1))]
    for a, b in between(M0 + .35, M1 - .35, MH + ([(x - .15, z + .15) for x, z in VO] if i <= NV else [])): plant("seat_fp_silver", a, b, d + UT, y)
for s in mruns(lambda m: not inn(m, VO)): strip("fp_under", s, UD + 1.0, soff(UD + 1.0), UD + UT * NV, soff(UD + UT * NV), "n", "members")
strip("fp_under", mc, UD + UT * NV, soff(UD + UT * NV), UB, soff(UB), "n", "members"); strip("fp_wall", mc, UB, soff(UB), UB, YU + .3, "o", "members")
strip("fp_conc", mc, 23.0, 10.18, RM0, 10.18, "u", "members"); strip("fp_under", mc, 22.8, 9.7, 23.4, 9.7, "n", "members"); strip("fp_under", mc, 23.4, 9.7, 23.4, 9.98, "o", "members"); strip("fp_under", mc, 23.4, 9.98, RM0, 9.98, "n", "members")      # the floor behind the deck's openings
WF = UD + UT * 3 + .15                                                     # the openings' side walls stand from the fourth row up
for a, b in VO:
    e = UD + UT * NV; h = UY + UR * NV; strip("fp_conc", [a, b], UD, UY, UD + .9, UY, "u", "members"); strip("fp_step", [a, b], UD + .9, 10.18, UD + .9, UY, "o", "members"); strip("fp_conc", [a, b], e, h - .5, e, h + .85, "i", "members"); strip("fp_conc", [a, b], e, h + .85, e + .15, h + .85, "u", "members"); strip("fp_conc", [a, b], e + .15, h, e + .15, h + .85, "o", "members")
    for x, x2 in ((a - .15, a), (b, b + .15)):
        rwall("fp_wall", x, x2, [(WF, deck(WF) + .95), (e + .15, h + .85), (e + .15, soff(e)), (WF, 10.0)], "fp_conc", "members", n=1)
        for i in range(3): d = UD + UT * i; rwall("fp_step", x, x2, [(d, UY + UR * i + .004), (min(d + UT, WF) + (.01 if i < 2 else .15), UY + UR * i + .004), (min(d + UT, WF) + (.01 if i < 2 else .15), 10.0), (d, 10.0)], None, "members", n=1)
for x, g in ((M0, -1), (M1, 1)):                                           # its ends: a solid raking beam, the wall up the side of the rows, a column under it, and glass from the wall to the roof over the back half
    w = -.3 * g; O = [(22.8, 11.45), (23.3, 11.7), (UB + .1, 17.4), (40.4, 16.4), (40.1, 15.5), (32.85, 11.6), (32.85, 9.88), (22.8, 9.88)]; rwall("fp_cream", min(x, x + w), max(x, x + w), O, "fp_white", "members", n=2); rwall("fp_cream", min(x, x + w), max(x, x + w), [(31.3, 9.7), (32.85, 9.7), (32.85, 2.9), (31.3, 2.9)], None, "members", n=0)
    wt = lambda d: 11.7 + 5.7 * (d - 23.3) / (UB - 23.2); ry_ = lambda d: 21.35 - .078 * (d - 23.8) - .2
    for sg in (1, -1): cross("fp_pane", x + w / 2, [(33.1, wt(33.1)), (UB, wt(UB)), (UB, ry_(UB)), (33.1, ry_(33.1))], sg, "mroof")
    for d in (33.1, 34.75, 36.4, 38.05): bar("fp_steel", P(x + w / 2, d, wt(d) - .05), P(x + w / 2, d, ry_(d)), .09)
OP = (FR[14] + .3, FR[15] - .3); [block("fp_block", a, b, RM0, RM1, 2.4, RMY, "members", top="fp_conc") for a, b in ((M0, OP[0]), (OP[1], M1))]; block("fp_block", *OP, RM0, RM1, 2.4, 7.6, "members", top="fp_conc"); block("fp_block", *OP, RM0, RM1, 10.2, RMY, "members", bottom=True, top="fp_conc"); strip("fp_dark", list(OP), RM1 - 2.5, 7.6, RM1 - 2.5, 10.2, "o", "members"); strip("fp_white", mc, RM1 + .1, RMY - .5, RM1 + .1, RMY + .1, "o", "members"); strip("fp_white", mc, RM1 - .15, RMY + .1, RM1 + .1, RMY + .1, "u", "members"); strip("fp_white", mc, RM1 - .15, RMY, RM1 - .15, RMY + .1, "i", "members"); strip("fp_white", mc, RM1, RMY - .5, RM1 + .1, RMY - .5, "n", "members")      # the rooms under it and behind it, their roof an open terrace
strip("fp_glass", mc, RM0 - .04, 3.9, RM0 - .04, 5.6, "i", "members"); rail([P(x, RM1 - .3, RMY) for x in cuts(M0 + .3, M1 - .3, step=6)], 1.0, post=1.5)
MF, MB = 23.8, 40.4; ry = lambda d: 21.35 - .078 * (d - MF); s = cuts(M0 - .6, M1 + .6)
strip("fp_grey", s, MF, ry(MF), MB, ry(MB), "u", "mroof"); strip("fp_under", s, MF, ry(MF) - .16, MB, ry(MB) - .16, "n", "mroof"); strip("fp_steel", s, MF, ry(MF) - .85, MF, ry(MF) + .05, "i", "mroof"); strip("fp_steel", s, MF + .08, ry(MF) - .85, MF + .08, ry(MF), "o", "mroof"); strip("fp_steel", s, MF, ry(MF) - .85, MF + .08, ry(MF) - .85, "n", "mroof"); strip("fp_white", s, MB, ry(MB) - .5, MB, ry(MB) + .05, "o", "mroof")
for x, g in ((M0 - .6, -1), (M1 + .6, 1)): cross("fp_seam", x, [(MF, ry(MF) - .85), (MF + 2, ry(MF + 2) - .55), (MB, ry(MB) - .5), (MB, ry(MB) + .08), (MF, ry(MF) + .08)], g, "mroof"); a, b = P(x - g * .15, MF, ry(MF) + .04), P(x - g * .15, MB, ry(MB) + .04); bar("fp_seam", a, b, .3, .1)
for d in np.arange(25.6, 40, 2.0): strip("fp_steel", cuts(M0 - .5, M1 + .5, step=5), d, ry(d) - .38, d, ry(d) - .16, "i", "mroof")
for x in FR:
    bar("fp_seam", P(x, MF + .1, ry(MF) + .03), P(x, MB - .1, ry(MB) + .03), .22, .07); slab("fp_steel", x, .3, [(MF + .1, ry(MF) - .2), (MB - .05, ry(MB) - .2), (MB - .05, ry(MB) - .75), (UB, ry(UB) - 1.15), (MF + .1, ry(MF) - .72)], "mroof")
    slab("fp_cream", x, .5, [(UB - .25, YU - .3), (UB + .3, 15.7), (40.9, 15.55), (41.5, 16.85), (41.5, 18.5), (MB, ry(MB) - .7), (UB - .25, ry(UB) - 1.1)], "mroof")      # the pier behind the top row, and the leg from it down over the rooms to the ground
    slab("fp_cream", x, .5, [(40.9, 15.55), (41.5, 16.85), (43.55, 11.35), (46.7, 2.4), (45.4, 2.4), (42.3, 11.35)], "members"); slab("fp_cream", x, .5, [(36.0, soff(36) + .1), (37.05, soff(37.05) + .1), (37.6, RMY), (36.6, RMY)], "members")
    if x not in (FR[0], FR[-1]): slab("fp_cream", x, .5, [(31.3, soff(31.3) + .1), (UB, soff(UB) + .1), (40.1, 15.5), (32.85, 11.6), (31.3, 11.0)], "members"); slab("fp_cream", x, .5, [(31.3, 2.9), (RM0, 2.9), (RM0, 11.6), (31.3, 11.0)], "members")
for a, b in zip(FR, FR[1:]):                                               # the back closed with dark sheet from pier to pier, up to the roof
    for d, r in ((UB + .02, "i"), (UB + .1, "o")): strip("fp_under", [a + .2, (a + b) / 2, b - .2], d, YU - .05, d, ry(UB) - .16, r, "mroof")
sl = lambda y: lambda x: y - (x - 327.6) * .8; strip("fp_grey", [327.6, 329.6], 23.5, sl(12.9), 33.5, sl(12.4), "u", "mroof"); strip("fp_under", [327.6, 329.6], 23.5, sl(12.7), 33.5, sl(12.2), "n", "mroof"); strip("fp_white", [327.6, 329.6], 23.5, sl(12.7), 23.5, sl(12.9), "i", "mroof"); cross("fp_white", 327.6, [(23.5, 12.7), (33.5, 12.2), (33.5, 12.4), (23.5, 12.9)], -1, "mroof"); block("fp_white", 328.9, 329.55, 22.5, 34, 9.3, 12.0, "mroof")      # between it and the tan roof

# ------------------------------------------------------------------------------------------ the rooms along the south: a glazed floor over the back terrace, its roof hung from masts
Q0, Q1 = 71.0, 196.0; IE = lambda s: float(np.interp(s, [71, 95, 130, 180, 200], [20.6, 20.6, 21.9, 21.4, 22.6])); OE = 36.0; qc = cuts(Q0, Q1)
strip("fp_white", qc, lambda x: IE(x) + .5, 9.9, lambda x: IE(x) + .5, 11.5, "i", "suites"); strip("fp_white", qc, lambda x: IE(x) + .5, 11.5, lambda x: IE(x) + .75, 11.5, "u", "suites"); strip("fp_wall", qc, lambda x: IE(x) + .75, 10.35, lambda x: IE(x) + .75, 11.5, "o", "suites"); strip("fp_conc", qc, lambda x: IE(x) + .75, 10.4, lambda x: IE(x) + 2.6, 10.4, "u", "suites"); strip("fp_under", qc, lambda x: IE(x) + .5, 9.9, OE, 10.05, "n", "suites")
strip("fp_glass", qc, lambda x: IE(x) + 2.6, 10.4, lambda x: IE(x) + 2.6, 14.3, "i", "suites"); strip("fp_white", qc, IE, 14.2, IE, 15.85, "i", "suites"); strip("fp_under", qc, IE, 14.2, OE, 14.2, "n", "suites"); strip("fp_white", qc, IE, 15.85, lambda x: IE(x) + .5, 15.85, "u", "suites"); strip("fp_blue", qc, lambda x: IE(x) + .5, 15.8, OE, 15.6, "u", "suites")
for x in np.arange(Q0 + 2.7, Q1, 5.4): bar("fp_white", P(x, IE(x) + 2.54, 10.4), P(x, IE(x) + 2.54, 14.25), .12); bar("fp_seam", P(x, IE(x) + .5, 15.83), P(x, OE - .1, 15.63), .1, .04)
BLK = ((71.0, 76.0, 50), (102.5, 106.5, 50), (117.5, 135.0, 53), (160.5, 164.5, 50.5)); QB = [Q0 + .3] + [x for x in np.arange(Q0 + 1.9, Q1 - .8, 5.4) if x > Q0 + 3] + [Q1 - .3]      # the outside: the old ring's columns, a bay to a mast, a pale panel in the top of each bay, some bays filled with a doorway in them, and the open promenade behind (the 1982 photo of the ring); the rooms' white wall over it, in the same bays
strip("fp_white", qc, OE, 9.9, OE, 15.7, "o", "suites"); strip("fp_white", qc, OE - .3, 9.9, OE, 9.9, "n", "suites"); free = lambda x, g=.2: not any(u - g < x < v + g for u, v, _ in BLK)
for x in QB:
    if free(x): slab("fp_cream", x, .45, [(OE - .55, 2.9), (OE - .1, 2.9), (OE - .1, 9.9), (OE - .55, 9.9)], "suites"); slab("fp_white", x, .34, [(OE - .02, 9.9), (OE + .13, 9.9), (OE + .13, 15.7), (OE - .02, 15.7)], "suites")
def leaf(mat, a, b, y0, y1):
    """a panel 8 cm thick standing in the bays between the columns"""
    s = cuts(a, b); strip(mat, s, OE - .22, y0, OE - .22, y1, "o", "suites"); strip(mat, s, OE - .3, y0, OE - .3, y1, "i", "suites"); strip(mat, s, OE - .3, y0, OE - .22, y0, "n", "suites"); [cross(mat, x, [(OE - .3, y0), (OE - .22, y0), (OE - .22, y1), (OE - .3, y1)], g, "suites") for x, g in ((a, -1), (b, 1))]
for a, b in between(Q0, Q1, [(u, v) for u, v, _ in BLK]): leaf("fp_white", a, b, 7.9, 9.9); strip("fp_seam", cuts(a, b), OE, 9.8, OE + .06, 10.1, "o", "suites")
FILL = [(a, b) for a, b in zip(QB, QB[1:]) if free(a, .5) and free(b, .5) and b - a > 5 and not any(a - 1.5 < x < b + 1.5 for x in SL)]
for i, (a, b) in enumerate(FILL):
    if i % 2: continue
    m = (a + b) / 2; [leaf("fp_block", u, v, 2.9, 7.9) for u, v in ((a + .2, m - .95), (m + .95, b - .2))]; leaf("fp_block", m - .95, m + .95, 5.2, 7.9)
print("bays filled", len(FILL[::2]), "of", len(QB) - 1)
for x in (117.5 + .3, 117.5 + 5.83, 117.5 + 11.66, 135 - .3): slab("fp_cream", x, .45, [(52.95, 2.5), (53.14, 2.5), (53.14, 9.9), (52.95, 9.9)], "suites"); slab("fp_white", x, .34, [(53.1, 9.9), (53.25, 9.9), (53.25, 15.55), (53.1, 15.55)], "suites")
for u, v, d in BLK: strip("fp_seam", cuts(u, v), d + .12, 9.8, d + .18, 10.1, "o", "suites"); strip("fp_seam", cuts(u, v), d, 9.8, d + .18, 9.8, "n", "suites")
for x, g in ((Q0, -1), (Q1, 1)): cross("fp_white", x, [(IE(x), 14.2), (IE(x), 15.85), (OE, 15.65), (OE, 9.9), (IE(x) + .5, 9.9), (IE(x) + .5, 11.5), (IE(x) + 2.6, 11.5), (IE(x) + 2.6, 14.2)], g, "suites"); cross("fp_block", x, [(BB + .25, 2.9), (OE - .3, 2.9), (OE - .3, 9.9), (BB + .25, 9.9)], g, "suites"); cross("fp_block", x - g * .25, [(BB + .25, 2.9), (OE - .3, 2.9), (OE - .3, 9.9), (BB + .25, 9.9)], -g, "suites")
for a, b, d in BLK: block("fp_block", a, b, OE - .3, d, 2.5, 9.9, "suites"); block("fp_white", a, b, OE - .05, d + .12, 9.9, 15.55, "suites", bottom=True, top="fp_blue")
strip("fp_white", [Q1, M0], 22.6, 9.9, 22.6, 11.45, "i", "suites"); strip("fp_white", [Q1, M0], 22.6, 11.45, 22.85, 11.45, "u", "suites"); strip("fp_wall", [Q1, M0], 22.85, 10.4, 22.85, 11.45, "o", "suites"); strip("fp_conc", [Q1, M0], 22.85, 10.4, OE, 10.4, "u", "suites"); strip("fp_under", [Q1, M0], 22.6, 9.9, OE, 9.9, "n", "suites"); strip("fp_white", [Q1, M0], 31.4, 10.4, 31.4, 13.6, "i", "suites"); strip("fp_wall", [Q1, M0], OE - .3, 2.9, OE - .3, 13.6, "o", "suites"); strip("fp_conc", [Q1, M0], 31.4, 13.6, OE - .3, 13.6, "u", "suites")      # the join to the members' stand
ms = [x for x in np.arange(Q0 + 1.9, Q1 - .8, 5.4)]; foot, tie, tip = [P(x, 32.5, 15.7) for x in ms], [P(x, 32.5, 20.5) for x in ms], [P(x, 32.5, 26.3) for x in ms]
for i in range(len(ms)):
    pole("fp_mast", foot[i], tip[i], .15, .07)
    if i: bar("fp_mast", foot[i - 1] + UP * .5, tie[i], .07); bar("fp_mast", tie[i - 1], foot[i] + UP * .5, .07)

# ------------------------------------------------------------------------------------------ the four light towers
lamp = []
for x, z, h in ((92.5, -87, 55.5), (88, 91.5, 54.3), (-88, 94, 57.0), (-88, -92, 55.5)):
    f = np.array([-x, 0, -z], float); f /= np.linalg.norm(f); r = np.cross(UP, f); b = np.array([x, 2.6, z]); H = h - 9.4
    for y0, y1, r0, r1 in ((2.6, 20, .95, .78), (20, H + 1.0, .78, .55)): pole("fp_mast", [x, y0, z], [x, y1, z], r0, r1, 14, "towers")
    k.add("fp_conc", box(np.array([x, 2.9, z]), np.array([1.6, 0, 0]), UP * .35, np.array([0, 0, 1.6])), node="towers")
    for u in (-2.2, -.75, .75, 2.2): bar("fp_mast", [*(np.array([x, H, z]) + r * u)], [*(np.array([x, h, z]) + r * u + f * .9)], .12, node="towers")
    for i in range(8):
        y = H + .5 + i * 1.22; c = np.array([x, y, z]) + f * (.9 * (y - H) / 9.4); bar("fp_mast", c - r * 2.4, c + r * 2.4, .1, node="towers"); i and bar("fp_mast", c - r * 2.2 * (-1) ** i, c + r * 2.2 * (-1) ** i - UP * 1.22, .06, node="towers")
        for q in range(7): m = c + r * (q - 3) * .66 + f * .28; n = f * .92 - UP * .39; v = np.cross(n, r); k.add("fp_steel", box(m, r * .25, v * .25, n * .13), node="towers"); m = m + n * .14; e = np.array([m - r * .22 - v * .22, m + r * .22 - v * .22, m + r * .22 + v * .22, m - r * .22 + v * .22]); e = e if np.cross(e[1] - e[0], e[2] - e[0]) @ n > 0 else e[::-1]; lamp += [e[[0, 1, 2]], e[[0, 2, 3]]]
k.add("fp_lamp", np.array(lamp), node="tower_lamps")

# ------------------------------------------------------------------------------------------ round the bowl: the 1997 aerial laid flat on the ground through its solved camera, and traced
_g = np.arange(0, PER, .25); _F = P(_g)
def SD(x, z):
    x, z = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float)); s = _g[np.hypot(_F[None, :, 0] - x[:, None], _F[None, :, 2] - z[:, None]).argmin(1)]
    for _ in range(4): f = P(s); t = P(s + .05) - P(s - .05); t /= np.linalg.norm(t, axis=1)[:, None]; s = s + ((x - f[:, 0]) * t[:, 0] + (z - f[:, 2]) * t[:, 2]) * .9
    f = P(s); n = P(s, 1) - f; return s % PER, (x - f[:, 0]) * n[:, 0] + (z - f[:, 2]) * n[:, 2]
def ringpoly(d0, d1, a=0.0, b=None):
    """the piece of the ring between d0 and d1 from a to b"""
    f = lambda d, s: P(s, np.array([d(x) for x in s]) if callable(d) else d)[:, [0, 2]]
    if b is None: s = np.linspace(0, PER, 220, endpoint=False); return Polygon(f(d1, s)).difference(Polygon(f(d0, s)))
    s = np.linspace(a, b, max(3, int(abs(b - a) / 2.5))); return Polygon(np.r_[f(d0, s), f(d1, s[::-1])]).buffer(0)
GY, EDGE = 1.85, lambda s: float(np.interp(s % PER, [0, 55, 66, 195, 203, 250, 300, 330, PER], [41.3, 41.3, 53, 53, 50, 50, 46, 42.2, 41.3]))      # the land, and where the level apron round the bowl ends
REG = Polygon([(-166, -234), (-94, -245), (0, -195), (58, -162), (130, -105), (166, -72), (172, 0), (178, 100), (190, 172), (151, 178), (108, 204), (61, 225), (7, 221), (-160, 221), (-166, 144), (-178, 54), (-188, -115), (-191, -148)])
def ht(q):
    q = np.asarray(q, float).reshape(-1, 2); s, d = SD(q[:, 0], q[:, 1]); e = np.array([EDGE(x) for x in s]); t = np.clip((d - e) / 12.0, 0, 1); y = 3.0 + (GY - 3.0) * t * t * (3 - 2 * t); b = shapely.distance(shapely.points(q), REG.exterior); return y - .85 * (1 - np.clip(b / 5.0, 0, 1))
BANDS = [ringpoly(BB + .2, EDGE)] + [ringpoly(lambda s, a=a: EDGE(s) + a, lambda s, b=b: EDGE(s) + b) for a, b in ((0, 2.5), (2.5, 5), (5, 7.5), (7.5, 12.2))]; far = REG.difference(Polygon(P(np.linspace(0, PER, 220, endpoint=False), np.array([EDGE(x) + 12.2 for x in np.linspace(0, PER, 220, endpoint=False)]))[:, [0, 2]])); BANDS += [far.intersection(REG.buffer(-5)), far.difference(REG.buffer(-5))]
def lay(mat, g):
    """a piece of ground paint, draped"""
    T = TILE.get(mat, 4.0)
    for i, b in enumerate(BANDS):
        q = g.intersection(b)
        for h in (x for x in getattr(q, "geoms", [q]) if x.geom_type == "Polygon" and x.area > .05):
            h = Polygon(shapely.segmentize(h, 9.0 if i > 4 else 5.0).exterior, [r for r in h.interiors]) if h.is_valid else h.buffer(0)
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(h)):
                c = np.array(t.exterior.coords)[:3]; V = np.c_[c[:, 0], ht(c), c[:, 1]]; V = V if np.cross(V[1] - V[0], V[2] - V[0])[1] > 0 else V[::-1]; k.add(mat, V[None], (V[:, [0, 2]] / T)[None], node="land")
road = lambda L, w: LineString(L).buffer(w / 2, cap_style="flat", join_style="round")
SERV = [(-192, -34), (-145, -34), (-128, -42), (-116, -62), (-104, -86), (-90, -115), (-78, -125), (-60, -134.5), (-37, -144), (-20, -149), (-5, -151), (20, -150), (45, -141), (70, -130), (95, -114), (113, -97), (124, -78), (130, -58), (141, -43), (155, -33), (178, -17)]; from_nw = [(-80, -126), (-90, -144), (-97, -166), (-95, -195), (-84, -222), (-76, -238)]
Zs = []; done = Polygon()
for mat, g in (("fp_asphalt", unary_union([ringpoly(BB + .2, EDGE, 327, PER + 66), ringpoly(BB + .2, 42.5, 248, 327)])), ("fp_road", unary_union([road(SERV, 7.0), road(from_nw, 6.5), road([(-43, -123), (-48, -139)], 7.5)])),
               ("fp_paver", unary_union([ringpoly(BB + .2, EDGE, 66, 200), ringpoly(40, 52, 45, 70), road([(98, 104), (112, 97.5), (122, 97.5), (131, 110), (139, 126), (150, 150), (156, 176)], 5.5)])),
               ("fp_brick", unary_union([ringpoly(BB + .2, 50.5, 196, 250), Polygon([(-154, 42), (-118, 42), (-104, 88), (-100, 112), (-122, 119), (-156, 121), (-166, 121), (-168, 100)])])), ("fp_grass", REG)):
    g = g.difference(done).buffer(-.001); done = unary_union([done, g.buffer(.002)]); lay(mat, g)
def prism(wall, roof, Q, y0, y1, eave=None):
    Q = np.asarray(Q, float); g = Polygon(Q); m = np.array(g.centroid.coords[0])
    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)): c = np.array(t.exterior.coords)[:3]; V = np.c_[c[:, 0], [y1] * 3, c[:, 1]]; V = V if np.cross(V[1] - V[0], V[2] - V[0])[1] > 0 else V[::-1]; k.add(roof, V[None], (V[:, [0, 2]] / TILE.get(roof, 4))[None], node="rooms")
    ccw = g.exterior.is_ccw; u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[Q, Q[:1]], axis=0), axis=1))]
    for i in range(len(Q)):
        a, b = Q[i], Q[(i + 1) % len(Q)]; e = b - a; n = np.array([e[1], 0, -e[0]]) * (1 if ccw else -1)
        for mt, z0, z1, of in ((wall, y0, y1 if eave is None else y1 - .45, 0), *(() if eave is None else ((eave, y1 - .45, y1 + .12, .25),))):
            w = n / np.linalg.norm(n) * of; T = TILE.get(mt, 4.0); quads(mt, np.array([[a[0], z0, a[1]]]) + w, np.array([[b[0], z0, b[1]]]) + w, np.array([[b[0], z1, b[1]]]) + w, np.array([[a[0], z1, a[1]]]) + w, n[None], [np.array([[u[i], z0]]) / T, np.array([[u[i + 1], z0]]) / T, np.array([[u[i + 1], z1]]) / T, np.array([[u[i], z1]]) / T], "rooms")
        if eave: w = n / np.linalg.norm(n) * .25; q = np.array([[a[0], y1 + .12, a[1]], [b[0], y1 + .12, b[1]]]); quads(eave, q[:1] + w, q[1:] + w, q[1:] - w, q[:1] - w, UP[None], [np.zeros((1, 2))] * 4, "rooms")
xz = lambda s, d: P(s, d)[:, [0, 2]]
prism("fp_cream", "fp_blue", np.r_[xz(np.linspace(520, 577, 24), 41.2), [(124, 88), (152, 74), (152, -8)]], 2.0, 7.2, "fp_white")       # the long rooms on the east side, blue-grey roof with a white eave (1997)
prism("fp_cream", "fp_blue", np.r_[xz(np.linspace(467, 519.8, 20), 41.2), xz(np.linspace(519.8, 467, 20), 48.5)], 2.0, 6.6, "fp_white")
for x, z, w, d, h in ((122, 38, 6, 9, 1.3), (107, 72, 6, 4, 1.2), (118, 14, 3, 5, 1.2)): prism("fp_white", "fp_white", [(x - w / 2, z - d / 2), (x + w / 2, z - d / 2), (x + w / 2, z + d / 2), (x - w / 2, z + d / 2)], 7.2, 7.2 + h)
prism("fp_dark", "fp_dark", [(121, 72), (129, 68), (133, 76), (125, 80)], 7.2, 7.32)
prism("fp_white", "fp_white", [(-140, -19), (-118, -19), (-116.2, 6), (-116.2, 24), (-140, 24)], 2.0, 6.8, "fp_white"); prism("fp_white", "fp_white", [(-138, 24), (-117, 24), (-118, 36), (-138, 36)], 2.0, 6.0, "fp_white")      # the white-roofed rooms behind the members' stand
for x, z, w, d in ((-128, -8, 4, 3), (-126, 6, 3, 3), (-132, 14, 5, 3)): prism("fp_white", "fp_grey", [(x - w / 2, z - d / 2), (x + w / 2, z - d / 2), (x + w / 2, z + d / 2), (x - w / 2, z + d / 2)], 6.8, 7.9)
for x, z, L, m in ((-2, -132, 3.4, "fp_red"), (5.5, -132, 6, "fp_white"), (-42, -123, 8.5, "fp_cream"), (-50, -119, 4, "fp_white"), (-31, -127, 4.5, "fp_blue"), (20, -130, 3, "fp_white"), (28, -129, 3, "fp_white"), (48, -121, 4.5, "fp_red"), (68, -106.5, 7, "fp_white"), (80, -96.5, 7, "fp_white"), (-83, -98, 6, "fp_white")):      # the stalls along the kerb
    s, d = SD(x, z); s, d = float(s[0]), min(float(d[0]), 39.4); a, b = s - L / 2 * .7, s + L / 2 * .7; strip(m, [a, s, b], d - 1.5, 5.3, d, 6.1, "u", "stalls"); strip(m, [a, s, b], d, 6.1, d + 1.5, 5.3, "u", "stalls"); strip(m, [a, s, b], d - 1.5, 5.0, d - 1.5, 5.3, "i", "stalls"); strip(m, [a, s, b], d + 1.5, 5.0, d + 1.5, 5.3, "o", "stalls")
    for x_, g in ((a, -1), (b, 1)): cross(m, x_, [(d - 1.5, 5.0), (d + 1.5, 5.0), (d + 1.5, 5.3), (d, 6.1), (d - 1.5, 5.3)], g, "stalls"); [bar("fp_pipe", P(x_, e, 3.0), P(x_, e, 5.1), .06, node="stalls") for e in (d - 1.45, d + 1.45)]

# the parked cars: each row a line on the ground, [x, z] to [x, z], one car deep or two nose to nose; f how full
rng = np.random.default_rng(97); cv, cu = [], []
def car(x, z, a, y):
    """a car of the time: body, cabin with its windows, a dark strip for the wheels"""
    w, L = .86, rng.uniform(2.05, 2.35); c = rng.choice(12, p=[.17, .17, .12, .1, .08, .06, .11, .06, .03, .04, .03, .03]); R_ = np.array([[math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]]); at = np.array([x, y, z]); wag = rng.random() < .3
    h = lambda q, y_, z0, z1: np.array([[z0, y_, -q], [z1, y_, -q], [z1, y_, q], [z0, y_, q]]); lo, mi, hi = h(w, .32, -L, L), h(w, .86, -L, L), h(w * .78, 1.36, -L * (.86 if wag else .5), L * .22); ba = h(w * .96, .86, -L * (.97 if wag else .72), L * .5); ty = h(w * .97, .02, -L * .86, L * .86)
    def side(A_, B_, col): 
        for i in range(4): j = (i + 1) % 4; cv.extend([[A_[i], A_[j], B_[j]], [A_[i], B_[j], B_[i]]]); cu.extend([col] * 2)
        
    n0 = len(cv); side(lo, mi, c); side(ty, ty + [0, .34, 0], 13); side(ba, hi, 12)
    for q in (mi, hi): cv.extend([[q[0], q[1], q[2]], [q[0], q[2], q[3]]]); cu.extend([c] * 2)
    m = np.array([0, .7, 0]); 
    for i in range(n0, len(cv)):
        V = np.array(cv[i]); n = np.cross(V[1] - V[0], V[2] - V[0]); V = V if n @ (V.mean(0) - m) > 0 else V[::-1]; cv[i] = V @ R_.T + at
def carrow(x0, z0, x1, z1, deep=2, f=.95, gap=2.6, skew=0.0):
    a, b = np.array([x0, z0], float), np.array([x1, z1], float); L = np.linalg.norm(b - a); u = (b - a) / L; v = np.array([-u[1], u[0]]); an = math.atan2(v[1], v[0]) + skew; v = np.array([math.cos(an), math.sin(an)])
    for i in range(int(L / gap) + 1):
        for sd in ((-1, 1) if deep == 2 else (0,)):
            if rng.random() > f: continue
            q = a + u * (i * gap + rng.normal(0, .12)) + v * sd * (2.45 + rng.normal(0, .15)); PARK.append((*q, an + rng.normal(0, .03) + (math.pi if (sd > 0 if deep == 2 else rng.random() < .3) else 0)))
PARK = []
for r in ((-46, -199, -61, -172), (-61, -172, -70, -155), (-14, -193, -29, -171), (-29, -171, -45, -147.5), (-1, -186, -11, -170), (-11, -170, -25, -152), (10, -180, 6, -169), (6, -169, -2, -155), (24, -168, 16, -154), (41, -166, 34, -150), (56, -156, 49, -145), (70, -147, 62, -136), (84, -136, 76, -128), (94, -127, 90, -121)): carrow(*r)      # north
carrow(-38, -192, -47, -172, 1); carrow(-47, -172, -59, -144, 1)
for a, b, f in ((388, 401, .8), (372, 385.5, .9), (404.5, 407, .9), (411, 421, .75), (428, 445, .8), (450, 462, .6), (351, 354, .6), (337, 349, .7)):      # single rows on the grass above the service road
    for s in np.arange(a, b, 2.15 if b < 460 else 2.2):
        if rng.random() < f: q = P(s, 48.5 if s > 360 else 49.5); o = out_at(s); PARK.append((q[0], q[2], math.atan2(o[2], o[0]) + (math.pi if rng.random() < .3 else 0)))
for r in ((-44, 159, -37, 219), (-26, 162, -19, 218), (-9, 163, -2, 217), (9, 166, 12.5, 214), (27, 160, 32, 196), (55, 152, 61, 214), (70, 144, 79, 209), (90, 133, 95, 209), (-145, 168, -140, 200), (-130, 165, -125, 214), (-116, 162, -106, 217), (-147, 144, -98, 129), (-147, 159, -90, 143)): carrow(*r)      # south and south-west
for r in ((104, 138, 106, 163), (116, 129, 126, 122), (-141, 127, -120, 120), (-154, 86, -154, 104), (-106.6, -71.4, -102.6, -91.4)): carrow(*r, 1, .85)
carrow(-142, 53, -121, 94); carrow(-144.5, 72, -133, 108, 1); carrow(-133, 104, -127, 107, 2)
PQ = np.array(PARK); keep = shapely.contains(REG.buffer(-3), shapely.points(PQ[:, :2])); PQ = PQ[keep]; Y = ht(PQ[:, :2])
for (x, z, a), y in zip(PQ, Y): car(x, z, a, y + .01)
cu_ = np.array(cu); k.add("fp_cars", np.array(cv), np.repeat(np.stack([(cu_ + .5) / len(CARS), np.full(len(cu_), .5)], 1)[:, None], 3, 1), node="cars"); print(len(PQ), "cars", len(cv), "triangles")

# ------------------------------------------------------------------------------------------ the land model behind: what 1997 did not have comes off, and trees stand where the photo has them
kb = Kit(BASE + "/football_park_backdrop_part1.glb"); inr = lambda c, g=REG.buffer(2): shapely.contains_xy(g, c[:, 0], c[:, 2]); hall = Polygon([(60, 150), (125, 150), (125, 215), (60, 215)])
for n in ("bg_bld_block", "bg_roof_block", "bg_roof_plant"): print(n, kb.drop(n, "", lambda c: shapely.contains_xy(hall, c[:, 0], c[:, 2])))
for n in ("bg_road_kerbs", "bg_road_lines", "bg_cars"): print(n, kb.drop(n, "", lambda c: shapely.contains_xy(REG.buffer(-6), c[:, 0], c[:, 2])))
kb.save(OUT + "/football_park_backdrop_part1.glb")


def far_land(f):
    """The Mount Lofty Ranges, 17 to 27 km east, stand blue over the south-east stand (w_aami, about 2008), and the plain before them is grey-brown: Adelaide Oval's far.py, the same ranges
    and the same two paints. The heights were in the file already; GroundModels.BACKDROP_RANGE now lets the camera see that far."""
    b = bytearray(open(f, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; pr = j["meshes"][next(x for x in j["nodes"] if x.get("name") == "bg_far_terrain")["mesh"]]["primitives"][0]
    def view(i, t, c): a = j["accessors"][i]; assert a["componentType"] == {"<f4": 5126, "<u2": 5123}[t]; return np.frombuffer(b, t, a["count"] * c, o + j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    P_, C = view(pr["attributes"]["POSITION"], "<f4", 3), view(pr["attributes"]["COLOR_0"], "<u2", 4); r = np.log(np.hypot(P_[:, 0], P_[:, 2]) + 1); m = C[:, :3].mean(1) / 65535.; k_ = np.clip(m / np.maximum(np.polyval(np.polyfit(r, m, 2), r), 1e-3), .85, 1.15)
    t = np.clip((P_[:, 1] - 60.) / 140., 0, 1); t = (t * t * (3 - 2 * t))[:, None]; C[:, :3] = np.round((np.array([.050, .051, .052]) * (1 - t) + np.array([.016, .031, .073]) * t) * k_[:, None] * 65535); j["materials"][pr["material"]].update(name="adl_ranges", doubleSided=False)
    h = json.dumps(j, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4); body = bytes(b[20 + n:]); open(f, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(h) + len(body)) + struct.pack("<I4s", len(h), b"JSON") + h + body); print("far land", len(P_), "corners,", int((t > .5).sum()), "of them ranges")


far_land(OUT + "/football_park_backdrop_part1.glb")
tr = np.fromfile(BASE + "/backdrop_trees.bin", "<f4").reshape(-1, 6); tc = np.fromfile(BASE + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3)
pt = shapely.points(tr[:, [0, 2]]); inside = shapely.contains(REG.buffer(1), pt); edge = shapely.distance(pt, REG.exterior); unseen = tr[:, 0] > 132; s_, d_ = SD(tr[:, 0], tr[:, 2])
sw = shapely.contains(Polygon([(-170, 118), (-149, 118), (-149, 225), (-170, 225)]), pt); go = inside & ~(edge < 9) & ~unseen & ~sw | (inside & (d_ < 56)); go |= inside & np.array([done and False for _ in tr])
spare = np.flatnonzero(inside & go & (tr[:, 3] > 6) & (tr[:, 5] < 1.5)); new = []
for i, (x, z, h) in enumerate([(-74, -144, 9), (-70, -140, 8), (-76, -139, 8), (-92, -131, 9), (-96, -126, 8), (-3, -137.5, 6), (13, -133.5, 7), (18, -134, 7), (24, -132, 6.5), (70, -158, 8), (78, -150, 8), (83, -146, 8), (80, -92, 6), (109, 105, 10), (114, 110, 10), (106, 111, 10), (113, 103, 9), (88, 148, 6), (120, 172, 7), (126, 178, 7),
                               (-111, 112, 10), (-106, 115, 9), (-115, 117, 9), (-117, 95, 7), (-116, 101, 7), (-138, 112, 7), (-143, 113, 7), (-155, 111, 7), (-150, 124, 8), (-141, 122, 8), (-70, 153, 5), (-64, 157, 5), (-96, -108, 6), (-46, -117, 0)]):
    if h: j = spare[(i * 37) % len(spare)]; q = tr[j].copy(); q[[0, 2]] = x, z; q[1] = ht([(x, z)])[0] - .1; q[4] *= h / q[3]; q[3] = h; new.append((q, tc[j]))
hid = (inside & ~go); tr[hid, 1] = np.maximum(tr[hid, 1], ht(tr[hid][:, [0, 2]]) - .1)
# past 700 m the land's trees were one sheet of torn triangles, some standing 40 m up out of the skyline: it comes off, and a crown of the game's own stands wherever that sheet lay, clear of streets, houses and water
k2 = Kit(BASE + "/football_park_backdrop_part2.glb"); SH = np.concatenate([p.V[p.keep] for p in k2.find("bg_trees", "")]); LONG = np.linalg.norm(SH - np.roll(SH, 1, 1), axis=2).max(1)
for p in k2.find("bg_trees", ""): p.keep &= np.linalg.norm(p.V - np.roll(p.V, 1, 1), axis=2).max(1) < 14
k2.save(OUT + "/football_park_backdrop_part2.glb"); rf = np.random.default_rng(20); CELL = 5.0; full = np.zeros((900, 900), bool)
for n in ("bg_roads", "bg_roof_house", "bg_roof_block", "bg_bld", "bg_carparks", "bg_pool", "bg_oval", "bg_far_water"):
    for p in kb.find(n, ""):
        w = np.vstack([rf.dirichlet((1, 1, 1), 24), np.eye(3)]); q = np.einsum("kj,njc->nkc", w, p.V[p.keep][:, :, [0, 2]]).reshape(-1, 2); q = q[np.abs(q).max(1) < 2240]; ij = ((q + 2250) / CELL).astype(int); full[ij[:, 0], ij[:, 1]] = True
full |= np.roll(full, 1, 0) | np.roll(full, 1, 1) | np.roll(full, -1, 0) | np.roll(full, -1, 1); GV = np.concatenate([p.V[p.keep].reshape(-1, 3) for p in kb.find("bg_near_ground", "")]); GR = np.full((225, 225), np.nan); ij = ((GV[:, [0, 2]] + 2250) / 20).astype(int).clip(0, 224); GR[ij[:, 0], ij[:, 1]] = GV[:, 1]
SH = SH[LONG < 130]; ar = np.linalg.norm(np.cross(SH[:, 1] - SH[:, 0], SH[:, 2] - SH[:, 0])[:, [1]], axis=1); w = rf.dirichlet((1, 1, 1), 60000); c = np.einsum("nj,njk->nk", w, SH[rf.choice(len(SH), 60000, p=ar / ar.sum())]); FAR_T = {}
for x, _, z in c:
    i, j = int((x + 2250) / CELL), int((z + 2250) / CELL); g = GR[min(int((x + 2250) / 20), 224), min(int((z + 2250) / 20), 224)]; kx = (int(x // 13), int(z // 13))
    if math.hypot(x, z) > 700 and not full[i, j] and g == g and kx not in FAR_T: FAR_T[kx] = (x, g - .1, z)
    if len(FAR_T) >= 6000: break
bank = np.flatnonzero((np.hypot(tr[:, 0], tr[:, 2]) > 500) & (tr[:, 5] < 1.5))
for x, y, z in FAR_T.values(): j = bank[rf.integers(len(bank))]; q = tr[j].copy(); q[:3] = x, y, z; q[3] *= 1.15; q[4] = min(q[4] * 1.4, 9.5); new.append((q, tc[j]))
print("far trees", len(FAR_T))
A_ = np.r_[tr[~go], np.array([q for q, _ in new])].astype("<f4"); C_ = np.r_[tc[~go], np.array([c for _, c in new])].astype("<f4"); A_.tofile(OUT + "/backdrop_trees.bin"); C_.tofile(OUT + "/backdrop_trees_col.bin"); print("trees", len(tr), "->", len(A_))

# ------------------------------------------------------------------------------------------ the benches, and out
def tmpl(parts, marks=()):
    """boxes as the game reads a seat: wound its way, and every face with corners of its own (a hair out), or it rounds the edges off; then the marks, points it does not draw but sits people by"""
    T = np.concatenate([box(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]), [(x1 - x0) / 2, 0, 0], [0, (y1 - y0) / 2, 0], [0, 0, (z1 - z0) / 2]) for x0, x1, y0, y1, z0, z1 in parts]); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None]
    return np.concatenate([(T + n[:, None] * .0004)[:, ::-1]] + [np.tile(np.array(m, float), (1, 3, 1)) for m in marks]).astype("<f4")
bench = tmpl([(-.2505, .2505, .355, .435, -.15, .15)], [(0, 0, 0), (0, .435, -.15), (0, .435, .15), (0, .87, -.2)]); post = tmpl([(-.025, .025, -.01, .355, -.09, .07)])
for f in os.listdir(OUT):
    if f.startswith(("seats_", "seat_tmpl", "legs_", "leg_tmpl")): os.remove(OUT + "/" + f)
bench.tofile(OUT + "/seat_tmpl.bin"); post.tofile(OUT + "/leg_tmpl.bin"); LEG = []
for col, Q in SEATS.items():
    np.concatenate(Q).astype("<f4").tofile(OUT + "/seats_%s.bin" % col); bench.tofile(OUT + "/seat_tmpl_%s.bin" % col)
    for q in Q: n = len(q); LEG.append(q[np.unique(np.round(np.linspace(min(1, n - 1), max(n - 2, 0), max(2, round((n - 2) / 4) + 1))).astype(int))])
np.concatenate(LEG).astype("<f4").tofile(OUT + "/legs_seat_fp_post.bin"); print("posts", sum(map(len, LEG)))
k.save(OUT + "/football_park.glb"); print({c: sum(len(q) for q in v) for c, v in SEATS.items()}, sum(len(q) for v in SEATS.values() for q in v))
