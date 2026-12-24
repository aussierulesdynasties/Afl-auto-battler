"""The run with the ball: the bought run's legs, hips and trunk with a real ball carrier's arms, hands and
fingers, his head carried as filmed carriers carry it, and where the ball sits in his hands.

    python tools/oval3d/gaits/carry_hold.py CLIP.glb BALL.npz assets/oval3d/carry_clips.glb assets/oval3d/carry_ball.json

It makes two clips: `carry` on MoCap Online's jog (mobility_clips.glb) and `carry_fast` on its sprint
(sprint_clips.glb), so a man runs on the same legs with the ball as without it. Build it again whenever
either of those files changes.

CLIP.glb holds drop_punt_run_01: the run-in of a real running drop punt, solved from footage onto this
skeleton with the footage-to-anim skill. BALL.npz is the ball in the same solve: B (n, 4, 4; its long axis
is the third column) at t seconds. Its first moment is the grip: every finger on the ball.

That player is about to kick, so there the ball is low and rocks. Where a man running with it holds the
ball, which way it points and how it swings come from two men filmed running with it, measured straight off
the film (AT, AXIS, SWING). A football is round about its long axis, so each hand slides round it (SLIDE)
with its fingers still exactly on it. The bought runs hold the head straight up over the shoulders with the
face tipped up; both filmed men push the head out in front and look level or a little down. NECK and FACE are
the second man's, who leans as the bought jog does. Nothing is keyed.

All of it is on the MetaHuman skeleton: private files (docs/EPIC_ASSETS.md).
Publish with tools/epic_assets.sh publish "why" assets/oval3d/carry_clips.glb. Needs numpy and scipy.
"""
import json
import struct
import sys

import numpy as np
from scipy.spatial.transform import Rotation as Ro, Slerp

RUNS = {"carry": ("assets/oval3d/mobility_clips.glb", "jog"), "carry_fast": ("assets/oval3d/sprint_clips.glb", "sprint")}
RIG = "assets/oval3d/sprint_clips.glb"     # a clip file of the same skeleton, for its nodes
CLIP = "drop_punt_run_01"
FPS = 60.0
# Off the film, on his trunk: from between his shoulders to his left, up (the line up from between his
# hips) and ahead. AT and SWING are in trunk lengths, hips to shoulders. SWING is once a stride: its share
# in time with his left foot furthest in front of his right, and its share a quarter stride later.
AT = (0.03, -0.49, 0.51)
AXIS = (-0.14, 0.80, 0.58)     # the ball's front end
SWING = ((0.05, -0.01, -0.01), (-0.10, 0.10, 0.03))
NECK = 23.0     # degrees his neck leans forward of how it stands on the skeleton at rest
FACE = -10.0    # degrees his face points up
SLIDE = {"l": 34.0, "r": -2.0}    # degrees each hand slides round the ball
ELBOW = {"l": -23.0, "r": 10.0}   # degrees each elbow swings about the line from shoulder to wrist
ARM = ("clavicle", "arm", "hand", "thumb", "index", "middle", "ring", "pinky")
KIND = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}
inv = np.linalg.inv


