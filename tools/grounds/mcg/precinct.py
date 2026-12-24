"""Melbourne Park beside the MCG as it stands today: assets/grounds/mcg/precinct.glb (24 Dec 2026, director's
"surrounds need some love": from the air the arenas were blank grey boxes).

Rod Laver Arena, Margaret Court Arena, the Tennis Australia building, Centrepiece, 1573, ANZ and Kia arenas, John Cain
Arena, the National Tennis Centre, the white pods, the water tanks, KGM Centre, the Glasshouse and AAMI Park.

Outlines: OpenStreetMap's (landmarks.json, in model metres; `ids` names each one's way or relation). Roof lines and moving roofs: Google
Earth straight down, 23 January 2026. Heights: measured on the 2019 aerial photo (reference 25) from its solved camera,
where the building stands in it; Google Earth's oblique views where it does not (Centrepiece, the arenas' new canopies,
John Cain Arena's south side, AAMI Park). The moving roofs are drawn shut, as in the photo. The Australian Open's tents
are left out: they stand for a month a year.

Model frame: x east, y up, z south, metres; every building stands on the real land (terrain.bin). Paint is in the
vertex colours (linear), so the whole precinct is two materials.

    python tools/grounds/mcg/precinct.py [OUT.glb]
"""
import json
import math
import os
import struct
import sys

import numpy as np
from shapely import constrained_delaunay_triangles
from shapely.geometry import LineString, Point, Polygon, box

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
import reland  # noqa: E402

ASSETS = os.environ.get("MCG_ASSETS", os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg"))
OUT = os.path.join(ASSETS, "precinct.glb")
MARKS = json.load(open(os.path.join(HERE, "landmarks.json")))
TURN = 7.4          # degrees: the tennis courts' (and every arena's) lean from the map's east, read off the courts

# Paints as the eye reads them (sRGB)
WHITE = (178, 178, 176)
WHITE_WARM = (168, 165, 158)
CREAM_ROOF = (170, 168, 162)
STEEL = (228, 228, 224)
SLOT = (52, 56, 60)
GLASS_BLUE = (38, 78, 88)
GLASS_GREEN = (36, 66, 64)
GLASS_DARK = (34, 42, 50)
MULLION = (170, 178, 178)
CONCRETE = (164, 162, 156)
GREY = (128, 130, 132)
TERRA = (76, 36, 32)
TERRA_LIT = (83, 40, 35)
TERRA_DARK = (60, 28, 26)
TERRA_RIDGE = (110, 62, 49)
JOIN_CREAM = (196, 160, 118)
SOLAR = (40, 48, 62)
SEAT = (40, 88, 134)
SEAT_SHADE = (24, 54, 86)
COURT = (15, 74, 126)
COURT_OUT = (12, 62, 106)
TANK = (168, 186, 164)
SILVER = (190, 194, 196)


def lin(c, k=1.0):
    s = np.asarray(c, float) / 255.0
    return np.clip(np.where(s <= 0.04045, s / 12.92, ((s + 0.055) / 1.055) ** 2.4) * k, 0, 1)


class Geo:
    """Flat faces by material: "paint" (matte) and "glass" (its own shine)."""

    def __init__(self):
        self.p = {"paint": [], "glass": []}
        self.land = reland.Land("mcg")

    def tri(self, a, b, c, col, out, m="paint"):
        a, b, c = np.asarray(a, float), np.asarray(b, float), np.asarray(c, float)
        n = np.cross(b - a, c - a)
        s = np.linalg.norm(n)
        if s < 1e-6:
            return
        if n @ np.asarray(out, float) < 0:
            b, c, n = c, b, -n
        self.p[m].append((a, b, c, n / s, col if isinstance(col, np.ndarray) else lin(col)))

    def quad(self, a, b, c, d, col, out, m="paint"):
        self.tri(a, b, c, col, out, m)
        self.tri(a, c, d, col, out, m)

    def flat(self, poly, y, col, up=1.0, m="paint"):
        """A level polygon (or one following y(x, z))."""
        f = y if callable(y) else (lambda x, z: y)
        for g in getattr(poly, "geoms", [poly]):
            if g.geom_type != "Polygon" or g.is_empty or g.area < 0.05:
                continue
            for t in constrained_delaunay_triangles(g).geoms:
                q = [(x, f(x, z), z) for x, z in list(t.exterior.coords)[:3]]
                self.tri(*q, col, (0, up, 0), m)

    def wall(self, ring, y0, y1, col, m="paint", inside=False):
        """A wall round a closed ring of (x, z), facing out (or in)."""
        r = ccw(ring)
        for i in range(len(r)):
            a, b = r[i], r[(i + 1) % len(r)]
            o = np.array([b[1] - a[1], 0, a[0] - b[0]]) * (-1 if inside else 1)
            if abs(o).sum() < 1e-6:
                continue
            self.quad((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1]), col, o, m)

    def tube(self, a, b, r, col, sides=4):
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = b - a
        s = np.linalg.norm(d)
        if s < 1e-3:
            return
        d /= s
        u = np.cross(d, (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0))
        u /= np.linalg.norm(u)
        v = np.cross(d, u)
        c = col if isinstance(col, np.ndarray) else lin(col)
        for k in range(sides):
            t0, t1 = math.tau * k / sides, math.tau * (k + 1) / sides
            o0, o1 = u * math.cos(t0) + v * math.sin(t0), u * math.cos(t1) + v * math.sin(t1)
            self.quad(a + o0 * r, b + o0 * r, b + o1 * r, a + o1 * r, c, o0 + o1)

    def base(self, poly):
        """The lowest land under a footprint's corners (GroundModels lays its own buildings there too)."""
        p = np.array(poly.exterior.coords)[:-1]
        return float(np.min(self.land.height(p[:, 0], p[:, 1])))


