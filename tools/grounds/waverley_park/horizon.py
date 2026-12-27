"""Waverley Park's far land: Mulgrave, Wheelers Hill, Springvale and the suburbs round them, the Dandenongs to the east and Port Phillip to the south-west, from the edge of
the surroundings map (1 km) out to 90 km, on the survey's heights (terrain.py far waverley_park). Two maps, 12 km and 90 km wide, traced from satellite pictures into flat
colours of ours; houses out to 2.6 km from Overture's footprints, each a plain block with its own roof colour; trees as clumps out to 4.3 km. Marrara's horizon.py for this place.
    python horizon.py SAT6.png SAT45.png OVERTURE.json OUTDIR [--map]      (--map: only far_map.png, which surrounds.py matches its colours to; OUTDIR holds terrain.bin)"""
import io, json, math, os, struct, sys
import cv2, numpy as np, shapely
from PIL import Image
from scipy import ndimage
from shapely import wkt
HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.dirname(HERE) if os.path.basename(os.path.dirname(HERE)) == "grounds" else "D:/Temp/claude/wt_two/tools/grounds"; sys.path[:0] = [HERE, G, os.path.join(G, "terrain")]
import near_land as N, terrain
from glbkit import Prim
from surrounds import empty
from glbkit import Kit
LAT, LON = -37.9256, 145.1887; p = math.radians(LAT); MLA = 111132.92 - 559.82 * math.cos(2 * p) + 1.175 * math.cos(4 * p); MLO = 111412.84 * math.cos(p) - 93.5 * math.cos(3 * p)
R0, R1, R2, SEA = 1016.0, 6000.0, 90000.0, -87.0; rng = np.random.default_rng(11)


def survey():
    """Heights over the turf at any place: terrain.bin to 3 km, the 60 m far survey beyond, the sea past that."""
    b = open(os.path.join(sys.argv[4], "terrain.bin"), "rb").read(); h = struct.unpack("<8f", b[:32]); n, m = int(h[2]), int(h[5]); A = np.frombuffer(b, "<i2", n * n, 32).reshape(n, n) / 100.; B = np.frombuffer(b, "<i2", m * m, 32 + 2 * n * n).reshape(m, m) / 100.; F = terrain.load("waverley_park", far=True); C = np.nan_to_num(np.asarray(F.h, float), nan=SEA)
    def s(H, half, st, x, z): u, v = np.clip((x + half) / st, 0, len(H) - 1.001), np.clip((-z + half) / st, 0, len(H) - 1.001); i, j = u.astype(int), v.astype(int); a, c = u - i, v - j; return H[j, i] * (1 - a) * (1 - c) + H[j, i + 1] * a * (1 - c) + H[j + 1, i] * (1 - a) * c + H[j + 1, i + 1] * a * c
    def at(x, z):
        x, z = np.asarray(x, float) + 1.08, np.asarray(z, float) - 5.64; f = np.maximum(abs(x), abs(z)); w = np.clip((f - 2300) / 600, 0, 1); return np.where(f < h[0], s(A, h[0], h[1], x, z), s(B, h[3], h[4], x, z) * (1 - w) + s(C, F.half, F.step, x, z) * w)
    return at


def flat(src, k, least=5, take=200000):
    """A picture as K flat colours of ours: its patches smoothed over and cleared of specks, each the middle colour of what it covers (linear)."""
    ms = cv2.pyrMeanShiftFiltering(src, 3, 12, maxLevel=1); f = (cv2.cvtColor(ms.astype("f4") / 255, cv2.COLOR_BGR2Lab) * [.75, 1.6, 1.6]).astype("f4"); S = f.reshape(-1, 3)[rng.choice(f.shape[0] * f.shape[1], take, replace=False)]; cv2.setRNGSeed(3); C = cv2.kmeans(S, k, None, (3, 60, .1), 4, cv2.KMEANS_PP_CENTERS)[2]
    lb = np.concatenate([np.argmin(((f[i:i + 128, :, None] - C) ** 2).sum(-1), -1) for i in range(0, len(f), 128)]); best = np.full(lb.shape, -1., "f4"); res = lb.copy()
    for c in range(k): g = cv2.GaussianBlur((lb == c).astype("f4"), (0, 0), .7); t = g > best; best[t] = g[t]; res[t] = c
    lb = res; bad = np.zeros(lb.shape, bool)
    for c in range(k): q, _ = ndimage.label(lb == c); s = np.bincount(q.ravel()); s[0] = 1 << 30; bad |= s[q] < least
    lb = lb[tuple(ndimage.distance_transform_edt(bad, return_distances=False, return_indices=True))]; L = N.lin(src[..., ::-1].astype("f4") / 255); return np.array([np.median(L[lb == c], 0) if (lb == c).any() else np.zeros(3) for c in range(k)])[lb]


