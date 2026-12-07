"""Marvel Stadium's surroundings from OpenStreetMap (Marvel rebuild to the MCG standard, stage 6).

Paints the ground round Marvel Stadium, 2 km a side at 1 m a pixel: Victoria Harbour and the Yarra, the
Southern Cross rail yards, Docklands' streets, plazas and promenades, building footprints. Lists every
mapped tree and extrudes the buildings (Docklands' and the CBD's towers to their mapped heights), as
tools/grounds/optus/surrounds.py does for Optus (docs/MCG_STANDARD.md, Surroundings).

    python3 tools/grounds/marvel/surrounds.py [tile.osm ...]

With no file it fetches the area in nine tiles (the API's limit) and the river's multipolygons from the
OpenStreetMap API. Writes assets/grounds/marvel/surrounds.webp, trees.bin (x, z, height, canopy radius, shade per tree) and
buildings.bin (per building: point count, height, then x, z of each footprint point), all float32 in
the model's metres: x east, z south, the model's 0, 0 at the middle of the map.
Map data (c) OpenStreetMap contributors, ODbL.
"""
import math
import os
import sys
import urllib.request
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import land  # noqa: E402  (tools/grounds/marvel/land.py: the real land under each building)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import osm_structures  # noqa: E402  (tools/grounds/osm_structures.py: shelters, canopies and the like are not solid blocks)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "backdrop"))
import join_band  # noqa: E402  (tools/grounds/backdrop/join_band.py: the backdrop's open ground, the join band)

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "..", "..", "..", "assets", "grounds", "marvel")
# The model's 0, 0 (x east, y north): the middle of the pitch, OpenStreetMap way 10583685, which the
# model was measured round (.claude/review/marvel/mv/osm/geo.json).
LAT0, LON0 = -37.816495302702705, 144.9475565216216
KX = 111320.0 * math.cos(math.radians(LAT0))
KY = 110574.0
BBOX = (LON0 - 0.0125, LAT0 - 0.0099, LON0 + 0.0125, LAT0 + 0.0099)   # lon/lat, about 2.2 x 2.2 km
# The Yarra and Victoria Harbour, mapped as multipolygons.
RELATIONS = [954522, 11570858]
SIZE = 2048            # pixels a side, 1 m each, centred on the model's 0, 0
STADIUM_WAY = "22971441"
SUNSET_PLAZA = [(-198.1, -34.0), (-223.8, -42.3), (-220.1, -53.6), (-206.7, -92.3), (-202.4, -104.2), (-176.7, -95.2)]
# Buildings modelled one by one from Google Earth in tools/grounds/marvel/landmarks.py (landmarks.glb):
# left out of buildings.bin so they are not drawn twice.
LANDMARK_WAYS = {"1499822179", "33261083", "221441430", "33261092", "44158938", "1246185747", "296368687", "332358301", "221441428", "992236548",
                 "57019580",  # AFL House: a 2 m strip along the stadium's own west building, which the model has
                 "1507403839", "1507403840"}  # HOME Docklands' two towers (101 m): OpenStreetMap has no height for them
# City of Melbourne structures modelled in landmarks.py instead (round 10 audit: plain boxes within 250 m), and the
# stadium's own structure (8392), whose upper parts fell outside its outline and floated over the east offices.
LANDMARK_SIDS = {10757, 16888, 3046, 6153, 9966, 9967, 15419, 11459}  # 15419: ext_000's foreground office, 11459: c_se's (round 12 self-check)  # round 12: 6153, 9966, 9967 modelled in landmarks.py (c_nw, c_sw roofs)
# 8392: the stadium's own floating parts. 1044-1055: Central Pier's sheds and kiosks over the harbour; the pier was
# closed in 2023 and its sheds are gone from Google Earth (PC check of round 11, top and obl_se).
DROP_SIDS = {8392} | set(range(1044, 1056))