def ccw(ring):
    """The ring's points so that out = (dz, -dx) from one to the next."""
    r = np.asarray(ring, float)
    if len(r) > 1 and np.allclose(r[0], r[-1]):
        r = r[:-1]
    a = np.sum(r[:, 0] * np.roll(r[:, 1], -1) - np.roll(r[:, 0], -1) * r[:, 1])
    return r if a > 0 else r[::-1]


class Frame:
    """An arena's own axes: u along the courts' east-west, v north to south."""

    def __init__(self, x, z, turn=TURN):
        a = math.radians(turn)
        self.c = np.array([x, z])
        self.u, self.v = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)])

    def xz(self, u, v):
        return self.c + self.u * u + self.v * v

    def at(self, u, v, y):
        p = self.xz(u, v)
        return np.array([p[0], y, p[1]])

    def rect(self, u0, u1, v0, v1):
        return Polygon([self.xz(u0, v0), self.xz(u1, v0), self.xz(u1, v1), self.xz(u0, v1)])

    def poly(self, pts):
        return Polygon([self.xz(*p) for p in pts])


def outline(key):
    return Polygon(MARKS[key]).buffer(0)


def grow(poly, d):
    g = poly.buffer(d, join_style=1, quad_segs=6)
    return max(g.geoms, key=lambda q: q.area) if hasattr(g, "geoms") else g


def resample(poly, n):
    """n points evenly round a polygon's edge, starting east of its middle, so rings of one building pair up."""
    e = poly.exterior
    c = poly.centroid
    hit = LineString([(c.x, c.y), (c.x + 500, c.y)]).intersection(e)
    s0 = e.project(hit if hit.geom_type == "Point" else hit.geoms[0])
    sign = 1 if e.is_ccw else -1
    return np.array([e.interpolate((s0 + sign * e.length * k / n) % e.length).coords[0] for k in range(n)])


def loft(g, rings, cols, close=None):
    """Bands of faces between rings [(points, y), ...]; close = the colour of the last ring's lid."""
    n = len(rings[0][0])
    mid = np.mean(rings[0][0], 0)
    for (p0, y0), (p1, y1), col in zip(rings[:-1], rings[1:], cols):
        for i in range(n):
            j = (i + 1) % n
            a, b = p0[i], p0[j]
            c, d = p1[j], p1[i]
            o = (a + b) / 2 - mid
            o = o / max(np.linalg.norm(o), 1e-6)
            run = np.linalg.norm((c + d) / 2 - (a + b) / 2) * (1 if np.linalg.norm((c + d) / 2 - mid) < np.linalg.norm((a + b) / 2 - mid) else -1)
            out = (o[0] * (y1 - y0), run, o[1] * (y1 - y0))   # turned a quarter from the way up the band
            g.quad((a[0], y0, a[1]), (b[0], y0, b[1]), (c[0], y1, c[1]), (d[0], y1, d[1]), col, out)
    if close is not None:
        p, y = rings[-1]
        g.flat(Polygon(p), y, close)


def glazed(g, ring, y0, y1, pane, post=MULLION, every=4.0, w=0.35, m="glass"):
    """A glass wall with posts standing a little proud of it."""
    g.wall(ring, y0, y1, pane, m)
    line = Polygon(ring).exterior
    n = max(3, int(line.length / every))
    for k in range(n):
        p = np.array(line.interpolate(line.length * k / n).coords[0])
        g.tube((p[0], y0, p[1]), (p[0], y1, p[1]), w / 2, post)


# ---- the arenas -----------------------------------------------------------------------------------------------------

