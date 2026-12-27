"""Faces drawn from the wrong side: a triangle whose corners run against its own stored normal is lit as if seen from
behind, so a white roof comes out black from the air. This turns those corners round, in the file, and touches nothing else.

    python tools/grounds/face_right.py [--check] FILE.glb ...      # --check only lists them
"""
import json, struct, sys
import numpy as np

CT = {5121: "u1", 5123: "<u2", 5125: "<u4"}


def fix(path, check=False):
    b = bytearray(open(path, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n].decode()); o0 = 28 + n; tot = 0; seen = {}
    def acc(i, dt, c):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = o0 + v.get("byteOffset", 0) + a.get("byteOffset", 0); s = v.get("byteStride") or np.dtype(dt).itemsize * c; w = np.dtype(dt).itemsize * c
        if s == w: return np.frombuffer(b, dt, a["count"] * c, o).reshape(-1, c), o
        return np.lib.stride_tricks.as_strided(np.frombuffer(b, "u1", s * (a["count"] - 1) + w, o), (a["count"], w), (s, 1)).copy().view(dt).reshape(-1, c), o
    for m in j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            if "indices" not in p or "NORMAL" not in at or p.get("mode", 4) != 4 or j["accessors"][at["POSITION"]]["componentType"] != 5126 or j["accessors"][at["NORMAL"]]["componentType"] != 5126: continue
            mat = j["materials"][p["material"]] if "material" in p else {}; k = p["indices"]
            if k in seen: continue
            seen[k] = 1; V = acc(at["POSITION"], "<f4", 3)[0]; N = acc(at["NORMAL"], "<f4", 3)[0]; dt = CT[j["accessors"][k]["componentType"]]; T, o = acc(k, dt, 1); T = T.reshape(-1, 3).copy()
            w = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); a = np.linalg.norm(w, axis=1); s = (w * N[T].sum(1)).sum(1); bad = s < -.2 * a
            if not mat.get("doubleSided") or not bad.any(): continue      # one-sided paints (leaf cards) are cut by their corners: left alone
            print("%-34s %-26s %6d of %6d triangles, %7.0f m2" % (path.replace("\\", "/").split("/")[-1], mat.get("name", ""), bad.sum(), len(T), a[bad].sum() / 2)); tot += int(bad.sum())
            if check: continue
            T[bad] = T[bad][:, [0, 2, 1]]; r = T.astype(dt).tobytes(); b[o:o + len(r)] = r
    if tot and not check: open(path, "wb").write(b)
    return tot


if __name__ == "__main__":
    f = [x for x in sys.argv[1:] if x != "--check"]; print("turned" if "--check" not in sys.argv else "to turn", sum(fix(x, "--check" in sys.argv) for x in f), "in", len(f), "files")
