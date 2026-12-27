"""The MCG's south side at the foot of the Shane Warne Stand: the stepped ramp from the terrace down to the street, the
dry bank beside it, the asphalt path and forecourt at its foot, and Barassi Way (the old Brunton Avenue) with its lanes,
planted verge and shrubs, out to where the plane trees close over it. Before it, all of this was the land's own blurred
picture, and the ramp stood 4 m too far south with its top under the deck.

Measured on Google Earth (23 Jan 2026; looked at and measured, never copied) straight down over (45, 178) at 0.12 m a
pixel and from the south; the ramp's and the flights' middles agree with OpenStreetMap's (ways 35799159, 45300711,
45300714) to half a metre. gates.py calls edge() and build(); `python south.py land [terrain.bin]` lowers the game's
land under it, once a file (the 5 m heights smear the terrace's walls over the path and the road)."""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
UP = np.array([0.0, 0.0, 1.0])
unit = lambda v: np.array(v, float) / np.linalg.norm(v)
N = lambda pts: [(x, -z) for x, z in pts]          # the outlines below are x east, z south; the model x east, y north

# the stepped ramp: its bank side's top, the way down, the way across to the street
A, WAY, LONG, WIDE = np.array([13.2, -141.1]), unit((26.55, -19.05)), 32.7, 5.0
ACROSS = np.array([WAY[1], -WAY[0]])
TOP, FOOT, TREADS = 1.45, -3.95, 22
line = lambda t: TOP + (FOOT - TOP) * min(max(t, 0.0), LONG) / LONG
at = lambda t, o: A + WAY * t + ACROSS * o
PATH_Z = ((0.0, -4.55), (20.0, -4.45), (LONG, -4.1))        # the path along the foot of its wall

# the deck's edge between the Melbourne Park bridge and the ramp (whole degrees), the terrace's real edge there
EDGE = {174: 141.3, 175: 143.1, 176: 145.4, 177: 142.9, 178: 141.8, 179: 143.3, 180: 145.2, 181: 147.1, 182: 149.1}
OPEN = (174, 176)                                  # the ramp's own mouth: no parapet between these
FOOT_Z = -5.0                                      # the wall under the edge goes down to the street

ROAD_N = [(-6.8, 149.8), (0.5, 154.4), (7.7, 158.9), (12.0, 161.3), (18.2, 165.3), (25.7, 169.8), (31.9, 173.7), (38.1, 178.2), (44.3, 182.1),
          (56.7, 189.3), (69.1, 196.9), (81.5, 204.5), (93.9, 212.0), (112.5, 222.7)]
ROAD_S = [(-8.4, 163.7), (-2.7, 167.0), (0.8, 169.4), (7.0, 172.8), (13.2, 176.4), (19.4, 180.6), (25.7, 185.2), (31.9, 189.0), (44.3, 196.5),
          (56.7, 204.0), (69.1, 211.9), (81.5, 219.4), (93.9, 226.9), (106.0, 233.9)]
CENTRE = [(-6.0, 156.2), (4.3, 163.0), (37.7, 184.9), (56.7, 197.4), (81.5, 213.4), (108.0, 229.0)]
PATH_S = [(-5.6, 143.0), (3.0, 147.6), (12.8, 153.8), (19.6, 158.4), (25.8, 162.7), (31.9, 166.7), (38.1, 171.1), (44.9, 176.2), (47.4, 177.5)]
COURT = [(36.95, 164.3), (39.75, 160.15), (40.9, 160.2), (42.6, 158.2), (42.9, 155.9), (50.5, 154.0), (58.9, 151.7), (60.1, 154.3), (61.8, 154.5),
         (75.2, 149.9), (81.9, 148.1), (89.4, 152.8), (90.0, 155.9), (91.8, 156.9), (81.7, 161.2), (76.4, 162.7), (69.0, 164.5), (64.0, 171.3),
         (59.1, 178.7), (59.3, 182.4), (55.4, 183.0), (51.7, 179.9), (47.4, 177.5)]