def far_map(src, half, h, k):
    n = len(src); r = n / 2 / half; c = (np.arange(n) + .5) / r - half; X, Z = np.meshgrid(c, c); H = np.where(np.maximum(abs(X), abs(Z)) > 29500, SEA, h(X, Z)); l = cv2.cvtColor(cv2.GaussianBlur(src, (0, 0), 1.5).astype("f4") / 255, cv2.COLOR_BGR2Lab); wet = ((l[..., 2] < 0) | ((l[..., 1] < -9) & (l[..., 2] < 6) & (l[..., 0] > 28))) & (H < SEA + (2.2 if half < 1e4 else 9)); wet = ndimage.binary_opening(wet, iterations=2) | (H < SEA + .15) & (l[..., 2] < (13 if half < 1e4 else 0))
    wet &= (H < SEA + 9) | (half < 1e4); q, _ = ndimage.label(~wet); s = np.bincount(q.ravel()); s[0] = 1 << 30; wet |= s[q] < 60; q, _ = ndimage.label(wet); s = np.bincount(q.ravel()); s[0] = 0; wet = s[q] > (400 if half < 1e4 else 40)
    im = N.settle(flat(src, k).astype("f4")); d = ndimage.distance_transform_edt(wet) / r; col = lambda *v: N.lin(np.array(v, "f4") / 255.); t = np.clip(d / 700, 0, 1)[..., None]; u = np.clip((d - 700) / 6000, 0, 1)[..., None]; sea = col(96, 120, 108) * (1 - t) + col(58, 98, 108) * t; sea = sea * (1 - u) + col(38, 70, 96) * u; w = cv2.GaussianBlur(wet.astype("f4"), (0, 0), .8)[..., None]; return (np.clip(N.enc(im * (1 - w) + sea * w), 0, 1) * 255 + .5).astype("u1"), wet


def put(k, node, mat, V, C, alpha=None):
    """Triangles V (n, 3, 3) with a colour each (n, 3), corners shared, as their own node."""
    N_ = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); N_ /= np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-9); P = V.reshape(-1, 3); N_ = N_.repeat(3, 0); C = np.repeat(C, 3, 0).reshape(-1, 3); C = np.c_[C, np.full(len(C), 1.0 if alpha is None else alpha)]; _, a, inv = np.unique(np.round(np.c_[P, N_, C], 3), axis=0, return_index=True, return_inverse=True)
    acc = acc_(k); node_(k, node, mat, V, acc, dict(POSITION=acc(P[a], "VEC3"), NORMAL=acc(N_[a], "VEC3"), COLOR_0=acc(C[a], "VEC4")), inv)


def acc_(k):
    def acc(A, typ):
        A = np.ascontiguousarray(A.astype("<f4")); k.b = bytes(k.b) + b"\0" * (-len(k.b) % 4); k.j["bufferViews"].append(dict(buffer=0, byteOffset=len(k.b), byteLength=A.nbytes)); k.b += A.tobytes(); k.j["accessors"].append(dict(bufferView=len(k.j["bufferViews"]) - 1, componentType=5126, count=len(A), type=typ)); return len(k.j["accessors"]) - 1
    return acc


def node_(k, node, mat, V, acc, at, inv):
    k.j["meshes"].append(dict(name=node, primitives=[])); k.j["nodes"].append(dict(name=node, mesh=len(k.j["meshes"]) - 1)); k.j["scenes"][k.j.get("scene", 0)]["nodes"].append(len(k.j["nodes"]) - 1)
    r = Prim(); r.key = (len(k.j["meshes"]) - 1, 0); r.node, r.mat, r.M, r.T, r.V = node, mat, np.eye(4), inv.ravel().reshape(-1, 3), V; r.keep = np.ones(len(V), bool); r.src = dict(attributes=at, material=next(i for i, m in enumerate(k.j["materials"]) if m["name"] == mat), mode=4); k.prims.append(r)