# Colours: Google Earth's over Docklands, painted through the match light's measured response (GroundModels
# SURROUNDS tint 2.0, 1.4, 0.95, then about R 0.95x - 10, G 0.84x, B 0.85x on screen), so each renders as
# Google Earth shows it: dry summer grass, green irrigated lawns, the dark river.
BASE = (132, 134, 132)  # round 13 (PC check of round 12: the ground read beige-cream, Google Earth mid grey)         # Docklands is paved and built over: the city's grey between mapped areas
LAWN = (108, 156, 70)          # the irrigated lawns: Stadium Park, Pelican Lawns, the river parks
PITCH = (102, 152, 62)
SCRUB = (137, 137, 100)
WETLAND = (105, 119, 82)
SAND = (221, 220, 176)
ASPHALT = (88, 90, 92)
PARKING = (118, 120, 120)
PATH = (158, 158, 152)
PAVED = (150, 150, 146)        # concrete plazas, promenades and the stadium's concourse
PLAZA = (218, 186, 170)        # the promenades' pavers (Harbour Esplanade, Docklands Park): pale salmon-tan; (206, 150, 128) rendered terracotta against GE (203, 165, 149) (PC check 2026-11-23)
BALLAST = (124, 116, 108)       # the Southern Cross yards; round 11 (PC check): about 14 too dark and too cold against Google Earth's warm rust
RAIL = (92, 80, 70)             # a track: sleepers and rails together, 2.6 m wide (drawn smoothed)
ROOF = (168, 179, 174)
# The map's colours above are as they were drawn through GroundModels' old surrounds tint of 0.84. That tint now lives
# in the map itself, so the ground's material is the backdrop ground's (no tint; plan step 2a on #2347).
MAP_GAIN = 0.84
WATER = (36, 68, 82)            # round 10: Google Earth's harbour reads navy (32, 64, 82); (62, 79, 76) rendered grey-green
URBAN = (132, 134, 132)
WOOD = (84, 101, 59)
DRY = (148, 140, 120)           # unwatered verges by the rail yards: dry brown in Google Earth (c_e, c_ne), not green
DRY_EAST = 50.0                 # grass east of this (metres east) is the rail-side verge

WIDTH = {"motorway": 15, "trunk": 14, "primary": 13, "secondary": 11, "tertiary": 9,
         "residential": 7, "unclassified": 6, "service": 4.5, "living_street": 5,
         "pedestrian": 4, "footway": 2.6, "path": 2.4, "cycleway": 2.6, "steps": 2.5, "track": 3,
         "motorway_link": 7, "trunk_link": 7, "primary_link": 7, "tertiary_link": 6}


def xy(lat, lon):
    """Metres east and north of the model's 0, 0."""
    return ((lon - LON0) * KX, (lat - LAT0) * KY)


def model_xz(e, n):
    return e, -n


def px(e, n):
    x, z = model_xz(e, n)
    return (x + SIZE / 2, z + SIZE / 2)


def fetch(url, path):
    req = urllib.request.Request(url, headers={"User-Agent": "afl-ground-builder/1.0"})
    with urllib.request.urlopen(req, timeout=180) as r, open(path, "wb") as f:
        f.write(r.read())


def _nodes(root, into):
    for n in root.findall("node"):
        into[n.get("id")] = (xy(float(n.get("lat")), float(n.get("lon"))),
                             {t.get("k"): t.get("v") for t in n.findall("tag")})


def load(path, rel_paths):
    roots = [ET.parse(path).getroot()] + [ET.parse(p).getroot() for p in rel_paths]
    nodes = {}
    for r in roots:
        _nodes(r, nodes)
    trees = [e for e, t in nodes.values() if t.get("natural") == "tree"]   # nodes is keyed by id: no repeats
    ways, by_id, seen = [], {}, set()
    for r in roots:
        for w in r.findall("way"):
            pts = [nodes[nd.get("ref")][0] for nd in w.findall("nd") if nd.get("ref") in nodes]
            by_id[w.get("id")] = pts
            if w.get("id") in seen:
                continue
            seen.add(w.get("id"))
            tags = {t.get("k"): t.get("v") for t in w.findall("tag")}
            tags["_id"] = w.get("id")
            ways.append((tags, pts))
    done = set()
    for r in roots:
        for rel in r.findall("relation"):
            tags = {t.get("k"): t.get("v") for t in rel.findall("tag")}
            if tags.get("type") != "multipolygon" or rel.get("id") in done:
                continue
            done.add(rel.get("id"))
            for role in ("outer", "inner"):
                segs = [by_id[m.get("ref")] for m in rel.findall("member")
                        if m.get("type") == "way" and m.get("role") == role and by_id.get(m.get("ref"))]
                for ring in _rings(segs):
                    t = dict(tags) if role == "outer" else {"_hole": "yes"}
                    ways.append((t, ring))
    return trees, ways


