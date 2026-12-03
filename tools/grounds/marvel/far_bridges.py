"""Marvel Stadium's road, rail and foot bridges between the ring and 1,650 m, from OpenStreetMap's bridge ways (#2347).

    python3 tools/grounds/marvel/far_bridges.py tile.osm [tile.osm ...]     (the API's map tiles over +-1.65 km)

Why. Past the ring's 1,024 m circle the background scene drew its bridges as wedges of single triangles: its reduction
left a 50 m deck across the Yarra as one long sliver and the West Gate Freeway's viaducts as flat fans (the circle's
satellite check, 29 Nov). bridges.py builds the bridges mapped as outlines (man_made=bridge) to 950 m; this builds the
rest, the motorways, roads, railways, tramways and footbridges mapped as ways with bridge=yes, as decks that climb from
the ground at their ends and stand on piers. ring_dedupe.py then leaves the scene's own bridges out where these stand.

How each deck is laid:
- its height: a node that a ground road or railway also uses is on the ground (terrain.bin, as the game reads it); every
  other node wants CLEAR m over the land under it per level (OSM `layer`, at least 1), and over the water WATER_CLEAR m
  over the river; it climbs from the nearest ground node at no more than GRADE, along the bridge ways themselves;
- its width: `width`, else `lanes`, else the kind of way's usual width (WIDTH); its edge a concrete barrier, the
  motorways' and roads' lanes edged in white;
- piers every PIER_STEP m where the deck stands DECK_DEPTH + 1 m or more over the land, one under narrow decks and two
  under wide ones; under a deck over the water they run down into it.
Writes assets/grounds/marvel/bridges_far.glb (x east, y up, z south: the game's frame; no Blender needed).
Map data (c) OpenStreetMap contributors, ODbL.
"""
import json
import math
import os
import struct
import sys
import xml.etree.ElementTree as ET
from heapq import heappop, heappush

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
import reland  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel", "bridges_far.glb")
LAT0, LON0 = -37.816495302702705, 144.9475565216216     # the model's 0, 0 (surrounds.py)
KX, KY = 111320.0 * math.cos(math.radians(LAT0)), 110574.0
R_MIN, R_MAX = 950.0, 1650.0    # bridges.py builds the outlined ones inside R_MIN; the background past R_MAX keeps its own
CLEAR = 6.5          # m: a road or railway over another, per level
WATER_CLEAR = 4.5    # m: a deck's top over the river (the Yarra's low city bridges)
WATER_Z = -2.6       # the river and harbour (bridges.py)
GRADE = 0.05
DECK_DEPTH = {"motorway": 2.2, "rail": 1.8}
PIER_STEP = 32.0
WIDTH = {"motorway": 11.5, "motorway_link": 7.5, "trunk": 13.0, "trunk_link": 7.5, "primary": 13.0, "primary_link": 7.0,
         "secondary": 11.0, "tertiary": 9.0, "residential": 7.5, "unclassified": 7.0, "service": 5.0, "footway": 3.5,
         "cycleway": 3.5, "path": 3.0, "pedestrian": 5.0, "steps": 2.5, "corridor": 3.0, "rail": 5.0, "tram": 7.0,
         "light_rail": 7.0}
LINED = {"motorway", "motorway_link", "trunk", "trunk_link", "primary", "primary_link", "secondary", "tertiary"}
# linear base colours; the deck and concrete are bridges.py's (round 13, matched to Google Earth on the PC), so the
# two files' bridges read alike
ASPHALT, CONCRETE = (0.148, 0.156, 0.164), (0.456, 0.456, 0.428)
BALLAST, PAVING, LINE = (0.13, 0.115, 0.1), (0.3, 0.29, 0.27), (0.6, 0.6, 0.58)
LAND = reland.Land("marvel")


OVERRUN = 150.0   # m a deck runs past R_MAX, to its next node at most


