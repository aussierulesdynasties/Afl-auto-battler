"""Gate 1's own ground at the MCG: the level deck it opens onto, three oval vents and a stair box on it, the practice
pitch sunk below it on the north side, Brunton Avenue below it on the south, the ramp and two flights of steps down to
Yarra Park, the covered footbridge over the road and the railway to Melbourne Park and the thin raised path that leaves
it along the tracks. Before it, the land's own 5 m heights ran down there as a sandy bank.

Measured on Google Earth (23 Jan 2026; looked at and measured, never copied): straight down over (-180, 0) and
(-190, -62) at 0.1545 m a pixel, straight down over the bridge, and two angled views whose cameras were solved. The
pitch's corners, the bridge, the ramp, the steps and the path are OpenStreetMap's (ways 45304080, 45366309, 45304077,
24531042). gates.py calls build(); `python gate1.py land [terrain.bin]` lowers the game's land under it, once a file."""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
UP = np.array([0.0, 0.0, 1.0])
unit = lambda v: np.array(v, float) / np.linalg.norm(v)

# x east, y north, metres from the centre
PITCH_SW, PITCH_Y = np.array([-206.5, 33.3]), -3.55
PITCH_E = unit((28.7, -9.1))                       # along its south side
PITCH_N = unit((22.9, 69.3))                       # up its west side
PITCH_WALL, PITCH_B = 30.5, 73.6                   # its east wall, its north end
pitch = lambda a, b: PITCH_SW + PITCH_E * a + PITCH_N * b
EAST = np.array([PITCH_N[1], -PITCH_N[0]])         # square off its west side
EDGE_A, ROAD_B, ROAD_Z, LAWN_B = 31.6, 79.3, -2.2, 96.0   # the terrace's edge past it; the service road along its north end; the lawn's far end

BR_A = np.array([-219.2, 15.2])                    # the bridge's axis at the deck; u along it to the south, v across, east +
BR_L = 90.8
BR_D = unit((-245.5 + 219.2, -71.7 - 15.2))
BR_V = np.array([-BR_D[1], BR_D[0]])
BR_HW, BR_TOP, BR_EAVE, BR_CROWN = 3.7, 1.6, 4.3, 5.9
BR_PIERS = ((31.4, 0.7), (65.7, 3.0), (89.0, 0.7))  # where Earth shows them, and between our tracks (m along, half length)
bridge = lambda u, v: BR_A + BR_D * u + BR_V * v

FAR = 1.45                                         # the deck's level away from the stand; along it, the plaza's own
LAND_U = -6.95                                     # the landing's north side, in the bridge's own axes
FIRST = 260                                        # the first whole bearing whose old deck edge gives way to this one
SOUTH = [(-171.6, -15.45), (-176.2, -9.4), (-182.0, -4.2), (-188.6, 0.2), (-195.1, 3.55), (-203.3, 8.2), (-215.6, 14.1)]
VENTS = [(-198.1, 20.7), (-189.7, 19.8), (-181.2, 18.6)]   # 5.0 by 8.65 m, their long side the pitch's way
VENT_TOP = 4.15
BOX = [(-189.7, 1.55), (-185.65, 4.5), (-181.5, 1.2), (-183.6, -2.9)]
LAMPS = [(-203.8, 15.5), (-188.0, 10.3), (-173.5, 5.25)]
PATH = [(-241.7, -60.1), (-255.5, -45.7), (-270.5, -31.9), (-291.6, -14.4), (-313.9, 1.9), (-348.6, 24.4)]
RAMP = [((-216.4, 21.5), FAR), ((-208.7, 43.9), -0.1), ((-200.6, 66.0), -1.7), ((-194.7, 83.7), -3.1)]
RAMP_HW = 1.9


def dense(pts, step=3.0):
    out = [tuple(map(float, pts[0]))]
    for a, b in zip(pts, pts[1:]):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(math.ceil(np.linalg.norm(b - a) / step)))
        out += [tuple(map(float, a + (b - a) * k / n)) for k in range(1, n + 1)]
    return out


def plan(D):
    """(the new deck's outline, its south edge, its landing's corners, its sunk sides, the last old bearing kept inside)"""
    pol = lambda b: np.array([math.sin(math.radians(b)), math.cos(math.radians(b))]) * D.E(b)
    ins = lambda p: float((p - PITCH_SW) @ np.array([-PITCH_N[1], PITCH_N[0]])) * -1   # m east of the pitch's west side
    last = FIRST + 1
    for b in range(280, 304):                      # as far as the old edge lies back from the pitch's wall
        if ins(pol(b)) > PITCH_WALL + 0.3:
            last = b
    last = getattr(D, "gate1_last", last)          # tuck() moves that edge: what it found stands
    south = dense([pol(FIRST)] + [np.array(p) for p in SOUTH])
    land_w = [bridge(0.0, -3.9), bridge(LAND_U, -3.9)]
    west = dense([bridge(LAND_U, 6.9), np.array([-205.7, 33.1])], 2.2)
    n_b = float((pol(last) - PITCH_SW) @ PITCH_N)
    sunk = dense([np.array([-205.7, 33.1]), pitch(PITCH_WALL, -0.4), pitch(PITCH_WALL, n_b)], 2.2) + [tuple(pol(last))]
    ring = south + [tuple(p) for p in land_w] + west + sunk[1:]
    return ring, south, land_w, west, sunk, last


