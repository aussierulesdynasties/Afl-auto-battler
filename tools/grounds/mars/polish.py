"""Mars Stadium, Ballarat (finished 2026 ground), from the untouched files to the finished ones:   python polish.py BASE_DIR OUT_DIR

BASE_DIR holds mars_part1.glb, the seats' places (seats_*.bin) and trees.bin, trees_col.bin. Places off the straight-down aerial (metres: x east,
z south), heights and finishes off two drone photos of September and October 2026 and the stands' own photos of 2026:
- a raking concrete wall 1.05 m over the steps at both ends of every bank of seats, a black mesh rail along the front of the first row
- the lower tier runs on between the two new stands; the terrace of low white steps at the scoreboard end; the scoreboard where it stands
- the north roof is a white band 10.4 m deep; the clubrooms' grey roof runs up behind it; the two new roofs are grey metal
- the land from the fence to the streets: the all-blue athletics track, car park, gravel verge, paddock, and the buildings on it
"""
import io, json, math, os, sys
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, "..")]
from glbkit import Kit, quad, box, beam, tube
BASE, OUT = sys.argv[1], sys.argv[2]; UP = np.array([0, 1.0, 0])
D = json.load(open(os.path.join(HERE, "qa", "fence_curve.json"))); CX, CY = D["centre"]; C = D["coef"]
J = {s["name"]: s for s in json.load(open(os.path.join(HERE, "model", "mars.json")))["stands"]}


def _r(t):
    j = np.arange(1, (len(C) - 1) // 2 + 1); a, b = np.array(C[1::2]), np.array(C[2::2]); return C[0] + a @ np.cos(j * t) + b @ np.sin(j * t), (-j * a) @ np.sin(j * t) + (j * b) @ np.cos(j * t)


def P(b, d, y=0.0):
    """The point d m out from the fence at bearing b (degrees from the middle), y up."""
    a = math.radians(b); t = a
    for _ in range(40):
        r, _d = _r(t); e = (math.atan2(CX + r * math.sin(t), CY + r * math.cos(t)) - a + math.pi) % (2 * math.pi) - math.pi; t -= e
        if abs(e) < 1e-10: break
    r, dr = _r(t); x, n = CX + r * math.sin(t), CY + r * math.cos(t); dx, dy = dr * math.sin(t) + r * math.cos(t), dr * math.cos(t) - r * math.sin(t); L = math.hypot(dx, dy); nx, ny = -dy / L, dx / L
    if nx * x + ny * n < 0: nx, ny = -nx, -ny
    return np.array([x + nx * d, y, -(n + ny * d)])


def out(b): v = P(b, 1) - P(b, 0); return v / np.linalg.norm(v)
def along(b): o = out(b); return np.array([-o[2], 0, o[0]])          # clockwise from the air: the way the bearing grows
def bearing(c): return np.degrees(np.arctan2(c[:, 0], -c[:, 2])) % 360
def span(b0, b1, step=2.0): n = max(1, round(math.radians(b1 - b0) * 80 / step)); return np.linspace(b0, b1, n + 1)
def between(b, a, c): return (b - a) % 360 < (c - a) % 360


def noise(n, scale, seed):
    f = np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n))); a = np.real(np.fft.ifft2(f * np.exp(-(k * scale) ** 2 * 6))); return (a - a.mean()) / a.std()


def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
def tile(soft, n=512):
    a = (.84 + .05 * noise(n, 1.5, 4) + .05 * noise(n, 9, 5) + .05 * noise(n, 60, 6)) if soft else (.90 + .03 * noise(n, 1.2, 1) + .025 * noise(n, 24, 2) + .02 * noise(n, 90, 3)); return png(np.repeat(np.clip(a, .3, 1)[..., None], 3, 2) * 255)


k = Kit(BASE + "/mars_part1.glb"); before = sum(int(p.keep.sum()) for p in k.prims); hard, soft = tile(False), tile(True)
LAND = dict(asphalt=((128, 127, 127), hard), gravel=((172, 164, 154), hard), concrete=((176, 173, 166), hard), track=((26, 104, 212), hard), court=((120, 134, 124), hard), lawn=((104, 122, 58), soft), dry=((148, 142, 92), soft), earth=((160, 124, 88), soft), bark=((158, 104, 70), soft))
for n_, (c_, t_) in LAND.items(): k.paint("land_" + n_, c_, rough=.95, tex=t_)
k.paint("line_white", (232, 233, 230), rough=.9); k.paint("wall_white", (222, 222, 216), rough=.8); k.paint("steel_dark", (52, 55, 58), rough=.6, metal=.2); k.paint("roof_grey", (172, 178, 184), rough=.55, metal=.2)
k.paint("sheet_white", (236, 237, 236), rough=.55); k.paint("hedge", (78, 96, 48), rough=1.0, tex=soft)
m_ = np.zeros((64, 64, 4), "u1"); yy, xx = np.mgrid[:64, :64]; m_[..., :3] = 24; m_[..., 3] = 255 * (((xx + yy) % 32 < 6) | ((xx - yy) % 32 < 6)); k.paint("mesh_black", (255, 255, 255), rough=.7, tex=png(m_), cut=True)
W3 = lambda q, y: np.array([q[0], y, q[1]], float)
def add(m, *V, node="polish"): V = np.concatenate([np.asarray(v, float).reshape(-1, 3, 3) for v in V]); k.add(m, V, uv=V[..., [0, 2]] / 3.0, node=node)
def upright(m, *V, s=3.0):
    """Walls: the tile runs along the wall and up it."""
    V = np.concatenate([np.asarray(v, float).reshape(-1, 3, 3) for v in V]); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); h = np.cross(UP, n); L = np.linalg.norm(h, axis=1, keepdims=True); h = np.where(L > 1e-6, h / np.maximum(L, 1e-9), [[1.0, 0, 0]])
    k.add(m, V, uv=np.stack([np.einsum("nij,nj->ni", V, h) / s, np.where(np.abs(n[:, 1:2]) > np.linalg.norm(n, axis=1, keepdims=True) * .9, V[..., 2], -V[..., 1]) / s], -1), node="polish")