def rod_laver(g):
    """White drum with a dark slot round it, glass at its south and east; the shut roof's two halves, each under a vault of
    hoops on two trusses, on runway beams that reach out past the rim."""
    rim = outline("rod_laver")
    y0, top = -8.0, 11.2          # reference 25: the rim's top 14.7 m over the land at its west side
    n = 72
    r = lambda d: resample(grow(rim, d), n)
    loft(g, [(r(-1.2), y0), (r(-1.2), 1.6)], [WHITE_WARM])
    loft(g, [(r(-1.2), 1.6), (r(0), 2.4), (r(0), 4.2), (r(-0.7), 4.3), (r(-0.7), 5.4), (r(0.1), 5.5), (r(0.1), 10.6), (r(-0.8), top),
             (r(-1.1), top - 0.4), (r(-2.0), top - 0.35), (r(-22), 12.6)],
         [WHITE_WARM, WHITE, WHITE, SLOT, WHITE, WHITE, WHITE, WHITE, GREY, CREAM_ROOF], close=CREAM_ROOF)
    F = Frame(-427.2, 178.7)
    # glass from the south-west round to the east, under the drum
    ring = r(-0.9)
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        m = (a + b) / 2 - F.c
        if m @ F.v > 22 or (m @ F.u > 40 and m @ F.v > -45):
            o = np.array([m[0], 0, m[1]])
            g.quad((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], 1.5, b[1]), (a[0], 1.5, a[1]), GLASS_BLUE, o, "glass")
            g.tube((a[0], y0, a[1]), (a[0], 1.6, a[1]), 0.2, WHITE)
    # the roof's joints: long lines the photo shows on the deck
    for u0, v0, u1, v1 in [(-34, -45, 34, -45), (-34, 48, 34, 48), (-34, -45, -48, -28), (34, -45, 48, -28), (-34, 48, -48, 30), (34, 48, 48, 30)]:
        g.tube(F.at(u0, v0, 12.45), F.at(u1, v1, 12.45), 0.28, GREY)
    # the halves
    slab = 13.6
    for v0, v1 in ((-28.6, 1.2), (2.8, 32.6)):
        g.flat(F.rect(-38.5, 38.5, v0, v1), slab, WHITE)
        g.wall(list(F.rect(-38.5, 38.5, v0, v1).exterior.coords), 11.8, slab, GREY)
        w = v1 - v0
        us = np.linspace(-38, 38, 14)
        high = 8.8

        def vault(t):   # the hoop's height across the half, 0 to 1
            return slab + 0.1 + high * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) ** 1.15

        ts = np.linspace(0, 1, 9)
        for k, u in enumerate(us):
            q = [F.at(u, v0 + w * t, vault(t)) for t in ts]
            for a, b in zip(q[:-1], q[1:]):
                g.tube(a, b, 0.24, STEEL)
            if k:                      # the deck's ribs between the hoops
                g.tube(F.at(u - 2.9, v0 + 0.4, slab), F.at(u - 2.9, v1 - 0.4, slab), 0.12, SILVER)
        for t in (0.27, 0.73):
            v = v0 + w * t
            hi = vault(t)
            g.tube(F.at(us[0], v, hi), F.at(us[-1], v, hi), 0.3, STEEL)
            g.tube(F.at(us[0], v, slab + 0.4), F.at(us[-1], v, slab + 0.4), 0.3, STEEL)
            for k, u in enumerate(us):
                g.tube(F.at(u, v, slab), F.at(u, v, hi), 0.2, STEEL)
                if k:
                    a, b = (slab + 0.4, hi) if k % 2 else (hi, slab + 0.4)
                    g.tube(F.at(us[k - 1], v, a), F.at(u, v, b), 0.17, STEEL)
            for s in (-1, 1):         # the wheels' trucks on the runway beams
                q = F.rect(s * 44 - 5.5, s * 44 + 5.5, v - 1.2, v + 1.2)
                g.flat(q, 13.0, WHITE)
                g.wall(list(q.exterior.coords), 11.2, 13.0, SILVER)
    # the runway beams: box beams along v at both sides, trussed under their free ends, a pair of legs at the south-west
    for u, va, vb in ((-50.5, -51, 58), (50.5, -51, 59)):
        for du in (-0.8, 0.8):
            g.tube(F.at(u + du, va, 12.3), F.at(u + du, vb, 12.3), 0.42, STEEL)
        for s, e in ((va, va + 20), (vb, vb - 20)):
            pts = [(s + (e - s) * t, 12.0 - 3.2 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 8)]
            for (a, ya), (b, yb) in zip(pts[:-1], pts[1:]):
                g.tube(F.at(u, a, ya), F.at(u, b, yb), 0.24, STEEL)
            for a, ya in pts[1:-1]:
                g.tube(F.at(u, a, ya), F.at(u, a, 12.2), 0.16, STEEL)
            for v in (s + (1.0 if e > s else -1.0), e):
                q = F.xz(u, v)
                if v == e and not grow(rim, -1).contains(Polygon([q, q + 0.1, q + [0.1, 0]])):
                    pass
                g.tube(F.at(u, v, float(g.land.height(*q)) - 1.0), F.at(u, v, 12.0), 0.34, STEEL)