WALK = [(30.7, 171.9), (31.9, 171.0), (37.5, 172.8), (42.4, 174.0), (45.1, 176.2), (47.4, 177.5), (44.3, 181.7), (38.1, 178.1)]
PALE = [(79.3, 149.5), (101.0, 136.7), (105.7, 141.2), (89.1, 152.9)]
BANK = [(13.2, 141.1), (17.7, 140.0), (26.0, 138.6), (37.6, 136.2), (42.9, 155.9), (42.6, 158.2), (40.9, 160.2), (39.75, 160.15)]
MULCH = [(13.2, 141.1), (17.7, 140.0), (26.0, 138.6), (37.6, 136.2), (38.6, 140.0), (28.0, 141.6), (20.5, 143.2), (17.0, 143.9)]


def polys():
    from shapely.geometry import Polygon
    ramp = Polygon([tuple(at(t, o)) for t, o in ((0, 0), (LONG, 0), (LONG, WIDE + 0.3), (0, WIDE + 0.3))])
    foot = [tuple(at(t, WIDE + 0.25)) for t in (LONG, 20.0, 0.0)]
    path = Polygon(N(PATH_S) + [N(COURT)[0]] + foot + N([(7.1, 141.6), (4.7, 141.0), (-6.0, 149.0)])).buffer(0)
    road = Polygon(N(ROAD_N) + N(ROAD_S)[::-1]).buffer(0)
    court, walk = Polygon(N(COURT)).buffer(0), Polygon(N(WALK)).buffer(0)
    verge = Polygon(N(PATH_S) + N([(44.3, 181.7), (38.1, 178.2), (31.9, 173.7), (25.7, 169.8), (18.2, 165.3), (12.0, 161.3), (7.7, 158.9), (0.5, 154.4), (-6.8, 149.8)])).buffer(0)
    bank = Polygon(N(BANK)).buffer(0)
    path = path.difference(ramp).difference(court)
    verge = verge.difference(walk).difference(court).difference(path).difference(road)
    return dict(ramp=ramp, path=path, road=road, court=court, walk=walk.difference(road), verge=verge, bank=bank,
                mulch=Polygon(N(MULCH)).buffer(0).intersection(bank), pale=Polygon(N(PALE)).buffer(0).difference(court))


def flights():
    """The two broad flights' outlines (paving.json; gates.py broad_steps builds them) and their levels."""
    import json
    from shapely.geometry import Polygon
    out = []
    for f in json.load(open(os.path.join(HERE, "paving.json")))["flights"]:
        (tl, tr), (bl, br) = N(f["top"]), N(f["bottom"])
        out.append((Polygon([tl, tr, br, bl]), np.add(tl, tr) / 2, np.add(bl, br) / 2, f["level"]))
    return out


def ground():
    """Everything build() lays itself, and the broad flights: plaza() cuts it out of its own paving."""
    from shapely.ops import unary_union
    P = polys()
    return unary_union([P[k] for k in ("ramp", "path", "court", "walk", "verge", "road", "bank")] + [f[0] for f in flights()]).buffer(0.01)


def edge(D):
    """The deck's edge on the terrace's real line, before plaza() lays it."""
    for b, r in EDGE.items():
        D.E_[b] = r
        D.on_[b] = True
    D.zd_[174], D.zd_[175], D.zd_[176] = 1.36, TOP, TOP


def level(G, x, y):
    """The ground's height there: the land's own, lifted as plaza()'s on_land, and beside the ramp's wall the path's."""
    r = math.hypot(x, y); k = 2.5 / max(r, 1.0)
    h = G.land(x, y)
    z = h + 0.05 + max(0.0, 0.5 * (G.land(x * (1 - k), y * (1 - k)) + G.land(x * (1 + k), y * (1 + k))) - h)
    p = np.array([x, y]) - A
    t, o = float(p @ WAY), float(p @ ACROSS)
    if o > WIDE - 0.2 and t < LONG + 6.0:
        z = min(z, float(np.interp(t, *zip(*PATH_Z))) + max(0.0, t - LONG) * 0.3 - (0.2 if o > 15.5 else 0.0))
    for a, down, side, half, top in _sides(G):     # beside a broad flight never over its kerb (the 5 m heights bulge there)
        q = np.array([x, y]) - a
        k = float(q @ down) / float(down @ down)
        if 0.0 <= k <= 1.0:
            low = top + (G.land(*(a + down)) - top) * k
            z = min(z, low + 0.15 + 0.4 * max(0.0, abs(float(q @ side)) - half))
    return z