# ================================================================================================ rails and end walls
def endwall(b, sg, prof, t=.25, over=1.05, foot=0.0, gap=.02):
    """A raking wall at the end of a bank of seats: prof [(d, y tread)...] rising outward, its top `over` above the steps; it stands on the end's outer side (sg -1: the low bearing)."""
    a = along(b) * sg; F = [P(b, d) + a * gap for d, _ in prof]; Yt = [y + over for _, y in prof]; foot = np.broadcast_to(foot, len(prof)); V = []
    for i in range(len(prof) - 1):
        p, q = F[i], F[i + 1]; lo, hi = (UP * foot[i], UP * foot[i + 1]), (UP * Yt[i], UP * Yt[i + 1])
        for o in (0, t): V.append(quad(p + a * o + lo[0], q + a * o + lo[1], q + a * o + hi[1], p + a * o + hi[0]))
        V.append(quad(p + hi[0], q + hi[1], q + a * t + hi[1], p + a * t + hi[0]))
        if foot[i] > .01: V.append(quad(p + lo[0], q + lo[1], q + a * t + lo[1], p + a * t + lo[0]))
    for i in (0, -1): V.append(quad(F[i] + UP * foot[i], F[i] + a * t + UP * foot[i], F[i] + a * t + UP * Yt[i], F[i] + UP * Yt[i]))
    upright("conc_wall", *V)
    r = 0.022      # the pipe rail along its top
    top = [f + a * t / 2 + UP * (y + .12) for f, y in zip(F, Yt)]; R = [tube(top[i], top[i + 1], r, n=5) for i in range(len(top) - 1)]
    for i in range(len(top) - 1):
        L = np.linalg.norm(top[i + 1] - top[i])
        for u in np.linspace(0, 1, max(2, int(L / 1.5) + 1)): c = top[i] + (top[i + 1] - top[i]) * u; R.append(tube(c - UP * .14, c, .018, n=4))
    add("steel_galv", *R)


def meshrail(b0, b1, d, y, h=1.0, clear=()):
    """A black mesh fence 1 m high on the front edge of a tier: posts every 2.4 m, a top and a bottom bar."""
    bs = span(b0, b1, 2.4); T = []; M = []; U = []; s = 0.0
    for i, b in enumerate(bs):
        T.append(tube(P(b, d, y), P(b, d, y + h), .025, n=5))
        if i + 1 == len(bs): break
        a, c = P(b, d, y), P(bs[i + 1], d, y); L = np.linalg.norm(c - a); M.append(quad(a + UP * .05, c + UP * .05, c + UP * h, a + UP * h)); U.append(quad((s, 0, 0), (s + L, 0, 0), (s + L, h, 0), (s, h, 0))[..., :2] / .16); s += L
        T += [tube(a + UP * v, c + UP * v, .02, n=5) for v in (h, .05)]
    k.add("steel_dark", np.concatenate(T), node="polish"); k.add("mesh_black", np.concatenate(M), uv=np.concatenate(U), node="polish")


W, N, E = J["west"], J["north"], J["east"]
def depth(S, b):       # how far back a stand's back wall is from the fence
    if "ring" in S and S["ring"][1]: return S["ring"][1] - S["back_in"]
    return S["back_rel"]
wz = lambda d, S, dep: S["z_seat"][0] + (S["z_seat"][1] - S["z_seat"][0]) * np.clip((d - 2.4) / (dep - .4 - 2.4), 0, 1)
for S, ends in ((W, (252, 304)), (N, (324,)), (E, (458,))):
    dep = depth(S, 0)
    for b in ends: endwall(b, -1 if b == S["b0"] else 1, [(2.4, S["z_seat"][0] + .15), (dep - .4, S["z_seat"][1] + .15)])
for S in (W, N, E): meshrail(S["b0"] + .1, S["b1"] - .1, 2.44, S["z_seat"][0])
for n_, ends in (("new_se", (100.5, 139.5)), ("new_s", (150.5, 187.5))):
    S = J[n_]; bk = np.array(S["back"]); fr = lambda b: np.linalg.norm(P(b, 0))
    meshrail(S["b0"] + .1, S["b1"] - .1, 2.44, 1.2)
    for b, sg in zip(ends, (-1, 1)):
        rb = np.interp(b, bk[:, 0], bk[:, 1]) - fr(b); n = 7
        endwall(b, sg, [(8.6, 5.55), (rb - .3, 5.4 + 6.6 * np.clip((rb - 9.0) / (max(rb, 15.6) - 9.0), 0, 1) * (1 if rb > 14 else .55) + .15)], foot=4.2)
        if b in (100.5, 187.5): endwall(b, sg, [(2.4, 1.35), (7.4, 4.35), (8.6, 4.4)])


# ================================================================================================ the lower tier between the new stands
B0, B1 = 139.5, 150.5; bs = span(B0, B1, 1.5); T = []; R_ = []
for i in range(len(bs) - 1):
    a, c = bs[i], bs[i + 1]; q = lambda d0, y0, d1, y1: quad(P(a, d0, y0), P(c, d0, y0), P(c, d1, y1), P(a, d1, y1)); R_.append(q(2.4, 0, 2.4, 1.2))
    for r in range(6):
        d = 2.4 + 5 * r / 6; T.append(q(d, 1.2 + .6 * r, d + 5 / 6, 1.2 + .6 * r)); R_.append(q(d + 5 / 6, 1.2 + .6 * r, d + 5 / 6, 1.2 + .6 * (r + 1) if r < 5 else 4.4))
    T.append(q(7.4, 4.4, 11.0, 4.4)); R_.append(q(11.0, 0, 11.0, 4.4))
bm = (B0 + B1) / 2; w = math.degrees(.6 / 82)
for r in range(6):        # the aisle: a half step in front of each row
    d = 2.4 + 5 * r / 6; y = 1.2 + .6 * r; h = .3 if r < 5 else .1; T.append(box(P(bm, d + 5 / 6 - .2, y + h / 2), along(bm) * .6, UP * h / 2, out(bm) * .2))
upright("conc_wall", *R_); add("conc_tread", *T)
meshrail(B0 + .1, B1 - .1, 2.44, 1.2); meshrail(B0 + .1, B1 - .1, 10.95, 4.4)
NEW = []
for r in range(6):
    d = 2.4 + 5 * r / 6 + .42; y = 1.2 + .6 * r; rad = np.linalg.norm(P(bm, d) - P(bm, 0) + P(bm, 0) - np.array([CX, 0, -CY])); st = math.degrees(.5 / np.linalg.norm(P(bm, d)))
    for sd in (-1, 1):
        b = bm + sd * (w + st * .55)
        while B0 + .35 < b < B1 - .35: NEW.append((b, d, y)); b += sd * st


