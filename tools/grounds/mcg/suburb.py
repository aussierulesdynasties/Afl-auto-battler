"""The ground, the trees and the houses round the MCG (24 Dec 2026, the director's "surrounds need some love").

It takes over from surrounds.py's own main() for the MCG (Norwood and others still use that module's functions). From the
air the old ring had tennis courts painted green, saw-tooth paths, one kind of round bright tree and rows of blank boxes
with whole Richmond blocks missing.

    python tools/grounds/mcg/suburb.py [ground] [trees] [houses] [bake]     # no word: all four

Reads MCG_WORK (a folder outside the repo):
  osm/*.osm        OpenStreetMap, model +-1500 m and a bit (api.openstreetmap.org map tiles)
  com_trees.json   the City of Melbourne's own list of its trees, each with its kind and age (data.melbourne.vic.gov.au,
                   trees-with-species-and-dimensions-urban-forest)
  overture.json    every building (Overture 2026-11-18: OpenStreetMap and Microsoft's), which fills Richmond's holes
  hz/mcg/overture_water.json   open water (backdrop/horizon/horizon.py fetch_water)
  chm.npy          Meta and WRI's canopy height map, 1 m, model +-1100 m: the yards' and streets' trees nobody lists
  tree_kinds.json  what colour each crown is on the 2019 aerial photo, where it can be seen there (tree_kinds())

Writes in assets/grounds/mcg: surrounds.webp (2048 m a side, half a metre a pixel), trees.bin and trees_col.bin (linear
RGB a tree), buildings.bin and buildings_col.bin (houses with pitched roofs; each one's wall and roof), town.glb (flats,
offices, shops: windows a floor at a time), and the baked ground picture inside mcg_backdrop_part1.glb, so the ground
past the ring is painted by the same hand and no green band is left between them.

Paints: albedos, set so the ground, roofs and crowns stand to a white roof in our light as they do on the photo.
"""
import glob
import hashlib
import json
import math
import os
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from shapely import STRtree, wkt
from shapely.geometry import MultiPolygon, Point, Polygon

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
import precinct as P  # noqa: E402
import south  # noqa: E402  the street at the foot of the Shane Warne Stand

WORK = os.environ.get("MCG_WORK", ".")
OUT = P.ASSETS
LAT0, LON0, PE, PN = -37.81977, 144.98316, 25.3, -23.5     # as surrounds.py: the field's middle is model 0, 0
KX = math.cos(math.radians(LAT0)) * 111320.0
OUTER = 1024.0           # GroundModels SURROUNDS "outer"
SPAN = 2048.0
BELT = 1500.0            # the horizon draws every building from here out (horizon.py INNER)
Image.MAX_IMAGE_PIXELS = None

GRASS, DRY = (75, 81, 50), (101, 89, 61)
LAWN = (66, 80, 43)
OVAL = (62, 86, 42)
YARD_LAWN, YARD_PAVE, YARD_DARK = (72, 78, 51), (92, 90, 84), (61, 62, 58)
ASPHALT, KERB, LINE = (77, 77, 80), (116, 113, 107), (158, 157, 152)
PATH = (107, 104, 98)
PAVED = (98, 96, 93)
PRECINCT = (84, 84, 86)
PARKING = (80, 80, 82)
BALLAST, SLEEPERS, RAIL = (88, 75, 66), (116, 106, 97), (46, 41, 39)
# the MCG's own ground (paving.json), the same paints as gates.py lays on its concourse
SITE = {"buff": (137, 128, 118), "grey": (115, 111, 105), "gravel": (147, 117, 95), "path": (112, 110, 107), "lawn": (58, 80, 40), "dry": (106, 95, 62)}
WATER = (50, 62, 58)
WOOD = (66, 74, 46)
SAND = (120, 106, 80)
TRACK = (134, 66, 54)
UNDER = (70, 68, 64)      # under a building
CARS = [(188, 188, 186)] * 6 + [(132, 134, 136)] * 5 + [(52, 53, 56)] * 5 + [(44, 62, 92)] * 2 + [(120, 34, 32)] * 2 + [(92, 94, 98)] * 3
WIDTH = {"motorway": 15, "trunk": 14, "primary": 13, "secondary": 11, "tertiary": 9.5, "residential": 7.2, "unclassified": 6.5,
         "motorway_link": 6, "trunk_link": 6, "primary_link": 6, "secondary_link": 6, "tertiary_link": 6, "service": 4.6,
         "living_street": 5, "pedestrian": 4, "footway": 2.4, "path": 1.8, "cycleway": 2.6, "steps": 2.6, "track": 3}


def xz(lat, lon):
    return (lon - LON0) * KX - PE, -((lat - LAT0) * 110574.0 - PN)


def osm():
    N, T, W, R = {}, {}, {}, {}
    for f in sorted(glob.glob(os.path.join(WORK, "osm", "*.osm"))):
        r = ET.parse(f).getroot()
        for n in r.findall("node"):
            N[n.get("id")] = xz(float(n.get("lat")), float(n.get("lon")))
            t = {k.get("k"): k.get("v") for k in n.findall("tag")}
            if t:
                T[n.get("id")] = t
        for w in r.findall("way"):
            W[w.get("id")] = ({k.get("k"): k.get("v") for k in w.findall("tag")}, [q.get("ref") for q in w.findall("nd")])
        for w in r.findall("relation"):
            R[w.get("id")] = ({k.get("k"): k.get("v") for k in w.findall("tag")},
                              [(m.get("type"), m.get("ref"), m.get("role")) for m in w.findall("member")])
    W = {i: (t, [N[q] for q in p if q in N]) for i, (t, p) in W.items()}
    for i, (t, ms) in R.items():
        if t.get("type") == "multipolygon":
            for k, ref, role in ms:
                if k == "way" and role == "outer" and ref in W and len(W[ref][1]) > 2:
                    W["r%s_%s" % (i, ref)] = (t, W[ref][1])
    ways = list(W.values())
    # the Yarra is too long to come whole with the map tiles; Overture's water (the horizon's own) has it in one piece
    for w in json.load(open(os.path.join(WORK, "hz", "mcg", "overture_water.json"), encoding="utf-8")):
        g = wkt.loads(w["wkt"])
        for q in getattr(g, "geoms", [g]):
            if q.geom_type == "Polygon" and not q.is_empty:
                ways.append(({"natural": "water"}, [xz(y, x) for x, y in q.exterior.coords]))
    return [N[i] for i, t in T.items() if t.get("natural") == "tree"], ways


# ---- the ground -----------------------------------------------------------------------------------------------------