_S = []


def _sides(G):
    if not _S:
        for f, a, b, top in flights():
            down = b - a; side = unit((down[1], -down[0]))
            _S.append((a, down, side, max(abs(float((np.array(p) - a) @ side)) for p in f.exterior.coords) - 0.2, top))
    return _S


def patch(g, G, m, poly, cell=2.5, dz=0.0):
    """An outline laid on the ground: cut on a grid so it follows the land, each piece in two or three triangles."""
    import shapely
    from shapely.geometry import box
    tile = g.mats[m][1][0]
    x0, y0, x1, y1 = poly.bounds
    V, U, F = g.parts.setdefault(m, [[], [], []])
    for i in range(int(math.floor(x0 / cell)), int(math.ceil(x1 / cell))):
        for j in range(int(math.floor(y0 / cell)), int(math.ceil(y1 / cell))):
            bit = poly.intersection(box(i * cell, j * cell, (i + 1) * cell, (j + 1) * cell))
            for part in getattr(bit, "geoms", [bit]):
                if part.geom_type != "Polygon" or part.area < 1e-3:
                    continue
                for tri in shapely.constrained_delaunay_triangles(part).geoms:
                    c = np.array(tri.exterior.coords)[:3]
                    if (c[1] - c[0])[0] * (c[2] - c[0])[1] < (c[1] - c[0])[1] * (c[2] - c[0])[0]:
                        c = c[::-1]
                    k = len(V)
                    V.extend([(float(x), float(y), level(G, x, y) + dz) for x, y in c])
                    U.extend([(x / tile, y / tile) for x, y in c])
                    F.append((k, k + 1, k + 2))


def dense(pts, step=3.0):
    out = [np.array(pts[0], float)]
    for a, b in zip(pts, pts[1:]):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(math.ceil(np.linalg.norm(b - a) / step)))
        out += [a + (b - a) * k / n for k in range(1, n + 1)]
    return out


def ribbon(g, G, m, pts, o0, o1, dz, step=4.0, on=None):
    """A strip along a line between two offsets to its right; on = (metres on, metres off) for a dashed one."""
    P = dense(pts, step if on is None else 2.0)
    s = 0.0
    for a, b in zip(P, P[1:]):
        L = float(np.linalg.norm(b - a)); u = (b - a) / L; n = np.array([u[1], -u[0]])
        if on is None or s % sum(on) < on[0]:
            q = [a + n * o0, b + n * o0, b + n * o1, a + n * o1]
            g.quad(m, [(*p, level(G, *p) + dz) for p in q], out=UP)
        s += L


def upstand(g, G, m, pts, wide, high, dz=0.0):
    """A kerb or a low wall along a line: its two sides and its top."""
    P = dense(pts, 4.0)
    for a, b in zip(P, P[1:]):
        u = unit(b - a); n = np.array([u[1], -u[0]]) * wide / 2
        za, zb = level(G, *a) + dz, level(G, *b) + dz
        g.quad(m, [(*(a - n), za + high), (*(b - n), zb + high), (*(b + n), zb + high), (*(a + n), za + high)], out=UP)
        for k in (-1, 1):
            g.quad(m, [(*(a + n * k), za - 0.3), (*(b + n * k), zb - 0.3), (*(b + n * k), zb + high), (*(a + n * k), za + high)], out=np.r_[n * k, 0.0])


