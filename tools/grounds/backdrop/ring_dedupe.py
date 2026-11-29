"""Leave out of a backdrop every building the game's own ring round the ground already draws (#2347, the 1,024 m join).

    python3 ring_dedupe.py <slug> [--check] [part1.glb part2.glb ...]   (default: assets/grounds/<slug>/<slug>_backdrop_part*.glb)

Why. The ring (GroundModels._add_buildings) draws each building of the ground's buildings.bin whose middle (the mean of
its outline's points) is inside the ring's `outer`, whole; Marvel's towers style (_add_towers) draws every one, however
far. The backdrop was cut at the same circle by its own outlines, from another map, so a building that straddles the
circle can come twice: the ring's whole and the backdrop's own, in other walls and another roof, through each other.
At Geelong (pc4, 29 Nov) a cream block was cut diagonally by a grey shed at the circle to the south-east; at Marvel the
ring's towers stand to 1,330 m and the backdrop's again past 1,024 m.

What it does, in place: each connected part of a building mesh (walls, roofs, parapets, flashing, roof plant) leaves
the file when OVERLAP of its outline (its convex hull in plan) lies in the buildings the ring draws. Roofs, parapets and plant also leave with the walls they sit on. Nothing else changes, and nothing is
moved. The ring's buildings are the measured ones near the ground: where the two maps disagree the ring's is kept.
A big backdrop block
that only partly holds a smaller ring building (Marvel's Docklands blocks past 1,024 m) stays: leaving it out would
leave a hole, and the smaller one stands mostly inside it. Running it again finds nothing more to leave out. `--check` only reports what it would leave out.
"""
import glob
import os
import sys

import numpy as np
from shapely.geometry import MultiPoint, Polygon
from shapely.ops import unary_union
from shapely.strtree import STRtree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reland  # noqa: E402

OVERLAP = 0.5
WALLS = ("bg_bld_", "bg_clad_")
ON_WALLS = ("bg_roof_", "bg_flash_", "bg_parapets", "bg_station_roof")
NOT_BUILDINGS = ("pylon",)   # power pylons are lattice masts, not buildings


def _block(slug):
    src = open(os.path.join(reland.ROOT, "scripts", "ui", "match", "GroundModels.gd")).read()
    i = src.index('"%s": {' % slug, src.index("const SURROUNDS :="))
    depth, j = 0, src.index("{", i)
    for j in range(j, len(src)):
        depth += {"{": 1, "}": -1}.get(src[j], 0)
        if depth == 0:
            break
    return src[i:j]


def ring_buildings(slug, root=reland.ROOT):
    """The outlines the ring draws, as GroundModels._add_buildings reads buildings.bin and decides."""
    path = os.path.join(root, "assets", "grounds", slug, "buildings.bin")
    if not os.path.exists(path):
        return []
    reach = reland.surrounds_outer(slug)[0]
    if '"building_style": "towers"' in _block(slug):
        reach = float("inf")   # _add_towers draws every one
    buf = np.fromfile(path, "<f4")
    out, i = [], 0
    while i + 1 < len(buf):
        n, head = int(buf[i]), 2
        if n < 0:
            n, head = -n, 4
        pts = buf[i + head:i + head + 2 * n].reshape(n, 2).astype(float)
        i += head + 2 * n
        if n < 3 or np.hypot(*pts.mean(0)) > reach:
            continue
        p = Polygon(pts).buffer(0)
        if p.area > 1.0:
            out.append(p)
    return out


def kind(name):
    if any(k in name for k in NOT_BUILDINGS):
        return None
    if name.startswith(WALLS):
        return "walls"
    if name.startswith(ON_WALLS) or name == "bg_roof_plant":
        return "on"
    return None


def doubled(hull, ring, tree):
    """True when the ring's buildings cover OVERLAP of the hull: the ring already draws that building."""
    near = [ring[j] for j in tree.query(hull)]
    return bool(near) and hull.intersection(unary_union(near)).area >= OVERLAP * hull.area


def dedupe(glbs, ring, check=False):
    """Leave the doubled parts out of the glbs (reland.Glb); returns [(glb path, mesh, parts out, parts kept)]."""
    if not ring:
        return []
    tree = STRtree(ring)
    parts = []   # (glb, prim index, kind, label array, hulls per label)
    for G in glbs:
        for pi, (name, pa, ia) in enumerate(G.prims):
            k = kind(name)
            if k is None or ia is None:
                continue
            P = G.read(pa)
            I = G.read(ia).reshape(-1, 3)
            n, lab = reland.components(P, I)
            hulls = [MultiPoint(P[np.unique(I[lab == c])][:, [0, 2]].astype(float)).convex_hull for c in range(n)]
            parts.append((G, pi, k, lab, hulls))
    out_walls, kept_walls = [], []
    drop = {}
    for G, pi, k, lab, hulls in parts:
        if k == "walls":
            d = [c for c, h in enumerate(hulls) if h.area > 1.0 and doubled(h, ring, tree)]
            drop[(id(G), pi)] = d
            out_walls += [hulls[c] for c in d]
            kept_walls += [h for c, h in enumerate(hulls) if c not in d and h.area > 1.0]
    gone = unary_union(out_walls) if out_walls else None
    stays = STRtree(kept_walls) if kept_walls else None

    def on_kept(h):   # a roof on walls that stay, stays with them
        return stays is not None and any(h.intersection(kept_walls[j]).area >= 0.5 * h.area for j in stays.query(h))

    for G, pi, k, lab, hulls in parts:
        if k == "on":
            d = []
            for c, h in enumerate(hulls):
                if h.area > 1.0 and doubled(h, ring, tree) and not on_kept(h):
                    d.append(c)
                elif gone is not None and h.intersection(gone).area >= 0.5 * max(h.area, 1e-6):
                    d.append(c)   # (a thin part's hull can be a line: area 0, it rides with its walls only)
                elif h.area <= 1.0 and gone is not None and h.distance(gone) < 0.05 and h.within(gone.buffer(0.05)):
                    d.append(c)
            drop[(id(G), pi)] = d
    report = []
    for G, pi, k, lab, hulls in parts:
        d = drop.get((id(G), pi), [])
        if not d:
            continue
        name, pa, ia = G.prims[pi]
        report.append((G.path, name, len(d), len(hulls) - len(d)))
        if check:
            continue
        I = G.read(ia).reshape(-1, 3)
        keep = ~np.isin(lab, d)
        a = G.J["accessors"][ia]
        v = G.J["bufferViews"][a["bufferView"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        b = np.ascontiguousarray(I[keep].ravel(), reland.CT[a["componentType"]]).tobytes()
        G.bin[off:off + len(b)] = b
        a["count"] = int(keep.sum()) * 3
        a.pop("min", None)
        a.pop("max", None)
    return report


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    check = "--check" in sys.argv
    slug, files = args[0], args[1:]
    if not files:
        files = sorted(glob.glob(os.path.join(reland.ROOT, "assets", "grounds", slug, "%s_backdrop_part*.glb" % slug)))
    ring = ring_buildings(slug)
    glbs = [reland.Glb(f) for f in files]
    report = dedupe(glbs, ring, check)
    for path, name, n, kept in report:
        print("%s %-34s %s %d parts (%d kept)" % (os.path.basename(path), name, "would leave out" if check else "left out", n, kept))
    print("%s: %d ring buildings, %d parts %s" % (slug, len(ring), sum(r[2] for r in report),
                                                   "doubled" if check else "left out"))
    if not check:
        touched = {r[0] for r in report}
        for G in glbs:
            if G.path in touched:
                G.save()


if __name__ == "__main__":
    main()