def area_paint(t):
    """(paint, kind): kind "g" is grass (mottled green to dry), "y" the town's yards, None flat."""
    le, lu, na = t.get("leisure"), t.get("landuse"), t.get("natural")
    if na == "water" or t.get("waterway") == "riverbank" or t.get("water"):
        return WATER, None
    if le == "swimming_pool":
        return (70, 128, 142), None
    if t.get("amenity") == "parking" and t.get("parking") not in ("underground", "multi-storey", "rooftop"):
        return (PARKING, None) if t.get("surface") not in ("grass", "ground", "dirt") else (GRASS, "g")
    if le == "track" or (le == "pitch" and t.get("sport") in ("athletics", "running")):
        return TRACK, None
    if le == "pitch":
        s = t.get("sport", "")
        if "tennis" in s:
            return P.COURT_OUT, None
        if s in ("basketball", "netball", "multi"):
            return (70, 92, 104), None
        if s == "cricket_nets":
            return (72, 92, 52), None
        return OVAL, "o"
    if le == "playground":
        return SAND, None
    if na in ("wood", "scrub") or lu == "forest":
        return WOOD, "g"
    if le in ("park", "golf_course", "nature_reserve", "recreation_ground") or lu in ("recreation_ground", "meadow") or na in ("grassland",):
        return GRASS, "g"
    if lu == "grass" or le == "garden" or t.get("surface") == "grass" or na == "grass":
        return LAWN, "g"
    if lu == "railway":
        return BALLAST, None
    if t.get("highway") in ("pedestrian", "footway") and (t.get("area") == "yes" or t.get("type") == "multipolygon"):
        return PRECINCT if t.get("surface") == "asphalt" else PAVED, None
    if t.get("railway") == "platform" or t.get("man_made") in ("bridge", "pier"):
        return PAVED, None
    if lu in ("construction", "brownfield"):       # Punt Road Oval's new stand; Melbourne Park's own is long paved
        return (SAND if t.get("_east") else PRECINCT), None
    if le in ("sports_centre", "stadium"):
        return PRECINCT, None
    return None, None


def noise(n, cells, rng):
    a = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
    return np.asarray(a, np.float32) / 255.0 - 0.5