# ================================================================================================ the seats
seats = {f[6:-4]: np.fromfile(BASE + "/" + f, "<f4").reshape(-1, 12).copy() for f in sorted(os.listdir(BASE)) if f.startswith("seats_") and f.endswith(".bin")}
nv = seats["seat_navyblue"]; b_ = np.degrees(np.arctan2(nv[:, 3], -nv[:, 11])) % 360; ref = nv[np.argmin(np.abs(b_ - 138.5) + 9 * np.abs(nv[:, 7] - 1.2))]; o = out(138.5)
R0 = ref[[0, 1, 2, 4, 5, 6, 8, 9, 10]].reshape(3, 3); at0 = P(np.degrees(np.arctan2(ref[3], -ref[11])) % 360, 0); d0 = np.linalg.norm(np.array([ref[3], 0, ref[11]]) - at0); a0 = math.atan2(o[0], o[2]); rows_ = []
for b, d, y in NEW:
    o = out(b); g = math.atan2(o[0], o[2]) - a0; G = np.array([[math.cos(g), 0, math.sin(g)], [0, 1, 0], [-math.sin(g), 0, math.cos(g)]]); p = P(b, d - .42 + (d0 - 2.4), y); M = G @ R0; rows_.append(np.c_[M, p].ravel())
seats["seat_navyblue"] = np.r_[nv, np.array(rows_, "<f4")]
q_ = seats["seat_navyblue"]; seats["seat_navyblue"] = q_[np.hypot(q_[:, 3] + .375 * q_[:, 2] - 63.87, q_[:, 11] + .375 * q_[:, 10] - 66.85) + np.abs(q_[:, 7] - 10.02) > .3]      # one seat stood under a roof strut


# ================================================================================================ roofs
ring = lambda c: between(bearing(c), 324, 384) & (c[:, 2] < 0)
for m in ("roof_skylit", "roof_soffit", "fascia", "steel_white", "fascia_dark"): k.drop("roofs", m, ring)
k.move("roofs", "roof_skylit", lambda c: between(bearing(c), 383.9, 459), "roof_white"); k.move("roofs", "roof_white", lambda c: (c[:, 2] > 12) & (c[:, 0] > -12) & (bearing(c) > 99.5), "roof_grey")
bs = span(324, 384, 1.6); top = []; und = []; fas = []; uvs = []; s = 0.0; z0, z1, dN = 7.2, 9.05, 10.4
for i in range(len(bs) - 1):
    a, c = bs[i], bs[i + 1]; L = np.linalg.norm(P(c, 5) - P(a, 5)); q = lambda d0, y0, d1, y1: quad(P(a, d0, y0), P(c, d0, y0), P(c, d1, y1), P(a, d1, y1)); top.append(q(.15, z0, dN, z1)); uvs.append(quad((s, 0, 0), (s + L, 0, 0), (s + L, dN, 0), (s, dN, 0))[..., :2] / 6); s += L
    und.append(q(.15, z0 - .35, dN, z1 - .35)); fas += [q(.15, z0 - .45, .15, z0 + .05), q(dN, z1 - .6, dN, z1 + .05)]
    k.add("roof_flat", q(dN - .4, 8.5, 14.2, 8.62), uv=uvs[-1], node="polish")       # the clubrooms' grey roof runs up to the white one
k.add("roof_white", np.concatenate(top), uv=np.concatenate(uvs), node="polish"); add("roof_soffit", *und)
for b in (324, 384): fas.append(quad(P(b, .15, z0 - .45), P(b, dN, z1 - .45), P(b, dN, z1 + .05), P(b, .15, z0 + .05)))
add("sheet_white", *fas); ST = []
for b in span(325, 383, 8.0): ST += [beam(P(b, .5, z0 - .5), P(b, 13.6, z1 - .75), .22, .45), beam(P(b, 13.55, 5.2), P(b, 5.6, z0 + .35), .18, .28)]
add("steel_white", *ST)
# the west stand's north end: the white lift tower stops under the roof; an open dark steel stair in place of the solid block
k.bend("buildings", "paint_white", lambda V: np.where(V[:, 1:2] > 9, V * [1, 0, 1] + [0, 10.6, 0], V)); k.drop("buildings", "conc_tread"); k.drop("buildings", "conc_wall")
c0 = np.array([-79.8, 0, -58.25]); u = P(304, 20) - P(304, 5); u /= np.linalg.norm(u); v = along(304); S_ = []; c0 = np.array([-76.0, 0, -55.5]) + v * 6.6
pt = lambda i, j, y: c0 + u * i + v * j + UP * y
for i in (-2.9, 2.9):
    for j in (-1.4, 1.4): S_.append(beam(pt(i, j, 0), pt(i, j, 11.2), .2, .2))
fl = 8.1 / 6
for n_ in range(6):
    y0_, y1_ = n_ * fl, (n_ + 1) * fl; sg = 1 if n_ % 2 == 0 else -1; j = -.7 * sg
    for s_ in range(8): S_.append(box(pt(sg * (-1.75 + 3.5 * (s_ + .5) / 8), j, y0_ + fl * (s_ + 1) / 8 - .03), u * .22, UP * .03, v * .62))
    for e in (-.66, .66): S_.append(beam(pt(-1.75 * sg, j + e, y0_ + .02), pt(1.75 * sg, j + e, y1_ + .02), .05, .26)); S_.append(beam(pt(-1.75 * sg, j + e, y0_ + 1.05), pt(1.75 * sg, j + e, y1_ + 1.05), .05, .05))
    S_.append(box(pt(sg * 2.35, 0, y1_ - .06), u * .6, UP * .06, v * 1.4))
    for h in (.55, 1.05): S_.append(beam(pt(sg * 2.92, -1.4, y1_ + h), pt(sg * 2.92, 1.4, y1_ + h), .05, .05))
