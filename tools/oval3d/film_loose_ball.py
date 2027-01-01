#!/usr/bin/env python3
"""Puts a loose-ball moment read off footage (the footage-to-anim skill) into the game: one man or more, and the ball.

  python tools/oval3d/film_loose_ball.py FILM.json READ.json NAME assets/oval3d/NAME.glb assets/oval3d/loose_ball_clips.json
      --man S                               one man: his clip is NAME
      --man tapper=G --man other=N          two or more: NAME_tapper, NAME_other and so on

FILM.json is the skill's game_clip.py on the finished clip: each man's bone turns on the game's own skeleton, his hips
and the ball, if it is in the clip: a man who only watches it has none, and his entry is "length_s" and "men" (READ.json
is {}). READ.json holds what was read off the film by eye and measured on it, in clip seconds:
  "moments"  what happens, in order: {"bounce_s": 0.25, "hands_s": 0.567}
  "at"       the moment the ball is met at (a name in "moments"): the way it comes is read just before it. Left out when
             he has it as the clip starts: then nothing says how it comes
  "over"     how many keys that way and speed are read over: OVER, or fewer when the ball bounces inside them
  "hands"    who holds the ball from then on, [clip s, left, right] each, blended in between, 0,0 while it is loose again
             after a fumble; left out when nobody does
  "touch"    for a tap or a smother: the hand that gets to it, "hand_l" or "hand_r"; the way it leaves is read just after
  "off"      for a tap the ball stays on the fingers through: the moment it is off them (a name in "moments"), and the
             way it leaves is read just after that instead
  "kick"     for a kick at "kick_s" in "moments": the boot, "foot_l" or "foot_r"; the way it leaves is read just after.
             A ball that stays on the boot a while is off it at "off_s"
  "handball" for a handball at "handball_s" in "moments", at the end of a hold: the hand whose fist hits it, "hand_l" or
             "hand_r"; the way it leaves is read just after
  "seen_s"   the film shows the ball only from then on: it has no place before that
  "contacts" for two men or more: the limbs that hold, press or climb, let through what they are on while they are on it
             (the "free" rows at the top of scripts/ui/match/Oval3DBodies.gd); "who" and "on" are the names in --man
Writes the clips into a .glb of their own, and NAME's entry into the .json: "moments", "touch", "kick" and "handball", and
  "men"            each man's clip, and where his hips are and the way they face at its start and end
  "comes"          the ball at "at": its place, the way it is going ("yaw_deg", "down_deg") and how fast (m/s)
  "leaves"         the same just after a tap or a kick
  "ball"           "path": the ball key by key over the whole clip, its middle (m) and its long axis, in the clip's space.
                   With "hands", from the first row of them ("from_s"): the same against each hand, "hand_l" and "hand_r".
                   While the hands' shares are 0,0 the ball is on "path". A ball the film shows late: "path_from_s", the
                   clip second of "path"'s first row
The first man starts at 0,0 facing +z; the other men and the ball are placed from him. The Root bone stays still: the
hips carry the travel. The .glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never git add it.
"""
import argparse
import json
import math

import numpy as np

from add_film_clip import Blob, load, mat, pose, quat, save
from film_speccy import HANDS, SKELETON, add, rows, skeleton, stands, write

OVER = 4            # keys before (after) the ball is met that its way and speed are read over


def placed(film, letters, root):
    """The film's men and ball with the first man's hips over 0,0 at key 0 and facing +z."""
    clips, ib = skeleton(SKELETON)
    blob = Blob(clips, ib)
    add(clips, blob, "as filmed", film, film["men"][letters[0]])
    first = stands(pose(clips, bytes(blob.data), "as filmed", int(film["frames"])), 0)
    a = -math.radians(first["yaw_deg"])
    turn = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    start = np.array(film["men"][letters[0]]["at"][0]) * [1, 0, 1]
    at, own = np.array(root.get("translation", [0, 0, 0.0])), mat(np.array(root["rotation"])[None])[0]
    pelvis, men = film["bones"].index("pelvis"), []
    for w in letters:
        man = film["men"][w]
        q, hips = np.array(man["q"], float), (np.array(man["at"]) - start) @ turn.T
        q[:, pelvis] = quat(own.T @ turn @ own @ mat(q[:, pelvis]))
        men.append({"q": q, "at": hips, "hip": (hips - at) @ own})
    if "ball" not in film:
        return men, None, None
    return men, (np.array(film["ball"]["p"]) - start) @ turn.T, np.array(film["ball"]["a"]) @ turn.T


