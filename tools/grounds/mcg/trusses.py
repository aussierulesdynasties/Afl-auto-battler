"""The MCG's roof trusses as real lattice frames (MCG flagship, model rebuild).

The model (build.py, on the director's PC) draws each truss on the east and south roofs as three
single beams: a mast at the roof's back edge, a boom down to the roof, a tie. From Google Earth
they are deep steel lattices, pale grey with a blue light box on each mast. This reads each frame's
mast and boom from the model and builds them again as square lattices, with the back stay
Google Earth shows from each mast's head down to the stand's back wall (four chords, a zigzag brace
on every face), writing assets/grounds/mcg/trusses.bin: per vertex x, y, z, normal, colour (float32,
glTF metres). GroundModels.PARTS hides the model's own beams and draws these instead. The Northern Stand's white
frame is built in the model itself (model/roof_truss.py).

    python3 tools/grounds/mcg/trusses.py
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_tris import load  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
GLB = os.path.join(ROOT, "assets", "grounds", "mcg", "mcg.glb")
OUT = os.path.join(ROOT, "assets", "grounds", "mcg", "trusses.bin")

# The south and east roofs' frames (Great Southern / Shane Warne Stand) are painted teal-blue: every recent photo from
# the ground shows it (Gate 7 and Gate 4 2025-26, the south plaza 2025-07-23; sampled lit 20,110,140, overcast 38,75,96).
# Google Earth's mesh washes them out to pale grey, which is what these were first built to (fault list 2026-11-30).
STEEL = (0.018, 0.09, 0.15)    # painted blue (photo 22; Google Earth hue 204): (0.026, 0.135, 0.17) rendered teal, hue 189 at
                               # value 0.53 in the olympic view (morning, 2026-12-12) where Earth reads 204 / 0.39
NODE = STEEL                   # the plate at each boom's tip: the frame's own paint, not a separate blue box
MAST_W = 2.0                   # lattice section, m a side
BOOM_W = 1.6
CHORD = 0.22
BRACE = 0.12
# The bracket on each frame's head. FIT on 07 (no other view measures it): photo 07 (Shane Warne roof, 2013, from the
# city end's seats) shows each frame above the roof's front edge only as two posts and a crossbar, no diagonals,
# standing on the edge line. Measured on the full-size photo at the 6 middle frames (bearings 161-192) and projected
# through its camera: post centres 1.41-1.43 m apart along the roof edge, tips 5.56-5.71 m over the roof (the head,
# mcg.json trusses.top, sits 3.51 m over it), posts ~2 px wide (0.35 m), the crossbar 1-1.5 px deep and AT the posts'
# tips: a Π with nothing above the bar (photo 07 zoomed 10x at the frames at x 523 and 657, orchestrator 13 Dec 22:26).
PI_GAP = 1.42      # post centres, m along the roof edge
PI_H = 2.17        # posts' height over the frame's head
PI_POST = 0.35
PI_BAR = 0.25
PI_BAR_DOWN = 0.0  # crossbar's top under the posts' tips (none: the bar is the top)

verts = []


def box(a, b, t, col):
    """A square beam of side t from a to b (12 triangles, flat normals)."""
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    d = b - a
    ln = np.linalg.norm(d)
    if ln < 1e-4:
        return
    d /= ln
    up = np.array([0.0, 1.0, 0.0]) if abs(d[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    u = np.cross(d, up)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    h = t / 2
    c = [a + (su * u + sv * v) * h for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    c += [p + d * ln for p in c]
    faces = [(0, 1, 5, 4, -v), (1, 2, 6, 5, u), (2, 3, 7, 6, v), (3, 0, 4, 7, -u), (3, 2, 1, 0, -d), (4, 5, 6, 7, d)]
    for i0, i1, i2, i3, n in faces:
        for k in (i0, i1, i2, i0, i2, i3):
            verts.append(list(c[k]) + list(n) + list(col))


def lattice(a, b, w, col=STEEL):
    """A square lattice from a to b, side w: four chords and a zigzag brace on each face."""
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    d = b - a
    ln = np.linalg.norm(d)
    d /= ln
    up = np.array([0.0, 1.0, 0.0]) if abs(d[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    u = np.cross(d, up)
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    h = w / 2
    corners = [(su * u + sv * v) * h for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for c in corners:
        box(a + c, b + c, CHORD, col)
    n = max(2, int(round(ln / w)))
    for f in range(4):
        c0, c1 = corners[f], corners[(f + 1) % 4]
        for i in range(n):
            p = a + d * (ln * i / n)
            q = a + d * (ln * (i + 1) / n)
            if i % 2 == 0:
                box(p + c0, q + c1, BRACE, col)
            else:
                box(p + c1, q + c0, BRACE, col)


def bracket(top):
    """The bracket on a frame's head (PI_*): a plate capping the mast's lattice, two posts on it 1.42 m apart along the
    roof edge, a crossbar between them along their tips."""
    bb = math.atan2(top[0], -top[2])
    t = np.array([math.cos(bb), 0.0, math.sin(bb)])  # along the roof edge (the bearing's tangent)
    up = np.array([0.0, 1.0, 0.0])
    box(top - up * CHORD, top, MAST_W + CHORD, STEEL)
    feet = [top + t * s * PI_GAP / 2 for s in (-1, 1)]
    for f in feet:
        box(f, f + up * PI_H, PI_POST, STEEL)
    yb = PI_H - PI_BAR_DOWN - PI_BAR / 2
    box(feet[0] + up * yb, feet[1] + up * yb, PI_BAR, STEEL)


def frames(tris):
    """Each truss frame of the model: (mast foot, mast top, boom foot), glTF metres."""
    P = tris.reshape(-1, 3)
    bear = np.degrees(np.arctan2(P[:, 0], -P[:, 2])) % 360
    order = np.argsort(bear)
    groups, cur = [], [order[0]]
    for i in range(1, len(order)):
        if bear[order[i]] - bear[order[i - 1]] > 1.0:
            groups.append(cur)
            cur = []
        cur.append(order[i])
    groups.append(cur)
    out = []
    for g in groups:
        Q = P[g]
        if Q[:, 1].max() - Q[:, 1].min() < 2.0:
            continue        # the short ties between frames (0.35 m tall; a frame 3.8-6.7 m): kept as built (see ties())
        r = np.hypot(Q[:, 0], Q[:, 2])
        top = Q[np.argmax(Q[:, 1])]
        foot = np.array([top[0], Q[:, 1].min(), top[2]])
        front = Q[np.argmin(r)]
        out.append((foot, top, front))
    return out


def ties(tris):
    """The model's own short ties between frames, kept as they are, in the lattice's grey."""
    for t in tris:
        n = np.cross(t[1] - t[0], t[2] - t[0])
        ln = np.linalg.norm(n)
        if ln < 1e-9:
            continue
        for p in t:
            verts.append(list(p) + list(n / ln) + list(STEEL))


class Underside:
    """The roof's underside (its soffit faces): the height of the lowest one over a point, or None off the roof."""

    def __init__(self, meshes):
        t = np.concatenate([t for name, mat, t in meshes if str(mat).startswith("roof_soffit")])
        self.t = t
        self.c = t[:, :, [0, 2]].mean(1)

    def at(self, p):
        near = np.nonzero(np.hypot(*(self.c - (p[0], p[2])).T) < 4.0)[0]
        best = None
        for k in near:
            a, b, c = self.t[k]
            d = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
            if abs(d) < 1e-9:
                continue
            u = ((b[0] - p[0]) * (c[2] - p[2]) - (c[0] - p[0]) * (b[2] - p[2])) / d
            v = ((c[0] - p[0]) * (a[2] - p[2]) - (a[0] - p[0]) * (c[2] - p[2])) / d
            if min(u, v, 1 - u - v) < -1e-6:
                continue
            y = u * a[1] + v * b[1] + (1 - u - v) * c[1]
            best = y if best is None else min(best, y)
        return best