def tuck(D):
    """The old deck's edge kept inside the new outline from FIRST on, so the two meet along it."""
    from shapely.geometry import LineString, Polygon
    ring, *_r, last = plan(D)
    inner = [(140.0 * math.sin(math.radians(b)), 140.0 * math.cos(math.radians(b))) for b in range(last, FIRST - 1, -1)]
    whole = Polygon(ring + inner).buffer(0)
    for b in range(FIRST + 1, last):
        t = math.radians(b); d = np.array([math.sin(t), math.cos(t)])
        hit = LineString([d * 141.0, d * 400.0]).intersection(whole)
        far = max(math.hypot(x, y) for g_ in getattr(hit, "geoms", [hit]) for x, y in g_.coords)
        D.E_[b] = min(D.E_[b], far - 0.6)
        D.on_[b] = True
    for b in range(last, 310):                     # past the pitch the terrace's edge runs straight on, to where the lawn is level with it
        t = math.radians(b); d = np.array([math.sin(t), math.cos(t)])
        r = float((PITCH_SW @ EAST + EDGE_A) / (d @ EAST))
        D.on_[b] = float((d * r - PITCH_SW) @ PITCH_N) <= LAWN_B
        if D.on_[b]:
            D.E_[b] = r
    D.gate1_last = last
    return last


def level(D, x, y):
    b = math.degrees(math.atan2(x, y)) % 360
    k = float(np.clip((math.hypot(x, y) - D.E(b)) / 12.0, 0, 1)) * float(np.clip((36.0 - y) / 12.0, 0, 1))
    return D.zd(b) * (1 - k) + FAR * k


def lay(g, poly, z, kinds, rest, tile=None):
    """poly laid at the height z(x, y), each of kinds [(material, outline)] where it is, `rest` on what is left."""
    import shapely
    bits, left = [], poly
    for m, k in reversed(kinds):
        bits.append((m, left.intersection(k)))
        left = left.difference(k)
    for m, part in bits + [(rest, left)]:
        tw = g.mats[m][1][0]
        for p in getattr(part, "geoms", [part]):
            if p.geom_type != "Polygon" or p.area < 1e-3:
                continue
            for t in shapely.constrained_delaunay_triangles(p).geoms:
                c = np.array(t.exterior.coords)[:3]
                if (c[1] - c[0])[0] * (c[2] - c[0])[1] < (c[1] - c[0])[1] * (c[2] - c[0])[0]:
                    c = c[::-1]
                V, U, F = g.parts.setdefault(m, [[], [], []])
                i = len(V)
                V.extend([(float(x), float(y), float(z(x, y))) for x, y in c])
                U.extend([(x / tw, y / tw) for x, y in c])
                F.append((i, i + 1, i + 2))


def prism(g, m, pts, z0, z1, top=None, foot=False):
    """An upright block on the outline pts."""
    c = np.mean(np.array(pts, float), 0)
    for a, b in zip(pts, list(pts[1:]) + [pts[0]]):
        a, b = np.array(a, float), np.array(b, float)
        n = np.array([(b - a)[1], -(b - a)[0], 0.0])
        n = n if n[:2] @ ((a + b) / 2 - c) > 0 else -n
        g.quad(m, [(*a, z0), (*b, z0), (*b, z1), (*a, z1)], out=n)
    for k in range(1, len(pts) - 1, 1):
        tri = [pts[0], pts[k], pts[k + 1]]
        for zz, o, mm in ((z1, UP, top or m),) + (((z0, -UP, m),) if foot else ()):
            t = [(*p, zz) for p in tri]
            if np.cross(np.subtract(t[1], t[0]), np.subtract(t[2], t[0])) @ o < 0:
                t = t[::-1]
            V, U, F = g.parts.setdefault(mm, [[], [], []])
            i = len(V); w = g.mats[mm][1][0]
            V.extend([tuple(map(float, q)) for q in t]); U.extend([(q[0] / w, q[1] / w) for q in t]); F.append((i, i + 1, i + 2))


def wall(g, pts, z, foot, inward, m="g1_conc", h=0.15, t=0.3):
    """A retaining wall along pts [(x, y)] from foot(x, y) up to h over z(x, y), t thick; `inward`: (x, y) on its deck side."""
    for a, b in zip(pts, pts[1:]):
        a, b = np.array(a[:2]), np.array(b[:2])
        n = unit((-(b - a)[1], (b - a)[0]))
        if n @ (np.array(inward) - (a + b) / 2) < 0:
            n = -n
        o = np.r_[-n, 0.0]
        za, zb = z(*a), z(*b)
        ia, ib = a + n * t, b + n * t
        g.quad(m, [(*a, foot(*a)), (*b, foot(*b)), (*b, zb + h), (*a, za + h)], out=o)
        g.quad(m, [(*ia, za - 0.1), (*ib, zb - 0.1), (*ib, zb + h), (*ia, za + h)], out=-o)
        g.quad(m, [(*a, za + h), (*b, zb + h), (*ib, zb + h), (*ia, za + h)], out=UP)


