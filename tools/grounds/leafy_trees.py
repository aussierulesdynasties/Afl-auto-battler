"""Leafy trees for a ground whose trees are round balls (the MCG's crowns, GroundModels._crown_mesh, for every ground).

    python leafy_trees.py colours SLUG            trees_col.bin beside the ground's own trees.bin (or the lifted trees' own colours): each tree its own green
    python leafy_trees.py lift SLUG IN.glb OUT.glb [REACH]
        a ground whose trees are baked into its backdrop: every tree within REACH m (700) is taken out of the glb and
        written as places instead (backdrop_trees.bin: x, y, z, height, crown radius, shade; backdrop_trees_col.bin:
        linear RGB), which GroundModels.backdrop draws with the leafy crowns

Needs numpy and scipy. Looks only: nothing here reads back into play.
"""
import json, os, struct, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "assets", "grounds")
# crown colours as the eye reads them (sRGB) and how common each is: the kinds that stand round each ground
KINDS = {
    "engie": [((62, 66, 47), .45), ((50, 60, 38), .3), ((54, 65, 40), .25)],       # the Showground's gums, figs, planes
    "gmhba": [((66, 70, 50), .4), ((52, 62, 40), .35), ((58, 68, 42), .25)],       # Kardinia Park's gums, elms, planes
    "scg": [((44, 55, 34), .45), ((60, 62, 43), .3), ((53, 65, 38), .25)],         # Moore Park's figs, gums, planes
    "gabba": [((50, 62, 35), .4), ((60, 64, 41), .35), ((44, 55, 33), .25)],       # figs, gums, mango and jacaranda yards
    "adelaide": [((64, 65, 46), .5), ((56, 68, 40), .3), ((42, 50, 36), .2)],      # river red gums, planes, pines
    "marvel": [((56, 67, 39), .5), ((61, 63, 44), .4), ((44, 52, 36), .1)],        # Docklands' planes and gums
    "norwood": [((54, 65, 38), .45), ((60, 63, 44), .35), ((42, 50, 34), .2)],     # The Parade's planes, street gums, garden pines
    "mars": [((50, 60, 37), .4), ((61, 64, 46), .4), ((40, 48, 34), .2)],          # Ballarat's elms, gums, cypress rows
    "cazalys": [((45, 63, 32), .5), ((58, 68, 38), .3), ((40, 53, 31), .2)],       # Westcourt's mangoes, palms, figs
    "ikon_park": [((50, 61, 36), .5), ((60, 63, 43), .3), ((42, 51, 33), .2)],     # Princes Park's elms, gums, figs
    "whitten": [((58, 63, 43), .5), ((52, 62, 37), .3), ((43, 51, 35), .2)],       # Footscray's street gums, planes, pines
    "windy_hill": [((54, 64, 38), .45), ((60, 63, 44), .35), ((42, 50, 34), .2)],  # Essendon's planes, gums, garden pines
    "moorabbin": [((60, 64, 44), .5), ((52, 62, 38), .3), ((43, 50, 34), .2)],     # Bayside tea tree and gums, planes, pines
    "summit": [((61, 65, 45), .7), ((52, 59, 39), .3)],                            # Mount Barker's stringybarks and red gums
    "hands": [((59, 65, 43), .7), ((50, 60, 37), .3)],                             # Bunbury's peppermints and tuarts
    "blacktown": [((58, 64, 44), .7), ((50, 57, 39), .3)],                         # Doonside's grey box and ironbark
    "riverway": [((45, 63, 33), .55), ((59, 66, 42), .45)],                        # Townsville's mangoes, river gums
}


def lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def noise(x, z, m, seed):
    """0 to 1, changing over about m metres: trees of one planting go together."""
    g = np.random.default_rng(seed).random((96, 96)); a, b = x / m + 48, z / m + 48
    i, j = np.floor(a).astype(int), np.floor(b).astype(int); u, v = a - i, b - j
    at = lambda p, q: g[p % 96, q % 96]
    return (at(i, j) * (1 - u) + at(i + 1, j) * u) * (1 - v) + (at(i, j + 1) * (1 - u) + at(i + 1, j + 1) * u) * v


def colours(slug):
    d = os.path.join(ROOT, slug); own = os.path.exists(os.path.join(d, "trees.bin"))      # else the ones lifted out of its backdrop
    t = np.fromfile(os.path.join(d, "trees.bin" if own else "backdrop_trees.bin"), "<f4").reshape(-1, 5 if own else 6)[:, [0, 1] if own else [0, 2]]
    kinds = KINDS[slug]; rng = np.random.default_rng(5)
    f = noise(t[:, 0], t[:, 1], 45.0, 21) + rng.normal(0, .12, len(t)); rank = np.argsort(np.argsort(f)) / len(t)
    k = np.searchsorted(np.cumsum([w for _, w in kinds])[:-1], rank)
    c = np.array([lin(c) for c, _ in kinds])[k] * rng.uniform(.84, 1.18, (len(t), 1)) * (1 + rng.normal(0, .03, (len(t), 3)))
    c.astype("<f4").tofile(os.path.join(d, "trees_col.bin" if own else "backdrop_trees_col.bin")); print(slug, len(t), "trees", np.bincount(k))


