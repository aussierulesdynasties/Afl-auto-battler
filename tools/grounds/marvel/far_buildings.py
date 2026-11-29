"""Marvel Stadium's misshapen background buildings past the ring, redrawn from their OpenStreetMap outlines (#2347).

    python3 tools/grounds/marvel/far_buildings.py tile.osm [tile.osm ...]     (the API's map tiles over +-1.65 km)

Why. Many of the background scene's buildings between 1,000 and 1,650 m came out of its reduction with the wrong
outline: a long Southbank shed as a triangle, an L-shaped block as a wedge (the circle's satellite check, 29 Nov).
Each background building there whose plan covers its mapped outlines poorly (intersection over union under MATCH) is
replaced by its mapped outlines, built here into far_buildings.glb: walls and a flat roof, the roof in its own colour
measured from aerial imagery (the median of the roof inside its outline: one colour a roof, no imagery kept), so a
grey metal shed reads grey and a white membrane white. Their plans go to far_buildings.bin (buildings.bin's record
format), which ring_dedupe.py reads to leave the scene's own copy out. buildings.bin, the ring's, is not touched.
Heights: OSM's `height`, else `building:levels` at LEVEL m, else the scene's own height for that building (Overture's).

Run after reland and before ring_dedupe.py, from the lock's backdrop parts (it refuses while far_buildings.bin is
there: after ring_dedupe the parts no longer hold the copies it looks for). From the same parts it rebuilds the same files.
Map data (c) OpenStreetMap contributors, ODbL. Roof colours measured from Esri World Imagery (sampled, not copied).
"""
import glob
import hashlib
import math
import os
import sys
import time
import urllib.request

import numpy as np
from shapely.geometry import MultiPoint, Polygon
from shapely.ops import unary_union
from shapely.strtree import STRtree
import shapely

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
sys.path.insert(0, HERE)
import far_bridges  # noqa: E402  (its OSM reader and the model's frame)
import reland  # noqa: E402
import star  # noqa: E402  (its glb writer and mesh)

ASSETS = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel")
R_MIN, R_MAX = 1000.0, 1650.0
MATCH = 0.85   # the map outline is the measured one: a plan covering under 85% of it is redrawn (0.6 let wedges by)
LEVEL = 3.4
ROOF_GAIN = 0.84      # the land map's gain (surrounds.py MAP_GAIN), so a roof sits in the same light as the ground
TOWER_ROOF = (0.32, 0.32, 0.31)   # a tower's roof plant and concrete, grey (not measured)
WALLS = [(0.36, 0.35, 0.33), (0.3, 0.3, 0.29), (0.26, 0.28, 0.3), (0.34, 0.32, 0.29), (0.23, 0.24, 0.26)]   # linear
ROOF_MEAN = 0.85      # the sheeting texture is scaled to this mean (linear), so a roof averages its measured colour
ROOF_TILE = 24.0      # m a repeat of the roof sheeting texture
WALL_TILE = 11.7      # m a repeat of the wall textures (the background scene's own scale for them)
TALL = 12.0           # m: a building this tall takes the windowed concrete facade, lower ones the shed cladding
SITE_HOLDS = 3        # an outline holding this many other mapped buildings is a site, not a building
TOWER = 30.0          # m: taller, the aerial sees the street beside its leaning roof: its roof is not measured
ROOF_SETS = 10        # roofs share this many colours (k-means of the measured ones): a mesh each, few draw calls
TILE_Z = 18
GREEN_MIN = 2000.0    # m2: outlines this big are checked for gardens inside them
GREEN_CELL = 2.0      # m
GREEN_PATCH = 400.0   # m2
CACHE = os.path.expanduser("~/.cache/ard-esri")
LAND = reland.Land("marvel")
GARDENS = set()        # the roof gardens' outlines (wkb), drawn as planting, not sheeting, with no walls of their own
PARENT = {}            # a split building's pieces (wkb) -> its whole outline, which sets their one roof height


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
    return out


def osm_height(t):
    try:
        return float(t["height"].split()[0])
    except (KeyError, ValueError):
        pass
    try:
        return float(t["building:levels"]) * LEVEL
    except (KeyError, ValueError):
        return None


