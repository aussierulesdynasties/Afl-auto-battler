"""The run with the ball: the game's own run (`carry`: legs, hips, trunk) with a real ball carrier's arms,
hands, fingers and level head, and where the ball sits in his hands.

    python tools/oval3d/gaits/carry_hold.py CLIP.glb BALL.npz assets/oval3d/carry_clips.glb assets/oval3d/carry_ball.json

CLIP.glb holds drop_punt_run_01: the run-in of a real running drop punt, solved from footage onto this
skeleton with the footage-to-anim skill. BALL.npz is the ball in the same solve: B (n, 4, 4; its long axis
is the third column) at t seconds. Its first moment is the grip: every finger on the ball.

That player is about to kick, so there the ball is low and rocks. Where men carry it and how it moves comes
from two men filmed running with it (MEN, on this skeleton already): on average 15 to 18 cm above the hips,
its front end up, forearms and hands near level, swaying across the chest once a stride. PLACE to ELBOW put
the footage's grip there. A football is round about its long axis, so each hand slides round it (SLIDE) with
its fingers still exactly on it. The game's run looks at the grass (20 degrees down, the footage 1): its neck
and head are tipped up by the difference. Nothing is keyed.

CLIP, BALL and the output clip are on the MetaHuman skeleton: private files (docs/EPIC_ASSETS.md).
Publish with tools/epic_assets.sh publish "why" assets/oval3d/carry_clips.glb. Needs numpy and scipy.
"""
import json
import struct
import sys

import numpy as np
from scipy.spatial.transform import Rotation as Ro, Slerp

BASE = "assets/oval3d/player_mh.glb"       # the game's run with the ball
RIG = "assets/oval3d/sprint_clips.glb"     # a clip file of the same skeleton, for its nodes
CLIP = "drop_punt_run_01"
MEN = ("run_with_ball_01", "run_with_ball_03")
STRIDES = 4         # strides in the game's loop
FPS = 30.0
PLACE = (-0.07, 0.15, -0.03)      # m from the footage's: across, up, ahead
TIP, TURN = 30.0, 7.5             # degrees the ball's front end goes up, and the ball turns to his left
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

    def world(self, t, over=None):
        out = {}

        def go(i):
            if i in out:
                return out[i]
            m = (over or {}).get(self.names[i])
            m = self.loc(i, t) if m is None else m
            out[i] = m if self.up[i] < 0 else go(self.up[i]) @ m
            return out[i]

        return {n: go(i) for i, n in enumerate(self.names)}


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


def beat(t, y, period=None):
    """The once-a-stride wave in y (n, k) as complex numbers (size and moment), and the stride's length."""
    best = None
    for p in [period] if period else np.arange(0.45, 1.05, 0.005):
        a = np.stack([np.ones_like(t), t, np.cos(2 * np.pi * t / p), np.sin(2 * np.pi * t / p)], 1)
        x, *_ = np.linalg.lstsq(a, y, rcond=None)
        miss = ((a @ x - y) ** 2).sum()
        if best is None or miss < best[0]:
            best = miss, x[2] - 1j * x[3], p
    return best[1], best[2]


def sway(base, t):
    """How the ball moves against a running man's chest, (n, 3) metres at t in the game's run: the mean of
    MEN's once-a-stride sway, in time with the left foot."""
    waves = []
    for name in MEN:
        c = Clip(BASE, name)
        k = np.arange(0, c.len, 1 / FPS)
        w = c.world(k)
        mid = sum(w[b][:, :3, 3] for b in ("hand_l", "hand_r", "middle_01_l", "middle_01_r")) / 4
        foot, stride = beat(k, w["foot_l"][:, 1:2, 3])
        ball, _ = beat(k, (inv(w["spine_03"]) @ np.c_[mid, np.ones(len(k))][:, :, None])[:, :3, 0], stride)
        waves.append(ball / (foot / abs(foot)))
        print("%s: stride %.2f s, ball sways %s cm (across, up, ahead)" % (name, stride, np.round(abs(ball) * 100, 1)))
    k = np.arange(0, base.len, 1 / FPS)
    foot, stride = beat(k, base.world(k)["foot_l"][:, 1:2, 3], base.len / STRIDES)
    wave = np.mean(waves, 0) * (foot / abs(foot))
    return (wave[None] * np.exp(2j * np.pi * t / stride)[:, None]).real


