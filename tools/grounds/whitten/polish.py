"""Whitten (Western) Oval, the 1986 look, from the untouched files to the finished ones:   python polish.py BASE_DIR OUT_DIR

The streets round the ground as the 1986 aerial shows them (e86_l.jpg, the camera of cam.json): every corner below is a pixel of that picture put on the ground through the fitted camera.
The stands' posts as two photos of the empty ground show them: none along the main stand's front, thin dark ones up in the seats of the other two.


After it, in tools/grounds: ikon_park/land_fill.py whitten OUT, far_land.py whitten -37.8007917 144.8852738 DIR, ikon_park/paint_fit.py and ikon_park/land_colour.py whitten IN OUT (once each: its own glb; its backdrop_part1), face_right.py on the glbs."""
import os, sys, json
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "..")]
from glbkit import Kit, quad, box, beam, tube
from town import Town, land, footprint, resample, smooth, noise, w3, tile, brick, ribs, heights, rows
_w = os.getcwd(); os.chdir(HERE); import cam; os.chdir(_w)
P = np.array(json.load(open(os.path.join(HERE, "cam.json")))["p"]); BASE, OUT = sys.argv[1], sys.argv[2]


def at(u, v, y=0.0):
    X = cam.at_z(P, u, v, y); return np.array([X[0], -X[1]])


# ================================================================================================ the stands
g = Kit(BASE + "/whitten.glb"); fence = [p for p in g.prims if p.node == "boundary_fence"]
_add, _own = g.add, []
def _paint(mat, V, uv=None, node="polish", col=None):
    """The game shows a ground's own model without its corner colours (they came out pure white, film of 26 Dec): each colour is a paint of its own."""
    if col is not None and mat == "plain":
        near = [q for q in _own if max(abs(a - b) for a, b in zip(q, col)) < 14]; q = near[0] if near else tuple(int(v) for v in col); mat = "wo_%02x%02x%02x" % q      # a near enough paint is used again
        if not near: _own.append(q); g.paint(mat, q, rough=.85)
    _add(mat, V, uv=uv, node=node)
g.add = _paint
g.paint("ms_brick", (255, 255, 255), rough=.95, tex=brick()); g.paint("ms_sheet", (168, 168, 164), rough=.8, tex=ribs()); g.paint("ms_rust", (112, 60, 48), rough=.9, tex=ribs()); g.paint("bank_earth", (156, 138, 116), rough=1.0, tex=tile("soft")); g.paint("bank_grass", (104, 112, 66), rough=1.0, tex=tile("soft"))      # the game shows a picture without the corner colours, so these carry their own
STEEL, NAVY, CONC = (92, 96, 98), (46, 58, 84), (150, 144, 136)
add = lambda V, c, m="plain", uv=None, node="polish": g.add(m, V, uv=uv, node=node, col=c)


def up(poly, col, m="plain", s=2.4, node="polish"):
    """A flat upright or lying shape, its corners in order; the tile runs level with it."""
    poly = np.asarray(poly, float); a = poly[1] - poly[0]; n = np.cross(a, poly[2] - poly[0]); n /= np.linalg.norm(n); h = np.cross([0, 1, 0], n) if abs(n[1]) < .9 else a; h = h / np.linalg.norm(h); v = np.cross(n, h); uv = np.stack([poly @ h, poly @ v], 1) / s
    q = np.stack([poly @ h, poly @ v], 1); o = poly[0] - q[0, 0] * h - q[0, 1] * v
    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(q))): e = np.array(t.exterior.coords)[:3]; add((o + e[:, :1] * h + e[:, 1:] * v)[None], col, m, (e / s)[None], node)


# --- Gordon Street stand: thin blue posts on the fifth step, not at the roof's edge (photo from inside, empty ground)
ln = LineString(np.array([at(u, v, 6.5) for u, v in [(142, 247), (200, 300), (252, 350), (300, 410), (348, 447)]])); bk = LineString(np.array([at(u, v, 8.0) for u, v in [(113, 247), (166, 300), (216, 350), (268, 410), (310, 447)]])); ejs = [p for p in g.prims if p.node == "ejs_stand"]; nc = int(round(ln.length / 6)); n0 = 0
W0 = [np.array(ln.interpolate(i / nc, normalized=True).coords[0]) for i in range(nc + 1)]; W1 = [np.array(bk.interpolate(i / nc, normalized=True).coords[0]) for i in range(nc + 1)]
for a, b in zip(W0, W1):
    d = (b - a) / np.linalg.norm(b - a); old_ = a + d * .4; n0 += g.drop("ejs_stand", "", lambda c: (np.hypot(c[:, 0] - old_[0], c[:, 2] - old_[1]) < .75) & (c[:, 1] > .72) & (c[:, 1] < 6.3) & (c[:, 1] != 0))
print("Gordon Street stand: old post triangles out", n0)
for a, b in zip(W0, W1):
    L = np.linalg.norm(b - a); d = (b - a) / L; q = a + d * L * .5; y = [v for v in heights(ejs, *q)]; lo = max([v for v in y if v < 4.2] or [2.1]); hi = min([v for v in y if v > 5] or [7.0]); add(tube((q[0], lo, q[1]), (q[0], hi - .3, q[1]), .09, .09, 8), NAVY)
    e0, e1 = a + d * .3, b - d * .7; yy = lambda p: 6.5 + 1.5 * np.linalg.norm(p - a) / L - .32; e2 = q + d * 1.5; e3 = q - d * 1.5
    for e in (e2, e3): add(beam((q[0], hi - 1.3, q[1]), (e[0], yy(e) - .05, e[1]), .07), (70, 74, 76))
# --- the curved stand: dark posts standing on a step, clear of the seats (panorama of the empty ground from inside it)
JB = LineString([at(u, v, 12.5) for u, v in [(728, 202), (745, 218), (760, 240), (768, 262), (773, 285)]]); JF = LineString([at(u, v, 10.5) for u, v in [(680, 205), (700, 230), (712, 255), (720, 283)]]); ejw = [p for p in g.prims if p.node == "ejw_stand"]; n0 = 0
for k_ in (0, 3, 6, 9):
    a, b = [np.array(L.interpolate(k_ / 11, normalized=True).coords[0]) for L in (JF, JB)]; q = a + (b - a) * .12; n0 += g.drop("ejw_stand", "", lambda c: (np.hypot(c[:, 0] - q[0], c[:, 2] - q[1]) < .24) & (c[:, 1] > 4.98) & (c[:, 1] < 10.12))
    for s_, f_ in [(s_, f_) for s_ in (0, .08, -.08, .16, -.16, .3, -.3) for f_ in np.arange(.30, .42, .005)]:
        a, b = [np.array(L.interpolate(max(k_ + s_, .35) / 11, normalized=True).coords[0]) for L in (JF, JB)]; q = a + (b - a) * f_; y = heights(ejw, *q); low = [v for v in y if v < 8]; near = [w for o in ((.12, 0), (-.12, 0), (0, .12), (0, -.12)) for w in heights(ejw, q[0] + o[0], q[1] + o[1]) if w < 8]
        if len(low) == 1 and near and max(near) - min(near) < .02: break
    hi = min(v for v in y if v > 8.5); add(tube((q[0], low[0], q[1]), (q[0], hi, q[1]), .11, .11, 8), STEEL); print("curved stand post", q.round(1), low, hi)
