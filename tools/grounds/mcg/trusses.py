"""The MCG's blue roof frames (the south and east stands): twin tubes, built to the photos.

Shape measured on three photos whose cameras were solved from the light towers, the centre square and the frames
themselves: 06 (2022, from the City End's seats: 15 frames' heads, fit within 3 px of 2016), 07 (2013, from the city
end) and 22 (2023, from the ground outside the Shane Warne Stand: every joint of the nearest frame). Each frame is a
pair of round tubes 1.45 m apart along the roof edge:

  head   two round plates 0.56 m in from the roof's back edge, 37.0 m up, joined by a bar
  boom   from each head in and down (0.48 m a metre) to the roof
  post   from each head straight down to the roof's back edge, laced between the pair
  strut  from each head out and down to a node 5.8 m past the roof's edge at 29.1 m, the two nodes joined by a bar
  chords from each node level to the frame's plate at the roof's edge (laced), and down to the plate's foot on the wall
  ring   a tube along the wall from plate to plate, a hub at each bay's middle, and a tube from each node to the hubs
  cable  a thin cable from node to node
  raker  (22 Dec, Gate 7's photo of May 2025) under the ring the frame's two plates close into one steel box that runs
         down and in under the stand's ribs to their foot; a round post carries on down the louvres from there, and a
         tube follows the ribs' foot from raker to raker

The rakers lie on the ribs of the model's own wall, so this reads the installed mcg.glb: run it again after a new one.

The model (model/build.py struct_all) still builds its older single-beam frames as the mesh `trusses`; GroundModels.PARTS
hides that and draws assets/grounds/mcg/trusses.bin instead: per vertex x, y, z, normal, colour (float32, glTF metres).
The Northern Stand's grey masts are in the model itself (model/roof_truss.py).

    python3 tools/grounds/mcg/trusses.py
"""
import json
import math
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SPEC = os.path.join(HERE, "model", "mcg.json")
OUT = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg", "trusses.bin")
GLB = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg", "mcg.glb")

STEEL = (0.018, 0.045, 0.085)  # what faces the field: dark slate blue, photos 06, 10 and 22 against the sky
TEAL = (0.014, 0.095, 0.165)    # what faces out or up: teal, Gate 7's photo from the walkway (May 2025) and Google Earth
RAKER_W, POST_D, FOOT_D = 0.95, 0.65, 0.3   # the raker's width, the post's and the foot tube's diameters (Gate 7's photo)
HALF = 0.725        # half the gap between a frame's two tubes, m along the roof edge (07: 1.41-1.43 m; 22: 1.45)
HEAD = (-0.56, 37.04)   # (m past the roof's back edge, height) of the heads: 06 and 07 together
NODE = (5.8, 29.1)      # 22 reads 5.5 and 29.0, 06's strut slope 5.9-6.6 out at that height
FOOT = (-0.4, 29.7)     # the posts' feet (22)
PLATE_TOP = (-0.2, 29.2)
PLATE_LOW = (0.75, 25.75)
RING = (0.95, 25.85)    # the ring tube and its hubs (22: 1.0 out, 25.8-25.9 high)
BOOM_DROP = 0.48        # m down a metre in (06, three frames: 0.46-0.50)
BOOM_CLEAR = 0.25       # the boom's end stands this far over the roof's top
TUBE, LIGHT, CABLE = 0.34, 0.14, 0.05   # diameters, m (22: main tubes ~0.34, the lacing ~0.14)
PLATE_R, PLATE_T = 0.5, 0.12           # the heads' round plates
MAX_BAY = 7.6           # degrees: neighbours further apart than this have a screen between them

verts = []


def paint(p, n):
    """The steel's colour at point p, facing n: the field side is always in the roof's shade, the outside in daylight."""
    r = math.hypot(p[0], p[2])
    return TEAL if (p[0] * n[0] + p[2] * n[2]) / r > -0.15 or n[1] > 0.6 else STEEL


def periodic(table):
    t = np.array(sorted(row[:2] for row in table), float)
    b = np.concatenate([t[:, 0] - 360, t[:, 0], t[:, 0] + 360])
    v = np.tile(t[:, 1], 3)
    return lambda q: float(np.interp(q % 360, b, v))


