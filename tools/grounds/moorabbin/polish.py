"""Moorabbin Oval, 1990-92: TREES=folder of the first backdrop_trees*.bin python polish.py BASE OUT. Reads BASE/moorabbin_part1.glb and _part2.glb; writes both to OUT with
OUT/seats_*.bin and OUT/seat_tmpl*.bin. The plan (fence, long stand's edges, bank, pavilion) is the old model's, off straight-down pictures.

Rebuilt from photos: the club building between the long stand and the G.G. Huggins Stand (last game panorama, 1993; old-grandstands2;
its roof read off the matched aerial), the Huggins Stand (old-grandstands1: 55.5 m long on the aerial, decks back under the roof), the
long stand's section, ends and back, the terraces (concrete edges with earth and grass between), the fence in front of the stands.

After it, in tools/grounds: far_land.py moorabbin -37.9380475 145.0437128 DIR, ikon_park/paint_fit.py and ikon_park/land_colour.py moorabbin IN OUT (once each: its own glb; its backdrop_part1), moorabbin/town.py IN OUT (the 1997 aerial's roofs, houses and trees), face_right.py on the glbs, then seat_clear.py --write moorabbin."""
import sys, os, json, math, io
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, beam, box, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); HERE = os.path.dirname(os.path.abspath(__file__))
G = json.load(open(HERE + "/plan.json")); k1, k = Kit(BASE + "/moorabbin_part1.glb"), Kit(BASE + "/moorabbin_part2.glb")
before = sum(len(p.T) for q in (k1, k) for p in q.prims)
GO = np.concatenate([p.V.reshape(-1, 3) for p in k1.find("terrace", "ground_grass")])      # how far out the old ground went
for n in ("huggins_seats", "longstand_benches", "grandstand", "terrace", "terrace_pocket", "huggins_stand"): k1.drop(n, "")
for n in ("huggins_seats", "longstand_benches", "grandstand", "terrace", "terrace_pocket", "huggins_stand", "club_whiteblock", "pavilion_seats"): k.drop(n, "")
rng = np.random.default_rng(7)


def noise(w, h, cells, seed):
    """smooth noise 0-1 that repeats at the edges"""
    r = np.random.default_rng(seed); o = np.zeros((h, w)); s = 0
    for c in cells:
        g = r.random((c[1], c[0])); g = np.pad(g, ((0, 1), (0, 1)), "wrap"); x, y = np.arange(w) * c[0] / w, np.arange(h) * c[1] / h; i, j = x.astype(int), y.astype(int); u, v = x - i, (y - j)[:, None]; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        o += (g[j][:, i] * (1 - u) + g[j][:, i + 1] * u) * (1 - v) + (g[j + 1][:, i] * (1 - u) + g[j + 1][:, i + 1] * u) * v; s += 1
    return o / s
