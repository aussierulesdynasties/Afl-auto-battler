"""Every MCG chair stands on a tread. The build does not write the game's chairs (seats_seat_mcg_<colour>.bin, their legs
and the rails they hang on are files of their own), so a tread that moves or goes leaves its chairs in the air.

    python tools/grounds/mcg/seats_on_treads.py [mcg.glb]            lists the chairs that hang (nothing within 0.55 m under
                                                                     the pan), are perched on something that is no tread
                                                                     (a wall's cap), have a beam too low over them or are
                                                                     sunk in a floor
    python tools/grounds/mcg/seats_on_treads.py [mcg.glb] --remove   takes all but the sunk ones out, with their legs and
                                                                     their piece of rail

Needs numpy. Run it after every model build, before the film. (22 Dec 2026: the city end's rows had stretched half a row,
226 chairs over nothing, and the Ponsford's top row had gone from the model with its 269 chairs left behind.)
"""
import collections
import glob
import json
import os
import struct
import sys

import numpy as np

ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "grounds", "mcg")
SUNK, HIGH = 0.2, 0.55   # the pan sits 0.425 over its tread; every chair of 18 Dec's model lay within 0.33-0.49
HEAD = 2.0              # clear height over a chair's floor (tools/grounds/seat_rule.gd HEADROOM)
STEPS = ("tread", "floor", "aisle")   # what a chair stands on, in the model's paint names; a wall's cap is none of them
CELL = 0.5
RAIL = (0.31, 0.6, 0.3)  # a chair's rail and posts run this far under its pan; a piece this near it across and up is its own