def xz(lat, lon):
    return (lon - LON0) * KX, -(lat - LAT0) * KY


def kind(t):
    if t.get("railway") in ("rail", "tram", "light_rail") and t.get("bridge") not in (None, "no"):
        return t["railway"]
    h = t.get("highway")
    if h in WIDTH and t.get("bridge") not in (None, "no"):
        return h
    return None


def width(t, k):
    try:
        return float(t["width"].split()[0])
    except (KeyError, ValueError):
        pass
    if k in ("rail", "tram", "light_rail"):
        n = int(t.get("tracks", "1")) if t.get("tracks", "1").isdigit() else 1
        return WIDTH[k] if n <= 1 else 4.0 * n + 1.0
    if "lanes" in t and t["lanes"].isdigit() and k in LINED:
        return 3.5 * int(t["lanes"]) + 2.5
    return WIDTH[k]


def load(paths):
    nodes, ways = {}, {}
    for p in paths:
        r = ET.parse(p).getroot()
        for n in r.findall("node"):
            nodes[n.get("id")] = xz(float(n.get("lat")), float(n.get("lon")))
        for w in r.findall("way"):
            t = {x.get("k"): x.get("v") for x in w.findall("tag")}
            refs = [nd.get("ref") for nd in w.findall("nd")]
            if w.get("id") not in ways or len(refs) > len(ways[w.get("id")][1]):
                ways[w.get("id")] = (t, refs)
    return nodes, ways


def heights(nodes, ways, bridges):
    """Each bridge node's deck top: on the ground where a ground way meets it, else climbing (GRADE) toward its want."""
    on_ground = set()
    for wid, (t, refs) in ways.items():
        if wid in bridges or t.get("bridge") not in (None, "no") or t.get("tunnel") not in (None, "no"):
            continue
        if "highway" in t or t.get("railway") in ("rail", "tram", "light_rail"):
            on_ground.update(refs)
    want, adj = {}, {}
    for wid in bridges:
        t, refs = ways[wid]
        layer = max(1, int(t.get("layer", "1")) if t.get("layer", "1").lstrip("-").isdigit() else 1)
        for a, b in zip(refs, refs[1:]):
            d = math.dist(nodes[a], nodes[b])
            adj.setdefault(a, []).append((b, d))
            adj.setdefault(b, []).append((a, d))
        for r in refs:
            x, z = nodes[r]
            g = float(LAND.height(np.array([x]), np.array([z]))[0])
            w = WATER_Z + WATER_CLEAR if g < WATER_Z + 0.6 else g + CLEAR * layer
            want[r] = max(want.get(r, -1e9), w)
    # the climb: from every ground node out along the bridges, no steeper than GRADE
    best, heap = {}, []
    for r in want:
        if r in on_ground:
            x, z = nodes[r]
            g = float(LAND.height(np.array([x]), np.array([z]))[0])
            best[r] = g
            heappush(heap, (g, r))
    while heap:
        h, r = heappop(heap)
        if h > best.get(r, 1e9):
            continue
        for s, d in adj.get(r, []):
            v = h + GRADE * d
            if v < best.get(s, 1e9):
                best[s] = v
                heappush(heap, (v, s))
    return {r: min(want[r], best.get(r, 1e9)) for r in want}