def houses(k, f, h, src, half):
    """Each house between 1 and 2.6 km a block as long, wide and high as it is, its roof the colour the picture has there."""
    L = N.lin(cv2.GaussianBlur(src, (0, 0), .7)[..., ::-1].astype("f4") / 255); r = len(src) / 2 / half; V, C = [], []; n = 0
    for o in json.load(open(f)):
        g = shapely.transform(wkt.loads(o["wkt"]), lambda c: np.c_[(c[:, 0] - LON) * MLO, -(c[:, 1] - LAT) * MLA]).buffer(0); c = g.centroid; R = math.hypot(c.x, c.y)
        if g.area < (60 if R < 1500 else 115 if R < 2000 else 200) or not 1022 < R < 2600: continue
        q = g.minimum_rotated_rectangle; P = np.array(q.exterior.coords)[:4]; P = P if shapely.is_ccw(q.exterior) else P[::-1]; e = np.hypot(*(P[1] - P[0])), np.hypot(*(P[2] - P[1])); P = P if e[0] >= e[1] else np.roll(P, -1, 0); P = c.coords[0] + (P - P.mean(0)) * math.sqrt(min(1, g.area / q.area)); w = min(e); Z = float(h(P[:, 0], P[:, 1]).min()) - .4; low = g.area < 420
        y = Z + .4 + (o["height"] or (o["num_floors"] * 3.2 + .6 if o["num_floors"] else 4.6 if low else 7.0)); at = lambda p, y: [p[0], y, p[1]]; m = L[int((c.y + half) * r), int((c.x + half) * r)]; roof = np.clip(N.enc(np.clip(m, .03, .55)), 0, 1); wall = np.array([.62, .58, .50]) * rng.uniform(.8, 1.05); a, b, c_, d = P; n += 1
        eave = y - (min(1.7, .2 * w) if low else 0); V += [[at(p, Z), at(q_, eave), at(q_, Z)] for p, q_ in zip(P, np.roll(P, -1, 0))] + [[at(p, Z), at(p, eave), at(q_, eave)] for p, q_ in zip(P, np.roll(P, -1, 0))]; C += [wall] * 8
        if low: i = min(.5 * w / max(e), .45); m1, m2 = (a + d) / 2, (b + c_) / 2; s, t = at(m1 + (m2 - m1) * i, y), at(m2 + (m1 - m2) * i, y); A, B, D, E = at(a, eave), at(b, eave), at(c_, eave), at(d, eave); V += [[A, s, t], [A, t, B], [D, t, s], [D, s, E], [B, t, D], [E, s, A]]; C += [roof] * 6
        else: V += [[at(a, y), at(c_, y), at(b, y)], [at(a, y), at(d, y), at(c_, y)]]; C += [roof] * 2
    put(k, "city_far_low_v", "city_towers", out(np.array(V, float)), np.array(C), 0.0); print("far houses", n, "triangles", len(V))


def out(V):
    """Turned so each block's faces look away from it: roofs up, walls as laid."""
    n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); f = n[:, 1] < -.2 * np.linalg.norm(n, axis=1); V[f] = V[f][:, ::-1]; return V


def clumps(k, h, src, half, ref):
    l = cv2.cvtColor(src.astype("f4") / 255, cv2.COLOR_BGR2Lab); r = len(src) / 2 / half; g = cv2.GaussianBlur(l, (0, 0), 1.2); m = (g[..., 0] < 41) & (g[..., 1] < -2.2) & (g[..., 2] > 2); L = N.lin(cv2.GaussianBlur(src, (0, 0), 2)[..., ::-1].astype("f4") / 255); rows = []
    for a, b, s in ((1026, 1500, 21.), (1500, 2500, 38.), (2500, 4300, 66.)):
        c = np.arange(-b, b, s); X, Z = np.meshgrid(c, c); X = X + rng.uniform(-.38, .38, X.shape) * s; Z = Z + rng.uniform(-.38, .38, X.shape) * s; R = np.hypot(X, Z); i, j = ((Z + half) * r).astype(int).clip(0, len(m) - 1), ((X + half) * r).astype(int).clip(0, len(m) - 1); o = (R > a) & (R <= b) & (cv2.boxFilter(m.astype("f4"), -1, (max(1, int(s * r * .5)) | 1,) * 2)[i, j] > .45); rows.append(np.c_[X[o], Z[o], np.full(o.sum(), s * .62), L[i[o], j[o]]])
    t = np.concatenate(rows); y = h(t[:, 0], t[:, 1]); H = rng.uniform(8, 13.5, len(t)) + .06 * t[:, 2]; c = t[:, 3:]; rel = (c + .004) / np.median(c + .004, 0); lum = rel @ [.25, .65, .1]; rel = .5 * rel + .5 * lum[:, None]; col = np.median(ref, 0) * np.clip(rel, .6, 1.7) ** .7 * rng.uniform(.88, 1.12, (len(t), 1)); w = np.arange(5) * 2 * np.pi / 5
    ph = rng.uniform(0, 6.28, len(t)); q = lambda f, u, dy: np.stack([t[:, 0, None] + f * t[:, 2, None] * np.cos(w + ph[:, None] + dy), np.repeat((y + H * u)[:, None], 5, 1), t[:, 1, None] + f * t[:, 2, None] * np.sin(w + ph[:, None] + dy)], -1); lo, hi = q(.94, .0, 0), q(.80, .68, .4); top = np.stack([t[:, 0], y + H, t[:, 1]], -1)
    P = np.concatenate([lo, hi, top[:, None]], 1); n = len(t); c0 = np.stack([t[:, 0], y + H * .3, t[:, 1]], -1)[:, None]; N_ = P - c0; N_[..., 1] *= .7; N_ /= np.linalg.norm(N_, axis=-1, keepdims=True); C = np.clip(col[:, None] * np.r_[np.full(5, .60), np.full(5, .92), 1.2][None, :, None], 0, 1)
    I = np.array([v for i in range(5) for v in ((i, 5 + i, (i + 1) % 5), ((i + 1) % 5, 5 + i, 5 + (i + 1) % 5), (5 + i, 10, 5 + (i + 1) % 5))]); I = (np.arange(n)[:, None, None] * 11 + I).reshape(-1, 3); P = P.reshape(-1, 3); acc = acc_(k); node_(k, "trees_far_v", "horizon_trees", P[I], acc, dict(POSITION=acc(P, "VEC3"), NORMAL=acc(N_.reshape(-1, 3), "VEC3"), COLOR_0=acc(np.c_[C.reshape(-1, 3), np.ones(len(P))], "VEC4")), I); print("clumps", len(t), "triangles", 15 * len(t), "colour", np.median(col, 0).round(3))


