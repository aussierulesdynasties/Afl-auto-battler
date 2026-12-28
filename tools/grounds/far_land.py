"""far_land.py SLUG LAT LON OUTDIR [--trees 700,2100] [--space 18] [--tone .72] : the country behind a ground, brought to its real tones.

Three faults of the cut-down backdrops, seen from the air and over the stands:
 1. the far country (bg_far_terrain, painted by corner) was one sand colour: each corner takes the average tone of the real land round it (Google aerial,
    looked at and averaged over its own cell, water left out), times --tone, our land's darkness against the aerial's;
 2. the far trees (bg_trees_joined) were thinned until each crown was a loose shard: whole crowns of 20 triangles stand where the aerial shows tree cover;
 3. far towers whose lowest storeys were thinned away hung in the air: a plain base goes down to the land.
IN is assets/grounds/SLUG; the changed glbs go to OUTDIR. LAT LON is the model's own origin."""
import argparse, glob, json, os, struct, sys
import cv2, numpy as np
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.ndimage import distance_transform_edt
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import near_land as N
from glbkit import Kit


def aerial(a, half, px, z): N.SRC["g"] = (z, N.SRC["g"][1]); return N.aerial(a.lat, a.lon, half, px, a.cache)


def wet(im): l = cv2.cvtColor(im.astype("f4") / 255, cv2.COLOR_BGR2Lab); return cv2.morphologyEx(((l[..., 2] < 1.5) & (l[..., 1] < 1) & (l[..., 0] < 42) & (np.sqrt(np.maximum(cv2.blur(l[..., 0] ** 2, (9, 9)) - cv2.blur(l[..., 0], (9, 9)) ** 2, 0)) < 2.2)).astype("u1"), cv2.MORPH_OPEN, np.ones((7, 7), "u1")) > 0