print("curved stand: old post triangles out", n0)

# --- Gordon Street stand's roof: rust-brown sheet (1986 aerial), it was orange
for p in ejs:
    c = p.V.mean(1); e1, e2 = p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]; q = np.cross(e1, e2); q /= np.linalg.norm(q, axis=1)[:, None] + 1e-9; m_ = (c[:, 1] > 6.35) & (np.abs(q[:, 1]) > .7) & p.keep; p.keep[m_] = False; V = p.V[m_]; d_ = (W0[-1] - W0[0]) / np.linalg.norm(W0[-1] - W0[0]); add(V, None, "ms_rust", np.stack([V[..., [0, 2]] @ d_, V[..., [0, 2]] @ [-d_[1], d_[0]]], -1) / 3.0, "ejs_stand")
# --- the coaches' box: a little cabin on legs at the fence, in front of the Gordon Street stand (1986 aerial). It stood on the grass, inside the fence
[p.keep.fill(False) for p in g.prims if p.node == "ejs_coaches_box"]
q0, q1 = np.array([217.35, -66.4]), np.array([217.95, -69.8]); al = (q1 - q0) / np.linalg.norm(q1 - q0); ou = np.array([-al[1], al[0]]); ou = ou if ou[0] > 0 else -ou; mid = (q0 + q1) / 2 + ou * 1.55; A3, O3 = np.r_[al[0], 0, al[1]], np.r_[ou[0], 0, ou[1]]
C3 = lambda a, o, y: np.array([mid[0], y, mid[1]]) + A3 * a + O3 * o; WH = (226, 226, 220)
for a in (-1.5, 1.5):
    for o in (-1.0, 1.0): add(beam(C3(a, o, 0), C3(a, o, 2.6), .12), WH, node="coaches_box")
add(box(C3(0, 0, 2.6), A3 * 1.7, O3 * 1.2, [0, .08, 0]), WH, node="coaches_box"); add(box(C3(0, 0, 5.2), A3 * 2.0, O3 * 1.5, [0, .07, 0]), WH, node="coaches_box")
add(box(C3(0, -1.14, 3.1), A3 * 1.7, O3 * .05, [0, .42, 0]), WH, node="coaches_box"); add(box(C3(0, -1.14, 5.0), A3 * 1.7, O3 * .05, [0, .14, 0]), WH, node="coaches_box")
for a in (-1.65, 1.65): add(box(C3(a, 0, 3.9), A3 * .05, O3 * 1.2, [0, 1.24, 0]), WH, node="coaches_box")
add(box(C3(0, 1.15, 3.9), A3 * 1.7, O3 * .05, [0, 1.24, 0]), (150, 150, 146), node="coaches_box"); add(box(C3(0, -1.08, 4.2), A3 * 1.6, O3 * .02, [0, .68, 0]), (52, 62, 70), node="coaches_box")
# --- north of the main stand: the low flat-roofed building and the taller one with the blue roof against the stand's end (1986 aerial). They were one 27 m cube standing alone
[p.keep.fill(False) for p in g.prims if p.node == "old_stand"]
def block(px, h, roof, wall, front=None):
    q = [at(u_, v_, h) for u_, v_ in px]; m_ = np.mean(q, 0); up([w3(p, h) for p in q], roof, node="north_rooms")
    for i in range(4):
        a, b = q[i], q[(i + 1) % 4]; o = (a + b) / 2 - m_; f = front if i == 3 else None                    # side 3 faces the ground
        add(quad(w3(a, 0), w3(b, 0), w3(b, h + .35), w3(a, h + .35)), wall, node="north_rooms"); nn_ = o / np.linalg.norm(o) * .05; L_ = np.linalg.norm(b - a); k_ = int(L_ / 2.4)
        if f:
            for y0, y1 in f:
                for j in range(k_): t0, t1 = (j + .12) / k_, (j + .88) / k_; add(quad(w3(a + (b - a) * t0 + nn_, y0), w3(a + (b - a) * t1 + nn_, y0), w3(a + (b - a) * t1 + nn_, y1), w3(a + (b - a) * t0 + nn_, y1)), (48, 58, 68), node="north_rooms")
    return q
block([(485.6, 113.5), (513.1, 102.3), (533.8, 115.6), (506.3, 127.5)], 4.5, (206, 204, 196), (168, 160, 148), ((1.2, 2.6),)); block([(516.3, 125), (536.3, 115), (555, 124.4), (537.5, 135.6)], 10.0, (84, 108, 130), (112, 108, 104), ((1.0, 2.8), (4.6, 7.4)))

# --- the main stand: a near flat roof standing clear of posts, a raking brick end (photos of 1986 and of the empty ground)
for n_ in ("main_stand", "main_stand_end_block", "main_stand_sign", "west_seats", "apron_dirt"): [p.keep.fill(False) for p in g.prims if p.node == n_]
f0, f1 = at(554, 131, 11.3), at(647, 176, 11.3); u = (f1 - f0) / np.linalg.norm(f1 - f0); n = np.array([u[1], -u[0]]); n = n if n[0] < 0 else -n; Lm = np.linalg.norm(f1 - f0); D = float(np.median([np.dot(at(682, 161, 10.6) - f0, n), np.dot(at(575, 118, 10.6) - f0, n), 15.0])); print("main stand", Lm.round(1), "by", round(D, 1))
M = lambda s, d, y: np.array([*(f0 + u * s + n * d)[:1], y, (f0 + u * s + n * d)[1]]); RT = lambda d: 11.4 - .8 * d / D
cr = [M(-.6, -.4, RT(-.4)), M(Lm + .6, -.4, RT(-.4)), M(Lm + .6, D + .5, RT(D + .5)), M(-.6, D + .5, RT(D + .5))]; dn = np.array([0, -.32, 0]); uv = np.array([[0, 0], [Lm / 3.04, 0], [Lm / 3.04, D / 3.04], [0, D / 3.04]]); T4 = [[0, 1, 2], [0, 2, 3]]
add(np.array([[cr[i] for i in t] for t in T4]), None, "ms_sheet", np.array([uv[t] for t in T4]), "main_stand"); add(quad(*[c + dn for c in cr[::-1]]), (96, 92, 86), node="main_stand"); add(np.concatenate([quad(cr[i] + dn, cr[(i + 1) % 4] + dn, cr[(i + 1) % 4], cr[i]) for i in range(4)]), (188, 188, 184), node="main_stand")
for s in np.linspace(.4, Lm - .4, 10): add(np.concatenate([beam(M(s, .3, RT(.3) - .42), M(s, D - .2, RT(D) - .75), .16, .3), tube(M(s, D - .45, 8.2), M(s, D - .45, RT(D) - .5), .13, .13, 8)]), (104, 104, 100), node="main_stand")
N = 17; S0, S1 = 1.2, D - .9; sv = [.35]; ai = []; bays = 5
for b_ in range(bays):
    e = .35 + (Lm - .7) * (b_ + 1) / bays; m_ = np.linspace(sv[-1], e - (.6 if b_ < bays - 1 else 0), 4)[1:]; sv += list(m_)
    if b_ < bays - 1: ai.append(len(sv) - 1); sv.append(e + .6)