def hold(clip, ball, base, t, move, x=None):
    """The footage's arms (local), carrying the ball where running men carry it, and the ball."""
    x = x or dict(place=PLACE, tip=TIP, turn=TURN, slide=SLIDE, elbow=ELBOW)
    zero = np.zeros(1)
    same = lambda m: np.repeat(m, len(t), 0)
    names = [b for b in clip.names if b and b[-2:] in ("_l", "_r") and any(a in b for a in ARM)]
    loc = {b: same(clip.loc(clip.at[b], zero)) for b in names}
    film = clip.world(zero)
    w = base.world(t, loc)
    level = Ro.from_matrix(w["spine_03"][:, :3, :3]).mean().inv().as_matrix()   # the world as his chest has it
    held = same(inv(film["spine_03"]) @ ball[:1])
    held[:, :3, 3] += level @ x["place"] + move
    held[:, :3, :3] = level @ Ro.from_euler("YX", [x["turn"], -x["tip"]], degrees=True).as_matrix() @ level.T @ held[:, :3, :3]
    b = w["spine_03"] @ held
    for s in "lr":
        slide = np.eye(4)
        slide[:3, :3] = Ro.from_euler("Z", x["slide"][s], degrees=True).as_matrix()
        reach(loc, w["clavicle_" + s], s, b @ slide @ same(inv(ball[:1]) @ film["hand_" + s]), x["elbow"][s])
    return loc, b


def pitch(m):
    """How far above level a bone's face (its z axis) points, degrees, on average."""
    return np.degrees(np.arcsin(m[:, 1, 2] / np.linalg.norm(m[:, :3, 2], axis=1))).mean()


def eyes_up(base, clip, t, loc):
    """Neck and head as high as the footage's, on average; their own movement in the run stays."""
    film = clip.world(np.arange(0, 0.667, 1 / FPS))   # her run, before she looks down to kick
    for bone in ("neck_01", "head"):
        w = base.world(t, loc)
        up = pitch(film[bone]) - pitch(w[bone])
        m = w[bone].copy()
        m[:, :3, :3] = Ro.from_euler("X", -up, degrees=True).as_matrix() @ m[:, :3, :3]
        loc[bone] = inv(w[base.names[base.up[base.at[bone]]]]) @ m
        print("%s tipped up %.0f degrees" % (bone, up))


def write(path, base, t, tt, loc):
    """One animation, `carry`, on RIG's skeleton."""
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
    clock = put(t, "SCALAR", min=[float(t[0])], max=[float(t[-1])])
    an = dict(name="carry", channels=[], samplers=[])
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
    j["animations"] = [an]
    out.extend(b"\0" * (-len(out) % 4))
    j["buffers"] = [dict(byteLength=len(out))]
    x = json.dumps(j, separators=(",", ":")).encode()
    x += b" " * (-len(x) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(x) + len(out)) + struct.pack("<II", len(x), 0x4E4F534A)
                           + x + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def main(src, ball, glb, seats):
    clip, base, k = Clip(src, CLIP), Clip(BASE, "carry"), np.load(ball)
    t = np.arange(int(round(base.len * FPS)) + 1) / FPS
    tt = np.where(t >= base.len - 1e-6, 0, t)
    loc, b = hold(clip, k["B"], base, tt, sway(base, tt))
    eyes_up(base, clip, tt, loc)
    write(glb, base, t, tt, loc)
    w = Clip(glb, "carry").world(t)
    out = {"hz": FPS}
    for s in "lr":
        m = inv(w["hand_" + s]) @ b
        out[s] = [[round(float(v), 4) for v in (*r[:3, 3], *r[:3, 2])] for r in m]
    open(seats, "w", newline="\n").write(json.dumps(out, separators=(",", ":")) + "\n")
    h, d = np.linalg.norm(w["hand_l"][:, :3, 3] - w["hand_r"][:, :3, 3], axis=1), b[:, :3, 3] - w["pelvis"][:, :3, 3]
    print("hands %.1f to %.1f cm apart; ball %.0f to %.0f cm ahead of the hips, %.0f to %.0f cm above them; ends meet within %.3f mm" % (
        h.min() * 100, h.max() * 100, d[:, 2].min() * 100, d[:, 2].max() * 100, d[:, 1].min() * 100, d[:, 1].max() * 100,
        max(np.abs(m[-1, :3, 3] - m[0, :3, 3]).max() for m in w.values()) * 1000))


if __name__ == "__main__":
    main(*sys.argv[1:5])
