#!/usr/bin/env python3
"""The centre-bounce ruck contest read off footage (the footage-to-anim skill), as MatchMotion's two moves.

  python tools/oval3d/gaits/bake_ruck_pair.py PAIR.json OUT.json
  godot --headless --path . --script tools/oval3d/gaits/bake_ruck_pair.gd -- OUT.json

PAIR.json is the skill's game_clip.py on the finished keys: T wins the tap (ruck_contest_win_01), M loses it (ruck_contest_loss_01). The filmed
frames are kept as they are. The film opens with both on the run, so each gets the end of a bought standing start (JOINS)
in front of them, its joints eased onto the first filmed frame, a boot that is down in the start staying where it is until
it lifts (STEPS). LEAD is what the throw's hang leaves before the tap: both set off as the ball leaves the umpire's hand.
The film ends as the winner touches down, still dropping: he goes on as the loser does from the same moment of the same
film (LAND), his boots where they came down and his arms coming down to the stand's. What is still moving when either man's frames end swings on to a rest (RUN_OUT).
OUT.json holds each clip in place and its ground path [ahead, right, yaw_left]. Both paths are measured from the ball's
spot at the tap, ahead being the winner's run: two men sent off together from that spot are placed as filmed.
Private like the clips (docs/EPIC_ASSETS.md).
"""
import json
import struct
import sys

import numpy as np

FPS = 30.0
TAP = 32            # the filmed frame the ball is on his palm
LEAD = 10           # frames of the start put in front: LEAD + TAP is 1.4 s (MatchDirector.THROWUP_HANG)
SMOOTH = 9          # frames: the path smoothed over about one step
EASE = 8            # frames over which the start's joints turn onto the filmed pose
# man -> (his move, the start, its frame that meets his first filmed one)
JOINS = {"T": ("ruck_contest_win_01", "start_run_r45", 15), "M": ("ruck_contest_loss_01", "start_jog_r45", 16)}
# Which frames of the start each boot goes over to its filmed place in: while it is off the grass.
STEPS = {"T": {"l": (6, 10), "r": (0, 5)}, "M": {"l": (2, 10), "r": (5, 10)}}
LAND = 34           # the loser's filmed frame with his boots down and his hips dropping, as the winner's are at the end
RUN_OUT = 6         # frames in which what still moves at a man's last frame comes to rest
CLEAR = 0.04        # m a boot is carried over the grass at the middle of a step
SETTLE = 12         # frames at the end over which the path is brought under the stand's own hips (no jump into it)
STAND = (0.0, 0.025)   # m the stand holds the hips off his spot, to his left and ahead
BODY = "assets/oval3d/player_mh.glb"
STARTS = "assets/oval3d/moves_clips.glb"
STOOD = ("assets/oval3d/mobility_clips.glb", "idle")    # what the match blends him into afterwards
STARTS_PATH = "assets/oval3d/moves_clips.moves.json"