FR = np.array([M(s, S0, 0)[[0, 2]] for s in sv]); BK = np.array([M(s, S1, 0)[[0, 2]] for s in sv]); rows(g, FR, BK, .35, 8.0, N, ai, (112, 120, 126), (128, 126, 122), (104, 103, 102), (170, 166, 158), mat="plain", node="main_stand")
back = lambda z: [M(-.1, D, 0), M(Lm + .1, D, 0), M(Lm + .1, D, RT(D) - .3), M(-.1, D, RT(D) - .3)]; up(back(0), (255, 255, 255), "ms_brick", node="main_stand"); add(quad(M(.2, S1, 8.0), M(Lm - .2, S1, 8.0), M(Lm - .2, D, 8.0), M(.2, D, 8.0)), (128, 126, 122), node="main_stand")
for s in (0.0, Lm):
    for o in (-.14, .14): up([M(s + o, S0 - .2, 0), M(s + o, D, 0), M(s + o, D, RT(D) - .32), M(s + o, D - 3.6, RT(D - 3.6) - .32), M(s + o, D - 3.6, 7.6), M(s + o, S0 - .2, 1.5)], (255, 255, 255), "ms_brick", node="main_stand")
    add(np.concatenate([beam(M(s, S0 - .3, 1.55), M(s, D - 3.6, 7.65), .34, .22), beam(M(s, D - 3.6, 7.6), M(s, D - 3.6, RT(D - 3.6) - .32), .3, .2)]), (176, 62, 44), node="main_stand"); add(quad(M(s - .14, S0 - .2, 0), M(s + .14, S0 - .2, 0), M(s + .14, S0 - .2, 1.5), M(s - .14, S0 - .2, 1.5)), (170, 104, 84), node="main_stand")
for i in range(len(sv) - 1):        # the low panel along its foot, open at the steps: white, then red at the north end as in the photo
    if i in ai: continue
    c = (178, 66, 48) if sv[i] > .62 * Lm else (214, 212, 206); a, b = M(sv[i], S0 - .1, 0), M(sv[i + 1], S0 - .1, 0); h = np.array([0, 1.05, 0]); w = np.r_[n[0], 0, n[1]] * .08; add(np.concatenate([quad(a, b, b + h, a + h), quad(a + w, b + w, b + w + h, a + w + h), quad(a + h, b + h, b + w + h, a + w + h)]), c, node="main_stand")
a, b = at(564, 133, 11.6), at(589, 135, 11.6); a, b = w3(a, 11.75), w3(b, 11.75); h = np.array([0, 2.7, 0]); w = np.cross(b - a, [0, 1, 0]); w = w / np.linalg.norm(w) * .12; add(box((a + b + h) / 2, (b - a) / 2, h / 2, w), (190, 34, 36), node="main_stand_sign")
for t in (.06, .35, .65, .94): p = a + (b - a) * t; add(np.concatenate([beam(p - [0, .9, 0], p + [0, .1, 0], .12), beam(p + [0, 2.0, 0], p + np.r_[n[0], 0, n[1]] * 1.6 - [0, .85, 0], .08)]), STEEL, node="main_stand_sign")

# --- the open bench rows in front of it: they follow the fence, square ends, pale steps (photo)
v = np.concatenate([p.V.reshape(-1, 3) for p in fence]); v = v[v[:, 1] > .95][:, [0, 2]]; c0 = v.mean(0); th = np.arctan2(v[:, 1] - c0[1], v[:, 0] - c0[0]); rr = np.hypot(*(v - c0).T); bins = np.round(th / (2 * np.pi / 120)); K = np.arange(-60, 61); rad = np.array([rr[np.abs((bins - b_ + 60) % 120 - 60) < 1].max() for b_ in K]); from scipy.ndimage import gaussian_filter1d
TT = np.linspace(0, 2 * np.pi, 1441)[:-1]; RR = gaussian_filter1d(np.interp(TT, K * 2 * np.pi / 120, rad, period=2 * np.pi), 14, mode="wrap"); ring = c0 + np.stack([np.cos(TT), np.sin(TT)], 1) * RR[:, None]; tan = np.gradient(ring, axis=0); tan /= np.linalg.norm(tan, axis=1)[:, None]; nor = np.stack([tan[:, 1], -tan[:, 0]], 1); nor *= np.sign(((ring - c0) * nor).sum(1))[:, None]
w_ = ring[:, 0] < c0[0]; seg = np.flatnonzero(w_ & (ring[:, 1] < -5) & (ring[:, 1] > -80)); s1 = ring[seg]; nn = nor[seg]; ln = np.r_[0, np.cumsum(np.linalg.norm(np.diff(s1, axis=0), axis=1))]; st = [0.0]; ai = []; bays = 6
for b_ in range(bays):
    e = ln[-1] * (b_ + 1) / bays; st += list(np.linspace(st[-1], e - (.65 if b_ < bays - 1 else 0), 5)[1:])
    if b_ < bays - 1: ai.append(len(st) - 1); st.append(e + .65)
I = lambda A: np.stack([np.interp(st, ln, A[:, i]) for i in (0, 1)], 1); P0, N0 = I(s1), I(nn); N0 /= np.linalg.norm(N0, axis=1)[:, None]; print("bench rows", round(float(ln[-1]), 1), "m long")
rows(g, P0 + N0 * 1.3, P0 + N0 * (1.3 + 11 * .92), .3, 3.6, 11, ai, (108, 118, 126), (134, 131, 126), (110, 109, 108), (172, 168, 160), mat="plain", node="west_seats")
qb = P0 + N0 * (1.3 + 11 * .92 - .06)
for i in range(len(qb) - 1): add(np.concatenate([beam(w3(qb[i], h_), w3(qb[i + 1], h_), .05) for h_ in (4.1, 4.65)] + [beam(w3(qb[i], 3.6), w3(qb[i], 4.65), .05)]), STEEL, node="west_seats")