def triangles(path):
    """Every triangle of the glb as (n, 3, 3), x east, y up, z south, and its paint's name."""
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    doc, blob = json.loads(raw[20:20 + size]), raw[28 + size:]
    kind = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def read(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        t, w = np.dtype(kind[a["componentType"]]), width[a["type"]]
        at, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", t.itemsize * w)
        rows = np.lib.stride_tricks.as_strided(np.frombuffer(blob, "u1", offset=at), (a["count"], t.itemsize * w), (step, 1))
        return np.frombuffer(rows.tobytes(), t).reshape(-1, w)

    out, paint = [], []
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        q = np.array(node.get("rotation", [0, 0, 0, 1]), float)
        for p in doc["meshes"][node["mesh"]]["primitives"]:
            v = read(p["attributes"]["POSITION"]).astype(float) * np.array(node.get("scale", [1, 1, 1]), float)
            v = v + 2 * np.cross(q[:3], np.cross(q[:3], v) + q[3] * v) + np.array(node.get("translation", [0, 0, 0]), float)
            out.append(v[read(p["indices"]).reshape(-1, 3)])
            paint += [doc["materials"][p["material"]]["name"] if "material" in p else ""] * len(out[-1])
    return np.concatenate(out), np.array(paint)


def floors(tris, paint):
    """The model's flat faces, whether each is a step, and a grid of which of them lie over each CELL square."""
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    size = np.linalg.norm(n, axis=1)
    level = (size > 1e-6) & (np.abs(n[:, 1]) > 0.7 * size)
    flat = tris[level]
    step = np.array([any(k in name for k in STEPS) for name in paint[level]])
    grid = collections.defaultdict(list)
    lo, hi = np.floor(flat.min(1) / CELL).astype(int), np.floor(flat.max(1) / CELL).astype(int)
    for i, (a, b) in enumerate(zip(lo, hi)):
        if (b[0] - a[0] + 1) * (b[2] - a[2] + 1) > 4000:
            continue   # the ground and the roofs' largest sheets: no chair stands on them
        for x in range(a[0], b[0] + 1):
            for z in range(a[2], b[2] + 1):
                grid[x, z].append(i)
    return flat, step, grid


def under(flat, step, grid, p):
    """How far the highest flat face under the pan `p` lies below it (inf with none), whether it is a step, and how far the
    lowest one over it lies above it."""
    near = grid.get((int(p[0] // CELL), int(p[2] // CELL)))
    if not near:
        return np.inf, False, np.inf
    a, b, c = (flat[near][:, k] for k in range(3))
    u, v, w = b - a, c - a, p - a
    den = u[:, 0] * v[:, 2] - v[:, 0] * u[:, 2]
    den = np.where(np.abs(den) < 1e-12, 1e-12, den)
    s = (w[:, 0] * v[:, 2] - v[:, 0] * w[:, 2]) / den
    t = (u[:, 0] * w[:, 2] - w[:, 0] * u[:, 2]) / den
    y = a[:, 1] + s * u[:, 1] + t * v[:, 1]
    hit = (s >= -1e-3) & (t >= -1e-3) & (s + t <= 1.001)
    over = y[hit & (y > p[1] + 0.3)]
    y = np.where(hit & (y < p[1] + 0.05), y, -np.inf)
    i = np.argmax(y)
    return p[1] - y[i], bool(step[near[i]]) and np.isfinite(y[i]), (over.min() - p[1] if len(over) else np.inf)


def main():
    args = [a for a in sys.argv[1:] if a != "--remove"]
    glb = args[0] if args else os.path.join(ASSETS, "mcg.glb")
    flat, step, grid = floors(*triangles(glb))
    gone, total = [], 0
    for path in sorted(glob.glob(os.path.join(ASSETS, "seats_seat_mcg_*.bin"))):
        chairs = np.fromfile(path, "<f4").reshape(-1, 12)
        if not len(chairs):
            continue
        at = chairs[:, [3, 7, 11]].astype(float)
        g, on, up = (np.array(x) for x in zip(*(under(flat, step, grid, p) for p in at)))
        hang, perched = g > HIGH, (g > SUNK) & (g <= HIGH) & ~on
        low = ~hang & (g + up < HEAD)
        bad = hang | perched | low
        total += len(at)
        colour = os.path.basename(path)[len("seats_seat_mcg_"):-4]
        b = np.degrees(np.arctan2(at[:, 0], -at[:, 2])) % 360
        for what, k in (("hang", hang), ("perched", perched), ("under a low beam", low), ("sunk", g <= SUNK)):
            if k.any():
                print("%-14s %4d of %5d chairs %s: bearings %.1f to %.1f, heights %.2f to %.2f" % (
                    colour, k.sum(), len(at), what, b[k].min(), b[k].max(), at[k, 1].min(), at[k, 1].max()))
        if not bad.any():
            continue
        gone.append(at[bad])
        if "--remove" in sys.argv:
            legs = os.path.join(ASSETS, "legs_seat_mcg_pan_%s.bin" % colour)
            if os.path.exists(legs) and os.path.getsize(legs):
                twin = np.fromfile(legs, "<f4").reshape(-1, 12)
                if len(twin) != len(chairs) or np.abs(twin[:, [3, 7, 11]] - chairs[:, [3, 7, 11]]).max() > 1e-3:
                    sys.exit("%s: its legs file does not line up; nothing changed" % colour)
                twin[~bad].tofile(legs)
            chairs[~bad].tofile(path)
    left = sum(len(x) for x in gone)
    print("%d chairs, %d hang, perched or under a low beam" % (total, left))
    if left and "--remove" in sys.argv:
        rails(np.concatenate(gone))
        print("taken out")
    return 1 if left and "--remove" not in sys.argv else 0


def rails(gone):
    """Takes the removed chairs' rail and posts out of seat_rails_<slice>.bin: every triangle within RAIL of where a removed
    chair hung, and nearer to it than to where any chair still there hangs."""
    kept = np.concatenate([np.fromfile(f, "<f4").reshape(-1, 12)[:, [3, 7, 11]]
                           for f in sorted(glob.glob(os.path.join(ASSETS, "seats_seat_mcg_*.bin")))]).astype(float)
    grid = {}
    for name, points in (("gone", gone), ("kept", kept)):
        grid[name] = collections.defaultdict(list)
        for p in points - (0, RAIL[0], 0):
            grid[name][int(p[0] // 1), int(p[2] // 1)].append(p)

    def nearest(name, c):
        x, z = int(c[0] // 1), int(c[2] // 1)
        near = [p for i in (-1, 0, 1) for k in (-1, 0, 1) for p in grid[name].get((x + i, z + k), ())]
        if not near:
            return np.inf, np.inf, np.inf
        d = np.array(near) - c
        flat, up = np.hypot(d[:, 0], d[:, 2]), np.abs(d[:, 1])
        i = np.argmin(flat + 2 * up)
        return flat[i] + 2 * up[i], flat[i], up[i]

    low, high = gone.min(0) - 1.0, gone.max(0) + 1.0
    for path in sorted(glob.glob(os.path.join(ASSETS, "seat_rails_*.bin"))):
        v = np.fromfile(path, "<f4").reshape(-1, 3, 9)
        mid = v[:, :, :3].mean(1).astype(float)
        out = np.zeros(len(v), bool)
        for i in np.nonzero(((mid > low) & (mid < high)).all(1))[0]:
            score, flat, up = nearest("gone", mid[i])
            out[i] = flat < RAIL[1] and up < RAIL[2] and score < nearest("kept", mid[i])[0]
        if out.any():
            print("%s: %d of %d rail faces went with them" % (os.path.basename(path), out.sum(), len(v)))
            v[~out].tofile(path)


if __name__ == "__main__":
    sys.exit(main())
