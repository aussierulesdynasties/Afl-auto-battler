#!/usr/bin/env python3
"""Puts a run read off footage (the footage-to-anim skill) into the game: the run as filmed, and its one-stride loop.

  python tools/oval3d/film_run.py RUN.json LOOP.json MAN NAME assets/oval3d/NAME_clips.glb assets/oval3d/film_runs.json

RUN.json and LOOP.json are the skill's game_clip.py on the finished clip and on its loop (loop.py); MAN is his letter.
Writes two clips into one .glb, every key as it was, and NAME's entry into the .json:
  NAME        the run, turned so it goes along +z from 0,0; the hips carry the travel. Plays once
  NAME_stride one stride on the spot: the travel, the same every key, is taken off the hips
              (not NAME_loop: Godot takes "loop" off the end of a clip's name, which is then the run's)
  "length_s", "metres"               the run's
  "loop_s", "stride_m", "speed"      the loop's: seconds, metres a stride, and the speed (m/s) its boots stand still at
The .glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never git add it.
"""
import json
import math
import sys

import numpy as np

from add_film_clip import Blob, load, mat, pose, quat, save
from film_speccy import SKELETON, add, skeleton, write


def laid(film, man, root, loop):
    """His keys with the run along +z, and how far it goes."""
    at = np.array(man["at"], float)
    way = (at[-1] - at[0]) * [1, 0, 1]
    metres = float(np.linalg.norm(way))
    a = -math.atan2(way[0], way[2])
    turn = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    hips = (at - at[0] * [1, 0, 1]) @ turn.T
    if loop:
        hips[:, 2] -= np.linspace(0, metres, len(hips))
    own = mat(np.array(root["rotation"])[None])[0]
    q = np.array(man["q"], float)
    k = film["bones"].index("pelvis")
    q[:, k] = quat(own.T @ turn @ own @ mat(q[:, k]))
    return {"q": q, "at": hips, "hip": (hips - np.array(root.get("translation", [0, 0, 0.0]))) @ own}, metres


def main():
    run, loop, who, name, glb, out = sys.argv[1:]
    clips, ib = skeleton(SKELETON)
    root = next(x for x in clips["nodes"] if x["name"] == "Root")
    blob = Blob(clips, ib)
    entry, men = {}, {}
    for clip, path in ((name, run), (name + "_stride", loop)):
        film = json.load(open(path))
        man, metres = laid(film, film["men"][who], root, clip != name)
        add(clips, blob, clip, film, man)
        men[clip] = man
        s = (int(film["frames"]) - 1) / float(film["fps"])
        entry.update({"fps": film["fps"], "length_s": round(s, 4), "metres": round(metres, 3)} if clip == name else
                     {"loop_s": round(s, 4), "stride_m": round(metres, 3), "speed": round(metres / s, 3)})
    save(glb, clips, blob.data)
    j, b = load(glb)
    for clip, man in men.items():
        off = np.abs(pose(j, b, clip, len(man["at"]))["pelvis"][0] - man["at"]).max()
        assert off < 1e-3, "%s: hips %.4f m off the film" % (clip, off)
        print("%s: %d keys, hips within %.2f mm of the film" % (clip, len(man["at"]), off * 1000))
    write(out, name, entry)
    print(entry)


if __name__ == "__main__":
    main()