def ribbon(p, d0, d1):
    """The strip between offsets d0 and d1 to the right of a line."""
    a = np.array(p, float)
    k = np.r_[True, np.linalg.norm(np.diff(a, axis=0), axis=1) > 0.05]
    a = a[k]
    if len(a) < 2:
        return None
    t = np.gradient(a, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
    n = np.c_[-t[:, 1], t[:, 0]]
    return np.r_[a + n * d0, (a + n * d1)[::-1]]


def site_ground(d, dg, dy, q):
    """The MCG's concourse as it is from above: buff paving with grey facets, gravel aprons, lawns (paving.json). The
    stadium's own paving (gates.py) lies on most of it; this is the same ground going on past its edge."""
    from shapely.ops import unary_union
    shapes = json.load(open(os.path.join(HERE, "paving.json")))
    line = json.load(open(os.path.join(HERE, "osm_site.json")))["outline"]
    hard = json.load(open(os.path.join(HERE, "model", "mcg.json")))["plaza_poly"]
    site = unary_union([Polygon([(x, -y) for x, y in p]).buffer(0) for p in (line, hard)])
    for g in getattr(site, "geoms", [site]):
        for dd, c in ((d, SITE["buff"]), (dg, 0), (dy, 0)):
            dd.polygon(q(list(g.exterior.coords)), fill=c)
    for kind in ("grey", "buff", "gravel", "path", "lawn", "dry"):
        for p in shapes[kind]:
            d.polygon(q(p), fill=SITE[kind])
            dg.polygon(q(p), fill=90 if kind in ("lawn", "dry") else 0)
            dy.polygon(q(p), fill=0)


def paint(ways, trees, houses, half, px):
    """The land as seen from above, model -half to half, px a side: drawn at twice that and brought down, so no edge
    is a saw's."""
    n = px * 2
    k = n / (2 * half)
    q = lambda pts: [((x + half) * k, (z + half) * k) for x, z in pts]
    im = Image.new("RGB", (n, n), YARD_PAVE)
    green, yard = Image.new("L", (n, n), 0), Image.new("L", (n, n), 255)
    d, dg, dy = ImageDraw.Draw(im), ImageDraw.Draw(green), ImageDraw.Draw(yard)
    inside = lambda pts: any(abs(x) < half + 60 and abs(z) < half + 60 for x, z in pts)

    def line(p, w, col, mark=None):
        w = max(1, int(round(w * k)))
        d.line(q(p), fill=col, width=w, joint="curve")
        dg.line(q(p), fill=0, width=w, joint="curve")
        dy.line(q(p), fill=0, width=w, joint="curve")
        if w > 6:
            for x, z in q(p):
                for dd, c in ((d, col), (dg, 0), (dy, 0)):
                    dd.ellipse((x - w / 2, z - w / 2, x + w / 2, z + w / 2), fill=c)

    # Barassi Way runs on from the street built at the stand's foot (south.py), which is a few metres off its line on the map
    ways = [(t, [(x, z) for x, z in south.CENTRE] + [c for c in p if c[0] > 150] if t.get("name") == "Barassi Way" and p[-1][0] > 150 else p)
            for t, p in ways]
    ways = [(t, p) for t, p in ways if len(p) > 1 and inside(p)]
    # what is flat and wide, the big ones first
    areas = []
    for t, p in ways:
        if len(p) > 3 and p[0] == p[-1] and "building" not in t and t.get("tunnel") != "yes" and t.get("location") != "underground":
            c, kind = area_paint(dict(t, _east=p[0][0] > 0))
            if c:
                a = np.array(p)
                size = abs(np.sum(a[:-1, 0] * a[1:, 1] - a[1:, 0] * a[:-1, 1])) / 2
                # a pitch lies on whatever surrounds it, water is never under a park
                areas.append((-size if c != WATER and t.get("leisure") != "pitch" else (-1.0 if c == WATER else 0.0), t, p, c, kind))
    areas.sort(key=lambda a: a[0])
    for _, t, p, c, kind in areas:
        d.polygon(q(p), fill=c)
        dg.polygon(q(p), fill={"g": 255, "o": 90}.get(kind, 0))
        dy.polygon(q(p), fill=0)
        if t.get("leisure") == "pitch" and "tennis" in t.get("sport", ""):
            r = np.array(Polygon(p).minimum_rotated_rectangle.exterior.coords)[:4]
            e = np.linalg.norm(np.diff(np.r_[r, r[:1]], axis=0), axis=1)
            if e[0] < e[1]:
                r = np.roll(r, -1, 0)
                e = np.roll(e, -1)
            # one court or a row of them side by side in the outline
            c0, u, v = r.mean(0), (r[1] - r[0]) / e[0], (r[2] - r[1]) / e[1]
            if e[0] > 40:                    # side by side along the long way
                u, v, e = v, -u, e[::-1]
            m = max(1, int(round(e[1] / 17.5))) if e[1] > 22 else 1
            for i in range(m):
                o = c0 + v * (e[1] / m * (i + 0.5) - e[1] / 2)
                at = lambda a, b: o + u * a + v * b
                d.polygon(q([at(-11.9, -5.5), at(11.9, -5.5), at(11.9, 5.5), at(-11.9, 5.5)]), fill=P.COURT)
                for a0, b0, a1, b1 in ((-11.9, -5.5, 11.9, -5.5), (-11.9, 5.5, 11.9, 5.5), (-11.9, -4.1, 11.9, -4.1), (-11.9, 4.1, 11.9, 4.1),
                                       (-11.9, -5.5, -11.9, 5.5), (11.9, -5.5, 11.9, 5.5), (-6.4, -4.1, -6.4, 4.1), (6.4, -4.1, 6.4, 4.1),
                                       (-6.4, 0, 6.4, 0), (0, -6.4, 0, 6.4)):
                    d.line(q([at(a0, b0), at(a1, b1)]), fill=(150, 168, 180), width=max(1, int(round(0.16 * k))))
    # railways: ballast, then the rails
    rails = [(t, p) for t, p in ways if t.get("railway") in ("rail", "light_rail", "tram") and t.get("tunnel") != "yes"]
    for t, p in rails:
        if t["railway"] == "rail":
            line(p, 4.4, BALLAST)
    for t, p in rails:
        if t["railway"] == "rail":
            line(p, 2.5, SLEEPERS)
    # paths, then streets: kerb and footpath first, the wider street over the narrower
    streets = sorted([(WIDTH[t["highway"]], t, p) for t, p in ways if t.get("highway") in WIDTH and t.get("tunnel") != "yes"
                      and t.get("area") != "yes" and t.get("indoor") != "yes" and not (len(p) > 3 and p[0] == p[-1] and t["highway"] == "pedestrian")],
                     key=lambda a: a[0])
    for w, t, p in streets:
        if w < 4.6 and t["highway"] != "service":
            line(p, w if t.get("footway") != "sidewalk" else 1.8, KERB if t.get("footway") in ("sidewalk", "crossing") else PATH)
    for w, t, p in streets:
        if w >= 6 and t["highway"] not in ("motorway", "trunk") and "link" not in t["highway"]:
            line(p, w + 5.0, KERB)
    for w, t, p in streets:
        if w >= 4.6 or t["highway"] == "service":
            line(p, w, PARKING if t.get("service") == "parking_aisle" else ASPHALT)
    site_ground(d, dg, dy, q)
    for w, t, p in streets:
        if w >= 9:
            d.line(q(p), fill=LINE, width=max(1, int(round(0.22 * k))), joint="curve")
    for t, p in rails:
        for o in (-0.72, 0.72):
            s = ribbon(p, o - 0.09, o + 0.09)
            if s is not None:
                d.polygon(q(s), fill=RAIL)
    # cars: at the kerbs of the side streets and in the car parks, as from the air
    rng = np.random.default_rng(31)
    lots = [Polygon(p) for _, t, p, c, kd in areas if t.get("amenity") == "parking" and c == PARKING and len(p) > 3]
    tree = STRtree(lots) if lots else None

    def car(at, along):
        side = np.array([-along[1], along[0]])
        c = np.array(CARS[rng.integers(len(CARS))])
        f = lambda a, b: at + along * a + side * b
        d.polygon(q([f(-2.2, -0.9), f(2.2, -0.9), f(2.2, 0.9), f(-2.2, 0.9)]), fill=tuple(int(v) for v in c))
        d.polygon(q([f(-1.3, -0.72), f(0.9, -0.72), f(0.9, 0.72), f(-1.3, 0.72)]), fill=tuple(int(v) for v in c * 0.55))

    for w, t, p in streets:
        aisle = t.get("service") == "parking_aisle"
        if not aisle and t["highway"] not in ("residential", "unclassified", "tertiary"):
            continue
        a = np.array(p)
        for s, e in zip(a[:-1], a[1:]):
            L = np.linalg.norm(e - s)
            if L < 14:
                continue
            u = (e - s) / L
            v = np.array([-u[1], u[0]])
            if np.hypot(*((s + e) / 2)) < 190:
                continue
            for sd in (-1, 1):
                for x in np.arange(9, L - 9, 2.6 if aisle else 6.1):
                    if rng.random() > (0.4 if aisle else 0.5):
                        continue
                    at = s + u * x + v * sd * (5.0 if aisle else w / 2 - 1.05)
                    if aisle and not any(lots[i].contains(Point(at)) for i in tree.query(Point(at))):
                        continue
                    car(at, v if aisle else u)
    # nobody's yard more than 28 m from a house: a river bank, a rail reserve
    lived = Image.new("L", (px // 4, px // 4), 0)
    dl = ImageDraw.Draw(lived)
    for h in houses:
        dl.polygon([((x + half) * px / 8 / half, (z + half) * px / 8 / half) for x, z in h.exterior.coords], fill=255)
    m4 = 28.0 * px / 8 / half
    lived = lived.filter(ImageFilter.GaussianBlur(m4 / 2)).point(lambda v: min(255, v * 12)).resize((px, px), Image.BILINEAR)
    foot = Image.new("L", (n, n), 0)
    df = ImageDraw.Draw(foot)
    for h in houses:
        pts = list(h.exterior.coords)
        if inside(pts):
            d.polygon(q(pts), fill=UNDER)
            for dd in (dg, dy):
                dd.polygon(q(pts), fill=0)
            df.polygon(q(pts), fill=255)
    small = lambda a: np.asarray(a.resize((px, px), Image.BOX), np.float32)
    a = small(im)
    g, y = small(green)[..., None] / 255.0, small(yard)[..., None] / 255.0
    f = foot.resize((px, px), Image.BOX)
    rng = np.random.default_rng(7)
    m = 2 * half
    broad, mid, fine = noise(px, int(m / 85), rng), noise(px, int(m / 22), rng), noise(px, int(m / 5), rng)
    dry = np.clip(0.42 + broad * 1.0 + mid * 0.9 + fine * 0.35, 0, 1)[..., None]
    wild = y * (1.0 - np.asarray(lived, np.float32)[..., None] / 255.0)
    y = y - wild
    a, g = a * (1 - wild) + np.array(GRASS, np.float32) * wild, np.maximum(g, wild)
    a = a * (1 - g) + (a * (1 - dry) + (np.array(DRY, np.float32) + a - np.array(GRASS, np.float32)) * dry) * g
    lot = np.clip(0.5 + noise(px, int(m / 7), rng) * 2.4 + mid * 0.7, 0, 1)[..., None]
    dark = np.clip(noise(px, int(m / 6), rng) * 3.0, 0, 1)[..., None]
    town = np.array(YARD_LAWN, np.float32) * lot + np.array(YARD_PAVE, np.float32) * (1 - lot)
    town = town * (1 - dark) + np.array(YARD_DARK, np.float32) * dark
    a = a * (1 - y) + town * y
    a *= (1.0 + mid * 0.10 + fine * 0.10)[..., None]
    # the shade at a wall's foot and under each crown (bare ground there, browner)
    ks = px / m
    wall = np.asarray(f.filter(ImageFilter.GaussianBlur(2.2 * ks)), np.float32) / 255.0
    a *= (1.0 - 0.38 * wall)[..., None]
    sh = Image.new("L", (px, px), 0)
    ds = ImageDraw.Draw(sh)
    for x, z, h, r in trees:
        if abs(x) < half and abs(z) < half:
            cx, cz, rr = (x + half) * ks, (z + half) * ks, r * 0.95 * ks
            ds.ellipse((cx - rr, cz - rr, cx + rr, cz + rr), fill=int(min(235, 110 + 9 * h)))
    s = np.asarray(sh.filter(ImageFilter.GaussianBlur(1.3 * ks)), np.float32)[..., None] / 255.0
    a = a * (1 - 0.5 * s) + np.array([7.0, 4.0, 0.0], np.float32) * s
    a += ((rng.random((px, px), np.float32) - 0.5) * 5)[..., None]
    return np.clip(a, 0, 255).astype(np.uint8)


# ---- trees ----------------------------------------------------------------------------------------------------------

BARE = {"Ulmus", "Platanus", "Quercus", "Acer", "Tilia", "Zelkova", "Fraxinus", "Populus", "Liquidambar", "Ginkgo", "Pyrus",
        "Jacaranda", "Melia", "Prunus", "Betula", "Celtis", "Aesculus", "Salix", "Magnolia", "Crataegus", "Gleditsia", "Robinia"}
GUMS = {"Eucalyptus", "Corymbia", "Angophora"}
PINES = {"Pinus", "Cedrus", "Cupressus", "Araucaria", "Agathis", "Sequoia", "Podocarpus", "Prumnopitys", "Hesperocyparis"}
# a full-grown one's height and crown radius, by eye against Google Earth's Yarra Park and Fitzroy Gardens
SIZES = {"Ulmus": (17, 7.0), "Platanus": (15, 6.2), "Quercus": (14, 6.2), "Eucalyptus": (16, 5.4), "Corymbia": (17, 5.4), "Angophora": (14, 5.2),
         "Ficus": (15, 7.5), "Pinus": (17, 5.0), "Cedrus": (16, 5.5), "Cupressus": (16, 3.4), "Araucaria": (20, 3.4), "Callitris": (7, 1.7),
         "Phoenix": (10, 2.6), "Washingtonia": (14, 1.9), "Acacia": (7, 3.0), "Allocasuarina": (8, 2.6), "Casuarina": (11, 3.0),
         "Populus": (19, 4.0), "Lophostemon": (12, 4.6), "Grevillea": (12, 3.2), "Pittosporum": (6, 2.4), "Hakea": (4, 1.6)}
# crown albedos as the eye reads them; the photo's own crowns against its white roofs
CROWN = {"olive": (62, 63, 45), "green": (52, 64, 40), "lime": (68, 78, 43), "bare": (72, 64, 55), "dark": (40, 48, 36), "grey": (60, 65, 52)}


def canopy():
    a = np.load(os.path.join(WORK, "chm.npy")).astype(np.float32)
    s = a.shape[0] / 2200.0

    def at(x, z):
        i, j = ((np.asarray(z) + 1100) * s).astype(int), ((np.asarray(x) + 1100) * s).astype(int)
        return a[np.clip(i, 0, a.shape[0] - 1), np.clip(j, 0, a.shape[1] - 1)]
    return a, at


def plant(osm_trees, ways, houses):
    """Every tree: (x, z, height, crown radius, kind)."""
    from scipy import ndimage
    from shapely.geometry import LineString
    from shapely.ops import unary_union
    rng = np.random.default_rng(11)
    chm, tall = canopy()
    top = ndimage.maximum_filter(chm, size=9)
    s = chm.shape[0] / 2200.0
    high = lambda x, z: float(top[int(np.clip((z + 1100) * s, 0, chm.shape[0] - 1)), int(np.clip((x + 1100) * s, 0, chm.shape[1] - 1))])
    built = [h for h in houses] + [P.outline(k).buffer(1.5) for k in P.MARKS if k not in ("tanks", "ids", "aami_in")] + P.show_courts()
    index = STRtree(built)
    hard = [Polygon(p) for t, p in ways if len(p) > 3 and p[0] == p[-1] and (t.get("leisure") == "pitch" or t.get("natural") == "water"
                                                                          or t.get("landuse") == "railway")]
    hard = [h for h in hard if h.is_valid and not h.is_empty]
    hindex = STRtree(hard)
    cell, out = {}, []
    G = 8.0
    # round the MCG every crown is where Google Earth has it (crowns.json): no list there is as good, and none is added
    seen_ = json.load(open(os.path.join(HERE, "crowns.json")))
    zone = Polygon(seen_["zone"]).difference(unary_union([Polygon(p) for p in seen_["holes"]]))

    def near(x, z, gap):
        c = (int(x // G), int(z // G))
        return any(math.hypot(a - x, b - z) < max(gap, 0.0) for i in (-1, 0, 1) for j in (-1, 0, 1) for a, b in cell.get((c[0] + i, c[1] + j), ()))

    def add(x, z, h, r, kind, gap):
        d = math.hypot(x, z)
        # a sapling is not seen from the ground past half a kilometre, and the phone draws every tree
        if d < 158 or d > OUTER - 8 or (r < 2.1 and d > 480) or near(x, z, gap):
            return False
        pt = Point(x, z)
        if roads.contains(pt) if traced else streets.contains(pt):      # Brunton Avenue, Barassi Way and their planters
            return False
        if traced and zone.contains(pt):
            return False
        if any(built[i].contains(pt) for i in index.query(pt)) or any(hard[i].contains(pt) for i in hindex.query(pt)):
            return False
        cell.setdefault((int(x // G), int(z // G)), []).append((x, z))
        out.append([x, z, h, r, kind])
        return True

    streets = unary_union([LineString([(-250, -24), (-182.4, 24.9), (-145.5, 53.9), (-109.5, 85.1)]).buffer(8.0)] +
                          [Polygon([(x, -y) for x, y in south.polys()[k].exterior.coords]) for k in ("road", "court", "ramp")])
    roads = streets.buffer(9.0)
    council, traced = [], False
    for t in json.load(open(os.path.join(WORK, "com_trees.json"), encoding="utf-8")):
        council.append((*xz(float(t["latitude"]), float(t["longitude"])), t.get("genus") or ""))
    kin = STRtree([Point(x, z) for x, z, _ in council])
    lay = lambda genus: "green" if genus == "Platanus" else "bare" if genus in BARE else "olive" if genus in GUMS else "dark" if genus in PINES else "grey" if genus in (
        "Callitris", "Acacia", "Allocasuarina", "Casuarina") else "green"
    # each hole of the picture under the crown's own size
    for x, z, r in seen_["crowns"]:
        i = kin.nearest(Point(x, z))
        genus = council[i][2] if math.hypot(council[i][0] - x, council[i][1] - z) < 9.0 else ""
        kind = lay(genus) if genus else ""
        if any(Polygon(p).contains(Point(x, z)) for p in seen_["planes"]):     # the plane avenue east of Gate 6, the tallest green there
            kind = "lime"
        h = float(np.clip(max(high(x, z) * 1.1, r * 2.3 + 2.5), 5.0, 21.0)) * rng.uniform(0.94, 1.06)
        add(x, z, max(h, 16.5) if kind == "lime" and r > 4.0 else h, r, kind, 0.0)
    print("trees: %d crowns traced round the MCG" % len(out))
    traced = True
    for t in json.load(open(os.path.join(WORK, "com_trees.json"), encoding="utf-8")):
        x, z = xz(float(t["latitude"]), float(t["longitude"]))
        g, age = t.get("genus") or "", t.get("age_description") or ""
        h, r = SIZES.get(g, (9, 3.2))
        if age == "Unestablished":
            h, r = rng.uniform(2.6, 4.2), rng.uniform(0.8, 1.3)
        else:
            f = (0.6 if age == "Semi-mature" else 1.0) * rng.uniform(0.82, 1.15)
            h, r = h * f, r * f * rng.uniform(0.92, 1.08)
            m = high(x, z)
            if m > h:
                h = min(m, h * 1.35)
        kind = lay(g)
        # a planting of saplings a metre apart is drawn as every second one
        add(x, z, h, r, kind, max(1.8, r * 0.62))
    n0 = len(out)
    for x, z in osm_trees:
        h = high(x, z)
        h = h * rng.uniform(1.0, 1.15) if h > 5 else rng.uniform(9, 17)
        add(x, z, h, h * rng.uniform(0.34, 0.46), "", 4.5)
    n1 = len(out)
    # crowns the canopy map has and no list does: Richmond's streets and yards
    can = ndimage.binary_opening(chm >= 2.5)
    dist = ndimage.distance_transform_edt(can) / s
    ys, xs = np.nonzero(can & (dist > 0.9))
    for i in np.argsort(-dist[ys, xs] - 0.05 * chm[ys, xs], kind="stable"):
        x, z = xs[i] / s - 1100, ys[i] / s - 1100
        r = float(np.clip(dist[ys[i], xs[i]] * 1.35, 1.8, 6.0))
        add(x, z, float(np.clip(high(x, z) * 1.2, max(4.0, r * 1.5), 24)), r, "", max(4.4, r * 1.25))
    n2 = len(out)
    # Yarra Park: the canopy map (a winter picture) misses its bare elms and OpenStreetMap lists only some, so its open
    # grass is filled to Google Earth's count, a crown every 14 m or so
    clear = [Polygon(p).buffer(0) for t, p in ways if len(p) > 3 and p[0] == p[-1] and t.get("leisure") == "park" and abs(np.mean([q[0] for q in p])) < 700
             and abs(np.mean([q[1] for q in p])) < 520]
    walks = unary_union([LineString(p).buffer(WIDTH[t["highway"]] / 2 + 1.6) for t, p in ways if t.get("highway") in WIDTH and len(p) > 1
                         and min(math.hypot(*q) for q in p) < 900])
    for g in clear:
        g = g.difference(walks)
        want = g.area / 205.0
        have = sum(1 for t in out if g.contains(Point(t[0], t[1])))
        x0, z0, x1, z1 = g.bounds
        for _ in range(int(want * 14)):
            if have >= want:
                break
            x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
            if g.contains(Point(x, z)):
                h = rng.uniform(9.5, 17)
                have += add(x, z, h, h * rng.uniform(0.36, 0.48), "", 8.6)
    print("trees: council %d, OpenStreetMap %d, canopy map %d, park fill %d" % (n0, n1 - n0, n2 - n1, len(out) - n2))
    kinds = os.path.join(WORK, "tree_kinds.json")
    seen = json.load(open(kinds)) if os.path.exists(kinds) else {}
    pick = np.array(["olive", "green", "bare", "dark", "grey"])
    # trees of one planting go together: which kind an unknown one is, and which elms still stand bare, changes from
    # clump to clump and row to row, not from one tree to the next
    field = lambda seed, m: ndimage.zoom(np.random.default_rng(seed).random((int(2200 / m) + 3,) * 2), m / 10.0, order=1)
    f1, f2 = field(21, 45.0), field(22, 60.0)
    rank = lambda f: (np.argsort(np.argsort(f.ravel())) / f.size).reshape(f.shape)      # evenly spread, 0 to 1
    f1, f2 = rank(f1), rank(f2)
    edge = np.cumsum([0.36, 0.32, 0.12, 0.14, 0.06])
    for t in out:
        i, j = int((t[1] + 1100) / 10), int((t[0] + 1100) / 10)
        k = seen.get("%.0f_%.0f" % (t[0], t[1]))
        if k:
            t[4] = k
        elif not t[4]:
            t[4] = str(pick[min(4, int(np.searchsorted(edge, np.clip(f1[i, j] + rng.normal(0, 0.05), 0, 0.999))))])
        elif t[4] == "bare" and f2[i, j] + rng.normal(0, 0.05) > 0.45:
            t[4] = "green"
    return out


def write_trees(trees):
    rng = np.random.default_rng(5)
    rows, cols = [], []
    for x, z, h, r, kind in trees:
        pine = kind == "dark" and h > 2.9 * r
        rows.append((x, z, h, r, rng.random() * 0.98 + (2.0 if pine else 0.0)))
        c = P.lin(CROWN[kind]) * rng.uniform(0.84, 1.18) * (1 + rng.normal(0, 0.03, 3))
        cols.append(c)
    np.array(rows, "<f4").tofile(os.path.join(OUT, "trees.bin"))
    np.array(cols, "<f4").tofile(os.path.join(OUT, "trees_col.bin"))
    from collections import Counter
    print("trees.bin", len(rows), dict(Counter(t[4] for t in trees)))


# ---- houses ---------------------------------------------------------------------------------------------------------

HOUSE_SHADE = 0.85      # the town stands darker than the sun alone makes it: eaves, trees and neighbours shade it, and none of that is drawn
ROOFS = [((124, 128, 132), 28), ((94, 98, 104), 23), ((58, 61, 68), 15), ((104, 62, 50), 10), ((86, 52, 47), 7), ((78, 68, 60), 6), ((166, 168, 169), 11)]
WALLS = [((140, 134, 123), 22), ((158, 157, 153), 20), ((90, 60, 51), 22), ((84, 73, 62), 10), ((110, 110, 109), 17), ((74, 77, 82), 9)]


def pick(rng, table):
    w = np.array([b for _, b in table], float)
    return np.array(table[rng.choice(len(table), p=w / w.sum())][0], float) * rng.uniform(0.92, 1.08) * HOUSE_SHADE


def town():
    """[(outline, height or None, floors or None, class, name)] within the ring, clear of the MCG and the modelled buildings."""
    keep = []
    own = STRtree([P.outline(k).buffer(2) for k in P.MARKS if k not in ("tanks", "ids", "aami_in")] + [c.buffer(3) for c in P.show_courts()]
                  + [Point(*t).buffer(7) for t in P.MARKS["tanks"]])
    for b in json.load(open(os.path.join(WORK, "overture.json"), encoding="utf-8")):
        g = wkt.loads(b["wkt"])
        g = max(g.geoms, key=lambda q: q.area) if isinstance(g, MultiPolygon) else g
        p = Polygon([xz(y, x) for x, y in g.exterior.coords]).buffer(0)
        if p.is_empty or p.geom_type != "Polygon" or p.area < 16:
            continue
        c = p.centroid
        if abs(c.x) > 1560 or abs(c.y) > 1560 or p.distance(Point(0, 0)) < 185:
            continue
        if b["class"] in ("roof", "carport", "train_station", "transportation", "bridge_structure", "grandstand", "stadium", "storage_tank"):
            continue
        if any(own.geometries[i].intersection(p).area > 0.2 * p.area for i in own.query(p)):
            continue
        keep.append((p, b["height"], b["num_floors"], b["class"] or "", b["name"] or ""))
    return keep


def houses_and_blocks(all_):
    rng = np.random.default_rng(3)
    recs, cols, n_h = [], [], 0
    g = P.Geo()
    blocks = 0
    for p, h, fl, cls, name in all_:
        c = p.centroid
        if math.hypot(c.x, c.y) > OUTER - 2:
            continue                      # past the ring the background scene draws the town
        rect = p.minimum_rotated_rectangle
        fill = p.area / max(rect.area, 1)
        h = float(h) if h else (float(fl) * 3.2 + 1.2 if fl else None)
        roof, wall = pick(rng, ROOFS), pick(rng, WALLS)
        terrace = c.x < 560 and c.y < -120          # Jolimont and East Melbourne: two floors nearly throughout
        if p.area < 420 and fill > 0.7 and (h is None or h < 9.5) and cls not in ("retail", "commercial", "industrial", "office", "warehouse", "apartments"):
            two = (h > 5.8) if h else rng.random() < (0.72 if terrace else 0.3)
            eave = (rng.uniform(5.9, 6.7) if two else rng.uniform(3.4, 4.1)) if p.area > 36 else rng.uniform(2.3, 2.7)
            q = p.simplify(0.7)
            q = rect if fill > 0.86 or q.geom_type != "Polygon" or len(q.exterior.coords) > 9 else q
            pts = np.array(q.exterior.coords)[:-1]
            gable = rng.random() < 0.42 and len(pts) == 4
            recs += [float(len(pts)), -(eave + (100.0 if gable else 0.0))] + [float(v) for v in pts.ravel()]
            cols += [int(max(1, round(v * 255))) for v in np.r_[P.lin(wall), P.lin(roof)]]
            n_h += 1
            continue
        if h is None:
            h = {"apartments": 12.5, "office": 13.0, "hospital": 18.0, "warehouse": 7.0, "industrial": 7.0, "church": 11.0}.get(
                cls, 9.5 if p.area > 1800 else rng.uniform(6.2, 8.4))
        block(g, p, max(h, 2.8), roof, wall, cls, rng)
        blocks += 1
    belt(g, all_, rng)
    np.array(recs, "<f4").tofile(os.path.join(OUT, "buildings.bin"))
    np.array(cols, np.uint8).tofile(os.path.join(OUT, "buildings_col.bin"))
    print("houses", n_h, "blocks", blocks, "at", np.unique([len(v) for v in g.p.values()]))
    P.write(g, os.path.join(OUT, "town.glb"), "town", 8)


def belt(g, all_, rng):
    """The town between the ring and the horizon's own (1.0 to 1.5 km): the background scene has most of its buildings and
    misses whole Richmond streets, which lay there as bare grass. Each missing one from its own outline, plain: four
    walls and a pitched roof, or a flat one on a bigger."""
    import reland
    have = []
    G = reland.Glb(os.path.join(P.ASSETS, "mcg_backdrop_part1.glb"))
    for nm, p, ix in G.prims:
        if nm.startswith("bg_roof"):
            v = G.read(p)[G.read(ix).ravel()].reshape(-1, 3, 3)[:, :, [0, 2]]
            have += [q for q in map(Polygon, v) if q.is_valid and q.area > 0.5]
    index = STRtree(have)
    g.p["far"] = []
    n = 0
    for p, h, fl, cls, _name in all_:
        c = p.centroid
        if math.hypot(c.x, c.y) < OUTER - 2 or max(abs(c.x), abs(c.y)) > BELT or p.area < 40:
            continue
        if any(have[i].intersection(p).area > 0.08 * p.area for i in index.query(p)):
            continue
        rect = p.minimum_rotated_rectangle
        h = float(h) if h else (float(fl) * 3.2 + 1.2 if fl else None)
        roof, wall = pick(rng, ROOFS), pick(rng, WALLS)
        b = g.base(p)
        if p.area < 420 and (h is None or h < 9.5):
            eave = b + (rng.uniform(5.9, 6.7) if (h or 0) > 5.8 or rng.random() < 0.25 else rng.uniform(3.4, 4.1))
            r = P.ccw(np.array(rect.exterior.coords))
            if np.linalg.norm(r[1] - r[0]) < np.linalg.norm(r[2] - r[1]):
                r = np.roll(r, -1, 0)
            g.wall(r, b - 1.0, eave, tuple(wall), "far")
            half = np.linalg.norm(r[2] - r[1]) / 2
            along = (r[1] - r[0]) / max(np.linalg.norm(r[1] - r[0]), 1e-6)
            hip = min(half, np.linalg.norm(r[1] - r[0]) / 2) * (0.9 if rng.random() < 0.6 else 0.02)
            top = eave + half * 0.5
            e, f = (r[0] + r[3]) / 2 + along * hip, (r[1] + r[2]) / 2 - along * hip
            q = [(x, eave, z) for x, z in r]
            e, f = (e[0], top, e[1]), (f[0], top, f[1])
            m = r.mean(0)
            for a, d, j0, j1 in ((q[0], q[1], f, e), (q[2], q[3], e, f)):
                o = (np.array(a) + np.array(d)) / 2 - np.array([m[0], eave, m[1]])
                g.quad(a, d, j0, j1, tuple(roof), (o[0], 6.0, o[2]), "far")
            for a, d, j in ((q[1], q[2], f), (q[3], q[0], e)):
                o = (np.array(a) + np.array(d)) / 2 - np.array([m[0], eave, m[1]])
                g.tri(a, d, j, tuple(roof if hip > 1 else wall), (o[0], 1.0, o[2]), "far")
        else:
            q = p.simplify(1.2)
            q = rect if q.geom_type != "Polygon" or q.is_empty else Polygon(q.exterior)
            h = h or {"apartments": 12.5, "office": 13.0, "hospital": 18.0, "church": 11.0}.get(cls, 7.5)
            g.wall(list(q.exterior.coords), b - 1.0, b + max(h, 3.0), tuple(wall), "far")
            g.flat(q, b + max(h, 3.0), tuple(roof), m="far")
        n += 1
    print("belt: %d buildings the background scene has not, %d triangles" % (n, len(g.p["far"])))


def block(g, p, h, roof, wall, cls, rng):
    """Flats, offices, shops, works: a parapet, a flat roof with its plant, and a row of windows a floor."""
    q = p.simplify(0.5)
    if q.geom_type != "Polygon" or q.is_empty:
        return
    q = Polygon(q.exterior)
    b = g.base(q)
    ring = P.ccw(np.array(q.exterior.coords))
    glassy = cls in ("office", "hospital", "commercial") and h > 13
    if glassy:
        wall = np.array((120, 126, 130), float) * rng.uniform(0.8, 1.2)
    top = b + h
    g.wall(ring, b - 1.0, top, tuple(wall))
    inn = P.grow(q, -0.45)
    if h > 5 and not inn.is_empty and inn.geom_type == "Polygon" and inn.area > 20:
        g.flat(q.difference(inn), top, tuple(wall))
        g.wall(list(inn.exterior.coords), top - 0.7, top, tuple(wall * 0.8), inside=True)
        g.flat(inn, top - 0.7, tuple(roof))
    else:
        g.flat(q, top, tuple(roof))
    if q.area > 500:
        r = P.grow(q, -4.0)
        for _ in range(min(5, int(q.area / 600) + 1)):
            if r.is_empty or r.geom_type != "Polygon":
                break
            x0, z0, x1, z1 = r.bounds
            x, z = rng.uniform(x0, x1), rng.uniform(z0, z1)
            if r.contains(Point(x, z)):
                w, l, k = rng.uniform(1.2, 3.4), rng.uniform(1.2, 4.0), rng.uniform(1.2, 2.6)
                a = [(x - w, z - l), (x + w, z - l), (x + w, z + l), (x - w, z + l)]
                g.wall(a, top - 0.7, top + k, (134, 136, 136))
                g.flat(Polygon(a), top + k, (150, 152, 152))
    floors = max(1, int(round((h - 0.6) / 3.3)))
    fh = (h - 0.7) / floors
    if h < 4.5:
        return
    for i in range(len(ring)):
        a, c = ring[i], ring[(i + 1) % len(ring)]
        L = np.linalg.norm(c - a)
        if L < 3.2:
            continue
        u = (c - a) / L
        o = np.array([u[1], -u[0]])
        m = 1 if glassy else max(1, int(L / (4.4 if floors > 1 else 6.0)))
        for f in range(floors):
            z0, z1 = b + f * fh + 0.95, b + f * fh + fh - 0.55
            for j in range(m):
                s0, s1 = L * (j + 0.2) / m, L * (j + 0.8) / m
                if glassy:
                    s0, s1 = 0.3, L - 0.3
                e0, e1 = a + u * s0 + o * 0.06, a + u * s1 + o * 0.06
                g.quad((e0[0], z0, e0[1]), (e1[0], z0, e1[1]), (e1[0], z1, e1[1]), (e0[0], z1, e0[1]), (44, 54, 64), (o[0], 0, o[1]), "glass")


# ---- the background scene's own ground picture -----------------------------------------------------------------------

def write_scene(path, D, blob, new):
    """Write the scene D again, with `new`'s bytes in those buffer views (a picture's)."""
    import struct
    out, views = bytearray(), D["bufferViews"]
    for i, v in enumerate(views):
        d = new[i] if i in new else blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        while len(out) % 4:
            out.append(0)
        v["byteOffset"], v["byteLength"] = len(out), len(d)
        out.extend(d)
    while len(out) % 4:
        out.append(0)
    D["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(D, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def bake(ways, trees, houses):
    """Paint mcg_backdrop_part1.glb's baked ground (4096 pixels over about 3 km) with the same hand as the ring's map."""
    import join_band as J
    import io
    path = os.path.join(OUT, "mcg_backdrop_part1.glb")
    pos, uv, _ = J.near_bake("mcg", path)
    cu, cv, err, _ = J.plan_fit(pos, uv, OUTER - 50, OUTER + 300)
    half = 1560.0
    a = paint(ways, trees, houses, half, 4096)
    ty, tx = np.meshgrid((np.arange(4096) + 0.5) / 4096, (np.arange(4096) + 0.5) / 4096, indexing="ij")
    A = np.linalg.inv(np.array([[cu[0], cu[1]], [cv[0], cv[1]]]))
    x = A[0, 0] * (tx - cu[2]) + A[0, 1] * (ty - cv[2])
    z = A[1, 0] * (tx - cu[2]) + A[1, 1] * (ty - cv[2])
    print("bake: mapping fit median %.2g; picture spans x %.0f to %.0f, z %.0f to %.0f" % (err, x.min(), x.max(), z.min(), z.max()))
    k = 4096 / (2 * half)
    im = J.sample(J.lin(a), (x + half) * k / 4096, (z + half) * k / 4096)
    im = J.srgb8(im)
    raw = open(path, "rb").read()
    import struct
    jl = struct.unpack("<I", raw[12:16])[0]
    D = json.loads(raw[20:20 + jl])
    blob = raw[28 + jl:]
    pr = [m for m in D["meshes"] if m["name"].startswith("bg_near_ground")][0]["primitives"][0]
    tex = D["textures"][D["materials"][pr["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
    img = D["images"][tx_source(tex)]
    buf = io.BytesIO()
    Image.fromarray(im).save(buf, "WEBP", quality=88, method=5)
    new = buf.getvalue()
    img["name"] = "ground_baked_toned_" + hashlib.sha256(new).hexdigest()[:8]     # a new name, so the import is made again
    write_scene(path, D, blob, {img["bufferView"]: new})
    print("bake: wrote", path, len(new), "bytes of picture")


# the background scene past the ring, brought to the same paints: its houses were cream and its trees lime beside ours
TONE = {"facade_house": (0.32, 0.37, 0.42), "roof_house_tile": (0.45, 0.64, 0.9), "roof_house_metal": (0.72, 0.72, 0.72), "facade_block_brick": (0.3, 0.27, 0.27), "facade_block_apart": (0.47, 0.46, 0.45),
        "facade_block_office": (0.5, 0.5, 0.5), "facade_block_clad": (0.42, 0.42, 0.42), "roof_block_apart_big": (0.52, 0.52, 0.54), "roof_block_brick_big": (0.52, 0.52, 0.54),
        "roof_block_clad_big": (0.52, 0.52, 0.54), "roof_block_office_big": (0.52, 0.52, 0.54), "tree_elm": (0.55, 0.45, 0.53)}


def tone(name):
    """TONE on the vertex colours of one of the background scene's two files, once (the file says when it has been done)."""
    import struct
    path = os.path.join(OUT, name)
    raw = bytearray(open(path, "rb").read())
    n = struct.unpack("<I", raw[12:16])[0]
    D = json.loads(raw[20:20 + n])
    if D["asset"].get("extras", {}).get("mcg_tone"):
        print("tone: done before", name)
        return
    done = set()
    for m in D["meshes"]:
        for p in m["primitives"]:
            k, a = TONE.get(D["materials"][p["material"]]["name"]), p["attributes"].get("COLOR_0")
            if k is None or a is None or a in done:
                continue
            done.add(a)
            acc = D["accessors"][a]
            v = D["bufferViews"][acc["bufferView"]]
            assert acc["componentType"] == 5123 and acc["type"] == "VEC4" and not v.get("byteStride")
            c = np.frombuffer(raw, "<u2", acc["count"] * 4, 28 + n + v.get("byteOffset", 0) + acc.get("byteOffset", 0)).reshape(-1, 4)
            c = c.copy() if not c.flags.writeable else c
            c[:, :3] = np.clip(c[:, :3] * np.array(k), 0, 65535).astype(np.uint16)
            o = 28 + n + v.get("byteOffset", 0) + acc.get("byteOffset", 0)
            raw[o:o + c.nbytes] = c.tobytes()
    D["asset"]["extras"] = {"mcg_tone": 1}
    js = json.dumps(D, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    rest = bytes(raw[20 + n:])
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(js) + len(rest)) + struct.pack("<II", len(js), 0x4E4F534A) + js + rest)
    print("tone:", name, len(done), "meshes")
    tone_pictures(path)


def tone_pictures(path):
    """The flats', offices' and big roofs' walls are a picture with no plain part, so a vertex colour never reaches them
    (oval3d_backdrop.gdshader): TONE goes on the picture, in linear light."""
    import io
    import struct
    import join_band as J
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    D, blob, new = json.loads(raw[20:20 + n]), raw[28 + n:], {}
    for m in D["materials"]:
        t = m.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        if m["name"] not in TONE or not t:
            continue
        img = D["images"][tx_source(D["textures"][t["index"]])]
        v = D["bufferViews"][img["bufferView"]]
        im = Image.open(io.BytesIO(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]))
        if im.mode != "RGB" or img["bufferView"] in new:
            continue                                   # a picture with a plain wall takes the vertex colour instead
        buf = io.BytesIO()
        Image.fromarray(J.srgb8(J.lin(np.array(im)) * np.array(TONE[m["name"]]))).save(buf, "WEBP", quality=90, method=6)
        new[img["bufferView"]] = buf.getvalue()
        img["name"] += "_toned_" + hashlib.sha256(buf.getvalue()).hexdigest()[:8]
        print("tone:", img["name"], np.array(im).reshape(-1, 3).mean(0).round(), "to", np.array(Image.open(buf)).reshape(-1, 3).mean(0).round())
    if new:
        write_scene(path, D, blob, new)


def tx_source(t):
    return t["source"] if "source" in t else next(iter(t["extensions"].values()))["source"]


def main():
    todo = set(sys.argv[1:]) or {"ground", "trees", "houses", "bake"}
    osm_trees, ways = osm()
    T = town()
    built = [t[0] for t in T]
    outlines = built + [P.outline(k) for k in P.MARKS if k not in ("tanks", "ids", "aami_in")] + P.show_courts()
    trees = plant(osm_trees, ways, [b for b in built if math.hypot(b.centroid.x, b.centroid.y) < 1100])
    if "trees" in todo:
        write_trees(trees)
    if "houses" in todo:
        houses_and_blocks(T)
    spots = [(x, z, h, r) for x, z, h, r, _ in trees]
    if "ground" in todo:
        a = paint(ways, spots, outlines, SPAN / 2, 4096)
        path = os.path.join(OUT, "surrounds.webp")
        Image.fromarray(a).save(path, quality=90, method=5)
        # the ring and the background scene's ground are one painting, so join_band.py has no band to blend: tell it so
        json.dump({"ground": "mcg", "band_m": 0.0, "outer_m": OUTER, "span_m": SPAN, "tint": [1.0, 1.0, 1.0], "by": "tools/grounds/mcg/suburb.py",
                   "written": hashlib.sha256(open(path, "rb").read()).hexdigest()}, open(os.path.join(OUT, "surrounds_join.json"), "w"), indent=1)
        print("surrounds.webp", a.shape, os.path.getsize(path))
    if "bake" in todo:
        bake(ways, spots, outlines)
        tone("mcg_backdrop_part1.glb")
        tone("mcg_backdrop_part2.glb")


if __name__ == "__main__":
    main()