class Mesh:
    def __init__(self, rgb, rough=0.85):
        self.rgb, self.rough, self.P, self.N, self.I = rgb, rough, [], [], []

    def quad(self, a, b, c, d):
        """A flat quad a b c d, its front the side from which a b c d run clockwise (seen from above, with y up and z
        south, the way they are listed below); it is written counter-clockwise, glTF's front."""
        a, b, c, d = a, d, c, b
        n = np.cross(np.subtract(c, a), np.subtract(d, b))   # the diagonals: the quad's facing even when it is bent
        ln = np.linalg.norm(n)
        if ln < 1e-9:
            return
        n = n / ln
        for t in ((a, b, c), (a, c, d)):
            # a triangle facing against the quad is the inside of a tight bend folding over itself: it is left out,
            # since a normal against its winding lights it from behind (review 29 Nov: 30 such at the far ring)
            tn = np.cross(np.subtract(t[1], t[0]), np.subtract(t[2], t[0]))
            tl = np.linalg.norm(tn)
            if tl < 1e-9 or np.dot(tn, n) <= 0:
                continue
            k = len(self.P)
            self.P += list(t)
            self.N += [tn / tl] * 3
            self.I += [k, k + 1, k + 2]

    def box(self, centre, ax, length, wid, y0, y1):
        ax = np.array([ax[0], 0.0, ax[1]])
        sd = np.array([-ax[2], 0.0, ax[0]])
        c = np.array([centre[0], 0.0, centre[1]])
        pts = [c + ax * length / 2 + sd * wid / 2, c - ax * length / 2 + sd * wid / 2,
               c - ax * length / 2 - sd * wid / 2, c + ax * length / 2 - sd * wid / 2]
        lo = [p + [0, y0, 0] for p in pts]
        hi = [p + [0, y1, 0] for p in pts]
        for i in range(4):
            j = (i + 1) % 4
            self.quad(lo[i], lo[j], hi[j], hi[i])
        self.quad(hi[0], hi[1], hi[2], hi[3])


def ribbon(m_top, m_side, m_line, pts, ys, w, depth, lined, barrier=1.0):
    """A deck along pts (x, z) at top heights ys: its top, sides, underside, barriers, and edge lines when lined."""
    pts = np.asarray(pts, float)
    n = len(pts)
    tang = np.zeros_like(pts)
    tang[1:-1] = pts[2:] - pts[:-2]
    tang[0], tang[-1] = pts[1] - pts[0], pts[-1] - pts[-2]
    tang /= np.maximum(np.linalg.norm(tang, axis=1, keepdims=True), 1e-9)
    side = np.stack([-tang[:, 1], tang[:, 0]], 1)

    def at(off, dy):
        return [np.array([p[0] + s[0] * off, y + dy, p[1] + s[1] * off]) for p, s, y in zip(pts, side, ys)]

    h = w / 2
    L, R = at(h, 0.0), at(-h, 0.0)
    Lb, Rb = at(h, -depth), at(-h, -depth)
    Lt, Rt = at(h, barrier), at(-h, barrier)
    Li, Ri = at(h - 0.4, barrier), at(-h + 0.4, barrier)
    Lf, Rf = at(h - 0.4, 0.0), at(-h + 0.4, 0.0)
    for i in range(n - 1):
        j = i + 1
        m_top.quad(Rf[i], Rf[j], Lf[j], Lf[i])
        m_side.quad(L[i], L[j], Lb[j], Lb[i])             # outer faces
        m_side.quad(Rb[i], Rb[j], R[j], R[i])
        m_side.quad(Lb[i], Lb[j], Rb[j], Rb[i])            # underside
        m_side.quad(Lt[i], Lt[j], L[j], L[i])              # barriers: outer, top, inner
        m_side.quad(R[i], R[j], Rt[j], Rt[i])
        m_side.quad(Li[i], Li[j], Lt[j], Lt[i])
        m_side.quad(Rt[i], Rt[j], Ri[j], Ri[i])
        m_side.quad(Lf[i], Lf[j], Li[j], Li[i])
        m_side.quad(Ri[i], Ri[j], Rf[j], Rf[i])
        if lined and w > 6:
            for off in (h - 0.9, -(h - 0.9)):
                a, b = at(off + 0.08, 0.03), at(off - 0.08, 0.03)
                m_line.quad(b[i], b[j], a[j], a[i])
    for e, sgn in ((0, 1), (n - 1, -1)):        # end faces (a deck meeting the next way's shows none)
        if sgn > 0:
            m_side.quad(R[e], L[e], Lb[e], Rb[e])
        else:
            m_side.quad(L[e], R[e], Rb[e], Lb[e])