def shrubs(g, zf, pts, every=1.7, seed=5):
    """A row of low clipped shrubs: six-sided mounds, 0.6-1.0 m high, no two the same."""
    rng = np.random.default_rng(seed)
    P = dense(pts, every)
    for p in P:
        if rng.random() < 0.12:
            continue
        c = p + rng.uniform(-0.25, 0.25, 2); r, h = rng.uniform(0.5, 0.8), rng.uniform(0.6, 1.0)
        z = zf(*c) - 0.05; a0 = rng.uniform(0, 6.28)
        ring = lambda k, rr, hh: (c[0] + rr * math.cos(a0 + k * math.pi / 3), c[1] + rr * math.sin(a0 + k * math.pi / 3), z + hh)
        for k in range(6):
            o = np.array([math.cos(a0 + (k + 0.5) * math.pi / 3), math.sin(a0 + (k + 0.5) * math.pi / 3), 0.3])
            g.quad("shrub", [ring(k, r, 0), ring(k + 1, r, 0), ring(k + 1, r * 0.85, h * 0.65), ring(k, r * 0.85, h * 0.65)], out=o)
            if k % 2 == 0:
                g.quad("shrub", [ring(k, r * 0.85, h * 0.65), ring(k + 1, r * 0.85, h * 0.65), ring(k + 2, r * 0.85, h * 0.65), (c[0], c[1], z + h)], out=UP)


def tex_mottle(cols, tile=14.0, px=16, seed=3, fine=5.0):
    """Dry ground: broad soft patches of a few tones, tiling."""
    from PIL import Image
    n = int(tile * px); rng = np.random.default_rng(seed)
    f = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None])
    def soft(w):
        a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * np.exp(-(f * n / w) ** 2)).real
        return np.clip(a / a.std() * 0.3 + 0.5, 0, 1)
    k = (soft(6) * 0.65 + soft(20) * 0.35) * (len(cols) - 1)
    c = np.array(cols, float); i = np.clip(k.astype(int), 0, len(cols) - 2); t = (k - i)[..., None]
    im = c[i] * (1 - t) + c[i + 1] * t + rng.normal(0, fine, (n, n, 1))
    return Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)), (tile, tile)


def mats(g, G):
    g.mat("dry", tex_mottle([(82, 77, 46), (97, 81, 53), (108, 86, 60)]), rough=1.0)
    g.mat("verge", tex_mottle([(60, 66, 38), (74, 74, 45), (90, 78, 52)], seed=8), rough=1.0)
    g.mat("mulch", tex_mottle([(112, 82, 58), (126, 88, 64), (102, 88, 56)], seed=4), rough=1.0)
    g.mat("shrub", tex_mottle([(40, 48, 28), (56, 62, 38)], tile=3.0, px=24, seed=6), rough=1.0)
    g.mat("asphalt", G.tex_flat((94, 89, 82), 3.5), rough=1.0)   # warm: the stand's shade and the sky turn a neutral one navy
    g.mat("road", G.tex_flat((88, 84, 78), 3.5), rough=1.0)