def margaret_court(g):
    """The folded copper-coloured roof: ribs north to south, a high middle and low corners, the shut halves' frame and the
    cream strip where they meet."""
    roof = outline("margaret_court")
    # the eave's height at the outline's corners and its high middle, reference 25
    known = [((-533, 41), 5.2), ((-549, 119), 2.6), ((-572, 143), 0.4), ((-545, 168.5), 5.6), ((-501, 210), 4.7), ((-431, 85), 2.4),
             ((-441, 115), 5.0), ((-484, 170), 6.5), ((-488, 197), 5.4), ((-480, 62), 5.0)]
    K = np.array([p for p, _ in known])
    KY = np.array([y for _, y in known])
    edge = roof.exterior
    s_of = lambda p: edge.project(Point(p))
    ks = np.array([s_of(p) for p in K])
    o = np.argsort(ks)
    ks, KY = ks[o], KY[o]

    def eave(p):
        s = s_of(p)
        return float(np.interp(s, np.r_[ks[-1] - edge.length, ks, ks[0] + edge.length], np.r_[KY[-1], KY, KY[0]]))

    F = Frame(-507.6, 111.7)
    mid = F.rect(-28.5, 28.5, -47.5, 47.0)      # the high part: the opening and the halves' frames

    def plane(x, z):
        p = Point(x, z)
        if mid.contains(p):
            return 9.0
        a, b = mid.distance(p), edge.distance(p)
        t = a / max(a + b, 1e-6)
        return 9.0 * (1 - t) + eave((x, z)) * t

    pitch = 8.2
    lines_u = np.arange(-28.5 - pitch * 5, 100, pitch)
    lines_v = [-90, -70, -58, -47.5, -30, -14, 0, 14, 30, 47, 60, 75, 90, 110]
    ribbed = lambda u: -28.5 < u < 28.5
    for u0 in lines_u:
        for part, (a, b) in enumerate(((u0, u0 + pitch * 0.66), (u0 + pitch * 0.66, u0 + pitch))):
            for v0, v1 in zip(lines_v[:-1], lines_v[1:]):
                cell = F.rect(a, b, v0, v1).intersection(roof)
                if cell.is_empty:
                    continue
                um = (a + b) / 2
                fold = 1.5 if ribbed(um) else 0.0

                def y(x, z, a=a, b=b, part=part, fold=fold):
                    d = np.array([x, z]) - F.c
                    t = np.clip((d @ F.u - a) / (b - a), 0, 1)
                    h = t if part == 0 else 1 - t
                    p = Point(x, z)
                    return plane(x, z) + fold * h * min(1.0, edge.distance(p) / 9.0)
                col = TERRA if not fold else (TERRA_LIT if part == 0 else TERRA_DARK)
                g.flat(cell, y, col)
    # each fold's bright ridge
    for u0 in lines_u:
        if ribbed(u0 + 4):
            u = u0 + pitch * 0.66
            line = LineString([F.xz(u, -90), F.xz(u, 110)]).intersection(roof)
            for part in getattr(line, "geoms", [line]):
                L = part.length
                q = [np.array(part.interpolate(L * t / 24).coords[0]) for t in range(25)]
                q = [(*a, plane(*a) + 1.5 * min(1.0, edge.distance(Point(a)) / 9.0)) for a in q]
                for a, b in zip(q[:-1], q[1:]):
                    g.quad((a[0] - 0.3, a[2] + 0.06, a[1]), (b[0] - 0.3, b[2] + 0.06, b[1]), (b[0] + 0.3, b[2] + 0.2, b[1]),
                           (a[0] + 0.3, a[2] + 0.2, a[1]), TERRA_RIDGE, (-0.3, 1, 0))
    # the eave's white edge and its underside, and the walls set in under it
    r = ccw(np.array(edge.coords))
    c = np.array([roof.centroid.x, roof.centroid.y])
    dense = []
    for i in range(len(r)):
        a, b = r[i], r[(i + 1) % len(r)]
        k = max(1, int(np.linalg.norm(b - a) / 6))
        dense += [a + (b - a) * t / k for t in range(k)]
    dense = np.array(dense)
    ys = np.array([eave(p) for p in dense])
    for i in range(len(dense)):
        j = (i + 1) % len(dense)
        a, b = dense[i], dense[j]
        o = np.array([b[1] - a[1], 0, a[0] - b[0]])
        g.quad((a[0], ys[i] - 0.9, a[1]), (b[0], ys[j] - 0.9, b[1]), (b[0], ys[j] + 0.05, b[1]), (a[0], ys[i] + 0.05, a[1]), WHITE, o)
        ia, ib = a + (c - a) * 0.12, b + (c - b) * 0.12
        g.quad((a[0], ys[i] - 0.9, a[1]), (b[0], ys[j] - 0.9, b[1]), (ib[0], ys[j] - 0.4, ib[1]), (ia[0], ys[i] - 0.4, ia[1]), GREY, (0, -1, 0))
    inner = grow(roof, -4.5)
    ring = resample(inner, 60)
    low = min(ys) - 0.5
    y0 = g.base(inner) - 1.0
    for i in range(60):
        a, b = ring[i], ring[(i + 1) % 60]
        top = min(plane(*a), plane(*b)) - 0.3
        m = (a + b) / 2 - F.c
        o = (*(m[:1]), 0, m[1])
        lattice = m @ F.u < -26 and (i // 3) % 4 == 1
        g.quad((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], top, b[1]), (a[0], top, a[1]), WHITE if lattice else GLASS_GREEN, o,
               "paint" if lattice else "glass")
        if not lattice:
            g.tube((a[0], y0, a[1]), (a[0], top, a[1]), 0.15, MULLION)
    # the halves' frame, a step in the ribs, and the join
    for v0, v1 in ((-46, -1.5), (1.5, 45.5)):
        q = [F.at(-27.5, v0, 0), F.at(27.5, v0, 0), F.at(27.5, v1, 0), F.at(-27.5, v1, 0)]
        for a, b in zip(q, q[1:] + q[:1]):
            for s in (0,):
                a2, b2 = a.copy(), b.copy()
                a2[1] = b2[1] = 10.4
                g.tube(a2, b2, 0.35, TERRA_DARK)
    strip = F.rect(-27, 27, -3.0, 1.0)
    g.flat(strip, 11.0, JOIN_CREAM)
    g.wall(list(strip.exterior.coords), 9.0, 11.0, JOIN_CREAM)
    g.flat(F.rect(-27, 27, -1.3, -0.7), 11.12, WHITE)
    for u0 in lines_u:
        if ribbed(u0 + 4) and u0 + pitch < 29:
            a, b, c3 = F.at(u0 + 1.0, 1.0, 10.9), F.at(u0 + pitch - 0.6, 1.0, 10.9), F.at(u0 + pitch * 0.66, 6.5, 10.9)
            g.tri(a, b, c3, JOIN_CREAM, (0, 1, 0))
            g.quad(a, c3, c3 - [0, 1.5, 0], a - [0, 1.5, 0], JOIN_CREAM, (F.v[0], 0, F.v[1]))