for h in (11.2,): S_ += [beam(pt(-2.9, j, h), pt(2.9, j, h), .15, .2) for j in (-1.4, 1.4)] + [beam(pt(i, -1.4, h), pt(i, 1.4, h), .15, .2) for i in (-2.9, 2.9)]
S_.append(quad(pt(-3.0, -1.5, 11.35), pt(3.0, -1.5, 11.35), pt(3.0, 1.5, 11.35), pt(-3.0, 1.5, 11.35)))
k.add("steel_dark", np.concatenate(S_), node="polish")
# the new stands' towers: none at the scoreboard end; beside the east stand a slim brick lift tower, reached by a deck at the walkway's level
k.drop("stands", "conc_core"); k.drop("stands", "conc_wall", lambda c: (c[:, 1] > 13.8) & (c[:, 1] < 15.2) & (((c[:, 0] < -8) & (c[:, 2] > 90)) | ((c[:, 0] > 70) & (c[:, 2] < 13) & (c[:, 2] > 2))))
upright("brick_core", box((85.3, 4.3, 7.0), (1.7, 0, 0), (0, 4.3, 0), (0, 0, 1.7))); add("conc_wall", box((85.3, 8.7, 7.0), (1.85, 0, 0), (0, .12, 0), (0, 0, 1.85)))
DK = [P(98.5, 8.6)[[0, 2]], P(100.35, 8.6)[[0, 2]], P(100.35, 15.4)[[0, 2]], np.array([87.0, 15.2]), np.array([87.0, 8.7]), np.array([83.6, 8.7]), np.array([82.2, 11.6])]
add("conc_tread", *[np.array([W3(c, 4.4) for c in np.array(t.exterior.coords)[:3]]) for t in shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(DK)))]); n_ = len(DK)
for i in range(n_):
    if i in (1, 4): continue
    a, b = W3(DK[i], 0), W3(DK[(i + 1) % n_], 0); m_ = (a + b) / 2; upright("conc_wall", box(m_ + UP * (2.75 if i != 0 else 2.2), (b - a) / 2, UP * (2.75 if i != 0 else 2.2), np.cross((b - a) / np.linalg.norm(b - a), UP) * .1))
upright("conc_wall", quad(P(100.4, 8.6), P(100.4, 15.4), P(100.4, 15.4, 4.4), P(100.4, 8.6, 4.4)))


# ================================================================================================ the scoreboard end
k.drop("stands", "grass_bank"); far = lambda c: between(bearing(c), 188.6, 251.2) & (np.hypot(c[:, 0], c[:, 2]) > 70)
for m in ("conc_wall", "paving"): k.drop("stands", m, far)
bs = span(191, 250.5, 2.0); V = []; Er = []
for i in range(len(bs) - 1):
    a, c = bs[i], bs[i + 1]; q = lambda d0, y0, d1, y1: quad(P(a, d0, y0), P(c, d0, y0), P(c, d1, y1), P(a, d1, y1))
    for r in range(4): d = 1.2 + .95 * r; V += [q(d, .22 * r, d, .22 * (r + 1)), q(d, .22 * (r + 1), d + .95, .22 * (r + 1))]
    Er += [q(5.0, .88, 7.5, .86), q(7.5, .86, 15, -.03)]
upright("wall_white", *V); k.add("land_earth", np.concatenate(Er), uv=np.concatenate(Er)[..., [0, 2]] / 12, node="land")
for b, sg in ((191, -1), (250.5, 1)): add("wall_white", quad(P(b, 1.2, 0), P(b, 5.0, 0), P(b, 5.0, .88), P(b, 1.2, .22))); add("land_earth", quad(P(b, 5.0, 0), P(b, 14.6, 0), P(b, 7.5, .86), P(b, 5.0, .88)))
meshrail(191.2, 250.3, 7.4, .86, 1.2)
k.drop("videoboard", ""); A, B = np.array([-57.0, 95.4]), np.array([-70.9, 91.7]); d = (B - A) / np.linalg.norm(B - A); n = np.array([-d[1], d[0]]); n = n if n @ -A > 0 else -n
at = lambda s_, o_, y: W3(A + d * s_ + n * o_, y); L = np.linalg.norm(B - A); H = 16.5; mid = lambda s_, o_, y: at(s_, o_, y)
bx = lambda s0, s1, o0, o1, y0, y1: box(at((s0 + s1) / 2, (o0 + o1) / 2, (y0 + y1) / 2), W3(d, 0) * (s1 - s0) / 2, UP * (y1 - y0) / 2, W3(n, 0) * (o1 - o0) / 2)
add("roof_grey", bx(0, .45, -1.6, 0, 0, H), bx(L - .45, L, -1.6, 0, 0, H), bx(.45, L - .45, -1.6, 0, H - .5, H), bx(.45, L - .45, -1.6, -.25, 0, 5.6), bx(.45, L - .45, -1.6, -1.45, 5.6, H - .5))
add("screen_off", bx(.45, L - .45, -.5, -.12, 6.6, H - .5)); add("steel_dark", bx(.45, L - .45, -.6, -.3, 5.6, 6.6))