def rail(g, G, pts, z, base=0.15, h=1.05):
    """A steel handrail: a post at every point of pts, two rails."""
    P = lambda p, k: (p[0], p[1], z(*p[:2]) + k)
    for p in pts:
        G.tube_w(g, "steel", P(p, base), P(p, h), r=0.03, n=4)
    for p, q in zip(pts, pts[1:]):
        for k, r in ((h, 0.035), (0.6, 0.022)):
            G.tube_w(g, "steel", P(p, k), P(q, k), r=r, n=4)


def deck(g, G, D):
    from shapely.geometry import LineString, Polygon
    ring, south, land_w, west, sunk, last = plan(D)
    pol = lambda b: np.array([math.sin(math.radians(b)), math.cos(math.radians(b))])
    old = Polygon([tuple(pol(b) * D.E(b)) for b in range(FIRST, last + 1)] + [tuple(pol(b) * 100.0) for b in range(last, FIRST - 1, -1)])
    slab = Polygon(ring + [tuple(pol(b) * D.E(b)) for b in range(last - 1, FIRST, -1)]).buffer(0).difference(old)
    z = lambda x, y: level(D, x, y) + 0.02
    lay(g, slab, z, G.paving_kinds(), "paving")
    # the wall over Brunton Avenue with the walkway's own parapet and fence, a pier on it every 8.2 m; plain at the box
    road = lambda x, y: G.land(x, y) if G.land(x, y) < -5.0 else -5.6
    box = Polygon(BOX).buffer(0.05)
    line = LineString(south)
    for k, part in enumerate(sorted((p for p in getattr(line.difference(box), "geoms", [line])), key=lambda p: line.project(p.interpolate(0.5, True)))):
        c = [np.array(q) for q in part.coords]
        ns = [unit((-(b - a)[1], (b - a)[0])) for a, b in zip(c, c[1:])]
        ns = [n if n @ (np.array([-185.0, 18.0]) - c[0]) > 0 else -n for n in ns]
        nn = [ns[0]] + [unit(p + q) for p, q in zip(ns, ns[1:])] + [ns[-1]]
        G.parapet(g, [(*p, level(D, *p), road(*p), tuple(n)) for p, n in zip(c, nn)])
    for s in np.arange(4.1, line.length - 1.0, 8.2):
        p, q = (np.array(line.interpolate(s + d).coords[0]) for d in (-0.3, 0.3))
        n = unit((-(q - p)[1], (q - p)[0])); n = -n if n @ (np.array([-185.0, 18.0]) - p) > 0 else n
        prism(g, "concrete_pale", [tuple(p), tuple(q), tuple(q + n * 0.28), tuple(p + n * 0.28)], road(*p) - 0.3, level(D, *p) - 0.25)
    # the landing's sides, the deck's west side over the steps, and the two sides over the pitch
    park = lambda x, y: G.land(x, y) - 0.4
    mid = (-190.0, 18.0)
    wall(g, land_w, z, park, bridge(-3.0, 0.0), h=1.05)
    wall(g, west, z, lambda x, y: min(G.land(x, y), -3.6) - 0.4, mid)
    rail(g, G, west, z)
    wall(g, sunk, z, lambda x, y: PITCH_Y - 0.4, (-150.0, 0.0))
    rail(g, G, [p for p in sunk], z)
    # the long seats along the pitch's east wall, two rows in lengths with a gap between
    for a0, a1 in ((31.7, 32.15), (32.9, 33.5)):
        for b0, b1 in ((1.0, 8.0), (8.7, 18.2), (18.9, 29.0), (29.6, 40.2), (40.9, 49.5), (50.1, 60.5)):
            q = [tuple(pitch(a, b)) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
            zs = max(z(*p) for p in q)
            prism(g, "concrete_pale", q, min(z(*p) for p in q) - 0.1, zs + 0.45)
    # the three vents: a dark drum on a plinth, slats across its open top
    for cx, cy in VENTS:
        c = np.array([cx, cy]); zt = z(cx, cy)
        ov = lambda k, n=30: [tuple(c + PITCH_E * (2.5 + k) * math.cos(2 * math.pi * i / n) + PITCH_N * (4.32 + k) * math.sin(2 * math.pi * i / n)) for i in range(n)]
        prism(g, "vent", ov(0.25), zt - 0.4, zt + 0.45)
        prism(g, "vent", ov(0.0), zt + 0.4, VENT_TOP, top="vent_dark")
        prism_ring(g, "vent", ov(0.0), ov(-0.16), VENT_TOP - 0.02, VENT_TOP + 0.16)
        for s in np.arange(-3.6, 3.7, 0.8):
            w = (2.4) * math.sqrt(max(0.0, 1 - (s / 4.2) ** 2))
            q = [tuple(c + PITCH_E * a + PITCH_N * (s + d)) for a, d in ((-w, -0.07), (w, -0.07), (w, 0.07), (-w, 0.07))]
            prism(g, "vent", q, VENT_TOP - 0.02, VENT_TOP + 0.12)
    # the stair box at the road's edge
    prism(g, "vent", BOX, -0.6, FAR + 2.55)
    P = [np.array(p) for p in BOX]
    m0, m1 = (P[0] + P[3]) / 2, (P[1] + P[2]) / 2
    q = lambda a, b, c_, d_: [(*p, FAR + 2.57) for p in (a, b, c_, d_)]
    g.quad("concrete_pale", q((P[0] + P[1]) / 2, P[1], P[2], (P[2] + P[3]) / 2), out=UP)
    for x, y in LAMPS:
        zt = z(x, y)
        G.tube_w(g, "steel", (x, y, zt), (x, y, zt + 6.0), r=0.07, n=6)
        prism(g, "steel", [(x - 0.35, y - 0.12), (x + 0.35, y - 0.12), (x + 0.35, y + 0.12), (x - 0.35, y + 0.12)], zt + 5.95, zt + 6.1, foot=True)


def prism_ring(g, m, outer, inner, z0, z1):
    """The rim of a drum: its outer and inner faces and its top."""
    n = len(outer)
    c = np.mean(np.array(outer), 0)
    for i in range(n):
        a, b, ia, ib = (np.array(p) for p in (outer[i], outer[(i + 1) % n], inner[i], inner[(i + 1) % n]))
        o = np.r_[(a + b) / 2 - c, 0.0]
        g.quad(m, [(*a, z0), (*b, z0), (*b, z1), (*a, z1)], out=o)
        g.quad(m, [(*ia, z0), (*ib, z0), (*ib, z1), (*ia, z1)], out=-o)
        g.quad(m, [(*a, z1), (*b, z1), (*ib, z1), (*ia, z1)], out=UP)


def practice_pitch(g, G):
    from shapely.geometry import Polygon
    r = lambda a0, a1, b0, b1: Polygon([tuple(pitch(a, b)) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))])
    kinds = [("pitch_mid", r(-0.4, 30.5, 26.0, 49.0))]
    kinds += [("pitch_wicket", r(a, a + 2.05, 2.5, 26.0)) for a in (2.75, 8.8, 14.8, 20.75)]
    kinds += [("pitch_worn", r(a, a + w, 50.0, 70.0)) for a, w in ((6.5, 2.0), (12.5, 1.9), (17.5, 2.8))]
    lay(g, r(-0.4, PITCH_WALL + 0.05, -0.45, PITCH_B), lambda x, y: PITCH_Y, kinds, "pitch_grass")
    for a0, a1, b0, b1 in ((8.8, 11.3, 0.1, 1.1), (15.0, 17.0, 0.1, 0.9), (20.5, 23.0, 0.1, 1.2),    # its white covers, rolled up
                           (-0.6, 0.6, 43.2, 45.6), (-0.6, 0.6, 29.8, 32.4), (-0.6, 0.5, 23.6, 25.4)):
        prism(g, "steel_white", [tuple(pitch(a, b)) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))], PITCH_Y - 0.1, PITCH_Y + 0.8)
    # its low fence on the two open sides, and its lights: five up each long side, one at the south end
    z = lambda x, y: PITCH_Y
    fence = [tuple(pitch(-0.7, b)) for b in np.arange(-0.4, PITCH_B + 0.1, 2.9)] + [tuple(pitch(a, PITCH_B)) for a in np.arange(2.0, 30.6, 2.85)]
    rail(g, G, fence, z, base=-0.4, h=1.1)
    for a, b in [(PITCH_WALL - 0.35, b) for b in (4.5, 22.0, 39.5, 57.0, 73.0)] + [(-0.9, b) for b in (3.5, 22.0, 39.5, 57.5, 73.0)] + [(13.0, -0.1)]:
        p = pitch(a, b)
        G.tube_w(g, "steel", (*p, PITCH_Y - 0.3), (*p, 9.4), r=0.13, n=6)
        e = PITCH_N if a != 13.0 else PITCH_E
        n = np.array([-e[1], e[0]])
        prism(g, "steel_white", [tuple(p + e * s + n * t) for s, t in ((-1.2, -0.28), (1.2, -0.28), (1.2, 0.28), (-1.2, 0.28))], 9.3, 9.6, foot=True)


