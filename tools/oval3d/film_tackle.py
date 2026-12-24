#!/usr/bin/env python3
"""Puts a tackle read off footage (the footage-to-anim skill) into the game: both men as one pair of clips.

  python tools/oval3d/film_tackle.py FILM.json NAME assets/oval3d/tackle_clips.glb assets/oval3d/tackle_pairs.json
      assets/oval3d/tackle_ball.json --contact KEY --knock KEY [--touch KEY] [--up-in S] [--tackler GETUP.json:WHO:START[:lie=S][:mirror]] [--tacklee ...]
      [--whole] [--last KEY] [--when TACKLE]

FILM.json is the skill's game_clip.py on the finished keys (each man's bone turns on the game's own skeleton, his
hips, the ball). --contact is the key their bodies meet at: the game's tackle lands there. --touch is
the first key with a hand on him (left out: the contact): from there on the two are placed as filmed. --knock is the
last key with the ball in his hands: there it comes out, where, how fast and turning how the film has it.
A film that stops with a man on the ground needs his get-up from another film, read the same way: WHO in GETUP.json
from START seconds in it, where he is nearest the way the first film leaves him. It is turned and moved onto him, and
what the two are apart, in place and in speed, is given back over EASE, and an arm or a leg that would go under the grass
on the way is lifted out of it. "lie=S" has him lie S seconds first, the join easing over the lying. With none, the pair ends where the film does and has no "up_s": it is for looking at, not for a
match. --whole: FILM.json already has both men up and running off, as he approved it, so nothing is added; they are up from
the key neither has his hips under UP_HIPS again, and the ball's own way to the end is kept too ("after" below).
--last KEY leaves out what comes after it. --when names the one tackle the pair may play for ("run_down_spill" if left out).
Writes NAME_tackler and NAME_tacklee into the .glb (its other clips are kept), NAME's entry into the first .json and the
filmed ball into the second (see BALL below). The two clips share an origin, a clock and
a length, the tackler starting at 0,0 and the run going along +z. The Root bone stays still: the
hips carry the travel. The .glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never git add it.
"""
import argparse
import json
import os
import re
import struct

import numpy as np

FPS = 30.0
EASE = 0.4          # s: from the film's last pose into the get-up
STANDS = 0.9        # of his full hip height: he is on his feet
UP_HIPS = 0.8       # m: running off, his hips stay over this (the lowest of a jog's stride is 0.81)
TAIL = 0.6          # s: at most this much of the films after both are up
# NAME's entry in the ball file. Held: "hz", "hand" and, key by key up to the knock, "off" (m) and "axis" (the way its
# long axis points), both against that hand. Knocked out: "out_s" (clip s), "out_at" (m), "out_vel" (m/s) and, key by key
# until it has bounced and rolls, "out_h" (m) and "out_axis", on the clips' own ground (y up, the run along +z).
# With --whole also "after": its place there in every key from the knock to the clip's end, [x, y, z] (m).
BALL = ("hz", "hand", "off", "axis", "out_s", "out_at", "out_vel", "out_h", "out_axis")
ROLLS = 0.2         # m: with its middle under this it rolls
BALL_R = 0.09       # m: as Oval3D draws it on the turf
G = 9.81
FLY = 8             # keys after the knock its speed is read over, fewer if it is on the turf sooner
SKIN = 0.01         # m: skin this far under the grass is let be on the way
LIMBS = [[b + s for b in x] for s in ("_l", "_r") for x in (("thigh", "calf", "foot"), ("upperarm", "lowerarm", "hand"))]
FIT = ["pelvis", "spine_03", "head"] + [b + s for b in ["upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball"] for s in ("_l", "_r")]
BODY = "assets/oval3d/player_mh.glb"


