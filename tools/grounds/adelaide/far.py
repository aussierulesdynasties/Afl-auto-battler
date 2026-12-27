"""python far.py BASE OUT: the far land's own colours (mesh bg_far_terrain in adelaide_backdrop_part1.glb).

Its vertex colours were written as if the file held screen colours; read as light, the plain and the Mount Lofty Ranges filmed cream, as pale as
the sky. Now the suburbs on the plain are the 2024 photo's grey-brown and the ranges its dark blue (sweetlime_2024, the same ridge in
afl04_2025), measured against the sky over them; the small differences from place to place are kept. The shape is untouched: its ridge line
already stands within a few pixels of the photo's. Its material becomes adl_ranges, which GroundModels draws one-sided and dark at night."""
import json, os, struct, sys
import numpy as np

PLAIN, RANGES = np.array([.050, .051, .052]), np.array([.016, .031, .073])      # linear
LOW, HIGH = 60., 200.                                                            # m over the turf: all plain below, all ranges above


def main(base, out):
    f = "adelaide_backdrop_part1.glb"; b = bytearray(open(os.path.join(base, f), "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n
    at = j["meshes"][next(x for x in j["nodes"] if x.get("name") == "bg_far_terrain")["mesh"]]["primitives"][0]["attributes"]
    def view(i, t, c):
        a = j["accessors"][i]; return np.frombuffer(b, t, a["count"] * c, o + j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    P, C = view(at["POSITION"], "<f4", 3), view(at["COLOR_0"], "<u2", 4); r = np.log(np.hypot(P[:, 0], P[:, 2]) + 1); m = C[:, :3].mean(1) / 65535.
    k = np.clip(m / np.polyval(np.polyfit(r, m, 2), r), .85, 1.15); t = np.clip((P[:, 1] - LOW) / (HIGH - LOW), 0, 1); t = (t * t * (3 - 2 * t))[:, None]
    C[:, :3] = np.round((PLAIN * (1 - t) + RANGES * t) * k[:, None] * 65535)
    prim = j["meshes"][next(x for x in j["nodes"] if x.get("name") == "bg_far_terrain")["mesh"]]["primitives"][0]
    j["materials"][prim["material"]].update(name="adl_ranges", doubleSided=False)
    t2 = json.dumps(j, separators=(",", ":")).encode(); t2 += b" " * (-len(t2) % 4); body = bytes(b[20 + n:])
    b = struct.pack("<4sII", b"glTF", 2, 20 + len(t2) + len(body)) + struct.pack("<I4s", len(t2), b"JSON") + t2 + body
    open(os.path.join(out, f), "wb").write(b); print("far land:", len(P), "corners,", int((t > .5).sum()), "of them ranges")


if __name__ == "__main__":
    main(*sys.argv[1:3])