def north_end(g, G):
    """Past the pitch's north end (Google Earth, straight down): a service road along it, a lawn sloping up from the road to
    the park's level, and a flight of steps down between the lawn and the terrace's wall."""
    from shapely.geometry import Polygon
    q = lambda *ab: [tuple(pitch(a, b)) for a, b in ab]
    rz = lambda p: ROAD_Z + 0.75 * max(0.0, 1.0 - max(0.0, float((np.array(p) - PITCH_SW) @ EAST)) / 10.0)     # up to the park's path at its west end
    for a0, a1 in ((-0.5, 10.0), (10.0, EDGE_A + 0.3)):
        lay(g, Polygon(q((a0, PITCH_B), (a1, PITCH_B), (a1, ROAD_B), (a0, ROAD_B))), lambda x, y: rz((x, y)), [], "paving")
    for b, z0, z1, o in ((PITCH_B, PITCH_Y - 0.4, lambda p: rz(p) + 0.15, -1), (ROAD_B, ROAD_Z - 0.4, lambda p: max(rz(p), G.land(*p)) + 0.15, -1)):
        A = [pitch(a, b) for a in np.linspace(-0.5, EDGE_A if b == PITCH_B else 25.6, 9)]
        for p, r in zip(A, A[1:]):                 # its two low walls: down to the pitch, up to the lawn
            n = PITCH_N * 0.25
            g.quad("g1_conc", [(*p, z0), (*r, z0), (*r, z1(r)), (*p, z1(p))], out=np.r_[PITCH_N * o, 0.0])
            g.quad("concrete_pale", [(*p, z1(p)), (*r, z1(r)), (*(r + n), z1(r)), (*(p + n), z1(p))], out=UP)
            g.quad("g1_conc", [(*(p + n), z0), (*(r + n), z0), (*(r + n), z1(r)), (*(p + n), z1(p))], out=np.r_[-PITCH_N * o, 0.0])
    G.south.patch(g, G, "grass_bank", Polygon(q((-0.5, ROAD_B + 0.2), (25.75, ROAD_B + 0.2), (25.75, LAWN_B), (-0.5, LAWN_B))))
    top = float(G.land(*pitch(28.6, 95.0))) + 0.04
    G.broad_steps(g, {"top": [(x, -y) for x, y in q((31.3, 95.0), (25.9, 95.0))], "bottom": [(x, -y) for x, y in q((31.3, ROAD_B), (25.9, ROAD_B))],
                      "level": top, "foot": ROAD_Z, "back": 1.0, "bands": 3, "steps": 7})