def load(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def read(j, blob, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    n = KIND[a["type"]]
    return np.frombuffer(blob, "<f4", a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)


class Clip:
    """A clip on the skeleton: loc() a bone's own pose, world() every bone's, at the times asked."""

    def __init__(self, path, name):
        j, blob = load(path)
        nodes = j["nodes"]
        self.names = [n.get("name") for n in nodes]
        self.at = {n: i for i, n in enumerate(self.names)}
        self.up = [-1] * len(nodes)
        for i, n in enumerate(nodes):
            for c in n.get("children", []):
                self.up[c] = i
        self.t0 = [np.array(n.get("translation", [0, 0, 0]), float) for n in nodes]
        self.q0 = [np.array(n.get("rotation", [0, 0, 0, 1]), float) for n in nodes]
        self.s0 = [np.array(n.get("scale", [1, 1, 1]), float) for n in nodes]
        a = next(x for x in j["animations"] if x["name"] == name)
        self.tr, self.ro, self.len = {}, {}, 0.0
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            t = read(j, blob, s["input"]).ravel().astype(float)
            self.len = max(self.len, t[-1])
            into = {"translation": self.tr, "rotation": self.ro}.get(c["target"]["path"])
            if into is not None:
                into[c["target"]["node"]] = (t, read(j, blob, s["output"]).astype(float))

    def loc(self, i, t):
        if i in self.ro and len(self.ro[i][0]) > 1:
            k, q = self.ro[i]
            turn = Slerp(k, Ro.from_quat(q))(np.clip(t, k[0], k[-1])).as_matrix()
        else:
            q = self.ro[i][1][0] if i in self.ro else self.q0[i]
            turn = np.repeat(Ro.from_quat(q).as_matrix()[None], len(t), 0)
        m = np.zeros((len(t), 4, 4))
        m[:, 3, 3] = 1
        m[:, :3, :3] = turn * self.s0[i]
        m[:, :3, 3] = self.t0[i]
        if i in self.tr:
            k, v = self.tr[i]
            m[:, :3, 3] = np.stack([np.interp(t, k, v[:, a]) for a in range(3)], 1)
        return m

    def world(self, t, given=None):
        out = {}

        def go(i):
            if i in out:
                return out[i]
            m = (given or {}).get(self.names[i])
            m = self.loc(i, t) if m is None else m
            out[i] = m if self.up[i] < 0 else go(self.up[i]) @ m
            return out[i]

        return {n: go(i) for i, n in enumerate(self.names)}

    def over(self, bone):
        """The bone this one hangs off."""
        return self.names[self.up[self.at[bone]]]

    def rest(self):
        """Every bone's place as the skeleton stands at rest."""
        still = Clip.__new__(Clip)
        still.__dict__.update(self.__dict__, tr={}, ro={})
        return still.world(np.zeros(1))


def swing(v, u):
    """The shortest turn taking direction v to u."""
    v, u = v / np.linalg.norm(v), u / np.linalg.norm(u)
    ax = np.cross(v, u)
    s = np.linalg.norm(ax)
    return (Ro.from_rotvec(ax / s * np.arctan2(s, v @ u)) if s > 1e-9 else Ro.identity()).as_matrix()


def reach(loc, clav, side, goal, elbow=0.0):
    """Turn one arm's upper arm, forearm and hand (loc, in place) so the hand is at goal (n, 4, 4)."""
    up, low, hand = [loc[b + side] for b in ("upperarm_", "lowerarm_", "hand_")]
    u = clav @ up
    for i in range(len(u)):
        e = u[i] @ low[i]
        p, k, h, g = u[i, :3, 3].copy(), e[:3, 3], (e @ hand[i])[:3, 3], goal[i, :3, 3]
        a, c = np.linalg.norm(k - p), np.linalg.norm(h - k)
        d = min(np.linalg.norm(g - p), (a + c) * 0.995)
        x = (g - p) / np.linalg.norm(g - p)
        y = (k - p) - ((k - p) @ x) * x
        y = Ro.from_rotvec(x * np.radians(elbow)).apply(y / np.linalg.norm(y))
        along = (a * a + d * d - c * c) / (2 * d)
        k2 = p + x * along + y * np.sqrt(max(a * a - along * along, 0))
        un = u[i].copy()
        un[:3, :3] = Ro.from_rotvec(x * np.radians(elbow)).as_matrix() @ un[:3, :3]
        un[:3, :3] = swing((un @ low[i])[:3, 3] - p, k2 - p) @ un[:3, :3]
        en = un @ low[i]
        en[:3, :3] = swing((en @ hand[i])[:3, 3] - k2, p + x * d - k2) @ en[:3, :3]
        up[i, :3, :3] = clav[i, :3, :3].T @ un[:3, :3]
        low[i, :3, :3] = un[:3, :3].T @ en[:3, :3]
        hand[i, :3, :3] = en[:3, :3].T @ goal[i, :3, :3]


def norm(v):
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def trunk(w):
    """His trunk's frames (n, 4, 4: his left, up, ahead, and between the shoulders) and its length."""
    at = lambda b: w[b][:, :3, 3]
    mid, hips = (at("upperarm_l") + at("upperarm_r")) / 2, (at("thigh_l") + at("thigh_r")) / 2
    up = norm(mid - hips)
    left = at("upperarm_l") - at("upperarm_r")
    left = norm(left - (left * up).sum(1, keepdims=True) * up)
    m = np.repeat(np.eye(4)[None], len(mid), 0)
    m[:, :3, :3] = np.stack([left, up, np.cross(left, up)], 2)
    m[:, :3, 3] = mid
    return m, np.linalg.norm(mid - hips, axis=1).mean()


def stride(w, frame):
    """How far round his stride he is at each step of a loop that holds one: 0 = his left foot furthest ahead."""
    n = len(frame)
    apart = ((w["foot_l"] - w["foot_r"])[:, :3, 3] * frame[:, :3, 2]).sum(1)
    turn = 2 * np.pi * np.arange(n) / n
    return turn - np.angle((apart * np.exp(1j * turn)).sum())


def pitch(m, deg):
    """The turn m (n, 4, 4) with its front dipped by deg."""
    m = m.copy()
    m[:, :3, :3] = Ro.from_euler("x", deg, degrees=True).as_matrix() @ m[:, :3, :3]
    return m


def head(base, w, loc):
    """His neck and head (local) as filmed carriers have them, still going with the run's own bob."""
    rest = base.rest()
    lean = lambda x: np.degrees(np.arctan2(*(x["head"] - x["neck_01"])[:, [2, 1], 3].mean(0)))
    front = rest["head"][0, :3, :3].T @ [0.0, 0.0, 1.0]
    face = np.degrees(np.arcsin((w["head"][:, :3, :3] @ front)[:, 1])).mean()
    neck = pitch(w["neck_01"], lean(rest) + NECK - lean(w))
    loc["neck_01"] = inv(w[base.over("neck_01")]) @ neck
    top = pitch(w["head"], face - FACE)
    top[:, :3, 3] = (neck @ inv(w["neck_01"]) @ w["head"])[:, :3, 3]
    loc["head"] = inv(neck) @ top


def hold(clip, ball, base, t):
    """The footage's arms (local), carrying the ball where running men carry it, and the ball."""
    zero = np.zeros(1)
    same = lambda m: np.repeat(m, len(t), 0)
    names = [b for b in clip.names if b and b[-2:] in ("_l", "_r") and any(a in b for a in ARM)]
    loc = {b: same(clip.loc(clip.at[b], zero)) for b in names}
    film = clip.world(zero)
    w = base.world(t, loc)
    head(base, w, loc)
    frame, long = trunk(w)
    turn = stride(w, frame)[:, None]
    b = frame.copy()
    place = long * (np.array(AT) + np.cos(turn) * SWING[0] + np.sin(turn) * SWING[1])
    b[:, :3, 3] += np.einsum("nij,nj->ni", frame[:, :3, :3], place)
    grip = trunk(film)[0][0, :3, :3].T @ ball[0, :3, :3]    # the ball as she holds it, on her trunk
    grip[:, :] = swing(grip[:, 2] * np.sign(grip[2, 2]), np.array(AXIS)) @ grip
    b[:, :3, :3] = frame[:, :3, :3] @ grip
    for s in "lr":
        slide = np.eye(4)
        slide[:3, :3] = Ro.from_euler("Z", SLIDE[s], degrees=True).as_matrix()
        reach(loc, w["clavicle_" + s], s, b @ slide @ same(inv(ball[:1]) @ film["hand_" + s]), ELBOW[s])
    return loc, b


def write(path, clips):
    """The clips, {name: (run, key times, the run's times, arms)}, on RIG's skeleton."""
    j, blob = load(RIG)
    skins = [read(j, blob, k["inverseBindMatrices"]) for k in j.get("skins", [])]
    out = bytearray()
    j.update(animations=[], bufferViews=[], accessors=[])

    def put(a, kind, **more):
        a = np.asarray(a, "<f4")
        j["bufferViews"].append(dict(buffer=0, byteOffset=len(out), byteLength=a.nbytes))
        out.extend(a.tobytes())
        j["accessors"].append(dict(bufferView=len(j["bufferViews"]) - 1, componentType=5126, count=len(a), type=kind, **more))
        return len(j["accessors"]) - 1

    for k, m in zip(j.get("skins", []), skins):
        k["inverseBindMatrices"] = put(m, "MAT4")
    for name, (base, t, tt, loc) in clips.items():
        clock = put(t, "SCALAR", min=[float(t[0])], max=[float(t[-1])])
        an = dict(name=name, channels=[], samplers=[])
        for i, nd in enumerate(j["nodes"]):
            b = nd.get("name")
            k = base.at.get(b)
            if k is None or not (k in base.ro or k in base.tr or b in loc):
                continue
            m = loc[b] if b in loc else base.loc(k, tt)
            q = Ro.from_matrix(m[:, :3, :3] / np.linalg.norm(m[:, :3, :3], axis=1, keepdims=True)).as_quat()
            for f in range(1, len(q)):
                if q[f] @ q[f - 1] < 0:
                    q[f] = -q[f]
            for what, v, kind in (("translation", m[:, :3, 3], "VEC3"), ("rotation", q, "VEC4")):
                an["samplers"].append(dict(input=clock, output=put(v, kind), interpolation="LINEAR"))
                an["channels"].append(dict(sampler=len(an["samplers"]) - 1, target=dict(node=i, path=what)))
        j["animations"].append(an)
    out.extend(b"\0" * (-len(out) % 4))
    j["buffers"] = [dict(byteLength=len(out))]
    x = json.dumps(j, separators=(",", ":")).encode()
    x += b" " * (-len(x) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(x) + len(out)) + struct.pack("<II", len(x), 0x4E4F534A)
                           + x + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def main(src, ball, glb, seats):
    clip, k, made, held = Clip(src, CLIP), np.load(ball), {}, {}
    for name, (path, run) in RUNS.items():
        base = Clip(path, run)
        n = int(round(base.len * FPS))
        t = np.arange(n + 1) / FPS
        loc, b = hold(clip, k["B"], base, t[:-1])
        round_ = lambda m: np.concatenate([m, m[:1]])      # the loop's last moment is its first
        made[name] = base, t * base.len / t[-1], np.r_[t[:-1], 0.0], {x: round_(m) for x, m in loc.items()}
        held[name] = round_(b)
    write(glb, made)
    place = {"l": [], "r": []}
    for name, (_, t, _, _) in made.items():
        w, b = Clip(glb, name).world(t), held[name]
        for s in "lr":
            place[s].append((inv(w["hand_" + s]) @ b)[:, :3, 1:])
        d = b[:, :3, 3] - w["pelvis"][:, :3, 3]
        print("%s: %.2f s; ball %.0f to %.0f cm ahead of the hips, %.0f to %.0f cm above them; ends meet within %.3f mm" % (
            name, t[-1], d[:, 2].min() * 100, d[:, 2].max() * 100, d[:, 1].min() * 100, d[:, 1].max() * 100,
            max(np.abs(m[-1, :3, 3] - m[0, :3, 3]).max() for m in w.values()) * 1000))
    out = {}
    for s in "lr":
        m = np.concatenate(place[s])
        mean = m.mean(0)
        print("%s hand: the ball stays put in it within %.2f mm" % (s, np.linalg.norm(m[:, :, 2] - mean[:, 2], axis=1).max() * 1000))
        out[s] = [round(float(v), 4) for v in (*mean[:, 2], *norm(mean[:, 1]))]
    open(seats, "w", newline="\n").write(json.dumps(out) + "\n")


if __name__ == "__main__":
    main(*sys.argv[1:5])
