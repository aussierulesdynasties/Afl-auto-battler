"""Marvel Stadium's misshapen background buildings past the ring, redrawn from their OpenStreetMap outlines (#2347).

    python3 tools/grounds/marvel/far_buildings.py tile.osm [tile.osm ...]     (the API's map tiles over +-1.65 km)

Why. A few of the background scene's buildings between 1,000 and 1,650 m came out of its reduction with the wrong
outline: a long Southbank shed as a triangle, a block as a wedge (the circle's satellite check, 29 Nov). Each background
building there whose plan matches its mapped outlines poorly (intersection over union under MATCH) is replaced: its
mapped outlines go into buildings.bin, which the ring draws in the towers style however far (GroundModels._add_towers),
and ring_dedupe.py then leaves the scene's own copy out. Heights: OSM's `height`, else `building:levels` at LEVEL m,
else the scene's own height for that building (Overture's, which it was built from).

Run after surrounds.py (which writes buildings.bin) and before ring_dedupe.py; records are appended, and an outline
the file already holds by half is never added again, so a second run adds nothing.
Map data (c) OpenStreetMap contributors, ODbL.
"""
import glob
import math
import os
import sys

import numpy as np
from shapely.geometry import MultiPoint, Polygon
from shapely.ops import unary_union
from shapely.strtree import STRtree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
sys.path.insert(0, HERE)
import far_bridges  # noqa: E402  (its OSM reader and the model's frame)
import reland  # noqa: E402

ASSETS = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel")
R_MIN, R_MAX = 1000.0, 1650.0
MATCH = 0.85   # the map outline is the measured one: a plan that covers under 85% of it is redrawn (29 Nov: 0.6 let wedges by)
LEVEL = 3.4


def read_bin(path):
    buf = np.fromfile(path, "<f4")
    out, i = [], 0
    while i + 1 < len(buf):
        n, head = int(buf[i]), 2
        if n < 0:
            n, head = -n, 4
        pts = buf[i + head:i + head + 2 * n].reshape(n, 2).astype(float)
        i += head + 2 * n
        if n >= 3:
            p = Polygon(pts).buffer(0)
            if p.area > 1.0:
                out.append(p)
    return buf, out


def osm_height(t):
    try:
        return float(t["height"].split()[0])
    except (KeyError, ValueError):
        pass
    try:
        return float(t["building:levels"]) * LEVEL
    except (KeyError, ValueError):
        return None


def main():
    nodes, ways = far_bridges.load(sys.argv[1:])
    osm = []
    for wid, (t, refs) in ways.items():
        if "building" not in t or len(refs) < 4 or refs[0] != refs[-1] or not all(r in nodes for r in refs):
            continue
        p = Polygon([nodes[r] for r in refs]).buffer(0)
        if p.area > 4 and R_MIN - 100 < math.hypot(*p.centroid.coords[0]) < R_MAX + 100:
            osm.append((p, osm_height(t)))
    tree = STRtree([o[0] for o in osm])
    path = os.path.join(ASSETS, "buildings.bin")
    buf, have = read_bin(path)
    have_tree = STRtree(have) if have else None
    added = []
    for f in sorted(glob.glob(os.path.join(ASSETS, "marvel_backdrop_part*.glb"))):
        G = reland.Glb(f)
        for name, pa, ia in G.prims:
            if not name.startswith(("bg_bld_", "bg_clad_")) or "pylon" in name or ia is None:
                continue
            P = G.read(pa)
            I = G.read(ia).reshape(-1, 3)
            if not len(I):
                continue
            k, lab = reland.components(P, I)
            for c in range(k):
                T = I[lab == c]
                if not len(T):
                    continue
                V = P[np.unique(T)]
                if not R_MIN < math.hypot(*V[:, [0, 2]].mean(0)) < R_MAX:
                    continue
                hull = MultiPoint(V[:, [0, 2]].astype(float)).convex_hull
                if hull.area < 20:
                    continue
                near = [j for j in tree.query(hull) if osm[j][0].intersection(hull).area > 0.1 * min(osm[j][0].area, hull.area)]
                if not near:
                    continue
                U = unary_union([osm[j][0] for j in near])
                if hull.intersection(U).area / hull.union(U).area >= MATCH:
                    continue
                for j in near:
                    p, h = osm[j]
                    if have_tree is not None and any(p.intersection(have[q]).area >= 0.5 * p.area for q in have_tree.query(p)):
                        continue
                    if any(p.equals(a) for a, _ in added):
                        continue
                    added.append((p, h if h else float(np.ptp(V[:, 1]))))
    recs = []
    for p, h in added:
        ring = np.asarray(p.exterior.coords, float) if p.geom_type == "Polygon" else np.asarray(max(p.geoms, key=lambda g: g.area).exterior.coords, float)
        recs.append(np.r_[len(ring), h, ring.ravel()].astype("<f4"))
    if recs:
        np.concatenate([buf.astype("<f4")] + recs).tofile(path)
    print("buildings.bin: %d outlines added (%d already there)" % (len(added), len(have)))


if __name__ == "__main__":
    main()
