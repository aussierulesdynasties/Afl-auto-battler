"""Slab edges on the MCG's outside walls (MCG flagship, model rebuild).

The model's walls are flat planes with the floors painted on, so from any angle but square-on they
read as boxes. From Google Earth every stand's back wall shows a projecting slab edge at each floor,
throwing a line of shade. This cuts every outside wall of the model (its fac_*, backclad,
backglass and uc_back faces) at each floor, LEVEL m apart, and lays a ledge DEPTH m deep along the
cut: top, face and underside, in the wall's concrete grey. Writes assets/grounds/mcg/ledges.bin
(per vertex x, y, z, normal, colour; float32, glTF metres) for GroundModels.PARTS.

    python3 tools/grounds/mcg/ledges.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_tris import load  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
GLB = os.path.join(ROOT, "assets", "grounds", "mcg", "mcg.glb")
OUT = os.path.join(ROOT, "assets", "grounds", "mcg", "ledges.bin")

WALLS = ("fac_", "backclad", "backglass", "uc_back")
# The east and south-east concrete blocks and stair towers (Gates 4 to 6) are flat precast walls: the Gate 5 photo
# (Flickr, May 2025), the Gate 4 photo (Sept 2026) and Google Earth show no slab edge standing out. Ledges cut
# there read as loose white fins on the PC GPU check (2026-11-30), so these walls get none.
FLAT = ("fac_plant", "fac_east", "fac_eslot", "fac_se", "fac_se_p", "fac_podium", "fac_stair",
        # (22 Dec) the west blocks by Gate 1: their floor lines are thin joints, painted at their own heights
        "fac_wclad", "fac_tan", "fac_tan_a", "fac_tan_b", "fac_tan_c", "fac_slot", "fac_g1glass", "fac_sheet", "fac_cover",
        "fac_swpale")  # (17 Dec C6, builder 2) the pale SW wall: flat in Google Earth, its painted windows crossed
# The two screens' housings (mesh "screens", its back fac_blue) hold no floors: whole-run cuts laid 29 m slab edges up
# both their backs (builder 2, 16 Dec 02:18).
NO_FLOORS = ("screens",)
# (17 Dec D2, fec7e660) walls whose floors are painted at their own levels (m above the plaza): the dark clad blocks
# behind the MCC (b 310-326.4) have pale floor lines at 9.35 and 15.0 (Google Earth: two lines a block, 5.6 m floors);
# the 3.6 m grid's edges ran through their windows (his D2 'odd pattern on wall')
FLOORS = {"fac_nwdark": (9.35, 15.0)}
# (22 Dec) behind the masts, bearings 282 round to 62, the blocks under the decks are flat cladding too: no slab edge
# stands out of them in Google Earth, all round that side
BARE = (282.0, 62.0)
FIRST = 4.2          # the first floor's slab, m above the plaza
LEVEL = 3.6          # floor to floor
DEPTH = 0.45         # how far a slab edge stands out
THICK = 0.32
MIN_LEN = 1.2        # shorter cuts (a triangle's tip) get no ledge
CONCRETE = (0.70, 0.70, 0.68)
GLASS_EDGE = (0.50, 0.52, 0.54)   # slab edges across a glass wall: the mullions' grey
GLASS_IN = 0.15      # a glass wall's slab edge stands this far inside the glass


def cut(t, h):
    """The segment where triangle t crosses the plane y = h, or None."""
    pts = []
    for i in range(3):
        a, b = t[i], t[(i + 1) % 3]
        if (a[1] - h) * (b[1] - h) < 0:
            s = (h - a[1]) / (b[1] - a[1])
            pts.append(a + (b - a) * s)
    return (pts[0], pts[1]) if len(pts) == 2 else None


def main():
    _, meshes = load(GLB)
    # Every cut first, then joined: a wall split into many thin triangles cuts into short pieces, and judging each
    # piece on its own length dropped the short ones, leaving the slab edge as loose dashes (PC check, 2026-11-30).
    cuts = []   # (p0, p1, outward normal, colour)
    for name, mat, tris in meshes:
        if not mat.startswith(WALLS) or mat in FLAT or name in NO_FLOORS:
            continue
        col = GLASS_EDGE if "glass" in mat else CONCRETE
        nr = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        ln = np.linalg.norm(nr, axis=1)
        for t, n, l in zip(tris, nr, ln):
            if l < 1e-6 or abs(n[1]) / l > 0.2:
                continue
            c = t.mean(axis=0)
            b = np.degrees(np.arctan2(c[0], -c[2])) % 360
            if b >= BARE[0] or b < BARE[1]:
                continue
            o = np.array([n[0], 0.0, n[2]])
            o /= np.linalg.norm(o)
            lo, hi = t[:, 1].min(), t[:, 1].max()
            fl = next((v for k_, v in FLOORS.items() if mat.startswith(k_)), None)  # (17 Dec D2, fec7e660)
            if fl is not None:
                hs = [h for h in fl if lo + 0.6 <= h < hi - 0.6]
            else:
                k = int(np.ceil((lo + 0.6 - FIRST) / LEVEL)); hs = []
                while FIRST + k * LEVEL < hi - 0.6:
                    hs.append(FIRST + k * LEVEL); k += 1
            for h in hs:
                seg = cut(t, h)
                if seg is not None and np.linalg.norm(seg[1] - seg[0]) > 1e-3:
                    cuts.append((seg[0], seg[1], o, col))
    # A two-sided wall (each face twice, wound both ways) is a free-standing panel: its back copy laid a ledge out in the
    # air in front of the glass (the tier-end panels at f34, the 16 Dec join). A cut whose middle lies on a cut facing the
    # other way is dropped if it faces the ground, and on glass both go (a slab inside a lone pane pokes out its back).
    cell = lambda p: (round(float(p[1]), 1), int(p[0] // 2), int(p[2] // 2))
    grid = {}
    for i, (p0, p1, o, _) in enumerate(cuts):
        grid.setdefault(cell((p0 + p1) / 2), []).append(i)
    back = set()
    for i, (p0, p1, o, col) in enumerate(cuts):
        m = (p0 + p1) / 2
        if col != GLASS_EDGE and o[0] * m[0] + o[2] * m[2] >= 0:
            continue
        y, cx, cz = cell(m)
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                for j in grid.get((y, cx + dx, cz + dz), []):
                    q0, q1, o2, _ = cuts[j]
                    if np.dot(o, o2) > -0.985:
                        continue
                    s = q1 - q0
                    f = np.clip(np.dot(m - q0, s) / (np.dot(s, s) + 1e-12), 0.0, 1.0)
                    if np.linalg.norm(q0 + s * f - m) < 0.02:
                        back.add(i)
    twins = len(back)
    cuts = [c for i, c in enumerate(cuts) if i not in back]
    # Join cuts that meet end to end (same level, same facing within 10 degrees); a run shorter than MIN_LEN gets none.
    key = lambda p: (round(float(p[0]), 2), round(float(p[1]), 2), round(float(p[2]), 2))
    parent = list(range(len(cuts)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    ends = {}
    for i, (p0, p1, o, _) in enumerate(cuts):
        for p in (p0, p1):
            for j in ends.get(key(p), []):
                if np.dot(cuts[j][2], o) > 0.985:
                    parent[find(i)] = find(j)
            ends.setdefault(key(p), []).append(i)
    run = {}
    for i, (p0, p1, _, _) in enumerate(cuts):
        run[find(i)] = run.get(find(i), 0.0) + float(np.linalg.norm(p1 - p0))
    # Each run as one piece per straight stretch: pieces in line (within about 1 degree) are merged, which keeps
    # the ledge mesh to a few thousand triangles.
    groups = {}
    for i in range(len(cuts)):
        if run[find(i)] >= MIN_LEN:
            groups.setdefault(find(i), []).append(i)
    pieces = []
    ntrim = 0
    for idx in groups.values():
        at = {}
        for i in idx:
            for e in (0, 1):
                at.setdefault(key(cuts[i][e]), []).append((i, e))
        left = set(idx)
        while left:
            # start a chain from a piece with a free end if there is one
            i0 = next((i for i in left if any(len(at[key(cuts[i][e])]) == 1 for e in (0, 1))), next(iter(left)))
            e0 = 0 if len(at[key(cuts[i0][0])]) == 1 else 1
            chain, i, e = [], i0, e0
            while i is not None and i in left:
                left.discard(i)
                a, b = cuts[i][e], cuts[i][1 - e]
                chain.append((a, b, cuts[i][2], cuts[i][3]))
                nxt = [(j, f) for j, f in at[key(b)] if j != i and j in left]
                i, e = nxt[0] if nxt else (None, 0)
            # a piece keeps its own wall's colour: a run from glass onto concrete took the colour (and the glass's set-back)
            # of whichever cut its chain began at, and the f30 wall's concrete slab edges went in behind the wall
            p_ = len(pieces)
            a, b, o, col = chain[0]
            for c, d, o2, col2 in chain[1:]:
                u, v = b - a, d - c
                if col2 == col and np.dot(u, v) / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-9) > 0.9998:
                    b = d
                else:
                    pieces.append((a, b, o, col))
                    a, b, o, col = c, d, o2, col2
            pieces.append((a, b, o, col))
            # (17 Dec C6, builder 2) a slab edge set in behind glass stops GLASS_IN + DEPTH short of a free end (no other
            # wall's cut meets it): at the pale SW wall's corner (flat now) its tip poked out as a dark spike (C8's view)
            for j_, pt_, sg_ in ((p_, chain[0][0], 0), (len(pieces) - 1, chain[-1][1], 1)):
                a_, b_, o_, c_ = pieces[j_]
                if c_ != GLASS_EDGE or len(ends.get(key(pt_), [])) != 1:
                    continue
                u_ = b_ - a_; L_ = float(np.linalg.norm(u_)); T_ = GLASS_IN + DEPTH
                if L_ <= T_ + 0.05:
                    continue
                u_ = u_ / L_
                pieces[j_] = (a_ + u_ * T_, b_, o_, c_) if sg_ == 0 else (a_, b_ - u_ * T_, o_, c_)
                ntrim += 1
    print('C6 glass slab edge ends pulled back from a free end:', ntrim)
    # (18 Dec B6LDG, roof 6be6c9b3) a slab edge stops where a flat wall crosses it at its own level: the Gate 4 and 5
    # towers' sides run back through the glass behind them to the recess's back glass, and the front glass's slab edges
    # inside the Gate 4 south tower ran on 6 cm out through its side into the recess (his B6: grey slivers in the
    # tower's dark bands). Each piece is cut at every crossing (both its edges, where they stand after the glass's
    # set-back); an end left beyond the last crossing shorter than MIN_LEN goes, as a run shorter than MIN_LEN does
    xw = {}
    for _, mat, tris in meshes:
        if mat not in FLAT:
            continue
        nr = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]); ln = np.linalg.norm(nr, axis=1)
        for t, n, l in zip(tris, nr, ln):
            if l < 1e-6 or abs(n[1]) / l > 0.2:
                continue
            lo, hi = float(t[:, 1].min()), float(t[:, 1].max())
            for hy in {round(float(p[0][1]), 3) for p in pieces}:
                if lo < hy - THICK / 2 < hi:
                    sg = cut(t, hy - THICK / 2)
                    if sg is not None:
                        xw.setdefault(hy, []).append((sg[0][[0, 2]], sg[1][[0, 2]]))
    gx = {}
    for hy, ws in xw.items():
        for k, (w0, w1) in enumerate(ws):
            for cx in range(int(min(w0[0], w1[0]) // 4), int(max(w0[0], w1[0]) // 4) + 1):
                for cz in range(int(min(w0[1], w1[1]) // 4), int(max(w0[1], w1[1]) // 4) + 1):
                    gx.setdefault((hy, cx, cz), set()).add(k)

    def xing(p, q, w0, w1):  # the parameter on p -> q where it crosses w0 -> w1 (plan), or None
        d, e = q - p, w1 - w0; den = d[0] * e[1] - d[1] * e[0]
        if abs(den) < 1e-12:
            return None
        f = w0 - p; t = (f[0] * e[1] - f[1] * e[0]) / den; u = (f[0] * d[1] - f[1] * d[0]) / den
        return t if 1e-6 < t < 1 - 1e-6 and -1e-6 <= u <= 1 + 1e-6 else None
    kept, nx_, nd_ = [], 0, []
    for a, b, o, col in pieces:
        hy = round(float(a[1]), 3); ws = xw.get(hy, [])
        sb = GLASS_IN + DEPTH if col == GLASS_EDGE else 0.0
        e0 = [(a - o * sb)[[0, 2]], (b - o * sb)[[0, 2]]]; e1 = [(a - o * sb + o * DEPTH)[[0, 2]], (b - o * sb + o * DEPTH)[[0, 2]]]
        cand = set()
        x0, x1 = min(e0[0][0], e0[1][0], e1[0][0], e1[1][0]), max(e0[0][0], e0[1][0], e1[0][0], e1[1][0])
        z0, z1 = min(e0[0][1], e0[1][1], e1[0][1], e1[1][1]), max(e0[0][1], e0[1][1], e1[0][1], e1[1][1])
        for cx in range(int(x0 // 4), int(x1 // 4) + 1):
            for cz in range(int(z0 // 4), int(z1 // 4) + 1):
                cand |= gx.get((hy, cx, cz), set())
        iv = []
        for k in cand:
            ts = [t for t in (xing(e0[0], e0[1], *ws[k]), xing(e1[0], e1[1], *ws[k])) if t is not None]
            if ts:
                iv.append((min(ts), max(ts)))
        if not iv:
            kept.append((a, b, o, col)); continue
        nx_ += len(iv); L = float(np.linalg.norm(b - a))
        f_ = min(iv); l_ = max(iv, key=lambda v: v[1])  # the first and the last crossing; the middle stays as it was
        s0, s1 = f_[0] * L < MIN_LEN, (1 - l_[1]) * L < MIN_LEN
        if s0 and s1 and f_[0] >= 1 - l_[1]:
            s0 = False  # a piece short both ways keeps its longer end
        elif s0 and s1:
            s1 = False
        t0, t1 = (f_[1] if s0 else 0.0), (l_[0] if s1 else 1.0)
        for d_, (u0, u1) in ((s0, (0.0, f_[0])), (s1, (l_[1], 1.0))):
            if d_:
                m_ = a + (b - a) * (u0 + u1) / 2
                nd_.append((round(float(np.degrees(np.arctan2(m_[0], -m_[2])) % 360), 4),
                            round(float(np.hypot(m_[0], m_[2])), 2), hy, round((u1 - u0) * L, 3)))
        if t1 - t0 > 1e-9:
            kept.append((a + (b - a) * t0, a + (b - a) * t1, o, col))
    pieces = kept
    print('B6LDG slab edges crossed by a flat wall: %d crossings, %d short ends dropped (b, r, y, m): %s' % (nx_, len(nd_), nd_))
    out = []
    for p0, p1, o, col in pieces:
        # Across a glass wall the slab stands inside the glass, its edge GLASS_IN behind it (the director's fly-around
        # f34, 16 Dec, 43fdc94f 01:10 "slab edges inside the glass"): out in front they read as loose white blades
        # standing off the glass. A concrete wall's edge stands DEPTH out, as before.
        if col == GLASS_EDGE:
            p0, p1 = p0 - o * (GLASS_IN + DEPTH), p1 - o * (GLASS_IN + DEPTH)
        q0, q1 = p0 + o * DEPTH, p1 + o * DEPTH
        dn = np.array([0.0, -THICK, 0.0])
        up = np.array([0.0, 1.0, 0.0])
        quads = [((p0, p1, q1, q0), up), ((q0, q1, q1 + dn, q0 + dn), o), ((q0 + dn, q1 + dn, p1 + dn, p0 + dn), -up)]
        for (a, b, c, d), nn in quads:
            # Wind each face so it fronts its normal.
            if np.dot(np.cross(b - a, c - a), nn) < 0:
                a, b, c, d = d, c, b, a
            for p in (a, b, c, a, c, d):
                out.append(list(p) + list(nn) + list(col))
    a = np.array(out, "<f4")
    a.tofile(OUT)
    print("cuts", len(cuts), "pieces", len(pieces), "ledge triangles", len(a) // 3, "two-sided back faces left uncut",
          twins)


if __name__ == "__main__":
    main()