def recolour(path, node, fn):
    """COLOR_0 of a node's mesh rewritten in place: fn(places in model metres) gives linear 0..1."""
    b = bytearray(open(path, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; k = Kit(path)
    for p in k.prims:
        if p.node != node or "COLOR_0" not in p.src["attributes"]: continue
        A = j["accessors"][p.src["attributes"]["COLOR_0"]]; v = j["bufferViews"][A["bufferView"]]; assert "extensions" not in v and v.get("buffer", 0) == 0, v
        P = np.zeros((A["count"], 3)); P[p.T.ravel()] = p.V.reshape(-1, 3); C = np.clip(fn(P), 0, 1); w = {"VEC3": 3, "VEC4": 4}[A["type"]]; t, m = {5121: ("u1", 255), 5123: ("<u2", 65535), 5126: ("<f4", 1)}[A["componentType"]]
        s = v.get("byteStride") or w * np.dtype(t).itemsize; at = o + v.get("byteOffset", 0) + A.get("byteOffset", 0); q = (C * m).astype(t)
        for i in range(A["count"]): b[at + i * s:at + i * s + 3 * np.dtype(t).itemsize] = q[i].tobytes()
        print(node, A["count"], "corners, mean", C.mean(0).round(3))
    open(path, "wb").write(b)


def main():
    q = argparse.ArgumentParser(); q.add_argument("slug"); q.add_argument("lat", type=float); q.add_argument("lon", type=float); q.add_argument("out"); q.add_argument("--trees", default="700,2100"); q.add_argument("--space", type=float, default=18); q.add_argument("--tone", type=float, default=.72); q.add_argument("--cache", default="D:/Temp/claude/gtiles20")
    a = q.parse_args(); d = os.path.join(N.ROOT, "assets", "grounds", a.slug); G = {os.path.basename(f): Kit(f) for f in sorted(glob.glob(os.path.join(d, a.slug + "_backdrop*.glb")))}; os.makedirs(a.out, exist_ok=True); rng = np.random.default_rng(3)
    # the land's height
    L = {}
    for k in G.values():
        for p in k.prims:
            if p.node.startswith("bg_near_ground") or p.node.startswith("bg_far_terrain"): L.setdefault(p.node[:8], []).append(p.V.reshape(-1, 3))
    H = {n: np.unique(np.concatenate(v).round(2), axis=0) for n, v in L.items()}; near = H["bg_near_"]; far = H["bg_far_t"]; E = np.abs(near[:, [0, 2]]).max(); I = [LinearNDInterpolator(x[:, [0, 2]], x[:, 1]) for x in (near, far[np.abs(far[:, [0, 2]]).max(1) < 9000])]
    def land(x, z): i = np.maximum(abs(x), abs(z)) < E - 5; return np.where(i, I[0](x, z), I[1](x, z))
    # 2 the trees
    r0, r1 = map(float, a.trees.split(",")); px = 3000; im = aerial(a, r1, px, 17); s = px / 2 / r1; l = cv2.cvtColor(im.astype("f4") / 255, cv2.COLOR_BGR2Lab); g = ((l[..., 1] < -1) & (l[..., 2] > .5) & (l[..., 0] < 47)) | ((l[..., 0] < 27) & (l[..., 1] < -2) & (l[..., 2] > -2)); g &= cv2.dilate((np.sqrt(np.maximum(cv2.blur(l[..., 0] ** 2, (7, 7)) - cv2.blur(l[..., 0], (7, 7)) ** 2, 0)) > 3).astype("u1"), np.ones((3, 3), "u1")) > 0
    w = int(a.space * s) | 1; cover = cv2.blur((g & ~wet(im)).astype("f4"), (w, w)); u = np.arange(-r1, r1, a.space); X, Z = np.meshgrid(u, u); X = X + rng.uniform(-.38, .38, X.shape) * a.space; Z = Z + rng.uniform(-.38, .38, X.shape) * a.space; X, Z = X.ravel(), Z.ravel(); r = np.hypot(X, Z); i = (r > r0) & (r < r1 - 5); X, Z, r = X[i], Z[i], r[i]
    c = cover[((Z + r1) * s).astype(int).clip(0, px - 1), ((X + r1) * s).astype(int).clip(0, px - 1)]; i = c > rng.uniform(.18, .5, len(c)); X, Z, c = X[i], Z[i], c[i]; tone = cv2.blur(cv2.GaussianBlur(im, (0, 0), 2).astype("f4"), (9, 9))[((Z + r1) * s).astype(int), ((X + r1) * s).astype(int)][:, ::-1] / 255
    R = a.space * (.36 + .24 * c) * rng.uniform(.85, 1.15, len(c)); h = np.clip(R * rng.uniform(1.0, 1.5, len(c)), 5, 16); y = land(X, Z); i = np.isfinite(y); X, Z, R, h, y, tone = X[i], Z[i], R[i], h[i], y[i], tone[i]
    f = (1 + 5 ** .5) / 2; ico = np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f), (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)]) / np.hypot(1, f); F = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    n = len(X); t = rng.uniform(0, 6.28, n); P = ico[None] * rng.uniform(.78, 1.12, (n, 12, 1)); P = np.stack([P[..., 0] * np.cos(t)[:, None] - P[..., 2] * np.sin(t)[:, None], P[..., 1], P[..., 0] * np.sin(t)[:, None] + P[..., 2] * np.cos(t)[:, None]], -1) * np.stack([R, h * .5, R], -1)[:, None] + np.stack([X, y + h * .5, Z], -1)[:, None]
    dark = N.lin(tone) * a.tone * .95; dark *= (.075 / np.maximum(dark @ [.2126, .7152, .0722], .02))[:, None].clip(.4, 1.0); C = np.repeat(np.repeat((N.enc(dark) * 255)[:, None], 20, 1)[:, :, None], 3, 2); C = C * (.82 + .36 * ((P[:, F][..., 1] - y[:, None, None]) / h[:, None, None]))[..., None]
    k = next(k for k in G.values() if any("trees_joined" in p.node for p in k.prims)); mat = next(p.mat for p in k.prims if "trees_joined" in p.node); old = 0
    for p in k.prims:
        if "trees_joined" in p.node: m = p.V.mean(1); i = np.hypot(m[:, 0], m[:, 2]) > r0 - 12; old += i.sum(); p.keep &= ~i
    sec = (np.degrees(np.arctan2(Z, X)) % 360 // 45).astype(int)
    for q_ in range(8):
        i = sec == q_; V = P[i][:, F].reshape(-1, 3, 3)
        if len(V): k.add(mat, V, uv=np.stack([V[..., 0] * .35 + V[..., 1] * .2, V[..., 2] * .35 + V[..., 1] * .2], -1), node="bg_trees_joined_s%02d" % (8 + q_), col=C[i].reshape(-1, 3, 3).clip(0, 255))
    print("far trees", n, "crowns,", 20 * n, "triangles for", old, "shards; heights", np.percentile(h, [5, 50, 95]).round(1))
    # 3 towers in the air
    for k in G.values():
        T = [p for p in k.prims if p.node.startswith("bg_bld_tower")]
        if not T: continue
        V = np.concatenate([p.V for p in T]); m = V.mean(1); cell = (m[:, [0, 2]] // 6).astype(int); uc, inv = np.unique(cell, axis=0, return_inverse=True); from scipy.spatial import cKDTree; pr = cKDTree(uc).query_pairs(2.3, output_type="ndarray"); lab = connected_components(coo_matrix((np.ones(len(pr)), pr.T), shape=(len(uc),) * 2), directed=False)[1][inv.ravel()]; new = []; gaps = []
        for q_ in range(lab.max() + 1):
            v = V[lab == q_].reshape(-1, 3); lo = v[:, 1].min(); (cx, cz), (bw, bd), an = cv2.minAreaRect(v[v[:, 1] < lo + 9][:, [0, 2]].astype("f4")); g0 = float(land(np.array([cx]), np.array([cz]))[0]); gaps.append(lo - g0)
            if np.isfinite(g0) and lo - g0 > 2.5 and min(bw, bd) > 5:
                q4 = cv2.boxPoints(((cx, cz), (bw * .96, bd * .96), an)); ar = sum(q4[i, 0] * q4[(i + 1) % 4, 1] - q4[(i + 1) % 4, 0] * q4[i, 1] for i in range(4)); q4 = q4 if ar < 0 else q4[::-1]
                for i in range(4): p0, p1 = q4[i], q4[(i + 1) % 4]; A, B = (p0[0], g0 - 1.5, p0[1]), (p1[0], g0 - 1.5, p1[1]); D, U = (p0[0], lo + .4, p0[1]), (p1[0], lo + .4, p1[1]); new += [[A, B, U], [A, U, D]]
        slab = next((p for p in T if "slab" in p.mat), T[0]); print("towers", lab.max() + 1, "gap to the land (m)", np.percentile(gaps, [0, 25, 50, 75, 100]).round(1), "bases", len(new) // 8)
        if new: k.add(slab.mat, np.array(new), node="bg_bld_tower_base", **({"col": (150, 148, 142)} if "COLOR_0" in slab.src["attributes"] else {}))
    for f, k in G.items():
        if k.new or any((~p.keep).any() for p in k.prims): k.save(os.path.join(a.out, f))
        else: open(os.path.join(a.out, f), "wb").write(open(os.path.join(d, f), "rb").read())
    # 1 the far country's tones
    half = 16000; px = 1600; im = aerial(a, half, px, 13); w = wet(im); idx = distance_transform_edt(w, return_distances=False, return_indices=True); c = N.lin(im[tuple(idx)][..., ::-1].astype("f4") / 255); S = [cv2.GaussianBlur(c, (0, 0), s) for s in (4, 12, 30)]; mean = c[~w].mean(0)
    def fn(P):
        r = np.hypot(P[:, 0], P[:, 2]); i = ((P[:, [2, 0]] + half) / 2 / half * px).clip(0, px - 1).astype(int); o = np.where((r < 3500)[:, None], S[0][i[:, 0], i[:, 1]], np.where((r < 8000)[:, None], S[1][i[:, 0], i[:, 1]], S[2][i[:, 0], i[:, 1]])); f = np.clip((r - 12000) / 4000, 0, 1)[:, None]; return (o * (1 - f) + mean * f) * a.tone
    for f, k in G.items():
        if any(p.node == "bg_far_terrain" for p in k.prims): recolour(os.path.join(a.out, f), "bg_far_terrain", fn)


if __name__ == "__main__": main()