def tennis_hq(g):
    """Five floors of green glass, each under a deep white sloping sunshade, on a pale podium; plant and solar panels up top."""
    foot = outline("tennis_hq")
    glass = grow(foot, -2.0)
    lip = grow(foot, 2.0)
    y0 = g.base(foot) - 1.0
    gr = list(glass.exterior.coords)
    top = 25.0
    k0 = 3.2
    pod = grow(foot, -3.5)
    g.wall(list(pod.exterior.coords), y0, k0 + 1.0, CONCRETE)
    glazed(g, list(grow(foot, -3.2).exterior.coords), y0, -2.0, GLASS_GREEN)
    glazed(g, gr, k0, top - 1.5, GLASS_GREEN, (74, 98, 96), 3.0, 0.2)
    n = 40
    a, b = resample(glass, n), resample(lip, n)
    for k in range(6):
        y = k0 + 4.0 * k
        hi = y + 1.7
        loft(g, [(b, y), (b, y + 0.25), (a, hi)], [WHITE, WHITE])
        for i in range(n):            # the sunshade's underside
            j = (i + 1) % n
            g.quad((b[i][0], y, b[i][1]), (b[j][0], y, b[j][1]), (a[j][0], y + 0.6, a[j][1]), (a[i][0], y + 0.6, a[i][1]), GREY, (0, -1, 0))
    roof_y = k0 + 20 + 1.7
    g.flat(glass, roof_y, WHITE)
    F = Frame(-309.5, 45.5, 36.5)
    for iu in range(-3, 4):
        for iv in (-1, 0):
            q = F.rect(iu * 8.5 - 3.6, iu * 8.5 + 3.6, iv * 7.0 + 0.6, iv * 7.0 + 6.0)
            if glass.contains(q):
                g.flat(q, roof_y + 0.6, SOLAR)
                g.wall(list(q.exterior.coords), roof_y, roof_y + 0.6, SOLAR)
    for u, v, w in ((-18, -10, 3), (-6, -11, 4), (9, -10, 3), (22, -9.5, 4)):
        q = F.rect(u - w, u + w, v - 1.6, v + 1.6)
        if glass.contains(q):
            g.flat(q, roof_y + 2.0, SILVER)
            g.wall(list(q.exterior.coords), roof_y, roof_y + 2.0, SILVER)


def shed(g, foot, h, roof, wall, parapet=0.7, y0=None):
    """A plain flat-roofed building with a parapet."""
    b = g.base(foot) if y0 is None else y0
    r = list(foot.exterior.coords)
    g.wall(r, b - 1.0, b + h, wall)
    inn = grow(foot, -0.5)
    g.flat(foot.difference(inn), b + h, wall)
    g.wall(list(inn.exterior.coords), b + h - parapet, b + h, wall, inside=True)
    g.flat(inn, b + h - parapet, roof)
    return b + h - parapet


def centrepiece(g):
    foot = outline("centrepiece")
    y = shed(g, foot, 14.0, SILVER, CONCRETE)
    F = Frame(-301.5, 107.0, 7.4)
    inn = grow(foot, -1.2)
    for u in np.arange(-42, 43, 9.4):
        q = F.rect(u - 0.45, u + 0.45, -40, 21).intersection(inn)
        if not q.is_empty and q.geom_type == "Polygon":
            g.flat(q, y + 0.7, (150, 156, 160))
            g.wall(list(q.exterior.coords), y, y + 0.7, SILVER)
    for v in np.arange(24, 35, 3.6):
        q = F.rect(-43, 24, v, v + 2.8).intersection(inn)
        if not q.is_empty and q.geom_type == "Polygon":
            g.flat(q, y + 0.9, SOLAR)
            g.wall(list(q.exterior.coords), y, y + 0.9, SOLAR)
    q = F.rect(-34, 26, 20.5, 22.5).intersection(inn)
    g.flat(q, y + 0.5, (112, 142, 160), m="glass")
    g.wall(list(q.exterior.coords), y, y + 0.5, SILVER)


def pod(g, key, h, glass_h, cut=None):
    """A white rounded shell over a dark glass foot."""
    foot = outline(key) if cut is None else outline(key).intersection(cut)
    foot = max(foot.geoms, key=lambda q: q.area) if hasattr(foot, "geoms") else foot
    foot = grow(grow(foot, -4), 4)
    b = g.base(foot)
    n = 44
    r = lambda d: resample(grow(foot, d), n)
    g.wall(list(grow(foot, -1.0).exterior.coords), b - 1, b + glass_h + 0.3, GLASS_DARK, "glass")
    loft(g, [(r(-1.0), b + glass_h), (r(1.2), b + glass_h + 0.5), (r(1.8), b + glass_h + (h - glass_h) * 0.45),
             (r(0.4), b + h - 1.0), (r(-2.2), b + h - 0.1), (r(-5.0), b + h)],
         [GREY, WHITE, WHITE, WHITE, WHITE], close=CREAM_ROOF)
    return foot, b + h


def court_lines(g, F, y):
    """A tennis court: 23.77 x 10.97 m, long way north to south, its lines 0.25 m wide so they hold from the air."""
    g.flat(F.rect(-5.485, 5.485, -11.885, 11.885), y, COURT)
    e = 0.13
    L = [(-5.485, -11.885, -5.485, 11.885), (5.485, -11.885, 5.485, 11.885), (-4.115, -11.885, -4.115, 11.885), (4.115, -11.885, 4.115, 11.885),
         (-5.485, -11.885, 5.485, -11.885), (-5.485, 11.885, 5.485, 11.885), (-4.115, -6.4, 4.115, -6.4), (-4.115, 6.4, 4.115, 6.4), (0, -6.4, 0, 6.4)]
    for u0, v0, u1, v1 in L:
        g.flat(F.rect(min(u0, u1) - e, max(u0, u1) + e, min(v0, v1) - e, max(v0, v1) + e), y + 0.08, WHITE)
    g.tube(F.at(-6.4, 0, y + 0.9), F.at(6.4, 0, y + 0.9), 0.12, WHITE)