def _rings(segs):
    """Joins a multipolygon's member ways into closed rings by their end points."""
    segs = [list(s) for s in segs if len(s) > 1]
    out = []
    while segs:
        ring = segs.pop(0)
        changed = True
        while ring[0] != ring[-1] and changed:
            changed = False
            for i, s in enumerate(segs):
                if s[0] == ring[-1]:
                    ring += s[1:]
                elif s[-1] == ring[-1]:
                    ring += s[::-1][1:]
                elif s[-1] == ring[0]:
                    ring = s[:-1] + ring
                elif s[0] == ring[0]:
                    ring = s[::-1][:-1] + ring
                else:
                    continue
                segs.pop(i)
                changed = True
                break
        if len(ring) > 3:
            out.append(ring if ring[0] == ring[-1] else ring + [ring[0]])
    return out


def area_colour(t):
    if t.get("_hole"):
        return None
    if t.get("natural") == "water" or t.get("waterway") == "riverbank" or t.get("leisure") == "swimming_pool":
        return WATER
    if t.get("natural") == "wetland":
        return WETLAND
    if t.get("natural") in ("sand", "beach"):
        return SAND
    if t.get("amenity") == "parking" and t.get("parking") not in ("underground", "multi-storey"):
        return PARKING
    if t.get("leisure") == "pitch":
        return PITCH
    if t.get("natural") == "wood" or t.get("landuse") == "forest":
        return WOOD
    if t.get("natural") in ("scrub", "heath", "grassland"):
        return SCRUB
    if t.get("landuse") == "grass" and t.get("_dry"):
        return DRY
    if t.get("landuse") in ("grass", "recreation_ground") or t.get("natural") == "grass" \
            or t.get("leisure") in ("garden", "park"):
        return LAWN
    if t.get("landuse") == "railway":
        return BALLAST
    if t.get("landuse") in ("residential",):
        return URBAN
    if t.get("landuse") in ("retail", "commercial", "industrial", "construction") or t.get("area:highway"):
        return PAVED
    if t.get("highway") == "pedestrian" and t.get("area") == "yes":
        return PAVED
    if t.get("place") == "square" or t.get("leisure") == "stadium" and t.get("_id") != STADIUM_WAY:
        return PAVED
    return None


def _area(p):
    a = np.array(p)
    return 0.5 * np.sum(a[:-1, 0] * a[1:, 1] - a[1:, 0] * a[:-1, 1])


def _inside(pt, poly):
    x, y = pt
    c = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            c = not c
    return c


def stadium_ring(ways):
    for t, p in ways:
        if t.get("_id") == STADIUM_WAY:
            return p
    return []


def paint(trees, ways):
    """The map as the game draws it: paint_raw() through MAP_GAIN."""
    a = join_band.lin(np.asarray(paint_raw(trees, ways))) * MAP_GAIN
    return Image.fromarray(join_band.srgb8(a), "RGB")