def grass_tex():
    """the bank's rough grass: green with dry patches (the 1997 aerial)"""
    a, b, c = noise(256, 256, ((3, 3), (7, 7), (17, 17)), 5), noise(256, 256, ((61, 61), (113, 113)), 6), noise(256, 256, ((5, 5), (13, 13)), 7); d = np.clip((c - .52) * 5, 0, 1)[..., None] * .7
    e = (np.array([80, 95, 47.]) + (a[..., None] - .5) * [40, 44, 24]) * (1 - d) + np.array([134, 124, 84.]) * d + (b[..., None] - .5) * 34; f = io.BytesIO(); Image.fromarray(np.clip(e, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
def step_tex():
    """one tread, 4 m along by its own depth: the concrete edge at the front, worn earth and tufts of grass behind it"""
    w, h = 512, 256; a, b, c = noise(w, h, ((5, 3), (11, 6), (31, 17)), 1), noise(w, h, ((61, 31), (127, 63)), 2), noise(w, h, ((7, 4), (17, 9)), 3)
    e = np.array([142, 129, 106.])[None, None] + (a[..., None] - .5) * [46, 42, 36] + (b[..., None] - .5) * 40
    g = np.clip((c - .5) * 7 + (b - .5) * 3, 0, 1)[..., None] * .75; e = e * (1 - g) + (np.array([112, 116, 72.]) + (b[..., None] - .5) * 46) * g
    y = np.arange(h)[::-1, None] / h; kerb = (y < .17 + (b - .5) * .03)[..., None]; e = np.where(kerb, np.array([186, 181, 169.]) + (a[..., None] - .5) * 34 + (b[..., None] - .5) * 26, e)
    e = np.where(((y > .15) & (y < .20))[..., None] & ~kerb, e * .8, e)
    e = e * np.where(kerb, .8, .76)                                                                # weathered: as dark beside the road and the roofs as on the 1997 aerial
    f = io.BytesIO(); Image.fromarray(np.clip(e, 0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()


for n, c, r, x in (("mb_grass", (255, 255, 255), .95, dict(tex=grass_tex())), ("mb_step", (255, 255, 255), .95, dict(tex=step_tex())), ("mb_tan", (152, 139, 122), .85, {}), ("mb_kerb", (148, 144, 134), .95, {}), ("mb_white", (226, 226, 220), .8, {}), ("mb_wall", (96, 106, 118), .9, {}), ("mb_grey", (150, 153, 150), .9, {}), ("mb_dark", (34, 35, 38), .95, {}),
                   ("mb_glass", (62, 80, 88), .22, {}), ("mb_rib", (74, 62, 55), .8, {}), ("mb_blue", (38, 58, 120), .8, {}), ("mb_rail", (44, 47, 50), .6, {}), ("mb_pipe", (150, 154, 154), .55, {}), ("mb_soffit", (58, 54, 52), .95, {}), ("mb_conc", (168, 164, 154), .92, {}), ("mb_whiteroof", (214, 218, 220), .7, {}), ("mb_asphalt", (92, 93, 94), .95, {})): k.paint(n, c, r, **x)
TILE = dict(p_brickblock=2, roof=3, chainwire=.5)
M = lambda P: np.stack([np.asarray(P)[..., 0], np.asarray(P)[..., 2], -np.asarray(P)[..., 1]], -1)      # x east, y north, z up -> the model's x, y up, z south
Q3 = {}; UP = np.array([0, 0, 1.0])


def face(mat, P, out=None, uv=None):
    """A flat piece with corners P (3 or 4) in x, y, z up; out: the way it should look."""
    P = np.asarray(P, float); n = np.cross(P[1] - P[0], P[2] - P[0])
    if np.linalg.norm(n) < 1e-9 and len(P) > 3: n = np.cross(P[2] - P[0], P[3] - P[0])
    if out is not None and n @ np.asarray(out, float) < 0: P = P[::-1]; n = -n; uv = None if uv is None else uv[::-1]
    if uv is None:
        s = TILE.get(mat, 3.0); a = np.abs(n) / (np.linalg.norm(n) + 1e-12); h = np.array([-n[1], n[0]]) / (np.hypot(n[0], n[1]) + 1e-9); uv = P[:, :2] / s if a[2] > .7 else np.c_[P[:, :2] @ h, P[:, 2]] / s
    uv = np.asarray(uv, float); W = M(P)
    for t in ([0, 1, 2], [0, 2, 3])[:len(P) - 2]: Q3.setdefault(mat, []).append((W[t], uv[t]))
def solid(mat, T): k.add(mat, T, node="moorabbin_new")
def bar(mat, a, b, w, h=None): solid(mat, beam(M(a), M(b), w, h))
def slab(mat, P, z0, z1, under=None, side=None):
    """A flat block over the outline P (x, y), z0 to z1."""
    P = [np.asarray(p, float)[:2] for p in P]; m = np.mean(P, 0)
    for i in range(1, len(P) - 1): face(mat, [[*P[0], z1], [*P[i], z1], [*P[i + 1], z1]], UP); face(under or mat, [[*P[0], z0], [*P[i], z0], [*P[i + 1], z0]], -UP)
    for a, b in zip(P, P[1:] + P[:1]): o = np.array([b[1] - a[1], a[0] - b[0]]); o *= np.sign(o @ ((a + b) / 2 - m)) or 1; face(side or mat, [[*a, z0], [*b, z0], [*b, z1], [*a, z1]], [*o, 0])


# ------------------------------------------------------------------------------------------ the plan
P = np.array(G["pitch"]); P = P[:-1] if np.allclose(P[0], P[-1]) else P; PC = P.mean(0)
an = np.arctan2(P[:, 1] - PC[1], P[:, 0] - PC[0]); ra_ = np.hypot(*(P - PC).T); o_ = np.argsort(an); TAU = 2 * math.pi
def rp(a): return np.interp(a, an[o_], ra_[o_], period=TAU)
def polar(q): q = np.atleast_2d(np.array(q, float))[:, :2]; return np.arctan2(q[:, 1] - PC[1], q[:, 0] - PC[0]), np.hypot(*(q - PC).T)
def at(a, r, z=0.0): return np.array([PC[0] + r * math.cos(a), PC[1] + r * math.sin(a), z])
R0 = np.array([-19.0, 93.1]); tv = np.array([-67.1, 67.6]) - R0; tv /= np.linalg.norm(tv); no = np.array([-tv[1], tv[0]]); no = -no if (PC - R0) @ no > 0 else no
def H(t, s, z=0.0): q = R0 + tv * t + no * s; return np.array([q[0], q[1], z])                 # the Huggins Stand's own frame: along it from its east end, back from its roof's front edge
def loc(q): w = np.asarray(q, float)[:2] - R0; return float(w @ tv), float(w @ no)
FWD, BACK, WEST, EAST = np.r_[-no, 0], np.r_[no, 0], np.r_[tv, 0], np.r_[-tv, 0]
LH = 55.5                                                                                     # its length: the matched aerial, and the 1993 panorama's narrow gap
# the long stand: roof's front and rear edges, one place every bay
def resample(L, n): L = np.array(L, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; t = np.linspace(0, s[-1], n); return np.c_[np.interp(t, s, L[:, 0]), np.interp(t, s, L[:, 1])], s[-1]
sf, sr = np.array(G["stand"]["front"], float)[:, :2], np.array(G["stand"]["rear"], float)[:, :2]; fa, fr_ = polar(sf); fa = np.unwrap(fa); oo = np.argsort(fa); lo = fa.min()
BAYS = 35; SUB = 4; NB = BAYS * SUB; RR, Lr = resample(sr, NB + 1)
def ffront(a): a = min(max((a - lo) % TAU + lo if a < lo - .5 or a > lo + TAU - .5 else a, fa.min()), fa.max()); return at(a, float(np.interp(a, fa[oo], fr_[oo])))[:2]
FF = np.array([ffront(float(np.unwrap(np.r_[math.pi, polar(q)[0]])[1])) for q in RR])
if polar(RR[0])[0][0] % TAU > polar(RR[-1])[0][0] % TAU: RR, FF = RR[::-1], FF[::-1]           # from the north end round to the south
D = np.linalg.norm(RR - FF, axis=1)
def S(i, s, z): return np.array([*(FF[i] + (RR[i] - FF[i]) * s / D[i]), z])
def inw(i, j): v = FF[i] + FF[j] - RR[i] - RR[j]; return np.array([*v, 0.0])
A0, A1 = (float(polar(S(i, 1.5, 0))[0][0]) % TAU for i in (0, NB))                              # the front wall's two ends, as angles
print("long stand", round(Lr, 1), "m, depth", D.min().round(1), D.max().round(1), "ends", loc(FF[0]), loc(RR[0]), "angles", math.degrees(A0), math.degrees(A1))
# ------------------------------------------------------------------------------------------ the terraces: 20 steps from the fence up, all the way round
N, ZT = 20, 3.0; to = np.array(G["terr_out"], float); ta, tr = polar(to); tq = np.argsort(ta)
def bank(a): return float(np.interp(a, ta[tq], tr[tq] - rp(ta[tq]), period=TAU)) + rp(a) - 1.8            # where a bank's top step ends: the crest walkway starts
def line(a, s): d = np.array([math.cos(a), math.sin(a)]); return float((s - (PC - R0) @ no) / (d @ no))      # how far out the line s of the Huggins Stand is
def wallr(a):
    """the long stand's front wall: how far out"""
    u = [(float(polar(S(i, 1.5, 0))[0][0]) % TAU, float(polar(S(i, 1.5, 0))[1][0])) for i in range(NB + 1)] if not hasattr(wallr, "u") else wallr.u; wallr.u = u; return float(np.interp(a % TAU, [x[0] for x in u], [x[1] for x in u]))
PA0 = math.radians(88)                                                                        # the pavilion's far end
def terr(a):
    """(top step's back edge, its height, back edge of the flat behind it, grass slope behind) at the angle a"""
    a = a % TAU
    if A0 <= a <= A1: r = wallr(a); return r + .3, 2.4, r + .3, False
    if a < A0 and a > PA0:
        r, z, b = line(a, -5.5), 3.0, line(a, 1.5); f = (A0 - a) / math.radians(5)
        if f < 1: r = r * f + (wallr(A0) + .3) * (1 - f); z = 3.0 * f + 2.4 * (1 - f)
        return r, z, max(b, r + 2), False
    r = bank(a); f = (PA0 - a) / math.radians(7)
    if 0 < f < 1: r = r * f + line(a, -5.5) * (1 - f)
    f = (a - A1) / math.radians(4); z = 3.0 if f > 1 or f < 0 else 2.4 + .6 * f
    if 0 < f < 1: r = r * f + (wallr(A1) + .3) * (1 - f)
    return r, z, r + 1.8, True
def tz(q):
    """the terrace's height at a place"""
    a, r = polar(q); a, r = float(a[0]), float(r[0]); t, z, *_ = terr(a); f0 = float(rp(a)) + .6; return 0.0 if r < f0 else z if r >= t else z / N * (int((r - f0) / (t - f0) * N) + 1)
BL = (12.3, 41.0, -16.0, -5.5)                                                                # the blue seats: t, t, s, s
def inblock(q): t, s = loc(q); return BL[0] + .05 < t < BL[1] - .05 and BL[2] + .05 < s < BL[3]
AN = np.arange(0, 480) * TAU / 480; AN = np.unique(np.r_[AN, A0, A0 - 1e-3, A1, A1 + 1e-3])
COL = []
for a in AN:
    r, z, b, g = terr(a); f0 = float(rp(a)) + .6; e = np.linspace(f0, r, N + 1); COL.append((a, f0, e, z, b, g))
for i in range(len(COL)):
    (a, f0, e, z, b, g), (a2, f2, e2, z2, b2, g2) = COL[i], COL[(i + 1) % len(COL)]; u0, u1 = a * 78 / 4, (a2 if a2 > a else a2 + TAU) * 78 / 4; IN = np.r_[-np.cos((a + a2) / 2 if a2 > a else a), -np.sin((a + a2) / 2 if a2 > a else a), 0]
    face("mb_kerb", [at(a, f0 - .35, .02), at(a2, f2 - .35, .02), at(a2, f2, .02), at(a, f0, .02)], UP)
    for q in range(N):
        zq, zr = z * (q + 1) / N, z2 * (q + 1) / N; C4 = [at(a, e[q]), at(a, e[q + 1]), at(a2, e2[q]), at(a2, e2[q + 1])]
        if all(inblock(c) for c in C4): continue
        face("mb_kerb", [at(a, e[q], z * q / N), at(a2, e2[q], z2 * q / N), at(a2, e2[q], zr), at(a, e[q], zq)], IN)
        face("mb_step", [at(a, e[q], zq), at(a2, e2[q], zr), at(a2, e2[q + 1], zr), at(a, e[q + 1], zq)], UP, [(u0, 1), (u1, 1), (u1, 0), (u0, 0)])
    if not g or not g2:
        if b - e[-1] > .05: face("mb_conc", [at(a, e[-1], z), at(a2, e2[-1], z2), at(a2, b2, z2), at(a, b, z)], UP)
    else:
        face("mb_conc", [at(a, e[-1], z), at(a2, e2[-1], z2), at(a2, b2, z2), at(a, b, z)], UP)
        W = [at(a, b, z), at(a2, b2, z2), at(a2, b2 + 6, 0), at(a, b + 6, 0)]; face("mb_grass", W, UP, [p[:2] / 10 for p in W])
        W = [at(a, b + 6, .0), at(a2, b2 + 6, .0), at(a2, b2 + 8, -.02), at(a, b + 8, -.02)]; face("mb_grass", W, UP, [p[:2] / 10 for p in W])
for a in (A1 + 1e-3, PA0):                                                                    # the banks' bare ends
    r, z, b, g = terr(a - (1e-6 if a == PA0 else 0)); o = np.array([math.sin(a), -math.cos(a), 0]) * (1 if a > 3 else -1)
    face("mb_conc", [at(a, r, 0), at(a, b + (6 if g else 0), 0), at(a, b, z), at(a, r, z)], o)

# ------------------------------------------------------------------------------------------ the seats' places, planted at the end
SEATS = {}
def plant(col, p0, p1, fwd, gap=.5):
    """a row from p0 to p1 (the back of its tread), looking fwd"""
    p0, p1 = np.array(p0, float), np.array(p1, float); L = np.linalg.norm(p1 - p0); n = int((L - .06) / gap)
    if n < 1: return
    e = (p1 - p0) / L; f = np.array(fwd, float); f -= e * (f @ e); f[2] = 0; f /= np.linalg.norm(f); zz = M(f); yy = np.array([0, 1.0, 0]); xx = np.cross(yy, zz)
    for x in (np.arange(n) - (n - 1) / 2) * gap + L / 2: SEATS.setdefault(col, []).append(np.c_[xx, yy, zz, M(p0 + e * x)].ravel())
def rail(P, h=.95, mat="mb_rail", mid=True, post=2.4, w=.05):
    """a pipe rail along the floor points P, posts at both ends and between"""
    P = [np.array(p, float) for p in P]
    for a, b in zip(P, P[1:]):
        bar(mat, a + UP * h, b + UP * h, w)
        if mid: bar(mat, a + UP * h * .52, b + UP * h * .52, w * .8)
        n = max(1, int(np.ceil(np.linalg.norm(b - a) / post)))
        for q in range(n + 1): p = a + (b - a) * q / n; bar(mat, p, p + UP * h, w)
def stair(a, b, w, z0, z1, side="mb_conc", rails=True, foot=None):
    """solid concrete steps down from a (height z0) to b (height z1), w wide; the sides go down to foot"""
    a, b = np.array(a, float)[:2], np.array(b, float)[:2]; d = b - a; L = np.linalg.norm(d); d /= L; c = np.array([-d[1], d[0]]) * w / 2; n = max(1, int(np.ceil((z0 - z1) / .19))); foot = min(z1, z0) if foot is None else foot; n -= 1
    for q in range(n): z = z0 - (z0 - z1) * (q + 1) / (n + 1); p, r = a + d * L * q / n, a + d * L * (q + 1) / n; slab("mb_conc", [p - c, p + c, r + c, r - c], foot - .05, z)
    if rails:
        for s in (-1, 1): e = c * s * .94; rail([[*(a + e), z0], [*(b - d * L / n + e), z1 + (z0 - z1) / (n + 1)]], post=1.6)

# ------------------------------------------------------------------------------------------ the G.G. Huggins Stand
PS, Z3 = -1.1, 3.0; GAP = (33.2, 35.0)                                                         # the parapet, the walk behind the blue seats, the steps through the parapet (photo: old-grandstands1)
face("mb_conc", [H(-1.5, BL[3], Z3 + .01), H(LH, BL[3], Z3 + .01), H(LH, 6, Z3 + .01), H(-1.5, 6, Z3 + .01)], UP)
def wall(mat, t0, t1, s, z0, z1, out=FWD, th=.15):
    face(mat, [H(t0, s, z0), H(t1, s, z0), H(t1, s, z1), H(t0, s, z1)], out); b = s + th * (1 if out is FWD else -1)
    face(mat, [H(t0, b, z0), H(t1, b, z0), H(t1, b, z1), H(t0, b, z1)], -out); face(mat, [H(t0, s, z1), H(t1, s, z1), H(t1, b, z1), H(t0, b, z1)], UP); face(mat, [H(t0, s, z0), H(t1, s, z0), H(t1, b, z0), H(t0, b, z0)], -UP)
    for t, o in ((t0, EAST), (t1, WEST)): face(mat, [H(t, s, z0), H(t, b, z0), H(t, b, z1), H(t, s, z1)], o)
for t0, t1 in ((0, GAP[0]), (GAP[1], LH)):
    wall("mb_white", t0, t1, PS, 4.35, 5.4); wall("mb_wall", t0, t1, PS + .12, Z3, 4.4)
AIS = (9.2, 20.2, 31.2, 34.1, 43.0); AW = 1.1                                                  # the aisles between the benches
def runs(t0, t1, aisles):
    c = [t0] + [x for a in aisles for x in (a - AW / 2, a + AW / 2)] + [t1]; return [(c[i], c[i + 1]) for i in range(0, len(c), 2)]
def deck(s0, z0, n, tread, rise, back, col, cut=None):
    """n treads from s0 and z0; the last goes back to `back`"""
    for q in range(n):
        s, z = s0 + tread * q, z0 + rise * q; e = back if q == n - 1 else s + tread
        for t0, t1 in runs(0, LH, AIS):
            if t1 - t0 > .6: plant(col, H(t0 + .05, s + tread - .02, z), H(t1 - .05, s + tread - .02, z), FWD)
        face("mb_conc", [H(0, s, z), H(LH, s, z), H(LH, e, z), H(0, e, z)], UP)
        if q:
            face("mb_conc", [H(0, s, z - rise), H(LH, s, z - rise), H(LH, s, z), H(0, s, z)], FWD)
            for a in AIS: t0, t1 = a - AW / 2, a + AW / 2; slab("mb_kerb", [H(t0, s - tread * .5, 0), H(t1, s - tread * .5, 0), H(t1, s + .02, 0), H(t0, s + .02, 0)], z - rise, z - rise / 2)
    return s0 + tread * n, z0 + rise * (n - 1)
face("mb_conc", [H(0, PS + .1, 4.4), H(LH, PS + .1, 4.4), H(LH, PS + .1, 4.55), H(0, PS + .1, 4.55)], FWD)
s1, z1 = deck(PS + .1, 4.55, 6, .8, .3, 5.0, "seat_mb_bench_green")                              # the lower benches, z 4.55 to 6.05
stair(H(34.1, PS + .1), H(34.1, PS - 1.9), 1.7, 4.55, Z3, foot=Z3)
for i in range(11):                                                                            # the wall of glass behind them, a white post every bay
    t0, t1 = LH * i / 11, LH * (i + 1) / 11; face("mb_white", [H(t0, 5.0, z1), H(t1, 5.0, z1), H(t1, 5.0, z1 + .7), H(t0, 5.0, z1 + .7)], FWD); face("mb_glass", [H(t0, 5.06, z1 + .7), H(t1, 5.06, z1 + .7), H(t1, 5.06, 8.6), H(t0, 5.06, 8.6)], FWD)
    if i: bar("mb_white", H(t0, 4.96, z1), H(t0, 4.96, 8.6), .16)
face("mb_soffit", [H(0, 3.0, 8.55), H(LH, 3.0, 8.55), H(LH, 5.1, 8.55), H(0, 5.1, 8.55)], -UP)
SG = 20.0                                                                                     # the fascia: white with the stand's name on the east side, dark at the west end (1993)
wall("mb_white", 0, 37.0, 3.0, 8.55, 9.7); wall("mb_blue", 37.0, LH, 3.0, 8.55, 9.7)
s2, z2 = deck(3.15, 8.85, 7, .9, .36, 10.4, "seat_mb_bench_green")                               # the upper benches, z 8.85 to 11.0
for i in range(11):                                                                            # the glass-fronted boxes at their back
    t0, t1 = LH * i / 11, LH * (i + 1) / 11; face("mb_white", [H(t0, 10.4, z2), H(t1, 10.4, z2), H(t1, 10.4, z2 + .75), H(t0, 10.4, z2 + .75)], FWD); face("mb_glass", [H(t0, 10.46, z2 + .75), H(t1, 10.46, z2 + .75), H(t1, 10.46, 13.6), H(t0, 10.46, 13.6)], FWD)
    if i: bar("mb_rib", H(t0, 10.36, z2), H(t0, 10.36, 13.6), .14)
RZ = 13.55
q = [H(-.2, 0, RZ), H(LH + .2, 0, RZ), H(LH + .2, 15, RZ), H(-.2, 15, RZ)]; face("mb_soffit", q, -UP); face("h_roof", [p + UP * .3 for p in q], UP)
for a, b, o in ((0, 1, FWD), (1, 2, WEST), (2, 3, BACK), (3, 0, EAST)): face("mb_rib", [q[a], q[b], q[b] + UP * .3, q[a] + UP * .3], o)
for i in range(11): t = min(max(LH * i / 10, .15), LH - .15); bar("mb_rib", H(t, -.7, RZ + .42), H(t, 15, RZ + .42), .26, .32)
OUTL = [(PS, 0), (PS, 5.4), (5.0, 7.2), (5.0, 8.55), (3.0, 8.55), (3.0, 9.7), (10.4, 12.1), (10.4, RZ), (15, RZ), (15, 0)]
def tri(P):
    """ear cutting: triangles of a flat outline (u, v)"""
    P = [np.array(p, float) for p in P]; I = list(range(len(P))); T = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); A = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in I)
    if A < 0: I = I[::-1]
    while len(I) > 3:
        for q in range(len(I)):
            a, b, c = I[q - 1], I[q], I[(q + 1) % len(I)]
            if cr(P[a], P[b], P[c]) <= 1e-9 or any(min(cr(P[a], P[b], P[x]), cr(P[b], P[c], P[x]), cr(P[c], P[a], P[x])) > -1e-9 for x in I if x not in (a, b, c)): continue
            T.append((a, b, c)); I.pop(q); break
        else: break
    return T + [tuple(I)] if len(I) == 3 else T
def endwall(mat, t, o, outl, th=.2):
    for a, b, c in tri(outl):
        for off, oo in ((0, o), (-th, -o)): d = o * off; face(mat, [H(t, *outl[x]) + d for x in (a, b, c)], oo)
    for (s0, z0), (s1_, z1_) in zip(outl, outl[1:] + outl[:1]): a, b = H(t, s0, z0), H(t, s1_, z1_); n = no * -(z1_ - z0); face(mat, [a, b, b - o * th, a - o * th], np.r_[n * (1 if True else 0), (s1_ - s0)])
endwall("mb_white", LH + .2, WEST, OUTL); endwall("mb_white", -.2, EAST, OUTL)
face("mb_white", [H(-.2, 15, 0), H(LH + .2, 15, 0), H(LH + .2, 15, RZ), H(-.2, 15, RZ)], BACK)
# the blue seats in front: twelve rows, two aisles, a low concrete side and a black rail each side (old-grandstands1, 200503-2)
t0, t1, s0, s1b = BL; n = 12; tr_ = (s1b - s0) / n; ZB = lambda q: .75 + (Z3 - .75) * q / (n - 1); BA = (21.6, 31.4)
face("mb_conc", [H(t0, s0, 0), H(t1, s0, 0), H(t1, s0, ZB(0)), H(t0, s0, ZB(0))], FWD)
for q in range(n):
    s, z = s0 + tr_ * q, ZB(q); face("mb_conc", [H(t0, s, z), H(t1, s, z), H(t1, s + tr_, z), H(t0, s + tr_, z)], UP)
    if q: face("mb_conc", [H(t0, s, ZB(q - 1)), H(t1, s, ZB(q - 1)), H(t1, s, z), H(t0, s, z)], FWD)
    for a, b in runs(t0 + .3, t1 - .3, BA): plant("seat_mb_blue", H(a, s + tr_ - .02, z), H(b, s + tr_ - .02, z), FWD)
    for t, o in ((t0, EAST), (t1, WEST)): slab("mb_kerb", [H(t - .1, s), H(t + .1, s), H(t + .1, s + tr_), H(t - .1, s + tr_)], 0, z + .22)
for t in (t0, t1): rail([H(t, s0 + .2, ZB(0) + .22), H(t, s1b - .3, ZB(n - 1) + .22)], h=.85)
for a, b in runs(t0, t1, BA): rail([H(a, s0 + .06, ZB(0)), H(b, s0 + .06, ZB(0))], h=.8, mid=False)
W_ = 12.6; T0 = 36.2; face("h_band", [H(T0, 2.97, 8.55), H(T0 - W_, 2.97, 8.55), H(T0 - W_, 2.97, 9.7), H(T0, 2.97, 9.7)], FWD, [(550 / 1600, 1), (850 / 1600, 1), (850 / 1600, 0), (550 / 1600, 0)])      # the stand's name, 10 m of letters at the white part's west end (1993)

# ------------------------------------------------------------------------------------------ the club building between the two stands (last game panorama, 1993, and old-grandstands2)
E0, E1 = np.array(loc(FF[0])), np.array(loc(RR[0]))
def endt(s): return float(E0[0] + (E1[0] - E0[0]) * (s - E0[1]) / (E1[1] - E0[1]))             # where the long stand's end is, at s
def level(mat, z0, z1, a, b, sill=None): P = [H(*a, z0), H(*b, z0), H(*b, z1), H(*a, z1)]; face(mat, P, FWD)
TA = LH + .25; F0, F1 = (TA, 1.0), (endt(1.0) - .05, 1.0); O1 = [F0, F1, (E1[0] + .25, E1[1] + .3), (80.7, 3.8), (83.2, 7.6), (79.0, 9.2), (65.7, 15.0), (TA, 14.8)]
HP2 = [H(*p)[:2] for p in O1]; mB = np.mean(HP2, 0)
for i, (a, b) in enumerate(zip(HP2, HP2[1:] + HP2[:1])):
    if i: o = np.array([b[1] - a[1], a[0] - b[0]]); o *= np.sign(o @ ((a + b) / 2 - mB)); face("mb_wall" if i == len(HP2) - 1 else "p_brickblock", [[*a, 0], [*b, 0], [*b, 12.2], [*a, 12.2]], [*o, 0])
OV = [(TA, .55), (F1[0] - .2, .55), (E1[0] + .1, E1[1] + .3), (81.0, 3.5), (83.6, 7.7), (79.2, 9.6), (65.8, 15.4), (TA, 15.2)]
for a, b, c in tri(OV): face("mb_whiteroof", [H(*OV[x], 12.5) for x in (a, b, c)], UP); face("mb_soffit", [H(*OV[x], 12.2) for x in (a, b, c)], -UP)
for i, (a, b) in enumerate(zip(OV, OV[1:] + OV[:1])): p, q = H(*a), H(*b); o = np.array([b[1] - a[1], a[0] - b[0]]); m = np.mean(OV, 0); o *= np.sign(o @ ((np.array(a) + b) / 2 - m)); face("mb_rib" if i == 0 else "mb_whiteroof", [p + UP * 12.2, q + UP * 12.2, q + UP * 12.5, p + UP * 12.5], tv.tolist() + [0] if False else np.r_[tv * o[0] + no * o[1], 0])
L3 = F1[0] - TA; at_ = lambda f: TA + L3 * f                                                   # top floor: a dark window between two grey panels, a white band under it
for f0, f1, m in ((0, .03, "mb_white"), (.03, .22, "mb_grey"), (.22, .72, None), (.72, 1.0, "mb_grey")):
    if m: level(m, 11.0, 12.2, (at_(f0), 1.0), (at_(f1), 1.0))
    else:
        level("mb_glass", 11.0, 12.2, (at_(f0), 1.25), (at_(f1), 1.25)); [bar("mb_grey", H(at_(f), 1.1, 11.0), H(at_(f), 1.1, 12.2), .1) for f in np.linspace(f0, f1, 5)]
        for f, o in ((f0, WEST), (f1, EAST)): face("mb_grey", [H(at_(f), 1.0, 11), H(at_(f), 1.25, 11), H(at_(f), 1.25, 12.2), H(at_(f), 1.0, 12.2)], o)
wall("mb_white", TA, F1[0], .9, 10.4, 11.0)
face("mb_soffit", [H(TA, 1.0, 10.4), H(F1[0], 1.0, 10.4), H(F1[0] + .1, 3.6, 10.4), H(TA, 3.6, 10.4)], -UP); level("mb_glass", 8.9, 10.4, (TA, 3.6), (F1[0] + .1, 3.6))      # middle floor: an open balcony in front of dark glass
for f in np.linspace(.1, .9, 6): bar("mb_grey", H(at_(f), 3.55, 8.9), H(at_(f), 3.55, 10.4), .1)
B0, B1 = (TA, -3.3), (endt(-3.9) - .05, -3.9)                                                  # the glass-fronted box: white below, glass above, a thin white roof that is the balcony's floor
slab("mb_white", [H(TA, -3.65)[:2], H(endt(-4.25) - .02, -4.25)[:2], H(endt(1.0) - .02, 1.0)[:2], H(endt(3.6) + .0, 3.6)[:2], H(TA, 3.6)[:2]], 8.76, 8.92, under="mb_soffit")
level("mb_white", 6.1, 7.45, B0, B1); slab("mb_conc", [H(*B0)[:2], H(*B1)[:2], H(endt(1.0) - .02, 1.0)[:2], H(TA, 1.0)[:2]], 5.98, 6.12, under="mb_soffit", side="mb_white"); level("mb_glass", 7.45, 8.76, (TA, -3.2), (B1[0], -3.8))
for f in np.linspace(0, 1, 9): p = [B0[0] + (B1[0] - B0[0]) * f, B0[1] + (B1[1] - B0[1]) * f + .04]; bar("mb_grey", H(*p, 7.45), H(*p, 8.76), .07)
face("mb_white", [H(TA + .02, -3.3, 6.1), H(TA + .02, 1.0, 6.1), H(TA + .02, 1.0, 7.45), H(TA + .02, -3.3, 7.45)], EAST); face("mb_glass", [H(TA + .02, -3.3, 7.45), H(TA + .02, 1.0, 7.45), H(TA + .02, 1.0, 8.76), H(TA + .02, -3.3, 8.76)], EAST)
rail([H(TA + .1, .4, 8.92), H(at_(.2), .4, 8.92)], mat="mb_pipe"); rail([H(at_(.75), .4, 8.92), H(F1[0] - .2, .4, 8.92)], mat="mb_pipe")
wall("mb_white", at_(.2), at_(.75), .35, 9.0, 9.72); [face("mb_dark", [H(a, .33, 9.12), H(b, .33, 9.12), H(b, .33, 9.6), H(a, .33, 9.6)], FWD) for a, b in ((at_(.22), at_(.46)), (at_(.49), at_(.73)))]      # the white-framed board on the balcony's front
T1, T2 = TA + .3, TA + 3.1                                                                     # under the box: the way in under the stand, a wall beside it, dark above
for t, o in ((T1, WEST), (T2, EAST)): face("mb_wall", [H(t, -1.0, 2.2), H(t, 7.0, 2.2), H(t, 7.0, 5.25), H(t, -1.0, 5.25)], o)
face("mb_dark", [H(T1, 7.0, 2.2), H(T2, 7.0, 2.2), H(T2, 7.0, 5.25), H(T1, 7.0, 5.25)], FWD); face("mb_soffit", [H(T1, -1.0, 5.25), H(T2, -1.0, 5.25), H(T2, 7.0, 5.25), H(T1, 7.0, 5.25)], -UP); face("mb_conc", [H(T1, 1.0, 3.0), H(T2, 1.0, 3.0), H(T2, 7.0, 3.0), H(T1, 7.0, 3.0)], UP)
wall("mb_grey", T2, endt(-1.0) - .03, -1.0, 2.0, 5.25); wall("mb_grey", T1, T2, -1.0, 5.1, 5.4); wall("mb_dark", TA, F1[0], .95, 5.2, 6.0)
bar("mb_white", H(T1 - .1, -1.1, 2.9), H(T1 - .1, -1.1, 6.0), .22); bar("mb_white", H(endt(-3.7) - .5, -3.5, 2.3), H(endt(-3.7) - .5, -3.5, 6.0), .2)

# ------------------------------------------------------------------------------------------ the long stand
SF, ZF, ZW, RISE, NR, RT, RU = 1.5, 3.9, 4.8, .32, 14, 11.5, 11.3; ST = 8                       # front wall, first row, wall top, rows, roof top and underside; an aisle every two bays
VOM = [ST * (n - 1) for n in (2, 5, 6, 8, 10, 11, 13, 15, 16)]                                 # the aisles that come up from under the stand, white sides (old-grandstands2, 200503-1)
rowS = lambda i, q: SF + .15 + (D[i] - 3.2 - SF - .15) * q / NR
isA = lambda i: i % ST == 0
ROOMS = {0: "W", 1: "W", 3: "G", 4: "G", 5: "W", 10: "W", 11: "W", 12: "G", 13: "G", 14: "W", 15: "W", 25: "W", 29: "W"}   # the rooms along the back, bay by bay from the north end; the rest dark and open
def pair(mat, i, a, za, b, zb, out): j = i + 1; face(mat, [S(i, a(i), za), S(j, a(j), za), S(j, b(j), zb), S(i, b(i), zb)], out)
K = lambda v: (lambda i: v)
for i in range(NB):
    j = i + 1; I = inw(i, j); bay = i // SUB; v = i in VOM
    for a, z in ((0, RT), (0, RU)): face("roof" if z == RT else "roof_under", [S(i, 0, z), S(j, 0, z), S(j, D[j], z), S(i, D[i], z)], UP if z == RT else -UP)
    pair("mb_rib", i, K(0), RU, K(0), RT, I)
    pair("mb_wall", i, K(SF), 1.9, K(SF), 3.95, I); pair("mb_white", i, K(SF - .05), 3.95, K(SF - .05), ZW, I); pair("mb_white", i, K(SF - .05), ZW, K(SF + .15), ZW, UP); pair("mb_white", i, K(SF + .15), ZF, K(SF + .15), ZW, -I); pair("mb_white", i, K(SF - .05), 3.95, K(SF), 3.95, -UP)
    for q in range(NR):
        a, b = (lambda x, q=q: rowS(x, q)), (lambda x, q=q: rowS(x, q + 1) if q < NR - 1 else D[x] - (1.5 if bay in ROOMS else .15)); z = ZF + RISE * q
        if v and 1 <= q < 4: continue
        pair("concrete", i, a, z, b, z, UP)
        if q and not (v and q == 4): pair("concrete", i, a, z - RISE, a, z, I)
        if isA(i) and q and not (v and q <= 4): m = lambda x, q=q: rowS(x, q) - .36; pair("mb_kerb", i, m, z - RISE / 2, a, z - RISE / 2, UP); pair("mb_kerb", i, m, z - RISE, m, z - RISE / 2, I)
    if v:                                                                                      # up from under the stand: five steps, white sides, the opening under row five
        r = lambda q: (lambda x: rowS(x, q)); n = 5
        for q in range(n): e0, e1 = (lambda x, q=q: rowS(x, 1) + (rowS(x, 3) - rowS(x, 1)) * q / n), (lambda x, q=q: rowS(x, 1) + (rowS(x, 3) - rowS(x, 1)) * (q + 1) / n); z = ZF - 1.0 * (q + 1) / (n); pair("mb_conc", i, e0, z, e1, z, UP); pair("mb_conc", i, e0, z, e0, z + .2, -I)
        pair("mb_conc", i, r(3), ZF - 1.0, r(6), ZF - 1.0, UP); pair("mb_dark", i, r(6), ZF - 1, r(6), 5.0, I); pair("mb_soffit", i, r(4), ZF + 3.6 * RISE, r(6), ZF + 3.6 * RISE, -UP); pair("mb_white", i, r(4), ZF + 3.6 * RISE, r(4), ZF + 4 * RISE + .9, I); pair("mb_white", i, lambda x: rowS(x, 4) + .1, ZF + 4 * RISE, lambda x: rowS(x, 4) + .1, ZF + 4 * RISE + .9, -I); pair("mb_white", i, r(4), ZF + 4 * RISE + .9, lambda x: rowS(x, 4) + .1, ZF + 4 * RISE + .9, UP)
        for x, o in ((i, 1), (j, -1)):
            e = S(i, 3, 0) - S(j, 3, 0); e /= np.linalg.norm(e); lo_, hi_ = [S(x, rowS(x, .15), ZF - 1), S(x, rowS(x, 4), ZF - 1), S(x, rowS(x, 4), ZF + 4 * RISE + .9), S(x, rowS(x, .15), ZW + .05)], None
            face("mb_white", lo_, -e * o); face("mb_white", [p + e * .1 * o for p in lo_], e * o); face("mb_white", [lo_[3], lo_[2], lo_[2] + e * .1 * o, lo_[3] + e * .1 * o], UP); face("mb_white", [lo_[0], lo_[3], lo_[3] + e * .1 * o, lo_[0] + e * .1 * o], I)
            face("mb_grey", [S(x, rowS(x, 4), ZF - 1), S(x, rowS(x, 6), ZF - 1), S(x, rowS(x, 6), 5.1), S(x, rowS(x, 4), 5.1)], -e * o)
    ZC = ZF + RISE * (NR - 1); rm = ROOMS.get(bay); w = lambda x: D[x] - 1.5; b_ = lambda x: D[x] - .15; bk = lambda x: D[x] - .75      # the dark back stands clear of the white band, or the two flicker from far away
    if rm == "W": pair("mb_white", i, w, ZC, w, 9.1, I); pair("mb_glass", i, w, 9.1, w, 9.75, I); pair("mb_white", i, w, 9.75, w, RU, I)
    elif rm == "G": pair("mb_white", i, w, ZC, w, 8.7, I); pair("mb_glass", i, w, 8.7, w, 10.5, I); pair("mb_white", i, w, 10.5, w, RU, I)
    else: pair("mb_dark", i, bk, ZC, bk, RU, I)
    if (i % SUB == 0) and (bay in ROOMS) != (bay - 1 in ROOMS): face("mb_white", [S(i, D[i] - 1.5, ZC), S(i, D[i] - .15, ZC), S(i, D[i] - .15, RU), S(i, D[i] - 1.5, RU)], S(i + 1, 5, 0) - S(i, 5, 0) if bay - 1 in ROOMS else S(i, 5, 0) - S(i + 1, 5, 0))
    pair("mb_white", i, lambda x: D[x], 7.3, lambda x: D[x], RT, -I); u = lambda x: D[x] - 2.6      # the back: a white band over an open walk, brick and dark openings behind its columns (aerial)
    pair("mb_soffit", i, u, 7.3, lambda x: D[x], 7.3, -UP); pair("p_brickblock" if bay in (1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 16, 17, 23, 24) else "mb_dark", i, u, 0, u, 7.3, -I)
    if i % SUB == 0 or i == NB - 1:
        x = i if i % SUB == 0 else NB; e = (RR[x] - FF[x]) / D[x]; s = np.array([-e[1], e[0]]) * (.14 if x == 0 else -.14 if x == NB else 0); s = np.r_[s * np.sign(s @ (RR[min(x + 1, NB)] - RR[max(x - 1, 0)]) * (1 if x == 0 else -1) or 1), 0] if x in (0, NB) else 0
        p, q = S(x, -.6, RT + .15) + s, S(x, D[x], RT + .4) + s; bar("mb_rib", p, q, .22, .3); bar("mb_rib", S(x, D[x] - .15, 0) + s, S(x, D[x] - .15, 7.3) + s, .26); bar("mb_rib", S(x, D[x] - 3.05, ZC) + s, S(x, D[x] - 3.05, RU) + s, .16)
def run(col, P, inward):
    """seats along a bent row, the back of its tread through the points P"""
    P = np.array(P); d = np.linalg.norm(np.diff(P, axis=0), axis=1); st = np.r_[0, np.cumsum(d)]; n = int((st[-1] - .1) / .5)
    for x in (np.arange(n) - (n - 1) / 2) * .5 + st[-1] / 2:
        u = min(int(np.searchsorted(st, x)) - 1, len(d) - 1); e = (P[u + 1] - P[u]) / d[u]; p = P[u] + e * (x - st[u]); f = np.array([-e[1], e[0], 0]); f *= np.sign(f[:2] @ (PC - p[:2])); zz = M(f); yy = np.array([0, 1.0, 0]); SEATS.setdefault(col, []).append(np.c_[np.cross(yy, zz), yy, zz, M(p)].ravel())
for b in range(0, NB, ST):
    g = list(range(b + 1, min(b + ST, NB) + 1)); col = "seat_mb_bench_green" if b < ST * 4 else "seat_mb_bench_timber"      # the four blocks at the club end are green, the rest bare grey timber (old-grandstands2, 200503-1)
    for q in range(NR):
        L_ = [S(i, rowS(i, q + 1) - .02, ZF + RISE * q) for i in g]
        for v_, x, y in ((b, 0, 1), (b + ST, -1, -2)):                                         # beside a way in the row stops clear of its white side wall
            if v_ in VOM and q < 5: L_[x] = L_[x] + (L_[y] - L_[x]) * .2 / np.linalg.norm(L_[y] - L_[x])
        run(col, L_, None)
def slope(i, out, gap):
    """an end of the stand: a white wall raked with the rows, plain wall below, the rooms' end above; gap: a way through at the front row"""
    s0, s9 = rowS(i, 0), D[i] - 3.2; t = [(SF - .05 if not gap else rowS(i, 1) + .25, ZW), (s9, ZF + RISE * NR + .75), (D[i] - 1.5, ZF + RISE * NR + .75)]; low = [(x, z - 1.5) for x, z in t]
    if gap: t[0] = (t[0][0], ZW + .35); low[0] = (t[0][0], ZF - .4)
    for m, L in (("mb_white", t + low[::-1]), ("mb_wall", low + [(D[i] - 1.5, 0), (t[0][0], 0)]), ("mb_white", [(D[i] - 1.5, 7.3), (D[i] - 1.5, RU), (D[i], RU), (D[i], 7.3)]), ("mb_wall", [(D[i] - 2.6, 0), (D[i] - 2.6, 7.3), (D[i] - 1.5, 7.3), (D[i] - 1.5, 0)])) + ((("mb_wall", [(SF, 0), (SF, ZF), (t[0][0], ZF), (t[0][0], 0)]),) if gap else ()):
        for a, b, c in tri(L):
            for off, o in ((.05, out), (-.1, -out)): face(m, [S(i, *L[x]) + out * off for x in (a, b, c)], o)
    for (a, za), (b, zb) in zip(t, t[1:]): p, q = S(i, a, za), S(i, b, zb); face("mb_white", [p + out * .05, q + out * .05, q - out * .1, p - out * .1], UP)
e0 = S(0, 5, 0) - S(1, 5, 0); d_ = RR[0] - FF[0]; e0 -= np.r_[d_ * (e0[:2] @ d_) / (d_ @ d_), 0]; e0 /= np.linalg.norm(e0); slope(0, e0, True)
e9 = S(NB, 5, 0) - S(NB - 1, 5, 0); d_ = RR[NB] - FF[NB]; e9 -= np.r_[d_ * (e9[:2] @ d_) / (d_ @ d_), 0]; e9 /= np.linalg.norm(e9); slope(NB, e9, False)
c0 = S(0, (SF + rowS(0, 1) + .25) / 2, 0); w0 = rowS(0, 1) + .25 - SF; p0 = c0 + e0 * .05; p1 = c0 + e0 * 1.4                      # the landing outside the end aisle and the steps down to the terrace (old-grandstands2)
cs = np.array([-e0[1], e0[0], 0]) * w0 / 2; slab("mb_conc", [(p0 - cs)[:2], (p0 + cs)[:2], (p1 + cs)[:2], (p1 - cs)[:2]], 1.0, ZF); p2 = p1 + e0 * 2.6; zt = tz(p2); n_ = int(np.ceil((ZF - zt) / .19)); p2 = p1 + e0 * .3 * n_; stair(p1, p2, w0, ZF, tz(p2), foot=min(tz(p2), 1.2))
for s in (-1, 1): rail([[*(p0 + cs * s * .94)[:2], ZF], [*(p1 + cs * s * .94)[:2], ZF]])
print("terrace at the foot of the steps", round(tz(p2), 2), "steps", n_)
for f in (.35, 1.15, 1.95):                                                                    # the three pairs of windows in the wall under the seats at the north end
    x = f * SUB; i = int(x); p = S(i, SF - .03, 0) * (1 - x + i) + S(i + 1, SF - .03, 0) * (x - i); e = S(i + 1, SF, 0) - S(i, SF, 0); e /= np.linalg.norm(e); face("mb_glass", [p - e * .8 + UP * 2.85, p + e * .8 + UP * 2.85, p + e * .8 + UP * 3.6, p - e * .8 + UP * 3.6], inw(i, i + 1))
    for z in (2.85, 3.6): bar("mb_white", p - e * .85 + UP * z, p + e * .85 + UP * z, .07)
    for s in (-.8, 0, .8): bar("mb_white", p + e * s + UP * 2.85, p + e * s + UP * 3.6, .06)

# ------------------------------------------------------------------------------------------ the pavilion's seats, the light tower that stood in the gap, the fence in front of the stands
GP = [np.array(q, float) for q in G["greyroof"]]; PA, PB = GP[0], GP[1]; LP = np.linalg.norm(PA - PB); pt = (PA - PB) / LP; pn = np.array([-pt[1], pt[0]]); pn = pn if (GP[2] - PB) @ pn > 0 else -pn
PV = lambda q, b, z: np.r_[PB + pt * q + pn * b, z]; PF = np.r_[-pn, 0]                         # five low rows and a glass-fronted room behind them (old-grandstands1): the old seven rows ran up to 1.2 m from the ceiling
k.drop("ian_drake_pavilion", "p_tread")
Rp = lambda q0, q1, b0, b1, z: face("concrete", [PV(q0, b0, z), PV(q1, b0, z), PV(q1, b1, z), PV(q0, b1, z)], UP)
for r in range(5):
    b, z = .1 + .9 * r, 5.0 + .32 * r; e = b + .9 if r < 4 else 6.6; Rp(.1, LP - .1, b, e, z)
    if r: face("concrete", [PV(.1, b, z - .32), PV(LP - .1, b, z - .32), PV(LP - .1, b, z), PV(.1, b, z)], PF)
    q0 = .4
    while loc(PB + pt * q0 + pn * (b + .9))[0] > -.3: q0 += .1
    for x0, x1 in ((q0, LP / 2 - .6), (LP / 2 + .6, LP - .4)): plant("seat_mb_green", PV(x0, b + .88, z), PV(x1, b + .88, z), PF)
    if r: Rp(LP / 2 - .55, LP / 2 + .55, b - .4, b, z - .16); face("mb_kerb", [PV(LP / 2 - .55, b - .4, z - .32), PV(LP / 2 + .55, b - .4, z - .32), PV(LP / 2 + .55, b - .4, z - .16), PV(LP / 2 - .55, b - .4, z - .16)], PF)
for z0, z1, m in ((6.28, 7.0, "mb_wall"), (7.0, 8.35, "mb_glass"), (8.35, 8.8, "mb_wall")): face(m, [PV(.05, 6.6, z0), PV(LP - .05, 6.6, z0), PV(LP - .05, 6.6, z1), PV(.05, 6.6, z1)], PF)
for x in np.linspace(.05, LP - .05, 9): bar("mb_white", PV(x, 6.55, 7.0), PV(x, 6.55, 8.35), .08)
for n in ("light_towers", "lamp_lenses"): print(n, k.drop(n, "", lambda c: np.hypot(c[:, 0] + 78.5, c[:, 2] + 63.56) < 4))      # no tower stands over the club in the 1993 panorama
fm = lambda c: np.arctan2(-c[:, 2] - PC[1], c[:, 0] - PC[0]) % TAU
AF0, AF1 = PA0 - .03, A0 + .62 * (A1 - A0)
gp = np.concatenate([p.V.reshape(-1, 3) for p in k.find("fence_posts_gates", "gate_steel")]); ga = fm(gp); rg = ga[np.hypot(gp[:, 0] + 50, gp[:, 2] + 60) < 14]; GA = (rg.min(), rg.max())      # the race gate
KEEP = [(GA[0] - .055, GA[0]), (A0 + .30, A0 + .36), (A0 + .62, A0 + .68), (A0 + .86, A0 + .92)]      # the few white boards there: one beside the race gate (1993)
A = np.unique(np.r_[np.arange(AF0, AF1, .9 / 78), GA, [x for w in KEEP for x in w]]); A = A[np.r_[True, np.diff(A) > 1e-4]]; ANGF = A
for p in k.find("fence", "fence_white"):
    if p.node == "fence": a = fm(p.V.mean(1)); p.keep &= ~((a > AF0) & (a < AF1))
for q_, (a, b) in enumerate(zip(A, A[1:])):
    m = (a + b) / 2
    if GA[0] < m < GA[1]: continue
    p, q = at(a, float(rp(a)) + .33), at(b, float(rp(b)) + .33); IN = np.r_[PC - p[:2], 0]
    if any(x < m < y for x, y in KEEP):
        for d, o in ((0, 1), (.05, -1)): o_2 = np.r_[(p[:2] - PC) / np.linalg.norm(p[:2] - PC), 0] * d; face("mb_white", [p + o_2, q + o_2, q + o_2 + UP, p + o_2 + UP], IN * o)
        face("mb_white", [p + UP, q + UP, q + UP + o_2, p + UP + o_2], UP); continue
    for z in (1.0, .1): bar("mb_pipe", p + UP * z, q + UP * z, .05)
    face("chainwire", [p + UP * .1, q + UP * .1, q + UP * 1.0, p + UP * 1.0], IN, [(a * 78 / .5, .2), (b * 78 / .5, .2), (b * 78 / .5, 2.0), (a * 78 / .5, 2.0)])
    if q_ % 3 == 0: bar("mb_pipe", p, p + UP * 1.02, .06)
k.move("fence", "fence_white", None, "mb_white"); k.move("ian_drake_pavilion", "p_white", None, "mb_white"); k.move("ian_drake_pavilion", "p_roof", None, "mb_tan")      # tan front slope: old-grandstands1, cream on the 1997 aerial
go = np.arctan2(-GO[:, 2] - PC[1], GO[:, 0] - PC[0]) % TAU; gr = np.hypot(GO[:, 0] - PC[0], -GO[:, 2] - PC[1]); AS = np.arange(PA0 - .12, A1 + .06, .02)      # the asphalt behind and under the stands (aerial)
ext = np.array([max(gr[np.abs(go - a) < .03].max(initial=0), terr(a)[2] + 2) for a in AS])
for a, b, r, q in zip(AS, AS[1:], ext, ext[1:]): face("mb_asphalt", [at(a, terr(a)[2] - 1.5, -.02), at(b, terr(b)[2] - 1.5, -.02), at(b, q, -.02), at(a, r, -.02)], UP)
HOLES = [(3, 33, -123, -112, -.3, "mb_grass"), (-48, -34, -116, -105, -.2, "mb_asphalt"), (-101, -83, -63, -36, -.2, "mb_asphalt"), (14, 33, 100, 107, -.25, "mb_grass"), (-68, -12, 103, 115, -.2, "mb_grass")]
for x0, x1, z0, z1, y, m in HOLES: face(m, [[x0, -z0, y], [x1, -z0, y], [x1, -z1, y], [x0, -z1, y]], UP)      # the land had gaps round the ground, down to nothing
for n, m in (("club_sawtooth", "w_sawtooth"), ("club_rearroof", "w_rearroof")):                 # brick at the back of the club, as the aerial
    for p in k.find(n, m):
        for t in p.V: c = np.stack([t[:, 0], -t[:, 2], t[:, 1]], 1); face("p_brickblock", c)
        p.keep[:] = False
g = gp[np.hypot(gp[:, 0] + 50, gp[:, 2] + 60) < 14]; gc = np.array([g[:, 0].mean(), -g[:, 2].mean()]); d0 = H((T1 + T2) / 2, -1.2)[:2]; u = (d0 - gc); L = np.linalg.norm(u); u /= L; c = np.array([-u[1], u[0]]) * 1.45
print("race gate", loc(gc), "race", round(L, 1), "m")
for s in (-1, 1):                                                                              # the race: rails either side from the gate in the fence up to the way in under the club (1993)
    P = [[*(gc + u * x + c * s), tz(gc + u * x + c * s)] for x in np.arange(1.0, L - .1, 1.5)]
    rail(P, h=1.0, mat="mb_pipe", post=1.5)

# ------------------------------------------------------------------------------------------ out
# the pavilion's front under its sign: brick, a doorway and three pairs of white-framed windows (old-grandstands1), where painted doors were
k1.drop("ian_drake_pavilion", "p_rooms"); fy = -.02; W3 = [(2.75, 5.8), (6.5, 9.55), (10.2, 13.2)]; z0, z1 = 3.3, 4.12
def pf(m, x0, x1, za, zb, d=fy): face(m, [PV(x0, d, za), PV(x1, d, za), PV(x1, d, zb), PV(x0, d, zb)], PF)
xs = [0, .4, 2.1] + [x for w in W3 for x in w] + [LP]
for x0, x1 in zip(xs, xs[1:]):
    if x0 == .4: pf("mb_dark", x0, x1, 0, 4.2, .5); pf("p_brickblock", x0, x1, 4.15, 4.2); continue
    if any(abs(x0 - w[0]) < .01 for w in W3):
        pf("p_brickblock", x0, x1, 0, z0); pf("p_brickblock", x0, x1, z1, 4.2); pf("mb_glass", x0, x1, z0, z1, .06)
        for z in (z0, z1): bar("mb_white", PV(x0, fy, z), PV(x1, fy, z), .07)
        for x in (x0, (x0 + x1) / 2, x1): bar("mb_white", PV(x, fy, z0), PV(x, fy, z1), .07)
    else: pf("p_brickblock", x0, x1, 0, 4.2)
for x, o in ((.4, 1), (2.1, -1)): face("p_brickblock", [PV(x, fy, 0), PV(x, .5, 0), PV(x, .5, 4.2), PV(x, fy, 4.2)], np.r_[pt * o, 0])
foot = lambda a: bank(a) + 1.8 + 5.5                                                             # where the bank's back slope meets the ground
# the trees: in the 1997 aerial the houses stand clear of low garden trees, and a belt of dark shrubs runs behind the bank's crest on the outer side
TB = os.environ.get("TREES", BASE); t = np.fromfile(TB + "/backdrop_trees.bin", "<f4").reshape(-1, 6); tc = np.fromfile(TB + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3); rn = np.random.default_rng(3); n_ = len(t); far = np.hypot(t[:, 0], t[:, 2]) > 185
keep = ~far | (rn.random(n_) < .7); t, tc = t[keep].copy(), tc[keep]; t[:, 3:5] *= .66
B = np.array(json.load(open(HERE + "/shrubs.json"))); st = np.r_[0, np.cumsum(np.hypot(*np.diff(B, axis=0).T))]; new = []
for x in np.arange(0, st[-1], 1.7):
    q = np.array([np.interp(x, st, B[:, 0]), np.interp(x, st, B[:, 1])]); u = (q - PC) / np.linalg.norm(q - PC); q = q + u * rn.uniform(0, 5.5) + rn.normal(0, .5, 2); a_ = float(polar(q)[0][0])
    q = q if np.linalg.norm(q - PC) > foot(a_) else PC + u * (foot(a_) + rn.uniform(0, 3)); h = rn.uniform(2.6, 5.0); new.append((q[0], 0., -q[1], h, h * rn.uniform(.42, .6), rn.random()))
new = np.array(new, "<f4"); lum = tc.sum(1); dk = tc[lum < np.percentile(lum, 40)]
np.concatenate([t, new]).astype("<f4").tofile(OUT + "/backdrop_trees.bin"); np.concatenate([tc, dk[rn.integers(0, len(dk), len(new))]]).astype("<f4").tofile(OUT + "/backdrop_trees_col.bin"); print("trees", n_, "->", len(t), "+", len(new), "shrubs")
SEATS["seat_mb_blue"] = [q for q in SEATS["seat_mb_blue"] if np.hypot(q[3] + 47.53, q[11] + 60.83) > .1]      # the one seat the bank's corner runs into
def tmpl(parts): return np.concatenate([box(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]), [(x1 - x0) / 2, 0, 0], [0, (y1 - y0) / 2, 0], [0, 0, (z1 - z0) / 2]) for x0, x1, y0, y1, z0, z1 in parts]).astype("<f4")
bench = tmpl(((-.25, .25, .42, .46, .32, .64), (-.25, .25, .66, .84, .17, .20), (-.02, .02, 0, .84, .20, .24), (-.02, .02, 0, .42, .5, .54)))      # a plank, a plank back on steel posts (old-grandstands3)
nrm = np.cross(bench[:, 1] - bench[:, 0], bench[:, 2] - bench[:, 0]); mid_ = bench.mean(1); bench = bench[~((np.abs(nrm[:, 0]) > np.abs(nrm[:, 1:]).max(1)) & (np.abs(np.abs(mid_[:, 0]) - .25) < 1e-3))]
open(OUT + "/seat_tmpl.bin", "wb").write(open(HERE + "/../../../assets/grounds/york_park/seat_tmpl.bin", "rb").read())
for f in os.listdir(OUT):
    if f.startswith("seats_") or f.startswith("seat_tmpl_"): os.remove(OUT + "/" + f)
for col, L in SEATS.items():
    np.array(L, "<f4").tofile(OUT + "/seats_%s.bin" % col)
    if "bench" in col: bench.tofile(OUT + "/seat_tmpl_%s.bin" % col)
P1 = {"h_band"}                                                                # paints that live in part 1
for m, L in Q3.items(): (k1 if m in P1 else k).add(m, np.array([x[0] for x in L]), np.array([x[1] for x in L]), node="moorabbin_new")
print("seats", sum(map(len, SEATS.values())), {c: len(v) for c, v in SEATS.items()}, "triangles before", before)
k1.save(OUT + "/moorabbin_part1.glb"); k.save(OUT + "/moorabbin_part2.glb")
