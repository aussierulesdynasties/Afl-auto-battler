"""env.py P1_IN P2_IN NEAR_IN OUTDIR [DATA] : the land, port and hill round Sky Stadium, after polish.py. (python, needs scipy and cv2)

P1_IN is the backdrop after polish.py AND after ../real_range.py (which lays the real shape of the far land):
    python tools/grounds/real_range.py sky -41.27301 174.7858677 sky_backdrop_part1.glb p1a.glb --wood 58,72,50 --rise 30 --blue 6000
DATA is env.npz beside this file (env_data.py): house and block footprints across the harbour, tree cover, container stacks, shoreline, light masts; places read off
the map and the aerial, nothing copied. What each part follows: the hill, Oriental Bay and Roseneath: x_Wellington_rail_yard_stadium_and_port and the 2024 photo from the
north; the yard and sheds: the same two and the aerial of 2026; the two cranes: their places off the aerial, their build measured in the two 2010 photos."""
import sys, os, io, math, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [p for p in (os.path.dirname(HERE), "D:/Temp/claude/wt_two/tools/grounds") if os.path.exists(os.path.join(p, "glbkit.py"))]
import cv2
from PIL import Image
from scipy.interpolate import LinearNDInterpolator
from glbkit import Kit, quad, box, beam, tube
P1, P2, NEAR, OUT = sys.argv[1:5]; D = np.load(sys.argv[5] if len(sys.argv) > 5 else os.path.join(HERE, "env.npz")); os.makedirs(OUT, exist_ok=True)
k, k2 = Kit(P1), Kit(P2); rng = np.random.default_rng(11); NEW = 0


def add(kit, *a, **q):
    global NEW; NEW += len(np.asarray(a[1]).reshape(-1, 3, 3)); kit.add(*a, **q)


# ------------------------------------------------------------------ the land's height
def corners(n): return np.unique(np.concatenate([p.V[p.keep].reshape(-1, 3) for p in k.prims if p.node.startswith(n)]).round(2), axis=0)
n_, f_ = corners("bg_near_ground"), corners("bg_far_terrain"); n_ = n_[np.hypot(n_[:, 0], n_[:, 2]) > 1]; f_ = f_[np.abs(f_[:, [0, 2]]).max(1) < 9000]; EDGE = np.abs(n_[:, [0, 2]]).max()
IN, IF = LinearNDInterpolator(n_[:, [0, 2]], n_[:, 1]), LinearNDInterpolator(f_[:, [0, 2]], f_[:, 1])
def land(x, z): x, z = np.asarray(x, float), np.asarray(z, float); i = np.maximum(abs(x), abs(z)) < EDGE - 4; return np.where(i, IN(x, z), IF(x, z))


# ------------------------------------------------------------------ 1 the far land's tone: dark bush where the aerial has trees, grey-green among the houses
seen, cov, half = D["seen"] > 0, D["cover"].astype("f4") / 255, float(D["cover_half"]); cs = cov.shape[0] / 2 / half; cx, cz = D["cover_mid"]
def cover(x, z):
    i, j = ((np.asarray(z) - cz + half) * cs).astype(int), ((np.asarray(x) - cx + half) * cs).astype(int); ok = (i >= 0) & (j >= 0) & (i < cov.shape[0]) & (j < cov.shape[1]); ok &= seen[i.clip(0, cov.shape[0] - 1), j.clip(0, cov.shape[1] - 1)]; return np.where(ok, cov[i.clip(0, cov.shape[0] - 1), j.clip(0, cov.shape[1] - 1)], 0), ok
lin = lambda c: np.where(np.asarray(c, float) / 255 <= .04045, np.asarray(c, float) / 255 / 12.92, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4)
for p in [p for p in k.prims if p.node == "bg_far_terrain"]:
    N, C, V = (k.acc(p.src["attributes"][a]).astype(float) for a in ("NORMAL", "COLOR_0", "POSITION")); C = C[:, :3]; c, ok = cover(V[:, 0], V[:, 2]); low = V[:, 1] < 1.2
    y = C @ [.2126, .7152, .0722]; town = lin((86, 95, 80)) * (y / .12).clip(.7, 1.25)[:, None]; bush = lin((43, 53, 37)) * (.85 + .3 * rng.random(len(V)))[:, None]; f = np.clip((c - .1) / .3, 0, 1)[:, None]; w = np.where(ok & (np.hypot(V[:, 0], V[:, 2]) < 4200), 1, 0)[:, None]
    C2 = C * (1 - w) + w * (town * (1 - f) + bush * f); T = p.T[p.keep]; p.keep[:] = False; k.new.setdefault(("bg_far_terrain", p.mat, True), []).append((V[T], N[T], np.zeros((len(T), 3, 2)), C2[T])); NEW += len(T)

