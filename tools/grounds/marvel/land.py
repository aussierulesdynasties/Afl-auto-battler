"""Marvel's real land, in the model's own frame (x east, y north of the pitch centre, z up; model z = metres above
sea level - 2.6, the turf at 8 m above sea level standing at z 5.4).

Two jobs:
- `python3 tools/grounds/marvel/land.py export` writes assets/grounds/marvel/terrain.bin (GroundTerrain.gd's format)
  from the shared terrain tool (tools/grounds/terrain, PR #2072: Geoscience Australia's 5 m LiDAR DEM, CC BY 4.0).
  That tool's Marvel grid is centred 15.0 m north and 2.3 m west of our pitch centre, and its datum is the LiDAR's
  7.625 m above sea level at its own centre; the file is resampled onto our centre and referred to Google Earth's turf
  (8 m above sea level), so that the game's `floor_y + height` is model z = sea level - 2.6, the frame every Marvel
  height was measured in.
- `z(x, y)` reads that file back for the build scripts (landmarks.py, surrounds.py, parts2.py), so the streets,
  the rail yard and every building's foot stand on the same land the game's ring does.

Checked against Google Earth on 2026-11-23: five ground picks by NAB and Wurundjeri Way (view c_e) all read 7 m
above sea level; the LiDAR gives 7.1 there.
"""
import math
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
BIN = os.path.join(ROOT, "assets", "grounds", "marvel", "terrain.bin")
FLOOR_Z = 5.4          # the turf in the model (GroundModels.FIT["marvel"][2])
TURF_ASL = 8.0         # Google Earth's turf, 5 spots
LAT0, LON0 = -37.816495302702705, 144.9475565216216   # our pitch centre (the frame of every Google Earth pick)


def export():
    sys.path.insert(0, os.environ.get("TERRAIN_DIR", os.path.join(ROOT, "tools", "grounds", "terrain")))
    import terrain
    T = terrain.load("marvel")
    g = terrain.grounds()["marvel"]
    kx = 111320.0 * math.cos(math.radians(LAT0))
    dx = (LON0 - g["lon"]) * kx          # our centre in the tool's frame
    dy = (LAT0 - g["lat"]) * 110574.0
    shift = T.meta["datum_source_m"] - TURF_ASL
    FH, FS, CH, CS = 1000.0, 5.0, 3000.0, 20.0
    r = np.arange(-FH, FH + FS / 2, FS)
    X, Y = np.meshgrid(r, r)
    fine = T.height(X + dx, Y + dy) + shift
    r = np.arange(-CH, CH + CS / 2, CS)
    X, Y = np.meshgrid(r, r)
    coarse = terrain.source_heights(g, X + dx, Y + dy) - TURF_ASL
    with open(BIN, "wb") as f:
        f.write(np.array([FH, FS, fine.shape[0], CH, CS, coarse.shape[0], 0, 0], np.float32).tobytes())
        for G in (fine, coarse):
            G = np.nan_to_num(G, nan=0.0)
            assert np.abs(G).max() < 327, "land beyond the int16 centimetre range"
            f.write(np.round(G * 100).astype("<i2").tobytes())
    print(BIN, "offset", round(dx, 2), round(dy, 2), "datum shift", round(shift, 3))


_G = None


def _grid():
    global _G
    if _G is None:
        b = open(BIN, "rb").read()
        fh, fs, nf = struct.unpack("<3f", b[:12])
        nf = int(nf)
        _G = (fh, fs, nf, np.frombuffer(b[32:32 + 2 * nf * nf], "<i2").reshape(nf, nf).astype(float) / 100.0)
    return _G


def z(x, y):
    """The land's model z at model (x, y) (scalars or arrays), bilinear on the 5 m grid."""
    fh, fs, n, h = _grid()
    px = np.clip((np.asarray(x, float) + fh) / fs, 0.0, n - 1.001)
    py = np.clip((np.asarray(y, float) + fh) / fs, 0.0, n - 1.001)
    i, j = px.astype(int), py.astype(int)
    fx, fy = px - i, py - j
    v = (h[j, i] * (1 - fx) * (1 - fy) + h[j, i + 1] * fx * (1 - fy) + h[j + 1, i] * (1 - fx) * fy
         + h[j + 1, i + 1] * fx * fy)
    return FLOOR_Z + v


def base(ring):
    """The lowest land under a footprint and its centroid (GroundTerrain.base): a building's foot."""
    p = np.asarray(ring, float)[:, :2]
    return float(min(np.min(z(p[:, 0], p[:, 1])), z(*p.mean(0))))


