#!/usr/bin/env python3
"""The moments inside each ball-handling clip, read off the motion itself (row 198).

Input: the bone dump of tools/oval3d/dump_clip_bones.gd (60 Hz, figure space, +z his front).
Output: assets/oval3d/clip_moments.json, which Oval3DAnim reads to play a kick, handball or mark
so that its contact frame lands on the director's touch of the ball.

  godot --headless --path . --script tools/oval3d/dump_clip_bones.gd -- /tmp/bones.json
  godot --headless --path . --script tools/oval3d/dump_clip_bones.gd -- /tmp/ball.json res://assets/oval3d/ball_clips.glb
  godot --headless --path . --script tools/oval3d/dump_clip_bones.gd -- /tmp/turn.json res://assets/oval3d/mark_turn_clips.glb
  godot --headless --path . --script tools/oval3d/dump_clip_bones.gd -- /tmp/hb.json res://assets/oval3d/handball_clips.glb
  godot --headless --path . --script tools/oval3d/dump_clip_bones.gd -- /tmp/punt.json res://assets/oval3d/mark_punt_clips.glb
  python3 tools/oval3d/clip_markers.py /tmp/bones.json,/tmp/ball.json,/tmp/turn.json,/tmp/hb.json,/tmp/punt.json assets/oval3d/clip_moments.json

Per clip:
  kind      kick | handball | mark
  contact   s: kick, the kicking foot at its fastest on the way up (the boot meets the ball);
            handball, the palms closest (the fist through the ball); mark, the palms closest
            while the hands are at their highest stretch (the ball into them)
  limb      the bone that meets the ball (ball_l / ball_r for a foot, hand_l / hand_r)
  at        [x, y, z] where the ball is at contact, figure space (a kick: the top of the boot,
            BALL_ON_BOOT above the toe bone; a handball or mark: between the palms)
  start     s: where the clip can begin with the ball in his hands (palms together, before the
            contact); a mark's start is the run-in before the hands go up
  end       s: the follow-through done (the clip hands back to the run or stand)
  hips      [x, z] of the hips at contact, figure space
  speed     m/s the hips cover from start to contact (the pace the clip is run at)
"""
import json
import math
import os
import sys

BALL_ON_BOOT = 0.09   # m: the ball's centre above the toe bone at contact (boot top + ball radius)
HELD_GAP = 0.32       # m: palms closer than this hold the ball
FOLLOW = 0.45         # s after contact the follow-through runs before he can run on
# Takes with their own ball (Oval3DAnim.TURN_BALL): the contact is the ball's first moment in his hands
# there, not read off his palms, and the clip runs its whole length (it goes on to a handball).
BALLS = os.path.join(os.path.dirname(__file__), "../../assets/oval3d/clip_ball.json")

# The film's own ball through a kick (Oval3DAnim.KICK_BALL). A mark in there is one he kicks from in the same
# take: the ball is where the film has it at the catch (SEEN), and the clip runs its whole length.
FILMED = os.path.join(os.path.dirname(__file__), "../../assets/oval3d/kick_ball.json")
# Clip s his boots stay down until; the clip lifts them for the step to the ball from there ("still"). Set by hand.
STILL = {"mark_drop_punt_01": 0.47, "mark_drop_punt_01_left": 0.47}

# Which clips play which move. Picked by eye from the side and front stills
# (docs/research/ANIMATION_AUDIT_2026-11-22.md): each one starts with the ball in both hands.
CLIPS = {
    "kick_on_run_03": "kick",        # right foot, on the run
    "kick_on_run_02_run": "kick",    # left foot, on the run
    "drop_punt_02": "kick",          # right foot, from a walk-in (set up, after a mark)
    "handball_on_run_01": "handball",
    # A jogging handball, no pressure, solved off footage of a real one (director 23 Dec 2026), in
    # assets/oval3d/handball_clips.glb. Nothing plays it yet.
    "handball_jog_01": "handball",
    # Rokoko video mocap on the same rig (director 21 Dec 2026), in assets/oval3d/ball_clips.glb:
    # a right-foot drop punt from a stand (his short kicks) and a handball from a stand (Hamish
    # Hartlett's, the punching hand clenched).
    "drop_punt_short_01": "kick",
    # A drop punt on the run, solved off film of a real kick, and its mirror (director 22 Dec 2026),
    # in the same file.
    "drop_punt_run_01": "kick",        # right foot
    "drop_punt_run_01_left": "kick",   # left foot
    "handball_stand_01": "handball",
    # Read off footage (tools/oval3d/add_film_clip.py): Bobby Hill's right-foot set-shot snap.
    "set_shot_snap_01": "kick",
    "set_shot_snap_left_01": "kick",
    # An uncontested mark and a drop punt off the spot (Logan Morris's, director 22 Dec 2026), and its
    # mirror, in assets/oval3d/mark_punt_clips.glb.
    "mark_drop_punt_01": "mark",        # right foot
    "mark_drop_punt_01_left": "mark",   # left foot
    "chest_mark_02": "mark",
    "overhead_mark_01": "mark",
    # An uncontested mark, the turn and the handball to a teammate behind (Harry Perryman's, director
    # 22 Dec 2026), in assets/oval3d/mark_turn_clips.glb.
    "mark_turn_handball_01": "mark",
}