def paint_raw(trees, ways):
    rng = np.random.default_rng(7)
    # Land the map has nothing on (E-Gate's bare yards, the ground between towers) takes the colour the backdrop paints
    # the same spot (join_band.ground_field), so the two maps agree. A made-up two-scale mottle of BASE there drew as
    # grey smudges from above (pc5 ray probe, #2347).
    rng.random((64, 64)), rng.random((256, 256))   # the old mottle's draws, so the grain below stays as it was
    im = Image.fromarray(join_band.ground_field("marvel", SIZE, float(SIZE), MAP_GAIN), "RGB")
    d = ImageDraw.Draw(im)

    def poly(pts):
        return [px(*p) for p in pts]

    # The concourse round the stadium: concrete paving out to its footprint plus 25 m, under everything else.
    st = stadium_ring(ways)
    if st:
        c = np.mean(np.array(st[:-1]), axis=0)
        grown = [tuple(c + (np.array(p) - c) * (1.0 + 25.0 / max(1.0, np.hypot(*(np.array(p) - c))))) for p in st]
        d.polygon(poly(grown), fill=PAVED)
    for t, p in ways:
        if t.get("landuse") == "grass" and len(p) > 2 and np.array(p)[:, 0].mean() > DRY_EAST:
            t["_dry"] = "yes"
    areas = [(t, p) for t, p in ways if len(p) > 2 and p[0] == p[-1] and (area_colour(t) or t.get("_hole"))]
    # The big ones first so the small ones sit on top; a multipolygon's holes right after their outer.
    areas.sort(key=lambda a: -abs(_area(a[1])))
    for t, p in areas:
        if t.get("_hole"):
            continue
        d.polygon(poly(p), fill=area_colour(t))
    for t, p in ways:
        if t.get("railway") in ("rail", "light_rail", "tram") and len(p) > 1 and t.get("tunnel") != "yes":
            d.line(poly(p), fill=BALLAST, width=5, joint="curve")
    # Each track drawn 4 times finer and shrunk, so it is a smooth dark band, not a 1-pixel line that stair-steps
    # (round 10: the yard's tracks shimmered as wavy lines from the broadcast's distance).
    K = 4
    mask = Image.new("L", (SIZE * K, SIZE * K), 0)
    dm = ImageDraw.Draw(mask)
    for t, p in ways:
        if t.get("railway") in ("rail", "light_rail", "tram") and len(p) > 1 and t.get("tunnel") != "yes":
            dm.line([(x * K + K / 2, y * K + K / 2) for x, y in poly(p)], fill=255, width=int(2.6 * K), joint="curve")
    mask = mask.resize((SIZE, SIZE), Image.BOX)
    im.paste(Image.new("RGB", (SIZE, SIZE), RAIL), (0, 0), mask)
    d = ImageDraw.Draw(im)
    # Roads and paths; bridges are drawn in 3D (bridges.glb), so the river shows under them.
    order = sorted([(WIDTH.get(t.get("highway"), 0), t, p) for t, p in ways
                    if t.get("highway") in WIDTH and len(p) > 1 and t.get("tunnel") != "yes"
                    and t.get("bridge") is None and t.get("area") != "yes"
                    and t.get("layer", "0") in ("0", "-1")
                    # the rail yard's private staff walkways are ballast underfoot, not paved paths
                    and not (t.get("access") in ("private", "no") and t.get("highway") in ("footway", "steps", "path", "service"))],
                   key=lambda a: a[0])
    for w, t, p in order:
        fill = PATH if w < 4.6 and t.get("highway") != "service" else ASPHALT
        if t.get("highway") == "service" and t.get("service") == "parking_aisle":
            fill = PARKING
        d.line(poly(p), fill=fill, width=max(1, int(round(w))), joint="curve")
    # Docklands Sunset Point, the pier plaza on Harbour Esplanade: red-brown pavers with pale bands
    # (Google Earth ge_ferry_b); the map has it only inside the promenade's multipolygon
    d.polygon(poly(SUNSET_PLAZA), fill=PLAZA)
    for k in range(1, 5):
        a, b = SUNSET_PLAZA[0], SUNSET_PLAZA[5]
        f = k / 5.0
        q0 = (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)
        d.line(poly([q0, (q0[0] - 24.0, q0[1] - 8.0)]), fill=(222, 196, 170), width=2)
    for t, p in ways:
        if "building" in t and len(p) > 2 and t.get("building") not in ("roof",) and t.get("_id") != STADIUM_WAY:
            # A roof's grey only under a solid building: an open canopy or shelter stands over the ground it shades, and a
            # feature left out (osm_structures "omit") left a grey footprint on the grass or the ballast (2026-11-27 renders)
            if len(p) > 3 and p[0] == p[-1] and osm_structures.kind(t, abs(_area(p))) != "solid":
                continue
            d.polygon(poly(p), fill=ROOF)
    arr = np.asarray(im, float)
    water = (np.abs(arr - np.array(WATER, float)).max(-1) < 0.5).astype(float)
    shade = Image.new("L", (SIZE, SIZE), 0)
    sd = ImageDraw.Draw(shade)
    for e, n, r, *_ in trees:
        x, y = px(e, n)
        sd.ellipse((x - r, y - r, x + r, y + r), fill=150)
    shade = np.asarray(shade.filter(ImageFilter.GaussianBlur(2.5)), float) / 255
    arr *= (1.0 - 0.45 * shade)[..., None]
    grain = (rng.random((SIZE, SIZE)) - 0.5) * 10
    arr += grain[..., None]
    # No fade to a flat grey at the edge any more: join_band.py blends the outer 60 m into the backdrop's own ground
    # (run `join_band.py apply marvel` after this script)
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


# Round 16 (the person, 27 Nov: "theres too many trees there in our model"): the trees come from the City of Melbourne's
# tree register (Trees, with species and dimensions (Urban Forest), CC BY 4.0): every council tree's real position, species
# and trunk girth. Its 2019 canopy map shows our old crowns were not too few but too big and too even: every tree was drawn
# 7-15 m tall with a 2-6 m crown, where Docklands' trees are mostly young (Harbour Esplanade's pines measure 17-32 cm
# across the trunk, the photos show them slim and about deck high). Each tree is now sized from its trunk.
COM_TREES_URL = ("https://data.melbourne.vic.gov.au/api/explore/v2.1/catalog/datasets/trees-with-species-and-dimensions-"
                 "urban-forest/exports/json?where=within_distance(geolocation%2C%20geom%27POINT(144.9475565%20-37.8164953)"
                 "%27%2C%201400m)")