def lift(slug, src, out, reach=700.0):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    from scipy.spatial import cKDTree
    b = open(src, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + n]); B = b[28 + n:]
    CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def read(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; c = NC[a["type"]]
        assert "byteStride" not in v or v["byteStride"] == np.dtype(CT[a["componentType"]]).itemsize * c
        return np.frombuffer(B, CT[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    parts = []      # every tree mesh's own pieces: leaf clumps and trunks
    for mi, m in enumerate(J["meshes"]):
        nd = next(x for x in J["nodes"] if x.get("mesh") == mi)
        off = np.array(nd.get("translation", [0, 0, 0]), float); assert not {"rotation", "scale", "matrix"} & set(nd)
        for p in m["primitives"]:
            mat = J["materials"][p["material"]]["name"]
            if not mat.startswith(("tree_", "town_leaf", "town_bark")):
                continue
            P = read(p["attributes"]["POSITION"]).astype(float) + off; T = read(p["indices"]).reshape(-1, 3).astype(int)
            C = read(p["attributes"]["COLOR_0"]).astype(float); C = C / (np.iinfo(CT[J["accessors"][p["attributes"]["COLOR_0"]]["componentType"]]).max if C.max() > 1.001 or J["accessors"][p["attributes"]["COLOR_0"]].get("normalized") else 1)
            _, inv = np.unique(np.round(P, 3), axis=0, return_inverse=True); inv = inv.ravel(); Q = inv[T]
            g = coo_matrix((np.ones(2 * len(Q)), (np.r_[Q[:, 0], Q[:, 1]], np.r_[Q[:, 1], Q[:, 2]])), shape=(inv.max() + 1,) * 2)
            lab = connected_components(g, directed=False)[1][Q[:, 0]]; order = np.argsort(lab, kind="stable")
            for z in np.split(order, np.flatnonzero(np.diff(lab[order])) + 1):
                pts = P[T[z].ravel()]; parts.append((mi, id(p), z, len(z), pts.min(0), pts.max(0), C[T[z].ravel(), :3].mean(0), mat))
    print(slug, len(parts), "pieces")
    lo = np.array([p[4] for p in parts]); hi = np.array([p[5] for p in parts]); mid = (lo + hi) / 2; size = hi - lo
    col = np.array([p[6] for p in parts]); tri = np.array([p[3] for p in parts]); bark = np.array([p[7] == "town_bark" for p in parts])
    wide = np.maximum(size[:, 0], size[:, 2])
    stem = bark | ((tri <= 13) & (tri > 8)) if not bark.any() else bark
    crown = ~stem & (wide > 1.2) & (tri > 8); near = np.hypot(mid[:, 0], mid[:, 2]) < reach
    base = stem & near & (size[:, 1] > 2.0)
    # a trunk that starts on another's (a limb) is not a tree of its own
    foot = np.flatnonzero(base); kd = cKDTree(mid[foot][:, [0, 2]]) if len(foot) else None; keep = []
    for k, i in enumerate(foot):
        by = [foot[q] for q in kd.query_ball_point(mid[i][[0, 2]], 2.2) if foot[q] != i]
        if not any(lo[j, 1] < lo[i, 1] - .3 or (abs(lo[j, 1] - lo[i, 1]) <= .3 and j < i and np.hypot(*(mid[i] - mid[j])[[0, 2]]) < .5) for j in by):
            keep.append(i)
    keep = np.array(keep, int); cr = np.flatnonzero(crown & near); trees = {}
    if len(keep):
        d, w = cKDTree(mid[keep][:, [0, 2]]).query(mid[cr][:, [0, 2]])
    else:
        d, w = np.full(len(cr), 1e9), np.zeros(len(cr), int)
    alone = []
    for c, dd, ww in zip(cr, d, w):
        if dd < 6.5: trees.setdefault(int(ww), []).append(c)
        else: alone.append(c)
    foot_y = cKDTree(mid[keep][:, [0, 2]]) if len(keep) else None
    rows, cols = [], []
    def put(ids, x, z, y0):
        a, h = lo[ids].min(0), hi[ids].max(0); top = h[1]; r = max(.25 * ((h - a)[0] + (h - a)[2]), 1.0)
        rows.append((x, y0, z, max(top - y0, 2.2), r)); cols.append(np.average(col[ids], axis=0, weights=np.maximum(wide[ids], .1)))
    for w_, ids in trees.items():
        i = keep[w_]; ids = np.array(ids); m = mid[ids][:, [0, 2]].mean(0); put(ids, m[0], m[1], lo[i, 1] + .2)
    for c in alone:     # simplified far trees: one clump a tree, no trunk; its foot stands level with the nearest trunk's
        depth = size[c, 1]; y0 = lo[c, 1] - .45 * depth
        if foot_y is not None:
            dd, q = foot_y.query(mid[c][[0, 2]])
            if dd < 45: y0 = min(lo[c, 1] - .3, lo[keep[q], 1] + .2)
        put(np.array([c]), mid[c, 0], mid[c, 2], y0)
    R = np.array(rows); C = np.array(cols); rng = np.random.default_rng(5)
    lum = C @ [.2126, .7152, .0722]; C = C * (.046 / np.median(lum)); lum = C @ [.2126, .7152, .0722]
    C *= (np.clip(lum, .026, .075) / np.maximum(lum, 1e-6))[:, None]
    g = C @ [.2126, .7152, .0722]; C = g[:, None] + (C - g[:, None]) * .85
    C *= rng.uniform(.88, 1.12, (len(C), 1))
    pine = R[:, 3] > 2.9 * R[:, 4]; shade = rng.random(len(R)) * .98 + 2.0 * pine
    d = os.path.join(ROOT, slug); np.c_[R, shade].astype("<f4").tofile(os.path.join(d, "backdrop_trees.bin")); C.astype("<f4").tofile(os.path.join(d, "backdrop_trees_col.bin"))
    print(len(R), "trees out:", len(trees), "with trunks,", len(alone), "single clumps; height", np.percentile(R[:, 3], [5, 50, 95]).round(1), "radius", np.percentile(R[:, 4], [5, 50, 95]).round(1),
          "colour", np.round(255 * np.median(C, 0) ** (1 / 2.2)))
    # out of the glb: every piece within reach, stems and scraps too
    gone = {}
    for p, nr in zip(parts, near):
        if nr: gone.setdefault(p[1], []).append(p[2])
    data = bytearray(); views = []; accs = []
    def view(x, tgt=None):
        while len(data) % 4: data.append(0)
        views.append(dict(buffer=0, byteOffset=len(data), byteLength=len(x), **({"target": tgt} if tgt else {}))); data.extend(x); return len(views) - 1
    dead = set(); before = after = 0
    for mi, m in enumerate(J["meshes"]):
        pr = []
        for p in m["primitives"]:
            T = read(p["indices"]).reshape(-1, 3).astype(int); k = np.ones(len(T), bool); before += len(T)
            for z in gone.get(id(p), []): k[z] = False
            T = T[k]; after += len(T)
            if not len(T): continue
            used, I = np.unique(T.ravel(), return_inverse=True); q = dict(p, attributes={})
            for name, ai in p["attributes"].items():
                a = {x: v for x, v in J["accessors"][ai].items() if x != "byteOffset"}; A = read(ai)[used]
                if name == "POSITION": a["min"], a["max"] = A.min(0).astype(float).tolist(), A.max(0).astype(float).tolist()
                a.update(count=len(A), bufferView=view(A.tobytes(), 34962)); accs.append(a); q["attributes"][name] = len(accs) - 1
            t = np.uint16 if len(used) < 65535 else np.uint32
            accs.append(dict(componentType=5123 if t is np.uint16 else 5125, count=len(I), type="SCALAR", bufferView=view(I.astype(t).tobytes(), 34963))); q["indices"] = len(accs) - 1; pr.append(q)
        m["primitives"] = pr
        if not pr: dead.add(mi)
    for im in J.get("images", []):
        v = J["bufferViews"][im["bufferView"]]; o = v.get("byteOffset", 0); im["bufferView"] = view(B[o:o + v["byteLength"]])
    live = [i for i in range(len(J["meshes"])) if i not in dead]; mp = {o: i for i, o in enumerate(live)}
    J["meshes"] = [J["meshes"][i] for i in live]
    for x in J["nodes"]:
        if "mesh" in x:
            if x["mesh"] in mp: x["mesh"] = mp[x["mesh"]]
            else: del x["mesh"]
    while len(data) % 4: data.append(0)
    J.update(accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(data))]); s = json.dumps(J, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
    with open(out, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(data)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(data), 0x004E4942) + data)
    print("triangles", before, "->", after)


if __name__ == "__main__":
    if sys.argv[1] == "colours":
        for g in sys.argv[2:]: colours(g)
    else:
        lift(sys.argv[2], sys.argv[3], sys.argv[4], *(float(x) for x in sys.argv[5:6]))
