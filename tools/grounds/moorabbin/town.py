"""The suburb round Moorabbin Oval as the 1997 aerial shows it: python town.py IN OUT (folders; once, on the backdrop after land_colour.py).
town.json, read off the aerial through its solved camera: `roofs` x, z and tone (linear) of every roof it shows; `new` the houses (h) and sheds (s) it shows that the
map lacked: x, z, length, width, angle of the length, kind, tone; `gone` three houses built later; `clear` trees standing where it shows a roof, a road or open lawn, `plant` where its trees stand and ours lacked one. Roofs the aerial does not reach take a tone drawn from the same mix.
The new ones are the town's own hip-roof house: same wall height, overhang, texture scale and wall colours."""
import sys, os, json
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../ikon_park")
from glb_edit import Ed, enc, dec
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.interpolate import LinearNDInterpolator
IN, OUT = sys.argv[1:3]; D = json.load(open(HERE + "/town.json")); rng = np.random.default_rng(1997); e = Ed(IN + "/moorabbin_backdrop_part1.glb")
def prim(mat): k = e.names().index(mat); return next(p for m in e.j["meshes"] for p in m["primitives"] if p.get("material") == k)
def geo(mat): p = prim(mat); return {n: e.acc(i) for n, i in p["attributes"].items()}, e.acc(p["indices"]).ravel().astype(np.int64).reshape(-1, 3)
def bodies(P, I):
    q, inv = np.unique((P * 1000).round().astype(np.int64), axis=0, return_inverse=True); J = inv.ravel()[I]; n = len(q)
    l = connected_components(coo_matrix((np.ones(len(J) * 2), (np.r_[J[:, 0], J[:, 1]], np.r_[J[:, 1], J[:, 2]])), shape=(n, n)), directed=False)[1]; return l[J[:, 0]]
def put(mat, A, I):
    """write a primitive back with a new number of corners"""
    p = prim(mat)
    for n, i in list(p["attributes"].items()) + [("idx", p["indices"])]:
        a, t, c = e._dt(i); x = I.reshape(-1, 1) if n == "idx" else A[n]; x = (np.clip(x, 0, 1) * np.iinfo(t).max).round().astype(t) if a.get("normalized") else x.astype(t)
        v = {k: w for k, w in e.j["bufferViews"][a["bufferView"]].items() if k in ("target",)}; pad = (-t.itemsize * c) % 4 if n != "idx" else 0
        b = np.zeros((len(x), t.itemsize * c + pad), "u1"); b[:, :t.itemsize * c] = x.reshape(len(x), c).copy().view("u1").reshape(len(x), -1)
        if pad: v["byteStride"] = t.itemsize * c + pad
        e.j["bufferViews"].append(v); e.v.append(bytearray(b.tobytes())); a["bufferView"] = len(e.v) - 1; a["count"] = len(x); a.pop("byteOffset", None)
        if "min" in a: a["min"], a["max"] = [float(q) for q in x.min(0)], [float(q) for q in x.max(0)]
def tex(m):
    p = e.mat(m)["pbrMetallicRoughness"]; t = np.array(p.get("baseColorFactor", [1, 1, 1, 1])[:3], float)
    return t * dec(np.asarray(e.tex(m).convert("RGB")).astype(float)).reshape(-1, 3).mean(0) if "baseColorTexture" in p else t