COM_TREES_CACHE = "/tmp/marvel_com_trees.json"
# the conifers of Harbour Esplanade's rows, drawn one by one in landmarks.py (norfolk_pine)
HARBOUR_CONIFERS = ("Norfolk Island Pine", "Hoop Pine", "Brown Pine")
PALMS = ("Palm",)


def council_trees():
    """The register's trees round the stadium: (east, north, common name, trunk cm or None, age)."""
    import json
    import time
    if not os.path.exists(COM_TREES_CACHE):
        for k in range(5):     # the city's portal drops long exports now and then
            try:
                fetch(COM_TREES_URL, COM_TREES_CACHE)
                break
            except OSError:
                time.sleep(10 * (k + 1))
    out = []
    for r in json.load(open(COM_TREES_CACHE)):
        e, n = xy(float(r["latitude"]), float(r["longitude"]))
        out.append((e, n, r.get("common_name") or "", r.get("diameter_breast_height"), r.get("age_description") or ""))
    return out


def tree_size(name, dbh, age):
    """Height and crown radius (m) from the trunk's girth at chest height (cm); by age where the register has no girth."""
    if dbh is None or dbh <= 0:
        dbh = {"Unestablished": 5, "Juvenile": 10, "Semi-mature": 20, "Mature": 35}.get(age, 20)
    h = float(np.clip(2.5 + 0.30 * dbh, 3.0, 24.0))
    r = float(np.clip(0.8 + 0.075 * dbh, 0.9, 8.0))
    if any(p in name for p in PALMS):
        r = min(r, 2.0)
    return h, r


def is_harbour_conifer(e, n, name):
    return in_harbour_pines(e, n) and name in HARBOUR_CONIFERS


def all_trees(mapped, ways):
    """Every tree: the council's register, then the mapped trees and woods where the register has nothing within 25 m
    (private land and land outside the city, which the register does not cover): (east, north, shade radius, height,
    crown radius), height and crown None for a mapped tree (no size known)."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(11)
    com = council_trees()
    out = []
    for e, n, name, dbh, age in com:
        h, r = tree_size(name, dbh, age)
        out.append((e, n, r, h, r))
    near = cKDTree(np.array([(e, n) for e, n, *_ in com]))
    extra = [(e, n, 4.5, None, None) for e, n in mapped]
    for t, p in ways:
        dens = 90.0 if t.get("natural") == "wood" or t.get("landuse") == "forest" else \
            260.0 if t.get("natural") in ("scrub", "heath") else 0.0
        if dens == 0.0 or len(p) < 4 or p[0] != p[-1] or t.get("_hole"):
            continue
        a = np.array(p)
        lo, hi = a.min(0), a.max(0)
        k = int(abs(_area(p)) / dens)
        for _ in range(k * 3):
            if k <= 0:
                break
            q = (rng.uniform(lo[0], hi[0]), rng.uniform(lo[1], hi[1]))
            if _inside(q, p):
                extra.append((q[0], q[1], 3.5, None, None))
                k -= 1
    d, _ = near.query(np.array([(e, n) for e, n, *_ in extra]))
    out += [t for t, dd in zip(extra, d) if dd > 25.0]
    return out


def in_harbour_pines(e, n):
    """Harbour Esplanade's street trees west of the stadium: Norfolk Island pines (the person's photos, 27 Nov, and
    Wikimedia Commons' 2023 south-west views), drawn as pines in landmarks.py instead of round crowns."""
    return -215.0 < e < -120.0 and -260.0 < n < 260.0


def tree_list(trees, st):
    rng = np.random.default_rng(13)
    out = []
    names = {(round(e, 2), round(n, 2)): name for e, n, name, *_ in council_trees()}
    for e, n, _r, h, r in trees:
        x, z = model_xz(e, n)
        if (st and _inside((e, n), st)) or abs(x) > 950 or abs(z) > 950:
            continue
        if 115.0 < e < 165.0 and 0.0 < n < 100.0:
            # mapped along Wurundjeri Way under the east offices, but Google Earth (c_e, c_ne, ext_270) shows the strip bare
            continue
        if is_harbour_conifer(e, n, names.get((round(e, 2), round(n, 2)), "")):
            # round 15: Harbour Esplanade's Norfolk Island pines are modelled one by one in landmarks.py (norfolk_pines)
            continue
        if h is None:
            # a mapped tree off the register: a middling street tree
            h = rng.uniform(6.0, 10.0)
            r = h * rng.uniform(0.25, 0.33)
        out.append((x, z, h, r, rng.uniform(0.0, 1.0)))
    return np.array(out, "<f4")