def ways_down(g, G):
    """The ramp into Yarra Park and a flight each side of it: the west one to the grass, the east one to the pitch's path."""
    C = [np.array(p) for p, _z in RAMP]
    Z = [zz for _p, zz in RAMP]
    st, zs = [], []
    for (a, b), (za, zb) in zip(zip(C, C[1:]), zip(Z, Z[1:])):
        n = int(math.ceil(np.linalg.norm(b - a) / 3.0))
        for k in range(n):
            st.append(a + (b - a) * k / n); zs.append(za + (zb - za) * k / n)
    st.append(C[-1]); zs.append(Z[-1])
    start = bridge(LAND_U, 0.85)
    st[0], zs[0] = start, FAR + 0.02
    T = [unit(b - a) for a, b in zip(st, st[1:])]
    T = [-BR_D] + [unit(p + q) for p, q in zip(T, T[1:])] + [T[-1]]
    N = [np.array([t[1], -t[0]]) for t in T]                     # east of the way down
    for sd in (-1, 1):
        for i in range(len(st) - 1):
            o0, i0, o1, i1 = (st[j] + N[j] * sd * w for j, w in ((i, RAMP_HW + 0.25), (i, RAMP_HW), (i + 1, RAMP_HW + 0.25), (i + 1, RAMP_HW)))
            z0, z1, h = zs[i], zs[i + 1], 0.95
            o = np.r_[N[i] * sd, 0.0]
            g.quad("g1_conc", [(*o0, G.land(*o0) - 0.4), (*o1, G.land(*o1) - 0.4), (*o1, z1 + h), (*o0, z0 + h)], out=o)
            g.quad("g1_conc", [(*i0, z0 - 0.05), (*i1, z1 - 0.05), (*i1, z1 + h), (*i0, z0 + h)], out=-o)
            g.quad("concrete_pale", [(*o0, z0 + h), (*o1, z1 + h), (*i1, z1 + h), (*i0, z0 + h)], out=UP)
        for j, s_ in ((0, 1.0), (-1, -1.0)):
            a, b = st[j] + N[j] * sd * (RAMP_HW + 0.25), st[j] + N[j] * sd * RAMP_HW
            g.quad("g1_conc", [(*a, zs[j] - 0.6), (*b, zs[j] - 0.6), (*b, zs[j] + 0.95), (*a, zs[j] + 0.95)], out=np.r_[T[j] * -s_, 0.0])
    for i in range(len(st) - 1):
        a, b, c, d = st[i] - N[i] * RAMP_HW, st[i] + N[i] * RAMP_HW, st[i + 1] + N[i + 1] * RAMP_HW, st[i + 1] - N[i + 1] * RAMP_HW
        q = [(*a, zs[i]), (*b, zs[i]), (*c, zs[i + 1]), (*d, zs[i + 1])]
        g.quad("paving", q, [(x / 12.0, y / 12.0) for x, y, _z in q], out=UP)
    for v0, v1, cheek in ((-3.75, -1.6, -1), (3.25, 6.45, 0)):
        end = bridge(-19.7, (v0 + v1) / 2)
        low = (G.land(*end) if cheek else -3.7) + 0.02
        n = int(math.ceil((FAR + 0.02 - low) / 0.165)); rz = (FAR + 0.02 - low) / n
        tread = 0.3
        rest = (19.7 + LAND_U - n * tread)                      # one landing halfway takes up what is over
        u, zz = LAND_U, FAR + 0.02
        for k in range(n):
            u1 = u - tread - (rest if k == n // 2 and rest > 0 else 0.0)
            f = lambda uu, vv, zq: (*bridge(uu, vv), zq)
            g.quad("step", [f(u, v0, zz - rz), f(u, v1, zz - rz), f(u, v1, zz), f(u, v0, zz)], out=np.r_[-BR_D, 0.0])
            zz -= rz
            g.quad("step", [f(u, v0, zz), f(u, v1, zz), f(u1 + 0.05, v1, zz), f(u1 + 0.05, v0, zz)], out=UP)
            g.quad("step_nose", [f(u1 + 0.05, v0, zz), f(u1 + 0.05, v1, zz), f(u1, v1, zz), f(u1, v0, zz)], out=UP)
            if cheek:                                           # its open side, a low wall down with it
                for vv, o in ((v0, 1.0), (v0 - 0.25, -1.0)):
                    g.quad("concrete", [f(u, vv, -6.2), f(u1, vv, -6.2), f(u1, vv, zz + 1.0), f(u, vv, zz + rz + 1.0)], out=np.r_[BR_V * o, 0.0])
                g.quad("concrete_pale", [f(u, v0, zz + rz + 1.0), f(u1, v0, zz + 1.0), f(u1, v0 - 0.25, zz + 1.0), f(u, v0 - 0.25, zz + rz + 1.0)], out=UP)
            u = u1
        if cheek:
            g.quad("concrete", [f(u, v0, -6.2), f(u, v0 - 0.25, -6.2), f(u, v0 - 0.25, zz + 1.0), f(u, v0, zz + 1.0)], out=np.r_[-BR_D, 0.0])


def footbridge(g, G):
    """The covered footbridge: a deck, dark mesh sides, a ribbed cream barrel roof, three piers between the tracks."""
    f = lambda u, v, zq: (*bridge(u, v), zq)
    V3, D3 = np.r_[BR_V, 0.0], np.r_[BR_D, 0.0]
    n = 24
    us = [BR_L * k / n for k in range(n + 1)]
    zu = BR_TOP - 0.75
    # its floor meets the landing's: FAR at the deck, BR_TOP from 6 m on
    zf = lambda u: FAR + 0.02 + (BR_TOP - FAR) * min(1.0, u / 6.0)
    w, m = BR_HW - 0.25, 12
    s = BR_CROWN - BR_EAVE
    R = (BR_HW ** 2 + s ** 2) / (2 * s)
    a = math.asin(BR_HW / R)
    arc = [(R * math.sin(-a + 2 * a * k / m), BR_CROWN - R + R * math.cos(-a + 2 * a * k / m)) for k in range(m + 1)]
    for u0, u1 in zip(us, us[1:]):
        g.quad("deck_conc", [f(u0, -w, zf(u0)), f(u1, -w, zf(u1)), f(u1, w, zf(u1)), f(u0, w, zf(u0))], out=UP)
        g.quad("soffit", [f(u0, -w, zu), f(u1, -w, zu), f(u1, w, zu), f(u0, w, zu)], out=-UP)
        for sd in (-1.0, 1.0):
            v = sd * w
            g.quad("fb1_edge", [f(u0, v, zu), f(u1, v, zu), f(u1, v, zf(u1) + 0.1), f(u0, v, zf(u0) + 0.1)], out=V3 * sd)
            for o in (1, -1):
                g.quad("fb1_side", [f(u0, v * (1 if o > 0 else 0.98), zf(u0) + (0.1 if o > 0 else 0)), f(u1, v * (1 if o > 0 else 0.98), zf(u1) + (0.1 if o > 0 else 0)),
                                    f(u1, v * (1 if o > 0 else 0.98), BR_EAVE + 0.05), f(u0, v * (1 if o > 0 else 0.98), BR_EAVE + 0.05)],
                       [(u0 / 2, 0), (u1 / 2, 0), (u1 / 2, 1), (u0 / 2, 1)], out=V3 * sd * o)
        k = 0.0
        for (v0, z0), (v1, z1) in zip(arc, arc[1:]):
            o = np.r_[BR_V * (v0 + v1) / 2, (z0 + z1) / 2 - (BR_CROWN - R)]
            q = [f(u0, v0, z0), f(u1, v0, z0), f(u1, v1, z1), f(u0, v1, z1)]
            uv = [(u0 / 1.2, k / 4), (u1 / 1.2, k / 4), (u1 / 1.2, (k + 1) / 4), (u0 / 1.2, (k + 1) / 4)]
            g.quad("fb1_roof", q, uv, out=o)
            g.quad("soffit", [(x, y, zq - 0.06) for x, y, zq in q], out=-o)
            k += 1
    for u, sg in ((0.0, -1.0), (BR_L, 1.0)):                    # the roof's own edge at each end
        for (v0, z0), (v1, z1) in zip(arc, arc[1:]):
            g.quad("fb1_roof", [f(u, v0, z0 - 0.3), f(u, v1, z1 - 0.3), f(u, v1, z1), f(u, v0, z0)], out=D3 * sg)
    # the far landing, a slab with its parapet, on the last pier
    P = [bridge(BR_L, -2.6), bridge(BR_L, 3.2), bridge(BR_L + 7.6, 3.2)]
    prism(g, "deck_conc", [tuple(p) for p in P], BR_TOP - 0.85, BR_TOP, foot=True)
    wall(g, [tuple(P[1]), tuple(P[2]), tuple(P[0])], lambda x, y: BR_TOP, lambda x, y: BR_TOP - 0.05, np.mean(P, 0), m="concrete_pale", h=1.05, t=0.2)
    for u, hl in BR_PIERS:
        q = [tuple(bridge(uu, vv)) for uu, vv in ((u - hl, -2.4), (u + hl, -2.4), (u + hl, 2.4), (u - hl, 2.4))]
        prism(g, "concrete", q, min(G.land(*p) for p in q) - 0.4, zu + 0.02)
    # the thin path along the tracks, on posts
    C = dense(PATH, 6.0)
    C[0] = tuple(bridge(74.6, -BR_HW + 0.4))
    zp = 1.0
    T = [unit(np.subtract(b, a)) for a, b in zip(C, C[1:])]
    T = [T[0]] + [unit(p + q) for p, q in zip(T, T[1:])] + [T[-1]]
    N = [np.array([-t[1], t[0]]) for t in T]
    e = lambda i, w_, zq: (*(np.array(C[i]) + N[i] * w_), zq)
    for i in range(len(C) - 1):
        g.quad("deck_conc", [e(i, -1.05, zp), e(i + 1, -1.05, zp), e(i + 1, 1.05, zp), e(i, 1.05, zp)], out=UP)
        g.quad("concrete", [e(i, -1.2, zp - 0.4), e(i + 1, -1.2, zp - 0.4), e(i + 1, 1.2, zp - 0.4), e(i, 1.2, zp - 0.4)], out=-UP)
        for sd in (-1, 1):
            o = np.r_[N[i] * sd, 0.0]
            g.quad("concrete_pale", [e(i, sd * 1.2, zp - 0.4), e(i + 1, sd * 1.2, zp - 0.4), e(i + 1, sd * 1.2, zp + 1.0), e(i, sd * 1.2, zp + 1.0)], out=o)
            g.quad("concrete_pale", [e(i, sd * 1.05, zp), e(i + 1, sd * 1.05, zp), e(i + 1, sd * 1.05, zp + 1.0), e(i, sd * 1.05, zp + 1.0)], out=-o)
            g.quad("concrete_pale", [e(i, sd * 1.05, zp + 1.0), e(i + 1, sd * 1.05, zp + 1.0), e(i + 1, sd * 1.2, zp + 1.0), e(i, sd * 1.2, zp + 1.0)], out=UP)
        if i % 2:
            G.tube_w(g, "concrete", (*C[i], G.land(*C[i]) - 0.4), (*C[i], zp - 0.38), r=0.35, n=10)
    g.quad("concrete", [e(-1, -1.2, G.land(*C[-1]) - 0.4), e(-1, 1.2, G.land(*C[-1]) - 0.4), e(-1, 1.2, zp + 1.0), e(-1, -1.2, zp + 1.0)], out=np.r_[T[-1], 0.0])


def tex_ribs(base, dark, px=48, n=2):
    """Ribs across a sheet roof: a darker seam every 1/n of a tile."""
    from PIL import Image
    a = np.zeros((8, px, 3)) + np.array(base, float)
    for k in range(n):
        x = int(px * k / n)
        a[:, x:x + 3] = dark
    return Image.fromarray(a.astype(np.uint8), "RGB"), (1.2, 4.0)


def build(g, G, D):
    # paints against the deck's own paving in the same picture
    g.mat("pitch_grass", G.tex_flat((62, 84, 36), 4.0), rough=1.0)
    g.mat("pitch_mid", G.tex_flat((58, 90, 35), 4.0), rough=1.0)
    g.mat("pitch_wicket", G.tex_flat((110, 90, 62), 4.0), rough=1.0)
    g.mat("pitch_worn", G.tex_flat((76, 82, 46), 4.0), rough=1.0)
    g.mat("g1_conc", G.tex_concrete(base=(131, 131, 129)), rough=0.95)   # its walls, greyer than the stands' concrete
    g.mat("vent", G.tex_flat((84, 91, 98)), rough=0.8)
    g.mat("vent_dark", G.tex_flat((36, 40, 45)), rough=0.9)
    g.mat("fb1_roof", tex_ribs((142, 133, 118), (120, 111, 97)), rough=0.8)
    g.mat("fb1_side", tex_ribs((86, 88, 88), (66, 68, 69)), rough=0.9)
    g.mat("fb1_edge", G.tex_flat((128, 124, 117)), rough=0.9)
    deck(g, G, D)
    practice_pitch(g, G)
    north_end(g, G)
    ways_down(g, G)
    footbridge(g, G)


def near(p, slack=0.0):
    """Is the plan point p under the covered footbridge or the thin path (rail.py keeps its masts out of them)?"""
    q = np.array(p[:2], float) - BR_A
    u, v = float(q @ BR_D), float(q @ BR_V)
    if -2.0 < u < BR_L + 8.0 and abs(v) < BR_HW + 0.4 + slack:
        return "bridge"
    for a, b in zip(PATH, PATH[1:]):
        a, b = np.array(a), np.array(b)
        L = np.linalg.norm(b - a); t = (b - a) / L
        k = float(np.clip((q + BR_A - a) @ t, 0, L))
        if np.linalg.norm(q + BR_A - a - t * k) < 1.5 + slack:
            return "path"
    return None


def burn_land(path):
    """terrain.bin (the game's land ring only; gates.py's own land stays as measured): the 5 m heights smear the deck's
    walls over the pitch and the road's verge, so the land there goes down to the pitch's and the road's own level, and
    under the deck near those walls the same. Lowers only: a second run changes nothing."""
    from shapely.geometry import Point, Polygon
    sys.path.insert(0, HERE)
    import gates as G
    face, walls = G.wall_radius(9.0), G.wall_radius()
    D = G.Deck(lambda b: face(b) if 249.0 <= b % 360 <= 298.0 else walls(b))
    G.rail_line(D); G.brunton_deck(D)
    last = tuck(D)
    ring, south, *_r = plan(D)
    pol = lambda b: (D.E(b) * math.sin(math.radians(b)), D.E(b) * math.cos(math.radians(b)))
    whole = Polygon(ring + [(150.0 * math.sin(math.radians(b)), 150.0 * math.cos(math.radians(b))) for b in range(last, FIRST - 1, -1)]).buffer(0)
    pit = Polygon([tuple(pitch(a, b)) for a, b in ((-1.0, -0.4), (PITCH_WALL, -0.4), (PITCH_WALL, PITCH_B + 1.0), (-1.0, PITCH_B + 1.0))])
    from shapely.geometry import LineString
    verge = LineString(south).buffer(9.0)
    north = Polygon([tuple(pitch(a, b)) for a, b in ((-1.0, PITCH_B - 1.0), (-1.0, ROAD_B), (25.6, ROAD_B), (25.6, LAWN_B - 2.0), (EDGE_A + 6.0, LAWN_B - 2.0), (EDGE_A + 6.0, 58.0), (25.0, 58.0), (25.0, PITCH_B - 1.0))])
    d = bytearray(open(path, "rb").read()); hd = np.frombuffer(bytes(d[:32]), np.float32)
    half, step, n = float(hd[0]), float(hd[1]), int(hd[2])
    h = np.frombuffer(bytes(d[32:32 + n * n * 2]), "<i2").reshape(n, n).astype(np.int32).copy()
    count, most = 0, 0.0
    for j in range(n):
        y = -half + j * step
        if not -40 < y < 120:
            continue
        for i in range(n):
            x = -half + i * step
            if not -230 < x < -140:
                continue
            p = Point(x, y); to = None
            if pit.contains(p) or (whole.contains(p) and pit.distance(p) < 12.8):
                to = PITCH_Y - 0.4
            if verge.contains(p) and (whole.contains(p) or not whole.contains(p) and p.distance(LineString(south)) < 9.0):
                to = min(to, -5.7) if to is not None else -5.7
            if north.contains(p):                  # the service road, and the steps beside the terrace
                to = min(PITCH_Y - 0.4 if float((np.array([x, y]) - PITCH_SW) @ PITCH_N) < PITCH_B else ROAD_Z - 0.4, to if to is not None else 9.0)
            if to is None or (whole.contains(p) is False and pit.contains(p) is False and north.contains(p) is False and G.land(x, y) < -5.5):
                continue
            new = math.floor((to - G.TURF) * 100 + 1e-9)
            if new < h[j, i]:
                most = max(most, (h[j, i] - new) / 100.0); count += 1; h[j, i] = new
    d[32:32 + n * n * 2] = h.astype("<i2").tobytes()
    open(path, "wb").write(bytes(d))
    print("gate 1 land: %d points lowered, most %.1f m (%s)" % (count, most, path))


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "land":
        burn_land(sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg", "terrain.bin"))