seen = np.array(D["roofs"]); G = geo("ground")[0]["POSITION"]; ground = LinearNDInterpolator(G[:, [0, 2]], G[:, 1]); gone = np.array(D["gone"]); new = D["new"]
def rect(x, z, L, W, a, y=0.): u = np.array([np.cos(np.radians(a)), np.sin(np.radians(a))]); v = np.array([-u[1], u[0]]); return np.array([np.array([x, z]) + i * u * L / 2 + j * v * W / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
def inside(q, P): d = np.roll(q, -1, 0) - q; return np.all([d[i, 0] * (P[:, 1] - q[i, 1]) - d[i, 1] * (P[:, 0] - q[i, 0]) >= 0 for i in range(4)], 0)
LIFT = {"roof_house_metal": 1.9, "roof_block_metal": 1.9}      # their one shared picture is mid grey, so no roof could film white: picture up, corner colours down by the same
from PIL import Image
assert e.img("roof_house_metal") is e.img("roof_block_metal"); t0 = np.asarray(e.tex("roof_house_metal").convert("RGBA")); t1 = t0.copy()
t1[..., :3] = np.clip(enc(np.clip(dec(t0[..., :3].astype(float)) * 1.9, 0, 1)), 0, 255).round()
e.settex("roof_house_metal", Image.fromarray(t1), 92)      # alpha stays 0: the backdrop shader shows the picture without the roof's colour where alpha is 1 (glass)
mix = [r[2:] for r in seen if not (r[3] > r[2] * 1.25 and r[3] > r[4] * 1.25)]; n_seen = n_draw = 0; cut = []; roofs = {}
for m in ("roof_house_metal", "roof_house_tile", "roof_block_flat", "roof_block_metal", "roof_block_far"):
    A, I = geo(m); P, C = A["POSITION"], A["COLOR_0"].copy(); C[:, :3] /= LIFT.get(m, 1.); l = bodies(P, I); o = np.argsort(l, kind="stable"); keep = np.ones(len(I), bool); T = tex(m)
    for t in np.split(o, np.flatnonzero(np.diff(l[o])) + 1):
        v = np.unique(I[t]); q = P[v][:, [0, 2]]; c = (q.min(0) + q.max(0)) / 2; h = np.unique(q, axis=0).mean(0); d = np.hypot(*(seen[:, :2] - c).T); d2 = np.hypot(*(seen[:, :2] - h).T); k = d.argmin() if d.min() < d2.min() else d2.argmin(); dm = min(d.min(), d2.min())
        inn = any(inside(rect(*n[:5]), h[None])[0] and np.ptp(q, 0).prod() < n[2] * n[3] * .8 for n in new)
        if m.startswith("roof_house") and (np.hypot(*(gone - h).T).min() < 3 or inn): keep[t] = False; cut.append((q.min(0), q.max(0))); continue
        if dm < 1.2: w = seen[k, 2:]; n_seen += 1
        elif m.startswith("roof_house"): w = np.array(mix[rng.integers(len(mix))]); n_draw += 1
        else: continue
        up = v[A["NORMAL"][v][:, 1] > .5]                                     # slopes; a gable keeps its wall colour
        if len(up): s = C[up, :3].sum(1); C[up, :3] = w / T * (s / s.max())[:, None]
    roofs[m] = [A, I[keep]]; A["COLOR_0"] = np.clip(C, 0, 1)
# the new houses
W = {m: list(geo(m)) for m in ("facade_house_v0", "facade_house_v1")}; add = {m: [[], []] for m in list(roofs) + list(W)}
tones = np.unique(np.concatenate([W[m][0]["COLOR_0"].round(4) for m in W]), axis=0); tones = tones[tones[:, :3].min(1) > .2]
for m in W:                                                                   # walls of the houses that went
    A, I = W[m]; c = A["POSITION"][I].mean(1)[:, [0, 2]]; W[m][1] = I[~np.any([(c > a - .3).all(1) & (c < b + .3).all(1) for a, b in cut], 0)] if cut else I
def quad(m, P, uv, n, col, tri=False):
    a, f = add[m]; b = sum(len(x[0]) for x in a); k = len(P); a.append((np.array(P, float), np.tile(n / np.linalg.norm(n), (k, 1)), np.array(uv, float), np.tile(np.r_[col, 1][:4], (k, 1)))); f += [(b, b + 1, b + 2)] + ([] if k == 3 else [(b, b + 2, b + 3)])
for x, z, L, Wd, a, kind, *t in new:
    if Wd > L: L, Wd, a = Wd, L, a + 90
    q = rect(x, z, L, Wd, a); y = float(np.nanmin(ground(q))); eave = y + (2.55 if kind == "h" else 2.3); top = eave + Wd / 2 * (.45 if kind == "h" else .22); t = np.array(t); red = t[0] > 1.5 * t[1]
    m = "roof_house_tile" if red and kind == "h" else "roof_house_metal"; w = f"facade_house_v{rng.integers(2)}"; col = tones[rng.integers(len(tones))][:3]; p = rect(x, z, L - .9, Wd - .9, a); s = rng.integers(9) * .5
    for i in range(4):
        b, c = p[i], p[(i + 1) % 4]; d = np.hypot(*(c - b)); n = np.array([c[1] - b[1], 0, b[0] - c[0]]); hh = eave - y + 1; quad(w, [(b[0], y - 1, b[1]), (b[0], eave, b[1]), (c[0], eave, c[1]), (c[0], y - 1, c[1])], [(s, 1.31), (s, 1.31 - hh / 3.2), (s + d / 3.6, 1.31 - hh / 3.2), (s + d / 3.6, 1.31)], n, col); s += d / 3.6
    u = (q[1] - q[0]) / L; r = max(L - Wd, L * .15) / 2; R0, R1 = np.r_[[x, z] - u * r, 0], np.r_[[x, z] + u * r, 0]; R0, R1 = (R0[0], top, R0[1]), (R1[0], top, R1[1]); E = [(c[0], eave, c[1]) for c in q]; sl = np.hypot(Wd / 2, top - eave) / 3.1; cl = np.clip(t / tex(m), 0, 1)
    for F, ln in (([E[0], R0, R1, E[1]], L), ([E[2], R1, R0, E[3]], L), ([E[1], R1, E[2]], Wd), ([E[3], R0, E[0]], Wd)):
        F = np.array(F); n = np.cross(F[1] - F[0], F[-1] - F[0]); n = n if n[1] > 0 else -n; k = ln / 3.04
        quad(m, F, [(0, 0), (Wd / 2 / 3.04, sl), (k - Wd / 2 / 3.04, sl), (k, 0)] if len(F) == 4 else [(0, 0), (k / 2, sl), (k, 0)], n, cl)
for m in add:
    A, I = roofs[m] if m in roofs else W[m]; a, f = add[m]
    if a:
        F = np.array(f); b = len(A["POSITION"]); V = {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2, "COLOR_0": 3}
        S = np.concatenate([x[0] for x in a]); N = np.concatenate([x[1] for x in a]); o = np.einsum("ij,ij->i", np.cross(S[F[:, 1]] - S[F[:, 0]], S[F[:, 2]] - S[F[:, 0]]), N[F[:, 0]]) < 0; F[o] = F[o][:, ::-1]      # faces out
        A = {n: np.concatenate([A[n], np.concatenate([x[V[n]] for x in a])[:, :A[n].shape[1]]]) for n in A}; I = np.r_[I, F + b]
    put(m, A, I)
# drop the old, now unused data
use = sorted({a["bufferView"] for a in e.j["accessors"]} | {i["bufferView"] for i in e.j.get("images", []) if "bufferView" in i}); mp = {o: i for i, o in enumerate(use)}
for a in e.j["accessors"] + e.j.get("images", []):
    if "bufferView" in a: a["bufferView"] = mp[a["bufferView"]]
e.j["bufferViews"] = [e.j["bufferViews"][i] for i in use]; e.v = [e.v[i] for i in use]; os.makedirs(OUT, exist_ok=True); e.save(OUT + "/moorabbin_backdrop_part1.glb")
B = np.fromfile(IN + "/backdrop_trees.bin", "<f4").reshape(-1, 6); C = np.fromfile(IN + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3); k = ~np.any([inside(rect(*n[:5]), B[:, [0, 2]]) for n in new], 0); kk = k.copy()
from scipy.spatial import cKDTree
off = np.flatnonzero(cKDTree(np.array(D["clear"])).query(B[:, [0, 2]])[0] < .05); off = np.r_[off, np.flatnonzero(~kk & ~np.isin(np.arange(len(B)), off))]; to = np.array(D["plant"]); n_mv = min(len(to), len(off)); mv = off[:n_mv]      # moved to where the aerial's trees stand
B[mv, 0], B[mv, 2], B[mv, 1] = to[:n_mv, 0], to[:n_mv, 1], ground(to[:n_mv]); B[mv, 3] = np.clip(B[mv, 3], 4, 8); B[mv, 4] = np.clip(B[mv, 4], 2.4, 3.8); k = np.ones(len(B), bool); k[off[n_mv:]] = False
B[k].tofile(OUT + "/backdrop_trees.bin"); C[k].tofile(OUT + "/backdrop_trees_col.bin")
print("roofs toned from the aerial", n_seen, "drawn", n_draw, "| new", len(new), "| taken out", len(cut), "| trees moved", n_mv, "taken out", int((~k).sum()), "| triangles", sum(e.j["accessors"][p["indices"]]["count"] // 3 for m in e.j["meshes"] for p in m["primitives"]))