# --- the stepped timber bank behind the red wall, down to the courts: real steps (it was a slope with stones drawn on it)
[p.keep.fill(False) for p in g.prims if p.node == "north_terrace"]; NH, NL = [resample(np.array([at(u_, v_) for u_, v_ in L]), 8.0) for L in ([(484, 448), (560, 426), (650, 401)], [(493, 457), (570, 438), (650, 420)])]; m_ = min(len(NH), len(NL)); NH, NL = [np.stack([np.interp(np.linspace(0, 1, m_), np.linspace(0, 1, len(q)), q[:, i]) for i in (0, 1)], 1) for q in (NH, NL)]; NH = NH + (NL - NH) / np.linalg.norm(NL - NH, axis=1)[:, None] * .7
for r in range(7):
    p_, q_ = NL + (NH - NL) * r / 7, NL + (NH - NL) * (r + 1) / 7; y = .42 * (r + 1)
    for i in range(m_ - 1): add(quad(w3(p_[i], y - .42), w3(p_[i + 1], y - .42), w3(p_[i + 1], y), w3(p_[i], y)), (116, 96, 78), node="north_terrace"); add(quad(w3(p_[i], y), w3(p_[i + 1], y), w3(q_[i + 1], y), w3(q_[i], y)), (170, 150, 126), node="north_terrace")
    for i in (0, m_ - 1): add(quad(w3(p_[i], 0), w3(q_[i], 0), w3(q_[i], y), w3(p_[i], y)), (128, 108, 88), node="north_terrace")
for i in range(m_ - 1): add(quad(w3(NH[i], 0), w3(NH[i + 1], 0), w3(NH[i + 1], 2.94), w3(NH[i], 2.94)), (128, 108, 88), node="north_terrace")

# --- the asphalt inside the gates darker and greyer, the bare bank behind the north-west steps (photos)
for m in g.j["materials"]:
    if m["name"] == "apron_mat": m["pbrMetallicRoughness"]["baseColorFactor"] = [.62, .60, .60, 1]
    if m["name"] in ("north_wall_1_mat", "north_wall_2_mat"): m["pbrMetallicRoughness"]["baseColorFactor"] = [.46, .54, .54, 1]      # weathered, not bright red (1986 aerial)
    if m["name"] == "south_bank_mat": m["pbrMetallicRoughness"]["baseColorFactor"] = [.74, .72, .71, 1]
for L, c, y in (([(690, 392), (712, 322), (735, 318), (764, 330), (790, 345), (790, 372), (765, 398), (735, 402)], (156, 138, 116), .07), ([(738, 372), (770, 355), (790, 362), (786, 384), (757, 398)], (104, 112, 66), .09)):
    q = Polygon([at(u_, v_) for u_, v_ in L]).buffer(3).buffer(-3).intersection(footprint(g, skip=("boundary_fence",)).buffer(-.5)); 
    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(q)): e = np.array(t.exterior.coords)[:3]; add(np.array([[p[0], y, p[1]] for p in e])[None], None, "bank_earth" if y < .08 else "bank_grass", (e / 12)[None], "bank")
g.save(OUT + "/whitten.glb"); g = Kit(OUT + "/whitten.glb")

# ================================================================================================ the streets
k = Kit(BASE + "/whitten_backdrop_part1.glb"); old = land(k, mid=(146, -76))
pad = footprint(g, skip=("boundary_fence",)); hole = pad.buffer(-.6)
frame = Polygon([at(u, v) for u, v in ((-4, -4), (804, -4), (804, 572), (-4, 572))])
north = Polygon([(-300, 52), (-62, 58), (20, 78), (108, 104), (160, 112), (240, 72), (420, 60), (420, -420), (-300, -420)]); west = Polygon([(176, -288), (74, -286), (4, -284), (-10, -222), (-14, -128), (-30, -98), (20, -40), (120, -180)])      # today's pond, park paths and car park behind the curved stand: not there yet
region = shapely.union_all([frame, west]).buffer(.5).buffer(-.5).intersection(north)


def height(x, z):
    """Level with the ground's own floor beside the stands, running out to today's land at the edge of the picture and along the railway."""
    x, z = np.asarray(x, float), np.asarray(z, float); q = shapely.points(x, z); s = np.clip(shapely.distance(pad, q) / 85, 0, 1); s = s * s * (3 - 2 * s); e = np.clip(shapely.distance(region.boundary, q) / 30, 0, 1); e = e * e * (3 - 2 * e)
    t = old(x, z); return t + e * (1 - s) * (-.02 - t)


T = Town(k, region, height, hole)


def on(u, v, up=0.0):
    """Pixel -> the new land (up: metres above it)."""
    y = 0.0
    for _ in range(12): p = at(u, v, y + up); y = float(height(*p))
    return p


def pts(L, up=0.0): return np.array([on(u, v, up) for u, v in L])


def poly(L): return Polygon(pts(L)).buffer(0)


def road(L, w): return LineString(smooth(pts(L))).buffer(w / 2, cap_style="flat")


# the elevated road: its two edges, each corner at the deck's height there
LE = [((205, 0), 6.6), ((160, 48), 6.6), ((110, 102), 6.4), ((60, 154), 4.6), ((20, 194), 2.6), ((0, 216), 1.4)]; RE = [((270, 0), 6.6), ((230, 45), 6.6), ((180, 97), 6.4), ((124, 168), 4.6), ((72, 226), 2.6), ((40, 262), 1.4), ((0, 304), -.6)]
L_ = LineString([at(u, v, y) for (u, v), y in LE]); R_ = np.array([[*at(u, v, y), y] for (u, v), y in RE]); mid = []
for x, z, y in R_[:-1]: q = shapely.get_coordinates(L_.interpolate(L_.project(Point(x, z))))[0]; mid.append([(x + q[0]) / 2, y, (z + q[1]) / 2])
mid = np.array(mid); W = 2 * float(np.median([L_.distance(Point(x, z)) / 2 for x, z, _ in R_[1:-1]])); print("elevated road", round(W, 1), "m wide")
C = np.array([[-105, 0, 279.5], [-48, 0, 243], [8, 0, 212], *mid, [300, 0, -4], [350, 0, -38]]); C[:3, 1] = [float(old(*C[0, [0, 2]])) + .06, 5.2, 6.6]; C[-2:, 1] = [-1.9, float(old(*C[-1, [0, 2]])) + .06]
C = np.stack([smooth(np.c_[C[:, [0, 2]], C[:, 1]], 5.0)], 0)[0][:, [0, 2, 1]]; corridor = LineString(C[:, [0, 2]]).buffer(W / 2 + 5, cap_style="flat")
for p in k.prims:      # today's bridge deck and station ramps, and the roads drawn up on them
    if p.mat.startswith(("bridge", "road_")): c = p.V.mean(1); g_ = (c[:, 0] > -140) & (c[:, 0] < 290) & (c[:, 2] > 30) & (c[:, 2] < 235); g_[g_] &= (p.mat == "bridge") | (c[g_, 1] > old(c[g_, 0], c[g_, 2]) + 1.2); p.keep &= ~g_