def land(k, h, node, mat, tex, half, r0, r1, step, add, spokes):
    k.paint(mat, rough=1., tex=tex); r = [r0]
    while r[-1] < r1: r.append(min(r1, r[-1] * step + add))
    a = np.arange(spokes + 1) * 2 * np.pi / spokes; Rr, Aa = np.meshgrid(r, a, indexing="ij"); X, Z = Rr * np.cos(Aa), Rr * np.sin(Aa); Y = np.maximum(h(X, Z), SEA) - .03; Y[0] -= .6
    V = np.stack([X, Y, Z], -1); U = np.clip(np.stack([X, Z], -1) / (2 * half) + .5, .001, .999); q = lambda W: np.concatenate([np.stack([W[:-1, :-1], W[1:, :-1], W[1:, 1:]], 2), np.stack([W[:-1, :-1], W[1:, 1:], W[:-1, 1:]], 2)]).reshape(-1, 3, W.shape[-1]); TV, TU = q(V), q(U); up = np.cross(TV[:, 1] - TV[:, 0], TV[:, 2] - TV[:, 0])[:, 1] < 0; TV[up] = TV[up][:, ::-1]; TU[up] = TU[up][:, ::-1]; k.add(mat, TV, TU, node); print(node, len(TV), "triangles, heights", Y.min().round(1), Y.max().round(1))


def main():
    s6, s45, ov, o = sys.argv[1:5]; h = survey(); A = cv2.imread(s6); B = cv2.imread(s45); f = lambda I, n: Image.fromarray(I).resize((n, n), Image.LANCZOS)
    a, _ = far_map(A, R1, h, 26); f(a, 2048).save(os.path.join(o, "far_map.png"))
    if "--map" in sys.argv: return
    b, _ = far_map(B, 45000.0, h, 20); q = io.BytesIO(); I = f(b, 1024); I.save(os.path.join(o, "far_map45.png")); I.save(q, "PNG", optimize=True); k = Kit(empty(os.path.join(o, "_empty.glb"))); t = io.BytesIO(); f(a, 2048).save(t, "PNG", optimize=True)
    land(k, h, "terrain_land_v", "horizon_land_v", t.getvalue(), R1, R0, R1, 1.026, 8, 300); land(k, h, "terrain_land_w", "horizon_land_w", q.getvalue(), 45000.0, R1 - 30, R2, 1.07, 60, 180)
    k.paint("city_towers", (255, 255, 255), .95); k.paint("horizon_trees", (255, 255, 255), 1.); houses(k, ov, h, A, R1); clumps(k, h, A, R1, np.fromfile(os.path.join(G, "../../assets/grounds/victoria_park/trees_col.bin"), "<f4").reshape(-1, 3)); k.save(os.path.join(o, "waverley_park_horizon.glb")); os.remove(os.path.join(o, "_empty.glb"))


if __name__ == "__main__": main()