def building_height(t):
    try:
        return float(t["height"].replace("m", "").strip())
    except (KeyError, ValueError):
        pass
    try:
        return float(t["building:levels"]) * 3.2 + 1.0
    except (KeyError, ValueError):
        pass
    return {"house": 7.0, "terrace": 8.0, "garage": 3.0, "shed": 3.0, "apartments": 16.0, "residential": 12.0,
            "industrial": 7.0, "roof": 0.0, "train_station": 7.0, "hotel": 40.0}.get(t.get("building"), 8.0)



# City of Melbourne's 3D building massing (2023 building footprints, CC BY): every structure as stacked
# footprints, each from its own base to its own top (metres above sea level), so towers keep their
# podiums, setbacks and crowns. Docklands, the CBD, Southbank and West Melbourne are all inside it.
COM_URL = ("https://data.melbourne.vic.gov.au/api/explore/v2.1/catalog/datasets/2023-building-footprints/"
           "exports/geojson?where=in_bbox(geo_point_2d,%f,%f,%f,%f)")
COM_CACHE = "/tmp/marvel_com_2023.geojson"


# Round 12: the model's z 0 is 2.6 m above sea level (Google Earth reads the turf at 8 m above sea level, our turf sits at
# z 5.4). The city's massing gives each part's heights above sea level; the ground rises from about 2 m by the harbour to
# 15-25 m in the city to the east, and the parts had been stood on z 0 with their heights above their own ground, so
# buildings on the rise were 6-20 m too low (ext_000: Google Earth's camera at 74 m above sea level looks level over a
# roof at 69.5 m, ours sat at 49.5 m). A part that starts at its ground starts at z 0 and runs up to its true top;
# com_massing then refers it to the real land under it (land.py), which the game stands it on.
SEA_TO_MODEL = -2.6


def model_heights(q, rel_base):
    """(base, top) in the model's z for a City of Melbourne massing part."""
    top = q["footprint_max_elevation"] + SEA_TO_MODEL
    base = 0.0 if rel_base < 0.5 else max(0.0, q["footprint_min_elevation"] + SEA_TO_MODEL)
    return base, max(top, base + 0.6)


def com_massing(st, skip_polys):
    """Records for buildings.bin's stacked form: -n, top, base, structure id, then x, z per point.
    Leaves out the stadium and the hand-modelled landmarks (any part whose middle falls in them)."""
    import json
    if not os.path.exists(COM_CACHE):
        x0, y0, x1, y1 = BBOX
        fetch(COM_URL % (y0, x0, y1, x1), COM_CACHE)
    out, covered = [], []
    for f in json.load(open(COM_CACHE))["features"]:
        q = f["properties"]
        if q.get("footprint_type") != "Structure" or q.get("footprint_max_elevation") is None:
            continue
        g = f["geometry"]
        polys = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
        base = q["footprint_min_elevation"] - q["structure_min_elevation"]
        top = q["footprint_max_elevation"] - q["structure_min_elevation"]
        if top - base < 0.6 or top < 2.0:
            continue
        base, top = model_heights(q, base)
        sid = float(int(q["structure_id"]) % 100000)
        if int(sid) in LANDMARK_SIDS or int(sid) in DROP_SIDS:
            # round 12 self-check (c_sw): left out, but still counted as covered, or OpenStreetMap's outline of the same
            # building filled in as a 46 m box over landmarks.py's sawtooth roofs (and over the sheds taken away)
            covered += [[xy(lat, lon) for lon, lat in poly[0]] for poly in polys]
            continue
        for poly in polys:
            ring = [xy(lat, lon) for lon, lat in poly[0]]
            if len(ring) < 4:
                continue
            c = tuple(np.array(ring[:-1]).mean(0))
            if (st and _inside(c, st)) or any(_inside(c, sp) for sp in skip_polys):
                continue
            pts = [model_xz(*r) for r in ring[:-1]]
            if max(max(abs(x), abs(z)) for x, z in pts) > 950:
                continue
            covered.append(ring)
            # Round 12 (real land): the game stands each part on the lowest land under it (GroundTerrain.base, the
            # same rule as land.base), so the record carries the part's heights above that land, its top still at
            # the height above sea level the city measured
            lb = land.base(ring[:-1])
            out += [-float(len(pts)), top - lb, 0.0 if base <= 0.0 else base - lb, sid]
            for x, z in pts:
                out += [x, z]
    return out, covered