def load(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def read(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
    return np.frombuffer(b, "<f4", a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c).astype(float)


def mul(a, b):
    a, b = np.asarray(a, float), np.asarray(b, float)
    v, u = a[..., :3], b[..., :3]
    w, x = a[..., 3:], b[..., 3:]
    return np.concatenate([w * u + x * v + np.cross(v, u), w * x - (v * u).sum(-1, keepdims=True)], -1)


def inv(q):
    return np.asarray(q, float) * [-1, -1, -1, 1]


def rot(q, v):
    q, v = np.asarray(q, float), np.asarray(v, float)
    t = 2 * np.cross(q[..., :3], v)
    return v + q[..., 3:] * t + np.cross(q[..., :3], t)


def about_up(a):
    a = np.asarray(a, float)
    return np.stack([0 * a, np.sin(a / 2), 0 * a, np.cos(a / 2)], -1)


def part(q, w):
    """w of the turn q, the short way round."""
    q = q if q[3] >= 0 else -q
    a = np.arccos(np.clip(q[3], -1, 1))
    return np.array([0, 0, 0, 1.0]) if a < 1e-6 else np.append(q[:3] / np.sin(a) * np.sin(a * w), np.cos(a * w))


def between(a, b):
    """The least turn that takes direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    q = np.append(np.cross(a, b), 1 + a @ b)
    return q / np.linalg.norm(q)


def smooth(v):
    h = SMOOTH // 2
    return np.array([v[np.clip(np.arange(i - h, i + h + 1), 0, len(v) - 1)].mean(0) for i in range(len(v))])


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    film = json.load(open(sys.argv[1]))
    bones = film["bones"]
    pel = bones.index("pelvis")
    j, _ = load(BODY)
    node = {n.get("name"): n for n in j["nodes"]}
    up = {j["nodes"][c]["name"]: n["name"] for n in j["nodes"] for c in n.get("children", []) if "name" in n}
    # What the pelvis hangs from, at rest.
    base_t, base_q, b = np.zeros(3), np.array([0, 0, 0, 1.0]), up["pelvis"]
    while b:
        t, q = np.array(node[b].get("translation", [0, 0, 0]), float), np.array(node[b].get("rotation", [0, 0, 0, 1]), float)
        base_t, base_q, b = t + rot(q, base_t), mul(q, base_q), up.get(b)
    side = np.array(node["thigh_r"]["translation"], float) - np.array(node["thigh_l"]["translation"], float)

    def facing(q):          # the way hips of world turn q face, rotation.y
        r = rot(q, side)
        return np.arctan2(r[..., 2], -r[..., 0])

    at_rest = {b_: np.array(node[b_].get("translation", [0, 0, 0]), float) for b_ in bones}

    def leg(q, at, w, s):
        """One frame's hip, knee, ankle and toe joints on side s, and the world turns of thigh, calf and foot."""
        p, t, ps, ts = at, w, [], []
        for b_ in ("thigh_" + s, "calf_" + s, "foot_" + s, "ball_" + s):
            p, t = p + rot(t, at_rest[b_]), mul(t, q[bones.index(b_)])
            ps.append(p), ts.append(t)
        return np.array(ps), np.array(ts)

    def step(q, at, w, s, ankle, foot):
        """Turns the leg on side s of one frame so his ankle is there, his foot turned so; the knee keeps its plane."""
        (hip, knee, was, _), (thigh, calf, _, _) = leg(q, at, w, s)
        a, b_, was_far = np.linalg.norm(knee - hip), np.linalg.norm(was - knee), np.linalg.norm(was - hip)
        far = min(np.linalg.norm(ankle - hip), (a + b_) * 0.999)
        bend = lambda c: np.arccos(np.clip((a * a + b_ * b_ - c * c) / (2 * a * b_), -1, 1))
        axis = np.cross(hip - knee, was - knee)
        turn = (bend(far) - bend(min(was_far, a + b_))) / 2
        calf = mul(np.append(axis / np.linalg.norm(axis) * np.sin(turn), np.cos(turn)), calf)
        swing = between(knee + rot(calf, at_rest["foot_" + s]) - hip, ankle - hip)
        thigh, calf = mul(swing, thigh), mul(swing, calf)
        q[bones.index("thigh_" + s)] = mul(inv(w), thigh)
        q[bones.index("calf_" + s)] = mul(inv(thigh), calf)
        q[bones.index("foot_" + s)] = mul(inv(calf), foot)

    sj, sb = load(STARTS)
    paths = json.load(open(STARTS_PATH))

    def start(name, last):
        a = next(x for x in sj["animations"] if x["name"] == name)
        ks = np.arange(last - LEAD, last + 1)
        q, hip = np.zeros((len(ks), len(bones), 4)), None
        q[..., 3] = 1
        for n, b_ in enumerate(bones):
            q[:, n] = node[b_].get("rotation", [0, 0, 0, 1])
        for c in a["channels"]:
            who, what = sj["nodes"][c["target"]["node"]].get("name"), c["target"]["path"]
            v = read(sj, sb, a["samplers"][c["sampler"]]["output"]) if what in ("rotation", "translation") else None
            if what == "rotation" and who in bones:
                q[:, bones.index(who)] = v[np.minimum(ks, len(v) - 1)]
            elif what == "translation" and who == "pelvis":
                hip = v[np.minimum(ks, len(v) - 1)]
        p = np.array(paths[name]["path"])[ks]
        node_q = about_up(p[:, 2])
        at = np.stack([-p[:, 1], 0 * p[:, 0], p[:, 0]], 1) + rot(node_q, base_t + rot(base_q, hip))
        return q, at, mul(node_q, mul(base_q, q[:, pel]))

    def land(q, at, w):
        """The winner's landing carried on past the film as the loser's goes on from LAND."""
        m = film["men"]["M"]
        mq, mat = np.array(m["q"], float)[LAND:], base_t + rot(base_q, np.array(m["hip"], float)[LAND:])
        mw = mul(base_q, mq[:, pel])
        n = len(mq) - 1
        fall = (at[-1, 1] - at[-2, 1]) / (mat[0, 1] - (base_t + rot(base_q, np.array(m["hip"][LAND - 1], float)))[1])
        legs = {s: leg(q[-1], at[-1], w[-1], s) for s in "lr"}
        q2, at2, w2 = np.repeat(q[-1:], n, 0), np.repeat(at[-1:], n, 0), np.repeat(w[-1:], n, 0)
        go, a0, a1 = (at[-1] - at[-2]) * [1, 0, 1], facing(mw[0]), facing(w[-1])
        for k in range(n):
            # His run on dies away as the drop does.
            at2[k] += go * sum((1 - i / n) ** 2 for i in range(1, k + 2)) + [0, fall * (mat[k + 1, 1] - mat[0, 1]), 0]
            tilt = mul(mul(about_up(a1 - a0), mul(mw[k + 1], inv(mw[0]))), about_up(a0 - a1))
            w2[k] = mul(tilt, w[-1])
            for i in range(len(bones)):
                q2[k, i] = mul(q[-1, i], mul(inv(mq[0, i]), mq[k + 1, i]))
            for s in "lr":
                q2[k, bones.index("ball_" + s)] = q[-1, bones.index("ball_" + s)]
                q2[k, [bones.index(b_ + s) for b_ in ("thigh_", "calf_")]] = q[-1, [bones.index(b_ + s) for b_ in ("thigh_", "calf_")]]
                step(q2[k], at2[k], w2[k], s, legs[s][0][2], legs[s][1][2])
        print("  landing: %d frames of the loser's, %.2f times as deep, hips down to %.2f m" % (n, fall, at2[:, 1].min()))
        return np.concatenate([q, q2]), np.concatenate([at, at2]), np.concatenate([w, w2])

    gj, gb = load(STOOD[0])
    a_, stood = next(x for x in gj["animations"] if x["name"] == STOOD[1]), {}
    for c in a_["channels"]:
        if c["target"]["path"] == "rotation":
            stood[gj["nodes"][c["target"]["node"]].get("name")] = read(gj, gb, a_["samplers"][c["sampler"]]["output"])[0]

    def lower(q, last):
        """From filmed frame `last` on his arms swing on as they were going and come down to the stand's; his back and head
        go from the loser's landing to the stand's."""
        n = len(q) - 1 - last
        for i, b_ in enumerate(bones):
            if b_ == "pelvis" or b_[:-2] in ("thigh", "calf", "foot", "ball"):
                continue
            turn, back = mul(inv(q[last - 1, i]), q[last, i]), b_.startswith(("spine", "neck", "head"))
            for k in range(1, n + 1):
                go = q[last + k, i] if back else mul(q[last, i], part(turn, sum((1 - x / RUN_OUT) ** 2 for x in range(1, min(k, RUN_OUT) + 1))))
                u = k / n
                q[last + k, i] = mul(go, part(mul(inv(go), stood[b_]), u * u * (3 - 2 * u)))
        return q

    def run_out(q, at, w):
        legs = {s: leg(q[-1], at[-1], w[-1], s) for s in "lr"}
        go, spin = at[-1] - at[-2], mul(w[-1], inv(w[-2]))
        turn = [mul(inv(q[-2, i]), q[-1, i]) for i in range(len(bones))]
        q2, at2, w2 = np.repeat(q[-1:], RUN_OUT, 0), np.repeat(at[-1:], RUN_OUT, 0), np.repeat(w[-1:], RUN_OUT, 0)
        for k in range(RUN_OUT):
            far = sum((1 - i / RUN_OUT) ** 2 for i in range(1, k + 2))
            at2[k], w2[k] = at[-1] + go * far, mul(part(spin, far), w[-1])
            for i, b_ in enumerate(bones):
                if b_[:-2] not in ("thigh", "calf", "foot", "ball"):
                    q2[k, i] = mul(q[-1, i], part(turn[i], far))
            for s in "lr":
                step(q2[k], at2[k], w2[k], s, legs[s][0][2], legs[s][1][2])
        return np.concatenate([q, q2]), np.concatenate([at, at2]), np.concatenate([w, w2])

    ball = np.array(film["ball"]["p"])[TAP]
    spot = ball * [1, 0, 1]
    men = {}
    for who, (move, name, last) in JOINS.items():
        fq = np.array(film["men"][who]["q"], float).transpose(0, 1, 2)
        fat = base_t + rot(base_q, np.array(film["men"][who]["hip"], float))
        fw = mul(base_q, fq[:, pel])
        q, at, w = start(name, last)
        # Turned and moved so its run goes on into the filmed one.
        run_f, run_s = fat[3] - fat[0], at[-1] - at[-3]
        turn = np.arctan2(run_f[0], run_f[2]) - np.arctan2(run_s[0], run_s[2])
        at, w = rot(about_up(turn), at), mul(about_up(turn), w)
        # What is left at the join is eased out of the start alone.
        e = np.clip((np.arange(LEAD + 1) - (LEAD - EASE)) / EASE, 0, 1)
        e = e * e * (3 - 2 * e)
        gap = fat[0] - at[-1]
        at = at + gap * [1, 0, 1]
        src = {s: [leg(q[k], at[k], w[k], s) for k in range(LEAD + 1)] for s in "lr"}
        at = at + (gap * [0, 1, 0]) * e[:, None]
        dw = mul(fw[0], inv(w[-1]))
        out = np.array(q)
        for k in range(LEAD + 1):
            w[k] = mul(part(dw, e[k]), w[k])
            for n in range(len(bones)):
                out[k, n] = mul(q[k, n], part(mul(inv(q[-1, n]), fq[0, n]), e[k]))
        for s, (a, b) in STEPS[who].items():
            on = [leg(fq[k], fat[k], fw[k], s) for k in (0, 1)]
            off, dq = on[0][0][2] - src[s][-1][0][2], mul(on[0][1][2], inv(src[s][-1][1][2]))
            # Still off the grass at the join: he comes into the film at the film's own speed.
            v = ((on[1][0][2] - on[0][0][2]) - (src[s][-1][0][2] - src[s][-2][0][2])) * (b - a) * (b == LEAD)
            for k in range(LEAD):
                u = np.clip((k - a) / (b - a), 0, 1)
                u3 = u * u * (3 - 2 * u)
                ankle = src[s][k][0][2] + off * u3 + v * (u ** 3 - u ** 2)
                foot = mul(part(dq, u3), src[s][k][1][2])
                # His toe no lower than in the start, and clear of the grass.
                low = src[s][k][0][3][1] - (ankle + rot(foot, at_rest["ball_" + s]))[1]
                step(out[k], at[k], w[k], s, ankle + [0, max(0, low) + CLEAR * np.sin(np.pi * u) ** 2, 0], foot)
            print("  %s boot: %.0f cm from the start's to the film's, over frames %d to %d" % (s, 100 * np.linalg.norm(off), a, b))
        print("%s: %s frame %d; pose off by %.0f deg a joint on average, %.0f at most, hips %.0f; pace %.1f into %.1f m/s" % (
            move, name, last, *(lambda a: (a.mean(), a.max()))(np.degrees([2 * np.arccos(min(1, abs(float((q[-1, n] * fq[0, n]).sum())))) for n in range(len(bones)) if n != pel])),
            np.degrees(2 * np.arccos(min(1, abs(dw[3])))), np.linalg.norm(run_s[[0, 2]]) * FPS / 2, np.linalg.norm(run_f[[0, 2]]) * FPS / 3))
        if who == "T":
            fq, fat, fw = land(fq, fat, fw)
        fq, fat, fw = run_out(fq, fat, fw)
        if who == "T":
            fq = lower(fq, len(film["men"]["T"]["q"]) - 1)
        men[who] = [move, np.concatenate([out[:LEAD], fq]), np.concatenate([at[:LEAD], fat]), np.concatenate([w[:LEAD], fw])]

    run = spot - men["T"][2][0]
    y0 = np.arctan2(run[0], run[2])
    ahead, right = np.array([np.sin(y0), 0, np.cos(y0)]), np.array([-np.cos(y0), 0, np.sin(y0)])
    res = {"fps": FPS, "bones": bones, "clips": {}, "moves": {}}
    for move, q, at, w in men.values():
        n = len(q)
        flat = smooth(at * [1, 0, 1])
        yaw = smooth(np.unwrap(facing(w)))
        # The last of the path comes under him as the stand has it; the man himself is where he was.
        rest = at[-1] * [1, 0, 1] - rot(about_up(yaw[-1]), np.array([STAND[0], 0, STAND[1]]))
        u = np.clip((np.arange(n) - (n - 1 - SETTLE)) / SETTLE, 0, 1)
        flat = flat + (rest - flat[-1]) * (u * u * (3 - 2 * u))[:, None]
        back = about_up(-yaw)
        hip = rot(inv(base_q), rot(back, at - flat) - base_t)
        q[:, pel] = mul(inv(base_q), mul(back, w))
        for k in range(1, n):
            q[k] *= np.where((q[k] * q[k - 1]).sum(-1, keepdims=True) < 0, -1, 1)
        res["clips"][move] = {"q": q.round(6).tolist(), "hip": hip.round(5).tolist()}
        d = flat - spot
        yaw = yaw - y0
        yaw -= 2 * np.pi * np.round(yaw[0] / (2 * np.pi))
        res["moves"][move] = {"fps": FPS, "tap": round((LEAD + TAP) / FPS, 4), "tap_h": round(float(ball[1]), 3), "lead": round(LEAD / FPS, 4),
                              "path": np.stack([d @ ahead, d @ right, yaw], 1).round(4).tolist()}
        v = np.linalg.norm(np.diff(flat, axis=0), axis=1) * FPS
        print("%s: %d frames, starts %.2f m from the ball, pace %s, turned %s" % (move, n, np.linalg.norm(d[0]), v[::5].round(1), np.degrees(yaw[::6]).round()))
    json.dump(res, open(sys.argv[2], "w"))


if __name__ == "__main__":
    main()