# ================================================================================================ the land
oval = Polygon([P(b, .1)[[0, 2]] for b in np.arange(0, 360, 1.0)]); k.drop("concourse", "")
layers = []
def lay(m, poly, hole=None): p = (poly if hasattr(poly, "geom_type") else Polygon(poly)).buffer(0); layers.append((m, p if hole is None else p.difference(hole)))
KERB = [(107, -200), (108.5, -150), (111.5, -50), (114, 0), (120.5, 50), (127, 100), (133, 150), (139.5, 200), (152, 318)]; WEST = [(-147, 289), (-143, 250), (-137, 200), (-127, 150), (-121, 100), (-116, 50), (-111, 0), (-108, -60)]
SITE = Polygon(KERB + [(60, 316), (0, 309), (-60, 302)] + WEST + [(-92, -62), (-92, -102), (-115, -112), (-115, -119), (-97, -136), (-86, -152), (-82, -188), (15, -188), (15, -200)]).buffer(0)
FENCE = [(84, -200), (88, -140), (90, -45), (95, 0), (99, 50), (104, 90), (110, 150), (119, 230), (130, 316)]
lay("dry", SITE); lay("gravel", KERB[::1] + FENCE[::-1])
lay("earth", [(-72, 88), (-58, 100), (-46, 108), (-42, 131), (-60, 138), (-48, 180), (-40, 150), (0, 138), (60, 141), (76, 160), (100, 200), (117, 240), (128, 300), (119, 230), (110, 150), (104, 90), (99, 50), (70, 40), (0, 85), (-40, 80)])
lay("gravel", [(90, -45), (95, 0), (99, 50), (104, 90), (108, 126), (70, 128), (40, 120), (-6, 116), (-6, 100), (40, 80), (70, 40), (78, 6), (80, -20)]); lay("gravel", [(-115, -108), (-95, -117), (-80, -131), (-66, -142), (-60, -147), (-60, -155), (-70, -160), (-78, -188), (-83, -188), (-88, -152), (-97, -136), (-115, -118)])
lay("asphalt", [(-61, -148), (-30, -154), (-5, -163), (8, -169), (18, -171), (18, -187), (82, -185), (82, -98), (90, -98), (90, -44), (92, -20), (70, -20), (40, -70), (-50, -60), (-66, -42), (-108, -40), (-104, -56), (-86, -62), (-64, -62), (-64, -101), (-57, -104)]); lay("asphalt", [(58, -169), (72, -160), (86, -151), (110, -150), (110, -140), (88, -140), (58, -150)])
lay("concrete", Polygon([P(b, 13)[[0, 2]] for b in np.arange(0, 360, 1.0)])); lay("asphalt", [P(b, 13)[[0, 2]] for b in np.arange(252, 306, 2.0)] + [P(b, 26)[[0, 2]] for b in np.arange(306, 251, -2.0)])
lay("concrete", [(40, -97), (67, -97), (67, -60), (72, -60), (72, -47), (62, -40), (45, -72)])
lay("dry", [(-108, -60), (-111, 0), (-116, 42), (-106, 40), (-106, 0), (-98, -44), (-88, -62)]); lay("dry", [(-92, -102), (-115, -112), (-95, -117), (-80, -131), (-66, -142), (-60, -147), (-57, -106), (-66, -101), (-86, -101)])
lay("court", [(-87, -100), (-65, -100), (-64, -63), (-86, -63)])
lay("concrete", [(-85, -112), (-93, -113), (-76, -104), (-58, -104), (-58, -100), (-86, -100)])
YEL = [[(62, -167), (82, -172), (82, -153), (74, -157)], [(61, -155), (66, -154), (78, -144), (84, -141), (70, -142)]]
BED = [[(16, -156), (17, -160), (28, -161), (30, -156), (25, -146), (20, -142.5), (12, -142.5), (4, -138), (0, -132), (-2, -126), (-11, -126), (-10, -132), (-5, -141), (0, -146), (10, -152)], [(38, -154), (36, -149), (31, -141), (29, -130), (32, -121), (28, -121), (26, -128), (26, -140), (32, -149), (36, -155)],
       [(4, -112.5), (14, -116), (30, -115.5), (32, -112), (22, -114.2), (8, -112)], [(44, -161), (54, -161), (54, -153), (44, -153)]]
for p in YEL + BED: lay("bark", p)
lay("lawn", Point(13, -130).buffer(8, 16)); lay("lawn", [(-10, -178), (12, -178), (15, -170), (-8, -164)])
for x, z in ((-17, -149), (-31, -147), (-47, -144)): lay("lawn", LineString([(x - 4, z + 1), (x + 4, z - 1)]).buffer(1.1))
DECK = Polygon([(-50, 187), (-48, 183), (-37, 175), (-28, 165), (-18, 153), (-5, 144.5), (8, 141.5), (25, 143), (53, 145.5), (59, 149), (66, 158), (75, 169.5), (90, 192), (100, 208), (110, 224), (116, 235), (118.5, 245), (118, 255), (113, 266), (104, 281), (92, 295), (82, 303), (70, 308), (58, 309.5), (45, 308.5), (35, 306), (27, 303.5), (15, 287), (0, 263), (-14, 243), (-30, 217), (-42, 197)])
lay("dry", [(-140, 262), (-34, 290), (-34, 300), (-60, 300), (-146, 288)])
lay("concrete", LineString([(-124, 80), (-95, 104), (-82, 126), (-72, 142), (-60, 155), (-40, 158), (-24, 152), (-10, 141)]).buffer(1.3)); lay("concrete", LineString([(-60, 155), (-64, 190), (-60, 215), (-44, 262), (-36, 300)]).buffer(1.3))
lay("concrete", DECK.buffer(1.0)); lay("track", DECK); lay("lawn", [(40, 167), (92, 246), (32, 285), (-20, 205)])
cov = oval; Y = -0.02
for m, p in layers[::-1]:
    q = p.intersection(SITE).difference(cov); cov = cov.union(p.intersection(SITE)); T = []
    if q.is_empty: continue
    x0, z0, x1, z1 = q.bounds; X, Z = np.meshgrid(np.arange(math.floor(x0 / 40), math.ceil(x1 / 40)) * 40.0, np.arange(math.floor(z0 / 40), math.ceil(z1 / 40)) * 40.0)
    for g in shapely.intersection(q, shapely.box(X.ravel(), Z.ravel(), X.ravel() + 40, Z.ravel() + 40)):
        for t in ([] if g.is_empty else shapely.get_parts(shapely.constrained_delaunay_triangles(g))):
            if t.area > 1e-3: e = np.array(t.exterior.coords)[:3]; u_, v_ = e[1] - e[0], e[2] - e[0]; T.append(e if u_[0] * v_[1] - u_[1] * v_[0] < 0 else e[::-1])
    T = np.array(T); k.add("land_" + m, np.stack([T[..., 0], np.full(T.shape[:2], Y), T[..., 1]], -1), uv=T / (12.0 if LAND[m][1] is soft else 7.0), node="land")

# lines: the track's lanes, the car park's bays
def strip(pts, w, y=0.0, closed=False):
    g = LineString(pts + pts[:1] if closed else pts).buffer(w / 2, cap_style="flat", join_style="mitre"); return [np.array([[e[0], y, e[1]] for e in np.array(t.exterior.coords)[:3]]) for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g))]
ax = np.array([.5497, .8353]); nx = np.array([-ax[1], ax[0]]); c0 = np.array([36.0, 225.75]); LN = []; LANE = []
for i in range(9):
    r = 36.5 + 1.22 * i; th = np.linspace(-90, 90, 25); half = [c0 + ax * (42.2 + r * math.cos(math.radians(t))) + nx * r * math.sin(math.radians(t)) for t in th]; other = [c0 - ax * (42.2 + r * math.cos(math.radians(t))) - nx * r * math.sin(math.radians(t)) for t in th]
    LANE += strip([tuple(p) for p in half + other], .1, closed=True)
