#!/usr/bin/env python3
"""Adds a clip read off footage (the footage-to-anim skill's .glb and .json) to the game's ball clips.

  python tools/oval3d/add_film_clip.py CLIP.glb CLIP.json assets/oval3d/ball_clips.glb assets/oval3d/clip_balls.json

- The clips already in ball_clips.glb are copied key for key; one of the same name is replaced.
- The game reads a clip's travel off the pelvis, the Root bone still, starting at the origin facing +z. The film
  clip carries it on the Root in the film's own directions: the Root's track is folded into the pelvis and the
  whole clip turned and moved, nothing else is touched (every bone is checked against the film clip afterwards).
- clip_balls.json gets the filmed ball, one row a frame, each [x, y, z, long axis x, y, z]:
    held   in the frame of the hand that lets it go, from the clip's start to its last frame in that hand
    drop   in the figure's space, from that frame to the boot
    yaw    the way the ball leaves the boot, radians to his left of the way he faces at the clip's start
Then run dump_clip_bones.gd and clip_markers.py for the clip's moments, and publish the glb
(tools/epic_assets.sh, docs/EPIC_ASSETS.md): it is on the MetaHuman skeleton.
"""
import json
import struct
import sys

import numpy as np

PATHS = ("translation", "rotation")


def load(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    m = struct.unpack("<I", b[20 + n:24 + n])[0]
    return json.loads(b[20:20 + n]), b[28 + n:28 + n + m]


def save(path, j, blob):
    j["buffers"][0]["byteLength"] = len(blob)
    blob += b"\0" * (-len(blob) % 4)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def read(j, b, i):
    a, v = j["accessors"][i], j["bufferViews"][j["accessors"][i]["bufferView"]]
    assert a["componentType"] == 5126 and "byteStride" not in v
    c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(b, np.float32, a["count"] * c, at).reshape(-1, c).astype(float)


def mat(q):
    """Quaternions (x, y, z, w) to matrices."""
    x, y, z, w = np.moveaxis(q / np.linalg.norm(q, axis=-1, keepdims=True), -1, 0)
    return np.stack([
        np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
        np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
        np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def quat(ms):
    """Matrices to quaternions (x, y, z, w), each on the last one's side."""
    out = []
    for m in ms:
        k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0],
                      [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                      [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                      [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3
        q = np.linalg.eigh(k)[1][:, -1]
        out.append(q if not out or q @ out[-1] >= 0 else -q)
    return np.array(out)


def pose(j, b, name, frames):
    """Every bone's place and turn in the figure's space, at each frame of clip `name`."""
    nodes = j["nodes"]
    anim = next(x for x in j["animations"] if x["name"] == name)
    tr = {(c["target"]["node"], c["target"]["path"]): anim["samplers"][c["sampler"]] for c in anim["channels"]}
    out = {}

    def value(i, path, rest):
        if (i, path) in tr:
            v = read(j, b, tr[i, path]["output"])
            if len(v) != frames:
                assert np.allclose(v, v[0])
                v = np.repeat(v[:1], frames, 0)
            return v
        return np.repeat(np.array(nodes[i].get(path, rest), float)[None], frames, 0)

    def walk(i, p, r):
        p = p + np.einsum("fij,fj->fi", r, value(i, "translation", [0, 0, 0]))
        r = r @ mat(value(i, "rotation", [0, 0, 0, 1]))
        out[nodes[i]["name"]] = (p, r)
        for c in nodes[i].get("children", []):
            walk(c, p, r)

    kids = {c for n in nodes for c in n.get("children", [])}
    for i in range(len(nodes)):
        if i not in kids:
            walk(i, np.zeros((frames, 3)), np.repeat(np.eye(3)[None], frames, 0))
    return out


def main():
    film_glb, film_json, clips_glb, balls_json = sys.argv[1:5]
    clips, cb = load(clips_glb)
    film, fb = load(film_glb)
    info = json.load(open(film_json))
    name, fps = info["clip"], info["fps"]
    anim = next(x for x in film["animations"] if x["name"] == name)
    nodes = film["nodes"]
    at = {n["name"]: i for i, n in enumerate(nodes)}
    n = max(film["accessors"][s["input"]]["count"] for s in anim["samplers"])
    was = pose(film, fb, name, n)

    # Turned to face +z at the first frame (hip to hip: his left is +x), moved to start at the origin.
    root = nodes[at["Root"]]
    root_at, root_turn = np.array(root.get("translation", [0, 0, 0.0])), mat(np.array(root["rotation"])[None])[0]
    hips, hips_turn = was["pelvis"]
    side = hips_turn[0] @ (np.array(nodes[at["thigh_l"]]["translation"]) - np.array(nodes[at["thigh_r"]]["translation"]))
    a = np.arctan2(side[2], side[0])
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    start = np.array([hips[0, 0], 0, hips[0, 2]])
    new = {
        ("pelvis", "translation"): ((hips - start) @ turn.T - root_at) @ root_turn,
        ("pelvis", "rotation"): quat(root_turn.T @ turn @ hips_turn),
        ("Root", "translation"): np.repeat(root_at[None], n, 0),
        ("Root", "rotation"): np.repeat(np.array(root["rotation"])[None], n, 0),
    }

    # Into the game's file: its own bones by name, its other clips as they are.
    old = clips["animations"]
    clips["animations"] = [x for x in old if x["name"] != name]
    to = {x["name"]: i for i, x in enumerate(clips["nodes"])}
    blob, seen = bytearray(cb), {}

    def put(v, kind):
        v = np.asarray(v, np.float32)
        key = (kind, v.tobytes())
        if key not in seen:
            blob.extend(b"\0" * (-len(blob) % 4))
            clips["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": v.nbytes})
            blob.extend(v.tobytes())
            acc = {"bufferView": len(clips["bufferViews"]) - 1, "componentType": 5126, "count": len(v), "type": kind}
            if kind == "SCALAR":
                acc.update(min=[float(v.min())], max=[float(v.max())])
            clips["accessors"].append(acc)
            seen[key] = len(clips["accessors"]) - 1
        return seen[key]

    chans, samps = [], []
    for c in anim["channels"]:
        bone, path = nodes[c["target"]["node"]]["name"], c["target"]["path"]
        s = anim["samplers"][c["sampler"]]
        if path not in PATHS:
            assert np.allclose(read(film, fb, s["output"]), 1.0, atol=1e-4), "%s is resized" % bone
        v = new.get((bone, path), read(film, fb, s["output"]))
        samps.append({"input": put(read(film, fb, s["input"]), "SCALAR"),
                      "output": put(v, "VEC4" if path == "rotation" else "VEC3"),
                      "interpolation": s.get("interpolation", "LINEAR")})
        chans.append({"sampler": len(samps) - 1, "target": {"node": to[bone], "path": path}})
    clips["animations"].append({"name": name, "channels": chans, "samplers": samps})
    now = pose(clips, bytes(blob), name, n)
    worst = max(np.abs((was[b][0] - start) @ turn.T - now[b][0]).max() for b in was if b in now and b != "Root")
    assert worst < 1e-4, "the clip changed by %.4f m" % worst
    save(clips_glb, clips, blob)
    print("%s: %d frames, every bone within %.4f mm of the film clip" % (name, n, worst * 1000))

    # The filmed ball (z up in the clip's .json).
    up = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)
    rows = np.array(info["ball_path_t_xyz_wxyz"])
    ball = (up(rows[:, 1:4]) - start) @ turn.T
    axis = up(mat(rows[:, [5, 6, 7, 4]])[:, :, 2]) @ turn.T
    go, hit = int(info["ball_release"] * fps), int(round(info["boot_ball_contact"] * fps))
    hand = "hand_r"
    hp, hr = now[hand]
    held = [np.r_[hr[f].T @ (ball[f] - hp[f]), hr[f].T @ axis[f]] for f in range(go + 1)]
    drop = [np.r_[ball[f], axis[f]] for f in range(go, hit + 1)]
    off = up(np.array(info["ball_velocity_off_boot"])) @ turn.T
    try:
        balls = json.load(open(balls_json))
    except FileNotFoundError:
        balls = {}
    balls[name] = {"fps": fps, "hand": hand, "yaw": round(float(np.arctan2(off[0], off[2])), 4),
                   "held": [[round(float(x), 4) for x in r] for r in held],
                   "drop": [[round(float(x), 4) for x in r] for r in drop]}
    with open(balls_json, "w", newline="\n") as f:
        f.write("{\n")
        for k, (clip, d) in enumerate(sorted(balls.items())):
            rest = {x: y for x, y in d.items() if x not in ("held", "drop")}
            f.write(' "%s": {\n  %s,\n' % (clip, json.dumps(rest)[1:-1]))
            for part in ("held", "drop"):
                f.write('  "%s": [\n   %s\n  ]%s\n' % (part, ",\n   ".join(json.dumps(r) for r in d[part]), "," if part == "held" else ""))
            f.write(" }%s\n" % ("," if k < len(balls) - 1 else ""))
        f.write("}\n")
    print("ball: in %s to %.3f s, on the boot at %.3f s, leaves %.0f degrees to his left" % (
        hand, go / fps, hit / fps, np.degrees(balls[name]["yaw"])))


if __name__ == "__main__":
    main()
