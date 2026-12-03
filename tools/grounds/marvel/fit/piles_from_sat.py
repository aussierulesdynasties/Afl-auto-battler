# The old timber pile fields off Harbour Esplanade, either side of the ferry plaza and of the pink-paved plaza north of
# it, read from Esri World Imagery (z19, 0.3 m/px, fetched into the working folder, never committed): each pile's white cap is a bright dot on the dark water.
# The piles stand on a square lattice square to the shore: 2.8-3.05 m both ways (fitted per field), rows at -71 degrees (the median of the
# nearest-neighbour vectors of the detected caps, both fields agree). The lattice is fitted to the caps; the north
# field is the lattice cells with caps, filled to their hull; the south field's caps are too dim to pick one by one, so
# it is the lattice filled inside its outline as measured on the image (the plaza's south edge, the quay, the end).
#   python3 fit/piles_from_sat.py SAT.png   (SAT: north-up, 0.3 m/px, x -380..-60, y 420..-220 in the model frame)
# Writes fit/piles.json: {field: [[x, y], ...]}.
import sys, os, json, numpy as np, cv2
from scipy.spatial import Delaunay
X0M, Y1M, RES = -380.0, 420.0, 0.3
A = np.radians(-71.0)
T = np.array([np.cos(A), np.sin(A)]); N = np.array([-T[1], T[0]])
SOUTH_OUTLINE = [(-204.5, -102.6), (-178.1, -99.9), (-161.9, -155.1), (-182.9, -168.0)]

im = cv2.imread(sys.argv[1]); g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(float)


def caps(box, thr, bg_max, med):
    x0, x1, y0, y1 = box
    bg = cv2.medianBlur(g.astype(np.uint8), med).astype(float)
    c0, c1 = int((x0 - X0M) / RES), int((x1 - X0M) / RES); r0, r1 = int((Y1M - y1) / RES), int((Y1M - y0) / RES)
    m = (((g - bg)[r0:r1, c0:c1] > thr) & (bg[r0:r1, c0:c1] < bg_max)).astype(np.uint8)
    _, _, st, cen = cv2.connectedComponentsWithStats(m)
    return np.array([(X0M + (c0 + cx) * RES, Y1M - (r0 + cy) * RES) for (cx, cy), s in zip(cen[1:], st[1:]) if 1 <= s[4] <= 12])


def lattice(P):
    """The lattice's spacing (2.8-3.05 m) and offset that put the most caps within a fifth of a cell of a node."""
    u, v = P @ T, P @ N; best = None
    for sp in np.arange(2.8, 3.06, 0.05):
        for ou in np.linspace(0, sp, 40, endpoint=False):
            for ov in np.linspace(0, sp, 40, endpoint=False):
                e = np.hypot((u - ou) / sp - np.round((u - ou) / sp), (v - ov) / sp - np.round((v - ov) / sp))
                sc = (e < 0.22).sum()
                if best is None or sc > best[0]:
                    best = (sc, sp, ou, ov)
    return best[1:]


def xy(sp, ou, ov, i, j):
    return [round(float((ou + i * sp) * T[0] + (ov + j * sp) * N[0]), 2), round(float((ou + i * sp) * T[1] + (ov + j * sp) * N[1]), 2)]


def hull_field(box):
    """The lattice cells holding caps (each with 3 or more neighbours, so a stray glint drops out), filled to their hull."""
    P = caps(box, 18, 60, 15)
    sp, ou, ov = lattice(P)
    u, v = P @ T, P @ N
    iu, iv = np.round((u - ou) / sp).astype(int), np.round((v - ov) / sp).astype(int)
    ok = np.hypot((u - ou) / sp - iu, (v - ov) / sp - iv) < 0.22
    cells = set(zip(iu[ok], iv[ok]))
    for _ in range(3):
        cells = {c for c in cells if sum((c[0] + dx, c[1] + dy) in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy) >= 3}
    C = np.array(sorted(cells)); h = Delaunay(C)
    return [xy(sp, ou, ov, i, j) for i in range(C[:, 0].min(), C[:, 0].max() + 1) for j in range(C[:, 1].min(), C[:, 1].max() + 1)
            if h.find_simplex((i, j)) >= 0]


def outline_field(box, outline):
    """The lattice fitted to the dim caps, filled inside the field's measured outline (1 m in from it)."""
    sp, ou, ov = lattice(caps(box, 12, 45, 21))
    poly = np.array(outline, np.float32)
    return [p for i in range(-200, 200) for j in range(-200, 200) for p in [xy(sp, ou, ov, i, j)]
            if cv2.pointPolygonTest(poly, (float(p[0]), float(p[1])), True) > 1.0]


out = {
    "south": outline_field((-230, -140, -185, -98), SOUTH_OUTLINE),   # south of the ferry plaza
    "north": hull_field((-265, -195, -50, 20)),                        # north of the ferry plaza, by the terminal
    "pink_plaza_south": hull_field((-290, -238, 90, 132)),             # south of the pink-paved plaza north of the ferry
    "pink_plaza_north": hull_field((-330, -255, 140, 235)),            # between the pink-paved plaza and the north harbour plaza
}
json.dump(out, open(os.path.join(os.path.dirname(__file__), "piles.json"), "w"))
print({k: len(v) for k, v in out.items()})