def newquay_water():
    """1 Dec 2026 (Marvel OPEN_ITEMS B7/B8): the LiDAR grid smooths the NewQuay quay out over the harbour, so the land
    stood 10-15 m past OpenStreetMap's water line and buried the marina's walkway. Inside the harbour (way 23368547)
    in the NewQuay box (x -560 to -330, y 60 to 260) no cell stands above the water (model z -2.6). Run after export."""
    sys.path.insert(0, HERE)
    import landmarks
    from shapely.geometry import Point, Polygon
    W = landmarks.osm_ways()
    water = Polygon(W["23368547"][1]).buffer(0)
    # never under a building (its foot stands on the land under it, land.base): cells within 6 m of one keep their height
    from shapely.ops import unary_union
    near = []
    for tags, ring in W.values():
        if isinstance(tags, dict) and tags.get("building") and len(ring) >= 3:
            try:
                P = Polygon(ring).buffer(0)
            except Exception:
                continue
            c = P.centroid
            if -600 < c.x < -300 and 30 < c.y < 300:
                near.append(P.buffer(6.0))
    keep = unary_union(near) if near else None
    b = open(BIN, "rb").read()
    fh, fs, nf = struct.unpack("<3f", b[:12])
    nf = int(nf)
    h = np.frombuffer(b[32:32 + 2 * nf * nf], "<i2").reshape(nf, nf).copy()
    n = 0
    for j in range(nf):
        y = -fh + j * fs
        if not 60.0 <= y <= 260.0:
            continue
        for i in range(nf):
            x = -fh + i * fs
            # pc15: the 5 m band behind the line goes too, under landmarks.quay_edge's paved strip, so the grid's
            # slope from land to water never shows as stair-steps past the quay wall
            if -560.0 <= x <= (-330.0 if water.contains(Point(x, y)) else -296.0) and FLOOR_Z + h[j, i] / 100.0 > -2.4 and (water.contains(Point(x, y))
                                                                               or (water.distance(Point(x, y)) < 5.0
                                                                                   and not (keep and keep.contains(Point(x, y))))):
                h[j, i] = int(round((-2.6 - FLOOR_Z) * 100))
                n += 1
    open(BIN, "wb").write(b[:32] + h.tobytes() + b[32 + 2 * nf * nf:])
    print("NewQuay: lowered", n, "cells to the water")


def south_wharf_water():
    """8 Dec 2026 (Marvel OPEN_ITEMS B6): by the south wharf plaza on Harbour Esplanade the same smoothing left the
    harbour bed 0.4-1.3 m above the water (model z -2.6) with the water painted on it, which buried the plaza ends of
    the two ferry jetties (their tops are at -2.1). Inside the harbour (way 23368547), and in the 5 m band behind its
    line (under the plaza's deck and landmarks.quay_edge's strip), cells within 8 m of the plaza or a jetty go down to
    the water; from there the drop is graded out over the next 30 m so no step shows. Run after newquay."""
    sys.path.insert(0, HERE)
    import landmarks
    import surrounds
    from shapely.geometry import Point, Polygon
    from shapely.ops import unary_union
    W = landmarks.osm_ways()
    water = Polygon(W["23368547"][1]).buffer(0)
    plaza = Polygon(surrounds.SUNSET_PLAZA).buffer(0)
    near = unary_union([plaza] + [Polygon(W[k][1]).buffer(0) for k in ("711957749", "711957750")])
    keep = []
    for tags, ring in W.values():
        if isinstance(tags, dict) and tags.get("building") and len(ring) >= 3:
            try:
                P = Polygon(ring).buffer(0)
            except Exception:
                continue
            if P.distance(near) < 60.0 and not plaza.contains(P.centroid):
                keep.append(P.buffer(6.0))
    keep = unary_union(keep) if keep else None
    b = open(BIN, "rb").read()
    fh, fs, nf = struct.unpack("<3f", b[:12])
    nf = int(nf)
    h = np.frombuffer(b[32:32 + 2 * nf * nf], "<i2").reshape(nf, nf).copy()
    n = 0
    for j in range(nf):
        y = -fh + j * fs
        if not -160.0 <= y <= 10.0:
            continue
        for i in range(nf):
            x = -fh + i * fs
            if not -310.0 <= x <= -160.0:
                continue
            p = Point(x, y)
            d = near.distance(p)
            if d > 38.0:
                continue
            wet = water.contains(p) or (water.distance(p) < 5.0 and not (keep is not None and keep.contains(p)))
            if not wet:
                continue
            z0 = FLOOR_Z + h[j, i] / 100.0
            t = min(max((d - 8.0) / 30.0, 0.0), 1.0)
            t = t * t * (3.0 - 2.0 * t)
            z1 = min(z0, -2.6 + (z0 + 2.6) * t)
            if z1 < z0 - 0.005:
                h[j, i] = int(round((z1 - FLOOR_Z) * 100))
                n += 1
    open(BIN, "wb").write(b[:32] + h.tobytes() + b[32 + 2 * nf * nf:])
    print("South wharf: lowered", n, "cells towards the water")


if __name__ == "__main__" and sys.argv[1:] == ["export"]:
    export()
    newquay_water()
elif __name__ == "__main__" and sys.argv[1:] == ["southwharf"]:
    south_wharf_water()
elif __name__ == "__main__" and sys.argv[1:] == ["newquay"]:
    newquay_water()