def going(ball, k, fps, over, after=False):
    """The ball where it is met (key k, between two of them), and the way it goes and how fast before it or after."""
    last = math.ceil(k) if after else int(k)
    a, b = (last, last + over) if after else (last - over, last)
    assert 0 <= a and b < len(ball), "the clip has no %d keys of the ball there" % over
    v = (ball[b] - ball[a]) * fps / over
    speed = float(np.linalg.norm(v))
    here = ball[int(k)] + (ball[math.ceil(k)] - ball[int(k)]) * (k - int(k))
    return dict(zip("xyz", (round(float(x), 3) for x in here)), yaw_deg=round(math.degrees(math.atan2(v[0], v[2])), 1),
                down_deg=round(math.degrees(math.asin(-v[1] / speed)), 1), speed=round(speed, 1))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for x in ("film", "read", "name", "glb", "json"):
        ap.add_argument(x)
    ap.add_argument("--man", action="append", required=True)
    a = ap.parse_args()
    film, read = json.load(open(a.film)), json.load(open(a.read))
    fps, n = float(film["fps"]), int(film["frames"])
    names = [(a.name + "_" + m.split("=")[0] if "=" in m else a.name) for m in a.man]
    clips, ib = skeleton(SKELETON)
    root = next(x for x in clips["nodes"] if x["name"] == "Root")
    men, ball, axis = placed(film, [m.split("=")[-1] for m in a.man], root)
    blob = Blob(clips, ib)
    for name, man in zip(names, men):
        add(clips, blob, name, film, man)
    save(a.glb, clips, blob.data)

    # Read back from the file: his hips are where the film has them, turned and moved with the ball.
    j, b = load(a.glb)
    now = {name: pose(j, b, name, n) for name in names}
    for name, man in zip(names, men):
        off = np.abs(now[name]["pelvis"][0] - man["at"]).max()
        assert off < 1e-3, "%s: hips %.4f m off the film" % (name, off)
        print("%s: %d keys, %.3f s, hips within %.2f mm of the film" % (name, n, (n - 1) / fps, off * 1000))

    entry = {"moments": read.get("moments", {}), "length_s": round((n - 1) / fps, 3),
             "men": {name: {"start": stands(now[name], 0), "end": stands(now[name], n - 1)} for name in names}}
    if "contacts" in read:
        entry["contacts"] = read["contacts"]
    if ball is None:
        write(a.json, a.name, entry)
        return
    axis /= np.linalg.norm(axis, axis=1, keepdims=True)
    over, seen = read.get("over", OVER), round(read.get("seen_s", 0) * fps)
    if "at" in read:
        met = read["moments"][read["at"]] * fps
        entry["comes"] = going(ball, met, fps, over)
    held = {"hz": fps, "path": rows(np.c_[ball, axis][seen:])}
    if seen:
        held["path_from_s"] = round(seen / fps, 4)
        assert "at" not in read or met - over >= seen, "the ball is not on the film yet where the way it comes is read"
    if "touch" in read:
        gone = read["moments"][read["off"]] * fps if "off" in read else met
        entry.update(touch=read["touch"], leaves=going(ball, gone, fps, over, after=True))
    if "kick" in read:
        entry.update(kick=read["kick"], leaves=going(ball, read["moments"]["kick_s"] * fps, fps, over, after=True))
    if "handball" in read:
        entry.update(handball=read["handball"],
                     leaves=going(ball, read["moments"]["handball_s"] * fps, fps, over, after=True))
    if "hands" in read:
        first = round(read["hands"][0][0] * fps)
        held.update(from_s=round(first / fps, 4), hands=read["hands"])
        for h in HANDS:
            at, turn = now[names[0]][h]
            held[h] = rows(np.c_[np.einsum("fji,fj->fi", turn, ball - at), np.einsum("fji,fj->fi", turn, axis)][first:])
    write(a.json, a.name, dict(entry, ball=held))
    print("ball: %s%s%s" % ("comes at %.1f m/s" % entry["comes"]["speed"] if "comes" in entry else "his from the start",
                          ", in his hands from key %d" % first if "hands" in read else "",
                          ", leaves at %.1f" % entry["leaves"]["speed"] if "leaves" in entry else ""))


if __name__ == "__main__":
    main()