# s: the contact where the film itself shows it, used in place of the fastest-foot reading. The run-in
# punt's boot meets the ball low (toe bone 0.12 m up, under kick()'s 0.15 m floor), so the reading
# lands a frame early, with the boot still coming down and the ball under his hips.
# The jogging handball's palms come closest a frame later, going through where the ball was.
SEEN = {"drop_punt_run_01": 37 / 30, "drop_punt_run_01_left": 37 / 30, "handball_jog_01": 31 / 30,
        "mark_drop_punt_01": 21.6 / 30, "mark_drop_punt_01_left": 21.6 / 30}
# Clip s these start before the palms part: the ease from his run (Oval3DAnim.BLEND, 0.2 s at 1.65 times)
# is over by then, so his left arm goes out when hers does in the film.
EASE_IN = 0.33
# s: how long a handball's hands stay out after the ball before they come down to the run, where the film shows it.
OUT = {"handball_jog_01": 52 / 30}


# A set shot played whole: from its first frame, the ball in both hands through the run-up, to its last,
# watching the ball.
WHOLE = ["set_shot_snap_01", "set_shot_snap_left_01"]


def dist(a, b):
    return math.dist(a, b)


def mid(a, b):
    return [(x + y) * 0.5 for x, y in zip(a, b)]


def kick(F, hz, seen=None):
    best = (0.0, None, 0)
    for limb in ("ball_l", "ball_r"):
        for i in range(1, len(F)):
            if F[i][limb][1] < 0.15:
                continue
            s = dist(F[i][limb], F[i - 1][limb]) * hz
            if s > best[0]:
                best = (s, limb, i)
    _, limb, c = best
    if seen is not None:
        c = round(seen * hz)
    start = 0
    for i in range(c, -1, -1):
        if dist(F[i]["hand_l"], F[i]["hand_r"]) <= HELD_GAP:
            start = i
            break
    p = F[c][limb]
    return c, limb, [p[0], p[1] + BALL_ON_BOOT, p[2]], start


def handball(F, hz, seen=None):
    gaps = [dist(f["hand_l"], f["hand_r"]) for f in F]
    c = min(range(len(F)), key=lambda i: gaps[i]) if seen is None else round(seen * hz)
    # The punching hand is the one moving faster into the ball.
    sp = {h: dist(F[c][h], F[c - 1][h]) * hz for h in ("hand_l", "hand_r")}
    limb = max(sp, key=sp.get)
    start = 0
    if seen is not None:
        while start < c and gaps[start] <= HELD_GAP:
            start += 1
        start = max(0, start - 1 - round(EASE_IN * hz))
    return c, limb, mid(F[c]["hand_l"], F[c]["hand_r"]), start


def mark(F, hz):
    mids = [mid(f["hand_l"], f["hand_r"])[1] for f in F]
    top = max(mids)
    pool = [i for i in range(len(F)) if mids[i] >= 0.8 * top]
    c = min(pool, key=lambda i: dist(F[i]["hand_l"], F[i]["hand_r"]))
    return c, "hand_l", mid(F[c]["hand_l"], F[c]["hand_r"]), 0


def main():
    # One or more bone dumps (comma-separated): player_mh.glb's, ball_clips.glb's, mark_turn_clips.glb's.
    src, out = sys.argv[1], sys.argv[2]
    data = {}
    for one in src.split(","):
        data.update(json.load(open(one)))
    balls = json.load(open(BALLS))
    filmed = json.load(open(FILMED))
    res = {}
    for name, kind in CLIPS.items():
        clip = data[name]
        F, hz = clip["frames"], clip["hz"]
        if kind == "kick":
            c, limb, at, s = kick(F, hz, SEEN.get(name))
            if name in SEEN:
                s = max(0, s - round(EASE_IN * hz))
        elif kind == "handball":
            c, limb, at, s = handball(F, hz, SEEN.get(name))
        else:
            c, limb, at, s = mark(F, hz)
        end = min(clip["len"], OUT.get(name, c / hz + FOLLOW))
        if name in WHOLE:
            s, end = 0, clip["len"]
        if name in balls:
            c, limb = round(balls[name]["from"] * hz), "hand_r"
            at, end = mid(F[c]["hand_l"], F[c]["hand_r"]), clip["len"]
        contact = c / hz
        if kind == "mark" and name in filmed:
            f, contact = filmed[name], SEEN[name]
            c, limb, end = round(contact * hz), f["hand"], clip["len"]
            k, u = divmod((contact - f["from"]) * f["hz"], 1.0)
            path = [a + (b - a) * u for a, b in zip(f["path"][int(k)], f["path"][int(k) + 1])]
            at = [F[c]["pelvis"][0] + path[0], path[1], F[c]["pelvis"][2] + path[2]]
        h0, h1 = F[s]["pelvis"], F[c]["pelvis"]
        secs = max((c - s) / hz, 1e-3)
        res[name] = {
            "kind": kind,
            "contact": round(contact, 3),
            "limb": limb,
            "at": [round(v, 3) for v in at],
            "start": round(s / hz, 3),
            "end": round(end, 3),
            "hips": [round(h1[0], 3), round(h1[2], 3)],
            "speed": round(math.dist((h0[0], h0[2]), (h1[0], h1[2])) / secs, 2),
        }
        if name in STILL:
            res[name]["still"] = STILL[name]
        print(name, res[name])
    with open(out, "w") as f:
        json.dump(res, f, indent=1, sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
