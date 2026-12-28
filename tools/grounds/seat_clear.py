"""Takes the seats of a ground out of its walls and off each other (assets/grounds/<slug>/seats_seat_*.bin).

    python tools/grounds/seat_clear.py [--write] [--even] slug ...          (numpy, trimesh and embreex)

A seat is in a wall when any edge of its shell comes within GAP of a face of the model beside or behind it, or an edge of the
model (a rail, a post) runs through its shell. (Until 24 Dec 2026 the shell was read SKIN smaller all round, so a seat flush with
a wall, or up to 15 mm into it, passed: 301 at the SCG. The game draws two faces in one plane as whichever wins, so the wall cut
those seats' pans to a point.) A shell kept with the legs (leg_tmpl.bin: Engie's black one) counts. It moves clear by the
least it takes: forward up to SLIDE, along its row up to NUDGE. Where that does not free every seat of a row (from aisle to
aisle), the whole row slides forward together, up to ROW_SLIDE, if every seat stays on its step, under its headroom and off
the row in front; if not, the seats still in the wall are left out, and so are the one or two that would be left standing on
their own, in their row or against the wall where a back row was. Seats that stand wholly inside a wall, with only an edge or their pedestal out of it, go too: no seat round them
can see them. Where two blocks of seats run through each other, or a seat was laid twice, the seat of the shorter run goes.
--even: rows laid piece by piece, with two seats run together at every join, are laid again with one spacing from end to
end (never closer than the row's own ordinary spacing).
What stands under a moved or dropped seat goes with it: a pedestal in the model (mesh seat_posts, 4 points each) or a leg
in legs_seat_*.bin. A pedestal that has no seat at all is shut. For the Gabba run gabba/seat_legs.py after this. A changed model needs an import and light/bake.py.
"""
import glob
import json
import os
import re
import struct
import sys

import numpy as np
import trimesh
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SLIDE, SIDE, JAM, HEADROOM = 0.18, 0.06, 0.36, 2.0
SKIN, NUDGE, ROW_SLIDE, FEW, JOIN = 0.015, 0.04, 0.26, 2, 0.46
GAP, BACK = 0.01, 0.75          # clear air round a seat; a back row has less than one row's depth between it and its wall


def pieces(folder):
    """the walls a ground keeps in files beside its model (GroundModels.PARTS: the SCG's boxes, tiers and roofs)"""
    src = open(os.path.join(ROOT, "scripts", "ui", "match", "GroundModels.gd"), encoding="utf8").read()
    slug = os.path.basename(os.path.normpath(folder))
    own = re.search(r'\n\t"%s": \[\{"mesh"(.*?)\}\]' % slug, src, re.S)
    names = re.findall(r'"([^"]+\.bin)"', own.group(1)) if own else []
    return [np.fromfile(folder + n, "<f4").reshape(-1, 3, 9)[:, :, :3] for n in names if "rails" not in n]


def scene(folder, L):
    """the model for rays, and its own edges that pass near a seat (BARS)"""
    tri = pieces(folder)
    for f in sorted(glob.glob(folder + "*.glb")):
        if "backdrop" in f or "surround" in f:
            continue
        s = trimesh.load(f)
        for n in s.graph.nodes_geometry:
            m, k = s.graph[n]
            if k != "seat_posts":
                tri.append(trimesh.transform_points(s.geometry[k].vertices, m)[s.geometry[k].faces])
    tri = np.vstack(tri).astype("f4")
    sc = rtcs.EmbreeScene()
    TriangleMesh(sc, tri)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]).round(3)
    d = e[:, 0] - e[:, 1]
    turn = d[np.arange(len(d)), (d != 0).argmax(1)] > 0
    e[turn] = e[turn][:, ::-1]
    e = np.unique(e.reshape(-1, 6), axis=0).reshape(-1, 2, 3).astype(float)
    n = np.linalg.norm(e[:, 1] - e[:, 0], axis=1)
    e, u = e[n > 0.01], ((e[:, 1] - e[:, 0]) / np.maximum(n, 0.01)[:, None])[n > 0.01]
    box = trimesh.creation.box((1.2, 1.5, 1.2)).triangles + (0, 0.5, 0)
    near_ = np.zeros(len(e), bool)
    near_[[k for k, _ in through(box, L, np.stack([e[:, 0] - u, e[:, 1] + u], 1), False)]] = True
    BARS[:] = [e[near_]]
    return sc