# ------------------------------------------------------------------ 2 what is not there any more, and what hung in the air
beyond = lambda c: np.abs(c[:, [0, 2]]).max(1) > 1505
print("towers past the near land", k.drop("bg_bld_tower", "", beyond), "triangles out")
for p in k.find("bg_bld_tower_slabs"):      # the floor slabs' level faces but the topmost: under the next floor's glass, 40,000 triangles nobody can see
    m = p.V.mean(1); n = np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]); flat = np.abs(n[:, 1]) > .9 * np.linalg.norm(n, axis=1); cell = (m[:, [0, 2]] // 40).astype(int); _, i = np.unique(cell, axis=0, return_inverse=True); i = i.ravel(); t = np.full(i.max() + 1, -1e9); np.maximum.at(t, i, m[:, 1])
    from scipy.ndimage import maximum_filter
    g = cell - cell.min(0); H = np.full(g.max(0) + 1, -1e9); np.maximum.at(H, (g[:, 0], g[:, 1]), m[:, 1]); go = p.keep & flat & (n[:, 1] < 0); hid = p.keep & flat & (n[:, 1] > 0) & (m[:, 1] < H[g[:, 0], g[:, 1]] - 9); p.keep &= ~(go | hid); print("slab faces out", int((go | hid).sum()), "of", len(m))
def inside(a, b, c, d): return lambda q: (q[:, 0] > a) & (q[:, 0] < b) & (q[:, 2] > c) & (q[:, 2] < d)
GONE = [(66, 214, 354, 503), (94, 165, -243, -57), (170, 215, 505, 545), (150, 215, 655, 690), (-15, 9, -260, -225)]      # the hall and shed pulled down before 2024, two house shapes in the log and container yards
for g in GONE:
    for n in ("bg_clad", "bg_flash", "bg_roof", "bg_bld_house", "bg_bld_block"): k.drop(n, "", inside(*g))

YARD = [np.array(q, "f4") for q in ([(-128, -345), (-150, -300), (-108, -60), (-104, 60), (5, 210), (-40, 330), (60, 420), (60, 640), (-60, 640), (-60, 900), (-30, 955), (352, 898), (344, 800), (187, -60), (130, -300), (106, -400), (56, -620), (12, -850), (-20, -860), (-75, -740)],
                                    [(-300, -640), (-120, -760), (-88, -730), (-125, -560), (-128, -110), (-104, -50), (-104, 70), (-190, 380), (-285, 470), (-215, 300), (-166, 110), (-182, 20), (-250, -170), (-262, -300)])]
S = [p for p in k.prims if p.node.startswith(("bg_bld_house", "bg_roof_house"))]; c = np.concatenate([p.V.mean(1) for p in S]); ins = np.array([any(cv2.pointPolygonTest(q.reshape(-1, 1, 2), (float(x), float(z)), False) > 0 for q in YARD) for x, z in c[:, [0, 2]]]); i = 0
for p in S: p.keep &= ~ins[i:i + len(p.keep)]; i += len(p.keep)
print("house shapes in the yards out:", int(ins.sum()), "triangles")

# ------------------------------------------------------------------ 3 the houses and blocks across the harbour, each on its own footing
FW, FR, FT, BW, BR = ("facade_house_v0", "facade_house_v1"), "roof_house_metal", "roof_house_tile", ("facade_block_v0", "facade_block_v1"), "roof_block_flat"
WALL = [((236, 235, 229), 50), ((226, 220, 204), 16), ((206, 208, 208), 12), ((228, 210, 186), 7), ((190, 178, 160), 6), ((204, 170, 150), 4), ((160, 100, 80), 3), ((150, 160, 165), 2)]
ROOF = [((128, 131, 132), 34), ((92, 95, 98), 22), ((172, 174, 172), 16), ((152, 82, 62), 11), ((112, 60, 48), 5), ((78, 96, 84), 4), ((206, 206, 202), 4)]
def pick(t): w = np.array([q[1] for q in t], float); return np.array(t[rng.choice(len(t), p=w / w.sum())][0], float)
def walls(q, y0, y1, top):      # q (4, 2) corners in order; windows hang from the eaves, 3.2 m a storey, 3.6 m a bay
    V, U = [], []; s = 0
    for i in range(4):
        a, b = q[i], q[(i + 1) % 4]; L = np.hypot(*(b - a)); n = max(1, round(L / 3.6)); u0, u1 = 0, n; v0, v1 = (top - y0) / 3.2, 0
        V += [[(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1])], [(a[0], y0, a[1]), (b[0], y1, b[1]), (a[0], y1, a[1])]]; U += [[(u0, v0), (u1, v0), (u1, v1)], [(u0, v0), (u1, v1), (u0, v1)]]
    return V, U
