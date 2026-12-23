#!/usr/bin/env python3
"""Puts a don't argue (a fend-off) read off footage (the footage-to-anim skill) into the game: both men, as a pair of clips.

  python tools/oval3d/film_fend_off.py FILM.json READ.json NAME assets/oval3d/NAME.glb assets/oval3d/fend_off_pairs.json
      --carrier C --defender D

FILM.json is the skill's game_clip.py on the finished clip: each man's bone turns on the game's own skeleton, his hips
and the ball. READ.json holds what happens when, in clip seconds, read off the film and measured on the finished clip:
  "touch_s"     the first hand on the other man                     "palm_s"      the carrier's palm is on the defender's chest
  "off_feet_s"  the defender's last boot leaves the turf           "palm_off_s"  the palm lets go
  "lands"       false: the film ends with the defender in the air
  "fend", "ball_hand"   the hand that fends, the hand that holds the ball
  "contacts"    which hand is on which bone of the other man, from when to when
Writes NAME_carrier and NAME_defender into a .glb of their own, and NAME's entry into the .json: READ.json's rows, and
  "start", "end"  where each man's hips are and the way they face
  "ball"          against the hand that holds it, key by key: its middle (m) and its long axis
The two clips share an origin (under the carrier's hips as he starts), a clock and a length; the carrier goes along +z.
The pair is turned and moved as one, nothing else is touched. The Root bone stays still: the hips carry the travel. The
.glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never git add it.
"""
import argparse
import json
import math

import numpy as np

from add_film_clip import Blob, load, mat, pose, quat, save

SKELETON = "assets/oval3d/ball_clips.glb"
ROLES = ("carrier", "defender")


def skeleton(path):
    """The bones of the game's clip files, with no clip in it."""
    j, b = load(path)
    skin = dict(j["skins"][0])
    ib = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][ib["bufferView"]]
    at = v.get("byteOffset", 0) + ib.get("byteOffset", 0)
    size = ib["count"] * 64
    skin["inverseBindMatrices"] = 0
    out = {"asset": {"generator": "film_fend_off.py", "version": "2.0"}, "scene": 0, "scenes": j["scenes"],
           "nodes": j["nodes"], "skins": [skin], "animations": [], "buffers": [{}],
           "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": size}],
           "accessors": [{"bufferView": 0, "componentType": 5126, "count": ib["count"], "type": "MAT4"}]}
    return out, b[at:at + size]


def add(clips, blob, name, film, man, root, turn, origin):
    """One man's clip: every bone's turn, and the hips' own travel, the whole of it turned by `turn` about `origin`."""
    node = {n["name"]: i for i, n in enumerate(clips["nodes"])}
    q = np.array(man["q"], float)
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
    at, rest = root
    hip = ((np.array(man["at"]) - origin) @ turn.T - at) @ rest
    hips = film["bones"].index("pelvis")
    q[:, hips] = quat(rest.T @ turn @ rest @ mat(q[:, hips]))
    for k in range(1, len(q)):
        q[k] *= np.where((q[k] * q[k - 1]).sum(-1, keepdims=True) < 0, -1, 1)
    times = blob.put(np.arange(len(q)) / float(film["fps"]), "SCALAR")
    chans, samps = [], []

    def track(bone, path, v, kind):
        samps.append({"input": times, "output": blob.put(v, kind), "interpolation": "LINEAR"})
        chans.append({"sampler": len(samps) - 1, "target": {"node": node[bone], "path": path}})
    track("pelvis", "translation", hip, "VEC3")
    for b, bone in enumerate(film["bones"]):
        track(bone, "rotation", q[:, b], "VEC4")
    clips["animations"].append({"name": name, "channels": chans, "samplers": samps})


def stands(p, k):
    """Where his hips are at key k and the way they face."""
    side = p["thigh_l"][0][k] - p["thigh_r"][0][k]
    at = p["pelvis"][0][k]
    return {"x": round(float(at[0]), 3), "z": round(float(at[2]), 3),
            "yaw_deg": round(math.degrees(math.atan2(-side[2], side[0])), 1)}


def write(path, name, entry):
    try:
        with open(path) as f:
            pairs = json.load(f)
    except FileNotFoundError:
        pairs = {}
    pairs[name] = entry

    def lines(v, pad):
        """Objects and lists of rows a line each, the rest as it is."""
        if isinstance(v, dict) and any(isinstance(x, (dict, list)) for x in v.values()):
            return "{\n%s\n%s}" % (",\n".join('%s "%s": %s' % (pad, k, lines(x, pad + " ")) for k, x in v.items()), pad)
        if isinstance(v, list) and v and isinstance(v[0], (dict, list)):
            return "[\n%s\n%s]" % (",\n".join(pad + " " + json.dumps(x) for x in v), pad)
        return json.dumps(v)
    with open(path, "w", newline="\n") as f:
        f.write(lines(dict(sorted(pairs.items())), "") + "\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for x in ("film", "read", "name", "glb", "pairs"):
        ap.add_argument(x)
    for x in ROLES:
        ap.add_argument("--" + x, required=True)
    a = ap.parse_args()
    with open(a.film) as f:
        film = json.load(f)
    with open(a.read) as f:
        seen = json.load(f)
    fps, n = float(film["fps"]), int(film["frames"])
    clips, ib = skeleton(SKELETON)
    blob = Blob(clips, ib)
    men = {r: film["men"][getattr(a, r)] for r in ROLES}
    hips = np.array(men["carrier"]["at"])
    origin = hips[0] * [1, 0, 1]
    way = math.atan2(*(hips[-1] - hips[0])[[0, 2]])
    c, s = math.cos(-way), math.sin(-way)
    turn = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    rest = pose({**clips, "animations": []}, b"", "", 1)
    up = next(x["name"] for x in clips["nodes"] if any(clips["nodes"][k]["name"] == "pelvis" for k in x.get("children", [])))
    for role, man in men.items():
        add(clips, blob, "%s_%s" % (a.name, role), film, man, (rest[up][0][0], rest[up][1][0]), turn, origin)
    save(a.glb, clips, blob.data)

    # Read back from the file: his hips are where the film has them.
    j, b = load(a.glb)
    now = {role: pose(j, b, "%s_%s" % (a.name, role), n) for role in men}
    for role, man in men.items():
        off = np.abs(now[role]["pelvis"][0] - (np.array(man["at"]) - origin) @ turn.T).max()
        assert off < 1e-3, "%s: hips %.4f m off the film" % (role, off)
        print("%s_%s: %d keys, %.3f s, hips within %.2f mm of the film" % (a.name, role, n, (n - 1) / fps, off * 1000))

    ball, axis = (np.array(film["ball"]["p"]) - origin) @ turn.T, np.array(film["ball"]["a"]) @ turn.T
    axis /= np.linalg.norm(axis, axis=1, keepdims=True)
    at, held = now["carrier"][seen["ball_hand"]]
    rows = np.c_[np.einsum("fji,fj->fi", held, ball - at), np.einsum("fji,fj->fi", held, axis)]
    entry = dict(seen, length_s=round((n - 1) / fps, 3), start={r: stands(now[r], 0) for r in ROLES},
                 end={r: stands(now[r], n - 1) for r in ROLES},
                 ball={"hz": fps, seen["ball_hand"]: [[round(float(x), 4) for x in r] for r in rows]})
    write(a.pairs, a.name, entry)
    print("ball: %d keys in %s, its middle %.3f to %.3f m from the wrist" % (
        n, seen["ball_hand"], *np.sort(np.linalg.norm(rows[:, :3], axis=1))[[0, -1]]))


if __name__ == "__main__":
    main()
