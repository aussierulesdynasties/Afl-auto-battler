"""The rail corridor beside the MCG's south-west plaza in 3D: ballast, sleepers, rails, overhead masts and wires.

    python3 tools/grounds/mcg/rail.py            writes assets/grounds/mcg/rail.glb

The director's Google Earth view (archive refs_rail/ge_rail_side_his.png): many parallel tracks, pale concrete
sleepers and dark rails on grey-brown ballast, single steel masts with cross-arms in rows across the tracks and the
wires between them. Until 16 Dec 2026 the corridor was only the surrounds ring's 1 m picture, brown stripes.

Track centrelines: OpenStreetMap (rail_osm.json, `railway=rail` ways, read 16 Dec 2026; map data (c) OpenStreetMap
contributors, ODbL). Checked on Google Earth (builder 2, the straight wall's section through (-92.5, -107.8)): tracks
2.9, 6.6, 11.8, 15.2, 20.6 m out from the wall face, OpenStreetMap 2.3, 7.1, 11.8, 15.4, 20.9. Masts in rows about
44 m apart (Earth top view, two spans between masts 88 m apart on the line nearest the wall). The land under it all:
gates.land (Geoscience Australia 5 m LiDAR), -5.3 to -6.1 across the corridor.

Frame: gates.py's (x east, y north from gates.ORIGIN, z up, mcg.glb's plaza floor at z 0, the turf at -4.1).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gates  # noqa: E402  (its frame, land and normals; never edited from here)

OUT = os.path.join(gates.ROOT, "assets", "grounds", "mcg", "rail.glb")
R_MIN, R_MAX = 135.0, 360.0   # the corridor round the ground the 3D covers; the ring's picture goes on past it
R_MASTS = 640.0               # past R_MAX only the masts and their wires stand on the picture's painted tracks
STEP = 2.0                    # m between samples along a track
GAUGE = 1.6                   # Melbourne's broad gauge, between the rails' inner faces
SLEEPER = (2.6, 0.24, 0.667)  # length, width, spacing (concrete, as the Earth views' pale stripes)
# (across, up) m: the bed under the sleepers and its shoulders out to 4.4 m, so neighbouring tracks up to 8.8 m apart
# share one bed of stones, as on Earth (the ring's picture showed brown between them)
BALLAST = [(-4.4, -0.06), (-3.3, 0.08), (-2.3, 0.15), (-1.45, 0.24), (1.45, 0.24), (2.3, 0.15), (3.3, 0.08), (4.4, -0.06)]
TOP = 0.30                    # sleepers' top over the land
RAIL_H, RAIL_W = 0.16, 0.07
ROW = 44.0                    # mast rows apart, along the corridor
WALL_P, WALL_D = np.array([-92.5, -107.8]), np.array([0.811, -0.585])   # builder 2's wall face line (Earth)
WALL_N = np.array([-0.585, -0.811])                                     # out from the wall, across the tracks
# Brunton Avenue's planter (builder 4's road, 16 Dec): its outer edge in metres out from the wall's line, by bearing; the
# stones start there (the straight-down satellite: the first track's ballast begins at the planter's edge)
PLANTER = [(243.0, -2.2), (247.0, -3.3), (254.0, -4.3), (265.0, -5.4), (274.0, -5.63)]
# builder 2's front wall (gates.py RAIL_S, 16 Dec): its face on the line above from 70.4 m north-west of WALL_P to 87.6 m
# south-east, 0.5 m thick, its foot 0.3 m under the land. The stones run up to it and on under it (to 0.4 m in), none into
# the slot behind it (the director's Earth view: the wall drops straight onto the track bed, no strip of ground between)
WALL_S = (-70.4, 87.6)
WALL_KEEP = -0.4
WALL_TRACK = 1.8    # the nearest track's centre at least this far out from the face (sleepers' ends 0.5 m off it)


def planter_edge(p):
    """How far in (m out from the wall's line, - towards the stand) the stones may reach at p, else None."""
    e = None
    b = math.degrees(math.atan2(p[0], p[1])) % 360
    if PLANTER[0][0] <= b <= PLANTER[-1][0]:     # only where builder 4 gave it
        e = float(np.interp(b, [q[0] for q in PLANTER], [q[1] for q in PLANTER]))
    if WALL_S[0] <= float((np.asarray(p[:2]) - WALL_P) @ WALL_D) <= WALL_S[1]:
        e = WALL_KEEP if e is None else max(e, WALL_KEEP)
    return e


def wall_shift(ways):
    """OSM's nearest tracks run into builder 2's wall at its north-west end (centre 0.6 m inside the face at its end;
    builder 4: by Brunton Avenue the first track is ~2 m further out than OSM's line). The ways that come within 9 m of
    the face along it move out together, so the nearest stays WALL_TRACK m out, eased over 30 m each side; elsewhere
    they stay on OSM (agreed with builder 2, 16 Dec). Changes the ways' points in place (densified every 2 m)."""
    def dense(pts):
        P = np.array(pts, float)
        out = [P[0]]
        for a, b in zip(P, P[1:]):
            k = max(1, int(np.hypot(*(b - a)) // STEP))
            out += [a + (b - a) * (i / k) for i in range(1, k + 1)]
        return np.array(out)
    D = {w["id"]: dense(w["pts"]) for w in ways}
    S = np.arange(WALL_S[0] - 40, WALL_S[1] + 40, 2.0)
    allp = np.concatenate(list(D.values()))
    s_, o_ = (allp - WALL_P) @ WALL_D, (allp - WALL_P) @ WALL_N
    need = np.zeros(len(S))
    for i, a in enumerate(S):
        k = (np.abs(s_ - a) < 1.0) & (o_ > -10) & (o_ < 20)
        if k.any() and WALL_S[0] <= a <= WALL_S[1]:
            need[i] = max(0.0, WALL_TRACK - float(o_[k].min()))
    sh = np.array([max(0.0, float((need * np.clip(1 - np.abs(S - a) / 30.0, 0, 1)).max())) for a in S])
    moved = []
    for w in ways:
        P = D[w["id"]]
        s1, o1 = (P - WALL_P) @ WALL_D, (P - WALL_P) @ WALL_N
        span = (s1 >= WALL_S[0]) & (s1 <= WALL_S[1])
        if not span.any() or o1[span].min() > 9.0:
            continue
        d = np.interp(s1, S, sh, left=0.0, right=0.0)
        w["pts"] = (P + WALL_N[None, :] * d[:, None]).tolist()
        moved.append((w["id"], round(float(d.max()), 2)))
    return moved


def noisy(w, h, base, n=6.0, seed=3):
    rng = np.random.default_rng(seed)
    a = np.array(base, float)[None, None, :] + rng.normal(0, n, (h, w, 1))
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def tex_ballast(px=96, seed=5):
    """Grey-brown stones, a stone about 5 cm. The game lights it as the open ground (open_parts): texture x ~1.35 on
    screen. Rust-brown (24 Dec): the yard reads brown from the air in the photos, not grey."""
    rng = np.random.default_rng(seed)
    a = np.zeros((px, px, 3))
    base = np.array([86.0, 71.0, 63.0])
    small = rng.normal(0, 1, (px // 3, px // 3))
    st = np.kron(small, np.ones((3, 3)))[:px, :px]
    a[:] = base + st[..., None] * 13 + rng.normal(0, 5, (px, px, 1))
    a[..., 0] += np.kron(rng.normal(0, 1, (px // 3, px // 3)), np.ones((3, 3)))[:px, :px] * 4
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def load_ways(tunnels=False):
    d = json.load(open(os.path.join(HERE, "rail_osm.json")))
    return [w for w in d["ways"] if w["railway"] == "rail" and bool(w.get("tunnel")) == tunnels]


def runs(pts, r_min=R_MIN, r_max=R_MAX):
    """A way resampled every STEP m, cut into the runs inside the corridor's ring (r_min..r_max)."""
    P = np.array(pts, float)
    seg = np.hypot(*np.diff(P, axis=0).T)
    s = np.r_[0, np.cumsum(seg)]
    if s[-1] < STEP:
        return []
    n = int(s[-1] // STEP) + 1
    ss = np.r_[np.linspace(0, s[-1], n)]
    Q = np.c_[np.interp(ss, s, P[:, 0]), np.interp(ss, s, P[:, 1])]
    r = np.hypot(Q[:, 0], Q[:, 1])
    inside = (r > r_min) & (r < r_max)
    out, cur = [], []
    for q, ok in zip(Q, inside):
        if ok:
            cur.append(q)
        elif cur:
            out.append(np.array(cur)); cur = []
    if cur:
        out.append(np.array(cur))
    return [c for c in out if len(c) > 2]


def frames(Q):
    t = np.gradient(Q, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    n = np.c_[-t[:, 1], t[:, 0]]
    return t, n


def level(Q):
    """The land along a run, smoothed over +-4 m (the 5 m LiDAR's cells as steps otherwise)."""
    z = np.array([gates.land(x, y) for x, y in Q])
    k = 2
    zp = np.r_[[z[0]] * k, z, [z[-1]] * k]
    return np.convolve(zp, np.ones(2 * k + 1) / (2 * k + 1), mode="valid")


def strip(g, m, A, B, out):
    """Quads between two point rows A[i] and B[i] (3D), faces turned to `out` (a vector or per-quad list)."""
    for i in range(len(A) - 1):
        o = out[i] if isinstance(out, list) else out
        g.quad(m, [A[i], A[i + 1], B[i + 1], B[i]], out=o)


def track(g, Q, rise, lim=None, z=None):
    """One track's bed, rails and sleepers along the run Q. lim: (left, right) arrays, how far out (m) the bed may reach
    each side at each sample (the cuttings' walls), else BALLAST's full 4.4 m. z: its level, else the land's."""
    t, n = frames(Q)
    zb = (level(Q) if z is None else z) + rise
    up = np.array([0, 0, 1.0])
    if lim is None:
        lim = (np.full(len(Q), 9.0), np.full(len(Q), 9.0))
    lim = (np.array(lim[0], float).copy(), np.array(lim[1], float).copy())
    for i, (q, nn) in enumerate(zip(Q, n)):
        e = planter_edge(q)
        nN = float(nn @ WALL_N)
        if e is None or abs(nN) < 0.3:
            continue
        ue = (e - float((q - WALL_P) @ WALL_N)) / nN      # the bed's u where it meets the planter's edge
        if nN > 0:
            lim[0][i] = min(lim[0][i], max(-ue, 1.45))
        else:
            lim[1][i] = min(lim[1][i], max(ue, 1.45))
    cu = lambda u, i: max(u, -lim[0][i]) if u < 0 else min(u, lim[1][i])

    def P3(u, h):
        out = []
        for i, (q, nn, z) in enumerate(zip(Q, n, zb)):
            uu = cu(u, i)
            p = q + nn * uu
            e = planter_edge(p)
            nN = float(nn @ WALL_N)
            if e is not None and abs(uu) > 1.45 and abs(nN) > 0.3 and float((p - WALL_P) @ WALL_N) < e:
                ue = (e - float((q - WALL_P) @ WALL_N)) / nN                 # back to the planter's edge
                uu = float(np.sign(uu) * max(min(abs(uu), abs(ue)), 1.45)) if np.sign(ue) == np.sign(uu) else                     float(np.sign(uu) * 1.45)
                p = q + nn * uu
            out.append(np.r_[p, z + h])
        return out
    # ballast: shoulders and a flat top under the sleepers
    for (ua, ha), (ub, hb) in zip(BALLAST, BALLAST[1:]):
        strip(g, "ballast", P3(ua, ha), P3(ub, hb), up)
    # rails: two heads on the sleepers, each a top and two sides
    for side in (-1, 1):
        uc = side * (GAUGE / 2 + RAIL_W / 2)
        a, b = uc - RAIL_W / 2, uc + RAIL_W / 2
        strip(g, "rail_head", P3(a, TOP + RAIL_H), P3(b, TOP + RAIL_H), up)
        so = [np.r_[-nn, 0.0] for nn in n]
        strip(g, "rail_web", P3(a, TOP), P3(a, TOP + RAIL_H), so)
        strip(g, "rail_web", P3(b, TOP + RAIL_H), P3(b, TOP), [-v for v in so])
    # sleepers every SLEEPER[2] m along the run
    L, W, sp = SLEEPER
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(Q, axis=0).T))]
    for si in np.arange(sp / 2, s[-1] - sp / 2, sp):
        c = np.array([np.interp(si, s, Q[:, 0]), np.interp(si, s, Q[:, 1])])
        tt = np.array([np.interp(si, s, t[:, 0]), np.interp(si, s, t[:, 1])]); tt /= np.linalg.norm(tt)
        nn = np.array([-tt[1], tt[0]])
        z = np.interp(si, s, zb)
        z1, z0 = z + TOP, z + BALLAST[3][1] - 0.04
        P = lambda a, b, h: np.array([c[0] + nn[0] * a + tt[0] * b, c[1] + nn[1] * a + tt[1] * b, h])
        g.quad("sleeper", [P(-L / 2, -W / 2, z1), P(L / 2, -W / 2, z1), P(L / 2, W / 2, z1), P(-L / 2, W / 2, z1)], out=up)
        for b, o in ((-W / 2, -1), (W / 2, 1)):
            g.quad("sleeper", [P(-L / 2, b, z0), P(L / 2, b, z0), P(L / 2, b, z1), P(-L / 2, b, z1)], out=np.r_[tt * o, 0])
    return zb


def box3(g, m, c, u, v, a0, a1, b0, b1, z0, z1):
    """An upright box round c: a along u, b along v (unit 2D), z0..z1; every face but the bottom."""
    u, v = np.array(u, float), np.array(v, float)
    P = lambda a, b, z: np.array([c[0] + u[0] * a + v[0] * b, c[1] + u[1] * a + v[1] * b, z])
    g.quad(m, [P(a0, b0, z1), P(a1, b0, z1), P(a1, b1, z1), P(a0, b1, z1)], out=[0, 0, 1])
    for (pa, pb, qa, qb), o in (((a0, b0, a1, b0), -v), ((a1, b1, a0, b1), v), ((a0, b1, a0, b0), -u), ((a1, b0, a1, b1), u)):
        g.quad(m, [P(pa, pb, z0), P(qa, qb, z0), P(qa, qb, z1), P(pa, pb, z1)], out=np.r_[o, 0])


def beam(g, m, p, q, w, h):
    p, q = np.array(p, float), np.array(q, float)
    d = q - p; L = np.linalg.norm(d); d /= L
    a = np.cross(d, [0, 0, 1.0]); a /= np.linalg.norm(a)
    b = np.cross(a, d)
    cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    P = [p + a * x * w / 2 + b * y * h / 2 for x, y in cs]
    Qp = [q + a * x * w / 2 + b * y * h / 2 for x, y in cs]
    for i in range(4):
        j = (i + 1) % 4
        mid = (P[i] + P[j]) / 2 - p
        g.quad(m, [P[i], P[j], Qp[j], Qp[i]], out=mid)


def masts(g, lines):
    """Rows across the corridor every ROW m (along the wall's line): in each, a mast in every gap of 4.6 m or more
    between neighbouring tracks (and past the outermost), a cross-arm at its top out over the tracks it carries and a
    registration arm under it; the wires along each track from row to row."""
    rows = {}
    for li, (Q, zb) in enumerate(lines):
        s = (Q - WALL_P) @ WALL_D; o = (Q - WALL_P) @ WALL_N
        k0, k1 = math.ceil(s.min() / ROW), math.floor(s.max() / ROW)
        for k in range(k0, k1 + 1):
            sk = k * ROW
            i = np.searchsorted(s, sk) if s[-1] > s[0] else np.searchsorted(-s, -sk)
            if i <= 0 or i >= len(s):
                continue
            f = (sk - s[i - 1]) / (s[i] - s[i - 1])
            q = Q[i - 1] + f * (Q[i] - Q[i - 1]); z = zb[i - 1] + f * (zb[i] - zb[i - 1])
            rows.setdefault(k, []).append((float(o[i - 1] + f * (o[i] - o[i - 1])), q, z, li))
    wires = {}
    for k, hits in rows.items():
        hits.sort(key=lambda h: h[0])
        # tracks closer than 1.2 m at a row are one (a turnout's two ways): keep the first
        tr = []
        for h in hits:
            if not tr or h[0] - tr[-1][0] > 1.2:
                tr.append(h)
        if not tr:
            continue
        offs = [h[0] for h in tr]
        spots = [(a + b) / 2 for a, b in zip(offs, offs[1:]) if b - a >= 4.6] + [offs[-1] + 3.2]
        if offs[0] > 6.0:
            spots.append(offs[0] - 3.2)
        sk = k * ROW
        zr = np.mean([h[2] for h in tr]) + TOP + RAIL_H     # rail level at this row
        for sp in spots:
            c = WALL_P + WALL_D * sk + WALL_N * sp
            by = gates.gate1.near(c, 0.3)              # the raised path stands where a mast would: the mast goes past it
            if by == "path":
                sp_ = sp + 2.9
                c = WALL_P + WALL_D * sk + WALL_N * sp_
            zg = gates.land(*c)
            if by != "bridge":                         # under the footbridge the wires hang from it
                box3(g, "mast", c, WALL_D, WALL_N, -0.14, 0.14, -0.14, 0.14, zg - 0.3, zr + 7.6)
                box3(g, "mast", c, WALL_D, WALL_N, -0.3, 0.3, -0.3, 0.3, zg - 0.3, zg + 0.25)   # its concrete footing
            carried = [h for h in tr if abs(h[0] - sp) < 5.2 and min(abs(h[0] - x) for x in spots) == abs(h[0] - sp)]
            if not carried:
                continue
            lo, hi = min([h[0] for h in carried] + [sp]) - 0.6, max([h[0] for h in carried] + [sp]) + 0.6
            if by == "path":
                hi = max(hi, sp_)
            for zz, w in ((zr + 7.2, 0.16), (zr + 5.9, 0.09)) if by != "bridge" else ():
                beam(g, "mast", np.r_[WALL_P + WALL_D * sk + WALL_N * lo, zz], np.r_[WALL_P + WALL_D * sk + WALL_N * hi, zz], w, w)
            for h in carried:
                wires.setdefault(h[3], []).append((k, h[1], h[2] + TOP + RAIL_H))
    for li, pts in wires.items():
        pts.sort(key=lambda p: p[0])
        for (ka, qa, za), (kb, qb, zb_) in zip(pts, pts[1:]):
            if kb - ka != 1:
                continue
            beam(g, "wire", np.r_[qa, za + 5.4], np.r_[qb, zb_ + 5.4], 0.03, 0.03)
            beam(g, "wire", np.r_[qa, za + 6.75], np.r_[qb, zb_ + 6.75], 0.03, 0.03)


def corridor_floor(g, lines, ramps):
    """The stones between the tracks: on Earth the corridor is ballast from the wall's foot to the outermost track,
    nothing of the ring's brown picture between. A sheet on the land (+10 cm, clear of the ring's own mesh on the
    cuttings' rims; under the tracks' beds) in 2 m cells along
    and across the wall's line, from 4.4 m inside the innermost track to 4.4 m past the outermost; inside a cutting its
    points are pushed out to the walls' outer face."""
    P = np.concatenate([Q for Q, _z in lines])
    s_, o_ = (P - WALL_P) @ WALL_D, (P - WALL_P) @ WALL_N
    C = [(r["Q"][r["cut"]], frames(r["Q"])[1][r["cut"]]) for r in ramps]
    up = np.array([0, 0, 1.0])
    a0 = math.floor(s_.min() / 2) * 2
    rows = []
    for a in np.arange(a0, s_.max() + 2, 2.0):
        k = np.abs(s_ - a) < 3.0
        if not k.any():
            rows.append(None); continue
        lo = o_[k].min() - 4.4
        e = planter_edge(WALL_P + WALL_D * a + WALL_N * lo)   # builder 4's planter, builder 2's wall: stones right up to them
        rows.append((min(lo, e) if e is not None else lo, o_[k].max() + 4.4))

    def vert(a, o):
        p = WALL_P + WALL_D * a + WALL_N * o
        e = planter_edge(p)
        if e is not None and o < e:
            p = WALL_P + WALL_D * a + WALL_N * e
        for Qc, Nc in C:
            if not len(Qc):
                continue
            d = p - Qc
            i = int(np.argmin(np.hypot(d[:, 0], d[:, 1])))
            u = float(d[i] @ Nc[i]); along = abs(float(d[i] @ np.array([Nc[i][1], -Nc[i][0]])))
            if abs(u) < WALL_U + 0.35 and along < 2.0:
                p = Qc[i] + Nc[i] * np.sign(u or 1.0) * (WALL_U + 0.35)
        r = np.hypot(*p)
        if r < R_MIN or r > R_MAX:
            return None
        return np.r_[p, gates.land(*p) + 0.10]

    A = np.arange(a0, s_.max() + 2, 2.0)
    for j in range(len(A) - 1):
        if rows[j] is None or rows[j + 1] is None:
            continue
        lo, hi = max(rows[j][0], rows[j + 1][0]), min(rows[j][1], rows[j + 1][1])
        for o in np.arange(math.floor(lo / 2) * 2, hi, 2.0):
            q = [vert(A[j], o), vert(A[j + 1], o), vert(A[j + 1], o + 2), vert(A[j], o + 2)]
            if any(v is None for v in q):
                continue
            g.quad("ballast_bed", q, out=up)


WALL_U = 2.9        # the cuttings' walls from the track's centre (Earth top view: the dark cut about 6 m across)
COVER = {"45415435": 34.0, "460871992": 48.0}   # tunnel way -> its cover's pale strip from the portal (Earth top view)


def cuttings(ways, tunnels):
    """The open cuts down to the Caulfield Loop's two tunnel portals: the surface way that ends where a tunnel way
    begins, resampled; where its land lies more than 0.3 m under the land 9 m either side, it runs in the cut."""
    out = []
    ends = {}
    for tw in tunnels:
        for k in (0, -1):
            ends[tuple(tw["pts"][k])] = tw
    for w in ways:
        for k in (0, -1):
            tw = ends.get(tuple(w["pts"][k]))
            if tw is None:
                continue
            for Q in runs(w["pts"] if k == -1 else w["pts"][::-1]):
                if np.hypot(*(Q[-1] - np.array(w["pts"][k]))) > STEP:
                    continue
                # the mouth is where the land, having gone down the cut, rises again onto the tunnel's cover (the LiDAR
                # sees its roof; 6-14 m short of the mapped portal): the track stops there, under the cover after it
                lv = level(Q)
                zm = np.minimum.accumulate(lv)
                ke = int(np.flatnonzero(lv - zm < 0.4).max())
                Qf, Q, zb = Q, Q[:ke + 1], zm[:ke + 1]
                _t, n = frames(Q)
                sur = np.array([0.5 * (gates.land(*(q + 9 * nn)) + gates.land(*(q - 9 * nn))) for q, nn in zip(Q, n)])
                cut = sur - zb > 0.3
                tp = np.array(tw["pts"]) if tuple(tw["pts"][0]) == tuple(w["pts"][k]) else np.array(tw["pts"][::-1])
                out.append({"id": w["id"], "Qrun": Qf, "Q": Q, "zb": zb, "sur": sur, "cut": cut,
                            "tunnel": np.r_[Qf[ke:], tp[1:]],
                            "cover": COVER.get(str(tw["id"]), 0.0) + (len(Qf) - 1 - ke) * STEP})
    return out


def bed_limits(Q, C):
    """How far a track's bed may reach either side before it would lip over a cutting's wall (WALL_U + 0.4 from the
    cut track's centre): the bed stops 0.1 m short of it, never inside the sleepers' 1.45 m."""
    lf, rt = np.full(len(Q), 9.0), np.full(len(Q), 9.0)
    if not len(C):
        return lf, rt
    _t, n = frames(Q)
    for i, (q, nn) in enumerate(zip(Q, n)):
        d = C - q
        dist = np.hypot(d[:, 0], d[:, 1])
        k = dist < 9.0
        if not k.any():
            continue
        side = d[k] @ nn
        reach = np.maximum(np.abs(side) - (WALL_U + 0.5), 1.45)
        if (side > 0).any():
            rt[i] = min(rt[i], reach[side > 0].min())
        if (side < 0).any():
            lf[i] = min(lf[i], reach[side < 0].min())
    return lf, rt


def cut_walls(g, r):
    """A cutting's two concrete walls, from the track bed up to 0.25 m over the land beside (a coping 0.35 m wide on
    top); at the portal a head wall across with the tunnel's dark mouth and a dark box behind it; past the portal the
    tunnel's cover, the pale strip on Earth, flat on the land."""
    Q, zb, sur, cut = r["Q"], r["zb"], r["sur"], r["cut"]
    _t, n = frames(Q)
    up = np.array([0, 0, 1.0])
    idx = np.flatnonzero(cut)
    if len(idx) < 2:
        return
    top = sur + 0.25
    for side in (-1, 1):
        for i, j in zip(idx, idx[1:]):
            if j != i + 1:
                continue
            P = lambda k, u, z: np.r_[Q[k] + n[k] * u, z]
            ui, uo = side * WALL_U, side * (WALL_U + 0.35)
            g.quad("cut_wall", [P(i, ui, zb[i] - 0.1), P(j, ui, zb[j] - 0.1), P(j, ui, top[j]), P(i, ui, top[i])],
                   out=np.r_[-side * n[i], 0])
            g.quad("cut_wall", [P(i, ui, top[i]), P(j, ui, top[j]), P(j, uo, top[j]), P(i, uo, top[i])], out=up)
            g.quad("cut_wall", [P(i, uo, sur[i] - 0.3), P(j, uo, sur[j] - 0.3), P(j, uo, top[j]), P(i, uo, top[i])],
                   out=np.r_[side * n[i], 0])
    # the cut's shallow end: the walls' ends
    k = idx[0]
    for side in (-1, 1):
        a, b = Q[k] + n[k] * side * WALL_U, Q[k] + n[k] * side * (WALL_U + 0.35)
        g.quad("cut_wall", [np.r_[a, zb[k] - 0.1], np.r_[b, zb[k] - 0.1], np.r_[b, top[k]], np.r_[a, top[k]]],
               out=np.r_[Q[k] - Q[min(k + 1, len(Q) - 1)], 0])
    # the portal: the run's last sample
    p, t = Q[-1], Q[-1] - Q[-2]
    t = t / np.linalg.norm(t); nn = np.array([-t[1], t[0]])
    z0, z1 = zb[-1] - 0.1, top[-1]
    zo = max(zb[-1] + TOP + RAIL_H + 1.0, sur[-1] - 0.45)          # the mouth's top: the cover's slab 0.7 m over it
    H = lambda u, z, a=0.0: np.r_[p + nn * u + t * a, z]
    face = -t
    for u0, u1, za, zc in ((-(WALL_U + 0.35), -2.3, z0, z1), (2.3, WALL_U + 0.35, z0, z1), (-2.3, 2.3, zo, z1)):
        g.quad("cut_wall", [H(u0, za), H(u1, za), H(u1, zc), H(u0, zc)], out=np.r_[face, 0])
    D = 8.0
    for u in (-2.3, 2.3):                                          # the tunnel's walls, roof and far end, all dark
        g.quad("tunnel", [H(u, z0, 0), H(u, z0, D), H(u, zo, D), H(u, zo, 0)], out=np.r_[-np.sign(u) * nn, 0])
    g.quad("tunnel", [H(-2.3, zo, 0), H(2.3, zo, 0), H(2.3, zo, D), H(-2.3, zo, D)], out=-up)
    g.quad("tunnel", [H(-2.3, z0, D), H(2.3, z0, D), H(2.3, zo, D), H(-2.3, zo, D)], out=np.r_[face, 0])
    # the cover: from the portal along the tunnel way, 6.6 m wide, flat on the land
    L = r["cover"]
    if L > 0:
        T = r["tunnel"]
        seg = np.hypot(*np.diff(T, axis=0).T); s = np.r_[0, np.cumsum(seg)]
        ss = np.linspace(0, min(L, s[-1]), max(2, int(L // 2) + 1))
        C = np.c_[np.interp(ss, s, T[:, 0]), np.interp(ss, s, T[:, 1])]
        _tc, nc = frames(C)
        zc = np.array([max(gates.land(*c), gates.land(*(c + 3.3 * m)), gates.land(*(c - 3.3 * m))) + 0.16
                       for c, m in zip(C, nc)])
        zc = np.maximum(zc, top[-1] - 0.25 + 0.16)
        A = [np.r_[c - 3.3 * m, z] for c, m, z in zip(C, nc, zc)]
        B = [np.r_[c + 3.3 * m, z] for c, m, z in zip(C, nc, zc)]
        strip(g, "ballast_cover", A, B, up)


def build():
    g = gates.Geo()
    g.mat("ballast", (tex_ballast(), (1.2, 1.2)))
    g.mat("sleeper", (noisy(32, 32, (108, 99, 91), 5), (2.6, 0.24)))
    g.mat("rail_head", (noisy(8, 8, (140, 138, 134), 3), (1.0, 1.0)))
    g.mat("rail_web", (noisy(8, 8, (60, 52, 46), 3), (1.0, 1.0)))
    g.mat("mast", (noisy(16, 16, (115, 112, 108), 4), (1.0, 1.0)))
    g.mat("wire", (noisy(8, 8, (46, 44, 42), 2), (1.0, 1.0)))
    g.mat("cut_wall", (noisy(16, 16, (150, 147, 140), 5), (1.0, 1.0)))
    g.mat("tunnel", (noisy(8, 8, (14, 14, 15), 1), (1.0, 1.0)))
    g.mat("ballast_bed", (tex_ballast(seed=9), (1.2, 1.2)))                # "ballast_": the open sky light too
    g.mat("ballast_cover", (noisy(32, 32, (118, 104, 86), 7), (2.0, 2.0)))   # "ballast_" so it takes the open sky light
    ways = load_ways()
    print("moved off builder 2's wall:", wall_shift(ways))
    ramps = cuttings(ways, load_ways(tunnels=True))
    C = np.concatenate([r["Q"][r["cut"]] for r in ramps]) if ramps else np.zeros((0, 2))
    # the main lines first, each later way 1.2 cm over the ones before (a turnout's ways share their first metres)
    ways.sort(key=lambda w: (w.get("service") == "crossover", -len(w["pts"])))
    lines = []
    for i, w in enumerate(ways):
        own = [r for r in ramps if r["id"] == w["id"]]
        for Q in runs(w["pts"]):
            if own and len(Q) == len(own[0]["Qrun"]) and np.allclose(Q, own[0]["Qrun"]):
                r = own[0]
                lm = np.where(r["cut"], WALL_U - 0.1, 9.0)
                Q = r["Q"]
                zb = track(g, Q, 0.012 * i, (lm, lm), r["zb"])
            else:
                zb = track(g, Q, 0.012 * i, bed_limits(Q, C))
            if w.get("service") != "crossover":
                lines.append((Q, zb))
    for r in ramps:
        cut_walls(g, r)
    corridor_floor(g, lines, ramps)
    masts(g, lines)
    far = [Q for w in ways if w.get("service") != "crossover" for Q in runs(w["pts"], R_MAX, R_MASTS)]
    masts(g, [(Q, level(Q)) for Q in far])
    return g


def export(g, path):
    import trimesh
    scene = trimesh.Scene()
    for m, (V, U, Fc) in g.parts.items():
        im, _tile, rough, metal = g.mats[m]
        V = np.array(V, float)
        v = np.c_[V[:, 0], V[:, 2], -V[:, 1]]
        mesh = trimesh.Trimesh(vertices=v, faces=np.array(Fc), vertex_normals=gates.normals(v, np.array(Fc)), process=False)
        mesh.visual = trimesh.visual.TextureVisuals(uv=np.array(U, float), material=trimesh.visual.material.PBRMaterial(
            name="rail_" + m, baseColorTexture=im, roughnessFactor=rough, metallicFactor=metal, doubleSided=False))
        scene.add_geometry(mesh, node_name="rail_" + m, geom_name="rail_" + m)
    scene.export(path, include_normals=True)
    print("wrote", path, sum(len(p[2]) for p in g.parts.values()), "triangles,",
          {m: len(p[2]) for m, p in g.parts.items()})


if __name__ == "__main__":
    export(build(), sys.argv[1] if len(sys.argv) > 1 else OUT)