B = {}
def put(m, V, U, c): b = B.setdefault(m, ([], [], [])); b[0].extend(V); b[1].extend(U); b[2].extend([[c] * 3] * len(V))
nh = nb = 0
for x, z, w, d, a, h, brick in D["houses"]:
    ca, sa = math.cos(a), math.sin(a); X = np.array([ca, sa]); Z = np.array([-sa, ca]); o = np.array([x, z]); q = np.array([o - X * w / 2 - Z * d / 2, o + X * w / 2 - Z * d / 2, o + X * w / 2 + Z * d / 2, o - X * w / 2 + Z * d / 2]); g = land(q[:, 0], q[:, 1])
    if not np.isfinite(g).all() or g.max() < .6: continue
    y0 = g.min() - 1.2
    if (h > 9.5 or w * d > 420) and not brick:        # a block: flat roof, a parapet
        top = g.mean() + h; c = np.array((188, 112, 84.)) if brick else pick(WALL[:3]); m = BW[int(rng.random() < .8)]; put(m, *walls(q[::-1], y0, top, top), c); y = top - .5; put(BR, [[(q[i][0], y, q[i][1]) for i in t] for t in ((0, 1, 2), (0, 2, 3))], [[tuple(q[i] * .125) for i in t] for t in ((0, 1, 2), (0, 2, 3))], pick(ROOF[:3])); nb += 1; continue
    top = max(g.mean() + h, g.max() + 2.6); c = np.array((188, 112, 84.)) if brick else pick(WALL); put(FW[int(rng.random() < .45)], *walls(q[::-1], y0, top, top), c); nh += 1
    if w < d: X, Z, w, d = Z, -X, d, w
    e = .35; r = min(.62 * d / 2, 3.2); hip = d * .42 if rng.random() < .55 else -e; W2, D2 = w / 2 + e, d / 2 + e; P = lambda u, v, y: (o[0] + X[0] * u + Z[0] * v, y, o[1] + X[1] * u + Z[1] * v)
    A_, B_, C_, D_ = P(-W2, -D2, top), P(W2, -D2, top), P(W2, D2, top), P(-W2, D2, top); R0, R1 = P(-w / 2 + hip, 0, top + r), P(w / 2 - hip, 0, top + r); t = [[A_, R1, B_], [A_, R0, R1], [C_, R0, D_], [C_, R1, R0], [D_, R0, A_], [B_, R1, C_]]
    rc = pick(ROOF); m = FT if rc[0] > 140 and rc[2] < 80 else FR; put(m, t, [[(v[0] * .33, (v[2] + v[1]) * .33) for v in s] for s in t], rc)
for m, (V, U, C) in B.items():
    V, U, C = np.array(V), np.array(U), np.array(C); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
    if m in (FR, FT, BR): f = n[:, 1] < 0; V[f], U[f] = V[f][:, [0, 2, 1]], U[f][:, [0, 2, 1]]
    add(k, m, V, uv=U, col=C, node="bg_hill_" + m)
print("across the harbour:", nh, "houses,", nb, "blocks")

# ------------------------------------------------------------------ 4 the bush: whole crowns on the land, never over water
old = sum(int(p.keep.sum()) for p in k2.prims if "trees_joined" in p.node)
mat = next(p.mat for p in k2.prims if "trees_joined" in p.node)
for p in k2.prims:
    if "trees_joined" in p.node: p.keep[:] = False