BARS = []


def through(shell, L, e, all_=True):
    """pairs (edge, seat): the edges e that pass through a face of the shell (triangles, in a seat's own directions) of the
    seats L. all_: every seat on the way, not only the first"""
    if not len(e) or not len(L):
        return []
    T = np.einsum("nij,tvj->ntvi", L[:, :, :3].astype(float), shell) + L[:, None, None, :, 3]
    sc = rtcs.EmbreeScene()
    TriangleMesh(sc, T.reshape(-1, 3, 3).astype("f4"))
    k, a, b, out = np.arange(len(e)), e[:, 0], e[:, 1], []
    while len(k):
        n = np.linalg.norm(b - a, axis=1)
        k, a, b, n = [x[n > 1e-3] for x in (k, a, b, n)]
        if not len(k):
            break
        u = (b - a) / n[:, None]
        r = sc.run(a.astype("f4"), u.astype("f4"), query="INTERSECT", output=True)
        h = (r["primID"] >= 0) & (r["tfar"] < n)
        out += zip(k[h].tolist(), (r["primID"][h] // len(shell)).tolist())
        if not all_:
            break
        k, a, b = k[h], (a + u * (r["tfar"] + 0.004)[:, None])[h], b[h]
    return out


def skin(t):
    """points of a shell, GAP outside themselves along the row and front to back, SKIN inside themselves in height (a seat
    may rest on something)"""
    d = t - 0.5 * (t.min((0, 1)) + t.max((0, 1)))
    d[:, :, 1] -= np.sign(d[:, :, 1]) * np.minimum(np.abs(d[:, :, 1]), SKIN)
    d[:, :, (0, 2)] += np.sign(d[:, :, (0, 2)]) * GAP
    return d + 0.5 * (t.min((0, 1)) + t.max((0, 1)))


def lines(v, s):
    """the edges of a seat's shell (not of its pedestal) as skin() has it, and two lines across its pan"""
    low = s["pan"] - 0.1 if v[:, 1].min() < 0.2 else -9
    e = {tuple(sorted((tuple(t[i]), tuple(t[(i + 1) % 3])))) for t in v.reshape(-1, 3, 3).round(4) for i in range(3)}
    e = np.array(sorted(x for x in e if x[0] != x[1] and min(x[0][1], x[1][1]) > low))
    e = skin(e)
    if s["pan"] > 0.8:              # a shell with no pan of its own (Engie's)
        return e
    y, x, zf, zb = s["pan"] + 0.03, s["half"] + GAP, s["zf"] + 0.03 * -s["front"], s["zb"] + 0.12 * s["front"]
    return np.vstack([e, [[(-x, y, zf), (x, y, zb)], [(x, y, zf), (-x, y, zb)]]])


def shape(v):
    """a seat's points: height of the back, which way along z is the front, z of the back's top and of the front edge,
    half the back's width, how deep the whole seat is, how high the pan is"""
    hi = v[:, 1].max()
    top = v[v[:, 1] > hi - 0.12]
    back = np.sign(top[:, 2].mean() - v[:, 2].mean()) or 1
    zb, zf = back * (back * top[:, 2]).max(), -back * (-back * v[:, 2]).max()
    pan = v[np.abs(v[:, 2] - zf) < 0.12, 1].max()
    return dict(hi=hi, front=-back, zb=zb, zf=zf, half=np.abs(top[:, 0]).max() * 0.95, deep=np.ptp(v[:, 2]), pan=pan,
                mid=(v[:, 0].mean(), 0.0, v[:, 2].mean()))


def at(L, x, y, z):
    return np.einsum("nij,j->ni", L[:, :, :3], np.array((x, y, z), float)) + L[:, :, 3]


def hit(sc, a, b):
    """how far short of b a line from a stops (0 when nothing is in its way)"""
    u = (b - a).astype("f4")
    n = np.linalg.norm(u, axis=1)
    r = sc.run(a.astype("f4"), (u / n[:, None]).astype("f4"), query="DISTANCE")
    return np.where(r < n, n - r, 0.0)


def behind(sc, L, s):
    """how deep the back is in something, from over the front edge of the pan: a back may be right inside a wall"""
    y = s["hi"] - 0.06
    return np.max([hit(sc, at(L, x, y, s["zf"]), at(L, x, y, s["zb"])) for x in (-s["half"], 0, s["half"])], axis=0)


def beside(sc, L, s):
    """how deep the seat is in something from the side, just over the pan"""
    y, z = s["pan"] + 0.04, 0.6 * s["zf"] + 0.4 * s["zb"]
    return np.max([hit(sc, at(L, 0, y, z), at(L, x, y, z)) for x in (-s["half"], s["half"])], axis=0)


def inside(sc, L, s):
    """is any part of the seat's shell in something?"""
    if not len(L):
        return np.zeros(0, bool)
    out = (behind(sc, L, s) > 0) | (beside(sc, L, s) > SIDE)
    for a, b in s["lines"]:
        w = np.where(~out)[0]
        if len(w):
            out[w] = hit(sc, at(L[w], *a), at(L[w], *b)) > 0
    w = np.where(~out)[0]
    for t in s["shell"] if len(w) else []:
        lo, hi = L[w][:, :, 3].min(0) - 1.5, L[w][:, :, 3].max(0) + 1.5
        e = BARS[0][((BARS[0].max(1) > lo) & (BARS[0].min(1) < hi)).all(1)]
        out[w[[q for _, q in through(t, L[w], e)]]] = True
    return out


def drop(sc, L, s):
    """from the front of the pan down to what is under it"""
    a = at(L, 0, s["pan"] + 0.1, s["zf"] - 0.1 * s["front"])
    r = sc.run(a.astype("f4"), np.tile(np.array([0, -1, 0], "f4"), (len(a), 1)), query="DISTANCE")
    return np.where(r < 5, r, 9.0)


def ruled(sc, L, s):
    """no floor under it, or something lower than HEADROOM over that floor (the two measures of seat_rule.gd)"""
    p = at(L, *s["mid"])
    down = sc.run((p + (0, 0.25, 0)).astype("f4"), np.tile(np.array([0, -1, 0], "f4"), (len(p), 1)), query="DISTANCE") - 0.25
    foot = p - np.c_[0 * down, np.minimum(down, 6) - 0.05, 0 * down]
    up = sc.run(foot.astype("f4"), np.tile(np.array([0, 1, 0], "f4"), (len(p), 1)), query="DISTANCE") + 0.05
    return (down > 1.05) | (up < HEADROOM)


def near(L, far):
    """pairs of seats: i, j, along the row and across it (in i's own directions), up"""
    P = L[:, :, 3].astype(float)
    side = L[:, :, 0] / np.linalg.norm(L[:, :, 0], axis=1)[:, None]
    o = np.argsort(P[:, 0])
    Q = P[o]
    e = np.searchsorted(Q[:, 0], Q[:, 0] + far)
    out = []
    for i in range(len(Q)):
        d = Q[i + 1:e[i]] - Q[i]
        for k in np.where((np.abs(d[:, 2]) < far) & (np.abs(d[:, 1]) < 0.5))[0]:
            v = d[k]
            dx = v @ side[o[i]]
            out.append((o[i], o[i + 1 + k], dx, float(np.sqrt(max(0.0, v[0] ** 2 + v[2] ** 2 - dx ** 2))), v[1]))
    return out, side


def buried(sc, L, F, S):
    """small groups of seats that the rest of the stand cannot see: they are inside a wall"""
    P = L[:, :, 3].astype(float)
    over, back, pan = [np.zeros((len(L), 3)) for _ in range(3)]
    for i, s in enumerate(S):
        m, mid = F == i, 0.5 * (s["zf"] + s["zb"])
        over[m], back[m] = at(L[m], 0, s["hi"] + 0.15, mid), at(L[m], 0, s["hi"] - 0.05, s["zb"] + 0.06 * s["front"])
        pan[m] = at(L[m], 0, s["pan"] + 0.05, mid)
    o = np.argsort(P[:, 0])
    Q = P[o]
    e = np.searchsorted(Q[:, 0], Q[:, 0] + 2.6)
    A, B = [], []
    for i in range(len(Q)):
        d = np.abs(Q[i + 1:e[i]] - Q[i])
        k = np.where((np.hypot(d[:, 0], d[:, 2]) < 2.6) & (d[:, 1] < 1.6))[0]
        A.append(np.full(len(k), o[i]))
        B.append(o[i + 1 + k])
    A, B = np.concatenate(A), np.concatenate(B)
    clear_ = np.concatenate([hit(sc, over[A[q:q + 400000]], over[B[q:q + 400000]]) == 0 for q in range(0, len(A), 400000)])
    A, B, lab = A[clear_], B[clear_], np.arange(len(L))
    while True:
        m, new = np.minimum(lab[A], lab[B]), lab.copy()
        np.minimum.at(new, A, m)
        np.minimum.at(new, B, m)
        new = new[new]
        if (new == lab).all():
            break
        lab = new
    u, n = np.unique(lab, return_counts=True)
    out = np.zeros(len(L), bool)
    for k in u[n <= 24]:
        g = np.where(lab == k)[0]
        seen = 0
        for q in g:
            w = np.where((lab != k) & (np.abs(P - P[q]).max(1) < 8))[0]
            for goal in (back, pan):
                seen += (hit(sc, over[w] + (0, 0.15, 0), np.repeat(goal[q:q + 1], len(w), 0)) == 0).any() if len(w) else 1
        out[g] = seen == 0
    return out


def rows(L, least, rise=0.10):
    """the seats in line with each other, in order"""
    pairs, side = near(L, 0.66)
    nb = [[] for _ in L]
    for i, j, dx, dz, dy in pairs:
        if least < abs(dx) < 0.66 and dz < 0.12 and abs(dy) < rise and side[i] @ side[j] > 0.97:
            nb[i].append(j)
            nb[j].append(i)
    seen, out = set(), []
    for s in sorted(range(len(L)), key=lambda q: len(nb[q])):
        if s in seen:
            continue
        row = [s]
        seen.add(s)
        while True:
            q = [x for x in nb[row[-1]] if x not in seen]
            if not q:
                break
            row.append(q[0])
            seen.add(q[0])
        out.append(row)
    return out


def runs(L):
    """the seats next to each other on one step, whichever way each is turned (the SCG's back rows stand at a slant to
    the seats in them), each run in order"""
    lab = np.arange(len(L))
    pairs = [(i, j) for i, j, dx, dz, dy in near(L, 0.95)[0] if abs(dx) > 0.3 and np.hypot(dx, dz) < 0.95 and abs(dy) < 0.1]
    A, B = np.array(pairs, int).reshape(-1, 2).T
    while True:
        m, new = np.minimum(lab[A], lab[B]), lab.copy()
        np.minimum.at(new, A, m)
        np.minimum.at(new, B, m)
        new = new[new]
        if (new == lab).all():
            break
        lab = new
    o = np.argsort(lab, kind="stable")
    out = []
    for r in np.split(o, np.where(np.diff(lab[o]))[0] + 1):
        Q = L[r][:, (0, 2), 3].astype(float)
        out.append(r[np.argsort((Q - Q.mean(0)) @ np.linalg.svd(Q - Q.mean(0), full_matrices=False)[2][0])] if len(r) > 1 else r)
    return out


def stranded(sc, L, F, S, keep):
    """the back row's groups of one or two: seats with a wall right behind them and no seat between, standing on their own
    where the seats round them were taken out. Also how many such groups had nobody taken out near them"""
    P, live = L[:, :, 3].astype(float), np.where(keep)[0]
    wall = np.zeros(len(L), bool)
    for i, s in enumerate(S):
        w = live[F[live] == i]
        y, b = s["hi"] + 0.45, s["zb"]          # over the riser of the row behind
        wall[w] = hit(sc, at(L[w], 0, y, b), at(L[w], 0, y, b - BACK * s["front"])) > 0
    for i, j, dx, dz, dy in near(L, 1.2)[0]:
        if not (keep[i] and keep[j]) or not (wall[i] or wall[j]):
            continue
        for a, b in ((i, j), (j, i)):
            z = L[a, :, 2] / np.linalg.norm(L[a, :, 2])
            x = L[a, :, 0] / np.linalg.norm(L[a, :, 0])
            d = P[b] - P[a]
            if wall[a] and abs(d @ x) < 0.35 and 0.3 < -(d @ z) * S[F[a]]["front"] < 1.2:
                wall[a] = False
    b = np.where(wall)[0]
    lab = {i: i for i in b}

    def root(i):
        while lab[i] != i:
            i = lab[i]
        return i
    for i, j, dx, dz, dy in near(L[b], 0.95)[0]:
        if np.hypot(dx, dz) < 0.95 and abs(dy) < 0.3:
            lab[root(b[i])] = root(b[j])
    groups = {}
    for i in b:
        groups.setdefault(root(i), []).append(i)
    gone, go, others = P[~keep], [], 0
    for g in groups.values():
        if len(g) > FEW:
            continue
        sides = set()               # a group with its row carrying on both sides stays: taking it out would leave a hole
        for i in g:
            x, z = [L[i, :, c] / np.linalg.norm(L[i, :, c]) for c in (0, 2)]
            d = P[live] - P[i]
            beside = (np.abs(d @ x) > 0.3) & (np.abs(d @ x) < 0.95) & (np.abs(d @ z) < 0.45) & (np.abs(d[:, 1]) < 0.3) & ~np.isin(live, g)
            sides |= set(np.sign(d[beside] @ x))
        if len(sides) == 2:
            continue
        if len(gone) and min(np.abs(gone - P[i]).max(1).min() for i in g) < 1.2:
            go += g
        else:
            others += 1
    return go, others


def islands(L, keep):
    """seats in groups of FEW or fewer with nobody beside, in front or behind"""
    on = np.where(keep)[0]
    lab = list(range(len(on)))

    def root(i):
        while lab[i] != i:
            lab[i] = lab[lab[i]]
            i = lab[i]
        return i
    for i, j, dx, dz, dy in near(L[on], 1.3)[0]:
        if abs(dx) < 0.95 and abs(dz) < 1.25 and abs(dy) < 0.75:
            lab[root(i)] = root(j)
    top = np.array([root(i) for i in range(len(on))])
    return on[np.bincount(top, minlength=len(on))[top] <= FEW]


def even(L, F):
    """every row with seats run together at its joins, laid again with one spacing"""
    A, G, old, less = [], [], 0, 0
    for r in rows(L, 0.2, 0.17):
        R = L[r].astype(float)
        step = np.linalg.norm(np.diff(R[:, :, 3], axis=0), axis=1)
        if len(r) < 4 or step.min() > 0.42:
            A.append(L[r])
            G.append(F[r])
            continue
        s = np.r_[0, np.cumsum(step)]
        n = int(s[-1] / np.median(step) + 1e-3) + 1
        t = np.linspace(0, s[-1], n)
        k = np.clip(np.searchsorted(s, t) - 1, 0, len(r) - 2)
        w = ((t - s[k]) / step[k])[:, None, None]
        M = R[k] * (1 - w) + R[k + 1] * w
        n0 = np.where(w[:, 0, 0] < 0.5, k, k + 1)       # each on the step of the seat it stands nearest
        M[:, 1, 3] = np.where(np.abs(R[k, 1, 3] - R[k + 1, 1, 3]) > 0.05, R[n0, 1, 3], M[:, 1, 3])
        for c in range(3):
            M[:, :, c] *= (np.linalg.norm(R[0, :, c]) / np.linalg.norm(M[:, :, c], axis=1))[:, None]
        A.append(M.astype("f4"))
        G.append(F[r][n0])
        old += len(r)
        less += len(r) - n
    print("  even: %d seats in uneven rows, %d fewer when evenly spaced" % (old, less))
    return np.vstack(A), np.concatenate(G)


def clear(slug, write, evenly):
    folder = os.path.join(ROOT, "assets", "grounds", slug).replace("\\", "/") + "/"
    files = sorted(glob.glob(folder + "seats_seat_*.bin"))
    names = [os.path.basename(f)[6:-4] for f in files]
    S = []
    for nm in names:
        t = next(x for x in (folder + "seat_tmpl_" + nm + ".bin", folder + "seat_tmpl.bin") if os.path.exists(x))
        v = np.fromfile(t, "<f4").reshape(-1, 3)
        S.append(shape(v))
        S[-1]["lines"] = lines(v, S[-1])
        v = v.reshape(-1, 3, 3)
        S[-1]["shell"] = [skin(v[v[:, :, 1].min(1) > (S[-1]["pan"] - 0.1 if v[:, :, 1].min() < 0.2 else -9)])]
        if os.path.exists(folder + "leg_tmpl.bin") and glob.glob(folder + "legs_seat_*.bin"):
            t = skin(np.fromfile(folder + "leg_tmpl.bin", "<f4").reshape(-1, 3, 3))
            e = np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
            e[:, :, 1] = np.maximum(e[:, :, 1], 0.15)           # its foot stands on the step
            e = np.unique(e[np.ptp(e, axis=1).max(1) > 0.01].round(4), axis=0)
            t[:, :, 1] = np.maximum(t[:, :, 1], 0.15)
            S[-1]["lines"], S[-1]["shell"] = np.vstack([S[-1]["lines"], e]), S[-1]["shell"] + [t]
    L = [np.fromfile(f, "<f4").reshape(-1, 3, 4) for f in files]
    F = np.repeat(np.arange(len(files)), [len(a) for a in L])
    L = np.vstack(L)
    sc = scene(folder, L)
    first = len(L)
    fresh = np.zeros(len(L), bool)
    if evenly:
        old = {tuple(p) for p in L[:, :, 3].tolist()}
        L, F = even(L, F)
        fresh = np.array([tuple(p) not in old for p in L[:, :, 3].tolist()])
    P = L[:, :, 3].astype(float)
    keep, move = np.ones(len(L), bool), np.zeros(len(L))

    # two seats in one place
    n = np.zeros(len(L), int)
    for r in rows(L, 0.40):
        n[r] = len(r)
    clash = [(i, j) for i, j, dx, dz, dy in near(L, 0.6)[0] if abs(dx) < JAM and dz < 0.42 and abs(dy) < 0.25]
    foe = {}
    for i, j in clash:
        foe.setdefault(i, set()).add(j)
        foe.setdefault(j, set()).add(i)
    order = sorted(foe, key=lambda q: (n[q], -len(foe[q])))
    for q in order:
        keep[q] = not any(keep[x] for x in foe[q])
    for q in reversed(order):           # back in, any that no longer touches one that stays
        keep[q] = keep[q] or not any(keep[x] for x in foe[q])
    doubled = int((~keep).sum())
    # --even: a row that lost its end seat at a join spreads out to close the gap, up to JOIN from the seat across it
    for r in [x for x in rows(L, 0.40) if len(x) > 3] if evenly else []:
        for r in (r, r[::-1]):
            if keep[r[0]] or not keep[r[1:]].all():
                continue
            t = P[r[0]] + (P[r[1]] - P[r[0]]) * np.linspace(0, 1, 26)[:, None]
            own = np.zeros(len(L), bool)
            own[r] = True
            other = P[keep & ~own & (np.abs(P - P[r[0]]).max(1) < 1.5)][:, (0, 2)]
            t = t[np.linalg.norm(t[:, None, (0, 2)] - other[None], axis=2).min(1) >= JOIN]
            line = np.vstack([t[:1], P[r[1:]]])
            d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
            q = np.linspace(0, d[-1], len(r) - 1)
            L[r[1:], :, 3] = np.stack([np.interp(q, d, line[:, c]) for c in range(3)], 1)
            P[r[1:]], fresh[r[1:]] = L[r[1:], :, 3], True

    # in a wall
    deep_in = buried(sc, L, F, S) & keep
    keep &= ~deep_in
    was = np.zeros(len(L), bool)
    for i, s in enumerate(S):
        w = np.where((F == i) & keep)[0]
        was[w] = inside(sc, L[w], s)
    unit = lambda q, c, sign: L[q][:, :, c] * sign / np.linalg.norm(L[q][:, :, c], axis=1)[:, None]
    fine = lambda q, M, s: ~inside(sc, M, s) & (np.abs(drop(sc, M, s) - drop(sc, L[q], s)) < 0.06) & ~ruled(sc, M, s)
    ways = sorted([(f, a) for f in np.arange(0, SLIDE + 0.001, 0.02) for a in np.arange(-NUDGE, NUDGE + 0.001, 0.02)],
                  key=lambda x: np.hypot(x[0], 2 * x[1]))[1:]
    stuck, to = was.copy(), L[:, :, 3].copy()
    for i, s in enumerate(S):
        for f, a in ways:
            w = np.where((F == i) & stuck)[0]
            if not len(w):
                break
            M = L[w].copy()
            M[:, :, 3] += unit(w, 2, s["front"]) * f + unit(w, 0, 1) * a
            ok = fine(w, M, s)
            to[w[ok]], stuck[w[ok]] = M[ok][:, :, 3], False
    # rows that are still in it: all together, or without those seats and without what they leave on its own
    live = np.where(keep)[0]
    together = few = 0
    whole = runs(L)
    for r in [live[r] for r in runs(L[live])]:
        if not stuck[r].any():
            continue
        done = False
        for f in np.arange(0.02, ROW_SLIDE + 0.001, 0.02) if len(r) > FEW else []:
            M = L[r].copy()
            M[:, :, 3] += np.vstack([unit(r[k:k + 1], 2, S[F[q]]["front"]) for k, q in enumerate(r)]) * f
            if not all(fine(r[F[r] == i], M[F[r] == i], S[i]).all() for i in np.unique(F[r])):
                continue
            other = keep.copy()
            other[r] = False
            Q = P[other]
            for m in M:
                d = Q[(np.abs(Q - m[:, 3]).max(1) < 1.0)] - m[:, 3]
                x, z = m[:, 0] / np.linalg.norm(m[:, 0]), m[:, 2] / np.linalg.norm(m[:, 2])
                if ((np.abs(d @ x) < JAM) & (np.abs(d @ z) < S[F[r[0]]]["deep"] + GAP + 0.001) & (np.abs(d[:, 1]) < 0.45)).any():
                    break
            else:
                done = True
                break
        if done:
            to[r], stuck[r] = M[:, :, 3], False
            together += len(r)
            continue
        keep[r[stuck[r]]] = False
    move = np.linalg.norm(to - P, axis=1) * keep
    L[move > 0, :, 3] = to[move > 0]
    for i, j, dx, dz, dy in near(L, 0.85)[0]:
        if keep[i] and keep[j] and (move[i] or move[j]) and abs(dx) < JAM and dz < S[F[i]]["deep"] + GAP + 0.001 and abs(dy) < 0.45:
            keep[i if move[i] else j] = False
    # what the shared seat rule would turn down, and the one or two seats left by themselves where their row was
    for i, s in enumerate(S):
        w = np.where((F == i) & keep & fresh)[0]
        if len(w):
            keep[w[ruled(sc, L[w], s)]] = False
    for r in whole:
        if len(r) > FEW and not keep[r].all():
            r = r[keep[r]]
            for part in runs(L[r]) if len(r) else []:
                if len(part) <= FEW:
                    keep[r[part]] = False
                    few += len(part)
    go, others = stranded(sc, L, F, S, keep)
    keep[go] = False
    alone = islands(L, keep)
    keep[alone] = False
    back = len(go)
    on = np.where(keep)[0]              # and any the rest can no longer see, now that some are gone
    on = on[buried(sc, L[on], F[on], S)]
    keep[on], deep_in[on] = False, True
    left = sum(int(inside(sc, L[(F == i) & keep], s).sum()) for i, s in enumerate(S))
    print("%s: %d seats before, %d after; %d out as doubled; in a wall: %d before, %d after (%d wholly inside it), %d slid out by themselves and %d "
          "with their whole row (%.2f m at most), %d out at a wall, %d of them the one or two left over in a row and %d in a back row (%d such groups with every seat "
          "round them as built), %d with nobody round them" % (
        slug, first, keep.sum(), doubled, (was | deep_in).sum(), left, deep_in.sum(), ((move > 0) & keep).sum() - together, together,
        move[keep].max(), (~keep).sum() - doubled, few, back, others, len(alone)))
    if os.environ.get("SEAT_LOG"):
        np.save(os.environ["SEAT_LOG"] + slug + "_changed.npy", np.c_[P, move, keep])

    # what stands under them
    gone = np.where(~keep | (move > 0))[0]
    shift = L[:, :, 3] - P
    legs, models = [], []
    for f in glob.glob(folder + "legs_seat_*.bin"):
        a = np.fromfile(f, "<f4").reshape(-1, 3, 4)
        stay = np.ones(len(a), bool)
        for q in gone:
            e = np.abs(a[:, :, 3] - P[q]).max(1)
            k = int(e.argmin())
            assert e[k] < 0.01, (f, e[k])
            a[k, :, 3] += shift[q]
            stay[k] = keep[q]
        legs.append((f, a[stay]))
        print("  legs: %d go, the others follow" % (~stay).sum())
    for f in sorted(glob.glob(folder + "*.glb")):
        b = bytearray(open(f, "rb").read())
        h = struct.unpack("<I", b[12:16])[0]
        j = json.loads(b[20:20 + h])
        for m in j.get("meshes", []):
            if m["name"] != "seat_posts" or not len(gone):
                continue
            a = j["accessors"][m["primitives"][0]["attributes"]["POSITION"]]
            quad = np.frombuffer(memoryview(b), "<f4", a["count"] * 3, 28 + h + j["bufferViews"][a["bufferView"]].get("byteOffset", 0)
                                 + a.get("byteOffset", 0)).reshape(-1, 4, 3)
            c = quad.mean(1)
            # where a pedestal stands in its seat's own frame: the place that fits the seats that did not change
            q0 = int(np.where(keep & (move == 0))[0][0])
            near0 = c[np.abs(c - P[q0]).sum(1).argsort()[:6]] - P[q0]
            loc = (np.linalg.inv(L[q0, :, :3]) @ near0.T).T
            some = np.arange(0, len(L), 97)
            fits = lambda o: (np.abs((np.einsum("nij,j->ni", L[some, :, :3], o) + P[some])[:, None] - c[None]).max(2).min(1) < 0.03).mean()
            best = max(loc, key=fits)
            for q in np.where(keep & (move > 0))[0]:
                e = np.abs(c - (L[q, :, :3] @ best + P[q])).max(1)
                k = int(e.argmin())
                assert e[k] < 0.05, (f, q, e[k])
                quad[k] += shift[q]
            c, want = quad.mean(1), np.einsum("nij,j->ni", L[keep][:, :, :3], best) + L[keep][:, :, 3]
            want = want[np.argsort(want[:, 0])]
            a0, a1 = np.searchsorted(want[:, 0], c[:, 0] - 0.05), np.searchsorted(want[:, 0], c[:, 0] + 0.05)
            lone = np.array([not (np.abs(want[x:y] - q).max(1) < 0.05).any() if y > x else True for x, y, q in zip(a0, a1, c)])
            quad[lone] = quad[lone, :1]         # shut to a point: nothing is drawn
            a["min"], a["max"] = [float(x) for x in quad.min((0, 1))], [float(x) for x in quad.max((0, 1))]
            print("  pedestals in %s: %d for %d seats, %d with no seat go, %d follow" % (
                os.path.basename(f), len(c), first, lone.sum(), (keep & (move > 0)).sum()))
            models.append((f, b))
    if not write:
        return
    for i, f in enumerate(files):
        a = L[(F == i) & keep].astype("<f4")
        if a.tobytes() != open(f, "rb").read():
            a.tofile(f)
            print("  wrote", f)
    for f, a in legs:
        a.astype("<f4").tofile(f)
        print("  wrote", f)
    for f, b in models:
        open(f, "wb").write(b)
        print("  wrote", f)


if __name__ == "__main__":
    for g in [a for a in sys.argv[1:] if not a.startswith("--")]:
        clear(g, "--write" in sys.argv, "--even" in sys.argv)