def _tile(tx, ty):
    os.makedirs(CACHE, exist_ok=True)
    p = os.path.join(CACHE, "%d_%d_%d.jpg" % (TILE_Z, tx, ty))
    if not os.path.exists(p):
        url = "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/%d/%d/%d" % (TILE_Z, ty, tx)
        for k in range(5):
            try:
                b = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "ground-model-tool/0.1"}),
                                           timeout=60).read()
                open(p, "wb").write(b)
                break
            except Exception:
                time.sleep(3 * (k + 1))
    from PIL import Image
    return np.asarray(Image.open(p).convert("RGB"))


def _rgb(xs, zs, tiles):
    """The aerial's sRGB texels (0-255) at model-frame points."""
    lon = far_bridges.LON0 + xs / far_bridges.KX
    lat = far_bridges.LAT0 - zs / far_bridges.KY
    n = 2 ** TILE_Z
    px = (lon + 180) / 360 * n * 256
    py = (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) / 2 * n * 256
    rgb = []
    for x, y in zip(px, py):
        tx, ty = int(x // 256), int(y // 256)
        if (tx, ty) not in tiles:
            tiles[(tx, ty)] = _tile(tx, ty)
        rgb.append(tiles[(tx, ty)][int(y) % 256, int(x) % 256])
    return np.asarray(rgb, float).reshape(-1, 3)


def roof_garden(poly, tiles):
    """The garden on a big roof: Crown's podium carries a roof garden (its lawns, trees and the Aviary marquee; Burke's
    Backyard fact sheet, Crown's Aviary venue pages), which one measured roof colour would grey out. The aerial's vegetation at GREEN_CELL m, closed and opened so paths between beds join and a lone street
    tree drops out; only patches of GREEN_PATCH m2 or more lying mostly well inside the outline count, so trees over
    a building's edge never nibble it."""
    from scipy import ndimage
    if poly.area < GREEN_MIN:
        return None
    x0, z0, x1, z1 = poly.bounds
    xs, zs = np.meshgrid(np.arange(x0, x1, GREEN_CELL) + GREEN_CELL / 2, np.arange(z0, z1, GREEN_CELL) + GREEN_CELL / 2)
    c = _rgb(xs.ravel(), zs.ravel(), tiles)
    veg = ((2 * c[:, 1] - c[:, 0] - c[:, 2] > 18) & (c[:, 1] > 40)).reshape(xs.shape)
    veg &= shapely.contains_xy(poly, xs, zs)
    veg = ndimage.binary_opening(ndimage.binary_closing(veg, iterations=3), iterations=2)
    lab, k = ndimage.label(veg)
    deep = poly.buffer(-8.0)
    keep = []
    for j in range(1, k + 1):
        cells = [Polygon([(x - GREEN_CELL / 2, z - GREEN_CELL / 2), (x + GREEN_CELL / 2, z - GREEN_CELL / 2),
                          (x + GREEN_CELL / 2, z + GREEN_CELL / 2), (x - GREEN_CELL / 2, z + GREEN_CELL / 2)])
                 for x, z in zip(xs[lab == j], zs[lab == j])]
        g = unary_union(cells).simplify(GREEN_CELL, preserve_topology=True)
        if g.area >= GREEN_PATCH and g.intersection(deep).area >= 0.6 * g.area:
            keep.append(g)
    return unary_union(keep) if keep else None


def roof_colour(poly, tiles):
    """The roof's colour, linear: the median of the aerial's texels inside its outline (2 m in from its edge)."""
    inner = poly.buffer(-2.0)
    if inner.is_empty or inner.area < 8:
        inner = poly
    x0, z0, x1, z1 = inner.bounds
    step = 0.8
    xs, zs = np.meshgrid(np.arange(x0, x1, step), np.arange(z0, z1, step))
    xs, zs = xs.ravel(), zs.ravel()
    keep = shapely.contains_xy(inner, xs, zs)
    xs, zs = xs[keep], zs[keep]
    if len(xs) < 4:
        return None
    rgb = _rgb(xs, zs, tiles)
    s = np.median(rgb, 0) / 255.0
    lin = np.where(s <= 0.04045, s / 12.92, ((s + 0.055) / 1.055) ** 2.4)
    return tuple(float(c) for c in np.clip(lin * ROOF_GAIN, 0.0, 1.0))


def pick():
    """[(outline, height)] to redraw: the mapped outlines of the scene's badly shaped buildings 1,000-1,650 m out."""
    nodes, ways = far_bridges.load(sys.argv[1:])
    osm = []
    for wid, (t, refs) in ways.items():
        if "building" not in t or len(refs) < 4 or refs[0] != refs[-1] or not all(r in nodes for r in refs):
            continue
        p = Polygon([nodes[r] for r in refs]).buffer(0)
        if p.geom_type != "Polygon":
            p = max(p.geoms, key=lambda g: g.area)
        if p.area > 4 and R_MIN - 100 < math.hypot(*p.centroid.coords[0]) < R_MAX + 100:
            osm.append((p, osm_height(t)))
    tree = STRtree([o[0] for o in osm])
    have = read_bin(os.path.join(ASSETS, "buildings.bin"))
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
                        continue   # the ring draws it already
                    if any(p.equals(a) for a, _ in added):
                        continue
                    added.append((p, h if h else float(np.ptp(V[:, 1]))))
    return clean(added, osm, have)


def clean(added, all_osm, have=()):
    """No outline twice and none inside another: a site outline holding several mapped buildings (the map draws some
    precincts round their buildings) gives way to the buildings it holds; the rest, largest first, lose what an earlier one or the ring already covers, so no two walls
    or roofs lie in one place. A roof garden becomes its own roof."""
    tree = STRtree([o[0] for o in all_osm])
    have_tree = STRtree(list(have)) if have else None
    out, taken, tiles = [], [], {}
    queue = sorted(added, key=lambda a: -a[0].area)
    while queue:
        p, h = queue.pop(0)
        inner = [all_osm[j] for j in tree.query(p) if all_osm[j][0].area < 0.8 * p.area
                 and all_osm[j][0].intersection(p).area > 0.8 * all_osm[j][0].area]
        if len(inner) >= SITE_HOLDS:   # its buildings go in instead, each at its own height (or the site's)
            queue = sorted(queue + [(q, qh or h) for q, qh in inner], key=lambda a: -a[0].area)
            continue
        if have_tree is not None and any(p.intersection(have[q]).area >= 0.5 * p.area for q in have_tree.query(p)):
            continue   # the ring draws it already
        if taken:
            u = unary_union(taken)
            if p.intersection(u).area > 0.5 * p.area:
                continue
            p = p.difference(u.buffer(0.01))
            if p.geom_type == "MultiPolygon":
                p = max(p.geoms, key=lambda g: g.area)
            if p.geom_type != "Polygon" or p.area < 20:
                continue
        p = Polygon(p.exterior.coords)   # no courtyards: the roof covers them in the background
        # what the ring draws already comes out
        # (the ring's own buildings half a metre wider: a hole round one leaves its walls inside it, not on them)
        cut = ([have[q].buffer(0.5) for q in have_tree.query(p)] if have_tree is not None else []) + list(taken)
        whole = p
        if cut:
            p = p.difference(unary_union(cut).buffer(0.01))
        g = roof_garden(p, tiles)   # its own roof, so it takes its own (green) measured colour
        if g is not None:
            # kept 4 m inside the outline, so the building's own walls go all round it; a building mostly green is
            # trees over a low roof, not a roof garden (review 29 Nov: a 1,200 m2 green slab with no walls)
            g = g.intersection(p.buffer(-4.0))
            if g.is_empty or g.area < GREEN_PATCH or g.area > 0.5 * p.area:
                g = None
        parts = [(p, False)] if g is None else [(p.difference(g), False), (p.intersection(g), True)]
        for piece, green in [(q, gr) for part, gr in parts for q in (part.geoms if hasattr(part, "geoms") else [part])]:
            if piece.geom_type == "Polygon" and piece.area >= 40:
                piece = Polygon(piece.exterior.coords, [r.coords for r in piece.interiors if Polygon(r).area >= 40])
                piece = piece.buffer(0)
                if green:
                    GARDENS.add(piece.wkb)
                if g is not None:
                    PARENT[piece.wkb] = whole
                out.append((piece, h))
                taken.append(piece)
    return out


def texture(name, mean=None):
    """One of the background scene's own textures (marvel_backdrop_part1_<name>.webp) as PNG bytes; with `mean`,
    scaled so its mean linear value is that, so a colour factor times it averages to the factor times `mean`."""
    import io
    from PIL import Image
    a = np.asarray(Image.open(os.path.join(ASSETS, "marvel_backdrop_part1_%s.webp" % name)).convert("RGB"), float) / 255
    if mean is not None:
        lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
        lin = np.clip(lin * mean / lin.mean(), 0, 1)
        a = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)
    b = io.BytesIO()
    Image.fromarray((a * 255).round().astype(np.uint8)).save(b, "PNG", optimize=True)
    return b.getvalue()