bridges = LineString([(228, 62), (258, 52), (285, 78)]).buffer(13)
T.cut(region.union(bridges).buffer(.01), land=True); T.cut(corridor.difference(region), land=False)
wid = np.full(len(C), W); wid[:10] = np.linspace(31, W, 10); wid[-10:] = np.linspace(W, 31, 10)
lanes = [(o, False) for o in (-3.9, -7.2, 3.9, 7.2)] + [(o, True) for o in (-.8, .8, -W / 2 + 1.0, W / 2 - 1.0)]
xz = C[:, [0, 2]]; rail = lambda i: -10 < xz[i, 0] < 122; under = lambda i: 196 < xz[i, 0] < 226 and not rail(i); skirt = lambda i: not rail(i) and not under(i)
f, S = T.ribbon(C, wid, median=True, lanes=lanes, skirt=skirt, piers=[t for t in np.arange(0, 420, 21.0) if -8 < np.interp(t, np.r_[0, np.cumsum(np.linalg.norm(np.diff(xz, axis=0), axis=1))], xz[:, 0]) < 122])
for t in np.arange(12, S - 10, 34.0):
    for o in (-1, 1): a, b = f(t, o * (W / 2 + .15), 0), f(t, 0, 0); d = (b - a)[[0, 2]]; T.pole(a[0], a[2], 9.5, .13, d / np.linalg.norm(d) * 2.6, y=a[1] + .8)
rng = np.random.default_rng(86); PAINT = [(214, 212, 204), (222, 220, 214), (150, 40, 34), (52, 74, 112), (190, 178, 140), (120, 124, 126), (70, 96, 84), (206, 176, 96), (44, 46, 50)]
for u, v, o in ((198, 26, 0), (213, 35, 1), (223, 38, 1), (190, 58, 1), (195, 72, 1), (142, 118, 1), (134, 147, 1), (50, 217, 0), (29, 222, 0), (64, 209, 0), (50, 238, 1), (240, 10, 1)):
    p = at(u, v, 5.0); t = LineString(xz).project(Point(p)); a = f(t, 0, 0); b = f(t + 1, 0, 0); q = LineString(xz).distance(Point(p)); e = (b - a)[[0, 2]]; r = p - a[[0, 2]]; side = np.sign(e[0] * r[1] - e[1] * r[0]); c = f(t, side * np.clip(q, 2.2, W / 2 - 2.4), 0); T.car(c[0], c[2], np.arctan2(b[2] - a[2], b[0] - a[0]), PAINT[rng.integers(len(PAINT))], y=c[1] + .02)
# the slip road off it, down behind the Gordon Street stand
D = [(86, 214, 2.7), (81, 236, 2.4), (90, 262, 1.9), (110, 286, 1.4), (139, 313, .95), (170, 345, .55), (205, 382, .25), (238, 416, .1)]; D = np.array([[*at(u, v, y), y] for u, v, y in D]); D = smooth(D, 4.0)[:, [0, 2, 1]]
T.ribbon(D, 6.4, parapet=.8, skirt=lambda i: True, lanes=[(2.7, True), (-2.7, True)], thick=.6)

# the narrow road bridge over the railway
O = np.array([*[[*at(u, v, 5.2), 5.2] for u, v in ((275, 32), (300, 45), (330, 70))], [*at(352, 96, .6), .6]]); O = np.vstack([O[0] + (O[0] - O[1]) * 1.6, O]); T.ribbon(smooth(O, 5.0)[:, [0, 2, 1]], 5.0, col=(150, 148, 144), parapet=1.0, thick=.7, side=(150, 147, 140), piers=[12, 28, 44, 60])
# the loop road off its other side, today's own line
Lp = np.array([[226, 60, 1.0], [246, 53, -.8], [266, 55, -2.2], [281, 66, -3.2], [290, 82, -3.6]]); T.ribbon(smooth(Lp, 4.0)[:, [0, 2, 1]], 8.5, parapet=.8, skirt=lambda i: True, lanes=[(3.6, True), (-3.6, True)], thick=.6)

ASPH, OLDASPH, PATH, LAWN, DRY, YARD, CLAY, COURT = (112, 111, 113), (138, 134, 131), (178, 172, 162), (92, 108, 62), (140, 132, 92), (146, 134, 114), (158, 142, 122), (158, 96, 80)
T.lay(region, DRY, True)                                                                                   # rough grass where nothing else is seen
T.lay(poly([(90, 285), (345, 560), (330, 600), (-40, 600), (-40, 330), (30, 290)]), YARD, True)           # the back yards east of Gordon Street
T.lay(poly([(545, 85), (640, 145), (690, 175), (830, 150), (830, 20), (700, 20), (560, 45)]), YARD, True)
T.lay(poly([(486, 76), (532, 62), (570, 105), (555, 121), (520, 104)]), LAWN, True); T.lay(poly([(664, 128), (760, 100), (768, 112), (680, 137)]), LAWN, True); T.lay(poly([(690, 152), (800, 115), (830, 118), (830, 135), (705, 170)]), LAWN, True)
T.lay(poly([(640, 392), (690, 340), (740, 325), (830, 345), (830, 455), (735, 468), (712, 452), (672, 420)]), CLAY, True); T.lay(poly([(728, 372), (752, 352), (786, 356), (792, 380), (748, 392)]), LAWN, True)
T.lay(poly([(550, 575), (560, 528), (720, 466), (735, 448), (830, 415), (830, 468), (600, 552)]), LAWN, True)   # the palms' strip
T.lay(poly([(478, 494), (512, 512), (548, 575), (470, 575)]), YARD, True); T.lay(poly([(560, 545), (604, 530), (622, 548), (572, 565)]), OLDASPH)
STREETS = [road([(62, 250), (92, 282), (124, 312), (158, 345), (195, 386), (235, 430), (277, 470), (318, 512), (356, 553), (400, 602)], 11.5), road([(560, 602), (640, 558), (700, 533), (760, 510), (840, 480)], 13.0),
           road([(162, 169), (205, 157), (250, 146), (300, 134), (345, 120), (400, 105), (450, 84), (520, 61), (580, 40), (660, 10), (700, -8)], 7.6), road([(660, 6), (705, 38), (752, 62), (800, 96), (830, 130)], 8.0),
           road([(455, 86), (500, 112), (552, 122), (612, 118), (652, 146), (690, 172), (735, 200), (770, 225), (830, 268)], 6.4), road([(120, 260), (72, 232), (56, 205), (30, 172), (-10, 170)], 8.0), road([(356, 100), (370, 92), (400, 96)], 9.0)]