def resample(pts, ys, step=40.0):
    """The way every `step` m at most, its heights carried linearly (the deck only bends at OSM's nodes, so this only
    keeps a long straight span from being one strip: the ring's land under it is not flat)."""
    out_p, out_y = [pts[0]], [ys[0]]
    for a, b, ya, yb in zip(pts, pts[1:], ys, ys[1:]):
        k = max(1, int(math.ceil(math.dist(a, b) / step)))
        for i in range(1, k + 1):
            f = i / k
            out_p.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f))
            out_y.append(ya + (yb - ya) * f)
    return out_p, out_y


def write_glb(path, meshes):
    J = {"asset": {"version": "2.0", "generator": "tools/grounds/marvel/far_bridges.py",
                   "extras": {"reach": R_MAX}}, "scenes": [{"nodes": []}],
         "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "buffers": []}
    body = bytearray()

    def view(b, target):
        while len(body) % 4:
            body.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": len(b), "target": target})
        body.extend(b)
        return len(J["bufferViews"]) - 1

    for name, m in meshes.items():
        if not m.I:
            continue
        P = np.asarray(m.P, "<f4")
        N = np.asarray(m.N, "<f4")
        I = np.asarray(m.I, "<u4")
        acc = []
        for arr, kind_, tgt in ((P, "VEC3", 34962), (N, "VEC3", 34962), (I, "SCALAR", 34963)):
            a = {"bufferView": view(arr.tobytes(), tgt), "componentType": 5125 if arr.dtype == np.uint32 else 5126,
                 "count": int(len(arr)), "type": kind_}
            if kind_ == "VEC3" and arr is P:
                a["min"], a["max"] = P.min(0).tolist(), P.max(0).tolist()
            J["accessors"].append(a)
            acc.append(len(J["accessors"]) - 1)
        J["materials"].append({"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*m.rgb, 1.0],
                                                                        "metallicFactor": 0.0, "roughnessFactor": m.rough}})
        J["meshes"].append({"name": name, "primitives": [{"attributes": {"POSITION": acc[0], "NORMAL": acc[1]},
                                                           "indices": acc[2], "material": len(J["materials"]) - 1}]})
        J["nodes"].append({"name": name, "mesh": len(J["meshes"]) - 1})
        J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1)
    while len(body) % 4:
        body.append(0)
    J["buffers"] = [{"byteLength": len(body)}]
    js = json.dumps(J, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(body)) + struct.pack("<II", len(js), 0x4E4F534A)
                           + js + struct.pack("<II", len(body), 0x004E4942) + bytes(body))


def outlined():
    """The plan of bridges.py's decks (bridges.glb): those stand already, and nothing here is laid over them."""
    from shapely.geometry import Polygon
    from shapely.ops import unary_union
    G = reland.Glb(os.path.join(os.path.dirname(OUT), "bridges.glb"))
    polys = []
    for name, pa, ia in G.prims:
        if name != "bridge_deck":
            continue
        P = G.read(pa)[:, [0, 2]].astype(float)
        polys += [Polygon(P[t]) for t in G.read(ia).reshape(-1, 3)]
    return unary_union([q.buffer(1.0) for q in polys if q.area > 1e-4])


def runs(flags):
    """[i0, i1] index runs where flags is False (each at least two points)."""
    out, i = [], 0
    while i < len(flags):
        if flags[i]:
            i += 1
            continue
        j = i
        while j + 1 < len(flags) and not flags[j + 1]:
            j += 1
        if j > i:
            out.append((i, j))
        i = j + 1
    return out


