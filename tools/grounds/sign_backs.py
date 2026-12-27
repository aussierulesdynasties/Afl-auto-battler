"""Signs that are one sheet of picture read backwards from behind (a cloth on a fence, a name along a stand's front, seen by
the match camera over the stand). This gives them a plain back: the picture shows from its own side only, and one merged
plain sheet, "sign_back", faces the other way. Run again it does nothing.

    python tools/grounds/sign_backs.py FILE.glb PREFIX[,PREFIX...]      # materials whose names start with a PREFIX
"""
import json, os, struct, sys
import numpy as np

CT = {5121: "u1", 5123: "<u2", 5125: "<u4"}


def run(path, pre):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = bytearray(b[28 + n:28 + n + struct.unpack("<I", b[20 + n:24 + n])[0]]); B += b"\0" * (-len(B) % 4); X = bytearray(); done = 0
    def acc(i, dt, c):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; assert not v.get("byteStride") or v["byteStride"] == np.dtype(dt).itemsize * c
        return np.frombuffer(B, dt, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)      # writes go to the file
    def put(A, typ, tgt, mm=False):
        X.extend(b"\0" * (-len(X) % 4)); j["bufferViews"].append(dict(buffer=0, byteOffset=len(B) + len(X), byteLength=A.nbytes, target=tgt)); X.extend(A.tobytes())
        a = dict(bufferView=len(j["bufferViews"]) - 1, componentType=5126 if A.dtype.kind == "f" else 5125, count=len(A), type=typ)
        if mm: a.update(min=A.min(0).tolist(), max=A.max(0).tolist())
        j["accessors"].append(a); return len(j["accessors"]) - 1
    M = j["materials"]; want = {i for i, m in enumerate(M) if m["name"].startswith(tuple(pre)) and m.get("doubleSided")}; out = []
    for m in j["meshes"]:
        P, N, I, at = [], [], [], 0
        for p in m["primitives"]:
            if p.get("material") not in want: continue
            A = p["attributes"]; V = acc(A["POSITION"], "<f4", 3); NN = acc(A["NORMAL"], "<f4", 3); U = acc(A["TEXCOORD_0"], "<f4", 2); K = acc(p["indices"], CT[j["accessors"][p["indices"]]["componentType"]], 1).reshape(-1, 3)
            e1, e2 = V[K[:, 1]] - V[K[:, 0]], V[K[:, 2]] - V[K[:, 0]]; d1, d2 = U[K[:, 1]] - U[K[:, 0]], U[K[:, 2]] - U[K[:, 0]]; s = np.sign(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0])[:, None]
            read = np.cross((e1 * d2[:, 1:] - e2 * d1[:, 1:]) * s, -(e2 * d1[:, :1] - e1 * d2[:, :1]) * s)      # the way the letters face
            bad = (np.cross(e1, e2) * read).sum(1) < 0; K[bad] = K[bad][:, [0, 2, 1]]
            f = np.zeros_like(NN); np.add.at(f, K.reshape(-1), np.repeat(read, 3, 0)); w = (NN * f).sum(1) < 0; NN[w] *= -1
            P.append(V.copy()); N.append(-NN); I.append(K[:, [0, 2, 1]].astype("<u4") + at); at += len(V); done += len(K); out.append(M[p["material"]]["name"])
        if P:
            q = [i for i, x in enumerate(M) if x["name"] == "sign_back"]
            if not q: M.append(dict(name="sign_back", pbrMetallicRoughness=dict(baseColorFactor=[.42, .42, .41, 1.0], roughnessFactor=.9, metallicFactor=0.0))); q = [len(M) - 1]
            m["primitives"].append(dict(attributes=dict(POSITION=put(np.concatenate(P), "VEC3", 34962, True), NORMAL=put(np.concatenate(N), "VEC3", 34962)), indices=put(np.concatenate(I).reshape(-1), "SCALAR", 34963), material=q[0]))
    for i in want: M[i]["doubleSided"] = False
    if done:
        B = bytes(B) + bytes(X) + b"\0" * (-len(X) % 4); j["buffers"][0]["byteLength"] = len(B); J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
        open(path + ".tmp", "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(J) + len(B)) + struct.pack("<II", len(J), 0x4E4F534A) + J + struct.pack("<II", len(B), 0x4E4942) + B); os.replace(path + ".tmp", path)
    print(path.replace("\\", "/").split("/")[-1], done, "triangles given a plain back:", sorted(set(out)))


if __name__ == "__main__": run(sys.argv[1], sys.argv[2].split(","))
