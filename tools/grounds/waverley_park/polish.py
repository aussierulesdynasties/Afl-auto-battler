"""Waverley Park, Melbourne, as it stood in the late 1990s: python polish.py BASE OUT. Writes OUT/waverley_park.glb, OUT/seats_*.bin and OUT/seat_tmpl*.bin. BASE/waverley_park.glb is the model it
replaces: only its fence line and one of its light towers are taken from it. Model metres: x east, y up, z south.

s = metres along the fence of that model, d = metres behind it. Every number is measured: two aerials whose cameras were solved together on the fence, the block joints and the stands
(austadiums.com: the 1996 "Centenary Season" aerial and the late 1990s match aerial), the architects' section "Members Grandstand: Existing" (depths and heights of its decks, legs, masts and roof),
the photo of what still stands of it, the view from the field in the late 1990s (order of the colours, the board in the gap) and the aerial from behind the members (its back walls).
After it, in tools/grounds: face_right.py on the glb."""
import sys, os, json, math, io, struct
import numpy as np, shapely
from PIL import Image
from shapely.geometry import Polygon
sys.path.insert(0, os.environ.get("KIT", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")))
from glbkit import Kit, beam, box, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); TAU = 2 * math.pi

# ------------------------------------------------------------------------------------------ the fence, and P(s, d, y)
k0 = Kit(BASE + "/waverley_park.glb"); _w = k0.find("", "white")[0]; V_ = k0.acc(_w.src["attributes"]["POSITION"]).astype(float) @ _w.M[:3, :3].T + _w.M[:3, 3]
_q = V_[:1100]; _q = _q[np.abs(_q[:, 1]) < .01]; L_ = [_q[0]]
for p in _q[1:]:                                                           # the foot of the old model's fence, point after point
    e = np.hypot(*(p - L_[-1])[[0, 2]])
    if .5 < e < 3.5: L_.append(p)
    elif e >= 3.5: break
L_ = np.array(L_)[:, [0, 2]]; L_ = L_[:-1] if np.hypot(*(L_[-1] - L_[0])) < .5 else L_
def _smooth(A, sig): r = int(sig * 4 + .5); w = np.exp(-.5 * (np.arange(-r, r + 1) / sig) ** 2); w /= w.sum(); return np.stack([np.convolve(np.r_[a[-r:], a, a[:r]], w, "valid") for a in A.T], 1)
_len = lambda A: np.r_[0, np.cumsum(np.hypot(*np.diff(np.r_[A, A[:1]], axis=0).T))]
_l = _len(L_); _g = np.linspace(0, _l[-1], 5200, endpoint=False); _C = np.r_[L_, L_[:1]]; FX = _smooth(np.c_[np.interp(_g, _l, _C[:, 0]), np.interp(_g, _l, _C[:, 1])], 12); SL = _len(FX); PER = SL[-1]
_T = np.roll(FX, -6, 0) - np.roll(FX, 6, 0); _T /= np.linalg.norm(_T, axis=1)[:, None]; NX = np.c_[_T[:, 1], -_T[:, 0]]; NX = NX if (NX * (FX - FX.mean(0))).sum() > 0 else -NX; NX = _smooth(NX, 25); NX /= np.linalg.norm(NX, axis=1)[:, None]
_cl = lambda A: np.r_[A, A[:1]]; _FC, _NC = _cl(FX), _cl(NX)
def P(s, d=0.0, y=0.0):
    s = np.asarray(s, float) % PER; d = np.asarray(d, float); i = lambda A, c: np.interp(s, SL, A[:, c])
    return np.stack(np.broadcast_arrays(i(_FC, 0) + i(_NC, 0) * d, np.asarray(y, float), i(_FC, 1) + i(_NC, 1) * d), -1)
def out_at(s): v = P(s, 1) - P(s); return v / np.linalg.norm(v)
def tan_at(s): v = P(s + .05) - P(s - .05); return v / np.linalg.norm(v)
per = lambda s, d: np.linalg.norm(P(s + .5, d) - P(s - .5, d))              # metres along the ring at d for a metre along the fence
UP = np.array([0, 1.0, 0])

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
W3 = (255,) * 3; Y0 = 8.4                                                  # the ground outside is level with the walkway half way up the bowl (the section)
for n, c, r, x in (("wv_conc", W3, .95, dict(tex=flat((126, 118, 112), 30, 22))), ("wv_step", W3, .96, dict(tex=flat((120, 110, 104), 34, 22, seed=11))), ("wv_wall", W3, .95, dict(tex=flat((96, 88, 84), 26, 18, seed=21))), ("wv_cream", W3, .9, dict(tex=flat((166, 166, 163), 20, 14, seed=25))),
                   ("wv_brick", W3, .95, dict(tex=flat((112, 58, 54), 26, 18, seed=71))), ("wv_white", (182, 180, 176), .75, {}), ("wv_fence", (176, 172, 166), .8, {}), ("wv_dirt", W3, .98, dict(tex=flat((84, 66, 58), 30, 22, seed=31))), ("wv_pink", W3, .98, dict(tex=flat((146, 116, 100), 30, 22, seed=33))),
                   ("wv_asph", W3, .97, dict(tex=flat((104, 98, 100), 26, 22, seed=41))), ("wv_grass", W3, 1.0, dict(tex=flat((88, 97, 51), 40, 26, (2, 5, 11), (40, 128), 51, 512))), ("wv_roof", W3, .7, dict(tex=ribs(.9))), ("wv_roofw", W3, .75, dict(tex=ribs(.94))), ("wv_roofm", W3, .8, dict(tex=ribs(.86))),
                   ("wv_under", (58, 54, 54), .95, dict(tex=ribs(.7))), ("wv_fascia", (70, 42, 41), .8, {}), ("wv_seam", (186, 184, 184), .7, {}), ("wv_steel", (74, 74, 78), .8, {}), ("wv_mast", W3, .9, dict(tex=flat((104, 96, 90), 26, 18, seed=81))), ("wv_pipe", (150, 152, 154), .6, {}),
                   ("wv_tower", (150, 154, 158), .65, {}), ("lamps", (150, 156, 164), .35, {}), ("lampback", (112, 116, 120), .7, {}), ("wv_deck", (128, 130, 132), .85, {}), ("wv_frame", W3, .93, dict(tex=flat((150, 149, 145), 34, 22, seed=91))), ("wv_panel", (204, 205, 204), .7, {}), ("wv_out", W3, .95, dict(tex=flat((78, 74, 73), 24, 18, seed=93))), ("wv_teal", (26, 104, 104), .8, {}), ("wv_wine", (110, 32, 40), .8, {}), ("wv_dark", (28, 28, 31), .95, {}), ("wv_glass", (40, 48, 58), .25, {}), ("wv_pale", (150, 168, 184), .5, {}), ("wv_sky", (120, 142, 156), .8, {}), ("wv_red", (168, 34, 40), .8, {}), ("wv_navy", (34, 42, 74), .8, {}),
                   ("wv_green", (44, 112, 68), .8, {}), ("wv_orange", (206, 96, 40), .8, {}), ("wv_blue", (40, 84, 142), .8, {}), ("screen", (18, 20, 22), .5, {})): k.paint(n, c, r, **x)
k.j["materials"][[m["name"] for m in k.j["materials"]].index("wv_roof")]["pbrMetallicRoughness"]["baseColorFactor"] = [.135, .143, .165, 1]; k.j["materials"][[m["name"] for m in k.j["materials"]].index("wv_roofw")]["pbrMetallicRoughness"]["baseColorFactor"] = [.215, .212, .218, 1]; k.j["materials"][[m["name"] for m in k.j["materials"]].index("wv_roofm")]["pbrMetallicRoughness"]["baseColorFactor"] = [.17, .162, .164, 1]
TILE = dict(wv_conc=4.0, wv_step=3.0, wv_wall=3.5, wv_cream=5.0, wv_frame=4.0, wv_out=4.0, wv_brick=3.0, wv_dirt=9.0, wv_pink=9.0, wv_asph=9.0, wv_grass=26.0, wv_roof=6.0, wv_roofw=6.0, wv_roofm=7.0, wv_under=4.0, wv_mast=3.0)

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
def bar(mat, a, b, w, h=None, node="steel"): k.add(mat, beam(np.asarray(a, float), np.asarray(b, float), w, h), node=node)
def pole(mat, a, b, r, r2=None, n=8, node="steel"): k.add(mat, tube(np.asarray(a, float), np.asarray(b, float), r, r2, n), node=node)
def rail(P_, h=1.0, mat="wv_pipe", post=1.5, w=.05, bars=(1.0, .5)):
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
def prism(mat, s0, s1, O, node="bowl", skip=()):
    """a solid across the ring from s0 to s1 whose outline is O [(d, y)], in any order round it; skip: edges left open"""
    O = np.array(O, float); A = ((np.roll(O, -1, 0)[:, 0] - O[:, 0]) * (np.roll(O, -1, 0)[:, 1] + O[:, 1])).sum(); s0, s1 = min(s0, s1), max(s0, s1); cross(mat, s0, [tuple(q) for q in O], -1, node); cross(mat, s1, [tuple(q) for q in O], 1, node); m = (s0 + s1) / 2; T = TILE.get(mat, 3.0)
    for i in range(len(O)):
        if i in skip: continue
        (d0, y0), (d1, y1) = O[i], O[(i + 1) % len(O)]; L = math.hypot(d1 - d0, y1 - y0)
        if L < 1e-6: continue
        nd, ny = np.array([-(y1 - y0), d1 - d0]) / L * (1 if A > 0 else -1); a, c = P(np.array([s0, s1]), d0, y0), P(np.array([s0, s1]), d1, y1); r = (out_at(m) * nd + UP * ny)[None]; w = per(m, d0) * (s1 - s0) / T; quads(mat, a[:1], a[1:], c[1:], c[:1], r, (np.array([[0, 0]]), np.array([[w, 0]]), np.array([[w, L / T]]), np.array([[0, L / T]])), node)
def balus(P_, h=1.0, gap=.32, node="steel"):
    """an open balustrade: rails at the top and foot, thin uprights between them"""
    P_ = [np.asarray(p, float) for p in P_]
    for a, c in zip(P_, P_[1:]):
        L = np.linalg.norm(c - a); n = max(1, round(L / 1.6)); bar("wv_pipe", a + UP * h, c + UP * h, .07, node=node); bar("wv_pipe", a + UP * .16, c + UP * .16, .05, node=node)
        for i in range(n + 1): q = a + (c - a) * i / n; bar("wv_pipe", q, q + UP * h, .07, node=node)
        m = max(1, round(L / gap)); r = (c - a) / L * .014
        for i in range(m): q = a + (c - a) * (i + .5) / m; V = np.array([q - r + UP * .16, q + r + UP * .16, q + r + UP * h, q - r + UP * h]); k.add("wv_pipe", np.array([[V[0], V[1], V[2]], [V[0], V[2], V[3]], [V[2], V[1], V[0]], [V[3], V[2], V[0]]]), node=node)
def inn(m, H, g=0.0): return any(a - g < m < b + g for a, b in H)
def runs(c, ok):
    """the stretches of the cuts c whose middles pass"""
    r, q = [], None
    for a, b in zip(c, c[1:]):
        if ok((a + b) / 2): q = [a, b] if q is None else q + [b]
        elif q: r.append(np.array(q)); q = None
    return r + ([np.array(q)] if q else [])
def halfstep(a, b, d, t, y, r, node="bowl"):
    """a step of half the rise on the back half of an aisle's tread"""
    strip("wv_step", [a, b], d + t / 2, y, d + t / 2, y + r / 2, "i", node); strip("wv_step", [a, b], d + t / 2, y + r / 2, d + t, y + r / 2, "u", node); [cross("wv_step", x, [(d + t / 2, y), (d + t, y), (d + t, y + r / 2), (d + t / 2, y + r / 2)], g, node) for x, g in ((a, -1), (b, 1))]

# ------------------------------------------------------------------------------------------ the lower bank: the blocks' joints are the aisles, their colours those of the 1996 aerial
BL = [(-0.6, 6, "rust"), (6, 13, "rust"), (13, 20.5, "rust"), (20.5, 27.5, "yellow"), (27.5, 35.5, "green"), (35.5, 42.5, "red"), (42.5, 49.5, "blue"), (49.5, 58.5, "yellow"), (58.5, 65.5, "red"), (65.5, 73.5, "sage"), (73.5, 79.5, "yellow"), (79.5, 88, "blue"), (93, 101.5, "blue"), (101.5, 108.5, "yellow"),
      (108.5, 116.5, "red"), (116.5, 123.5, "red"), (123.5, 132, "red"), (132, 139.5, "blue"), (139.5, 147.5, "green"), (147.5, 156.5, "yellow"), (156.5, 164.5, "maroon"), (164.5, 171.5, "maroon"), (171.5, 180, "green"), (180, 188, "maroon"), (188, 197, "maroon"), (197, 204.5, "yellow"), (204.5, 214.5, "green"),
      (214.5, 222.5, "blue"), (222.5, 232, "red"), (232, 242.5, "yellow"), (242.5, 251.5, "green"), (251.5, 259.5, "blue"), (259.5, 267, "rose"), (267, 275, "rose"), (275, 281.5, "rose"), (281.5, 289, "yellow"), (289, 296.5, "green"), (296.5, 304, "rose"), (304, 310.5, "blue"), (310.5, 318, "yellow"),
      (318, 324, "red"), (324, 331, "green"), (331, 338, "blue"), (338, 344, "yellow"), (344, 350, "red"), (350, 357, "green"), (357, 364, "blue"), (364, 370.5, "yellow"), (370.5, 378, "rust"), (378, 386.5, "rust"), (386.5, 390.5, "rust"), (390.5, 397, "dkgreen"), (397, 403, "dkgreen"),
      (403, 412.5, "maroon"), (412.5, 420.5, "yellow"), (420.5, 430, "maroon"), (430, 438.5, "dkgreen"), (438.5, 447.5, "dkgreen"), (447.5, 456.5, "navy"), (456.5, 465.5, "white"), (465.5, 475.5, "red"), (475.5, 484, "dkgreen"), (484, 492, "dkgreen"), (492, 500, "dkgreen"), (500, 510, "dkgreen"), (510, PER - .6, "dkgreen")]
RACE = (88.0, 93.0); S0, S1 = RACE[1], RACE[0] + PER; un = lambda a: a + PER if a < S0 - 1e-6 else a
AIS = sorted({round(un(b), 4) for a, b, c in BL if b != RACE[0]}); HW = .5; AH = [(a - HW, a + HW) for a in AIS]
PITS = [(415.0, 418.0), (459.6, 462.6)]; PD = 8.6                            # the two way-ins cut in the rows in front of the members (1996 aerial): from the fence to a door under the ninth row or so
SC = cuts(S0, S1, [x for h in AH + PITS for x in h] + [x + g for a, b in PITS for x, g in ((a, -.2), (b, .2))], 2.8)
NL, TL, D0, YF = 25, .712, .8, .25; yl = lambda d: float(np.interp(d, [.8, 5, 10, 15, 18.6], [.25, 1.25, 2.6, 4.25, 5.5])); CX, CY, NH, TH, RH = 18.6, 5.5, 8, .7, .32
ROW = [(D0 + TL * i, TL, yl(D0 + TL * i)) for i in range(NL)] + [(CX, 1.2, CY)] + [(CX + 1.2 + TH * i, TH, CY + RH * (i + 1)) for i in range(NH)]; WD, WY, WB = 25.4, 8.3, 27.9
BOX = [(437.85 + 4.75 * i, 441.95 + 4.75 * i) for i in range(5)]; BXD = 23.3     # the five boxes at the head of the rows before the members' stand
FF = (.19, .27)                                                              # its two faces: the club boards of the match stand a metre inside the laid-on ellipse and their tops lean 12 cm back; at one goal that ellipse is 1 cm behind the line of the wall, so the wall gives 19 cm
strip("wv_fence", cuts(0, PER, (), 2.6), FF[0], -.6, FF[0], 1.15, "i"); strip("wv_fence", cuts(0, PER, (), 2.6), FF[1], -.6, FF[1], 1.15, "o"); strip("wv_fence", cuts(0, PER, (), 2.6), FF[0], 1.15, FF[1], 1.15, "u")
STRIPES = [458.6, 460.9, 463.2]
for i, (d, t, y) in enumerate(ROW):
    y0 = ROW[i - 1][2] if i else -.1; d0 = .1 if i == 0 else d; top_ = (ROW[i + 1][2] if i + 1 < len(ROW) else WY) - y; pit = lambda m, g=.2: d < PD - .05 and inn(m, PITS, g)
    for s in runs(SC, lambda m: not pit(m, 0)): (i and strip("wv_step", s, d, y0, d, y, "i")); strip("wv_step" if t < 1 else "wv_conc", s, d0, y, d + t, y, "u")
    if t < 1 and top_ > .2:
        for a, b in AH: (not pit((a + b) / 2)) and halfstep(a, b, d, t, y, top_)
    if t > 1: continue
    for a, b, c in BL:
        a, b = un(a), un(b); a, b = (a + (.35 if a == S0 else HW), b - (.35 if b == S1 else HW)); cut = [(p - .3, q + .3) for p, q in PITS] if d < PD + .1 else []; cut += [(BOX[0][0] - .1, BOX[-1][1] + .1)] if d + t > BXD + .05 else []
        for u, v in between(a, b, cut):
            if c == "white" and i > NL:
                bl = [(x - .42, x + .42) for x in STRIPES]
                for p, q in between(u, v, bl): plant("seat_wv_white", p, q, d + t, y, ends=0)
                for p, q in bl: plant("seat_wv_navy", max(p, u), min(q, v), d + t, y, ends=0)
            else: plant("seat_wv_" + c, u, v, d + t, y)
strip("wv_step", SC, WD, ROW[-1][2], WD, WY, "i"); strip("wv_conc", SC, WD, WY, WB, WY, "u"); strip("wv_conc", [RACE[0], RACE[1]], 24.85, WY, WB, WY, "u")
tr = lambda d: next((y for a, t, y in reversed(ROW) if d >= a - 1e-6), .25)
# the players' race: a brick pit from the fence to the walkway, a door in its back wall
FR = [(.1, 1.2), (5, 2.3), (10, 3.65), (15, 5.3), (19.8, 6.75), (25.0, 9.35), (25.0, -.1), (.1, -.1)]
for a, b in ((RACE[0] - .02, RACE[0] + .25), (RACE[1] - .25, RACE[1] + .02)): rwall("wv_brick", a, b, FR, "wv_conc", n=5)
r_ = [RACE[0] + .25, RACE[1] - .25]; dr = (90.9, 92.2); strip("wv_pink", [r_[0], dr[0], dr[1], r_[1]], .1, .03, 24.6, .03, "u")
for a, b, u, v in ((r_[0], dr[0], 0, 9.35), (dr[1], r_[1], 0, 9.35), (dr[0], dr[1], 2.2, 9.35)): strip("wv_brick", [a, b], 24.6, u, 24.6, v, "i")
strip("wv_brick", r_, 24.85, WY, 24.85, 9.35, "o"); strip("wv_conc", r_, 24.6, 9.35, 24.85, 9.35, "u")
def door(a, b, d, y, h=2.2, mat="wv_brick", deep=.45, node="bowl"):
    """a doorway: its sides and head go in, the doors stand at the back of it"""
    strip("wv_dark", [a, b], d + deep, y, d + deep, y + h, "i", node); strip(mat, [a, b], d, y + h, d + deep, y + h, "n", node); strip("wv_conc", [a, b], d, y, d + deep, y, "u", node); [cross(mat, x, [(d, y), (d + deep, y), (d + deep, y + h), (d, y + h)], g, node) for x, g in ((a, 1), (b, -1))]
    m = (a + b) / 2; w = .012 * per(m, d) ; strip("wv_steel", [m - .02, m + .02], d + deep - .03, y, d + deep - .03, y + h, "i", node)
door(dr[0], dr[1], 24.6, .03)
for a, b in PITS:
    e = PD; h = tr(e + .01); strip("wv_conc", [a, b], .1, .03, e, .03, "u"); m = (a + b) / 2; w = .55
    for u, v, y0, y1 in ((a, m - w, 0, h + .95), (m + w, b, 0, h + .95), (m - w, m + w, 2.0, h + .95)): strip("wv_cream", [u, v], e, y0, e, y1, "i")
    strip("wv_cream", [a, b], e + .15, h, e + .15, h + .95, "o"); strip("wv_conc", [a, b], e, h + .95, e + .15, h + .95, "u"); door(m - w, m + w, e, .03, 2.0, "wv_cream")
    for x, x2 in ((a - .2, a), (b, b + .2)): rwall("wv_cream", x, x2, [(.1, 1.2), (5, 2.25), (e + .15, h + .95), (e + .15, -.1), (.1, -.1)], "wv_conc", n=2)

# ------------------------------------------------------------------------------------------ the upper terrace behind the walkway, its ways through to the concourse, its back wall
UA, UB_ = .4 , 400.3; UD, UT, UR, UN, UY = 28.2, .75, .26, 15, 8.72; UE = UD + UT * UN; YE = UY + UR * (UN - 1); BW = YE + 1.05; BT = .25
POLE = [(122, 236)]; KIOSK = [(134, 145.6, "wv_blue"), (160.5, 170.5, "wv_orange"), (187, 197, "wv_blue"), (208, 219.5, "wv_orange"), (233, 238.3, "wv_blue")]; STAIR = [122.0, 148.0, 175.0, 200.5, 226.0, 252.0]      # behind it on the south-east side (1996 aerial)
UAI = [b for a, b, c in BL if UA + 1.5 < b < UB_ - 1.5 and b != RACE[0]] + [90.5]; UAI = sorted(UAI); UH = [(a - .42, a + .42) for a in UAI]
VS = (282.0, 296.0)                                                        # the terrace's upper half is left out where the board stands (1996 aerial)
SLOT = []
for i, (a, b, c) in enumerate(BL):
    m = (a + b) / 2
    if b < UB_ - 2 and a > UA and (i % 2 == 0 and i != 36 or i == 37) and not any(p - 1.6 < m < q + 1.6 for p, q, _ in KIOSK) and not any(p - 1.6 < m < p + 7.2 for p in STAIR): SLOT.append((m - .85, m + .85))
UC = cuts(UA, UB_, [x for h in UH + SLOT + [VS] for x in h] + [x + g for a, b in SLOT for x, g in ((a, -.2), (b, .2))], 2.8); TJ, TC = [UA, 6, 20.5, 266.5, 313.5, 370.5, 386.5, UB_], ["dkgreen", "rust", "timber", "dusk", "timber", "rust", "dkgreen"]      # the terrace's benches: green and rust beside the members, bleached in the gap, bare timber elsewhere (1996 aerial)
NS = 8; HD = UD + UT * NS; SY = UY + UR * NS - .3
for s in runs(UC, lambda m: not inn(m, SLOT, .2) and not inn(m, UH)): strip("wv_white", s, WB, WY, WB, 9.4, "i"); strip("wv_white", s, WB, 9.4, WB + .2, 9.4, "u"); strip("wv_wall", s, WB + .2, UY, WB + .2, 9.4, "o")
for a, b in UH:
    for q, d in enumerate((WB, WB + .3)): y = WY + (UY - WY) * (q + 1) / 3; strip("wv_step", [a, b], d, y - .14, d, y, "i"); strip("wv_step", [a, b], d, y, d + .3, y, "u")
    strip("wv_step", [a, b], WB + .6, UY - .14, WB + .6, UY, "i"); [cross("wv_white", x, [(WB, WY), (WB + .2, WY), (WB + .2, 9.4), (WB, 9.4)], g) for x, g in ((a, 1), (b, -1))]; [cross("wv_step", x, [(WB + .2, WY), (WB + .6, WY), (WB + .6, UY), (WB + .2, UY)], g) for x, g in ((a, 1), (b, -1))]
for i in range(UN):
    d, y = UD + UT * i, UY + UR * i; ok = lambda m: not (i < NS and inn(m, SLOT)) and not (i >= NS and inn(m, [VS]))
    for s in runs(UC, ok): (i and strip("wv_step", s, d, y - UR, d, y, "i")); [strip("wv_step", q, d if i else (WB + .6 if aisle else WB + .2), y, d + UT, y, "u") for aisle in (0, 1) for q in runs(s, lambda m: inn(m, UH) == bool(aisle))]
    if i < UN - 1: [halfstep(a, b, d, UT, y, UR) for a, b in UH if ok((a + b) / 2) and not (i == NS - 1 and inn((a + b) / 2, [VS]))]
    for a, b in between(UA + .35, UB_ - .35, UH + ([(p - .3, q + .3) for p, q in SLOT] if i <= NS else []) + ([(VS[0] - .4, VS[1] + .4)] if i >= NS else [])):
        for p, q in [(max(a, u), min(b, v)) for u, v in zip(TJ, TJ[1:])]: (q - p > .8) and plant("seat_wv_" + TC[int(np.searchsorted(TJ, (p + q) / 2)) - 1], p, q, d + UT, y)
for a, b in SLOT:
    strip("wv_conc", [a, b], WB, WY + .01, UE + BT, WY + .01, "u"); strip("wv_wall", [a, b], HD, SY, HD, HD * 0 + UY + UR * NS + .95, "i"); strip("wv_conc", [a, b], HD, UY + UR * NS + .95, HD + .15, UY + UR * NS + .95, "u"); strip("wv_wall", [a, b], HD + .15, UY + UR * NS, HD + .15, UY + UR * NS + .95, "o"); strip("wv_wall", [a, b], HD, SY, UE + BT, SY, "n")
    for x, x2 in ((a - .2, a), (b, b + .2)): rwall("wv_wall", x, x2, [(WB, 9.4), (UD + UT, 9.75), (HD + .15, UY + UR * NS + .95), (HD + .15, SY), (UE + BT, SY), (UE + BT, WY - .1), (WB, WY - .1)], "wv_white", n=2)
e = UY + UR * NS; strip("wv_conc", cuts(*VS), HD, WY + .01, UE + BT, WY + .01, "u"); strip("wv_wall", cuts(*VS), HD + .15, WY, HD + .15, e + .8, "o"); strip("wv_wall", cuts(*VS), HD, e - UR, HD, e + .8, "i"); strip("wv_conc", cuts(*VS), HD, e + .8, HD + .15, e + .8, "u")
for x, x2 in ((VS[0] - .2, VS[0]), (VS[1], VS[1] + .2)): rwall("wv_wall", x, x2, [(HD, e + .8), (HD + .15, e + .8), (UE, YE + 1.0), (UE + BT, YE + 1.0), (UE + BT, WY - .1), (HD, WY - .1)], "wv_conc", n=3)
SDR = []                                                                   # where the outside stairs come through the back wall
for x in STAIR: q = per(x + 3, 40.7); SDR.append((x + 6.2 / q + .1, x + 7.5 / q + .1))
DOOR = [(m - w / per(m, 39.7) / 2, m + w / per(m, 39.7) / 2, c) for m, w, c in ((155.0, 1.3, "wv_panel"), (156.8, 1.3, "wv_dark"), (158.7, 1.3, "wv_dark"), (171.8, 1.3, "wv_dark"), (183.3, 3.0, "wv_wine"), (185.4, 1.6, "wv_teal"), (204.0, 1.3, "wv_panel"), (205.6, 1.3, "wv_dark"), (220.3, 1.3, "wv_dark"), (242.6, 1.5, "wv_dark"))]; DH = 2.35      # the doorways in it and their colours (1996 aerial)
WC = cuts(UA, UB_, [x for h in SLOT + SDR + [VS] + [q[:2] for q in DOOR] for x in h], 3.3)
for s in runs(WC, lambda m: not inn(m, SLOT + [VS]) and not inn(m, SDR)): strip("wv_wall", s, UE, YE, UE, BW, "i"); strip("wv_out", s, UE + BT, Y0 + DH, UE + BT, BW, "o"); strip("wv_conc", s, UE, BW, UE + BT, BW, "u"); [strip("wv_out", q, UE + BT, Y0 - .3, UE + BT, Y0 + DH, "o") for q in runs(s, lambda m: not inn(m, [q[:2] for q in DOOR]))]
for a, b, m in DOOR:
    f, r = UE + BT, UE + BT - .4; strip(m, [a, b], r, Y0, r, Y0 + DH, "o"); strip("wv_out", [a, b], r, Y0 + DH, f, Y0 + DH, "n"); strip("wv_conc", [a, b], r, Y0 + .01, f, Y0 + .01, "u"); [cross("wv_out", x, [(r, Y0), (f, Y0), (f, Y0 + DH), (r, Y0 + DH)], g) for x, g in ((a, 1), (b, -1))]
    for u, v, y0, y1 in ((a - .1, a, 0, DH + .12), (b, b + .1, 0, DH + .12), (a, b, DH, DH + .12)): strip("wv_panel", [u, v], f + .03, Y0 + y0, f + .03, Y0 + y1, "o")
for a, b in SLOT: strip("wv_wall", [a, b], UE, YE, UE, BW, "i"); strip("wv_out", [a, b], UE + BT, SY, UE + BT, BW, "o"); strip("wv_conc", [a, b], UE, BW, UE + BT, BW, "u")
for a, b in SDR: strip("wv_out", [a, b], UE + BT, Y0 - .3, UE + BT, YE, "o"); strip("wv_conc", [a, b], UE, YE, UE + BT, YE, "u"); [cross("wv_wall", x, [(UE, YE), (UE + BT, YE), (UE + BT, BW), (UE, BW)], g) for x, g in ((a, 1), (b, -1))]
for x, g in ((UA, 1), (UB_, -1)): O = [(WB, 9.4)] + [(UD + UT * i + h, UY + UR * i + 1.0) for i in range(UN) for h in (0, UT)] + [(UE + BT, WY - .1), (WB, WY - .1)]; w = .25 * g; rwall("wv_wall", min(x, x + w), max(x, x + w), O, "wv_white", n=len(O) - 3)
# the stairs up the outside, and the stalls between them, plain
for x, (sa, sb) in zip(STAIR, SDR):
    q = per(x + 3, 40.7); n = 22; h = (YE - Y0) / n; t = .28 / q; a_, b_ = UE + BT + .05, UE + BT + 1.65
    for i in range(n - 1): block("wv_frame", x + t * i, x + t * (i + 1) + .02, a_, b_, Y0 + h * (i + 1) - .09, Y0 + h * (i + 1), bottom=True)
    e = x + t * (n - 1); block("wv_frame", e, sb + .15, UE + BT, b_, YE - .2, YE, bottom=True)
    for d in (a_ + .03, b_ - .03): bar("wv_frame", P(x, d, Y0 + .02), P(e, d, YE - .16), .07, .26)
    for d in (b_ - .06,): rail([P(x + t * .5, d, Y0 + h), P(e, d, YE), P(sb + .1, d, YE)], 1.0); rail([P(sb + .1, d, YE), P(sb + .1, a_, YE)], 1.0)
    for u in (e + .15, sb - .05): bar("wv_steel", P(u, b_ - .1, Y0), P(u, b_ - .1, YE - .16), .14)
strip("wv_wine", cuts(118.2, 121.8), UE + BT + .08, Y0 + .5, UE + BT + .08, Y0 + 3.0, "o"); strip("wv_wine", cuts(118.2, 121.8), UE + BT, Y0 + 3.0, UE + BT + .08, Y0 + 3.0, "u")
for a, b, m in KIOSK[:-1] + [(230.3, 240.7, "wv_blue")]:
    s = cuts(a, b, step=3); f, g = UE + BT + 1.5, UE + BT
    strip(m, s, f, Y0, f, Y0 + 1.05, "o"); strip("wv_white", s, f - .4, Y0 + 1.05, f + .1, Y0 + 1.05, "u"); strip("wv_dark", s, f - .7, Y0 + 1.05, f - .7, Y0 + 2.3, "o"); strip(m, s, f, Y0 + 2.3, f, Y0 + 3.1, "o"); strip("wv_under", s, f - .7, Y0 + 2.3, f, Y0 + 2.3, "n"); strip("wv_under", s, g, Y0 + 3.1, f, Y0 + 3.1, "u")
    for x, sg in ((a, -1), (b, 1)): cross(m, x, [(g, Y0), (f, Y0), (f, Y0 + 3.1), (g, Y0 + 3.1)], sg)
    for u, v in ([(a + (b - a) * q, a + (b - a) * (q + .17)) for q in (.12, .52)] if m == "wv_blue" else []): block("wv_teal", u, v, f, f + .07, Y0 + 1.15, Y0 + 2.75, bottom=True)
    for x in np.linspace(a, b, max(2, round((b - a) / 2.6)) + 1): bar(m, P(x, f - .08, Y0 + 1.05), P(x, f - .08, Y0 + 2.3), .14)

# ------------------------------------------------------------------------------------------ the ring roof: ten metres deep all the way, open only at the board
RI_, RO, ryi, ryo = 32.0, 42.0, 16.0, 16.5; FY = 14.25; ry = lambda d: ryi + (ryo - ryi) * (d - RI_) / (RO - RI_)
for R0, R1 in ((UA, 266.5), (313.5, UB_)):
    for a, b, m in ((R0, min(R1, 142), "wv_roof"), (max(R0, 142), min(R1, 234), "wv_roofw"), (max(R0, 234), R1, "wv_roof")):
        if b - a > .5: strip(m, cuts(a, b), RI_, ry(RI_), RO, ry(RO), "u", "ringroof")
    s = cuts(R0, R1); strip("wv_under", s, RI_, ry(RI_) - .16, RO, ry(RO) - .16, "n", "ringroof"); strip("wv_steel", s, RI_, ry(RI_) - .5, RI_, ry(RI_) + .04, "i", "ringroof"); strip("wv_steel", s, RI_ + .08, ry(RI_) - .5, RI_ + .08, ry(RI_) - .1, "o", "ringroof"); strip("wv_steel", s, RI_, ry(RI_) - .5, RI_ + .08, ry(RI_) - .5, "n", "ringroof")
    strip("wv_fascia", s, RO, FY, RO, ry(RO) + .06, "o", "ringroof"); strip("wv_under", s, RO - .1, FY, RO - .1, ry(RO), "i", "ringroof"); strip("wv_under", s, RO - .1, FY, RO, FY, "n", "ringroof"); strip("wv_under", s, UE + BT, BW - .02, UE + BT, ry(UE) - .1, "i", "ringroof"); strip("wv_under", s, UE + BT, BW - .02, UE + BT, ry(UE) - .1, "o", "ringroof"); strip("wv_seam", s, RO - .35, ry(RO) + .06, RO, ry(RO) + .06, "u", "ringroof")
    for d in (34.2, 36.6, 38.6): strip("wv_steel", cuts(R0, R1, step=5), d, ry(d) - .36, d, ry(d) - .16, "i", "ringroof")
    n = round((R1 - R0) / 5.6)
    for i, x in enumerate(np.linspace(R0 + .25, R1 - .25, n + 1)):
        bar("wv_seam", P(x, RI_ + .1, ry(RI_) + .05), P(x, RO - .2, ry(RO) + .05), .22, .09)
        for a, b in SLOT + SDR: x = (a - .3 if x < (a + b) / 2 else b + .3) if a - .3 < x < b + .3 else x
        p = UE + BT / 2; bar("wv_steel", P(x, p, BW - .05), P(x, p, ry(p) - .3), .28); bar("wv_steel", P(x, RI_ + .1, ry(RI_) - .3), P(x, 36, ry(36) - .42), .16, .3); bar("wv_steel", P(x, 36, ry(36) - .42), P(x, RO - .15, ry(RO) - .52), .16, .62); bar("wv_steel", P(x, p, 14.75), P(x, 36.2, ry(36) - .6), .16); x = min(max(x, UA + .3), UB_ - .3); bar("wv_pipe", P(x, RO - .3, Y0 - .1), P(x, RO - .3, ry(RO) - .3), .17); inn(x, POLE) and i % 2 == 0 and bar("wv_pipe", P(x, RO + .06, FY + .2), P(x, RO + .06, 21.6), .09)
    for x, g in ((R0, -1), (R1, 1)): cross("wv_seam", x, [(RI_, ry(RI_) - .5), (36, ry(36) - .7), (RO, ry(RO) - .7), (RO, ry(RO) + .1), (RI_, ry(RI_) + .1)], g, "ringroof")

# ------------------------------------------------------------------------------------------ the members' stand: seventeen frames, two seat decks and a third over them, a roof hung from the masts (the section)
M0, M1 = 405.5, 513.4; MS = np.linspace(M0, M1, 17); BAY = MS[1] - MS[0]; mid = (MS[:-1] + MS[1:]) / 2; N_ = "members"; aend = lambda h: [(max(x, M0 + h) - h, min(x, M1 - h) + h) for x in [M0 + h, *MS[1:-1], M1 - h]]
def deck(d0, y0, t, r, n, H, V, seats, s0=M0, s1=M1, vn=0, e=.3, hs=True, cuts_=()):
    """n rows from d0, y0; H aisles, V openings through the first vn rows"""
    c = cuts(s0, s1, [x for h in list(H) + list(V) + list(cuts_) for x in h], 3.0)
    for i in range(n):
        d, y = d0 + t * i, y0 + r * i
        for s in runs(c, lambda m: not (i < vn and inn(m, V))): (i and strip("wv_step", s, d, y - r, d, y, "i", N_)); strip("wv_step", s, d, y, d + t, y, "u", N_)
        for a, b in H: (i < n - 1 and not (i < vn and inn((a + b) / 2, V))) and halfstep(a, b, d, t, y, r, N_)
        for a, b in between(s0 + e, s1 - e, list(H) + ([(p - .2, q + .2) for p, q in V] if i <= vn else []) + list(cuts_)): seats and plant(seats, a, b, d + t, y)
    return c
# the lowest deck, solid down to the walkway, green benches; the hooded ways in between every second pair of frames
LA, LB = 404.6, 514.3; LD, LT, LR, LN, LY = 28.1, .76, .36, 14, 8.85; LE = LD + LT * LN; LF = LY + LR * (LN - 1) + .36; HL = [(x - .42, x + .42) for x in [LA + .8, *MS[1:-1], LB - .8]]; VL = [(x - .72, x + .72) for x in mid[1::2]]; NV = 6; VD = LD + LT * NV
c = deck(LD, LY, LT, LR, LN, HL, VL, "seat_wv_dkgreen", LA, LB, NV)
for s in runs(c, lambda m: not inn(m, HL) and not inn(m, VL)): strip("wv_cream", s, WB, WY, WB, 9.85, "i", N_); strip("wv_cream", s, WB, 9.85, LD, 9.85, "u", N_); strip("wv_wall", s, LD, LY, LD, 9.85, "o", N_)
for a, b in HL:
    for q in range(3): d = WB - .6 + .3 * q; y = WY + (LY - WY) * (q + 1) / 3; block("wv_step", a, b, d, WB + .01 if q < 2 else LD, WY, y, N_)
    [cross("wv_cream", x, [(WB, WY), (LD, WY), (LD, 9.85), (WB, 9.85)], g, N_) for x, g in ((a, 1), (b, -1))]
for a, b in VL:
    h = LY + LR * NV; strip("wv_conc", [a, b], WB, WY + .01, 43, WY + .01, "u", N_); strip("wv_wall", [a, b], WB - .15, h - .28, 43, h - .28, "n", N_); block("wv_white", a - .25, b + .25, WB - .2, VD, h - .28, h, N_, step=9)
    for x, x2 in ((a - .2, a), (b, b + .2)): rwall("wv_wall", x, x2, [(WB, h - .28), (VD, h - .28), (43, h - .28), (43, WY - .1), (WB, WY - .1)], None, N_, n=2)
    strip("wv_dark", [a, b], 43, WY, 43, h, "i", N_); rail([P(a - .2, VD - .05, h), P(b + .2, VD - .05, h)], 1.0)
strip("wv_step", c, LE, LF - .36, LE, LF, "i", N_); strip("wv_conc", c, LE, LF, 43, LF, "u", N_)
for s in ([433.2, 440, 447, 454, 461, 467.0],): block("wv_sky", s[0], s[-1], LE + .12, LE + .27, LF, LF + 1.0, N_)       # the long pale blue wall at the head of it (1996 aerial)
wins = [(x - 2.2, x + 2.2) for x in mid]; wc = cuts(M0, M1, [q for w in wins for q in w]); g_ = lambda m: inn(m, wins)
def backwall(d, y0, y1, w0, w1, mat, deep=.35):
    """a wall with a long window in every bay"""
    strip(mat, wc, d, y0, d, w0, "i", N_); strip(mat, wc, d, w1, d, y1, "i", N_)
    for s in runs(wc, lambda m: not g_(m)): strip(mat, s, d, w0, d, w1, "i", N_)
    for a, b in wins: strip("wv_glass", [a, (a + b) / 2, b], d + deep, w0, d + deep, w1, "i", N_); strip(mat, [a, b], d, w0, d + deep, w0, "u", N_); strip(mat, [a, b], d, w1, d + deep, w1, "n", N_); [cross(mat, x, [(d, w0), (d + deep, w0), (d + deep, w1), (d, w1)], g, N_) for x, g in ((a, 1), (b, -1))]; [bar("wv_white", P(x, d + deep - .05, w0), P(x, d + deep - .05, w1), .09) for x in np.linspace(a, b, 5)[1:-1]]
backwall(43, LF, 18.0, LF + .9, LF + 2.7, "wv_wall")
# the second deck
SD, ST_, SR, SN, SY_ = 33.6, .8, .34, 7, 16.2; SE = SD + ST_ * SN; SF = SY_ + SR * (SN - 1) + .32; HS = aend(.4); GB = (408.6, 440.0)
c = deck(SD, SY_, ST_, SR, SN, HS, [], "seat_wv_timber", cuts_=[GB])
strip("wv_white", c, SD - .2, 15.7, SD - .2, 17.2, "i", N_); strip("wv_white", c, SD - .2, 17.2, SD, 17.2, "u", N_); strip("wv_cream", c, SD, SY_, SD, 17.2, "o", N_); strip("wv_step", c, SE, SF - .32, SE, SF, "i", N_); strip("wv_conc", c, SE, SF, 42.6, SF, "u", N_); strip("wv_under", c, SD - .2, 15.7, SE, SF - .65, "n", N_); strip("wv_under", c, SE, SF - .65, 43, SF - .65, "n", N_)
backwall(42.6, SF, 23.6, SF + .9, SF + 2.7, "wv_wall")
s = cuts(*GB, step=3); strip("wv_glass", s, SD - .1, 17.2, SD - .1, 20.1, "i", N_); strip("wv_pale", s, SD - .25, 20.1, SD - .25, 20.45, "i", N_); strip("wv_pale", s, SD - .25, 20.45, 40.2, 20.45, "u", N_); strip("wv_under", s, SD - .25, 20.1, 40.2, 20.1, "n", N_); strip("wv_pale", s, 40.2, SF, 40.2, 20.45, "o", N_); strip("wv_pale", s, SD - .16, 18.0, SD - .16, 18.12, "i", N_)       # the glazed rooms on it at its northern end
for x, g in ((GB[0], -1), (GB[1], 1)): cross("wv_pale", x, [(SD - .25, 17.2), (SD, 17.0), (SE, SF), (40.2, SF), (40.2, 20.45), (SD - .25, 20.45)], g, N_)
for x in np.linspace(GB[0] + .1, GB[1] - .1, 17): bar("wv_pale", P(x, SD - .16, 17.2), P(x, SD - .16, 20.1), .12)
# the third deck: eight rows, a walkway, ten rows reached by stairs that come up through them
TD, TT, TR, TN, TY = 30.1, .72, .36, 8, 21.65; TE = TD + TT * TN; TF = TY + TR * (TN - 1) + .33; HT = aend(.36)
c = deck(TD, TY, TT, TR, TN, HT, [], "seat_wv_timber")
strip("wv_white", c, TD - .2, 20.95, TD - .2, 22.65, "i", N_); strip("wv_white", c, TD - .2, 22.65, TD, 22.65, "u", N_); strip("wv_cream", c, TD, TY, TD, 22.65, "o", N_); strip("wv_step", c, TE, TF - .33, TE, TF, "i", N_); strip("wv_conc", c, TE, TF, 44.8, TF, "u", N_); strip("wv_under", c, TD - .2, 20.95, TE, TF - .75, "n", N_); strip("wv_under", c, TE, TF - .75, 44.8, TF - .75, "n", N_)
XD, XT, XR, XN, XY = 39.2, .71, .36, 10, 27.0; XE = XD + XT * XN; XF = XY + XR * (XN - 1); VX = [(x + .55, x + 1.95) for x in MS[:-1]]; NX_ = 4
c = deck(XD, XY, XT, XR, XN, HT, VX, "seat_wv_timber", vn=NX_)
for s in runs(c, lambda m: not inn(m, VX) and not inn(m, HT)): strip("wv_cream", s, XD - .2, 26.6, XD - .2, 28.0, "i", N_); strip("wv_cream", s, XD - .2, 28.0, XD, 28.0, "u", N_); strip("wv_cream", s, XD, XY, XD, 28.0, "o", N_)
for s in runs(c, lambda m: inn(m, HT) and not inn(m, VX)): strip("wv_cream", s, XD - .2, 26.6, XD - .2, 28.0, "i", N_); strip("wv_cream", s, XD - .2, 28.0, XD, 28.0, "u", N_); strip("wv_cream", s, XD, XY, XD, 28.0, "o", N_)
sof = lambda d: XY - .4 + (XR / XT) * (d - XD)
for s in runs(c, lambda m: not inn(m, VX)): strip("wv_under", s, XD - .2, 26.6, XD + XT * NX_, sof(XD + XT * NX_), "n", N_)
strip("wv_under", c, XD + XT * NX_, sof(XD + XT * NX_), XE, sof(XE), "n", N_); strip("wv_under", c, XE, sof(XE), 51.3, 31.0, "n", N_)
strip("wv_mast", wc, 44.8, TF, 44.8, sof(44.8), "i", N_)
for a, b in VX:
    e = XD + XT * NX_; n = 14; h = (XY - TF) / n; t = .28; f = 38.3; g = 40.05                                     # landing f..g level with the first row, the flight down behind it
    block("wv_conc", a, b, f, g, XY - .25, XY, N_, bottom=True)
    for q in range(n - 1): d = g + t * q; block("wv_step", a, b, d, d + t, TF - .02, XY - h * (q + 1), N_)
    for x, x2 in ((a - .1, a), (b, b + .1)): rwall("wv_cream", x, x2, [(XD - .2, 28.0), (e + .1, XY + XR * NX_ + .95), (e + .1, sof(e)), (XD - .2, 26.6)], None, N_, n=1)
    strip("wv_cream", [a, b], e, sof(e), e, XY + XR * NX_ + .95, "i", N_); strip("wv_cream", [a, b], e, XY + XR * NX_ + .95, e + .1, XY + XR * NX_ + .95, "u", N_); strip("wv_cream", [a, b], e + .1, XY + XR * NX_, e + .1, XY + XR * NX_ + .95, "o", N_)
    rail([P(a, XD - .2, XY), P(a, f + .05, XY), P(b, f + .05, XY), P(b, XD - .2, XY)], 1.0)
    for x in (a + .06, b - .06): rail([P(x, g, XY), P(x, g + t * (n - 1), TF + h)], .95, bars=(1.0,))
# the wall over the top row, a dark recess in each bay, and the white walls behind
rc = [(x - 2.1, x + 2.1) for x in mid]; q_ = cuts(M0, M1, [v for w in rc for v in w]); RT = 34.86
strip("wv_mast", q_, XE, XF, XE, 31.5, "i", N_); strip("wv_mast", q_, XE, 33.1, XE, RT, "i", N_)
for s in runs(q_, lambda m: not inn(m, rc)): strip("wv_mast", s, XE, 31.5, XE, 33.1, "i", N_)
for a, b in rc: strip("wv_glass", [a, b], XE + .9, 31.5, XE + .9, 33.1, "i", N_); strip("wv_conc", [a, b], XE, 31.5, XE + .9, 31.5, "u", N_); strip("wv_under", [a, b], XE, 33.1, XE + .9, 33.1, "n", N_); [cross("wv_cream", x, [(XE, 31.5), (XE + .9, 31.5), (XE + .9, 33.1), (XE, 33.1)], g, N_) for x, g in ((a, 1), (b, -1))]
bc = cuts(M0, M1); strip("wv_white", bc, 51.35, 31.9, 51.35, RT, "o", N_); strip("wv_wall", bc, 51.35, 31.9, 51.1, 31.4, "n", N_); strip("wv_cream", bc, 49.4, 26.6, 51.1, 31.4, "o", N_)
# the rooms behind, to the back wall: white panels between piers that stand a metre proud, a concrete band at each floor (the aerial from behind it, the piers at the ends of what still stands)
OD = 55.3; strip("wv_conc", bc, 44.8, 26.6, OD, 26.6, "u", N_); strip("wv_cream", bc, OD, 26.6, OD, 27.3, "i", N_); strip("wv_cream", bc, OD, 27.3, OD + .15, 27.3, "u", N_)
FB = [(TF - .75, TF + .25), (SF - .75, SF + .25), (LF - .8, LF + .25)]; strip("wv_panel", bc, OD + .15, Y0 - .5, OD + .15, 27.3, "o", N_); PIER = [(OD, Y0 - .5), (OD + 1.0, Y0 - .5), (OD + 1.0, 25.9), (OD + .3, 27.0), (OD, 27.0)]
for y0, y1 in FB: strip("wv_frame", bc, OD + .4, y0, OD + .4, y1, "o", N_); strip("wv_frame", bc, OD + .15, y1, OD + .4, y1, "u", N_); strip("wv_frame", bc, OD + .15, y0, OD + .4, y0, "n", N_)
for x in MS[1:-1]: prism("wv_frame", x - .3, x + .3, PIER, N_, (4,))
for q, m in enumerate(mid):
    for o in (-1.05, 1.05): prism("wv_panel", m + o - .16, m + o + .16, [(OD + .1, Y0 - .5), (OD + .33, Y0 - .5), (OD + .33, FB[0][0]), (OD + .1, FB[0][0])], N_, (2, 3))
    for (y0, y1) in ((FB[2][1] + .1, FB[1][0] - .1), (Y0 + 1.1, FB[2][0] - .1)):
        for u, v in ((MS[q] + .3, m - 1.21), (m - .89, m + .89), (m + 1.21, MS[q + 1] - .3)): strip("wv_mast", [u, v], OD + .17, y0, OD + .17, y1, "o", N_)      # brown between the white in its lower two floors
# its two open ends: bare concrete legs, bands and piers, the decks' rows over their raking beams with an open rail, white panels breast high at each floor and the dark of the rooms over them (the ends of what still stands; how open they were, the late 1990s aerial)
for x, g in ((M0, -1), (M1, 1)):
    lx = LA if g < 0 else LB; X = lambda t: x + g * t; pz = lambda mat, t0, t1, O, sk=(): prism(mat, X(t0), X(t1), O, N_, sk)
    # each deck's end: the rows' own steps, the beam under them, a rail
    def flight(d0, y0, t, r, n, low, t0, t1, at_=X):
        O = [(d0, low(d0))] + [(d0 + t * i + h, y0 + r * i + .06) for i in range(n) for h in (0, t)] + [(d0 + t * n, low(d0 + t * n))]; prism("wv_frame", at_(t0), at_(t1), O, N_); balus([P(at_(t1 - .12), d0 + .1, y0 + .06), P(at_(t1 - .12), d0 + t * n - .1, y0 + r * (n - 1) + .06)], 1.0, node=N_)
    zz = lambda t: lx + g * t; flight(LD, LY, LT, LR, LN, lambda d: LY - 1.0 + (LR / LT) * (d - LD), 0, .4, zz); prism("wv_cream", zz(-.05), zz(.3), [(WB, WY - .1), (43.2, WY - .1), (43.2, LF - .8), (LE, LF - .8), (LD, LY - .9), (LD, 9.85), (WB, 9.85)], N_)
    flight(SD, SY_, ST_, SR, SN, lambda d: 15.7 + (SF - .65 - 15.7) / (SE - SD) * (d - SD), 0, .45); pz("wv_white", 0, .45, [(SD - .2, 15.7), (SD, 15.7), (SD, 17.2), (SD - .2, 17.2)])
    flight(TD, TY, TT, TR, TN, lambda d: 20.95 + (TF - .75 - 20.95) / (TE - TD) * (d - TD), 0, .45); pz("wv_white", 0, .45, [(TD - .2, 20.95), (TD, 20.95), (TD, 22.65), (TD - .2, 22.65)])
    flight(XD, XY, XT, XR, XN, lambda d: sof(d) - .45, 0, .45); pz("wv_frame", 0, .45, [(XD - .2, 26.2), (XD, 26.2), (XD, 28.0), (XD - .2, 28.0)])
    pz("wv_panel", .46, .56, [(TD - .15, 21.75), (TE, TF - .05), (38.3, TF - .05), (38.3, TF + 1.35), (36.6, TF + 1.35), (33.9, TF + 1.0), (31.8, TF), (TD - .15, 22.7)])       # the white sheet that closes the side of the third deck's lower rows
    pz("wv_panel", .1, .2, [(39.0, FB[0][0]), (TE, FB[0][0]), (TD + 2.6, 22.0), (TD + 2.6, 21.5), (39.0, 21.5)])
    # the pier, the bands, the legs: a V to the floor of the third deck and the mast, an X under it
    pz("wv_frame", -.1, .6, PIER); [pz("wv_frame", 0, .5, [(d0, y0), (OD, y0), (OD, y1), (d0, y1)]) for d0, (y0, y1) in ((TE, FB[0]), (SE, FB[1]), (LE, FB[2]))]
    for O in ([(52.25, 32.4), (44.55, 14.0), (42.9, 14.0), (50.6, 31.9)], [(38.4, 23.9), (40.25, 23.9), (43.75, 14.0), (42.0, 14.0)], [(42.9, 14.02), (44.55, 14.02), (47.4, Y0 - .4), (45.6, Y0 - .4)], [(42.0, 14.02), (43.75, 14.02), (42.0, Y0 - .4), (40.2, Y0 - .4)], [(38.2, 23.8), (40.3, 23.8), (40.3, 27.6), (38.2, 26.6)], [(50.6, 31.9), (52.25, 32.4), (51.55, 40.7), (50.8, 40.7)]): pz("wv_frame", .04, .56, O)
    pz("wv_frame", 0, .45, [(XE, 30.4), (51.0, 30.4), (51.4, 31.6), (XE, 31.6)])
    for q, (y0, y1) in enumerate(FB): pz("wv_panel", .1, .22, [((40.2, 40.6, 41.4)[q], y1), (OD, y1), (OD, y1 + 1.15), ((40.2, 40.6, 41.4)[q], y1 + 1.15)])
    # what is seen between them: floors and ceilings going in to a dark wall
    IN = -3.2; s_ = np.array(sorted((X(IN), X(.05)))); strip("wv_wall", s_, 43.05, Y0 - .5, 43.05, TF - .75, "o", N_)
    for y0, y1 in FB: strip("wv_conc", s_, 43.05, y1 - .02, OD, y1 - .02, "u", N_); strip("wv_wall", s_, 43.05, y0 + .02, OD, y0 + .02, "n", N_)
    strip("wv_wall", s_, 44.8, 26.58, OD, 26.58, "n", N_); strip("wv_wall", s_, OD - .02, Y0 - .5, OD - .02, 26.6, "i", N_); cross("wv_dark", X(IN), [(43.05, Y0 - .5), (OD, Y0 - .5), (OD, 26.6), (44.8, 26.6), (44.8, TF), (43.05, TF)], g, N_)
    cross("wv_mast", X(-.5), [(44.8, 26.6), (49.4, 26.6), (51.1, 31.4), (51.35, 31.9), (51.35, RT), (XE, RT), (XE, sof(XE)), (44.8, sof(44.8))], g, N_); strip("wv_wall", np.array(sorted((X(-.5), X(0)))), 51.35, 31.9, 51.35, RT, "i", N_); cross("wv_mast", X(-.02), [(XE, XF), (XE + .3, XF), (XE + .3, RT), (XE, RT)], g, N_)
# masts, stays, roof
MF, MB = 30.5, 51.3; my = lambda d: float(np.interp(d, [30.5, 38, 51.3], [35.3, 35.25, 34.95])); s = cuts(M0 - .5, M1 + .5)
for a, b in ((MF, 38), (38, MB)): strip("wv_roofm", s, a, my(a), b, my(b), "u", "mroof"); strip("wv_under", s, a, my(a) - .16, b, my(b) - .16, "n", "mroof")
for d in np.arange(MF + 1.2, MB - .6, 1.95): [strip("wv_seam", s, d + p, my(d + p) + u, d + q, my(d + q) + v, r, "mroof") for p, u, q, v, r in ((0, .15, .17, .15, "u"), (0, .02, 0, .15, "i"), (.17, .02, .17, .15, "o"))]      # the battens that run the length of it (late 1990s aerials)
strip("wv_seam", s, MF, my(MF) - .42, MF, my(MF) + .06, "i", "mroof"); strip("wv_under", s, MF + .08, my(MF) - .42, MF + .08, my(MF), "o", "mroof"); strip("wv_under", s, MF, my(MF) - .42, MF + .08, my(MF) - .42, "n", "mroof"); strip("wv_seam", s, MB, my(MB) - .3, MB, my(MB) + .06, "o", "mroof")
for x, g in ((M0 - .5, -1), (M1 + .5, 1)): cross("wv_seam", x, [(MF, my(MF) - .42), (38, my(38) - .42), (MB, my(MB) - .42), (MB, my(MB) + .08), (MF, my(MF) + .08)], g, "mroof")
for d in np.arange(32.4, 46, 2.2): strip("wv_steel", cuts(M0 - .4, M1 + .4, step=5), d, my(d) - .4, d, my(d) - .16, "i", "mroof")
for x in np.r_[M0 + .1, MS[1:-1], M1 - .1]:
    in_ = M0 + 1 < x < M1 - 1
    bar("wv_steel", P(x, MF + .2, my(MF) - .4), P(x, 38, my(38) - .55), .3, .5, "mroof"); bar("wv_steel", P(x, 38, my(38) - .55), P(x, XE + .1, my(46) - .7), .3, .85, "mroof"); bar("wv_seam", P(x, MF + .15, my(MF) + .06), P(x, MB - .1, my(MB) + .06), .32, .14, "mroof")
    [prism("wv_frame", x - .22, x + .22, O, "mroof") for O in ([(49.5, 26.6), (50.6, 26.6), (52.3, 32.4), (50.65, 32.0)], [(50.65, 32.0), (52.3, 32.4), (51.6, 40.7), (50.85, 40.7)]) if in_]; bar("wv_seam", P(x, 51.1, 40.2), P(x, 38, my(38) + .1), .13, node="mroof")
# the lift towers at its two ends, five tall windows one over another in the face that looks away from the stand (the late 1990s aerial)
for a, b, g in ((401.7, 404.3, -1), (514.7, 517.3, 1)):
    f = a if g < 0 else b; WN = [(11.3, 13.8), (15.3, 17.9), (19.3, 21.9), (23.3, 25.9), (27.3, 31.2)]; y_ = [Y0 - .5] + [v for w in WN for v in w] + [32.6]; wd = (46.0, 46.8)
    s = cuts(a, b, step=2); strip("wv_cream", s, 43.6, Y0 - .5, 43.6, 32.6, "i", N_); strip("wv_cream", s, 49.4, Y0 - .5, 49.4, 32.6, "o", N_); cross("wv_cream", b if g < 0 else a, [(43.6, Y0 - .5), (49.4, Y0 - .5), (49.4, 32.6), (43.6, 32.6)], -g, N_)
    for d0, d1 in ((43.6, wd[0]), (wd[1], 49.4)): cross("wv_cream", f, [(d0, Y0 - .5), (d1, Y0 - .5), (d1, 32.6), (d0, 32.6)], g, N_)
    for y0, y1 in zip(y_[::2], y_[1::2]): cross("wv_cream", f, [(wd[0], y0), (wd[1], y0), (wd[1], y1), (wd[0], y1)], g, N_)
    e = f - g * .3; se = np.array(sorted((e, f)))
    for y0, y1 in WN: cross("wv_dark", e, [(wd[0], y0), (wd[1], y0), (wd[1], y1), (wd[0], y1)], g, N_); strip("wv_cream", se, wd[0], y0, wd[0], y1, "o", N_); strip("wv_cream", se, wd[1], y0, wd[1], y1, "i", N_); strip("wv_cream", se, wd[0], y0, wd[1], y0, "u", N_); strip("wv_cream", se, wd[0], y1, wd[1], y1, "n", N_)
    block("wv_white", a - .06, b + .06, 43.5, 49.5, 32.6, 33.1, N_, bottom=True)
# the way out beside each: level from the walkway, between the terrace and the stand
for a, b in ((UB_, LA), (LB, PER + UA)): strip("wv_conc", cuts(a, b), WB, WY + .005, 43.6, WY + .005, "u")
# the five boxes at the head of the rows, windows to the field
for a, b in BOX:
    f, h = BXD, 25.45; strip("wv_pale", [a, b], f, tr(BXD - .1), f, WY + .85, "i"); strip("wv_glass", [a, b], f + .12, WY + .85, f + .12, WY + 1.75, "i"); strip("wv_pale", [a, b], f, WY + .85, f + .12, WY + .85, "u"); strip("wv_pale", [a, b], f - .15, WY + 1.75, f - .15, WY + 2.3, "i"); strip("wv_pale", [a, b], f - .15, WY + 1.75, f + .12, WY + 1.75, "n"); strip("wv_pale", [a, b], f - .15, WY + 2.3, h, WY + 2.3, "u"); strip("wv_pale", [a, b], h, WY, h, WY + 2.3, "o")
    for x, g in ((a, -1), (b, 1)): cross("wv_pale", x, [(f, tr(BXD - .1)), (h, tr(BXD - .1)), (h, WY + 2.3), (f - .15, WY + 2.3), (f - .15, WY + 1.75), (f, WY + 1.75)], g)
    for x in np.linspace(a, b, 4)[1:-1]: bar("wv_pale", P(x, f + .06, WY + .85), P(x, f + .06, WY + 1.75), .08)

# ------------------------------------------------------------------------------------------ the board in the gap (it stood there in the late 1990s photos) and the plain boards beside it
def poly(mat, C, T=None, node="board"):
    """a flat outline (n, 3), seen from both sides"""
    C = np.array(C, float); V = np.array([[C[0], C[i], C[i + 1]] for i in range(1, len(C) - 1)]); k.add(mat, V, node=node)
bp = lambda s, d, y: P(s, d + .35, y)
L, M, R = 282.8, 289.7, 296.4; dl, dm, dr_ = 40.8, 40.0, 40.4; top_y, sb, low = 23.4, 14.8, 11.2
f_ = lambda t, y, side, o=0.0: (lambda e, dd: (lambda q: q + o * 0)(P(M + (e - M) * t * (1 - (top_y - y) / (top_y - sb) * .36), dm + (dd - dm) * t + .35 - o, y)))(L if side < 0 else R, dl if side < 0 else dr_)
for sd_ in (-1, 1):
    A = [f_(0, top_y, sd_), f_(1, top_y, sd_), f_(1, sb, sd_), f_(0, sb, sd_)]; poly("wv_white", A)
    u0, u1 = .012, .955; S_ = [f_(u0, top_y - .4, sd_, .05), f_(u1, top_y - .4, sd_, .05), f_(u1, sb + .3, sd_, .05), f_(u0, sb + .3, sd_, .05)]; V = np.array([[S_[0], S_[1], S_[2]], [S_[0], S_[2], S_[3]]]); uv = np.array([[[.5, 0], [.5 + .5 * sd_, 0], [.5 + .5 * sd_, 1]], [[.5, 0], [.5 + .5 * sd_, 1], [.5, 1]]]); f = np.cross(V[0][1] - V[0][0], V[0][2] - V[0][0]) @ -out_at(M) < 0
    if f: V, uv = V[:, ::-1], uv[:, ::-1]
    k.add("screen", V, uv, node="scoreboard")
    B = [f_(0, sb, sd_), f_(1, sb, sd_), f_(1.0, low, sd_), f_(0, low, sd_)]; poly("wv_dark", B)
    bk = lambda t, y: (lambda a: a + out_at(M) * (2.2 if y > 13 else 1.0))(f_(t, max(y, 13), sd_) * [1, 0, 1] + [0, y, 0])
    poly("wv_white", [bk(0, top_y), bk(1, top_y), bk(1, 13), bk(0, 13)]); poly("wv_white", [bk(0, 13.01), bk(1, 13.01), bk(1, low), bk(0, low)])
    poly("wv_white", [f_(0, top_y, sd_), f_(1, top_y, sd_), bk(1, top_y), bk(0, top_y)]); poly("wv_white", [f_(1, top_y, sd_), f_(1, 13, sd_), bk(1, 13), bk(1, top_y)]); poly("wv_white", [f_(1, 13, sd_), f_(1, low, sd_), bk(1, low), bk(1, 13.01)]); poly("wv_dark", [f_(0, low, sd_), f_(1, low, sd_), bk(1, low), bk(0, low)])
    for t in (.18, .8): q = f_(t, low, sd_) + out_at(M) * .5; bar("wv_steel", [q[0], Y0, q[2]], [q[0], low + .2, q[2]], .45, node="board")
c = P(M, dm + 1.2, 0); k.add("wv_white", box(c + UP * 24.1, tan_at(M) * .55, UP * .7, out_at(M) * .5), node="board")
for a, b, F_ in ((266.7, 282.5, [(266.85, 274.5, "wv_navy"), (274.65, 282.35, "wv_red")]), (296.8, 313.2, [(296.95, 304.8, "wv_red"), (304.95, 313.05, "wv_navy")])):
    y0, y1 = 13.6, 17.3; d0, d1 = 40.2, 41.7; block("wv_white", a, b, d0, d1, y1 - .22, y1, "board", bottom=True); s = cuts(a, b); strip("wv_pale", s, d0 + .3, y0, d0 + .3, y1 - .2, "o", "board"); strip("wv_white", s, d0 + .1, y0, d0 + .1, y1 - .2, "i", "board"); strip("wv_white", s, d0 + .1, y0, d0 + .3, y0, "n", "board"); [cross("wv_white", x, [(d0 + .1, y0), (d0 + .3, y0), (d0 + .3, y1 - .2), (d0 + .1, y1 - .2)], g, "board") for x, g in ((a, -1), (b, 1))]
    for p, q, m in F_:
        strip(m, cuts(p, q), d0 + .04, y0 + .18, d0 + .04, y1 - .42, "i", "board")
    for x in np.linspace(a + .8, b - .8, max(3, round((b - a) / 4.2) + 1)): bar("wv_steel", P(x, d0 + .5, Y0), P(x, d0 + .5, y1 - .2), .24, node="board"); bar("wv_steel", P(x, d0 + .5, y0 + .6), P(x, d1 - .1, y1 - .2), .1, node="board")

# the smaller board that stands behind the ring at the race end and looks over its roof: white, dark face, its scores left blank (late 1990s aerial, 1999 photo)
a, b = 89.6, 94.2; block("wv_white", a, b, 45.6, 46.7, 16.6, 21.4, "board", bottom=True); strip("wv_dark", [a + .22, b - .22], 45.57, 16.95, 45.57, 21.0, "i", "board"); [bar("wv_steel", P(x, 46.2, Y0), P(x, 46.2, 16.7), .4, node="board") for x in (a + .9, b - .9)]

# ------------------------------------------------------------------------------------------ the four light towers, all alike: a square lattice of eight bays, a deck round its head and the open rack of lamps standing on the deck's curved edge (March 2003, August 2004, the 1996 aerial from above)
cen = FX.mean(0); TW = 4.0; TB = 5.11; TH_ = TB * 8; RU, RV, RC = 4.55, 3.5, .35; NL_, NR = 12, 5     # side, bay; the rack's half width, its bulge and where its curve starts; lamps a row, rows
def ngon(c, ax, ay, az, r0, r1, n=6):
    """a lamp: its glass in front (the side az looks to), its can narrowing to the back"""
    t = np.arange(n) / n * TAU + TAU / n / 2; A = c + az * .16 + r0 * (np.cos(t)[:, None] * ax + np.sin(t)[:, None] * ay); B = c - az * .26 + r1 * (np.cos(t)[:, None] * ax + np.sin(t)[:, None] * ay); q = np.roll(np.arange(n), -1)
    return np.stack([A[[0] * (n - 2)], A[1:-1], A[2:]], 1), np.concatenate([np.stack([A, B, A[q]], 1), np.stack([A[q], B, B[q]], 1), np.stack([B[[0] * (n - 2)], B[2:], B[1:-1]], 1)])
for x, z in ((-134.0, -.8), (37.8, -126.3), (129.8, 10.8), (-31.4, 138.2)):
    f = np.array([cen[0] - x, 0, cen[1] - z]); f /= np.linalg.norm(f); r = np.cross(f, UP); W_ = lambda u, v, y: np.array([x, Y0 + y, z]) + r * u + f * v
    h = TW / 2; C4 = [(-h, -h), (h, -h), (h, h), (-h, h)]; tb = lambda a, b, w, h_=None: k.add("wv_tower", beam(a, b, w, h_), node="towers")
    for u, v in C4: tb(W_(u, v, -.3), W_(u, v, TH_), .26)
    for i in range(9):
        for q in range(4):
            (u0, v0), (u1, v1) = C4[q], C4[(q + 1) % 4]; i and tb(W_(u0, v0, TB * i), W_(u1, v1, TB * i), .15)
            if i < 8: (a, c) = ((u0, v0), (u1, v1)) if (i + q) % 2 else ((u1, v1), (u0, v0)); tb(W_(*a, TB * i + .1), W_(*c, TB * (i + 1) - .1), .13)
    arc = lambda t, lean=0.0: (RU * math.sin(t), RC + RV * math.cos(t) + lean); ang = np.linspace(-1.42, 1.42, NL_); rows = [TH_ + .72 + 1.03 * q for q in range(NR)]; lean = lambda y: .32 * max(0, y - TH_ - .7)
    # the deck: dark, a metre deep, flat at the back and round to the field
    D_ = [(-RU, -2.6)] + [arc(t) for t in np.linspace(-1.571, 1.571, 11)] + [(RU, -2.6)]; top = np.array([W_(u, v, TH_ + .88) for u, v in D_]); bot = np.array([W_(u, v, TH_ - .02) for u, v in D_]); n = len(D_)
    k.add("wv_deck", np.stack([top[[0] * (n - 2)], top[1:-1], top[2:]], 1) if np.cross(top[1] - top[0], top[2] - top[0])[1] > 0 else np.stack([top[[0] * (n - 2)], top[2:], top[1:-1]], 1), node="towers"); w = np.stack([bot[[0] * (n - 2)], bot[1:-1], bot[2:]], 1); w = w if np.cross(w[0][1] - w[0][0], w[0][2] - w[0][0])[1] < 0 else w[:, ::-1]; k.add("wv_steel", w, node="towers")
    for i in range(n): a, c = i, (i + 1) % n; e_ = (top[a] + top[c]) / 2 - W_(0, 0, TH_ + .43); T2 = np.stack([np.stack([bot[a], bot[c], top[c]]), np.stack([bot[a], top[c], top[a]])]); k.add("wv_steel", T2 if np.cross(T2[0][1] - T2[0][0], T2[0][2] - T2[0][0]) @ e_ > 0 else T2[:, ::-1], node="towers")
    for q, y in enumerate(rows):
        A = [W_(*arc(t, lean(y)), y) for t in np.linspace(-1.5, 1.5, 9)]
        for a, c in zip(A, A[1:]): tb(a, c, .16 if q == 2 else .09, .34 if q == 2 else .10)      # a bar to each row, a deep one at the middle row
        for t in ang:
            t2 = t * .55; g = (f * math.cos(t2) + r * math.sin(t2)) * math.cos(.42) - UP * math.sin(.42); e = np.cross(g, UP); e /= np.linalg.norm(e); p = W_(*arc(t, lean(y)), y) + g * .3; F_, B_ = ngon(p, e, np.cross(e, g), g, .3, .16); k.add("lamps", F_, node="tower_lamps"); k.add("lampback", B_, node="tower_lampback")
    for t in np.linspace(-1.5, 1.5, 7): tb(W_(*arc(t), TH_ + .7), W_(*arc(t, lean(rows[-1])), rows[-1] + .05), .11)
    for u in (-RU + .1, -1.5, 1.5, RU - .1): t = math.asin(max(-1, min(1, u / RU))); tb(W_(u, -2.5, TH_ + .85), W_(*arc(t, lean(rows[-1])), rows[-1]), .10); tb(W_(u, -2.5 + (arc(t, lean(rows[2]))[1] + 2.5) * .55, rows[2]), W_(*arc(t, lean(rows[2])), rows[2]), .08)     # the braces that lean from the back of the deck to the top bar
    k.add("wv_conc", box(np.array([x, Y0 + .15, z]), np.array([2.6, 0, 0]), UP * .35, np.array([0, 0, 2.6])), node="towers")

# ------------------------------------------------------------------------------------------ the ground outside, as far as the old model's went, and what stands on it by the south-east side (1996 aerial)
def zone(a, b, *bands):
    s = cuts(a, b, step=3.3)
    for m, d0, y0, d1, y1 in bands: strip(m, s, d0, y0, d1, y1, "u", "outside")
    strip("wv_dirt", s, E1, bands[-1][4], E1, lambda x: (bands[-1][4](x) if callable(bands[-1][4]) else bands[-1][4]) - 1.5, "o", "outside")
f0 = UE + BT; E1 = 72.0; bank = lambda s: 8.4 - 4.6 * (np.clip((s - 98) / 14, 0, 1) * np.clip((176 - s) / 12, 0, 1))
zone(UA, 62, ("wv_asph", f0, Y0, 57, Y0), ("wv_grass", 57, Y0, E1, Y0)); zone(62, 98, ("wv_dirt", f0, Y0, 56, Y0), ("wv_grass", 56, Y0, E1, Y0)); zone(98, 166, ("wv_dirt", f0, Y0, 59.3, Y0), ("wv_grass", 59.3, Y0, E1, bank)); zone(166, 176, ("wv_dirt", f0, Y0, 57, Y0), ("wv_pink", 57, Y0, E1, bank)); zone(176, 200, ("wv_asph", f0, Y0, 57, Y0), ("wv_pink", 57, Y0, E1, Y0)); zone(200, 210, ("wv_asph", f0, Y0, E1, Y0))
zone(210, 258, ("wv_asph", f0, Y0, 59.5, Y0), ("wv_grass", 59.5, Y0, E1, Y0)); zone(258, 313.5, ("wv_dirt", f0, Y0, 47, Y0), ("wv_grass", 47, Y0, 56, Y0), ("wv_asph", 56, Y0, 62, Y0), ("wv_grass", 62, Y0, E1, Y0)); zone(313.5, UB_, ("wv_dirt", f0, Y0, 50, Y0), ("wv_grass", 50, Y0, E1, Y0)); zone(UB_, PER + UA, ("wv_asph", 43.6, Y0, E1, Y0))
block("wv_conc", 104, 166, 59.1, 59.4, Y0 - .3, Y0 + .85, "outside")                       # the low wall along the edge of the yard
def shed(a, b, d0, d1, h0, h1, wall, roof, open_=None, inner=None):
    s = cuts(a, b, step=3); strip(roof, s, d0 - .3, Y0 + h0, d1 + .3, Y0 + h1, "u", "outside"); strip("wv_under", s, d0 - .3, Y0 + h0 - .15, d1 + .3, Y0 + h1 - .15, "n", "outside"); [strip(w_, s, d, y - .3, d, y, r, "outside") for w_, d, y, r in ((inner or wall, d0 - .3, Y0 + h0, "i"), (wall, d1 + .3, Y0 + h1, "o"))]; inner and strip(inner, s, d0 - .03, Y0, d0 - .03, Y0 + min(h0, h1) - .1, "i", "outside")
    for p, q in between(a, b, [open_] if open_ else []): block(wall, p, q, d0, d1, Y0, Y0 + min(h0, h1) - .1, "outside")
    for x, g in ((a, -1), (b, 1)): cross(wall, x, [(d0, Y0), (d1, Y0), (d1, Y0 + h1), (d0, Y0 + h0)], g, "outside")
    if open_: strip(wall, cuts(*open_), d0 + 3, Y0, d0 + 3, Y0 + h0 + (h1 - h0) * .37 - .2, "o", "outside"); [bar(wall, P(x, d, Y0), P(x, d, Y0 + h1 - .2), .22, node="outside") for x in np.linspace(open_[0] + .8, open_[1] - .8, 7) for d in (d1 - .1,)]
shed(26.6, 60, 47.6, 54.2, 3.3, 3.0, "wv_red", "wv_roof", inner="wv_wall"); [strip("wv_seam", [x, x + .55], 47.6, Y0 + 3.34, 53.9, Y0 + 3.05, "u", "outside") for x in np.arange(27.6, 42.5, 2.1)]      # the curved shed on the south-west side, red ends and edge, pale strips on half its roof (1996)
shed(178, 218, 46.0, 55.0, 3.9, 3.4, "wv_green", "wv_roofw", (187, 205)); shed(295.3, 306.2, 48.2, 55.8, 3.2, 3.0, "wv_navy", "wv_roof"); shed(306.4, 321.5, 49.6, 55.2, 3.0, 2.8, "wv_navy", "wv_roofw"); shed(81.5, 91.5, 52, 56.5, 3.4, 3.4, "wv_white", "wv_roofw"); shed(100.5, 108.5, 51.0, 54.2, 3.0, 3.0, "wv_steel", "wv_seam", (100.6, 108.4))
for a in (220.3, 224.7, 229.1, 233.5):                                      # four white marquees
    b, d0, d1 = a + 3.6, 46.8, 52.2; E = [P(a, d0, Y0 + 2.3), P(b, d0, Y0 + 2.3), P(b, d1, Y0 + 2.3), P(a, d1, Y0 + 2.3)]; r1, r2 = P(a + 1.2, 49.5, Y0 + 3.9), P(b - 1.2, 49.5, Y0 + 3.9)
    for V in ([E[0], E[1], r2], [E[0], r2, r1], [E[1], E[2], r2], [E[2], E[3], r1], [E[2], r1, r2], [E[3], E[0], r1]): k.add("wv_white", np.array(V)[None], node="outside")
    for i in range(4): bar("wv_white", E[i], E[(i + 1) % 4], .06, .35, "outside"); bar("wv_pipe", E[i] - UP * 2.3, E[i], .08, node="outside")

# ------------------------------------------------------------------------------------------ the benches: one unbroken plank a row, low over its step, on short posts two metres apart; no back (the view from the seats and the photo of what still stands show none), and out
def tmpl(parts, marks=()):
    """boxes as the game reads a seat: wound its way, and every face with corners of its own (a hair out), or it rounds the edges off; then the marks, points it does not draw but sits people by"""
    T = np.concatenate([box(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]), [(x1 - x0) / 2, 0, 0], [0, (y1 - y0) / 2, 0], [0, 0, (z1 - z0) / 2]) for x0, x1, y0, y1, z0, z1 in parts]); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None]
    return np.concatenate([(T + n[:, None] * .0004)[:, ::-1]] + [np.tile(np.array(m, float), (1, 3, 1)) for m in marks]).astype("<f4")