def main():
    nodes, ways = load(sys.argv[1:])
    from shapely.geometry import Point
    from shapely.prepared import prep
    done = prep(outlined())
    bridges = {}
    for wid, (t, refs) in ways.items():
        k = kind(t)
        if k is None or not all(r in nodes for r in refs) or len(refs) < 2:
            continue
        r = [math.hypot(*nodes[x]) for x in refs]
        if max(r) < R_MIN or min(r) > R_MAX:
            continue
        bridges[wid] = k
    H = heights(nodes, ways, bridges)
    M = {"bridge_far_asphalt": Mesh(ASPHALT, 0.9), "bridge_far_ballast": Mesh(BALLAST, 0.95),
         "bridge_far_paving": Mesh(PAVING, 0.9), "bridge_far_concrete": Mesh(CONCRETE, 0.85),
         "bridge_far_line": Mesh(LINE, 0.7)}
    piers = 0
    for wid, k in sorted(bridges.items()):
        t, refs = ways[wid]
        pts = [nodes[r] for r in refs]
        ys = [H[r] for r in refs]
        pts, ys = resample(pts, ys)
        w = width(t, k)
        # roads and railways are built whole (a viaduct that crosses into the ring would otherwise end in the air); the
        # footbridges, paths and lanes only from R_MIN out: the stadium's own footbridges and decks are its models'
        # outwards they stop OVERRUN m past R_MAX, where the scene's own bridges take over (they were built whole, out
        # to 2,255 m, review 29 Nov)
        near = k not in LINED and k not in ("rail", "tram", "light_rail")
        for i0, i1 in runs([done.contains(Point(p)) or (near and math.hypot(*p) < R_MIN)
                            or math.hypot(*p) > R_MAX + OVERRUN for p in pts]):
            piers += lay(M, k, t, pts[i0:i1 + 1], ys[i0:i1 + 1], w)
    write_glb(os.path.abspath(OUT), M)
    print("wrote %s: %d bridge ways, %d pier rows, %d triangles" % (
        os.path.abspath(OUT), len(bridges), piers, sum(len(m.I) // 3 for m in M.values())))


def lay(M, k, t, pts, ys, w):
    """One run of a bridge way: its deck and its piers; returns the pier rows."""
    piers = 0
    rail = k in ("rail", "tram", "light_rail")
    depth = DECK_DEPTH["motorway"] if k.startswith("motorway") else DECK_DEPTH["rail"] if rail else 1.3
    top = M["bridge_far_ballast"] if rail else M["bridge_far_paving"] if w <= 5 else M["bridge_far_asphalt"]
    ribbon(top, M["bridge_far_concrete"], M["bridge_far_line"], pts, ys, w, depth, k in LINED,
           barrier=1.1 if not rail else 0.8)
    # piers, every PIER_STEP m along the way where the deck stands well clear
    P = np.asarray(pts)
    seg = np.r_[0.0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    for s in np.arange(PIER_STEP / 2, seg[-1], PIER_STEP):
        i = min(int(np.searchsorted(seg, s)) , len(P) - 1)
        i = max(i, 1)
        f = (s - seg[i - 1]) / max(seg[i] - seg[i - 1], 1e-9)
        c = P[i - 1] + (P[i] - P[i - 1]) * f
        y = ys[i - 1] + (ys[i] - ys[i - 1]) * f
        g = float(LAND.height(np.array([c[0]]), np.array([c[1]]))[0])
        base = WATER_Z - 2.0 if g < WATER_Z + 0.6 else g - 0.3
        if y - depth - base < 1.0 + (0 if base > WATER_Z else -1.0):
            continue
        ax = (P[i] - P[i - 1]) / max(np.linalg.norm(P[i] - P[i - 1]), 1e-9)
        sd = np.array([-ax[1], ax[0]])
        cols = [0.0] if w <= 9 else [-w / 4, w / 4]
        for o in cols:
            M["bridge_far_concrete"].box(c + sd * o, ax, 1.6, 1.6 if w <= 9 else 2.0, base, y - depth + 0.05)
        piers += 1
    return piers


if __name__ == "__main__":
    main()
