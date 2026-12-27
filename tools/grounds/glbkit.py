"""Edit a finished ground glb without Blender: everything not touched is written back as it was.

    from glbkit import Kit, quad, box, beam, tube
    k = Kit("in.glb"); print(k.table())                       # node, material, triangles, box
    k.drop("stand", "wall", lambda c: c[:, 1] > 12)           # triangles whose middle (x, y, z: model metres, y up) passes
    k.paint("new_steel", (150, 152, 150), rough=.7)           # a new flat paint (sRGB), or tex=png bytes
    k.add("new_steel", beam(a, b, .2, .3))                    # triangles (n, 3, 3); normals from the winding, both sides drawn
    k.add("wall", tris, uv=uvs)                               # more of a paint the model has
    k.move("optus", "glass", lambda c: c[:, 1] > 20, "glass_top")   # the same triangles in another paint, or in a copy of their own (k.clone)
    k.bend("roof", "fabric", lambda V: V + [0, .5, 0])       # corners (n, 3) moved, in model metres
    k.save("out.glb")
"""
import json, struct
import numpy as np

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def _lin(c):
    c = np.asarray(c, float) / 255
    return [round(float(v), 5) for v in np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)]


class Prim:
    at = None      # corners moved by bend(), in the node's own space


class Kit:
    def __init__(self, path):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n]); self.b = b[28 + n:]; self.prims = []; self.new = {}; self.blobs = {}
        W = {}
        def walk(i, M):
            x = self.j["nodes"][i]; m = np.eye(4)
            if "matrix" in x: m = np.array(x["matrix"], float).reshape(4, 4).T
            else:
                if "scale" in x: m = np.diag(list(x["scale"]) + [1]) @ m
                if "rotation" in x:
                    a, c, d, w = x["rotation"]; r = np.eye(4)
                    r[:3, :3] = [[1 - 2 * (c * c + d * d), 2 * (a * c - d * w), 2 * (a * d + c * w)], [2 * (a * c + d * w), 1 - 2 * (a * a + d * d), 2 * (c * d - a * w)],
                                 [2 * (a * d - c * w), 2 * (c * d + a * w), 1 - 2 * (a * a + c * c)]]; m = r @ m
                if "translation" in x: t = np.eye(4); t[:3, 3] = x["translation"]; m = t @ m
            W[i] = M @ m
            for c in x.get("children", []): walk(c, W[i])
        for i in self.j["scenes"][self.j.get("scene", 0)]["nodes"]: walk(i, np.eye(4))
        for i, M in W.items():
            if "mesh" not in self.j["nodes"][i]: continue
            for q, p in enumerate(self.j["meshes"][self.j["nodes"][i]["mesh"]]["primitives"]):
                r = Prim(); r.key = (self.j["nodes"][i]["mesh"], q); r.node = self.j["nodes"][i].get("name", ""); r.mat = self.j["materials"][p["material"]]["name"] if "material" in p else ""
                P = self.acc(p["attributes"]["POSITION"]); r.T = (self.acc(p["indices"]).ravel() if "indices" in p else np.arange(len(P))).reshape(-1, 3).astype(int); r.M = M
                r.V = (P[r.T.ravel()].astype(float) @ M[:3, :3].T + M[:3, 3]).reshape(-1, 3, 3); r.keep = np.ones(len(r.T), bool); r.src = p; self.prims.append(r)

    def raw(self, i):
        v = self.j["bufferViews"][i]; o = v.get("byteOffset", 0); return self.b[o:o + v["byteLength"]]

    def acc(self, i):
        a = self.j["accessors"][i]; c = NC[a["type"]]; t = np.dtype(CT[a["componentType"]]); v = self.j["bufferViews"][a["bufferView"]]; o = a.get("byteOffset", 0); st = v.get("byteStride") or t.itemsize * c
        B = self.raw(a["bufferView"])
        if st == t.itemsize * c: return np.frombuffer(B, t, a["count"] * c, o).reshape(-1, c)
        return np.lib.stride_tricks.as_strided(np.frombuffer(B, "u1")[o:], (a["count"], t.itemsize * c), (st, 1)).copy().view(t).reshape(-1, c)

    def table(self):
        return "\n".join("%-28s %-24s %7d  x %7.1f %7.1f  y %6.1f %6.1f  z %7.1f %7.1f" % ((p.node[:28], p.mat[:24], int(p.keep.sum())) + tuple(np.c_[p.V[p.keep].min((0, 1)), p.V[p.keep].max((0, 1))].ravel()))
                         for p in self.prims if p.keep.any())

    def find(self, node="", mat=""):
        """Every primitive whose node and material names start with these."""
        return [p for p in self.prims if p.node.startswith(node) and p.mat.startswith(mat)]

    def drop(self, node, mat, fn=None):
        """Take out the triangles whose middle (n, 3) passes fn; all of them without fn. Returns how many went."""
        n = 0
        for p in self.find(node, mat):
            go = p.keep & (np.ones(len(p.T), bool) if fn is None else np.asarray(fn(p.V.mean(1)), bool)); p.keep &= ~go; n += int(go.sum())
        return n

    def clone(self, mat, new, **change):
        """A copy of a paint under a new name; change: baseColorFactor, roughnessFactor and the like, alphaMode, doubleSided."""
        m = json.loads(json.dumps(next(m for m in self.j["materials"] if m["name"] == mat))); m["name"] = new
        for a, v in change.items(): (m.setdefault("pbrMetallicRoughness", {}) if a in ("baseColorFactor", "roughnessFactor", "metallicFactor") else m)[a] = v
        self.j["materials"].append(m)

    def move(self, node, mat, fn, to):
        """The triangles passing fn go into the paint `to`, corners, normals and texture places as they were. Returns how many."""
        t = next(i for i, m in enumerate(self.j["materials"]) if m["name"] == to); n = 0
        for p in self.find(node, mat):
            if p.mat == to: continue
            go = p.keep & (np.ones(len(p.T), bool) if fn is None else np.asarray(fn(p.V.mean(1)), bool))
            if not go.any(): continue
            r = Prim(); r.key = (p.key[0], "to%d" % len(self.prims)); r.node, r.mat, r.T, r.V, r.M, r.keep, r.src = p.node, to, p.T, p.V, p.M, go, dict(p.src, material=t)
            p.keep = p.keep & ~go; self.prims.append(r); n += int(go.sum())
        return n

    def bend(self, node, mat, fn):
        """Corners moved: fn takes them (n, 3) and gives them back; normals stay as they were."""
        for p in self.find(node, mat):
            P = self.acc(p.src["attributes"]["POSITION"]).astype(float) if p.at is None else p.at; W = P @ p.M[:3, :3].T + p.M[:3, 3]; W = np.asarray(fn(W.copy()), float); i = np.linalg.inv(p.M)
            p.at = W @ i[:3, :3].T + i[:3, 3]; p.V = W[p.T.ravel()].reshape(-1, 3, 3)

    def paint(self, name, col=(255, 255, 255), rough=.85, metal=0.0, tex=None, em=None, alpha=None, cut=False):
        """A new paint: col sRGB 0-255; tex png or jpg bytes; em how strongly it glows; alpha 0-1 for glass."""
        m = dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=_lin(col) + [1.0 if alpha is None else alpha], roughnessFactor=rough, metallicFactor=metal))
        if alpha is not None: m["alphaMode"] = "BLEND"
        if cut: m["alphaMode"] = "MASK"; m["alphaCutoff"] = .5
        if tex is not None:
            self.blobs[name] = tex; self.j.setdefault("images", []).append(dict(name=name, mimeType="image/png" if tex[:4] == b"\x89PNG" else "image/jpeg", _blob=name))
            s = self.j.setdefault("samplers", []); s.append(dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497))
            self.j.setdefault("textures", []).append(dict(sampler=len(s) - 1, source=len(self.j["images"]) - 1)); m["pbrMetallicRoughness"]["baseColorTexture"] = dict(index=len(self.j["textures"]) - 1)
        if em:
            m["emissiveFactor"] = [round(min(1.0, v * em), 5) for v in (_lin(col) if tex is None else [1, 1, 1])]
            if tex is not None: m["emissiveTexture"] = dict(m["pbrMetallicRoughness"]["baseColorTexture"])
        self.j["materials"].append(m)

    def add(self, mat, V, uv=None, node="polish", col=None):
        """Triangles (n, 3, 3) in model metres; uv (n, 3, 2); col sRGB 0-255 one or per corner, for models painted by vertex colour."""
        V = np.asarray(V, float).reshape(-1, 3, 3); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1); k = L > 1e-9
        UV = np.zeros((len(V), 3, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 3, 2)
        C = None if col is None else np.broadcast_to(np.array(_lin(np.asarray(col, float).ravel())).reshape(np.asarray(col).shape), (len(V), 3, 3))
        self.new.setdefault((node, mat, C is not None), []).append((V[k], np.repeat((n[k] / L[k][:, None])[:, None], 3, 1), UV[k], None if C is None else C[k]))

    def save(self, path):
        j = self.j; out = bytearray(); views = []; accs = []
        def view(x, tgt=None):
            while len(out) % 4: out.append(0)
            views.append(dict(buffer=0, byteOffset=len(out), byteLength=len(x), **({"target": tgt} if tgt else {}))); out.extend(x); return len(views) - 1
        def put(A, typ, tgt, like=None, mm=False):
            a = dict(like or dict(componentType=5126, type=typ)); a.pop("byteOffset", None); a.pop("min", None); a.pop("max", None)
            if mm: a["min"], a["max"] = A.min(0).astype(float).tolist(), A.max(0).astype(float).tolist()
            a.update(count=len(A), bufferView=view(np.ascontiguousarray(A).tobytes(), tgt)); accs.append(a); return len(accs) - 1
        done = {}; meshes = {}
        for p in self.prims:
            if p.key in done: continue
            done[p.key] = 1; T = p.T[p.keep]
            if not len(T): continue
            used, I = np.unique(T.ravel(), return_inverse=True)
            q = {k: v for k, v in p.src.items() if k not in ("attributes", "indices")}
            q["attributes"] = {k: put((self.acc(i) if k != "POSITION" or p.at is None else p.at.astype(self.acc(i).dtype))[used], None, 34962, j["accessors"][i], k == "POSITION") for k, i in p.src["attributes"].items()}
            t = np.uint16 if len(used) < 65535 else np.uint32
            q["indices"] = put(I.ravel().astype(t), "SCALAR", 34963, dict(componentType=5123 if t is np.uint16 else 5125, type="SCALAR")); meshes.setdefault(p.key[0], []).append(q)
        insts = {}      # accessors a node owns itself (EXT_mesh_gpu_instancing)
        for x in j["nodes"]:
            e = x.get("extensions", {}).get("EXT_mesh_gpu_instancing")
            if e: e["attributes"] = {k: insts.setdefault(i, None) or insts.__setitem__(i, put(self.acc(i), None, None, j["accessors"][i])) or insts[i] for k, i in e["attributes"].items()}
        ids = {}; ms = []
        for i, m in enumerate(j["meshes"]):
            if i in meshes: ids[i] = len(ms); ms.append(dict(m, primitives=meshes[i]))
        for x in j["nodes"]:
            if "mesh" in x:
                if x["mesh"] in ids: x["mesh"] = ids[x["mesh"]]
                else: x.pop("mesh"); x.pop("extensions", None)
        name = {m["name"]: i for i, m in enumerate(j["materials"])}; group = {}
        for (nd, mat, _), parts in self.new.items():
            V, N, U = (np.concatenate([q[c] for q in parts]).reshape(-1, d) for c, d in ((0, 3), (1, 3), (2, 2))); A = [V, N, U]
            if parts[0][3] is not None: A.append(np.concatenate([q[3] for q in parts]).reshape(-1, 3))
            _, a, inv = np.unique(np.round(np.concatenate(A, 1), 4), axis=0, return_index=True, return_inverse=True); A = [x[a].astype("<f4") for x in A]
            at = dict(POSITION=put(A[0], "VEC3", 34962, mm=True), NORMAL=put(A[1], "VEC3", 34962), TEXCOORD_0=put(A[2], "VEC2", 34962))
            if len(A) > 3: at["COLOR_0"] = put(A[3], "VEC3", 34962)
            t = np.uint16 if len(a) < 65535 else np.uint32
            group.setdefault(nd, []).append(dict(attributes=at, indices=put(inv.ravel().astype(t), "SCALAR", 34963, dict(componentType=5123 if t is np.uint16 else 5125, type="SCALAR")), material=name[mat], mode=4))
        for nd, pr in group.items():
            ms.append(dict(name=nd, primitives=pr)); j["nodes"].append(dict(name=nd, mesh=len(ms) - 1)); j["scenes"][j.get("scene", 0)]["nodes"].append(len(j["nodes"]) - 1)
        for im in j.get("images", []):
            im["bufferView"] = view(self.blobs[im.pop("_blob")] if "_blob" in im else self.raw(im["bufferView"]))
        while len(out) % 4: out.append(0)
        j.update(meshes=ms, accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(out))]); s = json.dumps(j, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(out)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(out), 0x004E4942) + out)
        n = sum(int(p.keep.sum()) for p in self.prims); print(path, n, "triangles kept,", sum(len(q[0]) for v in self.new.values() for q in v), "new,", (len(out) + len(s)) >> 20, "MB")