for x, z0_, z1_ in ((49, -150, -112), (65, -139, -104), (80.5, -139, -101)):
    if x != 80.5: LN += strip([(x, z0_), (x, z1_)], .12)
    for z in np.arange(z0_, z1_ + .1, 2.6): LN += strip([(x - (5 if x != 80.5 else 0), z), (x + (5 if x != 80.5 else -5), z)], .12)
for (xa, za), (xb, zb), w0, w1 in (((-26, -141), (-28, -116), -5, 5), ((-58.5, -141), (-54.5, -112), 0, 5), ((-42, -143), (-46, -118), -5, 5)):
    a_, b_2 = np.array([xa, za]), np.array([xb, zb]); L_ = np.linalg.norm(b_2 - a_); e = (b_2 - a_) / L_; f = np.array([-e[1], e[0]]) * (-1 if e[1] > 0 else 1); f = f if f[0] > 0 else -f; LN += strip([tuple(a_), tuple(b_2)], .12)
    for s_ in np.arange(0, L_ + .1, 2.6): LN += strip([tuple(a_ + e * s_ + f * w0), tuple(a_ + e * s_ + f * w1)], .12)
for x, z in (((-84, -98), (-67, -65)),): LN += strip([(-84, -98), (-67, -98), (-66.5, -65), (-83.5, -65)], .1, closed=True) + strip([(-84, -87), (-67, -87)], .1) + strip([(-83.5, -76), (-66.5, -76)], .1)
add("line_white", *LN)
k.paint("track_lane", (92, 158, 232), rough=.8); add("track_lane", *LANE)   # thin and pale blue: white ones break into dots from the air
for p, m, h in [(q, "hedge", .8) for q in YEL] + [([(83, -140), (85.5, -140), (85.5, -99), (83, -99)], "hedge", 1.1), ([(17, -157), (18, -160), (27.5, -160.5), (28, -158.5)], "hedge", 1.0)]:
    g = Polygon(p).buffer(-.5); e = np.array(g.exterior.coords); add(m, *[quad(W3(e[i], 0), W3(e[i + 1], 0), W3(e[i + 1], h), W3(e[i], h)) for i in range(len(e) - 1)], *[np.array([W3(c, h) for c in np.array(t.exterior.coords)[:3]]) for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g))])

# cars: in the car park's bays, and match day's rows along the verge (drone photo, September 2026)
RNG = np.random.default_rng(26); PAL = [(206, 207, 206)] * 5 + [(70, 73, 78)] * 3 + [(140, 143, 146)] * 3 + [(30, 32, 36)] * 2 + [(140, 30, 28), (34, 58, 110), (96, 100, 92)]
# the car colours sit in one small palette picture (the game shows the picture, not colours kept on the corners)
import io; from PIL import Image
PAL_ = sorted(set(PAL)) + [(28, 32, 36)]; b_ = io.BytesIO(); Image.fromarray(np.repeat(np.repeat(np.array([PAL_], np.uint8), 16, 0), 16, 1)).save(b_, "PNG"); k.paint("car", (255, 255, 255), rough=.35, tex=b_.getvalue())
def ckd(T, c): k.add("car", T, uv=np.broadcast_to(np.array([(PAL_.index(tuple(int(v) for v in c)) + .5) / len(PAL_), .5]), (np.asarray(T).reshape(-1, 3, 3).shape[0], 3, 2)), node="cars")
def car(x, z, ang):
    u = np.array([math.cos(ang), 0, math.sin(ang)]); v = np.array([-u[2], 0, u[0]]); c = np.array([x, 0, z]); col = PAL[RNG.integers(len(PAL))]; q = lambda i, j, y: c + u * i + v * j + UP * y
    ckd(box(c + UP * .56, u * 2.15, UP * .3, v * .86), col); lo = [q(i, j, .86) for i, j in ((-1.75, -.8), (1.05, -.8), (1.05, .8), (-1.75, .8))]; hi = [q(i, j, 1.44) for i, j in ((-1.35, -.64), (.35, -.64), (.35, .64), (-1.35, .64))]
    ckd(quad(*hi), col); ckd(np.concatenate([quad(lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]) for i in range(4)] + [box(q(i, j, .3), u * .31, UP * .3, v * .1) for i in (-1.35, 1.35) for j in (-.8, .8)]), (28, 32, 36))
for x, z0_, z1_ in ((49, -150, -112), (65, -139, -104)):
    for z in np.arange(z0_ + 1.3, z1_, 2.6):
        for sd in (-1, 1):
            if RNG.random() < .6: car(x + sd * 2.6, z, 0 if RNG.random() < .5 else math.pi)
for (xa, za), (xb, zb) in (((-26, -141), (-28, -116)), ((-42, -143), (-46, -118))):
    for t in np.arange(.052, 1, .1037):
        for sd in (-1, 1):
            if RNG.random() < .6: car(xa + (xb - xa) * t + sd * 2.6, za + (zb - za) * t, .06)
fx = lambda z: np.interp(z, [p[1] for p in FENCE], [p[0] for p in FENCE]); kx = lambda z: np.interp(z, [p[1] for p in KERB], [p[0] for p in KERB])
for z in np.arange(-128, 292, 2.75):
    for o in (3.2, 10.4):
        x = fx(z) + o
        if x < kx(z) - 5 and RNG.random() < .8: car(x, z, RNG.normal(0, .05) + (0 if RNG.random() < .5 else math.pi))

# buildings on the site (the aerial's plan, the drone photos' heights)
def rect(p, q, w):
    "corners of a strip from p to q, w wide on its left (looking p to q, z south: the +x side when q is south)"
    p, q = np.array(p, float), np.array(q, float); e = (q - p) / np.linalg.norm(q - p); f = np.array([e[1], -e[0]]); return [p, q, q + f * w, p + f * w]