def tube(a, b, dia, sides=6):
    """A round tube from a to b with smooth sides, open at its ends (they end inside a plate, a hub or another tube)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    d /= np.linalg.norm(d)
    up = np.array([0.0, 1.0, 0.0]) if abs(d[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    u = np.cross(d, up)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    n = [u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides) for k in range(sides)]
    r = dia / 2
    for k in range(sides):
        m, q = n[k], n[(k + 1) % sides]
        for p, w in ((a + m * r, m), (a + q * r, q), (b + q * r, q), (a + m * r, m), (b + q * r, q), (b + m * r, m)):
            verts.append([*p, *w, *paint(p, w)])


def tri(a, b, c, n):
    """One flat triangle facing n, wound counter-clockwise seen from its front."""
    if np.dot(np.cross(b - a, c - a), n) < 0:
        b, c = c, b
    for p in (a, b, c):
        verts.append([*p, *n, *paint(p, n)])


def disc(c, normal, r, thick, sides=14):
    """A round plate."""
    c, n = np.asarray(c, float), np.asarray(normal, float)
    u = np.cross(n, [0.0, 1.0, 0.0])
    u /= np.linalg.norm(u)
    v = np.cross(n, u)
    ring = [u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides) for k in range(sides)]
    for k in range(sides):
        a, b = ring[k], ring[(k + 1) % sides]
        for s in (1, -1):
            tri(c + n * s * thick / 2, c + a * r + n * s * thick / 2, c + b * r + n * s * thick / 2, n * s)
        m = (a + b) / np.linalg.norm(a + b)
        p = [c + a * r - n * thick / 2, c + b * r - n * thick / 2, c + b * r + n * thick / 2, c + a * r + n * thick / 2]
        tri(p[0], p[1], p[2], m)
        tri(p[0], p[2], p[3], m)


def quad_box(corners, normal, thick):
    """A flat plate: four corners in order, thick across the normal."""
    n = np.asarray(normal, float)
    q = [np.asarray(p, float) for p in corners]
    mid = sum(q) / 4
    for s in (1, -1):
        f = [p + n * s * thick / 2 for p in q]
        tri(f[0], f[1], f[2], n * s)
        tri(f[0], f[2], f[3], n * s)
    for k in range(4):
        a, b = q[k], q[(k + 1) % 4]
        m = np.cross(b - a, n)
        m /= np.linalg.norm(m)
        if np.dot(m, (a + b) / 2 - mid) < 0:
            m = -m
        p = [a - n * thick / 2, b - n * thick / 2, b + n * thick / 2, a + n * thick / 2]
        tri(p[0], p[1], p[2], m)
        tri(p[0], p[2], p[3], m)


def rib_foot():
    """The ribs' foot on the installed model's south wall: radius by bearing, and its height."""
    from glb_tris import load
    v = np.concatenate([t.reshape(-1, 3) for _, m, t in load(GLB)[1] if m == "sth_rake"])
    return foot_line(np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1))


def foot_line(v):
    """From the ribs' corners (x east, y north, z up)."""
    b = np.degrees(np.arctan2(v[:, 0], v[:, 1])) % 360
    south = (b > 67) & (b < 235)
    v, b = v[south], b[south]
    z = float(v[:, 2].min())
    low = np.abs(v[:, 2] - z) < 0.02
    o = np.argsort(b[low])
    return b[low][o], np.hypot(v[low, 0], v[low, 1])[o], z


def box(front, back, e):
    """A four-sided steel box: its front and back edges as lists of (point, half width), widths along e."""
    for (p, w), (q, x), (a, _), (c, _) in zip(front, front[1:], back, back[1:]):
        f = [p - e * w, p + e * w, q + e * x, q - e * x]
        n = np.cross(f[1] - f[0], f[2] - f[0])
        n /= np.linalg.norm(n)
        n = n if np.dot(n, p - a) > 0 else -n
        tri(f[0], f[1], f[2], n)
        tri(f[0], f[2], f[3], n)
        for s in (-1, 1):
            g = [p + e * w * s, q + e * x * s, c + e * x * s, a + e * w * s]
            m = np.cross(g[1] - g[0], g[2] - g[0])
            m /= np.linalg.norm(m)
            m = m if np.dot(m, e * s) > 0 else -m
            tri(g[0], g[1], g[2], m)
            tri(g[0], g[2], g[3], m)


