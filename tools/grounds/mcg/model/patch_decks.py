"""The shipped MCG model's block-roof decks east to south (bearings 60-300): pale concrete, not the red-brown paving.

Google Earth (2026-11-30, obliques over Gates 4 to 6 and the Great Southern Stand) shows those deck strips pale grey
concrete; the red-brown paving is real only on the north gate terrace (bearings 350-10), which keeps it. mcg.json's
"deck" list now says the same, so a Blender rebuild (ship_mcg.py) agrees; this patches the shipped GLB in place
without a rebuild: the 'terrace' faces of the bowl at bearings 60-300 move to the 'conc_light' material (a new
primitive on the same vertices; nothing else in the file changes).

    python3 tools/grounds/mcg/model/patch_decks.py assets/grounds/mcg/mcg.glb assets/grounds/mcg/mcg.glb
"""
import json
import struct
import sys

import numpy as np


def main(src, dst):
    d = open(src, "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    J = json.loads(d[20:20 + jl])
    bo = 20 + jl
    bl = struct.unpack("<I", d[bo:bo + 4])[0]
    assert d[bo + 4:bo + 8] == b"BIN\x00"
    B = bytearray(d[bo + 8:bo + 8 + bl])
    mats = [m.get("name") for m in J["materials"]]

    def acc(i, dt, nc):
        a = J["accessors"][i]
        v = J["bufferViews"][a["bufferView"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        n = a["count"] * nc * np.dtype(dt).itemsize
        return np.frombuffer(bytes(B[o:o + n]), dt).reshape(-1, nc)

    def add_idx(arr):
        while len(B) % 4:
            B.append(0)
        raw = arr.astype("<u2").tobytes()
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(B), "byteLength": len(raw), "target": 34963})
        B.extend(raw)
        J["accessors"].append({"bufferView": len(J["bufferViews"]) - 1, "componentType": 5123,
                               "count": int(arr.size), "type": "SCALAR"})
        return len(J["accessors"]) - 1

    prims = J["meshes"][0]["primitives"]
    terr = [p for p in prims if mats[p["material"]] == "terrace"]
    assert len(terr) == 1, "expected one terrace primitive in the bowl"
    p = terr[0]
    P = acc(p["attributes"]["POSITION"], "<f4", 3)
    idx = acc(p["indices"], "<u2", 1).reshape(-1, 3)
    c = P[idx].mean(1)
    b = np.degrees(np.arctan2(c[:, 0], -c[:, 2])) % 360   # glTF x east, z south
    east = (b > 60) & (b < 300)
    if not east.any():
        print("already patched")
        return
    p["indices"] = add_idx(idx[~east].ravel())
    q = dict(p, attributes=dict(p["attributes"]), material=mats.index("conc_light"), indices=add_idx(idx[east].ravel()))
    prims.append(q)
    while len(B) % 4:
        B.append(0)
    J["buffers"][0]["byteLength"] = len(B)
    js = json.dumps(J, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    out = (struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(B)) + struct.pack("<I", len(js)) + b"JSON" + js
           + struct.pack("<I", len(B)) + b"BIN\x00" + bytes(B))
    open(dst, "wb").write(out)
    print("moved", int(east.sum()), "of", len(idx), "terrace triangles to conc_light")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