# ------------------------------------------------------------------------------------------------ shapes (n, 3, 3)
def quad(a, b, c, d): return np.array([[a, b, c], [a, c, d]], float)


def box(c, ax, ay, az):
    """A box round c with half sides ax, ay, az (vectors)."""
    c, ax, ay, az = (np.asarray(v, float) for v in (c, ax, ay, az)); P = {(i, j, k): c + i * ax + j * ay + k * az for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)}; s = np.sign(np.dot(np.cross(ax, ay), az)) or 1
    F = [((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)), ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)),
         ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)), ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))]
    return np.concatenate([quad(*[P[q] for q in (f if s > 0 else f[::-1])]) for f in F])


def beam(a, b, w, h=None, up=(0, 1, 0)):
    """A bar from a to b, w across and h deep."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); d /= L; up = np.asarray(up, float)
    s = np.cross(d, up if abs(d @ up) < .98 else (1.0, 0, 0)); s /= np.linalg.norm(s); u = np.cross(s, d)
    return box((a + b) / 2, s * w / 2, u * (h or w) / 2, d * L / 2)


def tube(a, b, r, r2=None, n=10):
    """A round bar or cone from a to b (no ends)."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, (0, 1, 0) if abs(d[1]) < .95 else (1, 0, 0)); s /= np.linalg.norm(s); u = np.cross(d, s)
    t = np.linspace(0, 2 * np.pi, n + 1)[:, None]; R = np.cos(t) * s + np.sin(t) * u; A, B = a + R * r, b + R * (r if r2 is None else r2)
    return np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(n)])


def pipe(P, r, n=8, closed=False):
    """A round bar through the points P (m, 3), its rings shared at the bends; r one radius or one a point."""
    P = np.asarray(P, float); m = len(P); r = np.broadcast_to(np.asarray(r, float), (m,)); d = (np.roll(P, -1, 0) - np.roll(P, 1, 0)) if closed else np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True)
    up = np.where(np.abs(d[:, 1:2]) < .95, [[0., 1, 0]], [[1., 0, 0]]); s = np.cross(d, up); s /= np.linalg.norm(s, axis=1, keepdims=True); u = np.cross(d, s); t = np.linspace(0, 2 * np.pi, n + 1)
    R = P[:, None] + r[:, None, None] * (np.cos(t)[None, :, None] * s[:, None] + np.sin(t)[None, :, None] * u[:, None]); A, B = (R, np.roll(R, -1, 0)) if closed else (R[:-1], R[1:])
    a, b, c, e = A[:, :-1], A[:, 1:], B[:, 1:], B[:, :-1]; return np.concatenate([np.stack([a, b, c], 2), np.stack([a, c, e], 2)]).reshape(-1, 3, 3)