def main(foot=None):
    fb, fr, fz = foot or rib_foot()
    spec = json.load(open(SPEC))
    ro, ri, rh = (periodic(spec[k]) for k in ("roof_outer", "roof_inner", "roof_h"))
    screens = [(s["b0"], s["b1"]) for s in spec.get("screens", [])]
    last = spec["trusses"]["b"][-1]   # the frame at the roof's city end stands against the screen's housing
    bearings = [b for b in spec["trusses"]["b"] if b == last or not any(a <= b <= c for a, c in screens)]

    def at(b, out, z, along=0.0):
        """A point in glTF metres: out metres past the roof's back edge at bearing b, along metres round the edge."""
        a = math.radians(b)
        r = ro(b) + out
        return np.array([r * math.sin(a) + along * math.cos(a), z, -r * math.cos(a) + along * math.sin(a)])

    def level(b, p):
        """This bay's heights follow its own roof (the measured ones are at bearings 102-186, where roof_h is 31.2)."""
        return (p[0], p[1] + rh(b) - 31.22)

    def wall(b, d, z):
        """A point d metres out from the ribs' foot at bearing b."""
        a = math.radians(b)
        r = float(np.interp(b, fb, fr)) + d
        return np.array([r * math.sin(a), z, -r * math.cos(a)])

    for i, b in enumerate(bearings):
        a = math.radians(b)
        edge = np.array([math.cos(a), 0.0, math.sin(a)])  # along the roof's edge
        head, node, foot, top, low, ring = (level(b, p) for p in (HEAD, NODE, FOOT, PLATE_TOP, PLATE_LOW, RING))
        # the boom ends on the roof: its top there, from the front edge's height back to the rear's (build.py zroof)
        run = (head[1] - (rh(b) - 0.35) - BOOM_CLEAR) / BOOM_DROP
        run = min(run, ro(b) - ri(b) - 1.0)
        tip = (head[0] - run, head[1] - run * BOOM_DROP)
        P = {}
        for s in (-1, 1):
            h = {k: at(b, *v, s * HALF) for k, v in dict(head=head, node=node, foot=foot, top=top, low=low, tip=tip).items()}
            P[s] = h
            tube(h["head"], h["tip"], TUBE)
            tube(h["head"], h["foot"], TUBE)
            tube(h["head"], h["node"], TUBE)
            tube(h["node"], h["top"], TUBE)
            tube(h["node"], h["low"], TUBE)
            disc(h["head"], edge, PLATE_R, PLATE_T)
            # the dark plate each side of the frame at the roof's edge, from the post's foot down onto the wall
            quad_box([at(b, top[0] + 0.5, top[1] + 0.45, s * HALF), at(b, low[0] + 0.25, low[1] - 0.3, s * HALF),
                      at(b, -1.2, low[1] - 0.3, s * HALF), at(b, -1.2, top[1] + 0.45, s * HALF)], edge, PLATE_T)
        # the box between the plates, narrowing under the ring into the raker down the ribs, and the post under it
        w = RAKER_W / 2
        ze = low[1] - 0.45
        box([(at(b, top[0] + 0.62, 27.9), HALF), (at(b, low[0] + 0.1, low[1] + 0.35), HALF), (at(b, low[0] - 0.35, ze), w), (wall(b, 0.85, fz - 0.15), w)],
            [(at(b, -1.2, 27.9), HALF), (at(b, -1.2, low[1] + 0.35), HALF), (wall(b, 0.6, ze), w), (wall(b, -0.1, fz - 0.15), w)], edge)
        c = [wall(b, d, fz - 0.15) + edge * w * s for d, s in ((0.85, -1), (0.85, 1), (-0.1, 1), (-0.1, -1))]
        tri(c[0], c[1], c[2], np.array([0.0, -1.0, 0.0]))
        tri(c[0], c[2], c[3], np.array([0.0, -1.0, 0.0]))
        tube(wall(b, 0.3, fz - 0.1), wall(b, 0.55, 17.0), POST_D, 10)
        if i + 1 < len(bearings) and bearings[i + 1] - b < MAX_BAY and not any(b < q and bearings[i + 1] > r + 0.5 for q, r in screens):
            m = 0.5 * (b + bearings[i + 1])
            tube(wall(b, 0.4, fz - 0.2), wall(m, 0.4, fz - 0.2), FOOT_D)
            tube(wall(m, 0.4, fz - 0.2), wall(bearings[i + 1], 0.4, fz - 0.2), FOOT_D)
        A, B = P[-1], P[1]
        mix = lambda p, q, t: p + (q - p) * t
        for k in ("head", "node"):
            tube(A[k], B[k], TUBE * 0.8)
        tube(A["tip"], B["tip"], LIGHT)
        # the lacing between the two posts (22: a bar at the middle, a cross over and under it)
        mid = [mix(h["head"], h["foot"], 0.5) for h in (A, B)]
        tube(mid[0], mid[1], LIGHT)
        tube(A["head"], mid[1], LIGHT)
        tube(mid[0], B["foot"], LIGHT)
        # and between the two level chords: a zigzag of three
        z = [A["node"], mix(B["node"], B["top"], 0.36), mix(A["node"], A["top"], 0.68), B["top"]]
        for p, q in zip(z, z[1:]):
            tube(p, q, LIGHT)
        if i + 1 < len(bearings) and bearings[i + 1] - b < MAX_BAY and not any(b < c and bearings[i + 1] > d + 0.5 for d, c in screens):
            n = bearings[i + 1]
            m = 0.5 * (b + n)
            hub = at(m, *level(m, RING))
            am = math.radians(m)
            tube(at(b, *ring, HALF), hub, TUBE)
            tube(hub, at(n, *level(n, RING), -HALF), TUBE)
            tube(B["node"], hub, TUBE * 0.85)
            tube(at(n, *level(n, NODE), -HALF), hub, TUBE * 0.85)
            disc(hub, [math.sin(am), 0.0, -math.cos(am)], 0.42, 0.3, 10)
            tube(B["node"], at(n, *level(n, NODE), -HALF), CABLE, 4)
    a = np.array(verts, "<f4")
    a.tofile(OUT)
    print("frames", len(bearings), "triangles", len(a) // 3)


if __name__ == "__main__":
    main()
