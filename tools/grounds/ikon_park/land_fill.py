"""Closes the gaps in the land round a ground: land_fill.py SLUG OUT (np_venv python, trimesh with embree). OUT holds SLUG's glbs after polish.py; its
first backdrop file gets the missing land and is written back. Run it after polish.py and before face_right.py; a second run finds nothing to close.

The town's land was cut out along the old model's footprint, so where a new wall stands further in, the frame looked through to the far water 42 m
below (film of 26 Dec 2026). A gap is a 1 m cell with nothing at all under the sky but that water; the field, the largest one, is the game's own.
Each is closed with the land's own paint at the land's own height, falling from the stands' floor (0) to the land as it lies, 4 m under the stands."""
import sys, os, glob
import numpy as np, trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit
slug, OUT = sys.argv[1:3]; R = 300; N = 2 * R + 1; LAND = ("ground", "road_asphalt", "carparks_plain")
kits = {f: Kit(f) for f in sorted(glob.glob(OUT + "/*.glb"))}; back = next(f for f in kits if "backdrop" in f)
tri = lambda p: np.asarray(p.V, float).reshape(-1, 3, 3)
land = [tri(p) for f, k in kits.items() for p in k.prims if "backdrop" in f and p.mat in LAND]; rest = [tri(p) for f, k in kits.items() for p in k.prims if p.mat != "far_water" and not ("backdrop" in f and p.mat in LAND)]
X, Z = np.meshgrid(np.arange(-R, R + 1.), np.arange(-R, R + 1.)); o = np.stack([X.ravel(), np.full(X.size, 400.), Z.ravel()], 1); d = np.tile([0, -1., 0], (len(o), 1))


def top(L):
    V = np.concatenate(L); q, i, _ = RayMeshIntersector(trimesh.Trimesh(V.reshape(-1, 3), np.arange(len(V) * 3).reshape(-1, 3), process=False)).intersects_location(o, d, multiple_hits=False)
    h = np.full(len(o), np.nan); h[i] = q[:, 1]; return h.reshape(N, N)


def grow(m, n=1):
    for _ in range(n): e = m.copy(); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; m = e
    return m


def pieces(m):
    m = m.copy(); L = []
    while m.any():
        s = np.zeros_like(m); s[tuple(np.argwhere(m)[0])] = True; n = 0
        while s.sum() != n: n = s.sum(); s = grow(s, 1) & m
        L.append(s); m &= ~s
    return L


h, up = top(land), top(rest); gaps = sorted(pieces(np.isnan(h) & np.isnan(up)), key=lambda s: -s.sum())[1:]; gaps = [g for g in gaps if g.sum() > 2]
print(slug, "gaps", len(gaps), "square metres", int(sum(g.sum() for g in gaps)))
if not gaps: sys.exit()
hole = np.any(gaps, 0); bare = np.isnan(h); field = np.isnan(up) & bare & ~hole; under = bare & ~hole & ~field
low = ~bare & (h < -.1) & grow(under | hole, 3) & grow(hole, 6)                       # the cut's own edge, which dips
free = hole | low; inner = under & grow(free, 4); edge = grow(free, 2) & ~bare & ~low
H = np.where(edge, h, 0.0); H[free] = 0; fix = edge | inner; m = free | fix
for _ in range(4000):
    P = np.pad(H * m, 1); W = np.pad(m.astype(float), 1); s = P[2:, 1:-1] + P[:-2, 1:-1] + P[1:-1, 2:] + P[1:-1, :-2]; w = W[2:, 1:-1] + W[:-2, 1:-1] + W[1:-1, 2:] + W[1:-1, :-2]
    H = np.where(free, s / np.maximum(w, 1), H)
H = np.where(edge, H - .05, np.where(inner, H - .03, H)); X, Z, H, m = (a[::2, ::2] for a in (X, Z, H, m))      # pieces of 2 m
g = next(p for p in kits[back].prims if p.mat == "ground"); GV = tri(g).reshape(-1, 3); GU = kits[back].acc(g.src["attributes"]["TEXCOORD_0"])[g.T.ravel()].astype(float); V, U = [], []
for s in gaps:
    a = grow(s, 6)[::2, ::2] & m; z, x = np.nonzero(a[:-1, :-1] & a[1:, :-1] & a[:-1, 1:] & a[1:, 1:]); c = np.argwhere(s).mean(0)[::-1] - R; r = np.hypot(GV[:, 0] - c[0], GV[:, 2] - c[1]); q = r < max(80, np.sort(r)[40])
    M = np.linalg.lstsq(np.c_[GV[q][:, [0, 2]], np.ones(q.sum())], GU[q], rcond=None)[0]
    f = np.concatenate([np.stack([np.stack([X[z + b, x + e], H[z + b, x + e], Z[z + b, x + e]], 1) for b, e in t], 1) for t in (((0, 0), (1, 0), (0, 1)), ((0, 1), (1, 0), (1, 1)))])
    V.append(f); U.append(np.c_[f.reshape(-1, 3)[:, [0, 2]], np.ones(len(f) * 3)] @ M)
V = np.concatenate(V); U = np.concatenate(U).reshape(-1, 3, 2); _, i = np.unique(np.round(V.reshape(len(V), 9), 3), axis=0, return_index=True)
kits[back].add("ground", V[i], uv=U[i], node="bg_near_ground"); kits[back].save(back); print(os.path.basename(back), "land pieces added", len(i))