def rounded(F, hu, hv, r):
    return F.rect(-hu + r, hu - r, -hv + r, hv - r).buffer(r, quad_segs=6)


# 1573, ANZ and Kia arenas: middle x, z, half sizes, corner
COURTS = ((-568.8, 85.6, 22.6, 31.5, 17), (-464.5, 28.4, 23.0, 30.5, 17), (-238.6, 214.0, 30.0, 39.0, 23))


def show_courts():
    """The three show courts' outlines."""
    return [rounded(Frame(x, z), hu, hv, c) for x, z, hu, hv, c in COURTS]


def show_court(g, F, hu, hv, corner, ring, height, wall, canopy, floor_hu=13.0, floor_hv=22.5, fins=None):
    """An open arena: outside wall, white canopy ring, blue seats down to the court."""
    out = rounded(F, hu, hv, corner)
    b = g.base(out)
    inn = grow(out, -ring)
    floor = rounded(F, floor_hu, floor_hv, 5.0)
    n = 56
    y = b + height
    q = np.array([p for p in (F.xz(u, v) for u in range(-14, 15, 2) for v in range(-24, 25, 2)) if floor.contains(Point(p))])
    fl = float(np.max(g.land.height(q[:, 0], q[:, 1]))) + 0.35     # clear of the land it lies on
    r = lambda p: resample(p, n)
    g.wall(list(grow(out, -1.5).exterior.coords), b - 1, y - 0.6, wall)
    if fins:
        e = grow(out, -1.2).exterior
        for k in range(int(e.length / 3.0)):
            p = e.interpolate(k * 3.0)
            g.tube((p.x, b, p.y), (p.x, y - 0.6, p.y), 0.16, fins)
    loft(g, [(r(grow(out, -1.5)), y - 0.7), (r(out), y - 0.6), (r(grow(out, -0.3)), y + 0.2), (r(inn), y + 0.7), (r(grow(inn, 0.2)), y - 0.2)],
         [GREY, canopy, canopy, GREY])
    # the bowl: from under the canopy down to the court's fence, its aisles as pale strips
    hi, lo = r(grow(out, -2.2)), r(floor)
    c = F.c
    for i in range(n):
        j = (i + 1) % n
        steps = 16                  # eight rows of seats, each its lit seats and the shade under the next
        for s in range(steps):
            t0, t1 = s / steps, (s + 1) / steps
            q = lambda k, t: lo[k] + (hi[k] - lo[k]) * t
            yy = lambda t: fl + 1.6 + (y - 1.8 - fl - 1.6) * t ** 1.15
            a, d = q(i, t0), q(i, t1)
            a2, d2 = q(j, t0), q(j, t1)
            col = CONCRETE if i % 7 == 0 else SEAT
            f = lin(SEAT_SHADE if s % 2 and i % 7 else col) * (1.0 if s < 12 else 0.6)
            m = c - (a + a2) / 2
            g.quad((a[0], yy(t0), a[1]), (a2[0], yy(t0), a2[1]), (d2[0], yy(t1), d2[1]), (d[0], yy(t1), d[1]), f, (m[0], 40, m[1]))
    g.wall(list(floor.exterior.coords), fl, fl + 1.6, COURT_OUT, inside=True)
    g.flat(floor, fl, COURT_OUT)
    court_lines(g, F, fl + 0.12)


def john_cain(g):
    """White roofs at three heights round the shut sliding roof, blue glass drums at the corners."""
    F = Frame(-134.6, 302.5, 7.4)
    b = -6.4
    white = WHITE
    # the four quarter drums
    foot = outline("john_cain")
    core = F.rect(-52, 52, -46, 60)
    drums = foot.intersection(core)
    drums = max(drums.geoms, key=lambda q: q.area) if hasattr(drums, "geoms") else drums
    ring = list(drums.exterior.coords)
    glazed(g, ring, b - 1, b + 15.2, (64, 122, 146), (120, 160, 176), 3.5, 0.2)
    n = 60
    r = lambda d: resample(grow(drums, d), n)
    loft(g, [(r(0), b + 15.0), (r(0.8), b + 15.2), (r(0.8), b + 16.4), (r(-0.4), b + 16.8)], [GREY, white, white], close=CREAM_ROOF)

    def block(u0, u1, v0, v1, y0, y1, y2=None, wall=white, roof=CREAM_ROOF):
        """A roof slab from u0,v0 to u1,v1, its top y1 at v0 and y2 at v1."""
        y2 = y1 if y2 is None else y2
        q = [(u0, v0, y1), (u1, v0, y1), (u1, v1, y2), (u0, v1, y2)]
        P = [F.at(u, v, y) for u, v, y in q]
        g.quad(*P, roof, (0, 1, 0))
        for i in range(4):
            a, c = P[i], P[(i + 1) % 4]
            o = (a + c) / 2 - (P[0] + P[2]) / 2
            a0, c0 = a.copy(), c.copy()
            a0[1] = c0[1] = y0
            g.quad(a0, c0, c, a, wall, (o[0], 0, o[2]))
    # the long side roofs, two steps each
    block(-50.5, -34, -21, 34, b + 9, b + 21.0)
    block(-60, -51.5, -19, 33, b - 1, b + 15.0)
    block(34, 50.5, -17, 40, b + 9, b + 21.0)
    block(51, 54.5, -16, 40, b - 1, b + 14.5)
    # the sliding halves, shut, each under its lattice of trusses
    for v0, v1 in ((-32.5, -0.6), (0.6, 32.5)):
        block(-34, 34, v0, v1, b + 18, b + 23.2)
        us = np.linspace(-31, 31, 10)
        vs = [v0 + 3, (v0 + v1) / 2, v1 - 3]
        y = b + 25.0
        for v in vs:
            g.tube(F.at(us[0], v, y), F.at(us[-1], v, y), 0.22, STEEL)
        for k, u in enumerate(us):
            g.tube(F.at(u, vs[0], y), F.at(u, vs[2], y), 0.2, STEEL)
            g.tube(F.at(u, vs[0], y), F.at(u, vs[0], y - 1.8), 0.18, STEEL)
            g.tube(F.at(u, vs[2], y), F.at(u, vs[2], y - 1.8), 0.18, STEEL)
            if k:
                g.tube(F.at(us[k - 1], vs[0], y), F.at(u, vs[1], y), 0.14, STEEL)
                g.tube(F.at(u, vs[1], y), F.at(us[k - 1], vs[2], y), 0.14, STEEL)
    # fixed ends of the sliding roof's bay, and the roofs that step down north and south
    block(-34, 34, -49, -32.5, b + 12, b + 21.0)
    block(-34, 34, 32.5, 49, b + 12, b + 21.0)
    block(-26, 25, -71, -49, b - 1, b + 7.0, b + 14.0)
    block(-32, 26, 49, 63.5, b + 6, b + 17.0)
    block(-31, 27, 64.5, 83, b - 1, b + 12.5)