def walls(R, y0, y1, m, sides=(0, 1, 2, 3)): upright(m, *[quad(W3(R[i], y0), W3(R[(i + 1) % 4], y0), W3(R[(i + 1) % 4], y1), W3(R[i], y1)) for i in sides])
def slab(R, y0, y1, m, over=0.0):
    g = Polygon(R).buffer(over, join_style="mitre"); e = np.array(g.exterior.coords)[:4]; add(m, quad(*[W3(c, y1) for c in e]), quad(*[W3(c, y0) for c in e]), *[quad(W3(e[i], y0), W3(e[(i + 1) % 4], y0), W3(e[(i + 1) % 4], y1), W3(e[i], y1)) for i in range(4)])
def folded(R, y, rise, nb, wall=None, post=True):
    """A white membrane roof: bays along the long side, each a low pyramid pair, eaves at y."""
    R = [np.array(r, float) for r in R]; u, v = R[1] - R[0], R[3] - R[0]; V = []; Q = lambda i, j, h: W3(R[0] + u * i + v * j, y + h)
    for b in range(nb):
        i0, i1 = b / nb, (b + 1) / nb; im = (i0 + i1) / 2
        for j0, j1 in ((0, .5), (.5, 1)):
            h = lambda j: rise if j == .5 else 0.0; jm = (j0 + j1) / 2; c = Q(im, jm, rise * .5 + .8); K = [Q(i0, j0, h(j0)), Q(i1, j0, h(j0)), Q(i1, j1, h(j1)), Q(i0, j1, h(j1))]; V += [np.array([K[t], K[(t + 1) % 4], c]) for t in range(4)]
    for i in (0, 1): V += [np.array([Q(i, 0, 0), Q(i, 1, 0), Q(i, .5, rise)])]
    add("sheet_white", *V, *[quad(Q(0, j, -.35), Q(1, j, -.35), Q(1, j, 0), Q(0, j, 0)) for j in (0, 1)], *[quad(Q(i, 0, -.35), Q(i, 1, -.35), Q(i, 1, 0), Q(i, 0, 0)) for i in (0, 1)])
    if post: add("wall_white", *[tube(Q(b / nb, j, -y), Q(b / nb, j, 0), .1, n=6) for b in range(nb + 1) for j in (.01, .99)])
NE = [(67.6, -96), (67.6, -46.5), (86.3, -46.5), (86.3, -96)]; folded([(77, -96), (77, -46.6), (86.3, -46.6), (86.3, -96)], 4.6, .5, 6, post=False); folded([(67.6, -96), (67.6, -60), (77, -60), (77, -96)], 4.6, .5, 4, post=False); walls([(68, -95), (85.9, -95), (85.9, -47), (77, -47)], 0, 4.4, "wall_white", (0, 1, 2)); walls([(68, -95), (77, -95), (77, -60.4), (68, -60.4)], 0, 4.4, "wall_white", (2, 3)); walls([(77, -60.4), (77, -47), (78, -47), (78, -60.4)], 0, 4.4, "wall_white", (0,))
folded([(62.5, 100), (95, 79), (104, 92), (73, 114)], 5.0, 1.5, 5)
folded([(-40, 110), (-9, 110), (-9, 129), (-40, 129)], 4.4, 1.2, 4); walls([(-37, 113), (-12, 113), (-12, 127), (-37, 127)], 0, 4.4, "conc_block"); add("steel_dark", *[quad((x, 0, 112.94), (x + 1, 0, 112.94), (x + 1, 2.1, 112.94), (x, 2.1, 112.94)) for x in (-31, -27.5, -26, -18)])
g_ = [(76.5, 147.5), (87.5, 140.5), (112, 177.5), (101.5, 184.5)]; walls(g_, 0, 4.2, "steel_dark", (1, 2, 3)); walls(g_, 0, 4.2, "brick_core", (0,)); slab(g_, 4.2, 4.5, "sheet_white", .25)
g_ = [(-30, 253.5), (-17.5, 246), (19, 299), (6, 307)]; walls(g_, 0, 4.6, "steel_dark"); slab(g_, 4.6, 5.0, "sheet_white", .1); slab([(-17.5, 246), (-14.7, 244.3), (21.8, 297.2), (19, 299)], 4.7, 5.0, "sheet_white"); e_ = np.array([.567, .824]); f_ = np.array([-.857, .515]); c_ = np.array([-2.5, 282.0])
add("glass_dark", quad(*[W3(c_ + e_ * i * 11 + f_ * j * 3, 5.06) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]))
def canopy(p, q, w, h=3.2, step=4.5):
    R = rect(p, q, w); slab(R, h, h + .15, "sheet_white"); n_ = max(1, round(np.linalg.norm(R[1] - R[0]) / step)); add("sheet_white", *[beam(W3(R[a] + (R[b] - R[a]) * t, 0), W3(R[a] + (R[b] - R[a]) * t, h), .12) for a, b in ((0, 1), (3, 2)) for t in np.linspace(.01, .99, n_ + 1)])
canopy((85, 186), (110.5, 226.5), 4.2); canopy((113, 229), (117.5, 238), 4.5); canopy((55, 147), (61, 153.5), 4.2); canopy((-46.5, 184), (-40, 194), -4.2, 3.0)
for x, z in ((44, -91), (59.5, -93.5)): slab([(x - 2, z - 4), (x + 2, z - 4), (x + 2, z + 4), (x - 2, z + 4)], 2.8, 3.0, "roof_grey", .3); walls([(x - 2, z - 4), (x + 2, z - 4), (x + 2, z + 4), (x - 2, z + 4)], 0, 2.8, "steel_dark")
add("roof_grey", tube((-63, 0, -110), (-63, 3.2, -110), 4.1, n=24), *[np.array([[-63, 3.7, -110], [-63 + 4.1 * math.cos(a), 3.2, -110 + 4.1 * math.sin(a)], [-63 + 4.1 * math.cos(a + math.pi / 12), 3.2, -110 + 4.1 * math.sin(a + math.pi / 12)]]) for a in np.arange(24) * math.pi / 12])
c_ = c0 + ax * 49 + nx * 21; add("steel_dark", *[tube(W3(c_ + 3.6 * np.array([math.cos(a), math.sin(a)]), 0), W3(c_ + 3.6 * np.array([math.cos(a), math.sin(a)]), 6.0), .06, n=5) for a in np.linspace(.6, 5.7, 9)])      # the throwing cage
# the site's black mesh fence along the verge
F_ = shapely.segmentize(LineString(FENCE[2:]), 3.0); pts = np.array(F_.coords); M = []; U = []; T = []
for i in range(len(pts) - 1):
    a, b = W3(pts[i], 0), W3(pts[i + 1], 0); L_ = np.linalg.norm(b - a); M.append(quad(a, b, b + UP * 1.8, a + UP * 1.8)); U.append(quad((0, 0, 0), (L_, 0, 0), (L_, 1.8, 0), (0, 1.8, 0))[..., :2] / .3); T.append(beam(a, a + UP * 1.85, .06))