def load(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    m = struct.unpack("<I", b[20 + n:24 + n])[0]
    return json.loads(b[20:20 + n]), b[28 + n:28 + n + m]


def read(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    kind = np.dtype({5121: "u1", 5123: "<u2", 5126: "<f4"}[a["componentType"]])
    c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    step = v.get("byteStride", c * kind.itemsize)
    x = np.ndarray((a["count"], c), kind, b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (step, kind.itemsize)).astype(float)
    return x / np.iinfo(kind).max if a.get("normalized") else x


def mul(a, b):
    ax, ay, az, aw = np.moveaxis(np.asarray(a, float), -1, 0)
    bx, by, bz, bw = np.moveaxis(np.asarray(b, float), -1, 0)
    return np.stack([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz], -1)


def rot(q, v):
    q, v = np.asarray(q, float), np.asarray(v, float)
    t = 2 * np.cross(q[..., :3], v)
    return v + q[..., 3:] * t + np.cross(q[..., :3], t)


def inv(q):
    return np.asarray(q, float) * [-1, -1, -1, 1]


def about_up(a):
    return np.array([0, np.sin(a / 2), 0, np.cos(a / 2)])


def blend(a, b, w):
    """a to b by w, the short way round."""
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b)
    d = np.clip((a * b).sum(-1, keepdims=True), -1, 1)
    th = np.arccos(d)
    s = np.sin(th)
    flat = s < 1e-5
    s = np.where(flat, 1, s)
    q = np.where(flat, a + (b - a) * w, a * np.sin((1 - w) * th) / s + b * np.sin(w * th) / s)
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


class Skeleton:
    def __init__(self, path):
        self.j, self.b = load(path)
        nodes, ids = self.j["nodes"], self.j["skins"][0]["joints"]
        up = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        order = []

        def visit(i):
            if i in ids:
                order.append(i)
            for c in nodes[i].get("children", []):
                visit(c)
        for i in range(len(nodes)):
            if i not in up:
                visit(i)
        self.names = [nodes[i]["name"] for i in order]
        self.par, self.t, self.q = [], [], []
        for i in order:
            t, q = (np.array(nodes[i].get(k, d), float) for k, d in (("translation", [0, 0, 0]), ("rotation", [0, 0, 0, 1])))
            p = up.get(i)
            while p is not None and p not in ids:
                pt, pq = (np.array(nodes[p].get(k, d), float) for k, d in (("translation", [0, 0, 0]), ("rotation", [0, 0, 0, 1])))
                t, q, p = pt + rot(pq, t), mul(pq, q), up.get(p)
            self.par.append(self.names.index(nodes[p]["name"]) if p is not None else -1)
            self.t.append(t)
            self.q.append(q)
        self.rest = self.pose(np.array(self.q)[None], np.array(self.t[self.names.index("pelvis")])[None])[1][0]

    def pose(self, q, hip):
        """World places and turns (frames, bones) from each bone's turn against its parent and the hips' own place."""
        P, Q = np.zeros(q.shape[:2] + (3,)), np.zeros(q.shape)
        for i, n in enumerate(self.names):
            t = hip if n == "pelvis" else np.repeat(self.t[i][None], len(q), 0)
            if self.par[i] < 0:
                P[:, i], Q[:, i] = t, q[:, i]
            else:
                P[:, i] = P[:, self.par[i]] + rot(Q[:, self.par[i]], t)
                Q[:, i] = mul(Q[:, self.par[i]], q[:, i])
        return P, Q

    def local(self, Q):
        q = np.zeros(Q.shape)
        for i in range(len(self.names)):
            q[:, i] = Q[:, i] if self.par[i] < 0 else mul(inv(Q[:, self.par[i]]), Q[:, i])
        return q

    def at(self, b):
        return self.names.index(b)

    def skin(self):
        """Each bone's outermost skin, against that bone: {bone: places}. Read once."""
        if not hasattr(self, "_skin"):
            joints = self.j["skins"][0]["joints"]
            ib = read(self.j, self.b, self.j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4)
            some = {}
            for n in self.j["nodes"]:
                if "mesh" not in n or n.get("skin") != 0:
                    continue
                for pr in self.j["meshes"][n["mesh"]]["primitives"]:
                    v, b, w = (read(self.j, self.b, pr["attributes"][x]) for x in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
                    own = b[np.arange(len(b)), w.argmax(1)].astype(int)
                    for i in np.unique(own):
                        some.setdefault(i, []).append((np.c_[v[own == i], np.ones((own == i).sum())] @ ib[i])[:, :3])
            ways = np.random.default_rng(1).normal(size=(60, 3))
            self._skin = {}
            for i, v in some.items():
                v = np.concatenate(v)
                self._skin[self.at(self.j["nodes"][joints[i]]["name"])] = v[np.unique((v @ ways.T).argmax(0))]
        return self._skin

    def under(self, b):
        """The bones that hang on b, and b."""
        out = {self.at(b)}
        for i, p in enumerate(self.par):      # parents come first
            if p in out:
                out.add(i)
        return out


def film(sk, js, who):
    """A man of a FILM.json, key by key: world places and turns."""
    assert js["fps"] == FPS
    d = js["men"][who]
    q = np.repeat(np.array(sk.q)[None], js["frames"], 0)
    for i, n in enumerate(sk.names):
        if n in js["bones"]:
            q[:, i] = np.array(d["q"])[:, js["bones"].index(n)]
    return sk.pose(q / np.linalg.norm(q, axis=-1, keepdims=True), np.array(d["hip"]))


def turn_of(q):
    """A turn as an axis times its angle, the short way."""
    q = q * np.where(q[..., 3:] < 0, -1, 1)
    s = np.linalg.norm(q[..., :3], axis=-1, keepdims=True)
    return q[..., :3] * np.where(s > 1e-9, 2 * np.arctan2(s, q[..., 3:]) / np.maximum(s, 1e-9), 2)


def turn_by(v):
    a = np.linalg.norm(v, axis=-1, keepdims=True)
    return np.concatenate([v * np.where(a > 1e-9, np.sin(a / 2) / np.maximum(a, 1e-9), 0.5), np.cos(a / 2)], -1)


def mirror(sk, P, Q):
    other = [sk.names.index(n[:-2] + ("_r" if n.endswith("_l") else "_l")) if n[-2:] in ("_l", "_r") else i for i, n in enumerate(sk.names)]
    turn = mul(Q, inv(sk.rest)[None])[:, other] * [1, -1, -1, 1]      # each bone's turn from rest, seen in a mirror across x
    return P[:, other] * [-1, 1, 1], mul(turn, sk.rest[None])


def onto(a, b):
    """The turn about up and the move over the ground that lay places b on places a."""
    ca, cb = a.mean(0) * [1, 0, 1], b.mean(0) * [1, 0, 1]
    x, y = a - ca, b - cb
    th = np.arctan2((x[:, 0] * y[:, 2] - x[:, 2] * y[:, 0]).sum(), (x[:, 0] * y[:, 0] + x[:, 2] * y[:, 2]).sum())
    q = about_up(th)
    miss = np.sqrt((((rot(q, y) - x) ** 2).sum(1)).mean())
    return q, ca - rot(q, cb), miss


def pace(a, b, c, sub=np.subtract):
    """The step a key at a, the first or last of three, read at a itself rather than half a key off it."""
    return 1.5 * sub(b, a) - 0.5 * sub(c, b)


def bend(q1, q0):
    return turn_of(mul(q1, inv(q0)))


def deep(sk, P, Q, bones):
    """The skin on these bones in one pose, and how far under the grass its lowest point is."""
    v = np.concatenate([P[b] + rot(Q[b], sk.skin()[b]) for b in bones if b in sk.skin()])
    return v, max(0.0, -v[:, 1].min())


def off_the_grass(sk, P, Q, u, first, U, H):
    """The join, key by key (u: 0 to 1 over it), with no arm or leg further under the grass than the pose it comes from
    (first) and the get-up's own (U, H) have it: hip or shoulder, knee or elbow and ankle or wrist give as little as does it."""
    P, Q, most = P.copy(), Q.copy(), 0.0
    for limb in LIMBS:
        at = [sk.at(b) for b in limb]
        hang = [sk.under(b) for b in limb]
        part = [sorted(hang[0] - hang[1]), sorted(hang[1] - hang[2]), sorted(hang[2])]
        x = np.zeros(9)
        for k in range(1, len(u)):
            if u[k] >= 1:
                break
            got = [deep(sk, P[k], Q[k], b) for b in part]
            lets = [max(SKIN, (1 - u[k]) * deep(sk, first[0], first[1], b)[1] + u[k] * deep(sk, U[k], H[k], b)[1]) for b in part]
            if all(g[1] <= l for g, l in zip(got, lets)):
                x = np.zeros(9)
                continue
            most = max(most, max(g[1] - l for g, l in zip(got, lets)))
            hip, knee, foot = P[k][at]

            def put(x):
                a = turn_by(x[:3])
                b = mul(turn_by(x[3:6]), a)
                c = mul(turn_by(x[6:]), b)
                kn = hip + rot(a, knee - hip)
                fo = kn + rot(b, foot - knee)
                return (a, b, c), kn, fo, (hip + rot(a, got[0][0] - hip), kn + rot(b, got[1][0] - knee), fo + rot(c, got[2][0] - foot))

            def cost(x):
                turns, _, fo, skin = put(x)
                low = [20 * np.maximum(0, -l - v[:, 1]) for v, l in zip(skin, lets)]
                return np.concatenate(low + [0.1 * x, 0.1 * turn_of(turns[2]), 0.5 * (fo - foot)[[0, 2]]])
            r, damp = cost(x), 1e-3
            for _ in range(60):
                J = np.stack([(cost(x + 1e-5 * e) - r) / 1e-5 for e in np.eye(9)], 1)
                y = x - np.linalg.solve(J.T @ J + damp * np.eye(9), J.T @ r)
                r2 = cost(y)
                if r2 @ r2 < r @ r:
                    x, r, damp = y, r2, max(damp / 5, 1e-6)
                else:
                    damp *= 5
            turns, kn, fo, _ = put(x)
            new = P[k].copy()
            for g, about, to, q in zip(part, (hip, knee, foot), (hip, kn, fo), turns):
                new[g] = to + rot(q, P[k][g] - about)
                Q[k][g] = mul(q, Q[k][g])
            P[k] = new
    return P, Q, most


def one_way(ax):
    """The long axis key by key, the same end of the ball first all the way."""
    ax = ax.copy()
    for k in range(1, len(ax)):
        if ax[k] @ ax[k - 1] < 0:
            ax[k] *= -1
    return ax


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("film")
    ap.add_argument("name")
    ap.add_argument("glb")
    ap.add_argument("pairs")
    ap.add_argument("ball")
    ap.add_argument("--contact", type=float, required=True)
    ap.add_argument("--knock", type=float, required=True)
    ap.add_argument("--touch", type=float)
    ap.add_argument("--up-in", type=float, help="seconds of the match from the contact until both are up (left out: 1.5, Oval3DAnim.UP_IN)")
    ap.add_argument("--tackler", default="")
    ap.add_argument("--tacklee", default="")
    ap.add_argument("--people", default="T,C", help="the tackler's and the tackled man's letters in FILM.json")
    ap.add_argument("--whole", action="store_true", help="FILM.json has both get-ups in it")
    ap.add_argument("--last", type=int, help="the last key of FILM.json to use")
    ap.add_argument("--when", default="run_down_spill")
    a = ap.parse_args()
    if a.whole and (a.tackler or a.tacklee):
        ap.error("--whole: the get-ups are in the film, so no --tackler or --tacklee")
    here = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    sk = Skeleton(os.path.join(here, BODY))
    js = json.load(open(a.film))
    pel = sk.at("pelvis")
    men = {role: film(sk, js, who) for role, who in zip(("tackler", "tacklee"), a.people.split(","))}
    if a.last is not None:
        assert a.last < js["frames"], "the film has %d keys" % js["frames"]
        js["frames"] = a.last + 1
        men = {r: (P[:a.last + 1], Q[:a.last + 1]) for r, (P, Q) in men.items()}
    # The run along +z from the tackler's first step.
    run = men["tacklee"][0][int(a.knock), pel] - men["tacklee"][0][0, pel]
    R = about_up(-np.arctan2(run[0], run[2]))
    o = men["tackler"][0][0, pel] * [1, 0, 1]
    men = {r: (rot(R, P - o), mul(R, Q)) for r, (P, Q) in men.items()}
    ball = rot(R, np.array(js["ball"]["p"])[:js["frames"]] - o)
    axis = rot(R, np.array(js["ball"]["a"])[:js["frames"]])
    fit = [sk.at(b) for b in FIT]
    up = {}
    film_end = js["frames"] - 1
    for role in men:
        P, Q = men[role]
        if a.whole:
            low = np.nonzero(P[:, pel, 1] < UP_HIPS)[0]
            up[role] = int(low[-1]) + 1 if len(low) else 0
            assert up[role] < js["frames"], "%s is not up when the film ends" % role
            print("%s: up at %.2f s" % (role, up[role] / FPS))
            continue
        if not getattr(a, role):
            print("%s: NO GET-UP, he ends where the film leaves him, hips %.2f m up" % (role, P[-1, pel, 1]))
            continue
        spec = re.split(r":(?![/\\])", getattr(a, role))      # not at a drive letter
        lie = [float(s[4:]) for s in spec if s.startswith("lie=")]
        lie = int(round(lie[0] * FPS)) if lie else 0
        U, H = film(sk, json.load(open(spec[0])), spec[1])
        k0 = int(round(float(spec[2]) * FPS))
        U, H = U[k0:], H[k0:]
        if "mirror" in spec[3:]:
            U, H = mirror(sk, U, H)
        turn, move, miss = onto(P[-1][fit], U[0][fit])
        U, H = rot(turn, U) + move, mul(turn, H)
        # Lying: the get-up's first pose held; its own keys follow. The join eases over it all.
        U, H = (np.concatenate([np.repeat(x[:1], lie, 0), x]) for x in (U, H))
        n_e = EASE * FPS + lie
        u = np.clip(np.arange(len(U)) / n_e, 0, 1)
        h0, h1 = (1 - 3 * u ** 2 + 2 * u ** 3)[:, None], (n_e * (u - 2 * u ** 2 + u ** 3))[:, None]
        # What the film's last pose and speed are off the get-up's first, given back: each bone against its parent.
        ql, qf = sk.local(H), sk.local(Q[-3:])
        q = np.zeros(ql.shape)
        for i in range(len(sk.names)):
            off = bend(qf[2, i], ql[0, i])
            spd = -pace(*qf[::-1, i], bend) - pace(*ql[:3, i], bend)
            q[:, i] = mul(turn_by(off * h0 + spd * h1), ql[:, i])
        hip = U[:, pel] + (P[-1, pel] - U[0, pel]) * h0 + (-pace(*P[:-4:-1, pel]) - pace(*U[:3, pel])) * h1
        # Joined at the hips in the world, whatever the root does.
        root_t, root_q = sk.t[0], sk.q[0]
        q[:, 0] = root_q
        wo = bend(Q[-1, pel], H[0, pel])
        ws = -pace(*Q[:-4:-1, pel], bend) - pace(*H[:3, pel], bend)
        q[:, pel] = mul(inv(root_q), mul(turn_by(wo * h0 + ws * h1), H[:, pel]))
        U2, H2 = sk.pose(q, rot(inv(root_q), hip - root_t))
        U2, H2, sunk = off_the_grass(sk, U2, H2, u, (P[-1], Q[-1]), U, H)
        men[role] = (np.concatenate([P, U2[1:]]), np.concatenate([Q, H2[1:]]))
        y = men[role][0][:, pel, 1]
        stand = y[-1]
        low = np.nonzero(y[film_end:] < STANDS * stand)[0]
        up[role] = film_end + (low[-1] + 1 if len(low) else 0)
        print("%s: get-up %s from %s s after %.2f s lying, %.3f m from the film's last pose, lifted %.3f m out of the grass on the way, up at %.2f s, hips %.2f m"
              % (role, spec[0], spec[2], lie / FPS, miss, sunk, up[role] / FPS, stand))
    n = max(up.values()) + int(TAIL * FPS) + 1 if up and not a.whole else js["frames"]
    # Both up, it ends with the shorter film: he would stop dead in his stride, and the other walk into him.
    n = max(min([n] + [len(P) for P, _ in men.values()]), max(up.values()) + 1) if up else n
    for r, (P, Q) in men.items():
        # The first one up stands as his get-up leaves him until the other is up too.
        short = max(0, n - len(P))
        men[r] = (np.concatenate([P, np.repeat(P[-1:], short, 0)]), np.concatenate([Q, np.repeat(Q[-1:], short, 0)]))
    T = np.arange(n) / FPS

    # Into the file.
    nodes = sk.j["nodes"]
    joints = sk.j["skins"][0]["joints"]
    out = {"asset": {"generator": "film_tackle.py", "version": "2.0"}, "scene": 0, "animations": [], "accessors": [], "bufferViews": []}
    blob = bytearray()

    def put(v, typ, span=False):
        v = np.asarray(v, "<f4")
        out["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": v.nbytes})
        acc = {"bufferView": len(out["bufferViews"]) - 1, "componentType": 5126, "count": len(v), "type": typ}
        if span:
            acc["min"], acc["max"] = [float(v.min())], [float(v.max())]
        out["accessors"].append(acc)
        blob.extend(v.tobytes())
        return len(out["accessors"]) - 1

    skel_file = os.path.join(here, "assets/oval3d/ball_clips.glb")     # the bare skeleton, no body
    kj, kb = load(skel_file)
    nodes, joints = kj["nodes"], kj["skins"][0]["joints"]
    out["scenes"], out["nodes"] = kj["scenes"], [{k: v for k, v in x.items() if k != "mesh"} for x in nodes]
    skin = dict(kj["skins"][0])
    if "inverseBindMatrices" in skin:
        skin["inverseBindMatrices"] = put(read(kj, kb, skin["inverseBindMatrices"]), "MAT4")
    out["skins"] = [skin]
    byname = {nodes[i]["name"]: i for i in joints}
    keep = []
    if os.path.exists(a.glb):
        oj, ob = load(a.glb)
        keep = [x for x in oj["animations"] if not x["name"].startswith(a.name + "_")]
        for x in keep:
            sam = [{"input": put(read(oj, ob, s["input"]), "SCALAR", True), "interpolation": "LINEAR",
                    "output": put(read(oj, ob, s["output"]), oj["accessors"][s["output"]]["type"])} for s in x["samplers"]]
            out["animations"].append({"name": x["name"], "samplers": sam, "channels": [
                {"sampler": c["sampler"], "target": {"node": byname[oj["nodes"][c["target"]["node"]]["name"]], "path": c["target"]["path"]}} for c in x["channels"]]})
    entry = {}
    for role in ("tackler", "tacklee"):
        P, Q = (v[:n] for v in men[role])
        q = sk.local(Q)
        q[:, 0] = sk.q[0]
        q[:, pel] = mul(inv(sk.q[0]), Q[:, pel])
        hip = rot(inv(sk.q[0]), P[:, pel] - sk.t[0])
        for k in range(1, n):
            q[k] = np.where((q[k] * q[k - 1]).sum(-1, keepdims=True) < 0, -q[k], q[k])
        P2, _ = sk.pose(q, hip)
        err = np.abs(P2 - P)[:, 1:].max()      # all but the Root, which now stays still
        assert err < 1e-4, "the bones came out %.4f m off" % err
        ti = put(T, "SCALAR", True)
        an = {"name": "%s_%s" % (a.name, role), "samplers": [], "channels": []}
        for i, b in enumerate(sk.names):
            for path, v, typ in (("rotation", q[:, i], "VEC4"),) + ((("translation", hip, "VEC3"),) if b == "pelvis" else ()):
                an["samplers"].append({"input": ti, "interpolation": "LINEAR", "output": put(v, typ)})
                an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": byname[b], "path": path}})
        out["animations"].append(an)
        men[role] = (P, Q)

    def face(role, k):
        z = rot(mul(men[role][1][k, pel], inv(sk.rest[pel])), np.array([0, 0, 1.0]))
        return round(float(np.degrees(np.arctan2(z[0], z[2]))), 1)

    def spot(role, k):
        p = men[role][0][k, pel]
        return {"x": round(float(p[0]), 3), "z": round(float(p[2]), 3), "yaw_deg": face(role, k)}
    kn, hit = int(a.knock), int(a.contact)
    hips_c = men["tacklee"][0][hit, pel]
    touch = hit if a.touch is None else int(a.touch)
    entry = {"contact_s": round(hit / FPS, 3), "touch_s": round(touch / FPS, 3), "contact": {"x": round(float(ball[hit, 0]), 3), "z": round(float(ball[hit, 2]), 3)},
             "length_s": round((n - 1) / FPS, 3), "root_moves": {"tackler": False, "tacklee": False},
             "tackler": spot("tackler", 0), "tacklee": spot("tacklee", 0), "end": {r: spot(r, n - 1) for r in ("tackler", "tacklee")},
             "down_s": round(float(max(np.argmax(men[r][0][:, pel, 1] < 0.3) for r in men)) / FPS, 3),
             "approach": "behind", "when": a.when,
             "run": round(float(hips_c[2] - men["tacklee"][0][0, pel, 2]), 3)}
    if len(up) == 2:
        entry["up_s"] = round(max(up.values()) / FPS, 3)
        if a.up_in:
            entry["up_in"] = a.up_in
    # The ball against the hand that moves least under it, key by key to the knock.
    held = {}
    for h in ("hand_l", "hand_r"):
        p, q = men["tacklee"][0][:kn + 1, sk.at(h)], men["tacklee"][1][:kn + 1, sk.at(h)]
        off = rot(inv(q), ball[:kn + 1] - p)
        held[h] = (np.ptp(off, axis=0).max(), off, rot(inv(q), axis[:kn + 1]))
    h = min(held, key=lambda k: held[k][0])
    print("ball against each hand moves", {k: round(float(v[0]), 3) for k, v in held.items()}, "->", h)
    ax = one_way(held[h][2])
    balls = json.load(open(a.ball)) if os.path.exists(a.ball) else {}
    # Out of them: its speed off a fall under gravity over the first keys in the air, then its height and turn key by key.
    fly = min(FLY, int(np.argmax(ball[kn:, 1] < ROLLS)) - 1)
    t = np.arange(fly + 1)[:, None] / FPS
    p = ball[kn:kn + fly + 1] - ball[kn] + [0, G / 2, 0] * t * t
    vel = (t * p).sum(0) / (t * t).sum()
    print("ball out at %.2f s, %.1f m/s, its fall missed by %.3f m at most" % (kn / FPS, np.linalg.norm(vel), np.abs(p - t * vel).max()))
    end = int(np.nonzero(ball[:, 1] > ROLLS)[0].max()) + 2
    high = np.append(ball[kn:end, 1], BALL_R)
    way = one_way(axis[kn:end + 1])[:len(high)]
    way = np.vstack([way, way[-1:]])[:len(high)]
    print("then bounces and turns until %.2f s: heights" % ((kn + len(high) - 1) / FPS), np.round(high, 2).tolist())
    balls[a.name] = dict(zip(BALL, (FPS, h, np.round(held[h][1], 3).tolist(), np.round(ax, 3).tolist(), round(kn / FPS, 3),
                                    np.round(ball[kn], 3).tolist(), np.round(vel, 2).tolist(), np.round(high, 3).tolist(), np.round(way, 3).tolist())))
    if a.whole:
        balls[a.name]["after"] = np.round(ball[kn:], 3).tolist()
    pairs = json.load(open(a.pairs))
    pairs[a.name] = entry
    out["buffers"] = [{"byteLength": len(blob)}]
    blob += b"\0" * (-len(blob) % 4)
    txt = json.dumps(out, separators=(",", ":")).encode()
    txt += b" " * (-len(txt) % 4)
    with open(a.glb, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(txt) + len(blob)))
        f.write(struct.pack("<II", len(txt), 0x4E4F534A) + txt)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    with open(a.pairs, "w", newline="\n") as f:
        f.write(json.dumps(pairs, indent=1))
    with open(a.ball, "w", newline="\n") as f:
        f.write(json.dumps(balls, separators=(",", ":")) + "\n")
    print("%s: %d clips, %.2f s, contact %.2f, up %s, run %.2f m, %d kB" % (a.glb, len(out["animations"]), T[-1], entry["contact_s"], entry.get("up_s", "NEVER"), entry["run"], (len(txt) + len(blob)) // 1024))


if __name__ == "__main__":
    main()
