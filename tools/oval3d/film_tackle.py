#!/usr/bin/env python3
"""Puts a tackle read off footage (the footage-to-anim skill) into the game: both men as one pair of clips.

  python tools/oval3d/film_tackle.py FILM.json NAME assets/oval3d/tackle_clips.glb assets/oval3d/tackle_pairs.json
      assets/oval3d/tackle_ball.json --contact KEY --knock KEY [--tackler FILE:CLIP:START[:mirror]] [--tacklee ...]

FILM.json is the skill's game_clip.py on the finished keys (each man's bone turns on the game's own skeleton, his
hips, the ball). --contact is the key their bodies meet at: the game's tackle lands there. --knock is the last key with
the ball in his hands: there it comes out, where, how fast and turning how the film has it.
A film that stops with a man on the ground needs his get-up from a clip of the game's own: from START seconds in it,
where that clip is nearest the way the film leaves him; it is turned and moved onto him and eases in over EASE. With
none, the pair ends where the film does and has no "up_s": it is for looking at, not for a match.
Writes NAME_tackler and NAME_tacklee into the .glb (its other clips are kept), NAME's entry into the first .json and the
filmed ball into the second (see BALL below). The two clips share an origin, a clock and
a length, the tackler starting at 0,0 and the run going along +z. The Root bone stays still: the
hips carry the travel. The .glb is on the MetaHuman skeleton: publish it with tools/epic_assets.sh, never git add it.
"""
import argparse
import json
import os
import struct

import numpy as np

FPS = 30.0
EASE = 0.4          # s: from the film's last pose into the get-up
STANDS = 0.9        # of his full hip height: he is on his feet
TAIL = 0.6          # s: they stand on after both are up
# NAME's entry in the ball file. Held: "hz", "hand" and, key by key up to the knock, "off" (m) and "axis" (the way its
# long axis points), both against that hand. Knocked out: "out_s" (clip s), "out_at" (m), "out_vel" (m/s) and "out_spin"
# (rad/s about that axis, right-handed), on the clips' own ground (y up, the run along +z) at the pace it was filmed at.
BALL = ("hz", "hand", "off", "axis", "out_s", "out_at", "out_vel", "out_spin")
G = 9.81
FLY = 8             # keys after the knock its speed and spin are read over (it must still be in the air)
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
    assert a["componentType"] == 5126 and "byteStride" not in v
    c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    return np.frombuffer(b, "<f4", a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c).astype(float)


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