def tennis_centre(g):
    """The National Tennis Centre: one white roof with its rows of glazed shark fins."""
    foot = outline("tennis_centre")
    y = shed(g, foot, 11.0, WHITE, WHITE_WARM)
    b = g.base(foot)
    ring = list(grow(foot, 0.05).exterior.coords)
    g.wall(ring, b + 0.5, b + 4.0, GLASS_DARK, "glass")
    for i in range(8):
        for j in range(3):
            x = -25.5 + i * 16.9 - j * 2.0
            z = 332.0 + i * 2.3 + j * 10.2
            a = np.array([x - 0.5, y + 0.05, z - 11.0])
            p, q = np.array([x - 2.5, y + 0.05, z]), np.array([x + 6.0, y + 0.05, z + 0.4])
            t = np.array([x - 1.2, y + 3.2, z - 0.6])
            g.tri(a, p, t, (178, 192, 196), (-1, 0.5, 0), "glass")
            g.tri(a, q, t, WHITE, (1, 1, 0))
            g.tri(p, q, t, GREY, (0, 0.2, 1))


def tanks(g):
    for x, z in MARKS["tanks"]:
        c = Point(x, z).buffer(5.1, quad_segs=5)
        b = g.base(c)
        g.wall(list(c.exterior.coords), b - 1, b + 6.5, TANK)
        g.flat(c, b + 6.5, (186, 200, 180))


def aami(g):
    """AAMI Park: the bubble roof, bay by bay round the rectangle, and its field."""
    out, inn = outline("aami_out"), outline("aami_in")
    b = g.base(out)
    bays = 24
    per = 5
    n = bays * per
    o, i_ = resample(out, n), resample(inn, n)
    prof = [(0.0, 0.10), (0.03, 0.42), (0.14, 0.74), (0.34, 0.95), (0.6, 1.0), (0.85, 0.93), (1.0, 0.80)]
    top = 27.0
    P = []
    for k in range(n):
        t = (k % per) / per
        bulge = math.sin(math.pi * t)
        d = i_[k] - o[k]
        w = np.linalg.norm(d)
        d = d / w
        P.append([np.array([*(o[k] - d * (1.8 * bulge) + d * w * f)[:1], b + top * h * (0.88 + 0.12 * bulge), (o[k] - d * (1.8 * bulge) + d * w * f)[1]])
                  for f, h in prof])
    A, B = lin((206, 208, 206)), lin((184, 188, 188))
    for k in range(n):
        m = (k + 1) % n
        for s in range(len(prof) - 1):
            a, c, e, f = P[k][s], P[m][s], P[m][s + 1], P[k][s + 1]
            w = (o[k] - i_[k]) / np.linalg.norm(o[k] - i_[k])
            out_v = (w[0] * (1 - s / 5), 0.3 + s / 3, w[1] * (1 - s / 5))
            g.tri(a, c, e, A, out_v)
            g.tri(a, e, f, B, out_v)
    # what is inside: seats and the grass
    field = grow(inn, -4)
    x0, z0, x1, z1 = field.bounds
    q = np.array([(x, z) for x in np.arange(x0, x1, 4) for z in np.arange(z0, z1, 4)])
    fl = float(np.max(g.land.height(q[:, 0], q[:, 1]))) + 0.35     # clear of the land it lies on
    lo = resample(field, n)
    for k in range(n):
        m = (k + 1) % n
        c = np.array([inn.centroid.x, inn.centroid.y]) - lo[k]
        hi_a, hi_b = o[k] + (i_[k] - o[k]) * 0.25, o[m] + (i_[m] - o[m]) * 0.25
        g.quad((lo[k][0], fl + 1.5, lo[k][1]), (lo[m][0], fl + 1.5, lo[m][1]), (hi_b[0], b + 18, hi_b[1]), (hi_a[0], b + 18, hi_a[1]), lin((92, 98, 108), .7), (c[0], 60, c[1]))
    g.flat(field, fl, (84, 116, 56))
    g.wall(list(grow(out, -3.0).exterior.coords), b - 1, b + 5, (120, 126, 130))