T = D["trees"]; y = land(T[:, 0], T[:, 1]); ok = np.isfinite(y) & (y > .9); T, y = T[ok], y[ok]; n = len(T); R = T[:, 2]; h = np.clip(R * rng.uniform(.95, 1.45, n), 4.5, 13)
ring = np.arange(5) * 2 * np.pi / 5; t0 = rng.uniform(0, 6.28, n)[:, None]; rad = lambda f: R[:, None] * f * rng.uniform(.82, 1.12, (n, 5)); j = rng.uniform(-.06, .06, (n, 5))
low, mid = (np.stack([T[:, :1] + rad(f) * np.cos(ring + t0 + s), y[:, None] + h[:, None] * (q_ + j * (q_ > 0)), T[:, 1:2] + rad(f) * np.sin(ring + t0 + s)], -1) for f, q_, s in ((.86, -.12, 0), (.84, .6, .6)))
top = np.stack([T[:, 0], y + h, T[:, 1]], -1)[:, None]; i = np.arange(5); i1 = (i + 1) % 5; Tp = np.repeat(top, 5, 1)
V = np.concatenate([np.stack([mid[:, i], Tp, mid[:, i1]], 2), np.stack([low[:, i], mid[:, i], low[:, i1]], 2), np.stack([low[:, i1], mid[:, i], mid[:, i1]], 2)], 1)
tone = np.where((T[:, 3] > .5)[:, None], (62, 74, 50), (52, 64, 45)) * rng.uniform(.82, 1.2, (n, 1)); C = tone[:, None, None] * (.72 + .42 * ((V[..., 1] - y[:, None, None]) / h[:, None, None]).clip(0, 1))[..., None]; nn = np.cross(V[:, :, 1] - V[:, :, 0], V[:, :, 2] - V[:, :, 0]); out = ((V.mean(2) - np.stack([T[:, 0], y + h * .3, T[:, 1]], -1)[:, None]) * nn).sum(-1) < 0; V[out] = V[out][:, [0, 2, 1]]; C[out] = C[out][:, [0, 2, 1]]
sec = (np.degrees(np.arctan2(T[:, 1], T[:, 0])) % 360 // 45).astype(int)
for s in range(8):
    v = V[sec == s].reshape(-1, 3, 3)
    if len(v): add(k2, mat, v, uv=np.stack([v[..., 0] * .35 + v[..., 1] * .2, v[..., 2] * .35 + v[..., 1] * .2], -1), node="bg_trees_joined_s%02d" % s, col=C[sec == s].reshape(-1, 3, 3))
print("bush:", n, "crowns", 15 * n, "triangles for", old, "shards")

# ------------------------------------------------------------------ 5 the ground: one even tone to each yard (the port asphalt, the gravel of the rail yard, the log yard's brown earth)
# the near land goes into the game with 5, 6 and 5 bits a colour: greys between those steps came out in lilac and green patches, so each tone sits on a step and the paint is flat (the shader gives it its grain)
ASPH, DARK, GRAV, EARTH, QUAY, DIRT = ((r * 255 / 31, g * 255 / 63, b * 255 / 31) for r, g, b in ((13, 27, 13), (10, 21, 10), (14, 28, 13), (12, 24, 11), (17, 34, 16), (13, 27, 12)))
AREAS = [(ASPH, [(-128, -345), (-156, -300), (-155, -270), (-134, -110), (-112, -50), (-110, 60), (-96, 110), (-60, 128), (5, 210), (-60, 290), (-150, 400), (-240, 500), (-330, 620), (-120, 600), (-60, 640), (-60, 900), (-30, 955), (60, 950), (150, 915), (280, 905), (352, 898), (344, 800), (187, -60), (130, -300), (106, -400), (56, -620), (12, -850), (-20, -860), (-75, -740)]),
         (GRAV, [(-350, -600), (-300, -640), (-120, -760), (-88, -730), (-125, -560), (-130, -345), (-152, -300), (-150, -270), (-128, -110), (-104, -50), (-104, 70), (-112, 140), (-130, 235), (-190, 380), (-285, 470), (-380, 580), (-440, 540), (-300, 400), (-215, 300), (-176, 205), (-166, 110), (-182, 20), (-215, -80), (-250, -170), (-262, -300), (-330, -380)]),
         (DARK, [(97, -243), (138, -250), (171, -45), (134, -32)]),
         (DIRT, [(165, 20), (198, 15), (250, 240), (232, 232), (205, 215), (170, 290), (185, 340), (175, 330), (150, 200), (165, 90), (150, 60)]),
         (EARTH, [(158, 40), (125, 88), (75, 145), (52, 190), (46, 235), (49, 320), (72, 430), (95, 555), (116, 616), (135, 622), (253, 590), (228, 500), (205, 430), (182, 335), (166, 290), (182, 255), (206, 216), (212, 172), (190, 120), (178, 75), (172, 45)]),
         (QUAY, [(224, 251), (250, 250), (300, 500), (302, 585), (292, 585), (285, 500)])]
def paint(a, half, soft):       # a (px, px, 3) sRGB, half its half width in metres
    px = a.shape[0]; s = px / 2 / half
    for c, P in AREAS:
        m = np.zeros((px, px), "u1"); cv2.fillPoly(m, [((np.array(P, float) + half) * s * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = cv2.GaussianBlur(m.astype("f4") / 255, (0, 0), soft * s)[..., None]; a[:] = a * (1 - m) + np.array(c, float) * m
    return a
im = next(m for m in k.j["images"] if m["name"] == "ground_baked"); a = np.array(Image.open(io.BytesIO(k.raw(im["bufferView"]))).convert("RGB")).astype("f4"); wet = (a[..., 2] > a[..., 0] + 14) & (a[..., 0] < 80); b = paint(a.copy(), 1500., .7)
f = io.BytesIO(); Image.fromarray(b.clip(0, 255).astype("u1")).save(f, "WEBP", quality=90, method=6); k.blobs["ground_baked"] = f.getvalue(); im["_blob"] = "ground_baked"; im.pop("bufferView")
im = Image.open(NEAR).convert("RGBA"); a = np.array(im).astype("f4"); al = a[..., 3]; g = cv2.medianBlur(a[..., :3].astype("u1"), 31).astype("f4"); g = cv2.GaussianBlur(g, (0, 0), 1.2); xx = (np.arange(a.shape[1]) + .5) / a.shape[1] * 640 - 320; far = np.clip((-150 - xx) / 20, 0, 1)[None, :, None]
oval = cv2.GaussianBlur((np.hypot(xx[None] / 66, xx[:, None] / 86) < 1).astype("f4"), (0, 0), 1.5)[..., None]; keep = a[..., :3].copy(); a[..., :3] = paint(g, 320., .35) * (1 - oval) + keep * oval; Image.fromarray(a.clip(0, 255).astype("u1")).save(os.path.join(OUT, "near_land.webp"), "WEBP", quality=92, method=6)

# ------------------------------------------------------------------ 6 the port: a straight quay, log stacks, containers, two cranes, the light masts, the sheds
k.paint("port_paint", (255, 255, 255), rough=.75); G = .13; PP = "port_paint"
def solid(V, c, node): add(k, PP, V, col=np.broadcast_to(np.array(c, float), (len(V), 3, 3)), node=node)
Q = D["quay"]; V = []        # the quay: a level edge 5 m wide and a wall down into the water
d = np.gradient(Q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); nrm = np.stack([-d[:, 1], d[:, 0]], 1); mid_ = Q.mean(0); nrm *= np.sign(((np.array([100., 200.]) - Q) * nrm).sum(1).mean())
for i in range(len(Q) - 1): a, b, c, e = Q[i], Q[i + 1], Q[i + 1] + nrm[i + 1] * 5, Q[i] + nrm[i] * 5; V += [*quad((a[0], G + .04, a[1]), (b[0], G + .04, b[1]), (c[0], G + .04, c[1]), (e[0], G + .04, e[1])), *quad((a[0], -4, a[1]), (b[0], -4, b[1]), (b[0], G + .04, b[1]), (a[0], G + .04, a[1])), *quad((a[0], G + .34, a[1]), (b[0], G + .34, b[1]), (b[0], G + .04, b[1]), (a[0], G + .04, a[1]))]
solid(np.array(V), (138, 133, 124), "bg_port_quay")
ql = D["quay_line"]; ql = ql[np.argsort(ql[:, 1], kind="stable")]; xq = lambda z: np.interp(z, ql[:, 1], ql[:, 0])
def edge(V):      # the land's own ragged shore: what stuck out past the quay goes under the water, what fell short comes up to it
    z = V[:, 2]; r = (z > -868) & (z < 800); o_ = V[:, 0] - xq(z); V[r & (o_ > .5) & (o_ < 75) & ((z > -720) | (o_ < 25)), 1] = -6; V[r & (o_ <= .5) & (o_ > -40) & (V[:, 1] < .1), 1] = .1; return V
k.bend("bg_near_ground", "ground", edge)
# logs: rows of cut trunks lying across the row, 2.4 to 3.8 m high; the trunks' ends show on the long sides
g = np.random.default_rng(2); S = 256; tx = np.zeros((S, S * 2, 3), "f4") + (52, 40, 30)
for r in range(9):      # left half: ends; right half: trunks from the side
    for c in range(9): cv2.circle(tx, (int((c + .5 * (r % 2)) * S / 8.5 + g.integers(-2, 3)) % S, int((r + .3) * S / 8.5)), int(g.uniform(11, 15)), tuple(float(v) for v in np.array((176, 142, 102)) * g.uniform(.8, 1.12)), -1, cv2.LINE_AA)
    y0 = int(r * S / 8.5); q = g.uniform(.78, 1.12)
    for yy in range(28): tx[min(S - 1, y0 + yy), S:] = np.array((146, 116, 84)) * q * (.45 + .6 * math.sin(math.pi * (yy + 1) / 29))
f = io.BytesIO(); Image.fromarray(tx.clip(0, 255).astype("u1")).save(f, "PNG"); k.paint("port_logs", (255, 255, 255), rough=.95, tex=f.getvalue()); V, U = [], []
for x0, z0, x1, z1, w in D["logs"]:
    a, b = np.array([x0, z0]), np.array([x1, z1]); L = np.hypot(*(b - a)); u = (b - a) / L; s = np.array([-u[1], u[0]]); n = max(1, round(L / 5)); hs = np.random.default_rng(int(x0 * 7 + z0)).uniform(2.4, 3.8, n)
    for i in range(n):
        p, q = a + u * L * i / n, a + u * L * (i + 1) / n - u * .25; h = hs[i]; A, B_, C_, D_ = p - s * w / 2, q - s * w / 2, q + s * w / 2, p + s * w / 2; H = lambda c, y: (c[0], y, c[1]); W_ = np.hypot(*(q - p)) / 4.2; hh = h / 4.2; ti = q - p
        IA, IB, IC, ID = A + ti * .1, B_ - ti * .1, C_ - ti * .1, D_ + ti * .1      # the top drawn in, as a stack slumps
        for c0, c1, t1, t0, u0, u1 in ((A, B_, IB, IA, 0, .5 * min(1, W_)), (C_, D_, ID, IC, 0, .5 * min(1, W_)), (B_, C_, IC, IB, .52, .98), (D_, A, IA, ID, .52, .98)):
            v = quad(H(c0, G - .1), H(c1, G - .1), H(t1, G + h), H(t0, G + h)); V.append(v); U.append([[(u0, hh), (u1, hh), (u1, 0)], [(u0, hh), (u1, 0), (u0, 0)]])
        V.append(quad(H(IA, G + h), H(IB, G + h), H(IC, G + h), H(ID, G + h))); U.append([[(.52, 0), (.52, W_), (.98, W_)], [(.52, 0), (.98, W_), (.98, 0)]])
V, U = np.concatenate(V), np.concatenate([np.array(u, float) for u in U]); add(k, "port_logs", V, uv=U, node="bg_port_logs"); print("logs", len(D["logs"]), "rows", len(V))
PAL = np.array([(150, 62, 48), (52, 88, 142), (186, 136, 58), (222, 222, 216), (120, 128, 132), (60, 122, 118), (128, 44, 44), (44, 60, 96)], float); V, C = [], []
A_ = math.radians(10.2); ex, ez = np.array([math.cos(A_), 0, -math.sin(A_)]), np.array([math.sin(A_), 0, math.cos(A_)])
for x, z, r, g_, b, t, hi in D["boxes"]:
    lu, lv = (1.22, 6.05) if t < .5 else (6.05, 1.22); top = PAL[np.argmin(((PAL - (r * .86, g_ * .86, b * .86)) ** 2).sum(1))]
    for q in range(int(hi)):
        c = top if q == int(hi) - 1 or rng.random() < .45 else PAL[rng.choice(8, p=(.24, .2, .12, .16, .08, .06, .08, .06))]; bx = box((x, G + 1.3 + q * 2.6, z), ex * lu, (0, 1.27, 0), ez * lv); m = bx[..., 1].mean(1) > G + .1 + q * 2.6; V.append(bx[m]); C.append(np.broadcast_to(c * .84 * rng.uniform(.9, 1.05), (m.sum(), 3, 3)))
V, C = np.concatenate(V), np.concatenate(C); add(k, PP, V, col=C, node="bg_port_boxes"); print("containers", int(D["boxes"][:, 6].sum()), len(V))
WHITE, RED = (226, 228, 228), (170, 46, 44)
def crane(x, z, ang):      # x, z: middle of the landside rail's two legs; +o out over the water, +l along the quay
    o, l, u = np.array([math.cos(ang), 0, -math.sin(ang)]), np.array([math.sin(ang), 0, math.cos(ang)]), np.array([0, 1., 0]); P = lambda a, b, y: np.array([x, 0, z]) + o * a + l * b + u * (y - 1.3 * (y > 10)); W, R_ = [], []; g0, s = 21., 8.8; b_ = lambda *q: W.append(beam(*q)); r_ = lambda *q: R_.append(beam(*q))
    for e in (-1, 1):
        sl = e * s
        for a in (0, g0): b_(P(a, sl, 1.8), P(a, sl * .93, 45), 1.5, 1.2); r_(P(a, sl - 2.6, .9), P(a, sl + 2.6, .9), 1.3, 1.5)       # legs on red bogies
        b_(P(0, sl * .97, 18.4), P(g0, sl * .97, 18.4), 1.1, 1.9); b_(P(0, sl * .97, 19.4), P(g0, sl * .93, 44), .9); b_(P(g0, sl * .93, 45), P(g0 + .4, e * 2.2, 62), .9); b_(P(g0 + .4, e * 2.2, 62), P(0, sl * .93, 45), .8)     # portal beam, brace, the A frame
        b_(P(-24, e * 3.1, 44), P(g0 + 2, e * 3.1, 44), .7); b_(P(-24, e * 3.1, 40.5), P(g0 + 2, e * 3.1, 40.5), .7)
        for q in range(9): a0 = -24 + q * 5.2; b_(P(a0, e * 3.1, 40.5), P(a0 + 2.6, e * 3.1, 44), .3); b_(P(a0 + 2.6, e * 3.1, 44), P(a0 + 5.2, e * 3.1, 40.5), .3)
        rt, tp = P(g0 + 2, e * 3.1, 45), P(g0 + 12, e * 3.1, 84); ro, to = P(g0 + 5.4, e * 3.1, 43.5), P(g0 + 15.6, e * 3.1, 83.2); cut = .86          # the boom, raised
        for a, c in ((rt, tp), (ro, to)): m = a + (c - a) * cut; b_(a, m, .7); r_(m, c, .7)
        for q in range(11): f0, f1 = q / 11, (q + 1) / 11; (r_ if f0 > cut - .05 else b_)(rt + (tp - rt) * f0, ro + (to - ro) * f1, .3)
        b_(P(g0 + .4, e * 2.2, 61.5), rt + (tp - rt) * .42, .35)
    for a in (0, g0): b_(P(a, -s, 42.5), P(a, s, 42.5), 1.2, 1.6); b_(P(a, -s, 5.4), P(a, s, 5.4), 1.0, 1.3)
    for q in range(6): f0 = q / 5; b_(P(g0 + 2 + 10 * f0, -3.1, 45 + 39 * f0), P(g0 + 2 + 10 * f0, 3.1, 45 + 39 * f0), .35)
    r_(P(g0 + .4, -3, 62.4), P(g0 + .4, 3, 62.4), 1.6, 1.2); r_(P(-24, -3.6, 42.2), P(-24, 3.6, 42.2), 1.4, 3.6); W.append(box(P(-6.5, 0, 47.4), o * 3.6, u * 2.4, l * 7.2))        # machinery house behind the landside legs
    solid(np.concatenate(W), WHITE, "bg_port_cranes"); solid(np.concatenate(R_), RED, "bg_port_cranes")
for c in D["cranes"]: crane(*c)
for x, z in D["masts"]:
    y = float(land(x, z)); V = [tube((x, y - .3, z), (x, y + 30, z), .32, .16, 6), box((x, y + 30.2, z), (1.1, 0, 0), (0, .3, 0), (0, 0, 1.1))]; solid(np.concatenate(V), (214, 216, 216), "bg_port_masts")
# the sheds: low gables and their own colours (2024 photo from the north; roofs off the aerial)
def shed(gone, q, eave, rise, wall, roof, along):      # q: four corners in order; along: which side the ridge runs with
    for n in ("bg_clad", "bg_roof_block_far", "bg_flash", "bg_roof_plant"): k.drop(n, "", inside(gone[0] - 3, gone[1] + 3, gone[2] - 3, gone[3] + 3))
    q = np.array(q, float); q = q if along == 0 else np.roll(q, -1, 0); a, b, c, d = q; m0, m1 = (a + d) / 2, (b + c) / 2; e = eave; H = lambda p, y: (p[0], y, p[1]); W, U, R_, UR = [], [], [], []
    for p0, p1 in ((a, b), (b, c), (c, d), (d, a)): L = np.hypot(*(p1 - p0)) / 12; W.append(quad(H(p0, -.4), H(p1, -.4), H(p1, e), H(p0, e))); U.append([[(0, 0), (L, 0), (L, e / 12)], [(0, 0), (L, e / 12), (0, e / 12)]])
    W += [np.array([[H(b, e), H(c, e), H(m1, e + rise)]]), np.array([[H(d, e), H(a, e), H(m0, e + rise)]])]; U += [[[(0, 0), (1, 0), (.5, .3)]]] * 2
    L, S_ = np.hypot(*(b - a)) / 12, np.hypot(*(m0 - a)) / 12; R_ = [quad(H(a, e), H(b, e), H(m1, e + rise), H(m0, e + rise)), quad(H(c, e), H(d, e), H(m0, e + rise), H(m1, e + rise))]; UR = [[[(0, 0), (L, 0), (L, S_)], [(0, 0), (L, S_), (0, S_)]]] * 2
    W, R_ = np.concatenate(W), np.concatenate(R_); mid = np.array([*q.mean(0)]); mid = np.array([mid[0], e / 2, mid[1]])
    for V, u, c, m in ((W, np.concatenate([np.array(x, float) for x in U]), wall, "clad_block"), (R_, np.concatenate([np.array(x, float) for x in UR]), roof, "roof_block_far")):
        n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); f = ((V.mean(1) - mid) * n).sum(1) < 0; V[f], u[f] = V[f][:, [0, 2, 1]], u[f][:, [0, 2, 1]]; add(k, m, V, uv=u, col=np.broadcast_to(np.array(c, float), (len(V), 3, 3)), node="bg_sheds_" + m)
for s in ("CREAM", "MAIN", "NORTH", "GREY", "WHARF", "SMALL"):
    q = D["shed_" + s]; g, e = q[:4], q[4:8]; c = D["shedcol_" + s] * .82; shed(g, q[8:16].reshape(4, 2), e[0], e[1], c[:3], c[3:], int(e[2]))      # (a fifth under the photo's own sunlit tones: the game's sun is brighter)
# the other clad sheds were brick red; the aerial and the 2024 photo have them pale grey
def recol(node, mat, sel, col):
    for p in k.find(node, mat):
        if "COLOR_0" not in p.src["attributes"]: continue
        c = k.acc(p.src["attributes"]["COLOR_0"]); i = np.unique(p.T[p.keep & sel(p.V.mean(1), c[p.T[:, 0]] / 65535.)]); A = k.j["accessors"][p.src["attributes"]["COLOR_0"]]; v = k.j["bufferViews"][A["bufferView"]]; w = c.shape[1]; assert v.get("byteStride") in (None, w * 2) and A["componentType"] == 5123
        c = c.copy(); c[i, :3] = (lin(col) * 65535).astype("u2"); o = v.get("byteOffset", 0) + A.get("byteOffset", 0); bb = bytearray(k.b); bb[o:o + c.nbytes] = c.astype("<u2").tobytes(); k.b = bytes(bb); print("sheds repainted", len(i))
recol("bg_clad_block", "", lambda m, c: (c[:, 0] > c[:, 1] * 2.2), (196, 197, 193))
k.save(os.path.join(OUT, "sky_backdrop_part1.glb")); k2.save(os.path.join(OUT, "sky_backdrop_part2.glb")); print("new triangles", NEW)

# the near trees: none on the port's yards or out over the harbour (the scan had cranes, stacks and boats there)
T_ = os.path.dirname(sys.argv[2]); t = np.fromfile(os.path.join(T_, "backdrop_trees.bin"), "<f4").reshape(-1, 6); c = np.fromfile(os.path.join(T_, "backdrop_trees_col.bin"), "<f4").reshape(len(t), -1); o = t[:, 0] - xq(t[:, 2]); bad = (o > -60) & (t[:, 2] > -900) & (t[:, 2] < 900)
t[~bad].tofile(os.path.join(OUT, "backdrop_trees.bin")); c[~bad].tofile(os.path.join(OUT, "backdrop_trees_col.bin")); print("near trees", len(t), "taken out", bad.sum())
