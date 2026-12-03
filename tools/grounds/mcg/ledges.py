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
FLAT = ("fac_plant", "fac_east", "fac_eslot", "fac_se", "fac_se_p", "fac_podium", "fac_stair")
FIRST = 4.2          # the first floor's slab, m above the plaza
LEVEL = 3.6          # floor to floor
DEPTH = 0.45         # how far a slab edge stands out
THICK = 0.32
MIN_LEN = 1.2        # shorter cuts (a triangle's tip) get no ledge
CONCRETE = (0.70, 0.70, 0.68)
GLASS_EDGE = (0.50, 0.52, 0.54)   # slab edges across a glass wall: the mullions' grey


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
        if not mat.startswith(WALLS) or mat in FLAT:
            continue
        col = GLASS_EDGE if "glass" in mat else CONCRETE
        nr = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        ln = np.linalg.norm(nr, axis=1)
        for t, n, l in zip(tris, nr, ln):
            if l < 1e-6 or abs(n[1]) / l > 0.2:
                continue
            o = np.array([n[0], 0.0, n[2]])
            o /= np.linalg.norm(o)
            lo, hi = t[:, 1].min(), t[:, 1].max()
            k = int(np.ceil((lo + 0.6 - FIRST) / LEVEL))
            while FIRST + k * LEVEL < hi - 0.6:
                seg = cut(t, FIRST + k * LEVEL)
                k += 1
                if seg is not None and np.linalg.norm(seg[1] - seg[0]) > 1e-3:
                    cuts.append((seg[0], seg[1], o, col))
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
            a, b, o, col = chain[0]
            for c, d, o2, _ in chain[1:]:
                u, v = b - a, d - c
                if np.dot(u, v) / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-9) > 0.9998:
                    b = d
                else:
                    pieces.append((a, b, o, col))
                    a, b, o = c, d, o2
            pieces.append((a, b, o, col))
    out = []
    for p0, p1, o, col in pieces:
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
    print("cuts", len(cuts), "pieces", len(pieces), "ledge triangles", len(a) // 3)


if __name__ == "__main__":
    main()