for r in STREETS: T.lay(r.buffer(2.6, cap_style="flat"), PATH)
LANE = road([(66, 420), (100, 462), (140, 505), (175, 548), (200, 580)], 3.6); T.lay(LANE, OLDASPH); T.lay(road([(66, 420), (95, 382), (120, 350)], 3.0), OLDASPH); T.lay(poly([(28, 422), (52, 404), (72, 404), (64, 424)]), OLDASPH)
T.lay(poly([(30, 300), (62, 290), (52, 318), (34, 342), (0, 345), (0, 318)]), OLDASPH)
T.lay(poly([(686, 160), (716, 172), (735, 192), (700, 200), (684, 190)]), OLDASPH); T.lay(poly([(735, 200), (770, 225), (830, 262), (830, 345), (800, 340), (776, 300), (772, 262), (755, 225)]), OLDASPH)  # where the cars park behind the curved stand
T.lay(poly([(352, 58), (385, 66), (396, 76), (372, 88), (350, 76)]), OLDASPH); T.lay(poly([(470, 40), (560, 5), (600, 20), (520, 50), (478, 56)]), OLDASPH); T.lay(poly([(376, 458), (470, 430), (500, 470), (410, 505), (384, 510)]), OLDASPH)
T.lay(poly([(135, 160), (150, 151), (180, 160), (160, 172)]), PATH)
CT = poly([(503, 483), (651, 420), (716, 464), (560, 531)]); T.lay(CT.buffer(.8), PATH); T.lay(CT, COURT)
for r in STREETS: T.lay(r, ASPH)
# ground between the picture's stands and the streets is the ground's own floor
T.lay(pad.buffer(7).difference(unary := shapely.union_all(STREETS + [CT])).intersection(Polygon(at(*q) for q in ((100, 250), (330, 480), (420, 470), (700, 420), (690, 300), (780, 300), (700, 180), (540, 95), (380, 95), (150, 170)))), (172, 160, 146))
T.pour()
for r, d in ((0, (3, 6)), (1, (3, 9)), (2, (3, 9)), (3, (3, 9))):
    L = [[(124, 312), (158, 345), (195, 386), (235, 430), (277, 470), (318, 512), (356, 553), (400, 602)], [(560, 602), (640, 558), (700, 533), (760, 510), (840, 480)], [(162, 169), (205, 157), (250, 146), (300, 134), (345, 120), (400, 105), (450, 84), (520, 61), (580, 40), (660, 10)], [(660, 6), (705, 38), (752, 62), (800, 96)]][r]
    T.line(smooth(pts(L)), .13, d)

# ------------------------------------------------------------------------------------------------ the court, its fence, the palms and sheds
E = np.array(shapely.get_coordinates(CT.exterior)); T.fence(E, 2.6, (60, 96, 80), solid=False, step=4.0)
T.fence(pts([(486, 484), (560, 454), (655, 414)]), 2.6, (64, 104, 84)); T.fence(pts([(716, 464), (655, 416)]), 2.2, (64, 104, 84))
T.line(pts([(536, 503), (610, 474)]), .1); T.line(pts([(590, 445), (655, 500)]), .1)
for u, v in ((532, 507), (560, 531), (643, 492), (718, 466), (580, 452), (651, 421)): p = on(u, v); T.pole(*p, 8.0, .12, (1.1, .4))
for i, (u, v) in enumerate(((626, 528), (653, 511), (680, 503), (706, 492), (730, 480), (783, 462), (806, 450))): T.palm(*on(u, v), h=4.6 + .4 * (i % 3), seed=i)
RED, BRICKRED, BROWN, TAN, GREY, PALE, WHITE, BLUE, GREEN, DARK = (172, 66, 50), (150, 72, 56), (118, 84, 74), (178, 132, 108), (160, 160, 158), (222, 224, 222), (255, 255, 250), (172, 198, 214), (134, 158, 148), (72, 76, 80)
CREAM, BRICK, SALMON, WEATHER = (206, 196, 172), (150, 86, 66), (196, 140, 112), (208, 204, 192)


def H(q, roof, wall, kind="hip", h=3.0, **kw): T.house([on(u, v, h) for u, v in q], roof, wall, kind, h, **kw)


def F(q, h=5.0, roof=WHITE, wall=CREAM, bays=1, **kw): T.shed([on(u, v, h) for u, v in q], h, roof, wall, bays, **kw)