def ramp(g, G):
    """5.0 m wide, 22 long sloping treads each with a pale front edge, a low wall and a rail along the bank, and on the
    street side a plain retaining wall under a kerb and rail."""
    P = lambda t, o, z: (*at(t, o), z)
    S3, D3 = np.r_[ACROSS, 0.0], np.r_[WAY, 0.0]
    run, rise = LONG / TREADS, 0.14
    fall = (TOP - FOOT - rise * TREADS) / TREADS
    z = TOP
    for k in range(TREADS):
        t0, t1 = k * run, (k + 1) * run
        g.quad("step", [P(t0, 0, z), P(t0, WIDE, z), P(t0, WIDE, z - rise), P(t0, 0, z - rise)], out=D3)
        z0 = z - rise; z1 = z0 - fall
        tn = t1 - 0.12; zn = z1 + fall * 0.12 / run
        q = [P(t0, 0, z0), P(t0, WIDE, z0), P(tn, WIDE, zn), P(tn, 0, zn)]
        g.quad("paving_grey", q, [(o / 12.0 + 0.02, t / 12.0) for t, o in ((t0, 0.2), (t0, 0.4), (tn, 0.4), (tn, 0.2))], out=UP)
        g.quad("step_nose", [P(tn, 0, zn), P(tn, WIDE, zn), P(t1, WIDE, z1), P(t1, 0, z1)], out=UP)
        z = z1
    # the deck's own edge over its top: the first step's front, on the edge's line
    pol = lambda b: np.array([math.sin(math.radians(b)), math.cos(math.radians(b))]) * EDGE[b]
    for b in range(*OPEN):
        a, c = pol(b), pol(b + 1)
        g.quad("concrete_pale", [(*a, TOP - 1.5), (*c, TOP - 1.5), (*c, G.DECK.zd(b + 1)), (*a, G.DECK.zd(b))], out=np.r_[a + c, 0.0])
    low = lambda t: float(np.interp(t, *zip(*PATH_Z))) - 0.4
    st = [LONG * k / 14 for k in range(15)]
    for t0, t1 in zip(st, st[1:]):
        a, c = line(t0), line(t1)
        g.quad("concrete", [P(t0, WIDE + 0.3, low(t0)), P(t1, WIDE + 0.3, low(t1)), P(t1, WIDE + 0.3, c + 0.3), P(t0, WIDE + 0.3, a + 0.3)], out=S3)
        g.quad("concrete_pale", [P(t0, WIDE, a + 0.3), P(t1, WIDE, c + 0.3), P(t1, WIDE + 0.3, c + 0.3), P(t0, WIDE + 0.3, a + 0.3)], out=UP)
        g.quad("concrete_pale", [P(t0, WIDE, a - 0.4), P(t1, WIDE, c - 0.4), P(t1, WIDE, c + 0.3), P(t0, WIDE, a + 0.3)], out=-S3)
        ha, hc = max(a, G.land(*at(t0, -0.4))) + 0.4, max(c, G.land(*at(t1, -0.4))) + 0.4
        g.quad("concrete_pale", [P(t0, 0, a - 0.4), P(t1, 0, c - 0.4), P(t1, 0, hc), P(t0, 0, ha)], out=S3)
        g.quad("concrete_pale", [P(t0, 0, ha), P(t1, 0, hc), P(t1, -0.4, hc), P(t0, -0.4, ha)], out=UP)
        g.quad("concrete_pale", [P(t0, -0.4, ha - 2.0), P(t1, -0.4, hc - 2.0), P(t1, -0.4, hc), P(t0, -0.4, ha)], out=-S3)
        for o, h in ((0.25, 0.95), (WIDE + 0.12, 1.1)):
            G.tube_w(g, "steel", P(t0, o, a + h), P(t1, o, c + h), r=0.03, n=4)
            G.tube_w(g, "steel", P(t1, o, c), P(t1, o, c + h), r=0.03, n=4)
    for o0, o1, h in ((-0.4, 0.0, 0.45), (WIDE, WIDE + 0.3, 0.3)):   # the two walls' ends
        g.quad("concrete_pale", [P(LONG, o0, FOOT - 0.5), P(LONG, o1, FOOT - 0.5), P(LONG, o1, FOOT + h), P(LONG, o0, FOOT + h)], out=D3)


def street(g, G):
    from shapely.geometry import Polygon
    P = polys()
    for m, k, cell in (("dry", "bank", 2.5), ("asphalt", "path", 5.0), ("asphalt", "court", 5.0), ("verge", "verge", 5.0),
                       ("paving", "walk", 5.0), ("road", "road", 5.0), ("paving", "pale", 5.0)):
        p = P[k].difference(P["mulch"]) if k == "bank" else P[k]
        patch(g, G, m, p, cell, 0.05 if k == "pale" else 0.0)
    patch(g, G, "mulch", P["mulch"], 2.5)
    top = N(BANK[:4])                              # the terrace's paving a little further in, under gates.py's, which stops short here
    patch(g, G, "paving", Polygon(top + [(x, y + 5.0) for x, y in top[::-1]]), 2.5, -0.05)
    # the lines: a solid pair in the middle, the lanes' dashed 6 m on, 6 m off, an edge line on the city side
    c = N(CENTRE)
    ribbon(g, G, "fin_white", c, -0.2, -0.06, 0.025)
    ribbon(g, G, "fin_white", c, 0.06, 0.2, 0.025)
    for o in (-3.3, 3.2):
        ribbon(g, G, "fin_white", c, o - 0.06, o + 0.06, 0.025, on=(6.0, 6.0))
    upstand(g, G, "concrete_pale", N(ROAD_N), 0.3, 0.13)
    upstand(g, G, "concrete_pale", N(ROAD_S), 0.3, 0.13)
    upstand(g, G, "concrete_pale", N([(31.9, 166.7), (38.1, 171.1), (44.9, 176.2), (47.4, 177.5)]), 0.5, 0.45)
    # the planter between the road and the railway, its shrubs, and the low wall that holds it
    south = dense(N(ROAD_S), 4.0)
    for a, b in zip(south, south[1:]):
        n = np.array([(b - a)[1], -(b - a)[0]]) / np.linalg.norm(b - a)
        g.quad("mulch", [(*p, level(G, *a) + 0.1) for p in (a + n * 0.15, b + n * 0.15, b + n * 2.0, a + n * 2.0)], out=UP)
    mid = [p + 1.05 * np.array([u[1], -u[0]]) for p, u in zip(south, [unit(b - a) for a, b in zip(south, south[1:])])]
    shrubs(g, lambda x, y: level(G, x, y) + 0.1, mid)
    upstand(g, G, "concrete", [p + 1.1 * np.array([u[1], -u[0]]) for p, u in zip(mid, [unit(b - a) for a, b in zip(south, south[1:])])], 0.25, 0.75)
    # under the bridge to Melbourne Park the road runs into the dark
    a, b = np.array([-6.9, -149.5]), np.array([-8.5, -164.0])
    g.quad("black", [(*a, FOOT_Z - 0.3), (*b, FOOT_Z - 0.3), (*b, 0.2), (*a, 0.2)], out=np.array([1.0, 0.0, 0.0]))