def com_parts(sids, skip_polys=()):
    """The City of Melbourne massing parts of the structures `sids`: {sid: [(base, top, [(east, north), ...]), ...]},
    less any part whose middle falls in skip_polys (the hand-modelled landmarks)."""
    import json
    out = {}
    for f in json.load(open(COM_CACHE))["features"]:
        q = f["properties"]
        if q.get("footprint_type") != "Structure" or q.get("footprint_max_elevation") is None:
            continue
        sid = int(q["structure_id"]) % 100000
        if sid not in sids:
            continue
        base = q["footprint_min_elevation"] - q["structure_min_elevation"]
        top = q["footprint_max_elevation"] - q["structure_min_elevation"]
        if top - base < 0.6 or top < 2.0:
            continue
        base, top = model_heights(q, base)
        g = f["geometry"]
        for poly in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
            ring = [xy(lat, lon) for lon, lat in poly[0]][:-1]
            if len(ring) >= 3 and not any(_inside(tuple(np.array(ring).mean(0)), sp) for sp in skip_polys):
                out.setdefault(sid, []).append((base, top, ring))
    return out


def building_list(ways, st):
    skip = [p for t, p in ways if t.get("_id") in LANDMARK_WAYS and len(p) > 3]
    out, covered = com_massing(st, skip)
    # OpenStreetMap's outlines fill in only where the city's massing has nothing
    cover_pts = [tuple(np.array(r[:-1]).mean(0)) for r in covered]
    for t, p in ways:
        if "building" not in t or len(p) < 4 or p[0] != p[-1] or t.get("layer", "0").startswith("-"):
            continue
        if t.get("_id") == STADIUM_WAY or t.get("_id") in LANDMARK_WAYS:
            continue
        a = np.array(p[:-1])
        if st and _inside(tuple(a.mean(0)), st):
            continue
        if any(_inside(cp, p) for cp in cover_pts) or any(_inside(tuple(a.mean(0)), r) for r in covered):
            continue
        pts = [model_xz(*q) for q in p[:-1]]
        if max(max(abs(x), abs(z)) for x, z in pts) > 950:
            continue
        # 2026-11-27 (the person's inspection: a gear-shaped 8 m office block in Docklands Park): a shelter, canopy
        # or open pavilion is a roof on posts, and an unmeasured artwork or trackside cabinet a metre or two across
        # is not a building at this distance (tools/grounds/osm_structures.py).
        what = osm_structures.kind(t, abs(_area(p)))
        if what == "omit":
            continue
        if what == "open":
            out += _open_structure(t, p[:-1], len(out))
            continue
        h = building_height(t)
        if h < 2.5:
            continue
        out.append(float(len(pts)))
        out.append(h)
        for x, z in pts:
            out += [x, z]
    return np.array(out, "<f4")


OPEN_ID0 = 90000   # GroundModels.OPEN_STRUCTURE_ID; the City of Melbourne's structure ids here run to about 19,400


def _open_structure(t, ring, salt):
    """buildings.bin stacked records for a roof on posts: the roof from its underside to its top over the outline,
    then each post from the land to the roof's underside. Heights are above the land under each part, as
    com_massing's are, so the posts meet the roof on sloping land."""
    top, thick = osm_structures.open_roof(t)
    # GroundModels._add_towers draws ids from OPEN_ID0 (its OPEN_STRUCTURE_ID) plain off-white, with no windows.
    sid = float(OPEN_ID0 + int(t.get("_id", salt)) % 9000)
    lb = land.base(ring)
    out = [-float(len(ring)), top, top - thick, sid]
    for q in ring:
        out += list(model_xz(*q))
    for post in osm_structures.supports(t, ring):
        pb = land.base(post)
        out += [-4.0, lb + top - thick - pb, 0.0, sid]
        for q in post:
            out += list(model_xz(*q))
    return out