# the sheds by the court
F([(410, 507), (459, 479), (540, 568), (482, 590)], 4.6, WHITE, WEATHER, 2, windows=True); F([(457, 479), (489, 500), (517, 527), (509, 536)], 4.0, WHITE, WEATHER); F([(400, 520), (410, 515), (468, 570), (455, 577)], 3.6, WHITE, WEATHER); F([(412, 487), (463, 466), (478, 480), (427, 501)], 4.4, WHITE, CREAM, windows=True); F([(376, 497), (400, 488), (405, 497), (385, 507)], 3.0, WHITE, CREAM)
F([(490, 485), (501, 481), (550, 523), (541, 531)], 2.8, (190, 200, 176), (176, 186, 160), rise=.5); H([(664, 408), (710, 394), (719, 402), (674, 419)], (168, 180, 186), SALMON, "skillion", 2.7, rise=.7, tile=False)
# the houses across Gordon Street
for q, r, w, kd, h in (([(76, 288), (98, 306), (80, 334), (52, 318)], RED, BRICK, "hip", 3.6), ([(30, 343), (80, 347), (67, 362), (11, 353)], DARK, CREAM, "flat", 3.2), ([(88, 344), (113, 349), (106, 359), (78, 356)], PALE, CREAM, "flat", 3.0), ([(20, 358), (55, 362), (40, 378), (8, 375)], TAN, BRICK, "hip", 3.0), ([(-8, 382), (24, 380), (34, 392), (5, 402)], RED, CREAM, "hip", 3.0),
                       ([(-6, 403), (30, 402), (28, 420), (-4, 424)], BRICKRED, BRICK, "hip", 3.0), ([(106, 364), (128, 350), (138, 356), (112, 370)], BROWN, WEATHER, "hip", 3.0), ([(118, 372), (145, 358), (155, 370), (123, 385)], TAN, WEATHER, "hip", 3.0), ([(100, 378), (108, 373), (120, 382), (111, 387)], GREY, WEATHER, "skillion", 2.6), ([(105, 390), (150, 373), (158, 380), (115, 398)], WHITE, WEATHER, "gable", 3.0),
                       ([(122, 398), (165, 382), (172, 393), (128, 407)], BLUE, WEATHER, "gable", 3.0), ([(127, 404), (175, 395), (183, 402), (136, 416)], (84, 104, 108), CREAM, "flat", 3.8), ([(136, 424), (182, 406), (194, 415), (148, 434)], PALE, WEATHER, "gable", 3.2), ([(160, 435), (195, 420), (208, 432), (172, 449)], RED, BRICK, "hip", 3.2), ([(160, 457), (212, 435), (223, 447), (175, 467)], RED, CREAM, "hip", 3.2), ([(180, 466), (228, 450), (235, 456), (190, 473)], RED, WEATHER, "gable", 3.0),
                       ([(192, 476), (238, 458), (246, 466), (200, 483)], RED, WEATHER, "gable", 3.0), ([(202, 485), (246, 468), (255, 477), (210, 494)], WHITE, WEATHER, "gable", 3.0), ([(177, 486), (190, 479), (194, 490), (184, 496)], RED, WEATHER, "gable", 2.8), ([(177, 505), (253, 478), (264, 492), (192, 520)], BROWN, SALMON, "hip", 6.0), ([(243, 515), (282, 502), (297, 515), (255, 531)], RED, BRICK, "hip", 3.2), ([(234, 526), (243, 520), (258, 532), (250, 540)], WHITE, WEATHER, "skillion", 2.7),
                       ([(251, 545), (304, 521), (311, 529), (262, 553)], RED, WEATHER, "gable", 3.0), ([(265, 560), (318, 535), (325, 542), (275, 569)], GREEN, WEATHER, "gable", 3.0), ([(282, 569), (335, 542), (342, 549), (295, 577)], RED, WEATHER, "gable", 3.0), ([(138, 463), (160, 455), (172, 468), (150, 479)], BLUE, WEATHER, "gable", 2.9), ([(102, 452), (145, 436), (150, 445), (108, 461)], GREY, CREAM, "gable", 3.0), ([(15, 471), (60, 460), (82, 497), (22, 506)], WHITE, CREAM, "gable", 4.2),
                       ([(15, 512), (55, 499), (60, 507), (20, 520)], GREY, TAN, "flat", 4.0), ([(70, 466), (95, 456), (103, 465), (75, 477)], PALE, WEATHER, "gable", 3.4), ([(33, 527), (75, 512), (83, 522), (40, 540)], RED, BRICK, "hip", 3.0), ([(46, 541), (95, 521), (105, 530), (56, 549)], PALE, WEATHER, "gable", 3.0), ([(68, 551), (110, 533), (117, 541), (80, 560)], DARK, WEATHER, "gable", 3.0), ([(141, 526), (155, 517), (175, 545), (160, 551)], (196, 150, 142), WEATHER, "gable", 2.9),
                       ([(200, 553), (218, 543), (226, 550), (206, 562)], BLUE, WEATHER, "skillion", 2.6), ([(15, 456), (38, 450), (42, 458), (18, 463)], RED, BRICK, "gable", 2.8), ([(110, 566), (150, 550), (160, 559), (120, 577)], RED, CREAM, "gable", 3.0), ([(66, 562), (110, 546), (118, 560), (80, 577)], PALE, WEATHER, "gable", 3.0), ([(110, 326), (118, 320), (123, 332), (114, 336)], BRICKRED, BRICK, "hip", 2.6), ([(747, 556), (757, 546), (778, 560), (764, 570)], RED, WEATHER, "hip", 3.0), ([(776, 546), (790, 538), (808, 549), (795, 560)], RED, WEATHER, "hip", 3.0)):
    H(q, r, w, kd, h, tile=r in (RED, BRICKRED, BROWN, TAN) and kd == "hip")
# behind the south end: the brick works, the station shed, the warehouses and houses behind the stands
F([(217, 114), (254, 102), (269, 113), (232, 124)], 7.5, (122, 86, 76), BRICK, 2, rise=.9, windows=True); F([(258, 104), (283, 98), (322, 112), (285, 124)], 3.6, CREAM, CREAM, rise=.5); F([(292, 97), (310, 93), (311, 103), (293, 109)], 6.0, CREAM, CREAM, rise=.4); F([(311, 90), (322, 90), (326, 99), (315, 104)], 7.0, WHITE, WHITE, rise=.4)
F([(373, 44), (460, 25), (480, 40), (390, 62)], 5.5, (182, 172, 166), CREAM, 1, rise=2.0); F([(404, 60), (456, 46), (464, 53), (412, 68)], 3.4, GREY, CREAM, windows=True, rise=.8); F([(542, 57), (582, 48), (611, 71), (580, 86)], 5.0, WHITE, CREAM, windows=True, rise=1.0); F([(588, 38), (650, 15), (707, 50), (632, 80)], 5.6, (176, 168, 158), CREAM, 3, rise=1.5); F([(700, 2), (770, -14), (815, 14), (743, 38)], 6.4, (186, 182, 176), BRICK, 3, rise=1.5)
F([(592, 85), (605, 83), (650, 118), (638, 124)], 3.8, WHITE, WHITE, rise=.7); F([(562, 118), (580, 98), (602, 107), (588, 117)], 4.2, PALE, CREAM, rise=1.0, windows=True)
for q, r, w, kd, h in (([(712, 75), (735, 68), (746, 78), (724, 86)], RED, CREAM, "hip", 3.0), ([(717, 97), (727, 87), (757, 81), (752, 95)], TAN, SALMON, "hip", 3.0), ([(685, 85), (700, 78), (720, 88), (707, 93)], GREY, WEATHER, "gable", 3.0), ([(700, 67), (715, 58), (723, 65), (706, 75)], GREEN, WEATHER, "gable", 3.0), ([(735, 119), (765, 112), (769, 119), (737, 130)], RED, WEATHER, "gable", 3.2), ([(762, 155), (802, 141), (806, 156), (774, 166)], PALE, WEATHER, "gable", 3.2), ([(654, 128), (664, 121), (672, 126), (660, 135)], PALE, WEATHER, "gable", 2.6),
                       ([(689, 143), (700, 138), (706, 148), (692, 153)], PALE, WEATHER, "gable", 2.6), ([(785, 45), (802, 37), (812, 50), (794, 58)], RED, WEATHER, "hip", 3.0), ([(752, 45), (788, 33), (794, 39), (764, 49)], GREEN, WEATHER, "gable", 3.0), ([(462, 96), (478, 84), (490, 92), (474, 103)], TAN, CREAM, "hip", 3.0), ([(778, 188), (800, 178), (812, 188), (790, 199)], PALE, WEATHER, "gable", 3.0)):
    H(q, r, w, kd, h, tile=kd == "hip")