k.add("mesh_black", np.concatenate(M), uv=np.concatenate(U), node="polish"); k.add("steel_dark", np.concatenate(T), node="polish")

# roof tones against photo 05 (October 2026): the white roofs sit just under white there (246 of 255) and burnt out here; the club's flat roof is blue grey, ours was cream; the new stands'
# roofs are paler than ours and carry a broad dark band along the front edge
lin_ = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
def tone_(m, want=None, by=None):
    g = next(x for x in k.j["materials"] if x["name"] == m)["pbrMetallicRoughness"]; t = g.get("baseColorTexture"); f = by
    if f is None: # from the picture
        tx = k.j["textures"][t["index"]]; i = tx.get("source", tx.get("extensions", {}).get("EXT_texture_webp", {}).get("source")); a = np.asarray(Image.open(io.BytesIO(k.raw(k.j["images"][i]["bufferView"]))).convert("RGB")).reshape(-1, 3).astype(float); f = [min(1.0, lin_(want) / max(lin_(a).mean(), 1e-3))] * 3; print("picture mean", (lin_(a).mean() ** (1 / 2.2) * 255).round())
    g["baseColorFactor"] = [float(x) for x in f] + [1.0]; print("tone", m, np.round(f, 2))
for m in ("roof_white", "roof_skylit"): tone_(m, 186)
tone_("roof_flat", by=(.76, .88, 1.0)); k.paint("sheet_white", (188, 190, 192), rough=.55); k.paint("roof_grey", (196, 202, 208), rough=.6, metal=.0); k.paint("roof_band", (24, 29, 34), rough=.5)
for p_ in k.find("roofs", "roof_grey"):
    c_ = p_.V.mean(1); w_ = (bearing(c_) > 98) & (bearing(c_) < 188); r_ = np.hypot(p_.V[..., 0] - CX, p_.V[..., 2] + CY); g_ = (bearing(c_) * 1.0).astype(int); edge = np.full(361, 1e9); np.minimum.at(edge, g_[w_], r_.min(1)[w_]); go_ = w_ & (r_.mean(1) < edge[g_] + 2.45); print("front band", go_.sum(), "of", w_.sum())
    k.move("roofs", "roof_grey", lambda c, h={tuple(x) for x in c_[go_].round(3)}: np.array([tuple(x) in h for x in c.round(3)]), "roof_band")
os.makedirs(OUT, exist_ok=True); k.save(OUT + "/mars_part1.glb"); print("triangles before", before)
for n_, a in seats.items(): a.astype("<f4").tofile(OUT + "/seats_" + n_ + ".bin")
print("seats", sum(len(a) for a in seats.values()), "new", len(NEW))

# trees: none in a building, on the track, the car park's lanes or the stands; the gums the aerial shows beside the scoreboard
t = np.fromfile(BASE + "/trees.bin", "<f4").reshape(-1, 5); c = np.fromfile(BASE + "/trees_col.bin", "<f4").reshape(-1, 3); assert len(t) == len(c)
clear = shapely.union_all([oval.buffer(27), DECK.buffer(5), Polygon(NE).buffer(4), Polygon([(62, 100), (95, 78), (105, 92), (73, 115)]).buffer(4), Polygon([(-42, 108), (-7, 108), (-7, 131), (-42, 131)]).buffer(3), Polygon([(76, 147), (87.5, 140), (113, 178), (101, 185)]).buffer(4), Polygon([(-31, 253), (-15, 244), (22, 298), (6, 308)]).buffer(4), Polygon(KERB + FENCE[::-1]), Polygon([(-61, -148), (82, -170), (82, -98), (40, -98), (-57, -104)])])
ADD = [(-98, 73, 15, 8), (-107, 78, 13, 7), (-80, 88, 15, 7.5), (-69, 92, 13, 6), (-61.5, 104, 12, 6), (-61, 119, 14, 8), (-57, 130, 12, 6), (-125, 108, 11, 5), (-137, 201, 12, 6), (-131, 150, 9, 4), (-6, -120, 10, 4.5), (-60, -157, 12, 5), (-52, -159, 11, 5), (-42, -158, 9, 4), (-36, -158, 9, 3.6), (-28, -161, 12, 5), (-21, -161, 12, 5), (-13, -163, 10, 4), (87, -36, 8, 3.5), (89, -27, 9, 4.2), (-104, -22, 11, 6), (-106, -8, 10, 5), (-108, 8, 9, 4.5), (-110, 20, 10, 5), (-112, 42, 9, 4.5), (-92, -76, 11, 5), (-97, -66, 11, 5)]
for p, n_ in list(zip(BED, (26, 12, 5, 5))) + list(zip(YEL, (12, 10))):
    g = Polygon(p).buffer(-1.0); x0, z0, x1, z1 = g.bounds; q = RNG.uniform((x0, z0), (x1, z1), (600, 2)); q = q[shapely.contains_xy(g, q[:, 0], q[:, 1])][:n_]; ADD += [(float(x), float(z), float(h), float(h * .52)) for (x, z), h in zip(q, RNG.uniform(1.1, 2.2, len(q)))]
keep = ~shapely.contains_xy(clear, t[:, 0], t[:, 1]); near = np.zeros(len(t), bool)
for x, z, h, r in ADD: near |= np.hypot(t[:, 0] - x, t[:, 1] - z) < r + 2
keep &= ~near; print("trees out", int((~keep).sum()), "in", len(ADD))
np.r_[t[keep], np.array([(x, z, h, r, (i * .37) % 1) for i, (x, z, h, r) in enumerate(ADD)], "f4")].astype("<f4").tofile(OUT + "/trees.bin"); np.r_[c[keep], np.array([c[(i * 37) % len(c)] for i in range(len(ADD))])].astype("<f4").tofile(OUT + "/trees_col.bin")