def build(g, G):
    mats(g, G)
    ramp(g, G)
    street(g, G)


def burn_land(path):
    """terrain.bin (the game's land ring only; gates.py's own land stays as measured). Lowers only: a second run changes
    nothing."""
    from shapely.geometry import Point, Polygon
    sys.path.insert(0, HERE)
    import gates as G
    P = polys()
    pol = lambda b, r: (r * math.sin(math.radians(b)), r * math.cos(math.radians(b)))
    deck = Polygon([pol(b, EDGE[b] - 7.0) for b in range(174, 183)] + [pol(b, EDGE[b] + 0.2) for b in range(182, 173, -1)])
    street_ = P["path"].union(P["verge"]).union(P["road"]).union(P["walk"]).buffer(1.0)
    stairs = flights()
    d = bytearray(open(path, "rb").read()); hd = np.frombuffer(bytes(d[:32]), np.float32)
    half, step, n = float(hd[0]), float(hd[1]), int(hd[2])
    h = np.frombuffer(bytes(d[32:32 + n * n * 2]), "<i2").reshape(n, n).astype(np.int32).copy()
    count, most = 0, 0.0
    for j in range(n):
        y = -half + j * step
        if not -240 < y < -60:
            continue
        for i in range(n):
            x = -half + i * step
            if not -15 < x < 160:
                continue
            p = np.array([x, y]) - A
            t, o = float(p @ WAY), float(p @ ACROSS)
            q, to = Point(x, y), None
            if -1.0 < t < LONG + 4.0 and -5.0 < o < WIDE + 0.4:        # a whole step of the grid in from the path's wall
                to = min(line(t), float(np.interp(t, *zip(*PATH_Z)))) - 0.4
            elif deck.contains(q):
                to = FOOT_Z - 0.2
            elif P["bank"].contains(q):
                to = level(G, x, y) - 0.5
            elif street_.contains(q) and t < LONG + 4.0:
                to = level(G, x, y) - 0.3
            for f, a, b, top in stairs:            # under the broad flights, whose foot is the land's own level
                beside = P["bank"].buffer(1.0).contains(q) and f.distance(q) < 7.1       # its dry bank's side: no triangle up through the steps
                if f.contains(q) or beside:
                    k = min(1.0, max(0.0, float((p + A - a) @ (b - a) / ((b - a) @ (b - a)))))
                    to = min(9.0 if to is None else to, top + (G.land(*b) - top) * k - 1.0)
            if to is None:
                continue
            new = math.floor((to - G.TURF) * 100 + 1e-9)
            if new < h[j, i]:
                most = max(most, (h[j, i] - new) / 100.0); count += 1; h[j, i] = new
    d[32:32 + n * n * 2] = h.astype("<i2").tobytes()
    open(path, "wb").write(bytes(d))
    print("south land: %d points lowered, most %.1f m (%s)" % (count, most, path))


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "land":
        burn_land(sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg", "terrain.bin"))