def clip(sk, path, name, start):
    """A clip of the game from `start` on, key by key at FPS: world places and turns."""
    j, b = load(path)
    a = [x for x in j["animations"] if x["name"] == name][0]
    ch = {(j["nodes"][c["target"]["node"]]["name"], c["target"]["path"]): a["samplers"][c["sampler"]] for c in a["channels"]}
    end = max(read(j, b, s["input"])[-1, 0] for s in ch.values())
    tt = start + np.arange(int((end - start) * FPS + 1e-6) + 1) / FPS
    q = np.repeat(np.array(sk.q)[None], len(tt), 0)
    hip = np.repeat(sk.t[sk.at("pelvis")][None], len(tt), 0)
    for i, n in enumerate(sk.names):
        if (n, "rotation") in ch:
            s = ch[(n, "rotation")]
            t, v = read(j, b, s["input"])[:, 0], read(j, b, s["output"])
            k = np.clip(np.searchsorted(t, tt, "right") - 1, 0, max(len(t) - 2, 0))
            w = np.clip((tt - t[k]) / np.maximum(t[np.minimum(k + 1, len(t) - 1)] - t[k], 1e-9), 0, 1)[:, None]
            q[:, i] = blend(v[k], v[np.minimum(k + 1, len(t) - 1)], w)
    s = ch[("pelvis", "translation")]
    t, v = read(j, b, s["input"])[:, 0], read(j, b, s["output"])
    hip = np.stack([np.interp(tt, t, v[:, k]) for k in range(3)], 1)
    for path_ in ("rotation", "translation"):
        s = ch.get(("Root", path_))
        assert s is None or np.ptp(read(j, b, s["output"]), axis=0).max() < 1e-3, "the get-up's Root moves"
    return sk.pose(q, hip)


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


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("film")
    ap.add_argument("name")
    ap.add_argument("glb")
    ap.add_argument("pairs")
    ap.add_argument("ball")
    ap.add_argument("--contact", type=float, required=True)
    ap.add_argument("--knock", type=float, required=True)
    ap.add_argument("--tackler", default="")
    ap.add_argument("--tacklee", default="")
    ap.add_argument("--people", default="T,C", help="the tackler's and the tackled man's letters in FILM.json")
    a = ap.parse_args()
    here = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    sk = Skeleton(os.path.join(here, BODY))
    js = json.load(open(a.film))
    assert js["fps"] == FPS
    pel = sk.at("pelvis")
    men = {}
    for role, who in zip(("tackler", "tacklee"), a.people.split(",")):
        d = js["men"][who]
        q = np.repeat(np.array(sk.q)[None], js["frames"], 0)
        for i, n in enumerate(sk.names):
            if n in js["bones"]:
                q[:, i] = np.array(d["q"])[:, js["bones"].index(n)]
        men[role] = sk.pose(q, np.array(d["hip"]))
    # The run along +z from the tackler's first step.
    run = men["tacklee"][0][int(a.knock), pel] - men["tacklee"][0][0, pel]
    R = about_up(-np.arctan2(run[0], run[2]))
    o = men["tackler"][0][0, pel] * [1, 0, 1]
    men = {r: (rot(R, P - o), mul(R, Q)) for r, (P, Q) in men.items()}
    ball = rot(R, np.array(js["ball"]["p"]) - o)
    axis = rot(R, np.array(js["ball"]["a"]))
    fit = [sk.at(b) for b in FIT]
    up = {}
    film_end = js["frames"] - 1
    for role in men:
        P, Q = men[role]
        if not getattr(a, role):
            print("%s: NO GET-UP, he ends where the film leaves him, hips %.2f m up" % (role, P[-1, pel, 1]))
            continue
        spec = getattr(a, role).split(":")
        U, H = clip(sk, os.path.join(here, "assets/oval3d", spec[0]), spec[1], float(spec[2]))
        if "mirror" in spec[3:]:
            U, H = mirror(sk, U, H)
        turn, move, miss = onto(P[-1][fit], U[0][fit])
        U, H = rot(turn, U) + move, mul(turn, H)
        # What the film's last pose is off the get-up's first, given back over EASE: each bone against its parent.
        w = np.clip(np.arange(len(U)) / (EASE * FPS), 0, 1)
        w = (w * w * (3 - 2 * w))
        ql, qf = sk.local(H), sk.local(Q[-1:])[0]
        off = mul(qf, inv(ql[0]))
        ident = np.broadcast_to([0, 0, 0, 1.0], off.shape)
        q = np.stack([mul(blend(off, ident, w[k]), ql[k]) for k in range(len(U))])
        hip = U[:, pel] + (P[-1, pel] - U[0, pel]) * (1 - w)[:, None]
        # Joined at the hips in the world, whatever the root does.
        root_t, root_q = sk.t[0], sk.q[0]
        q[:, 0] = root_q
        qp = blend(np.broadcast_to(Q[-1, pel], (len(U), 4)).copy(), H[:, pel], w[:, None])
        q[:, pel] = mul(inv(root_q), qp)
        U2, H2 = sk.pose(q, rot(inv(root_q), hip - root_t))
        men[role] = (np.concatenate([P, U2[1:]]), np.concatenate([Q, H2[1:]]))
        y = men[role][0][:, pel, 1]
        stand = y[-1]
        low = np.nonzero(y[film_end:] < STANDS * stand)[0]
        up[role] = film_end + (low[-1] + 1 if len(low) else 0)
        print("%s: get-up %s from %s s, %.3f m from the film's last pose, up at %.2f s, hips %.2f m" % (role, spec[1], spec[2], miss, up[role] / FPS, stand))
    n = max(up.values()) + int(TAIL * FPS) + 1 if up else js["frames"]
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
    entry = {"contact_s": round(hit / FPS, 3), "contact": {"x": round(float(ball[hit, 0]), 3), "z": round(float(ball[hit, 2]), 3)},
             "length_s": round((n - 1) / FPS, 3), "root_moves": {"tackler": False, "tacklee": False},
             "tackler": spot("tackler", 0), "tacklee": spot("tacklee", 0), "end": {r: spot(r, n - 1) for r in ("tackler", "tacklee")},
             "down_s": round(float(max(np.argmax(men[r][0][:, pel, 1] < 0.3) for r in men)) / FPS, 3),
             "approach": "behind", "when": "run_down_spill",
             "run": round(float(hips_c[2] - men["tacklee"][0][0, pel, 2]), 3)}
    if len(up) == 2:
        entry["up_s"] = round(max(up.values()) / FPS, 3)
    # The ball against the hand that moves least under it, key by key to the knock.
    held = {}
    for h in ("hand_l", "hand_r"):
        p, q = men["tacklee"][0][:kn + 1, sk.at(h)], men["tacklee"][1][:kn + 1, sk.at(h)]
        off = rot(inv(q), ball[:kn + 1] - p)
        held[h] = (np.ptp(off, axis=0).max(), off, rot(inv(q), axis[:kn + 1]))
    h = min(held, key=lambda k: held[k][0])
    print("ball against each hand moves", {k: round(float(v[0]), 3) for k, v in held.items()}, "->", h)
    ax = held[h][2]
    for k in range(1, len(ax)):
        if ax[k] @ ax[k - 1] < 0:
            ax[k] *= -1
    balls = json.load(open(a.ball)) if os.path.exists(a.ball) else {}
    # Out of them: its speed off a fall under gravity, its turn off its long axis, over the first keys in the air.
    t = np.arange(FLY + 1)[:, None] / FPS
    p = ball[kn:kn + FLY + 1] - ball[kn] + [0, G / 2, 0] * t * t
    vel = (t * p).sum(0) / (t * t).sum()
    print("ball out at %.2f s, %.1f m/s, its fall missed by %.3f m at most" % (kn / FPS, np.linalg.norm(vel), np.abs(p - t * vel).max()))
    turn = np.zeros(3)
    for k in range(kn, kn + FLY):
        b = axis[k + 1] * (1 if axis[k + 1] @ axis[k] >= 0 else -1)
        x = np.cross(axis[k], b)
        turn += x / max(np.linalg.norm(x), 1e-9) * np.arctan2(np.linalg.norm(x), axis[k] @ b) * FPS / FLY
    balls[a.name] = dict(zip(BALL, (FPS, h, np.round(held[h][1], 3).tolist(), np.round(ax, 3).tolist(), round(kn / FPS, 3),
                                    np.round(ball[kn], 3).tolist(), np.round(vel, 2).tolist(), np.round(turn, 2).tolist())))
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