def main():
    files = sys.argv[1:]
    if not files:
        x0, y0, x1, y1 = BBOX
        for i in range(3):
            for j in range(3):
                p = "/tmp/marvel_surrounds_%d%d.osm" % (i, j)
                if not os.path.exists(p):
                    fetch("https://api.openstreetmap.org/api/0.6/map?bbox=%f,%f,%f,%f" % (
                        x0 + (x1 - x0) * i / 3, y0 + (y1 - y0) * j / 3,
                        x0 + (x1 - x0) * (i + 1) / 3, y0 + (y1 - y0) * (j + 1) / 3), p)
                files.append(p)
        for r in RELATIONS:
            p = "/tmp/marvel_rel_%d.osm" % r
            if not os.path.exists(p):
                fetch("https://api.openstreetmap.org/api/0.6/relation/%d/full" % r, p)
            files.append(p)
    mapped, ways = load(files[0], files[1:])
    st = stadium_ring(ways)
    trees = all_trees(mapped, ways)
    im = paint(trees, ways)
    im.save(os.path.join(OUT, "surrounds.webp"), quality=88, method=6)
    t = tree_list(trees, st)
    # trees under Victoria Point's forecourt deck (9.5 m, drawn in landmarks.py with its own planted beds) are buried
    deck = [r for b, _, r in com_parts({10757}).get(10757, []) if b < 0.5]
    # round 14: and under the stadium's raised south plaza and podium and the garden block by the footbridge
    # (landmarks.py plaza_deck, south_podium, garden_block; outlines repeated here)
    deck = deck + [
        [(-14.0, -132.0), (-14.0, -152.0), (24.0, -154.0), (26.0, -161.0), (48.0, -160.0), (72.0, -158.0), (80.0, -165.0),
         (86.0, -152.0), (100.0, -143.0), (112.0, -136.0), (110.0, -120.0), (114.9, -96.4), (96.1, -80.7), (92.0, -86.0), (100.0, -112.0)],
        [(-8.1, -146.4), (6.4, -146.6), (26.2, -145.4), (44.0, -144.6), (59.8, -142.4), (75.7, -137.9), (89.5, -131.9),
         (96.5, -127.4), (102.4, -122.0), (105.4, -116.7), (105.8, -111.1), (105.0, -101.2), (96.5, -94.3), (92.0, -86.0),
         (41.6, -108.0), (-9.1, -118.8)],
        [(215.6, -132.0), (180.5, -136.6), (185.4, -159.2), (182.8, -166.4), (222.8, -151.3), (232.8, -145.7)]]
    deck = [list(d) + [d[0]] if d[0] != d[-1] else d for d in deck]   # _inside wants closed rings
    if deck:
        t = t.reshape(-1, 5)
        t = t[[not any(_inside((x, -z), d) for d in deck) for x, z in t[:, :2]]].reshape(-1)
    t.tofile(os.path.join(OUT, "trees.bin"))
    b = building_list(ways, st)
    b.tofile(os.path.join(OUT, "buildings.bin"))
    print("surrounds.webp", im.size, "trees", len(t), "building floats", len(b))


def south_wharf_paint():
    """8 Dec 2026 (Marvel OPEN_ITEMS B6): along Harbour Esplanade, and most of all by the south wharf plaza, the painted ground ran 1-3 m past the wharf's edge
    over the harbour (the plaza's pavers and the ferry shed's roof, rasterised at 1 m), and drew the jetty's footway as
    a pale curve on the water beside the modelled jetty. With the harbour bed lowered to the water there
    (land.south_wharf_water) both showed. Every pixel whose centre is in the harbour or within 2 m of it (OpenStreetMap way
    23368547; the 2 m lies under the plaza deck and landmarks.quay_edge's strip, so the texture's blur stays off the water) along Harbour Esplanade (300 to 150 m west of the centre,
    160 m south to 270 m north) is painted water.
    Run after a repaint (main) and join_band."""
    import landmarks
    from shapely.geometry import Point, Polygon
    water = Polygon(landmarks.osm_ways()["23368547"][1]).buffer(0).buffer(2.0)
    path = os.path.join(OUT, "surrounds.webp")
    arr = np.asarray(Image.open(path).convert("RGB"), float).copy()
    rng = np.random.default_rng(11)
    # the water's own painted colour and grain, measured on open water just west of the box
    x0, y0 = (int(v) for v in px(-340.0, -40.0))
    ref = arr[y0:y0 + 60, x0:x0 + 40].reshape(-1, 3)
    mean, sd = ref.mean(0), float(ref.std(0).mean())
    n = 0
    for e in range(-300, -150):
        for nn in range(-160, 270):
            if water.contains(Point(e + 0.5, nn + 0.5)):
                x, y = (int(v) for v in px(e, nn))
                y -= 1                              # px's row runs south: the pixel whose centre is nn + 0.5
                if np.abs(arr[y, x] - mean).max() > 3.0 * sd + 6.0:
                    arr[y, x] = mean + rng.normal(0.0, sd)
                    n += 1
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").save(path, quality=88, method=6)
    print("south wharf: painted", n, "pixels water")


if __name__ == "__main__" and sys.argv[1:] == ["southwharf"]:
    south_wharf_paint()
elif __name__ == "__main__":
    main()