bench = tmpl([(-.2505, .2505, .235, .375, -.16, .18)], [(0, 0, 0), (0, .375, -.16), (0, .375, .18), (0, .75, -.2)]); post = tmpl([(-.03, .03, -.01, .235, -.08, .1)])
for f in os.listdir(OUT):
    if f.startswith(("seats_", "seat_tmpl", "legs_", "leg_tmpl")): os.remove(OUT + "/" + f)
bench.tofile(OUT + "/seat_tmpl.bin"); post.tofile(OUT + "/leg_tmpl.bin"); LEG = []
for col, Q in SEATS.items():
    np.concatenate(Q).astype("<f4").tofile(OUT + "/seats_%s.bin" % col); bench.tofile(OUT + "/seat_tmpl_%s.bin" % col)
    for q in Q: n = len(q); LEG.append(q[np.unique(np.round(np.linspace(min(1, n - 1), max(n - 2, 0), max(2, round((n - 2) / 4) + 1))).astype(int))])
np.concatenate(LEG).astype("<f4").tofile(OUT + "/legs_seat_wv_post.bin"); print("posts", sum(map(len, LEG)))
k.save(OUT + "/waverley_park.glb"); print({c: sum(len(q) for q in v) for c, v in SEATS.items()}, sum(len(q) for v in SEATS.values() for q in v))