def clear_of(under, a, b, drop):
    """Raise end b of a lattice a->b until no chord hangs below the roof's underside, its lowest chord being drop below
    the line (the R2 view from the seats showed teal chords under the Warne roof: booms 0.2-0.3 m through it, mast feet
    0.8 m below it)."""
    b = np.asarray(b, float).copy()
    for _ in range(40):
        low = 0.0
        for f in np.linspace(0.0, 1.0, 25):
            p = a + (b - a) * f
            z = under.at(p)
            if z is not None:
                low = max(low, z + 0.1 - (p[1] - drop))
        if low <= 0.0:
            break
        b[1] += min(low, 0.25)
    return b


def main():
    _, meshes = load(GLB)
    under = Underside(meshes)
    tris = np.concatenate([t for name, mat, t in meshes if name == "trusses"])
    fr = frames(tris)
    keep = []
    bear = np.degrees(np.arctan2(tris[:, :, 0].mean(1), -tris[:, :, 2].mean(1))) % 360
    tops = np.array([np.degrees(math.atan2(t[0], -t[2])) % 360 for _, t, _ in fr])
    for k, t in enumerate(tris):
        if np.min(np.abs((tops - bear[k] + 180) % 360 - 180)) > 1.0:
            keep.append(t)
    ties(np.array(keep))
    for foot, top, front in fr:
        # The mast's lattice rises from its foot to its top; the boom runs from the mast's head
        # down to its foot on the roof; a light box caps the mast.
        out = np.array([top[0], 0.0, top[2]])
        out /= np.linalg.norm(out)
        # (no end hangs below the roof's underside: under the roof the seats see it, and the photos show none)
        # (a mast's back chords stand 1 m behind its line, where the underside is ~0.2 m lower)
        lattice(clear_of(under, top, foot - np.array([0.0, 4.0, 0.0]), 0.45), top, MAST_W)
        head = top - np.array([0.0, MAST_W * 0.5, 0.0])
        tip = clear_of(under, head, front, BOOM_W * 0.75)
        lattice(head, tip, BOOM_W)
        # The back stay: from the mast's head down and out to the stand's back wall.
        lattice(head, clear_of(under, head, foot + out * 7.0 - np.array([0.0, 3.0, 0.0]), BOOM_W * 0.6), BOOM_W * 0.8)
        bracket(top)
        # The plate at the boom's tip, seen from above as a dash at each frame: on the boom's own axis, inside its 1.6 m
        # section (it stood 0.6 m over the model's front point, and at the frame at bearing 228.6 that put it 3.7 px over
        # the roof's edge from photo 07's seat, where the photo shows only sky; orchestrator 13 Dec 23:2x).
        d = (head - tip) / np.linalg.norm(head - tip)
        box(tip - d * 0.3, tip + d * 1.2, 0.9, NODE)
    a = np.array(verts, "<f4")
    a.tofile(OUT)
    print("frames", len(fr), "triangles", len(a) // 3)


if __name__ == "__main__":
    main()