# ------------------------------------------------------------------------------------------------ poles, cars, trees
ROADS = shapely.union_all(STREETS); KERB = ROADS.buffer(.9).boundary


def kerb(L):
    """Poles stand on the path beside a street, never in it."""
    return np.array([p if not ROADS.buffer(.6).contains(Point(p)) else KERB.interpolate(KERB.project(Point(p))).coords[0] for p in L])


T.wires(kerb(pts([(126, 322), (138, 340), (184, 384), (236, 440), (292, 494), (340, 540)]))); T.wires(kerb(pts([(430, 112), (560, 60), (712, 42)])))
for u, v in ((164, 334), (202, 372), (128, 296)): T.pole(*kerb([on(u, v, 0)])[0], 9.0, .1, [(2.0, .5), (-2.0, -.5)])
for u, v in ((750, 495), (640, 545), (369, 505), (424, 556)): T.pole(*kerb([on(u, v)])[0], 8.0, .1, (0.0, 1.8))
dr = lambda a, b: np.arctan2(*(on(*b) - on(*a))[::-1])
g0 = dr((235, 430), (318, 512))
for i in range(11): p = on(352 + 8.2 * i, 498 + 7.4 * i); T.car(*p, g0 + 1.05, PAINT[rng.integers(len(PAINT))])
for i in range(9): p = on(318 + 7.6 * i, 474 + 8.0 * i); T.car(*p, g0, PAINT[rng.integers(len(PAINT))]) if i % 3 != 2 else None
for i in range(10): p = on(768 + 3.0 * i, 241 + 7.4 * i); T.car(*p, g0 - 1.45, PAINT[rng.integers(len(PAINT))])
for i in range(9): p = on(420 + 11 * i, 79 - 3.9 * i); T.car(*p, dr((400, 105), (520, 61)), PAINT[rng.integers(len(PAINT))]) if i not in (4,) else None
for u, v, a in ((704, 178, 0), (640, 140, 0), (654, 148, 0), (690, 552, 0), (706, 545, 0), (720, 44, 0), (776, 70, 0), (735, 55, 0), (300, 137, 0)): T.car(*on(u, v), dr((560, 602), (840, 480)) if v > 400 else dr((612, 118), (690, 172)) if v > 100 and u > 500 else dr((660, 6), (752, 62)), PAINT[rng.integers(len(PAINT))])
for u, v, h, r in ((280, 137, 8, 2), (306, 126, 9, 2.2), (317, 122, 9, 2.2), (328, 118, 10, 2.3), (343, 118, 11, 2.6), (371, 112, 13, 3.2), (345, 72, 5, 3), (356, 80, 5, 3), (372, 88, 6, 3.4), (398, 82, 5, 2.6), (495, 100, 9, 5), (478, 103, 8, 4.5), (444, 98, 7, 3.6), (500, 40, 7, 4), (535, 36, 7, 4), (660, 92, 8, 5.5), (678, 104, 8, 5), (694, 102, 8, 5), (630, 134, 7, 3.6), (655, 146, 9, 4.4), (682, 158, 9, 4.2), (758, 98, 6, 3.6), (772, 98, 6, 3.6), (742, 72, 6, 4), (775, 60, 6, 3.6),
                   (742, 205, 11, 6), (762, 214, 10, 6), (752, 190, 10, 5.5), (782, 236, 9, 5.5), (800, 245, 8, 5), (735, 405, 7, 5.5), (752, 398, 6, 4.4), (548, 550, 5, 3.6), (530, 530, 4, 2.6), (592, 520, 4, 2.6), (16, 392, 6, 4), (112, 325, 6, 3.4), (152, 356, 5, 2.8), (128, 345, 4, 2.4), (86, 386, 6, 4.6), (62, 394, 6, 4.4), (108, 412, 6, 3.6), (32, 446, 7, 5), (62, 440, 7, 4.6), (130, 446, 5, 3), (155, 450, 5, 3.4), (128, 482, 6, 3.8), (112, 508, 8, 5.6), (126, 522, 8, 5.6), (272, 498, 6, 3.6), (252, 470, 5, 3), (264, 480, 6, 3.4), (281, 486, 5, 3), (302, 514, 5, 3), (318, 522, 6, 3.6), (330, 530, 5, 3),
                   (214, 548, 7, 4.6), (231, 552, 6, 4), (20, 535, 6, 4), (32, 546, 7, 4.6), (170, 566, 7, 4.8), (206, 415, 4, 2.4), (228, 446, 4, 2.6), (95, 445, 4, 2.4), (105, 480, 5, 3), (58, 512, 5, 3)): T.tree(*on(u, v), h, r)
for u, v, h in ((132, 270, 9), (168, 300, 11), (180, 315, 12), (244, 374, 12), (262, 395, 12), (282, 411, 11), (300, 430, 12), (315, 445, 12), (325, 455, 11)):      # the poplars between the stand's back wall and the street
    p = at(u, v, 7.0); i_ = np.argmin([np.hypot(*(p - b_)) for b_ in W1]); d_ = (W1[i_] - W0[i_]) / np.linalg.norm(W1[i_] - W0[i_]); p = p + d_ * max(0, 2.6 - np.dot(p - W1[i_], d_)); T.tree(p[0], p[1], h, 1.7)
# the reserve's trees stay where today's stand, away from the old streets
TREES_IN = west.difference(frame.buffer(4))
k.save(OUT + "/whitten_backdrop_part1.glb"); print({m: n for m, n in T.n.items()})
# today's trees inside the picture make way for the ones it shows
t = np.fromfile(os.path.join(os.environ.get("TREES", BASE), "backdrop_trees.bin"), "<f4").reshape(-1, 6); c = np.fromfile(os.path.join(os.environ.get("TREES", BASE), "backdrop_trees_col.bin"), "<f4").reshape(-1, 3)
out = ~shapely.contains_xy(shapely.union_all([region, corridor, LineString(D[:, [0, 2]]).buffer(8)]).difference(TREES_IN), t[:, 0], t[:, 2]); i_ = shapely.contains_xy(TREES_IN, t[:, 0], t[:, 2]); t = t.copy(); t[i_, 1] = height(t[i_, 0], t[i_, 2]); new = np.array(T.trees, "<f4"); green = c[np.random.default_rng(3).integers(len(c), size=len(new))]
np.concatenate([t[out], new]).astype("<f4").tofile(OUT + "/backdrop_trees.bin"); np.concatenate([c[out], green]).astype("<f4").tofile(OUT + "/backdrop_trees_col.bin"); print("trees", len(t), "->", int(out.sum()) + len(new))
