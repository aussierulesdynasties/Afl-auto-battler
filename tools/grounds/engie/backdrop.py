"""Sydney past Engie's own map: Accor Stadium's backdrop (its streets, suburbs, towers and far land), 594 m to the south-west, moved to Engie's middle and cut to
past 1024 m, where Engie's painted map stops.   python backdrop.py ACCOR_FOLDER OUT_FOLDER   -> engie_backdrop_part1.glb, backdrop_trees.bin, backdrop_trees_col.bin
Its heights meet the street round Engie (4.85 m over the grass) at the cut and are the real land's again 700 m further out."""
import io, os, sys
import numpy as np, trimesh
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit
A, OUT = sys.argv[1:3]; MOVE = np.array([-397.2, 0, 441.1])      # the stadium's roof middle in engie_part2.glb less its own model's
R0, R1, STREET, UP = 1024.0, 1750.0, 4.85, 17.5                  # UP: the land at Engie lies 12.6 m under Accor's street, its street 4.85 over the grass
K = Kit(os.path.join(A, "accor_backdrop_part1.glb"))
land = np.concatenate([p.V for p in K.prims if p.mat in ("ground", "far")]) + MOVE
T = trimesh.Trimesh(land.reshape(-1, 3), np.arange(len(land) * 3).reshape(-1, 3), process=False); RAY = T.ray


def height(q):
    """The land's height under each x, z."""
    o = np.c_[q[:, 0], np.full(len(q), 2000.0), q[:, 1]]; h = np.full(len(q), np.nan); loc, i, _ = RAY.intersects_location(o, np.tile([0, -1.0, 0], (len(q), 1)), multiple_hits=False); h[i] = loc[:, 1]; return h


def lay(V):
    """Corners from Accor's place and height to Engie's."""
    V = np.asarray(V, float) + MOVE; q, inv = np.unique(np.round(V[:, [0, 2]], 2), axis=0, return_inverse=True); h = height(q)[inv.ravel()]; h = np.where(np.isfinite(h), h, V[:, 1])
    r = np.hypot(V[:, 0], V[:, 2]); w = np.clip((r - R0) / (R1 - R0), 0, 1); w = w * w * (3 - 2 * w); V[:, 1] += UP * w + (STREET - .12 - h) * (1 - w); return V


KEEP = ("ground", "far", "road_asphalt", "facade_", "roof_", "tower_steel", "tower_base", "tower_cap", "bridge")
for p in K.prims:
    c = p.V.mean(1) + MOVE; r = np.hypot(c[:, 0], c[:, 2]); rr = np.hypot(p.V[..., 0] + MOVE[0], p.V[..., 2] + MOVE[2])
    p.keep = (rr.max(1) > R0) if p.mat in ("ground", "far") else (rr.min(1) > R0 + 4)
    if not p.mat.startswith(KEEP): p.keep[:] = False
    if p.mat == "road_asphalt": p.keep &= r < 2000
# a building goes or stays whole: every triangle of a piece that reaches inside the cut is dropped with it
for m in ("facade_", "roof_", "tower_", "bridge"):
    for p in K.find("", m):
        if not p.keep.any(): continue
        _, v = np.unique(p.V.reshape(-1, 3).round(2), axis=0, return_inverse=True); v = v.reshape(-1, 3); g = np.arange(v.max() + 1)
        while True:                                                     # corners shared by a triangle take its lowest number until nothing changes
            n = g.copy(); np.minimum.at(n, v, g[v].min(1)[:, None].repeat(3, 1))
            if (n == g).all(): break
            g = n
        g = g[v[:, 0]]; p.keep &= ~np.isin(g, np.unique(g[~p.keep]))
def rim(V):
    q = V + MOVE; r = np.hypot(q[:, 0], q[:, 2]); k = r < R0; q[k, 0] *= R0 / r[k]; q[k, 2] *= R0 / r[k]; return q - MOVE
for m in ("ground", "far"): K.bend("", m, rim)
for nd, m in sorted({(p.node, p.mat) for p in K.prims if p.keep.any()}): 
    for p in K.prims:
        if p.node == nd and p.mat == m and p.keep.any():
            P = K.acc(p.src["attributes"]["POSITION"]).astype(float) if p.at is None else p.at; W = P @ p.M[:3, :3].T + p.M[:3, 3]; u = np.unique(p.T[p.keep]); W[u] = lay(W[u]); i = np.linalg.inv(p.M); p.at = W @ i[:3, :3].T + i[:3, 3]; p.V = W[p.T.ravel()].reshape(-1, 3, 3)
# only the pictures still in use, 1024 a side
used = {p.src["material"] for p in K.prims if p.keep.any()}; tex = set()
for i in used:
    m = K.j["materials"][i]; q = m.get("pbrMetallicRoughness", {}); tex |= {t["index"] for t in (q.get("baseColorTexture"), q.get("metallicRoughnessTexture"), m.get("normalTexture"), m.get("emissiveTexture"), m.get("occlusionTexture")) if t}
img = {K.j["textures"][t].get("source", K.j["textures"][t].get("extensions", {}).get("EXT_texture_webp", {}).get("source")) for t in tex}
for i, im in enumerate(K.j["images"]):
    a = Image.open(io.BytesIO(K.raw(im["bufferView"]))); a = a if i in img else a.resize((4, 4)); s = 1024 / max(a.size)
    if s < 1: a = a.resize((max(1, round(a.size[0] * s)), max(1, round(a.size[1] * s))), 1)
    b = io.BytesIO(); a.save(b, "WEBP", quality=88); K.blobs["i%d" % i] = b.getvalue(); im["_blob"] = "i%d" % i
print({p.mat: int(p.keep.sum()) for p in K.prims if p.keep.any()}); K.save(os.path.join(OUT, "engie_backdrop_part1.glb"))
t = np.fromfile(os.path.join(A, "backdrop_trees.bin"), "<f4").reshape(-1, 6); c = np.fromfile(os.path.join(A, "backdrop_trees_col.bin"), "<f4").reshape(-1, 3); q = t[:, :3] + MOVE; k = np.hypot(q[:, 0], q[:, 2]) > R0 + 6
q = lay(t[k, :3].astype(float)); t = t[k].copy(); t[:, :3] = q; t.astype("<f4").tofile(os.path.join(OUT, "backdrop_trees.bin")); c[k].astype("<f4").tofile(os.path.join(OUT, "backdrop_trees_col.bin")); print("trees", len(t))
