#!/usr/bin/env python3
"""Puts a speccy read off footage (the footage-to-anim skill) into the game: both men, as one pair of clips.

  python tools/oval3d/film_speccy.py FILM.json READ.json NAME assets/oval3d/NAME.glb assets/oval3d/speccy_pairs.json
      --leaper P --under R

FILM.json is the skill's game_clip.py on the finished clip: each man's bone turns on the game's own skeleton, his hips
and the ball. READ.json holds what was read off the film by eye and measured on it, in clip seconds:
  "from"        where the leaper comes from ("behind", "side", "front")
  "take_off_s"  his last boot leaves the turf      "touch_s"  his knee (or the boot he climbs with) is on the other man
  "mark_s"      the ball is in his hands           "land_s"   he is down
  "up_s"        both men are up; left out when the clip ends with the leaper still on the ground
  "hands"       who holds the ball, [clip s, left, right] each, blended in between; 0, 0 while it is out of his hands
  "contacts"    where he rides on him, for men of other heights (nothing in the game reads it yet)
Writes NAME_leaper and NAME_under into a .glb of their own, and NAME's entry into the .json: READ.json's rows, and
  "start", "end"  where each man's hips are and the way they face
  "mark"          where the ball is at mark_s, the way it comes ("yaw_deg", where it is going) and how fast (m/s)
  "ball"          from the first row of "hands": against each hand, key by key, its middle (m) and its long axis. A
                  hand that does not hold it just then (0 in "hands") has its row all the same. When it gets out of
                  his hands, "path" too: its middle (m) and long axis key by key over the whole clip, in the clips' space
The two clips share an origin (where they meet), a clock and a length; the leaper runs in along +z. The Root bone stays
still: the hips carry the travel. The .glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never
git add it.
"""
import argparse
import json
import math

import numpy as np

from add_film_clip import Blob, load, pose, save

SKELETON = "assets/oval3d/ball_clips.glb"
HANDS = ("hand_l", "hand_r")
COMES = 1 / 6       # s before the mark its way and speed are read over


def skeleton(path):
    """The bones of the game's clip files, with no clip in it."""
    j, b = load(path)
    skin = dict(j["skins"][0])
    ib = j["accessors"][skin["inverseBindMatrices"]]
    v = j["bufferViews"][ib["bufferView"]]
    at = v.get("byteOffset", 0) + ib.get("byteOffset", 0)
    size = ib["count"] * 64
    skin["inverseBindMatrices"] = 0
    out = {"asset": {"generator": "film_speccy.py", "version": "2.0"}, "scene": 0, "scenes": j["scenes"], "nodes": j["nodes"],
           "skins": [skin], "animations": [], "buffers": [{}], "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": size}],
           "accessors": [{"bufferView": 0, "componentType": 5126, "count": ib["count"], "type": "MAT4"}]}
    return out, b[at:at + size]


def add(clips, blob, name, film, man):
    """One man's clip: every bone's turn, and the hips' own travel."""
    node = {n["name"]: i for i, n in enumerate(clips["nodes"])}
    q, hip = np.array(man["q"], float), np.array(man["hip"], float)
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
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
    return {"x": round(float(at[0]), 3), "z": round(float(at[2]), 3), "yaw_deg": round(math.degrees(math.atan2(-side[2], side[0])), 1)}


def rows(v):
    return [[round(float(x), 4) for x in r] for r in v]


def write(path, name, entry):
    try:
        pairs = json.load(open(path))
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
    ap.add_argument("--leaper", required=True)
    ap.add_argument("--under", required=True)
    a = ap.parse_args()
    film, read = json.load(open(a.film)), json.load(open(a.read))
    fps, n = float(film["fps"]), int(film["frames"])
    clips, ib = skeleton(SKELETON)
    blob = Blob(clips, ib)
    men = {"leaper": film["men"][a.leaper], "under": film["men"][a.under]}
    for role, man in men.items():
        add(clips, blob, "%s_%s" % (a.name, role), film, man)
    save(a.glb, clips, blob.data)

    # Read back from the file: his hips are where the film has them.
    j, b = load(a.glb)
    now = {role: pose(j, b, "%s_%s" % (a.name, role), n) for role in men}
    for role, man in men.items():
        off = np.abs(now[role]["pelvis"][0] - np.array(man["at"])).max()
        assert off < 1e-3, "%s: hips %.4f m off the film" % (role, off)
        print("%s_%s: %d keys, %.3f s, hips within %.2f mm of the film" % (a.name, role, n, (n - 1) / fps, off * 1000))

    ball, axis = np.array(film["ball"]["p"]), np.array(film["ball"]["a"])
    axis /= np.linalg.norm(axis, axis=1, keepdims=True)
    k = read["mark_s"] * fps
    last = int(k)               # the last key it is still coming
    caught = ball[last] + (ball[last + 1] - ball[last]) * (k - last)
    back = round(COMES * fps)
    comes = (ball[last] - ball[last - back]) * fps / back
    first = round(read["hands"][0][0] * fps)
    held = {"from_s": round(first / fps, 4), "hz": fps, "hands": read["hands"]}
    if any(left + right == 0 for _, left, right in read["hands"]):
        held["path"] = rows(np.c_[ball, axis])
    for h in HANDS:
        at, turn = now["leaper"][h]
        held[h] = rows(np.c_[np.einsum("fji,fj->fi", turn, ball - at), np.einsum("fji,fj->fi", turn, axis)][first:])
    entry = {x: read[x] for x in ("from", "take_off_s", "touch_s", "mark_s", "land_s", "up_s") if x in read}
    entry.update(length_s=round((n - 1) / fps, 3), start={r: stands(now[r], 0) for r in men}, end={r: stands(now[r], n - 1) for r in men},
                 mark=dict(zip("xyz", (round(float(x), 3) for x in caught)), yaw_deg=round(math.degrees(math.atan2(comes[0], comes[2])), 1),
                           down_deg=round(math.degrees(math.asin(-comes[1] / np.linalg.norm(comes))), 1), speed=round(float(np.linalg.norm(comes)), 1)),
                 contacts=read["contacts"], ball=held)
    write(a.pairs, a.name, entry)
    print("ball: comes at %.1f m/s, in his hands from key %d, %d keys held" % (entry["mark"]["speed"], first, n - first))


if __name__ == "__main__":
    main()