def build(added):
    tiles = {}
    up = np.array([0.0, 1.0, 0.0])
    clad, conc = texture("fc_cladding"), texture("fc_concrete")
    walls = []
    for img in (clad, conc):
        for shade in (1.0, 0.8, 0.64):
            m = star.Mesh((shade, shade, shade), 0.85)
            m.image = img
            walls.append(m)
    roof_tris = []   # (triangles, colour, area) per building
    garden_tris = []   # (outline, measured colour, height) per roof garden
    for b, (p, h) in enumerate(added):
        ring = np.asarray(PARENT.get(p.wkb, p).exterior.coords, float)[:-1]
        base = float(LAND.height(ring[:, 0], ring[:, 1]).min())
        top = float(LAND.height(ring[:, 0], ring[:, 1]).max()) + max(h, 3.0)
        if p.wkb in GARDENS:
            garden_tris.append((p, np.asarray(roof_colour(p, tiles) or TOWER_ROOF), top))
            continue
        hb = int(hashlib.md5(p.wkb).hexdigest(), 16)
        wm = walls[(3 if top - base >= TALL else 0) + hb % 3]
        for lr, hole in [(p.exterior, False)] + [(q, True) for q in p.interiors]:
          run = 0.0
          rg = np.asarray(lr.coords, float)[:-1]
          for i in range(len(rg)):
            a, c = rg[i], rg[(i + 1) % len(rg)]
            dx, dz = c[0] - a[0], c[1] - a[1]
            ln = math.hypot(dx, dz) or 1.0
            o = np.array([dz, -dx]) / ln if lr.is_ccw != hole else np.array([-dz, dx]) / ln   # the outside of this edge
            n = np.array([o[0], 0.0, o[1]])
            u0, u1, vt = run / WALL_TILE, (run + ln) / WALL_TILE, (top - base) / WALL_TILE
            run += ln
            A, B = np.array([a[0], base, a[1]]), np.array([c[0], base, c[1]])
            Cc, D = np.array([c[0], top, c[1]]), np.array([a[0], top, a[1]])
            wm.tri(A, B, Cc, n, uv=[(u0, vt), (u1, vt), (u1, 0.0)])
            wm.tri(A, Cc, D, n, uv=[(u0, vt), (u1, 0.0), (u0, 0.0)])
        col = roof_colour(p, tiles) if h < TOWER else None
        col = col or TOWER_ROOF
        rr = np.asarray(p.minimum_rotated_rectangle.exterior.coords, float)
        e = rr[1] - rr[0] if np.hypot(*(rr[1] - rr[0])) >= np.hypot(*(rr[2] - rr[1])) else rr[2] - rr[1]
        e = e / (np.hypot(*e) or 1.0)   # the roof sheeting runs along the building's long side
        tris = [[(np.array([x, top, z]), ((x * e[0] + z * e[1]) / ROOF_TILE, (-x * e[1] + z * e[0]) / ROOF_TILE))
                 for x, z in np.asarray(t.exterior.coords, float)[:3]]
                for t in shapely.constrained_delaunay_triangles(p).geoms]
        roof_tris.append((tris, np.asarray(col), p.area))
    # the aerial is warm (its own white balance: a grey metal shed reads (190, 186, 174)): its roofs, by area, are
    # brought to grey on average, the way the land map was graded (surrounds.py), keeping each roof's own difference
    C = np.array([c for _, c, _ in roof_tris])
    Wt = np.array([a for _, _, a in roof_tris])
    bal = np.average(C, 0, Wt)
    bal = bal.mean() / bal
    roof_tris = [(t, np.clip(c * bal, 0, 1), a) for t, c, a in roof_tris]
    # the measured colours, grouped: k-means weighted by roof area, from the most different colours as seeds
    C = np.array([c for _, c, _ in roof_tris])
    Wt = np.array([a for _, _, a in roof_tris])
    k = min(ROOF_SETS, len(C))
    cen = [C[np.argmax(Wt)]]
    while len(cen) < k:
        d = np.min([np.abs(C - c).sum(1) for c in cen], 0)
        cen.append(C[np.argmax(d)])
    cen = np.array(cen)
    for _ in range(30):
        lab = np.argmin(np.abs(C[:, None, :] - cen[None]).sum(2), 1)
        cen = np.array([np.average(C[lab == j], 0, Wt[lab == j]) if (lab == j).any() else cen[j] for j in range(k)])
    sheet = texture("roof_shed", ROOF_MEAN)
    roofs = []
    for c in cen:
        m = star.Mesh(tuple(float(min(1.0, v / ROOF_MEAN)) for v in c), 0.7)
        m.image = sheet
        roofs.append(m)
    for (tris, _, _), j in zip(roof_tris, lab):
        for t in tris:
            roofs[j].tri(*[q for q, _ in t], up, uv=[w for _, w in t])
    out = {"far_walls_%d" % i: m for i, m in enumerate(walls)}
    out.update({"far_roofs_%d" % j: m for j, m in enumerate(roofs)})
    if garden_tris:   # the planting keeps its measured colour (area-weighted mean of the gardens), matte
        Cg = np.average([c for _, c, _ in garden_tris], 0, [p.area for p, _, _ in garden_tris]) * bal
        m = star.Mesh(tuple(float(min(1.0, v)) for v in Cg), 0.95)   # plain: a roof texture tiles a grid on it (PC check 7)
        for p, _, top in garden_tris:
            for t in shapely.constrained_delaunay_triangles(p).geoms:
                q = [np.array([x, top, z]) for x, z in np.asarray(t.exterior.coords, float)[:3]]
                m.tri(*q, up, uv=[(x / ROOF_TILE, z / ROOF_TILE) for x, _, z in q])
        out["far_gardens"] = m
    return out


def write_bin(path, added):
    recs = []
    for p, h in added:
        ring = np.asarray(p.exterior.coords, float)
        recs.append(np.r_[len(ring), h, ring.ravel()].astype("<f4"))
    (np.concatenate(recs) if recs else np.zeros(0, "<f4")).tofile(path)


def main():
    if os.path.exists(os.path.join(ASSETS, "far_buildings.bin")) and "--again" not in sys.argv:
        raise SystemExit("far_buildings.bin is there: ring_dedupe has likely taken the background's copies out already, "
                         "and a run now would find little to redraw. Fetch the lock's backdrop parts, delete "
                         "far_buildings.bin, and run again (or pass --again if the parts are the lock's).")
    sys.argv = [a for a in sys.argv if a != "--again"]
    added = pick()
    write_bin(os.path.join(ASSETS, "far_buildings.bin"), added)
    meshes = build(added)
    star.write_glb(os.path.join(ASSETS, "far_buildings.glb"), meshes, "tools/grounds/marvel/far_buildings.py")
    tris = sum(len(m.I) // 3 for m in meshes.values())
    print("far_buildings: %d outlines redrawn, %d triangles in %d meshes" % (len(added), tris, len(meshes)))


if __name__ == "__main__":
    main()