def build():
    g = Geo()
    rod_laver(g)
    margaret_court(g)
    tennis_hq(g)
    centrepiece(g)
    # the white building behind Rod Laver Arena, its bridge to it, and the two pods
    foot, y = pod(g, "oval_building", 13.5, 5.5, box(-371, 140, -320, 240))
    F = Frame(-352.0, 190.0)
    for u in (-2.6, 2.6):
        for v in np.arange(-13.5, 14, 4.6):
            q = F.rect(u - 2.2, u + 2.2, v - 1.9, v + 1.9)
            g.flat(q, y + 0.5, SOLAR if u > 0 else SILVER)
            g.wall(list(q.exterior.coords), y, y + 0.5, SILVER)
    link = outline("oval_building").difference(box(-369, 100, -300, 260))
    link = max(link.geoms, key=lambda q: q.area) if hasattr(link, "geoms") else link
    shed(g, link, 5.0, GLASS_BLUE, GLASS_BLUE)
    pod(g, "pod_north", 8.0, 2.6)
    pod(g, "pod_south", 9.0, 2.2)
    # the show courts: middle, half sizes and corner of each ring, straight-down view of January 2026
    show_court(g, Frame(*COURTS[0][:2]), *COURTS[0][2:], 2.0, 7.5, (70, 104, 124), WHITE)
    show_court(g, Frame(*COURTS[1][:2]), *COURTS[1][2:], 11.0, 9.0, (52, 92, 128), WHITE, 11.0, 20.0)
    show_court(g, Frame(*COURTS[2][:2]), *COURTS[2][2:], 11.5, 10.0, (142, 158, 152), (176, 169, 162), 13.5, 22.5, fins=(168, 178, 173))
    john_cain(g)
    tennis_centre(g)
    tanks(g)
    shed(g, outline("kgm"), 13.0, (112, 120, 122), (132, 136, 138))
    shed(g, outline("glasshouse"), 11.0, (150, 154, 156), GLASS_DARK)
    aami(g)
    return g


def write(g, path, name="precinct", sectors=0):
    """The faces as a glb: a mesh a material and a part of the ring (sectors round the ground, or the precinct's west and
    east of the footbridge), so a camera draws only what it faces."""
    J = {"asset": {"version": "2.0", "generator": "tools/grounds/mcg/%s.py" % ("precinct" if name == "precinct" else "suburb")}, "scene": 0, "scenes": [{"nodes": []}],
         "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "buffers": []}
    blob = bytearray()

    def acc(a, kind, minmax=False, form=5126, target=34962):
        while len(blob) % 4:
            blob.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target})
        blob.extend(a.tobytes())
        d = {"bufferView": len(J["bufferViews"]) - 1, "componentType": form, "count": len(a), "type": kind}
        if form == 5123:
            d["normalized"] = True
        if minmax:
            d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        J["accessors"].append(d)
        return len(J["accessors"]) - 1

    total = 0
    for m, tris in g.p.items():
        V = np.array([t[:3] for t in tris], np.float32)
        N = np.repeat(np.array([t[3] for t in tris], np.float32), 3, 0)
        C = np.repeat(np.array([t[4] for t in tris], np.float32), 3, 0)
        if not tris:
            continue
        J["materials"].append({"name": name + "_" + m, "pbrMetallicRoughness": {
            "metallicFactor": 0.0, "roughnessFactor": 0.35 if m == "glass" else 0.9}})
        c = V.mean(1)
        if sectors:
            s = ((np.arctan2(c[:, 0], -c[:, 2]) / math.tau * sectors) % sectors).astype(int)
            parts = [(str(i), s == i) for i in range(sectors)]
        else:
            w = c[:, 0] < -205
            parts = [("west", w), ("east", ~w)]
        for part, k in parts:
            if not k.any():
                continue
            q = np.repeat(k, 3)
            # shared corners once; colours in 16 bits
            A = np.c_[V[k].reshape(-1, 3), N[q], C[q]].astype(np.float32)
            _, first, order = np.unique(np.round(A, 4), axis=0, return_index=True, return_inverse=True)
            A = A[first]
            rgba = np.c_[np.clip(A[:, 6:] * 65535 + 0.5, 0, 65535), np.full(len(A), 65535)].astype(np.uint16)
            # "far": the houses past the ring; a phone on Low leaves them out by this name (Oval3DQuality), as the horizon's
            J["meshes"].append({"name": ("city_far_low_%s_%s" % (name, part)) if m == "far" else "%s_%s_%s" % (name, m, part), "primitives": [{"attributes": {
                "POSITION": acc(A[:, :3], "VEC3", True), "NORMAL": acc(A[:, 3:6], "VEC3"), "COLOR_0": acc(rgba, "VEC4", form=5123)},
                "indices": acc(order.ravel().astype(np.uint32), "SCALAR", form=5125, target=34963), "material": len(J["materials"]) - 1}]})
            J["nodes"].append({"name": J["meshes"][-1]["name"], "mesh": len(J["meshes"]) - 1})
            J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1)
        total += len(tris)
    while len(blob) % 4:
        blob.append(0)
    J["buffers"].append({"byteLength": len(blob)})
    js = json.dumps(J, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print("wrote", path, total, "triangles,", len(J["meshes"]), "meshes")


if __name__ == "__main__":
    write(build(), sys.argv[1] if len(sys.argv) > 1 else OUT)
